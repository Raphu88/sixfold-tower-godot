extends RefCounted
## THE FIRST TOURNAMENT'S ROOMS (tutorial.gd runs the tournament,
## training_floor.gd plays these rooms, training_arena.gd the final's arena).
## Every room is HAND-BUILT here, as a text map, never generated: each one is
## built round one skill, and the only way through is to use it (a pit or a
## volley fills the whole width, a door opens only when the room's thing is
## done).
##
## PHASE 1, THE TRAINING FLOOR (FLOOR1): six rooms of the home tower in a
## chain, left to right: the broken corridor (jump), the arrow gallery
## (roll), the armory (your weapons in your order), the guard yard (parry,
## block, the belt), the shrine (a practice mark) and the stair (the bank).
## PHASE 2, THE GAUNTLET (GAUNTLET): four slots in a chain (den, traps,
## puzzle, stair), each filled with one of THREE hand-built rooms, drawn
## afresh every run (3 x 3 x 3 x 3 = 81 floors).
## PHASE 3, THE ARENA: training_arena.gd (its bouts and roster are here:
## BOUTS, ROSTER).
##
## THE MAPS: one character per 40 px tile (floors.gd CELL), each row the same
## length. The room's walls are drawn round its outline by the game.
##   .  floor
##   #  wall (a solid tile; at the edge it bends the room's outline)
##   o  a pillar (round, blocks movement and shots)
##   S  where the phase starts (its first room)
##   d  the shield dummy        b  the bell            t  the target
##   r  a brazier               k  the sparring knight a  the archer
##   B  the body outline (the shrine)                  M  a creature's spot
##   K  a marked caster's spot  T  a trap's spot (the home tower's kind)
##   P  the puzzle's hall (its top-left corner; it fills the room)
##   g  the onlookers' gallery: a raised stand behind a rail (not walked on)
## BANDS cross a room from wall to wall (its whole height), at tile "x" (their
## middle, in tiles from the room's left edge), "w" px wide:
##   pit     a gap: jump it (a running jump when it's wide)
##   spikes  a row of spike plates on one beat ("beat" seconds)
##   volley  arrow slits in the north wall firing across ("lane": its
##           place in the pattern; volleys of the same "pair" fire one
##           after the other, so two rolls back to back)
##   chasm   too wide to jump: a bridge ("bridge": the rows it spans)
##           lowers once its target is struck
##   mist    sapping mist: it drains health while you're in it
## A room's "exit" is a door in its east wall (opened by the room's thing);
## "vines" and "crack" sit in the passage after a room instead (burned, or
## broken by a spell).
##
## Every word and number is here (and in the Data editor).

const Floors := preload("res://scripts/world/floors.gd")

const CELL := 40.0
## The floor's tiles start here (floors.gd ORIGIN: the room grid's corner).
const ORIGIN := Vector2(80, 100)
## Rock round the chain (tiles), the passage between rooms (tiles long, 2
## wide: its doorway's two tiles), and the rows of rock above and below.
static var LAYOUT := {"margin": 2, "passage": 3, "rows": 14, "door_row": 6}
## The opening's own spots (scenes/opening, kinds.gd SPOTS: lamp, mirror,
## armory counter, body statue, swinging log, antivenom shelf, campfire,
## shrine; target post, the crafter, bench), placed like the letters above.
const SPOT_CHARS := ["L", "m", "c", "s", "l", "n", "f", "h", "p", "w", "e"]

## PHASE 1: the training floor. Each room: id, its map, its bands, its exit
## ("door", "crack" or "" for the last), what's in its passage ("vines").
static var FLOOR1 := [
	{"id": "corridor", "name": "The broken corridor", "map": [
		"..o...................",
		"......................",
		".S....................",
		"......................",
		"......................",
		"..o...................",
	], "bands": [{"kind": "pit", "x": 6.5, "w": 34.0}, {"kind": "spikes", "x": 11.5, "w": 40.0, "beat": 2.6}, {"kind": "pit", "x": 16.5, "w": 54.0}],
		"exit": "door"},
	{"id": "gallery", "name": "The arrow gallery", "map": [
		"......................",
		"......................",
		"......................",
		"......................",
		"......................",
		"......................",
	], "bands": [{"kind": "volley", "x": 6.5, "w": 34.0, "lane": 0}, {"kind": "volley", "x": 11.5, "w": 34.0, "lane": 1},
		{"kind": "volley", "x": 16.5, "w": 34.0, "lane": 2, "pair": 0}, {"kind": "volley", "x": 18.5, "w": 34.0, "lane": 3, "pair": 1}],
		"exit": "door"},
	{"id": "armory", "name": "The armory", "map": [
		"...o....................",
		"..d..............t......",
		"......................r.",
		"........................",
		"........................",
		"......................r.",
		"..b.....................",
		"...o....................",
	], "bands": [{"kind": "chasm", "x": 13.5, "w": 120.0, "bridge": [3, 4]}],
		"exit": "door", "passage": "vines"},
	{"id": "yard", "name": "The guard yard", "map": [
		"gggggggggggggggggggggggg",
		"gggggggggggggggggggggggg",
		"........................",
		"..............a.........",
		"........................",
		"......k.................",
		"........................",
		"........................",
		"........................",
		"........................",
	], "bands": [{"kind": "mist", "x": 18.0, "w": 80.0}],
		"exit": "door"},
	{"id": "shrine", "name": "The shrine", "map": [
		"##............##",
		"#..............#",
		"................",
		"......B.........",
		"................",
		"................",
		"#..............#",
		"##............##",
	], "bands": [], "exit": "crack"},
	{"id": "stair", "name": "The stair", "map": [
		"....o....o..",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
	], "bands": [], "exit": ""},
]

## PHASE 2: the gauntlet's four slots, three rooms each (one is drawn for
## each slot every run). A den's creatures come in two waves at its "M"
## spots; a trap room lays the home tower's own trap kind at its "T" spots
## (TRAP_LAYOUT says how each kind is turned), at half damage; the puzzle
## room holds one easy puzzle of its "puzzle" kind in its hall; the stair
## room has the stair at its top, two marked casters at its "K" spots and
## the iron gate forming as you arrive.
static var GAUNTLET := {
	"den": [
		{"id": "den_pillars", "name": "The pillared den", "map": [
			"......................",
			"...o......M......o....",
			"......M.......M.......",
			"......................",
			"......................",
			"......M.......M.......",
			"...o......M......o....",
			"......................",
		], "bands": [], "exit": "door"},
		{"id": "den_pens", "name": "The pens", "map": [
			"..........##..........",
			"....M.....##.....M....",
			"..........##..........",
			"......................",
			"......................",
			"..........##..........",
			"....M.....##.....M....",
			"..........##..........",
		], "bands": [], "exit": "door"},
		{"id": "den_ring", "name": "The ring", "map": [
			"......................",
			"........#....#........",
			"......M........M......",
			"..........oo..........",
			"..........oo..........",
			"......M........M......",
			"........#....#........",
			"......................",
		], "bands": [], "exit": "door"},
	],
	"traps": [
		{"id": "traps_rows", "name": "The rows", "map": [
			"....T......T......T...",
			"......................",
			"....T......T......T...",
			"......................",
			"......................",
			"....T......T......T...",
			"......................",
			"....T......T......T...",
		], "bands": [], "exit": "door"},
		{"id": "traps_zigzag", "name": "The zigzag", "map": [
			"......######..........",
			"......######..........",
			"...T..######...T......",
			"......................",
			"......................",
			"..........T.......T...",
			"..........######......",
			"..........######......",
		], "bands": [], "exit": "door"},
		{"id": "traps_cross", "name": "The crossing", "map": [
			"......................",
			".......T.......T......",
			"......................",
			"...T.......T.......T..",
			"......................",
			".......T.......T......",
			"......................",
			"......................",
		], "bands": [], "exit": "door"},
	],
	"puzzle": [
		{"id": "puzzle_bells", "name": "The bell hall", "puzzle": "bells", "map": [
			"P.............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
		], "bands": [], "exit": "door"},
		{"id": "puzzle_lanterns", "name": "The lantern hall", "puzzle": "lanterns", "map": [
			"P.............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
		], "bands": [], "exit": "door"},
		{"id": "puzzle_memory", "name": "The memory hall", "puzzle": "memory", "map": [
			"P.............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
		], "bands": [], "exit": "door"},
	],
	"stair": [
		{"id": "stair_plain", "name": "The landing", "map": [
			"..............",
			"..............",
			"...K......K...",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
		], "bands": [], "exit": ""},
		{"id": "stair_pillars", "name": "The colonnade", "map": [
			"..............",
			"..o........o..",
			"....K....K....",
			"..............",
			"..o........o..",
			"..............",
			"..............",
			"..............",
		], "bands": [], "exit": ""},
		{"id": "stair_walls", "name": "The guarded stair", "map": [
			"..............",
			"..............",
			"..K........K..",
			"....##..##....",
			"..............",
			"..............",
			"..............",
			"..............",
		], "bands": [], "exit": ""},
	],
}
## The gauntlet's slots, in order.
static var SLOTS := ["den", "traps", "puzzle", "stair"]

## How each tower's own trap kind is laid at a trap room's "T" spots: lanes
## (a lane's direction and length in tiles) or plates; the beat staggered
## by "stagger" seconds from spot to spot so a way through can be read.
static var TRAP_LAYOUT := {
	"gust": {"dir": Vector2.DOWN, "len": 3, "stagger": 0.5},
	"sluice": {"dir": Vector2.DOWN, "len": 3, "stagger": 0.5},
	"flame": {"dir": Vector2.DOWN, "len": 2, "stagger": 0.6},
	"dart": {"dir": Vector2.DOWN, "len": 3, "stagger": 0.4},
	"ember": {"stagger": 0.5},
	"spikes": {"stagger": 0.4, "timed": true},
	"thorns": {"stagger": 0.0},
	"gas": {"stagger": 0.0},
}


# --- building a floor from the maps -------------------------------------------------------------

## The rooms of phase 1, in order.
static func floor1() -> Array:
	return FLOOR1.duplicate(true)


## One room of each slot for a gauntlet run: `pick` the variant of each slot
## (0..2), e.g. [0, 2, 1, 0]; empty: drawn at random.
static func gauntlet(pick: Array = []) -> Array:
	var out: Array = []
	for k in SLOTS.size():
		var list: Array = GAUNTLET[SLOTS[k]]
		var v := int(pick[k]) if k < pick.size() else randi() % list.size()
		var room: Dictionary = list[clampi(v, 0, list.size() - 1)].duplicate(true)
		room["slot"] = SLOTS[k]
		room["variant"] = clampi(v, 0, list.size() - 1)
		out.append(room)
	return out


static func size_of(room: Dictionary) -> Vector2i:
	var rows: Array = room["map"]
	return Vector2i(String(rows[0]).length(), rows.size())


## The tiles of a map holding `ch` (local tile coords).
static func spots(room: Dictionary, ch: String) -> Array:
	var out: Array = []
	var rows: Array = room["map"]
	for y in rows.size():
		var row := String(rows[y])
		for x in row.length():
			if row[x] == ch:
				out.append(Vector2i(x, y))
	return out


## Lays rooms in a chain, left to right, their middles on one row, joined by
## passages: the floor's plan for main.gd (_start_floor) and the rooms laid
## out for training_floor.gd ("rooms": each with its "rect", its tiles'
## origin "at", its bands in px, its spots, its exit door and passage).
static func build(rooms: Array) -> Dictionary:
	var m := int(LAYOUT["margin"])
	var gap := int(LAYOUT["passage"])
	var rows := int(LAYOUT["rows"])
	var mid := float(rows) * 0.5
	var x := m
	var laid: Array = []
	var walk: Array = []
	var rects: Array = []
	var halls: Array = []
	var doors: Array = []
	var pillars: Array = []
	var torches: Array = []
	var start := Vector2.ZERO
	for i in rooms.size():
		var room: Dictionary = rooms[i].duplicate(true)
		var sz := size_of(room)
		var top := int(mid - float(sz.y) * 0.5)
		var at := Vector2i(x, top)
		var rect := Rect2(ORIGIN + Vector2(at) * CELL, Vector2(sz) * CELL)
		room["at"] = at
		room["rect"] = rect
		room["index"] = i
		rects.append(rect)
		# Walkable: every tile of the map but its walls.
		var mrows: Array = room["map"]
		for y in mrows.size():
			var row := String(mrows[y])
			var run := -1
			for xx in row.length() + 1:
				var open := xx < row.length() and not row[xx] in ["#", "X"]
				if open and run < 0:
					run = xx
				elif not open and run >= 0:
					walk.append(Rect2(ORIGIN + Vector2(at.x + run, at.y + y) * CELL, Vector2(xx - run, 1) * CELL))
					run = -1
		for t in spots(room, "o"):
			pillars.append({"pos": ORIGIN + (Vector2(at + t) + Vector2(0.5, 0.5)) * CELL, "r": 15.0})
		for t in spots(room, "S"):
			start = ORIGIN + (Vector2(at + t) + Vector2(0.5, 0.5)) * CELL
		# Bands in px, across the room's whole height.
		var bands: Array = []
		for b in room.get("bands", []):
			var bd: Dictionary = (b as Dictionary).duplicate(true)
			var cx: float = rect.position.x + float(b["x"]) * CELL
			bd["rect"] = Rect2(cx - float(b["w"]) * 0.5, rect.position.y, float(b["w"]), rect.size.y)
			bands.append(bd)
		room["bands"] = bands
		var pos := {}
		for ch in ["d", "b", "t", "r", "k", "a", "B", "M", "K", "T", "P", "g"] + SPOT_CHARS:
			var list: Array = []
			for t in spots(room, ch):
				list.append(ORIGIN + (Vector2(at + t) + Vector2(0.5, 0.5)) * CELL)
			if not list.is_empty():
				pos[ch] = list
		room["pos"] = pos
		torches.append(Rect2(rect.get_center().x - CELL * (1.0 if sz.x % 2 == 0 else 0.5), rect.position.y, CELL * 2.0, rect.size.y))
		x += sz.x
		# The passage to the next room, and its door (in this room's east wall).
		if i < rooms.size() - 1:
			var dy := int(LAYOUT["door_row"])
			var hall := Rect2(ORIGIN + Vector2(x, dy) * CELL, Vector2(gap, 2) * CELL)
			halls.append(hall)
			walk.append(hall)
			room["passage_rect"] = hall
			var tiles := [Vector2i(x, dy), Vector2i(x, dy + 1)]
			room["door_tiles"] = tiles
			if String(room.get("exit", "door")) == "door":
				doors.append({"tiles": tiles, "horiz": false, "out": Vector2.RIGHT, "room": i, "lock": "training", "lock_id": 900 + i, "style": "plank"})
				room["door_id"] = 900 + i
			x += gap
		laid.append(room)
	var grid := Vector2i(x + m, rows)
	var arena := Rect2(ORIGIN, Vector2(grid) * CELL)
	var last: Dictionary = laid[-1]
	var lr: Rect2 = last["rect"]
	var stair := Vector2(lr.get_center().x, lr.position.y + 34.0)
	if start == Vector2.ZERO:
		var fr: Rect2 = laid[0]["rect"]
		start = Vector2(fr.position.x + CELL * 1.5, fr.get_center().y)
	return {"arena": arena, "grid": grid, "rooms": rects, "walk": walk, "corridors": halls, "doors": doors,
		"posts": Floors.doorways(rects, halls), "torches": torches, "start": start, "stair": stair,
		"pillars": pillars, "monsters": [], "chasms": [], "practice": true, "training_rooms": laid}
