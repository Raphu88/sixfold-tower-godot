extends RefCounted
## The menu's raw input, handed on by menu.gd's _input and _process:
##   Touches. The project doesn't turn touches into mouse clicks (the
##   on-screen controls read touches directly), so Godot's buttons never see
##   a tap. The menu reads touches itself: a tap presses the button under it,
##   a drag scrolls the page (or the rail), a swipe across turns the book's
##   page, and touching a slider sets it.
##   Scrolling (scroller.gd does the moving): the wheel over the deepest list
##   under the pointer, Page Up / Page Down, Home / End, and LT / RT.
##   What's held. Keys, buttons, sticks and fingers seen going down and not
##   yet up: when another input takes over, the page is rebuilt for its
##   prompts only once nothing is held (changed).

const Controls := preload("res://scripts/core/controls.gd")
const StartPages := preload("res://scripts/story/start_pages.gd")  # (a new climber's start: the intro, the name, the questionnaire)
const Nav := preload("res://scripts/ui/nav.gd")
const Book := preload("res://scripts/ui/book.gd")
const Scroller := preload("res://scripts/ui/scroller.gd")  # (every page's scrolling: the wheel, a finger's drag and flick, page jumps, keeping the scroll)

## A press held longer than this doesn't hold the new prompts back (a stick
## that drifts past its deadzone would otherwise keep them for ever).
const PROMPTS_WAIT_MS := 2000

var m  # the menu (menu.gd)
# Touches.
var touch_from := Vector2.ZERO
var touch_moved := 0.0
var touch_slider: HSlider = null
var touch_rail := false  # the finger went down on the rail (a drag scrolls the rail)
var _touch_began := false  # the finger down now went down while the menu was open
var _touch_stopped := false  # the finger down now stopped a glide (it presses nothing)
## The book (the climber page): a finger gone far enough across, mostly
## sideways, off the rail, turns a page.
var swipe := Vector2.ZERO
# Scrolling.
var _trig_down := {}  # LT / RT held (a page jump each press)
# What's held, and the prompts.
var down := {}  # keys, buttons, sticks and fingers seen going down and not yet up (track)
var prompts_for := []  # the input the page's prompts were written for: [touch, controller, PlayStation]
var _prompts_stale := false  # another input took over: the page is rebuilt once nothing is held
var _stale_since := 0  # when (msec) it went stale


func _init(menu) -> void:
	m = menu


## A finger on the page: a tap presses the button under it, a drag scrolls
## the page (or the rail), a swipe across turns the book's page, and a
## finger on a slider sets it. True if it was used.
func touch(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.index != 0:
			return false
		if event.pressed:
			touch_from = event.position
			touch_moved = 0.0
			_touch_stopped = m.scroller.touch_down()  # (a touch while the page glides only stops it)
			swipe = Vector2.ZERO
			touch_rail = m.rail.visible and m.rail.get_global_rect().has_point(event.position)
			_touch_began = true
			touch_slider = _control_at(event.position, "HSlider")
			if touch_slider != null:
				slide_to(touch_slider, event.position)
		else:
			if touch_slider == null and touch_moved < Scroller.DRAG and _touch_began and not _touch_stopped:
				_tap(event.position)  # (not the lift of a press that opened the menu: the Climber button's, say)
			elif _is_swipe() and _touch_began:
				m._cycle(-1 if swipe.x > 0.0 else 1)  # (the book: a swipe turns the page)
			elif touch_moved >= Scroller.DRAG:
				m.scroller.release()  # (a flick carries on)
			touch_slider = null
			_touch_began = false
			# A phone: switch to the bigger phone layout (after the tap, so the
			# button doesn't move under the finger).
			if m.main != null and m.main.touch != null and not m.main.touch.active:
				m.main.touch._set_active(true)
		return true
	elif event is InputEventScreenDrag:
		if event.index != 0:
			return false
		touch_moved = maxf(touch_moved + event.relative.length(), (event.position - touch_from).length())
		swipe = event.position - touch_from
		if touch_slider != null:
			slide_to(touch_slider, event.position)
		elif touch_moved >= Scroller.DRAG and touch_rail and m.rail.pane != null:
			m.scroller.drag(m.rail.pane, event.relative.y)  # (a rail too tall for a short screen)
		elif touch_moved >= Scroller.DRAG and not (m.page == "climber" and absf(swipe.x) > absf(swipe.y)):
			m.scroller.drag(_drag_target(touch_from), event.relative.y)  # (the page follows the finger)
		return true
	return false


func _is_swipe() -> bool:
	return m.page == "climber" and not touch_rail and touch_slider == null and absf(swipe.x) >= Book.SWIPE and absf(swipe.x) > absf(swipe.y) * 1.6


## The topmost visible control of a class under a point, or null.
func _control_at(pos: Vector2, cls: String) -> Control:
	var found: Control = null
	for c in m.box.find_children("*", cls, true, false):
		var ctl: Control = c
		if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos) and m.scroll.get_global_rect().has_point(pos):
			found = ctl
	for c in m.foot.find_children("*", cls, true, false):
		var ctl: Control = c
		if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos):
			found = ctl
	if m.rail.visible:
		for c in m.rail.find_children("*", cls, true, false):
			var ctl: Control = c
			if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos):
				found = ctl
	return found


func _tap(pos: Vector2) -> void:
	var b = _control_at(pos, "BaseButton")
	if b == null and _control_at(pos, "LineEdit") != null and m.page in ["create", "appearance"]:
		m.look_page.edit_name()  # (the appearance page's name)
		return
	if b == null and _control_at(pos, "LineEdit") != null and m.page == "create_name":
		StartPages.edit_name(m)  # (a new climber's name)
		return
	if b == null and m.page == "data":
		var field: Control = _control_at(pos, "LineEdit")
		if field == null:
			field = _control_at(pos, "TextEdit")
		if field != null:
			m.data_page.tap_field(field)  # (a text box in the Data editor)
			return
	if b == null and m.page == "intro":
		StartPages.tap_scene(m)  # (a tap on the opening's picture: the next screen)
		return
	if b == null or b.disabled:
		return
	m._note_press(pos, b)
	if b.has_method("tap_at"):
		b.tap_at(pos)  # (an option row: its arrows and swatches)
	elif b.toggle_mode:
		b.button_pressed = not b.button_pressed  # (emits toggled)
	else:
		b.pressed.emit()


func slide_to(sl: HSlider, pos: Vector2) -> void:
	var r := sl.get_global_rect()
	var k := clampf((pos.x - r.position.x) / maxf(r.size.x, 1.0), 0.0, 1.0)
	sl.value = sl.min_value + k * (sl.max_value - sl.min_value)


## What the right stick scrolls: the page, or on the train the car's card.
func scroll_target() -> ScrollContainer:
	if m.page == "train":
		# What the focus is in (the store's list, a card, the car's pane), else the card, else the pane.
		var f: Control = m.get_viewport().gui_get_focus_owner() if m.is_inside_tree() else null
		var p: Node = f.get_parent() if f != null and m.train_page._in_car(f) else null
		while p != null and p != m.train_view:
			if p is ScrollContainer and Scroller.can_scroll(p):
				return p
			p = p.get_parent()
		var sc = m.train_page.card_scrolls.get(m.train_car)
		if sc != null and is_instance_valid(sc) and Scroller.can_scroll(sc):
			return sc
		var pane = m.train_page.car_scrolls.get(m.train_car)
		if pane != null and is_instance_valid(pane) and Scroller.can_scroll(pane):
			return pane
		return sc if sc != null and is_instance_valid(sc) else null
	return m.scroll


## The page or list under a point that a finger drags (the deepest that can
## scroll), else the page.
func _drag_target(at: Vector2) -> ScrollContainer:
	var sc := Scroller.scroll_at(m.center, at)
	return sc if sc != null else m.scroll


## The wheel over a scroll (the deepest under the pointer that can move),
## Page Up / Page Down, Home / End, and LT / RT. True if it was used.
func scroll(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var sc: ScrollContainer = null
		if m.rail.visible and m.rail.get_global_rect().has_point(event.position):
			sc = m.rail.pane if m.rail.pane != null and Scroller.can_scroll(m.rail.pane) else null
		elif m.page == "train":
			sc = m.train_page._scroll_at(event.position)
		else:
			sc = Scroller.scroll_at(m.center, event.position)
		if sc == null or not Scroller.can_scroll(sc):
			return false  # (on the train: the next car)
		var notches: float = event.factor if event.factor > 0.0 else 1.0
		m.scroller.wheel(sc, notches if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -notches)
		return true
	if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END]:
		var sc := scroll_target()
		if sc == null or not Scroller.can_scroll(sc):
			return false
		match event.physical_keycode:
			KEY_PAGEUP:
				m.scroller.page(sc, -1.0)
			KEY_PAGEDOWN:
				m.scroller.page(sc, 1.0)
			KEY_HOME:
				m.scroller.edge(sc, false)
			KEY_END:
				m.scroller.edge(sc, true)
		return true
	if event is InputEventJoypadMotion and event.device == Controls.PAD_DEVICE and (event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT):
		var id: int = event.axis
		if not _trig_down.has(id) and event.axis_value >= Controls.TRIGGER_PRESS:
			_trig_down[id] = true
			var sc := scroll_target()
			if sc != null and Scroller.can_scroll(sc):
				m.scroller.page(sc, 1.0 if id == JOY_AXIS_TRIGGER_RIGHT else -1.0)
		elif _trig_down.has(id) and event.axis_value <= Controls.TRIGGER_RELEASE:
			_trig_down.erase(id)
		return true
	return false


## The controller, keyboard or touch took over: the page's prompts change
## to match (rebuilt as it is, the focus kept).
##
## Not while the press that made the switch is still down: a button acts
## when it's let go, and Godot hands the release to the control that took
## the press, so rebuilding the page between the two would lose it (the
## first A, Enter or click after picking up another device did nothing).
## The page is rebuilt once nothing is held, after the press has done its
## work; if that press opened another page, that page was already written
## for the new input and nothing more is built.
func changed() -> void:
	if not _prompts_stale:
		_stale_since = Time.get_ticks_msec()
	_prompts_stale = true
	refresh_prompts()


## The input the prompts follow now (see prompts_for).
func mode() -> Array:
	if m.main == null:
		return []
	return [m.main.touch_active, m.main.pad_active, m.main.pad_ps]


## Notes what goes down and comes up (changed waits for it all to
## be let go).
func track(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.echo:
			return
		var code: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		_down_set("k%d" % code, event.pressed, ["key", code])
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return
		_down_set("m%d" % event.button_index, event.pressed, ["mouse", event.button_index])
	elif event is InputEventJoypadButton:
		_down_set("j%d:%d" % [event.device, event.button_index], event.pressed, ["joy", event.device, event.button_index])
	elif event is InputEventJoypadMotion:
		var id := "a%d:%d" % [event.device, event.axis]
		if absf(event.axis_value) >= 0.5:
			_down_set(id, true, ["axis", event.device, event.axis])
		elif absf(event.axis_value) < 0.35:
			_down_set(id, false, [])
	elif event is InputEventScreenTouch:
		_down_set("t%d" % event.index, event.pressed, ["touch", event.position])


func _down_set(id: String, on: bool, what: Array) -> void:
	if on:
		down[id] = what
	else:
		down.erase(id)


## Something seen going down is still held. (Godot is asked too, so one
## whose release never came, the window losing focus, doesn't count.)
func held() -> bool:
	for id in down.keys():
		var w: Array = down[id]
		var still := true
		match w[0]:
			"key":
				still = Input.is_physical_key_pressed(w[1]) or Input.is_key_pressed(w[1])
			"mouse":
				still = Input.is_mouse_button_pressed(w[1])
			"joy":
				still = Input.is_joy_button_pressed(w[1], w[2])
			"axis":
				still = absf(Input.get_joy_axis(w[1], w[2])) >= 0.35
		if still:
			return true
		down.erase(id)
	return false


## Rebuilds the page for the new prompts, if they changed and nothing is
## held (changed); called again each frame until it's done.
func refresh_prompts() -> void:
	if not _prompts_stale:
		return
	if m.page == "" or m.page == "padsetup" or m.page == "walk" or not m.is_inside_tree() or mode() == prompts_for:
		_prompts_stale = false  # (closed, or the page is already written for it)
		return
	if m._typing():
		return  # (a name being typed: once out of the box)
	if held() and Time.get_ticks_msec() - _stale_since < PROMPTS_WAIT_MS:
		return
	_prompts_stale = false
	# What has the focus (on the page or the rail), to put it back after.
	var f: Control = m.get_viewport().gui_get_focus_owner()
	var was: Dictionary = Nav.describe(f, m.focusables() + m.rail.buttons) if f != null and m.is_ancestor_of(f) else {}
	var on_rail: bool = f != null and m.rail.buttons.has(f)
	m._quiet = true
	m.open(m.page, m.opened_direct)
	m._quiet = false
	if was.is_empty() or (m.main != null and m.main.touch_active):
		return
	var to: Control = Nav.find(m.rail.buttons, was) if on_rail else Nav.find(m.focusables(), was)
	if to != null:
		_refocus.call_deferred(to, on_rail)  # (after the focus open() puts back)


func _refocus(c: Control, on_rail: bool) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree() or c.is_queued_for_deletion() or not c.is_visible_in_tree():
		return
	if c == m.get_viewport().gui_get_focus_owner():
		return
	m._quiet = true  # (no sound: the focus only goes back where it was)
	if on_rail:
		m._focus_rail(c)
	else:
		c.grab_focus()
	m._quiet = false
