extends "res://scripts/towers/tower_floor.gd"
## The Chimera's tower, the Thornwild: grown caves, dens and grottoes
## (towers/organic.gd) joined by passages the roots have pushed through
## (they bulge and wander: shape_plan adds the bulges), drawn as rounded
## rock and root with no straight wall in sight (paint). Its own system is
## LIVING THORNS:
##   thorn walls   hedges of thorn across a passage. Any blow cuts them (two
##                 blows, or one finishing blow), fire burns them at once, and
##                 they grow back after a while (never onto anyone standing
##                 there). Like a cracked wall, but alive. Any weapon cuts
##                 them, so they may stand on the way to the stair.
##   closing       some thickets stand open as you pass, then grow closed
##                 behind you: cut your way back out.
##   brambles      patches of bramble on the floor slow whoever walks them,
##                 and a foe knocked into them bleeds.
##   spore pods    glowing pods: strike one, walk into it, burn it or knock a
##                 foe into it and it bursts into a cloud: green poisons
##                 whoever stands in it (you and foes alike), blue calms the
##                 foes in it for a while (they wander and don't attack until struck).
## Every room is hand-built (scripts/towers/chimera_rooms.gd, placed by
## scripts/tower_rooms.gd: the floor's layout stays random). The rooms'
## marks become their own thorn walls, closing thickets, brambles and pods
## (_hand_plan: no random brambles or pods on a hand-built room; the thorn
## walls and thickets across the passages stay random), their glowworms'
## light, and their props (_furnish: hollow trees, toadstools, shrine stones,
## standing stones, root arches, fallen logs and pools, bones, ferns, vines,
## caps and nests; a lurker's bush brings a briar, ferns a leafmantis, a
## nest a hydra whelp). paint rounds every room's outline the same way, so a
## hand-built room still reads as a grown cave. A room that isn't hand-built
## (a painted room switched on for this tower, or a placeholder: never on
## purpose) keeps the old ways: random brambles and pods, the carved shapes.
## This is the tower's floor script (floor_styles.gd "module", the hooks of
## scripts/towers/tower_floor.gd): it carves the caves (carve), lays the
## thorns over each plan (shape_plan), runs them as main.tower_floor, paints
## the grown rock (paint_layout), and runs the tower's own task, the Hungry
## Grove (towers/heartroots.gd: cutting its roots withers every thorn), and
## its scenario, the Closing Thicket (towers/tower_scenarios.gd), whose
## thorns grow through this node.

const Rooms := preload("res://scripts/rooms.gd")
const Themes := preload("res://scripts/themes.gd")
const Organic := preload("res://scripts/towers/organic.gd")
const Heartroots := preload("res://scripts/towers/heartroots.gd")
const TowerScenarios := preload("res://scripts/towers/tower_scenarios.gd")
const PATH := "res://scripts/towers/chimera_floor.gd"
const Palette := preload("res://scripts/palette.gd")
const WaysDown := preload("res://scripts/ways_down.gd")

const Draw := preload("res://scripts/draw_util.gd")
const Depth := preload("res://scripts/depth.gd")

const ORIGIN := Vector2(80, 100)  # (floors.gd ORIGIN)
const CELL := 40.0

## walls / closing: [[up to floor, how many]]; hp: blows a thorn wall takes
## (a finishing blow counts double); regrow / regrow_fire: seconds until a
## cut / burnt wall grows back; close_after: seconds after you've passed
## before a closing thicket shuts; brambles: [[up to floor, rooms]],
## patch: [least, most] tiles, slow: how much they slow (a share of speed),
## bleed: a knocked foe's bleed (per half second, seconds), knock: how hard
## it must be knocked; pods: [least, most] a floor, calm_share: how many are
## calming, cloud: radius, seconds, poison damage per half second, calm
## seconds; bulge: the chance a passage tile grows a pocket beside it.
static var RULES := {
	"walls": [[2, 1], [5, 2], [99, 3]], "closing": [[2, 0], [6, 1], [99, 2]], "hp": 2, "regrow": 24.0, "regrow_fire": 40.0, "close_after": 0.8,
	"brambles": [[3, 1], [7, 2], [99, 3]], "patch": [3, 6], "slow": 0.55, "bleed": [3.0, 3.0], "knock": 110.0,
	"pods": [2, 4], "pods_from": 2, "calm_share": 0.4, "cloud_r": 64.0, "cloud_t": 5.0, "poison": 4.0, "calm_t": 6.0,
	"bulge": 0.3,
}
static var TEXT := {
	"cut": "Cut through",
	"burnt": "The thorns burn away",
	"regrow": "The thorns grow back",
	"closes": "The thicket grows closed behind you",
	"knock": "Thorns. A blow will cut them, or fire",
	"withered": "Every thorn on the floor withers",
	"poison": "Choking spores!",
	"calm": "Soothing spores",
}

## The hand-built rooms' furnishings (chimera_rooms.gd), their colours.
static var LOOK := {
	"bark": Color(0.36, 0.26, 0.17), "bark_dark": Color(0.2, 0.14, 0.09), "leaf": Color(0.28, 0.46, 0.2), "leaf_dark": Color(0.16, 0.3, 0.12),
	"cap": Color(0.72, 0.3, 0.24), "cap_spot": Color(0.95, 0.9, 0.78), "stem": Color(0.88, 0.84, 0.7),
	"stone": Color(0.46, 0.5, 0.42), "stone_hi": Color(0.62, 0.66, 0.55), "moss": Color(0.34, 0.52, 0.22),
	"rune": Color(0.6, 0.95, 0.7), "water": Color(0.08, 0.16, 0.14), "water_hi": Color(0.35, 0.6, 0.55),
	"bone": Color(0.88, 0.85, 0.74), "fern": Color(0.3, 0.55, 0.24), "vine": Color(0.24, 0.42, 0.18),
	"small_cap": Color(0.85, 0.72, 0.5), "nest": Color(0.42, 0.32, 0.2), "glow": Color(0.62, 1.0, 0.72),
}
## The props a room's map can hold that are drawn on the floor (walked over),
## the solid ones (pillars with a look of their own), and the low walls drawn
## their own way (chimera_rooms.gd LEGEND).
const PROPS := ["bones", "ferns", "vines", "caps", "nest", "glow"]
const POSTS := ["tree", "mushroom", "shrine", "stone", "arch"]
const COVERS := ["log", "pool"]
## How big each post stands (its pillar's reach, px); the rest keep theirs.
const POST_R := {"tree": 18.0, "mushroom": 15.0, "shrine": 16.0, "stone": 14.0, "arch": 13.0}
## A spot's own creature (from the floor it comes up on: floors.gd MONSTERS),
## and what never turns into one.
const SPOT_KIND := {"lurk": "briar", "mantis": "leafmantis", "whelp": "hydra"}
const SPOT_KEEP := ["chimera"]
## A hand-built room's thorn wall is cut into pieces of at most this many
## tiles (each cut, burnt and regrown on its own).
const THORN_PIECE := 3

var on := false
var hr = null  # the floor's Hungry Grove in play (towers/heartroots.gd), when it's the task
var cleaned := {}  # scenarios already tidied after they ended
var data := {}
var ways = null  # its root hollow (ways_down.gd)
var thorns: Array = []  # {tiles, rect, kind, state ("grown", "cut", "open", "closing", "withered"), hp, t, fire, body, passed}
var bramble := {}  # Vector2i -> true
var pods: Array = []  # {pos, kind, burst}
var clouds: Array = []  # {pos, r, t, kind, tick}
var calmed := {}  # enemy -> seconds left
var check_t := 0.0
var redraw_t := 0.0
var withered := false
# The hand-built rooms' furnishings (_furnish).
var props_layer: Node2D  # drawn once into the room's look (room.gd), under pillars and torches
var props: Array = []  # {kind, pos, tile, room}
var posts: Array = []  # the rooms' pillars with a look of their own: {pos, r, look}
var covers := {}  # tile -> a low wall's kind (log, pool): drawn by the props layer
var tip_rooms: Array = []  # rooms built round the thorns (the Entity explains the first)
var lights: Array = []  # light ids: the glowworms', the pods'
var cuts := 0  # (tests)
var burns := 0
var regrown := 0


# --- planning (floors.gd) ---------------------------------------------------------------

static func step_for(table: Array, floor_num: int) -> int:
	for row in table:
		if floor_num <= int(row[0]):
			return int(row[1])
	return int(table[-1][1])


## Lays the Thornwild's features on a planned floor: passages that bulge,
## thorn walls and closing thickets across passages, bramble patches and
## spore pods in the rooms. Writes plan["thornwild"].
## The tower's room shapes (floor_styles.gd SHAPE_MODULES): caves, dens, grottoes.
static func carve(shape: String, size: Vector2i) -> Array:
	return Organic.carve(shape, size)


## Lays the Thornwild's features over a planned floor (floors.gd): passages
## that bulge, thorn walls and closing thickets across passages, bramble
## patches and spore pods in the rooms. Writes plan["thornwild"] and
## plan["tower_floor"].
static func shape_plan(plan: Dictionary, infos: Array, links: Array, floor_num: int, _tower: Dictionary) -> void:
	plan["tower_floor"] = {"module": PATH}
	var out := {"thorns": [], "brambles": [], "pods": []}
	var walk: Array = plan["walk"]
	var taken := {}
	for r in walk:
		for t in _tiles(r):
			taken[t] = true
	# Passages the roots pushed through: a pocket here and there beside them.
	var proving := bool(plan.get("proving", false))  # (floor 6, the Proving: no random bulges or thickets; its rooms are hand-built)
	for l in ([] if proving else links):
		var link: Dictionary = l["link"]
		var cr: Rect2i = link["corridor"]
		var ew: bool = int(link["side_c"]) >= 2
		var own := {}
		for y in range(cr.position.y, cr.end.y):
			for x in range(cr.position.x, cr.end.x):
				own[Vector2i(x, y)] = true
		var n := cr.size.x if ew else cr.size.y
		for i in range(1, n - 1):
			if randf() >= float(RULES["bulge"]):
				continue
			var side := -1 if randf() < 0.5 else 2
			var t := cr.position + (Vector2i(i, side) if ew else Vector2i(side, i))
			var ok := not taken.has(t)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := t + Vector2i(dx, dy)
					if q != t and taken.has(q) and not own.has(q):
						ok = false
			if ok:
				taken[t] = true
				walk.append(Rect2(ORIGIN + Vector2(t) * CELL, Vector2(CELL, CELL)))
	# Thorn walls and closing thickets across the middle of passages.
	var cands: Array = links.map(func(l): return l["link"]).filter(func(k): return (Rect2i(k["corridor"]).size.x if int(k["side_c"]) >= 2 else Rect2i(k["corridor"]).size.y) >= 3)
	cands.shuffle()
	var walls := 0 if proving else step_for(RULES["walls"], floor_num)
	var closing := 0 if proving else step_for(RULES["closing"], floor_num)
	for link in cands:
		var kind := ""
		if walls > 0:
			kind = "wall"
			walls -= 1
		elif closing > 0:
			kind = "closing"
			closing -= 1
		else:
			break
		var cr: Rect2i = link["corridor"]
		var ew: bool = int(link["side_c"]) >= 2
		var n := cr.size.x if ew else cr.size.y
		var mid := n / 2
		var tiles: Array = []
		for j in 2:
			tiles.append(cr.position + (Vector2i(mid, j) if ew else Vector2i(j, mid)))
		out["thorns"].append({"tiles": tiles, "kind": kind, "corridor": link["rect"]})
		plan["doorways"].append(link["rect"])  # (traps keep off it)
	# Brambles in some rooms, clear of what matters.
	var keep: Array = plan.get("keep", []) + [plan.get("stair", Vector2.INF), plan.get("start", Vector2.INF)]
	var order: Array = range(1, infos.size())
	order.shuffle()
	var rooms_b := step_for(RULES["brambles"], floor_num)
	for i in order:
		if rooms_b <= 0:
			break
		var info: Dictionary = infos[i]
		if info.has("hand"):
			continue  # (a hand-built room holds its own brambles, or none: _hand_plan)
		var th: Dictionary = Themes.get_theme(String(info["theme"]))
		if th["kind"] in ["good", "calm", "scenario", "mirror"] or th["feature"] in ["trap", "puzzle", "objective", "trader", "rest"] or info["role"] == "stair":
			continue
		if info["role"] == "gallery" and info.get("puzzle", "") != "":
			continue
		var opens: Array = Rooms.open_tiles(info["rows"], 1).filter(func(t): return not info["reserved"].has(t))
		if opens.size() < 12:
			continue
		var seed_t: Vector2i = opens[randi() % opens.size()]
		var patch: Array = [seed_t]
		var want := randi_range(int(RULES["patch"][0]), int(RULES["patch"][1]))
		for tries in 30:
			if patch.size() >= want:
				break
			var from: Vector2i = patch[randi() % patch.size()]
			var nt: Vector2i = from + [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][randi() % 4]
			if nt in opens and not nt in patch:
				patch.append(nt)
		var world: Array = []
		for t in patch:
			var at: Vector2 = Vector2(info["rect"].position) + (Vector2(t) + Vector2(0.5, 0.5)) * CELL
			if keep.any(func(k): return Vector2(k).distance_to(at) < CELL * 1.2):
				continue
			world.append(info["pos"] + t)
		if world.size() >= 2:
			out["brambles"].append({"room": i, "tiles": world})
			rooms_b -= 1
	# Spore pods.
	if floor_num >= int(RULES["pods_from"]):
		var n_pods := randi_range(int(RULES["pods"][0]), int(RULES["pods"][1]))
		order.shuffle()
		for i in order:
			if out["pods"].size() >= n_pods:
				break
			var info: Dictionary = infos[i]
			if info.has("hand"):
				continue  # (a hand-built room grows its own pods, or none: _hand_plan)
			var th: Dictionary = Themes.get_theme(String(info["theme"]))
			if th["kind"] in ["scenario", "mirror"] or th["feature"] in ["puzzle", "trader", "rival"] or (info["role"] == "gallery" and info.get("puzzle", "") != ""):
				continue
			var opens: Array = Rooms.open_tiles(info["rows"], 1).filter(func(t): return not info["reserved"].has(t))
			opens.shuffle()
			for t in opens:
				var at: Vector2 = Vector2(info["rect"].position) + (Vector2(t) + Vector2(0.5, 0.5)) * CELL
				if keep.any(func(k): return Vector2(k).distance_to(at) < CELL * 1.5) or plan["monsters"].any(func(m): return Vector2(m[1]).distance_to(at) < CELL * 1.5):
					continue
				info["reserved"][t] = true
				out["pods"].append({"pos": at, "kind": "calm" if randf() < float(RULES["calm_share"]) else "poison", "room": i})
				break
	# The hand-built rooms' own thorns, thickets, brambles and pods, their
	# props, and the creatures of their bushes, ferns and nests.
	var moved := _hand_plan(plan, infos, floor_num, out)
	# A thicket lurker waits beside the brambles if it can (the better to pull you in).
	var btiles: Array = []
	for b in out["brambles"]:
		btiles.append_array(b["tiles"])
	for mi in plan["monsters"].size():
		var m: Array = plan["monsters"][mi]
		if not String(m[0]) in ["briar", "leafmantis"] or moved.has(mi):
			continue  # (one in a hand-built room's own bush or ferns stays there)
		# (never in a puzzle's hall: a bush that won't budge would stand in the puzzle's way)
		var in_puzzle := false
		for info in infos:
			if info["role"] == "gallery" and info.get("puzzle", "") != "" and Rect2(info["rect"]).has_point(m[1]):
				in_puzzle = true
		if in_puzzle:
			m[0] = "thornhound"
			continue
		if btiles.is_empty():
			continue
		var best := Vector2.INF
		for bt in btiles:
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q: Vector2i = bt + d
				if not taken.has(q) or q in btiles:
					continue
				var at := ORIGIN + (Vector2(q) + Vector2(0.5, 0.5)) * CELL
				if at.distance_to(m[1]) < CELL * 6.0 and (best == Vector2.INF or at.distance_to(m[1]) < best.distance_to(m[1])):
					best = at
		if best != Vector2.INF and not keep.any(func(k): return Vector2(k).distance_to(best) < CELL):
			m[1] = best
	plan["thornwild"] = out
	# A root hollow (ways_down.gd): clear of the thorns, brambles and pods.
	var busy := {}
	for th in out.get("thorns", []):
		for tt in th["tiles"]:
			for d in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				busy[tt + d] = true
	for b in out.get("brambles", []):
		for tt in b["tiles"]:
			busy[tt] = true
	for pd in out.get("pods", []):
		var pt := Vector2i(((Vector2(pd["pos"]) - ORIGIN) / CELL).floor())
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				busy[pt + Vector2i(dx, dy)] = true
	WaysDown.plan_for(plan, infos, floor_num, "chimera", {"avoid": busy})


## The hand-built rooms' own living thorns (chimera_rooms.gd marks), added
## to `out`: their thorn walls (each straight stretch cut into pieces of
## THORN_PIECE tiles at most), their closing thickets (from RULES "closing"
## floors on; open floor below), their brambles (one patch a room), their
## spore pods (from RULES "pods_from"); then their furnishings (_furnish).
## None of it walls anything off (the maps keep a way round every thorn:
## tests/parts/chimera_rooms.gd), and reach.gd counts thorns as passable as
## it always has. Returns the monsters moved onto a room's own spots.
static func _hand_plan(plan: Dictionary, infos: Array, floor_num: int, out: Dictionary) -> Dictionary:
	var closing_on := step_for(RULES["closing"], floor_num) > 0
	var pods_on := floor_num >= int(RULES["pods_from"])
	for i in infos.size():
		var info: Dictionary = infos[i]
		if not info.has("hand"):
			continue
		var marks: Dictionary = info.get("marks", {})
		for kind in ["thorn", "closing"]:
			if kind == "closing" and not closing_on:
				continue
			for piece in pieces(marks.get(kind, [])):
				var r := _tile_rect(piece[0])
				for tt in piece:
					r = r.merge(_tile_rect(tt))
				var th := {"tiles": piece, "kind": "wall" if kind == "thorn" else "closing", "corridor": r.grow(8.0), "room": i, "hand": true}
				out["thorns"].append(th)
				plan["doorways"].append(r)  # (traps keep off it)
		if marks.has("bramble"):
			out["brambles"].append({"room": i, "tiles": marks["bramble"].duplicate(), "hand": true})
		if pods_on:
			for tt in marks.get("pod", []):
				out["pods"].append({"pos": _world(tt), "kind": "calm" if tt in marks.get("calm", []) else "poison", "room": i, "hand": true})
	return _furnish(plan, infos, floor_num, out)


## Thorn tiles cut into the pieces that grow as one wall each: the runs
## along a row (two tiles or more), then what's left down each column, each
## run cut into pieces of THORN_PIECE tiles at most.
static func pieces(tiles: Array) -> Array:
	var set := {}
	for tt in tiles:
		set[tt] = true
	var out: Array = []
	var sorted: Array = tiles.duplicate()
	sorted.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	var used := {}
	for horiz in [true, false]:
		if not horiz:
			sorted.sort_custom(func(a, b): return a.x < b.x or (a.x == b.x and a.y < b.y))
		for t0 in sorted:
			if used.has(t0):
				continue
			var step := Vector2i.RIGHT if horiz else Vector2i.DOWN
			if set.has(t0 - step) and not used.has(t0 - step):
				continue  # (not the start of its run)
			var run: Array = []
			var tt: Vector2i = t0
			while set.has(tt) and not used.has(tt):
				run.append(tt)
				tt += step
			if horiz and run.size() < 2:
				continue  # (a lone tile joins its column's run)
			var n := ceili(float(run.size()) / float(THORN_PIECE))
			for k in n:
				var a := run.size() * k / n
				var b := run.size() * (k + 1) / n
				var piece: Array = run.slice(a, b)
				for q in piece:
					used[q] = true
				out.append(piece)
	return out


static func _world(t: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(t) + Vector2(0.5, 0.5)) * CELL


static func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(t) * CELL, Vector2(CELL, CELL))


static func grid_tile(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor((pos.x - ORIGIN.x) / CELL)), int(floor((pos.y - ORIGIN.y) / CELL)))


## The rooms as they were built (chimera_rooms.gd marks): what they're
## furnished with (drawn by the props layer), their posts' looks and sizes,
## their low walls drawn their own way (logs, pools), their glowworms, the
## rooms built round the thorns (the Entity explains the first), and a briar
## in each lurker's bush, a leafmantis in its ferns, a hydra whelp on each
## nest (a monster of the room moves there and becomes one, from the floor
## it comes up on: floors.gd MONSTERS). Returns the monsters moved.
static func _furnish(plan: Dictionary, infos: Array, floor_num: int, out: Dictionary) -> Dictionary:
	var props_: Array = []  # {kind, tile, room}
	var covers_ := {}  # tile -> its low wall's kind
	var looks := {}  # tile -> a post's look
	var spots: Array = []  # [tile, room, creature]
	var tips: Array = []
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
				covers_[tt] = kind
		for look in POSTS:
			for tt in marks.get(look, []):
				looks[tt] = look
		for sk in SPOT_KIND:
			for tt in marks.get(sk, []):
				spots.append([tt, i, SPOT_KIND[sk]])
		if info["role"] != "entrance" and ["thorn", "closing", "bramble", "pod"].any(func(k): return marks.has(k)):
			tips.append(i)  # (not the entrance: the floor's own banner speaks there first)
	if not looks.is_empty():
		for pl in plan["pillars"]:
			var tt := grid_tile(pl["pos"])
			if looks.has(tt):
				pl["look"] = looks[tt]  # (drawn by this floor, not as a plain column: room.gd)
				if POST_R.has(looks[tt]):
					pl["r"] = float(POST_R[looks[tt]])
	var moved := {}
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
	out["covers"] = covers_
	out["tip_rooms"] = tips
	return moved


static func _tiles(r: Rect2) -> Array:
	var out: Array = []
	var a := Vector2i(((r.position - ORIGIN) / CELL).round())
	var b := Vector2i(((r.end - ORIGIN) / CELL).round())
	for y in range(a.y, b.y):
		for x in range(a.x, b.x):
			out.append(Vector2i(x, y))
	return out


# --- running (main.gd) ------------------------------------------------------------------

func _ready() -> void:
	z_index = -1  # (on the floor, under the bodies)


func setup(plan: Dictionary) -> void:
	_clear()
	if main == null:
		return
	data = plan.get("thornwild", {})
	if data.is_empty() or not main.layout_on:
		return
	on = true
	for th in data["thorns"]:
		var t := add_thorn(th["tiles"], String(th["kind"]))
		t["corridor"] = th.get("corridor", Rect2())
	for b in data["brambles"]:
		for t in b["tiles"]:
			bramble[t] = true
	for p0 in data["pods"]:
		var p: Dictionary = p0.duplicate()
		p["burst"] = false
		if p0.get("hand", false) and main.lighting != null:
			# (a hand-built room's pod glows for real: its light goes when it bursts)
			p["light"] = main.lighting.add_light(p["pos"], 64.0, Color(0.5, 0.62, 1.0) if p["kind"] == "calm" else Color(0.6, 0.92, 0.32), 0.35, 0.3)
		pods.append(p)
	ways = WaysDown.make(main, self, plan)
	_setup_props(plan)
	queue_redraw()


## The rooms' furnishings (chimera_rooms.gd marks, _furnish): drawn once
## into the room's look, under pillars and torches; the glowworms' light.
func _setup_props(plan: Dictionary) -> void:
	var sp: Dictionary = plan.get("thornwild", {})
	covers = sp.get("covers", {})
	tip_rooms = sp.get("tip_rooms", []).duplicate()
	props = []
	for pr in sp.get("props", []):
		var q: Dictionary = pr.duplicate()
		q["pos"] = _world(pr["tile"])
		props.append(q)
	posts = plan.get("pillars", []).filter(func(pl): return String(pl.get("look", "")) in POSTS)
	if main.lighting != null:
		# Each patch of glowworms: a cool green light under it.
		var glow: Array = props.filter(func(pr): return pr["kind"] == "glow").map(func(pr): return pr["tile"])
		for comp in _components(glow):
			var mid := Vector2.ZERO
			for tt in comp:
				mid += _world(tt) / float(comp.size())
			lights.append(main.lighting.add_light(mid, 80.0 + 20.0 * sqrt(float(comp.size())), LOOK["glow"], 0.45, 0.15))
	if props_layer != null and is_instance_valid(props_layer):
		props_layer.queue_free()
	props_layer = null
	if props.is_empty() and posts.is_empty() and covers.is_empty():
		return
	props_layer = Node2D.new()
	props_layer.draw.connect(_draw_props)
	if main.room_view != null:
		main.room_view.add_child(props_layer)
		main.room_view.move_child(props_layer, 0)  # (over the floor, under pillars and torches)
	else:
		add_child(props_layer)
	props_layer.queue_redraw()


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


func _exit_tree() -> void:
	if props_layer != null and is_instance_valid(props_layer):
		props_layer.queue_free()
	props_layer = null


func clear() -> void:
	_clear()


func paint_layout(rv, batch) -> bool:
	return paint(rv, batch)


func slow_at(pos: Vector2) -> float:
	return slow(pos)


func _clear() -> void:
	if props_layer != null and is_instance_valid(props_layer):
		props_layer.queue_free()
	props_layer = null
	props.clear()
	posts.clear()
	covers = {}
	tip_rooms.clear()
	if main != null and main.lighting != null:
		for l in lights:
			main.lighting.remove_light(l)
		for pd in pods:
			if pd.has("light"):
				main.lighting.remove_light(pd["light"])
	lights.clear()
	for th in thorns:
		_drop_body(th)
	thorns.clear()
	bramble.clear()
	pods.clear()
	clouds.clear()
	calmed.clear()
	withered = false
	on = false
	cuts = 0
	burns = 0
	regrown = 0
	queue_redraw()


## A thorn wall over `tiles` (grid tiles): kind "wall" (grown), "closing"
## (open until you've passed), or "scenario" (grown, never regrows: the
## closing thicket's own). Returns it.
func add_thorn(tiles: Array, kind: String) -> Dictionary:
	var r := Rect2(main.room.position + Vector2(tiles[0]) * CELL, Vector2(CELL, CELL))
	for t in tiles:
		r = r.merge(Rect2(main.room.position + Vector2(t) * CELL, Vector2(CELL, CELL)))
	var th := {"tiles": tiles.duplicate(), "rect": r, "kind": kind, "state": "open" if kind == "closing" else "cut", "hp": int(RULES["hp"]), "t": 0.0,
		"fire": false, "body": null, "passed": false, "seed": randi() % 1000}
	thorns.append(th)
	if kind != "closing":
		_grow(th, true)
	return th


func _grow(th: Dictionary, quiet := false) -> void:
	th["state"] = "grown"
	th["hp"] = int(RULES["hp"])
	th["fire"] = false
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Rect2(th["rect"]).get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Rect2(th["rect"]).size
	shape.shape = box
	body.add_child(shape)
	main.add_child(body)
	th["body"] = body
	_set_path(th, true)
	if not quiet:
		regrown += 1
		main.fx_burst(Rect2(th["rect"]).get_center(), Vector2.UP, Color(0.4, 0.6, 0.3), 10, 90.0)
	queue_redraw()


## Monsters' paths go round a grown thorn wall where they can (it costs
## them dearly), but it never cuts the path grid in two: what lies behind
## thorns stays reachable, as reach.gd sees it.
const PATH_COST := 30.0


func _set_path(th: Dictionary, closed: bool) -> void:
	if main.astar == null:
		return
	for t in th["tiles"]:
		if main.astar.region.has_point(t) and not main._is_solid_tile(t.x, t.y):
			main.astar.set_point_weight_scale(t, PATH_COST if closed else 1.0)


func _drop_body(th: Dictionary) -> void:
	if th.get("body") != null and is_instance_valid(th["body"]):
		th["body"].collision_layer = 0
		th["body"].queue_free()
	th["body"] = null


## Cuts (or burns) a thorn wall away; it grows back later unless it's withered.
func cut(th: Dictionary, fire := false) -> void:
	if th["state"] != "grown":
		return
	th["state"] = "cut"
	th["fire"] = fire
	th["t"] = float(RULES["regrow_fire"] if fire else RULES["regrow"])
	_drop_body(th)
	_set_path(th, false)
	var c: Vector2 = Rect2(th["rect"]).get_center()
	if fire:
		burns += 1
		main.fx_burst(c, Vector2.UP, Color(1.0, 0.55, 0.25), 18, 160.0)
		main.fx_text(c + Vector2(0, -30), TEXT["burnt"], Color(1.0, 0.65, 0.35))
		main.sfx("burn", 1.1, -4.0)
	else:
		cuts += 1
		main.fx_burst(c, Vector2.ZERO, Color(0.42, 0.6, 0.3), 14, 150.0)
		main.fx_text(c + Vector2(0, -30), TEXT["cut"], Color(0.7, 0.9, 0.55))
		main.sfx("swing_light", 0.7, -4.0)
	queue_redraw()


## The hungry grove's heart-roots are cut: every thorn on the floor withers.
func wither_all() -> void:
	withered = true
	for th in thorns:
		if th["kind"] == "scenario":
			continue
		if th["state"] == "grown":
			_drop_body(th)
			_set_path(th, false)
		th["state"] = "withered"
	queue_redraw()


func remove_thorn(th: Dictionary) -> void:
	_drop_body(th)
	_set_path(th, false)
	thorns.erase(th)
	queue_redraw()


func grown() -> Array:
	return thorns.filter(func(th): return th["state"] == "grown")


## Brambles slow whoever walks them (main.gd water_slow).
func slow(pos: Vector2) -> float:
	if bramble.is_empty():
		return 1.0
	return float(RULES["slow"]) if bramble.has(main._tile_of(pos)) else 1.0


func in_bramble(pos: Vector2) -> bool:
	return bramble.has(main._tile_of(pos))


## A melee swing (player.gd): cuts thorn walls in reach, bursts pods.
func strike(from: Vector2, dir: Vector2, reach: float, arc_deg: float) -> void:
	var heavy: bool = main.player != null and bool(main.player.swing.get("heavy", false))  # (a finishing blow cuts at once)
	for th in thorns:
		if th["state"] != "grown":
			continue
		var q := _near_point(th, from)
		var to := q - from
		if to.length() > reach + 24.0 or absf(dir.angle_to(to)) > deg_to_rad(arc_deg + 25.0):
			continue
		th["hp"] -= 2 if heavy else 1
		main.fx_burst(q, -to.normalized(), Color(0.4, 0.58, 0.3), 6, 110.0)
		if th["hp"] <= 0:
			cut(th)
		else:
			main.sfx("hit_light", 0.8, -6.0)
			main.fx_text(q + Vector2(0, -26), TEXT["knock"], Color(0.7, 0.85, 0.55))
		break
	for pd in pods:
		if pd["burst"]:
			continue
		var to: Vector2 = pd["pos"] - from
		if to.length() < reach + 16.0 and absf(dir.angle_to(to)) < deg_to_rad(arc_deg + 20.0):
			burst(pd)


## A burst of fire (main.explode): burns thorns, bursts pods, flushes lurkers.
func blast(pos: Vector2, r: float) -> void:
	for th in thorns:
		if th["state"] == "grown" and _near_point(th, pos).distance_to(pos) < r + 30.0:
			cut(th, true)
	for pd in pods:
		if not pd["burst"] and Vector2(pd["pos"]).distance_to(pos) < r + 20.0:
			burst(pd)
	for e in main.enemies():
		if e.kind in ["briar", "leafmantis"] and e.global_position.distance_to(pos) < r + 50.0 and e.has_method("flush"):
			e.flush()


func _near_point(th: Dictionary, from: Vector2) -> Vector2:
	var r: Rect2 = th["rect"]
	return Vector2(clampf(from.x, r.position.x + 6.0, r.end.x - 6.0), clampf(from.y, r.position.y + 6.0, r.end.y - 6.0))


func burst(pd: Dictionary) -> void:
	if pd["burst"]:
		return
	pd["burst"] = true
	if pd.has("light") and main.lighting != null:
		main.lighting.remove_light(pd["light"])
		pd.erase("light")
	var calm: bool = pd["kind"] == "calm"
	clouds.append({"pos": pd["pos"], "r": float(RULES["cloud_r"]), "t": float(RULES["cloud_t"]), "kind": pd["kind"], "tick": 0.0})
	var col := Color(0.55, 0.65, 1.0) if calm else Color(0.6, 0.9, 0.3)
	main.fx_burst(pd["pos"], Vector2.UP, col, 18, 140.0)
	main.fx_ring(pd["pos"], col, float(RULES["cloud_r"]), 0.4, 3.0)
	main.fx_text(Vector2(pd["pos"]) + Vector2(0, -34), TEXT["calm"] if calm else TEXT["poison"], col)
	main.sfx("glass_break", 0.6, -6.0)


func _physics_process(delta: float) -> void:
	if not on or main == null or main.player == null:
		return
	_tidy_scenarios()
	if hr != null and main.objective.done and not withered:
		hr.on_complete()  # (the grove's heart is cut: the thorns recede and wither)
	var p = main.player
	var pos: Vector2 = p.global_position
	if not tip_rooms.is_empty() and main.room_at >= 0 and main.room_at in tip_rooms:
		tip_rooms = []
		main.tip("chimera_rooms")  # (the first room built round the thorns: the Entity explains)
	check_t -= delta
	if check_t <= 0.0:
		check_t = 0.1
		_tick_thorns(0.1, p)
		_tick_pods(p)
		_tick_brambles()
	_tick_clouds(delta, p)
	redraw_t -= delta
	if redraw_t <= 0.0:
		redraw_t = 1.0 / 20.0
		var view: Rect2 = main.room_view._view_rect()
		if view.has_point(pos):
			queue_redraw()


func _tick_thorns(dt: float, p) -> void:
	var pos: Vector2 = p.global_position
	for th in thorns:
		var r: Rect2 = th["rect"]
		match String(th["state"]):
			"grown":
				# Fire on the floor (a flask, burning ground, a spell) burns them.
				for f in main.flames:
					if Vector2(f["pos"]).distance_to(_near_point(th, f["pos"])) < float(f["r"]) + 8.0:
						cut(th, true)
						break
			"cut":
				if th["kind"] == "scenario":
					continue
				th["t"] -= dt
				if th["t"] <= 0.0 and not _someone_in(r):
					_grow(th)
					if pos.distance_to(r.get_center()) < 500.0:
						main.fx_text(r.get_center() + Vector2(0, -30), TEXT["regrow"], Color(0.6, 0.8, 0.45))
			"open":
				# A closing thicket: once you're through and away, it grows shut behind you.
				var cor: Rect2 = th.get("corridor", r)
				if cor.grow(4.0).has_point(pos):
					th["passed"] = true
				elif th["passed"] and pos.distance_to(r.get_center()) > CELL * 2.5:
					th["state"] = "closing"
					th["t"] = float(RULES["close_after"])
			"closing":
				th["t"] -= dt
				if th["t"] <= 0.0 and not _someone_in(r):
					_grow(th)
					th["kind"] = "wall"
					main.fx_text(r.get_center() + Vector2(0, -30), TEXT["closes"], Color(0.7, 0.9, 0.5))
					main.sfx_at(r.get_center(), "stone_thud", 1.5, -8.0)


func _someone_in(r: Rect2) -> bool:
	var p = main.player
	if r.grow(p.radius + 2.0).has_point(p.global_position):
		return true
	for e in main.enemies():
		if r.grow(e.radius).has_point(e.global_position):
			return true
	return false


func _tick_pods(p) -> void:
	for pd in pods:
		if pd["burst"]:
			continue
		if Vector2(pd["pos"]).distance_to(p.global_position) < 18.0 + p.radius:
			burst(pd)
			continue
		for e in main.enemies():
			if e.knock.length() > 120.0 and Vector2(pd["pos"]).distance_to(e.global_position) < 16.0 + e.radius:
				burst(pd)
				break


## A foe knocked into the brambles bleeds.
func _tick_brambles() -> void:
	if bramble.is_empty():
		return
	for e in main.enemies():
		if e.knock.length() > float(RULES["knock"]) and in_bramble(e.global_position) and e.bleeding <= 0.0 and e.kind != "briar":
			e.bleed(float(RULES["bleed"][0]), float(RULES["bleed"][1]))
			main.fx_text(e.global_position + Vector2(0, -e.radius - 16.0), "Bleeding", Color(0.9, 0.4, 0.35))


func _tick_clouds(delta: float, p) -> void:
	for c in clouds:
		c["t"] -= delta
		c["tick"] -= delta
		var pos: Vector2 = c["pos"]
		var r: float = c["r"]
		if c["kind"] == "calm":
			for e in main.enemies():
				if not e.is_boss() and e.global_position.distance_to(pos) < r and not e.calm:
					e.calm = true
					calmed[e] = float(RULES["calm_t"])
		elif c["tick"] <= 0.0:
			c["tick"] = 0.5
			if p.global_position.distance_to(pos) < r and not p.dead:
				p.receive_attack(float(RULES["poison"]), null, true)
			for e in main.enemies():
				if e.global_position.distance_to(pos) < r:
					e.take_hit(float(RULES["poison"]), Vector2.ZERO, 0.0)
	clouds = clouds.filter(func(c): return c["t"] > 0.0)
	for e in calmed.keys():
		calmed[e] -= delta
		if not is_instance_valid(e) or e.dead:
			calmed.erase(e)
		elif calmed[e] <= 0.0:
			e.calm = false
			calmed.erase(e)


# --- the floor bot ----------------------------------------------------------------------

## The bot's path grid: thorn walls can be cut, so it may plan through them
## (at a cost: a way round is better if there's one).
func bot_grid(astar: AStarGrid2D, _bot = null) -> void:
	for th in grown():
		for t in th["tiles"]:
			if astar.region.has_point(t) and not astar.is_point_solid(t):
				astar.set_point_weight_scale(t, 4.0)
	for t in bramble:
		if astar.region.has_point(t) and not astar.is_point_solid(t):
			astar.set_point_weight_scale(t, 2.0)


## The bot walking: a thorn wall on its way, near, is struck until it's cut.
func bot_step(bot) -> Dictionary:
	var pos: Vector2 = main.player.global_position
	for th in grown():
		var q := _near_point(th, pos)
		if q.distance_to(pos) > 70.0:
			continue
		var r: Rect2 = Rect2(th["rect"]).grow(24.0)
		for pt in bot.path:
			if r.has_point(pt):
				return {"pos": q, "act": "strike", "why": "cutting thorns"}
	return {}


# --- the tower's own task: the Hungry Grove (towers/heartroots.gd) ------------------------

static func place_task(kind: String, spec: Dictionary, infos: Array, cands: Array, dist: Array, monsters: Array, floor_num: int, cell: float) -> Dictionary:
	return Heartroots.place(spec, infos, cands, dist, monsters, floor_num, Objectives.count_for(kind, floor_num), cell)


func _grove(ob):
	if hr == null and ob.kind == "heartroots":
		hr = Heartroots.new()
		hr.host = ob
		hr.main = main
		hr.setup(ob.spec)
	return hr


func task_tick(ob, delta: float, p, hurt: bool) -> void:
	var g = _grove(ob)
	if g == null:
		return
	g.tick(delta, p, hurt)
	var goal: Array = g.arrow_target(p.global_position)  # (the arrow: the root that's awake)
	if not goal.is_empty():
		ob.target = goal
		ob.target_t = 0.3


func task_strike(ob, from: Vector2, dir: Vector2, reach: float, arc_deg: float) -> void:
	var g = _grove(ob)
	if g != null:
		g.strike(from, dir, reach, arc_deg)


func bot_task(bot) -> Dictionary:
	var g = _grove(main.objective)
	return g.bot_step(bot, main.player.global_position) if g != null else {}


# --- the tower's own scenario: the Closing Thicket (towers/tower_scenarios.gd) ---------------

static func scenario_plan(kind: String, info: Dictionary, gates: Array, floor_num: int, cell: float) -> Dictionary:
	return TowerScenarios.plan(kind, info, gates, floor_num, cell)


func scenario_begin(s: Dictionary, host) -> void:
	TowerScenarios.begin(host, s)


func scenario_tick(s: Dictionary, delta: float, p, host) -> void:
	TowerScenarios.tick(host, s, delta, p)


func scenario_title(s: Dictionary) -> String:
	return String(main.ScenariosScript.TEXT.get(s["kind"], ""))


func scenario_status(s: Dictionary) -> Dictionary:
	return TowerScenarios.status(null, s)


## A scenario that ended: the thicket withers.
func _tidy_scenarios() -> void:
	if main.scenarios == null:
		return
	for s in main.scenarios.list:
		if s["state"] == "done" and not cleaned.has(s["room"]) and s["kind"] == "thicket":
			cleaned[s["room"]] = true
			TowerScenarios.finish(main.scenarios, s)


# --- drawing ------------------------------------------------------------------------------

func _draw() -> void:
	if not on:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for th in thorns:
		_draw_thorn(th, t)
	if hr != null:
		hr.draw(self, t)
	if main.scenarios != null:
		for s in main.scenarios.list:
			if s["kind"] == "thicket":
				TowerScenarios.draw(self, s, t)
	for pd in pods:
		if not pd["burst"]:
			_draw_pod(pd, t)
	for c in clouds:
		var calm: bool = c["kind"] == "calm"
		var col := Color(0.5, 0.6, 1.0) if calm else Color(0.55, 0.85, 0.3)
		var k := clampf(float(c["t"]) / 1.0, 0.0, 1.0)
		for i in 6:
			var a := i * TAU / 6.0 + t * 0.4
			draw_circle(Vector2(c["pos"]) + Vector2.from_angle(a) * float(c["r"]) * 0.45, float(c["r"]) * 0.5, Color(col, 0.08 * k))
		draw_arc(c["pos"], c["r"], 0.0, TAU, 32, Color(col, 0.25 * k), 2.0)


func _draw_thorn(th: Dictionary, t: float) -> void:
	var r: Rect2 = th["rect"]
	var st: String = th["state"]
	var vine := Color(0.2, 0.32, 0.16)
	var thorn := Color(0.62, 0.58, 0.42)
	var sd: int = th["seed"]
	if st in ["grown", "closing"]:
		var k := 1.0
		if st == "closing":
			k = 1.0 - clampf(float(th["t"]) / float(RULES["close_after"]), 0.0, 1.0)
		draw_rect(r.grow(-2.0), Color(0.06, 0.1, 0.05, 0.85 * k))
		# Tangled stems across the gap, thorns along them.
		for i in 13:
			var a := r.position + Vector2(_h(sd, i) * r.size.x, _h(sd, i + 9) * r.size.y)
			var b := r.position + Vector2(_h(sd, i + 20) * r.size.x, _h(sd, i + 31) * r.size.y)
			var m := (a + b) * 0.5 + (b - a).orthogonal().normalized() * 6.0 * sin(t * 0.8 + i)
			var pts := PackedVector2Array([a, m, b])
			draw_polyline(pts, Color(Palette.OUTLINE, k), 5.5)
			draw_polyline(pts, Color(vine.lightened(0.12 * (i % 3)), k), 3.5)
			for j in 3:
				var q := a.lerp(b, 0.25 + 0.25 * j)
				var n := (b - a).orthogonal().normalized() * (1.0 if j % 2 == 0 else -1.0)
				draw_colored_polygon(PackedVector2Array([q - (b - a).normalized() * 2.5, q + n * 7.5 * k, q + (b - a).normalized() * 2.5]), Color(thorn, k))
		if st == "grown" and int(th["hp"]) < int(RULES["hp"]):
			draw_line(r.position + Vector2(6, 6), r.end - Vector2(6, 6), Color(0.75, 0.9, 0.6, 0.6), 2.0)
		# A leaf or two.
		for i in 5:
			var c := r.position + Vector2(_h(sd, 50 + i) * r.size.x, _h(sd, 60 + i) * r.size.y)
			draw_circle(c, 5.0 * k, Color(0.3, 0.5, 0.22, k))
	elif st in ["cut", "open"]:
		# Stumps along the edges (cut), or a thicket held back to either side (open).
		var horiz := r.size.x < r.size.y  # (a wall across a passage running east-west is tall)
		var col := Color(0.32, 0.25, 0.16) if st == "cut" else vine
		for i in 4:
			var u := (i + 0.5) / 4.0
			var c := r.position + (Vector2(r.size.x * 0.5 + (-1.0 if i % 2 == 0 else 1.0) * 6.0, r.size.y * u) if horiz else Vector2(r.size.x * u, r.size.y * 0.5 + (-1.0 if i % 2 == 0 else 1.0) * 6.0))
			draw_circle(c, 3.5, col)
		if st == "cut" and th["kind"] != "scenario":
			var k2 := 1.0 - clampf(float(th["t"]) / float(RULES["regrow_fire"] if th["fire"] else RULES["regrow"]), 0.0, 1.0)
			if k2 > 0.6:
				# Shoots creeping back as it nears regrowing.
				for i in 3:
					var c := r.position + Vector2(_h(sd, 70 + i) * r.size.x, _h(sd, 80 + i) * r.size.y)
					draw_line(c, c + Vector2(sin(t * 2.0 + i) * 3.0, -8.0 * (k2 - 0.6) / 0.4), vine.lightened(0.2), 2.0)
	elif st == "withered":
		for i in 4:
			var c := r.position + Vector2(_h(sd, i) * r.size.x, _h(sd, i + 9) * r.size.y)
			draw_line(c, c + Vector2(6, 3), Color(0.35, 0.3, 0.22, 0.7), 2.0)


func _draw_pod(pd: Dictionary, t: float) -> void:
	var c: Vector2 = pd["pos"]
	var calm: bool = pd["kind"] == "calm"
	var col := Color(0.5, 0.62, 1.0) if calm else Color(0.6, 0.92, 0.32)
	var pulse := 0.5 + 0.5 * sin(t * 2.5 + c.x * 0.1)
	draw_circle(c + Vector2(0, 8), 10.0, Color(0, 0, 0, 0.3))
	draw_line(c + Vector2(0, 8), c + Vector2(-5, 2), Color(0.25, 0.35, 0.18), 2.5)
	draw_line(c + Vector2(0, 8), c + Vector2(5, 3), Color(0.25, 0.35, 0.18), 2.5)
	draw_circle(c, 11.0 + pulse * 2.0, Color(col, 0.15))
	draw_circle(c, 8.0, Palette.OUTLINE)
	draw_circle(c, 6.8, col.darkened(0.25))
	draw_circle(c + Vector2(-2, -2), 3.0, col.lightened(0.4))
	for i in 3:
		draw_circle(c + Vector2.from_angle(i * TAU / 3.0 + 0.5) * 5.0, 1.2, Color(1, 1, 1, 0.4 + 0.4 * pulse))


func _h(s: int, i: int) -> float:
	var h := (s * 73856093) ^ (i * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return 0.15 + 0.7 * float((h ^ (h >> 16)) & 0xFFFF) / 65536.0


## Paints the Thornwild's rock: rounded, root-bound, never a straight wall,
## and the brambles on the floor (room.gd calls it while it draws the floor).
func paint(rv, batch) -> bool:
	if not on or rv.grid == Vector2i.ZERO:
		return false
	var grid: Vector2i = rv.grid
	var solid: PackedByteArray = rv.paint_solid  # (doorways count as floor: room.gd _paint_map)
	var room: Rect2 = rv.room
	var T := CELL
	var earth := Color(0.07, 0.08, 0.055)
	var rock := Color(0.2, 0.22, 0.15)
	var rock_hi := Color(0.28, 0.31, 0.2)
	var root := Color(0.3, 0.22, 0.14)
	var moss := Color(0.24, 0.36, 0.16)
	var far := room.grow(rv.wall + 30.0)
	batch.rect(Rect2(far.position, Vector2(far.size.x, room.position.y - far.position.y)), earth)
	batch.rect(Rect2(far.position.x, room.end.y, far.size.x, far.end.y - room.end.y), earth)
	batch.rect(Rect2(far.position.x, room.position.y, room.position.x - far.position.x, room.size.y), earth)
	batch.rect(Rect2(room.end.x, room.position.y, far.end.x - room.end.x, room.size.y), earth)
	var open := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < grid.x and y < grid.y and solid[y * grid.x + x] == 0
	var lumps: Array = []  # [pos, r] rounded rock along the edges, drawn after the fill
	for y in grid.y:
		for x in grid.x:
			if solid[y * grid.x + x] == 0 or rv.block_tiles.has(Vector2i(x, y)):
				continue
			var tile := Rect2(room.position + Vector2(x, y) * T, Vector2(T, T))
			var c := tile.get_center()
			var edge := false
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if open.call(x + d.x, y + d.y):
					edge = true
					# A rounded boulder bulging out over the floor.
					var at: Vector2 = c + Vector2(d) * T * (0.2 + 0.12 * rv._hash(x, y, 51 + d.x * 3 + d.y))
					at += Vector2(d).orthogonal() * T * (rv._hash(x, y, 55 + d.x + d.y * 5) - 0.5) * 0.4
					if d == Vector2i.DOWN:
						at.y -= FACE_H * 0.75  # (on top of the cave wall's face: depth.gd)
					lumps.append([at, T * (0.42 + 0.14 * rv._hash(x, y, 57 + d.x * 7 + d.y))])
			batch.rect(tile, earth if not edge else earth.lerp(rock, 0.4))
			if not edge and rv._hash(x, y, 52) < 0.12:
				batch.circle(c + Vector2(rv._hash(x, y, 53) - 0.5, rv._hash(x, y, 54) - 0.5) * T * 0.5, 5.0, Color(root, 0.5))
	# The tilted look (depth.gd): the cave walls' shadows on the floor, and
	# their rough faces where floor lies below them (the boulders sit on top).
	Depth.floor_shade(batch, Depth.Walls.new(rv))
	for y in grid.y:
		for x in grid.x:
			if solid[y * grid.x + x] == 0 or rv.block_tiles.has(Vector2i(x, y)) or not open.call(x, y + 1):
				continue
			var tile := Rect2(room.position + Vector2(x, y) * T, Vector2(T, T))
			var f := Rect2(Vector2(tile.position.x - 4.0, tile.end.y - FACE_H), Vector2(T + 8.0, FACE_H))
			batch.part_at(f.get_center()).grad_rect(f, rock.lightened(0.04), earth.lerp(rock, 0.25))
			for k in 3:
				var rx: float = f.position.x + (k + 0.3 + 0.4 * rv._hash(x, y, 70 + k)) * f.size.x / 3.0
				batch.line(Vector2(rx, f.position.y + 3.0), Vector2(rx + (rv._hash(x, y, 73 + k) - 0.5) * 6.0, f.end.y - 2.0), Color(rock_hi, 0.35), 1.5)
			batch.part_at(f.get_center()).grad_rect(Rect2(Vector2(f.position.x, f.end.y - 8.0), Vector2(f.size.x, 8.0)), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.35))
	# Inner corners of the floor rounded off (a floor tile shut in on two sides).
	for y in grid.y:
		for x in grid.x:
			if not open.call(x, y):
				continue
			var tile := Rect2(room.position + Vector2(x, y) * T, Vector2(T, T))
			for cd in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				if not open.call(x + cd.x, y) and not open.call(x, y + cd.y):
					var corner := tile.get_center() + Vector2(cd) * T * 0.5
					lumps.append([corner, T * 0.38])
	for l in lumps:
		batch.circle(l[0] + Vector2(2, 4), l[1], Color(0, 0, 0, 0.25))
	for l in lumps:
		batch.circle(l[0], l[1], rock)
	for l in lumps:
		var at: Vector2 = l[0]
		var r: float = l[1]
		batch.circle(at + Vector2(-r * 0.25, -r * 0.3), r * 0.55, rock_hi)
		if int(at.x * 7.0 + at.y * 3.0) % 5 == 0:
			batch.circle(at + Vector2(r * 0.2, -r * 0.45), r * 0.35, Color(moss, 0.8))
	# Roots creeping out over the floor, and thorny runners along the edges.
	for y in grid.y:
		for x in grid.x:
			if solid[y * grid.x + x] == 0 or rv._hash(x, y, 58) > 0.16:
				continue
			for d in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
				if open.call(x + d.x, y + d.y):
					var c := room.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * T
					var e: Vector2 = c + Vector2(d) * T * 1.1 + Vector2(d).orthogonal() * (rv._hash(x, y, 59) - 0.5) * T * 0.8
					var m := (c + e) * 0.5 + Vector2(d).orthogonal() * 6.0
					batch.polyline(PackedVector2Array([c, m, e]), Palette.OUTLINE, 5.0)
					batch.polyline(PackedVector2Array([c, m, e]), root, 3.0)
					break
	# Root clumps (cover): a gnarled stump with roots splayed.
	for b in rv.blocks:
		var r: Rect2 = b
		if draw_cover(rv, batch, r):
			continue  # (a fallen log or a pool: the props layer draws it)
		var c := r.get_center()
		batch.circle(c + Vector2(3, 6), r.size.x * 0.48, Color(0, 0, 0, 0.3))
		for i in 5:
			var a := i * TAU / 5.0 + 0.4
			batch.line(c, c + Vector2.from_angle(a) * r.size.x * 0.55, root.darkened(0.2), 5.0)
		batch.circle(c, minf(r.size.x, r.size.y) * 0.42, root)
		batch.circle(c + Vector2(-3, -4), minf(r.size.x, r.size.y) * 0.24, root.lightened(0.15))
	# Brambles: low thorny tufts.
	for t in bramble:
		var tile := Rect2(room.position + Vector2(t) * T, Vector2(T, T))
		batch.rect(tile.grow(-2.0), Color(0.12, 0.2, 0.08, 0.45))
		for i in 5:
			var c: Vector2 = tile.position + Vector2(rv._hash(t.x * 5 + i, t.y, 61), rv._hash(t.x, t.y * 5 + i, 62)) * T
			for k in 3:
				var a: float = k * TAU / 3.0 + rv._hash(t.x + i, t.y + k, 63) * 2.0
				batch.line(c, c + Vector2.from_angle(a) * 8.0, Color(0.28, 0.42, 0.18), 2.0)
			batch.circle(c, 1.5, Color(0.7, 0.62, 0.42))
	return true


# --- its way down (ways_down.gd) ----------------------------------------------------------

## How tall a cave wall's face shows below its boulders (depth.gd).
const FACE_H := 22.0


## A root hollow (the floor bot keeps off it).
func is_void(pos: Vector2) -> bool:
	return ways != null and is_instance_valid(ways) and ways.is_void(pos)


func bot_avoid() -> Array:
	return ways.bot_avoid() if ways != null and is_instance_valid(ways) else []


func reach_live(solid: PackedByteArray, size: Vector2i, _doors: Array, _opens: Dictionary) -> void:
	if ways != null and is_instance_valid(ways):
		ways.reach_live(solid, size)


# --- the hand-built rooms' furnishings (chimera_rooms.gd) ------------------------------------

## The grid tiles a rect covers.
static func _tiles_of(r: Rect2) -> Array:
	var out: Array = []
	var a := grid_tile(r.position + Vector2(1, 1))
	var c := grid_tile(r.end - Vector2(1, 1))
	for y in range(a.y, c.y + 1):
		for x in range(a.x, c.x + 1):
			out.append(Vector2i(x, y))
	return out


## A low wall the props layer draws (a fallen log or a pool) instead of the
## grown rock's root clump (paint, tower_floor.gd draw_cover).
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
	if main.room_view != null:
		for rect in main.room_view.blocks:
			if draw_cover(null, null, rect):
				_draw_cover_piece(b, rect)
	for pr in props:
		var pos: Vector2 = pr["pos"]
		var tile: Vector2i = pr["tile"]
		var h := _hash(tile)
		match String(pr["kind"]):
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
			"ferns":
				# Fronds fanned out from a low crown.
				b.soft(pos + Vector2(4, 5), Vector2(16, 11), Color(0, 0, 0, 0.2))
				for k in 6:
					var a := h * TAU + k * TAU / 6.0
					var tip := pos + Vector2.from_angle(a) * (15.0 + 3.0 * sin(h * 7.0 + k))
					b.oval(pos.lerp(tip, 0.55), Vector2(8.5, 3.2), a, LOOK["fern"] if k % 2 == 0 else LOOK["leaf_dark"].lightened(0.15), Draw.Shade.CLOTH)
					b.line(pos, tip, Color(LOOK["leaf_dark"], 0.7), 1.0)
				b.disc(pos, 3.0, LOOK["leaf_dark"], Draw.Shade.BALL)
			"vines":
				# Vines hanging from the roof: strands swinging down, leaves along them.
				for k in 3:
					var top := pos + Vector2(-12.0 + k * 12.0 + (h - 0.5) * 6.0, -18.0)
					var bend := Vector2(sin(h * 5.0 + k * 2.0) * 5.0, 0)
					var pts := PackedVector2Array([top, top + Vector2(0, 12) + bend, top + Vector2(-bend.x * 0.5, 26.0 + k * 4.0 - h * 6.0)])
					b.polyline(pts, Color(0, 0, 0, 0.25), 3.5)
					b.stroke(pts[0], pts[1], LOOK["vine"], 2.4)
					b.stroke(pts[1], pts[2], LOOK["vine"], 2.0)
					for j in 3:
						var at: Vector2 = pts[0].lerp(pts[2], 0.25 + 0.3 * j)
						b.oval(at + Vector2(3.0 if j % 2 == 0 else -3.0, 0), Vector2(3.6, 2.0), 0.6 if j % 2 == 0 else -0.6, LOOK["leaf"], Draw.Shade.CLOTH)
			"caps":
				# A ring of small caps in the moss.
				for k in 6:
					var at := pos + Vector2.from_angle(h * TAU + k * TAU / 6.0) * 11.0
					b.soft(at + Vector2(1.5, 2.0), Vector2(4.0, 2.5), Color(0, 0, 0, 0.2))
					b.disc(at, 3.6 + 0.8 * sin(h * 11.0 + k), LOOK["small_cap"], Draw.Shade.BALL)
					b.dot(at + Vector2(-1, -1), 0.9, LOOK["cap_spot"])
			"nest":
				# A nest of woven thorn, bones in its hollow.
				b.soft(pos + Vector2(3, 4), Vector2(19, 13), Color(0, 0, 0, 0.25))
				b.disc(pos, 15.0, LOOK["nest"], Draw.Shade.SOFT)
				b.disc(pos, 9.0, LOOK["nest"].darkened(0.35), Draw.Shade.SOFT)
				for k in 8:
					var a := h * 5.0 + k * TAU / 8.0
					b.line(pos + Vector2.from_angle(a) * 8.0, pos + Vector2.from_angle(a + 0.6) * 16.0, LOOK["nest"].lightened(0.15), 1.5)
					var q := pos + Vector2.from_angle(a + 0.3) * 13.0
					b.poly(PackedVector2Array([q, q + Vector2.from_angle(a + 1.2) * 5.0, q + Vector2.from_angle(a + 0.3) * 2.0]), Color(0.7, 0.65, 0.48), 0.8, Draw.Shade.SLAB)
				for k in 3:
					b.disc(pos + Vector2.from_angle(h * 4.0 + k * 2.1) * 4.0, 2.4, LOOK["bone"].darkened(0.08), Draw.Shade.BALL)
			"glow":
				# Glowworms on the roof, their light falling on the floor.
				b.circle(pos, 18.0, Color(LOOK["glow"], 0.07), 16)
				for k in 7:
					var at := pos + Vector2(_hash(Vector2i(tile.x * 7 + k, tile.y)) - 0.5, _hash(Vector2i(tile.x, tile.y * 7 + k)) - 0.5) * 32.0
					b.circle(at, 3.0, Color(LOOK["glow"], 0.18), 8)
					b.dot(at, 1.2, LOOK["glow"])
	for pl in posts:
		_draw_post(b, pl)
	b.flush(props_layer)


## A pillar with a look of its own (solid: main.gd pillars).
func _draw_post(b, pl: Dictionary) -> void:
	var pos: Vector2 = pl["pos"]
	var r: float = pl["r"]
	var h := _hash(grid_tile(pos))
	match String(pl["look"]):
		"tree":
			# A great hollow tree seen from above: roots splayed over the floor,
			# the ring of its trunk, the dark hollow inside, moss on the bark.
			b.contact(pos + Vector2(4, 8), r * 1.3)
			for k in 6:
				var a := h * TAU + k * TAU / 6.0
				b.bar(pos + Vector2.from_angle(a) * r * 0.6, pos + Vector2.from_angle(a + 0.25) * r * 1.55, LOOK["bark"].darkened(0.1), 6.0 - k % 2, Draw.Shade.WOOD)
			b.disc(pos, r * 1.05, LOOK["bark"], Draw.Shade.WOOD)
			b.arc(pos, r * 0.8, 0.0, TAU, 20, Color(LOOK["bark_dark"], 0.6), 1.5)
			b.disc(pos + Vector2(1.5, 2.0), r * 0.5, LOOK["bark_dark"].darkened(0.4), Draw.Shade.SOFT)
			b.disc(pos + Vector2(-r * 0.5, -r * 0.55), r * 0.32, LOOK["moss"], Draw.Shade.SOFT)
		"mushroom":
			# A giant toadstool: a broad spotted cap over its pale stem.
			b.soft(pos + Vector2(8, 11), Vector2(r * 1.3, r * 0.95), Color(0, 0, 0, 0.3))
			b.disc(pos + Vector2(2, 4), r * 0.45, LOOK["stem"], Draw.Shade.BALL)
			b.disc(pos, r * 1.3, LOOK["cap"], Draw.Shade.DOME)
			for k in 6:
				var at := pos + Vector2.from_angle(h * TAU + k * 1.1) * r * (0.35 + 0.5 * fmod(h * (k + 3) * 7.0, 1.0))
				b.disc(at, 2.2 + fmod(h * (k + 1) * 13.0, 1.0) * 2.0, LOOK["cap_spot"], Draw.Shade.BALL)
		"shrine":
			# A shrine stone grown over: a carved slab, its sign still faintly
			# lit, moss and a vine across it.
			b.contact(pos + Vector2(3, 8), r * 1.1)
			b.box(Rect2(pos - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), LOOK["stone"].darkened(0.15), Draw.Shade.SLAB)
			b.box(Rect2(pos - Vector2(r, r) * 0.6, Vector2(r, r) * 1.2), LOOK["stone"], Draw.Shade.SLAB)
			b.arc(pos, r * 0.32, 0.0, TAU, 14, Color(LOOK["rune"], 0.7), 1.6)
			b.line(pos + Vector2(0, -r * 0.45), pos + Vector2(0, r * 0.45), Color(LOOK["rune"], 0.55), 1.4)
			b.disc(pos + Vector2(-r * 0.55, -r * 0.6), r * 0.38, LOOK["moss"], Draw.Shade.SOFT)
			b.stroke(pos + Vector2(-r, r * 0.3), pos + Vector2(r * 0.9, -r * 0.2), LOOK["vine"], 2.2)
		"stone":
			# A mossy standing stone.
			b.contact(pos + Vector2(3, 7), r)
			b.oval(pos, Vector2(r * 0.85, r * 1.05), h * 0.6 - 0.3, LOOK["stone"], Draw.Shade.BALL)
			b.oval(pos + Vector2(-r * 0.2, -r * 0.35), Vector2(r * 0.5, r * 0.4), 0.0, LOOK["moss"], Draw.Shade.SOFT)
			for k in 4:
				b.dot(pos + Vector2(cos(h * 9.0 + k * 1.7), sin(h * 9.0 + k * 1.7)) * r * 0.55, 1.4, Color(0.75, 0.78, 0.5, 0.8))
		"arch":
			# A root arch's foot: thick roots twisting up out of the floor.
			b.contact(pos + Vector2(3, 7), r * 1.1)
			for k in 4:
				var a := h * TAU + k * TAU / 4.0
				b.bar(pos + Vector2.from_angle(a) * r * 1.2, pos + Vector2.from_angle(a + 1.4) * r * 0.25, LOOK["bark"].lightened(0.05 * (k % 2)), 7.0, Draw.Shade.WOOD)
			b.disc(pos, r * 0.75, LOOK["bark"], Draw.Shade.WOOD)
			b.disc(pos + Vector2(-r * 0.25, -r * 0.3), r * 0.3, LOOK["bark"].lightened(0.15), Draw.Shade.WOOD)


## A low wall of the Thornwild's own: a fallen log (its bark, the rings at
## its cut end, moss) or a still pool under roots.
func _draw_cover_piece(b, r: Rect2) -> void:
	var tile := grid_tile(r.get_center())
	var kind := String(covers.get(tile, "log"))
	var h := _hash(grid_tile(r.position))
	match kind:
		"log":
			var along_x := r.size.x >= r.size.y
			var a := Vector2(r.position.x + 4.0, r.get_center().y) if along_x else Vector2(r.get_center().x, r.position.y + 4.0)
			var c := Vector2(r.end.x - 4.0, r.get_center().y) if along_x else Vector2(r.get_center().x, r.end.y - 4.0)
			b.soft((a + c) * 0.5 + Vector2(5, 9), Vector2(absf(c.x - a.x), absf(c.y - a.y)) * 0.5 + Vector2(14, 14), Color(0, 0, 0, 0.3))
			b.bar(a, c, LOOK["bark"], 24.0, Draw.Shade.WOOD)
			var dir := (c - a).normalized()
			for k in 4:
				var q := a.lerp(c, 0.15 + 0.22 * k + h * 0.05)
				b.line(q + dir.orthogonal() * 9.0, q + dir.orthogonal() * 9.0 + dir * 9.0, Color(LOOK["bark_dark"], 0.6), 1.4)
			b.disc(c, 10.5, LOOK["bark"].lightened(0.25), Draw.Shade.WOOD)
			b.arc(c, 6.5, 0.0, TAU, 12, Color(LOOK["bark_dark"], 0.5), 1.2)
			b.arc(c, 3.0, 0.0, TAU, 8, Color(LOOK["bark_dark"], 0.5), 1.0)
			b.disc(a.lerp(c, 0.35 + h * 0.2) + dir.orthogonal() * -5.0, 6.0, LOOK["moss"], Draw.Shade.SOFT)
		"pool":
			# Still, black water, rounded at its edges, roots dipping in.
			var tiles := _tiles_of(r)
			for tt in tiles:
				b.circle(_world(tt), 23.0, LOOK["bark_dark"], 20)
			for tt in tiles:
				b.circle(_world(tt), 20.0, LOOK["water"], 20)
			for tt in tiles:
				b.circle(_world(tt) + Vector2(3, 3), 12.0, LOOK["water"].lightened(0.06), 16)
			var c := r.get_center()
			b.arc(c + Vector2(-r.size.x * 0.2, -r.size.y * 0.15), minf(r.size.x, r.size.y) * 0.28, PI * 1.1, PI * 1.6, 10, Color(LOOK["water_hi"], 0.45), 2.0)
			b.arc(c + Vector2(r.size.x * 0.15, r.size.y * 0.1), minf(r.size.x, r.size.y) * 0.18, PI * 1.15, PI * 1.55, 8, Color(LOOK["water_hi"], 0.3), 1.5)
			for k in 3:
				var e := r.position + Vector2(r.size.x * (0.2 + 0.3 * k), -2.0)
				b.stroke(e + Vector2(0, -6), e + Vector2(4.0 * (k - 1), 10.0), LOOK["bark"], 3.0)
			var pad := r.position + r.size * Vector2(0.25 + 0.5 * h, 0.65)
			b.disc(pad, 6.0, LOOK["leaf"], Draw.Shade.SOFT)
			b.line(pad, pad + Vector2(5, -2), LOOK["water"], 1.5)


static func _hash(tt: Vector2i) -> float:
	return fmod(abs(sin(float(tt.x) * 12.9898 + float(tt.y) * 78.233)) * 43758.5453, 1.0)
