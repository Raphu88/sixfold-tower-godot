extends Control
## Menus: the title screen, the pause menu, the climber screen, the
## inventory, settings, the controls list and the dev tool. Built from
## Godot's own buttons, so mouse, keyboard, controller and touch all work.
## While a menu is open the game is paused.
##
## Esc or P (Start on a controller, Menu on a phone) opens and closes the
## pause menu. Tab (a short press of View, the Climber button on a phone)
## opens the climber screen, and I (d-pad up, the Bag button on a phone) the
## inventory; the same key closes them. Arrow keys, the d-pad or the left
## stick move between buttons; Enter, Space or A presses one; Esc or B goes
## back (and closes the menu from the pause page or a screen opened by key).

const Bonds := preload("res://scripts/bonds.gd")
const Synergies := preload("res://scripts/synergies.gd")
const ProfileScript := preload("res://scripts/profile.gd")
const MarkUse := preload("res://scripts/mark_use.gd")  # (marks grow by use: how deep a mark feels)
const Strain := preload("res://scripts/strain.gd")  # (the one strain ladder: a mark's or Node's strain in words)
const Towers := preload("res://scripts/towers.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TitleScript := preload("res://scripts/title.gd")
const OpeningScript := preload("res://scripts/opening.gd")  # (the opening's six illustrated screens, under the "intro" page)
const CityWalk := preload("res://scripts/city_walk.gd")  # (the walk to court: the "home" and "walk" pages)
const Gear := preload("res://scripts/gear.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Items := preload("res://scripts/items.gd")
const Controls := preload("res://scripts/controls.gd")
const SecretPage := preload("res://scripts/secret_page.gd")
const StorageView := preload("res://scripts/storage_view.gd")
const UI := preload("res://scripts/ui.gd")
const Essence := preload("res://scripts/essence.gd")
const Entity := preload("res://scripts/entity.gd")
const Guide := preload("res://scripts/guide.gd")
const Train := preload("res://scripts/train.gd")
const TrainPage := preload("res://scripts/train_page.gd")
const TrainView := preload("res://scripts/train_view.gd")
const Secret := preload("res://scripts/secret.gd")
const Appearance := preload("res://scripts/appearance.gd")
const AppearancePage := preload("res://scripts/appearance_page.gd")
const Makers := preload("res://scripts/makers.gd")
const Unbound := preload("res://scripts/unbound.gd")
const TechniquePage := preload("res://scripts/technique_page.gd")
const TechTab := preload("res://scripts/technique_tab.gd")  # (the Unbound's Techniques tab on the climber screen)
const BodyMove := preload("res://scripts/body_move.gd")  # (the Unbound: moving essence on the Body tab)
const ClimbersPage := preload("res://scripts/climbers_page.gd")
const Slots := preload("res://scripts/slots.gd")
const StartPages := preload("res://scripts/start_pages.gd")  # (a new climber's start: the intro, the name, the questionnaire)
const Court := preload("res://scripts/court.gd")  # (the Noble's court: where a new climber asks for the Grace)
const CourtView := preload("res://scripts/court_view.gd")  # (the court drawn behind its pages)
## The pages of a new climber's start that stand in the Noble's court (court_view.gd behind them).
const COURT_PAGES := ["court", "create_name", "create", "quiz"]
const NewStart := preload("res://scripts/new_start.gd")
const Pronouns := preload("res://scripts/pronouns.gd")
const RailScript := preload("res://scripts/rail.gd")
const Nav := preload("res://scripts/nav.gd")
const Reflow := preload("res://scripts/reflow.gd")
const Particles := preload("res://scripts/particles.gd")
const CombatData := preload("res://scripts/combat.gd")
const Abilities := preload("res://scripts/abilities.gd")
const Book := preload("res://scripts/book.gd")
const PourPage := preload("res://scripts/pour_page.gd")
const ArrangeUI := preload("res://scripts/arrange_ui.gd")
const TreeView := preload("res://scripts/tree_view.gd")
const StationPage := preload("res://scripts/station_page.gd")
const StationView := preload("res://scripts/station_view.gd")
const Stations := preload("res://scripts/stations.gd")
const EntityHelper := preload("res://scripts/entity_helper.gd")
const EntityTalk := preload("res://scripts/entity_talk.gd")
const EntityHelp := preload("res://scripts/entity_help.gd")
const Bestiary := preload("res://scripts/bestiary.gd")
const Charms := preload("res://scripts/charms.gd")
const Offhand := preload("res://scripts/offhand.gd")  # (the off-hand slot: offhand.gd)
const ItemPool := preload("res://scripts/item_pool.gd")  # (every essence item's own pool: filtering essence in)
const Scroller := preload("res://scripts/scroller.gd")  # (every page's scrolling: the wheel, a finger's drag and flick, page jumps, keeping the scroll)
const ConfirmPop := preload("res://scripts/confirm_pop.gd")  # (the pop-up that asks before something big: ask)
const PressFlash := preload("res://scripts/press_flash.gd")  # (the flash on a button when something is bought, sold or chosen: feedback)

static var GOLD: Color:  # (UI.GOLD, read each time: the Data editor can change it)
	get: return UI.GOLD
static var TEXT: Color:  # (UI.TEXT, read each time: the Data editor can change it)
	get: return UI.TEXT
static var DIM: Color:  # (UI.DIM, read each time: the Data editor can change it)
	get: return UI.DIM
static var FAINT: Color:  # (UI.FAINT, read each time: the Data editor can change it)
	get: return UI.FAINT
const SETTINGS_PATH := "user://sixfold.cfg"

## How wide each page's panel is (it shrinks to fit a small screen).
const WIDTHS := {"pause": 440.0, "settings": 660.0, "controls": 660.0, "library": 760.0,
	"dev": 660.0, "data": 860.0, "climber": 800.0, "inventory": 800.0, "mark": 800.0, "train": 860.0,
	"create": 960.0, "appearance": 960.0, "climbers": 860.0, "loadout": 980.0, "stash": 980.0, "station": 920.0,
	"talk": 620.0, "pour": 860.0}
## The climber screen is the book (book.gd): its sections, [id, name], each
## a ribbon. Abilities (abilities.gd) comes first: what you can cast and
## how; the Tree (tree_view.gd) is the body map, where you choose how you
## grow; Marks is the body and each mark's growth ("Body" for the Unbound,
## who carry no marks).
## (The Entity's Archive is the Library now: its own page, and a car on the train.)
const CLIMBER_TABS := [["abilities", "Abilities"], ["tree", "Tree"], ["marks", "Marks"], ["essence", "Essence"], ["record", "Record"], ["deeds", "Deeds"]]
const UNBOUND_MARKS_TAB := "Body"
## The Unbound's tabs: their Nodes (Body), their Techniques (with what the
## Abilities tab shows a marked climber), their Essence (aura, core essence,
## crystals); then the Tree, Record and Deeds as for everyone. (No Abilities
## and no Marks: they carry no marks.)
const UNBOUND_TABS := [["marks", "Body"], ["techniques", "Techniques"], ["essence", "Essence"], ["tree", "Tree"], ["record", "Record"], ["deeds", "Deeds"]]
## The words on the Unbound's Essence tab (_unbound_essence).
static var UNBOUND_ESSENCE := {
	"aura": "Your Aura",
	"no_path": "No aura yet: it comes with a path (Making or Unmaking), from the Makers.",
	"core": "Core Essence",
	"no_core": "No core essence: it comes with a path.",
	"core_note": "Banked at a stair, half of the %s you carry settles in your body as core essence, a little in every Node. It can't be moved, and it sets your aura.",
	"crystals": "Crystals",
	"crystal": "%d %s",
	"unbanked": "Unbanked This Climb",
	"unbanked_none": "None yet: slain monsters leave essence; bank it at the stair. Boosts spend it.",
	"note": "Your Nodes' sizes and what each holds are on the Body tab. Banked essence that a Node can't hold condenses into crystals, the train's money.",
}
## Settings & Controls: its two tabs (the train's car shows them too).
const SETTINGS_TABS := [["settings", "Settings"], ["controls", "Controls"]]
## Below this screen height (a phone, drawn 1.5x) the pages tighten up to fit.
const COMPACT_H := 600.0

## Settings, kept between sessions (in the settings file, shared by every climber: slots.gd).
## (The share of banked essence that condenses into crystals was once a
## setting, "condense": it's fixed now, essence_flow.gd SPLIT, and an old
## file's value is dropped as it loads.) "train_rail": the train's
## rail as a menu ("menu") or drawn as the train on end ("end"), a dev-tools
## mock-up (rail.gd). "abilities_tab": the climber screen has opened on its
## Abilities tab once (saves from before it start there). "ui_size": the
## Interface size (ui.gd UI_SIZES: a phone's Normal is bigger than it used
## to be; a save from before the setting has none, so it starts on Normal);
## "world_zoom": the camera (ui.gd WORLD_ZOOMS); "hud_scale": the HUD size,
## on top of the interface's. "entity_help": the Entity explains the train's
## buttons as you point at them, or hold them on a phone (entity_helper.gd).
## "store_upgrades": the Outfitter's Car shows his upgrade tree open beside
## the goods (on a wide screen; folded to its sign by default, so there's
## room for the outfitter himself: store_page.gd). "cues": Combat cues, how
## much the fight shows (combat.gd CUES: Full, Clear, Minimal).
static var settings := {"music": 0.8, "sounds": 1.0, "shake": true, "help": false, "ui_size": "normal", "world_zoom": "normal", "hud_scale": "normal", "climber_tab": "abilities", "lighting": "", "effects": "medium",
	"train_rail": "menu", "abilities_tab": false, "entity_help": true, "store_upgrades": false, "cues": "clear"}
static var settings_loaded := false

var main
var page := ""  # "" when closed
var box: VBoxContainer  # the current page's contents
var panel: PanelContainer
var scroll: ScrollContainer
## Below the scroll area: Close/Back on the tall pages, so it's always on screen.
var foot: VBoxContainer
const PINNED_FOOTER := ["climber", "inventory", "mark", "train"]
const FOOT_H := 54.0
var toast := ""
var toast_t := 0.0
## A toast the Entity said on a page (its answer to a choice there): it
## stays on that page until it's sent away (entity_helper.gd send_away), with
## no timer; another page lets it go.
var said_toast := ""
var _said_toast_on := ""
var backdrop: Control  # the title screen's drawing (title.gd), behind the title and its pages
var shade: ColorRect
var opening: Control  # the opening's scenes (opening.gd), behind the "intro" page's words
var walk: Control  # the walk to court (city_walk.gd): the "walk" page, and behind the "home" page's city question
var center: CenterContainer
var fade: Tween
var opened_from_title := false
var opened_direct := false  # the climber screen or inventory, opened by its own key: Back closes
var climber_tab := "abilities"  # the climber screen's tab (remembered between sessions)
var mark_part := ""  # the body part the mark detail page shows
var focus_part := ""  # back on the Marks tab: the card to focus
var inv_sel := ""  # the inventory slot whose details show ("gear:melee", "item:draught", ...)
var inv_view := "worn"  # the inventory's doll: what you wear ("worn") or your "heirlooms"
var details: VBoxContainer  # the inventory's details pane
var archive_open := ""  # the Archive entry shown open (a tip id)
var library_tab := "archive"  # the Library page's tab: the Archive or the Bestiary
var bestiary_open := ""  # the Bestiary entry shown open (a monster kind)
var library_shelf := ""  # the Library car: the shelf (an Archive group) on the lectern
var settings_tab := "settings"  # Settings & Controls: its tab
# The train (train_view.gd draws its cars; train_page.gd puts their things in them).
var train_view: Control
var train_page  # builds the train's cars (train_page.gd)
## Your car's gear screens on the train: the Loadout and the stash
## (loadout_page.gd, stash_page.gd: pages of their own, built there).
var loadout_page = preload("res://scripts/loadout_page.gd").new(self)
var stash_page = preload("res://scripts/stash_page.gd").new(self)
## Crystals and tinctures: eating crystals, drinking tinctures (pour_page.gd, essence_flow.gd).
var pour_page = preload("res://scripts/pour_page.gd").new(self)
var train_car := Train.HOME  # the car you're in
var train_sel := {}  # car -> the slot whose card shows there
var train_store := "shop"  # the store car: its shelves ("shop") or selling ("sell")
var train_bench := "brew"  # the workshop car's counter (bench.gd)
var train_tower := ""  # the engine: the tower chosen for the next climb
var train_say := ""  # the outfitter's (or the Entity's) answer to the last choice
var train_board := "towers"  # the engine's destination board: "towers" or "stations"
# A station between towers (station_page.gd builds its page, station_view.gd
# draws it behind): while you're at one, the rail lists its stops.
var station_page
var station_view: Control
var court_view: Control  # the Noble's court (court_view.gd), behind a new climber's start
var tour  # the Entity's tours of the station and the train (tour.gd)
# The appearance editor (appearance_page.gd): "create" for a new climber,
# "appearance" later; where Back from "appearance" goes ("climber", else the usual).
var look_page
var look_from := ""
# Dev tools -> Edit game data (data_page.gd): the Data editor, kept so its
# tab, section and search stay put while its page is rebuilt.
var data_page = preload("res://scripts/data_page.gd").new(self)
## The Entity on the train (entity_helper.gd: its sphere, which explains the
## button you point at), and talking with it (entity_talk.gd, the "talk"
## page). `talk_from`: the page the talk was opened from ("" from play).
var helper
var talk = EntityTalk.new()
var talk_from := ""
# The left rail (rail.gd) the in-game pages share: who you are, the pages,
# Start over and Exit. RAIL_PAGES show it; RAIL_ROOTS are the pages it
# opens (the others are pages within them: a mark, controller setup, the
# Start over question).
var rail
const RAIL_PAGES := ["pause", "climber", "mark", "inventory", "library", "settings", "padsetup", "controls", "dev", "data", "train", "loadout", "stash", "station"]
const RAIL_ROOTS := ["pause", "climber", "inventory", "library", "settings", "controls", "dev", "loadout", "stash"]
var nav_keys := false  # the last thing pressed was a key or the controller (not a click or tap)
var _rail_focus := false  # after building the page, put the focus back on the rail
var _focus_now: Control = null  # what has the keys' focus (to tell a step onto the rail from the page)
var _rail_grab := false  # the menu itself is moving the focus onto the rail
var _rail_refused := false  # a step from the page onto the rail, other than Left, was turned back
# Navigation (nav.gd): the menu moves the focus itself, so keys, the d-pad
# and the stick step and repeat alike.
var rep := Nav.Repeat.new()
var _left_from := {}  # page -> what had the focus when you left it (back returns there)
var _returning := false  # the page opening is a step back (its focus is put back)
var _want_focus := {}  # the page being built: focus this (nav.gd describe), e.g. the new tab
var _back_frame := -1  # Esc or B was used up this frame (leaving a text box)
var _back_click := false  # a right-click (or the mouse's back button) is down: back on its release
var _hovering := false  # the mouse is moving the focus (no sound, no preview)
var _quiet := false  # rebuilding the page as it is (the prompts changed): no fade, sound or scroll
var _prompts_for := []  # the input the page's prompts were written for: [touch, controller, PlayStation]
var _prompts_stale := false  # another input took over: the page is rebuilt once nothing is held
var _stale_since := 0  # when (msec) it went stale
var _down := {}  # keys, buttons, sticks and fingers seen going down and not yet up (_track)
## A press held longer than this doesn't hold the new prompts back (a stick
## that drifts past its deadzone would otherwise keep them for ever).
const PROMPTS_WAIT_MS := 2000
var inv_armed := ""  # the slot pressed once (an item's second press uses it)
## Scrolling (scroller.gd): the wheel, a finger's drag and flick, page jumps,
## the right stick; and keeping each page's scroll when it's built again.
var scroller = Scroller.new()
## The pop-up that asks before something big (confirm_pop.gd, ask).
var pop: Control
## The flash on what was just bought, sold or chosen (press_flash.gd, feedback).
var flash: Control
var _built_view := ""  # the page (and tab) last built (_view_key): built again as it was, its scroll stays
var _press_ms := -100000
var _press_rect := Rect2()  # the button that click or tap pressed
var _fb_rect := Rect2()  # (Confirm in the pop-up: the button that opened it)
var _fb_frame := -1  # the frame feedback played its sound (the page built after it is quiet)
var _touch_stopped := false  # the finger down now stopped a glide (it presses nothing)
var _trig_down := {}  # LT / RT held (a page jump each press)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = _make_theme()
	backdrop = TitleScript.new()
	backdrop.hide()
	add_child(backdrop)
	train_view = TrainView.new()
	train_view.hide()
	add_child(train_view)
	train_page = TrainPage.new(self)
	station_view = StationView.new()
	station_view.hide()
	add_child(station_view)
	station_page = StationPage.new(self)
	court_view = CourtView.new()
	court_view.hide()
	add_child(court_view)
	opening = OpeningScript.new()
	opening.main = main
	opening.hide()
	opening.tapped.connect(func(): StartPages.tap_scene(self))  # (a click on the picture: the next screen)
	add_child(opening)
	walk = CityWalk.new()
	walk.main = main
	walk.hide()
	walk.finished.connect(func(): StartPages.walk_done(self))  # (a walk done: on with the story; through the gates: the court)
	walk.skipped.connect(func(): StartPages.end_walk(self))
	walk.went_back.connect(func(): StartPages.back(self))  # (the picture before)
	add_child(walk)
	tour = load("res://scripts/tour.gd").new(self)
	look_page = AppearancePage.new(self, func(b, lk): BodyView._figure(b, lk))
	shade = ColorRect.new()
	shade.color = UI.SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	rail = RailScript.new()
	rail.menu = self
	rail.hide()
	add_child(rail)
	center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_TOP_LEFT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	helper = EntityHelper.new()  # (over the page and the rail)
	helper.menu = self
	add_child(helper)
	flash = PressFlash.new()  # (over the page, the train and the rail)
	add_child(flash)
	pop = ConfirmPop.new()  # (over everything; in the tree only while it asks: ask)
	pop.menu = self
	panel = PanelContainer.new()
	center.add_child(panel)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true  # keys and controller: long pages scroll to the focused button
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(scroll)
	foot = VBoxContainer.new()
	col.add_child(foot)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	hide()
	get_viewport().gui_focus_changed.connect(func(_c): if page != "" and main != null and not _hovering and not _quiet: main.sfx("ui_move"))
	get_viewport().gui_focus_changed.connect(_focus_changed)
	load_settings()
	if CLIMBER_TABS.any(func(t): return t[0] == settings["climber_tab"]) or settings["climber_tab"] in [SecretPage.TAB[0], TechTab.TAB_ID]:
		climber_tab = settings["climber_tab"]
	apply_settings()


## A short screen (a phone): pages tighten up so they fit without scrolling.
func compact() -> bool:
	return is_inside_tree() and get_viewport_rect().size.y < COMPACT_H


func is_open() -> bool:
	return page != ""


# --- touch -----------------------------------------------------------------------
# The project doesn't turn touches into mouse clicks (the on-screen controls
# read touches directly), so Godot's buttons never see a tap. The menu reads
# touches itself: a tap presses the button under it, a drag scrolls the page,
# and touching a slider sets it.

var touch_from := Vector2.ZERO
var touch_moved := 0.0
var touch_slider: HSlider = null
var touch_rail := false  # the finger went down on the rail (a drag scrolls the rail)
var _touch_began := false  # the finger down now went down while the menu was open


func _input(event: InputEvent) -> void:
	_track(event)
	if event is InputEventKey or event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		nav_keys = true
	elif event is InputEventMouseButton or event is InputEventScreenTouch or Nav.mouse_moved(event):
		nav_keys = false
	if page == "" or page == "painter" or page == "walk":
		return  # (the room painter reads its own input: painter.gd; the walk to court its own: city_walk.gd)
	# The pop-up asking first (confirm_pop.gd) takes every press while it
	# shows: taps and right-clicks here, clicks on its buttons, the keys in
	# _process (Left / Right, Esc / B); Enter, Space or A press its button.
	if pop.visible:
		if pop.input(event) or Nav.is_dir_event(event):
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and (event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_note_press(event.position)  # (feedback's flash: the button the click let go on)
	if _typing():
		# A text box: Esc or B leave the box, and nothing more.
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			_leave_field()
			_back_frame = Engine.get_process_frames()
			get_viewport().set_input_as_handled()
		return
	# The wheel: the list or page under the pointer moves a good step, eased
	# (scroller.gd); Page Up / Page Down (LT / RT), Home and End jump.
	if _scroll_input(event):
		get_viewport().set_input_as_handled()
		return
	# The Entity on the train: a click or tap on its sphere, a finger held
	# on a button for its explanation (entity_helper.gd).
	if helper != null and helper.input(event):
		get_viewport().set_input_as_handled()
		return
	# The mouse moving over a button moves the focus there.
	if Nav.mouse_moved(event):
		_hover(event.position)
	# A right-click or the mouse's back button: back one level (on release,
	# so the press doesn't reach the game as a parry once the menu closes).
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_XBUTTON1):
		if event.pressed:
			_back_click = true
		elif _back_click:
			_back_click = false
			go_back()
		get_viewport().set_input_as_handled()
		return
	# The arrows, the d-pad and the stick: the menu moves the focus itself
	# (_process, nav.gd), so they step and repeat alike.
	if Nav.is_dir_event(event):
		if main != null and main.pad != null:
			main.pad._input(event)  # (it still notices which device is in use)
		get_viewport().set_input_as_handled()
		return
	# Q and E (LB and RB): the climber screen's tabs, or the next mark.
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E):
		if _cycle(1 if event.physical_keycode == KEY_E else -1):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and event.device == Controls.PAD_DEVICE and (event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		if _cycle(1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1):
			get_viewport().set_input_as_handled()
		return
	# The train: swipes, drags and the wheel move along it (train_page.gd; Left / Right: _nav).
	if page == "train":
		if train_page.input(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		if event.pressed:
			touch_from = event.position
			touch_moved = 0.0
			_touch_stopped = scroller.touch_down()  # (a touch while the page glides only stops it)
			_swipe = Vector2.ZERO
			touch_rail = rail.visible and rail.get_global_rect().has_point(event.position)
			_touch_began = true
			touch_slider = _control_at(event.position, "HSlider")
			if touch_slider != null:
				_slide_to(touch_slider, event.position)
		else:
			if touch_slider == null and touch_moved < Scroller.DRAG and _touch_began and not _touch_stopped:
				_tap(event.position)  # (not the lift of a press that opened the menu: the Climber button's, say)
			elif _is_swipe() and _touch_began:
				_cycle(-1 if _swipe.x > 0.0 else 1)  # (the book: a swipe turns the page)
			elif touch_moved >= Scroller.DRAG:
				scroller.release()  # (a flick carries on)
			touch_slider = null
			_touch_began = false
			# A phone: switch to the bigger phone layout (after the tap, so the
			# button doesn't move under the finger).
			if main != null and main.touch != null and not main.touch.active:
				main.touch._set_active(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index != 0:
			return
		touch_moved = maxf(touch_moved + event.relative.length(), (event.position - touch_from).length())
		_swipe = event.position - touch_from
		if touch_slider != null:
			_slide_to(touch_slider, event.position)
		elif touch_moved >= Scroller.DRAG and touch_rail and rail.pane != null:
			scroller.drag(rail.pane, event.relative.y)  # (a rail too tall for a short screen)
		elif touch_moved >= Scroller.DRAG and not (page == "climber" and absf(_swipe.x) > absf(_swipe.y)):
			scroller.drag(_drag_target(touch_from), event.relative.y)  # (the page follows the finger)
		get_viewport().set_input_as_handled()


## The book (the climber page): a finger gone far enough across, mostly
## sideways, off the rail, turns a page.
var _swipe := Vector2.ZERO


func _is_swipe() -> bool:
	return page == "climber" and not touch_rail and touch_slider == null and absf(_swipe.x) >= Book.SWIPE and absf(_swipe.x) > absf(_swipe.y) * 1.6


## The topmost visible control of a class under a point, or null.
func _control_at(pos: Vector2, cls: String) -> Control:
	var found: Control = null
	for c in box.find_children("*", cls, true, false):
		var ctl: Control = c
		if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos) and scroll.get_global_rect().has_point(pos):
			found = ctl
	for c in foot.find_children("*", cls, true, false):
		var ctl: Control = c
		if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos):
			found = ctl
	if rail.visible:
		for c in rail.find_children("*", cls, true, false):
			var ctl: Control = c
			if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos):
				found = ctl
	return found


func _tap(pos: Vector2) -> void:
	var b = _control_at(pos, "BaseButton")
	if b == null and _control_at(pos, "LineEdit") != null and page in ["create", "appearance"]:
		look_page.edit_name()  # (the appearance page's name)
		return
	if b == null and _control_at(pos, "LineEdit") != null and page == "create_name":
		StartPages.edit_name(self)  # (a new climber's name)
		return
	if b == null and page == "data":
		var field: Control = _control_at(pos, "LineEdit")
		if field == null:
			field = _control_at(pos, "TextEdit")
		if field != null:
			data_page.tap_field(field)  # (a text box in the Data editor)
			return
	if b == null and page == "intro":
		StartPages.tap_scene(self)  # (a tap on the opening's picture: the next screen)
		return
	if b == null or b.disabled:
		return
	_note_press(pos, b)
	if b.has_method("tap_at"):
		b.tap_at(pos)  # (an option row: its arrows and swatches)
	elif b.toggle_mode:
		b.button_pressed = not b.button_pressed  # (emits toggled)
	else:
		b.pressed.emit()


func _slide_to(sl: HSlider, pos: Vector2) -> void:
	var r := sl.get_global_rect()
	var k := clampf((pos.x - r.position.x) / maxf(r.size.x, 1.0), 0.0, 1.0)
	sl.value = sl.min_value + k * (sl.max_value - sl.min_value)


# --- keys ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	toast_t -= delta
	if toast_t <= 0.0 and toast != "":
		toast = ""
	_refresh_prompts()
	if page == "painter" or page == "walk":
		return  # (the room painter reads its own keys: painter.gd; the walk to court, city_walk.gd)
	scroller.update(delta)
	if pop.visible:
		# The pop-up asking first: Esc or B cancel; the arrows move between its two buttons.
		if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause"):
			pop.cancel()
		elif is_inside_tree():
			rep.update()
			for a in Nav.DIRS:
				if rep.pulse(a):
					pop.step()
		_layout()
		return
	if _typing():
		# Typing a name: the keys are letters, not shortcuts (Esc leaves the field: _input).
		_layout()
		return
	var used := Engine.get_process_frames() == _back_frame  # (Esc or B just left a text box)
	if page in ["create", "intro", "home", "create_name", "quiz", "court"]:
		# A new climber's start (start_pages.gd): Esc or B step back, no other shortcuts.
		if (Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_cancel")) and not used:
			go_back()
	elif Input.is_action_just_pressed("pause"):
		if page == "":
			# (once the Regard or the victory screen has played, Start moves on instead)
			if _can_open():
				open("pause")
		elif page != "title" and not used:
			go_back()
	elif page != "" and page != "title" and Input.is_action_just_pressed("ui_cancel"):
		if not used:
			go_back()  # Esc or B (Esc is also "pause", handled above)
	else:
		for which in ["climber", "inventory"]:
			if Input.is_action_just_pressed(which):
				toggle(which)
				break
	_update_peek()
	if page == "mark":
		# The detail page's text isn't focusable: up and down scroll it.
		var v := Input.get_axis("ui_up", "ui_down")
		if absf(v) > 0.2:
			scroller.nudge(scroll, v * Nav.SCROLL_SPEED * delta)
	# The right stick scrolls the page (on the train, what the focus is in,
	# in the car you're in), faster the longer it's held (scroller.gd).
	var rs := Nav.stick_scroll()
	if page != "" and absf(rs) > 0.2:
		scroller.stick(_scroll_target(), rs, delta)
	else:
		scroller.stick(null, 0.0, delta)
	# The arrows, the d-pad and the stick: a step per press, repeating while held.
	if page != "" and is_inside_tree():
		rep.update()
		for a in Nav.DIRS:
			if rep.pulse(a):
				_nav(a)
	_layout()


# --- peeking at the Abilities page --------------------------------------------------
# Tab (or the phone's Climber button) opens the climber screen as before;
# held a moment longer it shows the Abilities tab, and letting go returns to
# the game. (A controller's View is the climber screen on a short press and
# restart on a long one, so it doesn't peek.)

## How long Tab or the Climber button is held before it peeks.
const PEEK_MS := 400
var _peek_at := -1  # when the press that opened the climber screen began (msec), or -1
var _peek_down := ""  # what's held: the key (Tab) or the finger on the Climber button (a _down id)
var peeking := false  # held: showing Abilities until it's let go
var _peek_prev := ""  # the tab to go back to after a peek


func _arm_peek() -> void:
	_peek_at = -1
	peeking = false
	if main == null or main.pad_active:
		return
	# (What opened it is still down: the menu notes presses itself, _track,
	# since opening a page lets go of the game's actions.)
	_peek_down = ""
	if main.touch_active and main.touch != null:
		# The finger that pressed the Climber button (still down, or it was a tap).
		var cb: Dictionary = {}
		for b in main.touch.buttons:
			if b["id"] == "climber":
				cb = b
		for id in _down.keys():
			var w: Array = _down[id]
			if w.size() > 1 and w[0] == "touch" and not cb.is_empty() and w[1].distance_to(cb["c"]) <= float(cb["r"]) + 16.0:
				_peek_down = id
	else:
		for ev in InputMap.action_get_events("climber"):
			if ev is InputEventKey:
				var code: int = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
				if _down.has("k%d" % code):
					_peek_down = "k%d" % code
	if _peek_down == "":
		return
	_peek_at = Time.get_ticks_msec()


func _peek_held() -> bool:
	return _down.has(_peek_down)


func _update_peek() -> void:
	if _peek_at < 0:
		return
	if page != "climber":
		_peek_at = -1
		peeking = false
		return
	if not _peek_held():
		_peek_at = -1
		if peeking:
			peeking = false
			if _peek_prev != "":
				climber_tab = _peek_prev
			close()  # (let go: back to the game)
		return
	if not peeking and Time.get_ticks_msec() - _peek_at >= PEEK_MS:
		peeking = true
		_peek_prev = climber_tab
		if climber_tab != abilities_tab():
			_quiet = true
			open("abilities", true)
			_quiet = false


## A name is being typed (the appearance page's name field has the keys).
func _typing() -> bool:
	return page != "" and is_inside_tree() and _is_text_box(get_viewport().gui_get_focus_owner())


## A box the keys type into (a name, or the Data editor's words).
static func _is_text_box(c: Control) -> bool:
	return c is LineEdit or c is TextEdit


## Q/E or LB/RB: the next climber tab, or the next mark on the detail page.
## True if it did something.
func _cycle(by: int) -> bool:
	if page == "train":
		return train_page.cycle(by)
	if page == "station":
		return station_page.cycle(by)
	if page == "data":
		data_page.cycle(by)  # (the Data editor's tabs)
		return true
	if page == "create" or page == "appearance":
		look_page.turn(by)  # the preview turns
		return true
	if page == "climber":
		var ids: Array = climber_tabs().map(func(t): return t[0])
		var id: String = ids[(ids.find(climber_tab) + by + ids.size()) % ids.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": id}  # (the focus follows onto the new tab)
		_set_climber_tab(id)
		return true
	if page == "library":
		var lids: Array = library_tabs().map(func(t): return t[0])
		var lid: String = lids[(lids.find(library_tab) + by + lids.size()) % lids.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": lid}
		_set_library_tab(lid)
		return true
	if page == "settings":
		var sids: Array = SETTINGS_TABS.map(func(t): return t[0])
		var sid: String = sids[(sids.find(settings_tab) + by + sids.size()) % sids.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": sid}
		_set_settings_tab(sid)
		return true
	if page == "loadout" or page == "stash":
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": "stash" if page == "loadout" else "loadout"}
		loadout_page.cycle(by)
		return true
	if page == "inventory":
		var views := ["worn", "pack", "heirlooms"]
		var v: String = views[(views.find(inv_view) + by + views.size()) % views.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "view", "value": v}
		_inv_view(v)
		return true
	if page == "mark":
		var order := mark_order()
		open_mark(order[(order.find(mark_part) + by + order.size()) % order.size()])
		return true
	return false


## Tab and I: open the climber screen or the inventory, or close it again.
func toggle(which: String) -> void:
	if which == "inventory" and _on_train():
		# On the train, I (the Bag) opens your car: your heirlooms and chest.
		if page == "train" and train_car == Train.HOME:
			return
		if page == "train":
			train_page.go_to(train_page._index(Train.HOME))
		elif page == "" or page == "climber" or page == "inventory":
			train_car = Train.HOME
			open("train")
		return
	if page in ["create", "intro", "home", "walk", "create_name", "quiz", "court"]:
		return
	if page == which or (page == "mark" and which == "climber"):
		if opened_from_title:
			open("title")
		else:
			close()
	elif page == "":
		if _can_open() and not (main != null and main.overlay_showing()):
			open(which, true)
			if which == "climber":
				_arm_peek()
	elif page != "title":
		open(which, opened_direct)


func _can_open() -> bool:
	return main == null or not (main.overlay_done() or main.overlay_closed_frame == Engine.get_process_frames() or (main.portals != null and main.portals.map_open()))


## Esc, B or the Back button: back a page, or out of the menu.
func go_back() -> void:
	if pop.visible:
		pop.cancel()  # (the pop-up asking first: Cancel)
		return
	if page == "talk":
		leave_talk()
		return
	# In a slot's card: back to the slot (in a car on the train too).
	var on: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if on != null and details != null and is_instance_valid(details) and details.is_ancestor_of(on):
		var s := _slot_control(inv_sel)
		if s != null:
			if main != null: main.sfx("ui_back")
			s.grab_focus()
			return
	if page == "train":
		train_page.back()  # (from inside a car, back to the rail; on the rail, nothing)
		return
	if page == "station":
		station_page.back()  # (from the card to its tile, from the page to the rail, from the rail back to the train)
		return
	if main != null and page != "": main.sfx("ui_back")
	_returning = true  # (the page you go back to puts the focus back where it was)
	_go_back()
	_returning = false


func _go_back() -> void:
	if page in RAIL_ROOTS and rail_showing() and _on_train():
		# On the train: back to the car you were on, in one press, the focus
		# on the rail's light (a page opened from the car's own furniture:
		# back onto that furniture).
		var item := rail_item()
		var direct := opened_direct
		if opened_direct:
			_want_focus = _left_from.get("train", {})
		else:
			_rail_focus = true
		close()
		if not direct and item in ["climber", "dev"] and not (main != null and main.touch_active):
			_focus_rail.call_deferred(rail.button(item))  # (back onto who you are, or Dev Tools: the item that opened it)
		return
	if page in RAIL_ROOTS and rail_showing():
		# In a page: back to the rail. On the rail (or a page opened by its
		# own key, or on a phone): close.
		var f := get_viewport().gui_get_focus_owner()
		if opened_direct or f == null or rail.has_focus_inside() or (main != null and main.touch_active):
			close()
		else:
			rail.focus_current()
		return
	if page == "padsetup":
		if _on_train() and not opened_from_title:
			train_car = "settings"  # (back to the Settings & Controls car)
			_want_focus = {"meta": "setting", "value": "padsetup"}
			open("train")
		else:
			open("settings")
	elif page == "data":
		data_page.leave()  # (saves what isn't saved yet)
		open("dev")
	elif page == "mark":
		focus_part = mark_part
		open("climber", opened_direct)
	elif page == "create":
		open("create_name")  # (back a step: the name; Next is the way on)
	elif page in ["intro", "home", "walk", "create_name", "quiz", "court"]:
		StartPages.back(self)  # (a new climber's start: back a step)
	elif page == "pour":
		pour_page.back()
	elif page == "appearance" and look_from == "climber":
		open("climber", opened_direct)
	elif page == "pause" or page == "":
		close()
	elif page != "title":
		var to := _back_page()
		if to == "":
			close()
		else:
			open(to)


## Where Back goes from this page: the title, the pause menu, or out ("").
func _back_page() -> String:
	if opened_from_title:
		return "title"
	if at_station():
		return "station"
	if _on_train():
		return "train"
	if opened_direct:
		return ""
	return "pause"


## Keeps the panel inside the screen (phones draw everything bigger). On the
## title the buttons sit in the column under the name, left of the tower.
func _layout() -> void:
	var s := get_viewport_rect().size
	if page == "title":
		backdrop.menu_h = _wanted_height()
		var r: Rect2 = backdrop.menu_rect(s)
		center.position = r.position
		center.size = r.size
		scroll.custom_minimum_size = Vector2(minf(300.0, r.size.x - 40.0), minf(_wanted_height(), r.size.y))
	elif page == "intro" or page == "court" or page == "home" or page == "walk":
		# The opening, the city question and the court: the words along the
		# bottom, the scene above (opening.gd, city_walk.gd, court_view.gd).
		var edge := 6.0 if compact() else 22.0
		var w := minf(800.0, s.x - 16.0)
		if box.get_combined_minimum_size().x > w + 0.5:
			Reflow.fit(box, w, s.y * 0.7)
		var h := minf(_wanted_height(), s.y * 0.7)
		scroll.custom_minimum_size = Vector2(w, h)
		center.position = Vector2(0, s.y - h - edge)
		center.size = Vector2(s.x, h)
		if page == "intro":
			opening.text_top = center.position.y - (4.0 if compact() else 10.0)
		elif court_view.stage != center.position.y - (4.0 if compact() else 10.0):
			court_view.stage = center.position.y - (4.0 if compact() else 10.0)
			court_view.queue_redraw()
	elif page != "":
		# The rail down the left (in-game pages); the page sits in the rest.
		var rw := 0.0
		if rail.visible:
			rw = RailScript.width_for(compact())
			rail.position = Vector2.ZERO
			rail.size = Vector2(rw, s.y)
		center.position = Vector2(rw, 0)
		center.size = Vector2(s.x - rw, s.y)
		var edge := 12.0 if compact() else 32.0  # space kept around the panel
		var pad := 24.0 if compact() else 44.0  # the panel's own margins
		var w := minf(float(WIDTHS.get(page, 560.0)), s.x - rw - edge - pad)
		w = ArrangeUI.panel_width(self, w, s.x - rw - edge - pad)  # (Arrange mode: the panel made wider or narrower)
		# A narrow screen (a phone at a big Interface size): rows too wide
		# for it wrap, grids lose columns (reflow.gd); the page scrolls.
		if box.get_combined_minimum_size().x > w + 0.5:
			Reflow.fit(box, w, s.y - edge - pad)
		if foot.get_combined_minimum_size().x > w + 0.5:
			Reflow.fit(foot, w, s.y - edge - pad)
		var h := minf(_wanted_height(), s.y - edge - pad)
		if page in PINNED_FOOTER:
			# The same size on every tab (Close or Back below, if there is one).
			var fh := maxf(FOOT_H, foot.get_combined_minimum_size().y + 6.0) if foot.get_child_count() > 0 else 0.0
			h = minf(maxf(_wanted_height(), 520.0 - fh), s.y - edge - pad - fh)
		scroll.custom_minimum_size = Vector2(w, h)
		panel.pivot_offset = panel.size * 0.5
	if court_view.visible:
		# The court's throne stands beside the panel when there's room (court_view.gd).
		var pr: Rect2 = panel.get_global_rect() if page != "court" else Rect2()
		if not pr.is_equal_approx(court_view.beside):
			court_view.beside = pr
			court_view.queue_redraw()
	ArrangeUI.after_layout(self)  # (what Arrange mode moved, on top: arrange_ui.gd)


## How wide the page's panel is across (view px): its own width (WIDTHS), or
## what the screen has left beside the rail.
func _page_width() -> float:
	var s := get_viewport_rect().size
	var rw: float = RailScript.width_for(compact()) if rail_showing() else 0.0
	return minf(float(WIDTHS.get(page, 560.0)), s.x - rw - (12.0 if compact() else 32.0) - (24.0 if compact() else 44.0))


## Between climbs, on the train (main.gd on_train).
func _on_train() -> bool:
	return main != null and main.on_train


## The rail shows on the in-game pages (not on the title or pages opened from it).
func rail_showing() -> bool:
	return page in RAIL_PAGES and not opened_from_title and main != null and main.profile != null


## The rail's item lit for the page showing.
func rail_item() -> String:
	match page:
		"pause":
			return "resume"
		"climber", "mark":
			return "climber"
		"padsetup", "controls":
			return "settings"  # (controller setup and the controls list live in Settings & Controls)
		"data":
			return "dev"
		"train":
			return train_car  # (the car you're in)
		"station":
			return station_page.stop  # (the stop you're at)
		"loadout", "stash":
			if _on_train():
				return Train.HOME  # (your car's screens: your car lit on the rail)
	return page


## Keys and controller: from the page, only Left steps onto the rail (up
## and down stay in the page, even where the rail is the nearest thing).
func _focus_changed(c: Control) -> void:
	var before := _focus_now
	_focus_now = c
	_rail_refused = false
	if page == "" or not rail.visible or _rail_grab or not nav_keys or c == null or not rail.buttons.has(c):
		return
	if before == null or not is_instance_valid(before) or rail.buttons.has(before) or not before.is_visible_in_tree():
		return
	if Input.is_action_pressed("ui_left"):
		return
	# Up or down found the rail nearer than the page's next thing: go on
	# within the page instead (or stay put at its end).
	_rail_refused = true
	var dir := 1 if Input.is_action_pressed("ui_down") else (-1 if Input.is_action_pressed("ui_up") else 0)
	var to: Control = _next_in_page(before, dir) if dir != 0 else null
	if to == null:
		to = before
	(func(): if is_instance_valid(to) and to.is_visible_in_tree(): to.grab_focus()).call_deferred()


## The page's nearest focusable control above (dir -1) or below (dir 1) one, or null.
func _next_in_page(from: Control, dir: int) -> Control:
	var fr := from.get_global_rect()
	var best: Control = null
	var best_d := INF
	for c in focusables():
		if c == from or not c.is_visible_in_tree() or c.focus_mode == Control.FOCUS_NONE:
			continue
		var r: Rect2 = c.get_global_rect()
		var dy := (r.get_center().y - fr.get_center().y) * dir
		if dy <= 4.0:
			continue
		var d := dy + absf(r.get_center().x - fr.get_center().x) * 2.0
		if d < best_d:
			best_d = d
			best = c
	return best


## Keys and controller moved onto a rail item: show its page as you pass
## (the focus stays on the rail). Clicks and taps press instead.
func rail_focused(id: String) -> void:
	if _rail_refused or _rail_grab:
		return  # (refused, or the menu itself putting the focus back on the rail: no page to show)
	if not nav_keys or page == "" or id == rail_item() or id in ["exit", "quit", "leave_station"]:
		return
	if at_station() and station_page.stop_ids().has(id):
		station_page.stop = id  # (its page shows as you pass; the focus stays on the rail)
		_rail_focus = true
		open("station")
		return
	if RailScript.is_car(id) and _on_train():
		_go_car(id, true)  # (the train slides there; the focus stays on the rail)
		return
	_rail_focus = true
	_rail_go(id, true)


## A rail item pressed (Enter, A, a click or a tap): its page, and into it.
func rail_pressed(id: String) -> void:
	if id == "leave_station":
		leave_station()
		return
	if at_station() and station_page.stop_ids().has(id):
		if page == "station" and id == station_page.stop:
			_focus_page_start()
		else:
			station_page.stop = id
			_rail_focus = false
			open("station")
		return
	if id == rail_item() and id in ["climber", "inventory", "library", "settings", "dev"] and page != "train":
		_focus_page_start()
		return
	if RailScript.is_car(id) and _on_train():
		if page == "train" and id == train_car:
			if nav_keys:
				train_page.enter()  # (Enter or A on the car you're in: into it)
		else:
			_go_car(id, false)
		return
	_rail_focus = false
	_rail_go(id, false)


## On the train: to a car chosen on the rail. From the train the cars slide
## along to it; from a page beside the rail, back to the train, on that car.
## `stay`: the keys' focus stays on the rail (moving along it).
func _go_car(id: String, stay: bool) -> void:
	if page == "train":
		train_page.go_to(train_page._index(id))
		return
	train_car = id
	_rail_focus = stay or nav_keys
	opened_direct = false
	open("train")


func _rail_go(id: String, preview: bool) -> void:
	opened_direct = false
	match id:
		"resume":
			if preview:
				open("pause")
			else:
				close()
		"climber":
			open("abilities")  # (your name on the rail: what you can cast first; the other tabs beside it)
		"library":
			open_archive()
		"inventory":
			open("inventory")
		"settings", "controls", "dev":
			open(id)
		"exit":
			exit_to_title()
		"quit":
			_quit_game()


## Keys and controller: onto the page's starting point (from the rail).
func _focus_page_start() -> void:
	var list := focusables()
	if list.is_empty():
		return
	var i := _first_focus(page, list)
	if i >= 0 and i < list.size():
		list[i].grab_focus()
		if main != null: main.sfx("ui_confirm")


## True while the title screen (or a page opened from it), or the Noble's
## court of a new climber's start, covers the game.
func backdrop_showing() -> bool:
	return is_open() and (backdrop.visible or court_view.visible)


func _wanted_height() -> float:
	return box.get_combined_minimum_size().y + 4.0


## Opens a page (pausing the game) or switches to another page. `direct`:
## opened by its own key (Tab, I), so Back closes it.
func open(which: String, direct := false) -> void:
	if which == "pause" and main != null and main.has_method("trying_room") and main.trying_room():
		which = "painter"  # (trying a room from the painter: the pause key goes back to it)
	if which == "abilities":
		# The Abilities page: the climber screen on its first tab (from play,
		# the train's pages, or a peek); for the Unbound, their Techniques tab.
		climber_tab = abilities_tab()
		which = "climber"
		direct = direct or page == ""
	if which == "inventory" and _on_train():
		which = "loadout"  # (on the train your gear is the Loadout: the pack and stash are the train's)
	var was_closed := page == ""
	# The same page (and tab) built again after a press: every scroll on it
	# stays where it was (scroller.gd keep_from); another page starts at its top.
	var view := _view_key(which)
	var same_view: bool = not was_closed and view == _built_view and is_inside_tree()
	var snap: Dictionary = Scroller.snapshot(self) if same_view else {}
	if not same_view:
		scroller.cancel_keep()
	if pop.visible and which != page:
		pop.close()  # (another page: the question is dropped)
	var switching := (which != page or which == "climber" or which == "mark") and not _quiet  # (a new tab or mark too)
	# What had the focus here, so going back can put it there again (nav.gd).
	if page != "" and which != page and is_inside_tree():
		var lf: Array = focusables()
		_left_from[page] = Nav.describe(get_viewport().gui_get_focus_owner(), lf + rail.buttons)
	var back_to: Dictionary = _left_from.get(which, {}) if _returning and which != "train" and focus_part == "" else {}
	_returning = false
	var want: Dictionary = _want_focus
	_want_focus = {}
	if was_closed:
		Engine.time_scale = 1.0  # (a ring held as the menu opens: the menu's own fades still run)
		rep.reset()
	train_page.was_open = page == "train" and which == "train"  # (a new car slides into view)
	# Rebuilding the same page (a dev button, a toast): keep the focus where it was.
	var keep := -1
	var on_rail: bool = _rail_focus or (which == page and rail.visible and rail.has_focus_inside())
	_rail_focus = false
	if which == page and is_inside_tree():
		keep = focusables().find(get_viewport().gui_get_focus_owner())
	if was_closed:
		opened_from_title = which == "title"
		opened_direct = direct
	elif which == "title":
		opened_from_title = true
		opened_direct = false
	elif which == "pause" or which == "train":
		opened_from_title = false
		opened_direct = false
	page = which
	show()
	mouse_filter = Control.MOUSE_FILTER_STOP
	if fade != null:
		fade.kill()
	if was_closed:
		# A short fade in, the panel easing up to full size.
		modulate.a = 0.0
		panel.scale = Vector2(0.97, 0.97)
		fade = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		fade.tween_property(self, "modulate:a", 1.0, UI.FADE_IN)
		fade.tween_property(panel, "scale", Vector2.ONE, UI.FADE_IN * 1.5)
	elif switching:
		# Another page: a quick fade between them.
		modulate.a = 1.0
		panel.scale = Vector2.ONE
		panel.modulate.a = 0.55
		fade = create_tween()
		fade.tween_property(panel, "modulate:a", 1.0, UI.FADE_IN * 0.8)
	else:
		modulate.a = 1.0
		panel.scale = Vector2.ONE
		panel.modulate.a = 1.0
	# The title's drawing stays behind the pages opened from it.
	backdrop.visible = which == "title" or (opened_from_title and which != "pause" and which != "intro" and which != "home" and which != "walk" and not COURT_PAGES.has(which))
	court_view.visible = COURT_PAGES.has(which)  # (the Noble's court behind a new climber's start: court.gd)
	if court_view.visible:
		Court.sync_view(self, which)
	backdrop.show_name = which == "title"
	# The train is its own page (its cars fill the screen), and stands behind
	# the pages opened from it.
	if which == "train":
		station_page.station = ""  # (back on the train: the station is behind you)
	var stationed := at_station() and not backdrop.visible and not court_view.visible
	train_view.visible = _on_train() and not backdrop.visible and not court_view.visible and not stationed
	station_view.visible = stationed
	if stationed:
		var st := Stations.station(station_page.station)
		station_view.stop = station_page.stop if which == "station" else ""
		station_view.title = String(st.get("name", ""))
		station_view.lamp = st.get("lamp", station_view.lamp)
		station_view.look = st  # (each station's own colours and tower)
		station_view.set_inset(RailScript.width_for(compact()) if rail_showing() else 0.0)
	center.visible = which != "train" and which != "walk"  # (the walk draws its own words: city_walk.gd)
	shade.visible = which != "title" and which != "train" and which != "intro" and which != "court" and which != "home" and which != "walk"  # (the opening, the walk and the court draw their own dark band: opening.gd, city_walk.gd, court_view.gd)
	opening.visible = which == "intro"
	walk.visible = which == "home" or which == "walk"
	if not walk.visible:
		walk.stop()
	shade.color = Color.BLACK if which == "intro" else UI.SHADE  # (the introduction: a black screen, start_pages.gd)
	shade.color.a = 1.0 if which == "intro" else (0.6 if backdrop.visible else (0.4 if court_view.visible else (0.62 if train_view.visible else (0.38 if stationed and which == "station" else (0.62 if stationed else UI.SHADE.a)))))
	if (which == "pause" or which == "train") and was_closed:
		on_rail = true  # (the pause menu starts on the rail, on Resume; the train on its rail, on your car)
	if which == "title" or which == "intro" or which == "court" or which == "home" or which == "walk":
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	elif which == "climber":
		panel.add_theme_stylebox_override("panel", Book.panel_style(compact()))  # (the climber's book)
	elif which == "station":
		panel.add_theme_stylebox_override("panel", TrainPage.brass_box(12.0 if compact() else 22.0, 10.0))  # (walnut and brass, like the train)
	elif compact():
		var st := UI.menu_panel()
		st.set_content_margin_all(12.0)
		panel.add_theme_stylebox_override("panel", st)
	else:
		panel.remove_theme_stylebox_override("panel")
	get_tree().paused = true
	if main != null and main.player != null and is_instance_valid(main.player):
		main.player.cancel_wheels()  # (an open wheel closes, using and casting nothing)
	if main != null and main.touch != null:
		main.touch.release_all()
	if main != null and main.pad != null:
		main.pad.release_all()
	for c in box.get_children() + foot.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	details = null
	if not same_view:
		scroll.scroll_vertical = 0  # (another page, tab or mark starts at its top)
		scroller.stop()
	if main != null and which != "title" and keep < 0 and not _quiet and _fb_frame != Engine.get_process_frames(): main.sfx(("ui_bag" if which == "inventory" else "ui_open") if was_closed else "ui_confirm")
	# (how its lines on the page are sent away, for the device in use: entity.gd says)
	Entity.away_how = String(Entity.TEXT["away_touch"]) if main != null and main.touch_active else \
		((("R3" if main.pad_ps else "RS") if main != null and main.pad_active else String(Entity.TEXT["away_keys"])))
	call("_page_" + which)
	_built_view = view
	_prompts_for = _input_mode()  # (input_changed: written for the input in use)
	var list := focusables()
	var first := _first_focus(which, list) if not list.is_empty() else -1
	focus_part = ""  # (used once: back from a mark's page, on its card)
	rail.visible = rail_showing()
	if rail.visible:
		rail.refresh(rail_item(), _on_train(), compact(), main.touch_active, main.pad_active, main.pad_ps)
		_link_rail(list[first] if first >= 0 else null)
	_layout()
	if same_view:
		scroller.keep_from(self, snap)  # (the scrolls put back, as the new page takes its size)
	ArrangeUI.tag_page(self)  # (what Arrange mode can move on this page)
	# On a phone nothing has the focus (a tap is its own highlight).
	if main != null and main.touch_active:
		if which != "train":
			get_viewport().gui_release_focus()
		return
	# Going back: the focus returns to what opened the page you left.
	if not back_to.is_empty():
		var rb: Control = Nav.find(rail.buttons, back_to) if rail.visible and back_to.get("meta", "") == "rail" else null
		if rb != null:
			_focus_rail.call_deferred(rb)
			return
		var bt: Control = Nav.find(list, back_to) if back_to.get("meta", "") != "rail" else null
		if bt != null:
			keep = list.find(bt)
			on_rail = false
	var wanted: Control = Nav.find(list, want)
	if wanted != null:
		keep = list.find(wanted)
		on_rail = false
	# Keyboard and controller: start on the first button (or slider), or the
	# page's own starting point; or stay on the rail.
	if rail.visible and (on_rail or list.is_empty()):
		rail.focus_current.call_deferred()
		return
	if which == "intro" or which == "court" or which == "home":
		keep = -1  # (each screen of the opening, each step of the court, starts on its Next: _first_focus)
	if not list.is_empty():
		var at: int = keep if keep >= 0 and keep < list.size() else first
		if which == "train":
			# (never onto another slot than the one whose card shows; on a
			# phone, nothing: there's no focus to show)
			if list[at].get_meta("slot", inv_sel) != inv_sel:
				at = first
			if main != null and main.touch_active:
				at = -1
		if at >= 0:
			_focus_later.call_deferred(list[at])


## Right from the rail goes into the page (its starting point).
func _link_rail(target: Control) -> void:
	for b in rail.buttons:
		b.focus_neighbor_right = b.get_path_to(target) if target != null else b.get_path_to(b)


## Where the keys start on a page: the first button, or the page's own
## starting point.
func _first_focus(which: String, list: Array) -> int:
	var first := 0
	if true:
		if which == "climber":
			first = maxi(0, climber_tabs().map(func(t): return t[0]).find(climber_tab))
			if focus_part != "":
				# Back from a mark's page: on its card again.
				first = maxi(first, list.map(func(b): return b.get_meta("part", "")).find(focus_part))
		elif which == "mark":
			first = maxi(0, list.map(func(b): return b.get_meta("back", false)).find(true))
		elif which == "inventory" or which == "loadout" or which == "stash" or which == "pour":
			first = maxi(0, list.map(func(b): return b.get_meta("slot", "")).find(inv_sel))
		elif which == "settings" and settings_tab == "settings":
			first = maxi(0, list.map(func(b): return b is HSlider).find(true))  # (on the music slider)
		elif which == "train":
			first = train_page.first_focus(list)
		elif which == "station":
			first = station_page.first_focus(list)
		elif which == "create" or which == "appearance":
			first = maxi(0, list.find(look_page.first_focus))
		elif which == "intro":
			first = maxi(0, list.map(func(b): return b.has_meta("intro_next")).find(true))  # (Enter or A goes on)
		elif which == "court":
			first = maxi(0, list.map(func(b): return b.has_meta("court_next")).find(true))  # (Enter or A goes on: court.gd)
		elif which == "home":
			first = maxi(0, list.map(func(b): return b.has_meta("court_next")).find(true))  # (on the city chosen before, if any: start_pages.gd)
		elif which == "climbers":
			# (on the current climber's card)
			first = maxi(0, list.map(func(b): return b.get_meta("climber_slot", 0)).find(Slots.current()))
	return first


## Focus a control next frame, if the page it's on is still showing.
func _focus_later(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and not c.is_queued_for_deletion():
		c.grab_focus()


## Focus a rail item without showing its page (going back onto it).
func _focus_rail(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		_rail_grab = true
		b.grab_focus()
		_rail_grab = false


# --- navigation (nav.gd) ------------------------------------------------------

## One step of the arrows, the d-pad or the stick (each press, and each
## repeat while held). The menu moves the focus itself so every page plays
## by the same rules: a slider or an option row takes Left and Right; Left
## from a page lands on the rail's item for the page you're on (never
## another page); Up and Down stay in the page; on the train Left past the
## first thing in a car goes back to the rail, on that car; the title's
## list wraps round.
func _nav(action: String) -> void:
	var side: int = Nav.SIDES[action]
	var by := -1 if action == "ui_up" or action == "ui_left" else 1
	var across := side == SIDE_LEFT or side == SIDE_RIGHT
	var f: Control = get_viewport().gui_get_focus_owner()
	if f == null or not f.is_visible_in_tree() or not is_ancestor_of(f):
		if page == "train" and side == SIDE_RIGHT:
			train_page.enter()  # (nothing focused: Right goes into the car)
			return
		_nav_start()
		return
	if across:
		if f is HSlider and Nav.step_slider(f, by):
			return
		if f.has_method("change") and f.has_method("tap_at"):
			f.change(by)  # (an appearance row: its next choice)
			return
	var n: Control = f.find_valid_focus_neighbor(side)
	if n != null and (n == f or not n.is_visible_in_tree() or n.focus_mode == Control.FOCUS_NONE):
		n = null
	# Left out of a slot's card: back to its slot (not onto another slot).
	if side == SIDE_LEFT and details != null and is_instance_valid(details) and details.is_ancestor_of(f) and (n == null or not details.is_ancestor_of(n)):
		var sl := _slot_control(inv_sel)
		if sl != null:
			sl.grab_focus()
			return
	if page == "train" and not rail.buttons.has(f):
		# In a car: the focus stays in it; Left past its first thing goes back
		# to the rail, on the car you're in (the rail's own neighbours do the
		# rest: up and down along it, Right into the car).
		if n != null and not train_page._in_car(n):
			n = null
		if n == null and side == SIDE_LEFT:
			if main != null: main.sfx("ui_back")
			_focus_rail(rail.button(rail_item()))
			return
	elif rail.visible and page != "train":
		if not rail.buttons.has(f) and n != null and rail.buttons.has(n):
			if side == SIDE_LEFT:
				_focus_rail(rail.button(rail_item()))  # (the page you're on, never another)
				return
			n = _next_in_page(f, by) if not across else null
	if n == null and not across and page == "title":
		var list := focusables()
		if not list.is_empty():
			n = list[list.size() - 1] if by < 0 else list[0]
	if n != null and n != f:
		n.grab_focus()


## Keys or the controller with nothing focused (after a tap, say): start
## on the rail's item for this page, or the page's starting point.
func _nav_start() -> void:
	if rail.visible:
		rail.focus_current()
		return
	var list := focusables()
	if not list.is_empty():
		list[clampi(_first_focus(page, list), 0, list.size() - 1)].grab_focus()


## The controller setup page steps the focus for a controller it records from.
func nav_step(action: String) -> void:
	nav_keys = true
	_nav(action)


## The mouse moved over a button (or slider): it takes the focus, so there's
## one highlight and the keys go on from there. Not while a button is held
## (a drag), on a phone, or away from a text box being typed in.
func _hover(pos: Vector2) -> void:
	if main != null and main.touch_active:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return
	var list: Array = focusables()
	if rail.visible:
		list = rail.buttons + list
	var c := Nav.topmost_at(list, pos)
	var f: Control = get_viewport().gui_get_focus_owner()
	if c == null or c == f or _is_text_box(f):
		return
	_hovering = true
	c.grab_focus()
	_hovering = false


## Esc or B in a text box: out of the box, onto what follows it.
func _leave_field() -> void:
	var f: Control = get_viewport().gui_get_focus_owner()
	if page == "create" or page == "appearance":
		look_page._focus_rows()
		return
	if page == "create_name":
		StartPages.focus_after_name(self)
		return
	var n: Control = f.find_valid_focus_neighbor(SIDE_BOTTOM) if f != null else null
	if n == null or n is LineEdit or not n.is_visible_in_tree():
		var list := focusables()
		n = list[0] if not list.is_empty() else null
	if n != null:
		n.grab_focus()
	elif f != null:
		f.release_focus()


## The slot showing a key, in the inventory or the car you're in.
func _slot_control(key: String) -> Control:
	var root: Node = train_page.slot_root() if page == "train" else box
	for c in root.find_children("*", "BaseButton", true, false):
		if c.get_meta("slot", "") == key and c.is_visible_in_tree():
			return c
	return null


## Onto the first button of the card showing (a slot was pressed).
func _focus_card() -> void:
	if details == null or not is_instance_valid(details):
		return
	var first: Control = null
	for b in details.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.focus_mode == Control.FOCUS_NONE:
			continue
		if not b.disabled:
			b.grab_focus()
			return
		if first == null:
			first = b
	if first != null:
		first.grab_focus()


## What the right stick scrolls: the page, or on the train the car's card.
func _scroll_target() -> ScrollContainer:
	if page == "train":
		# What the focus is in (the store's list, a card, the car's pane), else the card, else the pane.
		var f: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		var p: Node = f.get_parent() if f != null and train_page._in_car(f) else null
		while p != null and p != train_view:
			if p is ScrollContainer and Scroller.can_scroll(p):
				return p
			p = p.get_parent()
		var sc = train_page.card_scrolls.get(train_car)
		if sc != null and is_instance_valid(sc) and Scroller.can_scroll(sc):
			return sc
		var pane = train_page.car_scrolls.get(train_car)
		if pane != null and is_instance_valid(pane) and Scroller.can_scroll(pane):
			return pane
		return sc if sc != null and is_instance_valid(sc) else null
	return scroll


## The page or list under a point that a finger drags (the deepest that can
## scroll), else the page.
func _drag_target(at: Vector2) -> ScrollContainer:
	var sc := Scroller.scroll_at(center, at)
	return sc if sc != null else scroll


## The wheel over a scroll (the deepest under the pointer that can move),
## Page Up / Page Down, Home / End, and LT / RT. True if it was used.
func _scroll_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var sc: ScrollContainer = null
		if rail.visible and rail.get_global_rect().has_point(event.position):
			sc = rail.pane if rail.pane != null and Scroller.can_scroll(rail.pane) else null
		elif page == "train":
			sc = train_page._scroll_at(event.position)
		else:
			sc = Scroller.scroll_at(center, event.position)
		if sc == null or not Scroller.can_scroll(sc):
			return false  # (on the train: the next car)
		var notches: float = event.factor if event.factor > 0.0 else 1.0
		scroller.wheel(sc, notches if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -notches)
		return true
	if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END]:
		var sc := _scroll_target()
		if sc == null or not Scroller.can_scroll(sc):
			return false
		match event.physical_keycode:
			KEY_PAGEUP:
				scroller.page(sc, -1.0)
			KEY_PAGEDOWN:
				scroller.page(sc, 1.0)
			KEY_HOME:
				scroller.edge(sc, false)
			KEY_END:
				scroller.edge(sc, true)
		return true
	if event is InputEventJoypadMotion and event.device == Controls.PAD_DEVICE and (event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT):
		var id: int = event.axis
		if not _trig_down.has(id) and event.axis_value >= Controls.TRIGGER_PRESS:
			_trig_down[id] = true
			var sc := _scroll_target()
			if sc != null and Scroller.can_scroll(sc):
				scroller.page(sc, 1.0 if id == JOY_AXIS_TRIGGER_RIGHT else -1.0)
		elif _trig_down.has(id) and event.axis_value <= Controls.TRIGGER_RELEASE:
			_trig_down.erase(id)
		return true
	return false


## What a page shows, to tell it built again as it was (its scroll kept)
## from another page or tab (from its top).
func _view_key(which: String) -> String:
	match which:
		"climber":
			return which + ":" + climber_tab
		"mark":
			return which + ":" + mark_part
		"library":
			return which + ":" + library_tab
		"settings":
			return which + ":" + settings_tab
		"inventory":
			return which + ":" + inv_view
		"train":
			return "%s:%s:%s:%s" % [which, train_store, train_bench, train_board]
		"station":
			return which + ":" + str(station_page.stop)
		"data":
			return "%s:%s:%s" % [which, data_page.tab, data_page.section]
		"talk", "intro", "create_name", "quiz", "title", "court":
			return which + ":%d" % Time.get_ticks_usec()  # (each step its own)
	return which


# --- asking first, and answering a choice ---------------------------------------

## Asks before something big (a pop-up, confirm_pop.gd): `text` says what
## will happen, `confirm` names the action (its button), `action` runs on
## Confirm. Cancel, Esc, B, a right-click or a tap outside does nothing.
## `danger`: it can't be undone (Confirm in red).
func ask(text: String, confirm: String, action: Callable, danger := false, title := "") -> void:
	pop.source_rect = pressed_rect()
	if not pop.is_inside_tree():
		add_child(pop)  # (last: over the page, the rail and the train)
	else:
		move_child(pop, get_child_count() - 1)
	text = Pronouns.fill(text)  # (a line that speaks of the climber: their pronouns)
	var then := func():
		_fb_rect = pop.source_rect  # (the flash lands on the button that asked)
		action.call()
		_fb_rect = Rect2()
	pop.open(text, confirm, then, danger, title)
	if main != null:
		main.sfx("ui_open", 1.15, -6.0, 0.0)


## True while the pop-up asks.
func asking() -> bool:
	return pop != null and pop.visible


## The pop-up closed: out of the tree (once its press is over), and on keys
## or a controller, back onto the button that opened it.
func pop_closed() -> void:
	(func():
		if not pop.visible and pop.is_inside_tree():
			remove_child(pop)).call_deferred()
	if main != null and main.touch_active:
		return
	var at: Rect2 = pop.source_rect
	if at.size.x <= 0.0:
		return
	(func():
		if pop.visible or not is_inside_tree():
			return
		var f := get_viewport().gui_get_focus_owner()
		if f != null and f.is_visible_in_tree() and not pop.is_ancestor_of(f):
			return
		for c in focusables():
			if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(at.get_center()):
				_quiet = true
				c.grab_focus()
				_quiet = false
				return).call_deferred()


## How each kind of choice answers (feedback): its sound (from the sound
## bank), pitch and volume, and the colour of its flash (a ui.gd colour).
static var FEEDBACK := {
	"buy": {"sound": "buy", "pitch": 1.0, "db": -2.0, "col": "gilt"},
	"sell": {"sound": "sell", "pitch": 1.0, "db": -2.0, "col": "gilt"},
	"choose": {"sound": "chime", "pitch": 1.1, "db": -4.0, "col": "good"},
	"make": {"sound": "craft", "pitch": 1.0, "db": -4.0, "col": "gilt"},
	"back": {"sound": "ui_back", "pitch": 1.0, "db": -4.0, "col": "dim"},
}
## The train's and the Loadout's answers (train_page.gd / loadout_page.gd
## _done) name a sound: the kind of feedback it is ("make" for the rest:
## the bench's work).
static var DONE_KINDS := {"buy": "buy", "sell": "sell", "ui_confirm": "choose", "armor_on": "choose", "clear": "choose", "ui_back": "back", "denied": "back", "chime": "choose"}
var feedback_log: Array = []  # the kinds answered (tests)


## Something was bought, sold, chosen, equipped or learned: its sound and a
## short flash on the button pressed. `sound` plays instead of the kind's own;
## `play` false: only the flash (the game already made its own sound).
func feedback(kind: String, sound := "", play := true) -> void:
	var fb: Dictionary = FEEDBACK.get(kind, FEEDBACK["choose"])
	var snd: String = sound if sound != "" else String(fb["sound"])
	if main != null and snd != "" and play:
		main.sfx(snd, float(fb["pitch"]) if sound == "" else 1.0, float(fb["db"]), 0.0)
	_fb_frame = Engine.get_process_frames()
	var col: Color = {"gilt": UI.GILT_HI, "good": UI.GOOD, "bad": UI.BAD, "dim": UI.DIM}.get(String(fb["col"]), UI.GILT_HI)
	var r: Rect2 = _fb_rect if _fb_rect.size.x > 0.0 else pressed_rect()
	if flash != null:
		flash.flash(r, col)
	feedback_log.append(kind)


## The button just pressed, on screen: the one a click or tap let go on
## (a moment ago), else the one the keys are on.
func pressed_rect() -> Rect2:
	if not nav_keys and Time.get_ticks_msec() - _press_ms < 600 and _press_rect.size.x > 0.0:
		return _press_rect
	var f: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f != null and is_ancestor_of(f) and f.is_visible_in_tree() and not pop.is_ancestor_of(f):
		return f.get_global_rect()
	return Rect2()


## A click or tap let go at `at` (on `b`, if known): feedback flashes it.
func _note_press(at: Vector2, b: Control = null) -> void:
	_press_ms = Time.get_ticks_msec()
	if b == null:
		for c in find_children("*", "BaseButton", true, false):
			var bb: Control = c
			if pop.is_ancestor_of(bb) or not bb.is_visible_in_tree() or not bb.get_global_rect().has_point(at):
				continue
			var sc := Nav.scroll_of(bb)
			if sc != null and not sc.get_global_rect().has_point(at):
				continue
			b = bb
	_press_rect = b.get_global_rect() if b != null else Rect2()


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
func input_changed() -> void:
	if not _prompts_stale:
		_stale_since = Time.get_ticks_msec()
	_prompts_stale = true
	_refresh_prompts()


## The input the prompts follow now (see _prompts_for).
func _input_mode() -> Array:
	if main == null:
		return []
	return [main.touch_active, main.pad_active, main.pad_ps]


## Notes what goes down and comes up (input_changed waits for it all to
## be let go).
func _track(event: InputEvent) -> void:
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
		_down[id] = what
	else:
		_down.erase(id)


## Something seen going down is still held. (Godot is asked too, so one
## whose release never came, the window losing focus, doesn't count.)
func _input_held() -> bool:
	for id in _down.keys():
		var w: Array = _down[id]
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
		_down.erase(id)
	return false


## Rebuilds the page for the new prompts, if they changed and nothing is
## held (input_changed); called again each frame until it's done.
func _refresh_prompts() -> void:
	if not _prompts_stale:
		return
	if page == "" or page == "padsetup" or page == "walk" or not is_inside_tree() or _input_mode() == _prompts_for:
		_prompts_stale = false  # (closed, or the page is already written for it)
		return
	if _typing():
		return  # (a name being typed: once out of the box)
	if _input_held() and Time.get_ticks_msec() - _stale_since < PROMPTS_WAIT_MS:
		return
	_prompts_stale = false
	# What has the focus (on the page or the rail), to put it back after.
	var f: Control = get_viewport().gui_get_focus_owner()
	var was: Dictionary = Nav.describe(f, focusables() + rail.buttons) if f != null and is_ancestor_of(f) else {}
	var on_rail: bool = f != null and rail.buttons.has(f)
	_quiet = true
	open(page, opened_direct)
	_quiet = false
	if was.is_empty() or (main != null and main.touch_active):
		return
	var to: Control = Nav.find(rail.buttons, was) if on_rail else Nav.find(focusables(), was)
	if to != null:
		_refocus.call_deferred(to, on_rail)  # (after the focus open() puts back)


func _refocus(c: Control, on_rail: bool) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree() or c.is_queued_for_deletion() or not c.is_visible_in_tree():
		return
	if c == get_viewport().gui_get_focus_owner():
		return
	_quiet = true  # (no sound: the focus only goes back where it was)
	if on_rail:
		_focus_rail(c)
	else:
		c.grab_focus()
	_quiet = false


func close() -> void:
	if page == "":
		return
	if _on_train():
		# Between climbs, closing a page returns to the train (or the station
		# you're at); only departing for a tower (main.gd depart) leaves it.
		if at_station():
			if page != "station":
				open("station")
		elif page != "train":
			open("train")
		return
	if main != null: main.sfx("ui_close")
	if pop.visible:
		pop.close()
	page = ""
	_built_view = ""
	opened_direct = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	# A short fade out; nothing on it answers while it fades.
	get_viewport().gui_release_focus()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fade != null:
		fade.kill()
	fade = create_tween()
	fade.tween_property(self, "modulate:a", 0.0, UI.FADE_OUT)
	fade.parallel().tween_property(panel, "scale", Vector2(0.98, 0.98), UI.FADE_OUT)
	fade.tween_callback(func():
		if page == "":
			hide())


## The page's buttons and sliders, top to bottom (on the train: the car you're in).
func focusables() -> Array:
	if page == "train":
		return train_page.focusables()
	var list: Array = []
	_collect_focus(box, list)
	_collect_focus(foot, list)
	return list


func _collect_focus(n: Node, list: Array) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is BaseButton or c is HSlider:
			if not c.has_meta("close"):  # (a page's Close: Esc does the same, so the keys skip it)
				list.append(c)
		else:
			_collect_focus(c, list)


# --- pages -------------------------------------------------------------------

## The title screen: the drawing (title.gd) shows the name; these are its
## buttons and a line about the climber.
func _page_title() -> void:
	var prof = main.profile
	# Climbers made before the new start were cleared once (new_start.gd): say why.
	if NewStart.notice_pending():
		box.add_child(Entity.says(NewStart.TEXT["cleared"], 30.0, "", false))
		var ok := _button(NewStart.TEXT["cleared_ok"], func():
			NewStart.dismiss_notice()
			open("title"))
		ok.set_meta("help", "start:cleared")
		_title_button(ok)
		_gap(4)
	# Continue (the current climber) above New Climber, once a climber exists.
	if prof.created:
		var cont := _button(NewStart.TEXT["continue"], _leave_title)
		cont.set_meta("help", "start:continue")
		_title_button(cont, true)
	var nc := _button(NewStart.TEXT["new_climber"], StartPages.new_climber.bind(self))
	nc.set_meta("help", "start:new")
	_title_button(nc, not prof.created)
	if Slots.any():
		# The climber picker (climbers_page.gd), naming the current climber: pick, start or delete a slot.
		var cb := _button(ClimbersPage.button_text(prof, Slots.current()), open.bind("climbers"))
		cb.set_meta("climbers", true)
		cb.set_meta("help", "start:climbers")
		_title_button(cb)
	var op := _button(NewStart.TEXT["opening"], StartPages.play_opening.bind(self))  # (the opening again: opening.gd)
	op.set_meta("help", "start:opening")
	op.set_meta("opening", true)
	_title_button(op)
	_title_button(_button("Settings", open.bind("settings")))
	_title_button(_button("Dev tools", open.bind("dev")))
	if prof.regarded:
		_title_button(_button(ClimbersPage.TEXT["over"], _ask_new.bind("title")))
	_gap(2)
	_text(_title_status(), DIM, true)
	var l: Label = box.get_child(box.get_child_count() - 1)
	l.add_theme_font_size_override("font_size", 15)
	l.custom_minimum_size.x = 0.0


## Marks carried and best floor (or a word for a new climber).
func _title_status() -> String:
	var prof = main.profile
	if not prof.created:
		return NewStart.TEXT["title_none"] if not Slots.any() else NewStart.TEXT["title_empty"]
	if not prof.regarded:
		return "A new climber. You bear no mark yet."
	var names: Array = []
	for part in Bonds.PARTS:
		if prof.bonds.has(part):
			names.append(Bonds.BONDS[prof.bonds[part]["id"]]["name"])
	return "Marks: %s\nBest floor %d" % [", ".join(names) if not names.is_empty() else "none", prof.best_floor]


## The title's buttons: see-through violet over the sky, edged in gilt;
## the first one gilded (Grenze Gotisch, like the old title's main button).
func _title_button(b: Button, primary := false) -> void:
	b.custom_minimum_size.y = 42.0 if primary else 36.0
	b.add_theme_font_size_override("font_size", 22 if primary else 18)
	for state in ["normal", "hover", "pressed"]:
		var st: StyleBox
		if primary:
			st = UI.primary_box("hover" if state == "hover" else "normal")
		else:
			var o := UI.Ornate.new()
			o.radius = 6.0
			o.highlight = true
			o.top = Color(0.16, 0.14, 0.21, 0.82 if state == "normal" else 0.92)
			o.bottom = Color(0.08, 0.07, 0.11, 0.82 if state == "normal" else 0.92)
			o.edge = Color(GOLD, 0.24 if state == "normal" else 0.55)
			if state == "pressed":
				o.top = Color(UI.BUTTON_DOWN, 0.95)
				o.bottom = Color(UI.BUTTON_DOWN, 0.95)
			_button_margins(o)
			st = o
		b.add_theme_stylebox_override(state, st)
	if primary:
		b.add_theme_font_override("font", UI.font("display"))
		b.add_theme_color_override("font_color", UI.GILT_HI)
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.75))
		b.add_theme_color_override("font_focus_color", Color(1.0, 0.93, 0.75))


## The pause menu: the rail's home page. The climb you're on (the tower,
## the floor, what you've gathered and your marks), and Restart this climb
## (and Quit game on a computer). Resume, the other pages, Start over and
## Exit are on the rail.
func _page_pause() -> void:
	var practicing: bool = main.practice != null and main.practice.on
	var fighting: bool = main.arena != null and main.arena.on  # (the station's arena: arena.gd)
	if _on_train():
		_header(Train.TEXT["title"], "", "Menu")
	elif fighting:
		var duel: bool = String(main.arena.ev.get("type", "")) == "duel"  # (a duel from the Dining car: dining.gd)
		var basics: bool = String(main.arena.ev.get("type", "")) == "basics"  # (basic training's one session: tutorial.gd)
		_header(String(main.arena.ev.get("name", "")), String(main.Dining.TEXT["pause_note"]) if duel else (String(main.arena.Tutorial.TEXT["pause_note"]) if basics else Stations.TEXT["pause_note"]), Stations.TEXT["paused"])
	elif practicing:
		_header(main.practice.TEXT["paused"], main.practice.TEXT["pause_note"], "Paused")
	else:
		_header("Paused", "")  # (the tower and floor: the rows just below, and the rail's header)
	var g := _grid(2, 10, 4 if compact() else 6)
	if _on_train():
		var nt: Dictionary = Towers.TOWERS.get(train_tower, {})
		if not nt.is_empty():
			_pair(g, "Next climb", nt["name"], Essence.color(nt["essence"]).lerp(TEXT, 0.25))
	elif not practicing and not fighting:
		var t: Dictionary = main.tower_data()
		_pair(g, "Tower", t["name"], Essence.color(t["essence"]).lerp(TEXT, 0.25))
		_pair(g, "Floor", "%d   (best %d)" % [main.floor_num, main.profile.best_floor])
		var gathered: Array = []
		for k in main.run_essence:
			if float(main.run_essence[k]) >= 1.0:
				gathered.append("%d %s" % [int(main.run_essence[k]), Essence.display(k)])
		_pair(g, "Unbanked", ",  ".join(gathered) if not gathered.is_empty() else "nothing yet", TEXT if not gathered.is_empty() else FAINT)
		var next_stair := Charms.forecast_text(main)  # (the Assayer's Scales: what the next stair banks, and where it goes)
		if next_stair != "":
			_pair(g, Charms.TEXT["assay_next_head"], next_stair, Color(1.0, 0.86, 0.6))
			var nl: Label = g.get_child(g.get_child_count() - 1)
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # (its words whole, on more rows on a phone)
			nl.custom_minimum_size.x = 220.0 if compact() else 420.0
	var marks: Array = []
	for part in mark_order():
		if main.profile.bonds.has(part):
			var info: Dictionary = main.profile.bonds[part]
			marks.append("%s %d" % [Bonds.BONDS[info["id"]]["name"], ProfileScript.step_for_xp(float(info["xp"]))])
	_pair(g, "Marks", ",  ".join(marks) if not marks.is_empty() else "none yet", TEXT if not marks.is_empty() else FAINT)
	_gap(4)
	var row := _grid(2)
	if fighting:
		var ft := String(main.arena.ev.get("type", ""))
		var gb := _button(String(main.Dining.TEXT["give_up"]) if ft == "duel" else (String(main.arena.Tutorial.TEXT["leave"]) if ft == "basics" else Stations.TEXT["give_up"]), main.arena.give_up, row)
		gb.set_meta("give_up", true)
		_primary(gb)
	elif practicing:
		var lb := _button(main.practice.TEXT["leave"], main.practice.leave, row)
		lb.set_meta("leave_practice", true)
		_primary(lb)
	elif not _on_train():
		if main.portals != null and main.layout_on and not main.room_info.is_empty() and not main.in_camp:
			var mb := _button(_with_key("Floor map", "O", ""), _open_floor_map, row)
			mb.set_meta("help", "floor_map")  # (the Entity explains it: entity_help.gd)
		_button("Restart this climb", _restart, row)
	if can_quit():
		_button("Quit game", _quit_game, row)
	if row.get_child_count() == 0:
		row.queue_free()


## The floor map (portals.gd, floor_map.gd): the menu closes and the map opens.
func _open_floor_map() -> void:
	close()
	if main != null and main.portals != null:
		main.portals.call_deferred("open_map")


## A button's name with its key or controller button after it (none on a phone).
func _with_key(text: String, key: String, pad: String) -> String:
	if main == null or main.touch_active:
		return text
	if main.pad_active:
		return "%s   %s" % [text, Controls.pad_text(pad, main.pad_ps)]
	return "%s   %s" % [text, key]


## On a computer the game can be quit; in a browser or on a phone, Exit goes
## back to the title instead.
static func can_quit() -> bool:
	return not (OS.has_feature("web") or OS.has_feature("mobile"))


## Settings & Controls: its tabs (the settings, or every key and button),
## and, set apart at the bottom, Start over this climber (it asks first).
## The train's Settings & Controls car holds the same (train_page.gd).
func _page_settings() -> void:
	_header("Settings & Controls", "", "Menu")
	_entity_says("settings")
	_tabs(SETTINGS_TABS, settings_tab, _set_settings_tab)
	if settings_tab == "controls":
		controls_body()
	else:
		settings_body()
	if not opened_from_title and main != null and main.profile != null:
		over_section()
	_footer()


func _set_settings_tab(id: String) -> void:
	settings_tab = id
	open(page if page == "train" else "settings", opened_direct)


## The settings themselves, into `box` (the page, or the train's car).
func settings_body() -> void:
	# (first: on a phone, the size of everything is what's looked for first)
	_choice("Interface size", "ui_size", UI.UI_SIZE_ORDER.map(func(k): return [k, UI.UI_SIZE_NAMES[k]]))
	_choice("World zoom", "world_zoom", UI.WORLD_ZOOM_ORDER.map(func(k): return [k, UI.WORLD_ZOOM_NAMES[k]]))
	_slider("Music", "music")
	_slider("Sounds", "sounds")
	_toggle("Screen shake", "shake")
	_toggle("Controls list on screen (H)", "help")
	_choice("HUD size", "hud_scale", [["small", "Small"], ["normal", "Normal"], ["large", "Large"]])
	_choice("Lighting", "lighting", [["low", "Low"], ["medium", "Medium"], ["high", "High"]])
	_choice(Particles.TEXT["setting"], "effects", Particles.LEVEL_ORDER.map(func(k): return [k, Particles.EFFECTS[k]["name"]]))
	_choice(String(CombatData.CUES["setting"]), "cues", Array(CombatData.CUES["order"]).map(func(k): return [k, String(CombatData.CUES["names"][k])]))
	_guide_settings()
	_pad_settings()
	load("res://scripts/arrange.gd").settings_button(self)  # Arrange this screen (the train) yourself: the way in on a phone


## Start over this climber, set apart under a rule: a red-edged button that
## asks first (the two-step confirm), with what it does.
func over_section() -> void:
	_gap(6)
	_rule()
	var b := _button(Train.TEXT["over"], _ask_new.bind("train" if page == "train" else page))
	b.set_meta("over", true)
	_danger(b)
	_note(Train.TEXT["over_note"])


## A button that undoes something big: dark red, a red edge.
func _danger(b: Button) -> void:
	for state in ["normal", "hover", "pressed"]:
		var st := UI.box(Color(0.32, 0.06, 0.06, 0.9) if state == "normal" else Color(0.45, 0.09, 0.08, 0.95), Color(0.85, 0.35, 0.28, 0.75 if state == "normal" else 1.0), 6)
		_button_margins(st)
		b.add_theme_stylebox_override(state, st)
	b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.8))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.9))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.95, 0.9))


# --- controller setup (pad_setup.gd) ---

func _pad_settings() -> void:
	var PadSetup = load("res://scripts/pad_setup.gd")
	_button(PadSetup.TEXT["settings_button"], open.bind("padsetup")).set_meta("setting", "padsetup")


## Dev tools -> Paint rooms: the room painter (painter.gd), a page of its
## own that fills the screen and reads its own input. Made the first time.
var painter


func _page_painter() -> void:
	if painter == null:
		painter = load("res://scripts/painter.gd").new()
		painter.menu = self
		add_child(painter)  # (last: over everything, and the first to see input)
	center.visible = false
	shade.visible = false
	painter.enter()


## Dev tools -> Edit game data (data_page.gd).
func _page_data() -> void:
	data_page.build()


## Settings -> Controller setup: records a controller's layout (pad_setup.gd).
func _page_padsetup() -> void:
	var PadSetup = load("res://scripts/pad_setup.gd")
	_header(PadSetup.TEXT["title"], "")
	var setup = PadSetup.new()
	setup.main = main
	setup.menu = self
	box.add_child(setup)
	_footer()


## A row of buttons for a setting with a few values; the current one gilded.
func _choice(text: String, key: String, values: Array) -> void:
	var row := _row()
	row.add_child(UI.style_label(_label(text, 120.0), "display", 18, TEXT))
	for v in values:
		var b := _button(v[1], func():
			_set_setting(key, v[0])
			open(page), row)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("choice", v[0])
		b.set_meta("choice_key", key)
		if str(settings[key]) == v[0]:
			_primary(b)


## Every key and button on its own (Settings & Controls shows the same on its Controls tab).
func _page_controls() -> void:
	_header("Controls", "", "Menu")
	controls_body()
	_footer()


## The controls list, into `box` (the page, or the train's car).
func controls_body() -> void:
	var ps: bool = main != null and main.pad_ps
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 3)
	var rows: Array = [["", "Keyboard and mouse", "Controller"]]
	rows.append_array(Controls.HELP)
	for i in rows.size():
		var r: Array = rows[i]
		for c in 3:
			var l := Label.new()
			l.text = Controls.pad_text(r[c], ps) if c == 2 else r[c]
			if c == 0 and i > 0:
				l.text = l.text.left(1).to_upper() + l.text.substr(1)
			if i == 0:
				UI.style_label(l, "eyebrow", UI.SIZE_EYEBROW, Color(GOLD, 0.75))  # (the columns' heads)
			elif c == 0:
				UI.style_label(l, "display", 17, TEXT)  # (the action's name: a label)
			else:
				UI.style_label(l, "mono", 13, GOLD)  # (keys and buttons)
			grid.add_child(l)
	box.add_child(grid)
	_gap(2)
	_note(Controls.pad_text("Controller casts: hold {lb} and press {x} hand, {a} legs, {b} heart, {y} brow, {rb} throat or {rt} back. Aim with the right stick; let go of it and you aim at the nearest monster, or the way you move. Press {back} for the climber screen, hold it to restart. In menus and on the cards: d-pad or stick to choose (hold to repeat), {a} to take, {b} to go back, the right stick to scroll. With the mouse, point to choose, click to take, right-click to go back.", ps))
	_note("On a phone: the left side is a joystick, the buttons on the right attack, roll, parry, swap and cast; Item uses your item and the small arrow beside it picks the next; Take appears while you stand on gear. Hold a mark's button and slide to pick a spell. Climber, Bag and Menu sit at the top right.")


# --- the climber screen ---------------------------------------------------------------

## The character sheet: marks on the body and each bond's growth, the essence
## settled in you (your attributes), and your record and heirlooms.
func _page_climber() -> void:
	var prof = main.profile
	var who: String = prof.appearance.get("name", "")
	_header(who if who != "" else "Climber", _climber_line(), Book.TEXT["name"])
	var tabs := climber_tabs()
	if climber_tab == "abilities" and not tabs.any(func(t): return t[0] == climber_tab):
		climber_tab = abilities_tab()  # (an Unbound: their Techniques tab holds what Abilities would)
	Book.ribbons(self, tabs, climber_tab if tabs.any(func(t): return t[0] == climber_tab) else "marks", _set_climber_tab)  # (the book's sections)
	_gap(0 if compact() else 2)
	match climber_tab if tabs.any(func(t): return t[0] == climber_tab) else "marks":
		"abilities":
			Abilities.build(self)
		"tree":
			TreeView.build(self)
		"core":
			SecretPage.build(self)
		"techniques":
			TechTab.build(self)  # (the Unbound's techniques: technique_tab.gd)
		"essence":
			_climber_essence(prof)
		"record":
			_climber_record(prof)
		"deeds":
			load("res://scripts/deeds_page.gd").build(self)  # (the deeds and the Summit Blades: deeds_page.gd)
		_:
			_climber_marks(prof)
	_footer()


## The climber screen's tabs: the Unbound have their own (UNBOUND_TABS:
## Body, Techniques, Essence, then the Tree, Record and Deeds); a secret
## bond adds its Core tab (secret_page.gd).
func climber_tabs() -> Array:
	var tabs: Array = CLIMBER_TABS.duplicate(true)
	if main != null and main.profile != null and Unbound.is_on(main.profile):
		tabs = UNBOUND_TABS.duplicate(true)
	if main != null and main.profile != null and main.SecretBonds.has_bond(main.profile):
		tabs.append(SecretPage.TAB)
	return tabs


## The tab "Abilities" opens: Abilities, or for the Unbound their Techniques.
func abilities_tab() -> String:
	if main != null and main.profile != null and Unbound.is_on(main.profile):
		return TechTab.TAB_ID
	return "abilities"


func _set_climber_tab(id: String) -> void:
	if id == "abilities":
		id = abilities_tab()
	var ids: Array = climber_tabs().map(func(t): return t[0])
	var dir := signi(ids.find(id) - ids.find(climber_tab))
	climber_tab = id
	if settings["climber_tab"] != id:
		settings["climber_tab"] = id  # remembered for next time
		save_settings()
	open("climber", opened_direct)
	if dir != 0 and page == "climber":
		Book.turn(self, dir)  # (the page turns)


func _climber_line() -> String:
	var prof = main.profile
	var worn: String = load("res://scripts/renown.gd").worn_title(prof)  # (the title worn: renown.gd)
	var lead := worn + "  ·  " if worn != "" else ""
	if Unbound.is_on(prof):
		return lead + TechniquePage.climber_line(prof)  # (the Unbound: their stage)
	var marks: int = prof.bonds.size()
	var line := "%d of 6 marks  ·  %d %s  ·  best floor %d" % [marks, prof.climbs, "climb" if prof.climbs == 1 else "climbs", prof.best_floor]
	var wound: String = main.proving.wound_text() if main.proving != null else ""  # (the Proving's lingering wound)
	return lead + line + ("  ·  " + wound if wound != "" else "")


## The body parts in the order the cards show them: marked ones first (top
## to bottom, as on the body), then the rest.
func mark_order() -> Array:
	var prof = main.profile
	var order: Array = BodyView.ORDER.filter(func(pt): return prof.bonds.has(pt))
	order.append_array(BodyView.ORDER.filter(func(pt): return not prof.bonds.has(pt)))
	return order


## Marks: the climber with its marks glowing, and a card for each body part
## (press one for its page). For an Unbound it's the Body tab: a card for
## each of their six Nodes (asleep, or awake with its size, level and what
## it holds; press one to choose it), what the chosen Node's levels bring,
## the attributes the Nodes give, then moving essence (body_move.gd).
func _climber_marks(prof) -> void:
	var small := compact()
	if Unbound.is_on(prof):
		var told: String = main.tip_now("unbound_body")  # (the first time: what the Body tab does)
		if told == "" and Unbound.PARTS.any(func(pt): return not Unbound.awake(prof, pt)):
			told = main.tip_now("node_asleep")  # (the first time a sleeping Node shows: it sleeps, no numbers)
		if told != "":
			box.add_child(Entity.says(told, 30.0 if small else 38.0))
	TreeView.repick_panel(self)  # (a step-3 choice made before the Transformations: chosen again, once, for free)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	# The figure, and Appearance under it (appearance_page.gd).
	var fig := VBoxContainer.new()
	fig.add_theme_constant_override("separation", 4)
	row.add_child(fig)
	var view := BodyView.new()
	view.main = main
	view.custom_minimum_size = Vector2(292, 0) if small else Vector2(310, 0)
	fig.add_child(view)
	var look_b := _button(Appearance.TEXT["button"], open_appearance.bind("climber"), fig)
	look_b.custom_minimum_size.y = 40.0
	look_b.set_meta("appearance", true)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	row.add_child(grid)
	if Unbound.is_on(prof):
		TechniquePage.climber(self, grid)  # (the Unbound: each part's raw density, level and gift)
	for part in (mark_order() if not Unbound.is_on(prof) else []):
		var card := MarkCard.new()
		card.main = main
		card.part = part
		card.set_meta("part", part)
		if prof.bonds.has(part):
			card.set_meta("help", "mark_depth")  # (its bar: how deep its pool feels, mark_use.gd)
		# (wide enough for its words: on a narrow screen the cards go under
		# the figure, one to a row if they must: reflow.gd)
		card.custom_minimum_size = Vector2(196.0 if small else 230.0, 76.0 if small else 104.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(open_mark.bind(part))
		grid.add_child(card)
	view.custom_minimum_size.y = (76.0 if small else 104.0) * 3.0 + 16.0 - 44.0
	var core_line: String = Makers.core_text(prof)
	if core_line != "":
		_text(core_line, Makers.core_color(prof).lightened(0.2), true)  # (a secret bond: makers.gd)
		_sworn_line(prof, small)  # (its Sworn: whose, and the errand it sent: sworn.gd)
	if not Unbound.is_on(prof):
		_climber_synergies(small)
		load("res://scripts/mark_seal.gd").build(self)  # (a faint first mark's seal: broken on the train, it makes you Unbound)
	else:
		TechniquePage.node_levels(self, BodyMove.picked(self))  # (the chosen Node: what its levels bring)
		load("res://scripts/node_seal.gd").build(self, BodyMove.picked(self))  # (on the train: seal or open the chosen Node)
		TechniquePage.attributes(self)  # (Agility, Strength...: from the Nodes' sizes)
		BodyMove.build(self)  # (moving essence from one Node to another: body_move.gd)
	if small:
		return
	if Unbound.is_on(prof):
		_note(TechniquePage.TEXT["climber_note"])
	elif prof.bonds.is_empty():
		_note("Your first climb starts with no mark. Reach floor 6 and the tower's guardian takes notice: the body part you used most takes your first mark.")
	else:
		_note("Bonds grow across climbs from the essence you bank at each stair, up to step 12. Choose a mark to see every spell, what each step brings, and its body and passive effects.")


## One of the Sworn (sworn.gd): a flat button naming the Maker, with the
## errand it sent under it (hover/hold help "sworn"; pressing it asks the
## Entity how the Sworn work). The Entity's first word on it, once.
func _sworn_line(prof, small: bool) -> void:
	var Sworn = load("res://scripts/sworn.gd")
	var title: String = Sworn.title(prof)
	if title == "":
		return
	var b := _button(title, open_talk.bind("how_sworn"), box)
	b.flat = true
	b.add_theme_color_override("font_color", Makers.core_color(prof))
	b.set_meta("help", "sworn")
	if not small:
		_note(Sworn.errand_line(prof))
	if main != null:
		main.tip("sworn")


## The synergies the climber holds (synergies.gd): the traits their marks
## lend each other, and the named synergies (two marks that answer each
## other). On a phone, one line.
func _climber_synergies(small: bool) -> void:
	var held: Array = Synergies.held(main.player)
	var lent: Array = Synergies.lent_pairs(main.player)
	if held.is_empty() and lent.is_empty():
		if not main.profile.bonds.is_empty() and not small:
			_note(Synergies.TEXT["none"])
		return
	if small:
		var names: Array = held.map(func(id): return String(Synergies.SYNERGIES[id]["name"]))
		for pr in lent:
			var tn := String(Synergies.TRAITS[pr[1]]["name"])
			if not tn in names:
				names.append(tn)
		var col: Color = Synergies.SYNERGIES[held[0]]["color"] if not held.is_empty() else Color(Bonds.BONDS[lent[0][1]]["color"])
		var l := _label(Synergies.TEXT["held"] % ", ".join(names), 0.0, col)
		l.set_meta("synergies", held)
		l.set_meta("lent", lent)
		box.add_child(l)
		return
	_section(Synergies.TEXT["section"])
	var g := _grid(2, 12, 2)
	g.set_meta("synergies", held)
	for id in held:
		var pd: Dictionary = Synergies.SYNERGIES[id]
		var name_l := UI.style_label(_label(String(pd["name"]), 150.0, pd["color"]), "display", 17, pd["color"])
		name_l.set_meta("synergy", id)
		g.add_child(name_l)
		g.add_child(_label("%s  ·  %s" % [Synergies.pair_text(id), String(pd["says"])], 0.0, DIM))
	if lent.is_empty():
		return
	var lg := _grid(2, 12, 2)
	lg.set_meta("lent", lent)
	for pr in lent:
		var t: Dictionary = Synergies.TRAITS[pr[1]]
		var tc := Color(Bonds.BONDS[pr[1]]["color"])
		lg.add_child(UI.style_label(_label(String(t["name"]), 150.0, tc), "display", 15, tc))
		var line := _label(Synergies.lent_text(pr[0], pr[1]), 0.0, DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lg.add_child(line)


## Essence: density by type (each is an attribute with a small bonus), where
## it has settled in the body, and what you carry unbanked this climb. The
## Unbound's shows no density (their Nodes' sizes are on the Body tab): their
## aura, their core essence and their crystals.
func _climber_essence(prof) -> void:
	if Unbound.is_on(prof):
		_unbound_essence(prof)
		return
	var view := EssenceView.new()
	view.main = main
	view.custom_minimum_size = Vector2(0, EssenceView.height(compact()))
	box.add_child(view)
	# Your path's flow (secret.gd), in your shadow: only a faint sign before
	# its first step.
	if prof.path != "":
		var fv := FlowView.new()
		fv.main = main
		fv.custom_minimum_size = Vector2(0, FlowView.height(prof.flow_step(), compact()))
		box.add_child(fv)
	var pour := _button(PourPage.Flow.TEXT["open"], open_pour.bind(""))
	pour.set_meta("help", "pour:open")
	# (keep_text lets words shrink, which drops the button's own minimum width:
	# give it room for its words, or a centred button would close to nothing)
	var pf: Font = pour.get_theme_font("font")
	var pw: float = pf.get_string_size(pour.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pour.get_theme_font_size("font_size")).x if pf != null else 180.0
	pour.custom_minimum_size = Vector2(pw + 40.0, 38)
	pour.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.keep_text(pour)
	if not compact():
		_note("Your body's share of the essence you bank at a stair settles in you as density, in the body parts that earned it. Each type gives a small passive bonus that grows ever slower, up to %d%%." % int(round(prof.ATTRIBUTE_CAP * 100.0)))


## The Unbound's Essence tab: the aura (FlowView), the core essence in
## their body, their crystals by kind (and Crystals and tinctures, to eat or
## drink them), and what they carry unbanked this climb (boosts spend it).
func _unbound_essence(prof) -> void:
	var small := compact()
	var told: String = main.tip_now("unbound_essence")  # (the first time: what this tab holds now)
	if told != "":
		box.add_child(Entity.says(told, 30.0 if small else 38.0))
	var Core = load("res://scripts/core.gd")
	var Secret = load("res://scripts/secret.gd")
	_section(UNBOUND_ESSENCE["aura"])
	if prof.path != "":
		var fv := FlowView.new()
		fv.main = main
		fv.custom_minimum_size = Vector2(0, FlowView.height(prof.flow_step(), small))
		box.add_child(fv)
	else:
		_note(UNBOUND_ESSENCE["no_path"])
	_section(UNBOUND_ESSENCE["core"])
	var cl := _small_label(UNBOUND_ESSENCE["no_core"] if prof.path == "" else Core.TEXT["total"] % [int(round(Core.total(prof))), int(round(Core.capacity(prof)))], DIM)
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.custom_minimum_size.x = 280.0
	cl.set_meta("core_line", true)
	box.add_child(cl)
	if prof.path != "" and not small:
		_note(UNBOUND_ESSENCE["core_note"] % Secret.display(prof.path))
	_section(UNBOUND_ESSENCE["crystals"])
	var g := _grid(3 if small else 6, 6)
	g.set_meta("crystals", true)
	for kind in ["air", "blade", "stone", "iron", "fire", "water"]:
		var n: int = int(prof.crystal_total(kind))
		var l := _small_label(UNBOUND_ESSENCE["crystal"] % [n, Essence.display(kind)], Essence.color(kind).lightened(0.25) if n > 0 else FAINT)
		l.set_meta("crystal", kind)
		g.add_child(l)
	var pour := _button(PourPage.Flow.TEXT["open"], open_pour.bind(""))
	pour.set_meta("help", "pour:open")
	pour.custom_minimum_size = Vector2(240, 38)
	pour.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.keep_text(pour)
	var bits: Array = []
	for kind in main.run_essence:
		if float(main.run_essence[kind]) >= 1.0:
			bits.append("%d %s" % [int(main.run_essence[kind]), Essence.display(kind)])
	_section(UNBOUND_ESSENCE["unbanked"])
	var ul := _small_label(", ".join(bits) if not bits.is_empty() else UNBOUND_ESSENCE["unbanked_none"], DIM)
	ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ul.custom_minimum_size.x = 280.0
	ul.set_meta("unbanked", true)
	box.add_child(ul)
	if not small:
		_note(UNBOUND_ESSENCE["note"])


## The record's "Kind of climb": the first climb, an Unbound's, or a marked climber's.
static func climb_kind_text(first: bool, unbound: bool, marks: int) -> String:
	if first:
		return "the first climb, before the Regard"
	if unbound:
		return "an Unbound's climb, with your Nodes"
	return "a climb with your mark" if marks == 1 else "a climb with your marks"


## Record: the climb you're on and your record on the left, your heirlooms
## on the right.
func _climber_record(prof) -> void:
	_entity_says("record", Entity.TEXT["record_title"].to_upper())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	_section("This climb", left)
	var g := _grid_in(left)
	var t: Dictionary = main.tower_data()
	_pair(g, "Tower", t["name"], Essence.color(t["essence"]))
	_pair(g, "Floor", "%d" % main.floor_num)
	_pair(g, "Essence", "%s" % Essence.display(t["essence"]), Essence.color(t["essence"]))
	_pair(g, "Kind of climb", climb_kind_text(main.first_climb, Unbound.is_on(prof), prof.bonds.size()))
	_section("Your record", left)
	var r := _grid_in(left)
	if compact():
		r.columns = 4  # (a phone: two to a row, so the tab fits)
	_pair(r, "Climbs", "%d" % prof.climbs)
	_pair(r, "Best floor", "%d" % prof.best_floor)
	_pair(r, "Marks", "%d of 6" % prof.bonds.size())
	if not prof.pacts.is_empty():
		_pair(r, "Kin", "%d bound" % prof.pacts.size())
	_record_counts(prof, r, left)
	_section("Heirlooms", right)
	# Only the slots holding one (there are eleven), two to a row.
	var hg := GridContainer.new()
	hg.columns = 2
	hg.add_theme_constant_override("h_separation", 16)
	hg.add_theme_constant_override("v_separation", 4)
	right.add_child(hg)
	var kept_n := 0
	for hs in Gear.HEIRLOOM_SLOTS:
		for hg_rec in Gear.heirloom_pieces(prof.heirlooms, hs["id"]):
			kept_n += 1
			var hr := HBoxContainer.new()
			hr.add_theme_constant_override("separation", 8)
			hg.add_child(hr)
			var icon := SlotIcon.new()
			icon.kind = "gear"
			icon.id = Gear.base_id(hg_rec)
			icon.rec = hg_rec
			icon.tint = Gear.color(hg_rec)
			icon.custom_minimum_size = Vector2(32, 32)
			hr.add_child(icon)
			var names := VBoxContainer.new()
			names.add_theme_constant_override("separation", -2)
			names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hr.add_child(names)
			names.add_child(_small_label(hs["name"], DIM))
			names.add_child(_label(Gear.display(hg_rec), 0.0, Gear.color(hg_rec).lightened(0.1)))
	if kept_n == 0:
		right.add_child(_label("none yet", 0.0, FAINT))
	_record_towers(prof, right)
	var note := Label.new()
	note.text = "Survive a climb and you keep one piece you wore as an heirloom (or both your rings); every climb begins with them. The Inventory's Heirlooms view shows every slot."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 200.0
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", FAINT)
	right.add_child(note)


# --- the Entity: the Archive, the record, settings -----------------------------------

## The Entity's face and a line (entity.gd LINES) at the top of a page. The
## line stays the same while you're on this floor of this climb.
func _entity_says(key: String, heading := "") -> void:
	var seed: int = 0 if main == null else main.floor_num + main.profile.climbs * 7
	# (Just after a choice here, it answers that instead.)
	var answer := entity_toast()
	var said := Entity.says(answer if answer != "" else Entity.line(key, seed), 34.0 if compact() else 44.0, heading)
	said.set_meta("entity", key)
	box.add_child(said)
	_gap(0 if compact() else 2)


## The toast for the Entity to say on this page: a new one, or the last one
## it said here and hasn't been sent away ("" for none).
func entity_toast() -> String:
	var here := "%s|%s|%s" % [page, train_car, climber_tab]
	if toast != "":
		said_toast = toast
		_said_toast_on = here
	elif _said_toast_on != here:
		said_toast = ""
	return said_toast


## The Library: the Entity's Archive. On the train, its own car; in a climb, a page beside the rail.
func open_archive() -> void:
	if _on_train() and not opened_from_title:
		_go_car("library", false)
		return
	open("library")


## The Bestiary (bestiary.gd): the Library's Bestiary tab; on the train,
## its volume on the Library car's lectern.
func open_bestiary(kind := "") -> void:
	bestiary_open = kind
	library_tab = "bestiary"
	library_shelf = "bestiary"
	if _on_train() and not opened_from_title:
		_go_car("library", false)
		return
	open("library")


## The Library in a climb: its two tabs, the whole Archive on one page and
## the Bestiary (bestiary.gd).
func _page_library() -> void:
	_header(Train.CARS.filter(func(c): return c[0] == "library")[0][1], "", "Menu")
	_tabs(library_tabs(), library_tab, _set_library_tab)
	if library_tab == "bestiary":
		Bestiary.shelf(self, _page_width() - (24.0 if compact() else 44.0), compact())
	else:
		_climber_archive()
	_footer()


func library_tabs() -> Array:
	return [["archive", Bestiary.TEXT["archive_tab"]], ["bestiary", Bestiary.TEXT["tab"]]]


func _set_library_tab(id: String) -> void:
	library_tab = id
	open("library", opened_direct)


## A Bestiary entry opened or closed (the page, or the train's lectern).
func _bestiary_toggle(kind: String) -> void:
	bestiary_open = "" if bestiary_open == kind else kind
	_want_focus = {"meta": "bestiary", "value": kind}
	open(page if page == "train" else "library", opened_direct)


## The Archive: everything the Entity has told you, by subject. Each entry
## is a button; choose it to read the Entity's line and a fuller account.
## Subjects not met yet show as ???.
func _climber_archive() -> void:
	# (the Makers' tips count only once heard: before then nothing hints at them)
	var listed: Array = Entity.TIPS.keys().filter(func(k): return Entity.TIPS[k]["group"] != "forbidden" or Guide.known(k))
	var total := listed.size()
	var heard: int = listed.filter(func(k): return Guide.known(k)).size()
	_entity_says("archive", "%s  ·  %s" % [Entity.TEXT["tag"], Entity.TEXT["heard"] % [heard, total]])
	var mode := "keys"
	if main != null and main.touch_active:
		mode = "touch"
	elif main != null and main.pad_active:
		mode = "pad"
	var ps: bool = main != null and main.pad_ps
	for g in Entity.GROUPS:
		_section(g[1])
		archive_group(g[0], mode, ps)
	synergy_shelf()
	_maker_shelves(mode, ps)
	_gap(4)
	archive_tools()


## The Archive's tools: Replay the tips, and the tips on or off.
func archive_tools() -> void:
	var row := _grid(2)
	_button(Entity.TEXT["replay"], _replay_tips, row).set_meta("help", "help:replay")
	var tog := CheckButton.new()
	tog.text = "Guide tips"
	tog.button_pressed = Guide.tips_on()
	tog.custom_minimum_size.y = 38
	tog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tog.toggled.connect(_set_tips)
	tog.set_meta("help", "help:tips")
	row.add_child(tog)


## One of the Archive's groups (a shelf of the Library), into `box`: what
## you've met as buttons, the rest as ???, and the open entry's words.
func archive_group(gid: String, mode: String, ps: bool, columns := 2) -> void:
	if true:
		var ids: Array = Entity.ordered(gid)
		# What you've met first, then the rest as ???.
		ids = ids.filter(func(k): return Guide.known(k)) + ids.filter(func(k): return not Guide.known(k))
		var grid := _grid(columns, 6, 4)
		for id in ids:
			if not Guide.known(id):
				var l := _label(Entity.TEXT["locked"], 0.0, FAINT)
				l.custom_minimum_size.y = 32.0
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				var st := UI.box(Color(UI.VOID, 0.45), Color(UI.LINE, 0.6), 6)
				st.content_margin_left = 14.0
				l.add_theme_stylebox_override("normal", st)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.set_meta("archive_locked", id)
				grid.add_child(l)
				continue
			var e: Dictionary = Entity.TIPS[id]
			var b := _button(("v  " if archive_open == id else ">  ") + e["name"], _archive_toggle.bind(id), grid)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 32.0
			b.set_meta("archive", id)
			if archive_open == id:
				_primary(b)
		if archive_open != "" and archive_open in ids:
			var e: Dictionary = Entity.TIPS[archive_open]
			var said := Entity.says(Entity.fill_keys(e["tip"], mode, ps), 30.0, String(e["name"]).to_upper(), false)
			said.set_meta("archive_open", archive_open)
			box.add_child(said)
			_rich(Entity.fill_keys(e["more"], mode, ps), UI.SIZE_BODY, DIM)


## The Library's shelf of named synergies (synergies.gd): each one this climber
## has formed, with its two marks and what it does; the rest as ???. Nothing
## shows before the first is formed.
func synergy_shelf(columns := 2) -> void:
	var prof = main.profile if main != null else null
	var formed: Array = Synergies.formed(prof)
	if formed.is_empty():
		return
	_section(Synergies.TEXT["shelf"])
	_note(Synergies.TEXT["shelf_note"])
	var grid := _grid(columns, 6, 4)
	grid.set_meta("synergy_shelf", true)
	for id in Synergies.SYNERGIES:
		var pd: Dictionary = Synergies.SYNERGIES[id]
		if not id in formed:
			var l := _label(Synergies.TEXT["locked"], 0.0, FAINT)
			l.custom_minimum_size.y = 32.0
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var st := UI.box(Color(UI.VOID, 0.45), Color(UI.LINE, 0.6), 6)
			st.content_margin_left = 14.0
			l.add_theme_stylebox_override("normal", st)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.set_meta("synergy_locked", id)
			grid.add_child(l)
			continue
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.box(Color(Color(pd["color"]).darkened(0.85), 0.6), Color(pd["color"], 0.35), 6, 1, 8.0))
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.set_meta("synergy", id)
		pc.add_child(v)
		v.add_child(UI.style_label(_label(String(pd["name"]), 0.0, pd["color"]), "display", 17, pd["color"]))
		var says := _label("%s: %s" % [Synergies.pair_text(id), String(pd["says"])], 0.0, DIM)
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(says)


## The forbidden shelf (makers.gd): a shelf for each Maker whose first
## fragment you've found (or that you've met), with its fragments (their
## words redacted) and how many; then the Entity's tips about them. Nothing
## shows before then. The Entity speaks of its siblings (redacted) only once
## you've met one.
func _maker_shelves(mode: String, ps: bool, columns := 2) -> void:
	var prof = main.profile
	var shown: Array = Makers.ORDER.filter(func(m): return Makers.shelf_shown(prof, m))
	if shown.is_empty():
		return
	_section(Makers.TEXT["shelf"])
	var st: Dictionary = Makers.state(prof)
	var met_any: bool = Makers.has_met(prof)
	var c: Dictionary = Makers.core(prof)
	for m in shown:
		var d: Dictionary = Makers.MAKERS[m]
		var col: Color = d["color"]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.box(Color(col.darkened(0.88), 0.7), Color(col, 0.35), 6, 1, 10.0))
		pc.set_meta("shelf", m)
		box.add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		pc.add_child(v)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		v.add_child(head)
		var icon := Makers.SignIcon.new()
		icon.maker = m
		icon.custom_minimum_size = Vector2(30, 30)
		head.add_child(icon)
		var frags: Array = st["fragments"].filter(func(f): return f.get("maker", "") == m)
		var title := UI.style_label(_label(d["Name"], 0.0, col.lightened(0.2)), "display", 19, col.lightened(0.2))
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		head.add_child(_label(Makers.TEXT["shelf_count"] % [frags.size(), "fragment" if frags.size() == 1 else "fragments"], 0.0, DIM))
		if met_any:
			v.add_child(_entity_redacted(d["entity"][0]))
		var words: Array = d["fragments"]
		for i in frags.size():
			var f: Dictionary = frags[i]
			var tw: String = Towers.TOWERS.get(f.get("tower", ""), {}).get("short", String(f.get("tower", "")).capitalize())
			v.add_child(_small_label(Makers.TEXT["fragment_where"] % [i + 1, tw, int(f.get("floor", 0))], FAINT))
			var r := Makers.Redacted.new()
			r.text = words[int(f.get("n", i)) % words.size()]
			r.color = Color(col.lightened(0.1), 0.8)
			r.font_size = 15.0  # (an inscription: the fine italic)
			r.set_meta("fragment_text", r.text)
			v.add_child(r)
		var bits: Array = []
		var met := int(st["met"].get(m, 0))
		var turned := int(st["turned"].get(m, 0))
		if met > 0:
			bits.append(Makers.TEXT["met"] % [met, "time" if met == 1 else "times"])
		if turned > 0:
			bits.append(Makers.TEXT["turned"] % [turned, "time" if turned == 1 else "times"])
		if c.get("maker", "") == m:
			bits.append(Makers.TEXT["core"] % [Makers.SECRET_BONDS[c["bond"]]["name"], int(c.get("depth", 1))])
		if not bits.is_empty():
			v.add_child(_small_label("  ·  ".join(bits), DIM))
	# The Entity's tips about them (fragments, glimpses, meetings, the core mark).
	var known: Array = Entity.ordered("forbidden").filter(func(k): return Guide.known(k))
	if known.is_empty():
		return
	var grid := _grid(columns, 6, 4)
	for id in known:
		var b := _button(("v  " if archive_open == id else ">  ") + Entity.TIPS[id]["name"], _archive_toggle.bind(id), grid)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 32.0
		b.set_meta("archive", id)
		if archive_open == id:
			_primary(b)
	if archive_open in known:
		var e: Dictionary = Entity.TIPS[archive_open]
		var said := Entity.says(Entity.fill_keys(e["tip"], mode, ps), 30.0, String(e["name"]).to_upper(), false)
		said.set_meta("archive_open", archive_open)
		box.add_child(said)
		_rich(Entity.fill_keys(e["more"], mode, ps), UI.SIZE_BODY, DIM)


## The Entity speaking of a sibling: its face and a bubble of redacted words.
func _entity_redacted(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := Entity.Face.new()
	f.custom_minimum_size = Vector2(40, 30)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(f)
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", UI.entity_bubble(8.0))
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bubble)
	var r := Makers.Redacted.new()
	r.text = text
	r.color = Color(Entity.GLOW, 0.8)
	r.font_size = 15.0
	bubble.add_child(r)
	row.set_meta("entity_sibling", text)
	return row


func _archive_toggle(id: String) -> void:
	archive_open = "" if archive_open == id else id
	open(page if page == "train" else "library", opened_direct)


## Settings: the Entity's tips on or off, its explanations of the train's
## buttons on or off, and Replay.
func _guide_settings() -> void:
	var tog := CheckButton.new()
	tog.text = Entity.TEXT["tips_setting"]
	tog.button_pressed = Guide.tips_on()
	tog.custom_minimum_size.y = 38
	tog.toggled.connect(_set_tips)
	tog.set_meta("setting", "tips")
	box.add_child(tog)
	_toggle(EntityHelp.TEXT["setting"], "entity_help")
	_button(Entity.TEXT["replay"], _replay_tips).set_meta("help", "help:replay")


func _set_tips(on: bool) -> void:
	Guide.set_on(on)
	_say(Entity.line("tips_on" if on else "tips_off"))


func _replay_tips() -> void:
	Guide.replay()
	if not Guide.tips_on():
		Guide.set_on(true)
	_say(Entity.line("replay"))


## The record's counters (profile.gd record), under "Your record".
func _record_counts(prof, grid: GridContainer, _parent: Node) -> void:
	_pair(grid, "Floors climbed", "%d" % prof.count("floors"))
	_pair(grid, "Monsters slain", "%d" % prof.count("slain"))
	_pair(grid, "Beasts slain", "%d" % prof.count("beasts"))
	_pair(grid, "Falls", "%d" % prof.count("deaths"))
	_pair(grid, "Puzzles solved", "%d" % prof.count("puzzles"))
	_pair(grid, "Essence banked", "%d" % prof.count("essence"))
	_pair(grid, "Heirlooms kept", "%d" % prof.count("heirlooms"))
	if prof.count("falls") > 0:
		_pair(grid, "Fell through chasms", "%d" % prof.count("falls"))
	if prof.former > 0:
		_pair(grid, "Climbers before you", "%d" % prof.former, Entity.GLOW)


## Best floor and beasts slain in each tower.
func _record_towers(prof, parent: Node) -> void:
	_section("By tower", parent)
	var g := _grid_in(parent)
	var best: Dictionary = prof.record.get("best", {})
	var by: Dictionary = prof.record.get("beasts_by", {})
	for id in Towers.ORDER:
		var t: Dictionary = Towers.TOWERS[id]
		var b := int(best.get(id, 0))
		var text := "not climbed" if b == 0 else "best floor %d" % b
		if int(by.get(id, 0)) > 0:
			text += "  ·  beast slain" + (" x%d" % int(by[id]) if int(by[id]) > 1 else "")
		_pair(g, t["short"], text, Essence.color(t["essence"]) if b > 0 else FAINT)


func _grid_in(parent: Node) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 2)
	parent.add_child(g)
	return g


# --- a mark's page --------------------------------------------------------------------

## Opens the detail page for the mark on a body part (or what's forming there).
func open_mark(part: String) -> void:
	mark_part = part
	open("mark", opened_direct)


## A mark in detail: its emblem, growth and steps, its body and passive
## effects, and every spell, those not learned yet included (dimmed, with
## the step that teaches them). An unmarked part shows what is forming there.
func _page_mark() -> void:
	var info: Dictionary = main.profile.bonds.get(mark_part, {})
	var hero := MarkHero.new()
	hero.main = main
	hero.part = mark_part
	hero.custom_minimum_size = Vector2(0, 136.0 if compact() else 152.0)
	box.add_child(hero)
	if not info.is_empty():
		# (hover it, or hold a finger on it: the Entity says what the depth bar is)
		var hb := Button.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			hb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		hb.focus_mode = Control.FOCUS_NONE
		hb.set_meta("help", "mark_depth_bar")
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hero.add_child(hb)
	if info.is_empty():
		_mark_unmarked()
	else:
		_mark_bond(info)
	_footer()


func _mark_bond(info: Dictionary) -> void:
	var data: Dictionary = Bonds.BONDS[info["id"]]
	var col: Color = data["color"]
	var step := ProfileScript.step_for_xp(float(info["xp"]))
	if info.get("faint", false):
		_rich("[color=#%s]Faint:[/color] taken in a fall, it must soak up %d more essence before it grows. Until then its spells cost a quarter more and hit a quarter softer." % [UI.BAD.to_html(false), int(ceil(float(info.get("debt", 0.0))))], 13, DIM)
	# Body and passive, side by side.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_effect_panel(row, "Body", data["body"], col)
	var pa: Dictionary = Bonds.passive_at(String(info["id"]), step)  # (its rank, and the ranks ahead)
	var ahead: String = ". ".join(pa["ahead"].map(func(s): return String(s).left(1).to_upper() + String(s).substr(1)))
	_effect_panel(row, "Passive", {"name": pa["name"], "desc": String(pa["desc"]) + (". " + ahead if ahead != "" else "")}, col)
	_section("Spells")
	_rich(_cast_line(), 12, DIM)
	var i := 0
	for sp in TreeView.TreeRules.bond_spells(String(info["id"]), TreeView.TreeRules.MAX_STEP, TreeView.TreeRules.mark_choices(main.profile, String(info["id"]))):  # (the tree: forks chosen)
		i += 1
		_spell_card(sp, step, col, data["affinity"], i)
	_section("Steps")
	for s in range(1, ProfileScript.STEP_XP.size() + 1):
		var what: String = Bonds.step_note(info["id"], s) if s > 1 else "the mark takes hold"
		if what == "":
			what = "its spells grow stronger"
		var reached := s <= step
		var head := "Step %d" % s
		var c := GOLD if s == step else (TEXT if reached else FAINT)
		_rich("[color=#%s]%s[/color]  [color=#%s]%s[/color]  %s" % [c.to_html(false), head, FAINT.to_html(false),
			"from the start" if s == 1 else "as its pool deepens", what], 13, TEXT if reached else FAINT)


## A panel for the body or passive effect.
func _effect_panel(parent: Node, title: String, eff: Dictionary, col: Color) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.card(Color(col, 0.55), false, 10.0))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = 1.0
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	pc.add_child(v)
	var t := _small_label(title, Color(GOLD, 0.7))
	UI.style_label(t, "eyebrow", UI.SIZE_EYEBROW, Color(GOLD, 0.75))
	v.add_child(t)
	var n := _label(eff["name"], 0.0, col.lightened(0.15))
	UI.style_label(n, "display", 21, col.lightened(0.15))
	v.add_child(n)
	var d := Label.new()
	d.text = _sentence(eff["desc"])
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 160.0
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", TEXT)
	v.add_child(d)


## How to cast this mark's spells, on every kind of input.
func _cast_line() -> String:
	var key: String = Bonds.PART_KEYS[mark_part]
	var ps: bool = main.pad_ps
	var pad := "%s + %s" % [Controls.pad_name("lb", ps), Controls.pad_name(Controls.PART_PAD[mark_part], ps)]
	var g := GOLD.to_html(false)
	return "Cast with [color=#%s]%s[/color] (keys), [color=#%s]%s[/color] (controller) or its mark's button (phone). With more than one spell learned, hold it and pick one." % [g, key, g, pad]


## One spell: its name and the step that teaches it, what it does, its cost
## and wind-up, and what each later step changes. Not learned yet: dimmed,
## locked, "learned at step N".
func _spell_card(sp: Dictionary, step: int, col: Color, affinity: String, index: int) -> void:
	var learn := int(sp["learn"])
	var known := learn <= step
	var pc := PanelContainer.new()
	var st := UI.card(Color(col, 0.7) if known else Color(0, 0, 0, 0), known, 10.0)
	if not known:
		st.top = Color(0.085, 0.076, 0.11, 0.85)
		st.bottom = Color(0.07, 0.062, 0.09, 0.85)
	pc.add_theme_stylebox_override("panel", st)
	pc.set_meta("spell", sp["id"])
	pc.set_meta("learn", learn)
	pc.set_meta("locked", not known)
	box.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	var icon := SpellIcon.new()
	icon.col = col
	icon.affinity = affinity
	icon.locked = not known
	icon.index = index
	icon.custom_minimum_size = Vector2(44, 44)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var name := _label(sp["name"], 0.0, col.lightened(0.2) if known else DIM)
	UI.style_label(name, "display", 19, col.lightened(0.2) if known else DIM)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	var tag := _small_label("learned  ·  step %d" % learn if known else "learned at step %d" % learn, UI.GOOD if known else FAINT)
	tag.add_theme_font_size_override("font_size", 14)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tag)
	var d := Label.new()
	d.text = _sentence(sp["desc"])
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 200.0
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", TEXT if known else DIM)
	v.add_child(d)
	var at := step if known else learn
	var stats := _spell_stats(sp, at)
	if stats != "":
		_rich("%s%s" % ["" if known else "At step %d:  " % learn, stats], 12, DIM if known else FAINT, v)
	var changes := _spell_changes(sp, step)
	if changes != "":
		_rich(changes, 12, FAINT, v)


## A spell's numbers at a step (the latest step at or below it that sets each wins).
static func _spell_values(sp: Dictionary, at: int) -> Dictionary:
	var vals := {}
	var steps: Dictionary = sp["steps"]
	for s in range(1, at + 1):
		if steps.has(s):
			for k in steps[s]:
				vals[k] = steps[s][k]
	return vals


func _spell_stats(sp: Dictionary, at: int) -> String:
	var vals := _spell_values(sp, at)
	var bits: Array = []
	for k in ["cost", "windup"]:
		if vals.has(k):
			bits.append(_stat_text(k, vals[k]))
	for k in vals:
		if k != "cost" and k != "windup":
			var t := _stat_text(k, vals[k])
			if t != "":
				bits.append(t)
	return "  ·  ".join(bits)


## What each step after the one that teaches it changes (in numbers and words).
func _spell_changes(sp: Dictionary, step: int) -> String:
	var learn := int(sp["learn"])
	var steps: Dictionary = sp["steps"]
	var words: Dictionary = sp.get("changes", {})
	var at: Array = []
	for s in steps.keys() + words.keys():
		if int(s) > learn and not (int(s) in at):
			at.append(int(s))
	at.sort()
	var lines: Array = []
	for s in at:
		var bits: Array = []
		if words.has(s):
			bits.append(String(words[s]))
		if steps.has(s):
			for k in steps[s]:
				var t := _stat_text(k, steps[s][k])
				if t != "":
					bits.append(t.to_lower())
		var c := (GOLD if s == step else DIM) if s <= step else FAINT
		lines.append("[color=#%s]Step %d:[/color] %s" % [c.to_html(false), s, ", ".join(bits)])
	return "\n".join(lines)


## A spell value in words: "Cost 12 essence", "Wind-up 0.45 s", "Damage 10".
static func _stat_text(key: String, v) -> String:
	if v is bool:
		return key.capitalize() if v else ""
	if not (v is float or v is int):
		return ""
	var n := _num(float(v))
	match key:
		"cost":
			return "Cost %s essence" % n
		"windup":
			return "Wind-up %s s" % n
		"duration":
			return "Lasts %s s" % n
		"stun", "lift", "sustain":
			return "%s %s s" % [key.capitalize(), n]
		"arc":
			return "Arc %s°" % n
	return "%s %s" % [key.capitalize(), n]


static func _num(f: float) -> String:
	if absf(f - roundf(f)) < 0.001:
		return "%d" % int(roundf(f))
	return ("%.2f" % f).rstrip("0").rstrip(".")


static func _sentence(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1) + ("" if t.ends_with(".") else ".")


## An unmarked body part: what soaks into it and what would form there.
func _mark_unmarked() -> void:
	var prof = main.profile
	var fills: String = Bonds.PART_FILLS[mark_part].replace("fills when", "soaks up essence when")
	_section("Forming")
	_text("Your %s %s." % [Bonds.PART_NAMES[mark_part].to_lower(), fills], TEXT)
	var lead := ""
	if main.player != null and prof.bonds.size() < 6:
		lead = main.leading_part()
	if lead == mark_part:
		var bid: String = main.predicted_bond()
		var t := "Your next mark is forming here."
		if bid != "":
			var b: Dictionary = Bonds.BONDS[bid]
			t += " If it took now it would be [color=#%s]%s[/color], a bond of %s essence." % [b["color"].to_html(false), b["name"], Essence.display(b["affinity"])]
		_rich(t, 14, GOLD)
	if main.first_climb:
		_note("Your first climb is bondless. At the Regard the body part you used most takes your first mark, shaped by the essence you gathered.")
	else:
		_note("Essence you bank soaks into the parts that earned it. Once an unmarked part has soaked up enough, the next stair marks it; the bond it forms follows the essence you banked and the way you fought.")


## A wrapped line of text with [color] tags.
func _rich(bb: String, size: int, col: Color, parent: Node = null) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = 200.0
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_color_override("default_color", col)
	r.text = bb
	(parent if parent != null else box).add_child(r)
	return r


# --- the inventory --------------------------------------------------------------------

## What you carry this climb as a grid of slots (gear, items, heirlooms and a
## camp's rune), with the focused slot's details on the right.
func _page_inventory() -> void:
	var p = main.player
	_header("Inventory", "Gear and items last one climb; heirlooms stay with you.", "Climber")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4 if compact() else 6)
	row.add_child(left)
	var keys: Array = []
	var cell := 52.0 if compact() else 58.0  # slot sizes (smaller on a phone)
	var heirs := inv_view == "heirlooms"
	var packed := inv_view == "pack" and p != null

	# The paper doll: what you wear (or your heirlooms), laid out like a body;
	# or your pack's spare pieces.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	left.add_child(head)
	var pack_name := "Pack" + (" %d" % p.pack.size() if p != null and not p.pack.is_empty() else "")
	for v in [["worn", "Worn"], ["pack", pack_name], ["heirlooms", "Heirlooms"]]:
		var t := _button(v[1], _inv_view.bind(v[0]), head)
		t.custom_minimum_size = Vector2(80.0 if v[0] != "pack" else 70.0, 28.0 if compact() else 30.0)
		t.add_theme_font_size_override("font_size", 15)
		t.set_meta("view", v[0])
		_tab_look(t, v[0] == inv_view)
	var doll := HBoxContainer.new()
	doll.add_theme_constant_override("separation", 14)
	left.add_child(doll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	doll.add_child(grid)
	var caption := not compact()
	if packed:
		# The pack: spare pieces (they come down to the train if you get out
		# alive), shown as the pack is everywhere (storage_view.gd), 3 across
		# like the doll it stands in for.
		grid.visible = false
		var pcol := VBoxContainer.new()
		pcol.add_theme_constant_override("separation", 4)
		doll.add_child(pcol)
		keys.append_array(StorageView.build(loadout_page, pcol, "pack", {"list": p.pack, "room": p.pack_size(), "columns": 3,
			"versus": _pack_versus.bind(p)})["keys"])
	else:
		for r in Gear.DOLL:
			if "charm" in r:
				continue  # (the charm goes beside the doll here, under the off-hand: room on a phone)
			for slot in r:
				if slot == "":
					loadout_page.gap(grid, cell)
					continue
				var s := _heir_cell(grid, slot, cell, caption) if heirs else _worn_cell(grid, p, slot, cell, caption)
				keys.append(s.get_meta("slot"))
	# Beside the doll: fists (weapon slot 1), the off-hand (offhand.gd),
	# the charm, gear at your feet and a camp's rune.
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	doll.add_child(side)
	if not heirs and not packed:
		var fs := _slot(side, "gear:fists", cell, "Fists" if caption else "")
		fs.kind = "gear"
		fs.id = "fists"
		fs.on = p.weapon == "fists"
		fs.tint = Gear.color("fists")
		fs.corner = "1"
		keys.append("gear:fists")
	if not packed:
		var off := _heir_cell(side, "offhand", cell, caption) if heirs else _worn_cell(side, p, "offhand", cell, caption)
		keys.append(off.get_meta("slot"))
		var ch := _heir_cell(side, "charm", cell, caption) if heirs else _worn_cell(side, p, "charm", cell, caption)
		keys.append(ch.get_meta("slot"))
	if not heirs and not main.gear_here.is_empty():
		# Gear at your feet: set against what you wear in its slot.
		var fl := _slot(side, "floor", cell, "At your feet" if caption else "")
		fl.kind = "floor"
		fl.id = main.gear_here["id"]
		fl.rec = main.gear_here.get("rec", null)
		fl.tint = Gear.color(fl.id)
		keys.append("floor")
	var rune: String = p.camp_rune if p != null else ""
	if not heirs and not packed and rune != "":
		var rs := _slot(side, "rune", cell, Items.CAMP_RUNES[rune]["name"].replace("Rune of ", "") if caption else "")
		rs.kind = "rune"
		rs.id = rune
		rs.tint = Items.CAMP_RUNES[rune]["color"]
		keys.append("rune")

	# The belt: a cell for each kind it holds (4, or 5 with a Belt Pouch or
	# Climber's Pack), the items you carry first.
	var have: Array = p.carried() if p != null else []
	var kinds: int = p.belt_kinds() if p != null else Items.BELT_KINDS
	_section("Belt  ·  %d of %d kinds" % [have.size(), kinds], left)
	var item_row := _slot_row(left)
	var sel: String = p.selected_item() if p != null else ""
	for i in maxi(kinds, have.size()):
		if i < have.size():
			var id: String = have[i]
			var s := _slot(item_row, "item:" + id, cell, Items.item_name(id, true) if caption else "")
			s.kind = "item"
			s.id = id
			s.count = p.item_count(id)
			s.on = id == sel
			keys.append(s.get_meta("slot"))
		else:
			var e := _slot(item_row, "belt:%d" % i, cell, "Empty" if caption else "")
			e.kind = "belt"
			e.empty = true
			keys.append(e.get_meta("slot"))

	# Essence crystals: kept between climbs (the profile), consumed to bank.
	# (On the right, over the details, so the screen fits a phone.)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_section("Essence crystals", right)
	var crystal_row := _slot_row(right)
	crystal_row.add_theme_constant_override("separation", 4)
	for kind in Essence.KINDS:
		var n: int = main.profile.crystal_count(kind)
		var s := _slot(crystal_row, "crystal:" + kind, (36.0 if compact() else 40.0), "" if compact() else Essence.display(kind))
		s.kind = "crystal"
		s.id = kind
		s.count = int(main.profile.crystal_total(kind))  # (one crystal of each kind: how much it holds)
		s.empty = n <= 0
		s.tint = Essence.color(kind)
		keys.append(s.get_meta("slot"))

	# The details of the focused slot.
	var dpanel := PanelContainer.new()
	dpanel.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.025), UI.SLOT_EDGE, 8, 1, 12.0 if compact() else 14.0))
	dpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dpanel.custom_minimum_size.x = 260.0
	row.add_child(right)
	right.add_child(dpanel)
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation", 4 if compact() else 6)
	dpanel.add_child(details)
	if not (inv_sel in keys):
		inv_sel = "heir:melee" if heirs else ("pack:0" if packed else "gear:" + _hand_slot(p))
	_show_details(inv_sel)
	_footer()


## A pack piece in the tower set against what you wear in its slot: above 0
## better on the whole, below 0 worse (the arrow on its slot).
func _pack_versus(g, p) -> int:
	var slots: Array = Gear.carry_slots(Gear.slot_of(g))
	for sl in slots:
		if not Gear.is_gear(p.gear.get(sl, {})):
			return 1  # (anything beats an empty slot)
	var other = p.gear.get(slots[0], null)
	if Gear.same(other, g):
		return 0
	var n := 0
	for row in Gear.compare(g, other, 12):
		n += int(row[3])
	return n


## A cell of the doll showing what you wear in a carried slot.
func _worn_cell(parent: Node, p, slot: String, side: float, caption: bool) -> Slot:
	var g = p.gear.get(slot, {})
	var has: bool = Gear.is_gear(g)
	var name: String = Gear.SLOT_NAMES.get(slot, slot)
	var cap := ""
	if caption:
		cap = (String(Gear.info(g).get("name", "")) if slot in ["melee", "ranged"] and Gear.named_id(g) == "" else Gear.short(g)) if has else ("No armor" if slot == "armor" else name)
	var s := _slot(parent, "gear:" + slot, side, cap)
	s.kind = "gear"
	s.id = Gear.base_id(g)
	s.rec = g if has else null
	s.slot_name = name
	s.on = has and s.id == p.weapon
	s.empty = not has and slot != "armor"
	s.tint = Gear.color(g) if has else FAINT
	s.corner = {"melee": "2", "ranged": "3"}.get(slot, "")
	s.wear = Gear.condition(g) if Gear.wears(g) else -1.0
	s.kept = has and _is_heirloom(g)
	return s


## A cell of the doll showing your heirloom for a slot (Rings: one of two).
func _heir_cell(parent: Node, slot: String, side: float, caption: bool) -> Slot:
	var hs := Gear.heirloom_slot_for_carry(slot)
	var idx := 1 if slot == "ring2" else 0
	var pieces: Array = Gear.heirloom_pieces(main.profile.heirlooms, hs)
	var g = pieces[idx] if idx < pieces.size() else null
	var key := "heir:" + hs + (":%d" % idx if hs == "rings" else "")
	var name: String = Gear.SLOT_NAMES.get(slot, slot)
	var s := _slot(parent, key, side, (Gear.short(g) if g != null else name) if caption else "")
	s.kind = "heir"
	s.id = Gear.base_id(g) if g != null else ""
	s.rec = g
	s.slot_id = hs
	s.slot_name = name
	s.locked = Gear.heirloom_planned(hs)
	s.empty = g == null
	s.tint = Gear.color(g) if g != null else FAINT
	return s


## Is this worn piece one of your heirlooms (the same piece, any wear)?
func _is_heirloom(g) -> bool:
	for k in Gear.heirloom_pieces(main.profile.heirlooms, Gear.heirloom_slot(g)):
		if Gear.same(k, g):
			return true
	return false


func _inv_view(view: String) -> void:
	inv_view = view
	inv_sel = ""
	open("inventory", opened_direct)


func _hand_slot(p) -> String:
	if p == null:
		return "melee"
	for k in ["melee", "ranged"]:
		if p.gear_id(k) == p.weapon:
			return k
	return "fists"


func _slot_row(parent: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	return r


## One slot: a square button with its icon drawn in code, and its name below.
func _slot(parent: Node, key: String, side: float, caption: String) -> Slot:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 2)
	parent.add_child(cell)
	var s := Slot.new()
	s.custom_minimum_size = Vector2(side, side)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.set_meta("slot", key)
	s.focus_entered.connect(_show_details.bind(key))  # (the mouse moves the focus too: nav.gd)
	s.pressed.connect(_slot_pressed.bind(key))
	cell.add_child(s)
	if caption == "":
		return s
	var l := Label.new()
	l.text = caption
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.keep_text(l)  # (its words whole: smaller, then wrapped, never cut)
	l.custom_minimum_size.x = side + 10.0
	UI.style_label(l, "display", 14, DIM)  # (what's in it, by name: a label)
	cell.add_child(l)
	return s


## A press on a slot (Enter, A, a click or a tap) shows its card, and with
## the keys or the controller puts the focus on the card's first button (B
## comes back to the slot); on an item, a second press uses it.
func _slot_pressed(key: String) -> void:
	if key == inv_sel and key == inv_armed and key.begins_with("item:"):
		inv_armed = ""  # (the next press shows it again first)
		_use_item(key.substr(5))
		return
	if key == inv_sel and key == inv_armed and (page == "loadout" or page == "stash" or page == "train"):
		inv_armed = ""
		if (stash_page if page == "stash" else loadout_page).quick(key):
			return  # (a second press on a pack or stash piece moves it across: the same wherever they show)
	_show_details(key)
	inv_armed = key
	if page == "train":
		train_page.reveal_card.call_deferred()  # (a car that wraps on a small screen)
	if nav_keys and not (main != null and main.touch_active):
		_focus_card()


## Where each carried slot is, in words.
const WHERE := {
	"fists": "Slot 1: always with you", "melee": "Slot 2: your melee weapon", "ranged": "Slot 3: your ranged weapon",
	"armor": "Chest", "ring1": "Ring (left hand)", "ring2": "Ring (right hand)", "offhand": "Off-hand: a second weapon, a shield or a wand",
}


func _show_details(key: String) -> void:
	if details == null or not is_instance_valid(details):
		return
	var changed := key != inv_sel or details.get_child_count() == 0
	if key != inv_sel:
		inv_armed = ""
	inv_sel = key
	for s in (train_page.slot_root() if page == "train" else box).find_children("*", "Button", true, false):
		if s is Slot:
			s.picked = s.get_meta("slot", "") == key
			s.queue_redraw()
	if not changed:
		return
	for c in details.get_children():
		details.remove_child(c)
		c.queue_free()
	var p = main.player
	var kind := key.get_slice(":", 0)
	var arg := key.get_slice(":", 1)
	if page == "train" and kind != "heir":
		train_page.details(key)
		return
	if page == "loadout" or page == "stash":
		(loadout_page if page == "loadout" else stash_page).details(key)
		return
	if page == "pour":
		pour_page.details(key)
		return
	match kind:
		"gear":
			var g = "fists" if arg == "fists" else p.gear.get(arg, {})
			var has: bool = arg == "fists" or Gear.is_gear(g)
			var none := "No armor" if arg == "armor" else "Empty"
			_detail_head("gear" if has or arg == "armor" else "empty", g if has else "", Gear.display(g) if has else none, Gear.color(g) if has else DIM)
			var weaponish: bool = arg in ["fists", "melee", "ranged"]
			if weaponish:
				var where: String = WHERE[arg]
				if has and Gear.base_id(g) == p.weapon:
					where += "  ·  in hand"
				_detail_text(where, DIM)
			elif not has:
				_detail_text(WHERE.get(arg, Gear.SLOT_NAMES.get(arg, arg)), DIM)
			if not has:
				if arg == "offhand":
					_detail_text(Offhand.TEXT["empty"], DIM)
					return
				if arg != "armor":
					_detail_text("Nothing here yet. Slain monsters, caches, camps and vaults may give you a piece for it.", DIM)
					return
			elif arg != "fists":
				_detail_lines(g, "" if weaponish else WHERE.get(arg, Gear.SLOT_NAMES.get(arg, arg)))
			if has and Charms.is_charm(g):
				Charms.on_worn(main, g)  # (a utility charm, the first time: the Entity explains it, charms.gd USES)
			if has and not _on_train():
				for al in Charms.assay_item(main, g):
					_detail_text(al, Color(1.0, 0.86, 0.6))  # (the Assayer's Scales: its pool's essence, exactly)
			if arg in ["charm", "offhand", "melee", "ranged"] + ItemPool.WEAR_SLOTS + ["ring1", "ring2"] and has and ItemPool.has_pool(g) and Charms.missing(g) > 0 and not _on_train():
				# An essence item's own pool, not full (item_pool.gd): filter
				# essence you carry into it (not while a monster is after you).
				var amount := Charms.refill_amount(g, main.profile)
				var held := int(Charms.unbanked(main))
				var hunted := ItemPool.filter_why(main)
				var feed: Callable = _feed_charm if arg == "charm" else (_feed_offhand if arg == "offhand" and ItemPool.wear_power(g) == "" else _feed_item.bind(arg))
				var fb := _button(ItemPool.TEXT["filter"] % amount, feed, details)
				fb.disabled = p.dead or held < amount or hunted != ""
				fb.set_meta("help", {"charm": "feed_charm", "offhand": "feed_offhand"}.get(arg, "feed_item"))
				_detail_text(hunted if hunted != "" else (ItemPool.TEXT["filter_note"] if held >= amount else ItemPool.TEXT["filter_short"] % [amount, held]), DIM)
				main.tip("item_pool")  # (filtering offered, the first time: the Entity explains)
			var other = _compare_with(p, arg, g)
			_detail_stats(g if has else "", other)
			if arg in ["armor", "helm", "legs"] and p.protection() > 0.0:
				_detail_text("All you wear takes %d%% off a blow (at most %d%%)." % [int(round(p.protection() * 100.0)), int(round(Gear.PROTECTION_CAP * 100.0))], DIM)
			if arg != "fists" and Gear.is_gear(other):
				var pl := Gear.plays_like(g, other)
				if pl != "":
					_detail_text(pl.replace("Compared with yours", "Against %s" % Gear.display(other).to_lower()), DIM)
		"belt":
			_detail_head("empty", "", "Empty belt slot", DIM)
			_detail_text("Your belt holds %d kinds of item, up to %d of each (the recall scroll is one). A Belt Pouch, a Climber's Pack or a Belt Hook charm holds one more kind; a Climber's Pack one more of each." % [p.belt_kinds(), p.max_stack("draught")], DIM)
			_detail_text("Hold %s to open the belt wheel: the world slows; point at an item and let go to make it your current item (choosing never uses it). A tap uses the current item." % _item_key(), DIM)
		"item":
			var n: int = p.item_count(arg)
			var data: Dictionary = Items.ITEMS[arg]
			_detail_head("item", arg, data["name"], Items.color(arg))
			_detail_text(String(data["desc"]).left(1).to_upper() + String(data["desc"]).substr(1) + ".", TEXT)
			if arg == "vessel":  # (what it holds, and that it comes home whole)
				var V = load("res://scripts/vessel.gd")
				_detail_text(V.TEXT["desc_state"] % V.state_text(V.carried(p)), V.color(V.carried(p)).lightened(0.3))
				_detail_text(V.catch_line(V.carried(p)), DIM)
				_detail_text(V.TEXT["hud_home"], DIM)
			_detail_text("Carrying %d of %d%s" % [n, p.max_stack(arg), "  ·  your current item" if arg == p.selected_item() and n > 0 else ""], DIM)
			if data.has("kind"):
				_detail_text("%s essence  ·  unused at the end of a survived climb, it breaks into a crystal" % Essence.display(data["kind"]), Color(Essence.color(data["kind"]), 0.9))
			if arg == "vessel":
				# (nothing to use up: it fills by itself; an empty one can switch what it catches)
				var V = load("res://scripts/vessel.gd")
				if V.fill(V.carried(p)) <= 0.0:
					var sw := _button(V.TEXT["catch_core"] if V.is_raw(V.carried(p)) else V.TEXT["catch_raw"], _use_item.bind(arg), details)
					sw.set_meta("help", "vessel_catch")
				return
			var use := _button("Read it" if arg == "scroll" else "Use", _use_item.bind(arg), details)
			use.disabled = n <= 0 or p.dead
			if n > 0 and arg != p.selected_item():
				_button("Make it your current item", _pick_item.bind(arg), details)
		"heir":
			var pieces: Array = Gear.heirloom_pieces(main.profile.heirlooms, arg)
			var idx := int(key.get_slice(":", 2)) if key.get_slice_count(":") > 2 else 0
			var g = pieces[idx] if idx < pieces.size() else null
			var title := Gear.heirloom_slot_name(arg) + " heirloom"
			if Gear.heirloom_planned(arg):
				_detail_head("lock", null, title, DIM)
				_detail_text("Kept for later.", DIM)
			elif g == null:
				_detail_head("heir", null, title, DIM)
				_detail_text("Empty. Survive a climb and you may keep the piece you wear here." if arg != "rings" else "Empty. Survive a climb and you may keep the rings you wear: both together.", DIM)
			else:
				_detail_head("gear", g, Gear.display(g), Gear.color(g))
				_detail_text("%s heirloom: every climb begins with it%s." % [Gear.heirloom_slot_name(arg), " (both rings are kept together)" if arg == "rings" else ""], DIM)
				_detail_lines(g)
				_detail_stats(g, null)
		"floor":
			if main.gear_here.is_empty():
				return
			var fg = main.gear_here.get("rec", main.gear_here["id"])
			var gslot := Gear.slot_of(fg)
			var into: String = p.slot_for(fg)
			var held = p.gear.get(into, {})
			var has_held: bool = Gear.is_gear(held)
			_detail_head("gear", fg, Gear.display(fg), Gear.color(fg))
			_detail_text("On the floor at your feet, for your %s slot." % Gear.SLOT_NAMES.get(gslot, gslot).to_lower(), DIM)
			_detail_lines(fg)
			_detail_stats(fg, held if has_held else ("" if gslot == "armor" else null))
			if has_held:
				var pl := Gear.plays_like(fg, held)
				if pl != "":
					_detail_text(pl, DIM)
			var rings: Array = Gear.carry_slots(gslot)
			if rings.size() > 1 and rings.all(func(s): return p.gear_id(s) != ""):
				# Two rings on: choose which one to take off.
				for s in rings:
					var b := _button("Swap for your %s" % Gear.display(p.gear[s]), _take_floor.bind(s), details)
					b.disabled = p.dead
			else:
				var old_goes := ("  (your %s goes in your pack)" if p.pack_room() else "  (drops your %s)") % Gear.display(held) if has_held else ""
				var take := _button("Take it" + old_goes, _take_floor.bind(""), details)
				take.disabled = p.dead
			var into_pack := _button("Into your pack" + ("" if p.pack_room() else "  (it's full)"), _pack_floor, details)
			into_pack.disabled = p.dead or not p.pack_room()
		"pack":
			var i := int(arg)
			if i >= p.pack.size():
				_detail_head("empty", "", "Empty pack space", DIM)
				_detail_text("Your pack holds %d spare pieces: your bag (the backpack slot) sets how many, 2 with none, and a big bag nearly full slows you. Swap gear and your old piece goes in here while there's room. Survive the climb, or read a recall scroll, and your pack and what you wear come down to the train with you; fall, and they're lost." % p.pack_size(), DIM)
				return
			var pg = p.pack[i]
			var pslot := Gear.slot_of(pg)
			var pinto: String = p.slot_for(pg)
			var pheld = p.gear.get(pinto, {})
			var pworn: bool = Gear.is_gear(pheld)
			_detail_head("gear", pg, Gear.display(pg), Gear.color(pg))
			_detail_text("In your pack, for your %s slot. It comes down to the train with you if you survive." % Gear.SLOT_NAMES.get(pslot, pslot).to_lower(), DIM)
			var prings: Array = Gear.carry_slots(pslot)
			if prings.size() > 1 and prings.all(func(sl): return p.gear_id(sl) != ""):
				for sl in prings:
					var sb := _button("Wear it for your %s" % Gear.display(p.gear[sl]), _wear_pack.bind(i, sl), details)
					sb.disabled = p.dead
			else:
				var wb := _button("Wear it" + ("  (your %s goes in your pack)" % Gear.display(pheld) if pworn else ""), _wear_pack.bind(i, ""), details)
				wb.disabled = p.dead
			var db := _button("Drop it here", _drop_pack.bind(i), details)
			db.disabled = p.dead
			_detail_lines(pg)
			_detail_stats(pg, pheld if pworn else ("" if pslot == "armor" else null))
			if pworn:
				var ppl := Gear.plays_like(pg, pheld)
				if ppl != "":
					_detail_text(ppl, DIM)
		"crystal":
			var n: int = main.profile.crystal_count(arg)
			var col: Color = Essence.color(arg)
			_detail_head("crystal", arg, Items.CRYSTAL["name"] % Essence.display(arg), col)
			var held := int(main.profile.crystal_total(arg))
			if n <= 0:
				_detail_text(Items.CRYSTAL["none"], DIM)
			else:
				_detail_text(_sentence(Items.CRYSTAL["desc"] % [held, Essence.display(arg).to_lower()]), TEXT)
				_detail_text(Items.CRYSTAL["held"] % held, DIM)
			var step := int(Items.CRYSTAL["step"])
			var eat := _button(Items.CRYSTAL["consume"] % (step if n <= 0 else mini(step, held)), _consume_crystal.bind(arg), details)
			eat.disabled = n <= 0
		"rune":
			var r: Dictionary = Items.CAMP_RUNES.get(p.camp_rune, {})
			_detail_head("rune", p.camp_rune, r.get("name", "Rune"), r.get("color", GOLD))
			_detail_text(String(r.get("desc", "")).left(1).to_upper() + String(r.get("desc", "")).substr(1) + ".", TEXT)
			_detail_text("Inscribed at a camp; it lasts the rest of this climb.", DIM)
	if toast != "":
		_detail_text(toast, GOLD)


## What to set a worn piece against: gear lying at your feet for the same
## slot, else the basic sword or bow (basic_gift.gd; null for nothing).
func _compare_with(p, slot: String, g):
	if not main.gear_here.is_empty() and p.slot_for(main.gear_here["id"]) == slot and Gear.slot_of(main.gear_here["id"]) != "fists":
		return main.gear_here.get("rec", main.gear_here["id"])
	var start := {"melee": Weapons.START_MELEE, "ranged": Weapons.START_RANGED, "armor": ""}
	if start.has(slot) and start[slot] != Gear.base_id(g):
		return Gear.make(start[slot]) if start[slot] != "" else ""
	return null


func _detail_head(kind: String, id, title: String, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	details.add_child(row)
	var icon := SlotIcon.new()
	icon.kind = kind
	icon.id = Gear.base_id(id) if kind == "gear" else (String(id) if id != null else "")
	icon.rec = id if kind == "gear" else null
	icon.tint = col
	icon.custom_minimum_size = Vector2(44, 44) if compact() else Vector2(48, 48)
	row.add_child(icon)
	var l := Label.new()
	l.text = title
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.style_label(l, "display", 23 if compact() else 25, col.lightened(0.15))
	row.add_child(l)


func _detail_text(text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 220.0
	l.add_theme_font_size_override("font_size", 14 if compact() else 15)
	l.add_theme_color_override("font_color", col)
	details.add_child(l)


## A piece's plain lines: what it does, then its rarity, slot and condition
## (and a warning when it's badly worn).
func _detail_lines(g, slot_label := "") -> void:
	var lines: Array = Gear.describe(g)
	if slot_label != "" and lines.size() > 1:
		lines[1] = slot_label + "  ·  " + String(lines[1])
	for i in lines.size():
		var col := TEXT if i == 0 else (UI.BAD if i >= 2 else DIM)
		if i == 1 and not Gear.wears(Gear.rec(g)):
			col = Color(Gear.RARITIES[Gear.rarity(g)]["color"], 0.9)
		_detail_text(lines[i], col)
		if i == 0:
			# Its traits, each in its essence's colour.
			for t in Gear.trait_lines(g):
				_detail_text(t[0], Color(t[1], 0.95))


## A piece's numbers; against `other` (null for nothing to set it against),
## with arrows: up and green where it's better, down and red where worse.
func _detail_stats(g, other) -> void:
	var against: bool = other != null
	var rows: Array = Gear.compare(g, other, 6) if against else []
	if not against:
		for st in Gear.stats(g):
			rows.append([st[0], st[1], "", 0, st[4] if st.size() > 4 else ""])
	if rows.is_empty():
		return
	# Numbers your gear has pushed to their caps say so.
	var capped: Array = Gear.capped_keys(main.player.gear) if main.player != null else []
	for r in rows:
		if r.size() > 4 and String(r[4]) in capped:
			r[0] = Gear.TEXT["capped"] % r[0]
	var grid := GridContainer.new()
	grid.columns = 3 if against else 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 1 if compact() else 2)
	details.add_child(grid)
	if against:
		grid.add_child(_label("", 0.0, DIM))
		grid.add_child(_small_label("this", DIM))
		var oname := "no armor" if Gear.base_id(other) == "" and Gear.slot_of(g) == "armor" else Gear.display(other).to_lower()
		grid.add_child(_small_label(oname, DIM))
	for r in rows:
		grid.add_child(_small_label(r[0], TEXT))
		var sign: int = r[3]
		var col := UI.GOOD if sign > 0 else (UI.BAD if sign < 0 else TEXT)
		var cellbox := HBoxContainer.new()
		cellbox.add_theme_constant_override("separation", 3)
		cellbox.add_child(_small_label(r[1], col))
		if sign != 0:
			var ar := CompareArrow.new()
			ar.up = sign > 0
			ar.tint = col
			ar.custom_minimum_size = Vector2(9, 9)
			ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cellbox.add_child(ar)
		grid.add_child(cellbox)
		if against:
			grid.add_child(_small_label(r[2], DIM))


func _small_label(text: String, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", col)
	return l


## The item button for the device in use, in words.
func _item_key() -> String:
	if main.touch_active:
		return "the Item button"
	if main.pad_active:
		return "%s or the d-pad down" % Controls.pad_name("x", main.pad_ps)
	return "G"


func _use_item(id: String, sure := false) -> void:
	var p = main.player
	if p == null or p.item_count(id) <= 0:
		return
	if id == "scroll" and not main.first_climb:
		if not sure:
			# Reading the recall scroll ends the climb: it asks first (the pop-up).
			ask(Items.RECALL["ask_menu"], Items.RECALL["read"], _use_item.bind(id, true), true, Items.RECALL["ask_title"])
			return
		main.recall_ask_t = float(Items.RECALL["confirm"])  # (asked already: this use reads it)
	var before: String = p.item_sel
	p.item_sel = id
	var used_name := Items.item_name(id)
	if p.use_item():
		toast = "Used: %s" % used_name
	else:
		toast = "It would do nothing now."
		if id == "vessel":
			var V = load("res://scripts/vessel.gd")
			toast = V.TEXT["switched"] % V.catch_word(V.carried(p))  # (an empty vessel switched what it catches)
		if id == "scroll" and main.first_climb:
			toast = Items.RECALL["first_climb"]
		p.item_sel = before
	toast_t = 2.0
	if not main.victory.is_empty():
		return  # (the scroll was read: the climb is over and the menu closed)
	open("inventory", opened_direct)


func _consume_crystal(kind: String) -> void:
	var lines: Array = main.consume_crystal(kind)
	toast = " ".join(lines) if not lines.is_empty() else ""
	toast_t = 3.0
	open("inventory", opened_direct)


func _take_floor(into := "") -> void:
	if main.take_gear_here(into):
		inv_sel = "gear:" + _hand_slot(main.player)
		feedback("choose", "", false)  # (a flash: the game made its own sound)
	open("inventory", opened_direct)


func _pack_floor() -> void:
	if main.pack_gear_here():
		feedback("choose", "", false)
		inv_view = "pack"
		inv_sel = "pack:%d" % (main.player.pack.size() - 1)
	open("inventory", opened_direct)


func _wear_pack(i: int, into: String) -> void:
	if main.wear_from_pack(i, into):
		inv_sel = "pack:%d" % i
		feedback("choose", "", false)
	open("inventory", opened_direct)


func _drop_pack(i: int) -> void:
	main.drop_from_pack(i)
	open("inventory", opened_direct)


## Filters essence you carry into the weapon or wearable in a slot,
## refilling its own pool (item_pool.gd refill_carried).
func _feed_item(slot: String) -> void:
	var g = main.player.gear.get(slot, {})
	if not (g is Dictionary) or g.is_empty() or ItemPool.filter_why(main) != "":
		return
	if ItemPool.refill_carried(main, g) == "":
		feedback("make")
		main.note_event("gear", ItemPool.TEXT["filtered"] % Gear.display(g), Gear.color(g))
	inv_sel = "gear:" + slot
	open("inventory", opened_direct)


## Feeds the off-hand piece's own pool essence you haven't banked yet (offhand.gd).
func _feed_offhand() -> void:
	var g: Dictionary = Offhand.piece(main.player)
	if g.is_empty():
		return
	if Offhand.refill_unbanked(main, g) == "":
		feedback("make")
		main.note_event("gear", Charms.TEXT["refilled"] % Gear.display(g), Gear.color(g))
	inv_sel = "gear:offhand"
	open("inventory", opened_direct)


## Feeds the charm you wear essence you haven't banked yet, refilling its
## charge (charms.gd refill_unbanked).
func _feed_charm() -> void:
	var g: Dictionary = Charms.worn(main.player)
	if g.is_empty():
		return
	if Charms.refill_unbanked(main, g) == "":
		main.player.refresh_gear()
		feedback("make")
		main.note_event("gear", Charms.TEXT["refilled"] % Gear.display(g), Gear.color(g))
	inv_sel = "gear:charm"
	open("inventory", opened_direct)


func _pick_item(id: String) -> void:
	main.player.item_sel = id
	open("inventory", opened_direct)


## Your car's Loadout and stash (loadout_page.gd, stash_page.gd).
func _page_loadout() -> void:
	loadout_page.build()


func _page_stash() -> void:
	stash_page.build()


## Crystals and tinctures (pour_page.gd): opened from the book, the Loadout,
## the Workshop, the Inventory or a tincture used from the belt (`id`: that
## tincture's card first). Back returns where it was opened from.
func open_pour(id := "") -> void:
	pour_page.from = page if page in ["climber", "loadout", "train", "inventory"] else "play"
	pour_page.said = ""
	inv_sel = "tincture:" + id if id != "" else ""
	toast = ""
	open("pour", page == "" or opened_direct)


func _page_pour() -> void:
	pour_page.build()


# --- the train ---------------------------------------------------------------------

## Between climbs: the train's cars (train_page.gd builds them, in train_view.gd's rooms).
func _page_train() -> void:
	train_page.build()


func _page_station() -> void:
	station_page.build()


# --- talking with the Entity (entity_talk.gd) ---------------------------------------

## Opens a talk with the Entity: from the train (its sphere, L or the right
## stick) or a climb (its panel's Talk). Leaving goes back where it began.
func open_talk(at := "") -> void:
	if page == "talk" or page == "title" or (main != null and main.profile == null):
		return
	talk_from = page
	talk.begin(main)
	if at != "" and talk.DIALOGUE.has(at):
		talk.node = at  # (straight to one question: a button that asks the Entity, e.g. the Sworn's)
		talk.say(main)
	if main != null:
		main.sfx("tip_chime", 1.1, -3.0, 0.03)
	open("talk", page == "")


## Goodbye, Esc or B: back to the page the talk began on (or the climb).
func leave_talk() -> void:
	var back := talk_from
	talk_from = ""
	if main != null:
		main.sfx("ui_back")
	if back == "" or back == "talk":
		close()
		return
	_returning = true
	open(back)
	_returning = false


## The talk: the Entity's line, then the choices (3 to 5 at a time) as
## buttons; Goodbye (or Esc, B) leaves.
func _page_talk() -> void:
	var small := compact()
	var said := Entity.says(talk.line, 38.0 if small else 52.0, "", false)
	said.set_meta("talk_line", talk.line)
	box.add_child(said)
	_gap(2 if small else 6)
	var list: Array = talk.choices(main)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4 if small else 6)
	col.set_meta("arrange", "talk_choices")
	box.add_child(col)
	for i in list.size():
		var c: Dictionary = list[i]
		var b := _button(c["ask"], _talk_choose.bind(i), col)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 34 if small else 38
		UI.keep_text(b)  # (its words whole: smaller, then wrapped, never cut)
		b.set_meta("talk", String(c["id"]))
		if bool(EntityTalk.DIALOGUE.get(String(c["id"]), {}).get("leave", false)):
			b.add_theme_color_override("font_color", DIM)
	if main != null and not main.touch_active:
		var l := _label(String(EntityTalk.TEXT["leave_key"]) % (Controls.pad_text("{b}", main.pad_ps) if main.pad_active else "Esc"), 0.0, FAINT)
		UI.style_label(l, "mono", 11, FAINT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		box.add_child(l)


## A choice: the Entity answers it (the page is built again, the keys on
## the first new choice), or the talk ends.
func _talk_choose(i: int) -> void:
	if not talk.choose(main, i):
		leave_talk()
		if String(talk.act) != "":
			tour.act(String(talk.act))  # (Show me around again: the Entity's tour)
		return
	var list: Array = talk.choices(main)
	if not list.is_empty():
		_want_focus = {"meta": "talk", "value": String(list[0]["id"])}
	if main != null:
		main.sfx("tip_chime", 1.2, -8.0, 0.03)
	open("talk")


## True while you're at a station (between climbs, its page or one opened from it).
func at_station() -> bool:
	return station_page != null and station_page.station != "" and _on_train()


## To a station (the engine's lever, or back from its arena): its page, on
## stop `stop` (else its first), the card `pick` showing `said`. The whistle
## blows as the train pulls in (`whistle`: not when walking back in from the
## station's arena, which never left it).
func go_station(id: String, stop := "", pick := "", said: Array = [], whistle := true) -> void:
	if not _on_train():
		return
	var arriving: bool = station_page.station == ""
	station_page.arrive(id, stop, pick, said)
	if whistle and arriving and said.is_empty() and main != null:
		main.sfx("train_whistle", 1.1, -4.0, 0.0)
	opened_direct = false
	_rail_focus = true
	open("station")


## Leaves the station: back on the train, in the engine.
func leave_station() -> void:
	station_page.station = ""
	station_page.flow_shown = false
	if main != null and main.profile != null and load("res://scripts/tutorial.gd").finished(main.profile):
		load("res://scripts/start_flow.gd").set_on(main.profile, false)  # (a new climber's first station is behind them)
	train_car = "engine"
	if main != null:
		main.sfx("ui_back")
	_rail_focus = true
	open("train")


# --- the dev tool ------------------------------------------------------------------

## N in play: the pause menu, asking straight away whether to start over.
func ask_start_over() -> void:
	if page == "":
		open("pause")
	_ask_new()


## Start over (this climber only: their slot starts again; the others are
## kept): it asks first (the confirmation pop-up, Cancel focused).
func _ask_new(_back := "") -> void:
	var CT: Dictionary = ClimbersPage.TEXT
	var who: String = str(main.profile.appearance.get("name", ""))
	ask(CT["over_text"] % (who if who != "" else CT["over_this"]), CT["over"], _new_climber, true, CT["over_title"])


func _page_dev() -> void:
	_header("Dev Tools", "For testing. Changes to marks are saved.", "Menu")
	load("res://scripts/arrange.gd").dev_section(self)  # Arrange layout (move the HUD and the buttons yourself)
	load("res://scripts/painter.gd").dev_section(self)  # Paint rooms (the room painter)

	# A mock-up to compare: the train's rail as a menu, or drawn as the train on end (rail.gd).
	_choice("Train rail", "train_rail", [["menu", "Menu"], ["end", "Train on end"]])
	# The Data editor (data_page.gd): the game's words, numbers and colours.
	var drow := _row()
	var db := _button(data_page.TEXT["button"], open.bind("data"), drow)
	db.set_meta("setting", "data")
	db.custom_minimum_size.x = 200.0
	_primary(db)
	var dn := _label(data_page.TEXT["button_note"], 0.0, DIM)
	dn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drow.add_child(dn)

	_section("Marks")
	var p = main.player
	for part in Bonds.PARTS:
		var row := _row()
		row.add_child(_label(Bonds.PART_NAMES[part], 70.0))
		var info: Dictionary = main.profile.bonds.get(part, {})
		var id: String = info.get("id", "")
		row.add_child(_small("<", _cycle_bond.bind(part, -1)))
		row.add_child(_label(Bonds.BONDS[id]["name"] if id != "" else "none", 150.0, GOLD if id != "" else DIM))
		row.add_child(_small(">", _cycle_bond.bind(part, 1)))
		if id != "":
			var step: int = p.bonds[part].step if p.bonds.has(part) else 1
			row.add_child(_small("-", _set_step.bind(part, step - 1)))
			row.add_child(_label("step %d" % step, 64.0))
			row.add_child(_small("+", _set_step.bind(part, step + 1)))
	var mrow := _row()
	_button("Fill essence", _fill, mrow)
	_button("Clear all marks", _clear_marks, mrow)

	_section("Climb")
	var trow := _row()
	for id in Towers.ORDER:
		var b := _button(Towers.TOWERS[id]["short"], _dev_tower.bind(id), trow)
		b.disabled = id == main.tower and not main.choosing_tower
	var frow := _row()
	frow.add_child(_label("Floor", 70.0))
	frow.add_child(_small("-", _dev_floor.bind(main.floor_num - 1)))
	frow.add_child(_label("%d" % main.floor_num, 40.0, GOLD))
	frow.add_child(_small("+", _dev_floor.bind(main.floor_num + 1)))
	var summit := int(main.tower_data().get("summit", 0))
	if summit > 0:
		_button("Go to %s" % main.beast_name(), _dev_floor.bind(summit), frow)

	_section("Puzzles (every floor of rooms gets this kind)")
	var zrow := _grid(3, 6)
	var Catalog = load("res://scripts/puzzles/catalog.gd")
	var zb := _button("Usual mix", _dev_puzzle.bind(""), zrow)
	zb.disabled = Catalog.forced == ""
	for kind in Catalog.TYPES:
		var kb := _button(Catalog.display_name(kind, main.tower), _dev_puzzle.bind(kind), zrow)
		kb.disabled = Catalog.forced == kind

	_section("Practice a beast (full health)")
	var brow := _grid(3, 6)
	for id in Towers.ORDER:
		if Towers.TOWERS[id].has("beast_kind"):
			_button(Towers.TOWERS[id]["short"], _dev_beast.bind(id), brow)

	_section("Spawn a monster")
	var grid := _grid(4, 6)
	for kind in EnemyScript.TYPES.keys().filter(func(k): return k != "familiar"):
		_button(kind.capitalize(), _dev_spawn.bind(kind), grid)

	_section("Mirror images (mirror.gd)")
	var irow := _row()
	_button("Spawn a mirror image", _dev_spawn.bind(main.MirrorScript.THEME), irow)
	var mb := _button("Mirror room on the next floor", _dev_mirror_room, irow)
	mb.disabled = main.MirrorScript.force

	_section("Rival climbers (rivals.gd): one beside you")
	var rrow := _grid(3, 6)
	for k in [["trade", "Trade"], ["duel", "Duel"], ["team", "Team up"], ["rescue", "Wounded"]]:
		_button(k[1], _dev_rival.bind(k[0]), rrow)
	var rb := _button("Next floor", _dev_rival_floor, rrow)
	rb.disabled = main.RivalsScript.force

	_section("Gear (give yourself any weapon, armor or piece)")
	var ggrid := _grid(4, 6)
	var worn: Array = p.carried_gear()
	for id in Weapons.ORDER:
		if id != "fists":
			var gb := _button(Weapons.WEAPONS[id]["name"], _dev_gear.bind(id), ggrid)
			gb.disabled = id in worn
	for id in Gear.ARMOR_ORDER:
		var ab := _button(Gear.ARMOR[id]["name"], _dev_gear.bind(id), ggrid)
		ab.disabled = id == p.gear_id("armor")
	for id in Gear.PIECE_ORDER:
		var pb := _button(Gear.PIECES[id]["name"], _dev_gear.bind(id), ggrid)
		pb.disabled = id in worn and Gear.slot_of(id) != "ring"
	_button("Take off the pieces", _dev_strip, ggrid)

	_section("Finds (dropped at your feet) and named pieces")
	var fgrid := _grid(4, 6)
	for r in ["fine", "rare", "masterwork", "storied"]:
		_button("A %s find" % Gear.RARITIES[r]["name"], _dev_find.bind(r), fgrid)
	for n in Gear.NAMED_ORDER:
		_button(Gear.NAMED[n]["name"], _dev_named.bind(n), fgrid)

	_section("Items (onto your belt)")
	var igrid := _grid(4, 6)
	for id in Items.ORDER:
		var ib := _button(Items.ITEMS[id]["name"], _dev_item.bind(id), igrid)
		ib.disabled = p.item_room(id) != ""
	_button("Empty the belt", _dev_empty_belt, igrid)

	_section("Secret essences (your path and its flow)")
	var srow := _row()
	var prof = main.profile
	srow.add_child(_label("%s  ·  %d banked  ·  step %d" % [Secret.display(prof.path) if prof.path != "" else "no path", int(prof.flow), prof.flow_step()], 230.0, GOLD if prof.path != "" else DIM))
	for k in Secret.ORDER:
		var pb := _button(Secret.display(k), _dev_path.bind(k), srow)
		pb.disabled = prof.path == k
	var frow2 := _row()
	for fb in [_button("+25 flow", _dev_flow.bind(25.0), frow2), _button("+100 flow", _dev_flow.bind(100.0), frow2), _button("Reset path", _dev_reset_path, frow2)]:
		fb.disabled = prof.path == ""
	_button("Show the choice", _dev_offer_path, frow2)
	load("res://scripts/vessel_page.gd").dev_row(self)  # an empty or a full vessel
	_dev_makers()

	SecretPage.dev_section(self)  # the secret bonds: grant one at depth 1 or 2, or clear it
	TechniquePage.dev_section(self)  # the Unbound (technique_page.gd)
	TreeView.dev_section(self)  # the tree's choices (tree_view.gd)

	_section("Cheats")
	var crow := _row()
	_button("No dying: %s" % ("on" if main.dev_no_death else "off"), _toggle_no_death, crow)
	_button("Heal", _heal, crow)
	_button("Clear the room", _clear_room, crow)
	if main.trap_view != null:
		_button("Show traps: %s" % ("on" if main.trap_view.show_all else "off"), _toggle_traps, crow)
	var prow := _row()
	_button("Speed readout: %s" % ("on" if main.hud.show_perf else "off"), _toggle_perf, prow)
	if toast != "":
		_text(toast, GOLD, true)
	_footer()


# --- actions -----------------------------------------------------------------

## Dev tools for the Makers (makers.gd), to try them on the phone.
func _dev_makers() -> void:
	var mk = main.makers
	if mk == null:
		return
	_section("The Makers (fragments, interest, meetings)")
	var prof = main.profile
	var bits: Array = ["Fragments %d (%d needed)" % [Makers.fragment_count(prof), int(Makers.REVEAL["fragments"])]]
	for m in Makers.ORDER:
		bits.append("%s %d / %d" % [Makers.MAKERS[m]["short"], int(mk.interest(m)), int(mk.threshold(m))])
	var c: Dictionary = Makers.core(prof)
	if not c.is_empty():
		bits.append("core: " + Makers.SECRET_BONDS[c["bond"]]["Name"])
	_text("  ·  ".join(bits), DIM)
	var row := _grid(4, 6)
	_button("Add a fragment", _dev_fragment, row)
	for m in Makers.ORDER:
		_button("+100 %s" % Makers.MAKERS[m]["short"], _dev_interest.bind(m), row)
	var row2 := _grid(4, 6)
	_button("Meet a Maker now", _dev_meet, row2)
	_button("A glimpse now", _dev_glimpse, row2)
	_button("A fragment on this floor", _dev_place_fragment, row2)
	_button("Clear the Makers", _dev_clear_makers, row2)


func _dev_fragment() -> void:
	var m: String = main.makers.dev_fragment()
	_say("A fragment of %s (%d found)" % [Makers.MAKERS[m]["name"], Makers.fragment_count(main.profile)])


func _dev_interest(m: String) -> void:
	main.makers.dev_interest(m, 100.0)
	_say("%s: interest %d" % [Makers.MAKERS[m]["Name"], int(main.makers.interest(m))])


func _dev_meet() -> void:
	if main.makers.dev_meet() == "":
		_say("No Maker to meet")
		return
	close()  # (it shows itself once the menu has closed)


func _dev_glimpse() -> void:
	main.makers.start_glimpse(main.makers.dev_choice(), Makers.GLIMPSE["kinds"][randi() % Makers.GLIMPSE["kinds"].size()])
	close()


func _dev_place_fragment() -> void:
	var mk = main.makers
	mk.setup_floor(true)
	if mk.fragment.is_empty():
		_say("No secret room or vault on this floor")
	else:
		_say("A fragment waits in this floor's %s" % ("secret room" if mk.fragment["src"] == "secret" else "vault"))


func _dev_clear_makers() -> void:
	main.makers.dev_clear()
	_say("The Makers forget you")

func _leave_title() -> void:
	if not main.profile.created:
		StartPages.begin_start(self)  # a new climber: the introduction, the name, the look, the questions
		return
	Engine.set_meta("sixfold_title_seen", true)
	close()


## The climber picker (climbers_page.gd): six slots, from the title.
func _page_climbers() -> void:
	ClimbersPage.build(self)


## The title with the climber picker over it (after deleting the current climber).
func open_climbers() -> void:
	open("title")
	open("climbers")


## The climber picker's figure: the climber screen's drawing in a slot's
## look, with a soft light on each mark in its bond's colour.
func figure_into(b, look: Dictionary, bonds: Dictionary) -> void:
	BodyView._figure(b, look)
	for part in bonds:
		var info: Dictionary = bonds[part]
		if not BodyView.SPOTS.has(part) or not Bonds.BONDS.has(info.get("id", "")):
			continue
		var col: Color = Bonds.BONDS[info["id"]]["color"]
		var a := 0.5 if bool(info.get("faint", false)) else 1.0
		UI.glow_into(b, BodyView.SPOTS[part], 22.0, col, 1.6 * a)
		b.dot(BodyView.SPOTS[part], 6.0, Color(col.lightened(0.35), 0.9 * a))


## The opening (start_pages.gd, drawn by opening.gd), and a new climber's
## start: the name and pronouns, and (after the look) the questionnaire.
func _page_intro() -> void:
	StartPages.build_intro(self)


## The walk to court (city_walk.gd): the Entity asks where you grew up
## ("home"), then you walk that city to its Noble's gates ("walk").
func _page_home() -> void:
	StartPages.build_home(self)


func _page_walk() -> void:
	StartPages.build_walk(self)


func _page_create_name() -> void:
	StartPages.build_name(self)


## The Noble's court (court.gd): its gates, the Noble's greeting, the Noble
## sending you to the station.
func _page_court() -> void:
	Court.build(self)


func _page_quiz() -> void:
	StartPages.build_quiz(self)


## The appearance editor (appearance_page.gd): a new climber's, ending in Next (the questions)...
func _page_create() -> void:
	look_from = ""
	look_page.build("create")


## ...or later, from the climber screen or your car on the train.
func _page_appearance() -> void:
	look_page.build("edit")


## The climber screen on the Unbound's Techniques tab (technique_tab.gd).
func open_techniques() -> void:
	_set_climber_tab(TechTab.TAB_ID)


## Opens the appearance editor; Back returns to `from` ("climber", or the
## usual place: the train, the pause menu or the title).
func open_appearance(from := "") -> void:
	look_from = from
	open("appearance", opened_direct if from == "climber" else true)


func _restart() -> void:
	close()
	get_tree().reload_current_scene()


## Exit: back to the title screen (the climb is left where it is: the next
## Continue starts a new one).
func exit_to_title() -> void:
	if Engine.has_meta("sixfold_title_seen"):
		Engine.remove_meta("sixfold_title_seen")
	if main != null and get_tree().current_scene == main:
		close()
		get_tree().reload_current_scene()
	else:
		open("title")  # (tests run the room outside a scene: show the title at once)


func _quit_game() -> void:
	get_tree().quit()


func _new_climber() -> void:
	close()
	main.new_climber()


func _cycle_bond(part: String, by: int) -> void:
	var ids: Array = [""]
	ids.append_array(Bonds.BONDS.keys())
	var cur: String = main.profile.bonds.get(part, {}).get("id", "")
	var i := (ids.find(cur) + by + ids.size()) % ids.size()
	main.dev_set_mark(part, ids[i], 1)
	open("dev")


func _set_step(part: String, step: int) -> void:
	var id: String = main.profile.bonds.get(part, {}).get("id", "")
	if id != "":
		main.dev_set_mark(part, id, clampi(step, 1, 5))
	open("dev")


func _fill() -> void:
	for b in main.player.bonds.values():
		b.essence = b.capacity()
		b.burned = false
		b.paralyzed = false
	_say("Every mark is full")


func _clear_marks() -> void:
	for part in Bonds.PARTS:
		main.dev_set_mark(part, "", 1)
	_say("Marks cleared")


func _dev_tower(id: String) -> void:
	main.dev_tower(id)
	_say("Now in %s" % Towers.TOWERS[id]["name"])


func _dev_floor(n: int) -> void:
	main.dev_floor(maxi(n, 1))
	_say("Floor %d" % main.floor_num)


func _dev_beast(id: String) -> void:
	main.dev_beast(id)
	close()  # straight into the fight


func _dev_puzzle(kind: String) -> void:
	main.dev_puzzle(kind)
	_say("Puzzles: %s (floor %d)" % [kind.capitalize() if kind != "" else "the usual mix", main.floor_num])


func _dev_spawn(kind: String) -> void:
	main.dev_spawn(kind)
	_say("Spawned: %s" % kind.capitalize())


## A rival climber beside you, wanting `kind` (rivals.gd MEETINGS).
func _dev_rival(kind: String) -> void:
	var p = main.player
	if p == null or main.rivals == null:
		return
	var at: Vector2 = main.walkable_point(p.global_position, p.global_position + Vector2(90, 0), 20.0)
	var enc: Dictionary = main.rivals.add(at, -1, kind)
	_say("%s waits beside you" % enc["rival"]["name"])


func _dev_rival_floor() -> void:
	main.RivalsScript.force = true
	_say("The next floor of rooms will hold another climber")


func _dev_mirror_room() -> void:
	main.MirrorScript.force = true
	_say(main.MirrorScript.TEXT["forced"])


func _dev_gear(id: String) -> void:
	main.dev_give_gear(id)
	_say("Now carrying: %s" % Gear.display(id))


func _dev_find(r: String) -> void:
	var g: Dictionary = main.find_gear("", 0, r)
	main.drop_gear(main.player.global_position + Vector2(0, 30), g, true)
	_say("At your feet: %s" % Gear.display(g))


func _dev_named(n: String) -> void:
	var g: Dictionary = Gear.make_named(n)
	main.drop_gear(main.player.global_position + Vector2(0, 30), g, true)
	_say("At your feet: %s" % Gear.display(g))


func _dev_item(id: String) -> void:
	main.player.add_item(id)
	_say("On your belt: %s (%d)" % [Items.ITEMS[id]["name"], main.player.item_count(id)])


func _dev_empty_belt() -> void:
	main.player.items = {}
	main.player.item_sel = ""
	_say("Your belt is empty")


func _dev_strip() -> void:
	for slot in Gear.PIECE_SLOTS:
		main.dev_give_gear("-" + slot)
	_say("Took off every piece but the weapons and the chest piece")


func _toggle_no_death() -> void:
	main.dev_no_death = not main.dev_no_death
	open("dev")


## The dev readout: frame rate, frame time, draw calls, nodes, monsters, traps and lights.
func _toggle_perf() -> void:
	main.hud.show_perf = not main.hud.show_perf
	Engine.set_meta("sixfold_perf", main.hud.show_perf)  # (kept across a restart)
	open("dev")


func _toggle_traps() -> void:
	main.trap_view.show_all = not main.trap_view.show_all
	open("dev")


func _dev_path(kind: String) -> void:
	main.dev_set_path(kind)
	_say("Path: %s" % Secret.display(kind))


func _dev_flow(amount: float) -> void:
	main.dev_add_flow(amount)
	_say("Flow %d (step %d)" % [int(main.profile.flow), main.profile.flow_step()])


func _dev_reset_path() -> void:
	main.reset_path()
	_say("Path reset")


func _dev_offer_path() -> void:
	main.reset_path()
	close()
	main.offer_path()


func _heal() -> void:
	var p = main.player
	p.hp = p.max_hp
	p.rest_fatigue()
	p.sta = p.max_sta
	if p.dead:
		p.dead = false
		p.set_physics_process(true)
	_say("Healed")


func _clear_room() -> void:
	for e in main.enemies():
		e.submerged = false
		e.take_hit(99999.0, Vector2.ZERO, 0.0)
	_say("Room cleared")


func _say(text: String) -> void:
	toast = text
	toast_t = 2.0
	open(page)


# --- settings ----------------------------------------------------------------

static func load_settings() -> void:
	if settings_loaded:
		return
	settings_loaded = true
	if Engine.has_meta("sixfold_test"):
		return
	load_settings_from(SETTINGS_PATH)


static func load_settings_from(path: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for k in settings:
		settings[k] = cfg.get_value("settings", k, settings[k])
	if not UI.UI_SIZES.has(str(settings["ui_size"])):
		settings["ui_size"] = "normal"
	settings["store_upgrades"] = settings["store_upgrades"] is bool and bool(settings["store_upgrades"])  # (anything odd in the file: folded)
	if not UI.WORLD_ZOOMS.has(str(settings["world_zoom"])):
		settings["world_zoom"] = "normal"
	if not str(settings["cues"]) in CombatData.CUES["order"]:
		settings["cues"] = String(CombatData.CUES["default"])
	settings.erase("condense")  # (the old "To crystals" setting: the share is fixed now, essence_flow.gd SPLIT)
	settings.erase("split")
	if not bool(settings["abilities_tab"]):
		# (Saved before the Abilities tab: the climber screen opens on it once.)
		settings["abilities_tab"] = true
		settings["climber_tab"] = "abilities"


static func save_settings() -> void:
	if Engine.has_meta("sixfold_test"):
		return
	save_settings_to(SETTINGS_PATH)


static func save_settings_to(path: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	for gone in ["condense", "split"]:  # (the old "To crystals" setting: no longer kept)
		if cfg.has_section_key("settings", gone):
			cfg.erase_section_key("settings", gone)
	cfg.save(path)


func apply_settings() -> void:
	if main == null:
		return
	if main.audio != null:
		main.audio.set_levels(float(settings["music"]), float(settings["sounds"]))
	if main.hud != null:
		main.hud.show_help = bool(settings["help"])
		main.hud.hud_scale = float(UI.HUD_SCALES.get(str(settings["hud_scale"]), 1.0))
	main.apply_view_scale()
	if main.lighting != null:
		# Lighting quality: unset, it starts on what suits the device (lighting.gd).
		if not main.lighting.QUALITY.has(str(settings["lighting"])):
			settings["lighting"] = main.lighting.default_quality()
		main.lighting.set_quality(str(settings["lighting"]))
	Particles.set_level(str(settings["effects"]))  # (sparks, embers and glints: Low, Medium or High)
	CombatData.cue_level = str(settings["cues"]) if str(settings["cues"]) in CombatData.CUES["order"] else String(CombatData.CUES["default"])  # (Combat cues: Full, Clear or Minimal)


func _set_setting(key: String, value) -> void:
	settings[key] = value
	save_settings()
	apply_settings()


# --- building blocks -----------------------------------------------------------

## A page's heading: an eyebrow (a small gothic label: where it belongs), the
## title in the display face, a line under it, and an ornamental rule. On a
## rail page, Close sits at its right (a phone: the title and its line share
## one row, to save height).
func _header(text: String, sub: String, eyebrow := "") -> void:
	text = UI.title_case(text)
	var small := compact() and page != "title"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.set_meta("arrange", "title")  # (its name in Arrange mode: arrange_ui.gd)
	box.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# (Grenze Gotisch's line is tall for its letters: the lines overlap a little)
	col.add_theme_constant_override("separation", -6 if small else -9)
	row.add_child(col)
	if eyebrow != "" and not small:
		var e := Label.new()
		e.text = eyebrow
		UI.style_label(e, "eyebrow", UI.SIZE_EYEBROW, Color(GOLD, 0.75))
		col.add_child(e)
	var l := Label.new()
	l.text = text
	UI.style_label(l, "display", 26 if small else UI.SIZE_HEADING, GOLD)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 2)
	if small:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		col.add_child(line)
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		line.add_child(l)
		if sub != "":
			var s := _label(sub, 0.0, DIM)
			UI.style_label(s, "body", 14, DIM)
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# Beside the title while it fits there on one line; on a narrower
			# screen under it, wrapped, so no words are lost.
			var closes: bool = rail_showing() and page in RAIL_ROOTS
			var room: float = _page_width() - l.get_minimum_size().x - 14.0 - (88.0 + 14.0 + 30.0 if closes else 0.0)
			if s.get_minimum_size().x <= room:
				s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				line.add_child(s)
			else:
				s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				s.custom_minimum_size.x = 120.0
				col.add_theme_constant_override("separation", -2)
				col.add_child(s)
	else:
		col.add_child(l)
		if sub != "":
			var s := Label.new()
			s.text = sub
			s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			s.custom_minimum_size.x = 360.0
			UI.style_label(s, "body", UI.SIZE_BODY, DIM)
			col.add_child(s)
	if rail_showing() and page in RAIL_ROOTS:
		# Close, and the key that does the same.
		var right := HBoxContainer.new()
		right.add_theme_constant_override("separation", 8)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER if small else Control.SIZE_SHRINK_BEGIN
		row.add_child(right)
		var hint := ""
		if main != null and not main.touch_active:
			var key := "Esc"
			if page == "climber" and opened_direct:
				key = "Tab"
			elif page == "inventory" and opened_direct:
				key = "I"
			hint = Controls.pad_text("{b}", main.pad_ps) if main.pad_active else key
		if hint != "":
			var hl := _key_hint(hint)
			hl.custom_minimum_size.x = 0.0
			right.add_child(hl)
		var b := _button("Close", close, right)
		b.custom_minimum_size = Vector2(88.0 if small else 96.0, 32.0 if small else 34.0)
		b.add_theme_font_size_override("font_size", 15)
		b.set_meta("back", true)
		b.set_meta("close", true)
		b.focus_mode = Control.FOCUS_NONE
	_rule()


func _rule() -> void:
	var r := Rule.new()
	r.custom_minimum_size.y = 8.0 if compact() else 12.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(r)


## A double rule with a gilt diamond in the middle (ui.gd draw_divider).
class Rule extends Control:
	const UI := preload("res://scripts/ui.gd")

	func _draw() -> void:
		UI.draw_divider(self, Vector2(0, size.y * 0.5 - 1.5), Vector2(size.x, size.y * 0.5 - 1.5), Color(UI.GOLD, 0.7))


## Tabs: a row of buttons, the current one gilded.
func _tabs(list: Array, current: String, choose: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_meta("arrange", "tabs")
	box.add_child(row)
	# Q and E (LB and RB) switch tabs too: their keys either side.
	var keys := ["", ""]
	if main != null and not main.touch_active:
		keys = [Controls.pad_name("lb", main.pad_ps), Controls.pad_name("rb", main.pad_ps)] if main.pad_active else ["Q", "E"]
	if keys[0] != "":
		row.add_child(_key_hint(keys[0]))
	for t in list:
		var b := _button(t[1], choose.bind(t[0]), row)
		b.custom_minimum_size = Vector2(112.0, 32.0) if compact() else Vector2(124.0, 34.0)
		b.add_theme_font_size_override("font_size", 16 if compact() else 17)
		b.set_meta("tab", t[0])
		_tab_look(b, t[0] == current)
	if keys[1] != "":
		row.add_child(_key_hint(keys[1]))
	_gap(0 if compact() else 2)


func _key_hint(key: String) -> Label:
	var l := _label(key, 30.0, FAINT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_label(l, "mono", 11, FAINT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## A tab: a pill, the chosen one washed in gilt with a gilt edge.
func _tab_look(b: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed"]:
		var bg := Color(1, 1, 1, 0.035)
		var edge := Color(UI.LINE_HI, 0.55)
		if on:
			bg = Color(UI.GILT, 0.2 if state == "normal" else 0.28)
			edge = Color(UI.GILT, 0.75)
		elif state != "normal":
			bg = Color(1, 1, 1, 0.07)
			edge = Color(UI.GILT, 0.45)
		var st := UI.box(bg, edge, 16)
		_button_margins(st)
		b.add_theme_stylebox_override(state, st)
	var f := UI.focus_box()
	(f as StyleBoxFlat).set_corner_radius_all(18)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_color_override("font_color", GOLD if on else DIM)
	b.add_theme_color_override("font_hover_color", GOLD if on else TEXT)
	b.add_theme_color_override("font_focus_color", GOLD if on else TEXT)


## The gilded look of the main button on a page (or the current tab).
func _primary(b: Button) -> void:
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, UI.primary_box(state))
	b.add_theme_color_override("font_color", UI.GILT_HI)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.75))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.93, 0.75))


## The bottom of a page: Back (or Close, for a screen opened by its key) and
## which key does the same.
func _footer() -> void:
	if rail_showing() and page in RAIL_ROOTS:
		return  # (the rail and the header's Close do this)
	var pinned: bool = page in PINNED_FOOTER
	if not pinned:
		_gap(4)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.set_meta("arrange", "footer")
	(foot if pinned else box).add_child(row)
	var closing := _back_page() == "" and page != "mark"
	var prev: Button = null
	var next: Button = null
	if page == "mark":
		# A mark's page: the marks either side of it, and Back to the cards.
		var order := mark_order()
		var i := order.find(mark_part)
		prev = _button("<   " + _part_title(order[(i - 1 + order.size()) % order.size()]), _cycle.bind(-1), row)
	var b := _button("Close" if closing else "Back", go_back, row)
	b.custom_minimum_size.x = 150.0 if page == "mark" else 180.0
	b.set_meta("back", true)
	if page == "mark":
		var order := mark_order()
		var i := order.find(mark_part)
		next = _button(_part_title(order[(i + 1) % order.size()]) + "   >", _cycle.bind(1), row)
		for x in [prev, next]:
			x.custom_minimum_size.x = 150.0
			UI.keep_text(x)  # (its words whole: smaller, then wrapped, never cut)
			x.add_theme_color_override("font_color", DIM)
	var hint := ""
	if main != null and not main.touch_active:
		var key := "Esc"
		if page == "climber" and closing:
			key = "Tab / Esc"
		elif page == "inventory" and closing:
			key = "I / Esc"
		elif page == "mark":
			key = "Esc  ·  Q / E"
		hint = Controls.pad_text("{b}" + ("  ·  {lb} / {rb}" if page == "mark" else ""), main.pad_ps) if main.pad_active else key
	if hint != "":
		var l := _label(hint, 0.0, FAINT)
		UI.style_label(l, "mono", 11, FAINT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)


## A body part's mark by name (its bond), or the part itself if unmarked.
func _part_title(part: String) -> String:
	var info: Dictionary = main.profile.bonds.get(part, {})
	return Bonds.BONDS[info["id"]]["name"] if not info.is_empty() else Bonds.PART_NAMES[part]


func _section(text: String, parent: Node = null) -> void:
	var to: Node = parent if parent != null else box
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	to.add_child(gap)
	var l := Label.new()
	l.text = text
	UI.style_label(l, "eyebrow", UI.SIZE_EYEBROW + 1, Color(GOLD, 0.82))
	to.add_child(l)


func _text(text: String, color: Color, centered := false) -> void:
	var l := Label.new()
	l.text = Pronouns.fill(text)  # (a line that speaks of the climber: their pronouns)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 300.0
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	box.add_child(l)


## A smaller, dimmer paragraph.
func _note(text: String) -> void:
	_text(text, DIM)
	var l: Label = box.get_child(box.get_child_count() - 1)
	l.add_theme_font_size_override("font_size", UI.SIZE_BODY)


func _label(text: String, width: float, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = width
	l.add_theme_color_override("font_color", color)
	return l


## A name and a value, in a two-column grid.
func _pair(grid: GridContainer, name: String, value: String, col := TEXT) -> void:
	grid.add_child(UI.style_label(_label(name, 130.0, DIM), "display", 17, DIM))  # (a label: gothic)
	grid.add_child(_label(value, 0.0, col))


func _gap(h := 6) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	box.add_child(c)


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	box.add_child(r)
	return r


func _grid(columns: int, gap := 8, vgap := -1) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap if vgap < 0 else vgap)
	box.add_child(g)
	return g


func _button(text: String, action: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	if parent is GridContainer:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	(parent if parent != null else box).add_child(b)
	return b


func _small(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(38, 38)
	b.pressed.connect(action)
	return b


func _slider(text: String, key: String) -> void:
	var row := _row()
	var name_label := UI.style_label(_label(text, 120.0), "display", 18, TEXT)
	row.add_child(name_label)
	var s := HSlider.new()
	# Keys and controller: a focused slider lights up gold (left and right move it).
	s.focus_entered.connect(func():
		name_label.add_theme_color_override("font_color", GOLD)
		s.modulate = Color(1.0, 0.85, 0.55))
	s.focus_exited.connect(func():
		name_label.add_theme_color_override("font_color", TEXT)
		s.modulate = Color.WHITE)
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(settings[key])
	s.custom_minimum_size = Vector2(220, 38)
	s.scrollable = false  # (the mouse wheel scrolls the page, not the volume)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(v): _set_setting(key, v))
	s.set_meta("setting", key)  # (the Entity's explanation of it: entity_help.gd)
	row.add_child(s)


func _toggle(text: String, key: String) -> void:
	var b := CheckButton.new()
	b.text = text
	b.button_pressed = bool(settings[key])
	b.custom_minimum_size.y = 38
	b.toggled.connect(func(on): _set_setting(key, on))
	b.set_meta("setting", key)  # (the Entity's explanation of it: entity_help.gd)
	box.add_child(b)


static func _button_margins(s: StyleBox) -> void:
	UI.button_margins(s)


func _make_theme() -> Theme:
	UI.setup_fonts()
	return UI.theme()  # (ui.gd: the fonts, buttons, toggles, sliders and scroll bars)


# --- drawn parts -----------------------------------------------------------------------

## An inventory slot: a square button with its icon drawn in code. The one
## in hand (or the quick item) is gilded; empty slots are dim; planned ones
## are locked.
class Slot extends Button:
	const Art := preload("res://scripts/icon_art.gd")
	const ItemPool := preload("res://scripts/item_pool.gd")
	const Gear := preload("res://scripts/gear.gd")
	const Essence := preload("res://scripts/essence.gd")
	const Items := preload("res://scripts/items.gd")
	const UI := preload("res://scripts/ui.gd")

	var kind := ""  # gear, item, heir, rune or floor
	var id := ""
	var slot_id := ""  # heirlooms: the slot
	var on := false
	var picked := false  # its details are showing
	var empty := false
	var locked := false
	var count := -1
	var tint := Color.WHITE
	var corner := ""  # a small label in the top left (the weapon key)
	var rec = null  # gear: the record, so wear shows (cracks and a condition bar)
	var slot_name := ""  # gear and heirlooms: shown faintly in an empty slot
	var wear := -1.0  # a Common piece's condition, 0 to 1 (-1: doesn't wear)
	var kept := false  # gear you wear that is also your heirloom
	var price := 0  # the train's store: a price, drawn as a gem and a number
	var price_kind := ""
	var price_ok := true  # false: you can't pay it (the number is red)
	var better := 0  # the Loadout and store: +1 beats what you'd wear (a green up arrow), -1 worse (red, down)
	var tag := ""  # a small tag in the bottom left ("Pack", "Set": where a worn piece comes from)
	var line := ""  # a row of a list (the store's, store_page.gd): its name, drawn beside the icon, the price and arrow at its right

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		var normal := UI.slot(on)
		var hover := UI.slot(on)
		hover.bg_color = hover.bg_color.lightened(0.06)
		hover.border_color = UI.GOLD if on else Color(UI.GOLD, 0.45)
		if kind == "floor":
			normal.border_color = Color(UI.GOLD, 0.6)
			normal.set_border_width_all(1)
			normal.draw_center = true
		add_theme_stylebox_override("normal", normal)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", hover)
		add_theme_stylebox_override("disabled", normal)
		var f := StyleBoxFlat.new()
		f.draw_center = false
		f.border_color = UI.GOLD
		f.set_border_width_all(2)
		f.set_corner_radius_all(7)
		f.set_expand_margin_all(3)
		add_theme_stylebox_override("focus", f)

	func _draw() -> void:
		if line != "":
			_draw_row()
			return
		# A slot's name is a label (the gothic face); counts and prices are
		# numbers (tabular figures).
		var font := UI.font("mono")
		var label := UI.font("display")
		var c := size / 2.0
		var s := size.x * 0.33
		# Gear better than Common glows in its rarity's colour (the icon draws
		# the glow) and has a faint edge of it; anything else gets a soft
		# inner light in its own colour.
		var fancy: bool = rec != null and kind in ["gear", "heir", "floor"] and Gear.rarity(rec) != "common"
		if not empty and not locked and not fancy:
			var b := UI.Draw.Batch.new()
			Art.soft(b, c, size.x * 0.5, Color(tint if kind != "item" else Items.color(id), 0.26 if on else 0.17))
			b.flush(self)
		if picked:
			draw_rect(Rect2(Vector2(4, size.y - 4), Vector2(size.x - 8, 2)), Color(UI.GOLD, 0.85))
		if fancy:
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(Gear.rarity_color(rec), 0.45), false, 1.0)
		if locked:
			UI.draw_lock(self, c + (Vector2(0, -5) if slot_name != "" else Vector2.ZERO), s * 0.7, Color(UI.FAINT, 0.8))
			if slot_name != "":
				UI.draw_text(self, label, Vector2(0, size.y - 6.0), slot_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(UI.FAINT, 0.9))
			return
		match kind:
			"gear", "heir", "floor":
				if id != "" or (kind == "gear" and not empty):
					Gear.draw_icon(self, rec if rec != null else id, c, s, tint if not empty else Color(tint, 0.3))
				elif slot_name != "":
					UI.draw_text(self, label, Vector2(0, c.y + 5.0), slot_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(UI.FAINT, 0.9))
				else:
					draw_arc(c, s * 0.55, 0.0, TAU, 24, Color(UI.FAINT, 0.45), 1.5, true)
				if wear >= 0.0:
					var wb := UI.Draw.Batch.new()
					UI.wear_into(wb, Rect2(Vector2(6, size.y - 8), Vector2(size.x - 12, 3)), wear)
					wb.flush(self)
				if rec != null and not empty and ItemPool.has_pool(rec):
					# An essence item's own pool (item_pool.gd): a small flat bar along the top.
					ItemPool.draw_bar(self, Rect2(Vector2(14, 3), Vector2(size.x - 28, 3)), rec)
				if kept:
					var kb := UI.Draw.Batch.new()
					UI.gem_into(kb, Vector2(size.x - 8, 8), 3.5, UI.GOLD)
					kb.flush(self)
			"item":
				Items.draw_icon(self, id, c + Vector2(0, -1), s, 1.0 if count > 0 else 0.22)
				if count >= 0:
					var t := str(count)
					var fs := 16
					var at := Vector2(size.x - 6.0 - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, size.y - 6.0)
					draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
					UI.draw_text(self, font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.GOLD if on else (UI.TEXT if count > 0 else UI.FAINT))
			"belt":
				for k in 8:
					var a0 := TAU * k / 8.0
					draw_arc(c, s * 0.55, a0, a0 + TAU / 16.0, 4, Color(UI.FAINT, 0.5), 1.5, true)
			"rune":
				Items.draw_rune_icon(self, tint, c, s)
			"vessel":  # (id: the vessel's code, vessel.gd)
				var V = load("res://scripts/vessel.gd")
				V.draw_icon(self, c + Vector2(0, -1), s, V.decode(id))
			"crystal":
				Items.draw_crystal_icon(self, tint, c, s, 1.0 if count > 0 else 0.22)
				if count > 0:
					var t := str(count)
					var at := Vector2(size.x - 5.0 - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, size.y - 5.0)
					draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9))
					UI.draw_text(self, font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.TEXT)
		if corner != "":
			UI.draw_text(self, font, Vector2(5, 13), corner.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.GOLD if on else UI.DIM)
		if on and kind == "item":
			# The quick item: a small gilt-edged tag in the bottom left.
			var qw := label.get_string_size("Quick", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
			var qr := Rect2(Vector2(3, size.y - 15.0), Vector2(qw, 12.0))
			draw_style_box(UI.box(Color(UI.VOID, 0.85), Color(UI.GILT, 0.7), 3), qr)
			UI.draw_text(self, label, Vector2(qr.position.x + 4.0, qr.end.y - 2.5), "Quick", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.GILT_HI)
		if kind == "floor":
			UI.draw_text(self, label, Vector2(5, 14), "New", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.GOLD)
		if better != 0 and not empty:
			var ab := UI.Draw.Batch.new()
			ab.dot(Vector2(size.x - 9, 9), 6.0, Color(UI.VOID, 0.75))
			UI.arrow_into(ab, Vector2(size.x - 9, 9), 4.2, better > 0, UI.GOOD if better > 0 else UI.BAD)
			ab.flush(self)
		if tag != "":
			var tw := label.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
			var trect := Rect2(Vector2(3, size.y - 15.0), Vector2(tw, 12.0))
			draw_style_box(UI.box(Color(UI.VOID, 0.85), Color(UI.GILT, 0.6), 3), trect)
			UI.draw_text(self, label, Vector2(trect.position.x + 4.0, trect.end.y - 2.5), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.GILT_HI)
		if price > 0:
			var gb := UI.Draw.Batch.new()
			if price_kind == "any":  # (train.gd ANY: any kind: a gold gem flanked by two small ones)
				UI.gem_into(gb, Vector2(6, 11), 3.0, Essence.color("fire"))
				UI.gem_into(gb, Vector2(12, 11), 3.0, Essence.color("water"))
				UI.gem_into(gb, Vector2(9, 7), 4.0, UI.GOLD)
			else:
				UI.gem_into(gb, Vector2(9, 9), 4.5, Essence.color(price_kind))
			gb.flush(self)
			var pt := str(price)
			draw_string_outline(font, Vector2(16, 14), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9))
			UI.draw_text(self, font, Vector2(16, 14), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.TEXT if price_ok else UI.BAD)


	## A row of a list: the icon in a square at the left (its count over
	## it), the name, then a tag ("Handy", "Best"), the price and the
	## better-or-worse arrow at the right.
	func _draw_row() -> void:
		var font := UI.font("mono")
		var label := UI.font("display")
		var h := size.y
		var c := Vector2(h * 0.5, h * 0.5)
		var s := h * 0.32
		var fancy: bool = rec != null and kind == "gear" and Gear.rarity(rec) != "common"
		var b := UI.Draw.Batch.new()
		if not empty:
			Art.soft(b, c, h * 0.45, Color(tint if kind != "item" else Items.color(id), 0.2))
		b.flush(self)
		if picked:
			draw_rect(Rect2(Vector2(4, h - 3), Vector2(size.x - 8, 2)), Color(UI.GOLD, 0.85))
		if fancy:
			draw_rect(Rect2(Vector2(2, 2), Vector2(h - 4, h - 4)), Color(Gear.rarity_color(rec), 0.45), false, 1.0)
		match kind:
			"gear":
				if not empty:
					Gear.draw_icon(self, rec if rec != null else id, c, s, tint)
				else:
					draw_arc(c, s * 0.55, 0.0, TAU, 20, Color(UI.FAINT, 0.45), 1.5, true)
			"item":
				Items.draw_icon(self, id, c + Vector2(0, -1), s, 1.0)
				if count > 0:
					var t := str(count)
					var at := Vector2(h - 4.0 - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, h - 4.0)
					draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.9))
					UI.draw_text(self, font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.GOLD)
		var right := size.x - 6.0
		var mid := h * 0.5
		if better != 0 and not empty:
			var ab := UI.Draw.Batch.new()
			UI.arrow_into(ab, Vector2(right - 6.0, mid), 5.0, better > 0, UI.GOOD if better > 0 else UI.BAD)
			ab.flush(self)
			right -= 16.0
		if price > 0:
			var pt := str(price)
			var pw := font.get_string_size(pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			UI.draw_text(self, font, Vector2(right - pw, mid + 5.0), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.TEXT if price_ok else UI.BAD)
			right -= pw + 4.0
			var gb := UI.Draw.Batch.new()
			if price_kind == "any":
				UI.gem_into(gb, Vector2(right - 9.0, mid + 2.0), 2.6, Essence.color("fire"))
				UI.gem_into(gb, Vector2(right - 3.0, mid + 2.0), 2.6, Essence.color("water"))
				UI.gem_into(gb, Vector2(right - 6.0, mid - 2.0), 3.6, UI.GOLD)
			else:
				UI.gem_into(gb, Vector2(right - 5.0, mid), 4.2, Essence.color(price_kind))
			gb.flush(self)
			right -= 14.0
		if tag != "":
			var tw := label.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
			var trect := Rect2(Vector2(right - tw, mid - 7.0), Vector2(tw, 13.0))
			draw_style_box(UI.box(Color(UI.VOID, 0.85), Color(UI.GILT, 0.6), 3), trect)
			UI.draw_text(self, label, Vector2(trect.position.x + 4.0, trect.end.y - 3.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.GILT_HI)
			right -= tw + 4.0
		var x := h + 4.0
		var room := maxf(right - x - 2.0, 20.0)
		var col: Color = UI.FAINT if empty else (Gear.rarity_color(rec).lightened(0.25) if fancy else UI.TEXT)
		var body := UI.font("body")
		var fs := UI.fit_floor(body, line, 15, room, 11)
		if body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room:
			UI.draw_text(self, body, Vector2(x, mid + 5.0), line, HORIZONTAL_ALIGNMENT_LEFT, room, fs, col)
		else:
			# A long name ("Fine Padded Armor of the Lantern" beside a price, an
			# arrow and a tag) wraps onto two lines, smaller if it must, then
			# three, so every letter shows (the hover help names it in full too).
			var most := 2
			var fs2 := 12
			while fs2 > UI.FIT_FLOOR and _row_lines(body, line, room, fs2) > most:
				fs2 -= 1
			if _row_lines(body, line, room, fs2) > most:
				most = 3
			var lh := body.get_height(fs2)
			var n := mini(_row_lines(body, line, room, fs2), most)
			var top := mid - lh * n * 0.5 + body.get_ascent(fs2)
			UI.draw_text_lines(self, body, Vector2(x, top), line, HORIZONTAL_ALIGNMENT_LEFT, room, fs2, most, col)

	## How many lines a row's name takes wrapped to `room` at size `fs`.
	func _row_lines(f: Font, text: String, room: float, fs: int) -> int:
		return maxi(1, int(round(f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, fs).y / maxf(f.get_height(fs), 1.0))))


## The big icon at the top of the inventory's details (and the record's heirlooms).
class SlotIcon extends Control:
	const Gear := preload("res://scripts/gear.gd")
	const Items := preload("res://scripts/items.gd")
	const UI := preload("res://scripts/ui.gd")
	var kind := ""
	var id := ""
	var rec = null  # gear: the record (wear shows as cracks)
	var tint := Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x * 0.5
		var b := UI.Draw.Batch.new()
		b.dot(c, r, UI.OUTLINE)
		b.dot(c, r - 1.5, Color(0.11, 0.1, 0.14))
		if kind != "lock" and kind != "empty" and kind != "heir":
			UI.glow_into(b, c, r * 0.95, tint if kind != "item" else Items.color(id), 0.9)
		b.arc(c, r - 1.5, PI * 1.05, PI * 1.6, 10, Color(1, 1, 1, 0.12), 1.5)
		b.flush(self)
		var s := size.x * 0.33
		match kind:
			"gear":
				Gear.draw_icon(self, rec if rec != null else id, c, s, tint)
			"item":
				Items.draw_icon(self, id, c, s)
			"rune":
				Items.draw_rune_icon(self, tint, c, s)
			"vessel":
				var V = load("res://scripts/vessel.gd")
				V.draw_icon(self, c, s, V.decode(id))
			"crystal":
				Items.draw_crystal_icon(self, tint, c, s)
			"lock":
				UI.draw_lock(self, c, s * 0.7, UI.FAINT)
			_:
				draw_arc(c, s * 0.55, 0.0, TAU, 24, Color(UI.FAINT, 0.5), 1.5, true)


## A small arrow beside a compared number: up (better) or down (worse).
class CompareArrow extends Control:
	const UI := preload("res://scripts/ui.gd")
	var up := true
	var tint := Color.WHITE

	func _draw() -> void:
		var b := UI.Draw.Batch.new()
		UI.arrow_into(b, size / 2.0, minf(size.x, size.y) * 0.45, up, tint)
		b.flush(self)


## The climber, drawn like the one in the tower (hooded, cloaked, outlined
## and shaded) but facing you, with each mark glowing on its body part in
## the bond's colour and a thin ring of the essence settled there. Unmarked
## parts are dark sockets; where the next mark is forming, a gold one.
class BodyView extends Control:
	const Bonds := preload("res://scripts/bonds.gd")
	const UnboundRef := preload("res://scripts/unbound.gd")
	const MakersRef := preload("res://scripts/makers.gd")
	const Essence := preload("res://scripts/essence.gd")
	const UI := preload("res://scripts/ui.gd")
	const Palette := preload("res://scripts/palette.gd")
	const AnimRef := preload("res://scripts/anim.gd")
	var main

	const ORDER := ["brow", "throat", "heart", "back", "hand", "legs"]  # top to bottom, as on the body
	## Where each mark sits on the figure (it's about 290 tall, centred).
	const SPOTS := {
		"brow": Vector2(0, -110), "throat": Vector2(0, -77), "heart": Vector2(-11, -47),
		"back": Vector2(24, -36), "hand": Vector2(-50, 9), "legs": Vector2(-11, 62),
	}
	const LEFT := ["heart", "hand", "legs"]  # labelled on the left
	const LABEL_Y := {"brow": -124, "throat": -84, "back": -40, "heart": -52, "hand": 8, "legs": 62}

	func _process(_delta: float) -> void:
		queue_redraw()  # the marks glow and pulse

	## A mark that has grown a step since last seen (essence drunk, a tincture, a
	## stair's banking) flares: a ring swelling out and rays turning (anim.gd "grow").
	var _steps := {}  # part -> the step its mark was last seen at
	var _grown := {}  # part -> when (msec) it last grew

	func _note_growth() -> void:
		var prof = main.profile
		var now := Time.get_ticks_msec()
		for part in prof.bonds:
			var st: int = prof.step_for_xp(float(prof.bonds[part]["xp"]))
			if _steps.has(part) and st > int(_steps[part]):
				_grown[part] = now
			_steps[part] = st

	func _flourish(k: float, c: Vector2) -> void:
		_note_growth()
		if _grown.is_empty():
			return
		var now := Time.get_ticks_msec()
		var span: float = AnimRef.num("grow", "time") * 1000.0
		for part in _grown.keys():
			var age := float(now - int(_grown[part]))
			if age > span or not main.profile.bonds.has(part):
				_grown.erase(part)
				continue
			var e := age / span
			var at: Vector2 = c + SPOTS[part] * k
			var col: Color = Bonds.BONDS[main.profile.bonds[part]["id"]]["color"]
			var reach: float = AnimRef.num("grow", "reach") * k * (1.0 - (1.0 - e) * (1.0 - e))
			var fade := 1.0 - e
			draw_arc(at, reach, 0.0, TAU, 32, Color(col.lightened(0.4), 0.8 * fade), 2.5 * k + 1.0, true)
			draw_arc(at, reach * 0.6, 0.0, TAU, 24, Color(col.lightened(0.6), 0.5 * fade), 1.5, true)
			for i in int(AnimRef.num("grow", "rays")):
				var a := TAU * float(i) / AnimRef.num("grow", "rays") + e * 1.5
				draw_line(at + Vector2.from_angle(a) * reach * 0.5, at + Vector2.from_angle(a) * reach * (0.9 + 0.3 * e), Color(1.0, 0.95, 0.8, 0.8 * fade), 1.5, true)
			draw_circle(at, 8.0 * k * (1.0 + e), Color(col.lightened(0.5), 0.35 * fade))

	func _draw() -> void:
		var font := UI.font("display")
		var k := minf(size.y / 292.0, size.x / 316.0)
		var c := Vector2(size.x * 0.5, size.y * 0.5 + 4.0 * k)
		var t := Time.get_ticks_msec() / 1000.0
		draw_set_transform(c, 0.0, Vector2(k, k))
		var b := UI.Draw.Batch.new()
		_backdrop(b)
		_figure(b, main.dressed_look())  # (in what you wear: gear_look.gd)
		MakersRef.core_figure_into(b, main.profile, SPOTS, t)  # (a core mark, beneath the marks)
		var unbound: bool = UnboundRef.is_on(main.profile)
		for part in ORDER:
			if unbound:
				_veins(b, part, t)  # (the Unbound: veins of raw essence)
			else:
				_mark(b, part, t)
		b.flush(self)
		_flourish(k, c)  # (a mark that has just grown: a ring and rays)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Names beside the marks, on leader lines.
		var prof = main.profile
		for part in ORDER:
			var info: Dictionary = prof.bonds.get(part, {})
			var side := -1.0 if part in LEFT else 1.0
			var at: Vector2 = c + SPOTS[part] * k
			var ly: float = c.y + float(LABEL_Y[part]) * k
			var col_x := c.x + side * 78.0 * k
			var line_col := Color(1, 1, 1, 0.16)
			draw_polyline(PackedVector2Array([at + Vector2(side * 9.0 * k, 0), Vector2(col_x - side * 6.0, ly), Vector2(col_x, ly)]), line_col, 1.0, true)
			var name: String = Bonds.PART_NAMES[part]
			var sub := "unmarked"
			var sub_col := UI.FAINT
			if UnboundRef.is_on(prof):
				# (a Node: its level once awake; a sleeping one shows no numbers)
				sub = ("level %d" % UnboundRef.level(prof, part)) if UnboundRef.awake(prof, part) else (String(UnboundRef.TEXT["sealed"]) if UnboundRef.sealed(prof, part) else "asleep")
				sub_col = _vein_col(part, t) if UnboundRef.awake(prof, part) else UI.FAINT
			elif not info.is_empty():
				var data: Dictionary = Bonds.BONDS[info["id"]]
				sub = data["name"]
				sub_col = data["color"] if not info.get("faint", false) else Color(data["color"], 0.6)
			elif main.player != null and prof.bonds.size() < 6 and main.leading_part() == part:
				sub = "forming"
				sub_col = Color(UI.GOLD, 0.8)
			if part == "back":
				name = "Back (behind)"
			# The part and its mark are names (the gothic face); "unmarked" and
			# the like are plain words.
			var sf: Font = font if not info.is_empty() else UI.font("body")
			var small := k < 0.8
			var ns := 15 if small else 16
			var ss := 13 if small else 14
			var w1 := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x
			var w2 := sf.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
			var x1 := col_x + 4.0 if side > 0.0 else col_x - 4.0 - w1
			var x2 := col_x + 4.0 if side > 0.0 else col_x - 4.0 - w2
			draw_string_outline(font, Vector2(x1, ly + 3.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, 3, Color(0, 0, 0, 0.6))
			UI.draw_text(self, font, Vector2(x1, ly + 3.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, UI.TEXT if not info.is_empty() else UI.DIM)
			UI.draw_text(self, sf, Vector2(x2, ly + (15.0 if small else 18.0)), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, sub_col)

	func _backdrop(b) -> void:
		for i in 6:
			b.dot(Vector2(0, -12), 150.0 - i * 20.0, Color(0.55, 0.5, 0.7, 0.022))
		var prof = main.profile
		if prof.path != "":
			# Your shadow holds your path's flow (secret.gd): faint before its first step.
			Secret.draw_shadow(b, Vector2(0, 124), 38.0, prof.path, prof.flow_step(), Time.get_ticks_msec() * 0.001, 1.0, 0.24)
			return
		b.polygon(UI._oval(Vector2(0, 126), Vector2(74, 12), 24), Color(0, 0, 0, 0.3))
		b.polygon(UI._oval(Vector2(0, 126), Vector2(48, 7), 24), Color(0, 0, 0, 0.3))

	static func _p(pts: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in range(0, pts.size(), 2):
			out.append(Vector2(pts[i], pts[i + 1]))
		return out

	## The figure, in a frame about 290 tall centred on the waist, lit from
	## the top-left, in the climber's look (appearance.gd look(); drawn in
	## layers by appearance.gd draw_front, which the appearance page's
	## preview, the book and the climber picker share).
	static func _figure(b, look: Dictionary) -> void:
		Appearance.draw_front(b, look)

	## The Unbound: veins of raw essence from the part, in its main colour,
	## more and brighter with its level; hot with strain; raw essence after an eruption.
	func _veins(b, part: String, t: float) -> void:
		var prof = main.profile
		var at: Vector2 = SPOTS[part]
		if UnboundRef.sealed(prof, part):
			load("res://scripts/node_seal.gd").draw_seal(b, at)  # (a sealed Node: an iron seal over it)
			return
		if not UnboundRef.awake(prof, part):
			b.dot(at, 3.0, Color(0.7, 0.68, 0.8, 0.25))  # (a sleeping Node: a faint dim seed)
			return
		var lv := UnboundRef.level(prof, part)
		var col := _vein_col(part, t)
		UI.glow_into(b, at, 10.0 + 2.2 * lv, col, 0.35 + 0.12 * lv)
		var n := 3 + lv
		var length := 8.0 + 1.6 * lv
		for i in n:
			var ang := float(i) * 2.399 + float(hash(part) % 40) * 0.1
			var p0 := at
			var p1 := at + Vector2.from_angle(ang) * length * 0.5 + Vector2.from_angle(ang + 1.5) * 2.5
			var p2 := at + Vector2.from_angle(ang + 0.3) * length
			var p3 := p1 + Vector2.from_angle(ang - 0.9) * length * 0.35
			b.line(p0, p1, Color(col, 0.75), 1.8)
			b.line(p1, p2, Color(col, 0.55), 1.3)
			b.line(p1, p3, Color(col, 0.4), 1.0)
		b.dot(at, 3.0 + 0.3 * lv, col.lightened(0.3))
		var run = main.unbound
		if run != null and run.glow.has(part):
			for i in 6:
				var ma := t * 3.0 + float(i) * TAU / 6.0
				b.dot(at + Vector2.from_angle(ma) * 14.0, 2.0, Color(0.92, 0.9, 1.0, 0.85))

	func _vein_col(part: String, t: float) -> Color:
		var run = main.unbound
		if run != null:
			return run.vein_color(main.profile, part, t)
		return UI.TEXT

	func _mark(b, part: String, t: float) -> void:
		var prof = main.profile
		var at: Vector2 = SPOTS[part]
		var info: Dictionary = prof.bonds.get(part, {})
		# The essence settled here: a thin ring, a share for each type.
		var pd: Dictionary = prof.part_density.get(part, {})
		var total := 0.0
		for e in pd:
			total += float(pd[e])
		if info.is_empty():
			var lead: bool = main.player != null and prof.bonds.size() < 6 and main.leading_part() == part
			if lead:
				UI.glow_into(b, at, 22.0, UI.GOLD, 0.7 + 0.4 * sin(t * 3.0))
			UI.socket_into(b, at, 5.5, main.soak_fraction(part) if lead else 0.0)
		else:
			var data: Dictionary = Bonds.BONDS[info["id"]]
			var col: Color = data["color"]
			var faint: bool = info.get("faint", false)
			var pulse := 0.75 + 0.25 * sin(t * 2.2 + at.y * 0.05)
			UI.glow_into(b, at, 30.0 * (0.7 if faint else 1.0), col, (0.9 if faint else 1.8) * pulse)
			b.dot(at, 9.4, Color(UI.OUTLINE, 0.9))
			b.dot(at, 8.0, col.darkened(0.7))
			UI.emblem_into(b, at, 6.4 if not faint else 5.0, data["affinity"], col.lightened(0.12 * pulse), 0.0)
		if total > 0.0:
			var a0 := -PI / 2.0
			for e in pd:
				var sweep := TAU * float(pd[e]) / total
				b.arc(at, 12.5, a0 + 0.06, a0 + sweep - 0.06, 10, Essence.color(e), 2.2)
				a0 += sweep


## One body part on the climber screen, as a button: its mark's medallion
## (filling toward the next step), bond, step and growth. Press it for the
## mark's page. Unmarked parts show what's forming there.
class MarkCard extends Button:
	const Bonds := preload("res://scripts/bonds.gd")
	const Charms := preload("res://scripts/charms.gd")
	const ProfileScript := preload("res://scripts/profile.gd")
	const MarkUse := preload("res://scripts/mark_use.gd")
	const UI := preload("res://scripts/ui.gd")
	var main
	var part := ""

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		var info: Dictionary = main.profile.bonds.get(part, {})
		var col: Color = Bonds.BONDS[info["id"]]["color"] if not info.is_empty() else Color(0, 0, 0, 0)
		var normal := UI.card(Color(col, 0.8) if not info.is_empty() else Color(0, 0, 0, 0))
		if info.is_empty():
			normal.top = Color(0.09, 0.08, 0.115, 0.92)
			normal.bottom = Color(0.07, 0.062, 0.09, 0.92)
		var hover := UI.card(UI.GOLD)
		hover.top = Color(0.16, 0.14, 0.2, 0.98)
		add_theme_stylebox_override("normal", normal)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", hover)
		add_theme_stylebox_override("focus", UI.focus_box())

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var info: Dictionary = prof.bonds.get(part, {})
		var h := size.y
		var r := clampf(h * 0.27, 16.0, 26.0)
		var mc := Vector2(14.0 + r, h * 0.5 - 2.0)
		var x := mc.x + r + 12.0
		var w := size.x - x - 22.0
		var tall := h >= 90.0
		var y := h * 0.5 - (34.0 if tall else 26.0)
		UI.draw_text(self, font, Vector2(size.x - 16.0, h * 0.5 + 5.0), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.FAINT)
		var name: String = Bonds.PART_NAMES[part]
		if info.is_empty():
			var lead := ""
			if main.player != null and prof.bonds.size() < 6:
				lead = main.leading_part()
			var b := UI.Draw.Batch.new()
			UI.socket_into(b, mc, r * 0.78, main.soak_fraction(part) if lead == part else 0.0)
			b.flush(self)
			UI.draw_label(self, Vector2(x, h * 0.5 - 4.0), name, 19, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, w)
			# How much it has soaked up (on the first climb, against the part
			# you've used most); the leader is where the next mark forms.
			var soak: float = main.soak_fraction(part)
			if main.first_climb:
				soak = main.part_soak(part) / maxf(main.part_soak(lead) if lead != "" else 0.0, 1.0)
			var bar_y := h * 0.5 + 20.0
			if lead == part:
				var forming := "your mark is forming" if main.first_climb else "your next mark is forming"
				UI.draw_text_fit(self, font, Vector2(x, h * 0.5 + 13.0), forming, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.GOLD)
				var bid: String = main.predicted_bond()
				if bid != "" and tall:
					var bi: Dictionary = Bonds.BONDS[bid]
					UI.draw_text_fit(self, font, Vector2(x, h * 0.5 + 28.0), "would be %s" % bi["name"], HORIZONTAL_ALIGNMENT_LEFT, w, 13, bi["color"])
					bar_y = h * 0.5 + 34.0
			else:
				UI.draw_text_fit(self, font, Vector2(x, h * 0.5 + 13.0), "unmarked", HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.FAINT)
			if main.player != null:
				UI.draw_bar(self, Rect2(Vector2(x, bar_y), Vector2(w, 6)), soak, UI.GOLD if lead == part else Color(0.6, 0.57, 0.66))
			return
		var data: Dictionary = Bonds.BONDS[info["id"]]
		var col: Color = data["color"]
		var xp := float(info["xp"])
		var step := ProfileScript.step_for_xp(xp)
		var faint: bool = info.get("faint", false)
		var k := 1.0
		var grow := "highest step"
		if MarkUse.dark(main.profile, part):
			k = 0.0
			grow = "burned out: " + MarkUse.dark_words(main.profile, part)
		elif faint:
			k = 1.0 - clampf(float(info.get("debt", 0.0)) / ProfileScript.FAINT_DEBT, 0.0, 1.0)
			grow = "faint: it must take in more before it grows"
		elif step < ProfileScript.STEP_XP.size():
			k = MarkUse.step_fraction(ProfileScript.STEP_XP, xp)  # (how deep its pool feels: never numbers)
			grow = MarkUse.depth_words(main.profile, part)
		var read: String = Charms.read_words(main, part, true)
		if read != "":
			grow = read  # (a worn mark reader, the Well-Glass: how near its next step, as a share; the mark's page says it in words)
		elif Charms.assay_depth(main, part) != "" and not MarkUse.dark(main.profile, part):
			grow = Charms.assay_depth(main, part)  # (the Assayer's Scales: its depth and use, exactly)
		UI.draw_medallion(self, mc, r, col, data["affinity"], k, step, 0.0, faint)
		UI.draw_label(self, Vector2(x, y + 17.0), data["name"], 20, col.lightened(0.12), HORIZONTAL_ALIGNMENT_LEFT, w)
		var sub := "%s  ·  %s  ·  %s" % [name, "faint" if faint else "step %d" % step, Bonds.passive_at(String(info["id"]), step)["name"]]  # (its passive and rank)
		UI.draw_text_fit(self, font, Vector2(x, y + 31.0), sub, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.DIM)
		UI.draw_bar(self, Rect2(Vector2(x, y + 38.0), Vector2(w, 6.0)), k, col)
		# Its strain, the one ladder's words in its step's colour (strain.gd),
		# in place of the spells' line (on a phone, of its growth) while it has any.
		var strained: String = Strain.words_now(main, part, false) if not MarkUse.dark(main.profile, part) else ""
		if strained != "" and not tall:
			grow = strained
		UI.draw_text_fit(self, font, Vector2(x, y + 57.0), grow, HORIZONTAL_ALIGNMENT_LEFT, w, 13, (Strain.color(Strain.step_for(Strain.now(main, part))) if strained != "" and not tall else (UI.FAINT if not faint else Color(UI.BAD, 0.85))))
		if strained != "" and tall:
			UI.draw_text_fit(self, font, Vector2(x, y + 75.0), strained, HORIZONTAL_ALIGNMENT_LEFT, w, 13, Strain.color(Strain.step_for(Strain.now(main, part))))
		elif tall:
			var known: Array = data["spells"].filter(func(sp): return int(sp["learn"]) <= step).map(func(sp): return sp["name"])
			var line := "%d of %d spells: %s" % [known.size(), data["spells"].size(), ", ".join(known)]
			# (the spells' names while they fit, a little smaller if they must be;
			# else how many: the mark's own page names them all)
			if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > w:
				line = "%d of %d spells" % [known.size(), data["spells"].size()]
			UI.draw_text_fit(self, font, Vector2(x, y + 75.0), line, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.DIM)

	static func _fit(font: Font, t: String, w: float, fs: int) -> String:
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
			return t
		while t.length() > 3 and font.get_string_size(t + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			t = t.left(t.length() - 1)
		return t + "..."


## The top of a mark's page: its medallion large and glowing, its name, the
## body part and essence, growth toward the next step, and every step
## (twelve), the one reached ringed.
class MarkHero extends Control:
	const Bonds := preload("res://scripts/bonds.gd")
	const Charms := preload("res://scripts/charms.gd")
	const ProfileScript := preload("res://scripts/profile.gd")
	const MarkUse := preload("res://scripts/mark_use.gd")
	const Essence := preload("res://scripts/essence.gd")
	const UI := preload("res://scripts/ui.gd")
	var main
	var part := ""

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var info: Dictionary = prof.bonds.get(part, {})
		var t := Time.get_ticks_msec() / 1000.0
		var h := size.y
		var r := minf(h * 0.34, 50.0)
		var mc := Vector2(r + 28.0, h * 0.5)
		var x := mc.x + r + 30.0
		var w := minf(size.x - x - 10.0, 420.0)
		if info.is_empty():
			var lead := ""
			if main.player != null and prof.bonds.size() < 6:
				lead = main.leading_part()
			var soak: float = main.soak_fraction(part)
			var b := UI.Draw.Batch.new()
			if lead == part:
				UI.glow_into(b, mc, r * 1.3, UI.GOLD, 0.6 + 0.3 * sin(t * 2.5))
			UI.socket_into(b, mc, r * 0.8, soak if lead == part else 0.0)
			b.flush(self)
			UI.draw_title(self, Vector2(x, 42), Bonds.PART_NAMES[part], 34, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, 0.4)
			UI.draw_text(self, font, Vector2(x, 62), "Unmarked  ·  cast key %s" % Bonds.PART_KEYS[part], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.FAINT)
			UI.draw_bar(self, Rect2(Vector2(x, 76), Vector2(w, 9)), soak, UI.GOLD)
			UI.draw_text(self, font, Vector2(x, 104), "Soaked: %d%%%s" % [int(round(soak * 100.0)), "  ·  the next mark forms here" if lead == part else ""], HORIZONTAL_ALIGNMENT_LEFT, w, 14, UI.GOLD if lead == part else UI.DIM)
			return
		var data: Dictionary = Bonds.BONDS[info["id"]]
		var col: Color = data["color"]
		var xp := float(info["xp"])
		var step := ProfileScript.step_for_xp(xp)
		var faint: bool = info.get("faint", false)
		var k := 1.0
		var grow := "The highest step: every spell learned."
		if MarkUse.dark(prof, part):
			k = 0.0
			grow = "Burned out, " + MarkUse.dark_words(prof, part) + ". The guardians frown on it."
		elif faint:
			k = 1.0 - clampf(float(info.get("debt", 0.0)) / ProfileScript.FAINT_DEBT, 0.0, 1.0)
			grow = "Faint: it must take in more essence before it grows"
		elif step < ProfileScript.STEP_XP.size():
			k = MarkUse.step_fraction(ProfileScript.STEP_XP, xp)  # (how deep its pool feels: never numbers)
			grow = MarkUse.depth_words(prof, part) + ". Cast it to deepen it."
		var read: String = Charms.read_words(main, part)
		if read != "":
			grow = read.left(1).to_upper() + read.substr(1) + "."  # (a worn mark reader, the Well-Glass: how near its next step)
		elif Charms.assay_depth(main, part) != "" and not MarkUse.dark(prof, part):
			grow = Charms.assay_depth(main, part) + "."  # (the Assayer's Scales: its depth and use, exactly)
		var gb := UI.Draw.Batch.new()
		UI.glow_into(gb, mc, r * 1.3, col, (0.9 if faint else 1.6) * (0.8 + 0.2 * sin(t * 2.0)))
		gb.flush(self)
		UI.draw_medallion(self, mc, r, col, data["affinity"], k, step, 0.0, faint)
		UI.draw_title(self, Vector2(x, 42), data["name"], 34, col.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.5)
		var sub := "%s mark  ·  %s essence  ·  %s" % [Bonds.PART_NAMES[part], Essence.display(data["affinity"]), "faint" if faint else "step %d of %d" % [step, ProfileScript.STEP_XP.size()]]
		UI.draw_text(self, font, Vector2(x, 60), sub, HORIZONTAL_ALIGNMENT_LEFT, w, 15, UI.DIM)
		UI.draw_bar(self, Rect2(Vector2(x, 70), Vector2(w, 9)), k, col)
		UI.draw_text(self, font, Vector2(x, 96), grow, HORIZONTAL_ALIGNMENT_LEFT, w, 14, Color(UI.BAD, 0.9) if faint else UI.TEXT)
		# Every step (twelve), the one reached ringed in gold.
		var ly := h - 24.0
		var n_steps: int = ProfileScript.STEP_XP.size()
		var gap := w / float(n_steps - 1)
		var dr := clampf(gap * 0.36, 5.0, 8.6)  # (the dots shrink to fit twelve on a phone)
		var b := UI.Draw.Batch.new()
		b.rect(Rect2(Vector2(x, ly - 1.0), Vector2(w, 2.0)), Color(1, 1, 1, 0.08))
		b.rect(Rect2(Vector2(x, ly - 1.0), Vector2(gap * (step - 1), 2.0)), Color(col, 0.7))
		for s in n_steps:
			var p := Vector2(x + gap * s, ly)
			var reached := s + 1 <= step
			b.dot(p, dr, UI.OUTLINE)
			b.dot(p, dr - 1.4, col.darkened(0.25) if reached else Color(0.13, 0.12, 0.16))
			if reached:
				b.dot(p + Vector2(-1.2, -1.2), dr * 0.5, Color(col.lightened(0.3), 0.6))
			if s + 1 == step:
				b.arc(p, dr + 2.0, 0.0, TAU, 24, UI.GOLD, 1.6)
		b.flush(self)
		var fs := 13 if dr >= 7.0 else 10
		for s in n_steps:
			var p := Vector2(x + gap * s, ly)
			UI.draw_text(self, font, p + Vector2(-8, 4), str(s + 1), HORIZONTAL_ALIGNMENT_CENTER, 16, fs, UI.OUTLINE if s + 1 <= step else UI.DIM)


## A spell's little badge on a mark's page: the mark's emblem, or a lock
## for one not learned yet.
class SpellIcon extends Control:
	const UI := preload("res://scripts/ui.gd")
	var col := Color.WHITE
	var affinity := ""
	var locked := false
	var index := 1

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x * 0.5 - 3.0
		if locked:
			var b := UI.Draw.Batch.new()
			b.dot(c, r + 1.6, UI.OUTLINE)
			b.dot(c, r, Color(0.1, 0.095, 0.13))
			b.arc(c, r - 2.0, 0.0, TAU, 28, Color(col, 0.25), 2.0)
			UI.lock_into(b, c, r * 0.62, Color(UI.FAINT, 0.95))
			b.flush(self)
		else:
			UI.draw_medallion(self, c, r, col, affinity, 1.0, 0, 0.35, false)


## The climber screen's Essence tab: each type's density and bonus (left),
## where it has settled in the body and what you carry unbanked (right).
## The Essence tab's aura (secret.gd, core.gd): your figure in its aura and
## shadow, the core essence in your body, the aura's step, what each of its
## six steps does and how much to the next (and, once the body is saturated,
## Ascendance: coming soon). Before the first step, only a faint sign.
class FlowView extends Control:
	const Secret := preload("res://scripts/secret.gd")
	const UI := preload("res://scripts/ui.gd")
	var main

	static func height(step: int, small: bool) -> float:
		if step <= 0:
			return 60.0
		return 186.0 if small else 214.0

	func _process(_delta: float) -> void:
		queue_redraw()  # the shadow lives

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var path: String = prof.path
		var st: int = prof.flow_step()
		var col := Secret.color(path)
		var light: Color = Secret.KINDS[path]["light"]
		var t := Time.get_ticks_msec() * 0.001
		var b := UI.Draw.Batch.new()
		b.rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.025))
		b.rect(Rect2(Vector2.ZERO, Vector2(2.0, size.y)), Color(col, 0.6))
		var sw := minf(150.0, size.x * 0.28)
		var sc := Vector2(sw * 0.5 + 10.0, size.y * 0.55)
		var rr := minf(sw * 0.17, 24.0)
		Secret.draw_shadow(b, sc + Vector2(0, 18), rr, path, st, t, 1.0 if st > 0 else 0.7)
		if st > 0:
			Secret.draw_aura(b, sc + Vector2(0, 18 - rr * 1.3), rr * 0.9, path, st, t)
			Secret.draw_figure(b, sc + Vector2(0, 18), rr * 2.6, col, t)
		b.flush(self)
		var x := sw + 24.0
		var w := size.x - x - 8.0
		if st <= 0:
			UI.draw_text(self, font, Vector2(x, size.y * 0.5 + 5.0), Secret.TEXT["faint_sign"] % [Secret.display(path), int(Secret.STEPS[0])], HORIZONTAL_ALIGNMENT_LEFT, w, 15, Color(col, 0.75))
			return
		# The path and its step (a label: gothic), then its motto (an inscription).
		var head := "%s aura  ·  Step %d of %d" % [Secret.display(path), st, Secret.STEPS.size()]
		UI.draw_label(self, Vector2(x, 19), head, 18, light, HORIZONTAL_ALIGNMENT_LEFT, w)
		var hw := UI.font("display").get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 16.0
		UI.draw_inscription(self, Vector2(x + hw, 19), Secret.KINDS[path]["motto"], 17, Color(col.lightened(0.15), 0.9), HORIZONTAL_ALIGNMENT_LEFT, maxf(w - hw, 10.0))
		var small := size.y < 200.0
		var y := 38.0
		var lh := 17.0 if small else 20.0
		for i in Secret.STEPS.size():
			var on := i < st
			var pc := Vector2(x + 7.0, y - 4.0)
			draw_circle(pc, 6.5, Color(col, 0.55 if on else 0.12))
			UI.draw_text(self, font, pc + Vector2(-7, 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 14, 12, light if on else UI.FAINT)
			UI.draw_text(self, font, Vector2(x + 20.0, y), "%s  (%d)" % [Secret.STEP_TEXT[path][i], int(Secret.STEPS[i])], HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 14 if not small else 13, UI.TEXT if on else UI.FAINT)
			y += lh
		var need: float = Secret.next_need(prof.flow)
		var line: String = Secret.TEXT["next"] % [int(prof.flow), int(ceil(need - prof.flow)), st + 1] if need > 0.0 else Secret.TEXT["full"] % int(prof.flow)
		if main.run_flow >= 0.5:
			line += "  ·  " + Secret.TEXT["unbanked"] % int(main.run_flow)
		var Core = load("res://scripts/core.gd")
		if Core.saturated(prof):
			line += "  ·  " + Core.TEXT["saturated"] + ". " + Core.TEXT["ascendance"]
		UI.draw_text(self, font, Vector2(x, y + 4.0), line, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.DIM)


class EssenceView extends Control:
	const Bonds := preload("res://scripts/bonds.gd")
	const Essence := preload("res://scripts/essence.gd")
	const UI := preload("res://scripts/ui.gd")
	const KINDS := ["air", "blade", "stone", "iron", "fire", "water"]
	## Narrower than this the two halves stand one over the other, and each
	## kind's bar and bonus go on a line of their own under its name.
	const SIDE_BY_SIDE := 640.0
	var main

	static func height(small: bool) -> float:
		return 230.0 if small else 300.0

	func _ready() -> void:
		resized.connect(_fit_height)
		_fit_height()

	## Stacked (a narrow screen) it needs more height: everything it draws, measured.
	func _fit_height() -> void:
		var want := 0.0
		if size.x > 1.0 and size.x < SIDE_BY_SIDE:
			want = _lay(false)
		if has_meta("wide_h"):
			want = maxf(want, float(get_meta("wide_h")))
		elif custom_minimum_size.y > 0.0:
			set_meta("wide_h", custom_minimum_size.y)
			want = maxf(want, custom_minimum_size.y)
		if not is_equal_approx(custom_minimum_size.y, want) and want > 0.0:
			custom_minimum_size.y = want

	func _draw() -> void:
		_lay(true)

	## Lays the view out, drawing it if `paint`. Returns how tall it is.
	func _lay(paint: bool) -> float:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var stacked := size.x < SIDE_BY_SIDE
		var small := size.y < 260.0 or stacked
		var row_h := 32.0 if small else 42.0
		var left_w := size.x if stacked else floorf(size.x * 0.58)
		var b := UI.Draw.Batch.new()
		var texts: Array = []  # [pos, text, size, colour, width (right-aligned in it; negative: left, shrunk to fit), font (default body)]
		var gothic := UI.font("display")  # (heads and names)
		var mono := UI.font("mono")  # (numbers)
		var head_col := Color(UI.GOLD, 0.7)
		texts.append([Vector2(0, 12), "Density and Attributes", 15, head_col, -size.x, gothic])
		var y := 22.0
		for kind in KINDS:
			var attr: Dictionary = prof.ATTRIBUTES[kind]
			var col := Essence.color(kind)
			var bonus: float = prof.attribute(kind)
			var bt := "+%.1f%% %s" % [bonus * 100.0, attr["bonus"]]
			var bcol: Color = UI.GOLD if bonus > 0.001 else UI.FAINT
			if stacked:
				# Two lines: the kind, its attribute and density; then its bar and bonus.
				var r2 := Rect2(Vector2(0, y), Vector2(left_w, row_h + 14.0))
				b.rect(r2, Color(1, 1, 1, 0.025))
				b.rect(Rect2(r2.position, Vector2(2.0, r2.size.y)), Color(col, 0.6))
				var c1 := y + 14.0
				UI.gem_into(b, Vector2(16, c1), 7.0, col)
				texts.append([Vector2(30, c1 + 5), Essence.display(kind), 17, col, -52.0, gothic])
				texts.append([Vector2(86, c1 + 5), attr["name"], 14, UI.TEXT, -(left_w - 86.0 - 50.0)])
				texts.append([Vector2(left_w - 48.0, c1 + 5), "%d" % int(prof.density.get(kind, 0.0)), 14, UI.DIM, 44.0, mono])
				var c2 := y + 34.0
				var bw2 := clampf(left_w * 0.3, 40.0, 220.0)
				UI.bar_into(b, Rect2(Vector2(30, c2 - 3.5), Vector2(bw2, 7.0)), clampf(bonus / prof.ATTRIBUTE_CAP, 0.0, 1.0), col)
				texts.append([Vector2(30 + bw2 + 10.0, c2 + 4), bt, 12, bcol, -(left_w - 44.0 - bw2)])
				y += row_h + 18.0
				continue
			var r := Rect2(Vector2(0, y), Vector2(left_w, row_h - 4.0))
			b.rect(r, Color(1, 1, 1, 0.025))
			b.rect(Rect2(r.position, Vector2(2.0, r.size.y)), Color(col, 0.6))
			var cy := y + (row_h - 4.0) * 0.5
			UI.gem_into(b, Vector2(18, cy), 7.5, col)
			texts.append([Vector2(34, cy + 5), Essence.display(kind), 18, col, -52.0, gothic])
			texts.append([Vector2(88, cy + 5), attr["name"], 14, UI.TEXT, -62.0])
			texts.append([Vector2(150, cy + 5), "%d" % int(prof.density.get(kind, 0.0)), 14, UI.DIM, 44.0, mono])
			var bx := 206.0
			var bw := maxf(left_w - bx - 150.0, 60.0)
			UI.bar_into(b, Rect2(Vector2(bx, cy - 3.5), Vector2(bw, 7.0)), clampf(bonus / prof.ATTRIBUTE_CAP, 0.0, 1.0), col)
			texts.append([Vector2(bx + bw + 10.0, cy + 5), bt, 12, bcol, -(left_w - bx - bw - 12.0)])
			y += row_h
		# Settled in the body, and unbanked: on the right, or underneath.
		var rx := 0.0 if stacked else left_w + 22.0
		var rw := size.x - rx
		var top := y + 14.0 if stacked else 0.0
		texts.append([Vector2(rx, top + 12), "Settled in Your Body", 15, head_col, -rw, gothic])
		var most := 1.0
		for part in Bonds.PARTS:
			most = maxf(most, _total(prof, part))
		var py := top + 26.0
		var step := 20.0 if small else 24.0
		var name_w := 56.0
		for part in Bonds.PARTS:
			name_w = maxf(name_w, gothic.get_string_size(Bonds.PART_NAMES[part], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 8.0)
		name_w = minf(name_w, rw * 0.4)
		for part in Bonds.PARTS:
			texts.append([Vector2(rx, py + 11), Bonds.PART_NAMES[part], 15, UI.TEXT if prof.bonds.has(part) else UI.DIM, -(name_w - 4.0), gothic])
			var bar := Rect2(Vector2(rx + name_w, py + 3), Vector2(maxf(rw - name_w - 40.0, 10.0), 8))
			UI.capsule(b, bar.position.x - 1.4, bar.end.x + 1.4, bar.get_center().y, 5.4, UI.OUTLINE)
			UI.capsule(b, bar.position.x, bar.end.x, bar.get_center().y, 4.0, Color(0.14, 0.13, 0.17))
			var pd: Dictionary = prof.part_density.get(part, {})
			var bx := bar.position.x
			for e in KINDS:
				var ww: float = bar.size.x * float(pd.get(e, 0.0)) / most
				if ww > 0.5:
					b.rect(Rect2(Vector2(bx, bar.position.y), Vector2(ww, bar.size.y)), Essence.color(e))
					b.rect(Rect2(Vector2(bx, bar.position.y), Vector2(ww, 3.0)), Color(Essence.color(e).lightened(0.4), 0.5))
					bx += ww
			texts.append([Vector2(bar.end.x + 4, py + 11), "%d" % int(_total(prof, part)), 13, UI.DIM, 34.0, mono])
			py += step
		py += 10.0
		texts.append([Vector2(rx, py + 10), "Unbanked This Climb", 15, head_col, -rw, gothic])
		py += 30.0
		var x := rx
		var any := false
		for kind in KINDS:
			var amt: float = main.run_essence.get(kind, 0.0)
			if amt <= 0.0:
				continue
			any = true
			UI.gem_into(b, Vector2(x + 7, py - 4), 6.5, Essence.color(kind))
			texts.append([Vector2(x + 18, py + 1), "%d %s" % [int(amt), Essence.display(kind)], 14, UI.TEXT, -72.0])
			x += 92.0
			if x + 80.0 > size.x:
				x = rx
				py += 20.0
		var note := "lost if you fall before the stair" if any else "None yet: slain monsters leave essence; bank it at the stair."
		var note_at := Vector2(rx, py + (22 if any else 1))
		var note_h: float = font.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, maxf(rw, 40.0), 13 if any else 14).y
		if paint:
			b.flush(self)
			for tx in texts:
				var f: Font = tx[5] if tx.size() > 5 else font
				if tx[4] > 0.0:
					UI.draw_text(self, f, tx[0], tx[1], HORIZONTAL_ALIGNMENT_RIGHT, tx[4], UI.fit_floor(f, tx[1], tx[2], tx[4]), tx[3])
				else:
					UI.draw_text_fit(self, f, tx[0], tx[1], HORIZONTAL_ALIGNMENT_LEFT, -tx[4], tx[2], tx[3])
			UI.draw_text_lines(self, font, note_at, note, HORIZONTAL_ALIGNMENT_LEFT, rw, 13 if any else 14, -1, UI.FAINT)
		return maxf(y, note_at.y + note_h) + 6.0

	func _total(prof, part: String) -> float:
		var t := 0.0
		var pd: Dictionary = prof.part_density.get(part, {})
		for k in pd:
			t += float(pd[k])
		return t
