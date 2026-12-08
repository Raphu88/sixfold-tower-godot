extends RefCounted
## THE PROVING'S ROOMS: floor 6 of every tower (proving.gd) is hand-built,
## one room per stage, in each tower's own look and dressing (6 towers x 6
## stages). The order never changes (proving.gd LAYOUT: the antechamber, the
## gauntlet, the champion's hall, the guardian's shadow, the reliquary, the
## stair); the rooms are placed in their cells and joined (proving.gd
## build_plan), and the tower's own floor script dresses them from their
## marks as it does its other hand-built rooms (towers/<tower>_floor.gd
## shape_plan, told it is the Proving: no random gaps, storms, thickets or
## ways down here).
##   ante      two clearly different doors north: "1" the Proving's (west),
##             "2" the Lethal Proving's (east), each two tiles of the top row
##   gauntlet  the tower's own traps (traps.gd, towers.gd "gauntlet") laid
##             over a long crossing, south to north; its bottom row holds
##             the same "1" and "2" doorways, as far apart as the
##             antechamber's (always crossable by timing: traps.gd)
##   sentinel  room to fight the tower's champion, with cover that suits it
##   shadow    an arena built round the beast: open, readable space
##   prize     the reliquary: its pedestal ("*")
##   stair     the stair at the top middle (its door off to a side)
##
## THE MAPS: the shared legend (tower_rooms.gd: . X # o) and the tower's own
## set's LEGEND (towers/<tower>_rooms.gd), plus OWN below. No monster spots,
## chests, chasms, drops, deep water, metal, pits or pods here: nothing a
## fall could take you out through, and nothing that cuts a room in two.
## tests/parts/proving_rooms.gd walks every map from each of its doorways.
## Every word is here (and in the Data editor): rename freely.

const Rooms := preload("res://scripts/world/rooms.gd")
const SHELL_KINDS := preload("res://scripts/world/tower_rooms.gd")
const Styles := preload("res://scripts/world/floor_styles.gd")

## The Proving's own marks (on top of the tower's set's LEGEND).
const OWN := {"1": [".", "door_proving"], "2": [".", "door_lethal"], "*": [".", "pedestal"]}
## The tower's marks a Proving map must never hold (the test checks): what
## would cut a room, drop you out of it or bring a creature.
const BANNED := {
	"kraken": ["deep", "sunken", "fin", "wheel", "rise"],
	"firebird": ["plank", "stone", "roost"],
	"gryphon": ["void", "plank", "perch"],
	"wyvern": ["molten", "bridge", "raised", "crank", "stand"],
	"manticore": ["pit", "crumble", "burrow", "nest"],
	"chimera": ["closing", "pod", "lurk", "mantis", "whelp", "bramble"],
}
## Marks that stand in the way while walking (the test walks round them):
## the Chimera's thorn walls are cover that any blow cuts.
const BLOCKING := ["thorn"]

## What each stage's plaque says waits beyond its door (proving.gd draws it
## by the door, over the dark), and the stages' short names for the HUD's
## strip while on floor 6 (proving.gd strip).
static var SIGNS := {
	"gauntlet": "The tower's traps",
	"sentinel": "The champion",
	"shadow": "The guardian's shadow",
	"prize": "The prize",
	"stair": "The way up",
}
static var STRIP := {
	"title": "The Proving",
	"ante": "Doors", "gauntlet": "Traps", "sentinel": "Champion", "shadow": "Shadow", "prize": "Prize", "stair": "Stair",
}

static var ROOMS := {
	# --- the Kraken: flooded halls, posts and lanterns, shallows on the tide ------------------
	"kraken": {
		"ante": {"name": "The Flooded Antechamber", "tide": "marked", "grid": [
			"XX11XXXXX22XXX",
			"Xl..k.oo....lX",
			"X............X",
			"Xs...~~~~...sX",
			"X....~~~~....X",
			"Xn..........nX",
			"XX.l......l.XX",
		]},
		"gauntlet": {"name": "The Sluice Run", "tide": "dry", "grid": [
			"XXX......XXX",
			"Xt........tX",
			"X..........X",
			"Xo........oX",
			"X..........X",
			"X..........X",
			"Xo........oX",
			"X..........X",
			"X..........X",
			"Xo........oX",
			"Xn........nX",
			"XX11XXXXX22X",
		]},
		"sentinel": {"name": "The Shellback's Hold", "tide": "marked", "grid": [
			"XX.........XX",
			"X...........X",
			"X.b.......b.X",
			"X...tt.tt...X",
			"X............",
			"X..l.....l...",
			"X............",
			"X...tt.tt...X",
			"X.b.......b.X",
			"X...........X",
			"XXX.......XXX",
		]},
		"shadow": {"name": "The Drowned Arena", "tide": "marked", "grid": [
			"XXX........XXX",
			"XX.l......l.XX",
			"X.....~~.....X",
			"X...~~~~~~...X",
			"...~~....~~..X",
			"..~~......~~.X",
			"..~~......~~.X",
			"X..~~....~~..X",
			"X...~~~~~~...X",
			"X.....~~.....X",
			"XX.l......l.XX",
			"XXXX......XXXX",
		]},
		"prize": {"name": "The Pearl Reliquary", "tide": "dry", "grid": [
			"XXX....XXX",
			"X.l....l.X",
			"X........X",
			"X.o.*..o.X",
			"X.c....c.X",
			"X........X",
			"X.s....s.X",
			"XXX....XXX",
		]},
		"stair": {"name": "The Tide Stair", "tide": "dry", "grid": [
			"XXXX....X..X",
			"Xl.........X",
			"X.o......o.X",
			"X..........X",
			"X.k......k.X",
			"X..........X",
			"XX.n....n.XX",
		]},
	},
	# --- the Firebird: islands over the abyss, braziers that burn and light -----------------
	"firebird": {
		"ante": {"name": "The Ember Antechamber", "grid": [
			"XXX11XXXX22XXX",
			"XXb..b..b..bXX",
			"X............X",
			"X.a...yy...a.X",
			"X....e..e....X",
			"XX..........XX",
			"XXX.f....f.XXX",
		]},
		"gauntlet": {"name": "The Cinderfall Run", "grid": [
			"XXXX....XXXX",
			"XXk......kXX",
			"X..........X",
			"X.u......u.X",
			"X..........X",
			"X..........X",
			"X.v......v.X",
			"X..........X",
			"X..........X",
			"X.u......u.X",
			"Xa........aX",
			"XXX11XXXX22X",
		]},
		"sentinel": {"name": "The Wisp's Colonnade", "grid": [
			"XXX.......XXX",
			"XX..b...b..XX",
			"X...........X",
			"X..o..k..o..X",
			"X.....k......",
			"X.k.......k..",
			"X.....k......",
			"X..o..k..o..X",
			"X...........X",
			"XX..e...e..XX",
			"XXXX.....XXXX",
		]},
		"shadow": {"name": "The Ring of Fire", "storm": false, "grid": [
			"XXXX......XXXX",
			"XXb........bXX",
			"X.....aa.....X",
			"X..e......e..X",
			"..............",
			"...f......f..X",
			"............XX",
			"X..e......e..X",
			"X.....aa.....X",
			"XXb........bXX",
			"XXX........XXX",
			"XXXXX....XXXXX",
		]},
		"prize": {"name": "The Nest Reliquary", "grid": [
			"XXX....XXX",
			"XXb....bXX",
			"X........X",
			"X.n.*..n.X",
			"X........X",
			"X.u....u.X",
			"XX......XX",
			"XXX....XXX",
		]},
		"stair": {"name": "The Brazier Stair", "grid": [
			"XXXX....X..X",
			"Xb.........X",
			"X.y......y.X",
			"X..........X",
			"X.e......e.X",
			"XX........XX",
			"XXX......XXX",
		]},
	},
	# --- the Gryphon: balconies in the wind, banners that show the next gust ----------------
	"gryphon": {
		"ante": {"name": "The High Antechamber", "grid": [
			"XXX11XXXXX22XX",
			"Xb...g..g...bX",
			"X............X",
			"Xr..........rX",
			"X....s..s....X",
			"X..f......f..X",
			"XX..........XX",
		]},
		"gauntlet": {"name": "The Gale Run", "grid": [
			"XXXX....XXXX",
			"Xb........bX",
			"X..........X",
			"X..........X",
			"Xc........cX",
			"X..........X",
			"X..........X",
			"Xc........cX",
			"X..........X",
			"X..........X",
			"Xf........fX",
			"XX11XXXXX22X",
		]},
		"sentinel": {"name": "The Thunder Court", "grid": [
			"XXX.......XXX",
			"X...........X",
			"X.g.......g.X",
			"X...rr.rr...X",
			"X............",
			"X.b.......b..",
			"X............",
			"X...rr.rr...X",
			"X.g.......g.X",
			"X...........X",
			"XXX.......XXX",
		]},
		"shadow": {"name": "The Open Sky", "grid": [
			"XXX........XXX",
			"XXb........bXX",
			"X............X",
			"X...s....s...X",
			"......ff.....X",
			"..c........c.X",
			"............XX",
			"X...s....s...X",
			"X......e.....X",
			"XXb........bXX",
			"XXX........XXX",
			"XXXX......XXXX",
		]},
		"prize": {"name": "The Aerie Reliquary", "grid": [
			"XXX....XXX",
			"X.b....b.X",
			"X........X",
			"X.g.*..g.X",
			"X........X",
			"X.n....n.X",
			"X........X",
			"XXX....XXX",
		]},
		"stair": {"name": "The Wind Stair", "grid": [
			"XXXX....X..X",
			"Xc.........X",
			"X.b......b.X",
			"X..........X",
			"X.f......f.X",
			"X..........X",
			"XXX......XXX",
		]},
	},
	# --- the Wyvern: the forge, furnaces that breathe, barrels to quench them ---------------
	"wyvern": {
		"ante": {"name": "The Forge Antechamber", "grid": [
			"XX11XXXXX22XXX",
			"X....a..a....X",
			"X.f........f.X",
			"X............X",
			"X..r......r..X",
			"X..r..ss..r..X",
			"XX..........XX",
		]},
		"gauntlet": {"name": "The Furnace Run", "grid": [
			"XXX......XXX",
			"Xi........iX",
			"X..........X",
			"Xn........nX",
			"X..........X",
			"X..........X",
			"Xq........qX",
			"X..........X",
			"X..........X",
			"Xn........nX",
			"Xe........eX",
			"XX11XXXXX22X",
		]},
		"sentinel": {"name": "The Smith's Floor", "grid": [
			"XXX.......XXX",
			"X.F.u...u.F.X",
			"X...........X",
			"X..a.....a..X",
			"X....nnn.....",
			"X............",
			"X....nnn.....",
			"X..a.....a..X",
			"X...........X",
			"X.j.......j.X",
			"XXX.......XXX",
		]},
		"shadow": {"name": "The Great Hearth", "grid": [
			"XXX........XXX",
			"XF.u......u.FX",
			"X............X",
			"X..e......e..X",
			"......dd.....X",
			"...s......s..X",
			"............XX",
			"X..e......e..X",
			"X.....dd.....X",
			"Xi..........iX",
			"XXX........XXX",
			"XXXX......XXXX",
		]},
		"prize": {"name": "The Ingot Reliquary", "grid": [
			"XXX....XXX",
			"X.i....i.X",
			"X........X",
			"X.a.*..a.X",
			"X........X",
			"X.d....d.X",
			"X........X",
			"XXX....XXX",
		]},
		"stair": {"name": "The Bellows Stair", "grid": [
			"XXXX....X..X",
			"Xf.........X",
			"X.i......i.X",
			"X..........X",
			"X.r......r.X",
			"X.r......r.X",
			"XXX......XXX",
		]},
	},
	# --- the Manticore: sandstone in sun and shade ------------------------------------------
	"manticore": {
		"ante": {"name": "The Sun Antechamber", "grid": [
			"XXX11XXXX22XXX",
			"Xcc..cccc..ccX",
			"X.i........i.X",
			"X.....gg.....X",
			"X....rrrr....X",
			"X.T........T.X",
			"XX..........XX",
		]},
		"gauntlet": {"name": "The Pocked Run", "grid": [
			"XXX......XXX",
			"Xu........uX",
			"X..........X",
			"Xi........iX",
			"X..........X",
			"X..........X",
			"Xi........iX",
			"X..........X",
			"X..........X",
			"Xi........iX",
			"Xe........eX",
			"XXX11XXXX22X",
		]},
		"sentinel": {"name": "The Ram's Colonnade", "sun": true, "grid": [
			"XXX.......XXX",
			"Xcccccccccc.X",
			"X.i..i.i..i.X",
			"X...........X",
			"X...O...O....",
			"X.....f......",
			"X...O...O....",
			"X...........X",
			"X.i..i.i..i.X",
			"Xcccccccccc.X",
			"XXX.......XXX",
		]},
		"shadow": {"name": "The Sunken Court", "sun": true, "grid": [
			"XXX........XXX",
			"XS.aaaaaaaa.SX",
			"X............X",
			"X..g......g..X",
			"......yy.....X",
			"....yyyyyy...X",
			"......yy....XX",
			"X..g......g..X",
			"X............X",
			"XT..........TX",
			"XXX........XXX",
			"XXXX......XXXX",
		]},
		"prize": {"name": "The Reliquary of Dust", "grid": [
			"XXX....XXX",
			"X.S....S.X",
			"X.aaaaaa.X",
			"X.u.*..u.X",
			"X........X",
			"X.g....g.X",
			"X........X",
			"XXX....XXX",
		]},
		"stair": {"name": "The Obelisk Stair", "grid": [
			"XXXX....X..X",
			"XD.........X",
			"X.O......O.X",
			"X..........X",
			"X.r......r.X",
			"X..........X",
			"XXX......XXX",
		]},
	},
	# --- the Chimera: grown caves, glowworms, thorn walls any blow cuts ---------------------
	"chimera": {
		"ante": {"name": "The Root Antechamber", "grid": [
			"XX11XXXXX22XXX",
			"Xy..f.AA....yX",
			"X............X",
			"X.U........U.X",
			"X....cccc....X",
			"X..v......v..X",
			"XX..........XX",
		]},
		"gauntlet": {"name": "The Bramble Run", "grid": [
			"XXX......XXX",
			"XT........TX",
			"X..........X",
			"Xl........lX",
			"X..........X",
			"X..........X",
			"XI........IX",
			"X..........X",
			"X..........X",
			"Xl........lX",
			"Xf........fX",
			"XX11XXXXX22X",
		]},
		"sentinel": {"name": "The Thornyard", "grid": [
			"XXX.......XXX",
			"X.y.......y.X",
			"X...........X",
			"X..ttt.ttt..X",
			"X............",
			"X.U...T...U..",
			"X............",
			"X..ttt.ttt..X",
			"X...........X",
			"X.e.......e.X",
			"XXX.......XXX",
		]},
		"shadow": {"name": "The Hollow Glade", "grid": [
			"XXX........XXX",
			"XXT.y....y.TXX",
			"X............X",
			"X..f......f..X",
			"......cc.....X",
			"...v......v..X",
			"............XX",
			"X..f......f..X",
			"X.....cc.....X",
			"XXI.y....y.IXX",
			"XXX........XXX",
			"XXXX......XXXX",
		]},
		"prize": {"name": "The Seed Reliquary", "grid": [
			"XXX....XXX",
			"X.y....y.X",
			"X........X",
			"X.S.*..S.X",
			"X..c..c..X",
			"X........X",
			"X.f....f.X",
			"XXX....XXX",
		]},
		"stair": {"name": "The Root Stair", "grid": [
			"XXXX....X..X",
			"Xy.........X",
			"X.A......A.X",
			"X..........X",
			"X.f......f.X",
			"X.y......y.X",
			"XXX......XXX",
		]},
	},
}


## The room for `stage` in tower `tid` ({} if the tower has none: proving.gd
## lays its plain rooms then).
static func room(tid: String, stage: String) -> Dictionary:
	return ROOMS.get(tid, {}).get(stage, {})


## Whether tower `tid` has all six stages hand-built.
static func has_tower(tid: String, stages: Array) -> bool:
	return stages.all(func(st): return not room(tid, String(st)).is_empty())


## The tower's set of hand-built rooms (its LEGEND), or null.
static func set_for(tid: String) -> Script:
	return SHELL_KINDS.set_of(Styles.for_tower(tid))


## A stage's map ready for the floor: {rows (as the planner sees them,
## rooms.gd prepare'd), size, marks: mark -> [local tiles]}, read with the
## tower's set's LEGEND and OWN (tower_rooms.gd design, unflipped).
static func design(tid: String, def: Dictionary) -> Dictionary:
	var set := set_for(tid)
	var legend: Dictionary = OWN.duplicate()
	if set != null:
		legend.merge(set.LEGEND)
	var shared: Dictionary = SHELL_KINDS.SHARED
	var rows: Array = []
	var marks := {}
	var raw: Array = def["grid"]
	for y in raw.size():
		var row := ""
		var line := String(raw[y])
		for x in line.length():
			var ch := line[x]
			var rule: Array = legend.get(ch, shared.get(ch, []))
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


## The tower set's own keys a Proving room may carry for its floor script
## (the Kraken's "tide", the Firebird's "storm", the Manticore's "sun").
static func keep_keys(tid: String) -> Array:
	var set := set_for(tid)
	return [] if set == null else SHELL_KINDS.keep_keys(set)
