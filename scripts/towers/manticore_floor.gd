extends "res://scripts/towers/tower_floor.gd"
## THE MANTICORE'S SANDSTONE: what makes a floor of the Manticore's tower its
## own (floor_styles.gd names this script as the tower's "module").
##
## LAYOUT. Every room is hand-built (scripts/towers/manticore_rooms.gd,
## placed by scripts/tower_rooms.gd: the floor's layout stays random), with
## more ways between rooms than most towers (floor_styles.gd). The rooms'
## marks become their shade (colonnade roofs and awnings), skylights' fixed
## patches of sun, the sun shaft of a room built round one ("sun"), their
## drifts, sand pits and cracked flagstones (_hand_plan: no random sand on a
## hand-built room), and their props (_furnish: sandstone columns, stone
## manticores, broken obelisks, palms, dry fountains, sun dials, urns,
## fallen columns and planters, rugs, bones and mosaics; a burrow brings a
## burrower, a nest a scorpling). A room that isn't hand-built (a
## placeholder: never on purpose) keeps the old ways: random sand, and the
## tower's own carved shapes (carve below):
##   court      an open courtyard ringed by a colonnade (pillars one tile in
##              from its walls); the walk under the colonnade is shade
##   colonnade  a long nave between two rows of pillars, shaded side aisles
##   alleys     a maze of low walls with narrow alleys between (deep shade)
##
## THE SYSTEM: SUN AND SHIFTING SAND.
##   Sun: a shaft of sunlight lies across every courtyard and nave and moves
##   slowly back and forth across it (SUN "period" seconds). Standing in it
##   you're seen from farther (SUN "sight": monsters wake to you from that
##   much farther, enemy.gd through main.sight_k). Shade (colonnade walks,
##   aisles, alleys) hides you: monsters notice you only from SHADE
##   "sight" as far, and one that's after you loses track of you (the Unseen
##   state) while you stay in the shade more than SHADE "lose" away from it.
##   Sand: soft drifts in the courts slow you a little; a burrower swims in
##   them. Sand pits (from floor SAND "pits_from") pull you slowly toward
##   the sink in their middle; reach it and the sand swallows you: it hurts,
##   and spits you out at the edge. Cracked flagstones crumble into sand
##   after you've crossed them. None of it ever walls anything off (reach.gd
##   needs nothing new: all of it can be walked).
##
## ITS TASK: "sunstones" (objectives.gd KINDS): Wake the Sun Seals. In
## different rooms a polished stone stands under a skylight, its seal set in
## the floor a few steps away. Strike the stone to turn it (an eighth of a
## turn a blow). When the moving sunlight crosses the stone it throws the
## light the way it faces: facing its seal, the seal drinks the light and
## wakes (SEAL "charge" seconds of it).
##
## ITS SCENARIO: "sinking" (scenarios.gd, themes.gd scn_sinking): The
## Sinking Court. Step onto the mark and the court's floor starts giving way
## to quicksand behind you, rolling toward the far gate. Only the old
## stones (a winding path of them, and a few more) hold. Quicksand slows you
## and drags you under: stand in it too long and it swallows you (a hit;
## you're thrown onto the nearest stone). Reach the far gate: graded by hits
## and time. Leaving the court ends it.
##
## Every number and word is in SUN, SHADE, SAND, SEAL, SINK and TEXT (the
## Data editor's "Towers" sections).

const MODULE := "res://scripts/towers/manticore_floor.gd"
const ORIGIN := Vector2(80, 100)  # (floors.gd ORIGIN)
const CELL := 40.0  # (floors.gd CELL)
const Rooms := preload("res://scripts/rooms.gd")
const Themes := preload("res://scripts/themes.gd")
const Palette := preload("res://scripts/palette.gd")
const Draw := preload("res://scripts/draw_util.gd")
const WaysDown := preload("res://scripts/ways_down.gd")

## The sun: the shaft's width (tiles), how long it takes to cross and come
## back (seconds), how much farther monsters notice you in it, how bright
## the open sky makes a court.
static var SUN := {"width": 3, "period": 34.0, "sight": 1.4, "sky": 0.35}
## Shade: how far monsters notice you from in it (a share), and how far one
## that's after you must be to lose you there (px).
static var SHADE := {"sight": 0.45, "lose": 170.0, "lose_t": 0.6}
## Sand: how much a drift slows you, how many drifts a floor (patches), how
## big; sand pits (from "pits_from"): how many, their reach (px), their
## pull (px a second) and slow, the sink's reach, what being swallowed
## costs (plus "swallow_per_floor" each floor); cracked flagstones: patches
## a floor, from floor "crumble_from", and how long one takes to give way.
static var SAND := {"slow": 0.85, "drifts": [4, 7], "drift_size": [4, 9], "pits": [1, 2], "pits_from": 3, "pit_r": 62.0,
	"pull": 55.0, "pit_slow": 0.65, "sink_r": 13.0, "swallow": 8.0, "swallow_per_floor": 0.8, "crumbles": [2, 3], "crumble_from": 2,
	"crumble_t": 0.5}
## Wake the Sun Seals: how long a seal must drink the light, the skylight's
## reach (px), how long its patch of sun takes to drift over the stone and
## back (seconds), how near it must be to light the stone, the least time
## between two strikes that count.
static var SEAL := {"charge": 1.2, "sun_r": 46.0, "period": 9.0, "near": 34.0, "gap": 0.25, "beam": 3}
## The Sinking Court: how fast the floor gives way after the start (tiles a
## second), the grace before the first tile goes, how fast quicksand drags
## you under (share a second), how much it slows you, the time allowed
## (the way's length at "pace" tiles a second, plus "spare"), and grades.
static var SINK := {"speed": 2.4, "grace": 1.0, "drag": 0.9, "slow": 0.5, "pace": 1.6, "spare": 6.0, "extra": 0.12,
	"dmg": 8.0, "dmg_per_floor": 0.8, "gold_hits": 0, "silver_hits": 1, "gold_share": 0.7}
static var TEXT := {
	"swallowed": "Swallowed!",
	"seen": "In the sun",
	"hidden": "In the shade",
	"seal": "The seal wakes",
	"sinking": "Keep to the stones",
	"sinking_line": "Hits %d  ·  %d s",
	"left": "You left the court",
}

## The hand-built rooms' furnishings (manticore_rooms.gd), their colours.
static var LOOK := {
	"stone": Color(0.8, 0.68, 0.5), "stone_dark": Color(0.58, 0.46, 0.32), "stone_hi": Color(0.95, 0.87, 0.7),
	"cloth": Color(0.74, 0.3, 0.22), "cloth_b": Color(0.93, 0.84, 0.62), "pole": Color(0.42, 0.3, 0.2),
	"palm": Color(0.38, 0.56, 0.26), "palm_dark": Color(0.22, 0.38, 0.18), "trunk": Color(0.52, 0.37, 0.22),
	"clay": Color(0.72, 0.43, 0.28), "rug": Color(0.6, 0.22, 0.2), "rug_b": Color(0.86, 0.66, 0.32),
	"bone": Color(0.9, 0.86, 0.74), "mosaic": Color(0.86, 0.63, 0.27), "mosaic_b": Color(0.3, 0.52, 0.6),
	"thorn": Color(0.5, 0.45, 0.28), "nest": Color(0.48, 0.36, 0.24), "sunlit": Color(1.0, 0.92, 0.66),
}
## The props a room's map can hold that are drawn on the floor (walked over),
## the solid ones (pillars with a look of their own), and the low walls drawn
## as the sandstone's own (manticore_rooms.gd LEGEND).
const PROPS := ["rug", "bones", "mosaic", "nest"]
const POSTS := ["column", "statue", "obelisk", "palm", "fountain", "dial", "urn"]
const COVERS := ["fallen", "planter"]
## How big each post stands (its pillar's reach, px); the rest keep theirs.
const POST_R := {"fountain": 18.0, "urn": 12.0, "dial": 15.0, "palm": 14.0}
## A burrow's and a nest's own creature, and what never turns into one.
const SPOT_KIND := {"burrow": "burrower", "nest": "scorpling"}
const SPOT_KEEP := ["manticore"]

const C_SAND := Color(0.86, 0.72, 0.46)
const C_SAND_DARK := Color(0.66, 0.52, 0.32)
const C_SUN := Color(1.0, 0.93, 0.68)
const C_SHADE := Color(0.08, 0.06, 0.12)
const C_STONE := Color(0.78, 0.7, 0.58)
const C_POLISH := Color(0.95, 0.92, 0.8)
const DIRS8 := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


# --- carving the tower's own rooms (rooms.gd carve) --------------------------------

static func carve(shape: String, size: Vector2i) -> Array:
	var w := size.x
	var h := size.y
	var g: Array = []
	for y in h:
		var row: Array = []
		row.resize(w)
		row.fill(".")
		g.append(row)
	match shape:
		"court":
			# A colonnade one tile in from the walls, all round.
			if w >= 8 and h >= 7:
				for x in range(2, w - 2, 3):
					g[1][x] = "o"
					g[h - 2][x] = "o"
				for y in range(4, h - 3, 3):
					g[y][1] = "o"
					g[y][w - 2] = "o"
		"colonnade":
			# Two rows of pillars down the long way: a nave and two aisles.
			if w >= 8 and h >= 7:
				var horiz := w >= h
				var n := w if horiz else h
				var a := 2
				var b := (h if horiz else w) - 3
				for k in range(2, n - 2, 2):
					if horiz:
						g[a][k] = "o"
						g[b][k] = "o"
					else:
						g[k][a] = "o"
						g[k][b] = "o"
		"alleys":
			# Low walls in staggered rows, each with gaps: narrow alleys
			# winding between them, a clear walk all round the edge.
			if w >= 8 and h >= 7:
				var horiz := w >= h
				var rows_n := h if horiz else w
				var len_n := w if horiz else h
				var flip := false
				for r in range(2, rows_n - 2, 2):
					var gaps: Array = []
					var g0 := randi_range(2, maxi(2, len_n / 2 - 1)) if not flip else randi_range(len_n / 2, len_n - 3)
					gaps.append(g0)
					if len_n >= 11:
						gaps.append(randi_range(2, len_n - 3))
					for k in range(2, len_n - 2):
						if k in gaps:
							continue
						if horiz:
							g[r][k] = "#"
						else:
							g[k][r] = "#"
					flip = not flip
	var rows: Array = []
	for row in g:
		rows.append("".join(PackedStringArray(row)))
	return rows


# --- planning (floors.gd, as it finishes a plan) ---------------------------------------

static func _world(t: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(t) + Vector2(0.5, 0.5)) * CELL


static func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(t) * CELL, Vector2(CELL, CELL))


static func grid_tile(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor((pos.x - ORIGIN.x) / CELL)), int(floor((pos.y - ORIGIN.y) / CELL)))


## Sun shafts, shade, sand drifts, pits and cracked flagstones over the plan.
static func shape_plan(plan: Dictionary, infos: Array, links: Array, floor_num: int, _tower: Dictionary) -> void:
	var out := {"module": MODULE, "suns": [], "shade": [], "drifts": [], "pits": [], "crumbles": [], "sunlit": []}
	var themes: Array = plan["themes"]
	var shade := {}
	var sand := {}
	# Shade: the walks under the colonnades, the aisles and the alleys (a
	# hand-built room's: its colonnade roofs and awnings, manticore_rooms.gd).
	for i in infos.size():
		var info: Dictionary = infos[i]
		var rows: Array = info["rows"]
		var size: Vector2i = info["size"]
		var at0: Vector2i = info["pos"]
		var shape := String(info.get("shape", ""))
		var th := String(themes[i])
		var hand := info.has("hand")
		if hand:
			for t in info.get("marks", {}).get("shade", []):
				shade[t] = true
			size = Vector2i.ZERO  # (no shade by its shape)
		for y in size.y:
			for x in size.x:
				if not Rooms.open_at(rows, x, y):
					continue
				var dark := false
				match shape:
					"court":
						dark = x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1
					"colonnade":
						if size.x >= size.y:
							dark = y <= 1 or y >= size.y - 2
						else:
							dark = x <= 1 or x >= size.x - 2
					"alleys":
						for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
							var yy: int = y + d.y
							var xx: int = x + d.x
							if yy >= 0 and xx >= 0 and yy < size.y and xx < size.x and String(rows[yy])[xx] == "#":
								dark = true
				if dark:
					shade[at0 + Vector2i(x, y)] = true
		# The sun lies across the open rooms: courts, naves, the big hall (a
		# hand-built room built round one: its "sun").
		if (hand and info.get("sun", false)) or (not hand and (shape in ["court", "colonnade"] or (info["role"] == "gallery" and String(info.get("puzzle", "")) == "" and not th.begins_with("hall_")))):
			var r: Rect2 = info["rect"]
			var vertical := r.size.x >= r.size.y  # (a north-south band, moving east and west)
			var wpx := float(SUN["width"]) * CELL
			var lo := (r.position.x if vertical else r.position.y) + wpx * 0.5
			var hi := (r.end.x if vertical else r.end.y) - wpx * 0.5
			if hi > lo:
				out["suns"].append({"rect": r, "vertical": vertical, "lo": lo, "hi": hi, "w": wpx, "phase": randf(), "room": i})
	# Sand: drifts in open rooms (more where burrowers wait), pits, cracked
	# flagstones; a hand-built room holds its own, or none (_hand_plan).
	var open_rooms: Array = []
	for i in infos.size():
		if not infos[i].has("hand") and _fits(infos[i], String(themes[i])):
			open_rooms.append(i)
	_hand_plan(plan, infos, floor_num, out, sand)
	open_rooms.shuffle()
	var n_drift := randi_range(int(SAND["drifts"][0]), int(SAND["drifts"][1]))
	for k in mini(n_drift, open_rooms.size() * 2):
		var i: int = open_rooms[k % open_rooms.size()]
		_drift(infos[i], sand, randi_range(int(SAND["drift_size"][0]), int(SAND["drift_size"][1])), Vector2i(-1, -1))
	# The hand-built rooms' furnishings, and the creatures of their burrows and nests.
	_furnish(plan, infos, floor_num, out)
	# Burrowers start in sand: theirs, or a drift made round them.
	for m in plan["monsters"]:
		if String(m[0]) != "burrower":
			continue
		var t := grid_tile(m[1])
		var room := _room_of(infos, t)
		if room < 0:
			continue
		if not sand.has(t):
			_drift(infos[room], sand, 6, t - Vector2i(infos[room]["pos"]))
	var used_pit := {}
	if floor_num >= int(SAND["pits_from"]):
		var n_pit := randi_range(int(SAND["pits"][0]), int(SAND["pits"][1]))
		for i in open_rooms:
			if out["pits"].size() >= n_pit:
				break
			if String(Themes.get_theme(String(themes[i]))["feature"]) == "trap":
				continue  # (a trap room keeps its whole floor for its set piece)
			var t := _clear_tile(infos[i], links, i, 1)
			if t == Vector2i(-1, -1):
				continue
			out["pits"].append({"pos": _world(t), "r": float(SAND["pit_r"]), "room": i})
			used_pit[i] = true
	if floor_num >= int(SAND["crumble_from"]):
		var n_cr := randi_range(int(SAND["crumbles"][0]), int(SAND["crumbles"][1]))
		var made := 0
		for i in open_rooms:
			if made >= n_cr:
				break
			var t := _clear_tile(infos[i], links, i, 1)
			if t == Vector2i(-1, -1):
				continue
			for d in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i(1, 1)]:
				var u: Vector2i = t + d
				if not sand.has(u) and _open_grid(infos[i], u):
					out["crumbles"].append(u)
			made += 1
	# Monsters on a pit's sink stand at its edge instead.
	for m in plan["monsters"]:
		for pit in out["pits"]:
			if m[1].distance_to(pit["pos"]) < pit["r"] and String(m[0]) != "burrower":
				m[1] = pit["pos"] + (m[1] - pit["pos"]).normalized() * (pit["r"] + 14.0) if m[1] != pit["pos"] else pit["pos"] + Vector2(pit["r"] + 14.0, 0)
	for pit in out["pits"]:
		plan["safe_rooms"].append(Rect2(pit["pos"] - Vector2.ONE * pit["r"], Vector2.ONE * pit["r"] * 2.0))  # (no traps in a pit)
	out["shade"] = shade.keys()
	out["drifts"] = sand.keys()
	out["sunlit"] = out["sunlit"].filter(func(t): return not shade.has(t))
	plan["tower_floor"] = out
	# Sinkholes (ways_down.gd): never in a sand pit or on crumbling flagstones.
	var busy := {}
	for t in out["crumbles"]:
		busy[t] = true
	for pit in out["pits"]:
		var pt := grid_tile(pit["pos"])
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				busy[pt + Vector2i(dx, dy)] = true
	WaysDown.plan_for(plan, infos, floor_num, "manticore", {"avoid": busy})


## The hand-built rooms' own sand and sun (manticore_rooms.gd marks), added
## to `out` and `sand`: their drifts; each 3x3 block of pit a sand pit round
## its middle (from floor SAND "pits_from"; below that, a drift); their
## cracked flagstones (from floor SAND "crumble_from"); their skylights'
## patches of sun. None of it walls anything off (the maps keep stone round
## every pit: tests/parts/manticore_rooms.gd), so the planner needs no new
## reach check.
static func _hand_plan(_plan: Dictionary, infos: Array, floor_num: int, out: Dictionary, sand: Dictionary) -> void:
	var pits_on := floor_num >= int(SAND["pits_from"])
	var crumble_on := floor_num >= int(SAND["crumble_from"])
	for i in infos.size():
		var info: Dictionary = infos[i]
		if not info.has("hand"):
			continue
		var marks: Dictionary = info.get("marks", {})
		for t in marks.get("drift", []):
			sand[t] = true
		for comp in _components(marks.get("pit", [])):
			if not pits_on:
				for t in comp:
					sand[t] = true
				continue
			var mid := Vector2.ZERO
			for t in comp:
				mid += _world(t) / float(comp.size())
			out["pits"].append({"pos": mid, "r": float(SAND["pit_r"]), "room": i, "hand": true})
		if crumble_on:
			for t in marks.get("crumble", []):
				out["crumbles"].append(t)
		for t in marks.get("sunlit", []):
			out["sunlit"].append(t)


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
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if todo.has(tt + d):
					todo.erase(tt + d)
					stack.append(tt + d)
		out.append(comp)
	return out


## The rooms as they were built (manticore_rooms.gd marks): what they're
## furnished with (drawn by the props layer), their posts' looks and sizes,
## their low walls drawn as the sandstone's own (fallen columns, planters),
## their awnings and colonnade roofs (drawn over the shade), the rooms built
## round sun or shade (the Entity explains the first), and a burrower in
## each burrow, a scorpling on each nest (a monster of the room moves there
## and becomes one, from the floor it comes up on: floors.gd MONSTERS).
static func _furnish(plan: Dictionary, infos: Array, floor_num: int, out: Dictionary) -> void:
	var props_: Array = []  # {kind, tile, room}
	var covers := {}  # tile -> its low wall's kind
	var looks := {}  # tile -> a post's look
	var spots: Array = []  # [tile, room, creature]
	var awnings: Array = []
	var roofs: Array = []
	var sun_rooms: Array = []
	for i in infos.size():
		var info: Dictionary = infos[i]
		if not info.has("hand"):
			continue
		var marks: Dictionary = info.get("marks", {})
		for kind in PROPS:
			for tt in marks.get(kind, []):
				props_.append({"kind": kind, "tile": tt, "room": i})
		for kind in COVERS:
			for tt in marks.get(kind, []):
				covers[tt] = kind
		for look in POSTS:
			for tt in marks.get(look, []):
				looks[tt] = look
		for sk in SPOT_KIND:
			for tt in marks.get(sk, []):
				spots.append([tt, i, SPOT_KIND[sk]])
		awnings.append_array(marks.get("awning", []))
		roofs.append_array(marks.get("roof", []))
		if (info.get("sun", false) or marks.has("shade") or marks.has("sunlit")) and info["role"] != "entrance":
			sun_rooms.append(i)  # (not the entrance: the floor's own banner speaks there first)
	if not looks.is_empty():
		for pl in plan["pillars"]:
			var tt := grid_tile(pl["pos"])
			if looks.has(tt):
				pl["look"] = looks[tt]  # (drawn by this floor, not as a plain column: room.gd)
				if POST_R.has(looks[tt]):
					pl["r"] = float(POST_R[looks[tt]])
	# A burrower in each burrow, a scorpling on each nest.
	var Fl = load("res://scripts/floors.gd")
	spots = spots.filter(func(s): return floor_num >= int(Fl.MONSTERS[s[2]]["from"]))
	if not spots.is_empty():
		var carriers := {}  # (a monster that carries a key stays as it is)
		for d in plan.get("doors", []) + plan.get("wings", []):
			if d.has("lock_carrier"):
				carriers[int(d["lock_carrier"])] = true
		for l in plan.get("locks", []):
			if l.has("carrier"):
				carriers[int(l["carrier"])] = true
		var task: Array = load("res://scripts/objectives.gd").targets(plan.get("objective", {}))
		for mi in plan["monsters"].size():
			if task.any(func(x): return Vector2(x).distance_to(plan["monsters"][mi][1]) < CELL * 2.5):
				carriers[mi] = true  # (a task's own guards stay by it)
		var moved := {}
		for st in spots:
			var rect: Rect2 = infos[int(st[1])]["rect"]
			var at := _world(st[0])
			var best := -1
			for mi in plan["monsters"].size():
				var m: Array = plan["monsters"][mi]
				if moved.has(mi) or carriers.has(mi) or not rect.has_point(m[1]) or String(m[0]) in SPOT_KEEP:
					continue
				if best < 0 or Vector2(m[1]).distance_to(at) < Vector2(plan["monsters"][best][1]).distance_to(at):
					best = mi
			if best >= 0:
				plan["monsters"][best][0] = st[2]
				plan["monsters"][best][1] = at
				moved[best] = true
	out["props"] = props_
	out["covers"] = covers
	out["awnings"] = awnings
	out["roofs"] = roofs
	out["sun_rooms"] = sun_rooms


## Rooms sand may lie in: ordinary rooms and courts, not the start, the stair,
## a puzzle, a scenario or a good room.
static func _fits(info: Dictionary, theme: String) -> bool:
	if not (info["role"] in ["guard", "branch", "gallery"]):
		return false
	if info["role"] == "gallery" and String(info.get("puzzle", "")) != "":
		return false
	var th: Dictionary = Themes.get_theme(theme)
	if String(th["kind"]) in ["good", "calm", "scenario", "mirror", "proving"]:
		return false
	return not (String(th["feature"]) in ["vault", "rest", "trader", "spring", "camp", "mirror", "puzzle", "scenario"])


static func _room_of(infos: Array, t: Vector2i) -> int:
	for i in infos.size():
		var r := Rect2i(infos[i]["pos"], infos[i]["size"])
		if r.has_point(t):
			return i
	return -1


static func _open_grid(info: Dictionary, g: Vector2i) -> bool:
	var lt: Vector2i = g - Vector2i(info["pos"])
	var rows: Array = info["rows"]
	if not Rooms.open_at(rows, lt.x, lt.y):
		return false
	return String(rows[lt.y])[lt.x] in ".M"


## A drift of `n` tiles grown from `seed` (local; random if (-1, -1)).
static func _drift(info: Dictionary, sand: Dictionary, n: int, seed: Vector2i) -> void:
	var tiles: Array = Rooms.open_tiles(info["rows"], 1)
	if tiles.is_empty():
		return
	var at: Vector2i = seed if seed.x >= 0 else tiles[randi() % tiles.size()]
	var at0: Vector2i = info["pos"]
	var grown: Array = [at]
	for k in n * 4:
		if grown.size() >= n:
			break
		var from: Vector2i = grown[randi() % grown.size()]
		var nx: Vector2i = from + [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP][randi() % 4]
		if not (nx in grown) and _open_grid(info, nx + at0):
			grown.append(nx)
	for t in grown:
		if _open_grid(info, t + at0):
			sand[t + at0] = true


## An open tile (grid) of room `i` with `keep` tiles of open floor round
## it, unreserved, and well away from the doorways; reserved. (-1, -1) if none.
static func _clear_tile(info: Dictionary, links: Array, i: int, keep: int) -> Vector2i:
	var rows: Array = info["rows"]
	var res: Dictionary = info["reserved"]
	var at0: Vector2i = info["pos"]
	var doors: Array = []
	for l in links:
		if int(l["c"]) == i or int(l["p"]) == i:
			var cr: Rect2i = l["link"]["corridor"]
			for y in range(cr.position.y, cr.end.y):
				for x in range(cr.position.x, cr.end.x):
					doors.append(Vector2i(x, y) - at0)
	var tiles: Array = Rooms.open_tiles(rows, keep)
	tiles.shuffle()
	for t in tiles:
		var ok := true
		for dy in range(-keep, keep + 1):
			for dx in range(-keep, keep + 1):
				var u: Vector2i = t + Vector2i(dx, dy)
				if res.has(u) or not Rooms.open_at(rows, u.x, u.y) or String(rows[u.y])[u.x] != ".":
					ok = false
		for d in doors:
			if absi(d.x - t.x) <= keep + 2 and absi(d.y - t.y) <= keep + 2:
				ok = false
		if not ok:
			continue
		for dy in range(-keep, keep + 1):
			for dx in range(-keep, keep + 1):
				res[t + Vector2i(dx, dy)] = true
		return t + at0
	return Vector2i(-1, -1)


## Wake the Sun Seals (objectives.gd place): a polished stone in each of a
## few rooms, its seal a few steps off in one of eight directions.
static func place_task(kind: String, spec: Dictionary, infos: Array, cands: Array, dist: Array, monsters: Array, floor_num: int, cell: float) -> Dictionary:
	var O = load("res://scripts/objectives.gd")
	if kind != "sunstones":
		return {}
	spec["hint"] = O.KINDS[kind]["hint"]
	var n: int = O.count_for(kind, floor_num)
	var spread: Array = O._spread(cands, n, infos, dist)
	if spread.size() < mini(n, 2):
		return {}
	for j in n:
		var ri: int = spread[j % spread.size()]
		var info: Dictionary = infos[ri]
		var rows: Array = info["rows"]
		var res: Dictionary = info["reserved"]
		var placed := false
		for attempt in 8:
			var others: Array = spec["pieces"].map(func(x): return x["pos"])
			var p: Vector2 = O._spot(info, monsters, 0, false, others, 140.0)
			if p == Vector2.INF:
				break
			var st := Vector2i(((p - Vector2(info["rect"].position)) / cell).floor())
			var dirs: Array = range(8)
			dirs.shuffle()
			for di in dirs:
				var d: Vector2i = DIRS8[di]
				var steps := 3 if (d.x == 0 or d.y == 0) else 2
				var ok := true
				for k in range(1, steps + 1):
					var u: Vector2i = st + d * k
					ok = ok and Rooms.open_at(rows, u.x, u.y) and String(rows[u.y])[u.x] in ".M"
				var seal_t: Vector2i = st + d * steps
				if not ok or res.has(seal_t):
					continue
				res[st] = true
				res[seal_t] = true
				for dd in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					res[st + dd] = true
				var face: int = (di + randi_range(2, 6)) % 8
				var axis := Vector2.RIGHT if info["size"].x >= info["size"].y else Vector2.DOWN
				spec["pieces"].append({"pos": p, "room": ri, "seal": Vector2(info["rect"].position) + (Vector2(seal_t) + Vector2(0.5, 0.5)) * cell,
					"want": di, "face": face, "charge": 0.0, "sun_a": p - axis * cell * 1.4, "sun_b": p + axis * cell * 1.4, "phase": randf()})
				placed = true
				break
			if placed:
				break
		if not placed:
			return {}
	return spec


## The Sinking Court (scenarios.gd plan): the shared marks (a run from the
## mark to the far end), and the old stones that hold: a winding path from
## one to the other, and a few more.
static func scenario_plan(kind: String, info: Dictionary, gates: Array, floor_num: int, cell: float) -> Dictionary:
	var S = load("res://scripts/scenarios.gd")
	var base: Dictionary = S.plan("collapse", info, gates, floor_num, cell)
	if base.is_empty():
		return {}
	base["kind"] = kind
	var rect: Rect2 = info["rect"]
	var rows: Array = info["rows"]
	var at0: Vector2i = info["pos"]
	var open := {}
	for t in Rooms.open_tiles(rows, 0):
		if String(rows[t.y])[t.x] in ".M":
			open[t] = true
	var a := Vector2i(((base["start"] - rect.position) / cell).floor())
	var b := Vector2i(((base["end"] - rect.position) / cell).floor())
	if not open.has(a) or not open.has(b):
		return {}
	# A random-weighted walk from the mark to the far end (Dijkstra on noise).
	var cost := {}
	for t in open:
		cost[t] = 1.0 + randf() * 3.0
	var best := {a: 0.0}
	var prev := {}
	var todo: Array = [a]
	while not todo.is_empty():
		var bi := 0
		for k in todo.size():
			if best[todo[k]] < best[todo[bi]]:
				bi = k
		var cur: Vector2i = todo[bi]
		todo.remove_at(bi)
		if cur == b:
			break
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var nx: Vector2i = cur + d
			if not open.has(nx):
				continue
			var nd: float = best[cur] + float(cost[nx])
			if not best.has(nx) or nd < best[nx]:
				best[nx] = nd
				prev[nx] = cur
				if not (nx in todo):
					todo.append(nx)
	if not prev.has(b):
		return {}
	var stones := {}
	var cur2: Vector2i = b
	while cur2 != a:
		stones[cur2] = true
		cur2 = prev[cur2]
	stones[a] = true
	for t in open:
		if randf() < float(SINK["extra"]):
			stones[t] = true
	# Around the mark and at the gate: solid ground to start and finish on.
	for t in open:
		if Vector2(t).distance_to(Vector2(a)) <= 1.5 or Vector2(t).distance_to(Vector2(b)) <= 1.0:
			stones[t] = true
	var floor_tiles: Array = []
	for t in open:
		floor_tiles.append(t + at0)
	base["stones"] = stones.keys().map(func(t): return t + at0)
	base["floor"] = floor_tiles
	base["path_len"] = best[b] / 2.5
	return base


# --- the live floor (main.tower_floor) -------------------------------------------

# (main: the game, set by main.gd: tower_floor.gd)
var spec := {}
var ways = null  # its sinkholes (ways_down.gd)
var shade := {}  # grid tile -> true
var sand := {}  # grid tile -> true (drifts, crumbled flagstones, settled quicksand)
var crumbles := {}  # grid tile -> state: 0 intact, 1 stepped on, then seconds left as it gives way (negative: gone)
var pits: Array = []
var suns: Array = []
var lights: Array = []
var sun_lights: Array = []
var light_t := 0.0
var cur_k := 1.0  # this tick's sight share (main.sight_k)
var where := ""  # "sun", "shade" or ""
var lose_t := 0.0
var swallow_cd := 0.0
var last_out := Vector2.ZERO  # the climber's last spot outside a pit
var stone_t := {}  # piece index -> time since its last counted strike
var sink := {}  # the running Sinking Court: {stones, delay, meter, s}
var redraw_t := 0.0
var crumble_tile := Vector2i(-999, -999)
var sunlit := {}  # grid tile -> true: a skylight's patch of sun (a hand-built room's)
# The hand-built rooms' furnishings (_furnish).
var props_layer: Node2D  # drawn once into the room's look (room.gd), under pillars and torches
var props: Array = []  # {kind, pos, tile, room}
var posts: Array = []  # the rooms' pillars with a look of their own: {pos, r, look}
var covers := {}  # tile -> a low wall's kind (fallen, planter): drawn by the props layer
var awning_edges: Array = []  # [from, to, outward] along each awning's rim (drawn over the shade)
var roof_edges: Array = []  # the same along each colonnade roof's rim
var awning_tiles := {}
var sun_rooms: Array = []  # rooms built round sun or shade (the Entity explains the first)


func _ready() -> void:
	z_index = -3  # on the floor, over the room, under everyone


func setup(plan: Dictionary) -> void:
	clear()
	spec = plan.get("tower_floor", {})
	for t in spec.get("shade", []):
		shade[t] = true
	for t in spec.get("drifts", []):
		sand[t] = true
	for t in spec.get("crumbles", []):
		crumbles[t] = 0.0
	for p in spec.get("pits", []):
		pits.append(p.duplicate())
	for s in spec.get("suns", []):
		suns.append(s.duplicate())
	for t in spec.get("sunlit", []):
		sunlit[t] = true
	# The sun's light, a few patches along each shaft (moved with it).
	if main.lighting != null:
		for s in suns:
			# Open to the sky: the whole court lies in a warm light.
			var rr: Rect2 = s["rect"]
			lights.append(main.lighting.add_light(rr.get_center(), maxf(rr.size.x, rr.size.y) * 0.75, Color(1.0, 0.9, 0.7), float(SUN["sky"]), 0.0))
			for k in 3:
				sun_lights.append([main.lighting.add_light(s["rect"].get_center(), 130.0, C_SUN, 0.55, 0.15), s, k])
		var ob = main.objective
		if ob != null and ob.kind == "sunstones":
			for pc in ob.pieces:
				sun_lights.append([main.lighting.add_light(pc["pos"], 90.0, C_SUN, 0.6, 0.2), pc, -1])
		# A skylight's patch of sun: a warm light over it.
		for comp in _components(sunlit.keys()):
			var mid := Vector2.ZERO
			for t in comp:
				mid += _world(t) / float(comp.size())
			lights.append(main.lighting.add_light(mid, 70.0 + 18.0 * sqrt(float(comp.size())), C_SUN, 0.5, 0.0))
	if main.player != null:
		last_out = main.player.global_position
	ways = WaysDown.make(main, self, plan)
	_setup_props(plan)
	queue_redraw()


## The rooms' furnishings (manticore_rooms.gd marks, _furnish): drawn once
## into the room's look, under pillars and torches; the awnings' and roofs'
## rims are drawn over the shade (_draw).
func _setup_props(plan: Dictionary) -> void:
	var sp: Dictionary = plan.get("tower_floor", {})
	covers = sp.get("covers", {})
	sun_rooms = sp.get("sun_rooms", []).duplicate()
	props = []
	for pr in sp.get("props", []):
		var q: Dictionary = pr.duplicate()
		q["pos"] = _world(pr["tile"])
		props.append(q)
	posts = plan.get("pillars", []).filter(func(pl): return String(pl.get("look", "")) in POSTS)
	awning_tiles = {}
	for t in sp.get("awnings", []):
		awning_tiles[t] = true
	# (a rim against a wall or a column isn't drawn: the roof meets the stone there)
	var open_rim := func(e: Array) -> bool:
		var beyond: Vector2 = (Vector2(e[0]) + Vector2(e[1])) * 0.5 + Vector2(e[2]) * CELL * 0.5
		return not main.is_solid(beyond) and not posts.any(func(pl): return Vector2(pl["pos"]).distance_to(beyond) < 2.0)
	awning_edges = _rims(sp.get("awnings", [])).filter(open_rim)
	roof_edges = _rims(sp.get("roofs", [])).filter(open_rim)
	if props_layer != null and is_instance_valid(props_layer):
		props_layer.queue_free()
	props_layer = null
	if props.is_empty() and posts.is_empty() and covers.is_empty() and sunlit.is_empty():
		return
	props_layer = Node2D.new()
	props_layer.draw.connect(_draw_props)
	if main.room_view != null:
		main.room_view.add_child(props_layer)
		main.room_view.move_child(props_layer, 0)  # (over the floor, under pillars and torches)
	else:
		add_child(props_layer)
	props_layer.queue_redraw()


## The rim of a stretch of tiles: [from, to, outward] for each tile side
## that has no tile of the stretch beyond it (world px).
static func _rims(tiles: Array) -> Array:
	var set := {}
	for t in tiles:
		set[t] = true
	var out: Array = []
	for t in tiles:
		var r := _tile_rect(t)
		if not set.has(t + Vector2i.UP):
			out.append([r.position, Vector2(r.end.x, r.position.y), Vector2.UP])
		if not set.has(t + Vector2i.DOWN):
			out.append([Vector2(r.position.x, r.end.y), r.end, Vector2.DOWN])
		if not set.has(t + Vector2i.LEFT):
			out.append([r.position, Vector2(r.position.x, r.end.y), Vector2.LEFT])
		if not set.has(t + Vector2i.RIGHT):
			out.append([Vector2(r.end.x, r.position.y), r.end, Vector2.RIGHT])
	return out


func _exit_tree() -> void:
	if props_layer != null and is_instance_valid(props_layer):
		props_layer.queue_free()
	props_layer = null


func clear() -> void:
	if props_layer != null and is_instance_valid(props_layer):
		props_layer.queue_free()
	props_layer = null
	props.clear()
	posts.clear()
	covers = {}
	awning_edges.clear()
	roof_edges.clear()
	awning_tiles = {}
	sun_rooms.clear()
	sunlit.clear()
	if main != null and main.lighting != null:
		for l in sun_lights:
			main.lighting.remove_light(l[0])
		for id in lights:
			main.lighting.remove_light(id)
	sun_lights.clear()
	lights.clear()
	shade.clear()
	sand.clear()
	crumbles.clear()
	pits.clear()
	suns.clear()
	stone_t.clear()
	sink = {}
	cur_k = 1.0
	where = ""


## Where a sun shaft's middle lies now (world, along its axis).
func _sun_at(s: Dictionary) -> float:
	var ph := fmod(Time.get_ticks_msec() / 1000.0 / float(SUN["period"]) + float(s["phase"]), 1.0)
	var k := 0.5 - 0.5 * cos(ph * TAU)
	return lerpf(float(s["lo"]), float(s["hi"]), k)


func _sun_rect(s: Dictionary) -> Rect2:
	var r: Rect2 = s["rect"]
	var c := _sun_at(s)
	var w: float = s["w"]
	return Rect2(c - w * 0.5, r.position.y, w, r.size.y) if s["vertical"] else Rect2(r.position.x, c - w * 0.5, r.size.x, w)


## A sun stone's patch of light (Wake the Sun Seals): where it is now.
func _skylight(pc: Dictionary) -> Vector2:
	var ph := fmod(Time.get_ticks_msec() / 1000.0 / float(SEAL["period"]) + float(pc["phase"]), 1.0)
	return Vector2(pc["sun_a"]).lerp(pc["sun_b"], 0.5 - 0.5 * cos(ph * TAU))


func in_sun(pos: Vector2) -> bool:
	if shade.has(grid_tile(pos)):
		return false
	if sunlit.has(grid_tile(pos)):
		return true
	for s in suns:
		if _sun_rect(s).has_point(pos) and Rect2(s["rect"]).has_point(pos):
			return true
	var ob = main.objective
	if ob != null and ob.kind == "sunstones":
		for pc in ob.pieces:
			if _skylight(pc).distance_to(pos) < float(SEAL["sun_r"]):
				return true
	return false


func in_shade(pos: Vector2) -> bool:
	return shade.has(grid_tile(pos))


func is_sand(pos: Vector2) -> bool:
	var t := grid_tile(pos)
	if sand.has(t) or (crumbles.has(t) and float(crumbles[t]) < 0.0):
		return true
	if not sink.is_empty() and sink["sunk"].has(t):
		return true
	for p in pits:
		if pos.distance_to(p["pos"]) < float(p["r"]):
			return true
	return false


func pit_at(pos: Vector2) -> Dictionary:
	for p in pits:
		if pos.distance_to(p["pos"]) < float(p["r"]):
			return p
	return {}


## main.is_solid: sand is walked on like stone.
func blocks_walking(_t: Vector2i) -> bool:
	return false

## Sand slows you (main.water_slow): a drift a little, a pit and quicksand more.
func slow_at(pos: Vector2) -> float:
	var t := grid_tile(pos)
	if not sink.is_empty() and sink["sunk"].has(t) and not sink["stones"].has(t):
		return float(SINK["slow"])
	if not pit_at(pos).is_empty():
		return float(SAND["pit_slow"])
	if sand.has(t) or (crumbles.has(t) and float(crumbles[t]) < 0.0):
		return float(SAND["slow"])
	return 1.0


## Monsters notice you from farther in the sun, from nearer in the shade (enemy.gd).
func sight_k() -> float:
	return cur_k


## reach.gd live_check: nothing here walls anything off but a sinkhole.
func reach_live(solid: PackedByteArray, size: Vector2i, _doors: Array, _opens: Dictionary) -> void:
	if ways != null and is_instance_valid(ways):
		ways.reach_live(solid, size)


## A sinkhole (the floor bot keeps off it, open or not).
func is_void(pos: Vector2) -> bool:
	return ways != null and is_instance_valid(ways) and ways.is_void(pos)


func bot_avoid() -> Array:
	return ways.bot_avoid() if ways != null and is_instance_valid(ways) else []


# --- each tick --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if main == null or main.player == null:
		return
	var p = main.player
	swallow_cd -= delta
	var pos: Vector2 = p.global_position
	# Sun or shade under the climber.
	where = "shade" if in_shade(pos) else ("sun" if in_sun(pos) else "")
	cur_k = float(SHADE["sight"]) if where == "shade" else (float(SUN["sight"]) if where == "sun" else 1.0)
	lose_t -= delta
	if where == "shade" and lose_t <= 0.0 and not p.dead:
		lose_t = 0.3
		for e in main.enemies():
			if e.is_boss() or not e.aware or e.is_attacking():
				continue
			if e.global_position.distance_to(pos) > float(SHADE["lose"]):
				e.lose_track(float(SHADE["lose_t"]), null)
	if p.dead or main.climbing:
		_tick_lights(delta)
		return
	if main.room_at >= 0 and main.room_at in sun_rooms:
		sun_rooms = []
		main.tip("manticore_rooms")  # (the first room built round sun and shade: the Entity explains)
	# Sand pits pull you toward their sink.
	var pit := pit_at(pos)
	if pit.is_empty():
		last_out = pos
	elif not p.in_air() and not p.has_bond("sandshaper"):
		var to: Vector2 = pit["pos"] - pos
		if to.length() < float(SAND["sink_r"]) and swallow_cd <= 0.0:
			_swallow(p, pit["pos"] + (last_out - pit["pos"]).normalized() * (float(pit["r"]) + 16.0))
		elif to.length() > 2.0:
			p.move_and_collide(to.normalized() * float(SAND["pull"]) * delta)
	# Cracked flagstones give way after you've crossed.
	var t := grid_tile(pos)
	if t != crumble_tile:
		if crumbles.has(crumble_tile) and float(crumbles[crumble_tile]) == 1.0:
			crumbles[crumble_tile] = float(SAND["crumble_t"]) + 1.0
		crumble_tile = t
		if crumbles.has(t) and float(crumbles[t]) == 0.0:
			crumbles[t] = 1.0
			main.sfx("stone_slide", 1.4, -12.0)
	for c in crumbles.keys():
		var v: float = crumbles[c]
		if v > 1.0:
			v -= delta
			if v <= 1.0:
				v = -1.0
				main.fx_burst(_world(c), Vector2.UP, C_SAND, 10, 90.0)
				main.sfx("spell_sand", 1.3, -10.0)
			crumbles[c] = v
	_tick_lights(delta)
	redraw_t -= delta
	if redraw_t <= 0.0:
		redraw_t = 1.0 / 30.0
		queue_redraw()


func _tick_lights(delta: float) -> void:
	light_t -= delta
	if light_t > 0.0 or main.lighting == null:
		return
	light_t = 0.1
	for l in sun_lights:
		if int(l[2]) < 0:
			main.lighting.move_light(l[0], _skylight(l[1]))
			continue
		var s: Dictionary = l[1]
		var r := _sun_rect(s).intersection(s["rect"])
		var f := (int(l[2]) + 0.5) / 3.0
		main.lighting.move_light(l[0], r.position + Vector2(r.size.x * 0.5, r.size.y * f) if s["vertical"] else r.position + Vector2(r.size.x * f, r.size.y * 0.5))


## The sand swallows the climber: it hurts, and spits them out at `to`.
func _swallow(p, to: Vector2) -> void:
	swallow_cd = 1.2
	main.fx_burst(p.global_position, Vector2.UP, C_SAND, 18, 160.0)
	main.fx_text(p.global_position + Vector2(0, -40), String(TEXT["swallowed"]), C_SAND.lightened(0.2))
	main.sfx("spell_sand", 0.8, -2.0)
	p.receive_attack(float(SAND["swallow"]) + float(SAND["swallow_per_floor"]) * main.floor_num, null, true)
	if not p.dead:
		p.global_position = main.walkable_point(to, to, 14.0) if not main.is_solid(to) else last_out
		p.last_safe = p.global_position
		p.reset_physics_interpolation()


## A melee swing (player.gd): nothing of the floor's own to strike here (the
## task's stones go through objective.gd).
func strike(_from: Vector2, _dir: Vector2, _reach: float, _arc_deg: float) -> void:
	pass


# --- the task: Wake the Sun Seals (objective.gd hands it over) ----------------------

func task_tick(ob, delta: float, _p, _hurt: bool) -> void:
	if ob.kind != "sunstones":
		return
	for i in ob.pieces.size():
		var pc: Dictionary = ob.pieces[i]
		stone_t[i] = float(stone_t.get(i, 9.0)) + delta
		if pc["state"] == "done":
			continue
		var lit := stone_lit(pc)
		if lit and int(pc["face"]) == int(pc["want"]):
			pc["charge"] = float(pc["charge"]) + delta
			pc["state"] = "doing"
			if float(pc["charge"]) >= float(SEAL["charge"]):
				ob._piece_done(pc)
				main.fx_text(pc["seal"] + Vector2(0, -36), String(TEXT["seal"]), C_SUN)
				main.light_flash(pc["seal"], C_SUN, 1.6, 1.6, 0.4)
				main.sfx("puzzle_solve", 1.2, -4.0)
				if main.lighting != null:
					lights.append(main.lighting.add_light(pc["seal"], 110.0, C_SUN, 0.6, 0.3))
		else:
			pc["charge"] = maxf(0.0, float(pc["charge"]) - delta * 0.5)
			pc["state"] = "todo" if float(pc["charge"]) <= 0.0 else "doing"


## Is the sun on this stone now?
func stone_lit(pc: Dictionary) -> bool:
	return _skylight(pc).distance_to(pc["pos"]) < float(SEAL["near"])


func task_strike(ob, from: Vector2, dir: Vector2, reach: float, arc_deg: float) -> void:
	if ob.kind != "sunstones":
		return
	for i in ob.pieces.size():
		var pc: Dictionary = ob.pieces[i]
		if pc["state"] == "done":
			continue
		var to: Vector2 = pc["pos"] - from
		if to.length() > reach + 22.0 or absf(dir.angle_to(to)) > deg_to_rad(arc_deg + 20.0):
			continue
		if float(stone_t.get(i, 9.0)) < float(SEAL["gap"]):
			continue
		stone_t[i] = 0.0
		pc["face"] = (int(pc["face"]) + 1) % 8
		main.sfx("mirror_turn", 1.0, -2.0)
		main.fx_burst(pc["pos"], Vector2.UP, C_POLISH, 6, 80.0)


# --- the scenario: The Sinking Court (scenarios.gd hands it over) --------------------

func scenario_begin(s: Dictionary, _host) -> void:
	var stones := {}
	for t in s["stones"]:
		stones[t] = true
	var start_t := grid_tile(s["start"])
	var delay := {}
	for t in s["floor"]:
		if not stones.has(t):
			delay[t] = float(SINK["grace"]) + Vector2(t).distance_to(Vector2(start_t)) / float(SINK["speed"])
	sink = {"stones": stones, "delay": delay, "sunk": {}, "meter": 0.0, "hits": 0}
	s["limit"] = float(s.get("path_len", 8.0)) / float(SINK["pace"]) + float(SINK["spare"])


func scenario_tick(s: Dictionary, delta: float, p, host) -> void:
	if sink.is_empty():
		host._finish(s, "none")
		return
	if not Rect2(s["rect"]).grow(-4.0).has_point(p.global_position):
		_settle()
		host._finish(s, "none", String(TEXT["left"]))
		return
	var delay: Dictionary = sink["delay"]
	var sunk: Dictionary = sink["sunk"]
	for t in delay.keys():
		if s["t"] >= float(delay[t]):
			sunk[t] = true
			delay.erase(t)
			if randf() < 0.3:
				main.fx_burst(_world(t), Vector2.UP, C_SAND, 5, 70.0)
	var pt := grid_tile(p.global_position)
	if sunk.has(pt) and not sink["stones"].has(pt) and not p.in_air():
		sink["meter"] = float(sink["meter"]) + float(SINK["drag"]) * delta
		if float(sink["meter"]) >= 1.0:
			sink["meter"] = 0.0
			sink["hits"] = int(sink["hits"]) + 1
			main.fx_burst(p.global_position, Vector2.UP, C_SAND, 18, 160.0)
			main.fx_text(p.global_position + Vector2(0, -40), String(TEXT["swallowed"]), C_SAND.lightened(0.2))
			main.sfx("spell_sand", 0.8, -2.0)
			p.receive_attack(float(SINK["dmg"]) + float(SINK["dmg_per_floor"]) * main.floor_num, null, true)
			var best: Vector2i = pt
			var best_d := INF
			for st in sink["stones"]:
				var d := Vector2(st).distance_squared_to(Vector2(pt))
				if d < best_d and Vector2(st).distance_squared_to(Vector2(grid_tile(s["end"]))) <= Vector2(pt).distance_squared_to(Vector2(grid_tile(s["end"]))) + 4.0:
					best_d = d
					best = st
			if not p.dead:
				p.global_position = _world(best)
				p.reset_physics_interpolation()
	else:
		sink["meter"] = maxf(0.0, float(sink["meter"]) - delta)
	if p.global_position.distance_to(s["end"]) < 30.0:
		var hits: int = sink["hits"]
		_settle()
		host._finish(s, "gold" if hits <= int(SINK["gold_hits"]) and s["t"] <= float(s["limit"]) * float(SINK["gold_share"]) else ("silver" if hits <= int(SINK["silver_hits"]) else "bronze"))
	elif s["t"] >= float(s["limit"]):
		p.receive_attack(15.0, null, true)
		_settle()
		host._finish(s, "none")


## The quicksand settles into soft sand once it's over.
func _settle() -> void:
	if sink.is_empty():
		return
	for t in sink["sunk"]:
		if not sink["stones"].has(t):
			sand[t] = true
	sink = {}


func scenario_title(_s: Dictionary) -> String:
	return String(TEXT["sinking"])


func scenario_status(s: Dictionary) -> Dictionary:
	if sink.is_empty():
		return {}
	return {"title": String(TEXT["sinking"]), "line": String(TEXT["sinking_line"]) % [int(sink["hits"]), maxi(0, int(ceil(float(s.get("limit", 0.0)) - s["t"])))]}


# --- the floor bot (tests/floor_bot_driver.gd) ----------------------------------------

func bot_step(_bot) -> Dictionary:
	return {}


## The bot's grid: pits cost a detour; their sinks are walked round.
func bot_grid(astar: AStarGrid2D, _bot) -> void:
	for p in pits:
		var c := grid_tile(p["pos"])
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var t := c + Vector2i(dx, dy)
				if astar.region.has_point(t) and not astar.is_point_solid(t):
					astar.set_point_weight_scale(t, 4.0 if (dx != 0 or dy != 0) else 12.0)


## The task's next step: turn the nearest stone that faces wrong; wait by
## one that faces right for the sun to come round.
func bot_task(bot) -> Dictionary:
	var ob = main.objective
	if ob.kind != "sunstones":
		return {}
	var pc: Dictionary = bot._nearest(ob.pieces.filter(func(x): return x["state"] != "done"))
	if pc.is_empty():
		return {}
	if int(pc["face"]) != int(pc["want"]):
		return {"pos": pc["pos"], "act": "strike", "why": "a sun stone"}
	var away: Vector2 = Vector2(pc["pos"]) - Vector2(DIRS8[int(pc["want"])]).normalized() * 40.0
	return {"pos": main.walkable_point(pc["pos"], away, 12.0), "act": "stand", "r": 16.0, "why": "the sun, on a stone"}


# --- drawing ------------------------------------------------------------------------

func _draw() -> void:
	if main == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var view: Rect2 = main.room_view._view_rect() if main.room_view != null else Rect2(-1e6, -1e6, 2e6, 2e6)
	var b := Draw.Batch.new()
	# Shade: a cool dark wash.
	for tile in shade:
		var r := _tile_rect(tile)
		if view.intersects(r) and not main._is_solid_tile(tile.x, tile.y):
			b.rect(r, Color(C_SHADE, 0.28))
	# Colonnade roofs and awnings: their rims over the shade they cast.
	for e in roof_edges:
		if view.has_point(e[0]) or view.has_point(e[1]):
			_roof_rim(b, e)
	for e in awning_edges:
		if view.has_point(e[0]) or view.has_point(e[1]):
			_awning_rim(b, e, t)
	# Sand drifts, crumbled flagstones, settled quicksand.
	for tile in sand:
		var r := _tile_rect(tile)
		if view.intersects(r):
			_sand_tile(b, r, tile, t)
	for tile in crumbles:
		var r := _tile_rect(tile)
		if not view.intersects(r):
			continue
		var v: float = crumbles[tile]
		if v < 0.0:
			_sand_tile(b, r, tile, t)
		else:
			_cracked(b, r, tile, v)
	for p in pits:
		if view.has_point(p["pos"]):
			_pit(b, p["pos"], float(p["r"]), t)
	# The sun: a warm bright band moving over the court.
	for s in suns:
		var r := _sun_rect(s).intersection(s["rect"])
		if not view.intersects(r):
			continue
		for wr in main.room_info[int(s["room"])]["walk"]:
			var c: Rect2 = r.intersection(wr)
			if c.has_area():
				b.rect(c, Color(C_SUN, 0.22))
				b.rect(c.grow_individual(0, 0, 0, -c.size.y * 0.5) if not s["vertical"] else c.grow_individual(0, 0, -c.size.x * 0.5, 0), Color(C_SUN, 0.06))
		# Its edges, and motes of dust turning in the light.
		var e0 := r.position
		var e1 := r.position + (Vector2(0, r.size.y) if s["vertical"] else Vector2(r.size.x, 0))
		b.line(e0, e1, Color(C_SUN, 0.3), 2.0)
		var e2 := r.end - (Vector2(0, r.size.y) if s["vertical"] else Vector2(r.size.x, 0))
		b.line(e2, r.end, Color(C_SUN, 0.3), 2.0)
		for k in 6:
			var ph := fmod(t * 0.13 + k * 0.17, 1.0)
			var q := r.position + Vector2(r.size.x * fmod(k * 0.37 + ph * 0.3, 1.0), r.size.y * ph)
			b.circle(q, 1.6, Color(1.0, 0.97, 0.85, 0.6 * sin(ph * PI)), 6)
	# The quicksand of the Sinking Court, and its stones.
	if not sink.is_empty():
		for tile in sink["sunk"]:
			if not sink["stones"].has(tile):
				var r := _tile_rect(tile)
				if view.intersects(r):
					_quicksand(b, r, tile, t)
		for tile in sink["stones"]:
			var r := _tile_rect(tile)
			if view.intersects(r):
				_old_stone(b, r)
	elif main.scenarios != null:
		for s in main.scenarios.list:
			if String(s["kind"]) == "sinking" and s["state"] == "idle":
				for tile in s["stones"]:
					var r := _tile_rect(tile)
					if view.intersects(r):
						_old_stone(b, r)
	# The task's stones, seals and the light they throw.
	var ob = main.objective
	if ob != null and ob.kind == "sunstones":
		for pc in ob.pieces:
			_sun_stone(b, pc, t)
	# Where the climber stands: a small sun or a shade sign at their feet.
	var p = main.player
	if p != null and not p.dead:
		var c: Vector2 = p.global_position + Vector2(0, 16)
		if where == "sun":
			b.arc(c, 7.0, 0.0, TAU, 14, Color(C_SUN, 0.85), 1.5)
			for k in 8:
				var a := k * TAU / 8.0 + t * 0.5
				b.line(c + Vector2.from_angle(a) * 9.0, c + Vector2.from_angle(a) * 12.0, Color(C_SUN, 0.7), 1.2)
		elif where == "shade":
			b.arc(c, 8.0, PI * 0.35, PI * 1.65, 14, Color(0.7, 0.72, 0.9, 0.7), 1.8)
	b.flush(self)


func _sand_tile(b, r: Rect2, tile: Vector2i, t: float) -> void:
	# The drift fills the tile, but where it meets bare floor (no sand on
	# that side) it thins out over a few pixels instead of ending in a hard
	# square edge; a corner open on two sides comes out rounded.
	var col := Color(C_SAND, 0.82)
	var e := 8.0
	var open := [not _sandy(tile + Vector2i.LEFT), not _sandy(tile + Vector2i.UP), not _sandy(tile + Vector2i.RIGHT), not _sandy(tile + Vector2i.DOWN)]
	var core := r.grow_individual(-e if open[0] else 0.0, -e if open[1] else 0.0, -e if open[2] else 0.0, -e if open[3] else 0.0)
	b.rect(core, col)
	var clear := Color(C_SAND, 0.0)
	if open[0]:
		b.grad_rect(Rect2(core.position.x - e, core.position.y, e, core.size.y), clear, col, false)
	if open[2]:
		b.grad_rect(Rect2(core.end.x, core.position.y, e, core.size.y), col, clear, false)
	if open[1]:
		b.grad_rect(Rect2(core.position.x, core.position.y - e, core.size.x, e), clear, col)
	if open[3]:
		b.grad_rect(Rect2(core.position.x, core.end.y, core.size.x, e), col, clear)
	for k in 3:
		var y := r.position.y + 8.0 + k * 11.0 + sin(t * 0.4 + tile.x * 1.7 + k) * 1.5
		b.line(Vector2(r.position.x + 4.0, y), Vector2(r.end.x - 4.0, y + 2.0), Color(C_SAND_DARK, 0.45), 1.5)
	b.circle(r.position + Vector2(10.0 + (tile.x * 7 % 20), 12.0 + (tile.y * 5 % 18)), 2.0, Color(C_SAND_DARK, 0.5), 6)


## Whether a tile holds sand (a drift, or a flagstone crumbled to sand).
func _sandy(tile: Vector2i) -> bool:
	return sand.has(tile) or float(crumbles.get(tile, 0.0)) < 0.0


func _cracked(b, r: Rect2, tile: Vector2i, v: float) -> void:
	var inner := r.grow(-2.0)
	var shake := Vector2(sin(Time.get_ticks_msec() * 0.05) * 1.5, 0) if v > 1.0 else Vector2.ZERO
	b.rect(Rect2(inner.position + shake, inner.size), C_STONE.darkened(0.15))
	var c := inner.get_center() + shake
	for k in 4:
		var a := k * 1.6 + tile.x
		b.line(c, c + Vector2.from_angle(a) * 16.0, Color(0.3, 0.22, 0.14, 0.8), 1.5)
	if v > 0.0:
		b.rect(Rect2(inner.position + shake, inner.size), Color(C_SAND, 0.25 + (0.3 if v > 1.0 else 0.0)))


func _pit(b, c: Vector2, r: float, t: float) -> void:
	b.circle(c, r + 3.0, Color(C_SAND_DARK, 0.7), 40)
	b.circle(c, r, Color(C_SAND, 0.92), 40)
	# Rings sliding inward, toward the sink.
	for k in 4:
		var ph := fmod(t * 0.25 + k * 0.25, 1.0)
		b.arc(c, r * (1.0 - ph), 0.0, TAU, 32, Color(C_SAND_DARK, 0.55 * sin(ph * PI)), 2.0)
	b.circle(c, float(SAND["sink_r"]) + 4.0, Color(0.35, 0.25, 0.14, 0.85), 20)
	b.circle(c, float(SAND["sink_r"]), Color(0.18, 0.12, 0.08), 18)


func _quicksand(b, r: Rect2, tile: Vector2i, t: float) -> void:
	b.rect(r, Color(0.7, 0.55, 0.32, 0.95))
	var c := r.get_center()
	var ph := fmod(t * 0.6 + (tile.x + tile.y) * 0.3, 1.0)
	b.arc(c, 4.0 + ph * 14.0, 0.0, TAU, 16, Color(0.45, 0.33, 0.18, 0.6 * (1.0 - ph)), 1.5)


func _old_stone(b, r: Rect2) -> void:
	var inner := r.grow(-3.0)
	b.rect(inner.grow(1.5), Palette.OUTLINE)
	b.rect(inner, C_STONE.lightened(0.08))
	b.line(inner.position, Vector2(inner.end.x, inner.position.y), C_STONE.lightened(0.3), 1.5)


func _sun_stone(b, pc: Dictionary, t: float) -> void:
	var c: Vector2 = pc["pos"]
	var done: bool = pc["state"] == "done"
	# The skylight's patch of sun drifting over it.
	var sky := _skylight(pc)
	b.circle(sky, float(SEAL["sun_r"]), Color(C_SUN, 0.18), 32)
	b.circle(sky, float(SEAL["sun_r"]) * 0.6, Color(C_SUN, 0.12), 24)
	# The seal in the floor.
	var sc: Vector2 = pc["seal"]
	var charge := 1.0 if done else clampf(float(pc["charge"]) / float(SEAL["charge"]), 0.0, 1.0)
	b.circle(sc, 15.0, Palette.OUTLINE, 24)
	b.circle(sc, 13.0, C_STONE.darkened(0.25), 24)
	b.arc(sc, 9.0, 0.0, TAU, 20, Color(C_SUN.darkened(0.3), 0.8), 1.5)
	for k in 6:
		var a := k * TAU / 6.0
		b.line(sc + Vector2.from_angle(a) * 4.0, sc + Vector2.from_angle(a) * 9.0, Color(C_SUN.darkened(0.35), 0.8), 1.2)
	if charge > 0.0:
		b.circle(sc, 13.0 * charge, Color(C_SUN, 0.5 + 0.4 * charge), 20)
	# The beam: when the sun is on the stone, it throws the light the way it faces.
	var d := Vector2(DIRS8[int(pc["face"])]).normalized()
	if not done and stone_lit(pc):
		var reach := CELL * float(SEAL["beam"]) * (1.0 if int(pc["face"]) % 2 == 0 else 0.95)
		var end: Vector2 = c + d * reach
		for step in range(1, 13):
			var q: Vector2 = c + d * reach * step / 12.0
			if main.is_solid(q):
				end = q
				break
		b.line(c, end, Color(C_SUN, 0.35), 9.0)
		b.line(c, end, Color(1.0, 0.98, 0.85, 0.85), 3.0)
	# The stone: a polished slab on a plinth, its face showing which way it turns.
	b.circle(c + Vector2(0, 8), 13.0, Color(0, 0, 0, 0.3), 16)
	b.rect(Rect2(c + Vector2(-11, 2), Vector2(22, 8)), C_STONE.darkened(0.3))
	var side := d.orthogonal()
	var face := PackedVector2Array([c + side * 10.0 - d * 3.0 + Vector2(0, -4), c + side * 10.0 + d * 3.0 + Vector2(0, -4), c - side * 10.0 + d * 3.0 + Vector2(0, -4), c - side * 10.0 - d * 3.0 + Vector2(0, -4)])
	b.polygon(face, Palette.OUTLINE)
	var face2 := PackedVector2Array()
	for q in face:
		face2.append(c + Vector2(0, -4) + (q - c - Vector2(0, -4)) * 0.8)
	b.polygon(face2, C_POLISH if not done else C_SUN)
	b.line(c + Vector2(0, -4), c + Vector2(0, -4) + d * 12.0, Color(C_SUN.darkened(0.2), 0.9), 2.0)
	if not done:
		b.arc(c, 22.0, 0.0, TAU, 24, Color(C_SUN, 0.15 + 0.15 * sin(t * 3.0)), 1.5)


# --- the hand-built rooms' furnishings (manticore_rooms.gd) ----------------------------------

## The strip just inside a rim (see _rims), `depth` px deep.
static func _rim_rect(e: Array, depth: float) -> Rect2:
	var r := Rect2(Vector2(e[0]), Vector2.ZERO).expand(Vector2(e[1]))
	var out: Vector2 = e[2]
	if out == Vector2.UP:
		return Rect2(r.position, Vector2(r.size.x, depth))
	if out == Vector2.DOWN:
		return Rect2(r.position - Vector2(0, depth), Vector2(r.size.x, depth))
	if out == Vector2.LEFT:
		return Rect2(r.position, Vector2(depth, r.size.y))
	return Rect2(r.position - Vector2(depth, 0), Vector2(depth, r.size.y))


## A colonnade's roof seen from below its edge: a stone lintel along the rim.
func _roof_rim(b, e: Array) -> void:
	b.box(_rim_rect(e, 6.0), LOOK["stone"], Draw.Shade.SLAB)
	var inner: Vector2 = -Vector2(e[2])
	b.line(Vector2(e[0]) + inner * 6.5, Vector2(e[1]) + inner * 6.5, Color(0, 0, 0, 0.25), 1.5)


## An awning's or a hanging cloth's edge: a striped valance with a scalloped
## hem stirring a little, a pole where its run turns or ends.
func _awning_rim(b, e: Array, t: float) -> void:
	var r := _rim_rect(e, 8.0)
	var along_x := r.size.x >= r.size.y
	var n := 4
	var h := _hash(grid_tile(r.get_center()))
	var sway := sin(t * 1.3 + h * 6.0) * 0.8
	var out: Vector2 = e[2]
	for k in n:
		var piece := Rect2(r.position + (Vector2(r.size.x * k / n, 0) if along_x else Vector2(0, r.size.y * k / n)), Vector2(r.size.x / n, r.size.y) if along_x else Vector2(r.size.x, r.size.y / n))
		var col: Color = LOOK["cloth"] if (k + int(h * 7.0)) % 2 == 0 else LOOK["cloth_b"]
		b.box(piece, col, Draw.Shade.CLOTH)
		b.circle(piece.get_center() + out * (4.0 + sway), 3.6, col.darkened(0.12), 8)
	var dir := (Vector2(e[1]) - Vector2(e[0])).normalized()
	for p in [Vector2(e[0]), Vector2(e[1])]:
		var side := dir if p == Vector2(e[0]) else -dir
		# (a pole where the rim turns or the awning ends: no awning just past this end of it)
		if not awning_tiles.has(grid_tile(p - side * 4.0 - out * 4.0)):
			b.disc(p + side * 3.0 - out * 4.0, 3.0, LOOK["pole"], Draw.Shade.WOOD)


## The grid tiles a rect covers.
static func _tiles_of(r: Rect2) -> Array:
	var out: Array = []
	var a := grid_tile(r.position + Vector2(1, 1))
	var c := grid_tile(r.end - Vector2(1, 1))
	for y in range(a.y, c.y + 1):
		for x in range(a.x, c.x + 1):
			out.append(Vector2i(x, y))
	return out


## room.gd asks for each low wall: a fallen column or a planter is drawn by
## the props layer instead of as a plain block (tower_floor.gd draw_cover).
func draw_cover(_room_view, _batch, r: Rect2) -> bool:
	if covers.is_empty():
		return false
	for tt in _tiles_of(r):
		if not covers.has(tt):
			return false
	return true


## The props that stand still (props_layer, drawn once): lit from the
## top-left like everything else (shade.gd through draw_util.gd's Batch).
func _draw_props() -> void:
	if main == null or props_layer == null or not is_instance_valid(props_layer):  # (taken down: its layer may still draw once before it goes)
		return
	var b := Draw.Batch.new()
	# Skylights' patches of sun, the frame's shadow across them.
	for tile in sunlit:
		var r := _tile_rect(tile)
		b.rect(r, Color(LOOK["sunlit"], 0.2))
		b.rect(r.grow(-5.0), Color(LOOK["sunlit"], 0.12))
		if (tile.x + tile.y) % 2 == 0:
			b.line(Vector2(r.position.x + 4.0, r.get_center().y), Vector2(r.end.x - 4.0, r.get_center().y), Color(0.3, 0.2, 0.1, 0.12), 2.0)
		else:
			b.line(Vector2(r.get_center().x, r.position.y + 4.0), Vector2(r.get_center().x, r.end.y - 4.0), Color(0.3, 0.2, 0.1, 0.12), 2.0)
	for pr in props:
		var pos: Vector2 = pr["pos"]
		var h := _hash(pr["tile"])
		match String(pr["kind"]):
			"rug":
				var rr := _tile_rect(pr["tile"]).grow(-2.0)
				b.box(rr, LOOK["rug"], Draw.Shade.CLOTH)
				b.rect(rr.grow(-4.0), LOOK["rug_b"].darkened(0.1))
				b.rect(rr.grow(-6.0), LOOK["rug"].darkened(0.08))
				var c := rr.get_center()
				b.polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), LOOK["rug_b"])
			"bones":
				b.soft(pos + Vector2(3, 4), Vector2(14, 8), Color(0, 0, 0, 0.18))
				for k in 2:
					var a := h * 6.0 + k * 1.9
					var off := Vector2(k * 4.0 - 2.0, k * 3.0)
					var p0 := pos + Vector2.from_angle(a) * 9.0 + off
					var p1 := pos - Vector2.from_angle(a) * 9.0 + off
					b.bar(p0, p1, LOOK["bone"], 3.0, Draw.Shade.TUBE)
					b.disc(p0, 2.6, LOOK["bone"], Draw.Shade.BALL)
					b.disc(p1, 2.6, LOOK["bone"], Draw.Shade.BALL)
				if h > 0.5:
					var sk := pos + Vector2(cos(h * 9.0), sin(h * 9.0)) * 8.0
					b.disc(sk, 5.0, LOOK["bone"], Draw.Shade.BALL)
					b.dot(sk + Vector2(-2, 0), 1.2, Color(0.15, 0.1, 0.06))
					b.dot(sk + Vector2(2, 0), 1.2, Color(0.15, 0.1, 0.06))
			"mosaic":
				b.circle(pos, 15.0, LOOK["stone_dark"], 24)
				b.circle(pos, 13.0, LOOK["mosaic_b"], 24)
				b.circle(pos, 7.0, LOOK["mosaic"], 16)
				for k in 8:
					var a := k * TAU / 8.0
					b.line(pos + Vector2.from_angle(a) * 8.0, pos + Vector2.from_angle(a) * 12.5, LOOK["mosaic"], 2.2)
			"nest":
				b.soft(pos + Vector2(3, 4), Vector2(19, 13), Color(0, 0, 0, 0.25))
				b.disc(pos, 15.0, LOOK["nest"], Draw.Shade.SOFT)
				b.disc(pos, 9.0, LOOK["nest"].darkened(0.3), Draw.Shade.SOFT)
				for k in 7:
					var a := h * 5.0 + k * TAU / 7.0
					b.line(pos + Vector2.from_angle(a) * 8.0, pos + Vector2.from_angle(a + 0.6) * 16.0, LOOK["nest"].lightened(0.15), 1.5)
				for k in 3:
					b.disc(pos + Vector2.from_angle(h * 4.0 + k * 2.1) * 4.0, 2.6, LOOK["bone"].darkened(0.08), Draw.Shade.BALL)
	for pl in posts:
		_draw_post(b, pl)
	if main.room_view != null:
		for rect in main.room_view.blocks:
			if draw_cover(null, null, rect):
				_draw_cover_piece(b, rect)
	b.flush(props_layer)


## A pillar with a look of its own (solid: main.gd pillars).
func _draw_post(b, pl: Dictionary) -> void:
	var pos: Vector2 = pl["pos"]
	var r: float = pl["r"]
	var h := _hash(grid_tile(pos))
	match String(pl["look"]):
		"column":
			# A fluted sandstone column on its square plinth.
			b.contact(pos + Vector2(3, 7), r * 1.05)
			b.box(Rect2(pos - Vector2(r, r) * 0.95, Vector2(r, r) * 1.9), LOOK["stone_dark"], Draw.Shade.SLAB)
			b.disc(pos, r * 0.78, LOOK["stone"], Draw.Shade.BALL)
			for k in 8:
				var a := k * TAU / 8.0
				b.line(pos + Vector2.from_angle(a) * r * 0.35, pos + Vector2.from_angle(a) * r * 0.72, Color(LOOK["stone_dark"], 0.55), 1.2)
			b.arc(pos, r * 0.78, PI * 1.0, PI * 1.5, 10, Color(LOOK["stone_hi"], 0.7), 1.5)
		"statue":
			# A stone manticore crouched on its plinth: a lion's body, a maned
			# head, the scorpion's tail curled up over its back.
			b.contact(pos + Vector2(3, 9), r * 1.15)
			b.box(Rect2(pos + Vector2(-r, -r * 0.4), Vector2(r * 2.0, r * 1.5)), LOOK["stone_dark"], Draw.Shade.SLAB)
			b.oval(pos + Vector2(0, 2), Vector2(r * 0.55, r * 0.85), 0.0, LOOK["stone"], Draw.Shade.BALL)
			for k in 9:
				var a := PI + k * PI / 8.0
				b.disc(pos + Vector2(0, -r * 0.55) + Vector2.from_angle(a) * r * 0.42, r * 0.2, LOOK["stone"].darkened(0.08), Draw.Shade.BALL)
			b.disc(pos + Vector2(0, -r * 0.62), r * 0.32, LOOK["stone"].lightened(0.06), Draw.Shade.BALL)
			var tail := [pos + Vector2(0, r * 0.8), pos + Vector2(r * 0.6, r * 0.5), pos + Vector2(r * 0.75, -r * 0.1), pos + Vector2(r * 0.45, -r * 0.5)]
			for k in 3:
				b.bar(tail[k], tail[k + 1], LOOK["stone"].darkened(0.04 * k), 4.0 - k * 0.6, Draw.Shade.TUBE)
			var tip: Vector2 = tail[3]
			b.poly(PackedVector2Array([tip + Vector2(-4, 1), tip + Vector2(2, -7), tip + Vector2(4, 2)]), LOOK["stone_hi"], 1.2, Draw.Shade.SLAB)
		"obelisk":
			# A broken obelisk: its square shaft snapped off, the top lying beside it.
			b.contact(pos + Vector2(3, 8), r)
			b.box(Rect2(pos - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), LOOK["stone_dark"], Draw.Shade.SLAB)
			b.box(Rect2(pos - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), LOOK["stone"], Draw.Shade.SLAB)
			b.poly(PackedVector2Array([pos + Vector2(-r * 0.55, -r * 0.55), pos + Vector2(-r * 0.1, -r * 0.8), pos + Vector2(r * 0.2, -r * 0.45), pos + Vector2(r * 0.55, -r * 0.7),
				pos + Vector2(r * 0.55, -r * 0.2), pos + Vector2(-r * 0.55, -r * 0.2)]), LOOK["stone_hi"], 1.2, Draw.Shade.SLAB)
			for k in 2:
				b.line(pos + Vector2(-r * 0.3, r * 0.05 + k * 6.0), pos + Vector2(r * 0.3, r * 0.05 + k * 6.0), Color(LOOK["stone_dark"], 0.7), 1.2)
			var side := 1.0 if h > 0.5 else -1.0
			var chunk := pos + Vector2(side * r * 1.05, r * 0.7)
			b.poly(PackedVector2Array([chunk + Vector2(-6, -4), chunk + Vector2(6, -6), chunk + Vector2(8, 3), chunk + Vector2(-5, 5)]), LOOK["stone"].darkened(0.05), 1.2, Draw.Shade.SLAB)
		"palm":
			# A palm in its planter: fronds fanned out over a stone box.
			b.soft(pos + Vector2(10, 12), Vector2(26, 18), Color(0, 0, 0, 0.26))
			b.box(Rect2(pos - Vector2(13, 13), Vector2(26, 26)), LOOK["stone_dark"], Draw.Shade.SLAB)
			b.rect(Rect2(pos - Vector2(9, 9), Vector2(18, 18)), LOOK["trunk"].darkened(0.45))
			b.disc(pos, 5.0, LOOK["trunk"], Draw.Shade.BALL)
			for k in 7:
				var a := h * TAU + k * TAU / 7.0
				var frond := pos + Vector2.from_angle(a) * 23.0
				b.oval(pos.lerp(frond, 0.55), Vector2(11.0, 4.5), a, LOOK["palm"] if k % 2 == 0 else LOOK["palm_dark"].lightened(0.1), Draw.Shade.CLOTH)
				b.line(pos, frond, Color(LOOK["palm_dark"], 0.8), 1.0)
		"fountain":
			# A dry fountain: a round basin silted with sand, a cracked spout.
			b.contact(pos + Vector2(3, 6), r * 1.1)
			b.disc(pos, r, LOOK["stone"], Draw.Shade.SLAB)
			b.circle(pos, r * 0.74, LOOK["stone_dark"], 24)
			b.disc(pos + Vector2(1, 1), r * 0.66, C_SAND.darkened(0.08), Draw.Shade.SOFT)
			b.disc(pos, r * 0.24, LOOK["stone"].lightened(0.05), Draw.Shade.BALL)
			b.line(pos + Vector2(-r * 0.7, -r * 0.2), pos + Vector2(-r * 0.95, -r * 0.45), Color(LOOK["stone_dark"], 0.8), 1.2)
		"dial":
			# A sun dial: a round stone face, hour marks, the gnomon's shadow.
			b.contact(pos + Vector2(3, 6), r)
			b.disc(pos, r, LOOK["stone"], Draw.Shade.SLAB)
			for k in 6:
				var a := PI + k * PI / 5.0
				b.line(pos + Vector2.from_angle(a) * r * 0.62, pos + Vector2.from_angle(a) * r * 0.85, Color(LOOK["stone_dark"], 0.85), 1.4)
			b.line(pos, pos + Vector2.from_angle(PI * (1.2 + 0.6 * h)) * r * 0.75, Color(0, 0, 0, 0.35), 3.0)
			b.poly(PackedVector2Array([pos + Vector2(-2, 2), pos + Vector2(0, -r * 0.6), pos + Vector2(2, 2)]), LOOK["stone_dark"], 1.0, Draw.Shade.SLAB)
		"urn":
			# A tall urn: a round clay belly, its neck and lip, a painted band.
			b.contact(pos + Vector2(3, 7), r)
			b.disc(pos + Vector2(0, 2), r * 0.95, LOOK["clay"], Draw.Shade.BALL)
			b.arc(pos + Vector2(0, 2), r * 0.6, PI * 0.15, PI * 0.85, 10, LOOK["clay"].darkened(0.35), 2.0)
			b.box(Rect2(pos + Vector2(-4, -r - 2.0), Vector2(8, 7)), LOOK["clay"].darkened(0.1), Draw.Shade.SLAB)
			b.oval(pos + Vector2(0, -r - 2.0), Vector2(6, 2.5), 0.0, LOOK["clay"].lightened(0.12), Draw.Shade.BALL)


## A low wall of the sandstone's own: a fallen column (its drums lying in a
## row) or a planter of dry thorn.
func _draw_cover_piece(b, r: Rect2) -> void:
	var tile := grid_tile(r.get_center())
	var kind := String(covers.get(tile, "fallen"))
	var h := _hash(grid_tile(r.position))
	match kind:
		"fallen":
			var along_x := r.size.x > CELL + 1.0 or not (covers.has(tile + Vector2i.UP) or covers.has(tile + Vector2i.DOWN))
			var a := Vector2(r.position.x + 3.0, r.get_center().y) if along_x else Vector2(r.get_center().x, r.position.y)
			var c := Vector2(r.end.x - 3.0, r.get_center().y) if along_x else Vector2(r.get_center().x, r.end.y)
			if not along_x:
				if not covers.has(tile + Vector2i.UP):
					a.y += 3.0
				if not covers.has(tile + Vector2i.DOWN):
					c.y -= 3.0
			b.soft((a + c) * 0.5 + Vector2(5, 9), Vector2(absf(c.x - a.x), absf(c.y - a.y)) * 0.5 + Vector2(14, 14), Color(0, 0, 0, 0.3))
			b.bar(a, c, LOOK["stone"], 26.0, Draw.Shade.TUBE)
			var len_ := a.distance_to(c)
			var dir := (c - a).normalized()
			var n := maxi(1, int(round(len_ / 20.0)))
			for k in range(1, n):
				var q := a + dir * len_ * k / n
				b.line(q + dir.orthogonal() * 11.0, q - dir.orthogonal() * 11.0, Color(LOOK["stone_dark"], 0.7), 1.5)
			if h > 0.4 and along_x:
				b.circle(c - dir * 2.0, 9.0, Color(LOOK["stone_hi"], 0.55), 14)  # (a broken end)
		"planter":
			var box := r.grow(-3.0)
			b.soft(box.get_center() + Vector2(5, 8), box.size * 0.55, Color(0, 0, 0, 0.3))
			b.box(box, LOOK["stone"], Draw.Shade.SLAB)
			b.rect(box.grow(-4.0), LOOK["trunk"].darkened(0.5))
			var n := maxi(1, int(round(maxf(r.size.x, r.size.y) / CELL)))
			for i in n:
				var c := r.get_center() + (Vector2(-r.size.x * 0.5 + (i + 0.5) * r.size.x / n, 0) if r.size.x >= r.size.y else Vector2(0, -r.size.y * 0.5 + (i + 0.5) * r.size.y / n))
				b.disc(c + Vector2(cos(h * 7.0 + i) * 3.0, -2.0), 7.0, LOOK["thorn"], Draw.Shade.BALL)
				for k in 5:
					var a := k * TAU / 5.0 + h * 3.0 + i
					b.line(c + Vector2.from_angle(a) * 4.0, c + Vector2.from_angle(a) * 11.0, LOOK["thorn"].darkened(0.25), 1.2)


static func _hash(tt: Vector2i) -> float:
	return fmod(abs(sin(float(tt.x) * 12.9898 + float(tt.y) * 78.233)) * 43758.5453, 1.0)
