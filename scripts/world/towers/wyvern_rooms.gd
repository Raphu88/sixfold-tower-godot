extends RefCounted
## THE WYVERN'S ROOMS: every room of the Wyvern's floors is one of these,
## hand-built (scripts/world/tower_rooms.gd places them: the floor's layout stays
## random, each room is chosen for its job). The forge: anvils and benches,
## machine columns, furnaces whose bellows breathe heat with water barrels
## beside them, and MOLTEN METAL (l) in channels, pools and gutters that
## never cut anything off: chain bridges cross it, or the floor goes round.
## 42 rooms, by job (slot):
##   start 3    the Forge Gate, the Loading Bay, the Cold Hearth
##   stair 3    the Anvil Stair (a furnace breathing beside it), the Channel
##              Stair (a chain bridge over the metal), the Crank Stair (a
##              raised bridge straight to it, or the long way round)
##   den 3      the Slag Pit (round a pool of metal), the Golem Foundry
##              (forge golems on their stands), the Stokehold (two furnaces)
##   ambush 3   the Casting Floor, the Scrapyard, the Quench Hall (they rise
##              from the moulds, out of the scrap, out of the troughs)
##   archers 3  the Far Gantry (bows across a channel, a bridge and a way
##              round), the Machine Hall (a furnace among the columns), the
##              Rail Yard (ore carts for cover)
##   post 3     the Smelter's Cage (its strongbox behind bars), the Ingot
##              Store (its strongbox on an island in the metal: strike the
##              crank to lower the bridge), the Tool Store
##   trap 3     the Furnace Hall (fire jets), the Rivet Gallery (darts), the
##              Hot Plates (spikes): traps.gd lays each one's "set"
##   chasm 6    the metal room the tower always has: the Great Channel (two
##              bridges, one in a furnace's breath), the Crank Crossing, the
##              Foundry Pour, the Slag Runs, the Ingot Beds, the Gutter Hall
##   calm 6     the Cooling Cistern (spring), a Fallen Climber's Camp, the
##              Anvil Shrine (rest), the Ingot Hoard (cache), and the rooms a
##              trader and another climber wait in (a Trader's Bench, the
##              Cooling Room): no creature, no furnace, no metal
##   hall 3     open halls for scenarios (Hold the Forge), a mirror and the
##              task's hall
##   puzzle 6   two Eye galleries, two plate floors, and two hall shells for
##              the puzzles that lay themselves out (one round, one square:
##              the ice's)
## (world/towers/wyvern_floor.gd turns the marks into metal, bridges, cranks,
## furnaces, barrels and props, and forge golems on their stands.)
##
## THE MAPS (tower_rooms.gd has the shared legend: . X # o M h R and the
## puzzle tiles). The Wyvern's own (LEGEND):
##   l  molten metal (nobody crosses it: reach.gd sees it as rock)
##   b  a chain bridge laid over the metal (walk it)
##   k  a bridge hauled up over the metal (from floor RULES "crank_from":
##      strike its crank to lower it; below that floor it's laid)
##   c  the crank that lowers the room's raised bridge (walked over)
##   F  a furnace (solid): its bellows breathe heat (wyvern_floor.gd HEAT)
##   u  a water barrel (solid): strike it to quench the heat round it
##   f  a cold furnace (solid, no heat)
##   a  an anvil   i  a machine column   S  a slag heap   t  an ore cart
##   p  a crucible on its stand                           (all solid)
##   n  a workbench   q  a quench trough   g  a smelter's cage's bars
##                                               (low walls)
##   y  a monster's spot on a golem's stand, where a forge golem waits
##      (from the floor golems come up on)
##   s  slag   d  a casting mould   r  rails   j  hanging chains
##   e  scorch marks                               (all walked over)
## A stretch of metal holds either chain bridges or one raised bridge, never
## both (its crank lowers it: tests/parts/wyvern_rooms.gd).
## Every word is here (and in the Data editor): rename freely.

const LEGEND := {
	"l": ["w", "molten"], "b": ["w", "bridge"], "k": ["w", "raised"], "c": ["w", "crank"],
	"F": ["o", "furnace"], "u": ["o", "barrel"], "f": ["o", "cold"],
	"a": ["o", "anvil"], "i": ["o", "column"], "S": ["o", "slagheap"], "t": ["o", "cart"], "p": ["o", "crucible"],
	"n": ["#", "bench"], "q": ["#", "trough"], "g": ["#", "cage"],
	"y": ["M", "stand"],
	"s": [".", "slag"], "d": [".", "mould"], "r": [".", "rails"], "j": [".", "chains"], "e": [".", "scorch"],
}

## The puzzles that lay themselves out, for the shells (tower_rooms.gd).
const SHELL_KINDS := preload("res://scripts/world/tower_rooms.gd").SHELL_KINDS

const T_NONE := Color(0, 0, 0, 0)
const T_FORGE := Color(1.0, 0.55, 0.3, 0.08)
const T_METAL := Color(1.0, 0.42, 0.12, 0.09)
const T_SOOT := Color(0.45, 0.38, 0.36, 0.08)
const T_IRON := Color(0.7, 0.68, 0.72, 0.06)
const T_WATER := Color(0.45, 0.65, 0.9, 0.08)

static var ROOMS := {
	# --- start: calm, the first step into the forge -------------------------------------------
	"wy_gate": {"slot": "start", "name": "The Forge Gate", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"XX.......XX",
		"X..a...a..X",
		"...........",
		"...........",
		"....j.j....",
		"...........",
		"...........",
		"X..s....s.X",
		"XX.......XX",
	]},
	"wy_loading_bay": {"slot": "start", "name": "The Loading Bay", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"............",
		".rrtrrrrtrr.",
		"............",
		"............",
		"....s..s....",
		"............",
		"............",
		"..d......d..",
		"............",
	]},
	"wy_cold_hearth": {"slot": "start", "name": "The Cold Hearth", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"XXX.......XXX",
		"XX....f....XX",
		".............",
		"...j.....j...",
		".............",
		".............",
		"...s.....s...",
		".............",
		"XX.........XX",
	]},
	# --- stair: the way up, and its keepers ----------------------------------------------
	"wy_anvil_stair": {"slot": "stair", "name": "The Anvil Stair", "sub": "A furnace breathes beside the stair, and its keepers stand at their anvils. Mind the heat, or burst the barrel.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_FORGE, "flip": "x", "grid": [
		"...........",
		".a.......a.",
		"...........",
		".M.......M.",
		"...........",
		"...........",
		".F.u.......",
		"...........",
		"X.........X",
	]},
	"wy_channel_stair": {"slot": "stair", "name": "The Channel Stair", "sub": "Molten metal runs between you and the stair. One chain bridge crosses it, and the keepers wait at its end.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_METAL, "flip": "x", "grid": [
		"...........",
		"...........",
		".M.......M.",
		"...........",
		"llllbbbllll",
		"llllbbbllll",
		"...........",
		"..s.....s..",
		"...........",
	]},
	"wy_crank_stair": {"slot": "stair", "name": "The Crank Stair", "sub": "A bridge hangs over the metal, straight to the stair. Strike the crank to lower it, or take the long way round.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_METAL, "flip": "x", "grid": [
		"............",
		".a........a.",
		"............",
		"..M......M..",
		"............",
		"lllllkklll..",
		"lllllkklll..",
		"............",
		"...c........",
		"X..........X",
	]},
	# --- dens: where the floor's creatures gather -------------------------------------------
	"wy_slag_pit": {"slot": "den", "name": "The Slag Pit", "sub": "Heaps of slag round a pool of metal that never cools. Whatever lives here likes the heat.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_SOOT, "decor": "scorch", "grid": [
		".............",
		".S....s....S.",
		"..s.......s..",
		"....lllll....",
		"..M.lllll.M..",
		"....lllll....",
		"..s.......s..",
		".S...M.h...S.",
		".............",
		"X...........X",
	]},
	"wy_golem_foundry": {"slot": "den", "name": "The Golem Foundry", "sub": "Empty moulds in the shape of a man, and stands where the finished ones wait. Some still wait.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_IRON, "decor": "scorch", "grid": [
		".............",
		".y..d...d..y.",
		"..i.......i..",
		".............",
		"...dd.p.dd...",
		".............",
		"..M.......M..",
		"..i.......i..",
		"......h......",
		".............",
	]},
	"wy_stokehold": {"slot": "den", "name": "The Stokehold", "sub": "Two furnaces roar in the corners, fed by whatever keeps them. Their bellows breathe: keep out of the blast.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_FORGE, "decor": "scorch", "grid": [
		".............",
		".F..u...u..F.",
		".............",
		"...s.....s...",
		".....M.M.....",
		".............",
		"...s..h..s...",
		".M.........M.",
		".............",
		"X...........X",
	]},
	# --- ambushes: they come when you walk in ---------------------------------------------
	"wy_casting_floor": {"slot": "ambush", "name": "The Casting Floor", "sub": "Rows of casting moulds, still warm. Something was cast in them that isn't finished cooling.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_FORGE, "decor": "scorch", "from": 3, "grid": [
		".............",
		".R.........R.",
		"..ddd...ddd..",
		".............",
		"..ddd.p.ddd..",
		".............",
		"..ddd...ddd..",
		".R.........R.",
		"......h......",
		".............",
	]},
	"wy_scrapyard": {"slot": "ambush", "name": "The Scrapyard", "sub": "Broken carts and heaps of scrap, thrown out of the forge. Some of the scrap moves.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_SOOT, "decor": "bones", "from": 3, "grid": [
		"............",
		".S...R....S.",
		"............",
		"..t.rrrr.t..",
		"............",
		".R...SS...R.",
		"............",
		"..t.rrrr.t..",
		"............",
		".S..h.R...S.",
		"............",
	]},
	"wy_quench_hall": {"slot": "ambush", "name": "The Quench Hall", "sub": "Long troughs of black water where the blades were quenched. The water stirs.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_WATER, "decor": "bones", "from": 3, "grid": [
		".............",
		".j.........j.",
		"..qqq...qqq..",
		"..R.......R..",
		".............",
		"......h......",
		".............",
		"..R.......R..",
		"..qqq...qqq..",
		".............",
	]},
	# --- archers' ground -----------------------------------------------------------------
	"wy_far_gantry": {"slot": "archers", "name": "The Far Gantry", "sub": "Archers on a gantry across a channel of metal. A chain bridge crosses it, and there is a way round.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_METAL, "grid": [
		".............",
		".h..M...M....",
		".............",
		"llllllbbll...",
		"llllllbbll...",
		".............",
		"..i.....i....",
		".............",
		".............",
		".............",
	]},
	"wy_machine_hall": {"slot": "archers", "name": "The Machine Hall", "sub": "Rows of machine columns, a furnace breathing in the middle, and bows between the columns. Use them for cover.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_IRON, "grid": [
		".............",
		"..i..i.i..i..",
		"..M...M...M..",
		".............",
		"..i...F...i..",
		".....u.......",
		"..i.......i..",
		".............",
		"..i..i.i..i..",
		"......h......",
		".............",
	]},
	"wy_rail_yard": {"slot": "archers", "name": "The Rail Yard", "sub": "Ore carts stand on the rails across the yard. Archers shoot down the lines: duck behind a cart.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_SOOT, "grid": [
		".............",
		"..M...M...M..",
		".............",
		"rrrrrtrrrrrrr",
		".............",
		".............",
		"rrtrrrrrrrtrr",
		".............",
		".s.........s.",
		"......h......",
	]},
	# --- guard posts and their strongboxes ------------------------------------------------
	"wy_smelter_cage": {"slot": "post", "name": "The Smelter's Cage", "sub": "The smelter kept the best of it behind bars, and the bars are bent at one side. Its guards never left.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_IRON, "grid": [
		".............",
		".M.........M.",
		".............",
		"....ggggg....",
		"....g...g....",
		"....g.h.g....",
		"....g...g....",
		"....gg.gg....",
		".............",
		"..i.......i..",
		".............",
	]},
	"wy_ingot_store": {"slot": "post", "name": "The Ingot Store", "sub": "A strongbox on an island in the metal. The bridge to it is hauled up: strike the crank to bring it down.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_METAL, "grid": [
		".............",
		".M...........",
		"....lllllll..",
		"....l.....l..",
		"....k..h..l..",
		"..c.k.....l..",
		"....l.....l..",
		"....lllllll..",
		"..........M..",
		".............",
	]},
	"wy_tool_store": {"slot": "post", "name": "The Tool Store", "sub": "Racks of hammers and tongs, the store's strongbox, and keepers armed from the racks.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_IRON, "grid": [
		".............",
		".............",
		"..nn.....nn..",
		"..M.......M..",
		".............",
		"..nn..h..nn..",
		"......a......",
		"..nn.....nn..",
		"......M......",
		".............",
	]},
	# --- traps: each lays its set piece (traps.gd) ---------------------------------------
	"wy_furnace_hall": {"slot": "trap", "name": "The Furnace Hall", "sub": "Scorched grates at both ends, and the air shimmers. The fire takes turns: one side is always safe.",
		"kind": "bad", "feature": "trap", "set": "furnace", "door": "hazard", "sigil": "flame", "tint": Color(1.0, 0.35, 0.15, 0.09), "decor": "scorch", "from": 3, "grid": [
		"e...........e",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"e...........e",
	]},
	"wy_rivet_gallery": {"slot": "trap", "name": "The Rivet Gallery", "sub": "Rivet holes line both walls, and something behind them is loaded. Whatever waits there takes turns.",
		"kind": "bad", "feature": "trap", "set": "darts", "door": "hazard", "sigil": "dart", "tint": Color(0.7, 0.66, 0.66, 0.06), "grid": [
		"s..........s",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		"s..........s",
	]},
	"wy_hot_plates": {"slot": "trap", "name": "The Hot Plates", "sub": "Rows of small holes in the iron floor plates, and spikes waiting under them. Listen for the click.",
		"kind": "bad", "feature": "trap", "set": "spikes", "door": "hazard", "sigil": "spike", "tint": Color(0.8, 0.7, 0.66, 0.07), "grid": [
		"s...........s",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"s...........s",
	]},
	# --- metal rooms: the molten metal, built round (never cutting anything off) -------------
	"wy_great_channel": {"slot": "chasm", "name": "The Great Channel", "sub": "A broad channel of metal splits the hall. Two chain bridges cross it, and a furnace breathes by one of them.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "ember", "tint": T_METAL, "grid": [
		".............",
		"..M.......M..",
		".............",
		"lllbbllllbbll",
		"lllbbllllbbll",
		".............",
		".....F..u....",
		".............",
		"X...........X",
	]},
	"wy_crank_crossing": {"slot": "chasm", "name": "The Crank Crossing", "sub": "A channel runs the length of the hall, its bridge hauled up. Strike the crank to lower it, or go round the channel's head.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "ember", "tint": T_METAL, "grid": [
		"..............",
		"..............",
		"..M...ll...M..",
		"......ll......",
		"...c..kk......",
		"......kk......",
		"......ll......",
		"..M...ll...M..",
		"......ll......",
		"X.....ll.....X",
	]},
	"wy_foundry_pour": {"slot": "chasm", "name": "The Foundry Pour", "sub": "A crucible tips metal into a runnel that splits to the moulds. Cross the chain bridge, or walk round.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "ember", "tint": T_METAL, "grid": [
		".............",
		"......p......",
		"......l......",
		"..M...l...M..",
		"......b......",
		"......b......",
		"..dllllllld..",
		".............",
		"...s.....s...",
		"......M......",
		".............",
	]},
	"wy_slag_runs": {"slot": "chasm", "name": "The Slag Runs", "sub": "Two runs of metal from opposite walls, and a furnace breathing between them. Cross by the bridges, or wind round the ends.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "ember", "tint": T_METAL, "grid": [
		".............",
		"..M......M...",
		".............",
		"llllbbllll...",
		".............",
		"..u..F.......",
		".............",
		"...llllbbllll",
		".............",
		"..s......M...",
	]},
	"wy_ingot_beds": {"slot": "chasm", "name": "The Ingot Beds", "sub": "Rows of ingot moulds, still brimming with metal. Walk the lanes between them, and don't get pushed in.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "ember", "tint": T_METAL, "grid": [
		".............",
		"..M.......M..",
		".............",
		"..ll.ll.ll...",
		".............",
		"..ll.ll.ll.M.",
		".............",
		"..ll.ll.ll...",
		".s.........s.",
		"X...........X",
	]},
	"wy_gutter_hall": {"slot": "chasm", "name": "The Gutter Hall", "sub": "Gutters of metal along both walls, joined by a channel across. One bridge, and a furnace in the lower bay.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "ember", "tint": T_METAL, "grid": [
		"..............",
		"..............",
		"..l...M.M..l..",
		"..l........l..",
		"..llllbbllll..",
		"..llllbbllll..",
		"..l........l..",
		"..l.F..u...l..",
		"..............",
		"..............",
	]},
	# --- calm and good rooms: no creature, no furnace, no metal ----------------------------
	"wy_cistern": {"slot": "spring", "name": "The Cooling Cistern", "sub": "Cold water drawn for the quench, clear and still. Stand in it to heal.",
		"kind": "good", "feature": "spring", "door": "warm", "tint": Color(0.45, 0.7, 0.95, 0.10), "grid": [
		"...........",
		".q.......q.",
		"...........",
		"...........",
		"...........",
		"...........",
		"...........",
		".j.......j.",
		"...........",
	]},
	"wy_camp": {"slot": "camp", "name": "A Fallen Climber's Camp", "sub": "A bedroll by a cold anvil, a pack, tools laid out neatly. The heat took them, not the climb.",
		"kind": "good", "feature": "camp", "door": "warm", "tint": Color(0.95, 0.75, 0.55, 0.07), "grid": [
		"...........",
		".a.......n.",
		"...........",
		"...........",
		"...........",
		"...........",
		"...........",
		"..s.....j..",
		"...........",
	]},
	"wy_shrine": {"slot": "rest", "name": "The Anvil Shrine", "sub": "A great anvil, cold for an age, under a ring of hanging chains. No creature comes here. Rest, and your wounds close.",
		"kind": "calm", "feature": "rest", "door": "warm", "tint": Color(0.85, 0.8, 0.75, 0.07), "grid": [
		"...........",
		".j...a...j.",
		"...........",
		"..j.....j..",
		"...........",
		"...........",
		"..j.....j..",
		".s.......s.",
		"...........",
	]},
	"wy_hoard": {"slot": "cache", "name": "The Ingot Hoard", "sub": "Ingots stacked by a cold crucible. Some of them hum with essence, and spikes may guard it. Walk up to the urn to take it.",
		"kind": "good", "feature": "cache", "door": "warm", "tint": Color(1.0, 0.75, 0.45, 0.08), "grid": [
		"...........",
		"....f......",
		"..d.....d..",
		"...........",
		"...........",
		"...........",
		"..d.....d..",
		"...........",
		"...........",
	]},
	"wy_trader_bench": {"slot": "trader", "name": "A Trader's Bench", "grid": [
		"...........",
		".nn.....nn.",
		"...........",
		"..a.....a..",
		"...........",
		"...........",
		"...........",
		".s...r...s.",
		"...........",
	]},
	"wy_cooling_room": {"slot": "rival", "name": "The Cooling Room", "grid": [
		"...........",
		".q.......q.",
		"...........",
		"...........",
		"..j........",
		"...........",
		"...........",
		".i.......i.",
		"...........",
	]},
	# --- halls: open floor for a set piece that lays itself out --------------------------
	"wy_open_forge": {"slot": "hall", "name": "The Open Forge", "grid": [
		"XX.........XX",
		"X.s.......s.X",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"X.e.......e.X",
		"XX.........XX",
	]},
	"wy_long_shop": {"slot": "hall", "name": "The Long Workshop", "grid": [
		"..............",
		".a..........a.",
		"..............",
		"..............",
		"..............",
		"..............",
		"..............",
		".a..........a.",
		"..............",
	]},
	"wy_great_hall": {"slot": "hall", "name": "The Great Forge Hall", "grid": [
		".............",
		".i.........i.",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".i.........i.",
		".............",
	]},
	# --- puzzles: the gallery's test -----------------------------------------------------
	"wy_eye_gallery": {"slot": "puzzle", "name": "The Eye Gallery", "puzzle": "eyes", "tier": 1, "grid": [
		"#####........",
		"#.E.#........",
		"=...=...s....",
		"=====........",
		".............",
		"..d..........",
		".............",
		".............",
		"........###..",
		"........#$#..",
		"........#G#..",
		".............",
	]},
	"wy_eye_pair": {"slot": "puzzle", "name": "The Twin Eye Galleries", "puzzle": "eyes", "tier": 2, "from": 4, "grid": [
		"#####...#####",
		"#.E.#...#.E.#",
		"=...=...=...=",
		"=====...=====",
		".............",
		"..s.......s..",
		".............",
		".............",
		".###.........",
		".#$G.........",
		".###......d..",
		".............",
	]},
	"wy_plate_floor": {"slot": "puzzle", "name": "The Iron Plates", "puzzle": "plates", "tier": 1, "grid": [
		".............",
		"..L......s...",
		".............",
		"..B..........",
		".............",
		".........d...",
		".............",
		"..P.....###..",
		"........#$#..",
		"........#G#..",
		".............",
	]},
	"wy_plate_pair": {"slot": "puzzle", "name": "The Twin Iron Plates", "puzzle": "plates", "tier": 2, "from": 4, "grid": [
		".............",
		"..B.......M..",
		".............",
		".............",
		"..P.......P..",
		".............",
		".............",
		"..L......s...",
		".........###.",
		".........#$#.",
		".........#G#.",
		".............",
	]},
	"wy_shell_round": {"slot": "puzzle", "name": "The Round Smithy", "kinds": SHELL_KINDS, "grid": [
		"XX.........XX",
		"X.s.......s.X",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"X.d.......d.X",
		"XX.........XX",
	]},
	"wy_shell_square": {"slot": "puzzle", "name": "The Square Smithy", "kinds": SHELL_KINDS + ["ice"], "grid": [
		"............",
		".s........s.",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		".d........d.",
		"............",
	]},
}
