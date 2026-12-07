extends "res://scripts/towers/tower_floor.gd"
## The Kraken's tower: flooded floors (floor_styles.gd "module").
##
## LAYOUT: every room is hand-built (scripts/towers/kraken_rooms.gd, placed
## by scripts/tower_rooms.gd: the floor's layout stays random), with
## corridors that wind and twist between them (shape_corridors: a 2-tile
## passage that wanders up to WATER "meander" tiles sideways). The rooms'
## marks become the water (below), the props (barnacled posts, crates, ship's
## timbers, kelp, nets, shells, coral, anchors, lanterns: the props layer)
## and the ambience (kelp swaying, lantern light, drips from the ceiling).
##
## THE WATER: every floor is cut into BASINS, each with a water level from 0
## (dry) to 1 (brim-full) drawn in code (a level line on the north wall, a
## tide mark where it last reached, ripples):
##   tide    the corridors, the rooms built to flood ("tide": "room") and
##           a room's marked shallows ("~"): the water rises and drains on
##           its own cycle, never deeper than shallow. The rooms' cycles are
##           offset along the floor, so the tide seems to roll room to room.
##   flood   a loop corridor (a second way round) that floods deep at high
##           tide: can't be waded then (rising water sweeps you out).
##   pool    a room's deep water ("D", "F"): never waded; deepfins live in it.
##   sunken  a room's sunken floor ("S", "H": its strongbox on the bottom),
##           deep until the room's SLUICE WHEEL ("W") is turned (stand at
##           the wheel).
##   moat    the floor's task "sluices" (objectives.gd): the passage into the
##           stair room is flooded deep; each wheel turned lowers it a step.
## Shallow water (level WATER "shallow" and up) slows walking and soaks foes
## (main.gd in_water / water_slow); deep water (WATER "deep" and up) can't
## be crossed on foot (a body on layer 32 that the climber and walking
## monsters collide with; swimmers pass). Pools and flooding corridors never
## cut anything off (water_wind_grid.gd), so they only ever close a second
## way; a sunken room and the moat are locks (reach.gd "gates") whose
## openers are their wheels.
##
## The creature: the deepfin (deepfin.gd) swims in deep water and lunges out.
## The scenario: the Filling Room (scenarios.gd "flood"): the water comes in
## while foes come for you; turn the drain wheel at the far end in time.

const Grid := preload("res://scripts/towers/water_wind_grid.gd")
const Palette := preload("res://scripts/palette.gd")
const Enemy := preload("res://scripts/enemy.gd")
const WaysDown := preload("res://scripts/ways_down.gd")
const Draw := preload("res://scripts/draw_util.gd")
const ORIGIN := Vector2(80, 100)  # (floors.gd ORIGIN)
const CELL := 40.0  # (floors.gd CELL)
const PATH := "res://scripts/towers/kraken_floor.gd"
const DEEP_LAYER := 32  # (player.gd and enemy.gd collide with it; SWIMMERS don't)

## The water's numbers (the Data editor's "Floors" numbers).
##   shallow / deep   the levels from which water slows you / stops you
##   tide_period      seconds for a tide to rise and fall [least, most]
##   tide_high        how high a room's tide comes [least, most] (shallow)
##   tide_lag         seconds the tide lags from one room to the next
##   flood_chance     how often a loop corridor floods deep at high tide
##   flood_high/low   a flooding corridor's tide
##   drain            share of the way a level moves a second toward a new one
##   spill            how high a sunken room's water lifts the wheel's room
##   spill_time       ...and for how long
##   sweep            how hard rising deep water shoves you out (px/s)
##   meander          how far a winding corridor wanders sideways (tiles)
##   wind_chance      how often a long enough corridor winds
##   moat_low         the moat's level once every wheel is turned (wadeable)
static var WATER := {
	"shallow": 0.18, "deep": 0.62,
	"tide_period": [18.0, 30.0], "tide_high": [0.34, 0.5], "tide_lag": 2.2,
	"flood_chance": 0.75, "flood_high": 0.95, "flood_low": 0.08,
	"drain": 0.55, "spill": 0.55, "spill_time": 14.0,
	"sweep": 260.0, "meander": 3, "wind_chance": 0.9, "moat_low": 0.3,
	"wheel_time": 1.6, "wheel_reach": 52.0,
}
## The props a room's map can hold that are drawn on the floor
## (kraken_rooms.gd LEGEND; posts, crates and timbers are solid and drawn too).
const PROPS := ["kelp", "net", "shells", "anchor", "coral", "lantern"]
## The words (the Data editor's "Floors" words).
static var TEXT := {
	"wheel": "Sluice wheel",
	"turning": "Turning the wheel...",
	"drains": "The water drains away",
	"spills": "The water rushes in here",
	"swept": "Swept back by the water",
	"moat": "The stairwell drains a little",
	"moat_done": "The stairwell is drained",
	"sunken": "A sunken room: its wheel is near",
}
## How the water looks.
static var LOOK := {
	"water": Color(0.16, 0.38, 0.5), "deep": Color(0.04, 0.14, 0.22), "rim": Color(0.62, 0.88, 0.95),
	"sheen": Color(0.3, 0.5, 0.55), "salt": Color(0.86, 0.9, 0.84), "wheel": Color(0.5, 0.38, 0.24), "iron": Color(0.36, 0.4, 0.44),
	# the props (the props layer and the ambience)
	"kelp": Color(0.24, 0.42, 0.24), "net": Color(0.62, 0.56, 0.42), "cork": Color(0.72, 0.5, 0.3), "shell": Color(0.9, 0.8, 0.72),
	"coral": Color(0.86, 0.42, 0.38), "rust": Color(0.46, 0.3, 0.22), "timber": Color(0.36, 0.25, 0.16), "crate": Color(0.56, 0.4, 0.24),
	"post": Color(0.42, 0.38, 0.33), "barnacle": Color(0.82, 0.8, 0.72), "weed": Color(0.26, 0.4, 0.28), "lamp": Color(1.0, 0.78, 0.42),
}
## The lanterns' light (main.lighting): how far, how strong.
static var LANTERN := {"reach": 170.0, "strength": 0.55, "glow": 0.15}

# (main: the game, set by main.gd: tower_floor.gd)
var plan := {}
var basins: Array = []
var tile_basin := {}  # Vector2i -> basin index
var valves: Array = []  # sunken rooms' wheels: {pos, basin, room, t, done}
var t := 0.0
var redraw_t := 0.0
var scn_basin := -1  # the Filling Room's water while it runs
var ways = null  # its whirlpools (ways_down.gd)


# --- planning (floors.gd) ------------------------------------------------------------

## Corridors that wind: each long enough corridor wanders sideways and back
## (2 tiles wide, 3 at a bend), in rock nothing else uses. `corridors` are
## the straight rects (one per link, in order); returns what replaces them.
## Each link gets "tiles" (its floor) and "path" (the line down its middle).
static func shape_corridors(infos: Array, links: Array, corridors: Array, walk: Array) -> Array:
	var occ := {}
	for r in walk:
		for tt in Grid.tiles_of(r):
			occ[tt] = true
	for r in corridors:
		for tt in Grid.tiles_of(r):
			occ[tt] = true
	var out: Array = []
	for li in links.size():
		var link: Dictionary = links[li]["link"]
		var cg := Grid.corridor(link, infos, int(links[li]["c"]))
		var own := {}
		for tt in Grid.tiles_of_i(link["corridor"]):
			own[tt] = true
		var tiles: Array = own.keys()
		var offs: Array = []
		var n: int = cg["len"]
		if n >= 5 and randf() < float(WATER["wind_chance"]):
			for attempt in 5:
				var amp := randi_range(2, int(WATER["meander"])) * (1 if randf() < 0.5 else -1)
				var wave := randf() < 0.45
				var o: Array = []
				for i in n:
					var u := float(i - 1) / float(n - 3)
					o.append(0 if i <= 1 or i == n - 1 else int(round(amp * (sin(TAU * u) * 0.8 if wave else sin(PI * u)))))
				for i in range(1, n):
					o[i] = clampi(o[i], o[i - 1] - 1, o[i - 1] + 1)
				o[n - 1] = 0
				for i in range(n - 2, -1, -1):
					o[i] = clampi(o[i], o[i + 1] - 1, o[i + 1] + 1)
				o[1] = 0
				var mine := {}
				var ok := true
				for i in n:
					# Each row across spans its own offset and the next one's
					# (a bend is 3 wide); both end rows stay as they were.
					var nxt: int = o[i + 1] if i < n - 1 else o[i]
					var a: int = mini(o[i], nxt)
					var b: int = maxi(o[i], nxt)
					for j in range(a, b + 2):
						var lat: int = int(cg["lat"]) + j
						var tt := Grid.at(cg, i, lat)
						mine[tt] = true
						if not own.has(tt) and (lat < int(cg["lo"]) or lat > int(cg["hi"]) or not Grid.clear_beside(tt, occ, own)):
							ok = false
				if ok and o.any(func(v): return v != 0):
					tiles = mine.keys()
					offs = o
					break
		for tt in tiles:
			occ[tt] = true
		if offs.is_empty():
			offs.resize(n)
			offs.fill(0)
		var path := PackedVector2Array()
		for i in n:
			path.append(Grid.centre(Grid.at(cg, i, int(cg["lat"]) + int(offs[i]))) + (Vector2(0, CELL * 0.5) if cg["ew"] else Vector2(CELL * 0.5, 0)))
		link["tiles"] = tiles
		link["path"] = _smooth(path)
		link["offs"] = offs
		link["wound"] = offs.any(func(v): return v != 0)
		STATS["corridors"] += 1
		STATS["long"] += 1 if n >= 5 else 0
		STATS["wound"] += 1 if link["wound"] else 0
		out.append_array(Grid.merge(tiles))
	return out


## A line's corners rounded off (two passes of corner cutting), its ends kept.
static func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	var out := p
	for pass_ in 2:
		if out.size() < 3:
			return out
		var q := PackedVector2Array([out[0]])
		for i in out.size() - 1:
			q.append(out[i].lerp(out[i + 1], 0.25))
			q.append(out[i].lerp(out[i + 1], 0.75))
		q.append(out[out.size() - 1])
		out = q
	return out


## Corridors shaped so far (the tests read it): all, long enough to wind, wound.
static var STATS := {"corridors": 0, "long": 0, "wound": 0}


## The water, laid over a planned floor (see the top). Sets plan["ok"] false
## when the floor's task can't be built (then the floor is planned again).
static func shape_plan(plan: Dictionary, infos: Array, links: Array, floor_num: int, _tower: Dictionary) -> void:
	var W := WATER
	var g := Grid.grid(plan)
	var start := Grid.tile(plan["start"])
	var base := Grid.walks(g, start, plan)
	var prot := Grid.protected(plan, infos)
	var used := {}
	var basins: Array = []
	var no_foot := {}
	var locks: Array = []
	var valves: Array = []
	var obj: Dictionary = plan.get("objective", {})
	var stair_i := -1
	for i in infos.size():
		if infos[i]["role"] == "stair":
			stair_i = i
	# The stair's own corridor, flooded (the task "sluices").
	if String(obj.get("kind", "")) == "sluices":
		var moat: Array = []
		var mpath := PackedVector2Array()
		for l in links:
			if int(l["c"]) == stair_i and not l.has("kind"):
				moat = _interior(l["link"], infos, stair_i)
				mpath = _inner_path(l["link"])
		if moat.size() < 6:
			plan["ok"] = false
			return
		var opens: Array = []
		for pc in obj["pieces"]:
			var pt := Grid.tile(pc["pos"])
			opens.append_array([pt, pt + Vector2i.RIGHT, pt + Vector2i.LEFT, pt + Vector2i.DOWN, pt + Vector2i.UP])
		# The moat must really shut the stair room off (the task opens it).
		var mblock := {}
		for tt in moat:
			mblock[tt] = true
		var mw := Grid.walk(g, start, mblock)
		var st := Grid.tile(plan["stair"])
		if mw[st.y * int(g["size"].x) + st.x] == 1:
			plan["ok"] = false
			return
		# ...and every wheel must be on this side of it.
		for pc in obj["pieces"]:
			if not load("res://scripts/reach.gd").near_reached(mw, g["size"], pc["pos"]):
				plan["ok"] = false
				return
		locks.append({"lock_id": 900, "tiles": moat, "opens": {"all": opens}})
		basins.append({"kind": "moat", "tiles": moat, "room": stair_i, "shape": "channel", "path": mpath, "level": 0.92})
		for tt in moat:
			used[tt] = true
	# The rooms' own water, as each room was built (kraken_rooms.gd): deep
	# pools (each stretch of deep water its own, never cutting anything off:
	# the maps keep a dry way round), a sunken floor and its wheel. Water
	# that can't be deep here (it would cut something off, or lies where the
	# floor needs dry ground) is shallow instead: `left`, per room.
	var dry := _keep_dry(plan)
	var left := {}  # room -> tiles of shallows (the "~" marks, and water that couldn't be deep)
	var props: Array = []  # {kind, tile, room}
	var timbers := {}
	var crates := {}
	var lanterns: Array = []
	var deep_rooms: Array = []
	var fins: Array = []  # [tile, room]
	for i in infos.size():
		var info: Dictionary = infos[i]
		var marks: Dictionary = info.get("marks", {})
		left[i] = marks.get("shallow", []).duplicate()
		# A sunken floor: deep until its wheel is turned (a lock: reach.gd "gates").
		var sunk: Array = marks.get("sunken", []).filter(func(x): return not used.has(x))
		var wheels: Array = marks.get("wheel", [])
		if not sunk.is_empty():
			var sblock := {}
			for tt in sunk:
				sblock[tt] = true
			if wheels.is_empty() or sunk.size() < 4 or Grid.cuts_adding(g, start, base, sblock, sunk):
				left[i].append_array(sunk)
			else:
				var vt: Vector2i = wheels[0]
				var bi := basins.size()
				basins.append({"kind": "sunken", "tiles": sunk, "room": i, "shape": "blob", "c": info["rect"].get_center(),
					"rx": info["rect"].size.x * 0.5, "ry": info["rect"].size.y * 0.5, "level": 0.9})
				valves.append({"pos": Grid.centre(vt), "basin": bi, "room": i})
				locks.append({"lock_id": 901 + i, "tiles": sunk, "opens": {"any": [vt, vt + Vector2i.RIGHT, vt + Vector2i.LEFT, vt + Vector2i.DOWN, vt + Vector2i.UP]}})
				plan["keep"].append(Grid.centre(vt))
				for tt in sunk:
					used[tt] = true
				if not i in deep_rooms:
					deep_rooms.append(i)
		# Deep pools.
		var deep: Array = marks.get("deep", []).filter(func(x): return not used.has(x))
		for comp in _components(deep):
			var block := no_foot.duplicate()
			var ok_deep := true
			for tt in comp:
				block[tt] = true
				ok_deep = ok_deep and not dry.has(tt)
			if not ok_deep or Grid.cuts_adding(g, start, base, block, comp):
				left[i].append_array(comp)
				continue
			basins.append({"kind": "pool", "tiles": comp, "room": i, "shape": "blob", "c": info["rect"].get_center(),
				"rx": info["rect"].size.x * 0.5, "ry": info["rect"].size.y * 0.5, "level": 0.86})
			for tt in comp:
				used[tt] = true
				no_foot[tt] = true
			if not i in deep_rooms:
				deep_rooms.append(i)
		for tt in marks.get("fin", []):
			if no_foot.has(tt):
				fins.append([tt, i])
		# What the room is furnished with (drawn by the props layer, below).
		for kind in PROPS:
			for tt in marks.get(kind, []):
				props.append({"kind": kind, "tile": tt, "room": i})
		for tt in marks.get("timber", []):
			timbers[tt] = true
		for tt in marks.get("crate", []):
			crates[tt] = true
		for tt in marks.get("lantern", []):
			lanterns.append(Grid.centre(tt))
	# Loop corridors that flood deep at high tide.
	for l in links:
		if not l.has("kind") or randf() > float(W["flood_chance"]):
			continue
		var tiles: Array = _interior(l["link"], infos, int(l["c"])).filter(func(x): return not used.has(x) and not prot.has(x))
		if tiles.size() < 2:
			continue
		var block := no_foot.duplicate()
		for tt in tiles:
			block[tt] = true
		if Grid.cuts_adding(g, start, base, block, tiles):
			continue
		basins.append({"kind": "flood", "tiles": tiles, "room": -1, "shape": "channel", "path": _inner_path(l["link"]),
			"low": float(W["flood_low"]), "high": float(W["flood_high"]), "period": randf_range(W["tide_period"][0], W["tide_period"][1]), "phase": randf()})
		for tt in tiles:
			used[tt] = true
			no_foot[tt] = true
	# Tides: the rooms and corridors, shallow, lagging room to room. A room
	# built to flood ("tide": "room") floods across its whole floor; one with
	# marked shallows ("marked") only there; a dry room ("dry", every puzzle
	# hall: the ice slides, the plates weigh as they should) keeps only the
	# water that couldn't be deep.
	var dist: Array = load("res://scripts/objectives.gd")._graph_dist(_adj(links, infos.size()), 0)
	var period := randf_range(W["tide_period"][0], W["tide_period"][1])
	for i in infos.size():
		var info: Dictionary = infos[i]
		var how := String(info.get("tide", "room"))
		var tiles: Array = []
		var shape := "ellipse"
		if how == "room" and not (info["role"] == "gallery" and info.get("puzzle", "") != ""):
			tiles = Grid.room_tiles(info).filter(func(x): return not used.has(x))
		else:
			tiles = left[i].filter(func(x): return not used.has(x))
			shape = "blob"
		if tiles.is_empty():
			continue
		basins.append({"kind": "tide", "tiles": tiles, "room": i, "shape": shape, "c": info["rect"].get_center(),
			"rx": info["rect"].size.x * 0.5, "ry": info["rect"].size.y * 0.5, "low": 0.0, "high": randf_range(W["tide_high"][0], W["tide_high"][1]),
			"period": period, "phase": -float(dist[i]) * float(W["tide_lag"]) / period})
		for tt in tiles:
			used[tt] = true
	for l in links:
		var all_tiles: Array = l["link"].get("tiles", Grid.tiles_of_i(l["link"]["corridor"]))
		var tiles: Array = all_tiles.filter(func(x): return not used.has(x))
		if tiles.is_empty():
			continue
		var d := mini(int(dist[int(l["c"])]), int(dist[int(l["p"])]))
		basins.append({"kind": "tide", "tiles": tiles, "room": -1, "shape": "channel" if tiles.size() == all_tiles.size() else "tiles", "path": l["link"].get("path", PackedVector2Array()),
			"low": 0.0, "high": randf_range(W["tide_high"][0], W["tide_high"][1]), "period": period, "phase": -(float(d) + 0.5) * float(W["tide_lag"]) / period})
		for tt in tiles:
			used[tt] = true
	# Monsters in deep water swim: a room built with a deepfin in its water
	# ("F") sends one of its creatures there (from floor 2); a deepfin the
	# floor bought goes to the deep water, the waiting spots first; walkers
	# standing in it become swimmers; a deepfin with no deep water to live
	# in is a lurker.
	var deep_spots: Array = []
	for b in basins:
		if b["kind"] in ["pool", "flood", "sunken"]:
			for tt in b["tiles"]:
				if Grid.centre(tt).distance_to(plan["start"]) > CELL * 6.0:
					deep_spots.append(tt)
	deep_spots.shuffle()
	var deep_set := {}
	for b in basins:
		if b["kind"] != "tide":
			for tt in b["tiles"]:
				deep_set[tt] = true
	var carriers := {}  # (a monster that carries a key stays where the planner put it)
	for d in plan.get("doors", []) + plan.get("wings", []):
		if d.has("lock_carrier"):
			carriers[int(d["lock_carrier"])] = true
	for l in plan.get("locks", []):
		if l.has("carrier"):
			carriers[int(l["carrier"])] = true
	fins.shuffle()
	var fin_tiles: Array = fins.map(func(f): return f[0])
	for f in fins:
		deep_spots.erase(f[0])
	deep_spots = fin_tiles + deep_spots
	if floor_num >= 2:
		for f in fins:
			var r: Rect2 = infos[int(f[1])]["rect"]
			for mi in plan["monsters"].size():
				var m: Array = plan["monsters"][mi]
				if r.has_point(m[1]) and not carriers.has(mi) and not m[0] in ["deepfin", "lurker", "kraken"] and not deep_set.has(Grid.tile(m[1])):
					m[0] = "deepfin"
					m[1] = Grid.centre(f[0])
					deep_spots.erase(f[0])
					break
	for mi in plan["monsters"].size():
		var m: Array = plan["monsters"][mi]
		var mt := Grid.tile(m[1])
		if m[0] == "deepfin":
			if deep_set.has(mt):
				continue
			if deep_spots.is_empty() or carriers.has(mi):
				m[0] = "lurker"
			else:
				m[1] = Grid.centre(deep_spots.pop_front())
		elif deep_set.has(mt) and not m[0] in ["lurker", "kraken"]:
			m[0] = "deepfin" if floor_num >= 2 else "lurker"  # (deepfins swim from floor 2: floors.gd MONSTERS)
	# The rooms' pillars are barnacled posts or crates (drawn by the props layer).
	for pl in plan.get("pillars", []):
		var pt := Grid.tile(pl["pos"])
		for info in infos:
			if info.has("marks") and Rect2(info["rect"]).has_point(pl["pos"]):
				pl["look"] = "crate" if crates.has(pt) else "barnacle"
				break
	plan["water"] = {"basins": basins, "valves": valves}
	plan["impassable"] = Grid.merge(no_foot.keys())
	plan["gates"] = locks
	plan["tower_floor"] = {"module": PATH, "props": props, "timbers": timbers, "lanterns": lanterns, "deep_rooms": deep_rooms,
		"drips": _drips(infos)}
	plan["pools"] = []  # (the old round puddles: this water replaces them)
	plan["wet_rooms"] = []
	# Whirlpools (ways_down.gd): over a drain in a tide room's floor.
	var tide := {}
	for bi in basins.size():
		if basins[bi]["kind"] == "tide" and int(basins[bi]["room"]) >= 0:
			for tt in basins[bi]["tiles"]:
				tide[tt] = bi
	var near_wheel := {}
	for v in valves:
		var vt := Grid.tile(v["pos"])
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				near_wheel[vt + Vector2i(dx, dy)] = true
	WaysDown.plan_for(plan, infos, floor_num, "kraken", {"allowed": tide, "avoid": near_wheel})


## A corridor's floor without its two end rows (they stay dry: doorways).
static func _interior(link: Dictionary, infos: Array, c: int) -> Array:
	var cg := Grid.corridor(link, infos, c)
	var n: int = cg["len"]
	var out: Array = []
	for tt in link.get("tiles", Grid.tiles_of_i(link["corridor"])):
		var along: int = (tt.x if cg["ew"] else tt.y) - int(cg["axis0"])
		if along >= 1 and along <= n - 2:
			out.append(tt)
	return out


static func _inner_path(link: Dictionary) -> PackedVector2Array:
	var p: PackedVector2Array = link.get("path", PackedVector2Array())
	if p.size() < 2:
		return p
	var a := p[0]
	var b := p[p.size() - 1]
	var out := PackedVector2Array()
	for q in p:
		if q.distance_to(a) >= CELL * 0.95 and q.distance_to(b) >= CELL * 0.95:
			out.append(q)
	return out


## Tiles deep water must never cover: round the start and the stair, and
## everything the floor asks you to reach (keys, levers, the task's pieces,
## chests, a camp's pack...; floors.gd cover_targets) but its monsters.
static func _keep_dry(plan: Dictionary) -> Dictionary:
	var out := {}
	for at in [plan.get("start", Vector2(-1e6, -1e6)), plan.get("stair", Vector2(-1e6, -1e6))]:
		var t0 := Grid.tile(at)
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				out[t0 + Vector2i(dx, dy)] = true
	var mons: Array = plan.get("monsters", []).map(func(m): return m[1])
	for p in load("res://scripts/floors.gd").cover_targets(plan):
		if not p in mons:
			out[Grid.tile(p)] = true
	for l in plan.get("locks", []):
		if l.has("pos"):
			out[Grid.tile(l["pos"])] = true
	return out


## Tiles split into their 4-connected stretches.
static func _components(tiles: Array) -> Array:
	var todo := {}
	for tt in tiles:
		todo[tt] = true
	var out: Array = []
	for t0 in tiles:
		if not todo.has(t0):
			continue
		var comp: Array = []
		var stack: Array = [t0]
		todo.erase(t0)
		while not stack.is_empty():
			var tt: Vector2i = stack.pop_back()
			comp.append(tt)
			for d in Grid.N4:
				if todo.has(tt + d):
					todo.erase(tt + d)
					stack.append(tt + d)
		out.append(comp)
	return out


## Where water drips from the ceiling: a couple of spots a room, on its floor.
static func _drips(infos: Array) -> Array:
	var out: Array = []
	for info in infos:
		var tiles: Array = Grid.room_tiles(info)
		tiles.shuffle()
		for k in mini(2, tiles.size()):
			out.append({"pos": Grid.centre(tiles[k]) + Vector2(randf_range(-12, 12), randf_range(-12, 12)), "phase": randf(), "every": randf_range(2.4, 4.2)})
	return out


static func _adj(links: Array, n: int) -> Array:
	var adj: Array = []
	for i in n:
		adj.append([])
	for l in links:
		adj[int(l["c"])].append(int(l["p"]))
		adj[int(l["p"])].append(int(l["c"]))
	return adj


# --- the scenario's plan (scenarios.gd "flood") --------------------------------------

## The Filling Room: the mark by the door, the drain wheel at the far end.
static func scenario_plan(kind: String, info: Dictionary, gates: Array, _floor_num: int, cell: float) -> Dictionary:
	var rect: Rect2 = info["rect"]
	var open: Array = load("res://scripts/rooms.gd").open_tiles(info["rows"], 1).filter(func(x): return not info["reserved"].has(x))
	if open.size() < 12 or gates.is_empty():
		return {}
	var at := func(x: Vector2i) -> Vector2: return rect.position + (Vector2(x) + Vector2(0.5, 0.5)) * cell
	var door: Vector2 = ORIGIN + (Vector2(gates[0][0]) + Vector2(0.5, 0.5)) * cell
	open.sort_custom(func(a, b): return at.call(a).distance_to(door) < at.call(b).distance_to(door))
	var s: Vector2 = at.call(open[mini(2, open.size() - 1)])
	var e: Vector2 = at.call(open[-1])
	if s.distance_to(e) < cell * 4.0:
		return {}
	var spawns: Array = []
	for x in open:
		var p: Vector2 = at.call(x)
		if p.distance_to(s) > cell * 2.5 and p.distance_to(e) > cell * 1.5:
			spawns.append(p)
	spawns.shuffle()
	var tiles: Array = Grid.room_tiles(info)
	return {"kind": kind, "rect": rect, "start": s, "end": e, "wheel": e, "centre": rect.get_center(), "spawns": spawns.slice(0, 8),
		"gates": gates, "keep": [s, e], "tiles": tiles, "ellipse": info["shape"] == "circle"}


# --- in play (main.gd) ----------------------------------------------------------------

var water_layer: Node2D  # the water itself, drawn into the room's look under the pillars (room.gd)


func _ready() -> void:
	z_index = -3  # (the wheels: over the floor, under the climber)


var props_layer: Node2D  # the rooms' props, drawn once into the room's look over the water (room.gd)
var lights: Array = []  # the lanterns' lights (main.lighting ids)
var props: Array = []  # {kind, pos, tile, room}: what the rooms are furnished with
var posts: Array = []  # the rooms' pillars that are barnacled posts or crates: {pos, r, look}
var timbers := {}  # tiles of ship's timber (low walls: room.gd draw_cover asks)
var deep_rooms: Array = []  # rooms with deep water (the Entity explains them the first time)


func _exit_tree() -> void:
	clear()


func clear() -> void:
	for node in [water_layer, props_layer]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	water_layer = null
	props_layer = null
	if main != null and is_instance_valid(main) and main.lighting != null and is_instance_valid(main.lighting):
		for id in lights:
			main.lighting.remove_light(id)
	lights.clear()


func setup(p: Dictionary) -> void:
	plan = p
	water_layer = Node2D.new()
	water_layer.draw.connect(_draw_water)
	if main.room_view != null:
		main.room_view.add_child(water_layer)
		main.room_view.move_child(water_layer, 0)  # (over the floor, under pillars and torches)
	else:
		add_child(water_layer)
	var water: Dictionary = p.get("water", {})
	for b0 in water.get("basins", []):
		_add_basin(b0.duplicate(true))
	for v in water.get("valves", []):
		var vv: Dictionary = v.duplicate()
		vv["t"] = 0.0
		vv["done"] = false
		valves.append(vv)
	_tick_levels(0.0, true)
	ways = WaysDown.make(main, self, p)
	_setup_props(p)
	queue_redraw()


## The rooms' props (kraken_rooms.gd marks, shape_plan): drawn once into the
## room's look, just over the water; the lanterns light the dark.
func _setup_props(p: Dictionary) -> void:
	var spec: Dictionary = p.get("tower_floor", {})
	timbers = spec.get("timbers", {})
	deep_rooms = spec.get("deep_rooms", [])
	props = []
	for pr in spec.get("props", []):
		var q: Dictionary = pr.duplicate()
		q["pos"] = Grid.centre(pr["tile"])
		props.append(q)
	posts = p.get("pillars", []).filter(func(pl): return String(pl.get("look", "")) in ["barnacle", "crate"])
	props_layer = Node2D.new()
	props_layer.draw.connect(_draw_props)
	if main.room_view != null:
		main.room_view.add_child(props_layer)
		main.room_view.move_child(props_layer, 1)  # (over the water, under pillars and torches)
	else:
		add_child(props_layer)
	if main.lighting != null and is_instance_valid(main.lighting):
		for at in spec.get("lanterns", []):
			lights.append(main.lighting.add_light(at + Vector2(0, -14), float(LANTERN["reach"]), LOOK["lamp"], float(LANTERN["strength"]), float(LANTERN["glow"])))
	props_layer.queue_redraw()


## room.gd asks for each low wall: a ship's timber is drawn by the props
## layer instead of as stone (tower_floor.gd draw_cover).
func draw_cover(_room_view, _batch, b: Rect2) -> bool:
	for tt in Grid.tiles_of(b):
		if not timbers.has(tt):
			return false
	return true


func _add_basin(b: Dictionary) -> int:
	var bi := basins.size()
	b["id"] = bi
	b["deep"] = false
	if not b.has("level"):
		b["level"] = 0.0
	b["mark"] = b["level"]  # the highest it has come (the tide mark)
	b["target"] = b.get("target", -1.0)
	b["spill_t"] = 0.0
	b["swept"] = false
	b["rects"] = Grid.merge(b["tiles"])
	for tt in b["tiles"]:
		tile_basin[tt] = bi
	if b["kind"] in ["pool", "flood", "sunken", "moat"]:
		var body := StaticBody2D.new()
		body.collision_layer = DEEP_LAYER
		body.collision_mask = 0
		var shapes: Array = []
		for r in b["rects"]:
			var cs := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = r.size
			cs.shape = box
			cs.position = r.get_center()
			cs.disabled = true
			body.add_child(cs)
			shapes.append(cs)
		add_child(body)
		b["body"] = body
		b["shapes"] = shapes
	basins.append(b)
	return bi


func _process(delta: float) -> void:
	if main == null or not is_same(main.floor_plan, plan):
		return
	t += delta
	if main.room_at >= 0 and main.room_at in deep_rooms:
		deep_rooms = []
		main.tip("kraken_rooms")  # (the first room with deep water: the Entity explains)
	redraw_t -= delta
	if redraw_t <= 0.0:
		redraw_t = 1.0 / 30.0
		queue_redraw()
		if water_layer != null:
			water_layer.queue_redraw()


func _physics_process(delta: float) -> void:
	if main == null or main.player == null or not is_same(main.floor_plan, plan):
		return
	_tick_levels(delta, false)
	_tick_valves(delta)
	# Something the task needs that fell into deep water (a dropped orb, a
	# key) washes up on the nearest bank.
	var ob = main.objective
	if ob != null and ob.kind == "orb" and not ob.carried and not ob.pieces.is_empty() and deep_at(ob.pieces[0]["pos"]):
		var bi: int = tile_basin.get(Grid.tile(ob.pieces[0]["pos"]), -1)
		var dry := _nearest_dry(ob.pieces[0]["pos"], bi)
		if dry != Vector2.INF:
			ob.pieces[0]["pos"] = dry


## Levels move: tides on their cycles, the rest toward their targets; deep
## water turns solid (and its tiles leave the monsters' paths) or opens.
func _tick_levels(delta: float, first: bool) -> void:
	var W := WATER
	var now := t + delta
	for b in basins:
		match String(b["kind"]):
			"tide", "flood":
				var k := 0.5 - 0.5 * cos(TAU * (now / float(b["period"]) + float(b["phase"])))
				var high: float = b["high"]
				if b["spill_t"] > 0.0:
					b["spill_t"] -= delta
					high = maxf(high, float(W["spill"]))
					k = maxf(k, clampf(b["spill_t"] / 3.0, 0.0, 1.0))
				var want: float = lerpf(float(b["low"]), high, k)
				b["level"] = want if first else move_toward(b["level"], want, delta * 0.4)
			_:
				if float(b["target"]) >= 0.0:
					b["level"] = move_toward(b["level"], float(b["target"]), delta * maxf(0.08, absf(b["level"] - float(b["target"])) * float(W["drain"]) + 0.03))
		b["mark"] = maxf(b["mark"], b["level"])
		var deep: bool = b.has("body") and b["level"] >= float(W["deep"])
		if deep != b["deep"] or first:
			b["deep"] = deep
			b["swept"] = deep and not first and _anyone_in(b)
			_set_solid(b, deep and not b["swept"])
			if b["swept"]:
				main.fx_text(main.player.global_position + Vector2(0, -40), TEXT["swept"], LOOK["rim"])
		if b["swept"]:
			# Rising deep water: shove whoever stands in it out, then close.
			if not _anyone_in(b):
				b["swept"] = false
				_set_solid(b, true)
			else:
				_sweep(b, delta)


func _set_solid(b: Dictionary, on: bool) -> void:
	for cs in b.get("shapes", []):
		cs.set_deferred("disabled", not on)
	if main.astar != null:
		for tt in b["tiles"]:
			var lt: Vector2i = main._tile_of(Grid.centre(tt))
			if main.astar.region.has_point(lt) and not main._is_solid_tile(lt.x, lt.y):
				main.astar.set_point_solid(lt, on)


func _anyone_in(b: Dictionary) -> bool:
	if tile_basin.get(Grid.tile(main.player.global_position), -1) == int(b["id"]):
		return true
	for e in main.enemies():
		if not e.kind in Enemy.SWIMMERS and not e.kind in Enemy.FLIERS and tile_basin.get(Grid.tile(e.global_position), -1) == int(b["id"]):
			return true
	return false


func _sweep(b: Dictionary, delta: float) -> void:
	var bodies: Array = [main.player]
	for e in main.enemies():
		if not e.kind in Enemy.SWIMMERS and not e.kind in Enemy.FLIERS:
			bodies.append(e)
	for who in bodies:
		var at: Vector2 = who.global_position
		if tile_basin.get(Grid.tile(at), -1) != int(b["id"]):
			continue
		var dry := _nearest_dry(at, int(b["id"]))
		if dry != Vector2.INF:
			who.knock = (dry - at).normalized() * float(WATER["sweep"])
	if randf() < 8.0 * delta:
		main.fx_burst(main.player.global_position, Vector2.UP, LOOK["rim"], 2, 60.0)


func _nearest_dry(at: Vector2, bi: int) -> Vector2:
	var t0 := Grid.tile(at)
	var best := Vector2.INF
	var best_d := INF
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var tt := t0 + Vector2i(dx, dy)
				if tile_basin.get(tt, -1) == bi or main.is_solid(Grid.centre(tt)):
					continue
				var d := Grid.centre(tt).distance_squared_to(at)
				if d < best_d:
					best_d = d
					best = Grid.centre(tt)
		if best != Vector2.INF:
			return best
	return best


## A sunken room's wheel: stand at it until it turns; the room drains and
## its water spills into the wheel's room.
func _tick_valves(delta: float) -> void:
	var p = main.player
	if p.dead:
		return
	for v in valves:
		if v["done"]:
			continue
		if p.global_position.distance_to(v["pos"]) < float(WATER["wheel_reach"]):
			if v["t"] <= 0.0:
				main.fx_text(v["pos"] + Vector2(0, -34), TEXT["turning"], LOOK["rim"])
			v["t"] += delta
			if randf() < 6.0 * delta:
				main.sfx("lock_turn", randf_range(0.8, 1.0), -14.0, 0.0)
			if v["t"] >= float(WATER["wheel_time"]):
				v["done"] = true
				var b: Dictionary = basins[int(v["basin"])]
				b["target"] = 0.04
				_spill(int(v["room"]))
				main.fx_text(v["pos"] + Vector2(0, -40), TEXT["drains"], LOOK["rim"])
				main.sfx("wave", 0.8, -4.0, 0.0)
				main.shake(2.0)
		else:
			v["t"] = maxf(0.0, v["t"] - delta * 2.0)


## Water sent into a room: its tide rises past its usual mark for a while.
func _spill(room: int) -> void:
	for b in basins:
		if int(b["room"]) == room and b["kind"] == "tide":
			b["spill_t"] = float(WATER["spill_time"])
			main.fx_text(Vector2(b["c"]) + Vector2(0, -20), TEXT["spills"], LOOK["rim"])
			return


# --- what the rest of the game asks ---------------------------------------------------

## The dev tool's Open all doors (main.gd open_all_doors): the water held by
## wheels drains at once (the moat, sunken rooms).
func open_gates() -> void:
	for b in basins:
		if b["kind"] in ["moat", "sunken"]:
			b["target"] = float(WATER["moat_low"]) if b["kind"] == "moat" else 0.04
			b["level"] = b["target"]
			b["deep"] = false
			b["swept"] = false
			_set_solid(b, false)
	for v in valves:
		v["done"] = true


## Shallow water here (main.gd in_water: slows walking, soaks foes).
func wet(pos: Vector2) -> bool:
	var bi: int = tile_basin.get(Grid.tile(pos), -1)
	if bi < 0:
		return false
	var b: Dictionary = basins[bi]
	if b["level"] < float(WATER["shallow"]):
		return false
	if b["kind"] in ["tide", "scenario"] and b.get("shape", "") == "ellipse":
		var f := _cover(b)
		var q: Vector2 = pos - Vector2(b["c"])
		return (q.x * q.x) / pow(float(b["rx"]) * f, 2) + (q.y * q.y) / pow(float(b["ry"]) * f, 2) <= 1.0
	return true


## Deep water here (swimmers live in it; nobody wades it).
func deep_at(pos: Vector2) -> bool:
	var bi: int = tile_basin.get(Grid.tile(pos), -1)
	return bi >= 0 and basins[bi]["deep"]


## The middle of the deep tile nearest `pos` within `reach` px (INF if none).
func nearest_deep(pos: Vector2, reach := 400.0) -> Vector2:
	var best := Vector2.INF
	var best_d := reach * reach
	for b in basins:
		if not b["deep"]:
			continue
		for tt in b["tiles"]:
			var c := Grid.centre(tt)
			var d := c.distance_squared_to(pos)
			if d < best_d:
				best_d = d
				best = c
	return best


## The deep tile in the same water as `from` that comes nearest `toward`.
func deep_toward(from: Vector2, toward: Vector2) -> Vector2:
	var bi: int = tile_basin.get(Grid.tile(from), -1)
	if bi < 0 or not basins[bi]["deep"]:
		return nearest_deep(from)
	var best := from
	var best_d := INF
	for tt in basins[bi]["tiles"]:
		var c := Grid.centre(tt)
		var d := c.distance_squared_to(toward)
		if d < best_d:
			best_d = d
			best = c
	return best


## Deep water as it is now, for reach.gd's safety net: rock.
## (Water held by wheels is a gate: the moat opens once every wheel still to
## turn is reached, a sunken room once its wheel is.)
func reach_live(solid: PackedByteArray, size: Vector2i, doors: Array, opens: Dictionary) -> void:
	var ob = main.objective
	for b in basins:
		if not b["deep"]:
			continue
		if b["kind"] in ["moat", "sunken"]:
			var at: Array = []
			if b["kind"] == "moat" and ob != null:
				for pc in ob.pieces:
					if pc["state"] != "done":
						at.append(pc["pos"])
			for v in valves:
				if int(v["basin"]) == int(b["id"]) and not v["done"]:
					at.append(v["pos"])
			var lid := 9000 + int(b["id"])
			doors.append({"tiles": b["tiles"].map(func(x): return main._tile_of(Grid.centre(x))), "lock": "gate", "lock_id": lid})
			var near: Array = []
			for q in at:
				var t0: Vector2i = main._tile_of(q)
				near.append_array([t0, t0 + Vector2i.RIGHT, t0 + Vector2i.LEFT, t0 + Vector2i.DOWN, t0 + Vector2i.UP])
			opens[lid] = {"all": near} if b["kind"] == "moat" else {"any": near}
			continue
		for tt in b["tiles"]:
			var lt: Vector2i = main._tile_of(Grid.centre(tt))
			if lt.x >= 0 and lt.y >= 0 and lt.x < size.x and lt.y < size.y:
				solid[lt.y * size.x + lt.x] = 1
	if ways != null and is_instance_valid(ways):
		ways.reach_live(solid, size)


## Tiles nobody can walk on right now (the floor bot keeps off them).
func bot_avoid() -> Array:
	var out: Array = []
	for b in basins:
		if b["deep"]:
			for tt in b["tiles"]:
				out.append(main._tile_of(Grid.centre(tt)))
	if ways != null and is_instance_valid(ways):
		out.append_array(ways.bot_avoid())
	return out


func bot_steer(pos: Vector2, d: Vector2) -> Vector2:
	return ways.bot_steer(pos, d) if ways != null and is_instance_valid(ways) else d


## A whirlpool's eye (the floor bot keeps off it).
func is_void(pos: Vector2) -> bool:
	return ways != null and is_instance_valid(ways) and ways.is_void(pos)


## The floor bot's next step for the task (tests/floor_bot_driver.gd).
func bot_task(bot) -> Dictionary:
	var ob = main.objective
	if ob.kind != "sluices" or ob.done:
		return {}
	var pos: Vector2 = main.player.global_position
	var best := {}
	var best_d := INF
	for pc in ob.pieces:
		if pc["state"] == "done":
			continue
		var d: float = bot._path_len(pos, pc["pos"])
		if d < best_d:
			best_d = d
			best = pc
	if best.is_empty():
		return {}
	return {"pos": best["pos"], "act": "stand", "r": 14.0, "why": "a sluice wheel"}


# --- the task (objectives.gd "sluices") -----------------------------------------------

func task_tick(ob, delta: float, p, hurt: bool) -> void:
	var k: Dictionary = ob._k()
	for pc in ob.pieces:
		if pc["state"] == "done":
			continue
		if p.global_position.distance_to(pc["pos"]) < float(k["reach"]):
			if hurt:
				pc["t"] = 0.0
			pc["state"] = "doing"
			pc["t"] += delta
			if randf() < 6.0 * delta:
				main.sfx("lock_turn", randf_range(0.8, 1.0), -14.0, 0.0)
			if pc["t"] >= float(k["turn_time"]):
				ob._piece_done(pc)
				_moat_step(ob)
		elif pc["state"] == "doing":
			pc["state"] = "todo"
			pc["t"] = maxf(0.0, pc["t"] - delta * 2.0)


func task_strike(_ob, _from: Vector2, _dir: Vector2, _reach: float, _arc: float) -> void:
	pass


func _moat_step(ob) -> void:
	var n: int = ob.pieces.size()
	var done: int = ob.done_count()
	for b in basins:
		if b["kind"] == "moat":
			b["target"] = lerpf(0.92, float(WATER["moat_low"]), float(done) / float(maxi(n, 1)))
			if done >= n:
				b["target"] = float(WATER["moat_low"])
				main.fx_text(main.player.global_position + Vector2(0, -56), TEXT["moat_done"], LOOK["rim"])
			else:
				main.fx_text(main.player.global_position + Vector2(0, -56), TEXT["moat"], LOOK["rim"])
			main.sfx("wave", 0.7 + 0.1 * done, -4.0, 0.0)


# --- the Filling Room (scenarios.gd "flood") ------------------------------------------

func scenario_begin(s: Dictionary, scn) -> void:
	var prev := {}
	for tt in s["tiles"]:
		if tile_basin.has(tt):
			prev[tt] = tile_basin[tt]
	var b := {"kind": "scenario", "tiles": s["tiles"], "room": -1, "shape": "ellipse" if s.get("ellipse", false) else "tiles",
		"c": s["rect"].get_center(), "rx": s["rect"].size.x * 0.5, "ry": s["rect"].size.y * 0.5, "level": 0.0, "prev": prev}
	scn_basin = _add_basin(b)
	s["wheel_t"] = 0.0
	s["wave_t"] = 2.5
	s["hits_seen"] = 0
	var cfg: Dictionary = scn.SCENARIOS["flood"]
	s["fill"] = maxf(float(cfg["fill_min"]), float(cfg["fill"]) + float(cfg["fill_per_floor"]) * main.floor_num)
	main.sfx("wave", 0.6, -2.0, 0.0)


func scenario_tick(s: Dictionary, delta: float, p, scn) -> void:
	var cfg: Dictionary = scn.SCENARIOS["flood"]
	if scn_basin < 0:
		scn._finish(s, "none")
		return
	var b: Dictionary = basins[scn_basin]
	b["level"] = minf(1.0, b["level"] + delta / float(s["fill"]))
	b["mark"] = b["level"]
	s["wave_t"] -= delta
	if s["wave_t"] <= 0.0 and b["level"] < 0.9:
		s["wave_t"] = float(cfg["wave_every"])
		for k in int(cfg["per_wave"]) + main.floor_num / 5:
			scn._spawn(s, 2.0, "lurker" if randf() < 0.6 else "")
	# A blow knocks your hands off the wheel: it slips back a little.
	if int(s["hits"]) > int(s["hits_seen"]):
		s["hits_seen"] = s["hits"]
		s["wheel_t"] = maxf(0.0, s["wheel_t"] - 1.0)
	if p.global_position.distance_to(s["wheel"]) < float(WATER["wheel_reach"]):
		s["wheel_t"] += delta
		if randf() < 6.0 * delta:
			main.sfx("lock_turn", randf_range(0.7, 0.9), -12.0, 0.0)
	if s["wheel_t"] >= float(cfg["turn"]):
		var hits: int = s["hits"]
		var grade := "bronze"
		if hits <= int(cfg["gold_hits"]) and b["level"] <= float(cfg["gold_level"]):
			grade = "gold"
		elif hits <= int(cfg["silver_hits"]):
			grade = "silver"
		_scn_drain()
		main.sfx("wave", 0.8, -2.0, 0.0)
		scn._finish(s, grade)
	elif b["level"] >= 1.0:
		p.receive_attack(15.0, null, true)
		_scn_drain()
		scn._finish(s, "none", scn.TEXT["flood_full"])


## The scenario's water runs off; the room's own tide takes its tiles back.
func _scn_drain() -> void:
	if scn_basin < 0:
		return
	var b: Dictionary = basins[scn_basin]
	b["target"] = 0.0
	b["kind"] = "scenario_done"
	for tt in b["tiles"]:
		if b["prev"].has(tt):
			tile_basin[tt] = b["prev"][tt]
		else:
			tile_basin.erase(tt)
	scn_basin = -1


func scenario_status(s: Dictionary) -> Dictionary:
	var S = load("res://scripts/scenarios.gd")
	var lvl: float = basins[scn_basin]["level"] if scn_basin >= 0 else 0.0
	var k := clampf(s.get("wheel_t", 0.0) / float(S.SCENARIOS["flood"]["turn"]), 0.0, 1.0)
	return {"title": S.TEXT["flood"], "line": S.TEXT["flood_line"] % [int(lvl * 100.0), int(k * 100.0)]}


# --- drawing --------------------------------------------------------------------------

## How far a room's tide has spread across it (0..1 of its outline).
func _cover(b: Dictionary) -> float:
	if not b["kind"] in ["tide", "scenario", "scenario_done"]:
		return 1.0
	var high: float = maxf(float(b.get("high", 1.0)), 0.01) if b["kind"] == "tide" else 1.0
	return clampf(sqrt(clampf(b["level"] / high, 0.0, 1.0)) * 1.08, 0.0, 1.15)


## The wheels (over the floor and the water).
func _draw() -> void:
	if main == null:
		return
	_draw_ambience()
	for v in valves:
		_draw_wheel(v["pos"], v["done"], clampf(v["t"] / float(WATER["wheel_time"]), 0.0, 1.0))
	var ob = main.objective
	if ob != null and ob.kind == "sluices":
		var k: Dictionary = ob._k()
		for pc in ob.pieces:
			_draw_wheel(pc["pos"], pc["state"] == "done", clampf(pc["t"] / float(k["turn_time"]), 0.0, 1.0))
	if main.scenarios != null:
		var cfg: Dictionary = main.scenarios.SCENARIOS["flood"]
		for s in main.scenarios.list:
			if s["kind"] == "flood":
				_draw_wheel(s["wheel"], s["state"] == "done" and s["grade"] != "none", clampf(s.get("wheel_t", 0.0) / float(cfg["turn"]), 0.0, 1.0))


## The water (into the room's look: water_layer).
func _draw_water() -> void:
	if main == null or water_layer == null or not is_instance_valid(water_layer):  # (taken down: its layer may still draw once before it goes)
		return
	var view: Rect2 = main.room_view._view_rect() if main.room_view != null else Rect2(-1e6, -1e6, 2e6, 2e6)
	# The shallow tides first: deep water (pools, floods, sunken rooms) lies over them.
	for b in basins.filter(func(x): return x["kind"] == "tide") + basins.filter(func(x): return x["kind"] != "tide"):
		if b["rects"].is_empty():
			continue
		var bound: Rect2 = b["rects"][0]
		for r in b["rects"]:
			bound = bound.merge(r)
		if not view.intersects(bound.grow(80.0)):
			continue
		_draw_basin(water_layer, b)


func _draw_basin(cv: CanvasItem, b: Dictionary) -> void:
	var W := WATER
	var lvl: float = b["level"]
	var deep: bool = lvl >= float(W["deep"])
	var k := clampf((lvl - float(W["shallow"])) / (1.0 - float(W["shallow"])), 0.0, 1.0)
	var col: Color = LOOK["water"].lerp(LOOK["deep"], k)
	col.a = 0.3 + 0.55 * k if lvl >= float(W["shallow"]) else lerpf(0.08, 0.3, lvl / float(W["shallow"]))
	var rim: Color = Color(LOOK["rim"], 0.25 + 0.45 * k)
	var shape := String(b.get("shape", "tiles"))
	if lvl < 0.015:
		col = Color(LOOK["sheen"], 0.07)  # (wet stone where the water was)
	if b["kind"] in ["pool", "sunken"]:
		shape = "blob"  # (a basin made with another shape before: its tiles all the same)
	match shape:
		"blob":
			_blob(cv, b, col, rim)
		"ellipse":
			var f := _cover(b)
			var c: Vector2 = b["c"]
			if b["kind"] in ["scenario", "scenario_done"]:
				for r in b["rects"]:
					cv.draw_rect(r, col)
			else:
				_ellipse(cv, c, float(b["rx"]) * f, float(b["ry"]) * f, col)
				_ellipse_line(cv, c, float(b["rx"]) * f, float(b["ry"]) * f, rim, 2.0)
			# The tide mark: a crust of salt where it last reached.
			if b["kind"] == "tide" and b["mark"] > lvl + 0.04:
				var fm := clampf(sqrt(clampf(b["mark"] / maxf(float(b.get("high", 1.0)), 0.01), 0.0, 1.0)) * 1.08, 0.0, 1.15)
				_ellipse_line(cv, c, float(b["rx"]) * fm, float(b["ry"]) * fm, Color(LOOK["salt"], 0.25), 2.0)
		"channel":
			var path: PackedVector2Array = b.get("path", PackedVector2Array())
			if path.size() >= 2:
				var w := CELL * (0.9 + 1.0 * clampf(lvl / 0.5, 0.0, 1.0)) if b["kind"] == "tide" else CELL * 1.95
				cv.draw_polyline(path, col, w)
				for q in path:
					cv.draw_circle(q, w * 0.5, col)
				if lvl >= float(W["shallow"]):
					_edges(cv, path, w, rim)
			else:
				for r in b["rects"]:
					cv.draw_rect(r, col)
		_:
			for r in b["rects"]:
				cv.draw_rect(r, col)
	if lvl >= float(W["shallow"]):
		_ripples(cv, b, k, deep)
	if deep:
		_glints(cv, b)
	_level_line(cv, b)


## Deep water catching the light (the tilted look, depth.gd): a few short
## glints on its surface, shimmering slowly. Subtle; none on Lighting Low.
func _glints(cv: CanvasItem, b: Dictionary) -> void:
	if not Draw.Shade.on:
		return
	var gb := Draw.Batch.new()
	var d := Vector2(1, -0.55).normalized()
	for tt in b["tiles"]:
		var h := float(absi(tt.x * 73856093 ^ tt.y * 19349663) % 1000) / 1000.0
		if h > 0.28:
			continue
		var c: Vector2 = Grid.centre(tt) + Vector2(h * 50.0 - 7.0, fmod(h * 97.0, 1.0) * 20.0 - 10.0)
		var a := 0.5 + 0.5 * sin(t * 1.4 + h * 40.0)
		gb.line(c - d * 6.0, c + d * 6.0, Color(0.85, 0.95, 1.0, 0.2 * a), 1.6)
		if h < 0.07:
			gb.line(c + Vector2(-2.5, 0), c + Vector2(2.5, 0), Color(1, 1, 1, 0.45 * a), 0.8)
			gb.line(c + Vector2(0, -2.5), c + Vector2(0, 2.5), Color(1, 1, 1, 0.45 * a), 0.8)
	gb.flush(cv)


## Deep water over exactly its tiles, its outline rounded: a disc on every
## tile (they overlap into one sheet) and a scalloped bank where it ends.
func _blob(cv: CanvasItem, b: Dictionary, col: Color, rim: Color) -> void:
	var own := {}
	for tt in b["tiles"]:
		own[tt] = true
	# (opaque, blended over the stone beforehand: the overlapping discs mustn't darken)
	var solid_col: Color = Palette.FLOOR.lerp(Color(col, 1.0), col.a)
	solid_col.a = 1.0
	var m := CELL * 0.3
	for tt in b["tiles"]:
		var c := Grid.centre(tt)
		var r := Rect2(c - Vector2(CELL, CELL) * 0.5, Vector2(CELL, CELL))
		var l := 0.0 if own.has(tt + Vector2i.LEFT) else m
		var rr := 0.0 if own.has(tt + Vector2i.RIGHT) else m
		var u := 0.0 if own.has(tt + Vector2i.UP) else m
		var dn := 0.0 if own.has(tt + Vector2i.DOWN) else m
		cv.draw_rect(Rect2(r.position + Vector2(l, u), r.size - Vector2(l + rr, u + dn)), solid_col)
		if l + rr + u + dn > 0.0:
			cv.draw_circle(c, CELL * 0.62, solid_col)
	for tt in b["tiles"]:
		var c := Grid.centre(tt)
		for d in Grid.N4:
			if not own.has(tt + d):
				var a := Vector2(d).angle()
				cv.draw_arc(c, CELL * 0.62 - 1.0, a - 0.8, a + 0.8, 8, rim, 2.0)


## The two banks of a channel, wavering.
func _edges(cv: CanvasItem, path: PackedVector2Array, w: float, col: Color) -> void:
	for sgn in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in path.size():
			var a: Vector2 = path[maxi(i - 1, 0)]
			var b: Vector2 = path[mini(i + 1, path.size() - 1)]
			var n := (b - a).normalized().orthogonal()
			pts.append(path[i] + n * sgn * (w * 0.5 - 2.0 + sin(t * 1.6 + i * 1.3) * 1.5))
		cv.draw_polyline(pts, col, 1.5)


## Rings spreading on the surface, a few per basin.
func _ripples(cv: CanvasItem, b: Dictionary, k: float, deep: bool) -> void:
	var tiles: Array = b["tiles"]
	var n := mini(tiles.size(), 2 + tiles.size() / 8)
	var f := _cover(b)
	for i in n:
		var tt: Vector2i = tiles[(i * 7919 + int(b["id"]) * 31) % tiles.size()]
		var ph := fmod(t * (0.35 + 0.1 * (i % 3)) + float(i) * 0.37 + float(b["id"]) * 0.13, 1.0)
		var c := Grid.centre(tt) + Vector2(sin(i * 2.3) * 9.0, cos(i * 1.7) * 9.0)
		if b.get("shape", "") == "ellipse" and b["kind"] == "tide":
			var q: Vector2 = c - Vector2(b["c"])
			if (q.x * q.x) / pow(float(b["rx"]) * f, 2) + (q.y * q.y) / pow(float(b["ry"]) * f, 2) > 0.75:
				continue
		cv.draw_arc(c, 4.0 + ph * (16.0 if deep else 11.0), 0.0, TAU, 18, Color(LOOK["rim"], (0.3 + 0.3 * k) * sin(ph * PI)), 1.5)
	if deep:
		# Glints drifting on deep water.
		for i in mini(tiles.size(), 4):
			var tt: Vector2i = tiles[(i * 104729 + int(b["id"])) % tiles.size()]
			var c := Grid.centre(tt) + Vector2(sin(t * 0.7 + i) * 10.0, cos(t * 0.5 + i * 2.0) * 6.0)
			cv.draw_line(c, c + Vector2(8, -1), Color(1, 1, 1, 0.16 + 0.1 * sin(t * 2.0 + i)), 1.5)


## A room's level line: on the north wall's face (room.gd draws it on the
## rock tile above the room's top row), the water's height and, above it,
## the tide mark where it last stood, with salt stains running down.
func _level_line(cv: CanvasItem, b: Dictionary) -> void:
	if int(b["room"]) < 0 or b["kind"] in ["moat", "pool"] or main.room_info.size() <= int(b["room"]):
		return
	var info: Dictionary = main.room_info[int(b["room"])]
	var row0: String = info["rows"][0]
	var r: Rect2 = info["rect"]
	var face := CELL * 0.65
	var h: float = clampf(b["level"], 0.0, 1.0) * face * 0.9
	var hm: float = clampf(b["mark"], 0.0, 1.0) * face * 0.9
	for x in row0.length():
		if row0[x] == "X" or row0[x] == "#":
			continue
		var left := r.position.x + x * CELL
		var y := r.position.y
		if not main.is_solid(Vector2(left + CELL * 0.5, y - CELL * 0.5)):
			continue  # (a doorway: no wall here)
		if h > 1.0:
			cv.draw_rect(Rect2(left, y - h, CELL, h), Color(LOOK["water"], 0.5))
			cv.draw_line(Vector2(left, y - h), Vector2(left + CELL, y - h), Color(LOOK["rim"], 0.75), 1.5)
		if hm > h + 2.0:
			cv.draw_line(Vector2(left, y - hm), Vector2(left + CELL, y - hm), Color(LOOK["salt"], 0.5), 1.5)
			for i in 2:
				var sx := left + 10.0 + i * 20.0
				cv.draw_line(Vector2(sx, y - hm), Vector2(sx, y - hm + 4.0 + 3.0 * sin(x * 3.1 + i)), Color(LOOK["salt"], 0.25), 1.0)


func _ellipse(cv: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < 2.0 or ry < 2.0:
		return
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	cv.draw_colored_polygon(pts, col)


func _ellipse_line(cv: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, w: float) -> void:
	if rx < 2.0 or ry < 2.0:
		return
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		var wob := 1.0 + sin(t * 1.3 + i * 0.9) * 0.008
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * wob)
	cv.draw_polyline(pts, col, w)


# --- the props --------------------------------------------------------------------

## The props that stand still (props_layer, drawn once): lit from the top-left
## like everything else (shade.gd through draw_util.gd's Batch).
func _draw_props() -> void:
	if main == null or props_layer == null or not is_instance_valid(props_layer):  # (taken down: its layer may still draw once before it goes)
		return
	var b := Draw.Batch.new()
	for pr in props:
		var pos: Vector2 = pr["pos"]
		var h := _hash(pr["tile"])
		match String(pr["kind"]):
			"kelp":
				for k in 4:
					var o := Vector2(cos(h * 9.0 + k * 1.7), sin(h * 7.0 + k * 2.3)) * 9.0
					b.oval(pos + o, Vector2(6.0, 4.0), h * 3.0 + k, LOOK["kelp"].darkened(0.25))
			"net":
				var r := Rect2(pos - Vector2(17, 15), Vector2(34, 30))
				b.soft(pos + Vector2(2, 3), Vector2(20, 16), Color(0, 0, 0, 0.18))
				for k in 5:
					var f := float(k) / 4.0
					var sag := sin(f * PI) * 3.0
					b.line(Vector2(r.position.x, r.position.y + f * r.size.y + sag), Vector2(r.end.x, r.position.y + f * r.size.y - sag), Color(LOOK["net"], 0.7), 1.4)
					b.line(Vector2(r.position.x + f * r.size.x + sag, r.position.y), Vector2(r.position.x + f * r.size.x - sag, r.end.y), Color(LOOK["net"], 0.7), 1.4)
				for k in 3:
					b.disc(r.position + Vector2(r.size.x * (0.15 + 0.35 * k), -1.0 + 2.0 * k), 3.2, LOOK["cork"])
			"shells":
				for k in 3:
					var at := pos + Vector2(cos(h * 11.0 + k * 2.1), sin(h * 5.0 + k * 2.6)) * 11.0
					b.contact(at + Vector2(1, 2), 4.0, 0.3)
					b.oval(at, Vector2(5.0, 4.0), h * 4.0 + k, LOOK["shell"].darkened(0.08 * k), Draw.Shade.DOME)
					b.line(at + Vector2(-2.5, 1.5).rotated(h * 4.0 + k), at + Vector2(0, -3).rotated(h * 4.0 + k), Color(LOOK["shell"].darkened(0.3), 0.7), 1.0)
			"anchor":
				var ang := -0.6 + h * 1.2
				var ax := Vector2.from_angle(ang)
				var top := pos - ax * 14.0
				var bot := pos + ax * 12.0
				b.soft(pos + Vector2(4, 5), Vector2(20, 12), Color(0, 0, 0, 0.3))
				b.bar(top, bot, LOOK["rust"], 5.0, Draw.Shade.METAL)
				b.bar(top + ax.orthogonal() * 8.0, top - ax.orthogonal() * 8.0, LOOK["rust"], 3.5, Draw.Shade.METAL)
				b.arc(bot - ax * 9.0, 12.0, ang - 0.2 + PI * 0.5 - 1.2, ang + PI * 0.5 + 1.2, 12, LOOK["rust"].darkened(0.15), 4.0)
				b.arc(top - ax * 5.0, 4.0, 0.0, TAU, 10, LOOK["iron"], 2.0)
			"coral":
				b.soft(pos + Vector2(3, 4), Vector2(15, 10), Color(0, 0, 0, 0.25))
				for k in 5:
					var a := -PI * 0.5 + (float(k) - 2.0) * 0.55 + (h - 0.5) * 0.4
					var tip := pos + Vector2(0, 8) + Vector2.from_angle(a) * (12.0 + 4.0 * sin(h * 13.0 + k))
					b.bar(pos + Vector2(0, 8), tip, LOOK["coral"].darkened(0.1 * (k % 2)), 3.4)
					b.disc(tip, 2.6, LOOK["coral"].lightened(0.12))
			"lantern":
				b.contact(pos + Vector2(2, 10), 10.0, 0.35)
				b.disc(pos + Vector2(0, 8), 7.0, LOOK["timber"])
				b.bar(pos + Vector2(0, 8), pos + Vector2(0, -10), LOOK["timber"].darkened(0.1), 4.0, Draw.Shade.WOOD)
				b.box(Rect2(pos + Vector2(-6, -24), Vector2(12, 14)), LOOK["iron"], Draw.Shade.METAL)
				b.rect(Rect2(pos + Vector2(-4, -22), Vector2(8, 10)), Color(LOOK["lamp"], 0.85))
				b.box(Rect2(pos + Vector2(-7, -27), Vector2(14, 4)), LOOK["iron"].darkened(0.2), Draw.Shade.METAL)
	for pl in posts:
		var pos: Vector2 = pl["pos"]
		var r: float = pl["r"]
		if String(pl["look"]) == "crate":
			var box := Rect2(pos - Vector2(r, r), Vector2(r, r) * 2.0)
			b.soft(pos + Vector2(r * 0.5, r * 0.7), Vector2(r * 1.4, r * 0.9), Color(0, 0, 0, 0.38))
			b.rect(box.grow(1.6), Palette.OUTLINE)
			b.box(box, LOOK["crate"], Draw.Shade.WOOD)
			for k in 3:
				var y := box.position.y + box.size.y * (0.25 + 0.25 * k)
				b.line(Vector2(box.position.x + 2, y), Vector2(box.end.x - 2, y), LOOK["crate"].darkened(0.35), 1.2)
			b.line(box.position + Vector2(3, 3), box.end - Vector2(3, 3), LOOK["crate"].darkened(0.25), 2.0)
		else:
			b.soft(pos + Vector2(r * 0.45, r * 0.6), Vector2(r * 1.6, r * 1.05), Color(0, 0, 0, 0.4))
			b.circle(pos, r + 2.0, Palette.OUTLINE)
			b.disc(pos, r, LOOK["post"], Draw.Shade.DOME)
			b.arc(pos, r - 1.5, PI * 0.2, PI * 0.9, 12, Color(LOOK["weed"], 0.8), 3.0)  # (weed at the waterline, in the shade)
			var h := _hash(Grid.tile(pos))
			for k in 7:
				var a := h * TAU + k * TAU / 7.0
				b.ball(pos + Vector2.from_angle(a) * r * (0.45 + 0.35 * fmod(h * 7.0 + k * 0.37, 1.0)), 2.2 + fmod(h * 5.0 + k, 1.0) * 1.4, LOOK["barnacle"], false)
	for rect in main.room_view.blocks if main.room_view != null else []:
		if draw_cover(null, null, rect):
			_draw_timber(b, rect)
	b.flush(props_layer)


## A ship's timber lying across the floor (a low wall: solid like one).
func _draw_timber(b, r: Rect2) -> void:
	var along_x := r.size.x >= r.size.y
	var beam := r.grow_individual(-2.0, -7.0, -2.0, -7.0) if along_x else r.grow_individual(-7.0, -2.0, -7.0, -2.0)
	b.soft(beam.get_center() + Vector2(5, 8), beam.size * 0.62, Color(0, 0, 0, 0.42))
	b.rect(beam.grow(1.6), Palette.OUTLINE)
	b.box(beam, LOOK["timber"], Draw.Shade.WOOD)
	var n := int(round((r.size.x if along_x else r.size.y) / CELL))
	for k in n:
		# Grain, and an iron bolt in each tile's length.
		var c := beam.position + (Vector2((k + 0.5) * CELL, beam.size.y * 0.5) if along_x else Vector2(beam.size.x * 0.5, (k + 0.5) * CELL))
		var g := Vector2(10, 0) if along_x else Vector2(0, 10)
		var side := Vector2(0, 5) if along_x else Vector2(5, 0)
		b.line(c - g - side, c + g - side, LOOK["timber"].darkened(0.35), 1.2)
		b.line(c - g * 0.6 + side, c + g * 1.2 + side, LOOK["timber"].darkened(0.3), 1.0)
		b.ball(c, 2.6, LOOK["iron"], false)


## What moves: kelp fronds swaying, lantern flames, water dripping from the
## ceiling (on the node, over the floor and the props; only what's in view).
func _draw_ambience() -> void:
	var view: Rect2 = main.room_view._view_rect() if main.room_view != null else Rect2(-1e6, -1e6, 2e6, 2e6)
	var b := Draw.Batch.new()
	for pr in props:
		var pos: Vector2 = pr["pos"]
		if not view.has_point(pos):
			continue
		var h := _hash(pr["tile"])
		match String(pr["kind"]):
			"kelp":
				for k in 3:
					var root := pos + Vector2(cos(h * 9.0 + k * 2.1), sin(h * 7.0 + k * 2.1)) * 7.0
					var pts := PackedVector2Array([root])
					for j in 4:
						var sway := sin(t * 1.3 + h * 6.0 + k * 1.1 + j * 0.7) * (2.0 + j * 2.2)
						pts.append(root + Vector2(sway, -7.0 * (j + 1)).rotated((float(k) - 1.0) * 0.45))
					for j in 4:
						b.bar(pts[j], pts[j + 1], LOOK["kelp"].lightened(0.06 * j), 4.6 - j * 0.8)
			"lantern":
				var flick := 0.8 + 0.2 * sin(t * 9.0 + h * 20.0) * sin(t * 5.3 + h * 7.0)
				b.soft(pos + Vector2(0, -17), Vector2(22, 22) * flick, Color(LOOK["lamp"], 0.16))
				b.dot(pos + Vector2(0, -17), 2.6 * flick, Color(1.0, 0.95, 0.7, 0.95))
	for d in plan.get("tower_floor", {}).get("drips", []):
		var at: Vector2 = d["pos"]
		if not view.has_point(at):
			continue
		var k := fmod(t / float(d["every"]) + float(d["phase"]), 1.0)
		if k < 0.12:
			var y := -60.0 * (1.0 - k / 0.12)
			b.line(at + Vector2(0, y - 6.0), at + Vector2(0, y), Color(LOOK["rim"], 0.55), 1.6)
		elif k < 0.5:
			var e := (k - 0.12) / 0.38
			b.arc(at, 3.0 + 14.0 * e, 0.0, TAU, 18, Color(LOOK["rim"], 0.4 * (1.0 - e)), 1.4)
	b.flush(self)


static func _hash(tt: Vector2i) -> float:
	return fmod(abs(sin(float(tt.x) * 12.9898 + float(tt.y) * 78.233)) * 43758.5453, 1.0)


## A sluice wheel on its post: spokes turn as you turn it.
func _draw_wheel(c: Vector2, done: bool, k: float) -> void:
	var spin := k * TAU * 1.5 + (t * 0.6 if done else 0.0)
	var hub := c + Vector2(0, -6)
	draw_circle(c + Vector2(0, 10), 13.0, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(c + Vector2(-3, -2), Vector2(6, 14)), LOOK["iron"].darkened(0.3))
	draw_arc(hub, 13.0, 0.0, TAU, 24, Palette.OUTLINE, 6.0)
	draw_arc(hub, 13.0, 0.0, TAU, 24, LOOK["wheel"], 3.5)
	for i in 4:
		var a := spin + i * TAU / 4.0
		draw_line(hub, hub + Vector2.from_angle(a) * 13.0, LOOK["wheel"].darkened(0.2), 2.5)
		draw_circle(hub + Vector2.from_angle(a) * 15.5, 2.0, LOOK["wheel"].darkened(0.1))
	draw_circle(hub, 3.5, LOOK["iron"])
	if done:
		draw_arc(hub, 19.0, 0.0, TAU, 24, Color(LOOK["rim"], 0.5), 2.0)
	elif k > 0.0:
		draw_arc(hub, 20.0, -PI * 0.5, -PI * 0.5 + TAU * k, 24, Color(1.0, 0.86, 0.5, 0.9), 3.0)
