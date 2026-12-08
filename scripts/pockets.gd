extends Node2D
## POCKET DIMENSIONS, AS SCENARIOS: a pocket leads to a run of THREE
## HAND-BUILT CHAMBERS outside the floor (text maps below, laid in a strip
## under the floor's own area and dressed in the tower's stone), and you're
## LOCKED IN: the portal back stays dark until the pocket's goal is done,
## then lights (a banner, a sound). The floor waits outside as it was
## (portals.gd holds its monsters still). Dying in one is an ordinary fall.
##
## The six scenarios (SCENARIOS), one drawn for each pocket, one seen lately
## a little less likely (climb_memory.gd "pockets"), unless its doorway
## decides (DOORWAYS below):
##   sunken    THE SUNKEN VAULT: flooded chambers. Strike the valve wheels in
##             the order their carvings show (one notch, two, three) and the
##             deep water in that chamber drains; a wrong wheel and they all
##             slam back (try again). Lurkers wait in the shallows. The hoard
##             lies on the drowned floor of the last chamber.
##   library   THE RIDDLE LIBRARY: stacks and reading rooms. Each of the first
##             two chambers holds one of the floor puzzles (POOL: lanterns,
##             bells, statues; their own rule plaques and clues), run by a
##             second puzzle host (puzzle.gd subs): solved, the bars at its
##             far door lift. A wrong answer resets it, as on a floor. The
##             hoard is in the last reading room.
##   den       THE BEAST'S DEN: tracks and bones lead in; a hollow of the
##             tower's brood (its beast's flock: bats, lurkers, cinders...)
##             whose far bars lift when they fall; then the champion's lair,
##             built round it (pillars to break its line, a ledge with the
##             hoard behind it): a crowned champion of the tower rises as you
##             step in (vaults.gd raise_champion, scaled to the floor). Its
##             fall opens the way back and unchains the hoard.
##   glass     THE HALL OF GLASS (the old branch-room mirror rooms, mirror.gd):
##             silvered chambers. Shatter the cracked panes and the bars lift;
##             an ECHO of you (a lesser mirror image: half its health, no
##             spells) steps out in the second hall and its fall lifts the
##             next bars; in the last, YOUR REFLECTION (the full mirror image:
##             your weapon's swings or shots, your armour, rolls, guard and up
##             to two of your marks' spells, your look) steps out of the great
##             mirror. Its fall unchains the hoard (the mirror's prize is the
##             hoard now: it leaves no crystal of its own).
##   warden    THE WARDEN'S HALL (the old sealed wings' question, from
##             WARDEN: one stated rule (take no hit, be quick, fell every
##             foe staggered) kept over waves of the tower's own, a wave in
##             the first hall and the rest in the second, the bars lifting as
##             each hall falls quiet. Kept: the hoard opens, and on an early
##             floor with a part fully soaked a Maker may grant its mark
##             (main.gd try_earned_mark, essence_flow.gd EARNED). Broken:
##             either the hoard's gear stays shut for good (a lesser prize),
##             or the tower sends its champion, whose fall opens the way while
##             the last hall's chests stay shut for good.
##   clockwork THE CLOCKWORK GALLERY: a timing run. Each hall is crossed by
##             bands of spike plates on a beat (traps.gd's own plates: a
##             wave rolling across them, warned before it rises, a roll or a
##             jump passing through); a lever beyond each band stills it and
##             lifts the bars, and the last lever lights the way back and
##             frees the hoard.
##
## ALWAYS COMPLETABLE: wheels can always be struck again, puzzles reset on a
## failure, panes always break, spikes always leave a gap, the brood's (and
## the echo's, and a stalled wave's) bars lift on their own after RULES
## "brood_failsafe", and if the goal still isn't done after RULES "failsafe"
## seconds inside, the way back lights anyway (the hoard stays shut).
## tests/parts/pockets.gd walks every pocket in every tower (reach() below)
## and solves each.
##
## THE HOARD (HOARD): the old pocket vault's three chests, spread so the
## last chamber holds the best: gear a rarity up and a choice of crystals
## there, the smaller crystal (or, from floor 3, a mimic) in a middle
## chamber, and rarely the Summit Blade's lead (vaults.gd opens them all).
## No more than the old vault (slow growth). HOARD "extra" is the hook for
## more chest kinds in the last chamber (a later "climb pick").
##
## THE DOORWAYS (DOORWAYS; floors.gd _place_pocket): on about one floor in
## two from floor 2 (never floor 1, floor 6, a camp or the summit) a floor
## holds ONE pocket, and its way in is one of four:
##   wall    a hidden spot in a spine room's wall (wings.gd secrets: dust,
##           a hollow knock, Keen Eyes): lean on it or break it;
##   portal  one of the floor's portals made a POCKET PORTAL: the same ring
##           with a gold rim and a gold swirl turning the other way
##           (portals.gd draw_portal "pocket"), asleep until the floor's
##           portals wake;
##   sealed  a SEALED DOOR in a spine room's wall (wings.gd: the dark stone
##           slab with the watching eye): lean on it and it grinds open on a
##           portal; it leans to the Warden's Hall ("sealed_lean");
##   mirror  a TALL SILVERED MIRROR standing in a room (in place of one of
##           the floor's portals, never the entrance's or the stair hall's):
##           step into it and it leads to the Hall of Glass. Never on the
##           bondless first climb (mirror.gd climb_ok), from "mirror_from".
##
## Words and numbers: TEXT, RULES, DOORWAYS, HOARD, SCENARIOS, WARDEN (the
## Data editor).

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
	"panes": "Cracked panes: %d",
	"pane_breaks": "The pane shatters",
	"bars_panes": "Shatter the cracked panes and these bars lift.",
	"bars_echo": "These bars lift when your echo falls.",
	"echo": "Your echo",
	"echo_rises": "An echo of you steps out of the glass.",
	"reflection": "Your reflection",
	"reflection_rises": "The great mirror stirs. What steps out fights the way you do.",
	"glass_chained": "Chained to the glass until your reflection falls",
	"rule_title": "THE WARDEN ASKS",
	"waves": "%d waves of the tower's own.",
	"wave": "Wave %d of %d",
	"broken_title": "THE WARDEN SAW",
	"broken_lesser": "Finish the waves: the hoard will give you less.",
	"broken_champion": "The tower sends its champion. Fell it and the way opens.",
	"answered_title": "THE QUESTION IS ANSWERED",
	"lesser_title": "THE WARDEN GIVES, GRUDGINGLY",
	"lesser": "The way back is lit. The hoard's gear stays shut.",
	"dark_title": "THE CHAMPION FALLS",
	"dark": "The way back is lit. The last hall's chests stay shut for good.",
	"bars_waves": "These bars lift when this hall's waves fall.",
	"warded": "Sealed until the question is answered",
	"shut_for_good": "Shut for good",
	"bands": "Levers pulled %d of %d",
	"lever": "The machine stills",
	"bars_lever": "Pull the lever beyond the spikes and these bars lift.",
	"geared": "Locked until the last lever is pulled",
}

## failsafe: seconds inside before the way back lights anyway; brood_failsafe:
## seconds before the brood's bars give way (the echo's and a stalled wave's
## too); drain: how fast a chamber's water falls (level a second); deep: the
## level from which water stops you; spin: a wheel's turn (seconds);
## valve_r: a wheel's size (px); strike_reach: how far a blow turns one;
## lurker_more_from: the floor from which every lurker spot in the shallows
## holds one (below it, one a chamber); brood: the brood's count (base, +1
## every this many floors, at most); puzzle_floor: the floor the library's
## puzzles are made as (at most: tier 2); echo_hp: the echo's share of a
## mirror image's health; pane_r: a cracked pane's reach for a blow;
## lever_r: a lever's size (px); spikes: the clockwork's beat (seconds,
## times traps.gd pace: a band's cycle, each column's or row's step, warn,
## fire, more fire with the floor's difficulty); light: each chamber's
## light; layout: the strip under the floor (tiles: gap above it, margin
## round it, the passages' length, the doorway's first row in every chamber).
static var RULES := {"failsafe": 480.0, "brood_failsafe": 150.0, "drain": 0.55, "deep": 0.45, "spin": 0.7, "valve_r": 15.0,
	"strike_reach": 20.0, "lurker_more_from": 6, "brood_base": 3, "brood_every": 4, "brood_most": 6, "puzzle_floor": 8,
	"echo_hp": 0.5, "pane_r": 22.0, "lever_r": 13.0, "spike_cycle": 2.8, "spike_step": 0.45, "spike_warn": 0.5, "spike_fire": 0.6, "spike_fire_more": 0.3,
	"light": 0.5, "light_reach": 230.0, "gap": 3, "margin": 2, "passage": 3, "door_row": 4}

## How often a floor of rooms holds a pocket (from floor "from"; never floor
## 1, floor 6, a camp or the summit: floors.gd portals_on), and its way in
## (weights; a way the floor has no room for gives way to another): a hidden
## wall, a pocket portal, a sealed door, a tall mirror (from "mirror_from",
## as the old mirror rooms were, never on the bondless first climb). A sealed door leads to the Warden's
## Hall "sealed_lean" of the time (else any scenario); a mirror always to the
## Hall of Glass. About one floor in two: before, a climb held a sealed wing
## on nearly every floor, a mirror room on one floor in six and a pocket on
## about one in two; now the pocket is the one locked-in set piece, three
## chambers long, and a climb gives no more than its hoards (slow growth).
static var DOORWAYS := {"chance": 0.5, "from": 2, "ways": {"wall": 1.0, "portal": 1.0, "sealed": 1.0, "mirror": 0.8}, "mirror_from": 4, "sealed_lean": 0.65}

## What the hoard holds: the last chamber's chests ("best"), the middle
## chamber's ("lesser": the smaller crystal, or a mimic from mimic.gd's
## floor), and "extra": more chest kinds for the last chamber (the hook for
## a later "climb pick": vaults.gd open_chest must know the kind).
static var HOARD := {"best": ["gear", "crystals"], "lesser": ["small"], "extra": []}

## The library's puzzles (puzzles/catalog.gd kinds that fit a chamber).
static var POOL := ["lanterns", "bells", "statues"]

## THE WARDEN'S QUESTION (the old sealed wings'): its rules (a name, the rule
## as told, its emblem on the bars and the stone, how often it's picked and
## from which floor), what breaking one brings (weights), and the waves (how
## many in all, the monsters' budget a wave, Floors.MONSTERS costs, and its
## growth a floor, at most this many at once, the pause between waves, the
## pause before the first).
static var CONDITIONS := {
	"untouched": {"name": "Untouched", "rule": "Take no hit.", "emblem": "shield", "weight": 1.0, "from": 2,
		"broken": "You were struck."},
	"swift": {"name": "Swift", "rule": "Beat every wave within %d seconds.", "emblem": "hourglass", "weight": 1.0, "from": 2,
		"per_wave": 16.0, "base": 8.0, "broken": "Too slow."},
	"staggered": {"name": "Staggered", "rule": "Every foe must fall while staggered: parry it, then strike.", "emblem": "blades", "weight": 0.7, "from": 4,
		"broken": "A foe fell unstaggered."},
}
static var WARDEN := {"fail": {"lesser": 0.55, "champion": 0.45}, "count": [2, 3], "budget": 2.6, "per_floor": 0.35, "most": 4, "gap": 1.4, "rule_time": 2.4}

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
##   g  a glass pane (blocks walking)   P  a cracked pane (blocks walking until shattered)
##   e  where your echo steps out       R  where your reflection steps out (the great mirror over it)
##   W  where a warden's wave may come  Q  the warden's eye stone (blocks walking)
##   ^  a spike plate on the beat       l  a lever (strike it or walk up to it)
## "gate": bars at the far door of that chamber ("puzzle", "brood", "panes",
## "echo", "waves" or "lever"). "wave" (clockwork): how the beat rolls
## across its spikes ("cols" left to right, "cols_back" right to left,
## "rows" top to bottom).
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
	"glass": {"name": "The Hall of Glass", "weight": 1.0, "door": "mirror", "from": 4,
		"entity": "Glass on every wall, and you in every pane. Break what's cracked.",
		"goal": "Shatter the cracked panes, beat your echo, then your reflection: its fall frees the hoard.",
		"chambers": [
			{"name": "The Silvered Gallery", "gate": "panes", "map": [
				"##....g....##",
				"#..P......g.#",
				"#.....g.....#",
				"#.g.......P.#",
				".A....g......",
				"......g......",
				"#.g.......g.#",
				"#.....g.....#",
				"#..g.....P..#",
				"##....g....##",
			]},
			{"name": "The Hall of Echoes", "gate": "echo", "map": [
				"###........###",
				"#...g....g...#",
				"#............#",
				"#..g..e...g..#",
				"..............",
				"..............",
				"#..g......g..#",
				"#............#",
				"#c..g....g...#",
				"###........###",
			]},
			{"name": "The Last Mirror", "map": [
				"####......####",
				"#............#",
				"#.g...R....g.#",
				"#...........C#",
				"..............",
				"...........E.#",
				"#............#",
				"#.g........g.#",
				"#...........C#",
				"####......####",
			]},
		]},
	"warden": {"name": "The Warden's Hall", "weight": 1.0, "door": "sealed",
		"entity": "The eye on the door watches here too. Keep its rule.",
		"goal": "Keep the warden's rule through every wave. The bars lift as each hall falls quiet.",
		"chambers": [
			{"name": "The Eye's Antechamber", "gate": "waves", "map": [
				"##.........##",
				"#..W.....W..#",
				"#.....Q.....#",
				"#...........#",
				".A...........",
				".............",
				"#...........#",
				"#..W.....W..#",
				"#.....W.....#",
				"##.........##",
			]},
			{"name": "The Warden's Hall", "gate": "waves", "map": [
				"###........###",
				"#..W......W..#",
				"#...o....o...#",
				"#............#",
				"......WW......",
				"..............",
				"#............#",
				"#...o....o...#",
				"#c.W......W..#",
				"###........###",
			]},
			{"name": "The Warden's Vault", "map": [
				"####....####",
				"#....Q.....#",
				"#..........#",
				"#..C....C..#",
				"............",
				"......E.....",
				"#..........#",
				"#..........#",
				"############",
			]},
		]},
	"clockwork": {"name": "The Clockwork Gallery", "weight": 1.0,
		"entity": "It ticks. Watch the beat, go behind it, and pull what stops it.",
		"goal": "Cross each hall between the spikes' beats and pull the lever beyond. The last one frees the hoard.",
		"chambers": [
			{"name": "The Ticking Hall", "gate": "lever", "wave": "cols", "map": [
				"####^^^^####",
				"#...^^^^..l#",
				"#...^^^^...#",
				"#...^^^^...#",
				".A..^^^^....",
				"....^^^^....",
				"#...^^^^...#",
				"#...^^^^...#",
				"#...^^^^...#",
				"####^^^^####",
			]},
			{"name": "The Teeth", "gate": "lever", "wave": "cols_back", "map": [
				"###^^..^^###",
				"#..^^..^^..#",
				"#..^^..^^..#",
				"#..^^..^^.l#",
				"...^^..^^...",
				"...^^..^^...",
				"#..^^..^^..#",
				"#..^^..^^..#",
				"#c.^^..^^..#",
				"###^^..^^###",
			]},
			{"name": "The Mainspring", "wave": "rows", "map": [
				"###..^^^^...##",
				"#....^^^^....#",
				"#....^^^^..C.#",
				"#....^^^^....#",
				".....^^^^..E.#",
				".....^^^^....#",
				"#....^^^^....#",
				"#....^^^^..C.#",
				"#....^^^^.l..#",
				"###..^^^^...##",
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

## A scenario for a new pocket through doorway `way`: a mirror always leads
## to the Hall of Glass, a sealed door leans to the Warden's Hall (DOORWAYS
## "sealed_lean"); otherwise at random by weight, one seen lately less likely
## (never the Hall of Glass on the bondless first climb; none below its
## "from" floor). The dev tools' `force` decides it outright.
static func pick_scenario(way := "", first_climb := false, floor_num := 99) -> String:
	if force != "" and SCENARIOS.has(force):
		return force
	if way == "mirror":
		return "glass"
	if way == "sealed" and float(SCENARIOS["warden"].get("weight", 1.0)) > 0.0 and randf() < float(DOORWAYS["sealed_lean"]):
		return "warden"
	var w := {}
	for id in SCENARIOS:
		if (id == "glass" and first_climb) or float(SCENARIOS[id].get("weight", 1.0)) <= 0.0 or floor_num < int(SCENARIOS[id].get("from", 0)):
			continue
		w[id] = float(SCENARIOS[id].get("weight", 1.0))
	if w.is_empty():
		return "sunken"
	return Memory.pick("pockets", w.keys(), w)


## Dev tools: the next floor of rooms holds a pocket of this scenario ("":
## as chance has it; main.gd clears it once one is planned).
static var force := ""


## A planned floor's pocket record ({} if none): its hidden wall's or sealed
## door's secret, or its pocket portal's or mirror's.
static func of_plan(plan: Dictionary) -> Dictionary:
	for s in plan.get("secrets", []):
		if s.has("chambers"):
			return s
	return plan.get("pocket_portal", {})


## Whether a floor of rooms holds a pocket, and its way in ("" for none:
## DOORWAYS), rolled before the floor's side cells are handed out.
static func doorway_roll(floor_num: int, portals_on: bool, first_climb := false) -> String:
	if not portals_on or floor_num < int(DOORWAYS["from"]):
		return ""
	if force == "":
		if randf() >= float(DOORWAYS["chance"]):
			return ""
		return pick_way(floor_num, first_climb)
	match force:
		"glass":
			return "mirror"
		"warden":
			return "sealed"
	return pick_way(floor_num, first_climb, ["mirror"])


## A doorway by weight (DOORWAYS "ways"), leaving out `skip` (ways the floor
## has no room for) and a mirror below "mirror_from" or on the first climb.
static func pick_way(floor_num: int, first_climb: bool, skip: Array = []) -> String:
	var w := {}
	var total := 0.0
	for k in DOORWAYS["ways"]:
		if k in skip or float(DOORWAYS["ways"][k]) <= 0.0:
			continue
		if k == "mirror" and (first_climb or floor_num < int(DOORWAYS["mirror_from"])):
			continue
		w[k] = float(DOORWAYS["ways"][k])
		total += w[k]
	if w.is_empty():
		return ""
	var roll := randf() * total
	for k in w:
		roll -= float(w[k])
		if roll <= 0.0:
			return String(k)
	return String(w.keys()[-1])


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
			"shelves": [], "desks": [], "ledge": [], "bones": [], "tracks": [], "exit": Vector2.INF,
			"panes": [], "cracked": [], "echo": Vector2.INF, "reflect": Vector2.INF, "waves": [], "eye": [], "spikes": [], "levers": [],
			"wave": String(src.get("wave", ""))}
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
					"g":
						ch["panes"].append(t)
					"P":
						ch["cracked"].append(t)
					"e":
						ch["echo"] = pos
					"R":
						ch["reflect"] = pos
					"W":
						ch["waves"].append(pos)
					"Q":
						ch["eye"].append(t)
					"^":
						ch["spikes"].append(t)
					"l":
						ch["levers"].append(pos)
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
		"glass":
			var panes: Array = []
			for i in chambers.size():
				for t in chambers[i]["cracked"]:
					panes.append({"tile": t, "pos": ORIGIN + (Vector2(t) + Vector2(0.5, 0.5)) * CELL, "chamber": i, "broken": false, "body": null})
			s["panes_live"] = panes
			s["echo"] = null
			s["echo_state"] = "waiting"
			s["echo_t"] = 0.0
			s["reflection"] = null
			s["refl_state"] = "waiting"
			for c in chests:
				if int(c["chamber"]) == chambers.size() - 1:
					c["locked"] = "glass"
		"warden":
			var table := {}
			for id in CONDITIONS:
				if floor_num >= int(CONDITIONS[id]["from"]):
					table[id] = float(CONDITIONS[id]["weight"])
			s["condition"] = _weighted(table)
			s["fail"] = _weighted(WARDEN["fail"])
			s["waves"] = randi_range(int(WARDEN["count"][0]), int(WARDEN["count"][1]))
			s["limit"] = float(CONDITIONS["swift"]["base"]) + float(CONDITIONS["swift"]["per_wave"]) * int(s["waves"])
			s["broken"] = false
			s["w_state"] = "wait"
			s["wave"] = 0
			s["mobs"] = []
			s["clock"] = 0.0
			s["w_t"] = 0.0
			s["hall_t"] = 0.0
			s["hits0"] = 0
			s["champ"] = null
			s["answered"] = ""
			for c in chests:
				if int(c["chamber"]) == chambers.size() - 1:
					c["locked"] = "warded"
		"clockwork":
			var levers: Array = []
			for i in chambers.size():
				for pos in chambers[i]["levers"]:
					levers.append({"pos": pos, "chamber": i, "pulled": false, "body": null, "spin": 0.0})
			s["levers_live"] = levers
			s["spikes_live"] = []
			for c in chests:
				if int(c["chamber"]) == chambers.size() - 1:
					c["locked"] = "geared"


## A key of `table` ({key: weight}) by weight.
static func _weighted(table: Dictionary) -> String:
	var total := 0.0
	for k in table:
		total += maxf(float(table[k]), 0.0)
	var roll := randf() * total
	for k in table:
		roll -= maxf(float(table[k]), 0.0)
		if roll <= 0.0 and float(table[k]) > 0.0:
			return String(k)
	return String(table.keys()[0]) if not table.is_empty() else ""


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
		if String(s.get("via", "")) == "mirror":
			open_pocket(s)  # (a mirror needs no waking: step into it whenever you like)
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
	for v in s.get("valves", []) + s.get("panes_live", []) + s.get("levers_live", []):
		if v.get("body") != null and is_instance_valid(v["body"]):
			v["body"].queue_free()
		v["body"] = null
	if main != null and not s.get("spikes_live", []).is_empty():
		var mine: Array = s["spikes_live"]
		main.traps = main.traps.filter(func(tr): return not tr in mine)
		s["spikes_live"] = []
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
	open_pocket(portal_pocket)


## A pocket portal's or a mirror's pocket opens (its tiles floor, its bodies and lights).
func open_pocket(s: Dictionary) -> void:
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
		for t in ch["shelves"] + ch["desks"] + ch["ledge"] + ch["panes"] + ch["eye"]:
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
	for q in s.get("panes_live", []):
		if not q["broken"]:
			q["body"] = _box(_tile_rect(q["tile"]))
	for lv in s.get("levers_live", []):
		lv["body"] = _round(lv["pos"], float(RULES["lever_r"]))
	if String(s.get("scenario", "")) == "clockwork" and s.get("spikes_live", []).is_empty():
		_lay_spikes(s)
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
		"glass":
			return Color(0.72, 0.84, 1.0)
		"warden":
			return Color(1.0, 0.78, 0.5)
		"clockwork":
			return Color(1.0, 0.9, 0.7)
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
	var second: String = TEXT["locked_line"] if not s["exit_lit"] else TEXT["lit"]
	if String(s["scenario"]) == "warden" and not s["exit_lit"]:
		second = rule_line(s)  # (the warden's question, as told)
	main.banner = {"title": String(sc["name"]).to_upper(), "lines": [sc["goal"], second], "t": 3.6, "inscribed": true}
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
		"warden":
			s["w_state"] = "rule"
			s["w_t"] = 0.0
			main.sfx("on_guard", 0.95, -2.0, 0.0)
			main.tip("pocket_warden_rule")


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
	# The first sight of a tall mirror on the floor: the Entity says where it leads.
	var mp := portal_pocket
	if not mp.is_empty() and String(mp.get("via", "")) == "mirror" and not mp.get("told", false) and main.fog != null and main.fog.sees(mp["portal_out"]):
		mp["told"] = true
		main.tip("mirror_door")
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
		"glass":
			_tick_glass(s, delta)
		"warden":
			_tick_warden(s, delta, p)
		"clockwork":
			_tick_clockwork(s, delta, p)
	if not s["exit_lit"] and float(s["t_in"]) >= float(RULES["failsafe"]):
		light_exit(s, "failsafe")


func _enter_chamber(s: Dictionary, i: int) -> void:
	var ch: Dictionary = s["chambers"][i]
	if i > 0:
		main.fx_text(ch["rect"].get_center() + Vector2(0, -ch["rect"].size.y * 0.35), String(ch["name"]), Color(1.0, 0.89, 0.63))
	if String(s["scenario"]) == "den" and i == s["chambers"].size() - 1 and s["champ_state"] == "waiting":
		_raise_champion(s)
	if String(s["scenario"]) == "glass":
		if i == 1 and s["echo_state"] == "waiting":
			_raise_echo(s)
		elif i == s["chambers"].size() - 1 and s["refl_state"] == "waiting":
			_raise_reflection(s)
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
			if String(c.get("locked", "")) != "dark":
				c.erase("locked")  # (shut for good stays shut: a warden's broken rule)
		main.banner = {"title": TEXT["lit_title"], "lines": [TEXT["lit"]], "t": 3.4}
		main.MakersScript.feed(main, "vault")
		if main.profile != null:
			main.profile.note("pockets")
		if main.get("portals") != null:
			main.portals.wake("pocket")  # (a pocket's task done is a challenge met: the floor's portals wake)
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

## A blow (player.gd): a valve wheel it reaches turns; a cracked pane
## shatters; a lever is pulled.
func strike(from: Vector2, dir: Vector2, reach: float, arc_deg: float) -> void:
	var s := here()
	if s.is_empty():
		return
	for q in s.get("panes_live", []):
		if not q["broken"] and _in_reach(from, dir, q["pos"], reach + float(RULES["pane_r"]), arc_deg):
			shatter(s, q)
	for lv in s.get("levers_live", []):
		if not lv["pulled"] and _in_reach(from, dir, lv["pos"], reach + float(RULES["lever_r"]) + 10.0, arc_deg):
			pull_lever(s, lv)
	if not s.has("valves"):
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


func _in_reach(from: Vector2, dir: Vector2, at: Vector2, reach: float, arc_deg: float) -> bool:
	var to := at - from
	return to.length() <= reach and (to.length() < 26.0 or absf(dir.angle_to(to)) <= deg_to_rad(arc_deg) + 0.3)


## A burst (main.explode): cracked panes within it shatter.
func blast(pos: Vector2, r: float) -> void:
	var s := here()
	if s.is_empty():
		return
	for q in s.get("panes_live", []):
		if not q["broken"] and q["pos"].distance_to(pos) < r + float(RULES["pane_r"]):
			shatter(s, q)


## An arrow (projectile.gd): a wheel it hits turns, a pane shatters, a lever
## is pulled (true: it stops there).
func shot(pos: Vector2) -> bool:
	var s := here()
	if s.is_empty():
		return false
	for q in s.get("panes_live", []):
		if not q["broken"] and pos.distance_to(q["pos"]) < float(RULES["pane_r"]):
			shatter(s, q)
			return true
	for lv in s.get("levers_live", []):
		if not lv["pulled"] and pos.distance_to(lv["pos"]) < float(RULES["lever_r"]) + 6.0:
			pull_lever(s, lv)
			return true
	if not s.has("valves"):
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


# --- the Hall of Glass --------------------------------------------------------------------

## A cracked pane breaks (a blow, a shot, a burst): shards and the sound of
## glass; the last of a chamber's lifts its bars.
func shatter(s: Dictionary, q: Dictionary) -> void:
	if q["broken"]:
		return
	q["broken"] = true
	_unbox(q.get("body"), _tile_rect(q["tile"]))
	q["body"] = null
	var at: Vector2 = q["pos"]
	var Mirror = load("res://scripts/mirror.gd")
	main.fx_burst(at, Vector2.ZERO, Mirror.LOOK["light"], 18, 220.0)
	main.fx_ring(at, Mirror.LOOK["glow"], 36.0, 0.3, 2.5)
	main.fx_text(at + Vector2(0, -36), TEXT["pane_breaks"], Mirror.LOOK["light"])
	main.sfx_at(at, "glass_break", 1.0, -2.0)
	main.shake(2.0)
	var i: int = q["chamber"]
	if s["panes_live"].all(func(o): return int(o["chamber"]) != i or o["broken"]):
		_gate_open(s, i)


func panes_left(s: Dictionary) -> int:
	return s.get("panes_live", []).filter(func(q): return not q["broken"]).size()


## An echo of the climber (a lesser mirror image: mirror.gd, a share of its
## health, no spells, no prize) steps out in the second hall.
func _raise_echo(s: Dictionary) -> void:
	var at: Vector2 = s["chambers"][1]["echo"]
	if at == Vector2.INF:
		at = s["chambers"][1]["rect"].get_center()
	var e = _mirror_at(at)
	if e == null:
		s["echo_state"] = "done"
		_gate_open(s, 1)
		return
	e.echo = true
	e.max_hp *= float(RULES["echo_hp"])
	e.hp = e.max_hp
	e.spells.clear()
	s["echo"] = e
	s["echo_state"] = "fighting"
	main.fx_text(at + Vector2(0, -64), TEXT["echo_rises"], Color(0.85, 0.92, 1.0))
	main.tip("pocket_glass_echo")


## Your reflection (the full mirror image: mirror.gd) steps out of the great
## mirror as you step into the last hall.
func _raise_reflection(s: Dictionary) -> void:
	var at: Vector2 = s["chambers"][-1]["reflect"]
	if at == Vector2.INF:
		at = s["chambers"][-1]["rect"].get_center()
	var e = _mirror_at(at + Vector2(0, 30))
	if e == null:
		s["refl_state"] = "done"
		light_exit(s, "reflection")
		return
	s["reflection"] = e
	s["refl_state"] = "fighting"
	main.banner = {"title": String(TEXT["reflection"]).to_upper(), "lines": [TEXT["reflection_rises"]], "t": 3.0}
	main.tip("mirror")


## A mirror image of the climber at `at`, counted on the floor; its prize is
## the pocket's hoard (no crystal of its own: the hoard's rules).
func _mirror_at(at: Vector2):
	if main.player == null:
		return null
	var e = load("res://scripts/mirror.gd").spawn(main, at)
	if e == null:
		return null
	e.prize = false
	main.floor_total += 1
	main.foes_changed()
	return e


func _tick_glass(s: Dictionary, delta: float) -> void:
	if s["echo_state"] == "fighting":
		s["echo_t"] = float(s["echo_t"]) + delta
		var e = s.get("echo")
		if e == null or not is_instance_valid(e) or e.dead or float(s["echo_t"]) >= float(RULES["brood_failsafe"]):
			if e != null and is_instance_valid(e) and not e.dead:
				main.fx_text(main.player.global_position + Vector2(0, -50), TEXT["brood_wait"], GOLD)
			s["echo_state"] = "done"
			_gate_open(s, 1)
	if s["refl_state"] == "fighting":
		var k = s.get("reflection")
		if k == null or not is_instance_valid(k) or k.dead:
			s["refl_state"] = "done"
			s["reflection"] = null
			light_exit(s, "reflection")


# --- the Warden's Hall ----------------------------------------------------------------------

## The warden's question as told: its rule (a swift one with its seconds) and the waves.
func rule_line(s: Dictionary) -> String:
	var c: Dictionary = CONDITIONS.get(String(s.get("condition", "")), {})
	if c.is_empty():
		return ""
	var rule: String = String(c["rule"]) % int(s["limit"]) if String(s["condition"]) == "swift" else String(c["rule"])
	return "%s  %s" % [TEXT["waves"] % int(s["waves"]), rule]


## Which hall the waves are in (0 the first, 1 the second), and how many
## waves each holds: one in the first, the rest in the second.
func _hall_waves(s: Dictionary, hall: int) -> int:
	return 1 if hall == 0 else maxi(int(s["waves"]) - 1, 1)


func _alive(list_in: Array) -> Array:
	return list_in.filter(func(e): return e != null and is_instance_valid(e) and not e.dead)


func _tick_warden(s: Dictionary, delta: float, p) -> void:
	s["w_t"] = float(s["w_t"]) + delta
	match String(s["w_state"]):
		"rule":
			if float(s["w_t"]) >= float(WARDEN["rule_time"]):
				s["hits0"] = p.hits_taken
				s["hall"] = 0
				s["hall_wave"] = 0
				s["hall_t"] = 0.0
				s["w_state"] = "fight"
				_spawn_wave(s)
		"fight", "champion":
			s["hall_t"] = float(s["hall_t"]) + delta
			var alive := _alive(s["mobs"])
			if not alive.is_empty() and String(s["w_state"]) == "fight":
				s["clock"] = float(s["clock"]) + delta  # (a swift rule counts only while a wave stands)
			_check_rule(s, p)
			if String(s["w_state"]) == "champion":
				var k = s.get("champ")
				if (k == null or not is_instance_valid(k) or k.dead) and _alive(s["mobs"]).is_empty():
					s["champ"] = null
					_warden_end(s, "dark")
				return
			var hall: int = int(s["hall"])
			if float(s["hall_t"]) >= float(RULES["brood_failsafe"]) and not alive.is_empty():
				# A wave that won't come to you: the bars give way (never stranded),
				# and the question counts as half answered.
				main.fx_text(p.global_position + Vector2(0, -50), TEXT["brood_wait"], GOLD)
				if hall == 0:
					_gate_open(s, 0)
					s["w_state"] = "between"
				else:
					_warden_end(s, "lesser")
				return
			if not alive.is_empty():
				return
			if s.has("gap_t"):
				s["gap_t"] = float(s["gap_t"]) - delta
				if float(s["gap_t"]) <= 0.0:
					s.erase("gap_t")
					_spawn_wave(s)
			elif int(s["hall_wave"]) < _hall_waves(s, hall):
				s["gap_t"] = float(WARDEN["gap"])
			elif hall == 0:
				_gate_open(s, 0)
				s["w_state"] = "between"
			else:
				_warden_end(s, "lesser" if s["broken"] else "answered")
		"between":
			if chamber_of(s, p.global_position) >= 1:
				s["hall"] = 1
				s["hall_wave"] = 0
				s["hall_t"] = 0.0
				s["gap_t"] = float(WARDEN["gap"])
				s["w_state"] = "fight"


## A wave of the tower's own in the hall the climber is in, at its spots
## farthest from them.
func _spawn_wave(s: Dictionary) -> void:
	s["wave"] = int(s["wave"]) + 1
	s["hall_wave"] = int(s["hall_wave"]) + 1
	var budget: float = float(WARDEN["budget"]) + float(WARDEN["per_floor"]) * main.floor_num
	var kinds: Array = []
	var weights: Dictionary = main.tower_data().get("weights", {})
	while budget >= 0.8 and kinds.size() < int(WARDEN["most"]):
		var k: String = main.Floors._pick(main.floor_num, budget, 99, weights)
		if k == "":
			break
		kinds.append(k)
		budget -= float(main.Floors.MONSTERS[k]["cost"])
	if kinds.is_empty():
		kinds = ["slime"]
	var ch: Dictionary = s["chambers"][int(s["hall"])]
	var spots: Array = ch["waves"].duplicate()
	if spots.is_empty():
		spots = [ch["rect"].get_center()]
	var pp: Vector2 = main.player.global_position
	spots.shuffle()
	spots.sort_custom(func(a, b): return a.distance_to(pp) > b.distance_to(pp))
	var mobs: Array = []
	var placed: Array = []
	for k in kinds:
		var at: Vector2 = spots[0]
		for q in spots:
			if placed.all(func(o): return o.distance_to(q) > 60.0) and q.distance_to(pp) > 110.0:
				at = q
				break
		placed.append(at)
		var e = _spawn(k, at, true)
		if e == null:
			continue
		e.wake()
		mobs.append(e)
		main.fx_burst(at, Vector2.UP, GOLD, 12, 140.0)
		main.fx_ring(at, GOLD, 44.0, 0.4, 3.0)
	s["mobs"] = mobs
	main.sfx("stone_thud", 1.0, -6.0, 0.0)
	main.fx_text(ch["rect"].get_center() + Vector2(0, -60), TEXT["wave"] % [int(s["wave"]), int(s["waves"])], GOLD)


func _check_rule(s: Dictionary, p) -> void:
	if s["broken"]:
		return
	match String(s["condition"]):
		"untouched":
			if p.hits_taken > int(s["hits0"]):
				_break_rule(s)
		"swift":
			if float(s["clock"]) > float(s["limit"]):
				_break_rule(s)


## The rule is broken: a lesser prize waits, or the champion comes.
func _break_rule(s: Dictionary) -> void:
	s["broken"] = true
	var c: Dictionary = CONDITIONS.get(String(s["condition"]), {})
	var lines: Array = [String(c.get("broken", ""))]
	main.sfx("on_guard", 0.8, 0.0, 0.0)
	if String(s["fail"]) == "champion":
		lines.append(TEXT["broken_champion"])
		var ch: Dictionary = s["chambers"][int(s.get("hall", 0))]
		var spots: Array = ch["waves"].duplicate()
		var pp: Vector2 = main.player.global_position
		spots.sort_custom(func(a, b): return a.distance_to(pp) > b.distance_to(pp))
		var at: Vector2 = spots[0] if not spots.is_empty() else ch["rect"].get_center()
		s["champ"] = main.vaults.raise_champion(at) if main.get("vaults") != null else null
		s["w_state"] = "champion"
	else:
		lines.append(TEXT["broken_lesser"])
	main.banner = {"title": TEXT["broken_title"], "lines": lines, "t": 3.0}


## A monster fell (main.gd on_enemy_killed): a "staggered" rule checks it.
func on_enemy_killed(e) -> void:
	var s := here()
	if s.is_empty() or String(s.get("scenario", "")) != "warden" or s["broken"] or String(s.get("condition", "")) != "staggered":
		return
	if String(s["w_state"]) == "fight" and e in s["mobs"] and e.stun <= 0.0:
		_break_rule(s)


## The question ends: "answered" (the rule kept: the hoard opens, and a
## Maker may grant a mark), "lesser" (broken: the hoard's gear stays shut for
## good) or "dark" (the champion fell: the last hall's chests stay shut).
func _warden_end(s: Dictionary, how: String) -> void:
	s["w_state"] = "done"
	s["answered"] = how
	for g in s["gates_live"]:
		_gate_open(s, int(g["after"]), true)
	var last: int = s["chambers"].size() - 1
	for c in s["chests"]:
		if int(c["chamber"]) != last:
			continue
		if how == "dark" or (how == "lesser" and String(c["kind"]) == "gear"):
			c["locked"] = "dark"
	light_exit(s, how)
	var title: String = TEXT["answered_title"]
	var line: String = TEXT["lit"]
	if how == "lesser":
		title = TEXT["lesser_title"]
		line = TEXT["lesser"]
	elif how == "dark":
		title = TEXT["dark_title"]
		line = TEXT["dark"]
	main.banner = {"title": title, "lines": [line], "t": 3.4}
	# Its rule kept on an early floor, with a part full: a Maker may grant
	# the mark (main.gd try_earned_mark, essence_flow.gd EARNED).
	if how == "answered" and main.has_method("try_earned_mark"):
		main.try_earned_mark(s)


## True while the warden's question is being asked (the HUD shows its rule).
func challenge_live() -> bool:
	var s := here()
	return not s.is_empty() and String(s.get("scenario", "")) == "warden" and String(s.get("w_state", "")) in ["rule", "fight", "between", "champion"]


## {title, line, ok, champ} for the HUD, or {} when no question is asked.
func status() -> Dictionary:
	if not challenge_live():
		return {}
	var s := here()
	var champ = s.get("champ")
	if champ != null and (not is_instance_valid(champ) or champ.dead):
		champ = null
	var c: Dictionary = CONDITIONS[s["condition"]]
	var line: String = TEXT["wave"] % [maxi(int(s.get("wave", 0)), 1), int(s["waves"])]
	if String(s["condition"]) == "swift":
		line += "  ·  %ds" % maxi(0, int(ceil(float(s["limit"]) - float(s["clock"]))))
	return {"title": String(c["name"]).to_upper(), "line": line, "ok": not s["broken"], "champ": champ}


# --- the Clockwork Gallery ------------------------------------------------------------------

## Each hall's spikes: traps.gd's own spike plates on the beat, a wave
## rolling across the band (its chamber's "wave"), quicker higher up.
func _lay_spikes(s: Dictionary) -> void:
	var Traps = load("res://scripts/traps.gd")
	var f: int = main.floor_num
	var pace: float = Traps.pace(f)
	var cycle := float(RULES["spike_cycle"]) * pace
	var step := float(RULES["spike_step"]) * pace
	var fire: float = float(RULES["spike_fire"]) + float(RULES["spike_fire_more"]) * Traps.difficulty(f)
	for i in s["chambers"].size():
		var ch: Dictionary = s["chambers"][i]
		if ch["spikes"].is_empty():
			continue
		var at: Vector2i = ch["at"]
		var lo := 999
		var hi := -999
		for t in ch["spikes"]:
			var k0: int = t.y - at.y if String(ch["wave"]) == "rows" else t.x - at.x
			lo = mini(lo, k0)
			hi = maxi(hi, k0)
		for t in ch["spikes"]:
			var k: int
			match String(ch["wave"]):
				"rows":
					k = t.y - at.y - lo
				"cols_back":
					k = hi - (t.x - at.x)
				_:
					k = t.x - at.x - lo
			var tr: Dictionary = Traps.make(Traps.centre(t), "spikes", false, f)
			Traps._beat(tr, cycle, float(RULES["spike_warn"]), fire, k * step)
			tr["pocket"] = String(s["id"])
			tr["chamber"] = i
			main.traps.append(tr)
			s["spikes_live"].append(tr)


## A lever pulled: its hall's spikes still, the bars beyond lift; the last
## one lights the way back and frees the hoard.
func pull_lever(s: Dictionary, lv: Dictionary) -> void:
	if lv["pulled"]:
		return
	lv["pulled"] = true
	lv["spin"] = float(RULES["spin"])
	var i: int = lv["chamber"]
	for tr in s.get("spikes_live", []):
		if int(tr["chamber"]) == i:
			tr["off"] = true
			tr["state"] = "idle"
			tr["timer"] = 0.0
	var at: Vector2 = lv["pos"]
	main.fx_text(at + Vector2(0, -40), TEXT["lever"], GOLD)
	main.fx_ring(at, GOLD, 40.0, 0.35, 3.0)
	main.sfx_at(at, "lever", 0.9, -2.0)
	main.sfx("stone_thud", 0.8, -6.0, 0.0)
	main.shake(3.0)
	if s["levers_live"].all(func(o): return int(o["chamber"]) != i or o["pulled"]):
		if i >= s["chambers"].size() - 1:
			light_exit(s, "stilled")
		else:
			_gate_open(s, i)


func levers_pulled(s: Dictionary) -> int:
	return s.get("levers_live", []).filter(func(o): return o["pulled"]).size()


func _tick_clockwork(s: Dictionary, delta: float, p) -> void:
	var near: float = float(RULES["lever_r"]) + p.radius + 12.0
	for lv in s["levers_live"]:
		lv["spin"] = maxf(0.0, float(lv["spin"]) - delta)
		if not lv["pulled"] and p.global_position.distance_to(lv["pos"]) < near:
			pull_lever(s, lv)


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
		"glass":
			if panes_left(s) > 0:
				line = TEXT["panes"] % panes_left(s)
			for key in [["echo", "echo"], ["reflection", "reflection"]]:
				var m = s.get(key[0])
				if m != null and is_instance_valid(m) and not m.dead:
					out.append({"id": "pocket_champ", "text": String(TEXT[key[1]]), "gauge": clampf(m.hp / m.max_hp, 0.0, 1.0),
						"gauge_color": Color(0.75, 0.86, 1.0), "color": Color(0.85, 0.92, 1.0), "edge": Color(0.6, 0.72, 0.9)})
		"warden":
			pass  # (its rule, wave and clock: the HUD's warden chip, status())
		"clockwork":
			line = TEXT["bands"] % [levers_pulled(s), s["levers_live"].size()]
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
		for t in ch["shelves"] + ch["desks"] + ch["ledge"] + ch["panes"] + ch["eye"] + ch["cracked"]:
			blocked[t] = true
		for pos in ch["levers"]:
			blocked[_tile_of(pos)] = true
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
				# Cracked panes and levers must be beside a tile reached; the
				# rest (a riddle, a brood, an echo, waves) once you're in.
				var can := true
				var near: Array = ch["levers"].map(func(q): return _tile_of(q)) + ch["cracked"]
				for nt in near:
					can = can and [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d): return seen.has(nt + d))
				if can:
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
		for q in ch["levers"]:  # (the last hall's lever too: it lights the way back)
			var lt := _tile_of(q)
			every = every and [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d): return last.has(lt + d))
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
		# A mirror doorway stands in its room, open or not (the floor's side).
		if String(s.get("via", "")) == "mirror" and view.has_point(s["portal_out"]):
			var mb := Draw.Batch.new()
			draw_mirror_door(mb, s["portal_out"], t, not portals_held(s))
			mb.flush(self)
		if not s["open"] or not view.intersects(s["rect"]):
			continue
		var b := Draw.Batch.new()
		var glass: bool = String(s.get("scenario", "")) == "glass"
		for i in s["chambers"].size():
			var ch: Dictionary = s["chambers"][i]
			if not view.intersects(ch["rect"]):
				continue
			_draw_cold(b, ch["rect"])
			if glass:
				_draw_glass_floor(b, ch)
			if ch["reflect"] != Vector2.INF:
				_draw_great_mirror(b, ch["reflect"], s.get("refl_state", "") != "waiting", s.get("refl_state", "") == "done", t)
			for tt in ch["panes"]:
				_draw_pane(b, _tile_rect(tt), tt, false)
			for tt in ch["eye"]:
				_draw_eye_stone(b, _tile_rect(tt), String(s.get("condition", "")), t, bool(s.get("broken", false)))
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
		for q in s.get("panes_live", []):
			if q["broken"]:
				_draw_shards(b, q["pos"], q["tile"])
			else:
				_draw_pane(b, _tile_rect(q["tile"]), q["tile"], true)
		for lv in s.get("levers_live", []):
			_draw_lever(b, lv)
		for g in s.get("gates_live", []):
			_draw_gate(b, g, t, String(s.get("condition", "")))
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


func _draw_gate(b, g: Dictionary, t: float, condition := "") -> void:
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
	match String(g["why"]):
		"puzzle":  # (a book)
			b.rect(Rect2(c + Vector2(-5, -3.5), Vector2(4.5, 7)), col)
			b.rect(Rect2(c + Vector2(0.5, -3.5), Vector2(4.5, 7)), col)
		"panes":  # (a cracked pane)
			b.rect(Rect2(c + Vector2(-3.5, -5), Vector2(7, 10)), col)
			b.line(c + Vector2(-2, -4), c + Vector2(1, 0), Color(0.1, 0.08, 0.1), 1.2)
			b.line(c + Vector2(1, 0), c + Vector2(-1, 4), Color(0.1, 0.08, 0.1), 1.2)
		"echo":  # (a hooded figure)
			b.dot(c + Vector2(0, -2.5), 2.6, col)
			b.polygon(PackedVector2Array([c + Vector2(-4.5, 5), c + Vector2(4.5, 5), c + Vector2(2.5, 0), c + Vector2(-2.5, 0)]), col)
		"waves":  # (the warden's rule's emblem)
			emblem(b, c, 4.2, String(CONDITIONS.get(condition, {}).get("emblem", "eye")), col)
		"lever":  # (a lever in its slot)
			b.rect(Rect2(c + Vector2(-4.5, 2.5), Vector2(9, 2.5)), col)
			b.line(c + Vector2(0, 3), c + Vector2(3.5, -4.5), col, 1.8)
			b.dot(c + Vector2(3.5, -4.5), 1.8, col)
		_:  # (a paw: the brood)
			b.dot(c + Vector2(0, 2), 3.0, col)
			for k in 3:
				b.dot(c + Vector2(-3.5 + k * 3.5, -3.0 + absf(k - 1) * 1.5), 1.6, col)


## Whether the climber is inside a mirror doorway's pocket (its glass dims).
func portals_held(s: Dictionary) -> bool:
	return main != null and main.get("portals") != null and is_same(main.portals.pocket, s)


## THE MIRROR DOORWAY: a tall silvered mirror standing in a room, its foot
## at `at` (step into it: the Hall of Glass). An arched frame of dark wood
## on a stone foot, the glass catching the light from the top left, a
## hooded figure faint in it, a slow shimmer sweeping across.
static func draw_mirror_door(b, at: Vector2, t: float, live := true) -> void:
	var h := 66.0
	var w := 30.0
	var base := at + Vector2(0, 8)
	b.contact(base + Vector2(0, 2), 22.0)
	b.box(Rect2(base + Vector2(-17, -6), Vector2(34, 9)), Color(0.36, 0.34, 0.38))  # (its stone foot)
	var top := base + Vector2(0, -h)
	var frame := PackedVector2Array()
	var glass := PackedVector2Array()
	for i in 13:  # (an arch over two straight sides)
		var a := PI + PI * float(i) / 12.0
		frame.append(top + Vector2(0, w * 0.5) + Vector2(cos(a), sin(a)) * (w * 0.5 + 4.0))
		glass.append(top + Vector2(0, w * 0.5) + Vector2(cos(a), sin(a)) * (w * 0.5 - 1.0))
	frame.append(base + Vector2(w * 0.5 + 4.0, -6))
	frame.append(base + Vector2(-w * 0.5 - 4.0, -6))
	glass.append(base + Vector2(w * 0.5 - 1.0, -9))
	glass.append(base + Vector2(-w * 0.5 + 1.0, -9))
	b.poly(frame, Color(0.3, 0.22, 0.2))
	var silver := Color(0.6, 0.68, 0.82) if live else Color(0.42, 0.46, 0.55)
	b.polygon(glass, silver)
	# The light: brighter toward the top left.
	var gl := PackedVector2Array()
	for p in glass:
		gl.append(p.lerp(top + Vector2(-w * 0.2, w * 0.3), 0.45))
	b.polygon(gl, Color(0.86, 0.92, 1.0, 0.35))
	# The figure in it: a hooded head and shoulders, faint.
	var fc := top + Vector2(0, h * 0.55)
	b.dot(fc + Vector2(0, -10), 5.5, Color(0.28, 0.32, 0.44, 0.7))
	b.polygon(PackedVector2Array([fc + Vector2(-9, 10), fc + Vector2(9, 10), fc + Vector2(5, -4), fc + Vector2(-5, -4)]), Color(0.28, 0.32, 0.44, 0.7))
	# A shimmer sweeping across, now and then.
	var sw := fposmod(t * 0.35, 1.6)
	if live and sw < 1.0:
		var x := lerpf(-w * 0.45, w * 0.45, sw)
		b.line(top + Vector2(x - 4, h * 0.85), top + Vector2(x + 6, w * 0.1), Color(1, 1, 1, 0.45 * sin(sw * PI)), 2.0)
	b.line(top + Vector2(-w * 0.3, w * 0.4), top + Vector2(-w * 0.1, w * 0.1), Color(1, 1, 1, 0.7), 1.4)
	# Silver studs on the frame.
	for k in [0.25, 0.6]:
		b.dot(base + Vector2(-w * 0.5 - 2, -h * k), 1.6, Color(0.85, 0.88, 0.95))
		b.dot(base + Vector2(w * 0.5 + 2, -h * k), 1.6, Color(0.85, 0.88, 0.95))


## The Hall of Glass's floor: polished panes every other tile, a reflection
## across now and then (mirror.gd LOOK).
func _draw_glass_floor(b, ch: Dictionary) -> void:
	var Mirror = load("res://scripts/mirror.gd")
	var light: Color = Mirror.LOOK["light"]
	var mid: Color = Mirror.LOOK["mid"]
	var at: Vector2i = ch["at"]
	var rows: Array = ch["rows"]
	for y in rows.size():
		var row := String(rows[y])
		for x in row.length():
			if row[x] == "#" or (x + y) % 2 == 1:
				continue
			var tl := ORIGIN + Vector2(at.x + x, at.y + y) * CELL
			b.rect(Rect2(tl + Vector2(3, 3), Vector2(CELL - 6, CELL - 6)), Color(mid, 0.09))
			if (x * 7 + y * 3) % 5 == 0:
				b.line(tl + Vector2(8, CELL - 10), tl + Vector2(CELL - 12, 6), Color(light, 0.14), 2.0)


## A standing pane of silvered glass on a tile; `cracked` with a crack
## across it (a blow breaks it).
func _draw_pane(b, r: Rect2, tt: Vector2i, cracked: bool) -> void:
	var c := r.get_center()
	var pane := Rect2(c + Vector2(-12, -18), Vector2(24, 30))
	b.contact(c + Vector2(0, 13), 15.0)
	b.box(Rect2(c + Vector2(-14, 10), Vector2(28, 5)), Color(0.36, 0.34, 0.4))  # (its foot)
	b.box(pane.grow(2.0), Color(0.3, 0.33, 0.42))  # (the frame)
	b.rect(pane, Color(0.34, 0.41, 0.54))  # (kept well below white: the hall's light would blow it out)
	b.grad_rect(pane, Color(0.7, 0.8, 0.95, 0.28), Color(0.22, 0.27, 0.38, 0.2))
	var k := float(posmod(tt.x * 5 + tt.y * 3, 4))
	b.line(pane.position + Vector2(4 + k, 26), pane.position + Vector2(12 + k, 3), Color(1, 1, 1, 0.6), 1.4)
	if cracked:
		var dk := Color(0.12, 0.12, 0.18, 0.9)
		var m := c + Vector2(2, -4)
		b.line(m, m + Vector2(-9, -9), dk, 1.4)
		b.line(m, m + Vector2(8, -11), dk, 1.4)
		b.line(m, m + Vector2(-7, 12), dk, 1.4)
		b.line(m, m + Vector2(9, 8), dk, 1.4)
		b.line(m + Vector2(-5, -5), m + Vector2(-9, 1), dk, 1.0)
		b.arc(m, 3.0, 0.0, TAU, 8, dk, 1.0)


## A shattered pane: its foot and glass splinters on the floor.
func _draw_shards(b, c: Vector2, tt: Vector2i) -> void:
	b.box(Rect2(c + Vector2(-14, 10), Vector2(28, 5)), Color(0.36, 0.34, 0.4))
	for k in 6:
		var a := float(posmod(tt.x * 13 + tt.y * 7 + k * 5, 17)) / 17.0 * TAU
		var p := c + Vector2(cos(a), sin(a) * 0.5) * (6.0 + float(k % 3) * 5.0) + Vector2(0, 4)
		b.polygon(PackedVector2Array([p, p + Vector2(4, -1).rotated(a), p + Vector2(1, 3).rotated(a)]), Color(0.78, 0.86, 1.0, 0.85))


## The great mirror in the last hall: an arched frame with a figure in it;
## empty once your reflection has stepped out, cracked once it falls.
func _draw_great_mirror(b, at: Vector2, out: bool, fallen: bool, t: float) -> void:
	var base := at + Vector2(0, -22)
	var h := 64.0
	var w := 48.0
	var top := base + Vector2(0, -h)
	var frame := PackedVector2Array()
	var glass := PackedVector2Array()
	for i in 15:
		var a := PI + PI * float(i) / 14.0
		frame.append(top + Vector2(0, w * 0.5) + Vector2(cos(a), sin(a)) * (w * 0.5 + 5.0))
		glass.append(top + Vector2(0, w * 0.5) + Vector2(cos(a), sin(a)) * (w * 0.5 - 1.0))
	frame.append(base + Vector2(w * 0.5 + 5.0, 4))
	frame.append(base + Vector2(-w * 0.5 - 5.0, 4))
	glass.append(base + Vector2(w * 0.5 - 1.0, 0))
	glass.append(base + Vector2(-w * 0.5 + 1.0, 0))
	b.contact(base + Vector2(0, 6), 30.0)
	b.poly(frame, Color(0.32, 0.3, 0.38))
	b.polygon(glass, Color(0.5, 0.58, 0.74) if not fallen else Color(0.36, 0.4, 0.5))
	var gl := PackedVector2Array()
	for p in glass:
		gl.append(p.lerp(top + Vector2(-w * 0.2, w * 0.3), 0.5))
	b.polygon(gl, Color(0.88, 0.94, 1.0, 0.3))
	if not out:
		var fc := top + Vector2(0, h * 0.6)
		b.dot(fc + Vector2(0, -12), 7.0, Color(0.26, 0.3, 0.42, 0.75))
		b.polygon(PackedVector2Array([fc + Vector2(-12, 14), fc + Vector2(12, 14), fc + Vector2(7, -5), fc + Vector2(-7, -5)]), Color(0.26, 0.3, 0.42, 0.75))
		b.soft(fc, Vector2(30, 30), Color(0.62, 0.78, 1.0, 0.12 + 0.06 * sin(t * 2.0)))
	if fallen:
		var dk := Color(0.1, 0.1, 0.16, 0.9)
		var m := top + Vector2(4, h * 0.45)
		b.line(m, m + Vector2(-14, -16), dk, 1.6)
		b.line(m, m + Vector2(16, -10), dk, 1.6)
		b.line(m, m + Vector2(-10, 22), dk, 1.6)
		b.line(m, m + Vector2(14, 18), dk, 1.6)
	b.line(top + Vector2(-w * 0.32, w * 0.42), top + Vector2(-w * 0.1, w * 0.08), Color(1, 1, 1, 0.65), 1.6)


## The warden's eye stone: a block of the sealed door's dark stone with its
## watching eye, and the rule's emblem in gold over it.
func _draw_eye_stone(b, r: Rect2, condition: String, t: float, broken: bool) -> void:
	var c := r.get_center()
	b.contact(c + Vector2(0, 14), 17.0)
	b.box(Rect2(c + Vector2(-15, -14), Vector2(30, 28)), Palette.DOOR_STONE.darkened(0.15))
	b.box(Rect2(c + Vector2(-12, -11), Vector2(24, 22)), Palette.DOOR_STONE.darkened(0.05))
	var pulse := 0.5 + 0.5 * sin(t * 2.4)
	b.circle(c + Vector2(0, 4), 5.5, Color(0.9, 0.22, 0.15, 0.6 + 0.3 * pulse))
	b.circle(c + Vector2(0, 4), 2.4, Color(1.0, 0.85, 0.6))
	var col := Color(0.6, 0.57, 0.62, 0.8) if broken else Color(GOLD, 0.7 + 0.3 * pulse)
	emblem(b, c + Vector2(0, -6), 4.2, String(CONDITIONS.get(condition, {}).get("emblem", "eye")), col)


## The emblem of a warden's rule (never of the reward): a shield (take no
## hit), an hourglass (be quick), crossed blades (staggered kills), an eye.
static func emblem(b, c: Vector2, s: float, which: String, col: Color) -> void:
	match which:
		"shield":
			b.polygon(PackedVector2Array([c + Vector2(-s, -s * 0.8), c + Vector2(s, -s * 0.8), c + Vector2(s * 0.85, s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.85, s * 0.2)]), col)
			b.line(c + Vector2(0, -s * 0.6), c + Vector2(0, s * 0.7), Palette.DOOR_STONE, 1.2)
		"hourglass":
			b.polygon(PackedVector2Array([c + Vector2(-s, -s), c + Vector2(s, -s), c + Vector2(0, 0)]), col)
			b.polygon(PackedVector2Array([c + Vector2(-s, s), c + Vector2(s, s), c + Vector2(0, 0)]), col)
			b.rect(Rect2(c + Vector2(-s, -s - 1.2), Vector2(s * 2.0, 1.2)), col)
			b.rect(Rect2(c + Vector2(-s, s), Vector2(s * 2.0, 1.2)), col)
		"blades":
			b.line(c + Vector2(-s, -s), c + Vector2(s, s), col, 1.8)
			b.line(c + Vector2(s, -s), c + Vector2(-s, s), col, 1.8)
			b.line(c + Vector2(-s * 0.9, s * 0.3), c + Vector2(-s * 0.3, s * 0.9), col, 1.6)
			b.line(c + Vector2(s * 0.9, s * 0.3), c + Vector2(s * 0.3, s * 0.9), col, 1.6)
		"eye":
			var pts := PackedVector2Array()
			var low := PackedVector2Array()
			for i in 13:
				var a := PI * float(i) / 12.0
				pts.append(c + Vector2(cos(a) * s * 1.3, -sin(a) * s * 0.7))
				low.append(c + Vector2(cos(a) * s * 1.3, sin(a) * s * 0.7))
			b.polyline(pts, col, 1.4)
			b.polyline(low, col, 1.4)
			b.circle(c, s * 0.38, col)
		_:
			b.arc(c, s * 0.8, 0.0, TAU, 14, col, 1.6)


## A clockwork lever on its iron post: up and ready, or thrown down (pulled).
func _draw_lever(b, lv: Dictionary) -> void:
	var c: Vector2 = lv["pos"]
	b.contact(c + Vector2(0, 11), 13.0)
	b.box(Rect2(c + Vector2(-10, 2), Vector2(20, 10)), IRON.darkened(0.15))
	var spin: float = float(lv.get("spin", 0.0)) / maxf(float(RULES["spin"]), 0.01)
	var down: float = 1.0 - spin if lv["pulled"] else 0.0
	var ang := lerpf(-PI * 0.32, PI * 0.32, down) - PI * 0.5
	var tip := c + Vector2(0, 2) + Vector2.from_angle(ang) * 20.0
	b.stroke(c + Vector2(0, 2), tip, Color(0.5, 0.36, 0.22), 3.2)
	b.ball(tip, 4.5, Color(0.85, 0.3, 0.22) if not lv["pulled"] else Color(0.55, 0.52, 0.5))
	# A cog beside it, turning while the machine runs.
	var t := Time.get_ticks_msec() * 0.001
	var cog := c + Vector2(12, -2)
	var turn := 0.0 if lv["pulled"] else t * 1.6
	for k in 6:
		var d := Vector2.from_angle(turn + k * TAU / 6.0)
		b.stroke(cog + d * 2.0, cog + d * 7.0, IRON.lightened(0.1), 2.6)
	b.ball(cog, 3.6, IRON.lightened(0.2))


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
