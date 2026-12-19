extends Node2D
## On-screen controls for phones and tablets. They appear the first time
## the screen is touched and hide again if a keyboard or mouse is used.
##
## Left side: a floating joystick (appears under your thumb). Right side: attack (hold to draw a bow), roll,
## parry, both bond casts and weapon switch, and Take while you stand on
## gear. Top right: fullscreen, music,
## restart. The controls press the same input actions as the keyboard, so
## the rest of the game doesn't need to know about touch at all.

const Palette := preload("res://scripts/draw/palette.gd")

const STICK_RADIUS := 55.0
## While touch is active the whole game is drawn bigger, so the world and
## text are readable on a small screen: at least this much (the Interface
## size Small; Normal and up are bigger: ui.gd UI_SIZES, main.gd
## apply_view_scale).
const PHONE_SCALE := 1.5
## A button answers a touch this far outside its ring (in its own units,
## shrinking with it on a short view: layout.gd touch_fit), and at least
## HIT_MIN device px across.
const HIT_PAD := 12.0
const HIT_MIN := 44.0
const ONE_SHOT := ["weapon", "menu", "item_next", "take", "climber", "inventory", "map"]
## Held buttons a quick tap still has to reach the game with: let go a
## moment later (Item: a tap uses the current item, a hold opens the belt
## wheel to choose one).
const HOLD_TAP := ["item", "tools", "offhand"]
## The top bar: always there, also while fallen.
const TOP_BAR := ["menu", "fullscreen", "climber", "inventory", "map"]
const Items := preload("res://scripts/items/items.gd")
const UI := preload("res://scripts/ui/ui.gd")
const MarkUse := preload("res://scripts/growth/mark_use.gd")  # (a paralyzed mark's button: hold to force it)
const Draw := preload("res://scripts/draw/draw_util.gd")
const Abilities := preload("res://scripts/ui/abilities.gd")
const Layout := preload("res://scripts/ui/layout.gd")
const Offhand := preload("res://scripts/items/offhand.gd")
const ItemPool := preload("res://scripts/items/item_pool.gd")  # (an essence item's own pool; hold the Off-hand button to power it)
const Essence := preload("res://scripts/growth/essence.gd")

var main
var active := false
var stick_touch := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var held := {}  # touch index -> button id
var held_since := {}  # touch index -> when it went down (ms)
var buttons: Array = []  # {id, action, center, radius, label}
var _own := {}  # the actions the touch controls are holding down right now


## Every action a touch can hold down (released when screens change, since
## input state outlives a scene reload).
const HELD_ACTIONS := ["move_left", "move_right", "move_up", "move_down", "attack", "roll", "parry", "jump",
	"cast_hand", "cast_legs", "cast_heart", "cast_brow", "cast_throat", "cast_back", "weapon_next", "pause", "interact",
	"climber", "inventory", "use_item", "item_next", "tool_ring", "offhand", "floor_map"]


func _ready() -> void:
	set_process_input(true)
	_release_all()


## The buttons, in this order, with the action each presses (where each one
## sits is in layout.gd: the element "touch.<id>", which Arrange mode moves).
const BUTTONS := [["attack", "attack"], ["roll", "roll"], ["jump", "jump"], ["parry", "parry"], ["weapon", "weapon_next"],
	["fullscreen", ""], ["menu", "pause"], ["climber", "climber"], ["inventory", "inventory"], ["item", "use_item"], ["item_next", "item_next"]]


func _layout() -> void:
	var s := get_viewport_rect().size
	buttons = []
	for row in BUTTONS:
		buttons.append(_button(row[0], row[1], s))
	# Map: the floor map (O on a keyboard), on a floor of rooms (portals.gd).
	if main.portals != null and main.portals.map_ready():
		buttons.append(_button("map", "floor_map", s))
	# Take: only while you stand on gear you'd swap for (Y on a keyboard).
	if not main.gear_here.is_empty() or main.use_here != "":
		buttons.append(_button("take", "interact", s))  # (Use, at a thing in the new opening's rooms)
	# Tools: only while you hold a secret bond (secret_tools.gd): tap for the
	# last tool, hold and slide for the tool ring.
	if main.secret_tools != null and main.secret_tools.ring_ready():
		buttons.append(_button("tools", "tool_ring", s))
	# Off-hand: only while a wand is in a free off hand (offhand.gd: a tap
	# casts it), or an essence item could be powered (item_pool.gd: hold it).
	if main.player != null and (Offhand.ready_use(main.player) == "wand" or not ItemPool.power_target(main.player).is_empty()):
		buttons.append(_button("offhand", "offhand", s))
	# One cast button per mark you carry, in the mark spots, in body order.
	var i := 0
	var p = main.player
	for part in main.BondScript.Bonds.PARTS:
		if p != null and p.bonds.has(part):
			var b := _button("mark_%d" % (i + 1), "cast_" + part, s)
			b["id"] = "cast_" + part
			b["part"] = part
			buttons.append(b)
			i += 1


## A button where the layout puts it: its circle fills its arranged box.
func _button(id: String, action: String, s: Vector2) -> Dictionary:
	var r := Layout.box("touch." + id, s)
	var rad := r.size.x * 0.5
	var pad := HIT_PAD * Layout.touch_fit("touch." + id, s)
	var hit := clampf(HIT_MIN * 0.5 / maxf(UI.device_px(get_viewport()), 0.01), rad + pad, rad + pad * 2.0)
	return {"id": id, "action": action, "c": r.get_center(), "r": rad, "hit": hit, "el": "touch." + id}


## Where a touch starts the joystick (the left half of the screen, unless arranged).
func stick_zone() -> Rect2:
	return Layout.box("touch.stick", get_viewport_rect().size)


## Unarranged, any touch left of the middle starts the joystick (as it
## always did, even the very first touch, measured before the phone's 1.5x
## view took over); arranged, a touch inside its zone.
func _in_stick_zone(pos: Vector2) -> bool:
	if not Layout.moved("touch.stick"):
		return pos.x < get_viewport_rect().size.x * 0.5
	return stick_zone().has_point(pos)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		main.screen.keep_fullscreen()  # (a lifted finger: a gesture the browser takes; main.gd)
	# A menu is open: its own buttons take the touches.
	# (It switches to touch once the finger lifts, after the tap: switching
	# on the press would change the layout and rebuild the page under it, so
	# the first tap would miss.)
	if main.menu_open():
		if event is InputEventScreenTouch and not event.pressed and not active:
			_switch_after_tap.call_deferred()
		return
	# At a camp: a tap on a card takes it.
	if main.camp_choosing:
		if event is InputEventScreenTouch:
			if not active:
				_set_active(true)
			if event.pressed and main.hud != null:
				var c: int = main.hud.camp_card_at(event.position)
				if c >= 0:
					main.cards.choose_camp(c)
			get_viewport().set_input_as_handled()
		return
	# Choosing a tower: a tap on a card picks it (on the train, its menu does).
	if main.choosing_tower and not main.on_train:
		if event is InputEventScreenTouch:
			if not active:
				_set_active(true)
			if not event.pressed:
				_release_all()  # a thumb lifted while this screen took the touch
			if event.pressed and main.hud != null:
				var i: int = main.hud.tower_card_at(event.position)
				if i >= 0:
					main.choose_tower(main.Towers.ORDER[i])
			get_viewport().set_input_as_handled()
		return
	# During the Regard, a tap (once it has played) begins the next climb.
	if main.overlay_showing():
		if event is InputEventScreenTouch:
			if not active:
				_set_active(true)
			if not event.pressed:
				_release_all()
			if event.pressed and main.Fracture.active(main.regard):
				if main.Fracture.tick(main.regard, 0.0, true):  # (a tap skips the Regard's glimpse: fracture.gd)
					main.tip("regard_glimpse")
			elif event.pressed and main.StoryScenes.regard_active(main.regard):
				if main.StoryScenes.regard_tick(main.regard, 0.0, true):  # (a tap goes on past the Makers too: story_scenes.gd)
					main.tip("story_regard")
			elif event.pressed and main.ending.overlay_done():
				main.ending.end_regard()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if not active:
			_set_active(true)
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == stick_touch:
			stick_pos = event.position
			_update_stick()
		elif held.has(event.index) and String(held[event.index]).begins_with("cast_"):
			# Holding a mark's button: slide to pick a spell from its ring.
			for bt in buttons:
				if bt["id"] == held[event.index]:
					main.pick_anchor = bt["c"]
					main.player.pick_dir_override = event.position - bt["c"]
		elif held.has(event.index) and held[event.index] == "tools":
			# Holding Tools: slide to pick from the tool ring.
			for bt in buttons:
				if bt["id"] == "tools":
					main.pick_anchor = bt["c"]
					main.secret_tools.dir_override = event.position - bt["c"]
		elif held.has(event.index) and held[event.index] == "item":
			# Holding Item: slide to pick from the ring of belt items.
			for bt in buttons:
				if bt["id"] == "item":
					main.pick_anchor = bt["c"]
					main.player.item_dir_override = event.position - bt["c"]
		get_viewport().set_input_as_handled()
	elif active and (event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion):
		# Someone picked up a keyboard or mouse: hand control back to them.
		if not (event is InputEventMouseMotion and event.relative.length() < 2.0):
			main.screen.phone_screen = main.screen.phone_screen and _phone_device()  # (a computer: its own size again)
			_set_active(false)


## A phone or tablet browser (main.gd phone_screen).
static func _phone_device() -> bool:
	return OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")


func _switch_after_tap() -> void:
	if not active:
		_set_active(true)


func _set_active(on: bool) -> void:
	var was := active
	active = on
	main.touch_active = on
	Layout.use_set("touch" if on else "desktop")  # (the phone has its own arrangement)
	if was != on and main.menu != null and main.menu.is_open():
		main.menu.menu_input.changed.call_deferred()  # (an open menu's prompts follow)
	main.screen.apply_view_scale()
	if main.player != null:
		main.player.touch_aim = on
	if not on:
		_release_own()
	elif main.pad != null and main.pad.active:
		main.pad._set_active(false)  # a touch: touch prompts, not controller ones
	queue_redraw()


func _touch_down(index: int, pos: Vector2) -> void:
	_layout()
	# Fallen (after the Regard): only the top bar answers; a tap anywhere
	# else goes back to the train.
	var fallen: bool = main.ending.fallen()
	# The button whose ring is nearest the touch, of those it's within reach of
	# (their reaches can overlap: HIT_PAD, HIT_MIN).
	var near: Array = buttons.filter(func(b): return pos.distance_to(b["c"]) <= b["hit"] and not (fallen and not (b["id"] in TOP_BAR)))
	near.sort_custom(func(a, b): return pos.distance_to(a["c"]) - a["r"] < pos.distance_to(b["c"]) - b["r"])
	for b in near.slice(0, 1):
		held[index] = b["id"]
		held_since[index] = Time.get_ticks_msec()
		if b["id"] == "fullscreen":
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			main.screen.stay_windowed = full  # (left by choice: keep_fullscreen leaves it)
		elif b["action"] != "":
			if String(b["id"]).begins_with("cast_") or b["id"] == "item" or b["id"] == "tools":
				main.pick_anchor = b["c"]
			Input.action_press(b["action"])
			if not (b["id"] in ONE_SHOT):
				_own[b["action"]] = true
			if b["id"] in ONE_SHOT:
				# Taps: release on the next frame so the next tap registers too.
				get_tree().create_timer(0.05, true, false, true).timeout.connect(Input.action_release.bind(b["action"]))
		return
	if fallen:
		main.ending.fall_tapped()
		return
	# Anywhere on the left side starts the joystick under the thumb.
	if stick_touch == -1 and _in_stick_zone(pos):
		stick_touch = index
		stick_origin = pos
		stick_pos = pos
		_update_stick()


func _touch_up(index: int) -> void:
	if index == stick_touch:
		stick_touch = -1
		_set_move(Vector2.ZERO)
	elif held.has(index):
		var id: String = held[index]
		held.erase(index)
		var quick: bool = Time.get_ticks_msec() - int(held_since.get(index, 0)) < 60
		held_since.erase(index)
		for b in buttons:
			if b["id"] == id and b["action"] != "" and not (id in ONE_SHOT):
				if id in HOLD_TAP and quick:
					# (a tap shorter than a frame: let go a moment later, so it counts)
					get_tree().create_timer(0.05, true, false, true).timeout.connect(Input.action_release.bind(b["action"]))
				else:
					Input.action_release(b["action"])
					_own.erase(b["action"])


func _update_stick() -> void:
	var off := stick_pos - stick_origin
	# Past the ring's edge the stick follows your thumb.
	if off.length() > FOLLOW_RADIUS:
		stick_origin = stick_pos - off.normalized() * FOLLOW_RADIUS
		off = stick_pos - stick_origin
	_set_move((off / STICK_RADIUS).limit_length(1.0))


## The joystick: past a light tilt you walk at full speed (there is no sprint).
const STICK_DEAD := 0.15
const STICK_FULL := 0.45
const FOLLOW_RADIUS := STICK_RADIUS * 1.4


func _set_move(v: Vector2) -> void:
	var m := v.length()
	if m < STICK_DEAD:
		_axis("move_right", "move_left", 0.0)
		_axis("move_down", "move_up", 0.0)
		return
	var strength := clampf((m - STICK_DEAD) / (STICK_FULL - STICK_DEAD), 0.25, 1.0)
	var d := v / m * strength
	_axis("move_right", "move_left", d.x)
	_axis("move_down", "move_up", d.y)


func _axis(pos_action: String, neg_action: String, value: float) -> void:
	if value > 0.0:
		Input.action_press(pos_action, value)
		Input.action_release(neg_action)
		_own[pos_action] = true
		_own.erase(neg_action)
	elif value < 0.0:
		Input.action_press(neg_action, -value)
		Input.action_release(pos_action)
		_own[neg_action] = true
		_own.erase(pos_action)
	else:
		Input.action_release(pos_action)
		Input.action_release(neg_action)
		_own.erase(pos_action)
		_own.erase(neg_action)


func release_all() -> void:
	_release_all()


## Lets go of only what the touch controls themselves hold (another input
## taking over: a controller's stick event has already pressed its own
## actions, and releasing everything here swallowed that first push).
func _release_own() -> void:
	for a in _own:
		Input.action_release(a)
	_own.clear()
	stick_touch = -1
	held.clear()
	held_since.clear()


func _release_all() -> void:
	_own.clear()
	for a in HELD_ACTIONS:
		Input.action_release(a)
	stick_touch = -1
	_set_move(Vector2.ZERO)
	for b in buttons:
		if b["action"] != "":
			Input.action_release(b["action"])
	held.clear()
	held_since.clear()


## The buttons are drawn again only when something on them changes (a
## press, the stick, a mark filling, the item count...): redrawing them every
## frame cost a phone more than the rest of the HUD.
var _drawn := []
var redraws := 0  # (tests)


func _process(_delta: float) -> void:
	if not active:
		if not _drawn.is_empty():
			_drawn = []
			queue_redraw()
		return
	var s := _signature()
	if s != _drawn:
		_drawn = s
		queue_redraw()


func _signature() -> Array:
	var p = main.player
	var s := [get_viewport_rect().size, Layout.version, held.duplicate(), stick_touch, stick_origin, stick_pos, main.gear_here.is_empty(),
		main.choosing_tower, main.camp_choosing, main.overlay_showing(), main.menu_open(),
		main.secret_tools != null and main.secret_tools.ring_ready(), main.portals != null and main.portals.map_ready()]
	if p != null:
		s.append_array([p.dead, p.weapon, snappedf(p.draw_t, 0.04) if p.drawing else -1.0, snappedf(p.reload_t, 0.05), p.ammo_left(), snappedf(p.refill_t, 0.05),
			p.selected_item(), p.item_count(p.selected_item()) if p.selected_item() != "" else 0,
			Offhand.ready_use(p), Offhand.pool(Offhand.piece(p)), p.off_cd <= 0.0,  # (the Off-hand button comes and goes with a wand)
			ItemPool.power_target(p).size(), p.item_power.duplicate(), snappedf(p.off_hold_t, 0.05), ItemPool.left(p.weapon_rec())])  # (...or an essence item to power)
		for part in p.bonds:
			var b = p.bonds[part]
			s.append_array([part, b.id, snappedf(b.essence / b.capacity(), 0.01), b.essence >= b.cost(), b.selected])
	return s


func _draw() -> void:
	redraws += 1
	if not active or main.choosing_tower or main.camp_choosing or main.overlay_showing() or main.menu_open():
		return  # nothing to press while choosing a tower or during the Regard
	_layout()
	var font := UI.font("display")  # (the buttons' names are labels: the gothic face)
	var size := get_viewport_rect().size
	if size.x < size.y:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(0, size.y / 2.0), "Turn your phone sideways", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(0.95, 0.8, 0.5))
		return

	# Every button's glass in one batch, drawn first; their icons and names
	# after it (`later`): a handful of draw calls instead of a few a button.
	var all := Draw.Batch.new()
	var later: Array[Callable] = []
	if stick_touch != -1:
		# The stick: a dark well in a thin gilt ring, the knob a small bezel.
		var sb := all
		UI.fan_into(sb, stick_origin, STICK_RADIUS, Color(0, 0, 0, 0.12), Color(0, 0, 0, 0.36), 32)
		UI.ring_into(sb, stick_origin, STICK_RADIUS, 1.5, Color(UI.GILT, 0.45))
		UI.ring_into(sb, stick_origin, STICK_RADIUS - 4.0, 1.0, Color(UI.GILT, 0.14))
		var knob := stick_origin + (stick_pos - stick_origin).limit_length(STICK_RADIUS)
		UI.button_into(sb, knob, 28.0, UI.GILT, true)
	else:
		if main.gear_here.is_empty() and not (main.player != null and main.player.dead):  # (the gear card sits here while you stand on gear)
			var zone := stick_zone()
			later.append(func(): draw_string(UI.font("body"), zone.position + Vector2(30, zone.size.y - 30), "touch here to move", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.3)))

	var p = main.player
	var down := held.values()
	for b in buttons:
		if p != null and p.dead and not (b["id"] in TOP_BAR):
			continue  # fallen: only Menu (to restart) matters, and the message stays clear
		var c: Vector2 = b["c"]
		var r: float = b["r"]
		var pressed: bool = b["id"] in down
		var col := UI.TEXT
		var fill := 0.0
		var label := ""
		var ready := false  # a mark with enough essence to cast: its button lights up
		var item_icon := ""
		match b["id"]:
			"attack":
				label = p.Weapons.WEAPONS[p.weapon]["name"] if p != null else "Attack"
				if p != null and p.drawing:
					fill = clampf(p.draw_t / p.wdata()["draw_time"], 0.0, 1.0)
				elif p != null and p.reload_t > 0.0 and p.wkind() == "crossbow":
					# Reloading: the ring fills as the crossbow is wound.
					fill = 1.0 - clampf(p.reload_t / float(p.wdata()["reload"]), 0.0, 1.0)
					col = Color(0.7, 0.7, 0.75)
				elif p != null and p.wkind() == "gun":
					# A pistol: its shots left under its name; the ring fills as it reloads.
					label += "  %d/%d" % [p.ammo_left(), p.gun_shots()]
					if p.reload_t > 0.0:
						fill = 1.0 - clampf(p.reload_t / maxf(p.gun_reload_time(), 0.01), 0.0, 1.0)
						col = Color(0.7, 0.7, 0.75)
					elif p.gun_magic() != "" and p.ammo_left() < p.gun_shots():
						fill = clampf(p.refill_t / maxf(p.gun_refill_time(), 0.01), 0.0, 1.0)
			"roll":
				label = "Roll"
			"jump":
				label = "Jump"
			"parry":
				label = "Parry"
			"cast_hand", "cast_legs", "cast_heart", "cast_brow", "cast_throat", "cast_back":
				var bond = p.bonds.get(b["part"]) if p != null else null
				if bond != null and bond.paralyzed:
					# Paralyzed (mark_use.gd): a red warning; held, it fills as the
					# forced cast comes, and the cast burns the mark out.
					col = UI.BAD
					var forcing: bool = p.force_part == b["part"]
					fill = clampf(p.force_t / maxf(float(MarkUse.BURN["force_hold"]), 0.01), 0.0, 1.0) if forcing else 0.0
					label = String(MarkUse.TEXT["forcing_touch"])
				elif bond != null:
					col = bond.color()
					fill = bond.essence / bond.capacity()
					label = Abilities.spell_name(bond)  # (the whole name, in one or two lines: below)
					ready = bond.essence >= bond.cost()
			"weapon":
				label = "Swap"
			"take":
				label = "Use" if main.use_here != "" else "Take"
				col = Color(1.0, 0.85, 0.5)
			"item":
				var id: String = p.selected_item() if p != null else ""
				if id != "":
					col = Items.color(id)
					item_icon = id  # (drawn over the button, below)
					label = "%d" % p.item_count(id)
				else:
					label = "Item"
					col = Color(UI.TEXT, 0.5)
			"item_next":
				label = ">"
			"fullscreen":
				label = "[ ]"
			"menu":
				label = "Menu"
			"climber":
				label = "Climber"
			"inventory":
				label = "Bag"
			"map":
				label = "Map"
			"tools":
				label = "Tools"
				col = main.secret_tools.SB.color(main.secret_tools.bond())
			"offhand":
				var wand := Offhand.piece(p)
				var target := ItemPool.power_target(p)
				if Offhand.ready_use(p) == "wand":
					label = "%d" % Offhand.pool(wand)
					col = Offhand.Gear.color(wand) if not wand.is_empty() else Color(UI.TEXT, 0.5)
					var ek := Offhand.Gear.enchant_kind(wand)
					if ek != "":
						col = Essence.color(ek)
					ready = ItemPool.can_use(main, wand) and p.off_cd <= 0.0
				elif not target.is_empty():
					label = ItemPool.TEXT["power_touch"]  # (hold to power the weapon in hand)
					col = ItemPool.bar_color(target[1])
					ready = ItemPool.primed_for(p, target[1])
				if p.off_hold_t > 0.0 and not p.off_hold_done:
					fill = clampf(p.off_hold_t / maxf(ItemPool.hold_time(), 0.01), 0.0, 1.0)  # (held: the ring fills toward the power)
		# A glassy disc in a dark bezel with a gilt ring and a gloss (ui.gd
		# button_into): a mark's button carries its emblem and fills with
		# essence, and glows in its colour once it can cast.
		var bt := all
		UI.button_into(bt, c, r, col, pressed, ready, fill, r < 27.0)
		var bond_aff := ""
		var name_lines: Array = []
		var name_fs := clampi(int(round(r * 0.47)), 10, 20)  # (an arranged button's name grows and shrinks with it)
		if b.has("part") and p != null and p.bonds.has(b["part"]):
			bond_aff = p.bonds[b["part"]].data()["affinity"]
			name_lines = Abilities.short_lines(label, font, name_fs, r * 1.8)
			var two := name_lines.size() > 1
			UI.emblem_into(bt, c + Vector2(0, -r * (0.42 if two else 0.24)), r * (0.24 if two else 0.32), bond_aff, Color(col, 0.9), 0.0)
		if item_icon != "":
			later.append(func(): Items.draw_icon(self, item_icon, c + Vector2(0, -5), r * 0.42))
		if b["id"] == "offhand" and p != null:
			var shown: Dictionary = Offhand.piece(p) if Offhand.ready_use(p) == "wand" else {}
			var tg := ItemPool.power_target(p)
			if shown.is_empty() and not tg.is_empty():
				shown = tg[1]
			if not shown.is_empty():
				var regen: bool = ItemPool.regenerating(p.main, shown)
				later.append(func():
					Offhand.Gear.draw_icon(self, shown, c + Vector2(0, -4), r * 0.95, Offhand.Gear.color(shown))  # (the wand, or the weapon to power; its pool under it)
					var pb := Draw.Batch.new()
					ItemPool.bar_into(pb, Rect2(c + Vector2(-r * 0.55, r * 0.42), Vector2(r * 1.1, 3.0)), shown, regen)  # (a faint pulse while the tower seeps a use back)
					pb.flush(self))
			later.append(func(): draw_string(font, c + Vector2(-r, r * 0.8), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 13, Color(col, 0.95)))
			continue
		var fsize := 16 if r > 30.0 else 13
		if b["id"] == "climber" or b["id"] == "inventory" or b["id"] == "map":
			_draw_top_icon(all, b["id"], c + Vector2(0, -4), r, Color(col, 0.85))
			later.append(func(): draw_string(font, c + Vector2(-r, r * 0.62), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 11, Color(col, 0.9)))
			continue
		if not name_lines.is_empty():
			# Its spell's name: one line, or two, outlined so it reads on the glass.
			var y0 := r * (0.12 if name_lines.size() > 1 else 0.56)
			for i in name_lines.size():
				var at := c + Vector2(-r * 1.1, y0 + i * name_fs * 0.92)
				var line: String = name_lines[i]
				later.append(func():
					draw_string_outline(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, r * 2.2, name_fs, 3, Color(0, 0, 0, 0.75))
					draw_string(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, r * 2.2, name_fs, col.lightened(0.45)))
			continue
		if b["id"] == "item" and label != "Item":
			later.append(func(): draw_string(font, c + Vector2(-r, r * 0.75), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 14, Color(col, 0.95)))
			continue
		later.append(func(): draw_string(font, c + Vector2(-r, fsize * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fsize, Color(col, 0.9)))
	all.flush(self)
	for f in later:
		f.call()


## The little pictures on the Climber (a figure) and Bag (a satchel) buttons.
func _draw_top_icon(bt: Draw.Batch, id: String, c: Vector2, r: float, col: Color) -> void:
	var u := r / 20.0
	if id == "map":
		# A folded map: three panels, a dotted way across, a portal's ring.
		var pts := PackedVector2Array([c + Vector2(-7, -5) * u, c + Vector2(-2, -3) * u, c + Vector2(2, -5) * u, c + Vector2(7, -3) * u,
			c + Vector2(7, 6) * u, c + Vector2(2, 4) * u, c + Vector2(-2, 6) * u, c + Vector2(-7, 4) * u])
		bt.draw_colored_polygon(pts, Color(col, 0.35))
		bt.draw_polyline(pts + PackedVector2Array([pts[0]]), col, maxf(1.0, 1.2 * u), true)
		bt.draw_line(c + Vector2(-2, -3) * u, c + Vector2(-2, 6) * u, col, maxf(1.0, u))
		bt.draw_line(c + Vector2(2, -5) * u, c + Vector2(2, 4) * u, col, maxf(1.0, u))
		bt.draw_arc(c + Vector2(4.5, 0.5) * u, 1.8 * u, 0.0, TAU, 10, col, maxf(1.0, u))
		return
	if id == "climber":
		bt.draw_circle(c + Vector2(0, -5) * u, 3.2 * u, col)
		bt.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 6) * u, c + Vector2(-3, -1) * u, c + Vector2(3, -1) * u, c + Vector2(5, 6) * u]), col)
	else:
		bt.draw_rect(Rect2(c + Vector2(-6, -2) * u, Vector2(12, 9) * u), col)
		bt.draw_arc(c + Vector2(0, -2) * u, 3.5 * u, PI, TAU, 8, col, maxf(1.0, 1.4 * u), true)
