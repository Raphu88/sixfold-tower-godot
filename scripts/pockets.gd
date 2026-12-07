extends Node2D
## POCKET DIMENSIONS, AS SCENARIOS: a pocket (a hidden wall's portal, or a
## floor's gold-rimmed pocket portal) leads to a run of THREE HAND-BUILT
## CHAMBERS outside the floor (text maps below, laid in a strip under the
## floor's own area and dressed in the tower's stone), and you're LOCKED IN:
## the portal back stays dark until the pocket's goal is done, then lights
## (a banner, a sound). The floor waits outside as it was (portals.gd holds
## its monsters still). Dying in one is an ordinary fall.
##
## The first three scenarios (SCENARIOS), one drawn at random for each
## pocket, one seen lately a little less likely (climb_memory.gd "pockets"):
##   sunken   THE SUNKEN VAULT: flooded chambers. Strike the valve wheels in
##            the order their carvings show (one notch, two, three) and the
##            deep water in that chamber drains; a wrong wheel and they all
##            slam back (try again). Lurkers wait in the shallows. The hoard
##            lies on the drowned floor of the last chamber.
##   library  THE RIDDLE LIBRARY: stacks and reading rooms. Each of the first
##            two chambers holds one of the floor puzzles (POOL: lanterns,
##            bells, statues; their own rule plaques and clues), run by a
##            second puzzle host (puzzle.gd subs): solved, the bars at its
##            far door lift. A wrong answer resets it, as on a floor. The
##            hoard is in the last reading room.
##   den      THE BEAST'S DEN: tracks and bones lead in; a hollow of the
##            tower's brood (its beast's flock: bats, lurkers, cinders...)
##            whose far bars lift when they fall; then the champion's lair,
##            built round it (pillars to break its line, a ledge with the
##            hoard behind it): a crowned champion of the tower rises as you
##            step in (vaults.gd raise_champion, scaled to the floor). Its
##            fall opens the way back and unchains the hoard.
##
## ALWAYS COMPLETABLE: wheels can always be struck again, puzzles reset on a
## failure, the brood's bars lift on their own after RULES "brood_failsafe",
## and if the goal still isn't done after RULES "failsafe" seconds inside,
## the way back lights anyway (the hoard stays shut). tests/parts/pockets.gd
## walks every pocket in every tower (reach() below) and solves each.
##
## THE HOARD (HOARD): the old pocket vault's three chests, spread so the
## last chamber holds the best: gear a rarity up and a choice of crystals
## there, the smaller crystal (or, from floor 3, a mimic) in a middle
## chamber, and rarely the Summit Blade's lead (vaults.gd opens them all).
## No more than the old vault (slow growth). HOARD "extra" is the hook for
## more chest kinds in the last chamber (a later "climb pick").
##
## Where they come from (floors.gd _place_pocket): the hidden wall (a secret,
## as before) or, on about one floor in three from floor 2 (PORTAL; never
## floor 1, floor 6, a camp or the summit), one of the floor's own portals
## made a POCKET PORTAL: the same ring with a gold rim and a gold swirl
## turning the other way (portals.gd draw_portal "pocket"), asleep until the
## floor's portals wake. One pocket a floor at most.
##
## Words and numbers: TEXT, RULES, PORTAL, HOARD, SCENARIOS (the Data editor).

const Palette := preload("res://scripts/palette.gd")
const Draw := preload("res://scripts/draw_util.gd")
const Memory := preload("res://scripts/climb_memory.gd")
const Far := preload("res://scripts/pocket_far.gd")

## The floors' grid (floors.gd ORIGIN, CELL).
const CELL := 40.0
const ORIGIN := Vector2(80, 100)

static var TEXT := {
	"locked": "The way back is dark",
	"locked_line": "This pocket holds you until its task is done.",
	"lit_title": "THE WAY BACK OPENS",
	"lit": "The portal back is lit, and a portal home has opened in the last chamber. Leave whenever you like.",
	"lit_back": "The portal back is lit. Leave whenever you like.",
	"end_lit": "The way home",
	"end_dark": "The way home is dark",
	"failsafe": "The pocket tires of you: the way back opens. What it guards stays shut.",
	"chip_dark": "the way back is dark",
	"chip_lit": "the way back is open",
	"drained": "Drained %d of %d",
	"puzzles": "Solved %d of %d",
	"brood": "Brood left: %d",
	"champion": "The champion",
	"valve_turn": "The wheel turns",
	"valve_wrong": "The wheels slam back. Read the carvings.",
	"valve_drain": "The water drains away",
	"bars_lift": "The bars lift",
	"bars_shut": "Barred",
	"bars_puzzle": "Solve this room's riddle and these bars lift.",
	"bars_brood": "These bars lift when the brood falls.",
	"brood_wait": "The bars give way",
	"champion_rises": "Something keeps this den. Beat it and its hoard is yours.",
	"sunk": "Under deep water",
	"chained": "Chained until its keeper falls",
}

## failsafe: seconds inside before the way back lights anyway; brood_failsafe:
## seconds before the brood's bars give way; drain: how fast a chamber's
## water falls (level a second); deep: the level from which water stops you;
## spin: a wheel's turn (seconds); valve_r: a wheel's size (px); strike_reach:
## how far a blow turns one; lurker_more_from: the floor from which every
## lurker spot in the shallows holds one (below it, one a chamber); brood: the brood's count (base, +1 every this
## many floors, at most); puzzle_floor: the floor the library's puzzles are
## made as (at most: tier 2); light: each chamber's light; layout: the strip
## under the floor (tiles: gap above it, margin round it, the passages'
## length, the doorway's first row in every chamber).
static var RULES := {"failsafe": 480.0, "brood_failsafe": 150.0, "drain": 0.55, "deep": 0.45, "spin": 0.7, "valve_r": 15.0,
	"strike_reach": 20.0, "lurker_more_from": 6, "brood_base": 3, "brood_every": 4, "brood_most": 6, "puzzle_floor": 8,
	"light": 0.5, "light_reach": 230.0, "gap": 3, "margin": 2, "passage": 3, "door_row": 4}

## The pocket portal: how often a floor of rooms has one (from floor "from";
## never floor 1, floor 6, a camp or the summit: floors.gd portals_on).
## "secret_share": a hidden wall's pocket is this much as likely as before,
## so a climb holds about as many pockets as it did (slow growth).
static var PORTAL := {"chance": 0.33, "from": 2, "secret_share": 0.5}

## What the hoard holds: the last chamber's chests ("best"), the middle
## chamber's ("lesser": the smaller crystal, or a mimic from mimic.gd's
## floor), and "extra": more chest kinds for the last chamber (the hook for
## a later "climb pick": vaults.gd open_chest must know the kind).
static var HOARD := {"best": ["gear", "crystals"], "lesser": ["small"], "extra": []}

## The library's puzzles (puzzles/catalog.gd kinds that fit a chamber).
static var POOL := ["lanterns", "bells", "statues"]

## THE MAPS: one character per 40 px tile; each chamber's rows the same
## length; chambers are laid left to right, joined at rows door_row and
## door_row + 1 (those tiles must be floor on the joined edges).
##   .  floor            #  rock (walls drawn round it)
##   o  a pillar         s  a bookcase (blocks walking)
##   r  a reading desk   =  a ledge (low rock: blocks walking, not sight)
##   ~  deep water (blocks walking until drained)
##   ,  shallows         L  a lurker, waiting in the shallows
##   V  a valve wheel    M  a brood creature's spot   K  the champion
##   A  the portal back (the first chamber)
##   E  the portal home (the last chamber, by the hoard: lit with the way back)
##   C  a hoard chest (the best: the last chamber)   c  the lesser chest
##   b  bones            t  tracks
## "gate": bars at the far door of that chamber ("puzzle" or "brood").
static var SCENARIOS := {
	"sunken": {"name": "The Sunken Vault", "weight": 1.0,
		"entity": "Water, and something under it. The carvings say which wheel first.",
		"goal": "Strike the valve wheels in the order their carvings show. Each chamber drains in turn.",
		"chambers": [
			{"name": "The Sluice Landing", "map": [
				"##....~~~~~##",
				"#.....~~~~~~#",
				"..V...~~~~~~#",
				"......~~~~~~#",
				".A....~~~~~~~",
				"......~~~~~~~",
				"..V...~~~~~~#",
				"......~~~~~~#",
				"#.....~~~~~~#",
				"##....~~~~~##",
			]},
			{"name": "The Cistern", "map": [
				"###.....~~~,..#",
				"#.......~~~,,.#",
				"...V....~~~,..#",
				"........~~~L...",
				"........~~~,...",
				"...V....~~~,c..",
				"........~~~L..#",
				"#..V....~~~,,.#",
				"#.......~~~,..#",
				"###.....~~~,.##",
			]},
			{"name": "The Drowned Vault", "map": [
				"##...~~~~~~~##",
				"#.V..~~~~~~~~#",
				"#...L~~~~~~~~#",
				".....~~~~C~~~#",
				".....~~~~~~~E#",
				"....V~~~~~~~~#",
				".....~~~~C~~~#",
				"#...L~~~~~~~~#",
				"#.V..~~~~~~~~#",
				"##...~~~~~~~##",
			]},
		]},
	"library": {"name": "The Riddle Library", "weight": 1.0,
		"entity": "Shelves of riddles, and bars on every door. Read the walls.",
		"goal": "Each room's riddle lifts the bars at its far door. The last reading room keeps the hoard.",
		"chambers": [
			{"name": "The Stacks", "gate": "puzzle", "map": [
				"sss.ssssss.sss",
				"..............",
				"..............",
				"..............",
				".A............",
				"..............",
				"..............",
				"..............",
				"..............",
				"..............",
				"ss.ss....ss.ss",
			]},
			{"name": "The Reading Room", "gate": "puzzle", "map": [
				"ssss......ssss",
				"s............s",
				"..............",
				"..............",
				"..............",
				"..............",
				"..............",
				"..............",
				"s............s",
				"sc..........ss",
				"ssss......ssss",
			]},
			{"name": "The Last Reading Room", "map": [
				"sssss..sssss",
				"s....rr....s",
				"s..........s",
				"s..C.E..C..s",
				"............",
				"............",
				"s..........s",
				"s...r..r...s",
				"ssssssssssss",
			]},
		]},
	"den": {"name": "The Beast's Den", "weight": 1.0,
		"entity": "Tracks, and bones picked clean. Its brood first, then whatever keeps them.",
		"goal": "Beat the brood and the bars lift; beat the den's champion and its hoard is yours.",
		"chambers": [
			{"name": "The Track", "map": [
				"###.......###",
				"#..t.b..t...#",
				"#.t..###..t.#",
				"#..t.###.t..#",
				".A..t###t....",
				"....t###.t...",
				"#.t..###..t.#",
				"#..t..b..t..#",
				"##..t...t..##",
				"###.......###",
			]},
			{"name": "The Brood Hollow", "gate": "brood", "map": [
				"###..b....b###",
				"#....M..M...c#",
				"#.b........b.#",
				"#...M....M...#",
				"......bb......",
				"..............",
				"#...M....M...#",
				"#.b........b.#",
				"#....M..M....#",
				"###..b....b###",
			]},
			{"name": "The Champion's Lair", "map": [
				"####.........###",
				"#.....o.....=..#",
				"#...........=C.#",
				"#..o....o...=..#",
				"..........K...E#",
				"...............#",
				"#..o....o...=..#",
				"#...........=C.#",
				"#.....o.....=..#",
				"####.........###",
				"#####......#####",
			]},
		]},
}

const GOLD := Color(0.95, 0.75, 0.35)
const WATER := Color(0.1, 0.3, 0.42)
const WATER_DEEP := Color(0.03, 0.12, 0.2)
const WATER_RIM := Color(0.62, 0.88, 0.95)
const IRON := Color(0.38, 0.4, 0.44)
const WOOD := Color(0.42, 0.28, 0.17)
const BONE := Color(0.86, 0.82, 0.7)

var main
var list: Array = []  # this floor's pockets (wings.secrets' records, and the pocket portal's)
var portal_pocket := {}  # the pocket a pocket portal leads to, or {}
var far  # the journey, the void beyond the walls and the echo (pocket_far.gd)
var _redraw_t := 0.0


func _ready() -> void:
	z_index = -2  # on the floor, over the vault's chests (water covers a sunken hoard), under everyone
	far = Far.new()
	far.main = main
	far.pockets = self
	add_child(far)


# --- planning (floors.gd) ---------------------------------------------------------------

## A scenario for a new pocket: at random by weight, one seen lately less likely.
static func pick_scenario() -> String:
	var w := {}
	for id in SCENARIOS:
		w[id] = float(SCENARIOS[id].get("weight", 1.0))
	return Memory.pick("pockets", SCENARIOS.keys(), w)


## Whether a floor of rooms gets a pocket portal (rolled before its secret cells).
static func portal_roll(floor_num: int, portals_on: bool) -> bool:
	return portals_on and floor_num >= int(PORTAL["from"]) and randf() < float(PORTAL["chance"])


static func size_of(ch: Dictionary) -> Vector2i:
	var rows: Array = ch["map"]
	return Vector2i(String(rows[0]).length(), rows.size())


static func _c(at: Vector2i, x: int, y: int) -> Vector2:
	return ORIGIN + (Vector2(at.x + x, at.y + y) + Vector2(0.5, 0.5)) * CELL


## Lays a pocket out in a strip under `arena` (the floor's own area): its
## chambers, walkable rects, pillars, torches, passages and gates, where you
## arrive, and the arena that holds floor and pocket. {} for an unknown one.
static func plan(scenario: String, arena: Rect2) -> Dictionary:
	if not SCENARIOS.has(scenario):
		return {}
	var sc: Dictionary = SCENARIOS[scenario]
	var top := int(round((arena.end.y - ORIGIN.y) / CELL)) + int(RULES["gap"])
	var x := int(RULES["margin"])
	var dr := int(RULES["door_row"])
	var chambers: Array = []
	var walk: Array = []
	var pillars: Array = []
	var torches: Array = []
	var passages: Array = []
	var gates: Array = []
	var tall := 0
	var arrive := Vector2.INF
	var maps: Array = sc["chambers"]
	for i in maps.size():
		var src: Dictionary = maps[i]
		var sz := size_of(src)
		var at := Vector2i(x, top)
		var rect := Rect2(ORIGIN + Vector2(at) * CELL, Vector2(sz) * CELL)
		var ch := {"name": src["name"], "rect": rect, "at": at, "size": sz, "rows": src["map"], "gate": String(src.get("gate", "")),
			"water": [], "shallows": [], "valves": [], "lurkers": [], "brood": [], "champ": Vector2.INF, "best": [], "lesser": [],
			"shelves": [], "desks": [], "ledge": [], "bones": [], "tracks": [], "exit": Vector2.INF}
		var rows: Array = src["map"]
		for y in rows.size():
			var row := String(rows[y])
			var run := -1
			for xx in row.length() + 1:
				var open := xx < row.length() and row[xx] != "#"
				if open and run < 0:
					run = xx
				elif not open and run >= 0:
					walk.append(Rect2(ORIGIN + Vector2(at.x + run, at.y + y) * CELL, Vector2(xx - run, 1) * CELL))
					run = -1
				if xx >= row.length():
					continue
				var t := Vector2i(at.x + xx, at.y + y)
				var pos := _c(at, xx, y)
				match row[xx]:
					"o":
						pillars.append({"pos": pos, "r": 15.0})
					"~":
						ch["water"].append(t)
					",":
						ch["shallows"].append(t)
					"L":
						ch["shallows"].append(t)
						ch["lurkers"].append(pos)
					"V":
						ch["valves"].append(pos)
					"M":
						ch["brood"].append(pos)
					"K":
						ch["champ"] = pos
					"C":
						ch["best"].append(pos)
					"c":
						ch["lesser"].append(pos)
					"s":
						ch["shelves"].append(t)
					"r":
						ch["desks"].append(t)
					"=":
						ch["ledge"].append(t)
					"b":
						ch["bones"].append(pos)
					"t":
						ch["tracks"].append(pos)
					"A":
						arrive = pos
					"E":
						ch["exit"] = pos
		torches.append(Rect2(rect.get_center().x - CELL, rect.position.y, CELL * 2.0, rect.size.y))
		tall = maxi(tall, sz.y)
		chambers.append(ch)
		x += sz.x
		if i < maps.size() - 1:
			var gap := int(RULES["passage"])
			var hall := Rect2(ORIGIN + Vector2(x, top + dr) * CELL, Vector2(gap, 2) * CELL)
			walk.append(hall)
			passages.append(hall)
			if String(src.get("gate", "")) != "":
				var gt := [Vector2i(x + gap / 2, top + dr), Vector2i(x + gap / 2, top + dr + 1)]
				gates.append({"after": i, "why": String(src["gate"]), "tiles": gt,
					"rect": Rect2(ORIGIN + Vector2(gt[0]) * CELL, Vector2(1, 2) * CELL)})
			x += gap
	var first: Dictionary = chambers[0]
	var tiles := Rect2i(Vector2i(int(RULES["margin"]), top), Vector2i(x - int(RULES["margin"]), tall))
	var rect := Rect2(ORIGIN + Vector2(tiles.position) * CELL, Vector2(tiles.size) * CELL)
	if arrive == Vector2.INF:
		arrive = first["rect"].get_center()
	var grown := Vector2(maxf(arena.size.x, float(x + int(RULES["margin"])) * CELL), float(top + tall + int(RULES["margin"])) * CELL)
	var out := {"scenario": scenario, "chambers": chambers, "walk": walk, "pillars": pillars, "torches": torches, "passages": passages,
		"gates": gates, "rect": rect, "tiles": tiles, "portal_in": arrive, "fragment_room": _fragment_room(chambers[-1]),
		"arena": Rect2(ORIGIN, grown)}
	if chambers[-1]["exit"] != Vector2.INF:
		out["portal_end"] = chambers[-1]["exit"]  # (the portal home, in the last chamber)
	return out


## Where a Maker's fragment may hang in a pocket (makers.gd): the last
## chamber's longest open run along its north wall.
static func _fragment_room(ch: Dictionary) -> Rect2:
	var row := String(ch["rows"][0])
	var best := Vector2i(-1, 0)
	var run := -1
	for x in row.length() + 1:
		var open := x < row.length() and row[x] == "."
		if open and run < 0:
			run = x
		elif not open and run >= 0:
			if x - run > best.y:
				best = Vector2i(run, x - run)
			run = -1
	if best.x < 0:
		return ch["rect"]
	var at: Vector2i = ch["at"]
	return Rect2(ORIGIN + Vector2(at.x + best.x, at.y) * CELL, Vector2(best.y, ch["size"].y) * CELL)


## Every walkable tile of a pocket (its chambers and passages).
static func walk_tiles(s: Dictionary) -> Array:
	var out: Array = []
	for r in s.get("walk", []):
		var tr := Rect2i(Vector2i(((r.position - ORIGIN) / CELL).round()), Vector2i((r.size / CELL).round()))
		for y in range(tr.position.y, tr.end.y):
			for x in range(tr.position.x, tr.end.x):
				out.append(Vector2i(x, y))
	return out


# --- a pocket's contents, set for play (wings.gd setup, setup below) ----------------------

## The pocket's chests (spread: the best in the last chamber), its wheels'
## order, its puzzles, its gates, and the way back dark.
static func lay_out(s: Dictionary, floor_num: int, first_climb: bool) -> void:
	var chambers: Array = s["chambers"]
	var M = load("res://scripts/mimic.gd")
	var chests: Array = []
	var best: Array = HOARD["best"].duplicate() + HOARD["extra"].duplicate()
	var spots: Array = chambers[-1]["best"].duplicate()
	for i in best.size():
		if i < spots.size():
			chests.append({"pos": spots[i], "kind": best[i], "taken": false, "chamber": chambers.size() - 1})
	for i in chambers.size():
		for pos in chambers[i]["lesser"]:
			var kind: String = HOARD["lesser"][0]
			if floor_num >= int(M.RULES["from"]) and (randf() < float(load("res://scripts/vaults.gd").RULES["mimic"]) or M.forced):
				kind = "mimic"
			chests.append({"pos": pos, "kind": kind, "taken": false, "chamber": i})
	s["chests"] = chests
	s["content"] = String(s["scenario"])
	s["vault"] = "open"
	s["lead"] = not first_climb and randf() < float(load("res://scripts/vaults.gd").RULES["lead"])
	s["exit_lit"] = false
	s["end_lit"] = false
	s["why_lit"] = ""
	s["entered"] = false
	s["t_in"] = 0.0
	s["seen"] = {}
	s["stage"] = 0
	s["bodies"] = []
	s["lights"] = []
	s.erase("back_light")
	s.erase("end_light")
	var gates: Array = []
	for g in s.get("gates", []):
		var gg: Dictionary = g.duplicate()
		gg["open"] = false
		gg["body"] = null
		gates.append(gg)
	s["gates_live"] = gates
	match String(s["scenario"]):
		"sunken":
			var water: Array = []
			var valves: Array = []
			for i in chambers.size():
				var ch: Dictionary = chambers[i]
				if ch["water"].is_empty():
					continue
				water.append({"chamber": i, "tiles": ch["water"], "level": 1.0, "deep": true, "draining": false, "bodies": []})
				var order: Array = []
				for k in ch["valves"].size():
					order.append(k + 1)
				order.shuffle()
				for k in ch["valves"].size():
					valves.append({"pos": ch["valves"][k], "chamber": i, "order": order[k], "turned": false, "spin": 0.0, "body": null})
			s["water"] = water
			s["valves"] = valves
			for c in chests:
				if int(c["chamber"]) == chambers.size() - 1:
					c["locked"] = "sunk"  # (under deep water until the last chamber drains)
		"library":
			var kinds: Array = []
			var pool: Array = POOL.duplicate()
			for i in chambers.size():
				if String(chambers[i]["gate"]) != "puzzle" or pool.is_empty():
					continue
				var k := Memory.pick("puzzles", pool)
				pool.erase(k)
				kinds.append(k)
			s["puzzles"] = kinds
			s["solved"] = []
			s["hosts"] = []
		"den":
			s["brood"] = []
			s["brood_t"] = 0.0
			s["champ"] = null
			s["champ_state"] = "waiting"
			for c in chests:
				if int(c["chamber"]) == chambers.size() - 1:
					c["locked"] = "chained"


## How many brood come at a floor.
static func brood_count(floor_num: int) -> int:
	return mini(int(RULES["brood_base"]) + floor_num / maxi(int(RULES["brood_every"]), 1), int(RULES["brood_most"]))


# --- each floor ---------------------------------------------------------------------------

## A new floor (main.gd, after wings.setup and portals.setup): this floor's
## pockets, the pocket portal's shut until the floor's portals wake.
func setup(plan: Dictionary) -> void:
	clear()
	if main == null or not main.layout_on:
		return
	if main.wings != null:
		for s in main.wings.secrets:
			if s.has("chambers"):
				list.append(s)
	var pp: Dictionary = plan.get("pocket_portal", {})
	if not pp.is_empty():
		var s: Dictionary = pp.duplicate()
		s["open"] = false
		s["taken"] = false
		lay_out(s, main.floor_num, main.first_climb)
		main.set_tiles_solid(walk_tiles(s), true)
		portal_pocket = s
		list.append(s)
	queue_redraw()


func clear() -> void:
	for s in list:
		_free_bits(s)
	list.clear()
	portal_pocket = {}
	if far != null:
		far.reset()
	queue_redraw()


func _free_bits(s: Dictionary) -> void:
	for b in s.get("bodies", []):
		if b != null and is_instance_valid(b):
			b.queue_free()
	s["bodies"] = []
	for w in s.get("water", []):
		for b in w.get("bodies", []):
			if b != null and is_instance_valid(b):
				b.queue_free()
		w["bodies"] = []
	for g in s.get("gates_live", []):
		if g.get("body") != null and is_instance_valid(g["body"]):
			g["body"].queue_free()
		g["body"] = null
	for v in s.get("valves", []):
		if v.get("body") != null and is_instance_valid(v["body"]):
			v["body"].queue_free()
		v["body"] = null
	for h in s.get("hosts", []):
		if h != null and is_instance_valid(h):
			h.clear()  # (its bodies and lights are main's children)
			h.queue_free()
	s["hosts"] = []
	if main != null and main.puzzle != null and main.puzzle.get("subs") != null:
		main.puzzle.subs = main.puzzle.subs.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	if main != null and main.lighting != null:
		for id in s.get("lights", []):
			main.lighting.remove_light(id)
	s["lights"] = []
	s.erase("back_light")
	s.erase("end_light")


## The floor's portals woke (portals.gd wake): the pocket portal's pocket opens.
func wake_portal() -> void:
	var s := portal_pocket
	if s.is_empty() or s["open"]:
		return
	s["open"] = true
	main.set_tiles_solid(walk_tiles(s), false)
	on_open(s)
	if main.get("portals") != null:
		main.portals.refresh_fog()
	main.room_view.queue_redraw()


## A pocket's tiles just opened (wings.gd _open_secret, wake_portal): its
## furniture, deep water and bars get their bodies (blocking walking and
## monsters' paths, never sight), and its chambers their light.
func on_open(s: Dictionary) -> void:
	if not s.has("chambers") or main == null:
		return
	for ch in s["chambers"]:
		for t in ch["shelves"] + ch["desks"] + ch["ledge"]:
			s["bodies"].append(_box(_tile_rect(t)))
		if main.lighting != null:
			s["lights"].append(main.lighting.add_light(ch["rect"].get_center(), float(RULES["light_reach"]), _light_col(s), float(RULES["light"]), 0.2))
	for w in s.get("water", []):
		if w["deep"]:
			_flood(w)
	for v in s.get("valves", []):
		v["body"] = _round(v["pos"], float(RULES["valve_r"]))
	for g in s.get("gates_live", []):
		if not g["open"]:
			g["body"] = _box(g["rect"])
	_way_back_light(s)
	_end_light(s)
	queue_redraw()


## The way back's own light: a faint grey while it holds you, violet once lit.
func _way_back_light(s: Dictionary) -> void:
	if main.lighting == null:
		return
	var old := int(s.get("back_light", -1))
	if old >= 0:
		main.lighting.remove_light(old)
		s["lights"].erase(old)
	var lit: bool = s.get("exit_lit", false)
	var id: int = main.lighting.add_light(s["portal_in"], 90.0 if lit else 60.0, Color(0.62, 0.52, 1.0) if lit else Color(0.5, 0.5, 0.56), 0.45 if lit else 0.15, 0.25 if lit else 0.0)
	s["back_light"] = id
	s["lights"].append(id)


## The portal home's light: a faint grey while dark, violet once lit.
func _end_light(s: Dictionary) -> void:
	if main.lighting == null or not s.has("portal_end"):
		return
	var old := int(s.get("end_light", -1))
	if old >= 0:
		main.lighting.remove_light(old)
		s["lights"].erase(old)
	var lit: bool = s.get("end_lit", false)
	var id: int = main.lighting.add_light(s["portal_end"], 90.0 if lit else 60.0, Color(0.62, 0.52, 1.0) if lit else Color(0.5, 0.5, 0.56), 0.45 if lit else 0.15, 0.25 if lit else 0.0)
	s["end_light"] = id
	s["lights"].append(id)


func _light_col(s: Dictionary) -> Color:
	match String(s.get("scenario", "")):
		"sunken":
			return Color(0.55, 0.85, 0.95)
		"library":
			return Color(1.0, 0.85, 0.6)
		"den":
			return Color(0.95, 0.65, 0.45)
	return Color(0.62, 0.52, 1.0)


func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(main.room.position + Vector2(t) * CELL, Vector2(CELL, CELL))


## A box that blocks walking and paths, not sight or shots.
func _box(r: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = r.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	body.add_child(shape)
	main.add_child(body)
	if main.astar != null:
		for t in main._tiles_in(r.grow(-2.0)):
			main.astar.set_point_solid(t, true)
	return body


func _round(pos: Vector2, r: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = r
	shape.shape = c
	body.add_child(shape)
	main.add_child(body)
	return body


func _unbox(body, r: Rect2) -> void:
	if body != null and is_instance_valid(body):
		body.queue_free()
	if main.astar != null:
		for t in main._tiles_in(r.grow(-2.0)):
			main.astar.set_point_solid(t, main._is_solid_tile(t.x, t.y))


## Deep water: a body over each row's run of its tiles.
func _flood(w: Dictionary) -> void:
	for r in _runs(w["tiles"]):
		w["bodies"].append(_box(r))


func _runs(tiles: Array) -> Array:
	var rows := {}
	for t in tiles:
		if not rows.has(t.y):
			rows[t.y] = []
		rows[t.y].append(t.x)
	var out: Array = []
	for y in rows:
		var xs: Array = rows[y]
		xs.sort()
		var a: int = xs[0]
		var prev: int = xs[0]
		for i in range(1, xs.size() + 1):
			if i < xs.size() and int(xs[i]) == prev + 1:
				prev = xs[i]
				continue
			out.append(Rect2(main.room.position + Vector2(a, y) * CELL, Vector2(prev - a + 1, 1) * CELL))
			if i < xs.size():
				a = xs[i]
				prev = xs[i]
	return out


# --- in play ------------------------------------------------------------------------------

## The pocket record the climber is in ({} on the floor).
func here() -> Dictionary:
	if main == null or main.get("portals") == null:
		return {}
	var s: Dictionary = main.portals.pocket
	return s if s.has("chambers") else {}


## Whether the way back out of `s` answers (a plain pocket always does).
func exit_open(s: Dictionary) -> bool:
	return not s.has("chambers") or bool(s.get("exit_lit", false))


## The chamber `pos` is in (-1 in none: a passage, or outside).
func chamber_of(s: Dictionary, pos: Vector2) -> int:
	var chambers: Array = s.get("chambers", [])
	for i in chambers.size():
		if chambers[i]["rect"].grow(-4.0).has_point(pos):
			return i
	return -1


## The climber came through the portal into pocket `s` (portals.gd).
func on_enter(s: Dictionary) -> void:
	if not s.has("chambers"):
		return
	var sc: Dictionary = SCENARIOS[s["scenario"]]
	main.banner = {"title": String(sc["name"]).to_upper(), "lines": [sc["goal"], TEXT["locked_line"] if not s["exit_lit"] else TEXT["lit"]], "t": 3.6, "inscribed": true}
	main.GuideScript.say_text(String(sc["entity"]))
	main.tip("pocket_" + String(s["scenario"]))
	if not s["exit_lit"]:
		main.tip("pocket_locked")
	if s["entered"]:
		return
	s["entered"] = true
	match String(s["scenario"]):
		"sunken":
			# One lurker in each chamber that has a spot for one; every spot from
			# RULES "lurker_more_from".
			var all: bool = main.floor_num >= int(RULES["lurker_more_from"])
			for ch in s["chambers"]:
				var spots: Array = ch["lurkers"]
				for k in (spots.size() if all else mini(spots.size(), 1)):
					_spawn("lurker", spots[k], false)
		"library":
			_start_puzzles(s)
		"den":
			var spots: Array = []
			for ch in s["chambers"]:
				spots.append_array(ch["brood"])
			spots.shuffle()
			var kind: String = main.EnemyScript.FLOCK.get(String(main.tower_data().get("beast_kind", "")), "slime")
			for k in mini(brood_count(main.floor_num), spots.size()):
				var e = _spawn(kind, spots[k], false)
				if e != null:
					s["brood"].append(e)


func _spawn(kind: String, pos: Vector2, awake: bool):
	var e = main.spawn_enemy(kind, pos)
	if e == null:
		return null
	e.aware = awake
	main.floor_total += 1
	main.foes_changed()
	return e


func _process(delta: float) -> void:
	if far != null and main != null:
		far.main = main
		far.tick(delta, here())
	if main == null or main.player == null or list.is_empty():
		return
	_redraw_t -= delta
	if _redraw_t <= 0.0:
		_redraw_t = 1.0 / 24.0
		queue_redraw()
	var s := here()
	if s.is_empty():
		return
	var p = main.player
	if p.dead or main.camp_choosing or get_tree().paused:
		return
	s["t_in"] = float(s["t_in"]) + delta
	var ci := chamber_of(s, p.global_position)
	if ci >= 0 and not s["seen"].has(ci):
		s["seen"][ci] = true
		_enter_chamber(s, ci)
	match String(s["scenario"]):
		"sunken":
			_tick_water(s, delta)
		"library":
			_tick_library(s)
		"den":
			_tick_den(s, delta)
	if not s["exit_lit"] and float(s["t_in"]) >= float(RULES["failsafe"]):
		light_exit(s, "failsafe")


func _enter_chamber(s: Dictionary, i: int) -> void:
	var ch: Dictionary = s["chambers"][i]
	if i > 0:
		main.fx_text(ch["rect"].get_center() + Vector2(0, -ch["rect"].size.y * 0.35), String(ch["name"]), Color(1.0, 0.89, 0.63))
	if String(s["scenario"]) == "den" and i == s["chambers"].size() - 1 and s["champ_state"] == "waiting":
		_raise_champion(s)
	if i >= 1 and s["exit_lit"] and not s.get("end_lit", false):
		light_end(s)  # (the failsafe lit the way back before you were past the first chamber)


## The goal done (or the failsafe): the portal back lights.
func light_exit(s: Dictionary, why: String) -> void:
	if s.get("exit_lit", false):
		return
	s["exit_lit"] = true
	s["why_lit"] = why
	var at: Vector2 = s["portal_in"]
	if why == "failsafe":
		main.banner = {"title": TEXT["lit_title"], "lines": [TEXT["failsafe"]], "t": 3.4}
	else:
		for c in s.get("chests", []):
			c.erase("locked")
		main.banner = {"title": TEXT["lit_title"], "lines": [TEXT["lit"]], "t": 3.4}
		main.MakersScript.feed(main, "vault")
		if main.profile != null:
			main.profile.note("pockets")
	_way_back_light(s)
	main.fx_ring(at, Color(0.62, 0.52, 1.0), 90.0, 0.6, 4.0)
	main.fx_burst(at, Vector2.UP, Color(0.8, 0.72, 1.0), 22, 180.0)
	main.light_flash(at, Color(0.62, 0.52, 1.0), 1.6, 1.6, 0.4)
	main.sfx("rift", 1.2, -2.0, 0.0)
	main.sfx("chime", 1.0, -2.0, 0.0)
	main.shake(3.0)
	# The portal home in the last chamber lights with it (after the failsafe,
	# only once you're past the first chamber: _enter_chamber).
	if not s.has("portal_end") and why != "failsafe":
		main.banner = {"title": TEXT["lit_title"], "lines": [TEXT["lit_back"]], "t": 3.4}
	if why != "failsafe" or past_first(s):
		light_end(s, true)
	main.tip("pocket_lit")
	queue_redraw()


## Whether the climber has been past the pocket's first chamber.
func past_first(s: Dictionary) -> bool:
	for k in s.get("seen", {}):
		if int(k) >= 1:
			return true
	return false


## The portal home lights (the last chamber, by the hoard): a ring, a burst
## and a light of its own; `quiet` when the way back's moment already rang.
func light_end(s: Dictionary, quiet := false) -> void:
	if not s.has("portal_end") or s.get("end_lit", false):
		return
	s["end_lit"] = true
	_end_light(s)
	var at: Vector2 = s["portal_end"]
	main.fx_ring(at, Color(0.62, 0.52, 1.0), 90.0, 0.6, 4.0)
	main.fx_burst(at, Vector2.UP, Color(0.8, 0.72, 1.0), 22, 180.0)
	main.light_flash(at, Color(0.62, 0.52, 1.0), 1.6, 1.6, 0.4)
	main.fx_text(at + Vector2(0, -40), TEXT["end_lit"], Color(0.8, 0.75, 1.0))
	if not quiet:
		main.banner = {"title": TEXT["lit_title"], "lines": [TEXT["lit"]], "t": 3.4}
		main.sfx("rift", 1.2, -2.0, 0.0)
		main.sfx("chime", 1.0, -2.0, 0.0)
	queue_redraw()


## Whether the portal home answers.
func end_open(s: Dictionary) -> bool:
	return bool(s.get("end_lit", false))


# --- the Sunken Vault ---------------------------------------------------------------------

## A blow (player.gd): a valve wheel it reaches turns.
func strike(from: Vector2, dir: Vector2, reach: float, arc_deg: float) -> void:
	var s := here()
	if s.is_empty() or not s.has("valves"):
		return
	var best = null
	var best_d := INF
	for v in s["valves"]:
		if v["turned"]:
			continue
		var to: Vector2 = v["pos"] - from
		var d := to.length()
		if d > reach + float(RULES["strike_reach"]) + float(RULES["valve_r"]):
			continue
		if d > 26.0 and absf(dir.angle_to(to)) > deg_to_rad(arc_deg) + 0.3:
			continue
		if d < best_d:
			best_d = d
			best = v
	if best != null:
		turn_valve(s, best)


## An arrow (projectile.gd): a wheel it hits turns (true: it stops there).
func shot(pos: Vector2) -> bool:
	var s := here()
	if s.is_empty() or not s.has("valves"):
		return false
	for v in s["valves"]:
		if not v["turned"] and pos.distance_to(v["pos"]) < float(RULES["valve_r"]) + 6.0:
			turn_valve(s, v)
			return true
	return false


## The wheels of chamber `i` turned so far (in order).
func turned_in(s: Dictionary, i: int) -> int:
	return s["valves"].filter(func(v): return int(v["chamber"]) == i and v["turned"]).size()


func _water_of(s: Dictionary, i: int) -> Dictionary:
	for w in s.get("water", []):
		if int(w["chamber"]) == i:
			return w
	return {}


## Turns wheel `v`: the right one in its chamber's order stays turned; the
## last one drains the chamber; a wrong one sets them all back.
func turn_valve(s: Dictionary, v: Dictionary) -> bool:
	if v["turned"]:
		return false
	var i: int = v["chamber"]
	var w := _water_of(s, i)
	if w.is_empty() or not w["deep"] or w["draining"]:
		return false
	v["spin"] = float(RULES["spin"])
	if int(v["order"]) != turned_in(s, i) + 1:
		for o in s["valves"]:
			if int(o["chamber"]) == i and o["turned"]:
				o["turned"] = false
				o["spin"] = float(RULES["spin"])
		main.fx_text(v["pos"] + Vector2(0, -40), TEXT["valve_wrong"], Color(0.95, 0.62, 0.55))
		main.sfx_at(v["pos"], "lever", 0.7, -2.0)
		main.sfx("wave", 0.8, -4.0, 0.0)
		main.sfx("denied", 0.8, -6.0, 0.0)
		main.shake(4.0)
		for t in w["tiles"].slice(0, 8):
			main.fx_burst(main.room.position + (Vector2(t) + Vector2(0.5, 0.5)) * CELL, Vector2.UP, WATER_RIM, 3, 90.0)
		return false
	v["turned"] = true
	main.fx_text(v["pos"] + Vector2(0, -40), TEXT["valve_turn"], WATER_RIM)
	main.sfx_at(v["pos"], "lever", 1.0 + 0.1 * float(v["order"]), -2.0)
	main.fx_ring(v["pos"], WATER_RIM, 40.0, 0.35, 3.0)
	var n: int = s["valves"].filter(func(o): return int(o["chamber"]) == i).size()
	if turned_in(s, i) >= n:
		w["draining"] = true
		main.fx_text(s["chambers"][i]["rect"].get_center() + Vector2(0, -30), TEXT["valve_drain"], WATER_RIM)
		main.sfx("bubble", 0.7, -2.0, 0.0)
		main.sfx("wave", 0.6, -2.0, 0.0)
		main.shake(3.0)
	return true


func drained_count(s: Dictionary) -> int:
	return s.get("water", []).filter(func(w): return not w["deep"]).size()


func _tick_water(s: Dictionary, delta: float) -> void:
	for v in s["valves"]:
		v["spin"] = maxf(0.0, float(v["spin"]) - delta)
	for w in s["water"]:
		if not w["draining"]:
			continue
		w["level"] = maxf(0.0, float(w["level"]) - delta * float(RULES["drain"]))
		if w["deep"] and float(w["level"]) < float(RULES["deep"]):
			w["deep"] = false
			for b in w["bodies"]:
				if b != null and is_instance_valid(b):
					b.queue_free()
			w["bodies"] = []
			if main.astar != null:
				for t in w["tiles"]:
					main.astar.set_point_solid(t, main._is_solid_tile(t.x, t.y))
			main.sfx("puzzle_solve", 0.9, -4.0, 0.0)
			if int(w["chamber"]) == s["chambers"].size() - 1:
				for c in s["chests"]:
					if String(c.get("locked", "")) == "sunk":
						c.erase("locked")
			if drained_count(s) >= s["water"].size():
				light_exit(s, "drained")
		if float(w["level"]) <= 0.0:
			w["draining"] = false


# --- the Riddle Library -------------------------------------------------------------------

## The library's puzzles, one in each gated chamber, each run by a second
## puzzle host (puzzle.gd: its blows, shots and lights come through the
## floor's host, its subs).
func _start_puzzles(s: Dictionary) -> void:
	var gi := 0
	for i in s["chambers"].size():
		var ch: Dictionary = s["chambers"][i]
		if String(ch["gate"]) != "puzzle":
			continue
		var kind: String = s["puzzles"][gi] if gi < s["puzzles"].size() else ""
		gi += 1
		var spec := puzzle_spec(s, i, kind)
		if spec.is_empty():
			_gate_open(s, i, true)  # (no riddle would fit: never stranded)
			continue
		var host = load("res://scripts/puzzle.gd").new()
		host.main = main
		main.add_child(host)
		host.setup(spec)
		host.on_solved = _puzzle_solved.bind(s, i)
		s["hosts"].append(host)
		if main.puzzle != null and main.puzzle.get("subs") != null:
			main.puzzle.subs.append(host)


## A puzzle for chamber `i` of kind `kind` (another of POOL if it won't
## fit), its rewards and modes off: {} if none fits.
func puzzle_spec(s: Dictionary, i: int, kind: String) -> Dictionary:
	var ch: Dictionary = s["chambers"][i]
	var Catalog = load("res://scripts/puzzles/catalog.gd")
	var rows: Array = []
	for r in ch["rows"]:
		var out := ""
		for c in String(r):
			out += "#" if c in ["#", "s", "r", "="] else "."
		rows.append(out)
	var sz: Vector2i = ch["size"]
	var dr := int(RULES["door_row"])
	var reserved := {}
	for y in [dr, dr + 1]:
		for x in [0, 1, sz.x - 2, sz.x - 1]:
			reserved[Vector2i(x, y)] = true
	for y in sz.y:
		var row := String(ch["rows"][y])
		for x in row.length():
			if row[x] in ["A", "E", "c", "C"]:
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						reserved[Vector2i(x + dx, y + dy)] = true
	var fl := mini(int(main.floor_num), int(RULES["puzzle_floor"]))
	var tid: String = String(main.tower_data().get("beast_kind", main.tower))
	var tries: Array = [kind] + POOL.filter(func(k): return k != kind)
	for k in tries:
		if k == "":
			continue
		var spec: Dictionary = Catalog.make(String(k), {"rect": ch["rect"], "rows": rows, "reserved": reserved, "id": "pocket"}, {}, fl, tid, [])
		if spec.is_empty():
			continue
		spec["rewards"] = []
		spec["mode"] = ""
		spec["entrances"] = []
		spec["pocket"] = true
		return spec
	return {}


func _puzzle_solved(s: Dictionary, i: int) -> void:
	if i in s["solved"]:
		return
	s["solved"].append(i)
	_gate_open(s, i)
	main.MakersScript.feed(main, "puzzle")


func _tick_library(s: Dictionary) -> void:
	if s["exit_lit"]:
		return
	if s["gates_live"].all(func(g): return g["open"]):
		light_exit(s, "solved")


## The bars after chamber `i` lift.
func _gate_open(s: Dictionary, i: int, quiet := false) -> void:
	for g in s["gates_live"]:
		if int(g["after"]) != i or g["open"]:
			continue
		g["open"] = true
		_unbox(g.get("body"), g["rect"])
		g["body"] = null
		if quiet:
			continue
		var c: Vector2 = g["rect"].get_center()
		main.fx_text(c + Vector2(0, -40), TEXT["bars_lift"], GOLD)
		main.fx_burst(c, Vector2.UP, GOLD, 12, 130.0)
		main.sfx_at(c, "door_open", 0.8, -2.0)
		main.sfx("lock_turn", 1.0, -4.0, 0.0)
		main.shake(3.0)


# --- the Beast's Den ----------------------------------------------------------------------

func brood_left(s: Dictionary) -> int:
	return s.get("brood", []).filter(func(e): return e != null and is_instance_valid(e) and not e.dead).size()


func _tick_den(s: Dictionary, delta: float) -> void:
	var gate_open: bool = s["gates_live"].all(func(g): return g["open"])
	if not gate_open:
		var ci := chamber_of(s, main.player.global_position)
		if ci >= 1:
			s["brood_t"] = float(s["brood_t"]) + delta
		if brood_left(s) <= 0 or float(s["brood_t"]) >= float(RULES["brood_failsafe"]):
			if brood_left(s) > 0:
				main.fx_text(main.player.global_position + Vector2(0, -50), TEXT["brood_wait"], GOLD)
			for g in s["gates_live"]:
				_gate_open(s, int(g["after"]))
	if s["champ_state"] == "fighting":
		var k = s.get("champ")
		if k == null or not is_instance_valid(k) or k.dead:
			s["champ_state"] = "done"
			s["champ"] = null
			light_exit(s, "champion")


func _raise_champion(s: Dictionary) -> void:
	var at: Vector2 = s["chambers"][-1]["champ"]
	if at == Vector2.INF:
		at = s["chambers"][-1]["rect"].get_center()
	var e = main.vaults.raise_champion(at) if main.get("vaults") != null else null
	if e == null:
		s["champ_state"] = "done"
		light_exit(s, "champion")
		return
	s["champ"] = e
	s["champ_state"] = "fighting"
	main.banner = {"title": String(TEXT["champion"]).to_upper(), "lines": [TEXT["champion_rises"]], "t": 3.0}


# --- the HUD -------------------------------------------------------------------------------

## True while the climber is in a pocket (the HUD's lane shows its line).
func live() -> bool:
	return not here().is_empty()


## The HUD's lane: the pocket's name, how far along, the way back; the
## champion's health while it stands.
func chips() -> Array:
	var s := here()
	if s.is_empty():
		return []
	var out: Array = []
	var sc: Dictionary = SCENARIOS[s["scenario"]]
	var line := ""
	match String(s["scenario"]):
		"sunken":
			line = TEXT["drained"] % [drained_count(s), s["water"].size()]
		"library":
			line = TEXT["puzzles"] % [s["gates_live"].filter(func(g): return g["open"]).size(), s["gates_live"].size()]
		"den":
			if not s["gates_live"].all(func(g): return g["open"]):
				line = TEXT["brood"] % brood_left(s)
			var k = s.get("champ")
			if k != null and is_instance_valid(k) and not k.dead:
				out.append({"id": "pocket_champ", "text": String(TEXT["champion"]), "gauge": clampf(k.hp / k.max_hp, 0.0, 1.0),
					"gauge_color": Color(0.95, 0.72, 0.3), "color": GOLD, "edge": Color(0.85, 0.65, 0.3)})
	var way: String = TEXT["chip_lit"] if s["exit_lit"] else TEXT["chip_dark"]
	var text := "%s  ·  %s" % [sc["name"], way] if line == "" else "%s  ·  %s  ·  %s" % [sc["name"], line, way]
	out.append({"id": "pocket", "text": text, "color": GOLD if not s["exit_lit"] else Color(0.8, 0.75, 1.0), "edge": GOLD, "wrap": true})  # (whole on a phone: the way back matters)
	return out


# --- tests: can it be done? ---------------------------------------------------------------

## Walks pocket `s` (planned) from where you arrive the way its rules allow,
## step by step (tests/parts/pockets.gd): {ok, steps: [tiles reached at
## each step], hoard: true if every chest can be reached in the end}.
## Water is a wall until its chamber's wheels (on the near side) can all be
## reached; bars are walls until the chamber before them is reached.
static func reach(s: Dictionary) -> Dictionary:
	var walk := {}
	for t in walk_tiles(s):
		walk[t] = true
	var blocked := {}
	for ch in s["chambers"]:
		for t in ch["shelves"] + ch["desks"] + ch["ledge"]:
			blocked[t] = true
	var water := {}  # tile -> chamber
	for i in s["chambers"].size():
		for t in s["chambers"][i]["water"]:
			water[t] = i
	var gate_at := {}  # tile -> chamber before it
	for g in s.get("gates", []):
		for t in g["tiles"]:
			gate_at[t] = int(g["after"])
	var drained := {}
	var opened := {}
	var start := _tile_of(s["portal_in"])
	var steps: Array = []
	for guard in 12:
		var seen := {start: true}
		var q: Array = [start]
		while not q.is_empty():
			var t: Vector2i = q.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = t + d
				if seen.has(n) or not walk.has(n) or blocked.has(n):
					continue
				if water.has(n) and not drained.has(water[n]):
					continue
				if gate_at.has(n) and not opened.has(gate_at[n]):
					continue
				seen[n] = true
				q.append(n)
		steps.append(seen)
		var more := false
		for i in s["chambers"].size():
			var ch: Dictionary = s["chambers"][i]
			var inside := false
			for t in seen:
				if ch["rect"].has_point(ORIGIN + (Vector2(t) + Vector2(0.5, 0.5)) * CELL):
					inside = true
					break
			if not inside:
				continue
			if not ch["water"].is_empty() and not drained.has(i):
				# Its wheels: each beside a tile reached.
				var all := true
				for v in ch["valves"]:
					var vt := _tile_of(v)
					all = all and [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d): return seen.has(vt + d))
				if all:
					drained[i] = true
					more = true
			if String(ch["gate"]) != "" and not opened.has(i):
				opened[i] = true
				more = true
		if not more:
			break
	var last: Dictionary = steps[-1]
	var hoard := true
	for ch in s["chambers"]:
		for pos in ch["best"] + ch["lesser"]:
			var ct := _tile_of(pos)
			hoard = hoard and (last.has(ct) or [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d): return last.has(ct + d)))
	var every := true
	for ch in s["chambers"]:
		var inside := false
		for t in last:
			if ch["rect"].has_point(ORIGIN + (Vector2(t) + Vector2(0.5, 0.5)) * CELL):
				inside = true
				break
		every = every and inside
	return {"ok": every and hoard, "steps": steps, "hoard": hoard, "drained": drained.size(), "opened": opened.size()}


static func _tile_of(pos: Vector2) -> Vector2i:
	return Vector2i(((pos - ORIGIN) / CELL).floor())


# --- drawing ---------------------------------------------------------------------------------

func _view() -> Rect2:
	var cam: Camera2D = main.camera
	if cam == null:
		return Rect2(-1e6, -1e6, 2e6, 2e6)
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(60.0)


func _draw() -> void:
	if main == null or list.is_empty():
		return
	var view := _view()
	var t := Time.get_ticks_msec() * 0.001
	for s in list:
		if not s["open"] or not view.intersects(s["rect"]):
			continue
		var b := Draw.Batch.new()
		for i in s["chambers"].size():
			var ch: Dictionary = s["chambers"][i]
			if not view.intersects(ch["rect"]):
				continue
			_draw_cold(b, ch["rect"])
			for pos in ch["tracks"]:
				_draw_track(b, pos)
			for pos in ch["bones"]:
				_draw_bones(b, pos)
			for tt in ch["shallows"]:
				_draw_shallow(b, _tile_rect(tt), t)
			for tt in ch["ledge"]:
				_draw_ledge(b, tt, ch["ledge"])
			for tt in ch["shelves"]:
				_draw_shelf(b, _tile_rect(tt), tt)
			for tt in ch["desks"]:
				_draw_desk(b, _tile_rect(tt))
			if ch["champ"] != Vector2.INF:
				_draw_nest(b, ch["champ"], s.get("champ_state", "") == "done")
		for w in s.get("water", []):
			_draw_water(b, w, t)
		for v in s.get("valves", []):
			_draw_valve(b, v, s, t)
		for g in s.get("gates_live", []):
			_draw_gate(b, g, t)
		b.flush(self)
		# The wheels' carvings and the bars' signs: flat, readable.
		var font: Font = ThemeDB.fallback_font
		for v in s.get("valves", []):
			_draw_carving(v, font)


## A chamber's edges, a little colder and dimmer (the far place: pocket_far.gd).
func _draw_cold(b, r: Rect2) -> void:
	var c: Color = Far.LOOK["cold"]
	var w := float(Far.LOOK["cold_in"])
	var none := Color(c, 0.0)
	b.grad_rect(Rect2(r.position, Vector2(r.size.x, w)), c, none)
	b.grad_rect(Rect2(Vector2(r.position.x, r.end.y - w), Vector2(r.size.x, w)), none, c)
	b.grad_rect(Rect2(r.position, Vector2(w, r.size.y)), c, none, false)
	b.grad_rect(Rect2(Vector2(r.end.x - w, r.position.y), Vector2(w, r.size.y)), none, c, false)


func _draw_water(b, w: Dictionary, t: float) -> void:
	var lv: float = w["level"]
	var set := {}
	for tt in w["tiles"]:
		set[tt] = true
	for tt in w["tiles"]:
		var r := _tile_rect(tt)
		if lv <= 0.0:
			# Drained: wet stone, a puddle here and there.
			b.rect(r, Color(WATER, 0.12))
			if (tt.x * 7 + tt.y * 3) % 5 == 0:
				b.oval(r.get_center() + Vector2(4, 6), Vector2(9, 4), 0.0, Color(WATER_RIM, 0.18))
			continue
		var deep := WATER_DEEP.lerp(WATER, 1.0 - lv)
		b.rect(r, Color(deep, 0.55 + 0.4 * lv))
		# Ripples drifting on it.
		var ph := t * 1.3 + float(tt.x) * 0.9 + float(tt.y) * 0.6
		var y := r.position.y + CELL * (0.3 + 0.4 * fposmod(ph * 0.25, 1.0))
		b.line(Vector2(r.position.x + 6, y), Vector2(r.end.x - 10, y + 1.5), Color(WATER_RIM, 0.12 + 0.12 * lv), 1.5)
		# A rim where it meets the stone (top-left lit).
		for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)]:
			if set.has(tt + d):
				continue
			var a: Vector2
			var e: Vector2
			match d:
				Vector2i(0, -1):
					a = r.position
					e = Vector2(r.end.x, r.position.y)
				Vector2i(-1, 0):
					a = r.position
					e = Vector2(r.position.x, r.end.y)
				Vector2i(0, 1):
					a = Vector2(r.position.x, r.end.y)
					e = r.end
				_:
					a = Vector2(r.end.x, r.position.y)
					e = r.end
			b.line(a, e, Color(WATER_RIM, 0.55 * lv + 0.1), 2.0)
	if lv > 0.0 and lv < 1.0 and w["draining"]:
		# Draining: a swirl over its middle.
		var c := Vector2.ZERO
		for tt in w["tiles"]:
			c += _tile_rect(tt).get_center()
		c /= float(w["tiles"].size())
		for k in 3:
			var ang := t * 3.0 + k * TAU / 3.0
			b.arc(c, 14.0 + 8.0 * k, ang, ang + 1.8, 10, Color(WATER_RIM, 0.35 * lv), 2.0)


func _draw_shallow(b, r: Rect2, t: float) -> void:
	b.rect(r, Color(WATER, 0.32))
	var y := r.position.y + CELL * (0.35 + 0.3 * fposmod(t * 0.3 + r.position.x * 0.01, 1.0))
	b.line(Vector2(r.position.x + 8, y), Vector2(r.end.x - 8, y), Color(WATER_RIM, 0.18), 1.2)


func _draw_valve(b, v: Dictionary, s: Dictionary, t: float) -> void:
	var c: Vector2 = v["pos"]
	var rr := float(RULES["valve_r"])
	var w := _water_of(s, int(v["chamber"]))
	var done: bool = w.is_empty() or not w["deep"]
	b.contact(c + Vector2(0, rr * 0.7), rr * 1.1)
	b.box(Rect2(c + Vector2(-5, -2), Vector2(10, rr + 4)), Color(0.34, 0.33, 0.36))  # (the stone post)
	var spin: float = float(v["spin"]) / maxf(float(RULES["spin"]), 0.01)
	var ang := (1.0 - spin) * TAU * 0.5 + (PI * 0.25 if v["turned"] else 0.0)
	var lit := WATER_RIM if (v["turned"] or done) else IRON.lightened(0.15)
	b.arc(c, rr, 0.0, TAU, 24, Palette.OUTLINE, 5.5)
	b.arc(c, rr, 0.0, TAU, 24, IRON, 3.5)
	b.arc(c, rr, PI * 1.05, PI * 1.7, 10, Color(lit, 0.9), 1.6)  # (the light catches its top-left)
	for k in 4:
		var d := Vector2.from_angle(ang + k * PI * 0.5)
		b.stroke(c + d * 3.0, c + d * (rr - 1.5), IRON, 2.4)
	b.ball(c, 4.0, lit)
	if v["turned"] and not done:
		b.arc(c, rr + 5.0, 0.0, TAU, 24, Color(WATER_RIM, 0.35 + 0.2 * sin(t * 4.0)), 1.5)


## The carving over a wheel: a small slab with its order's notches (flat, so it reads).
func _draw_carving(v: Dictionary, _font: Font) -> void:
	var c: Vector2 = v["pos"] + Vector2(0, -float(RULES["valve_r"]) - 16.0)
	var n: int = v["order"]
	var w := 8.0 + n * 9.0
	var r := Rect2(c - Vector2(w * 0.5, 7), Vector2(w, 14))
	draw_rect(r.grow(1.5), Palette.OUTLINE)
	draw_rect(r, Color(0.42, 0.4, 0.44))
	var col := WATER_RIM if v["turned"] else Color(0.95, 0.85, 0.55)
	for k in n:
		draw_circle(Vector2(r.position.x + 8.5 + k * 9.0, c.y), 3.0, col)


func _draw_gate(b, g: Dictionary, t: float) -> void:
	var r: Rect2 = g["rect"]
	if g["open"]:
		b.rect(Rect2(r.position + Vector2(10, 0), Vector2(r.size.x - 20, 4)), Color(0.2, 0.18, 0.16, 0.6))
		return
	b.rect(r.grow(-1.0), Color(0.05, 0.04, 0.06, 0.45))
	for i in 5:
		var y := r.position.y + r.size.y * (i + 0.5) / 5.0
		b.bar(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y), IRON, 4.0)
	b.bar(Vector2(r.get_center().x, r.position.y + 2), Vector2(r.get_center().x, r.end.y - 2), IRON.darkened(0.2), 5.0)
	# Its sign: a book (a riddle) or a paw (the brood).
	var c := r.get_center()
	var pulse := 0.6 + 0.4 * sin(t * 2.5)
	b.circle(c, 9.0, Palette.OUTLINE)
	b.circle(c, 7.5, Color(0.25, 0.2, 0.16))
	var col := Color(GOLD, pulse)
	if String(g["why"]) == "puzzle":
		b.rect(Rect2(c + Vector2(-5, -3.5), Vector2(4.5, 7)), col)
		b.rect(Rect2(c + Vector2(0.5, -3.5), Vector2(4.5, 7)), col)
	else:
		b.dot(c + Vector2(0, 2), 3.0, col)
		for k in 3:
			b.dot(c + Vector2(-3.5 + k * 3.5, -3.0 + absf(k - 1) * 1.5), 1.6, col)


func _draw_shelf(b, r: Rect2, tt: Vector2i) -> void:
	var box := r.grow(-2.0)
	b.box(box, WOOD)
	var inner := box.grow(-3.0)
	var spines := [Color(0.55, 0.22, 0.2), Color(0.25, 0.38, 0.5), Color(0.5, 0.45, 0.22), Color(0.3, 0.45, 0.28), Color(0.45, 0.3, 0.5)]
	for row in 2:
		var y0 := inner.position.y + row * inner.size.y * 0.5
		var x := inner.position.x
		var k := tt.x * 3 + tt.y * 5 + row
		while x < inner.end.x - 3.0:
			var w := 3.0 + float(posmod(k * 7, 3))
			var h := inner.size.y * 0.5 - 2.0 - float(posmod(k * 5, 3))
			b.rect(Rect2(Vector2(x, y0 + inner.size.y * 0.5 - 1.0 - h), Vector2(w, h)), spines[posmod(k, spines.size())])
			x += w + 0.8
			k += 1
		b.rect(Rect2(Vector2(inner.position.x, y0 + inner.size.y * 0.5 - 1.5), Vector2(inner.size.x, 2.0)), WOOD.darkened(0.35))


func _draw_desk(b, r: Rect2) -> void:
	var c := r.get_center()
	b.contact(c + Vector2(0, 12), 14.0)
	b.box(Rect2(c + Vector2(-14, -6), Vector2(28, 16)), WOOD.lightened(0.08))
	# An open book on it, a clue in its lines.
	b.fill(PackedVector2Array([c + Vector2(-11, -8), c + Vector2(0, -6), c + Vector2(0, 4), c + Vector2(-11, 2)]), Color(0.92, 0.88, 0.78))
	b.fill(PackedVector2Array([c + Vector2(0, -6), c + Vector2(11, -8), c + Vector2(11, 2), c + Vector2(0, 4)]), Color(0.88, 0.84, 0.74))
	for k in 3:
		b.line(c + Vector2(-9, -4 + k * 2.5), c + Vector2(-2, -3 + k * 2.5), Color(0.3, 0.25, 0.2, 0.6), 1.0)
		b.line(c + Vector2(2, -3 + k * 2.5), c + Vector2(9, -4 + k * 2.5), Color(0.3, 0.25, 0.2, 0.6), 1.0)


func _draw_ledge(b, tt: Vector2i, all: Array) -> void:
	var r := _tile_rect(tt)
	var stone := Color(0.4, 0.37, 0.36)
	b.box(Rect2(r.position + Vector2(8, 0), Vector2(r.size.x - 16, r.size.y)), stone)
	# Its front face where it ends (a step down).
	if not all.has(tt + Vector2i(0, 1)):
		b.rect(Rect2(Vector2(r.position.x + 8, r.end.y - 8), Vector2(r.size.x - 16, 8)), stone.darkened(0.35))


func _draw_bones(b, c: Vector2) -> void:
	b.stroke(c + Vector2(-9, -2), c + Vector2(7, 3), BONE, 3.0)
	b.dot(c + Vector2(-9, -2), 2.6, BONE)
	b.dot(c + Vector2(7, 3), 2.6, BONE)
	b.stroke(c + Vector2(-3, 6), c + Vector2(5, -6), BONE.darkened(0.12), 2.4)
	b.ball(c + Vector2(10, -6), 4.0, BONE)  # (a skull, small)
	b.dot(c + Vector2(9, -6.5), 1.0, Palette.OUTLINE)


func _draw_track(b, c: Vector2) -> void:
	var col := Color(0.12, 0.09, 0.07, 0.45)
	b.oval(c + Vector2(0, 3), Vector2(5, 4), 0.0, col)
	for k in 3:
		b.dot(c + Vector2(-5 + k * 5, -3 - absf(k - 1) * 1.5), 2.0, col)


func _draw_nest(b, c: Vector2, empty: bool) -> void:
	b.oval(c + Vector2(0, 6), Vector2(34, 16), 0.0, Color(0.38, 0.3, 0.2, 0.55))
	for k in 10:
		var ang := k * TAU / 10.0
		var a := c + Vector2(cos(ang) * 28.0, 6.0 + sin(ang) * 12.0)
		b.stroke(a, a + Vector2.from_angle(ang + 1.3) * 12.0, Color(0.55, 0.45, 0.28, 0.8), 2.0)
	if not empty:
		b.ball(c + Vector2(-12, 4), 3.0, BONE)
		b.ball(c + Vector2(14, 8), 3.0, BONE)
