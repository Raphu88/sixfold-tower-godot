extends Node2D
## The Proving: floor 6 of every tower (towers.gd PROVING), where the tower
## takes the climber's measure and shows what it is about. It has its own
## fixed order of rooms (not the room planner), one after another, each
## HAND-BUILT for its tower (scripts/world/towers/proving_rooms.gd: 6 towers x 6
## stages, in the tower's own look, dressed by its floor script):
##   the ANTECHAMBER, where you start, with two doors north: the Proving,
##     and the Lethal Proving (sealed until you have won the Proving in this
##     tower once; lean on it to go in, knowing that dying there ends the climb);
##   the GAUNTLET, the tower's own trap room (towers.gd "gauntlet"), which
##     shuts behind you; it can always be crossed by timing (traps.gd's
##     protection pass: no tile on the way is never safe);
##   the SENTINEL'S HALL: a champion of the tower's sentinel (towers.gd
##     "sentinel", crowned as enemy.gd's champions are) and its adds; the
##     doors shut until they fall;
##   the BEAST'S SHADOW: a weakened echo of the tower's beast, drawn as a
##     shade; the doors shut until it falls;
##   the RELIQUARY, sealed until the shadow falls: a pedestal offers a choice
##     of three relics (rings and amulets), never shown before you win;
##   and the stair.
## Each stage's door bears a sigil of what waits behind it, never the reward,
## and a plaque beside it says so plainly (proving_rooms.gd SIGNS); while on
## floor 6 a slim strip on the HUD shows the stages in order, the one you're
## in lit (strip_chip), and the Entity says a line the first time you enter
## each stage (entity.gd TIPS "proving_<stage>").
##
## LOSING the ordinary Proving isn't death: when the climber's health would
## reach 0, the tower has taken their measure, and they choose (cards: keys,
## a pad or a tap): CLIMB AGAIN (cast down to a fresh floor 5, losing part
## of their unbanked essence and carrying a lingering wound, less max health,
## for the next floors, then climb back and face floor 6 again) or LEAVE THE
## TOWER at a cost they choose (LEAVE): half their unbanked essence, or one
## thing they carry (a belt item, a piece in the pack or one they wear; not
## an heirloom or the basic sword and bow, which would come back anyway).
## Leaving ends the climb as a survived one (what's worn and carried comes
## home, as with a recall scroll, less what was given up); the essence kept
## is banked as at a stair (main.gd bank_stair: marks refill and deepen, and
## a ready part may take its new mark). Only the Lethal Proving, chosen
## knowingly, ends the climb in death; the first climb has no cast-down.
##
## LATER CLIMBS raise the stakes: every win in a tower (profile.provings)
## raises its Proving's tier (to MAX_TIER): a faster, denser gauntlet, a
## tougher sentinel, a stronger shadow and a better prize. The Lethal Proving
## is LETHAL_STEP tiers above. (Elsewhere difficulty rises only with the floor.)
##
## Every word and number is here (and each tower's picks in towers.gd), so
## it's easy to rename: "the Proving" itself is a placeholder name.

const UI := preload("res://scripts/ui/ui.gd")
const Floors := preload("res://scripts/world/floors.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Traps := preload("res://scripts/world/traps.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const EnemyScript := preload("res://scripts/combat/enemy.gd")
const ProvingRooms := preload("res://scripts/world/towers/proving_rooms.gd")
const TowerRooms := preload("res://scripts/world/tower_rooms.gd")
const Styles := preload("res://scripts/world/floor_styles.gd")
const Train := preload("res://scripts/train/train.gd")
const BasicGift := preload("res://scripts/items/basic_gift.gd")

## Everything the Proving says.
static var TEXT := {
	"arrive": "Two doors. One forgives, one does not.",
	"arrive_first": "Two doors. The second will open once you have proven yourself here.",
	"harder": "It remembers you. It asks more this time.",
	"door_ordinary": "THE PROVING",
	# (Under each door: two short lines, what losing means, then what waits; the
	# first climb has no cast-down, so its door says a loss is a fall.)
	"door_ordinary_sub": ["Lose: back down to floor %d"],
	"door_first_sub": ["Lose, and you fall"],
	"door_lethal": "THE LETHAL PROVING",
	"door_lethal_sub": ["Die here and the climb ends"],
	"door_sealed_sub": ["Sealed until you have won", "the Proving in this tower"],
	"chose_title": "THE PROVING",
	"chose": "Cross the gauntlet. Best the sentinel. Face the beast's shadow.",
	"chose_safe": "Lose, and the tower only casts you down.",
	"lethal_title": "THE LETHAL PROVING",
	"lethal_ask": "Harder, for a greater prize. Die beyond this door and your climb ends.",
	"lethal_lean": "Lean on the door to go in.",
	"lethal_chose": "There is no mercy past this door.",
	"sealed_title": "SEALED",
	"sealed": "This door opens once you have won the Proving in this tower.",
	"shut_title": "THE OTHER WAY IS SHUT",
	"shut": "You have chosen your door.",
	"prize_sealed_title": "SEALED",
	"prize_sealed": "It opens when the beast's shadow falls.",
	"gauntlet_title": "THE GAUNTLET",
	"gauntlet": "The way behind you shuts. The tower's own traps: time every step.",
	"sentinel_title": "THE SENTINEL",
	"sentinel": "The tower's champion stands in your way.",
	"sentinel_down_title": "THE SENTINEL FALLS",
	"sentinel_down": "The way on opens. Something waits beyond it.",
	"shadow_title": "THE BEAST'S SHADOW",
	"shadow": "An echo of %s. Only an echo.",
	"shadow_bar": "Shadow of %s",
	"won_title": "PROVEN",
	"won": "The tower has seen enough. Claim your prize; the stair is open.",
	# The win's gift to the mark you used most (main.gd proving_raise; profile.gd PROVING_GROWTH).
	"gift": "The tower has taken your measure: %s grows (+%d)",
	"gift_step": "The tower has taken your measure: %s grows to step %d",
	"gift_faint": "The tower has taken your measure: your faint %s mark strengthens",
	"prize_title": "THE PROVING'S PRIZE",
	"prize_sub": "Choose one to take.",
	"crystal": "The sentinel leaves %s",
	"measure_title": "THE TOWER HAS TAKEN YOUR MEASURE",
	"measure": "Not yet. Down you go.",
	"cast_title": "CAST DOWN",
	"cast": "Floor %d. %d%% of your unbanked essence stays behind: you carry %d.",
	"cast_none": "Floor %d. Climb, and face the Proving again.",
	"wound": "A wound lingers: %d%% less health until floor %d.",
	"wound_closes": "Your wound closes",
	"wound_tag": "wounded",
	# Cast down: the choice (proving.gd offer_choice), then the cost of leaving.
	"choice_title": "THE TOWER HAS TAKEN YOUR MEASURE",
	"choice": "Climb again from floor %d, or leave the tower now.",
	"climb_name": "Climb again",
	"climb_desc": "Down to floor %d. %d%% of your unbanked essence stays behind, and a wound lingers until floor %d. Then face the Proving again.",
	"climb_note": "the climb goes on",
	"leave_name": "Leave the tower",
	"leave_desc": "The climb ends here, and you live. What you wear and carry comes home, as with a recall scroll. It costs you one thing: you choose what.",
	"leave_note": "the climb ends",
	"cost_title": "WHAT DO YOU LEAVE BEHIND?",
	"cost": "The tower keeps one thing. What you keep is banked as at a stair.",
	"cost_essence_name": "Half your essence",
	"cost_essence_desc": "Give up half your unbanked essence: %d of %d. The rest is banked as at a stair.",
	"cost_essence_low": "You carry too little essence to pay with it. Give up one thing you carry instead.",
	"cost_free_name": "Leave freely",
	"cost_free_desc": "You carry too little essence to pay with it, and nothing the tower would take. Leaving costs you nothing.",
	"cost_thing_name": "One thing you carry",
	"cost_thing_desc": "Give up one item from your belt, or one piece from your pack or that you wear. You pick it next. Your essence is banked as at a stair.",
	"cost_thing_none": "You carry nothing the tower would take.",
	"back_name": "Back",
	"back_desc": "Choose again.",
	"give_title": "GIVE UP ONE THING",
	"give": "Pick the one thing the tower keeps. Everything else comes home.",
	"give_item": "Give up one %s. The rest of your belt comes home.",
	"give_pack": "Give up this piece from your pack.",
	"give_worn": "Give up this piece you wear.",
	"give_note_worn": "worn",
	"give_note_pack": "in your pack",
	"give_note_belt": "you carry %d",
	"more_name": "More",
	"more_desc": "The next things you carry.",
	"left_title": "YOU LEAVE THE TOWER",
	"left_sub": "%s watches you go. The climb ends, and you live.",
	"left_essence": "You leave behind %d unbanked essence",
	"left_free": "You leave behind nothing: you carried nothing the tower would take",
	"left_thing": "You leave behind your %s",
	# The plaques' first line on the antechamber's doors.
	"beyond": "Beyond: %s",
}



## The stages, in order (each joined to the one before by a corridor), in
## tiles on the floor's grid (cells of Floors.CELL_TILES): each stage's cell,
## role and theme. A tower with its six hand-built rooms (proving_rooms.gd)
## places them in these cells (_place_hand); "pos", "size" and "shape" lay
## plain rooms for a tower without. The gauntlet takes the tower's own trap
## theme.
const LAYOUT := [
	{"stage": "ante", "role": "entrance", "theme": "proving_ante", "cell": Vector2i(0, 2), "pos": Vector2i(1, 30), "size": Vector2i(14, 7), "shape": "rect"},
	{"stage": "gauntlet", "role": "gauntlet", "theme": "", "cell": Vector2i(0, 1), "pos": Vector2i(3, 16), "size": Vector2i(11, 12), "shape": "rect"},
	{"stage": "sentinel", "role": "sentinel", "theme": "proving_sentinel", "cell": Vector2i(0, 0), "pos": Vector2i(1, 2), "size": Vector2i(13, 11), "shape": "pillars"},
	{"stage": "shadow", "role": "shadow", "theme": "proving_shadow", "cell": Vector2i(1, 0), "pos": Vector2i(17, 1), "size": Vector2i(14, 12), "shape": "round"},
	{"stage": "prize", "role": "prize", "theme": "proving_prize", "cell": Vector2i(1, 1), "pos": Vector2i(20, 17), "size": Vector2i(10, 7), "shape": "rect"},
	{"stage": "stair", "role": "stair", "theme": "proving_stair", "cell": Vector2i(1, 2), "pos": Vector2i(18, 30), "size": Vector2i(12, 8), "shape": "rect"},
]
## Where the antechamber's two corridors meet the gauntlet's south wall
## (tiles along it from its west end): the Proving's door, then the Lethal one.
const DOOR_AT := [1, 8]
## How many times the hand-built rooms are placed afresh before the plain
## rooms are laid instead (never needed: tests/parts/proving_rooms.gd).
const PLACE_TRIES := 40

## The tiers. 0 the first time in a tower; every win there raises it, up to
## MAX_TIER; the Lethal Proving is LETHAL_STEP above.
##   trap_floor   the gauntlet is laid as a trap room of this floor (traps.gd)
##   sentinel_hp  the champion's health, times a champion's own (enemy.gd)
##   adds         how many of the sentinel's adds come with it
##   shadow_hp    the shadow's health, as a share of its beast's on the summit
##   shadow_dmg   its blows, as a share of the beast's on the summit
##   rarity, rank the prize relics' rarity and tempering (gear.gd)
##   storied      how many of the three are Storied pieces (rings and amulets)
##   crystal      the sentinel's crystal, as a share of a vault crystal (secret_doorways.gd)
const TIERS := [
	{"trap_floor": 6, "sentinel_hp": 1.0, "adds": 2, "shadow_hp": 0.38, "shadow_dmg": 0.75, "rarity": "rare", "rank": 0, "storied": 0, "crystal": 0.5},
	{"trap_floor": 8, "sentinel_hp": 1.15, "adds": 2, "shadow_hp": 0.45, "shadow_dmg": 0.8, "rarity": "rare", "rank": 1, "storied": 0, "crystal": 0.6},
	{"trap_floor": 10, "sentinel_hp": 1.3, "adds": 3, "shadow_hp": 0.54, "shadow_dmg": 0.85, "rarity": "rare", "rank": 1, "storied": 1, "crystal": 0.7},
	{"trap_floor": 11, "sentinel_hp": 1.45, "adds": 3, "shadow_hp": 0.62, "shadow_dmg": 0.9, "rarity": "rare", "rank": 2, "storied": 1, "crystal": 0.8},
	{"trap_floor": 12, "sentinel_hp": 1.7, "adds": 4, "shadow_hp": 0.75, "shadow_dmg": 1.0, "rarity": "rare", "rank": 3, "storied": 2, "crystal": 1.0},
]
const MAX_TIER := 3
const LETHAL_STEP := 1
## Losing the ordinary Proving: down to this floor, keeping this share of
## the unbanked essence, with this much health; the wound takes this share
## of max health until you have climbed this many stairs (from floor 5:
## until you reach floor 7).
static var CAST_DOWN := {"to": 5, "keep": 0.5, "health": 0.5, "wound": 0.25, "wound_stairs": 2, "pause": 1.6}
## Leaving the tower when cast down instead: the share of the unbanked
## essence (and the core essence carried) given up, if that is the cost
## chosen; the least unbanked essence that can pay it (under it, one thing
## carried pays; with nothing to give either, leaving is free); how many
## things show on a card screen at once (the rest behind "More").
static var LEAVE := {"essence": 0.5, "min": 12, "page": 4}
## The prize: this many cards; how close you walk to the pedestal.
static var PRIZE := {"choices": 3, "reach": 30.0}
## How long you lean on the Lethal door before it opens (seconds); how
## close you must be inside a room before its stage begins (px in from its edge).
const LEAN := 1.2
const INSIDE := 34.0
const GOLD := Color(1.0, 0.82, 0.4)
const LETHAL_RED := Color(0.95, 0.22, 0.18)
const SHADE := Color(0.62, 0.52, 0.95)

var main
## Off in tests unless a test turns it on (floor 6 is then a planned floor).
var enabled := not Engine.has_meta("sixfold_test")
var on := false  # this floor is the Proving
var plan := {}
var rooms := {}  # stage -> room index
var mode := ""  # "" (not chosen yet), "ordinary" or "lethal"
var tier := 0
var stage := "ante"  # ante, gauntlet, sentinel, shadow, won
var sealed := {}  # stage -> true once its doors have shut
var mobs: Array = []  # the sentinel's fight (champion first)
var sentinel = null
var shadow = null
var prize := {}  # {pos, state: sealed, ready or taken}
var lean_t := 0.0
var lean_frame := -1
var said_t := 0.0  # a door's words aren't repeated until this runs out
var casting := false  # being cast down
var won_climb := false  # won on this climb (the room is new for every climb)
var lethal_only := false  # back on floor 6 after a win this climb, the Lethal Proving chosen (climb_shape.gd)
var wound := 0.0  # the lingering wound (a share of max health)
var wound_stairs := 0  # stairs left before it closes
var lights: Array = []
var labels: Node2D  # the doors' words and the stages' plaques, over the darkness
var here := "ante"  # the stage whose room you're in (or were last in): the HUD's strip
var reached := {}  # stage -> true once you've stood in its room this floor
var give_page := 0  # the page of things shown when choosing what to give up


func _ready() -> void:
	z_index = -3  # on the floor (the pedestal), under everyone
	labels = Node2D.new()
	labels.z_as_relative = false
	labels.z_index = 45
	labels.draw.connect(_draw_labels)
	add_child(labels)


# --- the plan ----------------------------------------------------------------------

## Is floor `n` the Proving on this climb? (On the first climb it follows
## the Regard on floor 3 and the guardian's exit on its own floor. Once won, a fall back to floor 6 finds an ordinary
## floor there, unless the Lethal Proving is chosen: climb_shape.gd.)
func due(n: int) -> bool:
	return enabled and main != null and (not won_climb or lethal_only) and n == int(Towers.PROVING["floor"])


## The Proving's floor plan for `tower` (towers.gd data), in the form
## Floors.build gives (main.gd builds it the same way), plus "proving" and
## the Proving's own keys. A tower with its six hand-built rooms
## (proving_rooms.gd) gets them, dressed by its own floor script; else plain
## rooms (LAYOUT). {} if it wouldn't join up (it always does).
static func build_plan(tower: Dictionary) -> Dictionary:
	var C: float = Floors.CELL
	var tid := String(tower.get("beast_kind", ""))
	var stages: Array = LAYOUT.map(func(L): return String(L["stage"]))
	var designs: Array = []
	var at: Array = DOOR_AT.duplicate()
	var places: Array = []
	if ProvingRooms.has_tower(tid, stages):
		for st in stages:
			designs.append(ProvingRooms.design(tid, ProvingRooms.room(tid, st)))
		places = _place_hand(designs)
		if not places.is_empty():
			at = [_mark_x(designs[1], "door_proving"), _mark_x(designs[1], "door_lethal")]
	var hand := not places.is_empty()
	var infos: Array = []
	var themes: Array = []
	for i in LAYOUT.size():
		var L: Dictionary = LAYOUT[i]
		var st: String = L["stage"]
		var theme: String = L["theme"] if L["theme"] != "" else String(tower.get("gauntlet", "spikes"))
		var info := {"id": "proving_" + st, "prefab": false, "rows": Rooms.prepare(Rooms.carve(L["shape"], L["size"])),
			"size": L["size"], "shape": L["shape"], "role": L["role"], "cell": L["cell"], "pos": L["pos"], "parent": i - 1, "theme": theme}
		if hand:
			var d: Dictionary = designs[i]
			var pos: Vector2i = places[i]
			var def: Dictionary = ProvingRooms.room(tid, st)
			info["prefab"] = true
			info["rows"] = d["rows"].duplicate()
			info["size"] = d["size"]
			info["shape"] = "hand"
			info["hand"] = "proving_" + st
			info["slot"] = st
			info["pos"] = pos
			var marks := {}
			for m in d["marks"]:
				marks[m] = d["marks"][m].map(func(t): return pos + t)
			info["marks"] = marks
			for k in ProvingRooms.keep_keys(tid):
				if def.has(k):
					info[k] = def[k]  # (the tower's own keys, for its floor script: its set's KEEP)
		if i == 1:
			info["link"] = _choice_link(infos[0], info, at[0])
		elif i > 1:
			var link := Floors._link(infos[i - 1], info)
			if link.is_empty():
				return {}
			info["link"] = link
		infos.append(info)
		themes.append(theme)
	# (No chasms here: a fall would be a way out. No puzzle, no pocket.)
	var calm := tower.duplicate()
	calm["chasms"] = false
	var p := Floors._build(infos, themes, int(Towers.PROVING["floor"]), calm, {}, [], [])
	# The second corridor from the antechamber: the Lethal Proving's.
	var lethal := _choice_link(infos[0], infos[1], at[1])
	var cr: Rect2i = lethal["corridor"]
	var lr := Rect2(Floors.ORIGIN + Vector2(cr.position) * C, Vector2(cr.size) * C)
	lethal["rect"] = lr
	p["walk"].append(lr)
	p["corridors"].append(lr)
	p["posts"] = Floors.doorways(p["rooms"], p["corridors"])
	var ordinary: Dictionary = infos[1]["link"]
	var gates: Array = []  # the gauntlet's end of both corridors
	var doors: Array = []
	for k in 2:
		var link: Dictionary = ordinary if k == 0 else lethal
		var c: Rect2i = link["corridor"]
		var near: Array = [Vector2i(c.position.x, c.end.y - 1), Vector2i(c.position.x + 1, c.end.y - 1)]  # the antechamber's end
		gates.append(link["door"].duplicate())
		doors.append({"tiles": near, "horiz": true, "out": Vector2.DOWN, "room": 1, "style": "proving" if k == 0 else "lethal", "lock": "proving" if k == 0 else "lethal", "lock_id": 0})
		for t in near + link["door"]:
			p["doorways"].append(Rect2(Floors.ORIGIN + Vector2(t) * C, Vector2(C, C)))
	p["room_info"][0]["gates"].append(near_of(lethal))
	p["room_info"][1]["gates"].append(lethal["door"].duplicate())
	# Each stage's door bears its sigil (a sealed reliquary until the shadow falls).
	var styles := {2: "crown", 3: "shade", 4: "plank"}
	for i in styles:
		var link: Dictionary = infos[i]["link"]
		var d := {"tiles": link["door"].duplicate(), "horiz": link["horiz"], "out": link["out"], "room": i, "style": styles[i]}
		if i == 4:
			d["lock"] = "proving_prize"
			d["lock_id"] = 0
		doors.append(d)
	p["doors"] = doors
	p["locks"] = []
	p["monsters"] = []  # (the stages bring their own)
	p["hazard_rooms"] = []  # (the gauntlet's traps are laid when a door is chosen)
	p["safe_rooms"] = []
	p["wet_rooms"] = [p["room_info"][2]["rect"], p["room_info"][3]["rect"]]
	for i in p["room_info"].size():
		if i != 1:
			p["safe_rooms"].append(p["room_info"][i]["rect"])
	p["proving"] = true
	p["proving_hand"] = hand
	p["gauntlet_gates"] = gates
	p["prize"] = p["room_info"][4]["rect"].get_center()
	if hand and not infos[4]["marks"].get("pedestal", []).is_empty():
		p["prize"] = Floors.ORIGIN + (Vector2(infos[4]["marks"]["pedestal"][0]) + Vector2(0.5, 0.5)) * C
	p["stages"] = {}
	for i in LAYOUT.size():
		p["stages"][LAYOUT[i]["stage"]] = i
	# The plaques: beside each stage's door, on the side you come from,
	# what waits beyond (proving_rooms.gd SIGNS; the gauntlet's is under the
	# antechamber's doors' words).
	var signs: Array = []
	for i in range(2, LAYOUT.size()):
		var link: Dictionary = infos[i]["link"]
		var mid: Vector2 = (Vector2(link["door"][0]) + Vector2(link["door"][1])) * 0.5 + Vector2(0.5, 0.5)
		var out: Vector2 = link["out"]
		var side := Vector2.RIGHT if bool(link["horiz"]) else Vector2.UP  # (beside the way in, on the wall: never over the path)
		signs.append({"stage": stages[i], "pos": Floors.ORIGIN + mid * C + out * C * 0.6 + side * C * (2.7 if bool(link["horiz"]) else 1.9), "horiz": bool(link["horiz"])})
	p["signs"] = signs
	p["names"] = {}
	if hand:
		for st in stages:
			p["names"][st] = String(ProvingRooms.room(tid, st).get("name", ""))
	# The tower's own floor over the rooms (its water, braziers, banners,
	# forge, sun and shade, thorns: towers/<tower>_floor.gd shape_plan), told
	# it is the Proving (no random gaps, storms, thickets or ways down; every
	# room is hand-built, so nothing random is laid in them).
	var own: Script = Styles.module_for(tid) if hand else null
	if own != null:
		var links: Array = Floors._links(infos)
		links.append({"c": 1, "p": 0, "link": lethal})
		own.shape_plan(p, infos, links, int(Towers.PROVING["floor"]), calm)
		p["monsters"] = []
		p["chests"] = []
		p["proving"] = true
	return p


## Where the hand-built rooms go (each stage's position in tiles, in its
## LAYOUT cell): the antechamber anywhere in its cell, the gauntlet over it
## with both doorways in line ("1" and "2" in the antechamber's top row and
## the gauntlet's bottom row: corridors of 2 or 3 tiles), then each room
## joined to the one before where their doorways line up (tower_rooms.gd
## _spots), only where the next can still be joined. [] if none was found.
static func _place_hand(designs: Array) -> Array:
	var opts: Array = []
	for i in designs.size():
		var o: Dictionary = designs[i].duplicate()
		o["id"] = ""
		opts.append(TowerRooms._with_slots(o, String(LAYOUT[i]["role"]) == "stair"))
	var ct: Vector2i = Floors.CELL_TILES
	var a1: int = _mark_x(designs[0], "door_proving")
	var g1: int = _mark_x(designs[1], "door_proving")
	if a1 < 0 or g1 < 0:
		return []
	var gsz: Vector2i = designs[1]["size"]
	var gcell: Vector2i = LAYOUT[1]["cell"]
	for attempt in PLACE_TRIES:
		var ante_spots: Array = TowerRooms._spots(opts[0], {"cell": LAYOUT[0]["cell"]}, {}, [], 0, false)
		for p0 in ante_spots:
			var gx: int = p0.x + a1 - g1
			if gx < gcell.x * ct.x + 1 or gx > gcell.x * ct.x + ct.x - 1 - gsz.x:
				continue
			var gy: int = mini(gcell.y * ct.y + ct.y - 1 - gsz.y, p0.y - 2 - randi() % 2 - gsz.y)
			if gy < gcell.y * ct.y + 1 or p0.y - (gy + gsz.y) < 2:
				continue
			var out: Array = [p0, Vector2i(gx, gy)]
			var ok := true
			for i in range(2, designs.size()):
				var parent := {"pos": out[i - 1], "size": designs[i - 1]["size"], "cell": LAYOUT[i - 1]["cell"], "rows": designs[i - 1]["rows"], "role": LAYOUT[i - 1]["role"]}
				var me := {"cell": LAYOUT[i]["cell"], "role": LAYOUT[i]["role"]}
				var spots: Array = TowerRooms._spots(opts[i], me, parent, opts[i - 1]["slots"], 2, false)
				var found := false
				for sp in spots:
					var cand := {"pos": sp, "size": designs[i]["size"], "cell": LAYOUT[i]["cell"], "rows": designs[i]["rows"], "role": LAYOUT[i]["role"]}
					if i + 1 < designs.size() and not TowerRooms._can_join([opts[i + 1]], {"cell": LAYOUT[i + 1]["cell"]}, cand, opts[i]["slots"], 2):
						continue
					out.append(sp)
					found = true
					break
				if not found:
					ok = false
					break
			if ok:
				return out
	return []


## The westmost tile column of a mark in a stage's design (-1 if none).
static func _mark_x(d: Dictionary, mark: String) -> int:
	var tiles: Array = d.get("marks", {}).get(mark, [])
	if tiles.is_empty():
		return -1
	var x: int = tiles[0].x
	for t in tiles:
		x = mini(x, t.x)
	return x


## A corridor from the antechamber (south) up to the gauntlet's south wall,
## `at` tiles along it, in the form Floors._link gives.
static func _choice_link(ante: Dictionary, g: Dictionary, at: int) -> Dictionary:
	var gp: Vector2i = g["pos"]
	var gs: Vector2i = g["size"]
	var x := gp.x + at
	var y0 := gp.y + gs.y
	var ap: Vector2i = ante["pos"]
	return {"corridor": Rect2i(x, y0, 2, ap.y - y0), "door": [Vector2i(x, y0), Vector2i(x + 1, y0)], "horiz": true,
		"out": Vector2.DOWN, "side_p": 0, "side_c": 1}


## The antechamber's end of a choice corridor (its tiles).
static func near_of(link: Dictionary) -> Array:
	var c: Rect2i = link["corridor"]
	return [Vector2i(c.position.x, c.end.y - 1), Vector2i(c.position.x + 1, c.end.y - 1)]


## main.gd's plan for this floor.
func make_plan() -> Dictionary:
	return build_plan(main.tower_data())


# --- a new floor ------------------------------------------------------------------------

## Every new floor (main._start_floor, after it's built): the Proving sets
## itself up on its own floor and forgets itself elsewhere.
func setup(p: Dictionary) -> void:
	for id in lights:
		main.lighting.remove_light(id)
	lights.clear()
	on = p.get("proving", false)
	plan = p
	mode = ""
	stage = "ante"
	sealed = {}
	mobs = []
	sentinel = null
	shadow = null
	prize = {}
	lean_t = 0.0
	said_t = 0.0
	here = "ante"
	reached = {"ante": true}
	casting = false
	if not on:
		rooms = {}
		queue_redraw()
		labels.queue_redraw()
		return
	rooms = p["stages"]
	main.ward = true  # the stair opens when the shadow falls
	main.cleared = true  # (no gong: nothing was here to fight)
	var dv = main.door_view
	dv.lock_rooms.clear()  # (the stages shut their own doors)
	if not lethal_open():
		for d in dv.list:
			if d["lock"] == "lethal":
				d["lock"] = "lethal_sealed"
		dv.queue_redraw()
	if lethal_only:
		# (won already this climb: only the Lethal door opens)
		for d in dv.list:
			if d["lock"] == "proving":
				d["lock"] = "proving_shut"
		dv.queue_redraw()
	prize = {"pos": p["prize"], "state": "sealed"}
	# A little light on each door's words, and the shadow's room waits, faintly lit.
	for d in dv.list:
		if d["lock"] in ["proving", "lethal", "lethal_sealed"]:
			var col := GOLD if d["lock"] == "proving" else LETHAL_RED
			lights.append(main.lighting.add_light(d["rect"].get_center() + Vector2(0, 40), 90.0, col, 0.55 if d["lock"] != "lethal_sealed" else 0.3, 0.2))
	lights.append(main.lighting.add_light(main.room_info[rooms["shadow"]]["rect"].get_center(), 160.0, SHADE, 0.35, 0.1))
	queue_redraw()
	labels.queue_redraw()


## The banner on arriving at floor 6 by the stair (main.stairs.arrive): `lines`
## are the stair's own (rested, banked...).
func arrival_banner(lines: Array) -> Dictionary:
	var said: Array = ["Floor %d" % main.floor_num, Towers.PROVING["line"]]
	said.append(TEXT["arrive"] if lethal_open() else TEXT["arrive_first"])
	if ordinary_tier() > 0:
		said.append(TEXT["harder"])
	if lethal_open():
		main.tip("proving_lethal")
	# (words to read, on a plate; the stair's own lines go to the left feed)
	return {"title": String(Towers.PROVING["name"]).to_upper(), "lines": said + lines, "t": 4.5, "long": true, "show": said.size()}


## Wins in this tower, and what they make of this climb's Proving.
func wins() -> int:
	return main.profile.proving_wins(main.tower)


func lethal_open() -> bool:
	return wins() > 0


func ordinary_tier() -> int:
	return mini(wins(), MAX_TIER)


func tier_data() -> Dictionary:
	return TIERS[clampi(tier, 0, TIERS.size() - 1)]


# --- choosing a door ----------------------------------------------------------------------

## A locked door bumped (doors.gd): the Proving's own. True if it was one.
func bump(d: Dictionary) -> bool:
	if not on:
		return false
	match String(d["lock"]):
		"proving":
			choose("ordinary")
		"lethal":
			var f := Engine.get_process_frames()
			if f - lean_frame > 3:
				lean_t = 0.0
			lean_frame = f
			lean_t += get_process_delta_time()
			_say({"title": TEXT["lethal_title"], "lines": [TEXT["lethal_ask"], TEXT["lethal_lean"]], "t": 2.5}, "lethal")
			if lean_t >= LEAN:
				choose("lethal")
		"lethal_sealed":
			_say({"title": TEXT["sealed_title"], "lines": [TEXT["sealed"]], "t": 2.5}, "sealed")
		"proving_shut":
			_say({"title": TEXT["shut_title"], "lines": [TEXT["shut"]], "t": 2.0}, "shut")
		"proving_prize":
			_say({"title": TEXT["prize_sealed_title"], "lines": [TEXT["prize_sealed"]], "t": 2.0}, "prize")
		_:
			return false
	return true


## A banner for a door, not repeated every frame you lean on it.
func _say(b: Dictionary, key: String) -> void:
	if main.banner.get("door", "") == key:
		return
	b["door"] = key
	b["pri"] = 2  # (a door answering a push: said at once)
	main.banner = b
	main.sfx("hit_armor", 0.55, -6.0, 0.0)


## Takes the Proving (`m` "ordinary") or the Lethal Proving ("lethal"):
## the gauntlet's traps are laid for it, its door opens and the other bars.
func choose(m: String) -> void:
	if not on or mode != "":
		return
	if m == "lethal" and not lethal_open():
		return
	mode = m
	tier = ordinary_tier() + (LETHAL_STEP if m == "lethal" else 0)
	lay_gauntlet()
	var dv = main.door_view
	for d in dv.list:
		if d["lock"] in ["proving", "lethal", "lethal_sealed"]:
			var mine: bool = (d["lock"] == "proving") == (m == "ordinary")
			if mine:
				d["lock"] = ""
				dv.open_door(d)
			else:
				d["lock"] = "proving_shut"
	dv.queue_redraw()
	for id in lights:
		main.lighting.remove_light(id)
	lights.clear()
	lights.append(main.lighting.add_light(main.room_info[rooms["shadow"]]["rect"].get_center(), 160.0, SHADE, 0.35, 0.1))
	if m == "lethal":
		main.banner = {"title": TEXT["lethal_title"], "lines": [TEXT["lethal_chose"]], "t": 3.0}
		main.sfx("on_guard", 0.8, 0.0, 0.0)
		main.shake(5.0)
	else:
		main.banner = {"title": TEXT["chose_title"], "lines": [TEXT["chose"], TEXT["chose_safe"]], "t": 3.2}
		main.sfx("on_guard", 1.0, -4.0, 0.0)
	main.tip("proving")
	labels.queue_redraw()


## The gauntlet's set piece (the tower's trap room theme), laid as on the
## tier's trap floor, then the protection pass: a way through by timing.
func lay_gauntlet() -> void:
	var ctx: Dictionary = Traps.context(plan)
	var gi: int = rooms["gauntlet"]
	var theme: String = main.room_themes[gi]
	var list: Array = Traps.build_theme(ctx, gi, theme, int(tier_data()["trap_floor"]))
	Traps._rehaz(ctx, list)
	Traps.ensure_passable(ctx, list)
	main.traps = list
	main.trap_view.floor_marks = {"paths": ctx["paths"], "decor": ctx["decor"]}
	main.trap_view.reset()


# --- the stages ---------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not on or main == null or main.player == null:
		return
	var p = main.player
	if p.dead or main.climbing or casting:
		return
	var pos: Vector2 = p.global_position
	_track(pos)
	if mode != "":
		if not sealed.has("gauntlet") and _inside("gauntlet", pos) and _clear(plan["gauntlet_gates"]):
			_seal_gauntlet()
		if not sealed.has("sentinel") and _inside("sentinel", pos) and _clear(main.room_info[rooms["sentinel"]]["gates"]):
			_begin_sentinel()
		if sealed.has("sentinel") and not sealed.has("sentinel_done") and mobs.all(func(e): return not is_instance_valid(e) or e.dead):
			sealed["sentinel_done"] = true
			_reopen("sentinel", {"title": TEXT["sentinel_down_title"], "lines": [TEXT["sentinel_down"]], "t": 2.6})
		if not sealed.has("shadow") and sealed.has("sentinel_done") and _inside("shadow", pos) and _clear(main.room_info[rooms["shadow"]]["gates"]):
			_begin_shadow()
	if prize.get("state", "") == "ready" and pos.distance_to(prize["pos"]) < float(PRIZE["reach"]) + p.radius:
		prize["state"] = "taken"
		main.cards.offer_vault(prize_choices(), TEXT["prize_title"], [TEXT["prize_sub"]])
		queue_redraw()
	if prize.get("state", "") == "ready" and Engine.get_process_frames() % 2 == 0:
		queue_redraw()  # (the prize glows)


## Which stage's room the climber stands in (the HUD's strip lights it);
## the first time in each, the Entity says its line (entity.gd TIPS
## "proving_<stage>").
func _track(pos: Vector2) -> void:
	for st in rooms:
		if st == here or not main.room_info[rooms[st]]["rect"].has_point(pos):
			continue
		here = st
		if not reached.has(st):
			reached[st] = true
			main.tip("proving_" + st)
			labels.queue_redraw()  # (its plaque dims)
		break


## The HUD's strip while on floor 6 (hud.gd status_chips): the stages in
## order, the one you're in lit, those behind you dimmed. {} off floor 6.
func strip_chip() -> Dictionary:
	if not on:
		return {}
	var names: Array = []
	var at := 0
	for i in LAYOUT.size():
		var st: String = LAYOUT[i]["stage"]
		names.append(String(ProvingRooms.STRIP.get(st, st)))
		if st == here:
			at = i
	var title := String(ProvingRooms.STRIP["title"])
	return {"id": "proving", "text": title + ":  " + "  ·  ".join(names), "steps": names, "head": title + ":  ", "at": at,
		"color": GOLD, "edge": LETHAL_RED if mode == "lethal" else UI.GILT}


func _inside(st: String, pos: Vector2) -> bool:
	return main.room_info[rooms[st]]["rect"].grow(-INSIDE).has_point(pos)


## No body stands in these doorways (so they can shut).
func _clear(gates: Array) -> bool:
	var C: float = Floors.CELL
	for g in gates:
		for t in g:
			var r := Rect2(Floors.ORIGIN + Vector2(t) * C, Vector2(C, C))
			if r.grow(main.player.radius).has_point(main.player.global_position):
				return false
			for e in main.enemies():
				if r.grow(e.radius).has_point(e.global_position):
					return false
	return true


## Shuts a room's doorways (doors.gd's lock-in bars); `hold` keeps them
## shut whatever happens, else they open when `foes` have fallen.
func _shut(st: String, gates: Array, foes: Array, hold := false) -> void:
	sealed[st] = true
	var lr := {"state": "armed", "gates": gates, "bodies": [], "mobs": [], "t": 0.0, "hold": hold}
	main.door_view.lock_rooms[rooms[st]] = lr
	main.door_view._shut(lr, foes)


## Opens a stage's shut doors (if they're still shut) with its own banner.
func _reopen(st: String, b: Dictionary) -> void:
	var lr: Dictionary = main.door_view.lock_rooms.get(rooms[st], {})
	if lr.get("state", "") == "shut":
		main.door_view._reopen(lr)
	main.banner = b


func _seal_gauntlet() -> void:
	stage = "gauntlet"
	_shut("gauntlet", plan["gauntlet_gates"], [], true)
	main.banner = {"title": TEXT["gauntlet_title"], "lines": [TEXT["gauntlet"]], "t": 3.0}


func _begin_sentinel() -> void:
	stage = "sentinel"
	var t := tier_data()
	var tw: Dictionary = main.tower_data()
	var rect: Rect2 = main.room_info[rooms["sentinel"]]["rect"]
	var pp: Vector2 = main.player.global_position
	var away := (rect.get_center() - pp).normalized()
	if away == Vector2.ZERO:
		away = Vector2.UP
	var at: Vector2 = rect.get_center() + away * minf(rect.size.x, rect.size.y) * 0.22
	var e = EnemyScript.new()
	e.setup(String(tw.get("sentinel", "knight")), main)
	e.make_champion()
	var tough: Vector2 = Floors.toughness(main.floor_num)
	e.max_hp *= tough.x * float(t["sentinel_hp"])
	e.hp = e.max_hp
	e.dmg *= tough.y
	e.position = main.grid.clear_spot(at, e.radius * 1.4)
	e.state_t = 0.8
	e.set_meta("add", "proving")  # (the tower's measure: it pays as it always did, essence.gd ADDS)
	main.add_child(e)
	e.wake()
	sentinel = e
	mobs = [e]
	var n := int(t["adds"])
	for k in n:
		var side := away.orthogonal() * (1.0 if k % 2 == 0 else -1.0)
		var spot: Vector2 = at + side * (90.0 + 30.0 * (k / 2)) - away * 30.0 * (k / 2)
		var a = main.spawn_enemy(String(tw.get("sentinel_adds", "slime")), main.grid.walkable_point(at, spot, 16.0))
		a.set_meta("add", "proving")
		a.wake()
		mobs.append(a)
	main.fx_burst(at, Vector2.UP, GOLD, 26, 200.0)
	main.fx_ring(at, GOLD, 70.0, 0.5, 4.0)
	main.light_flash(at, GOLD, 1.8, 1.8, 0.5)
	_shut("sentinel", main.room_info[rooms["sentinel"]]["gates"], mobs)
	main.banner = {"title": TEXT["sentinel_title"], "lines": [TEXT["sentinel"]], "t": 3.0}
	main.shake(8.0)


func _begin_shadow() -> void:
	stage = "shadow"
	var t := tier_data()
	var tw: Dictionary = main.tower_data()
	var rect: Rect2 = main.room_info[rooms["shadow"]]["rect"]
	var pp: Vector2 = main.player.global_position
	var at: Vector2 = rect.get_center() + (rect.get_center() - pp).normalized() * minf(rect.size.x, rect.size.y) * 0.2
	var kind := String(tw.get("beast_kind", "gryphon"))
	shadow = make_shadow(kind, t)
	shadow.position = main.grid.clear_spot(at, shadow.radius)
	main.add_child(shadow)
	shadow.wake()
	lights.append(main.lighting.add_light(at, 120.0, SHADE, 0.5, 0.25, shadow))
	main.fx_burst(at, Vector2.UP, SHADE, 30, 220.0)
	main.fx_ring(at, SHADE, 90.0, 0.6, 4.0)
	main.light_flash(at, SHADE, 2.0, 2.0, 0.6)
	_shut("shadow", main.room_info[rooms["shadow"]]["gates"], [shadow])
	main.banner = {"title": TEXT["shadow_title"], "lines": [TEXT["shadow"] % main.beast_name()], "t": 3.2}
	main.sfx("shadow_rise", 1.0, 0.0, 0.0)
	main.shake(9.0)


## The shadow of beast `kind` for tier data `t` (call before adding it):
## its beast's summit health and blows, scaled down; it calls no help and
## (the Firebird's) doesn't rise again.
func make_shadow(kind: String, t: Dictionary):
	var e = EnemyScript.new()
	e.setup(kind, main)
	e.shade = true
	e.called_flock = true
	e.reborn = true
	var top: Vector2 = Floors.toughness(int(main.tower_data().get("summit", Towers.SUMMIT)))
	e.max_hp *= top.x * float(t["shadow_hp"])
	e.hp = e.max_hp
	e.dmg *= top.y * float(t["shadow_dmg"])
	return e


## A monster fell (main.kills.on_enemy_killed): the sentinel leaves a crystal;
## the shadow's fall wins the Proving.
func on_enemy_killed(e) -> void:
	if not on:
		return
	if e == sentinel:
		var kind: String = main.tower_data()["essence"]
		var amount := roundf(main.wings.crystal_amount() * float(tier_data()["crystal"]))
		main.profile.add_crystal(kind, amount)
		main.profile.save()
		var name: String = Items.CRYSTAL["name"] % Essence.display(kind)
		main.note_event("crystal", TEXT["crystal"] % name, Essence.color(kind))
	if e == shadow:
		_win()


## The shadow fell: the win is recorded, the reliquary and the stair open.
func _win() -> void:
	stage = "won"
	won_climb = true
	lethal_only = false
	main.profile.note_proving(main.tower)
	main.profile.save()
	var dv = main.door_view
	for d in dv.list:
		if d["lock"] == "proving_prize":
			d["lock"] = ""
			dv.open_door(d)
	main.ward = false
	main.stair_open = true
	main.room_view.stair_open = true
	prize["state"] = "ready"
	lights.append(main.lighting.add_light(prize["pos"], 120.0, GOLD, 0.75, 0.25))
	var won_lines: Array = [TEXT["won"]]
	var raised: String = main.stairs.proving_raise()  # (one of your marks grows: profile.gd PROVING_GROWTH)
	if raised != "":
		won_lines.append(raised)
	_reopen("shadow", {"title": TEXT["won_title"], "lines": won_lines, "t": 3.5})
	main.sfx("clear", 0.8, -2.0, 0.0)
	main.fx_ring(main.stair_pos, GOLD, 80.0, 0.6, 4.0)
	queue_redraw()


## The prize's cards (main.cards.offer_vault): three relics, rings and amulets, of
## the tier's rarity and tempering, some of them Storied pieces, the rest
## hand-made designs (gear.gd crafted).
func prize_choices() -> Array:
	var t := tier_data()
	var rank := int(t["rank"])
	var out: Array = []
	var storied: Array = Gear.NAMED_ORDER.filter(func(n): return Gear.NAMED[n]["rarity"] == "storied" and Gear.slot_of(Gear.NAMED[n]["base"]) in ["ring", "amulet"])
	storied.shuffle()
	for n in storied.slice(0, int(t["storied"])):
		out.append(Gear.make_named(n, rank))
	var bases: Array = Gear.PIECE_ORDER.filter(func(b): return Gear.slot_of(b) in ["ring", "amulet"] and out.all(func(g): return g["base"] != b))
	bases.shuffle()
	# A ring and an amulet at the least.
	bases.sort_custom(func(a, b): return Gear.slot_of(a) < Gear.slot_of(b))
	var order: Array = []
	var rings: Array = bases.filter(func(b): return Gear.slot_of(b) == "ring")
	var amulets: Array = bases.filter(func(b): return Gear.slot_of(b) == "amulet")
	while not rings.is_empty() or not amulets.is_empty():
		if not amulets.is_empty():
			order.append(amulets.pop_back())
		if not rings.is_empty():
			order.append(rings.pop_back())
	for b in order:
		if out.size() >= int(PRIZE["choices"]):
			break
		var g := Gear.crafted(b, String(t["rarity"]), "", out, rank)  # (a hand-made design for its slot, none twice)
		if Gear.rarity_rank(Gear.rarity(g)) < Gear.rarity_rank(String(t["rarity"])):
			# Its slot's designs of that rarity are taken: a piece of that
			# rarity by nature instead (the Tide Locket, the Pearl Ring...).
			var nat: Array = bases.filter(func(x): return Gear.natural_rarity(x) == String(t["rarity"]) and out.all(func(o): return o["base"] != x))
			if not nat.is_empty():
				g = Gear.make(String(nat[randi() % nat.size()]), "", [], rank)
		out.append(g)
	out.shuffle()
	return out.map(func(g): return "gear:" + Gear.code(g))


# --- losing ---------------------------------------------------------------------------

## The climber's health would reach 0 (player.gd, when nothing else saves
## them): in the ordinary Proving the tower takes their measure instead,
## and after a breath they choose: climb again, or leave the tower
## (offer_choice). True if it spared them (they stay at 1 health).
func spare() -> bool:
	if not on or mode == "lethal" or main.first_climb:
		return false
	if casting:
		return true  # (already on the way down)
	casting = true
	var p = main.player
	p.hp = maxf(p.hp, 1.0)
	p.iframes = 99.0
	p.poison_t = 0.0
	p.set_physics_process(false)
	main.climbing = true
	for e in main.enemies():
		e.set_physics_process(false)
	main.banner = {"title": TEXT["measure_title"], "lines": [TEXT["measure"]], "t": float(CAST_DOWN["pause"]) + 0.8}
	main.sfx("on_guard", 0.75, 0.0, 0.0)
	main.light_flash(p.global_position, SHADE, 2.0, 2.0, 0.6)
	main.shake(6.0)
	var tw := create_tween()
	tw.tween_interval(float(CAST_DOWN["pause"]))
	tw.tween_callback(offer_choice)
	return true


## The cast-down's choice (main.gd's cards: keys 1-2, arrows, a pad or a
## tap): climb again from floor 5, or leave the tower at a cost.
func offer_choice() -> void:
	if not casting or not on:
		return  # (already cast down: tests call cast_down straight away)
	main.banner = {}
	main.camp = {"stage": "cast", "choices": ["cast:climb", "cast:leave"], "title": TEXT["choice_title"],
		"lines": [TEXT["choice"] % int(CAST_DOWN["to"])], "t": 0.0}
	main.camp_choosing = true
	main.card_focus = 0
	main.tip("proving_leave")
	main.sfx("cards", 1.0, -2.0)


## Leaving's cost: half the unbanked essence, or one thing carried (then
## which); or back to the first choice.
func offer_cost() -> void:
	main.camp = {"stage": "cast_cost", "choices": ["cost:essence", "cost:item", "cost:back"], "title": TEXT["cost_title"], "lines": [TEXT["cost"]], "t": 0.0}
	main.camp_choosing = true
	main.card_focus = 0
	main.sfx("cards", 1.1, -4.0)


## The things the tower may keep, as card picks: one of each kind of belt
## item ("give:belt:<id>"), each piece in the pack ("give:pack:<i>"), each
## worn piece ("give:worn:<slot>"). Never an heirloom, the basic sword and
## bow (they come back anyway), the backpack (it holds the rest) or a vessel
## (its essence is its own: vessel.gd).
func give_list() -> Array:
	var p = main.player
	var out: Array = []
	if p == null:
		return out
	for id in p.items:
		if int(p.items[id]) > 0 and id != main.Vessel.ID:
			out.append("give:belt:" + String(id))
	for i in p.pack.size():
		if Gear.is_gear(p.pack[i]) and not BasicGift.is_basic(p.pack[i]):
			out.append("give:pack:%d" % i)
	for slot in Train.WEAR_SLOTS:
		var g = p.gear.get(slot, {})
		if slot == "backpack" or not Gear.is_gear(g) or BasicGift.is_basic(g) or _heirloom(slot, g):
			continue
		out.append("give:worn:" + slot)
	return out


func _heirloom(slot: String, g) -> bool:
	var hs: String = Gear.heirloom_slot_for_carry(slot)
	return Gear.heirloom_pieces(main.profile.heirlooms, hs).any(func(h): return Gear.same(h, g))


## A page of the things to give up (LEAVE "page" a page, then More), and Back.
func offer_give(page := 0) -> void:
	var all := give_list()
	var per := int(LEAVE["page"])
	var pages := maxi(1, ceili(all.size() / float(per)))
	give_page = posmod(page, pages)
	var choices: Array = all.slice(give_page * per, give_page * per + per)
	if pages > 1:
		choices.append("give:more")
	choices.append("give:back")
	main.camp = {"stage": "cast_give", "choices": choices, "title": TEXT["give_title"], "lines": [TEXT["give"]], "t": 0.0}
	main.camp_choosing = true
	main.card_focus = 0
	main.sfx("cards", 1.15, -4.0)


## Whether half the unbanked essence can pay for leaving: "" it can; "low"
## under LEAVE "min" (one thing carried pays instead); "free" under it with
## nothing to give either (leaving costs nothing).
func essence_cost() -> String:
	if unbanked() >= float(LEAVE["min"]):
		return ""
	return "free" if give_list().is_empty() else "low"


## The unbanked essence carried (all kinds).
func unbanked() -> float:
	var total := 0.0
	for k in main.run_essence:
		total += float(main.run_essence[k])
	return total


## A card on the cast-down's screens (main.gd camp_card).
func card(pick: String) -> Dictionary:
	var to := int(CAST_DOWN["to"])
	var grey := Color(0.6, 0.58, 0.66)
	match pick:
		"cast:climb":
			return {"name": TEXT["climb_name"], "desc": TEXT["climb_desc"] % [to, int(round((1.0 - float(CAST_DOWN["keep"])) * 100.0)), to + int(CAST_DOWN["wound_stairs"])],
				"color": SHADE, "item": "", "note": TEXT["climb_note"]}
		"cast:leave":
			return {"name": TEXT["leave_name"], "desc": TEXT["leave_desc"], "color": GOLD, "item": "", "note": TEXT["leave_note"]}
		"cost:essence":
			var have := unbanked()
			match essence_cost():
				"low":
					return {"name": TEXT["cost_essence_name"], "desc": TEXT["cost_essence_low"], "color": grey, "item": "", "short": true}
				"free":
					return {"name": TEXT["cost_free_name"], "desc": TEXT["cost_free_desc"], "color": GOLD, "item": ""}
			return {"name": TEXT["cost_essence_name"], "desc": TEXT["cost_essence_desc"] % [int(round(have * float(LEAVE["essence"]))), int(round(have))], "color": Color(0.55, 0.85, 1.0), "item": ""}
		"cost:item":
			var none := give_list().is_empty()
			return {"name": TEXT["cost_thing_name"], "desc": TEXT["cost_thing_none"] if none else TEXT["cost_thing_desc"], "color": grey if none else GOLD, "item": ""}
		"cost:back", "give:back":
			return {"name": TEXT["back_name"], "desc": TEXT["back_desc"], "color": grey, "item": ""}
		"give:more":
			return {"name": TEXT["more_name"], "desc": TEXT["more_desc"], "color": grey, "item": ""}
	var p = main.player
	if pick.begins_with("give:belt:"):
		var id := pick.substr(10)
		var d := Items.info(id)
		return {"name": d["name"], "desc": TEXT["give_item"] % String(d["name"]).to_lower(), "color": d["color"], "item": id, "belt": true, "note": TEXT["give_note_belt"] % p.item_count(id)}
	if pick.begins_with("give:pack:") or pick.begins_with("give:worn:"):
		var g = _thing(pick)
		var worn := pick.begins_with("give:worn:")
		return {"name": Gear.display(g), "desc": TEXT["give_worn" if worn else "give_pack"] + "  " + main.cards.gear_card_desc(g), "color": Gear.color(g), "item": "", "gear": g,
			"rim": Gear.rarity_color(g), "note": TEXT["give_note_worn" if worn else "give_note_pack"]}
	return {"name": "?", "desc": "", "color": Color.WHITE, "item": ""}


## The piece a "give:pack:" or "give:worn:" pick names ({} if gone).
func _thing(pick: String):
	var p = main.player
	if pick.begins_with("give:pack:"):
		var i := int(pick.substr(10))
		return p.pack[i] if i >= 0 and i < p.pack.size() else {}
	return p.gear.get(pick.substr(10), {})


## A card taken (main.gd choose_camp).
func choose_card(i: int) -> void:
	var pick: String = main.camp["choices"][i]
	match pick:
		"cast:climb":
			_close_cards()
			_climb_again()
		"cast:leave":
			offer_cost()
		"cost:back":
			offer_choice()
		"give:back":
			offer_cost()
		"cost:essence":
			match essence_cost():
				"low":
					main.sfx("denied")  # (too little to pay with: one thing carried pays)
				"free":
					_close_cards()
					leave("free")
				_:
					_close_cards()
					leave("essence")
		"cost:item":
			if give_list().is_empty():
				main.sfx("denied")
			else:
				offer_give(0)
		"give:more":
			offer_give(give_page + 1)
		_:
			if pick.begins_with("give:"):
				_close_cards()
				leave("thing", pick)


func _close_cards() -> void:
	main.camp_choosing = false
	main.camp = {}


## Climb again: the old way down (fade, a fresh floor 5, the wound).
func _climb_again() -> void:
	var tw := create_tween()
	tw.tween_property(main, "fade", 1.0, 0.45)
	tw.tween_callback(cast_down)
	tw.tween_interval(0.25)
	tw.tween_property(main, "fade", 0.0, 0.5)
	tw.tween_callback(func(): main.climbing = false)


## Down to a fresh floor 5: part of the unbanked essence is lost and a wound
## lingers (tests call this straight after spare()).
func cast_down() -> void:
	if not casting:
		return
	var to := int(CAST_DOWN["to"])
	var kept := 0.0
	for k in main.run_essence.keys():
		main.run_essence[k] = float(main.run_essence[k]) * float(CAST_DOWN["keep"])
		kept += float(main.run_essence[k])
	main.run_flow *= float(CAST_DOWN["keep"])  # (the secret essence carried, likewise)
	wound = float(CAST_DOWN["wound"])
	wound_stairs = int(CAST_DOWN["wound_stairs"])
	var p = main.player
	p.wound = wound
	if main.camp_choosing and String(main.camp.get("stage", "")).begins_with("cast"):
		_close_cards()  # (a test cast down while the choice was up)
	main._start_floor(to)
	casting = false
	if main.fade <= 0.0:
		main.climbing = false  # (called straight away, as tests do: no fade to wait out, _climb_again)
	p.hp = p.max_health() * float(CAST_DOWN["health"])
	p.iframes = 1.5
	p.poison_t = 0.0
	p.set_physics_process(true)
	main.profile.note("cast_down")
	var lost_pct := int(round((1.0 - float(CAST_DOWN["keep"])) * 100.0))
	var lines: Array = [TEXT["cast"] % [to, lost_pct, int(round(kept))] if kept >= 1.0 else TEXT["cast_none"] % to]
	lines.append(TEXT["wound"] % [int(round(wound * 100.0)), to + wound_stairs])
	main.banner = {"title": TEXT["cast_title"], "lines": lines, "t": 4.0}
	main.tip("proving_wound")
	main.sfx("hurt", 0.6, -4.0, 0.0)


## Leaves the tower when cast down, at the chosen cost: "essence" (half the
## unbanked essence and the core essence carried) or "thing" (the piece or
## item `pick` names). The climb ends as a survived one, as with a recall
## scroll: what's worn and carried comes home, less what was given up; the
## essence kept is banked as at a stair (main.gd bank_stair: marks refill
## and deepen, and a ready part may take its new mark), the belt breaks into
## crystals, the climb is paid. Then the summary (main.victory "left").
func leave(cost: String, pick := "") -> Array:
	if not casting:
		return []
	casting = false
	var p = main.player
	var lines: Array = []
	if cost == "free":
		lines.append(TEXT["left_free"])  # (too little essence and nothing to give: essence_cost)
	elif cost == "essence":
		var have := unbanked()
		var share := clampf(float(LEAVE["essence"]), 0.0, 1.0)
		for k in main.run_essence.keys():
			main.run_essence[k] = float(main.run_essence[k]) * (1.0 - share)
		main.run_flow *= 1.0 - share
		lines.append(TEXT["left_essence"] % int(round(have * share)))
	else:
		var name := ""
		if pick.begins_with("give:belt:"):
			var id := pick.substr(10)
			name = String(Items.info(id)["name"]).to_lower()
			p.take_one(id)
		elif pick.begins_with("give:pack:"):
			var i := int(pick.substr(10))
			if i >= 0 and i < p.pack.size():
				name = Gear.display(p.pack[i])
				p.pack.remove_at(i)
		elif pick.begins_with("give:worn:"):
			var slot := pick.substr(10)
			var g = p.gear.get(slot, {})
			if Gear.is_gear(g):
				name = Gear.display(g)
				p.gear[slot] = {}
				if Gear.base_id(g) == p.weapon or Gear.base_id(g) == p.pending_weapon:
					p.pending_weapon = ""
					p.drawing = false
					p._equip("fists")
				p.refresh_gear()
		if name != "":
			lines.append(TEXT["left_thing"] % name)
	# What's kept is banked as at a stair.
	var kinds := {}
	main.stairs.bank_stair(lines, kinds, true)
	main._give_bonds()
	main.profile.climbs += 1
	main.profile.note("left_proving")
	var broke: String = main.loot.break_belt()
	if broke != "":
		lines.append(broke)
	var paid: String = main.ending.pay_climb()
	if paid != "":
		lines.append(paid)
	var home: String = main.loot.bring_pack_home()
	if home != "":
		lines.append(home)
	home = main.Vessel.bring_home(main)
	if home != "":
		lines.append(home)
	main.profile.save()
	if main.menu != null and main.menu.is_open():
		main.menu.close()
	main.banner = {}
	main.climbing = false
	main.victory = {"t": 0.0, "beast": main.beast_name(), "lines": lines, "dark": main.fade > 0.5, "recall": true, "left": true}
	p.set_physics_process(false)
	for e in main.enemies():
		e.set_physics_process(false)
	main.sfx("clear", 1.0, -2.0, 0.0)
	main.light_flash(p.global_position, GOLD, 2.0, 1.8, 0.6)
	return lines


## A stair climbed (main.stairs.arrive): the wound heals a stair at a time.
## Returns lines for the stair's banner.
func on_stair() -> Array:
	if wound_stairs <= 0:
		return []
	wound_stairs -= 1
	if wound_stairs > 0:
		return []
	wound = 0.0
	main.player.wound = 0.0
	return [TEXT["wound_closes"]]


## A short word for the HUD and the climber screen while wounded, else "".
func wound_text() -> String:
	if wound <= 0.0:
		return ""
	return "%s: -%d%% health" % [TEXT["wound_tag"], int(round(wound * 100.0))]


# --- drawing ------------------------------------------------------------------------------

func _draw() -> void:
	if not on or prize.is_empty():
		return
	var b := Draw.Batch.new()
	main.wings._draw_pedestal(b, prize["pos"], prize["state"] == "ready", Time.get_ticks_msec() * 0.001)
	b.flush(self)


## The short lines under an antechamber door (`lock` its lock): what losing
## means (on the first climb a loss is a fall: spare), then what waits
## beyond; the sealed door says when it opens.
func door_lines(lock: String) -> Array:
	if lock == "lethal_sealed":
		return TEXT["door_sealed_sub"].duplicate()
	var first: String = String(TEXT["door_lethal_sub"][0]) if lock == "lethal" else String((TEXT["door_first_sub"] if main.first_climb else TEXT["door_ordinary_sub"])[0])
	if "%d" in first:
		first = first % int(CAST_DOWN["to"])
	return [first, TEXT["beyond"] % String(ProvingRooms.SIGNS["gauntlet"]).to_lower()]


## The words under the antechamber's two doors (over the darkness, so they
## read from across the room), until a door is chosen; and the plaque by
## each stage's door: what waits beyond (proving_rooms.gd SIGNS) under the
## room's name, dimmed once you've been in.
func _draw_labels() -> void:
	if not on or main.door_view == null:
		return
	var font: Font = UI.font("inscription")  # (the door's words are written there; its name is a label)
	for s in plan.get("signs", []):
		var st: String = s["stage"]
		var said := String(ProvingRooms.SIGNS.get(st, ""))
		if said == "":
			continue
		var name := String(plan.get("names", {}).get(st, ""))
		var dim := reached.has(st)
		var a := 0.55 if dim else 1.0
		var w := maxf(font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 18.0
		var h := 34.0 if name != "" else 22.0
		var r := Rect2(Vector2(s["pos"]) - Vector2(w, h) * 0.5, Vector2(w, h))
		var b := Draw.Batch.new()
		UI.plate_into(b, r, 0.85 * a, Color(GOLD, 0.6 * a))
		b.flush(labels)
		var y := r.position.y + 13.0
		if name != "":
			UI.draw_label(labels, Vector2(r.position.x, y), name, 10, Color(0.85, 0.82, 0.76, a), HORIZONTAL_ALIGNMENT_CENTER, w, 3, Color(0, 0, 0, 0.8 * a))
			y += 13.0
		UI.draw_label(labels, Vector2(r.position.x, y + 2.0), said, 13, Color(GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, w, 3, Color(0, 0, 0, 0.85 * a))
	if mode != "":
		return
	for d in main.door_view.list:
		var lock: String = d["lock"]
		if not lock in ["proving", "lethal", "lethal_sealed"]:
			continue
		var c: Vector2 = d["rect"].get_center() + Vector2(0, 36)
		var title: String = TEXT["door_ordinary"] if lock == "proving" else TEXT["door_lethal"]
		var subs: Array = door_lines(lock)
		var col := GOLD if lock == "proving" else (LETHAL_RED.lightened(0.25) if lock == "lethal" else Color(0.7, 0.6, 0.62))
		var w := 220.0
		UI.draw_label(labels, c + Vector2(-w / 2.0, 0), title, 14, col, HORIZONTAL_ALIGNMENT_CENTER, w, 4, Color(0, 0, 0, 0.85))
		for i in subs.size():
			var line: String = String(subs[i])
			var at := c + Vector2(-w / 2.0, 15.0 + 13.0 * i)
			labels.draw_string_outline(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, w, 12, 3, Color(0, 0, 0, 0.85))
			labels.draw_string(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(0.92, 0.9, 0.86) if i < subs.size() - 1 or lock == "lethal_sealed" else Color(col, 0.95))
