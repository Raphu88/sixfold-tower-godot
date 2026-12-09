extends Node2D
## A TOWER'S OWN FLOOR: the base every tower's floor script extends
## (scripts/world/towers/<tower>_floor.gd, named as the tower's "module" in
## floor_styles.gd). Each hook below does nothing here (clear, is_void and
## draw_cover do only the shared part: the props layer, the ways down, the
## `covers`); a tower overrides the ones it needs. The README's "content
## contract" lists them too.
## Below the hooks: what every tower shares (the world helpers it preloads,
## the props layer its hand-built rooms are drawn on, the ways down, and the
## steps of furnishing a hand-built room: _read_marks, _post_creatures).
##
## PLANNING (static: floors.gd, rooms.gd, objectives.gd, scenarios.gd call
## them on the script while a floor is planned):
##   carve(shape, size) -> rows           a room shape of the tower's own
##                                        (floor_styles.gd SHAPE_MODULES)
##   shape_corridors(infos, links, corridors, walk) -> Array
##                                        the corridors' walkable rects (one
##                                        straight rect per link comes in);
##                                        may set link["tiles"], ["path"]
##   shape_plan(plan, infos, links, floor_num, tower)
##                                        the tower's ground over the finished
##                                        plan; set plan["ok"] = false to have
##                                        the floor planned again. It writes:
##     plan["tower_floor"] = {"module": <this script's path>, ...}
##                                        (main.gd makes the node from it)
##     plan["impassable"]  [Rect2]        ground nobody walks (reach.gd and the
##                                        traps treat it as rock)
##     plan["gates"]       [{tiles, lock_id, opens: {any|all: [tiles]}}]
##                                        ground shut until what opens it is
##                                        reached (a moat, a gap, a sunken
##                                        room, a raised bridge): reach.gd
##                                        counts each as a locked door
##   place_task(kind, spec, infos, cands, dist, monsters, floor_num, cell)
##                                        the pieces of the tower's own task
##                                        kind (objectives.gd "module"); here:
##                                        spread over `cands` the plain way
##   scenario_plan(kind, info, gates, floor_num, cell) -> {}
##                                        the tower's own scenario's marks
##                                        (scenarios.gd "module"); {} = won't fit
##
## IN PLAY (the node: main.tower_floor, made fresh each floor, `main` set):
##   setup(plan) / clear()                built / taken down
##   blocks_walking(tile) -> bool         main.is_solid also says yes here
##   slow_at(pos) -> float                walking speed share (1 = normal)
##   wet(pos) -> bool                     shallow water (main.in_water)
##   sight_k() -> float                   how far monsters see you, a share
##   is_void(pos) -> bool                 an open drop (the bot keeps off)
##   sight_open() -> PackedByteArray      per grid tile, 1 where the eye sees
##                                        across rock (an abyss): fog.gd; empty
##                                        for none (read as each floor starts)
##   paint_layout(room_view, batch) -> bool
##                                        draws the floor's walls, rock, cover
##                                        and door posts itself (true), or
##                                        leaves them to room.gd (false)
##   draw_cover(room_view, batch, block) -> bool
##                                        a low wall (a "#" block in a room)
##                                        drawn by the tower itself (true:
##                                        the Kraken's ship's timbers), or as
##                                        stone by room.gd (false)
##   sky_tiles() -> {Vector2i: true}     rock the tower draws as open sky
##                                        (the Gryphon's air): no wall is
##                                        raised there, and the tops of the
##                                        walls beside it are drawn over it
##                                        (depth.gd)
##   holes_open_to_rock() -> bool         true where the floor's rock is open
##                                        air (an abyss): a chasm beside it
##                                        gets no shaft wall there (holes.gd)
##   reach_live(solid, size, doors, opens)
##                                        the live floor's ground and gates
##                                        for reach.gd's safety net
##   open_gates()                         the dev tool's Open all doors
##   strike(from, dir, reach, arc)        every melee swing
##   blast(pos, r)                        a burst of fire (main.fields.explode: bombs,
##                                        exploding spells)
##   task_tick(ob, delta, p, hurt) / task_strike(ob, from, dir, reach, arc)
##                                        the tower's own task kind
##   scenario_begin(s, host) / scenario_tick(s, delta, p, host) (calls
##   host._finish) / scenario_title(s) / scenario_status(s)
##                                        the tower's own scenario
## THE FLOOR BOT (tests/floor_bot_driver.gd):
##   bot_step(bot) -> {}                  a step before anything else (a crank)
##   bot_task(bot) -> {}                  the tower's own task's next step
##   bot_grid(astar, bot)                 costs and walls on the bot's grid
##   bot_avoid() -> [tiles]               tiles never to step on
##   bot_steer(pos, d) -> Vector2         the stick, adjusted (the wind)

const Objectives := preload("res://scripts/climb/objectives.gd")
const Grid := preload("res://scripts/world/towers/water_wind_grid.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Floors := preload("res://scripts/world/floors.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Scenarios := preload("res://scripts/world/scenarios.gd")
const WaysDown := preload("res://scripts/world/ways_down.gd")
const ORIGIN := Vector2(80, 100)  # (floors.gd ORIGIN)
const CELL := 40.0  # (floors.gd CELL)

var main  # the game (set by main.gd)
var props_layer: Node2D  # the rooms' props, drawn once into the room's look (room.gd: _add_props_layer)
var props: Array = []  # {kind, pos, tile, room}: what the hand-built rooms are furnished with
var posts: Array = []  # the rooms' pillars with a look of their own: {pos, r, look}
var covers := {}  # tile -> a low wall's kind, drawn by the props layer (draw_cover)
var lights: Array = []  # the floor's own lights (main.lighting ids)
var ways = null  # the floor's ways down (ways_down.gd): whirlpools, a slag chute, sinkholes, a root hollow
var redraw_t := 0.0  # until the node is drawn again (_redraw_due)


static func carve(_shape: String, size: Vector2i) -> Array:
	var rows: Array = []
	for y in size.y:
		rows.append(".".repeat(size.x))
	return rows


static func shape_corridors(_infos: Array, _links: Array, corridors: Array, _walk: Array) -> Array:
	return corridors


static func shape_plan(_plan: Dictionary, _infos: Array, _links: Array, _floor_num: int, _tower: Dictionary) -> void:
	pass


static func place_task(kind: String, spec: Dictionary, infos: Array, cands: Array, dist: Array, monsters: Array, floor_num: int, _cell: float) -> Dictionary:
	return Objectives.place_spread(kind, spec, infos, cands, dist, monsters, floor_num)


static func scenario_plan(_kind: String, _info: Dictionary, _gates: Array, _floor_num: int, _cell: float) -> Dictionary:
	return {}


func setup(_plan: Dictionary) -> void:
	pass


func clear() -> void:
	_free_props_layer()


func blocks_walking(_t: Vector2i) -> bool:
	return false


func slow_at(_pos: Vector2) -> float:
	return 1.0


func wet(_pos: Vector2) -> bool:
	return false


func sight_k() -> float:
	return 1.0


## (here: a way down's open eye, ways_down.gd)
func is_void(pos: Vector2) -> bool:
	return ways != null and is_instance_valid(ways) and ways.is_void(pos)


func sight_open() -> PackedByteArray:
	return PackedByteArray()


func paint_layout(_room_view, _batch) -> bool:
	return false


## (here: a low wall whose every tile is one of `covers`)
func draw_cover(_room_view, _batch, block: Rect2) -> bool:
	return Grid.covered(covers, block)


func sky_tiles() -> Dictionary:
	return {}


func holes_open_to_rock() -> bool:
	return false


func reach_live(_solid: PackedByteArray, _size: Vector2i, _doors: Array, _opens: Dictionary) -> void:
	pass


func open_gates() -> void:
	pass


func strike(_from: Vector2, _dir: Vector2, _reach: float, _arc_deg: float) -> void:
	pass


func blast(_pos: Vector2, _r: float) -> void:
	pass


func task_tick(_ob, _delta: float, _p, _hurt: bool) -> void:
	pass


func task_strike(_ob, _from: Vector2, _dir: Vector2, _reach: float, _arc_deg: float) -> void:
	pass


func scenario_begin(_s: Dictionary, _host) -> void:
	pass


func scenario_tick(s: Dictionary, _delta: float, _p, host) -> void:
	host._finish(s, "none")


func scenario_title(_s: Dictionary) -> String:
	return ""


func scenario_status(_s: Dictionary) -> Dictionary:
	return {}


func bot_step(_bot) -> Dictionary:
	return {}


func bot_task(_bot) -> Dictionary:
	return {}


func bot_grid(_astar: AStarGrid2D, _bot) -> void:
	pass


func bot_avoid() -> Array:
	return []


func bot_steer(_pos: Vector2, d: Vector2) -> Vector2:
	return d


# --- What every tower shares --------------------------------------------

func _exit_tree() -> void:
	_free_props_layer()


## A tile's middle (world px).
static func _world(t: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(t) + Vector2(0.5, 0.5)) * CELL


## A tile's square (world px).
static func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(t) * CELL, Vector2(CELL, CELL))


## A world point's tile.
static func grid_tile(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor((pos.x - ORIGIN.x) / CELL)), int(floor((pos.y - ORIGIN.y) / CELL)))


## A steady 0..1 per tile (a prop's sway, a stone's shade): the same each time.
static func _hash(tt: Vector2i) -> float:
	return fmod(abs(sin(float(tt.x) * 12.9898 + float(tt.y) * 78.233)) * 43758.5453, 1.0)


## A by-floor table's value: rows of [up to this floor, value], the last row
## for every floor above.
static func step_for(table: Array, floor_num: int) -> int:
	for row in table:
		if floor_num <= int(row[0]):
			return int(row[1])
	return int(table[-1][1])


## True once every `every` seconds (the node's own drawing: its _process or
## _physics_process asks each tick).
func _redraw_due(delta: float, every: float = 1.0 / 30.0) -> bool:
	redraw_t -= delta
	if redraw_t > 0.0:
		return false
	redraw_t = every
	return true


# THE HAND-BUILT ROOMS (<tower>_rooms.gd marks, on each placed room's info:
# tower_rooms.gd). A tower's _furnish reads them while the floor is planned
# and writes what it found into plan["tower_floor"]; its _setup_props shows
# them in play.

## The marks of every hand-built room, room by room, for _furnish:
##   "props"  [{kind, tile, room}]      each of `prop_kinds`' marks (the props layer draws them)
##   "covers" {tile: kind}              each of `cover_kinds`' marks (low walls it draws)
##   "looks"  {tile: look}              each of `look_kinds`' marks (a pillar's own look)
##   "spots"  [[tile, room, creature]]  each of `spot_kinds`' marks (mark -> creature), only
##                                      from the floor the creature comes up on (floors.gd MONSTERS)
static func _read_marks(infos: Array, floor_num: int, prop_kinds: Array, cover_kinds: Array = [], look_kinds: Array = [], spot_kinds: Dictionary = {}) -> Dictionary:
	var props_: Array = []
	var covers_ := {}
	var looks := {}
	var spots: Array = []
	for i in infos.size():
		var info: Dictionary = infos[i]
		if not info.has("hand"):
			continue
		var marks: Dictionary = info.get("marks", {})
		for kind in prop_kinds:
			for tt in marks.get(kind, []):
				props_.append({"kind": kind, "tile": tt, "room": i})
		for kind in cover_kinds:
			for tt in marks.get(kind, []):
				covers_[tt] = kind
		for look in look_kinds:
			for tt in marks.get(look, []):
				looks[tt] = look
		for sk in spot_kinds:
			for tt in marks.get(sk, []):
				spots.append([tt, i, spot_kinds[sk]])
	var Fl = Floors
	spots = spots.filter(func(s): return floor_num >= int(Fl.MONSTERS[s[2]]["from"]))
	return {"props": props_, "covers": covers_, "looks": looks, "spots": spots}


## Each pillar standing on one of `looks`' tiles takes that look (drawn by
## the tower, not as a plain column: room.gd) and the size `radii` gives it.
static func _set_looks(plan: Dictionary, looks: Dictionary, radii: Dictionary = {}) -> void:
	if looks.is_empty():
		return
	for pl in plan["pillars"]:
		var tt := grid_tile(pl["pos"])
		if looks.has(tt):
			pl["look"] = looks[tt]
			if radii.has(looks[tt]):
				pl["r"] = float(radii[looks[tt]])


## The monsters that stay where the planner put them: those carrying a key.
static func _key_carriers(plan: Dictionary) -> Dictionary:
	var carriers := {}
	for d in plan.get("doors", []):
		if d.has("lock_carrier"):
			carriers[int(d["lock_carrier"])] = true
	for l in plan.get("locks", []):
		if l.has("carrier"):
			carriers[int(l["carrier"])] = true
	return carriers


## A monster of each spot's room moves onto the spot and becomes its
## creature (spots: [tile, room, creature], from _read_marks), the nearest
## first; never one carrying a key, one guarding the floor's task, or one of
## `keep`'s kinds. Returns the monsters moved (index -> true).
static func _post_creatures(plan: Dictionary, infos: Array, spots: Array, keep: Array) -> Dictionary:
	var moved := {}
	if spots.is_empty():
		return moved
	var carriers := _key_carriers(plan)
	var task: Array = Objectives.targets(plan.get("objective", {}))
	for mi in plan["monsters"].size():
		if task.any(func(x): return Vector2(x).distance_to(plan["monsters"][mi][1]) < CELL * 2.5):
			carriers[mi] = true  # (a task's own guards stay by it)
	for st in spots:
		var rect: Rect2 = infos[int(st[1])]["rect"]
		var at := _world(st[0])
		var best := -1
		for mi in plan["monsters"].size():
			var m: Array = plan["monsters"][mi]
			if moved.has(mi) or carriers.has(mi) or not rect.has_point(m[1]) or String(m[0]) in keep:
				continue
			if best < 0 or Vector2(m[1]).distance_to(at) < Vector2(plan["monsters"][best][1]).distance_to(at):
				best = mi
		if best >= 0:
			plan["monsters"][best][0] = st[2]
			plan["monsters"][best][1] = at
			moved[best] = true
	return moved


## The props a plan lists ({kind, tile, room}), each with its spot (pos).
static func _placed(list: Array) -> Array:
	var out: Array = []
	for pr in list:
		var q: Dictionary = pr.duplicate()
		q["pos"] = _world(pr["tile"])
		out.append(q)
	return out


## The props layer: a node drawn once into the room's look (room.gd), at
## `at` among its children (0: over the floor, under pillars and torches),
## drawing _draw_props.
func _add_props_layer(at: int = 0) -> void:
	props_layer = Node2D.new()
	props_layer.draw.connect(_draw_props)
	if main.room_view != null:
		main.room_view.add_child(props_layer)
		main.room_view.move_child(props_layer, at)
	else:
		add_child(props_layer)
	props_layer.queue_redraw()


func _free_props_layer() -> void:
	if props_layer != null and is_instance_valid(props_layer):
		props_layer.queue_free()
	props_layer = null


## The tower's props, posts and low walls (each tower draws its own).
func _draw_props() -> void:
	pass
