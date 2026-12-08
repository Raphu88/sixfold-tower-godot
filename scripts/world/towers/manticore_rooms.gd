extends RefCounted
## THE MANTICORE'S ROOMS: every room of the Manticore's floors is one of
## these, hand-built (scripts/world/tower_rooms.gd places them: the floor's layout
## stays random, each room is chosen for its job). Sun-baked sandstone built
## round SUN AND SHADE: courts a shaft of sunlight sweeps ("sun": you're seen
## from farther there), skylights' fixed patches of sun, and the shade of
## colonnades, awnings and hanging cloth that hides you (the Unseen state);
## SAND: drifts that slow you (burrowers swim in them), sand pits that pull
## you to their sink, cracked flagstones that crumble behind you. None of it
## ever cuts anything off: there is always stone round a pit.
## 42 rooms, by job (slot):
##   start 3    the Sun Gate, the Caravan Court, the Dry Fountain
##   stair 3    the Sunlit Stair (a sun shaft before the stair, colonnade
##              shade down both sides), the Obelisk Stair, the Drifted Stair
##              (a burrower in the sand across the way)
##   den 3      the Scorpion Nest (scorplings on their nests), the Burrowed
##              Court (burrowers in two drifts in the sun), the Basking Court
##              (creatures in the sun, a shaded colonnade round them)
##   ambush 3   the Buried Graves, the Toppled Colonnade, the Urn Store (they
##              climb out of the sand, over the fallen columns, out of the urns)
##   archers 3  the Sunlit Terrace (bows in the far awnings' shade across a
##              court in the sun), the Obelisk Field, the Long Arcade (bows in
##              a sunlit nave, shaded aisles to creep along)
##   post 3     the Sundial Yard, the Walled Garden (its strongbox inside a
##              ring of planters), the Statue Watch
##   trap 3     the Pocked Court (spikes), the Slit Alley (darts), the Foul
##              Cistern (miasma): traps.gd lays each one's "set"
##   chasm 6    the sand room the tower always has: the Sinking Garden, the
##              Twin Sinks, the Crumbling Nave, the Sand Cistern, the Drifted
##              Hall, the Broken Terrace
##   calm 6     the Palm Spring (spring), a Fallen Climber's Camp, the Shaded
##              Shrine (rest), the Sealed Urns (cache), and the rooms a trader
##              and another climber wait in (the Shaded Bazaar, the Cool
##              Loggia): no creature, no pit, no crumbling stone
##   hall 3     open courts for scenarios (the Sinking Court), a mirror and
##              the task's hall
##   puzzle 6   two Eye galleries, two plate floors, and two hall shells for
##              the puzzles that lay themselves out (one round, one square:
##              the ice's)
## (world/towers/manticore_floor.gd turns the marks into shade, sun, sand, pits,
## crumbling flagstones and props, burrowers in their drifts and scorplings
## on their nests.)
##
## THE MAPS (tower_rooms.gd has the shared legend: . X # o M h R and the
## puzzle tiles). The Manticore's own (LEGEND):
##   s  a soft drift of sand (slows you; a burrower swims in it)
##   q  a sand pit, always a 3x3 block: it pulls you to the sink in its
##      middle (from floor SAND "pits_from"; below that it's a drift)
##   k  cracked flagstones: they crumble into sand once you've crossed
##   y  floor in the sun under a skylight (you're seen from farther there)
##   a  shade under an awning or hanging cloth (it hides you)
##   c  shade under a colonnade's roof (it hides you)
##   i  a sandstone column   S  a stone manticore   O  a broken obelisk
##   T  a palm in its planter   F  a dry fountain   D  a sun dial
##   u  a tall urn                                     (all solid)
##   f  a fallen column   z  a planter of dry thorn       (low walls)
##   b  a monster's spot in a drift, where a burrower waits
##   n  a monster's spot on a nest, where a scorpling waits
##   r  a rug   e  bones   g  a sun mosaic in the floor   (all walked over)
## A room's "sun" (true): a shaft of sunlight sweeps the room back and forth
## (manticore_floor.gd SUN); its shade still hides you.
## Every word is here (and in the Data editor): rename freely.

const LEGEND := {
	"s": [".", "drift"], "q": ["w", "pit"], "k": ["w", "crumble"],
	"y": [".", "sunlit"], "a": [".", "shade", "awning"], "c": [".", "shade", "roof"],
	"i": ["o", "column"], "S": ["o", "statue"], "O": ["o", "obelisk"], "T": ["o", "palm"],
	"F": ["o", "fountain"], "D": ["o", "dial"], "u": ["o", "urn"],
	"f": ["#", "fallen"], "z": ["#", "planter"],
	"b": ["M", "burrow", "drift"], "n": ["M", "nest"],
	"r": [".", "rug"], "e": [".", "bones"], "g": [".", "mosaic"],
}

## The tower's own keys a room carries onto the floor (tower_rooms.gd KEEP).
const KEEP := ["sun"]

## The puzzles that lay themselves out, for the shells (tower_rooms.gd).
const SHELL_KINDS := preload("res://scripts/world/tower_rooms.gd").SHELL_KINDS

const T_NONE := Color(0, 0, 0, 0)
const T_SUN := Color(1.0, 0.86, 0.5, 0.08)
const T_SAND := Color(0.95, 0.78, 0.45, 0.09)
const T_SHADE := Color(0.45, 0.42, 0.6, 0.07)
const T_BONE := Color(0.9, 0.84, 0.7, 0.07)
const T_STONE := Color(0.85, 0.75, 0.6, 0.06)

static var ROOMS := {
	# --- start: calm, the first step onto the sandstone ----------------------------------------
	"mt_sun_gate": {"slot": "start", "name": "The Sun Gate", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"XX.........XX",
		"X..S.....S..X",
		".............",
		"..aaa...aaa..",
		"..aaa...aaa..",
		".............",
		"......g......",
		".............",
		"X..u.....u..X",
		"XX.........XX",
	]},
	"mt_caravan_court": {"slot": "start", "name": "The Caravan Court", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"............",
		".T........T.",
		"............",
		"..rrr...aaa.",
		"..rrr...aaa.",
		"............",
		"...u...yy...",
		".......yy...",
		".T........T.",
		"............",
	]},
	"mt_dry_fountain": {"slot": "start", "name": "The Dry Fountain", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"XXX.......XXX",
		"XX.........XX",
		".............",
		"....s...s....",
		"......F......",
		"....s...s....",
		".............",
		"..D.......u..",
		"XX.........XX",
	]},
	# --- stair: the way up, and its keepers ----------------------------------------------
	"mt_sunlit_stair": {"slot": "stair", "name": "The Sunlit Stair", "sub": "The sun sweeps the court before the stair, and its keepers stand in it. Keep to the colonnade's shade down the sides.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_SUN, "flip": "x", "sun": true, "grid": [
		"c.........c",
		"ci.......ic",
		"c.M.....M.c",
		"ci.......ic",
		"c.........c",
		"c.........c",
		"c.........c",
		"ci.......ic",
		"c.........c",
		"X.........X",
	]},
	"mt_obelisk_stair": {"slot": "stair", "name": "The Obelisk Stair", "sub": "Broken obelisks before the stair, and its keepers among them. The awnings by the door give shade to start from.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_STONE, "flip": "x", "grid": [
		"............",
		".O........O.",
		"..M......M..",
		"............",
		"...O....O...",
		"............",
		"............",
		".aaa....aaa.",
		".aaa....aaa.",
		"............",
	]},
	"mt_drift_stair": {"slot": "stair", "name": "The Drifted Stair", "sub": "Sand has drifted across the way to the stair, and something swims in it. Go round on the stone, or run it.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_SAND, "flip": "x", "grid": [
		"...........",
		".u.......u.",
		"...........",
		".M.......M.",
		"...sssss...",
		"..sssbsss..",
		"...sssss...",
		"...........",
		"X.........X",
	]},
	# --- dens: where the floor's creatures gather -------------------------------------------
	"mt_scorpion_nest": {"slot": "den", "name": "The Scorpion Nest", "sub": "Husks and bones round the nests. Scorplings hatch here, and they guard what they've dragged in.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_BONE, "decor": "bones", "grid": [
		".............",
		".e..n...n..e.",
		".............",
		"...ss...ss...",
		"..n..yyy..n..",
		"...ss...ss...",
		".............",
		".e....h....e.",
		".............",
		"X...........X",
	]},
	"mt_burrow_court": {"slot": "den", "name": "The Burrowed Court", "sub": "Two drifts in the open sun, and mounds moving in them. Keep to the stone and make them come up.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_SAND, "decor": "bones", "sun": true, "grid": [
		".............",
		"..sssss......",
		"..ssbss......",
		"..sssss..M...",
		".............",
		".............",
		"...M..sssss..",
		"......ssbss..",
		"......sssss..",
		".......h.....",
	]},
	"mt_basking_court": {"slot": "den", "name": "The Basking Court", "sub": "They bask in the sun at the court's heart. Keep to the colonnade's shade and they may not see you coming.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_SUN, "decor": "bones", "sun": true, "grid": [
		"cc.........cc",
		"ci..i...i..ic",
		"c...........c",
		"c...M...M...c",
		"ci....h....ic",
		"c...........c",
		"c.....M.....c",
		"ci..i...i..ic",
		"cc.........cc",
		"X...........X",
	]},
	# --- ambushes: they come when you walk in ---------------------------------------------
	"mt_buried_graves": {"slot": "ambush", "name": "The Buried Graves", "sub": "Grave markers half under the drifts. What was buried here climbs out of the sand when you walk in.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_SAND, "decor": "bones", "from": 3, "grid": [
		".............",
		".R..sss..R...",
		"....sss......",
		"..O.......O..",
		".....s.s.....",
		"..sR.....Rs..",
		".....s.s.....",
		"..O.......O..",
		"......h......",
		".............",
	]},
	"mt_toppled_colonnade": {"slot": "ambush", "name": "The Toppled Colonnade", "sub": "Columns lie where they fell, and something lies behind them. They come over the stones as you walk in.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_STONE, "decor": "bones", "from": 3, "grid": [
		".............",
		".i.........i.",
		"..ff....R....",
		".............",
		".R...fff.....",
		".........R...",
		"....ff.......",
		"..R......ff..",
		".i....h....i.",
		".............",
	]},
	"mt_urn_store": {"slot": "ambush", "name": "The Urn Store", "sub": "Tall urns in rows, and a skylight's patch of sun between them. Something is curled up in the urns.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_SUN, "decor": "bones", "from": 3, "grid": [
		"............",
		".uu..uu..uu.",
		"............",
		"..R..yy..R..",
		"....yyyy....",
		"....yyyy....",
		"..R..yy..R..",
		"............",
		".uu..h...uu.",
		"............",
	]},
	# --- archers' ground -----------------------------------------------------------------
	"mt_sun_terrace": {"slot": "archers", "name": "The Sunlit Terrace", "sub": "Bows wait in the shade of the far awnings, and the court between lies in the sun. Cross it from column to column.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_SUN, "sun": true, "grid": [
		".............",
		".aaaa...aaaa.",
		".aMaa...aaMa.",
		".............",
		"...i.....i...",
		".............",
		"......i......",
		".............",
		".h...........",
		"X...........X",
	]},
	"mt_obelisk_field": {"slot": "archers", "name": "The Obelisk Field", "sub": "Broken obelisks in rows, bows between them, and a skylight's sun in the middle. Each obelisk is cover, if you can reach the next.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_STONE, "grid": [
		".............",
		"..M.......M..",
		".............",
		"...O..O..O...",
		".....yyy.....",
		".s...yMy...s.",
		".....yyy.....",
		"...O..O..O...",
		".............",
		"..ss.....h...",
		".............",
	]},
	"mt_long_arcade": {"slot": "archers", "name": "The Long Arcade", "sub": "Bows at both ends of a sunlit nave. The aisles behind the columns lie in shade: creep along them.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_SHADE, "sun": true, "grid": [
		"cccccccccccccc",
		"cccccccccccccc",
		"..i..i..i..i..",
		".M..........M.",
		"......h.......",
		".M..........M.",
		"..i..i..i..i..",
		"cccccccccccccc",
		"cccccccccccccc",
	]},
	# --- guard posts and their strongboxes ------------------------------------------------
	"mt_sundial_yard": {"slot": "post", "name": "The Sundial Yard", "sub": "A great sun dial throws its shadow across the yard. Its keepers guard a strongbox in the shade of the awning.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_SUN, "sun": true, "grid": [
		".............",
		".M.........M.",
		".............",
		"....g...g....",
		"......D......",
		"....g...g....",
		".............",
		"..aaa........",
		"..aha.....M..",
		".............",
	]},
	"mt_walled_garden": {"slot": "post", "name": "The Walled Garden", "sub": "Planters of dry thorn round a strongbox, one way in, and palms at the corners. Its keepers never left.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_STONE, "grid": [
		".............",
		".T.........T.",
		"..M.......M..",
		"...zzz.zzz...",
		"...z.....z...",
		"...z..h..z...",
		"...z.....z...",
		"...zzzzzzz...",
		".............",
		".T....M....T.",
		".............",
	]},
	"mt_statue_watch": {"slot": "post", "name": "The Statue Watch", "sub": "A stone manticore watches over the strongbox at its feet, and so do its keepers. The skylight before it shows you to them.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_STONE, "grid": [
		".............",
		"......S......",
		"....f.h.f....",
		"....f...f....",
		".M.........M.",
		".....yyy.....",
		"..i..yyy..i..",
		".............",
		"......M......",
		".............",
	]},
	# --- traps: each lays its set piece (traps.gd) ---------------------------------------
	"mt_pocked_court": {"slot": "trap", "name": "The Pocked Court", "sub": "The court's flagstones are pocked with rows of small holes. Listen for the click, and mind the rhythm.",
		"kind": "bad", "feature": "trap", "set": "spikes", "door": "hazard", "sigil": "spike", "tint": Color(0.9, 0.82, 0.68, 0.07), "grid": [
		"g...........g",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"g...........g",
	]},
	"mt_slit_alley": {"slot": "trap", "name": "The Slit Alley", "sub": "Thin slits in the sandstone on both sides, and bones in the corners. Whatever waits behind the slits takes turns.",
		"kind": "bad", "feature": "trap", "set": "darts", "door": "hazard", "sigil": "dart", "tint": Color(0.8, 0.66, 0.5, 0.06), "grid": [
		"e..........e",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		"e..........e",
	]},
	"mt_foul_cistern": {"slot": "trap", "name": "The Foul Cistern", "sub": "A dry cistern, and the air in it tastes foul. Some stones are clean. Don't breathe it long.",
		"kind": "bad", "feature": "trap", "set": "miasma", "door": "hazard", "sigil": "gas", "tint": Color(0.6, 0.65, 0.3, 0.08), "from": 4, "grid": [
		"XX.........XX",
		"X...........X",
		".............",
		".............",
		".............",
		".............",
		".............",
		"X...........X",
		"XX.........XX",
	]},
	# --- sand rooms: pits, crumbling stone and drifts (never cutting anything off) -------------
	"mt_sinking_garden": {"slot": "chasm", "name": "The Sinking Garden", "sub": "The garden's beds have turned to sinking sand. Keep to the paths between them: stray in and the sand pulls you down.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "spike", "tint": T_SAND, "grid": [
		".............",
		"..M.......M..",
		".T.........T.",
		"..qqq...qqq..",
		"..qqq...qqq..",
		"..qqq...qqq..",
		".....s.s.....",
		".T....M....T.",
		".............",
		"X...........X",
	]},
	"mt_twin_sinks": {"slot": "chasm", "name": "The Twin Sinks", "sub": "Two sinks of pulling sand, and a causeway of cracked stone between them that won't hold for long.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "spike", "tint": T_SAND, "grid": [
		".............",
		"...M.....M...",
		".............",
		".qqq.kkk.qqq.",
		".qqq.kkk.qqq.",
		".qqq.kkk.qqq.",
		".............",
		"..s.......s..",
		".....M.......",
		".............",
		"X...........X",
	]},
	"mt_crumbling_nave": {"slot": "chasm", "name": "The Crumbling Nave", "sub": "The nave's middle flagstones are cracked through. Cross them once and they fall to sand behind you.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "spike", "tint": T_STONE, "sun": true, "grid": [
		"..............",
		"..i...kk...i..",
		"......kk......",
		".M....kk....M.",
		"......kk......",
		".M....kk....M.",
		"......kk......",
		"..i...kk...i..",
		"..............",
	]},
	"mt_sand_cistern": {"slot": "chasm", "name": "The Sand Cistern", "sub": "An old cistern, long since filled with sand. Its rim is cracking, and the sand in the middle pulls.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "spike", "tint": T_SAND, "grid": [
		".............",
		"..i.......i..",
		"..M.......M..",
		"....kkkkk....",
		"....kqqqk....",
		"....kqqqk....",
		"....kqqqk....",
		"....kkkkk....",
		"..i.......i..",
		"......M......",
		".............",
	]},
	"mt_drifted_hall": {"slot": "chasm", "name": "The Drifted Hall", "sub": "Sand has blown in and lies deep across the hall, and things swim in it. The stone between the drifts is safe.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "spike", "tint": T_SAND, "grid": [
		".............",
		".sssss.......",
		".ssbsss..M...",
		".sssss.......",
		".........yy..",
		".......sssss.",
		"...M..sssbss.",
		".......sssss.",
		".............",
		"X...........X",
	]},
	"mt_broken_terrace": {"slot": "chasm", "name": "The Broken Terrace", "sub": "Cracked flagstones, a sink of sand by the wall, and an old awning's shade to wait in.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "spike", "tint": T_SHADE, "grid": [
		".............",
		".aaaa........",
		".aaaa...qqq..",
		".M......qqq..",
		"........qqq..",
		"..kk.........",
		"..kk....M....",
		"......kk.....",
		".s....kk...s.",
		".............",
	]},
	# --- calm and good rooms: no creature, no pit, no crumbling stone ----------------------------
	"mt_palm_spring": {"slot": "spring", "name": "The Palm Spring", "sub": "Sweet water wells up between the palms, cool in the awnings' shade. Stand in it to heal.",
		"kind": "good", "feature": "spring", "door": "warm", "tint": Color(0.5, 0.85, 0.6, 0.09), "grid": [
		"...........",
		".T.......T.",
		".aa.....aa.",
		"...........",
		"...........",
		"...........",
		"...........",
		".T...u...T.",
		"...........",
	]},
	"mt_camp": {"slot": "camp", "name": "A Fallen Climber's Camp", "sub": "A bedroll under a torn awning, a pack, a waterskin gone dry. The sun took them, not the climb.",
		"kind": "good", "feature": "camp", "door": "warm", "tint": Color(1.0, 0.75, 0.45, 0.07), "grid": [
		"...........",
		".aaa.......",
		".aaa.....u.",
		"...........",
		"...........",
		"...........",
		"...........",
		"..r.....T..",
		"...........",
	]},
	"mt_shade_shrine": {"slot": "rest", "name": "The Shaded Shrine", "sub": "A stone manticore, worn smooth, in the shade of old cloth. No creature comes here. Rest, and your wounds close.",
		"kind": "calm", "feature": "rest", "door": "warm", "tint": Color(0.7, 0.68, 0.85, 0.07), "grid": [
		"...........",
		".aaaaaaaaa.",
		".aaaaSaaaa.",
		".a.......a.",
		"...........",
		"...........",
		"..i.....i..",
		"...........",
		"...........",
	]},
	"mt_urn_cache": {"slot": "cache", "name": "The Sealed Urns", "sub": "Sealed urns round an old mosaic, one of them humming with essence, and spikes may guard it. Walk up to the urn to take it.",
		"kind": "good", "feature": "cache", "door": "warm", "tint": Color(1.0, 0.8, 0.5, 0.08), "grid": [
		"...........",
		".u.u...u.u.",
		"...........",
		"...........",
		"...........",
		"...........",
		"...........",
		".g.......g.",
		"...........",
	]},
	"mt_bazaar": {"slot": "trader", "name": "The Shaded Bazaar", "grid": [
		"............",
		".aaa....aaa.",
		".aaa....aaa.",
		"............",
		"..rr....rr..",
		".....yy.....",
		".....yy.....",
		".u........u.",
		"............",
	]},
	"mt_loggia": {"slot": "rival", "name": "The Cool Loggia", "grid": [
		"...........",
		".i.i...i.i.",
		"ccccccccccc",
		"...........",
		"...........",
		"...........",
		"...........",
		"....F......",
		"...........",
	]},
	# --- halls: open floor for a set piece that lays itself out --------------------------
	"mt_great_court": {"slot": "hall", "name": "The Great Court", "sun": true, "grid": [
		"ccccccccccccc",
		"ci.........ic",
		"c...........c",
		"c...........c",
		"c...........c",
		"c...........c",
		"c...........c",
		"c...........c",
		"c...........c",
		"ci.........ic",
		"ccccccccccccc",
	]},
	"mt_long_nave": {"slot": "hall", "name": "The Long Nave", "sun": true, "grid": [
		"..............",
		".i..........i.",
		"..............",
		"..............",
		"..............",
		"..............",
		"..............",
		".i..........i.",
		"..............",
	]},
	"mt_obelisk_plaza": {"slot": "hall", "name": "The Obelisk Plaza", "grid": [
		"XX.........XX",
		"X.O.......O.X",
		".............",
		".............",
		".............",
		".....yyy.....",
		".....yyy.....",
		".............",
		".............",
		"X.g.......g.X",
		"XX.........XX",
	]},
	# --- puzzles: the gallery's test -----------------------------------------------------
	"mt_eye_gallery": {"slot": "puzzle", "name": "The Eye Gallery", "puzzle": "eyes", "tier": 1, "grid": [
		"#####........",
		"#.E.#........",
		"=...=...g....",
		"=====........",
		".............",
		"..r..........",
		".............",
		".............",
		"........###..",
		"........#$#..",
		"........#G#..",
		".............",
	]},
	"mt_eye_pair": {"slot": "puzzle", "name": "The Twin Eye Galleries", "puzzle": "eyes", "tier": 2, "from": 4, "grid": [
		"#####...#####",
		"#.E.#...#.E.#",
		"=...=...=...=",
		"=====...=====",
		".............",
		"..g.......g..",
		".............",
		".............",
		".###.........",
		".#$G.........",
		".###......r..",
		".............",
	]},
	"mt_plate_floor": {"slot": "puzzle", "name": "The Sun Plates", "puzzle": "plates", "tier": 1, "grid": [
		".............",
		"..L......g...",
		".............",
		"..B..........",
		".............",
		".........e...",
		".............",
		"..P.....###..",
		"........#$#..",
		"........#G#..",
		".............",
	]},
	"mt_plate_pair": {"slot": "puzzle", "name": "The Twin Sun Plates", "puzzle": "plates", "tier": 2, "from": 4, "grid": [
		".............",
		"..B..........",
		".............",
		".............",
		"..P.......P..",
		".............",
		".............",
		"..L......g...",
		".........###.",
		".........#$#.",
		".........#G#.",
		".............",
	]},
	"mt_shell_round": {"slot": "puzzle", "name": "The Round Court", "kinds": SHELL_KINDS, "grid": [
		"XX.........XX",
		"X.g.......g.X",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"X.r.......r.X",
		"XX.........XX",
	]},
	"mt_shell_square": {"slot": "puzzle", "name": "The Square Court", "kinds": SHELL_KINDS + ["ice"], "grid": [
		"............",
		".g........g.",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		".r........r.",
		"............",
	]},
}
