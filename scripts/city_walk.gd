extends Control
## THE WALK TO COURT: a new climber's opening, walked (menu.gd's "home" and
## "walk" pages; start_pages.gd builds the city question and leads on).
## First the Entity asks where you grew up (one button a city: the home
## question), then you walk that city's streets at dusk to its Noble's gates
## while the Entity tells the story (SAYS, its own words, first person, to
## "you"). Each of its six lines is set off by something you walk past:
##
##   1  the market: the crystal lamps flare on one after another as the walk
##      begins (you learn to walk)
##   2  the overlook: the street opens on the dusk, and the city's tower
##      glows on the horizon over its well, the other five far off
##   3  the rail bridge: the Turning comes out of the dead land and roars
##      under you, through the cutting below the bridge
##   4  the parade: marked climbers march along the avenue behind the crowd;
##      crates block the street, and jumping onto them shows the parade over
##      the crowd's heads (you learn to jump)
##   5  the alley: a fallen beam blocks the shortcut; roll under it (you learn
##      to roll) and the Entity shows itself beside you
##   6  the gates: the Noble's gates open; walk in (or Go in) for the court
##
## Skip (or Esc / Start) goes to the court at any time; Back to the city
## question. Behind the city question it shows the overlook of the city
## being chosen ("preview").
##
## Everything is drawn in code, lit from the top-left with the shading
## toolkit (draw_util.gd Batch); the words, prompts and touch buttons stay
## flat. The city's look comes from its station (stations.gd STATIONS: lamp,
## banner, trim, sky; its tower's essence and torch: towers.gd) and STYLES
## (walls, roofs, ground and what lies below the street). The climber and
## the townsfolk are the tower's own climber drawing (player.gd dolls,
## drawing only); the climber is a hooded traveller in a plain cloak (CLIMBER),
## as the look is chosen later, at court. It moves on the climber's own
## numbers (combat.gd CLIMBER: walk, jump, roll) and the game's own actions
## (move, jump, roll: keys, controller, and its own joystick and Jump and Roll
## buttons on a phone, where touch.gd's would be). Its numbers are WALK, its
## words SAYS and TEXT (the Data editor).

signal finished  # through the gates: on to the court
signal skipped  # Skip, Esc or Start: on to the court
signal went_back  # Back: the city question again

const UI := preload("res://scripts/ui.gd")
const Art := preload("res://scripts/train_art.gd")
const Draw := preload("res://scripts/draw_util.gd")
const Shade := preload("res://scripts/shade.gd")
const Essence := preload("res://scripts/essence.gd")
const Towers := preload("res://scripts/towers.gd")
const Stations := preload("res://scripts/stations.gd")
const StationView := preload("res://scripts/station_view.gd")
const Appearance := preload("res://scripts/appearance.gd")
const Combat := preload("res://scripts/combat.gd")
const Gear := preload("res://scripts/gear.gd")
const Controls := preload("res://scripts/controls.gd")
const Layout := preload("res://scripts/layout.gd")
const Particles := preload("res://scripts/particles.gd")
const Pronouns := preload("res://scripts/pronouns.gd")

## "on": the opening is this walk (false: the six pictures, opening.gd);
## "pace": the walk's speed, times the climber's own (a stroll: the lines
## are spaced along the street for it); "read_min", "read_word",
## "read_max": seconds a line stays before the next may take its place (by
## its words); "train_run": seconds the Turning takes from the horizon to
## past the bridge; "lamps_on": seconds between one lamp lighting and the
## next as the walk begins; "people": how many townsfolk (times the usual);
## "fps": the most redraws of the scenery a second.
static var WALK := {"on": true, "pace": 0.85, "read_min": 3.5, "read_word": 0.22, "read_max": 7.5, "train_run": 5.5, "lamps_on": 0.22, "people": 1.0, "fps": 30.0}

## The Entity's six lines, in order: [what sets it off (for the owner), the
## line]. The opening's words (new_start.gd INTRO), pointed at what you
## walk past. {tower} is your city's tower; no pronouns: they're chosen
## later, at court.
static var SAYS := [
	["The market: the lamps light up as the walk begins",
		"Let me tell you how things are. Crystals from the towers light every lamp you see. Once, people drew every essence at once, raw and unmeasured, and the world began to tear. I remember it."],
	["The overlook: the tower on the horizon",
		"Six of them held it together. What they built still stands: six towers over six wells of essence, like {tower} there on the horizon. In each lives a guardian beast that hands the essence out safely, as marks on those who climb."],
	["The rail bridge: the Turning passes underneath",
		"Between the towers the land is dead, or deadly. Only the Turning crosses it: a train that runs on essence and circles the six cities. Here it comes."],
	["The parade: seen from the crates, over the crowd",
		"Climbing is how the world goes on. Marked climbers win fame, power and coin. Most climbers are young. Most come down marked."],
	["The alley: past the fallen beam, the Entity shows itself",
		"And me? Nobody else can see me. Every climber has one of me, and nobody talks about it much. I have no name; people say the Entity."],
	["The gates: the Noble's court",
		"The Noble's gates. Every climber rides out on the Turning, and none rides without a Noble's Grace. Go in, ask for the Grace, and become a climber. I'll be beside you."],
]

static var TEXT := {
	"home": "First, where did you grow up? Its Noble grants your Grace, so that's where we're going: through its streets at dusk, to the court. Its tower will be your first, and its station your home.",
	"city": "%s\nnear %s",
	"city_help": "You grew up in %s, near %s. We'll walk its streets to the court of its Noble, %s. Your first climb is in that tower, and its station is your home.",
	"walk_keys": "Walk with {move}.",
	"walk_touch": "Put a thumb on the left of the screen and slide it to walk.",
	"jump": "Press {jump} to jump onto the crates.",
	"roll": "Press {roll} to roll under the beam.",
	"gates": "Walk through the gates to go in.",
	"gates_touch": "Walk through the gates, or tap Go in.",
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
## The street's stretches: [from x, to x, kind, walkable top, walkable bottom].
const SECTIONS := [
	[-400.0, 1250.0, "market", 0.0, 160.0],
	[1250.0, 1850.0, "overlook", 0.0, 160.0],
	[1850.0, 2430.0, "street", 0.0, 160.0],
	[2430.0, 3000.0, "bridge", 54.0, 146.0],  # (narrowing onto the deck before it starts)
	[3000.0, 3300.0, "street", 0.0, 160.0],
	[3300.0, 4000.0, "parade", 34.0, 160.0],
	[4000.0, 4200.0, "street", 0.0, 160.0],
	[4200.0, 4700.0, "alley", 54.0, 118.0],
	[4700.0, 6000.0, "gates", 14.0, 160.0],
]
const RAMP := 70.0  # a stretch's edges ease in over this far
## The house fronts along the top: [from x, to x, their foot, height].
const FACADES := [[-400.0, 1250.0, 0.0, 1.0], [1850.0, 2500.0, 0.0, 1.0], [3000.0, 3300.0, 0.0, 1.0], [3300.0, 4000.0, -66.0, 1.1],
	[4000.0, 4200.0, 0.0, 1.0], [4200.0, 4700.0, 54.0, 1.35], [4700.0, 5100.0, 14.0, 1.15], [5380.0, 6000.0, 14.0, 1.15]]
const LAMPS := [Vector2(300, 6), Vector2(560, 166), Vector2(820, 6), Vector2(1080, 166), Vector2(1900, 6), Vector2(2150, 166), Vector2(2400, 6),
	Vector2(2490, 162), Vector2(3010, 162), Vector2(3150, 6), Vector2(3290, 166), Vector2(4100, 166), Vector2(4760, 20), Vector2(5000, 166), Vector2(5440, 166)]
const STALLS := [400.0, 680.0, 940.0, 2020.0, 2280.0]  # the stalls along the top (their middles)
const CRATES := Rect2(3600.0, 34.0, 92.0, 126.0)
const CRATE_H := 15.0
const BEAM := Rect2(4424.0, 54.0, 22.0, 64.0)  # where the beam lies across the alley's floor
const GATE := Vector2(5180.0, 5300.0)  # the gate's sides
const COURT := Vector2(5100.0, 5380.0)  # the gatehouse
const OVERLOOK := Vector2(1250.0, 1850.0)
const BRIDGE := Vector2(2500.0, 3000.0)
const PARADE := Vector2(3300.0, 4000.0)
const ALLEY := Vector2(4200.0, 4700.0)
const TRAIN_X := 2750.0
const TRAIN_FROM := 2280.0  # the Turning starts its run as you come this far
const TRAIN_L := 190.0  # the cutting's far reach (perspective)
const DECK := Vector2(48.0, 152.0)  # the bridge deck's far and near edges
const TOWER_X := 1560.0  # the tower stands behind the overlook
const PARADE_Y := -40.0
const JUMP_FROM := 3420.0  # the jump's prompt shows from here
const ROLL_FROM := 4260.0  # the roll's
## Where each line is set off (x reached); -1: by landing on the crates.
const BEATS := [0.0, 1360.0, 2540.0, -1.0, 4490.0, 5040.0]
## How far the view lifts (to look at the sky): [from x, to x, lift].
const LIFTS := [[1300.0, 1800.0, -30.0], [2300.0, 3000.0, -22.0], [5000.0, 6000.0, -26.0]]

var main  # main.gd (sounds, the input in use); may be null in tests
var city := ""  # the station walked
var mode := ""  # "preview" (behind the city question) or "walk"
var pos := START
var vel := Vector2.ZERO
var aim := Vector2.RIGHT
var jump_t := 0.0
var jump_vel := Vector2.ZERO
var roll_t := 0.0
var roll_cd := 0.0
var roll_dir := Vector2.RIGHT
var up := false  # standing on the crates
var clock := 0.0  # seconds since the walk began (or the preview showed)
var cam := Vector2.ZERO  # x across, y the lift
var told: Array = [false, false, false, false, false, false]
var tells: Array = [0, 0, 0, 0, 0, 0]  # how often each line was set off (tests: once)
var queue: Array = []  # lines set off, waiting their turn
var line := -1  # the line showing
var line_t := 0.0
var moved := 0.0  # how far you've walked
var jumped := false  # landed on the crates
var rolled := false  # past the beam
var train_t := -1.0
var entity_t := -1.0
var entity_at := Vector2.ZERO
var gate_t := -1.0
var leaving := -1.0  # through the gates: the fade
var ended := false
var shake := 0.0
var draws := 0  # (tests)
var _u := 1.0
var _view_s := Vector2(1280, 720)
var _redraw := 0.0
var _step_t := 0.0
var _drum_t := 0.0
var _lamp_lit: Array = []
var _rumbled := 0
var _st := {}  # the city's look (look())
var _buildings: Array = []
var _folk: Array = []  # {doll, kind, a, b, y, speed, wait, dir}
var _puffs: Array = []  # the train's steam: [pos, age]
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
	PlayerScript = load("res://scripts/player.gd")
	Entity = load("res://scripts/entity.gd")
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


## The walk begins in this city (from the market).
func begin(station: String) -> void:
	if station == "":
		station = String(Stations.STATIONS[0]["id"])
	if mode == "walk" and city == station and not ended:
		return  # (the page built again: the walk goes on)
	_set_city(station)
	mode = "walk"
	clock = 0.0
	pos = START
	aim = Vector2.RIGHT
	cam = Vector2(_cam_x(pos.x), 0.0)
	_reset_state()
	_show_line()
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
	told = [false, false, false, false, false, false]
	tells = [0, 0, 0, 0, 0, 0]
	queue = []
	line = -1
	line_t = 0.0
	moved = 0.0
	jumped = false
	rolled = false
	train_t = -1.0
	entity_t = -1.0
	gate_t = -1.0
	leaving = -1.0
	ended = false
	shake = 0.0
	_rumbled = 0
	_puffs = []
	_want = {}
	_lamp_lit = []
	for i in LAMPS.size():
		_lamp_lit.append(mode == "preview")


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
		["walker", 4020.0, 4180.0, 60.0, Vector2.LEFT], ["walker", 4740.0, 5060.0, 120.0, Vector2.RIGHT], ["looker", 4900.0, 0.0, 30.0, Vector2(0.4, -1.0)],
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
	# The crowd at the parade, backs to the street, two rows deep.
	for i in 12:
		var app2: Dictionary = Appearance.random({}, rng)
		app2["hood"] = "down"
		var x := PARADE.x + 40.0 + i * 52.0 + rng.randf_range(-10.0, 10.0)
		var row := i % 2
		_folk.append({"doll": _doll(app2), "kind": "crowd", "a": x, "b": 0.0, "y": 24.0 if row == 0 else 8.0, "face": Vector2(rng.randf_range(-0.2, 0.2), -1.0), "speed": 0.0, "wait": rng.randf_range(0.0, 3.0), "dir": 1.0, "x": x, "hop": 0.0})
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


## How far the view lifts here (LIFTS: the overlook, the bridge, the gates).
static func lift_at(x: float) -> float:
	for l in LIFTS:
		if x >= float(l[0]) and x < float(l[1]):
			return float(l[2])
	return 0.0


func _cam_x(x: float) -> float:
	var half := _view_s.x / maxf(_u, 0.01) * 0.5
	return clampf(x + 80.0, -200.0 + half, END_X + 160.0 - half)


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
	_redraw -= dt
	if _redraw <= 0.0:
		_redraw = 1.0 / maxf(float(WALK["fps"]), 1.0)
		sky.queue_redraw()
		back.queue_redraw()
		front.queue_redraw()
		hud.queue_redraw()
		draws += 1
	_layout_hud()


func _walk(dt: float) -> void:
	if ended:
		return
	# Esc or Start: skip to the court.
	if Input.is_action_just_pressed("pause"):
		skip()
		return
	_tick_lamps()
	var inp := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stick_vec != Vector2.ZERO:
		inp = stick_vec
	if leaving >= 0.0:
		leaving += dt
		inp = Vector2(clampf(((GATE.x + GATE.y) * 0.5 - pos.x) / 30.0, -1.0, 1.0), -1.0).normalized()
		if leaving >= 0.9:
			ended = true
			finished.emit()
			return
	var walk := float(Combat.CLIMBER["walk"]) * float(WALK["pace"])
	roll_cd = maxf(roll_cd - dt, 0.0)
	var fresh := clock < 0.3  # (the A or Enter that chose the city is not a jump)
	if leaving < 0.0 and (Input.is_action_just_pressed("jump") and not fresh or _want.get("jump", false)):
		_jump(inp, walk)
	if leaving < 0.0 and (Input.is_action_just_pressed("roll") and not fresh or _want.get("roll", false)):
		_roll(inp)
	_want = {}
	var v := inp * walk
	if roll_t > 0.0:
		roll_t -= dt
		v = roll_dir * float(Combat.CLIMBER["roll_speed"])
		if roll_t <= 0.0 and _in_beam(pos.x):
			roll_t = 0.001  # (never stopping under the beam: on through)
	elif jump_t > 0.0:
		jump_t -= dt
		v = jump_vel
		if jump_t <= 0.0:
			_land()
	if inp.length() > 0.1 and roll_t <= 0.0:
		aim = inp.normalized()
	var was := pos
	var nx := clampf(pos.x + v.x * dt, 40.0, END_X)
	if _blocked(nx):
		nx = pos.x
	var bd := band(nx)
	var ny := clampf(pos.y + v.y * dt, bd.x + R * 0.55, bd.y - R * 0.35)
	if leaving >= 0.0:
		ny = pos.y + v.y * dt  # (through the gates)
	pos = Vector2(nx, ny)
	vel = (pos - was) / maxf(dt, 0.0001)
	moved += (pos - was).length()
	# Off the crates' edge: down to the street.
	if up and (pos.x < CRATES.position.x - 2.0 or pos.x > CRATES.end.x + 2.0) and jump_t <= 0.0:
		up = false
		_sfx("step", 0.8, -4.0)
	if not rolled and pos.x > BEAM.end.x + R:
		rolled = true
	if jump_t <= 0.0 and roll_t <= 0.0:
		_steps(dt, vel.length())
	_beats()
	_lines(dt)
	_tick_train(dt)
	_tick_parade(dt)
	if entity_t >= 0.0:
		entity_t += dt
		var want := pos + Vector2(-30.0 if aim.x >= 0.0 else 30.0, -42.0 - (CRATE_H if up else 0.0))
		entity_at = entity_at.lerp(want, 1.0 - exp(-dt * 3.0)) if entity_t > 0.05 else want
	if gate_t >= 0.0:
		gate_t += dt
		# Into the gates: walking up through them goes in.
		if leaving < 0.0 and pos.x > GATE.x + 8.0 and pos.x < GATE.y - 8.0 and pos.y <= band(pos.x).x + R + 2.0 and inp.y < -0.3:
			go_in()
	# The camera follows, and looks up a little from the crates (over the crowd).
	var cx := _cam_x(pos.x)
	cam.x = lerpf(cam.x, cx, 1.0 - exp(-dt * 5.0))
	cam.y = lerpf(cam.y, -34.0 if up else lift_at(pos.x), 1.0 - exp(-dt * 3.0))


## A jump (combat.gd CLIMBER "jump_time"), as the climber's.
func _jump(inp: Vector2, walk: float) -> void:
	if roll_t > 0.0 or jump_t > 0.0:
		return
	jump_t = float(Combat.CLIMBER["jump_time"])
	jump_vel = inp * walk
	_sfx("roll", 1.35, -6.0)


func _land() -> void:
	jump_t = 0.0
	if climber != null and is_instance_valid(climber):
		climber.squash = 0.5
	var on := pos.x >= CRATES.position.x and pos.x <= CRATES.end.x and pos.y >= CRATES.position.y - R
	if on and not up:
		up = true
		jumped = true
		_sfx("stone_thud", 1.2, -8.0)
	_sfx("step", 0.8, -4.0)


func _roll(inp: Vector2) -> void:
	if roll_cd > 0.0 or roll_t > 0.0 or jump_t > 0.0:
		return
	roll_dir = inp.normalized() if inp.length() > 0.1 else aim
	roll_t = float(Combat.CLIMBER["roll_time"])
	roll_cd = roll_t + float(Combat.CLIMBER["roll_cooldown"])
	if climber != null and is_instance_valid(climber):
		climber.squash = 0.6
	_sfx("roll")


## Presses from the walk's own touch buttons (and tests): "jump" or "roll".
func press(what: String) -> void:
	_want[what] = true


func _in_beam(x: float) -> bool:
	return x > BEAM.position.x - R * 0.6 and x < BEAM.end.x + R * 0.6


## Moving to `nx` runs into the crates (unless you're up on them or in the
## air) or the beam (unless you're rolling under it). Moving away is fine.
func _blocked(nx: float) -> bool:
	var toward := func(c: float) -> bool: return absf(nx - c) < absf(pos.x - c)
	if not up and jump_t <= 0.0 and nx > CRATES.position.x - R * 0.7 and nx < CRATES.end.x + R * 0.7 and toward.call(CRATES.get_center().x):
		return true
	if roll_t <= 0.0 and _in_beam(nx) and toward.call(BEAM.get_center().x):
		return true
	return false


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

func _beats() -> void:
	for i in BEATS.size():
		if told[i]:
			continue
		var hit := false
		match i:
			0:
				hit = clock >= 0.6
			3:
				hit = up
			_:
				hit = pos.x >= float(BEATS[i])
		if hit:
			_tell(i)


func _tell(i: int) -> void:
	told[i] = true
	tells[i] = int(tells[i]) + 1
	queue.append(i)
	match i:
		3:
			_sfx("chime", 1.2, -8.0)
		4:
			entity_t = 0.0
			entity_at = pos + Vector2(-30.0, -42.0)
			_sfx("crystal", 1.0, -6.0)  # (the glint is for danger only: sound_fixes.gd)
		5:
			gate_t = 0.0
			_sfx("door_open", 0.8, -2.0)
			if main != null and is_instance_valid(main) and main.get("audio") != null and is_instance_valid(main.audio):
				main.audio.story_gong()  # (one gong, as a story scene turns: audio.gd)


## How long line `i` stays before another takes its place.
static func read_time(i: int) -> float:
	var words := String(SAYS[clampi(i, 0, SAYS.size() - 1)][1]).split(" ", false).size()
	return clampf(words * float(WALK["read_word"]), float(WALK["read_min"]), float(WALK["read_max"]))


func _lines(dt: float) -> void:
	line_t += dt
	if queue.is_empty():
		return
	if line < 0 or line_t >= read_time(line):
		line = int(queue.pop_front())
		line_t = 0.0
		_show_line()


## Line `i`'s words, filled in for this city.
func line_text(i: int) -> String:
	var tw := String(_st.get("tower", ""))
	var text := String(SAYS[clampi(i, 0, SAYS.size() - 1)][1])
	var nm := String(Towers.TOWERS.get(tw, {}).get("name", "the tower"))
	if nm.begins_with("The "):
		nm = "the " + nm.substr(4)
	return Pronouns.fill(text.replace("{tower}", nm))


func _show_line() -> void:
	if bubble != null and is_instance_valid(bubble):
		bubble.queue_free()
		bubble = null
	if line < 0 or Entity == null:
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


# --- the Turning and the parade ------------------------------------------------------

## Distance along the track to where it is on the screen: d >= 0 near (under
## the bridge's deck and out below it), d < 0 toward the horizon, smaller
## and closer together the farther off. Returns Vector2(y, scale).
static func track_at(d: float) -> Vector2:
	if d >= 0.0:
		return Vector2(DECK.x + d, 1.0)
	var k := exp(d / TRAIN_L)
	return Vector2(HORIZON + (DECK.x - HORIZON) * k, k)


func _train_d() -> float:
	return lerpf(-760.0, 420.0, clampf(train_t / maxf(float(WALK["train_run"]), 0.1), 0.0, 1.0))


func _tick_train(dt: float) -> void:
	if train_t < 0.0:
		if pos.x >= TRAIN_FROM:
			train_t = 0.0
			_sfx("train_whistle", 1.0, -6.0)
		return
	for p in _puffs:
		p[1] = float(p[1]) + dt
	_puffs = _puffs.filter(func(p): return float(p[1]) < 1.6)
	if train_t > float(WALK["train_run"]) + 2.0:
		return
	train_t += dt
	var d := _train_d()
	if _rumbled == 0 and d > -260.0:
		_rumbled = 1
		_sfx("train_car", 0.9, -2.0)
	elif _rumbled == 1 and d > 60.0:
		_rumbled = 2
		_sfx("train_whistle", 0.8, -4.0)
		_sfx("train_car", 0.8, -2.0)
	var near := pos.x > BRIDGE.x - 160.0 and pos.x < BRIDGE.y + 160.0
	if d > -40.0 and d < 380.0 and near:
		shake = maxf(shake, 0.4)
	# Steam from the funnel, drifting back; under the deck it billows up over
	# both parapets.
	if fmod(train_t, 0.1) < dt and d > -500.0:
		if d < 0.0:
			var at := track_at(d - 14.0)
			_puffs.append([Vector2(TRAIN_X, at.x), 0.0, at.y, false])
		elif d < 300.0:
			_puffs.append([Vector2(TRAIN_X + randf_range(-40.0, 40.0), DECK.x + randf_range(-6.0, 4.0)), 0.0, 1.4, true])
			_puffs.append([Vector2(TRAIN_X + randf_range(-40.0, 40.0), DECK.y + randf_range(-4.0, 6.0)), 0.0, 1.4, true])


func _tick_parade(dt: float) -> void:
	if pos.x < PARADE.x - 500.0 or pos.x > PARADE.y + 200.0:
		return
	_drum_t -= dt
	if _drum_t <= 0.0:
		_drum_t = 0.5
		var near := clampf(1.0 - absf(pos.x - CRATES.get_center().x) / 700.0, 0.0, 1.0)
		_sfx("stone_thud", 0.62, -20.0 + 10.0 * near + (4.0 if up else 0.0), 0.02)


# --- the people ----------------------------------------------------------------------

func _sync_dolls(dt: float) -> void:
	if climber == null or not is_instance_valid(climber):
		return
	var half := _view_s.x / maxf(_u, 0.01) * 0.5 + 60.0
	var jt := float(Combat.CLIMBER["jump_time"])
	climber.position = pos + Vector2(0.0, -(CRATE_H if up else 0.0))
	climber.aim = aim
	climber.velocity = vel if roll_t <= 0.0 and jump_t <= 0.0 else Vector2.ZERO
	climber.jump_t = jump_t
	climber.jump_total = jt
	climber.roll_t = roll_t
	climber._roll_len = float(Combat.CLIMBER["roll_time"])
	climber.roll_dir = roll_dir
	climber.squash = move_toward(float(climber.squash), 0.0, dt * 3.0)
	climber.z_index = 2 if up else 0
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
			"crowd":
				d.aim = f["face"]
				# Cheering once the parade's seen: little hops now and then.
				f["wait"] = float(f["wait"]) - dt
				if told[3] and f["wait"] <= 0.0 and float(d.jump_t) <= 0.0:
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
	if jumped or pos.x >= JUMP_FROM - 160.0:
		var r := Layout.box("touch.jump", s)
		out.append(["jump", r.get_center(), r.size.x * 0.5])
	if rolled or pos.x >= ROLL_FROM - 160.0:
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
	if told[5]:
		return String(TEXT["gates_touch" if how == "touch" else "gates"])
	if pos.x >= ROLL_FROM and not rolled:
		return String(TEXT["roll"])
	if pos.x >= JUMP_FROM and not jumped:
		return String(TEXT["jump"])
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
	go_b.visible = told[5] and leaving < 0.0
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
	if _input_mode() == "touch":
		_paint_touch(ci)
	# Through the gates: the fade.
	if leaving > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, clampf(leaving / 0.9, 0.0, 1.0)))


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
	# The dead land past the bridge: cracks, and a storm of wild essence far off.
	for i in 12:
		var wx2 := BRIDGE.x - 500.0 + _rnd(i + 500) * (BRIDGE.y - BRIDGE.x + 1000.0)
		var x2 := _sx(wx2, 0.7)
		if x2 < -40.0 or x2 > s.x + 40.0:
			continue
		var y2 := hy + (8.0 + _rnd(i + 510) * 40.0) * u
		b.line(Vector2(x2, y2), Vector2(x2 + (14.0 + _rnd(i + 3) * 18.0) * u, y2 + 4.0 * u), Color(0.32, 0.18, 0.36, 0.5), 1.2 * u)
	var storm := _sx(BRIDGE.x + 250.0, 0.3)
	if storm > -200.0 and storm < s.x + 200.0:
		var fl := maxf(0.0, sin(clock * 3.1) * sin(clock * 1.7 + 1.0))
		Art.light(b, Vector2(storm, hy - 10.0 * u), Vector2(120, 40) * u, Color(0.6, 0.35, 0.9, 0.12 + 0.25 * fl))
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
	if seen.y > BRIDGE.x - 200.0 and seen.x < BRIDGE.y + 200.0:
		_cutting(b)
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
	if seen.y > BRIDGE.x - 200.0 and seen.x < BRIDGE.y + 200.0:
		_bridge(b)
	if seen.y > CRATES.position.x - 100.0 and seen.x < CRATES.end.x + 100.0:
		_crates(b)
	if seen.y > ALLEY.x and seen.x < ALLEY.y:
		_alley_floor(b)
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
		var sec := String(section_at(x)[2])
		var t0 := -6.0 if not (x > BRIDGE.x and x < BRIDGE.y) else bd.x - 6.0
		top.append(Vector2(x, t0))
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
			if yy > minf(bd2.x, 0.0) - 4.0 and yy < bd2.y + 2.0 and not (cx > BRIDGE.x and cx < BRIDGE.y):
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


func _crates(b) -> void:
	var wood := Art.OAK.darkened(0.25)
	var cols := 3
	var rows := 4
	var cw := CRATES.size.x / cols
	var rh := CRATES.size.y / rows
	b.contact(CRATES.get_center() + Vector2(0, 6), 56.0, 0.35, 1.3)
	for ry in rows:
		for cx in cols:
			var top := Rect2(CRATES.position.x + cx * cw + 1.0, CRATES.position.y + ry * rh - CRATE_H + 1.0, cw - 2.0, rh - 2.0)
			var tone := wood.lightened(0.06 * ((cx + ry) % 2))
			b.box(top, tone, Shade.WOOD)
			b.line(top.position + Vector2(2, 2), top.end - Vector2(2, 2), Color(wood.darkened(0.4), 0.7), 1.4)
			b.line(Vector2(top.end.x - 2.0, top.position.y + 2.0), Vector2(top.position.x + 2.0, top.end.y - 2.0), Color(wood.darkened(0.4), 0.7), 1.4)
			if ry == rows - 1:
				b.box(Rect2(top.position.x, top.end.y, top.size.x, CRATE_H - 1.0), tone.darkened(0.35), Shade.WOOD)
	# Before the jump: a flat ring over the crates, where to land.
	if mode == "walk" and not jumped and pos.x >= JUMP_FROM:
		var pulse := 0.5 + 0.5 * sin(clock * 5.0)
		b.polyline(PackedVector2Array([CRATES.position + Vector2(0, -CRATE_H), Vector2(CRATES.end.x, CRATES.position.y - CRATE_H), CRATES.end - Vector2(0, CRATE_H), Vector2(CRATES.position.x, CRATES.end.y - CRATE_H), CRATES.position + Vector2(0, -CRATE_H)]), Color(UI.GILT_HI, 0.35 + 0.4 * pulse), 2.0)


func _alley_floor(b) -> void:
	var a := Vector2(BEAM.position.x + 4.0, BEAM.position.y - 2.0)
	var e := Vector2(BEAM.end.x - 2.0, BEAM.end.y + 2.0)
	b.soft((a + e) * 0.5 + Vector2(8, 4), Vector2(20, 40), Color(0, 0, 0, 0.4))
	for k in 6:
		b.disc(Vector2(a.x - 12.0 + _rnd(k + 60) * 34.0, a.y + 2.0 + _rnd(k + 70) * 8.0), 3.0 + 2.5 * _rnd(k), _dusk(_st["stone"], 0.4), Shade.BALL)
		b.disc(Vector2(e.x - 18.0 + _rnd(k + 80) * 34.0, e.y - 6.0 - _rnd(k + 90) * 8.0), 3.0 + 2.5 * _rnd(k + 1), _dusk(_st["stone"], 0.4), Shade.BALL)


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


func _cutting(b) -> void:
	var gravel := Color(0.1, 0.085, 0.11)
	var wallc: Color = _dusk(_st["stone"], 0.55)
	# The far part, narrowing to the horizon.
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var d := -600.0
	while d <= 230.0:
		var at := track_at(d)
		var hw := 110.0 * at.y
		left.append(Vector2(TRAIN_X - hw, at.x))
		right.append(Vector2(TRAIN_X + hw, at.x))
		d += 20.0
	for k in left.size() - 1:
		b.polygon(PackedVector2Array([left[k], right[k], right[k + 1], left[k + 1]]), gravel.lerp(Color(0.04, 0.035, 0.06), 1.0 - clampf(track_at(-600.0 + k * 20.0).y * 2.0, 0.0, 1.0)))
	for k in left.size() - 1:
		b.line(left[k], left[k + 1], wallc, 3.0)
		b.line(right[k], right[k + 1], wallc.darkened(0.3), 3.0)
	# Sleepers and rails.
	d = -600.0
	while d <= 230.0:
		var at2 := track_at(d)
		var hw2 := 40.0 * at2.y
		b.rect(Rect2(TRAIN_X - hw2, at2.x, hw2 * 2.0, maxf(2.6 * at2.y, 0.6)), Color(0.22, 0.16, 0.12, clampf(at2.y * 3.0, 0.0, 1.0)))
		d += 16.0
	for side in [-1.0, 1.0]:
		var rail := PackedVector2Array()
		d = -600.0
		while d <= 230.0:
			var at3 := track_at(d)
			rail.append(Vector2(TRAIN_X + side * 26.0 * at3.y, at3.x))
			d += 20.0
		b.polyline(rail, Color(0.55, 0.52, 0.56, 0.8), 1.6)
	# The Turning.
	if train_t >= 0.0:
		_train(b)


## The Turning seen from above as it runs under the bridge: an engine with
## its lamp and essence-lit funnel, lit cars behind, steam trailing.
func _train(b) -> void:
	var de := _train_d()
	var ess: Color = Essence.color("air").lerp(_st.get("essence", Color.WHITE), 0.5)
	for p in _puffs:
		if bool(p[3]):
			continue  # (over the deck: _paint_front)
		var age := float(p[1])
		var sc := float(p[2])
		b.soft(p[0] + Vector2(sin(age * 3.0) * 6.0, -age * 10.0) * sc, Vector2(10, 10) * (0.6 + age) * sc, Color(0.75, 0.72, 0.8, 0.28 * (1.0 - age / 1.6)))
	for k in range(4, -1, -1):
		var dc := de - k * 76.0
		var a := track_at(dc + 34.0)
		var z := track_at(dc - 34.0)
		var s := (a.y + z.y) * 0.5
		if s < 0.01:
			continue
		var hw := 34.0 * s
		var r := Rect2(TRAIN_X - hw, z.x, hw * 2.0, maxf(a.x - z.x, 1.0))
		if k == 0:
			# The engine: a long black boiler, the funnel glowing with essence, a lamp ahead.
			b.box(r, Color(0.1, 0.09, 0.11), Shade.METAL)
			b.rect(Rect2(r.position.x + hw * 0.3, r.position.y, hw * 0.8, r.size.y), Color(Art.GILT_LO, 0.5))
			var fun := Vector2(TRAIN_X, z.x + r.size.y * 0.3)
			b.disc(fun, 7.0 * s, Color(0.06, 0.05, 0.07), Shade.BALL)
			Art.light(b, fun, Vector2(18, 18) * s, Color(ess, 0.6))
			var lamp := Vector2(TRAIN_X, a.x)
			Art.light(b, lamp + Vector2(0, 30.0 * s), Vector2(60, 110) * s, Color(Art.LAMP, 0.4))
			b.circle(lamp, 3.0 * s, Art.LAMP.lightened(0.3), 10)
		else:
			b.box(r, Art.WALNUT.lightened(0.05), Shade.WOOD)
			b.rect(Rect2(r.position.x + 2.0 * s, r.position.y + 2.0 * s, r.size.x - 4.0 * s, r.size.y - 4.0 * s), Art.WALNUT.darkened(0.3))
			for wy in 5:
				var yy := r.position.y + (wy + 0.6) * r.size.y / 5.6
				b.rect(Rect2(r.position.x - 1.5 * s, yy, 2.5 * s, r.size.y / 9.0), Color(Art.LAMP, 0.9))
				b.rect(Rect2(r.end.x - 1.0 * s, yy, 2.5 * s, r.size.y / 9.0), Color(Art.LAMP, 0.9))
			Art.light(b, r.get_center(), Vector2(hw * 2.4, r.size.y * 0.7), Color(Art.LAMP, 0.12))
		# Motes of essence trailing (it runs on essence).
		if k == 4:
			for m in 6:
				var mt := fmod(clock * 1.5 + m * 0.17, 1.0)
				var mp := track_at(dc - 40.0 - mt * 90.0)
				b.circle(Vector2(TRAIN_X + sin(m * 2.1 + clock * 3.0) * 14.0 * mp.y, mp.x), 1.6 * mp.y, Color(ess, 0.7 * (1.0 - mt)), 6)


func _bridge(b) -> void:
	var stone: Color = _dusk(_st["stone"], 0.36)
	var deck := Rect2(BRIDGE.x, DECK.x, BRIDGE.y - BRIDGE.x, DECK.y - DECK.x)
	# The deck's side, dropping into the cutting.
	b.box(Rect2(deck.position.x, deck.end.y, deck.size.x, 16.0), stone.darkened(0.45), Shade.SLAB)
	b.box(deck, stone.darkened(0.12), Shade.SLAB)
	# Big flagstones, staggered, each a little different.
	var row := 0
	var y := deck.position.y + 4.0
	while y < deck.end.y - 6.0:
		var x := BRIDGE.x + (24.0 if row % 2 == 1 else 0.0)
		var k := 0
		while x < BRIDGE.y:
			var w := minf(48.0, BRIDGE.y - x)
			var tone := stone.lightened(0.05 * _rnd(row * 31 + k)) if _rnd(row * 17 + k) > 0.5 else stone.darkened(0.06 * _rnd(row * 13 + k))
			b.rect(Rect2(x + 1.0, y + 1.0, w - 2.0, 24.0), tone)
			b.rect(Rect2(x + 1.0, y + 1.0, w - 2.0, 1.2), Color(1, 1, 1, 0.05))
			x += 48.0
			k += 1
		y += 26.0
		row += 1
	# The parapets: a stone rail on balusters along each side, a pier at each end.
	for side in [0, 1]:
		var py := DECK.x if side == 0 else DECK.y - 4.0
		b.box(Rect2(BRIDGE.x, py - 2.0, BRIDGE.y - BRIDGE.x, 6.0), stone.darkened(0.2))
		var x2 := BRIDGE.x + 8.0
		while x2 < BRIDGE.y - 6.0:
			b.box(Rect2(x2, py - 14.0, 5.0, 13.0), stone.lightened(0.04), Shade.SLAB)
			x2 += 13.0
		b.box(Rect2(BRIDGE.x - 2.0, py - 20.0, BRIDGE.y - BRIDGE.x + 4.0, 6.0), stone.lightened(0.1), Shade.SLAB)
	var ax := BRIDGE.x - 70.0
	while ax < BRIDGE.x:
		var bd := band(ax)
		b.box(Rect2(ax, bd.x - 16.0, 10.0, 12.0), stone.lightened(0.04), Shade.SLAB)
		b.box(Rect2(ax, bd.y - 6.0, 10.0, 12.0), stone.lightened(0.04), Shade.SLAB)
		ax += 10.0
	for px in [BRIDGE.x - 6.0, BRIDGE.y - 10.0]:
		for py2 in [DECK.x - 30.0, DECK.y - 26.0]:
			b.box(Rect2(px, py2, 16.0, 30.0), stone.lightened(0.08), Shade.SLAB)
			b.box(Rect2(px - 2.0, py2 - 4.0, 20.0, 5.0), stone.lightened(0.14), Shade.SLAB)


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
		var sec := String(section_at(x)[2])
		if x >= BRIDGE.x - 6.0 and x < BRIDGE.y + 6.0:
			x += 40.0
			continue
		var by := band(x).y + 6.0
		if sec == "alley":
			# The far side of the alley: roofs seen from above.
			var roof: Color = _dusk(_st["roof"], 0.5).darkened(0.12 * float(int(x / 80.0) % 2))
			b.box(Rect2(x, by, 40.0, 250.0 - by), roof, Shade.SLAB)
			b.rect(Rect2(x, by, 40.0, 4.0), roof.darkened(0.45))  # (the eaves)
			for k in 9:
				b.rect(Rect2(x, by + 8.0 + k * 9.0, 40.0, 1.2), Color(roof.darkened(0.45), 0.7))
			if int(x / 40.0) % 2 == 0:
				b.rect(Rect2(x + 39.0, by, 1.6, 250.0 - by), Color(0, 0, 0, 0.4))
			if int(x / 40.0) % 3 == 1:
				b.box(Rect2(x + 14.0, by + 30.0, 12.0, 12.0), roof.darkened(0.3), Shade.SLAB)  # (a chimney stack)
			x += 40.0
			continue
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
		# The marchers' banners and their marks glowing over the crowd.
		for f in _folk:
			if String(f["kind"]) != "marcher":
				continue
			var mp := Vector2(float(f["x"]), float(f["y"]))
			if mp.x < seen.x - 40.0 or mp.x > seen.y + 40.0:
				continue
			var mc: Color = f["mark"]
			var see := 1.0 if up or told[3] else 0.55
			Art.light(b, mp + Vector2(0, -8), Vector2(18, 18), Color(mc, 0.35 * see * (0.8 + 0.2 * sin(clock * 3.0 + mp.x))))
			b.circle(mp + Vector2(-4, -6), 2.0, Color(mc.lightened(0.4), 0.9 * see), 8)
			if int(f["a"]) % 148 < 74:
				var top := mp + Vector2(10, -64)
				b.bar(mp + Vector2(10, 2), top, Color(0.3, 0.22, 0.14), 2.2)
				var sway := sin(clock * 2.0 + mp.x * 0.02) * 2.0
				b.fill(PackedVector2Array([top, top + Vector2(22 + sway, 3), top + Vector2(20 + sway, 22), top + Vector2(0, 20)]), _dusk(_st["banner"], 0.05), Shade.CLOTH)
				b.circle(top + Vector2(10 + sway * 0.5, 11), 3.0, Art.GILT, 10)
	# The fallen beam across the alley: one end high on the wall, the other
	# on the rubble, low enough that only a roll gets under it.
	if seen.y > BEAM.position.x - 60.0 and seen.x < BEAM.end.x + 60.0:
		var wood := Art.OAK.darkened(0.3)
		var a := Vector2(BEAM.position.x + 4.0, BEAM.position.y - 36.0)
		var e := Vector2(BEAM.end.x - 2.0, BEAM.end.y - 16.0)
		b.bar(a, e, wood.darkened(0.25), 22.0, Shade.WOOD)
		b.bar(a, e, wood, 18.0, Shade.WOOD)
		var along := (e - a).normalized()
		var side := along.orthogonal()
		for k in 5:
			var at := a.lerp(e, 0.1 + k * 0.2)
			b.line(at - side * 8.0 + along * 3.0, at + side * 8.0 + along * 3.0, Color(wood.darkened(0.45), 0.7), 1.0)
		for k in 2:
			var at2 := a.lerp(e, 0.3 + k * 0.4)
			b.line(at2 - side * 10.0, at2 + side * 10.0, Color(0.12, 0.11, 0.13), 3.0)  # (iron straps)
		b.oval(e, Vector2(9, 6), along.angle() + PI * 0.5, wood.lightened(0.12), Shade.WOOD)
		b.oval(e, Vector2(5, 3), along.angle() + PI * 0.5, wood.darkened(0.1), Shade.WOOD)
		if mode == "walk" and not rolled and pos.x >= ROLL_FROM:
			var pulse := 0.5 + 0.5 * sin(clock * 5.0)
			var o := side * 13.0
			b.polyline(PackedVector2Array([a - o, e - o, e + o, a + o, a - o]), Color(UI.GILT_HI, 0.35 + 0.4 * pulse), 2.0)
	# Washing strung high across the alley.
	if seen.y > ALLEY.x and seen.x < ALLEY.y:
		for k in 3:
			var wx := ALLEY.x + 60.0 + k * 150.0
			var pa2 := Vector2(wx, -40.0)
			var pb2 := Vector2(wx + 40.0, 40.0)
			b.line(pa2, pb2, Color(0.1, 0.09, 0.1), 1.0)
			for j in 4:
				var at2 := pa2.lerp(pb2, (j + 0.5) / 4.0)
				b.fill(PackedVector2Array([at2, at2 + Vector2(8, 0), at2 + Vector2(8, 10 + sin(clock * 2.0 + j) * 1.5), at2 + Vector2(0, 10)]), _dusk([Color(0.8, 0.76, 0.66), Color(_st["banner"]), Color(0.5, 0.52, 0.6)][(j + k) % 3], 0.4), Shade.CLOTH)
	# Steam billowing up over the bridge's parapets as the Turning runs under.
	for p in _puffs:
		if not bool(p[3]):
			continue
		var age := float(p[1])
		b.soft(p[0] + Vector2(sin(age * 3.0 + p[0].x) * 8.0, -age * 26.0), Vector2(18, 16) * (0.7 + age), Color(0.8, 0.78, 0.84, 0.32 * (1.0 - age / 1.6)))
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
	if main != null and is_instance_valid(main) and main.has_method("sfx"):
		main.sfx(sound, pitch, vol, variance)
