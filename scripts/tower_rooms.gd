extends RefCounted
## HAND-BUILT ROOMS: the shared machinery for a tower whose every room is a
## hand-built scenario (an encounter, a set piece, a puzzle, a trap) or a
## rest room (the owner's room model). A tower opts in with its style's
## "rooms" (floor_styles.gd): the script holding its SET of rooms, as text
## maps with their own words (scripts/towers/kraken_rooms.gd was the first,
## scripts/towers/firebird_rooms.gd the second, scripts/towers/gryphon_rooms.gd
## the third, scripts/towers/wyvern_rooms.gd the fourth,
## scripts/towers/manticore_rooms.gd the fifth, scripts/towers/chimera_rooms.gd
## the sixth: every tower now).
##
## PAINTED ROOMS: a room made in the room painter (Dev tools -> Paint rooms,
## painter.gd) and switched on for a tower still reaches its climbs: now and
## then the planner lays one for a room's job (floors.gd _painted, as if it
## were one more room of the set for that job), and reskin KEEPS it (it is
## only moved in its cell to join its parent again), whatever its job.
##
## THE LAYOUT STAYS RANDOM: floors.gd plans the floor as for any tower (the
## spine, the branches, the cells, the task, which room does which job:
## themes.gd assign and floors.gd _fix_themes keep every rule about good,
## bad and calm rooms, dens, traps, scenarios, rest rooms, rivals). Rooms
## are first laid as placeholders (floors.gd _design). Once every room's job
## is known, `reskin` REPLACES each one with a room of the set built for
## that job (its SLOT, below), in the same cell, joined to its parent again
## (in order, so a parent is always placed before its children: each room
## goes where its doorway lines up with its parent's, and only where its own
## children can still be joined to it); the loops between rooms are laid
## afresh after. The planner only joins the entrance and the stair room
## through walls their rooms can open (open_sides: no stair room opens its
## north wall, where the stair stands). A room seen on the last climbs is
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
##   chasm   the chasm room a tower with chasms always has (towers.gd
##           "chasms"): its map holds its own chasm (C), so floors.gd lays
##           no band across it. Optional (OPTIONAL_SLOTS): a set without
##           chasm rooms lays a guard post there instead. A set with chasm
##           rooms in a tower without chasms (the Gryphon's) still gets one
##           a floor (tower_has): its drop is the tower's own (its legend).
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
## own keys (the set's KEEP, copied onto the placed room for its floor
## script: the Kraken's "tide", the Firebird's "storm")}. "flip": true
## (mirrored either way), "x" (left-right only) or false. Its id is its key
## in the set's ROOMS.
##
## THE MAPS: one character per 40 px tile, every row the same length, at
## most rooms.gd MAX_SIZE. The shared legend (rooms.gd's, passed on as it
## is): . floor, X rock (not part of the room), # wall, o pillar, M a
## monster's spot, C a chasm (in a tower with chasms: never one that cuts
## anything off, the tests walk every map round it) and the puzzle tiles
## = E P B G L $. Shared marks:
##   h  the room's chest (or strongbox) stands here (floors.gd _chests)
##   R  where an ambush's creatures rise (floors.gd _ambush_spots)
## The tower's own characters come from its set's LEGEND: char ->
## [what the planner sees, mark, mark...]. What the planner sees is one of
## the shared characters, or "w": floor kept for the tower's own (water, a
## wheel, a lantern): walked over, but nothing is put there and no doorway
## opens onto it. The marks (grid tiles, info["marks"]) are read by the
## tower's floor script (its water, props and lights).
##
## tests/parts/kraken_rooms.gd and firebird_rooms.gd check every map (rows,
## characters, sizes, doorways on every side, the stair's spot) and every
## floor built from it.

const Rooms := preload("res://scripts/rooms.gd")
const Memory := preload("res://scripts/climb_memory.gd")

const OWN_SLOTS := ["start", "stair", "den", "ambush", "archers", "post", "trap", "chasm", "spring", "camp", "rest", "cache"]
const KEEP_THEME := ["trader", "rival", "hall", "puzzle"]
const SLOTS := ["start", "stair", "den", "ambush", "archers", "post", "trap", "chasm", "spring", "camp", "rest", "cache", "trader", "rival", "hall", "puzzle"]
## Jobs a set may leave out (a guard post is laid instead: reskin).
const OPTIONAL_SLOTS := ["chasm"]
## The puzzles that lay themselves out (puzzles/catalog.gd: all but its
## PREFAB kinds), for the sets' hall shells ("kinds"); the ice wants a
## squarer hall, so only some shells take it.
const SHELL_KINDS := ["statues", "mirrors", "crumble", "lock", "memory", "lanterns", "bells", "crucible", "pods"]
## The shared marks: char -> [what the planner sees, mark].
const SHARED := {"h": [".", "chest"], "R": [".", "rise"]}
## The tiles the planner reads as they are (rooms.gd CHARS, and "w").
const PLAIN := ".X#oMC=EPBGL$w"

## What reskin did (the tests read it): rooms placed, rooms that had to keep
## their placeholder (no room of the set fits the job: never on purpose),
## painted rooms kept (see the top), floors whose rooms wouldn't join.
static var STATS := {"placed": 0, "fallback": 0, "painted": 0, "failed": 0}
## A painted room is drawn for a job as if it were one of this many rooms of
## the set (floors.gd _painted): with one painted room switched on, about
## one room in seven of its job, now and then.
const PAINTED := {"among": 6}


## Whether the planner laid a painted room here (reskin keeps it).
static func is_painted(info: Dictionary) -> bool:
	return bool(info.get("painted", false))

static var _index := {}  # theme id -> theme (the own slots' rooms of every set)


## Whether a set has rooms for a job (slot).
static func has_slot(set: Script, slot_: String) -> bool:
	for id in set.ROOMS:
		if String(set.ROOMS[id]["slot"]) == slot_:
			return true
	return false


## Whether the tower `tid`'s set of rooms has rooms for a job. A set with
## chasm rooms gets a chasm room on every floor even in a tower without
## real chasms (the Gryphon's, built round its own drops: floors.gd
## plan_floor, themes.gd fits).
static func tower_has(tid: String, slot_: String) -> bool:
	var key := tid + "/" + slot_
	if not _has.has(key):
		var set := set_of(load("res://scripts/floor_styles.gd").for_tower(tid))
		_has[key] = set != null and has_slot(set, slot_)
	return _has[key]


static var _has := {}  # "tower/slot" -> whether its set has rooms for it (tower_has)


## The tower's own keys a set's rooms carry onto the floor (its KEEP).
static func keep_keys(set: Script) -> Array:
	return set.get_script_constant_map().get("KEEP", [])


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
		"chasm":
			return "chasm"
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
## for the rooms that bring their own), `task` the floor's task (objectives.gd
## kind: STAIR_GAP). Rooms are laid in order, each joined to its parent where
## their doorways line up (every room of the job, every turn, every spot in
## its cell that lines up is tried), and only where each of its own children
## can still be joined to it; if a room still won't go, the floor's rooms are
## laid again (TRIES). False if they never fit (the floor is planned again).
static func reskin(infos: Array, themes: Array, floor_num: int, _tower: Dictionary, style: Dictionary, tier_cap: int, task := "") -> bool:
	var set := set_of(style)
	if set == null:
		return true
	var jobs: Array = []
	var cands: Array = []
	var opts: Array = []  # per room: every way it may be laid
	var kids: Array = []
	for i in infos.size():
		var sl := slot(infos[i], String(themes[i]))
		if sl in OPTIONAL_SLOTS and not has_slot(set, sl):
			sl = "post"  # (a set without rooms for this job: a guard post there)
		jobs.append(sl)
		# (a painted room the planner chose stays: only joined to its parent again)
		cands.append([] if is_painted(infos[i]) else candidates(set, sl, infos[i], floor_num, tier_cap))
		opts.append(_options(set, cands[i], infos[i]))
		kids.append([])
	for i in infos.size():
		var p := int(infos[i]["parent"])
		if p >= 0:
			kids[p].append(i)
	var gap := int(STAIR_GAP.get(task, 0))
	for attempt in TRIES:
		if _lay(set, infos, themes, jobs, cands, opts, kids, gap):
			for i in infos.size():
				var k := "placed" if not cands[i].is_empty() else ("painted" if is_painted(infos[i]) else "fallback")
				STATS[k] = int(STATS.get(k, 0)) + 1  # (a test may have set STATS without every key)
			return true
	STATS["failed"] += 1
	return false


## The way into the stair room some tasks need long, in tiles of corridor:
## the Kraken's "sluices" floods it (kraken_floor.gd shape_plan: the moat is
## the corridor less its two end rows, and needs at least 6 tiles), and the
## Gryphon's "vanes" opens a gap in it (gryphon_floor.gd shape_plan: it needs
## a corridor of 5 tiles or more). On such a floor nothing hangs off the
## stair room either (floors.gd plan_floor): it would lie beyond the water
## or the gap, with its wheels or vanes or a way round it.
const STAIR_GAP := {"sluices": 5, "vanes": 5}
## How many times a floor's rooms are laid again before the floor is
## planned afresh (each try draws its rooms, turns and spots anew).
const TRIES := 4

static var _turns := {}  # (room, turn, stair?, map) -> its design and doorways (see _turn)


## One try at laying every room (see reskin). False if a room won't go.
static func _lay(set: Script, infos: Array, themes: Array, jobs: Array, cands: Array, opts: Array, kids: Array, gap: int) -> bool:
	var Floors = load("res://scripts/floors.gd")
	var used := {}
	var slots_of: Array = []  # per room laid: its doorways (each side)
	slots_of.resize(infos.size())
	for i in infos.size():
		var info: Dictionary = infos[i]
		var p := int(info["parent"])
		var parent: Dictionary = infos[p] if p >= 0 else {}
		var pslots: Array = slots_of[p] if p >= 0 else []
		var need := gap if String(info["role"]) == "stair" else 0
		var ids: Array = _order(set, cands[i], used, info) if not cands[i].is_empty() else [""]
		var done := false
		for id in ids:
			var turns: Array = opts[i].filter(func(o): return o["id"] == id)
			turns.shuffle()
			for o in turns:
				for pos in _spots(o, info, parent, pslots, need, false):
					var cand := {"role": info["role"], "cell": info["cell"], "rows": o["rows"], "size": o["size"], "pos": pos}
					var link := {}
					if p >= 0:
						link = Floors._link(parent, cand)
						if link.is_empty():
							continue
					var fits := true
					for j in kids[i]:
						fits = fits and _can_join(opts[j], infos[j], cand, o["slots"], gap if String(infos[j]["role"]) == "stair" else 0)
					if not fits:
						continue
					_apply(set, info, themes, i, jobs[i], o, pos, link)
					slots_of[i] = o["slots"]
					done = true
					break
				if done:
					break
			if done:
				if id != "":
					used[id] = true
				break
		if not done:
			return false
	return true


## A room laid as `o` at `pos`, joined to its parent by `link`.
static func _apply(set: Script, info: Dictionary, themes: Array, i: int, sl: String, o: Dictionary, pos: Vector2i, link: Dictionary) -> void:
	info["pos"] = pos
	info.erase("link")
	if not link.is_empty():
		info["link"] = link
	var id := String(o["id"])
	if id == "":
		return  # (no room of its job: it keeps its placeholder, joined again)
	var def: Dictionary = set.ROOMS[id]
	info["id"] = id
	info["prefab"] = true
	info["shape"] = "hand"
	info["hand"] = id
	info["slot"] = sl  # (its job: tests and door signs read it)
	info["rows"] = o["rows"].duplicate()
	info["size"] = o["size"]
	var marks := {}
	for m in o["marks"]:
		marks[m] = o["marks"][m].map(func(t): return pos + t)
	info["marks"] = marks
	for k in keep_keys(set):
		# (the tower's own keys, for its floor script: the set's KEEP)
		if def.has(k):
			info[k] = def[k]
		else:
			info.erase(k)
	info.erase("tier")
	if def.has("tier"):
		info["tier"] = int(def["tier"])
	if sl in OWN_SLOTS:
		info["theme"] = id
		themes[i] = id


## Every way a room may be laid: each of its job's rooms (`ids`), each way
## it may be turned; [the placeholder as it is] if its job has none.
static func _options(set: Script, ids: Array, info: Dictionary) -> Array:
	var stair := String(info["role"]) == "stair"
	var out: Array = []
	if ids.is_empty():
		out.append(_with_slots({"id": "", "rows": info["rows"], "size": info["size"], "marks": {}}, stair))
		return out
	for id in ids:
		var def: Dictionary = set.ROOMS[id]
		var flips: Array = [[false, false]]
		if flips_x(def):
			flips.append([true, false])
		if flips_y(def):
			flips.append_array([[false, true], [true, true]] if flips_x(def) else [[false, true]])
		for f in flips:
			out.append(_turn(set, id, f[0], f[1], stair))
	return out


## A room turned (design, below), with its doorways on each side (as
## floors.gd _slots sees them: a stair room's north wall keeps clear of the
## stair). Kept once worked out (the map is part of the key: the Data
## editor may change it).
static func _turn(set: Script, id: String, fx: bool, fy: bool, stair: bool) -> Dictionary:
	var def: Dictionary = set.ROOMS[id]
	var key := "%s/%d/%d/%d/%d" % [id, int(fx), int(fy), int(stair), def["grid"].hash()]
	if not _turns.has(key):
		var d := design(set, def, fx, fy)
		d["id"] = id
		_turns[key] = _with_slots(d, stair)
	return _turns[key]


static func _with_slots(o: Dictionary, stair: bool) -> Dictionary:
	var Floors = load("res://scripts/floors.gd")
	var probe := {"rows": o["rows"], "size": o["size"], "role": "stair" if stair else "room"}
	var slots: Array = []
	for side in 4:
		slots.append(Floors._slots(probe, side))
	o["slots"] = slots
	return o


## The spots in its cell where a room laid as `o` can be joined to `parent`
## (whose doorways are `pslots`): its doorway lines up with one of the
## parent's, and the corridor between them is at least `need` tiles long.
## Shuffled; `first` stops at the first one found. Any spot in the cell for
## the first room (no parent).
static func _spots(o: Dictionary, info: Dictionary, parent: Dictionary, pslots: Array, need: int, first: bool) -> Array:
	var Floors = load("res://scripts/floors.gd")
	var size: Vector2i = o["size"]
	var cell: Vector2i = info["cell"]
	var ct: Vector2i = Floors.CELL_TILES
	var x0: int = cell.x * ct.x + 1
	var y0: int = cell.y * ct.y + 1
	var x1: int = cell.x * ct.x + ct.x - 1 - size.x
	var y1: int = cell.y * ct.y + ct.y - 1 - size.y
	var out: Array = []
	if x1 < x0 or y1 < y0:
		return out
	if parent.is_empty():
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				out.append(Vector2i(x, y))
		out.shuffle()
		return out
	var d: Vector2i = cell - Vector2i(parent["cell"])
	var side_c := 1  # (c north of p: c's south wall)
	if d == Vector2i.RIGHT:
		side_c = 2
	elif d == Vector2i.LEFT:
		side_c = 3
	elif d == Vector2i.DOWN:
		side_c = 0
	var side_p: int = [1, 0, 3, 2][side_c]
	var ew := side_c >= 2
	var pp: Vector2i = parent["pos"]
	var ps: Vector2i = parent["size"]
	# Along the shared wall: where the doorways line up.
	var lo := y0 if ew else x0
	var hi := y1 if ew else x1
	var base_p := pp.y if ew else pp.x
	var along := {}
	for a in pslots[side_p]:
		for k in o["slots"][side_c]:
			var b: int = base_p + int(a) - int(k)
			if b >= lo and b <= hi:
				along[b] = true
	if along.is_empty():
		return out
	# Across: how far from the parent (the corridor's length).
	var across: Array = []
	for c in range(x0 if ew else y0, (x1 if ew else y1) + 1):
		var gap: int
		match side_c:
			2:
				gap = c - (pp.x + ps.x)
			3:
				gap = pp.x - (c + size.x)
			0:
				gap = c - (pp.y + ps.y)
			_:
				gap = pp.y - (c + size.y)
		if gap >= need:
			across.append(c)
	if across.is_empty():
		return out
	if first:
		var b0: int = along.keys()[0]
		return [Vector2i(across[0], b0) if ew else Vector2i(b0, across[0])]
	for b in along:
		for c in across:
			out.append(Vector2i(c, b) if ew else Vector2i(b, c))
	out.shuffle()
	return out


## Whether some way of laying a room (`opts`) can be joined to its parent
## laid as `parent` (with doorways `pslots`).
static func _can_join(opts: Array, info: Dictionary, parent: Dictionary, pslots: Array, need: int) -> bool:
	for o in opts:
		if not _spots(o, info, parent, pslots, need, true).is_empty():
			return true
	return false


## The walls of a room for `role` that some room of the set can open a
## doorway in, turned any way it may be: [north, south, west, east]. Only
## the entrance and the stair room know their job this early (floors.gd
## plan_floor keeps the floor's other rooms off the walls none can open: a
## stair room's north wall holds the stair). All true for a tower without a
## set, or for any other role.
static func open_sides(style: Dictionary, role: String) -> Array:
	var out: Array = [true, true, true, true]
	var set := set_of(style)
	var sl: String = {"entrance": "start", "stair": "stair"}.get(role, "")
	if set == null or sl == "":
		return out
	var rooms: Dictionary = set.ROOMS
	var ids: Array = rooms.keys().filter(func(id): return String(rooms[id]["slot"]) == sl)
	if ids.is_empty():
		return out
	out = [false, false, false, false]
	for o in _options(set, ids, {"role": role}):
		for side in 4:
			out[side] = out[side] or not o["slots"][side].is_empty()
	return out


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
