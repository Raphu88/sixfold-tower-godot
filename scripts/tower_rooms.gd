extends RefCounted
## HAND-BUILT ROOMS: the shared machinery for a tower whose every room is a
## hand-built scenario (an encounter, a set piece, a puzzle, a trap) or a
## rest room (the owner's room model). A tower opts in with its style's
## "rooms" (floor_styles.gd): the script holding its SET of rooms, as text
## maps with their own words (scripts/towers/kraken_rooms.gd is the first).
##
## THE LAYOUT STAYS RANDOM: floors.gd plans the floor as for any tower (the
## spine, the branches, the cells, the task, which room does which job:
## themes.gd assign and floors.gd _fix_themes keep every rule about good,
## bad and calm rooms, dens, traps, scenarios, rest rooms, rivals). Rooms
## are first laid as placeholders (floors.gd _design). Once every room's job
## is known, `reskin` REPLACES each one with a room of the set built for
## that job (its SLOT, below), in the same cell, joined to its parent again
## (in order, so a parent is always placed before its children); the loops
## between rooms are laid afresh after. A room seen on the last climbs is
## less likely (climb_memory.gd "rooms"), and a room is used once a floor
## when the set allows. Creatures still turn up at random: the floor's
## monsters wait on the rooms' M spots and the tower's own spawns go on.
##
## SLOTS (what job a room does, from its role and planned theme):
##   start   the entrance           stair   the stair landing
##   den     a monster den          ambush  things rise as you walk in
##   archers archers' ground (a theme with feature "pillars")
##   post    a guard post and its strongbox (and any room with no job)
##   trap    the floor's trap room (its "set": the trap set piece it lays,
##           traps.gd THEME_KINDS)
##   spring, camp, rest, cache, trader, rival   the calm and good rooms
##   hall    an open hall for a set piece that lays itself out (a scenario,
##           a mirror room, the task's own hall)
##   puzzle  the gallery's puzzle: a prefab ("puzzle", "tier": eyes or
##           plates, built in the map) or a hall shell ("kinds": the puzzle
##           kinds that lay themselves out in it)
## Rooms in the "own" slots bring THEIR OWN THEME (name, rule, tint, door,
## feature): themes.gd get_theme finds them here (theme_of). The others
## (KEEP_THEME) keep the planner's theme (a scenario keeps its name).
##
## A ROOM: {slot, name, sub, kind, feature, door (, sigil, decor, set),
## tint, from (first floor), flip (may be mirrored), grid, and the tower's
## own keys (the Kraken's "tide")}. "flip": true (mirrored either way),
## "x" (left-right only) or false. Its id is its key in the set's ROOMS.
##
## THE MAPS: one character per 40 px tile, every row the same length, at
## most rooms.gd MAX_SIZE. The shared legend (rooms.gd's, passed on as it
## is): . floor, X rock (not part of the room), # wall, o pillar, M a
## monster's spot, and the puzzle tiles = E P B G L $. Shared marks:
##   h  the room's chest (or strongbox) stands here (floors.gd _chests)
##   R  where an ambush's creatures rise (floors.gd _ambush_spots)
## The tower's own characters come from its set's LEGEND: char ->
## [what the planner sees, mark, mark...]. What the planner sees is one of
## the shared characters, or "w": floor kept for the tower's own (water, a
## wheel, a lantern): walked over, but nothing is put there and no doorway
## opens onto it. The marks (grid tiles, info["marks"]) are read by the
## tower's floor script (its water, props and lights).
##
## tests/parts/kraken_rooms.gd checks every map (rows, characters, sizes,
## doorways on every side, the stair's spot) and every floor built from it.

const Rooms := preload("res://scripts/rooms.gd")
const Memory := preload("res://scripts/climb_memory.gd")

const OWN_SLOTS := ["start", "stair", "den", "ambush", "archers", "post", "trap", "spring", "camp", "rest", "cache"]
const KEEP_THEME := ["trader", "rival", "hall", "puzzle"]
const SLOTS := ["start", "stair", "den", "ambush", "archers", "post", "trap", "spring", "camp", "rest", "cache", "trader", "rival", "hall", "puzzle"]
## The shared marks: char -> [what the planner sees, mark].
const SHARED := {"h": [".", "chest"], "R": [".", "rise"]}
## The tiles the planner reads as they are (rooms.gd CHARS, and "w").
const PLAIN := ".X#oM=EPBGL$w"

## What reskin did (the tests read it): rooms placed, rooms that had to keep
## their placeholder (no room of the set fits the job: never on purpose).
static var STATS := {"placed": 0, "fallback": 0, "failed": 0}

static var _index := {}  # theme id -> theme (the own slots' rooms of every set)


## The set of hand-built rooms a style names, or null.
static func set_of(style: Dictionary) -> Script:
	var path := String(style.get("rooms", ""))
	return load(path) if path != "" else null


## A room's slot (see the top), from its role and its planned theme.
static func slot(info: Dictionary, theme: String) -> String:
	var role := String(info.get("role", ""))
	if role == "entrance":
		return "start"
	if role == "stair":
		return "stair"
	if role == "gallery" and String(info.get("puzzle", "")) != "":
		return "puzzle"
	var th: Dictionary = load("res://scripts/themes.gd").get_theme(theme)
	match String(th.get("feature", "")):
		"den":
			return "den"
		"ambush":
			return "ambush"
		"pillars":
			return "archers"
		"trap":
			return "trap"
		"spring", "camp", "rest", "cache", "trader", "rival":
			return String(th["feature"])
		"scenario", "mirror", "objective":
			return "hall"
	return "post"


## The rooms of `set` that may do `slot`'s job in `info` on `floor_num`
## (ids). A puzzle gallery: a prefab of its kind, at its tier (the highest
## the floor allows first), else a hall shell that takes its kind.
static func candidates(set: Script, slot_: String, info: Dictionary, floor_num: int, tier_cap: int) -> Array:
	var all: Dictionary = set.ROOMS
	var out: Array = []
	for id in all:
		var def: Dictionary = all[id]
		if String(def["slot"]) != slot_:
			continue
		if slot_ == "puzzle":
			var kind := String(info.get("puzzle", ""))
			if def.has("puzzle"):
				if String(def["puzzle"]) != kind or int(def.get("tier", 1)) > tier_cap:
					continue
			elif not (kind in def.get("kinds", [])):
				continue
		out.append(id)
	if slot_ == "puzzle":
		var top: Array = out.filter(func(id): return all[id].has("puzzle") and int(all[id].get("tier", 1)) == tier_cap)
		var prefab: Array = out.filter(func(id): return all[id].has("puzzle"))
		out = top if not top.is_empty() else (prefab if not prefab.is_empty() else out)
	var fresh: Array = out.filter(func(id): return int(all[id].get("from", 1)) <= floor_num)
	return fresh if not fresh.is_empty() else out


## Every room of the floor replaced by a hand-built room of its job (see the
## top). `infos` are floors.gd's rooms (cropped: cells and positions as the
## floor will have them), `themes` their planned themes (updated in place
## for the rooms that bring their own). False if a room couldn't be joined
## to its parent (the floor is planned again).
static func reskin(infos: Array, themes: Array, floor_num: int, tower: Dictionary, style: Dictionary, tier_cap: int) -> bool:
	var set := set_of(style)
	if set == null:
		return true
	var Floors = load("res://scripts/floors.gd")
	var used := {}
	for i in infos.size():
		var info: Dictionary = infos[i]
		var sl := slot(info, String(themes[i]))
		var ids := candidates(set, sl, info, floor_num, tier_cap)
		if ids.is_empty():
			STATS["fallback"] += 1
			continue
		var placed := false
		for id in _order(set, ids, used, info):
			var def: Dictionary = set.ROOMS[id]
			var flips: Array = [[false, false]]
			if flips_x(def):
				flips.append([true, false])
			if flips_y(def):
				flips.append_array([[false, true], [true, true]] if flips_x(def) else [[false, true]])
			flips.shuffle()
			for f in flips:
				var d := design(set, def, f[0], f[1])
				var size: Vector2i = d["size"]
				var cell: Vector2i = info["cell"]
				var x0: int = cell.x * Floors.CELL_TILES.x + 1
				var y0: int = cell.y * Floors.CELL_TILES.y + 1
				var x1: int = cell.x * Floors.CELL_TILES.x + Floors.CELL_TILES.x - 1 - size.x
				var y1: int = cell.y * Floors.CELL_TILES.y + Floors.CELL_TILES.y - 1 - size.y
				if x1 < x0 or y1 < y0:
					continue
				var parent := int(info["parent"])
				for pos_try in 16:
					var cand := {"role": info["role"], "cell": cell, "rows": d["rows"], "size": size,
						"pos": Vector2i(randi_range(x0, x1), randi_range(y0, y1))}
					var link := {}
					if parent >= 0:
						link = Floors._link(infos[parent], cand)
						if link.is_empty():
							continue
					info["id"] = id
					info["prefab"] = true
					info["shape"] = "hand"
					info["hand"] = id
					info["slot"] = sl  # (its job: tests and door signs read it)
					info["rows"] = d["rows"]
					info["size"] = size
					info["pos"] = cand["pos"]
					info.erase("link")
					if parent >= 0:
						info["link"] = link
					var marks := {}
					for m in d["marks"]:
						marks[m] = d["marks"][m].map(func(t): return cand["pos"] + t)
					info["marks"] = marks
					info["tide"] = String(def.get("tide", ""))
					if def.has("tier"):
						info["tier"] = int(def["tier"])
					if sl in OWN_SLOTS:
						info["theme"] = id
						themes[i] = id
					placed = true
					break
				if placed:
					break
			if placed:
				used[id] = true
				break
		if not placed:
			STATS["failed"] += 1
			return false
		STATS["placed"] += 1
	return true


## The order to try a job's rooms in: those not used on this floor first,
## each drawn by its weight (a room seen on the last climbs less likely; a
## gallery likes a big room).
static func _order(set: Script, ids: Array, used: Dictionary, info: Dictionary) -> Array:
	var out: Array = []
	for pass_ in 2:
		var left: Array = ids.filter(func(id): return used.has(id) == (pass_ == 1))
		var base := {}
		for id in left:
			var sz := Rooms.size_of(set.ROOMS[id])
			base[id] = float(sz.x * sz.y) / 100.0 if String(info.get("role", "")) == "gallery" else 1.0
		while not left.is_empty():
			var id := Memory.pick("rooms", left, base)
			out.append(id)
			left.erase(id)
	return out


## Whether a room may be mirrored left-right ("flip": true or "x") and
## top-bottom ("flip": true; a stair room never: its stair is at the top).
static func flips_x(def: Dictionary) -> bool:
	var f = def.get("flip", true)
	return (f is bool and f) or (f is String and f == "x")


static func flips_y(def: Dictionary) -> bool:
	var f = def.get("flip", true)
	return f is bool and f and String(def.get("slot", "")) != "stair"


## A room's map ready for the floor, flipped as asked: {rows (as the planner
## sees them, rooms.gd prepare'd), size, marks: mark -> [local tiles]}.
static func design(set: Script, def: Dictionary, flip_x: bool, flip_y: bool) -> Dictionary:
	var raw: Array = Rooms.flipped(def, flip_x, flip_y)
	var legend: Dictionary = set.LEGEND
	var rows: Array = []
	var marks := {}
	for y in raw.size():
		var row := ""
		var line := String(raw[y])
		for x in line.length():
			var ch := line[x]
			var rule: Array = legend.get(ch, SHARED.get(ch, []))
			if rule.is_empty():
				row += ch
				continue
			row += String(rule[0])
			for k in range(1, rule.size()):
				if not marks.has(rule[k]):
					marks[rule[k]] = []
				marks[rule[k]].append(Vector2i(x, y))
		rows.append(row)
	return {"rows": Rooms.prepare(rows), "size": Vector2i(String(rows[0]).length(), rows.size()), "marks": marks}


## A theme for a room id of an own slot (themes.gd get_theme asks here for
## ids it doesn't know): {} if none. Built from the room's words, with the
## keys every theme has.
static func theme_of(id: String) -> Dictionary:
	if _index.is_empty():
		_build_index()
	var th: Dictionary = _index.get(id, {})
	if th.has("_def"):
		# (its words as they are now: the Data editor may have changed them)
		th["name"] = th["_def"].get("name", id)
		th["sub"] = th["_def"].get("sub", "")
	return th


## Forgets the themes built from the sets (built again when next asked).
static func forget() -> void:
	_index.clear()


static func _build_index() -> void:
	var Styles = load("res://scripts/floor_styles.gd")
	for tid in Styles.STYLES:
		var set := set_of(Styles.STYLES[tid])
		if set == null:
			continue
		for id in set.ROOMS:
			var def: Dictionary = set.ROOMS[id]
			if not (String(def["slot"]) in OWN_SLOTS):
				continue
			var th := {"name": def.get("name", id), "kind": def.get("kind", "mixed"), "sub": def.get("sub", ""),
				"tint": def.get("tint", Color(0, 0, 0, 0)), "door": def.get("door", "plank"), "min_size": Vector2i.ZERO,
				"towers": [tid], "feature": def.get("feature", ""), "hand": true, "_def": def}
			for k in ["sigil", "decor", "set", "from"]:
				if def.has(k):
					th[k] = def[k]
			_index[id] = th
	if _index.is_empty():
		_index["-"] = {}  # (no set has rooms: don't look again)


# --- checks (the tests, and anyone adding a room) ----------------------------------

## What's wrong with a set's maps, as lines ([] if nothing): rows of one
## length, known characters, the size, a doorway possible on every side
## (flipped, if the room may flip), the stair's spot, start and stair rooms
## in the start and stair slots only, the slots known.
static func problems(set: Script) -> Array:
	var out: Array = []
	var legend: Dictionary = set.LEGEND
	for id in set.ROOMS:
		var def: Dictionary = set.ROOMS[id]
		var grid: Array = def.get("grid", [])
		if grid.is_empty():
			out.append("%s: no map" % id)
			continue
		var w := String(grid[0]).length()
		var ok := true
		for row in grid:
			if String(row).length() != w:
				out.append("%s: rows of different lengths" % id)
				ok = false
				break
			for ch in String(row):
				if not (PLAIN.contains(ch) or legend.has(ch) or SHARED.has(ch)):
					out.append("%s: unknown tile '%s'" % [id, ch])
					ok = false
		if not ok:
			continue
		if not (String(def.get("slot", "")) in SLOTS):
			out.append("%s: unknown slot %s" % [id, def.get("slot", "")])
		var sz := Rooms.size_of(def)
		if sz.x > Rooms.MAX_SIZE.x or sz.y > Rooms.MAX_SIZE.y or sz.x < 7 or sz.y < 6:
			out.append("%s: size %s" % [id, sz])
		var d := design(set, def, false, false)
		var sides := []
		for side in 4:
			var n: int = Rooms.door_slots(d["rows"], side).size()
			if (side < 2 and flips_y(def)) or (side >= 2 and flips_x(def)):
				n += Rooms.door_slots(d["rows"], [1, 0, 3, 2][side]).size()
			sides.append(n)
		if sides.any(func(n): return n == 0):
			out.append("%s: no doorway on a side %s" % [id, sides])
		if String(def["slot"]) == "stair":
			var mid := w / 2
			for y in 3:
				for x in range(mid - 2, mid + 2):
					if String(d["rows"][y])[x] != ".":
						out.append("%s: the stair's spot isn't clear floor" % id)
	return out
