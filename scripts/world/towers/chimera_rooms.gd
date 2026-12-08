extends RefCounted
## THE CHIMERA'S ROOMS: every room of the Chimera's floors is one of these,
## hand-built (scripts/world/tower_rooms.gd places them: the floor's layout stays
## random, each room is chosen for its job). The Thornwild's grown caves,
## built round LIVING THORNS: thorn walls any blow cuts and fire burns that
## grow back, closing thickets that stand open as you pass and grow shut
## behind you, brambles that slow you and make a knocked foe bleed, spore
## pods (green chokes whoever stands near, blue calms a pack). None of it
## ever cuts anything off for good: every room can be walked from each of
## its doorways round its thorns, and only a strongbox or a chest may sit in
## a nook you must cut your way into (tests/parts/chimera_rooms.gd).
## 42 rooms, by job (slot):
##   start 3    the Root Gate, the Mossy Hollow, the Glowworm Grotto
##   stair 3    the Root Stair, the Thorned Stair (a hedge before the stair:
##              cut through or go round its ends), the Toadstool Stair (green
##              pods between the toadstools: knock its keepers in)
##   den 3      the Brood's Lair (the Chimera's whelps on their nests, from
##              floor 5), the Bramble Moat (a den ringed by brambles, briars
##              in them), the Thornhound Kennel (gnawed logs to hide behind)
##   ambush 3   the Fern Hollow, the Bone Pile, the Hanging Vines (they rise
##              out of the ferns, the bones, the vines)
##   archers 3  the Toadstool Wood (giant mushrooms for cover), the Root
##              Arches, the Standing Stones (a glowworm patch shows you)
##   post 3     the Hollow Tree (its strongbox in a thorn nook: cut in), the
##              Overgrown Shrine (a leafmantis in the ferns), the Pool Under
##              Roots
##   trap 3     the Snapping Brambles (thorns), the Needle Thicket (darts),
##              the Choking Cellar (miasma): traps.gd lays each one's "set"
##   chasm 6    the room built round the thorns every floor has: the Thorn
##              Maze, the Closing Glade, the Bramble Field, the Spore Garden,
##              the Hedge Wall, the Strangled Shrine
##   calm 6     the Spring Under Roots (spring), a Fallen Climber's Camp,
##              the Mossy Shrine (rest), the Seed Hoard (cache), and the
##              rooms a trader and another climber wait in (the Mushroom
##              Glade, the Still Pool): no creature, thorn, bramble or pod
##   hall 3     open glades for scenarios (the Closing Thicket), a mirror and
##              the task's hall
##   puzzle 6   two Eye galleries, two plate floors, and two hall shells for
##              the puzzles that lay themselves out (one round, one square:
##              the ice's)
## (world/towers/chimera_floor.gd turns the marks into thorn walls, closing
## thickets, brambles, pods, glowworm light and props, a briar in each
## lurker's bush, a leafmantis in its ferns, a hydra whelp on each nest; its
## grown-rock painting rounds every room's outline, so no straight wall shows.)
##
## THE MAPS (tower_rooms.gd has the shared legend: . X # o M h R and the
## puzzle tiles). The Chimera's own (LEGEND):
##   t  a thorn wall (any blow cuts it, fire burns it, it grows back)
##   k  a closing thicket: open as you pass, it grows shut behind you (from
##      the floor chimera_floor.gd RULES "closing" starts on; below that
##      it's open floor)
##   b  brambles (they slow you; a foe knocked into them bleeds)
##   g  a green spore pod (it chokes)   p  a blue spore pod (it calms)
##      (from RULES "pods_from"; below that, bare floor)
##   y  glowworms on the roof above (their light)
##   T  a great hollow tree   U  a giant toadstool   S  a grown-over shrine
##   I  a mossy standing stone   A  a root arch's foot   (all solid)
##   l  a fallen log   q  a still pool under roots     (low walls)
##   u  a monster's spot where a briar waits, a bush among bushes
##   j  a monster's spot in ferns, where a leafmantis waits
##   d  a monster's spot on a nest, where a hydra whelp waits
##   e  bones   f  ferns   v  hanging vines   c  a ring of small caps
##   n  a nest of woven thorn                     (all walked over)
## Every word is here (and in the Data editor): rename freely.

const LEGEND := {
	"t": ["w", "thorn"], "k": ["w", "closing"], "b": [".", "bramble"],
	"g": ["w", "pod", "poison"], "p": ["w", "pod", "calm"], "y": [".", "glow"],
	"T": ["o", "tree"], "U": ["o", "mushroom"], "S": ["o", "shrine"], "I": ["o", "stone"], "A": ["o", "arch"],
	"l": ["#", "log"], "q": ["#", "pool"],
	"u": ["M", "lurk"], "j": ["M", "mantis", "ferns"], "d": ["M", "whelp", "nest"],
	"e": [".", "bones"], "f": [".", "ferns"], "v": [".", "vines"], "c": [".", "caps"], "n": [".", "nest"],
}

## The puzzles that lay themselves out, for the shells (tower_rooms.gd).
const SHELL_KINDS := preload("res://scripts/world/tower_rooms.gd").SHELL_KINDS

const T_NONE := Color(0, 0, 0, 0)
const T_MOSS := Color(0.45, 0.7, 0.3, 0.08)
const T_THORN := Color(0.4, 0.65, 0.25, 0.1)
const T_GLOW := Color(0.6, 0.95, 0.7, 0.07)
const T_BONE := Color(0.9, 0.84, 0.7, 0.07)
const T_SPORE := Color(0.55, 0.75, 0.95, 0.08)
const T_ROOT := Color(0.6, 0.45, 0.3, 0.07)

static var ROOMS := {
	# --- start: calm, the first steps into the Thornwild ---------------------------------------
	"ch_root_gate": {"slot": "start", "name": "The Root Gate", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"XX.........XX",
		"X..A.....A..X",
		".............",
		"..ff.....ff..",
		".............",
		"......y......",
		".............",
		"..f.......f..",
		"X..A.....A..X",
		"XX.........XX",
	]},
	"ch_mossy_hollow": {"slot": "start", "name": "The Mossy Hollow", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"X..........X",
		"..T......f..",
		"............",
		"...y........",
		"............",
		"........yy..",
		"............",
		"..ff........",
		"..f.....I...",
		"X..........X",
	]},
	"ch_glowworm_grotto": {"slot": "start", "name": "The Glowworm Grotto", "sub": "", "kind": "calm", "feature": "start", "door": "plank", "tint": T_NONE, "grid": [
		"XXX.......XXX",
		"X..y.....y..X",
		".............",
		"..U.......U..",
		"......c......",
		"..y.......y..",
		".............",
		"X...........X",
		"XX.........XX",
	]},
	# --- stair: the way up, and its keepers ----------------------------------------------
	"ch_root_stair": {"slot": "stair", "name": "The Root Stair", "sub": "The stair climbs between two great roots, and its keepers wait at their feet. Glowworms light the way.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_ROOT, "flip": "x", "grid": [
		"...........",
		".A.......A.",
		"..M.....M..",
		"...........",
		"...y...y...",
		"...........",
		".f.......f.",
		"...........",
		"X.........X",
	]},
	"ch_thorn_stair": {"slot": "stair", "name": "The Thorned Stair", "sub": "A hedge of thorn grows across the way to the stair. Cut straight through it, or go round its ends through the brambles.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_THORN, "flip": "x", "grid": [
		"............",
		"..M......M..",
		"............",
		"..tttttttt..",
		"............",
		"..b......b..",
		"..bb....bb..",
		"............",
		"X..........X",
	]},
	"ch_toadstool_stair": {"slot": "stair", "name": "The Toadstool Stair", "sub": "Toadstools taller than you round the stair, and green pods between them. Knock its keepers into a pod.",
		"kind": "mixed", "feature": "stair", "door": "chained", "tint": T_SPORE, "flip": "x", "grid": [
		"...........",
		".U.......U.",
		"...........",
		"..M.....M..",
		"...........",
		"..g.....g..",
		"...........",
		".U.......U.",
		"...........",
	]},
	# --- dens: where the floor's creatures gather -------------------------------------------
	"ch_brood_lair": {"slot": "den", "name": "The Brood's Lair", "sub": "Bones everywhere, and nests of woven thorn. The Chimera's brood is raised here, and it guards what it's dragged in.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_BONE, "decor": "bones", "grid": [
		".............",
		".e.........e.",
		"...d.....d...",
		".............",
		"..n...h...n..",
		"..e.......e..",
		".....M.M.....",
		"......g......",
		".e.........e.",
		"X...........X",
	]},
	"ch_bramble_moat": {"slot": "den", "name": "The Bramble Moat", "sub": "Brambles ring the den, trodden through in two places. Something waits in the bushes outside it.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_THORN, "decor": "bones", "grid": [
		".............",
		".u...........",
		"..bbbb.bbbb..",
		"..b.......b..",
		"..b.M...M.b..",
		"..b...h...b..",
		"..b.......b..",
		"..b..M....b..",
		"..bbbb.bbbb..",
		"...........u.",
		".............",
	]},
	"ch_kennel": {"slot": "den", "name": "The Thornhound Kennel", "sub": "Gnawed logs and a smell of wet fur. The pack sleeps here, lightly. The logs are cover, and so are the brambles.",
		"kind": "bad", "feature": "den", "door": "den", "tint": T_MOSS, "decor": "bones", "grid": [
		".............",
		"..ll.....ll..",
		".M.........M.",
		".....eee.....",
		"..M..e.e..M..",
		".....eee.....",
		".bb.......g..",
		"..ll..h..ll..",
		".............",
		"X...........X",
	]},
	# --- ambushes: they come when you walk in ---------------------------------------------
	"ch_fern_hollow": {"slot": "ambush", "name": "The Fern Hollow", "sub": "Ferns grow waist-high, and the hollow is too quiet. They rise out of the ferns as you walk in.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_MOSS, "decor": "bones", "from": 3, "grid": [
		".............",
		".ff.R...ff...",
		".fff....fff..",
		"...........R.",
		"..R...ff.....",
		"......ff..p..",
		".ff.......R..",
		".fff..h..ff..",
		".............",
		"X...........X",
	]},
	"ch_bone_pile": {"slot": "ambush", "name": "The Bone Pile", "sub": "Heaps of old bones, picked clean. What picked them climbs out of the heaps as you walk in.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_BONE, "decor": "bones", "from": 3, "grid": [
		".............",
		"..e..R..e....",
		".....ee......",
		".R.e....e.R..",
		"....eeee.....",
		"..e..h...e...",
		".R.......R...",
		"...e...e..g..",
		".............",
	]},
	"ch_hanging_vines": {"slot": "ambush", "name": "The Hanging Vines", "sub": "Vines hang thick from the roof in curtains. Something drops out of them as you walk in.",
		"kind": "bad", "feature": "ambush", "door": "chained", "tint": T_MOSS, "decor": "bones", "from": 3, "grid": [
		"............",
		".vv..vv..vv.",
		".vv.Rvv.Rvv.",
		"............",
		"..R......R..",
		"............",
		".vv..vv..vv.",
		".vv..vh..vv.",
		"............",
	]},
	# --- archers' ground -----------------------------------------------------------------
	"ch_toadstool_wood": {"slot": "archers", "name": "The Toadstool Wood", "sub": "Giant toadstools stand thick, and bows wait at the far side. Each cap is cover, if you can reach the next.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_SPORE, "grid": [
		".............",
		"..M.......M..",
		".............",
		"...U..U..U...",
		"......p......",
		".U...U.U...U.",
		".............",
		"...U.bb..U...",
		".h.......g...",
		"X...........X",
	]},
	"ch_root_arches": {"slot": "archers", "name": "The Root Arches", "sub": "Great roots arch over the hall in rows, and bows wait behind the brambles at the end. Go from root to root.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_ROOT, "grid": [
		"..............",
		".M..........M.",
		"..bb......bb..",
		"..............",
		"..A..A..A..A..",
		"..............",
		"......h...g...",
		"..A..A..A..A..",
		"..............",
	]},
	"ch_standing_stones": {"slot": "archers", "name": "The Standing Stones", "sub": "Mossy stones in rings, bows between them, and glowworms over the middle that show you to them.",
		"kind": "bad", "feature": "pillars", "door": "den", "tint": T_GLOW, "grid": [
		".............",
		"...M.....M...",
		".............",
		"..I...I...I..",
		".............",
		"....I...I....",
		".....yyy.....",
		"..I...I...I..",
		"..bb.........",
		"..f..p..h.f..",
		".............",
	]},
	# --- guard posts and their strongboxes ------------------------------------------------
	"ch_hollow_tree": {"slot": "post", "name": "The Hollow Tree", "sub": "An old hollow tree, and a strongbox hidden in the thorns beside it. Its keepers never left. Cut your way in.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_THORN, "grid": [
		".............",
		".M.........M.",
		".............",
		"...T.....ttt.",
		".........tht.",
		"..f......ttt.",
		".............",
		".....M....g..",
		"..ff.....T...",
		".............",
	]},
	"ch_overgrown_shrine": {"slot": "post", "name": "The Overgrown Shrine", "sub": "A shrine stone grown over with moss and ferns, a strongbox at its feet. Its keepers watch it, one of them unseen in the ferns.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_MOSS, "grid": [
		".............",
		"......S......",
		".....fhf.....",
		"..v.......v..",
		".M....y....j.",
		"...........f.",
		"..I.......I..",
		"....p........",
		"......M......",
		".............",
	]},
	"ch_root_pool": {"slot": "post", "name": "The Pool Under Roots", "sub": "A still, black pool under the roots, and a strongbox on the far side of it. Its keepers stand on both banks.",
		"kind": "mixed", "feature": "post", "door": "den", "tint": T_ROOT, "grid": [
		".............",
		"..A.......A..",
		".M...........",
		"....qqqqq....",
		"....qqqqq....",
		"...........M.",
		"..A...h...A..",
		"..bb......g..",
		"......M......",
		".............",
	]},
	# --- traps: each lays its set piece (traps.gd) ---------------------------------------
	"ch_snapping_brambles": {"slot": "trap", "name": "The Snapping Brambles", "sub": "Brambles choke the floor, and something in them snaps. Someone has trodden a path.",
		"kind": "bad", "feature": "trap", "set": "bramble", "door": "hazard", "sigil": "thorn", "tint": Color(0.4, 0.65, 0.25, 0.1), "grid": [
		"f...........f",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"f...........f",
	]},
	"ch_needle_thicket": {"slot": "trap", "name": "The Needle Thicket", "sub": "Thin holes in the root walls on both sides, and needles in the moss. Whatever waits behind them takes turns.",
		"kind": "bad", "feature": "trap", "set": "darts", "door": "hazard", "sigil": "dart", "tint": Color(0.6, 0.55, 0.4, 0.06), "grid": [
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
	"ch_choking_cellar": {"slot": "trap", "name": "The Choking Cellar", "sub": "The air is thick with old spores and the stone is furred. Some stones are clean. Don't breathe it long.",
		"kind": "bad", "feature": "trap", "set": "miasma", "door": "hazard", "sigil": "gas", "tint": Color(0.55, 0.65, 0.25, 0.08), "from": 4, "grid": [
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
	# --- thorn rooms: thorns, thickets, brambles and pods (never cutting anything off) ----------
	"ch_thorn_maze": {"slot": "chasm", "name": "The Thorn Maze", "sub": "Hedges of thorn in rings, and something left in the middle. Walk the maze, or cut straight through: the thorns grow back.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "thorn", "tint": T_THORN, "grid": [
		".............",
		".ttttt..tttt.",
		".t.........t.",
		".t.ttt.ttt.t.",
		"...t.....t...",
		".M.t..h..t.M.",
		"...t.....t...",
		".t.ttt.ttt.t.",
		".t....g....t.",
		".tttt..ttttt.",
		".............",
	]},
	"ch_closing_glade": {"slot": "chasm", "name": "The Closing Glade", "sub": "A glade ringed by roots, the thickets in its gaps standing open. They grow shut behind you: leave by the gap that stays open, or cut your way out.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "thorn", "tint": T_THORN, "grid": [
		".............",
		".M.........M.",
		"...AAkkkAA...",
		"..A.......A..",
		"..A..p....A..",
		"..k...h...k..",
		"..k.......k..",
		"..A....g..A..",
		"...AA...AA...",
		".M.........M.",
		".............",
	]},
	"ch_bramble_field": {"slot": "chasm", "name": "The Bramble Field", "sub": "Brambles from wall to wall, and a trodden path between them. Some of the bushes aren't bushes.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "thorn", "tint": T_THORN, "grid": [
		".............",
		".bbbbb.bbbbb.",
		".bbubb.bbbbb.",
		".bbbbb..bbbb.",
		"......M......",
		".bbbb..bbbbb.",
		".bbbbb.bbubb.",
		".bbbbb.bbpbb.",
		"......h......",
		".............",
	]},
	"ch_spore_garden": {"slot": "chasm", "name": "The Spore Garden", "sub": "Pods grow among the toadstools: blue ones calm a pack for a while, green ones choke whoever stands near. Burst them where they'll help.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "gas", "tint": T_SPORE, "grid": [
		".............",
		"..U...p...U..",
		".............",
		".g..M...M..g.",
		".....p.p.....",
		"...M.....M...",
		".............",
		"..U..g.g..U..",
		"......h......",
		"X...........X",
	]},
	"ch_hedge_wall": {"slot": "chasm", "name": "The Hedge Wall", "sub": "A hedge of thorn across the cave, a gap at either end, and something waiting by the wider one. Cut through, or go round.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "thorn", "tint": T_THORN, "grid": [
		".............",
		"..M.......M..",
		".............",
		".tttttttttt..",
		"..f.......f..",
		"..........u..",
		"..g..........",
		"..f.....bb.f.",
		"......h......",
		".............",
	]},
	"ch_strangled_shrine": {"slot": "chasm", "name": "The Strangled Shrine", "sub": "Thorns have grown round an old shrine and the offering left at it. Its keepers stand outside. Cut your way in, or burn it.",
		"kind": "bad", "feature": "chasm", "door": "hazard", "sigil": "thorn", "tint": T_THORN, "grid": [
		".............",
		".M.........M.",
		".............",
		"....ttttt....",
		"....t.S.t....",
		"....t.h.t....",
		"....ttttt....",
		"..b.......b..",
		".bb...M...bb.",
		"..p..........",
	]},
	# --- calm and good rooms: no creature, thorn, bramble or pod --------------------------------
	"ch_root_spring": {"slot": "spring", "name": "The Spring Under Roots", "sub": "Clear water wells up among the roots, glowworms overhead. Stand in it to heal.",
		"kind": "good", "feature": "spring", "door": "warm", "tint": Color(0.4, 0.85, 0.65, 0.1), "grid": [
		"...........",
		".A.......A.",
		"..y.....y..",
		"...........",
		"...........",
		"...........",
		"...........",
		".f...y...f.",
		"...........",
	]},
	"ch_camp": {"slot": "camp", "name": "A Fallen Climber's Camp", "sub": "A bedroll in the ferns under a root, a pack torn by thorns. The Thornwild took them, not the climb.",
		"kind": "good", "feature": "camp", "door": "warm", "tint": Color(1.0, 0.7, 0.4, 0.07), "grid": [
		"...........",
		".A.A.......",
		".fff.....T.",
		"...........",
		"...........",
		"...........",
		"...........",
		"..e.....f..",
		"...........",
	]},
	"ch_mossy_shrine": {"slot": "rest", "name": "The Mossy Shrine", "sub": "A shrine stone under moss, glowworms round it. No creature comes here. Rest, and your wounds close.",
		"kind": "calm", "feature": "rest", "door": "warm", "tint": Color(0.6, 0.9, 0.7, 0.07), "grid": [
		"...........",
		".y...S...y.",
		".f.......f.",
		"...........",
		"...........",
		"..c.....c..",
		"...........",
		"..I.....I..",
		"...........",
	]},
	"ch_seed_hoard": {"slot": "cache", "name": "The Seed Hoard", "sub": "A hollow under the roots, packed with seeds that hum with essence, and spikes may guard it. Walk up to the urn to take it.",
		"kind": "good", "feature": "cache", "door": "warm", "tint": Color(0.55, 0.8, 0.4, 0.09), "grid": [
		"...........",
		".T.......T.",
		"...........",
		"...........",
		"...........",
		"...........",
		"...........",
		".c...y...c.",
		"...........",
	]},
	"ch_mushroom_glade": {"slot": "trader", "name": "The Mushroom Glade", "grid": [
		"............",
		".U........U.",
		"..y......y..",
		"............",
		"..ff....ff..",
		"............",
		"............",
		".c........c.",
		"............",
	]},
	"ch_still_pool": {"slot": "rival", "name": "The Still Pool", "grid": [
		"...........",
		".A.......A.",
		"...........",
		"...........",
		"...........",
		"...........",
		"...qq......",
		".y.qq...f..",
		"...........",
	]},
	# --- halls: open floor for a set piece that lays itself out --------------------------
	"ch_great_glade": {"slot": "hall", "name": "The Great Glade", "grid": [
		"XX.........XX",
		"X.A.......A.X",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"X.A.......A.X",
		"XX.........XX",
	]},
	"ch_long_burrow": {"slot": "hall", "name": "The Long Burrow", "grid": [
		"..............",
		".y..........y.",
		"..............",
		"..............",
		"..............",
		"..............",
		"..............",
		".f..........f.",
		"..............",
	]},
	"ch_vine_hall": {"slot": "hall", "name": "The Vine Hall", "grid": [
		".............",
		".vv.......vv.",
		".T.........T.",
		".............",
		".............",
		".............",
		".............",
		".T.........T.",
		".vv.......vv.",
		".............",
	]},
	# --- puzzles: the gallery's test -----------------------------------------------------
	"ch_eye_gallery": {"slot": "puzzle", "name": "The Eye Grotto", "puzzle": "eyes", "tier": 1, "grid": [
		"#####........",
		"#.E.#........",
		"=...=...c....",
		"=====........",
		".............",
		"..f..........",
		".............",
		".............",
		"........###..",
		"........#$#..",
		"........#G#..",
		".............",
	]},
	"ch_eye_pair": {"slot": "puzzle", "name": "The Twin Eye Grottoes", "puzzle": "eyes", "tier": 2, "from": 4, "grid": [
		"#####...#####",
		"#.E.#...#.E.#",
		"=...=...=...=",
		"=====...=====",
		".............",
		"..c.......c..",
		".............",
		".............",
		".###.........",
		".#$G.........",
		".###......f..",
		".............",
	]},
	"ch_plate_floor": {"slot": "puzzle", "name": "The Root Plates", "puzzle": "plates", "tier": 1, "grid": [
		".............",
		"..L......c...",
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
	"ch_plate_pair": {"slot": "puzzle", "name": "The Twin Root Plates", "puzzle": "plates", "tier": 2, "from": 4, "grid": [
		".............",
		"..B..........",
		".............",
		".............",
		"..P.......P..",
		".............",
		".............",
		"..L......c...",
		".........###.",
		".........#$#.",
		".........#G#.",
		".............",
	]},
	"ch_shell_round": {"slot": "puzzle", "name": "The Round Grotto", "kinds": SHELL_KINDS, "grid": [
		"XX.........XX",
		"X.c.......c.X",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
		"X.f.......f.X",
		"XX.........XX",
	]},
	"ch_shell_square": {"slot": "puzzle", "name": "The Square Grotto", "kinds": SHELL_KINDS + ["ice"], "grid": [
		"............",
		".c........c.",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		".f........f.",
		"............",
	]},
}
