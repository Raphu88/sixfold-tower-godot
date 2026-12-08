extends Control
## THE WALK TO COURT: a new climber's opening is the Entity's story told in
## pictures (opening.gd, new_start.gd INTRO), broken up by three short walks
## through the city you grew up in (menu.gd's "home" and "walk" pages;
## start_pages.gd plays them in ORDER). First the Entity asks where you grew
## up (one button a city: the home question), then:
##
##   scene 1, scene 2   the world nearly unmade; six towers over six wells
##   walk "market"      the market street at dusk: the crystal lamps flare on
##                      one after another (you learn to walk), and the street
##                      opens on the overlook, the city's tower glowing on the
##                      horizon over its well
##   scene 3            the dead land and the Turning
##   walk "parade"      marked climbers march along the avenue behind the
##                      crowd. A cart breaks loose from the parade and careers
##                      down through a gap in the crowd, across the street
##                      (a shout, a rumble and a flat danger lane on the
##                      ground): roll out of its way (you learn to roll). The
##                      crowd is packed too deep to see over, so you hop up on
##                      the fountain's rim (you learn to jump): the view lifts
##                      over their heads to the parade
##   scene 4, 5, 6      why people climb; the ride; the Entity and the Grace
##   walk "gates"       a few steps to the Noble's gates, the Entity beside you
##                      now; walk in (or Go in) for the court
##
## Skip (or Esc / Start) goes to the court at any time; Back to the scene
## before. Behind the city question it shows the overlook of the city being
## chosen ("preview").
##
## Everything is drawn in code, lit from the top-left with the shading
## toolkit (draw_util.gd Batch); the words, prompts, the danger lane, the
## shout and touch buttons stay flat. The city's look comes from its station
## (stations.gd STATIONS: lamp, banner, trim, sky; its tower's essence and
## torch: towers.gd) and STYLES (walls, roofs, ground and what lies below the
## street). The climber and the townsfolk are the tower's own climber drawing
## (player.gd dolls, drawing only); the climber is a hooded traveller in a
## plain cloak (CLIMBER), as the look is chosen later, at court. It moves on
## the climber's own numbers (combat.gd CLIMBER: walk, jump, roll) and reads
## the keys, a controller (the left stick or the d-pad; A jumps, B rolls,
## Start skips: read here from the controller's own events, as the menu
## pauses the game and pad.gd holds the game's actions back while it does)
## and, on a phone, its own joystick and Jump and Roll buttons where
## touch.gd's would be. Its numbers are WALK, its words SAYS and TEXT (the
## Data editor).

signal finished  # the walk's end (its last steps, or through the gates): on with the story
signal skipped  # Skip, Esc or Start: on to the court
signal went_back  # Back: the scene before

const UI := preload("res://scripts/ui/ui.gd")
const Art := preload("res://scripts/train/train_art.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Shade := preload("res://scripts/draw/shade.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Stations := preload("res://scripts/train/stations.gd")
const StationView := preload("res://scripts/train/station_view.gd")
const Appearance := preload("res://scripts/draw/appearance.gd")
const Combat := preload("res://scripts/combat/combat.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Layout := preload("res://scripts/ui/layout.gd")
const Pronouns := preload("res://scripts/story/pronouns.gd")
const Palette := preload("res://scripts/draw/palette.gd")

## "on": the opening's pictures are broken up by these walks (false: the six
## pictures only, opening.gd); "pace": the walk's speed, times the
## climber's own (a stroll); "read_min", "read_word", "read_max": seconds a
## line stays before the next may take its place (by its words);
## "lamps_on": seconds between one lamp lighting and the next as the market
## walk begins; "cart_warn": seconds the cart rocks loose (the shout, the
## lane flashing) before it runs; "cart_speed": how fast it careers across
## the street; "cart_hold": how close it comes (above you) before it waits
## for your roll, while you're in its lane; "watch": seconds you watch the
## parade from the fountain before you may walk on; "fade": seconds the end
## of a walk takes to fade; "people": how many townsfolk (times the usual);
## "fps": the most redraws of the scenery a second.
static var WALK := {"on": true, "pace": 0.85, "read_min": 3.0, "read_word": 0.22, "read_max": 6.0, "lamps_on": 0.22,
	"cart_warn": 1.1, "cart_speed": 300.0, "cart_hold": 70.0, "watch": 2.4, "fade": 0.7, "people": 1.0, "fps": 30.0}

## The order the opening plays in: a number is one of the six pictures
## (new_start.gd INTRO, drawn by opening.gd), a name one of the walks.
static var ORDER := [0, 1, "market", 2, "parade", 3, 4, 5, "gates"]

## The Entity's lines on the walks: id -> [what sets it off (a note for
## the writer), the line]. Short: the pictures carry the story. {tower} is your
## city's tower; no pronouns: they're chosen later, at court.
static var SAYS := {
	"market": ["The market walk begins: the lamps light up",
		"Crystals from the towers light every lamp you see. Come, walk with me."],
	"overlook": ["The overlook: the tower on the horizon",
		"There's {tower}, on the horizon, over its well. Your first climb, one day."],
	"parade": ["The parade walk begins",
		"A parade! The city's marked climbers, home from their towers."],
	"cart": ["A cart breaks loose from the parade",
		"Look out, that cart's loose! Roll out of its way!"],
	"rolled": ["The cart has gone by",
		"Close! A roll gets you out of the way of almost anything."],
	"fountain": ["Near the fountain, the crowd too deep to see over",
		"I can't see a thing past all these heads. Hop up on the fountain's rim."],
	"view": ["Up on the fountain, the parade over the crowd",
		"There they go. The whole city turns out for climbers who come down marked."],
	"gates": ["The gates walk begins, the Entity beside you",
		"Here we are: the Noble's gates. Walk in, and I'll be right beside you."],
}

static var TEXT := {
	"home": "First, where did you grow up? Its Noble grants your Grace, so that's where we're going, through its streets. Its tower will be your first, and its station your home.",
	"city": "%s\nnear %s",
	"city_help": "You grew up in %s, near %s. My story walks you through its streets to the court of its Noble, %s. Your first climb is in that tower, and its station is your home.",
	"walk_keys": "Walk with {move}.",
	"walk_touch": "Put a thumb on the left of the screen and slide it to walk.",
	"walk_on": "Walk on with {move}.",
	"walk_on_touch": "Slide a thumb on the left of the screen to walk on.",
	"roll": "Press {roll} to roll out of the cart's way!",
	"jump": "Press {jump} to hop up on the fountain's rim.",
	"gates": "Walk through the gates to go in.",
	"gates_touch": "Walk through the gates, or tap Go in.",
	"shout": "Look out!",
	"skip": "Skip",
	"skip_key": "Skip (%s)",
	"back": "Back",
	"go_in": "Go in",
	"jump_btn": "Jump",
	"roll_btn": "Roll",
	"stick": "touch here to walk",
}

## Each city's own stone, roofs and ground (darkened for dusk as they're
## drawn), and what lies below the street: "kind" heights (a drop into the
## clouds), harbour (the quay and its boats), forge (a lane of glowing
## grates), desert (palms and awnings on the terrace below), cliffs (a drop
## to the sea of embers), thorn (a hedge of thorn and fireflies).
static var STYLES := {
	"gryphon": {"kind": "heights", "wall": Color(0.64, 0.64, 0.7), "roof": Color(0.3, 0.38, 0.56), "ground": Color(0.44, 0.44, 0.5), "stone": Color(0.54, 0.54, 0.6)},
	"kraken": {"kind": "harbour", "wall": Color(0.68, 0.72, 0.7), "roof": Color(0.2, 0.4, 0.44), "ground": Color(0.32, 0.38, 0.4), "stone": Color(0.46, 0.5, 0.5)},
	"wyvern": {"kind": "forge", "wall": Color(0.46, 0.28, 0.24), "roof": Color(0.26, 0.2, 0.2), "ground": Color(0.28, 0.24, 0.24), "stone": Color(0.36, 0.31, 0.3)},
	"manticore": {"kind": "desert", "wall": Color(0.8, 0.66, 0.46), "roof": Color(0.7, 0.55, 0.36), "ground": Color(0.62, 0.52, 0.38), "stone": Color(0.72, 0.6, 0.44)},
	"firebird": {"kind": "cliffs", "wall": Color(0.64, 0.38, 0.28), "roof": Color(0.6, 0.28, 0.17), "ground": Color(0.44, 0.3, 0.26), "stone": Color(0.54, 0.38, 0.32)},
	"chimera": {"kind": "thorn", "wall": Color(0.58, 0.52, 0.42), "roof": Color(0.28, 0.4, 0.24), "ground": Color(0.32, 0.3, 0.24), "stone": Color(0.42, 0.4, 0.34)},
}

## The climber as the walk shows them: a hooded traveller in a plain cloak
## (appearance.gd ids; the rest is appearance.gd DEFAULTS).
static var CLIMBER := {"cloak": "charcoal", "hood": "up", "tunic": "brown", "trim": "none", "pattern": "plain"}

# --- the street's shape (world units: the climber is 14 across the middle) ---------
const R := 14.0
const START := Vector2(150.0, 96.0)
const END_X := 5420.0
const TOP := -178.0  # world y at the top of the view
const SPAN := 420.0  # how much world the view shows, top to bottom
const HORIZON := -62.0  # where the land meets the sky (behind the houses)
## The three walks: where each begins, where its end is (walking past `to`
## ends it; the parade ends once you walk on from the fountain, the gates
## by going in), and how far the view may go.
const SEGMENTS := {
	"market": {"start": Vector2(150.0, 96.0), "to": 1800.0, "view": Vector2(-200.0, 2000.0)},
	"parade": {"start": Vector2(3070.0, 100.0), "to": 99999.0, "view": Vector2(2700.0, 4150.0)},
	"gates": {"start": Vector2(4700.0, 104.0), "to": 99999.0, "view": Vector2(4300.0, 5580.0)},
}
## The street's stretches: [from x, to x, kind, walkable top, walkable bottom].
const SECTIONS := [
	[-400.0, 1250.0, "market", 0.0, 160.0],
	[1250.0, 1850.0, "overlook", 0.0, 160.0],
	[1850.0, 3300.0, "street", 0.0, 160.0],
	[3300.0, 4000.0, "parade", 34.0, 160.0],
	[4000.0, 4700.0, "street", 0.0, 160.0],
	[4700.0, 6000.0, "gates", 14.0, 160.0],
]
const RAMP := 70.0  # a stretch's edges ease in over this far
## The house fronts along the top: [from x, to x, their foot, height].
const FACADES := [[-400.0, 1250.0, 0.0, 1.0], [1850.0, 3300.0, 0.0, 1.0], [3300.0, 4000.0, -66.0, 1.1],
	[4000.0, 4700.0, 0.0, 1.0], [4700.0, 5100.0, 14.0, 1.15], [5380.0, 6000.0, 14.0, 1.15]]
const LAMPS := [Vector2(300, 6), Vector2(560, 166), Vector2(820, 6), Vector2(1080, 166), Vector2(1900, 6), Vector2(2150, 166), Vector2(2400, 6),
	Vector2(2900, 6), Vector2(3010, 166), Vector2(3150, 6), Vector2(3290, 166), Vector2(4100, 166), Vector2(4400, 6), Vector2(4560, 166),
	Vector2(4760, 20), Vector2(5000, 166), Vector2(5440, 166)]
const STALLS := [400.0, 680.0, 940.0, 2020.0, 2280.0]  # the stalls along the top (their middles)
const GATE := Vector2(5180.0, 5300.0)  # the gate's sides
const GATES_OPEN := 4880.0  # the gates open as you come this far
const COURT := Vector2(5100.0, 5380.0)  # the gatehouse
const OVERLOOK := Vector2(1250.0, 1850.0)
const OVERLOOK_AT := 1360.0  # the overlook's line, from here
const PARADE := Vector2(3300.0, 4000.0)
const TOWER_X := 1560.0  # the tower stands behind the overlook
const PARADE_Y := -40.0
## The cart's lane: down through a gap in the crowd and across the street
## (its middle; half its width), from the avenue to the steps down at the
## street's far edge.
const LANE_X := 3500.0
const LANE_W := 34.0
const CART_TOP := -70.0  # where it breaks loose (on the avenue)
const CART_END := 300.0  # where it's gone (down the steps)
const CART_SCALE := 1.3  # how big it's drawn
## The fountain in the street: its middle and its basin's half-size (an
## oval: seen from above at a slant), the rim's height (standing on it) and
## how near its rim a jump reaches it.
const FOUNTAIN := Vector2(3720.0, 84.0)
const BASIN := Vector2(50.0, 26.0)
const RIM_H := 13.0
const RIM_REACH := 34.0
## The crowd packed across the street's end: no way through.
const PACKED_X := 3850.0
## How far the view lifts (to look at the sky): [from x, to x, lift].
const LIFTS := [[1300.0, 1850.0, -30.0], [5000.0, 6000.0, -26.0]]

var main  # main.gd (sounds, the input in use); may be null in tests
var city := ""  # the station walked
var mode := ""  # "preview" (behind the city question) or "walk"
var segment := ""  # the walk walked (SEGMENTS)
var pos := START
var vel := Vector2.ZERO
var aim := Vector2.RIGHT
var jump_t := 0.0
var jump_vel := Vector2.ZERO
var jump_from := Vector2.ZERO
var jump_to := Vector2.ZERO
var jump_rim := false  # this jump lands on the fountain's rim
var roll_t := 0.0
var roll_cd := 0.0
var roll_dir := Vector2.RIGHT
var up := false  # standing on the fountain's rim
var clock := 0.0  # seconds since the walk began (or the preview showed)
var cam := Vector2.ZERO  # x across, y the lift
var said := {}  # SAYS id -> how often it was set off (tests: once)
var queue: Array = []  # lines set off, waiting their turn
var line := ""  # the line showing (a SAYS id)
var line_t := 0.0
var moved := 0.0  # how far you've walked
var jumped := false  # landed on the fountain's rim
var rolled := false  # rolled since the cart broke loose
var watch_t := 0.0  # seconds up on the rim
var view_k := 0.0  # how far the view has lifted over the crowd (0 to 1, eased)
var cart_t := -1.0  # seconds since the cart broke loose (-1: not yet)
var cart_y := CART_TOP
var cart_held := false  # waiting for your roll
var dodged := false  # the cart has gone by you
var entity_t := -1.0
var entity_at := Vector2.ZERO
var gate_t := -1.0
var leaving := -1.0  # the walk's end: the fade
var ended := false
var shake := 0.0
var draws := 0  # (tests)
var pad_presses := 0  # controller presses read (tests)
var _u := 1.0
var _view_s := Vector2(1280, 720)
var _redraw := 0.0
var _step_t := 0.0
var _drum_t := 0.0
var _lamp_lit: Array = []
var _st := {}  # the city's look (look())
var _buildings: Array = []
var _folk: Array = []  # {doll, kind, a, b, y, speed, wait, dir}
var _dust: Array = []  # the cart's dust: [pos, age]
var _crashed := false
var _rumble_t := 0.0
# Touch: the walk's own stick and buttons (touch.gd's sit under the menu).
var stick_touch := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var stick_vec := Vector2.ZERO
var _press := {}  # touch index -> what it went down on
var _want := {}  # "jump" / "roll": pressed, for the next step
# The nodes.
var sky: Node2D
var world: Node2D
var back: Node2D
var actors: Node2D
var front: Node2D
var heads: Node2D  # the crowd's far rows, between the parade and the street (y-sorted)
var fountain: Node2D  # (y-sorted with the people)
var cart: Node2D  # (y-sorted with the people)
var hud: Control
var climber  # a player.gd doll
var bubble_box: VBoxContainer
var bubble: Control
var go_b: Button
var skip_b: Button
var back_b: Button
var btn_row: HBoxContainer
var prompt_l: Label
var _prompt_key := ""
var _skip_key := ""
var PlayerScript: GDScript
var Entity: GDScript

class Layer extends Node2D:
	var paint: Callable

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


class Pane extends Control:
	var paint: Callable

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PlayerScript = load("res://scripts/combat/player.gd")
	Entity = load("res://scripts/story/entity.gd")
	sky = Layer.new()
	sky.paint = _paint_sky
	add_child(sky)
	world = Node2D.new()
	add_child(world)
	back = Layer.new()
	back.paint = _paint_back
	world.add_child(back)
	actors = Node2D.new()
	actors.y_sort_enabled = true
	world.add_child(actors)
	# Drawn among the people, by how far down the street they stand: the
	# crowd's far rows (behind the near ones, in front of the marchers), the
	# fountain and the runaway cart. Each draws in world space (_paint_* undo
	# its position).
	heads = Layer.new()
	heads.paint = _paint_heads
	heads.position = Vector2(0.0, -2.0)
	actors.add_child(heads)
	fountain = Layer.new()
	fountain.paint = _paint_fountain
	fountain.position = Vector2(0.0, FOUNTAIN.y)
	actors.add_child(fountain)
	cart = Layer.new()
	cart.paint = _paint_cart
	actors.add_child(cart)
	front = Layer.new()
	front.paint = _paint_front
	world.add_child(front)
	hud = Pane.new()
	hud.paint = _paint_hud
	add_child(hud)
	# The Entity's words along the bottom, the prompt over them.
	bubble_box = VBoxContainer.new()
	bubble_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_box.add_theme_constant_override("separation", 6)
	hud.add_child(bubble_box)
	prompt_l = Label.new()
	prompt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.style_label(prompt_l, "display", 18, UI.GILT_HI)
	prompt_l.add_theme_constant_override("outline_size", 6)
	prompt_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	hud.add_child(prompt_l)
	# Go in (at the gates), Back and Skip, top right.
	btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(btn_row)
	go_b = _make_button(String(TEXT["go_in"]), func(): go_in(), "start:walk_go")
	go_b.set_meta("walk_go", true)
	for state in ["normal", "hover"]:
		go_b.add_theme_stylebox_override(state, UI.primary_box(state))
	go_b.add_theme_color_override("font_color", UI.GILT_HI)
	go_b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.75))
	go_b.hide()
	btn_row.add_child(go_b)
	back_b = _make_button(String(TEXT["back"]), func(): went_back.emit(), "start:walk_back")
	back_b.set_meta("walk_back", true)
	btn_row.add_child(back_b)
	skip_b = _make_button(String(TEXT["skip"]), func(): skip(), "start:walk_skip")
	skip_b.set_meta("walk_skip", true)
	btn_row.add_child(skip_b)
	visibility_changed.connect(func():
		if not visible:
			_let_go())


func _make_button(text: String, action: Callable, help: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE  # (the keys walk; Esc or Start skip)
	b.custom_minimum_size = Vector2(92, 36)
	b.set_meta("help", help)
	b.pressed.connect(action)
	return b


# --- starting, the city's look -------------------------------------------------------

## The look of a city: its station's colours, its tower's, and STYLES.
static func look(station: String) -> Dictionary:
	var st: Dictionary = Stations.station(station) if station != "" else Stations.STATIONS[0]
	var out: Dictionary = (STYLES.get(String(st.get("id", "")), STYLES["gryphon"]) as Dictionary).duplicate()
	for k in ["lamp", "banner", "trim", "sky", "name", "noble", "tower"]:
		out[k] = st.get(k)
	var tw := String(st.get("tower", "gryphon"))
	var ess := String(Towers.TOWERS.get(tw, {}).get("essence", "air"))
	out["essence"] = Essence.color(ess)
	out["torch"] = Towers.TOWERS.get(tw, {}).get("torch", out["essence"])
	out["crystal"] = (out["essence"] as Color).lerp(Color(out["lamp"]), 0.35)
	return out


## Shows the city's overlook behind the city question (no walking).
func preview(station: String) -> void:
	if station == "":
		station = String(Stations.STATIONS[0]["id"])
	if mode == "preview" and city == station:
		return
	_set_city(station)
	mode = "preview"
	clock = 0.0
	pos = Vector2(TOWER_X - 30.0, 26.0)
	aim = Vector2.UP
	cam = Vector2(TOWER_X, 0.0)
	_reset_state()
	_sync_dolls(0.0)
	_layout_hud()


## Walk `seg` (SEGMENTS: "market", "parade" or "gates") in this city, from
## its start.
func begin(station: String, seg := "market") -> void:
	if station == "":
		station = String(Stations.STATIONS[0]["id"])
	if not SEGMENTS.has(seg):
		seg = "market"
	if mode == "walk" and city == station and segment == seg and not ended:
		return  # (the page built again: the walk goes on)
	_set_city(station)
	mode = "walk"
	segment = seg
	clock = 0.0
	pos = SEGMENTS[seg]["start"]
	aim = Vector2.RIGHT
	_reset_state()
	cam = Vector2(_cam_x(pos.x), lift_at(pos.x))
	match seg:
		"market":
			_tell("market")
		"parade":
			_tell("parade")
		"gates":
			_tell("gates")
			entity_t = 0.0  # (the Entity has shown itself in the story: it walks beside you now)
			entity_at = pos + Vector2(-30.0, -42.0)
	_sync_dolls(0.0)
	_layout_hud()


## Out of the walk (the page left): nothing more happens until it begins again.
func stop() -> void:
	mode = ""
	_let_go()


func _reset_state() -> void:
	vel = Vector2.ZERO
	jump_t = 0.0
	roll_t = 0.0
	roll_cd = 0.0
	up = false
	said = {}
	queue = []
	line = ""
	line_t = 0.0
	moved = 0.0
	jumped = false
	rolled = false
	watch_t = 0.0
	view_k = 0.0
	cart_t = -1.0
	cart_y = CART_TOP
	cart_held = false
	dodged = false
	entity_t = -1.0
	gate_t = -1.0
	leaving = -1.0
	ended = false
	shake = 0.0
	_dust = []
	_crashed = false
	_want = {}
	_show_line()
	_lamp_lit = []
	for i in LAMPS.size():
		_lamp_lit.append(mode == "preview" or segment != "market")


func _set_city(station: String) -> void:
	if station == city and climber != null and is_instance_valid(climber):
		return
	city = station
	_st = look(station)
	_plan_buildings()
	_make_people()
	if sky != null:
		sky.queue_redraw()


func _plan_buildings() -> void:
	_buildings = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(city) & 0x7fffffff
	for run in FACADES:
		var x := float(run[0])
		while x < float(run[1]) - 24.0:
			var w := minf(rng.randf_range(86.0, 150.0), float(run[1]) - x)
			_buildings.append({"x": x, "w": w, "base": float(run[2]), "h": rng.randf_range(98.0, 136.0) * float(run[3]),
				"seed": rng.randi() & 0xffff, "tint": rng.randf_range(-0.07, 0.07), "door": rng.randf() < 0.65, "awning": rng.randf() < 0.5})
			x += w


## A doll that draws like the climber (player.gd, drawing only: no physics).
func _doll(app: Dictionary, weapon := "fists", armor := ""):
	var d = PlayerScript.new()
	d.mouse_aim = false
	var g: Dictionary = Gear.start_gear()
	g["melee"] = {}
	g["ranged"] = {}
	if weapon != "fists" and Gear.is_gear(weapon):
		g["melee"] = Gear.make(weapon, "common")
	if armor != "" and Gear.is_gear(armor):
		g["armor"] = Gear.make(armor, "common")
	d.gear = g
	d.weapon = weapon if weapon == "fists" or not (g["melee"] as Dictionary).is_empty() else "fists"
	actors.add_child(d)
	d.set_physics_process(false)  # (drawing only: after it joins the tree, which turns it on)
	d.collision_layer = 0
	d.collision_mask = 0
	var full: Dictionary = Appearance.DEFAULTS.duplicate()
	full.merge(app, true)
	d.appearance_look = Appearance.look(full)
	return d


func _make_people() -> void:
	for f in _folk:
		if is_instance_valid(f["doll"]):
			f["doll"].queue_free()
	_folk = []
	if climber != null and is_instance_valid(climber):
		climber.queue_free()
	climber = _doll(CLIMBER)
	var rng := RandomNumberGenerator.new()
	rng.seed = (hash(city) + 77) & 0x7fffffff
	var banner: Color = _st["banner"]
	var many := clampf(float(WALK["people"]), 0.0, 2.0)
	# [kind, from x, to x, y, facing]: sellers at their stalls, walkers, lookers.
	var plan: Array = [
		["seller", 420.0, 0.0, 26.0, Vector2.DOWN], ["seller", 700.0, 0.0, 26.0, Vector2.DOWN], ["seller", 960.0, 0.0, 24.0, Vector2.DOWN],
		["walker", 240.0, 900.0, 70.0, Vector2.RIGHT], ["walker", 520.0, 1180.0, 128.0, Vector2.LEFT], ["walker", 820.0, 1600.0, 104.0, Vector2.RIGHT],
		["looker", 1460.0, 0.0, 18.0, Vector2.UP], ["looker", 1700.0, 0.0, 20.0, Vector2(0.3, -1.0)],
		["seller", 2040.0, 0.0, 26.0, Vector2.DOWN], ["walker", 1900.0, 2460.0, 120.0, Vector2.LEFT], ["seller", 2300.0, 0.0, 24.0, Vector2.DOWN],
		["walker", 2520.0, 2980.0, 100.0, Vector2.LEFT], ["walker", 3020.0, 3280.0, 120.0, Vector2.RIGHT],
		["walker", 4020.0, 4180.0, 60.0, Vector2.LEFT], ["walker", 4380.0, 4680.0, 130.0, Vector2.LEFT], ["walker", 4740.0, 5060.0, 120.0, Vector2.RIGHT], ["looker", 4900.0, 0.0, 30.0, Vector2(0.4, -1.0)],
	]
	if many < 1.0:
		plan = plan.slice(0, int(round(plan.size() * many)))
	for p in plan:
		var app: Dictionary = Appearance.random({}, rng)
		app["hood"] = "down" if rng.randf() < 0.7 else "up"
		var d = _doll(app)
		var f := {"doll": d, "kind": String(p[0]), "a": float(p[1]), "b": float(p[2]), "y": float(p[3]), "face": p[4],
			"speed": rng.randf_range(34.0, 52.0), "wait": rng.randf_range(0.0, 2.0), "dir": 1.0 if (p[4] as Vector2).x >= 0.0 else -1.0, "x": float(p[1]), "hop": 0.0}
		_folk.append(f)
	# The crowd at the parade, backs to the street, two rows deep, parted
	# where a lane comes down from the avenue (the cart's way: LANE_X).
	var spots: Array = [3340.0, 3384.0, 3428.0, 3572.0, 3616.0, 3660.0, 3704.0, 3748.0, 3792.0]
	for i in spots.size():
		var app2: Dictionary = Appearance.random({}, rng)
		app2["hood"] = "down"
		var x := float(spots[i]) + rng.randf_range(-6.0, 6.0)
		var row := i % 2
		_folk.append({"doll": _doll(app2), "kind": "crowd", "a": x, "b": 0.0, "y": 24.0 if row == 0 else 8.0, "face": Vector2(rng.randf_range(-0.2, 0.2), -1.0), "speed": 0.0, "wait": rng.randf_range(0.0, 3.0), "dir": 1.0, "x": x, "hop": 0.0})
	# ...and packed across the street's far end, craning to see.
	for i in 6:
		var app5: Dictionary = Appearance.random({}, rng)
		app5["hood"] = "down" if i % 3 != 1 else "up"
		var x2 := PACKED_X + 22.0 + (i % 2) * 36.0 + rng.randf_range(-5.0, 5.0)
		var y2 := 46.0 + i * 21.0
		_folk.append({"doll": _doll(app5), "kind": "crowd", "a": x2, "b": 0.0, "y": y2, "face": Vector2(rng.randf_range(-0.5, -0.1), -1.0), "speed": 0.0, "wait": rng.randf_range(0.0, 3.0), "dir": 1.0, "x": x2, "hop": 0.0})


	# The marked climbers marching along the avenue behind the crowd, in the city's colours.
	for i in 6:
		var app3: Dictionary = Appearance.random({}, rng)
		app3["cloak"] = Appearance.custom_id(banner)
		app3["trim"] = "gold"
		app3["hood"] = "down"
		var wp: String = ["sword", "spear", "sword", "war_hammer", "spear", "sword"][i]
		_folk.append({"doll": _doll(app3, String(wp), "chain" if i % 2 == 0 else "leather"), "kind": "marcher", "a": i * 74.0, "b": 0.0, "y": PARADE_Y,
			"face": Vector2.LEFT, "speed": 46.0, "wait": 0.0, "dir": -1.0, "x": PARADE.y - 40.0 - i * 74.0, "hop": 0.0, "mark": Essence.color(["air", "water", "iron", "fire", "stone", "blade"][absi(i + hash(city)) % 6])})
	# Two guards at the Noble's gates.
	for gx in [GATE.x - 22.0, GATE.y + 22.0]:
		var app4: Dictionary = Appearance.DEFAULTS.duplicate()
		app4.merge({"cloak": Appearance.custom_id(banner), "tunic": Appearance.custom_id(Color(_st["trim"]).lightened(0.1)), "hood": "down", "trim": "gold", "hair": "cropped"}, true)
		_folk.append({"doll": _doll(app4, "spear", "chain"), "kind": "guard", "a": gx, "b": 0.0, "y": 28.0, "face": Vector2.DOWN, "speed": 0.0, "wait": 0.0, "dir": 1.0, "x": gx, "hop": 0.0})


# --- the street ----------------------------------------------------------------------

static func section_at(x: float) -> Array:
	for s in SECTIONS:
		if x >= float(s[0]) and x < float(s[1]):
			return s
	return SECTIONS[SECTIONS.size() - 1]


## Where the street can be walked at `x`: Vector2(top, bottom), eased over
## RAMP where one stretch meets the next.
static func band(x: float) -> Vector2:
	var s := section_at(x)
	var here := Vector2(float(s[3]), float(s[4]))
	var i := SECTIONS.find(s)
	if i > 0 and x - float(s[0]) < RAMP:
		var p: Array = SECTIONS[i - 1]
		var prev := Vector2(float(p[3]), float(p[4]))
		var k := smoothstep(0.0, 1.0, (x - float(s[0])) / RAMP)
		return prev.lerp(here, k) if prev.y - prev.x > here.y - here.x else here  # (narrowing eases in; widening is at once)
	return here


## How far the view lifts here (LIFTS: the overlook, the gates).
static func lift_at(x: float) -> float:
	for l in LIFTS:
		if x >= float(l[0]) and x < float(l[1]):
			return float(l[2])
	return 0.0


func _cam_x(x: float) -> float:
	var half := _view_s.x / maxf(_u, 0.01) * 0.5
	var lo := -200.0
	var hi := END_X + 160.0
	if mode == "walk" and SEGMENTS.has(segment):
		var v: Vector2 = SEGMENTS[segment]["view"]
		lo = v.x
		hi = v.y
	return clampf(x + 80.0, lo + half, maxf(hi - half, lo + half))


func _view() -> Vector2:
	return size if size.x > 1.0 else get_viewport_rect().size


func _process(delta: float) -> void:
	if not is_visible_in_tree() or mode == "":
		return
	step(minf(delta, 0.05))


## One step of the walk (tests drive it by hand).
func step(dt: float) -> void:
	_view_s = _view()
	_u = clampf(_view_s.y / SPAN, 0.5, 3.0)
	clock += dt
	if mode == "walk":
		_walk(dt)
	else:
		cam = Vector2(TOWER_X, 0.0)
	_sync_dolls(dt)
	var sh := Vector2.ZERO
	if shake > 0.0:
		shake = maxf(shake - dt, 0.0)
		sh = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 2.2 * shake * _u
	world.position = Vector2(_view_s.x * 0.5 - cam.x * _u, -(TOP + cam.y) * _u) + sh
	world.scale = Vector2(_u, _u)
	cart.position = Vector2(LANE_X, cart_y + 14.0)
	_redraw -= dt
	if _redraw <= 0.0:
		_redraw = 1.0 / maxf(float(WALK["fps"]), 1.0)
		sky.queue_redraw()
		back.queue_redraw()
		front.queue_redraw()
		hud.queue_redraw()
		if segment == "parade" or mode == "preview":
			heads.queue_redraw()
			fountain.queue_redraw()
			cart.queue_redraw()
		draws += 1
	_layout_hud()


## The controller's d-pad as a direction (the left stick comes through the
## input map's move actions; the d-pad isn't in them: in the tower it
## changes weapons and items).
static func dpad() -> Vector2:
	var d := Controls.PAD_DEVICE
	return Vector2(float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)),
		float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)))


## Where you mean to go: the keys or the left stick, else the d-pad, else
## the phone's own stick.
func move_input() -> Vector2:
	var inp := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dp := dpad()
	if inp.length() < 0.1 and dp != Vector2.ZERO:
		inp = dp.normalized()
	if stick_vec != Vector2.ZERO:
		inp = stick_vec
	return inp


func _walk(dt: float) -> void:
	if ended:
		return
	# Esc or Start: skip to the court.
	if Input.is_action_just_pressed("pause"):
		skip()
		return
	_tick_lamps()
	var inp := move_input()
	var fresh := clock < 0.3  # (the press that chose the city or went on from a picture is not a jump or a roll)
	if leaving >= 0.0:
		leaving += dt
		match segment:
			"gates":
				inp = Vector2(clampf(((GATE.x + GATE.y) * 0.5 - pos.x) / 30.0, -1.0, 1.0), -1.0).normalized()
			"parade":
				inp = Vector2.ZERO
			_:
				inp = Vector2.RIGHT
		if leaving >= float(WALK["fade"]):
			ended = true
			finished.emit()
			return
	var walk := float(Combat.CLIMBER["walk"]) * float(WALK["pace"])
	if cart_running() and not dodged and in_lane(pos.x) and roll_t <= 0.0:
		walk *= 0.25  # (it bears down: everything slows but a roll)
	roll_cd = maxf(roll_cd - dt, 0.0)
	var want_jump := (Input.is_action_just_pressed("jump") and not fresh) or bool(_want.get("jump", false))
	var want_roll := (Input.is_action_just_pressed("roll") and not fresh) or bool(_want.get("roll", false))
	_want = {}
	if up:
		# On the fountain's rim, watching the parade; then walk on.
		watch_t += dt
		aim = Vector2(0.15, -1.0).normalized()
		if leaving < 0.0 and watch_t >= float(WALK["watch"]) and (inp.length() > 0.5 or want_jump):
			_walk_on()
		inp = Vector2.ZERO
	else:
		if leaving < 0.0 and want_jump:
			_jump(inp, walk)
		if leaving < 0.0 and want_roll:
			_roll(inp)
	var v := inp * walk
	var land_now := false
	if roll_t > 0.0:
		roll_t -= dt
		v = roll_dir * float(Combat.CLIMBER["roll_speed"])
	elif jump_t > 0.0:
		jump_t -= dt
		v = jump_vel
		land_now = jump_t <= 0.0
	if inp.length() > 0.1 and roll_t <= 0.0 and jump_t <= 0.0:
		aim = inp.normalized()
	var was := pos
	if jump_rim and (jump_t > 0.0 or land_now):
		# The leap onto the rim.
		var k := clampf(1.0 - jump_t / float(Combat.CLIMBER["jump_time"]), 0.0, 1.0)
		pos = jump_from.lerp(jump_to, smoothstep(0.0, 1.0, k))
	elif not up:
		var nx := clampf(pos.x + v.x * dt, 40.0, END_X)
		if _blocked(nx):
			nx = pos.x
		var bd := band(nx)
		var ny := clampf(pos.y + v.y * dt, bd.x + R * 0.55, bd.y - R * 0.35)
		if leaving >= 0.0 and segment == "gates":
			ny = pos.y + v.y * dt  # (through the gates)
		pos = _round_basin(Vector2(nx, ny))
	if land_now:
		_land()
	vel = (pos - was) / maxf(dt, 0.0001)
	moved += (pos - was).length()
	if jump_t <= 0.0 and roll_t <= 0.0:
		_steps(dt, vel.length())
	_beats()
	_lines(dt)
	_tick_cart(dt)
	_tick_parade(dt)
	if entity_t >= 0.0:
		entity_t += dt
		var want := pos + Vector2(-30.0 if aim.x >= 0.0 else 30.0, -42.0)
		entity_at = entity_at.lerp(want, 1.0 - exp(-dt * 3.0)) if entity_t > 0.05 else want
	if gate_t >= 0.0:
		gate_t += dt
		# Into the gates: walking up through them goes in.
		if leaving < 0.0 and pos.x > GATE.x + 8.0 and pos.x < GATE.y - 8.0 and pos.y <= band(pos.x).x + R + 2.0 and inp.y < -0.3:
			go_in()
	# The end of the market walk: on past the overlook.
	if leaving < 0.0 and pos.x >= float(SEGMENTS[segment]["to"]):
		_walk_on()
	# The camera follows, and looks up from the fountain's rim (over the crowd).
	var cx := _cam_x(pos.x)
	cam.x = lerpf(cam.x, cx, 1.0 - exp(-dt * 5.0))
	cam.y = lerpf(cam.y, -40.0 if up else lift_at(pos.x), 1.0 - exp(-dt * 3.0))
	view_k = move_toward(view_k, 1.0 if up else 0.0, dt * 1.6)


## A jump (combat.gd CLIMBER "jump_time"), as the climber's; near the
## fountain, onto its rim.
func _jump(inp: Vector2, walk: float) -> void:
	if roll_t > 0.0 or jump_t > 0.0:
		return
	jump_t = float(Combat.CLIMBER["jump_time"])
	jump_rim = segment == "parade" and near_rim(pos)
	if jump_rim:
		jump_from = pos
		jump_to = rim_spot(pos)
		jump_vel = Vector2.ZERO
	else:
		jump_vel = inp * walk
	_sfx("roll", 1.35, -6.0)


func _land() -> void:
	jump_t = 0.0
	if climber != null and is_instance_valid(climber):
		climber.squash = 0.5
	if jump_rim:
		jump_rim = false
		pos = jump_to
		up = true
		watch_t = 0.0
		_sfx("stone_thud", 1.2, -8.0)
		if not jumped:
			jumped = true
			_tell("view")
			_sfx("chime", 1.2, -8.0)
	_sfx("step", 0.8, -4.0)


func _roll(inp: Vector2) -> void:
	if roll_cd > 0.0 or roll_t > 0.0 or jump_t > 0.0:
		return
	roll_dir = inp.normalized() if inp.length() > 0.1 else aim
	if cart_t >= 0.0 and not dodged and in_lane(pos.x):
		# Out of the cart's way: across its lane, whichever way you lean
		# (else to the nearer side).
		var side := signf(roll_dir.x) if absf(roll_dir.x) > 0.3 else (1.0 if pos.x >= LANE_X else -1.0)
		roll_dir = Vector2(side, 0.0)
	if cart_t >= 0.0:
		rolled = true
	roll_t = float(Combat.CLIMBER["roll_time"])
	roll_cd = roll_t + float(Combat.CLIMBER["roll_cooldown"])
	if climber != null and is_instance_valid(climber):
		climber.squash = 0.6
	_sfx("roll")


## Presses from the walk's own touch buttons, the controller (and tests):
## "jump" or "roll".
func press(what: String) -> void:
	_want[what] = true


## On from here: the walk fades out and the story goes on.
func _walk_on() -> void:
	if leaving >= 0.0 or ended:
		return
	leaving = 0.0


## Moving to `nx` runs into the crowd packed across the parade street's end.
## Moving away is fine.
func _blocked(nx: float) -> bool:
	return segment == "parade" and nx > PACKED_X - R * 0.8 and nx > pos.x


## How far `p` is into the fountain's oval grown by `grow` (below 1: inside).
static func basin_d(p: Vector2, grow := Vector2.ZERO) -> float:
	var r := BASIN + grow
	var o := p - FOUNTAIN
	return (o.x * o.x) / (r.x * r.x) + (o.y * o.y) / (r.y * r.y)


## Near enough the fountain's rim to jump onto it.
static func near_rim(p: Vector2) -> bool:
	return basin_d(p, Vector2(RIM_REACH, RIM_REACH * 0.6)) <= 1.0


## Where a jump from `p` lands on the rim: its nearest point.
static func rim_spot(p: Vector2) -> Vector2:
	var rb := BASIN - Vector2(5.0, 4.0)
	var o := p - FOUNTAIN
	var ang := atan2(o.y / rb.y, o.x / rb.x)
	return FOUNTAIN + Vector2(cos(ang) * rb.x, sin(ang) * rb.y)


## Walking into the fountain slides round it (in the parade street).
func _round_basin(p: Vector2) -> Vector2:
	if segment != "parade" or jump_rim:
		return p
	var g := Vector2(R * 0.6, R * 0.5)
	var d := basin_d(p, g)
	if d >= 1.0:
		return p
	return FOUNTAIN + (p - FOUNTAIN) / sqrt(maxf(d, 0.0001))


func _steps(dt: float, speed: float) -> void:
	if speed <= 1.0:
		_step_t = 0.0
		return
	_step_t -= dt
	if _step_t <= 0.0:
		_step_t = 36.0 / speed
		_sfx("step", 1.0, -7.0, 0.08)


func _tick_lamps() -> void:
	for i in LAMPS.size():
		if _lamp_lit[i]:
			continue
		if clock >= 0.3 + i * float(WALK["lamps_on"]):
			_lamp_lit[i] = true
			if absf(float(LAMPS[i].x) - cam.x) < _view_s.x / _u * 0.6:
				_sfx("crystal", 1.0 + 0.05 * i, -14.0)


# --- the beats and the lines ----------------------------------------------------------

## What sets off the lines as you go (the walks' first lines are told as
## they begin, the cart's as it breaks loose, the view's as you land).
func _beats() -> void:
	match segment:
		"market":
			if pos.x >= OVERLOOK_AT:
				_tell("overlook")
		"parade":
			if dodged and pos.x >= FOUNTAIN.x - BASIN.x - 110.0 and not jumped:
				_tell("fountain")
		"gates":
			if gate_t < 0.0 and pos.x >= GATES_OPEN:
				gate_t = 0.0
				_sfx("door_open", 0.8, -2.0)


## Sets off line `id` (once a walk).
func _tell(id: String) -> void:
	if said.has(id):
		return
	said[id] = 1
	queue.append(id)


## Lines that answer what's happening now: they take the place of the line
## showing at once.
const URGENT := ["cart", "rolled", "view"]


## How long line `id` stays before another takes its place.
static func read_time(id: String) -> float:
	var words := String(SAYS.get(id, ["", ""])[1]).split(" ", false).size()
	return clampf(words * float(WALK["read_word"]), float(WALK["read_min"]), float(WALK["read_max"]))


func _lines(dt: float) -> void:
	line_t += dt
	if queue.is_empty():
		return
	if line == "" or line_t >= read_time(line) or URGENT.has(String(queue[0])):
		line = String(queue.pop_front())  # (what you just did, or the cart's shout, doesn't wait its turn)
		line_t = 0.0
		_show_line()


## Line `id`'s words, filled in for this city.
func line_text(id: String) -> String:
	var tw := String(_st.get("tower", ""))
	var text := String(SAYS.get(id, ["", ""])[1])
	var nm := String(Towers.TOWERS.get(tw, {}).get("name", "the tower"))
	if nm.begins_with("The "):
		nm = "the " + nm.substr(4)
	return Pronouns.fill(text.replace("{tower}", nm))


func _show_line() -> void:
	if bubble != null and is_instance_valid(bubble):
		bubble.queue_free()
		bubble = null
	if line == "" or Entity == null or bubble_box == null:
		return
	var small := _view_s.y < 560.0
	bubble = Entity.says(line_text(line), 38.0 if small else 50.0, String(Entity.TEXT["tag"]), false)
	bubble.set_meta("walk_line", line)
	bubble_box.add_child(bubble)
	bubble_box.move_child(bubble, 0)


func go_in() -> void:
	if leaving >= 0.0 or ended:
		return
	leaving = 0.0
	_sfx("ui_confirm")


func skip() -> void:
	if ended:
		return
	ended = true
	skipped.emit()


# --- the runaway cart and the parade --------------------------------------------------

## In the cart's way (its lane down across the street).
static func in_lane(x: float) -> bool:
	return absf(x - LANE_X) < LANE_W + R * 0.5


## The cart is careering down its lane (after its warning, once you're in
## its way or past it).
func cart_running() -> bool:
	return cart_t >= float(WALK["cart_warn"]) and cart_y < CART_END and (cart_y > CART_TOP + 0.5 or in_lane(pos.x) or pos.x > LANE_X)


func _tick_cart(dt: float) -> void:
	for p in _dust:
		p[1] = float(p[1]) + dt
	_dust = _dust.filter(func(p): return float(p[1]) < 1.0)
	if segment != "parade":
		return
	if cart_t < 0.0:
		if pos.x >= LANE_X - LANE_W - 70.0:
			# It breaks loose: the shout, the rumble, its lane flashing.
			cart_t = 0.0
			_tell("cart")
			_sfx("train_car", 1.5, -6.0)  # (its wheels on the cobbles: the train car's rumble, pitched up)
			_sfx("warn_ram", 1.1, -8.0)
		return
	cart_t += dt
	if cart_y >= CART_END:
		return
	cart_held = false
	if not cart_running():
		return
	var close := pos.y - (cart_y + 14.0)
	cart_held = not dodged and in_lane(pos.x) and roll_t <= 0.0 and close > 0.0 and close < float(WALK["cart_hold"])
	if not cart_held:
		cart_y += float(WALK["cart_speed"]) * dt
	_rumble_t -= dt
	if _rumble_t <= 0.0:
		_rumble_t = 0.32
		_sfx("train_car", 1.7, -10.0 + (6.0 if absf(cart_y - pos.y) < 120.0 else 0.0), 0.1)
	if absf(cart_y - pos.y) < 120.0:
		shake = maxf(shake, 0.25)
	if fmod(cart_t, 0.06) < dt:
		_dust.append([Vector2(LANE_X + randf_range(-26.0, 26.0), cart_y - 6.0), 0.0])
	if not dodged and cart_y > pos.y + 10.0:
		dodged = true
		_tell("rolled")
	if not _crashed and cart_y > 220.0:
		_crashed = true
		_sfx("craft_break", 0.6, -8.0)  # (down the steps, out of sight)


func _tick_parade(dt: float) -> void:
	if segment != "parade":
		return
	_drum_t -= dt
	if _drum_t <= 0.0:
		_drum_t = 0.5
		_sfx("stone_thud", 0.62, -16.0 + (4.0 if up else 0.0), 0.02)


# --- the people ----------------------------------------------------------------------

func _sync_dolls(dt: float) -> void:
	if climber == null or not is_instance_valid(climber):
		return
	var half := _view_s.x / maxf(_u, 0.01) * 0.5 + 60.0
	var jt := float(Combat.CLIMBER["jump_time"])
	var lift := RIM_H if up else 0.0
	if jump_rim and jump_t > 0.0:
		lift = RIM_H * clampf(1.0 - jump_t / jt, 0.0, 1.0)  # (rising onto the rim)
	climber.position = pos + Vector2(0.0, -lift)
	climber.aim = aim
	climber.velocity = vel if roll_t <= 0.0 and jump_t <= 0.0 else Vector2.ZERO
	climber.jump_t = jump_t
	climber.jump_total = jt
	climber.roll_t = roll_t
	climber._roll_len = float(Combat.CLIMBER["roll_time"])
	climber.roll_dir = roll_dir
	climber.squash = move_toward(float(climber.squash), 0.0, dt * 3.0)
	climber.z_index = 2 if up or jump_rim else 0
	climber.queue_redraw()
	for f in _folk:
		var d = f["doll"]
		if not is_instance_valid(d):
			continue
		var kind := String(f["kind"])
		var v := Vector2.ZERO
		match kind:
			"walker":
				if f["wait"] > 0.0:
					f["wait"] = float(f["wait"]) - dt
				else:
					f["x"] = float(f["x"]) + float(f["dir"]) * float(f["speed"]) * dt
					v = Vector2(float(f["dir"]) * float(f["speed"]), 0.0)
					if float(f["x"]) > float(f["b"]) or float(f["x"]) < float(f["a"]):
						f["x"] = clampf(float(f["x"]), float(f["a"]), float(f["b"]))
						f["dir"] = -float(f["dir"])
						f["wait"] = randf_range(0.8, 2.4)
				d.aim = Vector2(float(f["dir"]), 0.0)
			"marcher":
				f["x"] = float(f["x"]) - float(f["speed"]) * dt
				if float(f["x"]) < PARADE.x - 40.0:
					f["x"] = float(f["x"]) + 6.0 * 74.0 + 300.0
				v = Vector2(-float(f["speed"]), 0.0)
				d.aim = Vector2.LEFT
				# Hard to see past the crowd from the street (in the dusk behind
				# their heads); clear and bright from the fountain's rim.
				d.modulate = Color(0.42, 0.42, 0.5).lerp(Color.WHITE, view_k)
			"crowd":
				d.aim = f["face"]
				# Near the lane as the cart breaks loose: they turn to it.
				if cart_t >= 0.0 and not dodged and absf(float(f["x"]) - LANE_X) < 110.0:
					d.aim = Vector2(signf(LANE_X - float(f["x"])), 0.4).normalized()
				# Cheering the parade: little hops now and then.
				f["wait"] = float(f["wait"]) - dt
				if f["wait"] <= 0.0 and float(d.jump_t) <= 0.0:
					f["wait"] = randf_range(0.6, 2.2)
					d.jump_t = 0.3
					d.jump_total = 0.3
				if float(d.jump_t) > 0.0:
					d.jump_t = maxf(float(d.jump_t) - dt, 0.0)
			"seller", "guard":
				d.aim = f["face"]
			"looker":
				d.aim = (f["face"] as Vector2).normalized()
		d.position = Vector2(float(f["x"]), float(f["y"]))
		d.velocity = v
		var near := absf(float(f["x"]) - cam.x) < half
		d.visible = near
		if near and (v != Vector2.ZERO or (kind == "crowd" and float(d.jump_t) > 0.0) or Engine.get_process_frames() % 8 == 0):  # (still ones now and then: light for a phone)
			d.queue_redraw()


func _let_go() -> void:
	stick_touch = -1
	stick_vec = Vector2.ZERO
	_press = {}


# --- touch ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if mode != "walk" or not is_visible_in_tree():
		return
	# The controller: A jumps, B rolls. Read from its own events (the game's
	# controller, pad.gd's standard layout), because under the menu the game
	# is paused and pad.gd doesn't press the game's actions then. (The left
	# stick comes through the move actions, the d-pad through dpad(); Start
	# presses "pause" even under the menu: skip.)
	if event is InputEventJoypadButton and event.device == Controls.PAD_DEVICE and event.pressed:
		if clock < 0.3:
			return  # (the A that chose the city or went on from a picture)
		match event.button_index:
			JOY_BUTTON_A:
				press("jump")
				pad_presses += 1
			JOY_BUTTON_B:
				press("roll")
				pad_presses += 1
		return
	if event is InputEventScreenTouch:
		if main != null and is_instance_valid(main) and main.get("touch") != null and not main.touch_active:
			main.touch._set_active(true)  # (the phone's bigger view, and its prompts)
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index, event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == stick_touch:
			stick_pos = event.position
			_update_stick()
		get_viewport().set_input_as_handled()


## The Jump and Roll buttons where the game's own sit (layout.gd), once the
## walk has asked for them: [id, centre, radius].
func touch_buttons() -> Array:
	var out: Array = []
	var s := _view_s
	if segment != "parade":
		return out
	if dodged or jumped:
		var r := Layout.box("touch.jump", s)
		out.append(["jump", r.get_center(), r.size.x * 0.5])
	if cart_t >= 0.0:
		var r2 := Layout.box("touch.roll", s)
		out.append(["roll", r2.get_center(), r2.size.x * 0.5])
	return out


func _touch_down(index: int, at: Vector2) -> void:
	for b in [skip_b, back_b, go_b]:
		if b.is_visible_in_tree() and b.get_global_rect().grow(6.0).has_point(at):
			_press[index] = b
			return
	for tb in touch_buttons():
		if at.distance_to(tb[1]) <= float(tb[2]) + 12.0:
			_press[index] = String(tb[0])
			press(String(tb[0]))
			return
	if stick_touch == -1 and at.x < _view_s.x * 0.5:
		stick_touch = index
		stick_origin = at
		stick_pos = at
		_update_stick()


func _touch_up(index: int, at: Vector2) -> void:
	if index == stick_touch:
		stick_touch = -1
		stick_vec = Vector2.ZERO
		return
	var b = _press.get(index)
	_press.erase(index)
	if b is Button and is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().grow(10.0).has_point(at):
		b.pressed.emit()


func _update_stick() -> void:
	var r := 55.0
	var off := stick_pos - stick_origin
	if off.length() > r * 1.4:
		stick_origin = stick_pos - off.normalized() * r * 1.4
		off = stick_pos - stick_origin
	var v := (off / r).limit_length(1.0)
	stick_vec = Vector2.ZERO if v.length() < 0.15 else v.normalized() * clampf((v.length() - 0.15) / 0.3, 0.25, 1.0)


# --- the words over it ---------------------------------------------------------------

func _input_mode() -> String:
	if main == null or not is_instance_valid(main):
		return "keys"
	return "touch" if main.touch_active else ("pad" if main.pad_active else "keys")


## The prompt showing now: what to do next ("" for none).
func prompt() -> String:
	if mode != "walk" or leaving >= 0.0 or ended:
		return ""
	var how := _input_mode()
	match segment:
		"gates":
			if gate_t >= 0.0:
				return String(TEXT["gates_touch" if how == "touch" else "gates"])
		"parade":
			if cart_t >= 0.0 and not dodged and in_lane(pos.x) and roll_t <= 0.0 and cart_running():
				return String(TEXT["roll"])
			if up and watch_t >= float(WALK["watch"]):
				return String(TEXT["walk_on_touch" if how == "touch" else "walk_on"])
			if dodged and not jumped and pos.x >= FOUNTAIN.x - BASIN.x - 110.0:
				return String(TEXT["jump"])
		"market":
			if moved < 90.0:
				return String(TEXT["walk_touch" if how == "touch" else "walk_keys"])
	return ""


func _layout_hud() -> void:
	if hud == null:
		return
	var walking := mode == "walk"
	hud.visible = walking
	if not walking:
		return
	var s := _view_s
	var small := s.y < 560.0
	var m := 8.0 if small else 16.0
	var how := _input_mode()
	# Go in (at the gates), Back and Skip with its key, top right.
	var sk := String(TEXT["skip"]) if how == "touch" else String(TEXT["skip_key"]) % ("Esc" if how == "keys" else Controls.pad_text("{start}", main != null and is_instance_valid(main) and bool(main.pad_ps)))
	if sk != _skip_key:
		_skip_key = sk
		skip_b.text = sk
	go_b.visible = segment == "gates" and gate_t >= 0.0 and leaving < 0.0
	btn_row.size = btn_row.get_combined_minimum_size()
	btn_row.position = Vector2(s.x - btn_row.size.x - m, m)
	# The Entity's words along the bottom (left of a phone's Jump and Roll
	# buttons), so the sky, the tower and the gates stay in view.
	var right := s.x - m
	if how == "touch":
		for id in ["touch.roll", "touch.jump"]:
			right = minf(right, Layout.box(id, s).position.x - m)
	var w := minf(780.0, right - m)
	var x0 := m if how == "touch" else (s.x - w) * 0.5
	if bubble != null and is_instance_valid(bubble):
		bubble.custom_minimum_size.x = w
	bubble_box.size = Vector2(w, 0.0)
	bubble_box.size = Vector2(w, bubble_box.get_combined_minimum_size().y)
	bubble_box.position = Vector2(x0, s.y - m - bubble_box.size.y)
	# The prompt: just over the words.
	var p := prompt()
	var key := p + how
	if key != _prompt_key:
		_prompt_key = key
		var ps: bool = main != null and is_instance_valid(main) and bool(main.pad_ps)
		prompt_l.text = Entity.fill_keys(p, how, ps) if p != "" and Entity != null else ""
	prompt_l.size = Vector2(w, 0.0)
	prompt_l.size = Vector2(w, prompt_l.get_combined_minimum_size().y)
	var top := bubble_box.position.y if bubble != null and is_instance_valid(bubble) else s.y - m
	prompt_l.position = Vector2(x0, top - prompt_l.size.y - (4.0 if small else 8.0))


func _paint_hud(ci: CanvasItem) -> void:
	var s := _view_s
	# A soft dark edge round the scene, deeper under the words.
	var b := Draw.Batch.new()
	Art.vgrad(b, Rect2(0, 0, s.x, s.y * 0.16), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.0))
	Art.vgrad(b, Rect2(0, s.y * 0.66, s.x, s.y * 0.34), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45))
	Art.hgrad(b, Rect2(0, 0, s.x * 0.08, s.y), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0.0))
	Art.hgrad(b, Rect2(s.x * 0.92, 0, s.x * 0.08, s.y), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.25))
	b.flush(ci)
	# The crowd's shout as the cart breaks loose, over the gap it comes through.
	if mode == "walk" and segment == "parade" and cart_t >= 0.0 and not dodged:
		var at := Vector2(_sx(LANE_X + LANE_W + 56.0), _sy(-30.0))
		var fs := int(clampf(13.0 * _u, 18.0, 34.0))
		var pop := 1.0 + 0.12 * maxf(0.0, 1.0 - cart_t * 4.0) + 0.05 * sin(clock * 12.0)
		var word := String(TEXT["shout"])
		var font := UI.font("display")
		var tw := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * pop)).x
		ci.draw_string_outline(font, at - Vector2(tw * 0.5, 0.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * pop), 6, Color(0, 0, 0, 0.85))
		ci.draw_string(font, at - Vector2(tw * 0.5, 0.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * pop), Palette.DANGER.lightened(0.35))
	if _input_mode() == "touch":
		_paint_touch(ci)
	# The walk's end: the fade.
	if leaving > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, clampf(leaving / maxf(float(WALK["fade"]), 0.05), 0.0, 1.0)))


func _paint_touch(ci: CanvasItem) -> void:
	var sb := Draw.Batch.new()
	if stick_touch != -1:
		UI.fan_into(sb, stick_origin, 55.0, Color(0, 0, 0, 0.12), Color(0, 0, 0, 0.36), 32)
		UI.ring_into(sb, stick_origin, 55.0, 1.5, Color(UI.GILT, 0.45))
		UI.button_into(sb, stick_origin + (stick_pos - stick_origin).limit_length(55.0), 28.0, UI.GILT, true)
	var down := _press.values()
	var tbs := touch_buttons()
	var want := "roll" if prompt() == String(TEXT["roll"]) else ("jump" if prompt() == String(TEXT["jump"]) else "")
	for tb in tbs:
		var id := String(tb[0])
		UI.button_into(sb, tb[1], float(tb[2]), UI.TEXT, id in down, id == want)
	sb.flush(ci)
	var font := UI.font("display")
	for tb in tbs:
		var r := float(tb[2])
		var label := String(TEXT[String(tb[0]) + "_btn"])
		ci.draw_string(font, (tb[1] as Vector2) + Vector2(-r, 6.0), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 16 if r > 30.0 else 13, Color(UI.TEXT, 0.9))
	if stick_touch == -1 and moved < 90.0:
		ci.draw_string(UI.font("body"), Vector2(30.0, _view_s.y * 0.5), String(TEXT["stick"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.45))


# --- drawing: helpers ----------------------------------------------------------------

func _dusk(c: Color, k := 0.52) -> Color:
	return c.darkened(k).lerp(Color(0.1, 0.11, 0.24), 0.18).lerp(Color(_st.get("sky", Color(0.4, 0.4, 0.6))).darkened(0.55), 0.1)


func _sx(wx: float, par := 1.0) -> float:
	return _view_s.x * 0.5 + (wx - cam.x) * _u * par


func _sy(wy: float) -> float:
	return (wy - TOP - cam.y) * _u


func _seen() -> Vector2:
	var half := _view_s.x / maxf(_u, 0.01) * 0.5 + 80.0
	return Vector2(cam.x - half, cam.x + half)


static func _rnd(i: int) -> float:
	return Art.rnd(i)


# --- drawing: the sky and the far land (screen space) --------------------------------

func _paint_sky(ci: CanvasItem) -> void:
	var s := _view_s
	var u := _u
	var hy := _sy(HORIZON)
	var skyc: Color = _st.get("sky", Color(0.5, 0.5, 0.7))
	var b := Draw.Batch.new()
	# Dusk: night overhead, the city's own glow along the horizon.
	Art.vgrad(b, Rect2(0, 0, s.x, hy * 0.55), Color(0.04, 0.035, 0.08), Color(0.09, 0.07, 0.16))
	Art.vgrad(b, Rect2(0, hy * 0.55 - 1.0, s.x, hy * 0.45 + 1.0), Color(0.09, 0.07, 0.16), skyc.darkened(0.35).lerp(Color(0.5, 0.3, 0.32), 0.25))
	# The first stars.
	for i in 40:
		var sx := fmod(_rnd(i) * s.x * 1.3 - cam.x * u * 0.02, s.x * 1.3)
		var sy := _rnd(i + 99) * hy * 0.6
		var tw := 0.5 + 0.5 * sin(clock * (1.0 + _rnd(i + 7) * 2.0) + i)
		b.circle(Vector2(sx, sy), (0.8 + _rnd(i + 3) * 0.9) * u, Color(Art.STAR, 0.25 + 0.45 * tw * _rnd(i + 5)), 6)
	# A thin moon.
	var mc := Vector2(s.x * 0.84 - cam.x * u * 0.01, hy * 0.22)
	Art.light(b, mc, Vector2(40, 40) * u, Color(Art.MOON, 0.12))
	b.circle(mc, 9.0 * u, Color(Art.MOON, 0.85), 24)
	b.circle(mc + Vector2(3.5, -2.0) * u, 8.4 * u, Color(0.06, 0.05, 0.11), 24)
	# The far hills, slow.
	var hills := PackedVector2Array([Vector2(0, hy + 2.0)])
	for k in 25:
		var x := k * s.x / 24.0
		var wx := x / maxf(u, 0.01) + cam.x * 0.08
		hills.append(Vector2(x, hy - (10.0 + 9.0 * sin(wx * 0.013) + 6.0 * sin(wx * 0.031 + 1.0)) * u))
	hills.append(Vector2(s.x, hy + 2.0))
	b.polygon(hills, Art.FAR)
	# The other five towers, far off along the horizon, each with its torch.
	var home := String(_st.get("tower", "gryphon"))
	var others: Array = Towers.ORDER.filter(func(id): return id != home)
	for k in others.size():
		var tx := _sx(TOWER_X + (-1500.0 + k * 750.0 + (300.0 if k >= 2 else 0.0)), 0.16)
		var th := (36.0 + 8.0 * _rnd(k + 40)) * u
		var tb := Vector2(tx, hy - 6.0 * u)
		b.polygon(PackedVector2Array([tb + Vector2(-4, 0) * u, tb + Vector2(-2.5, 0) * u + Vector2(0, -th), tb + Vector2(0, -th - 5.0 * u), tb + Vector2(2.5, 0) * u + Vector2(0, -th), tb + Vector2(4, 0) * u]), Art.FAR.darkened(0.25))
		var torch: Color = Towers.TOWERS[others[k]].get("torch", Essence.color(String(Towers.TOWERS[others[k]]["essence"])))
		Art.light(b, tb + Vector2(0, -th - 6.0 * u), Vector2(10, 10) * u, Color(torch, 0.45))
		b.circle(tb + Vector2(0, -th - 6.0 * u), 1.4 * u, torch.lightened(0.3), 8)
		Art.light(b, tb, Vector2(18, 6) * u, Color(Essence.color(String(Towers.TOWERS[others[k]]["essence"])), 0.25))
	# The land below the horizon (seen only where the houses part).
	Art.vgrad(b, Rect2(0, hy, s.x, maxf(s.y - hy, 0.0)), Art.NEAR.lerp(skyc.darkened(0.8), 0.2), Art.NEAR.darkened(0.3))
	# The lower city under the overlook: roofs and lit windows going down the hill.
	var lc: Color = _st.get("lamp", Art.LAMP)
	for i in 70:
		var wx := OVERLOOK.x - 300.0 + _rnd(i + 200) * (OVERLOOK.y - OVERLOOK.x + 600.0)
		var x := _sx(wx, 0.55)
		if x < -10.0 or x > s.x + 10.0:
			continue
		var y := hy + (4.0 + _rnd(i + 300) * 52.0) * u
		var on := 0.55 + 0.45 * sin(clock * (0.5 + _rnd(i) * 1.5) + i * 1.7)
		b.rect(Rect2(x, y, 3.0 * u, 2.2 * u), Color(lc, 0.35 + 0.45 * on))
		if i % 4 == 0:
			b.rect(Rect2(x - 8.0 * u, y - 4.0 * u, 16.0 * u, 3.0 * u), Color(_dusk(_st["roof"], 0.6), 0.9))
	b.flush(ci)
	# The city's tower: tall in the dusk over its glowing well.
	var tower_x := _sx(TOWER_X, 0.3)
	if tower_x > -150.0 * u and tower_x < s.x + 150.0 * u:
		var tb2 := Draw.Batch.new()
		var ess: Color = _st.get("essence", Color.WHITE)
		Art.light(tb2, Vector2(tower_x, hy - 2.0 * u), Vector2(90, 26) * u, Color(ess, 0.35 + 0.1 * sin(clock * 1.3)))
		StationView._near_tower(tb2, Vector2(tower_x, hy - 2.0 * u), 108.0 * u, home, clock)
		tb2.flush(ci)


# --- drawing: the street (world space) ------------------------------------------------

func _paint_back(ci: CanvasItem) -> void:
	var seen := _seen()
	var b := Draw.Batch.new()
	var kind := String(_st.get("kind", "heights"))
	# Under everything: the parade's avenue and the overlook's balustrade.
	_ground(b, seen)
	for bd in _buildings:
		if float(bd["x"]) + float(bd["w"]) < seen.x or float(bd["x"]) > seen.y:
			continue
		_building(b, bd, kind)
	if seen.y > COURT.x - 100.0 and seen.x < COURT.y + 100.0:
		_gatehouse(b)
	if seen.y > OVERLOOK.x and seen.x < OVERLOOK.y:
		_balustrade(b)
	_stalls_top(b, seen)
	if seen.y > PARADE.x and seen.x < PARADE.y:
		_avenue(b)
	_below(b, seen, kind)
	if mode == "walk" and segment == "parade":
		_lane(b)
	_lamps(b, seen)
	b.flush(ci)


## The street's paving, its curb and the lamps' pools of light.
func _ground(b, seen: Vector2) -> void:
	var g: Color = _dusk(_st["ground"], 0.38)
	var x0 := maxf(seen.x, -400.0)
	var x1 := minf(seen.y, 6000.0)
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var x := x0
	while x <= x1 + 20.0:
		var bd := band(x)
		top.append(Vector2(x, -6.0))
		bot.append(Vector2(x, bd.y + 6.0))
		x += 20.0
	var poly := top.duplicate()
	for i in range(bot.size() - 1, -1, -1):
		poly.append(bot[i])
	b.polygon(poly, g)
	# Cobbles: rows of stones, staggered.
	var line := g.darkened(0.3)
	var row := 0
	var yy := -40.0
	while yy < 170.0:
		var off := 11.0 if row % 2 == 1 else 0.0
		var cx := floorf(x0 / 22.0) * 22.0 + off
		while cx < x1:
			var bd2 := band(cx)
			if yy > minf(bd2.x, 0.0) - 4.0 and yy < bd2.y + 2.0:
				b.rect(Rect2(cx, yy, 1.2, 12.0), Color(line, 0.5))
				b.rect(Rect2(cx, yy + 12.0, 22.0, 1.2), Color(line, 0.42))
			cx += 22.0
		yy += 14.0
		row += 1
	# The curb along the top.
	for i in top.size() - 1:
		b.line(top[i], top[i + 1], Color(_dusk(_st["stone"], 0.2), 0.9), 3.0)
	# Pools of lamplight on the paving.
	var lc: Color = _st.get("lamp", Art.LAMP)
	for i in LAMPS.size():
		var lp: Vector2 = LAMPS[i]
		if lp.x < seen.x - 100.0 or lp.x > seen.y + 100.0:
			continue
		var on := 1.0 if i < _lamp_lit.size() and _lamp_lit[i] else 0.15
		b.soft(Vector2(lp.x, clampf(lp.y, band(lp.x).x + 20.0, band(lp.x).y - 20.0)), Vector2(130, 60), Color(lc, 0.3 * on))
	# A little light about you, so you're easy to find in the crowd.
	if mode != "":
		b.soft(pos + Vector2(0, 8), Vector2(46, 22), Color(lc.lerp(Color.WHITE, 0.4), 0.16))


## A house front: its wall lit from the top-left, windows (most lit, in the
## city's lamplight), a door, the roof and the city's own touches.
func _building(b, bd: Dictionary, kind: String) -> void:
	var x := float(bd["x"])
	var w := float(bd["w"])
	var base := float(bd["base"])
	var h := float(bd["h"])
	var sd := int(bd["seed"])
	var wall: Color = _dusk(_st["wall"]).lightened(float(bd["tint"])) if float(bd["tint"]) > 0.0 else _dusk(_st["wall"]).darkened(-float(bd["tint"]))
	var roof: Color = _dusk(_st["roof"], 0.35)
	var lc: Color = _st.get("lamp", Art.LAMP)
	var r := Rect2(x, base - h, w, h)
	b.box(r, wall, Shade.SLAB)
	b.rect(Rect2(x, base - h, 1.5, h), Color(Art.OUTLINE, 0.5))
	b.rect(Rect2(x, base - 6.0, w, 6.0), wall.darkened(0.25))  # (the plinth)
	match kind:
		"thorn":
			# Timber framing.
			var tim := wall.darkened(0.55)
			b.rect(Rect2(x + 2.0, base - h * 0.5, w - 4.0, 3.0), tim)
			b.line(Vector2(x + 4.0, base - h + 4.0), Vector2(x + w * 0.4, base - h * 0.5), tim, 2.4)
			b.line(Vector2(x + w - 4.0, base - h + 4.0), Vector2(x + w * 0.6, base - h * 0.5), tim, 2.4)
		"desert":
			b.rect(Rect2(x, base - h - 4.0, w, 4.0), wall.lightened(0.1))
	# The roof.
	if kind == "desert":
		b.box(Rect2(x - 2.0, base - h - 10.0, w + 4.0, 8.0), wall.lightened(0.05))
		if sd % 3 == 0:
			b.disc(Vector2(x + w * 0.5, base - h - 14.0), 14.0, _dusk(_st["roof"], 0.3), Shade.BALL)
	else:
		var rh := 22.0 + float(sd % 7)
		var pts := PackedVector2Array([Vector2(x - 5.0, base - h + 2.0), Vector2(x + w + 5.0, base - h + 2.0), Vector2(x + w - 10.0, base - h - rh), Vector2(x + 10.0, base - h - rh)])
		b.fill(pts, roof, Shade.SLAB)
		for k in int(w / 9.0):
			b.line(Vector2(x + 2.0 + k * 9.0, base - h + 1.0), Vector2(x + 12.0 + k * 8.0 * (w - 20.0) / maxf(w, 1.0), base - h - rh + 1.0), Color(roof.darkened(0.35), 0.55), 1.0)
		if sd % 4 == 0 or kind == "forge":
			var cx := x + w * (0.25 + 0.5 * float(sd % 5) / 5.0)
			b.box(Rect2(cx - 6.0, base - h - rh - 14.0, 12.0, 20.0), wall.darkened(0.3))
			if kind == "forge":
				for k in 3:
					var age := fmod(clock * 0.6 + k * 0.33 + float(sd % 10) * 0.1, 1.0)
					b.soft(Vector2(cx + sin(age * 5.0 + k) * 4.0, base - h - rh - 16.0 - age * 30.0), Vector2(7, 7) * (0.6 + age), Color(0.3, 0.27, 0.3, 0.35 * (1.0 - age)))
					b.circle(Vector2(cx + sin(age * 9.0 + k * 2.0) * 6.0, base - h - rh - 14.0 - age * 40.0), 1.1, Color(1.0, 0.55, 0.2, 1.0 - age), 6)
	# Windows: rows of them, most lit.
	var cols := maxi(1, int((w - 14.0) / 30.0))
	var rows := maxi(1, int((h - 44.0) / 34.0))
	var gap := (w - cols * 14.0) / float(cols + 1)
	for ry in rows:
		for cxi in cols:
			var wr := Rect2(x + gap + cxi * (14.0 + gap), base - h + 16.0 + ry * 34.0, 14.0, 18.0)
			var lit := Art.rnd(sd + ry * 7 + cxi * 13) > 0.3
			b.rect(wr.grow(1.5), wall.darkened(0.45))
			if lit:
				var fl := 0.85 + 0.15 * sin(clock * 2.0 + float(sd + cxi))
				b.rect(wr, Color(lc, 0.85 * fl))
				b.rect(Rect2(wr.position.x + 6.5, wr.position.y, 1.2, wr.size.y), wall.darkened(0.45))
				b.soft(wr.get_center(), Vector2(16, 16), Color(lc, 0.12))
			else:
				b.rect(wr, Color(0.06, 0.05, 0.09))
			if kind == "desert":
				b.circle(Vector2(wr.get_center().x, wr.position.y), 7.0, wall.darkened(0.45), 12)
				b.circle(Vector2(wr.get_center().x, wr.position.y + 1.0), 6.0, Color(lc, 0.8) if lit else Color(0.06, 0.05, 0.09), 12)
	# A door at the foot, or an awning over a shop.
	if bool(bd["door"]) and base > -10.0:
		var dx := x + w * 0.5 - 10.0
		b.box(Rect2(dx, base - 30.0, 20.0, 28.0), Art.WALNUT.darkened(0.3), Shade.WOOD)
		b.circle(Vector2(dx + 10.0, base - 30.0), 10.0, Art.WALNUT.darkened(0.3), 16)
		b.circle(Vector2(dx + 15.0, base - 15.0), 1.4, Art.GILT, 6)
	if kind == "thorn" and sd % 2 == 0:
		for k in 6:
			b.disc(Vector2(x + 4.0 + _rnd(sd + k) * (w - 8.0), base - h * (0.2 + 0.6 * _rnd(sd + k + 20))), 5.0 + 3.0 * _rnd(sd + k + 9), Color(0.16, 0.3, 0.14).darkened(0.2), Shade.BALL)
	if kind == "heights" and sd % 2 == 1:
		# Pennants on a line from the roof, snapping in the wind.
		var pa := Vector2(x + 6.0, base - h - 8.0)
		var pb := Vector2(x + w - 6.0, base - h + 6.0)
		b.line(pa, pb, Color(0.1, 0.09, 0.12), 1.0)
		for k in 6:
			var at := pa.lerp(pb, (k + 0.5) / 6.0)
			var flap := sin(clock * 6.0 + k + sd) * 2.0
			b.polygon(PackedVector2Array([at, at + Vector2(6, 0), at + Vector2(3 + flap, 9)]), Color(_st["banner"]).lightened(0.1 * (k % 2)))


## The overlook's stone balustrade: the street's edge over the drop.
func _balustrade(b) -> void:
	var stone: Color = _dusk(_st["stone"], 0.25)
	b.box(Rect2(OVERLOOK.x, -6.0, OVERLOOK.y - OVERLOOK.x, 6.0), stone.darkened(0.1))
	var x := OVERLOOK.x + 6.0
	while x < OVERLOOK.y - 4.0:
		b.box(Rect2(x, -18.0, 5.0, 13.0), stone, Shade.SLAB)
		x += 12.0
	b.box(Rect2(OVERLOOK.x - 4.0, -24.0, OVERLOOK.y - OVERLOOK.x + 8.0, 6.0), stone.lightened(0.08), Shade.SLAB)
	for px in [OVERLOOK.x, OVERLOOK.y - 12.0]:
		b.box(Rect2(px, -34.0, 12.0, 34.0), stone, Shade.SLAB)


## The stalls along the market's top side: striped awnings and their goods.
func _stalls_top(b, seen: Vector2) -> void:
	var banner: Color = _st["banner"]
	var lc: Color = _st.get("lamp", Art.LAMP)
	for sx in STALLS:
		if sx + 80.0 < seen.x or sx - 80.0 > seen.y:
			continue
		b.contact(Vector2(sx, 12.0), 34.0, 0.3)
		b.box(Rect2(sx - 34.0, -4.0, 68.0, 12.0), Art.WALNUT.darkened(0.2), Shade.WOOD)
		# Goods: crystals, fruit, cloth.
		for k in 7:
			var gc: Color = [Color(_st["crystal"]), Color(0.8, 0.3, 0.22), Color(0.9, 0.7, 0.25), banner.lightened(0.2)][(k + int(sx)) % 4]
			if (k + int(sx)) % 4 == 0:
				b.polygon(PackedVector2Array([Vector2(sx - 28.0 + k * 9.0, -6.0), Vector2(sx - 25.0 + k * 9.0, -1.0), Vector2(sx - 28.0 + k * 9.0, 4.0), Vector2(sx - 31.0 + k * 9.0, -1.0)]), gc)
				b.soft(Vector2(sx - 28.0 + k * 9.0, -1.0), Vector2(8, 8), Color(gc, 0.3))
			else:
				b.disc(Vector2(sx - 28.0 + k * 9.0, -1.0), 3.2, _dusk(gc, 0.2), Shade.BALL)
		# The awning above, striped.
		for k in 8:
			var col := banner if k % 2 == 0 else Color(0.86, 0.8, 0.68)
			b.fill(PackedVector2Array([Vector2(sx - 40.0 + k * 10.0, -40.0), Vector2(sx - 30.0 + k * 10.0, -40.0), Vector2(sx - 30.0 + k * 10.0, -24.0), Vector2(sx - 40.0 + k * 10.0, -24.0)]), _dusk(col, 0.3), Shade.CLOTH)
		for k in 8:
			b.circle(Vector2(sx - 35.0 + k * 10.0, -24.0), 5.0, _dusk(banner if k % 2 == 0 else Color(0.86, 0.8, 0.68), 0.35), 10)
		Art.light(b, Vector2(sx, -6.0), Vector2(40, 20), Color(lc, 0.12))


## The parade's avenue behind the crowd: bunting strung over it, a lit arch.
func _avenue(b) -> void:
	var banner: Color = _st["banner"]
	var stone: Color = _dusk(_st["stone"], 0.25)
	b.rect(Rect2(PARADE.x, -66.0, PARADE.y - PARADE.x, 100.0), stone.darkened(0.28))
	var x := PARADE.x
	while x < PARADE.y:
		b.rect(Rect2(x, -66.0, 1.2, 70.0), Color(stone.darkened(0.55), 0.6))
		x += 30.0
	for k in 4:
		b.rect(Rect2(PARADE.x, -60.0 + k * 22.0, PARADE.y - PARADE.x, 1.2), Color(stone.darkened(0.55), 0.5))
	b.box(Rect2(PARADE.x, -66.0, PARADE.y - PARADE.x, 6.0), stone.darkened(0.15))
	# Banners hanging from the houses behind.
	for k in 7:
		var bx := PARADE.x + 40.0 + k * 100.0
		var sway := sin(clock * 1.6 + k) * 1.5
		var pts := PackedVector2Array([Vector2(bx - 9.0, -150.0), Vector2(bx + 9.0, -150.0), Vector2(bx + 9.0 + sway, -104.0), Vector2(bx + sway, -96.0), Vector2(bx - 9.0 + sway, -104.0)])
		b.fill(pts, _dusk(banner, 0.15), Shade.CLOTH)
		b.circle(Vector2(bx + sway * 0.6, -122.0), 4.0, Art.GILT.darkened(0.2), 12)


func _lamps(b, seen: Vector2) -> void:
	var lc: Color = _st.get("lamp", Art.LAMP)
	var cr: Color = _st.get("crystal", Color.WHITE)
	for i in LAMPS.size():
		var lp: Vector2 = LAMPS[i]
		if lp.y > 100.0 or lp.x < seen.x - 60.0 or lp.x > seen.y + 60.0:
			continue  # (those along the bottom stand in front: _paint_front)
		_lamp(b, lp, i, lc, cr)


func _lamp(b, lp: Vector2, i: int, lc: Color, cr: Color) -> void:
	var on := 1.0 if i < _lamp_lit.size() and _lamp_lit[i] else 0.0
	var since := clock - (0.3 + i * float(WALK["lamps_on"]))
	var flare := clampf(1.0 - since / 0.6, 0.0, 1.0) if on > 0.0 and mode == "walk" else 0.0
	var metal := Color(0.13, 0.12, 0.15)
	b.contact(lp + Vector2(0, 2), 9.0, 0.4)
	b.box(Rect2(lp.x - 5.0, lp.y - 7.0, 10.0, 7.0), metal.lightened(0.12), Shade.METAL)
	b.bar(lp, lp + Vector2(0, -60), metal.lightened(0.18), 4.0, Shade.TUBE)
	b.bar(lp + Vector2(0, -50), lp + Vector2(6, -56), metal.lightened(0.1), 2.0, Shade.TUBE)
	var head := lp + Vector2(0, -70)
	var fl := 0.9 + 0.1 * sin(clock * 7.0 + i * 1.3)
	if on > 0.0:
		Art.light(b, head, Vector2(70, 70) * (1.0 + flare * 0.9), Color(lc, (0.32 + 0.45 * flare) * fl))
	b.box(Rect2(head.x - 9.0, head.y - 11.0, 18.0, 19.0), metal.lightened(0.1), Shade.METAL)
	b.rect(Rect2(head.x - 6.5, head.y - 8.5, 13.0, 14.0), Color(lc, 0.2 + 0.6 * on))
	b.polygon(PackedVector2Array([head + Vector2(0, -7), head + Vector2(4, -1), head + Vector2(0, 5), head + Vector2(-4, -1)]), cr.lightened(0.3 * on) if on > 0.0 else cr.darkened(0.55))
	b.polygon(PackedVector2Array([head + Vector2(0, -7), head + Vector2(4, -1), head + Vector2(0, -1)]), Color(1, 1, 1, 0.35 * on))
	b.fill(PackedVector2Array([head + Vector2(-12, -11), head + Vector2(12, -11), head + Vector2(0, -20)]), metal.lightened(0.2), Shade.METAL)
	if on > 0.0:
		Art.light(b, head, Vector2(16, 16), Color(cr.lightened(0.45), 0.7 * fl))


func _gatehouse(b) -> void:
	var stone: Color = _dusk(_st["stone"], 0.36)
	var roof: Color = _dusk(_st["roof"], 0.35)
	var banner: Color = _st["banner"]
	var lc: Color = _st.get("lamp", Art.LAMP)
	var base := 14.0
	var h := 170.0
	var mid := (GATE.x + GATE.y) * 0.5
	# The wall between two round turrets, crenellated.
	b.box(Rect2(COURT.x + 30.0, base - h, COURT.y - COURT.x - 60.0, h), stone, Shade.SLAB)
	var k := 0
	var cx := COURT.x + 32.0
	while cx < COURT.y - 44.0:
		b.box(Rect2(cx, base - h - 12.0, 12.0, 12.0), stone.lightened(0.05), Shade.SLAB)
		cx += 20.0
		k += 1
	for tx in [COURT.x, COURT.y - 56.0]:
		var th := h + 40.0
		b.box(Rect2(tx, base - th, 56.0, th), stone.lightened(0.04), Shade.SLAB)
		b.rect(Rect2(tx + 40.0, base - th, 16.0, th), Color(0, 0, 0, 0.18))
		b.fill(PackedVector2Array([Vector2(tx - 6.0, base - th), Vector2(tx + 62.0, base - th), Vector2(tx + 28.0, base - th - 50.0)]), roof, Shade.SLAB)
		b.bar(Vector2(tx + 28.0, base - th - 50.0), Vector2(tx + 28.0, base - th - 70.0), Color(0.2, 0.18, 0.2), 1.6)
		var sway := sin(clock * 3.0 + tx) * 2.0
		b.polygon(PackedVector2Array([Vector2(tx + 28.0, base - th - 70.0), Vector2(tx + 46.0 + sway, base - th - 66.0), Vector2(tx + 28.0, base - th - 61.0)]), banner)
		for wy in 3:
			var wr := Rect2(tx + 22.0, base - th + 30.0 + wy * 44.0, 12.0, 18.0)
			b.rect(wr.grow(1.5), stone.darkened(0.45))
			b.rect(wr, Color(lc, 0.85))
			b.soft(wr.get_center(), Vector2(18, 18), Color(lc, 0.16))
	# The Noble's crest over the gate.
	var crest := Vector2(mid, base - h + 34.0)
	b.disc(crest, 18.0, Art.GILT.darkened(0.2), Shade.BALL)
	b.disc(crest, 14.0, banner.darkened(0.25), Shade.BALL)
	b.polygon(PackedVector2Array([crest + Vector2(-8, 4), crest + Vector2(-8, -4), crest + Vector2(-4, 0), crest + Vector2(0, -7), crest + Vector2(4, 0), crest + Vector2(8, -4), crest + Vector2(8, 4)]), Art.GILT_HI)
	# The arch and its doors.
	var gw := GATE.y - GATE.x
	var gh := 104.0
	var top := base - gh + gw * 0.5
	var open := clampf(gate_t / 1.2, 0.0, 1.0) if gate_t >= 0.0 else 0.0
	var archway := Rect2(GATE.x, top, gw, base - top)
	b.rect(archway.grow(6.0), stone.darkened(0.35))
	b.circle(Vector2(mid, top), gw * 0.5 + 6.0, stone.darkened(0.35), 40)
	b.rect(archway, Color(0.05, 0.04, 0.06))
	b.circle(Vector2(mid, top), gw * 0.5, Color(0.05, 0.04, 0.06), 40)
	if open > 0.0:
		Art.vgrad(b, Rect2(GATE.x + 4.0, top - gw * 0.4, gw - 8.0, base - top + gw * 0.4), Color(lc, 0.25 * open), Color(lc, 0.75 * open))
		b.rect(Rect2(mid - 16.0, top - 10.0, 32.0, base - top + 10.0), Color(banner.darkened(0.25), 0.85 * open))  # (the carpet within)
		Art.light(b, Vector2(mid, base), Vector2(gw * 1.2, 50), Color(lc, 0.4 * open))
	var leaf := gw * 0.5 * (1.0 - open * 0.85)
	for side in [-1.0, 1.0]:
		var lx := GATE.x if side < 0.0 else GATE.y - leaf
		var lr := Rect2(lx, top - gw * 0.3, leaf, base - top + gw * 0.3)
		b.box(lr, Art.WALNUT.darkened(0.1), Shade.WOOD)
		for kk in 4:
			b.rect(Rect2(lr.position.x, lr.position.y + 14.0 + kk * 26.0, lr.size.x, 3.0), Color(0.12, 0.11, 0.13))
		b.circle(Vector2(lx + (leaf - 7.0 if side < 0.0 else 7.0), base - 40.0), 2.6, Art.GILT, 8)
	# Banners either side of the gate.
	for bx in [GATE.x - 50.0, GATE.y + 22.0]:
		var sway2 := sin(clock * 1.3 + bx) * 1.2
		b.fill(PackedVector2Array([Vector2(bx, base - h + 20.0), Vector2(bx + 28.0, base - h + 20.0), Vector2(bx + 28.0 + sway2, base - 44.0), Vector2(bx + 14.0 + sway2, base - 32.0), Vector2(bx + sway2, base - 44.0)]), _dusk(banner, 0.05), Shade.CLOTH)
		b.rect(Rect2(bx - 2.0, base - h + 18.0, 32.0, 3.0), Art.GILT.darkened(0.2))
		b.circle(Vector2(bx + 14.0 + sway2 * 0.5, base - h + 60.0), 8.0, Art.GILT.darkened(0.15), 16)
		b.circle(Vector2(bx + 14.0 + sway2 * 0.5, base - h + 60.0), 5.5, banner.darkened(0.3), 16)
	# Braziers at the gate.
	for fx in [GATE.x - 66.0, GATE.y + 66.0]:
		var fp := Vector2(fx, base + 4.0)
		b.contact(fp + Vector2(0, 2), 10.0, 0.4)
		b.box(Rect2(fp.x - 9.0, fp.y - 20.0, 18.0, 20.0), Color(0.14, 0.12, 0.13), Shade.METAL)
		var flick := 0.8 + 0.2 * sin(clock * 9.0 + fx)
		Art.light(b, fp + Vector2(0, -26), Vector2(70, 70), Color(Art.FLAME, 0.35 * flick))
		for kk in 3:
			b.disc(fp + Vector2(-5.0 + kk * 5.0, -25.0 - 5.0 * sin(clock * 7.0 + kk)), 5.0 - kk * 0.6, Color(1.0, 0.62 - kk * 0.1, 0.22), Shade.SOFT)


func _below(b, seen: Vector2, kind: String) -> void:
	var x0 := maxf(seen.x, -400.0)
	var x1 := minf(seen.y, 6000.0)
	var stone: Color = _dusk(_st["stone"], 0.3)
	var lc: Color = _st.get("lamp", Art.LAMP)
	var x := floorf(x0 / 40.0) * 40.0
	while x < x1:
		var by := band(x).y + 6.0
		# A low wall along the edge.
		b.box(Rect2(x, by, 40.0, 10.0), stone, Shade.SLAB)
		b.rect(Rect2(x, by, 1.2, 10.0), Color(stone.darkened(0.5), 0.6))
		var rect := Rect2(x, by + 10.0, 40.0, 250.0 - by)
		var i := int(x / 40.0)
		match kind:
			"harbour":
				Art.vgrad(b, rect, Color(0.06, 0.16, 0.2), Color(0.03, 0.08, 0.12))
				for k in 2:
					var ry := by + 22.0 + k * 22.0 + sin(clock * 1.5 + i + k) * 2.0
					b.rect(Rect2(x + 6.0 + k * 10.0, ry, 14.0, 1.3), Color(lc, 0.25))
				if i % 5 == 0:
					var bob := sin(clock * 1.2 + i) * 1.5
					b.oval(Vector2(x + 20.0, by + 40.0 + bob), Vector2(24, 8), 0.0, Art.WALNUT.darkened(0.2), Shade.WOOD)
					b.oval(Vector2(x + 20.0, by + 40.0 + bob), Vector2(18, 4.5), 0.0, Art.WALNUT.darkened(0.55), Shade.WOOD)
			"forge":
				b.rect(rect, Color(0.07, 0.05, 0.05))
				if i % 3 == 0:
					var gl := 0.7 + 0.3 * sin(clock * 3.0 + i)
					b.rect(Rect2(x + 10.0, by + 26.0, 20.0, 10.0), Color(1.0, 0.45, 0.15, 0.7 * gl))
					for k in 4:
						b.rect(Rect2(x + 12.0 + k * 5.0, by + 26.0, 1.4, 10.0), Color(0.1, 0.07, 0.06))
					Art.light(b, Vector2(x + 20.0, by + 31.0), Vector2(30, 20), Color(1.0, 0.45, 0.15, 0.25 * gl))
					var age := fmod(clock * 0.8 + i * 0.3, 1.0)
					b.circle(Vector2(x + 20.0 + sin(age * 6.0) * 6.0, by + 26.0 - age * 26.0), 1.1, Color(1.0, 0.6, 0.2, 1.0 - age), 6)
			"desert":
				b.rect(rect, _dusk(_st["ground"], 0.6))
				if i % 4 == 1:
					var pc := Vector2(x + 20.0, by + 44.0)
					for k in 6:
						var ang := k * TAU / 6.0 + sin(clock + i) * 0.08
						b.bar(pc, pc + Vector2.from_angle(ang) * 18.0, Color(0.2, 0.32, 0.16), 4.0, Shade.TUBE)
					b.disc(pc, 4.0, Color(0.32, 0.22, 0.12), Shade.BALL)
				elif i % 4 == 3:
					for k in 4:
						b.rect(Rect2(x + 4.0 + k * 8.0, by + 22.0, 8.0, 22.0), _dusk(Color(_st["banner"]) if k % 2 == 0 else Color(0.86, 0.8, 0.68), 0.45))
			"cliffs":
				Art.vgrad(b, rect, Color(0.08, 0.04, 0.05), Color(0.2, 0.06, 0.04))
				b.bar(Vector2(x, by - 8.0), Vector2(x + 40.0, by - 8.0), Color(0.16, 0.12, 0.12), 2.4)
				var age2 := fmod(clock * 0.4 + _rnd(i) , 1.0)
				b.circle(Vector2(x + _rnd(i + 4) * 40.0, by + 60.0 - age2 * 40.0), 1.2, Color(1.0, 0.5, 0.2, 0.8 * (1.0 - age2)), 6)
			"thorn":
				b.rect(rect, Color(0.04, 0.07, 0.04))
				for k in 3:
					b.disc(Vector2(x + 8.0 + k * 12.0, by + 18.0 + 4.0 * _rnd(i + k)), 9.0, Color(0.12, 0.22, 0.1).darkened(0.2 * (k % 2)), Shade.BALL)
					b.line(Vector2(x + 6.0 + k * 12.0, by + 16.0), Vector2(x + 3.0 + k * 12.0, by + 12.0), Color(0.3, 0.26, 0.16), 1.0)
				var fly := 0.5 + 0.5 * sin(clock * 2.0 + i * 1.7)
				b.circle(Vector2(x + 20.0 + sin(clock * 0.7 + i) * 14.0, by + 40.0 + cos(clock * 0.9 + i) * 8.0), 1.4, Color(0.9, 1.0, 0.5, 0.8 * fly), 6)
			_:
				Art.vgrad(b, rect, Color(0.05, 0.06, 0.12), Color(0.1, 0.12, 0.2))
				var cl := fmod(x + clock * 6.0, 160.0)
				b.soft(Vector2(x + cl * 0.25, by + 50.0 + 10.0 * _rnd(i)), Vector2(30, 10), Color(0.7, 0.75, 0.9, 0.12))
		x += 40.0


# --- drawing: the parade street's lane, crowd, fountain and cart -----------------------

## The steps down at the street's far edge where the cart's lane runs out,
## and, while the cart is loose, its lane: a flat danger band across the
## street, chevrons running the way it comes (a warning: flat, unshaded).
func _lane(b) -> void:
	var stone: Color = _dusk(_st["stone"], 0.3)
	var by := band(LANE_X).y + 6.0
	var x0 := LANE_X - LANE_W - 4.0
	var x1 := LANE_X + LANE_W + 4.0
	# The steps down (a gap in the low wall), dark below.
	b.rect(Rect2(x0, by, x1 - x0, 250.0 - by), Color(0.04, 0.035, 0.06))
	for k in 6:
		var y := by + k * 9.0
		var tone := stone.darkened(0.12 * k)
		b.box(Rect2(x0 + k * 1.5, y, x1 - x0 - k * 3.0, 6.0), tone, Shade.SLAB)
	for px in [x0 - 8.0, x1]:
		b.box(Rect2(px, by - 14.0, 8.0, 24.0), stone.lightened(0.06), Shade.SLAB)  # (the posts either side)
		b.disc(Vector2(px + 4.0, by - 15.0), 4.5, stone.lightened(0.12), Shade.BALL)
	# The lane, while the cart is loose and not yet by.
	if cart_t < 0.0 or cart_y >= CART_END - 40.0:
		return
	var warn := cart_t < float(WALK["cart_warn"])
	var pulse := 0.5 + 0.5 * sin(clock * (14.0 if warn else 9.0))
	var dc: Color = Palette.DANGER
	var top := maxf(cart_y + 30.0, -8.0)
	var bot := by
	if bot > top:
		var r := Rect2(LANE_X - LANE_W, top, LANE_W * 2.0, bot - top)
		b.rect(r, Color(dc, 0.13 + 0.12 * pulse))
		b.rect(Rect2(r.position.x, top, 3.0, r.size.y), Color(dc, 0.55 + 0.35 * pulse))
		b.rect(Rect2(r.end.x - 3.0, top, 3.0, r.size.y), Color(dc, 0.55 + 0.35 * pulse))
		# Chevrons pointing down the lane, running.
		var run := fmod(clock * 70.0, 26.0)
		var y := top + run
		while y < bot - 6.0:
			var a := clampf((y - top) / 30.0, 0.0, 1.0) * (0.45 + 0.4 * pulse)
			b.polyline(PackedVector2Array([Vector2(LANE_X - 14.0, y), Vector2(LANE_X, y + 9.0), Vector2(LANE_X + 14.0, y)]), Color(dc.lightened(0.25), a), 3.0)
			y += 26.0


## The crowd's far rows behind the near ones (heads and shoulders, a child
## on a parent's shoulders, a waved hat), parted at the cart's lane. Drawn
## among the people, in front of the marchers.
func _paint_heads(ci: CanvasItem) -> void:
	if mode != "walk" or segment != "parade":
		return
	var seen := _seen()
	if seen.y < PARADE.x or seen.x > PARADE.y:
		return
	ci.draw_set_transform(-heads.position)
	var b := Draw.Batch.new()
	var x := PARADE.x + 14.0
	var k := 0
	while x < PACKED_X:
		if absf(x - LANE_X) > LANE_W + 18.0:
			var sd := k * 7 + 3
			var hx := x + (_rnd(sd) - 0.5) * 8.0
			var hy := -8.0 - 6.0 * float(k % 2)
			var hop := maxf(0.0, sin(clock * (3.0 + _rnd(sd + 1) * 2.0) + k)) * 2.5
			var cloak: Color = _dusk(Color.from_hsv(_rnd(sd + 2), 0.35 + 0.3 * _rnd(sd + 3), 0.55 + 0.25 * _rnd(sd + 4)), 0.42)
			var skin: Color = _dusk(Color(0.93, 0.78, 0.62).darkened(0.45 * _rnd(sd + 5)), 0.35)
			var hair: Color = _dusk(Color(0.25, 0.16, 0.1).lightened(0.5 * _rnd(sd + 6)), 0.4)
			b.oval(Vector2(hx, hy - 7.0 - hop), Vector2(12.0, 8.0), 0.0, cloak, Shade.CLOTH)
			b.disc(Vector2(hx, hy - 20.0 - hop), 7.0, skin, Shade.BALL)
			b.oval(Vector2(hx, hy - 23.5 - hop), Vector2(7.2, 4.6), 0.0, hair, Shade.SOFT)
			if k % 5 == 2:
				# A child up on someone's shoulders.
				b.disc(Vector2(hx, hy - 34.0 - hop), 5.4, skin.lightened(0.05), Shade.BALL)
				b.oval(Vector2(hx, hy - 36.5 - hop), Vector2(5.6, 3.4), 0.0, hair.lightened(0.15), Shade.SOFT)
			elif k % 4 == 1:
				# An arm up, waving a hat in the city's colour.
				var wave := sin(clock * 6.0 + k) * 3.0
				b.bar(Vector2(hx + 7.0, hy - 12.0 - hop), Vector2(hx + 12.0 + wave * 0.4, hy - 33.0 - hop), cloak, 3.4, Shade.TUBE)
				b.oval(Vector2(hx + 12.0 + wave, hy - 37.0 - hop), Vector2(6.5, 3.0), 0.2, _dusk(_st["banner"], 0.2), Shade.CLOTH)
		x += 27.0
		k += 1
	b.flush(ci)
	ci.draw_set_transform(Vector2.ZERO)


## The fountain in the parade street: a round stone basin (an oval, seen
## from above at a slant) of lit water, a column in the middle with a crystal
## lamp on top and water falling from its bowl. Before the jump a flat
## gilt ring marks its rim, where to land.
func _paint_fountain(ci: CanvasItem) -> void:
	if mode == "" or (mode == "walk" and segment != "parade"):
		return
	var seen := _seen()
	if FOUNTAIN.x + 80.0 < seen.x or FOUNTAIN.x - 80.0 > seen.y:
		return
	ci.draw_set_transform(-fountain.position)
	var b := Draw.Batch.new()
	var stone: Color = _dusk(_st["stone"], 0.18)
	var cr: Color = _st.get("crystal", Color.WHITE)
	var ess: Color = _st.get("essence", Color.WHITE)
	var F := FOUNTAIN
	b.contact(F + Vector2(4, 12), BASIN.x + 6.0, 0.45, 0.35)
	# The basin's wall: its near side, then its rim on top.
	b.oval(F + Vector2(0, RIM_H * 0.55), BASIN + Vector2(0, 2), 0.0, stone.darkened(0.3), Shade.SLAB)
	b.rect(Rect2(F.x - BASIN.x, F.y, BASIN.x * 2.0, RIM_H * 0.55), stone.darkened(0.3))
	b.oval(F, BASIN, 0.0, stone.lightened(0.04), Shade.SLAB)
	# The water: lit from within by the lamp's crystal.
	var water := ess.darkened(0.55).lerp(Color(0.08, 0.14, 0.24), 0.45)
	b.oval(F + Vector2(0, 1), BASIN - Vector2(7, 5), 0.0, water, Shade.SOFT)
	b.soft(F + Vector2(0, 1), BASIN - Vector2(10, 7), Color(ess, 0.22))
	for i in 3:
		var age := fmod(clock * 0.5 + i / 3.0, 1.0)
		var rr := (BASIN - Vector2(12, 9)) * (0.3 + 0.7 * age)
		var ring := PackedVector2Array()
		for j in 25:
			var a := j * TAU / 24.0
			ring.append(F + Vector2(cos(a) * rr.x, 1.0 + sin(a) * rr.y))
		b.polyline(ring, Color(cr.lightened(0.4), 0.35 * (1.0 - age)), 1.0)
	# The column, its bowl and the lamp.
	var col_top := F + Vector2(0, -38)
	b.box(Rect2(F.x - 6.0, col_top.y, 12.0, 38.0), stone.lightened(0.08), Shade.SLAB)
	b.oval(col_top, Vector2(15, 6), 0.0, stone.lightened(0.12), Shade.SLAB)
	b.oval(col_top + Vector2(0, -1), Vector2(11, 3.8), 0.0, water.lightened(0.15), Shade.SOFT)
	# Water falling from the bowl into the basin, sparkling in the lamplight.
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var t := fmod(clock * 1.4 + i * 0.13, 1.0)
		var p := col_top + Vector2(side * (12.0 + t * 10.0), 1.0 + t * t * 34.0)
		b.circle(p, 1.4, Color(cr.lightened(0.5), 0.8 * (1.0 - t * 0.6)), 6)
	var head := col_top + Vector2(0, -16)
	Art.light(b, head, Vector2(60, 60), Color(cr, 0.28 + 0.06 * sin(clock * 3.0)))
	b.bar(col_top, head + Vector2(0, 6), Color(0.14, 0.13, 0.16), 3.0, Shade.TUBE)
	b.polygon(PackedVector2Array([head + Vector2(0, -8), head + Vector2(5, -1), head + Vector2(0, 6), head + Vector2(-5, -1)]), cr.lightened(0.3))
	b.polygon(PackedVector2Array([head + Vector2(0, -8), head + Vector2(5, -1), head + Vector2(0, -1)]), Color(1, 1, 1, 0.4))
	Art.light(b, head, Vector2(14, 14), Color(cr.lightened(0.45), 0.7))
	b.flush(ci)
	# Where to land: the rim, ringed in flat gilt (a hint, unshaded).
	if mode == "walk" and dodged and not jumped:
		var pulse := 0.5 + 0.5 * sin(clock * 5.0)
		var ring2 := PackedVector2Array()
		var rb := BASIN - Vector2(3.5, 2.5)
		for j in 41:
			var a2 := j * TAU / 40.0
			ring2.append(F + Vector2(cos(a2) * rb.x, sin(a2) * rb.y))
		ci.draw_polyline(ring2, Color(UI.GILT_HI, 0.45 + 0.45 * pulse), 2.0, true)
		if near_rim(pos):
			ci.draw_circle(rim_spot(pos), 4.0 + 1.5 * pulse, Color(UI.GILT_HI, 0.8))
	ci.draw_set_transform(Vector2.ZERO)


## The runaway cart: a parade cart dressed in the city's colours, its tow
## shafts trailing, crystal barrels on its bed and a banner whipping back,
## bouncing toward you down its lane (seen from the front, a little above).
func _paint_cart(ci: CanvasItem) -> void:
	if mode != "walk" or segment != "parade" or cart_t < 0.0 or cart_y >= CART_END:
		return
	# Drawn a little larger than its numbers, about where it stands (so it
	# fills its lane).
	var c0 := Vector2(LANE_X, cart_y)
	ci.draw_set_transform(c0 * (1.0 - CART_SCALE) - cart.position, 0.0, Vector2(CART_SCALE, CART_SCALE))
	var b := Draw.Batch.new()
	var banner: Color = _st["banner"]
	var cr: Color = _st.get("crystal", Color.WHITE)
	var wood := Art.OAK.darkened(0.2)
	var running := cart_running()
	var rock := sin(clock * 22.0) * (1.6 if not running else 0.8) if not cart_held else sin(clock * 30.0) * 1.0
	var c := Vector2(LANE_X + rock, cart_y + (absf(sin(clock * 16.0)) * -2.5 if running else 0.0))
	b.contact(Vector2(LANE_X, cart_y + 16.0), 34.0, 0.5, 0.35)
	# The wheels, side-on at its flanks: tall ovals, their spokes turning.
	for side in [-1.0, 1.0]:
		var wc := c + Vector2(side * 30.0, 4.0)
		b.oval(wc, Vector2(5.0, 15.0), 0.0, wood.darkened(0.35), Shade.WOOD)
		b.oval(wc, Vector2(3.0, 12.0), 0.0, wood.darkened(0.1), Shade.WOOD)
		for k in 3:
			var sy := fmod(cart_y * 0.5 + k * 8.0, 24.0) - 12.0
			b.rect(Rect2(wc.x - 2.5, wc.y + sy, 5.0, 1.6), Color(0.12, 0.1, 0.1, 0.8))
		b.oval(wc, Vector2(2.2, 3.0), 0.0, Color(0.2, 0.18, 0.2), Shade.METAL)
	# The bed: its top, then its front face with bunting.
	b.box(Rect2(c.x - 26.0, c.y - 30.0, 52.0, 26.0), wood.lightened(0.08), Shade.WOOD)
	for k in 5:
		b.rect(Rect2(c.x - 26.0, c.y - 28.0 + k * 5.2, 52.0, 1.0), Color(wood.darkened(0.45), 0.5))
	b.box(Rect2(c.x - 27.0, c.y - 5.0, 54.0, 13.0), wood.darkened(0.25), Shade.WOOD)
	for k in 7:
		var bx := c.x - 24.0 + k * 8.0
		b.polygon(PackedVector2Array([Vector2(bx, c.y - 4.0), Vector2(bx + 7.0, c.y - 4.0), Vector2(bx + 3.5, c.y + 4.0)]), banner if k % 2 == 0 else Art.GILT)
	# The tow shafts, trailing loose toward you.
	for side2 in [-1.0, 1.0]:
		var sw := sin(clock * 12.0 + side2) * 2.0
		b.bar(c + Vector2(side2 * 14.0, 6.0), c + Vector2(side2 * 18.0 + sw, 30.0), wood.darkened(0.15), 3.0, Shade.WOOD)
	# Its load: barrels of crystals glowing, a banner whipping back.
	for k in 3:
		var bp := c + Vector2(-15.0 + k * 15.0, -18.0 - float(k % 2) * 4.0)
		b.disc(bp, 7.0, Art.WALNUT.darkened(0.1), Shade.WOOD)
		b.circle(bp, 7.2, Color(0.1, 0.09, 0.1, 0.6), 16)
		b.disc(bp + Vector2(0, -1), 5.0, cr.darkened(0.15), Shade.BALL)
		Art.light(b, bp, Vector2(16, 16), Color(cr, 0.3))
	var pole := c + Vector2(20.0, -26.0)
	b.bar(pole, pole + Vector2(0, -36), Color(0.3, 0.22, 0.14), 2.2, Shade.TUBE)
	var flap := sin(clock * 14.0) * 3.0
	b.fill(PackedVector2Array([pole + Vector2(0, -36), pole + Vector2(-4 + flap, -50), pole + Vector2(-2 + flap, -32), pole + Vector2(0, -26)]), _dusk(banner, 0.05), Shade.CLOTH)
	b.flush(ci)
	ci.draw_set_transform(Vector2.ZERO)


# --- drawing: what stands in front -----------------------------------------------------

func _paint_front(ci: CanvasItem) -> void:
	var seen := _seen()
	var b := Draw.Batch.new()
	var lc: Color = _st.get("lamp", Art.LAMP)
	var cr: Color = _st.get("crystal", Color.WHITE)
	# The lamps along the bottom edge (in front of the street).
	for i in LAMPS.size():
		var lp: Vector2 = LAMPS[i]
		if lp.y <= 100.0 or lp.x < seen.x - 60.0 or lp.x > seen.y + 60.0:
			continue
		_lamp(b, lp, i, lc, cr)
	# Bunting over the parade's avenue.
	if seen.y > PARADE.x and seen.x < PARADE.y:
		for row in 2:
			var ya := -86.0 + row * 20.0
			var pa := Vector2(PARADE.x, ya)
			var pb := Vector2(PARADE.y, ya)
			b.line(pa, pb, Color(0.08, 0.07, 0.09), 1.0)
			for k in 34:
				var at := pa.lerp(pb, (k + 0.5) / 34.0) + Vector2(0, sin(k * 0.6) * 4.0)
				var flap := sin(clock * 4.0 + k) * 1.5
				var col := Color(_st["banner"]) if k % 3 != 1 else (Color(0.9, 0.84, 0.7) if k % 2 == 0 else Art.GILT)
				b.polygon(PackedVector2Array([at, at + Vector2(7, 0), at + Vector2(3.5 + flap, 9)]), _dusk(col, 0.15))
		# The marchers' banners and their marks glowing over the crowd
		# (brighter once you see them from the fountain).
		for f in _folk:
			if String(f["kind"]) != "marcher":
				continue
			var mp := Vector2(float(f["x"]), float(f["y"]))
			if mp.x < seen.x - 40.0 or mp.x > seen.y + 40.0:
				continue
			var mc: Color = f["mark"]
			var see := 1.0 if up else 0.45
			Art.light(b, mp + Vector2(0, -8), Vector2(18, 18) * (1.0 + 0.4 * float(up)), Color(mc, 0.35 * see * (0.8 + 0.2 * sin(clock * 3.0 + mp.x))))
			b.circle(mp + Vector2(-4, -6), 2.0, Color(mc.lightened(0.4), 0.9 * see), 8)
			if int(f["a"]) % 148 < 74:
				var top := mp + Vector2(10, -64)
				b.bar(mp + Vector2(10, 2), top, Color(0.3, 0.22, 0.14), 2.2)
				var sway := sin(clock * 2.0 + mp.x * 0.02) * 2.0
				b.fill(PackedVector2Array([top, top + Vector2(22 + sway, 3), top + Vector2(20 + sway, 22), top + Vector2(0, 20)]), _dusk(_st["banner"], 0.05), Shade.CLOTH)
				b.circle(top + Vector2(10 + sway * 0.5, 11), 3.0, Art.GILT, 10)
	# The cart's dust, kicked up behind it.
	for p in _dust:
		var age := float(p[1])
		b.soft(p[0] + Vector2(sin(age * 5.0 + p[0].x) * 6.0, -age * 14.0), Vector2(12, 9) * (0.6 + age), Color(0.62, 0.56, 0.5, 0.3 * (1.0 - age)))
	b.flush(ci)
	# The Entity: sparks gather beside you, and its face appears (nobody else sees it).
	if entity_t >= 0.0 and Entity != null:
		var k2 := clampf(entity_t / 1.1, 0.0, 1.0)
		var eb := Draw.Batch.new()
		for i in 10:
			var ang := i * TAU / 10.0 + entity_t * 3.0
			var rr := 34.0 * (1.0 - k2) + 3.0
			eb.circle(entity_at + Vector2.from_angle(ang) * rr, 1.6, Color(Entity.GLOW, 0.8 * (1.0 - k2 * 0.6)), 6)
		eb.flush(ci)
		if k2 > 0.4:
			Entity.draw_face(ci, entity_at, 10.0, clock, clampf((k2 - 0.4) / 0.6, 0.0, 1.0))


func _sfx(sound: String, pitch := 1.0, vol := 0.0, variance := 0.06) -> void:
	if main != null and is_instance_valid(main):
		main.sfx(sound, pitch, vol, variance)
