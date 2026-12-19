extends RefCounted
## THE FIRST TOURNAMENT, WHICH IS THE TRAINING. A new climber's start at
## their home station (the Noble's Grace needs it: training.gd), run in the
## station's arena (arena.gd, event type "basics") as THREE PHASES, each its
## own entry on the card (Begin, Resume, Go through it again), each flowing
## from room to room without going back to the menu. Every room is built
## round one skill and the only way through is to use it; the Entity says
## one short line as you walk in (SAY), and the room does the rest
## (training_rooms.gd holds the hand-built rooms, training_floor.gd plays
## phases 1 and 2, training_arena.gd the final's arena):
##
##   1  THE TRAINING FLOOR  a real floor of the home tower: six rooms in a
##      chain, each door opening only once its thing is done. The broken
##      corridor (two pits across the whole width, the second a running
##      jump; a spike band on a beat between), the arrow gallery (volleys
##      across the whole width: only a roll gets through; the last two close
##      together: two rolls), the armory (your weapons in this order,
##      MELEE -> UNARMED -> RANGED -> OFF-HAND: a shield only a finisher
##      breaks, a bell rung to full with fists, a target across a chasm that
##      lowers the bridge, two braziers lit with a lent wand (bows, crossbows
##      and two-handed weapons leave no hand free: offhand.gd two_handed, so a
##      two-handed melee weapon gives way to the lent basic sword) and thick
##      vines burned by a powered shot), the guard yard (a sparring knight:
##      parry 3, a crowd on the wall cheering each; an archer: block 3 with a
##      lent shield; sapping mist, then a Healing Vial from the belt wheel),
##      the shrine (a practice mark lights on the part used most, a body
##      outline showing why; a cast breaks a cracked wall, its pool draining)
##      and the stair (the bank: what the floor gave flies from the counter
##      into the stair, then into the mark, which refills and grows a notch).
##   2  THE GAUNTLET  a small floor run by the real tower rules (real drops
##      flying to the counter, the iron gate at the stair, the bank): four
##      slots (a den of home creatures in two waves, a hall of the home
##      tower's own trap kind at half damage, one easy real puzzle, the stair
##      with two marked casters and the gate forming as you arrive: roll
##      under it in 10 seconds, or beat its guards, or break it), each drawn
##      from three hand-built rooms, remixed every run (81 floors).
##   3  THE FINAL  a real arena (sand, the stands full, the Noble's box, a
##      herald calling each bout), three bouts with the arena changing
##      between them: open sand vs an unmarked fighter, pillars rising vs an
##      unmarked shooter, fire jets round the edge vs a rival with a mark at
##      step 6. The crowd's meter fills from parries and close dodges; full,
##      it throws a Healing Vial onto the sand (once a bout). Rivals come from
##      a roster of six (ROSTER). Knocked down, you yield and the final ends.
##      Finishing it (win or lose) is what earns THE NOBLE'S GRACE.
##
## Nobody dies: in phases 1 and 2 a blow that would fell you leaves you
## standing, a fall into a pit puts you back on the lip; in the final you
## yield. STARS (1 to 3) score each phase: finished; few hits (STARS "few");
## clean and quick ("clean" hits or fewer, within "par" seconds; the final:
## all three beaten and "clean"). The best stars and the best time are kept
## and shown on the card and at the end of each phase. FEATS (six, FEATS)
## are kept once earned and noted on the Renown Board's deeds. REWARDS
## (REWARDS) come once each, when the final has been finished (and a later
## run can still earn a row not earned yet): the old first tournament's
## ceiling, never more (slow growth).
##
## Each step (a room in phase 1; den, halls and stair in phase 2; a bout in
## the final) has PARTS (PARTS: what it watches for, "kind"):
##   cross      the room's band "band" crossed (a pit: only by a jump over it)
##   lanes      the volley lanes "bands" rolled through ("need" of them)
##   shield     the shield dummy broken by a finisher of your melee weapon
##   bell       the bell rung to full with your fists
##   target     the target across the chasm hit by your ranged weapon (a bow
##              at full draw): its bridge lowers
##   braziers   both braziers lit by the lent wand's shots
##   vines      the vines burned by a powered wand shot
##   parry, block  blows parried (the knight) or blocked with the lent shield
##   belt       the belt wheel opened and a Healing Vial drunk, after the mist
##   crack_mark the practice mark cast at the cracked wall
##   bank       stepping onto the stair: its bank plays
##   wave       the den's wave "wave" felled
##   cross_room the trap hall crossed
##   puzzle     the puzzle solved ("fails": wrong answers)
##   gate       past the stair's gate (rolled under, guards beaten, broken)
##   bout       the final's bout `bout`
## and what it sets up ("foes" with "weak", "lend", "free_hand", "carry",
## "hold", "give", as before), and "essence": the kind a part done gives
## (STEP_ESSENCE of the usual; training.gd RATES "basics": a quarter, into the
## body, soaking toward where the first mark appears). A part's essence is
## paid only the first time it's done (Start over or a run again pays nothing
## more): the course's essence can't be farmed. The counter shows it all the
## same (nothing in here is kept but the result).
##
## Leaving part way (the pause menu) keeps the place: the card offers Resume
## from that step (the hits and time so far carry on into the stars), or
## Start over. Skippable (phases 1 and 2: the final still earns the Grace)
## once the Grace is yours, or by an experienced player (one who has made a
## climber before on this device: new_start.gd made). OLD SAVES: basic
## training done counts as phase 1 done; the old first tournament done
## counts as all three done (its rewards as given); part way through old
## basic training starts phase 1 fresh.
##
## To start it from code (the opening, on arriving home): start_next(main).
##
## Every word and number is here (and in the Data editor).

const Traps := preload("res://scripts/world/traps.gd")
const Rooms := preload("res://scripts/tutorial/training_rooms.gd")
const FloorScript := preload("res://scripts/tutorial/training_floor.gd")
const ArenaScript := preload("res://scripts/tutorial/training_arena.gd")
const Abilities := preload("res://scripts/ui/abilities.gd")
const BasicGift := preload("res://scripts/items/basic_gift.gd")
const BondScript := preload("res://scripts/growth/bond.gd")
const Bonds := preload("res://scripts/growth/bonds.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Gear := preload("res://scripts/items/gear.gd")
const ItemPool := preload("res://scripts/items/item_pool.gd")
const NewStart := preload("res://scripts/story/new_start.gd")
const Offhand := preload("res://scripts/items/offhand.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Weapons := preload("res://scripts/items/weapons.gd")

## The three phases: their names, a short line, the steps (a name each, a
## part list in PARTS), the stars' rule and the first-time tip (entity.gd).
static var PHASES := [
	{"id": "training", "name": "The training floor", "short": "Training floor", "tip": "first_phase1",
		"line": "Six rooms of your home tower, a skill each",
		"steps": [{"id": "corridor", "name": "The broken corridor"}, {"id": "gallery", "name": "The arrow gallery"}, {"id": "armory", "name": "The armory"},
			{"id": "yard", "name": "The guard yard"}, {"id": "shrine", "name": "The shrine"}, {"id": "stair", "name": "The stair"}]},
	{"id": "course", "name": "The gauntlet", "short": "Gauntlet", "tip": "first_phase2",
		"line": "A tower floor by the real rules, remixed each run",
		"steps": [{"id": "den", "name": "The den"}, {"id": "halls", "name": "Traps and a puzzle"}, {"id": "stair2", "name": "The stair"}]},
	{"id": "final", "name": "The final", "short": "The final", "tip": "first_phase3",
		"line": "Three bouts in the arena, the crowd watching",
		"steps": [{"id": "bout1", "name": "First bout"}, {"id": "bout2", "name": "Second bout"}, {"id": "bout3", "name": "Third bout"}]},
]

## Stars for a finished phase, by phase: 2 stars at "few" hits or fewer; 3
## at "clean" or fewer within "par" seconds (0: no clock). "win": the final
## needs all three rivals beaten for more than one star. (The pars fit the
## time budget: about 4 and 5 minutes for a first run.)
static var STARS := [
	{"few": 6, "clean": 1, "par": 240.0},
	{"few": 5, "clean": 1, "par": 300.0},
	{"few": 6, "clean": 2, "par": 0.0, "win": true},
]
## A hit is counted once for every blow, trap or spell that hurts you (a
## gas cloud's ticks this far apart count once).
const HIT_GAP := 0.4

## Every part, in order, by phase and step (see the top). "room": the room
## (of the phase's floor) it's done in; "opens": done, it opens the room's
## door (otherwise a room's last part does).
static var PARTS := [
	# --- phase 1: the training floor ----------------------------------------------------------
	{"id": "leap", "phase": 0, "step": "corridor", "room": 0, "kind": "cross", "band": 0, "must": "jump", "essence": "air",
		"goal": "Jump the gap: {jump} while moving",
		"hint": "Walk at the gap with {move} and press {jump} near its edge. Fall in and you're back on the lip."},
	{"id": "beat", "phase": 0, "step": "corridor", "room": 0, "kind": "cross", "band": 1,
		"goal": "Cross the spikes: wait for them to drop, or jump",
		"hint": "The spikes rise and fall on a beat. Walk over while they're down, or {jump} over them."},
	{"id": "long_leap", "phase": 0, "step": "corridor", "room": 0, "kind": "cross", "band": 2, "must": "jump", "essence": "air",
		"goal": "The wide gap: run to the edge, then {jump}",
		"hint": "A jump only carries so far. Walk right up to the lip (you'll teeter), keep pushing on with {move} and press {jump}."},
	{"id": "volley", "phase": 0, "step": "gallery", "room": 1, "kind": "lanes", "bands": [0, 1], "need": 2, "essence": "air",
		"goal": "Roll through the volleys: {roll}",
		"hint": "Walk up to a volley and press {roll} as you reach it. Nothing touches you mid-roll."},
	{"id": "double", "phase": 0, "step": "gallery", "room": 1, "kind": "lanes", "bands": [2, 3], "need": 2,
		"goal": "Two volleys close together: roll, then roll again",
		"hint": "Roll through the first, land between them, and roll again at once. A roll costs stamina: the green bar."},
	{"id": "finisher", "phase": 0, "step": "armory", "room": 2, "kind": "shield", "hold": "melee", "essence": "blade",
		"goal": "Break the shield: three blows of your {melee_w} ({attack})",
		"hint": "Press {attack} again as each blow lands: the third, the finisher, breaks guards. Your {melee_w} must be in hand ({weapon} swaps)."},
	{"id": "fists", "phase": 0, "step": "armory", "room": 2, "kind": "bell", "essence": "blade",
		"goal": "Ring the bell to full with your fists ({weapon} swaps)",
		"hint": "Press {weapon} until your fists are up, then strike the bell fast with {attack}. It fades if you stop."},
	{"id": "ranged", "phase": 0, "step": "armory", "room": 2, "kind": "target", "essence": "blade",
		"goal": "Hit the target across the gap: hold {attack} with your {ranged_w}",
		"hint": "Swap with {weapon} until your {ranged_w} is out. Hold {attack} until a ring flashes, then let go aimed at the target.",
		"goal_sling": "Hit the target across the gap: whirl your sling with {attack}",
		"hint_sling": "Swap with {weapon} until your sling is out. Hold {attack} until a ring flashes, then let go aimed at the target.",
		"goal_crossbow": "Hit the target across the gap: fire your crossbow ({attack})",
		"hint_crossbow": "Swap with {weapon} until your crossbow is out, aim at the target and press {attack}. The reload can't be hurried.",
		"goal_gun": "Hit the target across the gap: fire your {ranged_w} ({attack})",
		"hint_gun": "Swap with {weapon} until your {ranged_w} is out, aim at the target and press {attack}. It holds {shots}; don't roll while it reloads."},
	{"id": "wand", "phase": 0, "step": "armory", "room": 2, "kind": "braziers", "need": 2, "lend": "cinder_wand", "free_hand": true, "essence": "fire", "opens": true,
		"goal": "Light both braziers with the lent wand: {offhand}",
		"hint": "Hold your {melee_w} (a bow needs both hands), aim at a brazier and tap {offhand}.",
		"goal_lent": "Your {two_w} needs both hands: take the lent {melee_w}, then light the braziers ({offhand})",
		"hint_lent": "Your {two_w} needs both hands, so I lent you a {melee_w}. Swap to it with {weapon}, aim at a brazier and tap {offhand}."},
	{"id": "power", "phase": 0, "step": "armory", "room": 2, "kind": "vines", "lend": "cinder_wand", "carry": 12.0, "hold": "melee", "free_hand": true, "essence": "fire",
		"goal": "Burn the vines: hold {power} to power the wand",
		"hint": "A plain shot is too weak. Keep {power} held for half a second (it spends the essence you carry), then let go aimed at the vines."},
	{"id": "parry", "phase": 0, "step": "yard", "room": 3, "kind": "parry", "need": 3, "foes": ["knight"], "spot": "k", "weak": 0.2, "essence": "iron",
		"goal": "Parry the knight: {parry} as its blow glints",
		"hint": "Watch the knight: a white star flashes just before its blow. Press {parry} right then, not before. Strike while it reels."},
	{"id": "block", "phase": 0, "step": "yard", "room": 3, "kind": "block", "need": 3, "foes": ["archer"], "spot": "a", "weak": 0.2, "lend": "buckler", "hold": "melee", "free_hand": true, "essence": "iron", "free_hits": true,
		"goal": "Block the archer's shots: keep {block} held",
		"hint": "Face the archer and keep {parry} held as the shot comes. Hold your {melee_w} or fists: a bow puts the shield away."},
	{"id": "belt", "phase": 0, "step": "yard", "room": 3, "kind": "belt", "need": 1, "give": ["draught", "stamina"], "lend": "buckler", "essence": "water", "free_hits": true,
		"goal": "Cross the mist, then drink a Healing Vial: hold {item} for the wheel",
		"hint": "Hold {item} until the wheel opens and time slows, point at the Healing Vial and let go. Then tap {item} to drink it."},
	{"id": "mark", "phase": 0, "step": "shrine", "room": 4, "kind": "crack_mark", "essence": "air",
		"goal": "Cast the practice mark at the cracked wall: {mark_key}",
		"hint": "Face the cracked wall and press {mark_key}. The bar at the top shows the mark's pool: each cast spends some."},
	{"id": "bank", "phase": 0, "step": "stair", "room": 5, "kind": "bank",
		"goal": "Step onto the stair",
		"hint": "Walk onto the stair at the top of the room."},
	# --- phase 2: the gauntlet --------------------------------------------------------------------
	{"id": "den1", "phase": 1, "step": "den", "room": 0, "kind": "wave", "wave": 0,
		"goal": "Fell the creatures",
		"hint": "Fight one at a time: watch for the glint, parry or roll, strike back."},
	{"id": "den2", "phase": 1, "step": "den", "room": 0, "kind": "wave", "wave": 1, "essence": "blade",
		"goal": "More are coming: fell them",
		"hint": "Keep moving so they can't surround you. Their drops fly to your counter."},
	{"id": "traps", "phase": 1, "step": "halls", "room": 1, "kind": "cross_room", "essence": "air",
		"goal": "Cross the trap hall",
		"hint": "Every trap glows before it fires. Wait for the beat, or roll through with {roll}."},
	{"id": "puzzle", "phase": 1, "step": "halls", "room": 2, "kind": "puzzle", "essence": "water",
		"goal": "Solve the puzzle: the door opens",
		"hint": "Every floor has a puzzle like this. Look at what's in the room, strike or step on things, and watch what answers."},
	{"id": "gate", "phase": 1, "step": "stair2", "room": 3, "kind": "gate", "essence": "iron",
		"goal": "The gate is closing: roll under it, or beat its guards",
		"hint": "Roll into the gate with {roll} before it's down. Too late? Beat both guards, or break the gate with blows."},
	{"id": "bank2", "phase": 1, "step": "stair2", "room": 3, "kind": "bank",
		"goal": "Step onto the stair",
		"hint": "Walk onto the stair at the top of the room."},
	# --- phase 3: the final ----------------------------------------------------------------------
	{"id": "bout1", "phase": 2, "step": "bout1", "kind": "bout", "bout": 0,
		"goal": "Beat %s: they yield"},
	{"id": "bout2", "phase": 2, "step": "bout2", "kind": "bout", "bout": 1,
		"goal": "Beat %s: use the pillars, close the gap"},
	{"id": "bout3", "phase": 2, "step": "bout3", "kind": "bout", "bout": 2,
		"goal": "Beat %s: watch the jets and the glowing mark"},
]

## The final's three bouts: how the arena changes ("open" sand, "pillars"
## rising for cover, fire "jets" round the edge), what the herald calls, and
## which of the ROSTER can step up.
static var BOUTS := [
	{"arena": "open", "who": "an unmarked fighter", "from": ["spear", "axe"], "herald": "First, through the far gate: %s! Nowhere to hide on open sand."},
	{"arena": "pillars", "who": "an unmarked shooter", "from": ["archer", "crossbow"], "herald": "The pillars rise! Next, through the far gate: %s, who never misses twice."},
	{"arena": "jets", "who": "a climber with a mark at step 6", "from": ["marked_blade", "marked_rapier"], "herald": "Fire on the sand! And last, marked at step six: %s!"},
]
## The final's rivals, a roster of six (two can fill each bout): their
## weapon and armour, marks ([bond, part, step]; "home" for a bond of the
## home tower's essence), health and blows (times a rival's usual), how
## slowly their spells wind up. Names come from rivals.gd (a different
## climber each bout); "who" says what they are.
static var ROSTER := {
	"spear": {"who": "an unmarked spear fighter", "weapon": "spear", "armor": "leather", "marks": [], "hp": 0.6, "dmg": 0.6},
	"axe": {"who": "an unmarked axe brawler", "weapon": "axe", "armor": "chain", "marks": [], "hp": 0.65, "dmg": 0.55},
	"archer": {"who": "an unmarked archer", "weapon": "shortbow", "armor": "leather", "marks": [], "hp": 0.65, "dmg": 0.6},
	"crossbow": {"who": "an unmarked crossbow shooter", "weapon": "crossbow", "armor": "leather", "marks": [], "hp": 0.65, "dmg": 0.55},
	"marked_blade": {"who": "a swordfighter marked at step 6", "weapon": "sword", "armor": "chain", "marks": [["home", "hand", 6]], "hp": 0.55, "dmg": 0.65, "wind": 1.35},
	"marked_rapier": {"who": "a duellist marked at step 6", "weapon": "rapier", "armor": "leather", "marks": [["home", "brow", 6]], "hp": 0.55, "dmg": 0.6, "wind": 1.35},
}
## The gauntlet's marked casters at the stair: a young mark each, little
## health, soft blows, slow wind-ups (the casts read clearly).
static var CASTERS := [
	{"weapon": "fists", "marks": [["home", "hand", 1]], "hp": 0.35, "dmg": 0.5, "wind": 1.7},
	{"weapon": "dagger", "marks": [["any", "throat", 2]], "hp": 0.35, "dmg": 0.5, "wind": 1.7},
]
## The practice mark lent in phase 1, by home tower (a mark of its essence
## whose first spell is a plain cast).
static var PRACTICE_MARK := {"gryphon": "hunter", "kraken": "tidecaller", "wyvern": "blade_forger", "manticore": "venomist", "firebird": "flame_contractor", "chimera": "surgeon"}
## The Entity's one line as you walk into each room (phase 1 by room, phase
## 2 by slot), and as the final begins.
static var SAY := {
	"corridor": "Spikes, gaps, low blows: jump them.",
	"gallery": "Roll through. Nothing touches you mid-roll.",
	"armory": "Your weapons, in your order. Each one opens the way on.",
	"yard": "See the glint? That's your moment.",
	"shrine": "This is where a mark would light on you. Cast it.",
	"stair": "Bank it. That's every stair, every climb.",
	"den": "This is a tower floor. Every one looks like this, only meaner.",
	"traps": "Your tower's own traps. They glow before they bite.",
	"puzzle": "Every floor has a puzzle. Its door waits on it.",
	"stair2": "The gate forms as you arrive. Roll under it, or fight.",
	"final": "The final. Win or lose, the Noble grants you the Grace.",
}

## FEATS: six, kept once earned. "rule": untouched (a phase, no hit),
## parries (that many in one run of a phase), perfects (perfect parries in
## one run), first_try (the puzzle, no wrong note), champion (all three
## rivals beaten), flawless (the final, all beaten, no hit).
static var FEATS := [
	{"id": "untouched", "name": "Untouched", "desc": "Finish any phase without taking a hit", "rule": "untouched"},
	{"id": "glint", "name": "Glint reader", "desc": "Parry 6 blows in one run of a phase", "rule": "parries", "n": 6},
	{"id": "perfect", "name": "Perfect timing", "desc": "Parry 3 blows perfectly in one run of a phase", "rule": "perfects", "n": 3},
	{"id": "first_try", "name": "First try", "desc": "Ring the bells back without a wrong note", "rule": "first_try"},
	{"id": "champion", "name": "Champion", "desc": "Beat all three rivals in the final", "rule": "champion"},
	{"id": "flawless", "name": "Flawless final", "desc": "Win the final without taking a hit", "rule": "flawless"},
]
## REWARDS, once each, from the first time the final is finished (win or
## lose: the Grace with it). "when": beaten (rivals beaten in a final, at
## least n), stars (the best stars of all three phases, at least n), feats
## (feats earned, at least n). "give": vial (a Healing Vial for your belt),
## scroll (a recall scroll), piece (a Fine weapon or armour piece of the
## type you fought with most), tinctures (one essence tincture of each kind,
## from the Noble). (The old first tournament's rewards, no more.)
static var REWARDS := [
	{"when": "beaten", "n": 1, "give": "vial"},
	{"when": "stars", "n": 6, "give": "scroll"},
	{"when": "beaten", "n": 3, "give": "piece"},
	{"when": "feats", "n": 4, "give": "tinctures"},
]
## Seconds on a part before the Entity's hint, and between hints after that.
static var HINT_AFTER := 12.0
static var HINT_AGAIN := 30.0
## The usual essence each part done gives the first time (training.gd RATES
## "basics" settles a quarter of it, into the body). A rival beaten in the
## final gives training.gd USUAL "round".
static var STEP_ESSENCE := 6.0
## The first-time tips the training covers: marked told once it's done.
static var TIPS := ["move", "glint", "offhand", "two_hands", "item_power", "belt", "belt_wheel"]
## The training's own warnings round its traps: their colour, and the
## colour of a trap about to fire.
static var WARN := {"rest": Color(1.0, 0.72, 0.3, 0.55), "hot": Color(1.0, 0.35, 0.25, 0.95), "post": Color(1.0, 0.86, 0.45)}

static var TEXT := {
	"name": "First Tournament",
	"line": "Your training: three phases, then the Grace",
	"tile_new": "3 phases, the Grace at the end",
	"tile_at": "%s: resume at step %d",
	"tile_next": "Next: %s",
	"tile_done": "Done  ·  %d of %d stars",
	"tile_skipped": "Training skipped: the final is next",
	"card_what": "Your first tournament is your training: six rooms of your home tower, a gauntlet remixed each run, then the final in the arena. Each phase is played on its own; leave part way and your place is kept. Finish the final, win or lose, and the Noble grants you the Grace.",
	"phase_row": "Phase %d: %s",
	"phase_locked": "Opens after phase %d",
	"phase_new": "Not started",
	"phase_at": "Stopped before step %d of %d: %s",
	"phase_done": "Done",
	"phase_skipped": "Skipped",
	"begin": "Begin phase %d",
	"resume": "Resume phase %d at step %d",
	"again": "Play phase %d again",
	"restart": "Start phase %d over",
	"stars_how": "Stars: 1 for finishing, 2 for few hits, 3 for a clean, quick run. Your best time is kept.",
	"feats": "Feats",
	"rewards": "Rewards",
	"rewards_note": "Once each, from the first time the final is played.",
	"reward_grace": "Finish the final, win or lose: the Noble's Grace",
	"when": {"beaten": "Beat %d of 3 rivals", "stars": "%d stars in all", "feats": "%d feats"},
	"reward_row": "%s: %s",
	"got": "Got",
	"skip": "Skip the training: I know this",
	"skipped": "Training skipped: the final is next",
	"skip_warn": "Skip phases 1 and 2? You won't earn the Trainee title (it's only for finishing the training). The final still earns the Grace.",
	"skip_confirm": "Skip them",
	"no_title": "No Trainee title: it's earned by finishing the training, not skipping it.",
	"no_skip": "The training can't be skipped before the Grace (unless you've made a climber before).",
	"hud": "Phase %d  ·  %s (%d of %d)\n%s%s",
	"count": "%d of %d",
	"step_done": "Step done",
	"leave": "Leave (your place is kept)",
	"pause_note": "Nothing you carry is at risk here. Leaving keeps your place: resume from the gym.",
	"result_phase": "Phase %d done: %d of 3 stars",
	"result_left": "Phase %d: stopped before step %d of %d (%s). Resume it at the gym.",
	"result_final": "The final: %d of %d rivals beaten",
	"result_lost": "Knocked down: you yield",
	"done_title": "Phase %d done",
	"stars_line": "%d of 3 stars",
	"feat_got": "Feat: %s",
	"deed_feat": "Feat in the first tournament: %s",
	"deed_bouts": "Beat %d rivals in the first tournament's final",
	"end_say": [
		"That's every move. Next: the gauntlet, a floor of your tower by the real rules.",
		"That's what a tower floor holds. Next: the final, three bouts in the arena. The Grace comes win or lose.",
		"That's the tournament done. The Noble grants you the Grace: the towers are open to you.",
	],
	"end_say_again": "Done. Play any phase again for better stars and the feats you haven't got yet.",
	"bout_banner": "Bout %d of %d",
	"vs": "vs %s, %s",
	"shots_one": "one shot",
	"shots_many": "%d shots",
	"mark_gone": "The practice mark fades",
	"mark_button": "the %s button",
	"pool": "Practice mark: pool %d of %d",
	"crowd": "The crowd",
	"herald": "The herald: \"%s\"",
	"time_line": "Time %s",
	"best_line": "Best %s",
	"new_best": "New best: %s",
	"best_short": "best %s",
	"vial_thrown": "The crowd throws a Healing Vial!",
	"banking": "The stair banks what this floor gave: watch the counter",
}


# --- the record (kept in renown.gd's state, which saves with the climber) ---------------------

## The record: {"done" (phase 1, kept for old saves), "skipped", "ph": a row
## a phase ({"done", "stars" (best), "at" (the step to resume), "run" (hits,
## time and counts so far of a run left part way), "skipped"}), "feats",
## "given" (reward rows), "beaten" (the best final), "paid" (parts whose
## essence was paid), "used" (blows by weapon, for the piece)}.
static func state(profile) -> Dictionary:
	var r: Dictionary = Renown.state(profile)
	if not (r.get("tutorial") is Dictionary):
		r["tutorial"] = {}
	var s: Dictionary = r["tutorial"]
	var defaults := {"step": 0, "done": false, "skipped": false, "v": 0}
	for k in defaults:
		if not s.has(k) or typeof(s[k]) != typeof(defaults[k]):
			s[k] = defaults[k]
	for k in ["feats", "paid", "used"]:
		if not (s.get(k) is Dictionary):
			s[k] = {}
	if not (s.get("given") is Array):
		s["given"] = []
	if not (s.get("ph") is Array) or (s["ph"] as Array).size() != PHASES.size():
		s["ph"] = []
		for i in PHASES.size():
			s["ph"].append({})
	for row in s["ph"]:
		var rd := {"done": false, "stars": 0, "at": 0, "skipped": false, "best": 0.0}
		for k in rd:
			if not row.has(k) or typeof(row[k]) != typeof(rd[k]):
				row[k] = rd[k]
		if not (row.get("run") is Dictionary):
			row["run"] = {}
	if int(s["v"]) < 2:
		_migrate(profile, s)
	return s


## An old save: basic training done -> phase 1 done; the old first
## tournament done -> every phase done, its rewards given; part way through
## old basic training -> phase 1 fresh.
static func _migrate(profile, s: Dictionary) -> void:
	s["v"] = 2
	s["step"] = 0
	var ph: Array = s["ph"]
	var S = load("res://scripts/train/stations.gd")
	var all_done: bool = S.LESSON_ORDER.all(func(id): return S.lesson_state(profile, id) == 1)
	var none_left: bool = S.LESSON_ORDER.all(func(id): return S.lesson_state(profile, id) != 0)
	if bool(s["done"]) or all_done:
		ph[0]["done"] = true
		ph[0]["stars"] = maxi(1, int(ph[0]["stars"]))
	elif bool(s["skipped"]) or none_left:
		s["skipped"] = true
		ph[0]["skipped"] = true
		ph[1]["skipped"] = true  # (the old skip went straight to the first tournament: now the final)
	var Tr = load("res://scripts/tutorial/training.gd")
	var first: Dictionary = Tr.state(profile)["first"]
	if not first.is_empty():
		for row in ph:
			row["done"] = true
			row["stars"] = maxi(1, int(row["stars"]))
		s["beaten"] = int(first.get("rounds", 0))
		var given: Array = s["given"]
		for g in first.get("rewards", []):
			if not given.has(String(g)):
				given.append(String(g))


## A time as minutes and seconds ("3:42").
static func clock(secs: float) -> String:
	var whole := maxi(0, int(round(secs)))
	return "%d:%02d" % [whole / 60, whole % 60]


## A phase's best time (0: none yet).
static func best_time(profile, phase: int) -> float:
	return float(state(profile)["ph"][clampi(phase, 0, 2)].get("best", 0.0)) if profile != null else 0.0


## The parts of a phase, in order.
static func parts_of(phase: int) -> Array:
	return PARTS.filter(func(d): return int(d["phase"]) == phase)


## The steps of a phase ({id, name}).
static func steps_of(phase: int) -> Array:
	return PHASES[clampi(phase, 0, PHASES.size() - 1)]["steps"]


## Which step (index) a part of a phase belongs to.
static func step_index(phase: int, part: Dictionary) -> int:
	var ids: Array = steps_of(phase).map(func(s): return String(s["id"]))
	return maxi(0, ids.find(String(part.get("step", ""))))


## The first part (index in parts_of) of a step.
static func step_start(phase: int, step: int) -> int:
	var parts := parts_of(phase)
	for k in parts.size():
		if step_index(phase, parts[k]) >= step:
			return k
	return 0


## Every step's id, across the three phases (tests, six_counts).
static func step_ids() -> Array:
	var out: Array = []
	for ph in PHASES:
		for st in ph["steps"]:
			out.append(String(st["id"]))
	return out


## Steps in all (twelve: 6 + 3 + 3).
static func count() -> int:
	return step_ids().size()


static func phase_done(profile, phase: int) -> bool:
	return profile != null and bool(state(profile)["ph"][clampi(phase, 0, 2)]["done"])


## A phase can be begun: the first always; the next once the one before is
## done (or skipped); everything once the Grace is yours.
static func phase_open(profile, phase: int) -> bool:
	if profile == null or phase <= 0:
		return true
	if load("res://scripts/tutorial/training.gd").has_grace(profile):
		return true
	var row: Dictionary = state(profile)["ph"][phase - 1]
	return bool(row["done"]) or bool(row["skipped"])


## Phase 1 is behind this climber (the old "basic training done"): done, or
## skipped.
static func passed(profile) -> bool:
	if profile == null:
		return false
	var row: Dictionary = state(profile)["ph"][0]
	return bool(row["done"]) or bool(row["skipped"])


## The whole tournament is behind the climber (the final played).
static func finished(profile) -> bool:
	return phase_done(profile, 2)


## The phase to play next (the first not done; 2 once all are), and the
## step to resume it at.
static func next_phase(profile) -> int:
	if profile == null:
		return 0
	var s := state(profile)
	for i in PHASES.size():
		var row: Dictionary = s["ph"][i]
		if not bool(row["done"]) and not bool(row["skipped"]):
			return i
	return PHASES.size() - 1


static func resume_step(profile, phase := -1) -> int:
	if profile == null:
		return 0
	if phase < 0:
		phase = next_phase(profile)
	return clampi(int(state(profile)["ph"][phase]["at"]), 0, steps_of(phase).size() - 1)


## Steps still to do before the Grace (0 once the final is played).
static func steps_left(profile) -> int:
	if profile == null:
		return count()
	if finished(profile):
		return 0
	var s := state(profile)
	var n := 0
	for i in PHASES.size():
		var row: Dictionary = s["ph"][i]
		if bool(row["done"]) or bool(row["skipped"]):
			continue
		n += steps_of(i).size() - int(row["at"])
	return n


## The best stars of a phase (0 not done), and of all three.
static func stars(profile, phase: int) -> int:
	return int(state(profile)["ph"][clampi(phase, 0, 2)]["stars"]) if profile != null else 0


static func total_stars(profile) -> int:
	var n := 0
	for i in PHASES.size():
		n += stars(profile, i)
	return n


## Stars for a finished run of a phase (0 if not finished).
static func stars_for(phase: int, done: bool, hits: int, secs: float, beaten := 0) -> int:
	if not done:
		return 0
	var s: Dictionary = STARS[clampi(phase, 0, STARS.size() - 1)]
	if bool(s.get("win", false)) and beaten < BOUTS.size():
		return 1
	if hits > int(s.get("few", 0)):
		return 1
	var par := float(s.get("par", 0.0))
	if hits <= int(s.get("clean", 0)) and (par <= 0.0 or secs <= par):
		return 3
	return 2


static func feat_done(profile, id: String) -> bool:
	return profile != null and bool(state(profile)["feats"].get(id, false))


static func feats_done(profile) -> int:
	return FEATS.filter(func(f): return feat_done(profile, String(f["id"]))).size()


## The feats a finished run earns ({run stats} as arena.gd sends them).
static func feats_for(phase: int, run: Dictionary) -> Array:
	var out: Array = []
	var hits := int(run.get("hits", 0))
	var beaten := int(run.get("beaten", 0))
	for f in FEATS:
		var ok := false
		match String(f["rule"]):
			"untouched":
				ok = hits == 0
			"parries":
				ok = int(run.get("parries", 0)) >= int(f.get("n", 6))
			"perfects":
				ok = int(run.get("perfects", 0)) >= int(f.get("n", 3))
			"first_try":
				ok = phase == 1 and bool(run.get("puzzle", false)) and int(run.get("fails", 0)) == 0
			"champion":
				ok = phase == 2 and beaten >= BOUTS.size()
			"flawless":
				ok = phase == 2 and beaten >= BOUTS.size() and hits == 0
		if ok:
			out.append(String(f["id"]))
	return out


## Skipping is allowed once the Grace is yours (or for a climber not held to
## it), and for an experienced player: one who made a climber before on this
## device. A first-time player learns the moves.
static func can_skip(profile) -> bool:
	if profile == null:
		return false
	return load("res://scripts/tutorial/training.gd").can_skip(profile) or experienced()


## An experienced player: a climber was made on this device before this one
## (new_start.gd counts them as they're made).
static func experienced() -> bool:
	return int(NewStart.made()) > 1


## Skips the training (phases 1 and 2, when allowed): the final is next and
## still earns the Grace; the old basic lessons count as skipped. Lines.
static func skip(profile) -> Array:
	if not can_skip(profile):
		return [TEXT["no_skip"]]
	var S = load("res://scripts/train/stations.gd")
	var s := state(profile)
	s["skipped"] = true
	for i in [0, 1]:
		var row: Dictionary = s["ph"][i]
		if not bool(row["done"]):
			row["skipped"] = true
			row["at"] = 0
			row["run"] = {}
	var lines: Array = [TEXT["skipped"], TEXT["no_title"]]
	for id in S.LESSON_ORDER:
		if S.lesson_state(profile, id) == 0:
			lines.append_array(S.finish_lesson(profile, id, 2))
	profile.save()
	return lines


## A phase begun again from its start (Start over): the place and the run
## left part way are dropped. Saves.
static func restart(profile, phase: int) -> void:
	var row: Dictionary = state(profile)["ph"][clampi(phase, 0, PHASES.size() - 1)]
	if int(row["at"]) == 0 and (row["run"] as Dictionary).is_empty():
		return
	row["at"] = 0
	row["run"] = {}
	profile.save()


## An arena result (stations.gd apply_result): a phase finished (its stars,
## feats, and phase 1's renown once; the final's Grace, renown for rivals
## beaten past the best, the rewards) or left part way (the place, and the
## run so far, kept). Lines.
static func apply(profile, res: Dictionary) -> Array:
	var s := state(profile)
	var lines: Array = []
	var ph := clampi(int(res.get("phase", 0)), 0, PHASES.size() - 1)
	var row: Dictionary = s["ph"][ph]
	var run: Dictionary = row["run"]
	for k in ["t", "hits", "parries", "perfects", "fails", "beaten"]:
		run[k] = float(run.get(k, 0.0)) + float(res.get(k, 0.0))
	if bool(res.get("puzzle", false)):
		run["puzzle"] = true
	for id in res.get("paid", []):
		s["paid"][String(id)] = true
	if String(res.get("armor", "")) != "":
		s["armor"] = String(res["armor"])
	for w in res.get("used", {}):
		s["used"][String(w)] = int(s["used"].get(String(w), 0)) + int(res["used"][w])
	var nsteps := steps_of(ph).size()
	if not bool(res.get("done", false)):
		var at := clampi(int(res.get("at", 0)), 0, nsteps - 1)
		row["at"] = at
		if at == 0 and float(run.get("t", 0.0)) <= 0.0:
			row["run"] = {}
		lines.append(String(TEXT["result_left"]) % [ph + 1, at + 1, nsteps, String(steps_of(ph)[at]["name"])])
		return lines
	var was_done := bool(row["done"])
	row["done"] = true
	row["skipped"] = false
	row["at"] = 0
	var hits := int(run.get("hits", 0))
	var beaten := int(run.get("beaten", 0))
	var secs := float(run.get("t", 0.0))
	var st := stars_for(ph, true, hits, secs, beaten)
	row["stars"] = maxi(int(row["stars"]), st)
	if secs > 0.0 and (float(row["best"]) <= 0.0 or secs < float(row["best"])):
		row["best"] = secs  # (the best time: shown on the card and at each phase's end)
	if ph == 2:
		lines.append(String(TEXT["result_final"]) % [beaten, BOUTS.size()])
	lines.append(String(TEXT["result_phase"]) % [ph + 1, st])
	for id in feats_for(ph, run):
		if not feat_done(profile, id):
			s["feats"][id] = true
			var nm := String(FEATS.filter(func(f): return String(f["id"]) == id)[0]["name"])
			lines.append(String(TEXT["feat_got"]) % nm)
			Renown.earn(profile, 0, String(TEXT["deed_feat"]) % nm)
	row["run"] = {}
	var S = load("res://scripts/train/stations.gd")
	if ph == 0 and not was_done:
		s["done"] = true
		for id in S.LESSON_ORDER:
			lines.append_array(S.finish_lesson(profile, id, 1))
	if ph == 2:
		lines.append_array(_final(profile, s, beaten, hits))
	if finished(profile):
		lines.append_array(_rewards(profile, s))
	return lines


## The final played: the Grace (win or lose), renown for rivals beaten past
## the best, the old first tournament's record (so its checks hold).
static func _final(profile, s: Dictionary, beaten: int, hits: int) -> Array:
	var lines: Array = []
	var Tr = load("res://scripts/tutorial/training.gd")
	var st: Dictionary = Tr.state(profile)
	var had: bool = Tr.has_grace(profile)
	st["grace"] = true
	if not had:
		lines.append(String(Tr.TEXT["grace_granted"]))
	var best := int(s.get("beaten", 0))
	var gain := int(Tr.FIRST_RENOWN) * maxi(0, beaten - best)
	s["beaten"] = maxi(best, beaten)
	st["first"] = {"rounds": int(s["beaten"]), "flawless": beaten >= BOUTS.size() and hits == 0, "rewards": (s["given"] as Array).duplicate()}
	var why := String(Tr.TEXT["deed_grace"]) if not had else (String(TEXT["deed_bouts"]) % beaten if gain > 0 else "")
	var got: Dictionary = Renown.earn(profile, gain, why)
	if gain > 0:
		lines.append(Renown.TEXT["earned"] % gain if Renown.TEXT.has("earned") else "+%d renown" % gain)
	if String(got.get("rank_up", "")) != "":
		lines.append(Renown.TEXT["rank_up"] % got["rank_up"])
	return lines


## Whether a reward row's rule is met now.
static func reward_met(profile, row: Dictionary) -> bool:
	var n := int(row.get("n", 1))
	match String(row.get("when", "")):
		"beaten":
			return int(state(profile).get("beaten", 0)) >= n
		"stars":
			return total_stars(profile) >= n
		"feats":
			return feats_done(profile) >= n
	return false


## The reward rows newly met (each given once ever). Lines.
static func _rewards(profile, s: Dictionary) -> Array:
	var Tr = load("res://scripts/tutorial/training.gd")
	var lines: Array = []
	var given: Array = s["given"]
	for row in REWARDS:
		var g := String(row["give"])
		if given.has(g) or not reward_met(profile, row):
			continue
		given.append(g)
		lines.append_array(Tr.give_reward(profile, g, s["used"], String(s.get("armor", ""))))
	var first: Dictionary = Tr.state(profile)["first"]
	if not first.is_empty():
		first["rewards"] = given.duplicate()
	return lines


## The gym tile's line.
static func tile_line(profile) -> String:
	if profile == null:
		return String(TEXT["tile_new"])
	if finished(profile):
		return String(TEXT["tile_done"]) % [total_stars(profile), PHASES.size() * 3]
	var ph := next_phase(profile)
	var at := resume_step(profile, ph)
	if at > 0:
		return String(TEXT["tile_at"]) % [String(PHASES[ph]["short"]), at + 1]
	if ph == 2 and bool(state(profile)["ph"][0]["skipped"]):
		return String(TEXT["tile_skipped"])
	if ph == 0:
		return String(TEXT["tile_new"])
	return String(TEXT["tile_next"]) % String(PHASES[ph]["name"])


## The room for a phase (arena.gd plan): phase 1 the training floor's six
## rooms, phase 2 the gauntlet drawn afresh (training_rooms.gd; the draw is
## kept on the event as "pick", so the run plays the same rooms), the final
## the arena (training_arena.gd: the sand inside the stands).
static func plan_for(ev: Dictionary, room: Rect2) -> Dictionary:
	var ph := clampi(int(ev.get("phase", 0)), 0, PHASES.size() - 1)
	if bool(ev.get("opening", false)) and String(ev.get("opening_at", "")) == "arena":
		return ArenaScript.plan_for(room)  # (the new opening's tournament: the city arena, opening_run.gd _to_arena)
	if bool(ev.get("opening", false)):
		var op := Rooms.build(load("res://scripts/opening/scene_rooms.gd").chain())  # (the new opening's editor scenes: scene_rooms.gd)
		op["stair"] = (op["arena"] as Rect2).position - Vector2(4000.0, 4000.0)  # (no stair under the court: the run ends at the shrine)
		return op
	if ph == 0:
		return Rooms.build(Rooms.floor1())
	if ph == 1:
		if not (ev.get("pick") is Array) or (ev["pick"] as Array).size() != Rooms.SLOTS.size():
			var pick: Array = []
			for s in Rooms.SLOTS:
				pick.append(randi() % (Rooms.GAUNTLET[s] as Array).size())
			ev["pick"] = pick
		return Rooms.build(Rooms.gauntlet(ev["pick"]))
	return ArenaScript.plan_for(room)


## Starts the tournament's next phase from code (the opening, on arriving
## at the home station): the phase not yet done, from where it was left.
## "" if begun, else why not.
static func start_next(main, station := "") -> String:
	if main == null or main.profile == null or main.arena == null:
		return "?"
	var prof = main.profile
	var S = load("res://scripts/train/stations.gd")
	if station == "":
		station = String(load("res://scripts/train/travel.gd").home(prof))
	var ph := next_phase(prof)
	return main.arena.start(S.basics_event(station, ph, resume_step(prof, ph)))


# --- the run (one phase a sitting: arena.gd owns it) ------------------------------------------

var arena
var main
var phase := 0
var parts: Array = []
var i := 0  # the part being done
var t := 0.0  # seconds on it
var run_t := 0.0  # seconds this run (the part already played carries on in the record)
var next_hint := 0.0
var n := 0  # how many of it done
var seen := false  # (belt) the wheel opened
var _hits := 0  # the target's hits seen so far
var _base := 0
var _foes: Array = []
var _foes_due := false  # the part's sparring foes wait until you're in its room
var _lent := ""
var lent_weapons: Array = []
var two_w := ""
var _keep := {}
# The run's score: hits taken, parries, perfect parries, the puzzle's
# wrong answers, rivals beaten.
var hits := 0
var _hp_last := 0.0
var _hit_gap := 0.0
var parries0 := 0
var perfects0 := 0
var fails := 0
var _was_locked := false
var puzzle_done := false
var beaten := 0
var lost := false
var paid := {}  # part ids whose essence is paid (the record's, and this run's)
var new_paid: Array = []
# The rooms (phases 1 and 2: training_floor.gd) or the arena (the final:
# training_arena.gd); the final's rival.
var floor = null
var ring = null
var bout_body = null
var bout_sent := false  # this bout's rival has stepped up
var bout_name := ""
var bout_wait := 0.0
var bout_line: Array = []  # the roster's picks for this final
var mark_part := ""  # the practice mark's body part ("" when none is lent)
var hazards: Array = []  # the traps laid by the training (warnings drawn by arena.gd)
var names_used: Array = []  # the rivals' names so far this run
var said := {}  # the rooms the Entity has spoken in


## Begins phase `ph` at step `from` (Resume), the arena already set up.
func begin(a, ph := 0, from := 0) -> void:
	arena = a
	main = a.main
	phase = clampi(ph, 0, PHASES.size() - 1)
	parts = parts_of(phase)
	var p = main.player
	_keep = {"offhand": p.gear.get("offhand", {}).duplicate(true), "items": p.items.duplicate(), "essence": main.run_essence.duplicate(), "item_sel": p.item_sel,
		"melee": p.gear.get("melee", {}).duplicate(true), "ranged": p.gear.get("ranged", {}).duplicate(true), "weapon": String(p.weapon)}
	main.run_essence = {}  # (the counter starts empty: what the rooms give fills it)
	if main.profile != null:
		paid = state(main.profile)["paid"].duplicate()
	if phase == 0:
		# Every past can do every step: an empty weapon slot is lent the basic piece.
		for slot in ["melee", "ranged"]:
			if p.gear_id(slot) == "":
				p.gear[slot] = BasicGift.piece(slot)
				lent_weapons.append(slot)
		if not lent_weapons.is_empty():
			p.refresh_gear()
	_hp_last = p.hp
	parries0 = arena.parries
	perfects0 = arena.perfects
	main.tip(String(PHASES[phase]["tip"]))  # (the Entity's first-time word for the phase)
	var laid: Array = main.floor_plan.get("training_rooms", []) if main.get("floor_plan") is Dictionary else []
	if phase < 2 and not laid.is_empty():
		floor = FloorScript.new()
		main.add_child(floor)
		floor.setup(main, self, laid, phase)
	elif phase == 2:
		ring = ArenaScript.new()
		main.add_child(ring)
		ring.setup(main, self)
		bout_line = pick_bouts()
		main.GuideScript.say_text(String(SAY["final"]), true)
	i = -1
	var from_k := clampi(from, 0, steps_of(phase).size() - 1)
	var first := step_start(phase, from_k)
	if floor != null and from_k > 0:
		floor.skip_to(int(parts[first].get("room", 0)))
	_enter(first)


## The final's three rivals, drawn from the roster (each bout from its own
## two, at random: the line-up changes from run to run).
static func pick_bouts() -> Array:
	var out: Array = []
	for b in BOUTS:
		var from: Array = b["from"]
		out.append(String(from[randi() % from.size()]))
	return out


## The part being done ({} once over).
func step() -> Dictionary:
	return parts[i] if i >= 0 and i < parts.size() else {}


## The kind of the part being done ("" once over).
func part_kind() -> String:
	return String(step().get("kind", ""))


## The step (index) being done.
func step_at() -> int:
	return step_index(phase, step()) if not step().is_empty() else steps_of(phase).size() - 1


func _enter(k: int) -> void:
	i = k
	t = 0.0
	n = 0
	seen = false
	next_hint = HINT_AFTER
	var d := step()
	var p = main.player
	_foes_due = not (d.get("foes", []) as Array).is_empty()
	if not _foes_due:
		_set_foes([], 1.0, d)
	_lend(String(d.get("lend", "")))
	if bool(d.get("free_hand", false)):
		_free_hand(p)
	for id in d.get("give", []):
		p.add_item(String(id))
	if float(d.get("carry", 0.0)) > 0.0:
		_top_up(p)
	var hold := String(d.get("hold", ""))
	if hold != "" and String(_weapons().WEAPONS.get(String(p.weapon), {}).get("slot", "")) != hold:
		var g = p.gear.get(hold, {})
		if g is Dictionary and not g.is_empty():
			p.pending_weapon = Gear.base_id(g)
	match String(d.get("kind", "")):
		"parry":
			_base = arena.parries
		"block":
			_base = int(p.blocked)
		"belt":
			_base = arena._items_held(p)
			if floor != null:
				floor.raise_mist()
		"target":
			_hits = int(floor.props["target"].hits_taken) if floor != null and floor.props.has("target") else 0
		"crack_mark":
			_lend_mark(p)
			if floor != null:
				floor.lead_shown = 0.01
				floor.soak_view = soak_shares()
				if mark_part != "":
					main.fx_text(p.global_position + Vector2(0, -70), String(floor.TEXT["lead_part"]) % String(Bonds.PART_NAMES.get(mark_part, mark_part)).to_lower(), floor.LOOK["lead"])
		"bank":
			if floor != null:
				floor.open_stair()
		"wave":
			if floor != null and int(d.get("wave", 0)) > 0:
				floor._send_wave(int(d.get("room", 0)), int(d.get("wave", 0)))
		"puzzle":
			fails = 0
			_was_locked = false
		"bout":
			bout_wait = 1.4 if k == 0 else 0.6
			bout_body = null
			bout_sent = false
			bout_name = ""
			if ring != null:
				ring.set_bout(int(d.get("bout", 0)))
	arena.queue_redraw()


## A room walked into for the first time (training_floor.gd): the Entity's
## one line for it.
func room_entered(_k: int, room: Dictionary) -> void:
	var key := String(room.get("slot", "")) if phase == 1 else String(room.get("id", ""))
	if key == "stair" and phase == 1:
		key = "stair2"
	if SAY.has(key) and not said.has(key):
		said[key] = true
		main.GuideScript.say_text(String(SAY[key]), true)


## Each frame (arena.gd): the score, then the part's action; done, the next.
func tick(delta: float, p) -> void:
	if i >= parts.size() or lost:
		return
	t += delta
	run_t += delta
	var d := step()
	_watch_hits(delta, p, d)
	if floor != null:
		floor.tick(delta, p)
	if ring != null:
		ring.tick(delta, p)
	if float(d.get("carry", 0.0)) > 0.0:
		_top_up(p)
	if _foes_due and (floor == null or floor.room_at == int(d.get("room", 0))):
		_foes_due = false
		_set_foes(d.get("foes", []), float(d.get("weak", 1.0)), d)
	_refill_foes(delta, d)
	if _check(d, p, delta):
		_part_done(p)
		return
	if t >= next_hint and d.has("hint"):
		next_hint = t + HINT_AGAIN
		main.GuideScript.say_text(words(d, "hint"), true)


## A hit: health lost to a blow, a trap or a spell (a part that needs you
## hit, like blocking, doesn't count it; nor the mist, or a fall's bump).
func _watch_hits(delta: float, p, d: Dictionary) -> void:
	_hit_gap = maxf(0.0, _hit_gap - delta)
	var in_mist: bool = floor != null and floor.mist_on and floor.mist_rect().has_point(p.global_position)
	if p.hp < _hp_last - 0.5 and _hit_gap <= 0.0 and not bool(d.get("free_hits", false)) and not in_mist:
		hits += 1
		_hit_gap = HIT_GAP
	_hp_last = p.hp


func _check(d: Dictionary, p, delta: float) -> bool:
	var need := int(d.get("need", 1))
	var room := int(d.get("room", 0))
	match String(d.get("kind", "")):
		"cross":
			if floor == null:
				return true
			n = floor.crossed(room, [int(d.get("band", 0))])
			return n >= 1
		"lanes":
			if floor == null:
				return true
			n = floor.crossed(room, d.get("bands", []))
			return n >= need
		"shield":
			if floor == null or not floor.props.has("shield"):
				return true
			var sh = floor.props["shield"]
			sh.want = String(p.gear_id("melee"))
			return bool(sh.broken)
		"bell":
			if floor == null or not floor.props.has("bell"):
				return true
			var bl = floor.props["bell"]
			bl.active = true
			return bool(bl.rung)
		"target":
			if floor == null or not floor.props.has("target"):
				return true
			var tg = floor.props["target"]
			var total := int(tg.hits_taken)
			if total > _hits:
				# (a bow or sling at full draw; a crossbow's bolt or a pistol's shot, any that lands)
				if _slot(p) == "ranged" and (String(p.wkind()) != "bow" or bool(p.last_draw_full)):
					n += 1
				_hits = total
			if n >= need:
				floor.lower_bridge()
				return true
			return false
		"braziers":
			if floor == null:
				return true
			n = floor.lit_count()
			return n >= need
		"vines":
			if floor == null:
				return true
			var vw: Dictionary = floor.wall("vines")
			return vw.is_empty() or bool(vw["broken"])
		"parry":
			n = arena.parries - _base
			return n >= need
		"block":
			n = int(p.blocked) - _base
			return n >= need
		"belt":
			var past: bool = floor == null or floor.mist_rect() == Rect2() or p.global_position.x > floor.mist_rect().end.x
			var held: int = arena._items_held(p)
			if not past:
				seen = false  # (what's drunk before crossing the mist doesn't count)
			elif held < _base and seen:
				n += _base - held  # (an item used from the belt, after the wheel)
			_base = held
			if past and bool(p.ring_open):
				seen = true
			return seen and n >= need
		"crack_mark":
			if floor == null:
				return true
			var cw: Dictionary = floor.wall("crack")
			return cw.is_empty() or bool(cw["broken"])
		"bank":
			if floor == null:
				return true
			if floor.bank.is_empty() and floor.at_stair(p):
				floor.start_bank(p)
			return floor.bank_done()
		"wave":
			if floor == null:
				return true
			var w := int(d.get("wave", 0))
			if not floor.waves_sent.has("%d:%d" % [room, w]):
				return false  # (the den not walked into yet)
			n = floor.mobs.size() - floor.wave_left()
			return floor.wave_left() == 0
		"cross_room":
			if floor == null:
				return true
			var span: Vector2 = floor.trap_span(room)
			if p.global_position.x < span.x and floor.room_of(p.global_position) == room:
				floor.trap_start[room] = true  # (walked in on the near side of the traps)
			return floor.trap_start.has(room) and p.global_position.x > span.y
		"puzzle":
			var pz = main.puzzle
			if pz == null or String(pz.kind) == "":
				return true  # (no puzzle could be laid: nothing to wait for)
			var lk: bool = bool(pz.locked)
			if lk and not _was_locked:
				fails += 1
			_was_locked = lk
			if bool(pz.solved):
				puzzle_done = true
				return true
			return false
		"gate":
			if floor == null:
				return true
			return floor.gate_passed()
		"bout":
			if not bout_sent:
				bout_wait -= delta
				if bout_wait <= 0.0:
					bout_sent = true
					_send_bout(int(d.get("bout", 0)))
				return false
			# (a rival that yielded is freed: a freed body reads as null, so it's
			# whether one was sent that tells a bout begun from one not begun)
			if bout_body == null or not is_instance_valid(bout_body) or bool(bout_body.get("dead")) or bool(bout_body.get("standing")):
				beaten += 1
				if pays():
					arena._gain(String(Towers.TOWERS.get(main.tower, {}).get("essence", "air")), float(load("res://scripts/tutorial/training.gd").USUAL["round"]))
				bout_body = null
				return true
			return false
	return false


func _part_done(p) -> void:
	var d := step()
	var id := String(d.get("id", ""))
	if d.has("essence"):
		show_essence(String(d.get("essence", "air")), STEP_ESSENCE, p.global_position)
		if not paid.has(id):
			arena._gain(String(d.get("essence", "air")), STEP_ESSENCE)
	if not paid.has(id):
		paid[id] = true  # (a part's essence, and its creatures' and rival's, only the first time)
		new_paid.append(id)
	main.fx_ring(p.global_position, Color(1.0, 0.86, 0.45), 46.0, 0.4, 4.0)
	main.fx_text(p.global_position + Vector2(0, -44), TEXT["step_done"], Color(1.0, 0.86, 0.45))
	main.sfx("chime", 1.1, -4.0, 0.0)
	# The room's door: a part that "opens" it, or the room's last part.
	if floor != null:
		var nxt: Dictionary = parts[i + 1] if i + 1 < parts.size() else {}
		var room := int(d.get("room", 0))
		if bool(d.get("opens", false)) or (not nxt.is_empty() and int(nxt.get("room", 0)) != room and not _opened_earlier(room)):
			floor.open_exit(room)
	if i + 1 >= parts.size():
		i = parts.size()
		_clear_foes()
		_clear_course()
		_drop_mark()
		arena.finish(result(true))
		return
	if String(d.get("kind", "")) == "bout":
		_whole(p)  # (made whole between bouts)
	_enter(i + 1)


## Whether a part before this one in room `room` already opened its door.
func _opened_earlier(room: int) -> bool:
	for k in i:
		if int(parts[k].get("room", -1)) == room and bool(parts[k].get("opens", false)):
			return true
	return false


## Essence shown flying to the counter (the climber's carried essence: the
## bank empties it at the stair). What the result pays is apart from it
## (arena._gain, the first time only).
func show_essence(kind: String, amount: float, from: Vector2) -> void:
	if amount <= 0.0 or main == null:
		return
	main.run_essence[kind] = float(main.run_essence.get(kind, 0.0)) + amount
	if main.fx != null and main.player != null:
		main.fx.motes(from + Vector2(0, -10), Essence.color(kind), int(ceil(amount)), main.player)


## The body's shares of what it did (the shrine's outline: 0..1 of the most).
func soak_shares() -> Dictionary:
	var tally := {}
	var src: Array = [main.run_soak]
	if main.profile != null:
		src.append(load("res://scripts/tutorial/training.gd").state(main.profile)["soak"])
		src.append(main.profile.soak)
	var most := 0.0
	for dct in src:
		for part in dct:
			tally[part] = float(tally.get(part, 0.0)) + float(dct[part])
	for part in Bonds.PARTS:
		most = maxf(most, float(tally.get(part, 0.0)))
	var out := {}
	for part in Bonds.PARTS:
		out[part] = float(tally.get(part, 0.0)) / most if most > 0.0 else 0.0
	return out


## The part being done still pays its essence (its first time).
func pays() -> bool:
	return not paid.has(String(step().get("id", "")))


## The run as a result for arena.gd (`done`: the phase finished).
func result(done: bool) -> Dictionary:
	return {"done": done, "phase": phase, "at": reached(), "t": run_t, "hits": hits, "parries": arena.parries - parries0, "perfects": arena.perfects - perfects0,
		"fails": fails, "puzzle": puzzle_done, "beaten": beaten, "paid": new_paid.duplicate(), "lost": lost}


## A blow that would fell the climber (arena.gd spare): in phases 1 and 2
## they stand again whole; in the final they yield and it ends.
func spare() -> void:
	var p = main.player
	if phase < 2 or i >= parts.size():
		if p != null:
			p.hp = p.max_health()
			_hp_last = p.hp
		return
	if lost:
		return
	lost = true
	if bout_body != null and is_instance_valid(bout_body) and bout_body.has_method("stand_down"):
		bout_body.stand_down()
	arena.finish.call_deferred(result(true))  # (the final is played: the Grace comes win or lose)


## A fall into a pit (arena.gd catch_fall): back on the lip.
func catch_fall() -> bool:
	return floor != null and floor.catch_fall()


## A melee swing (player.gd): the gauntlet's gate takes it.
func strike(from: Vector2, dir: Vector2, reach: float, arc_deg: float, heavy: bool, hits_n: int) -> void:
	if floor != null:
		floor.strike(from, dir, reach, arc_deg, heavy, hits_n)


## A rival yielded (arena.gd on_yield): a caster or the final's rival.
func on_yield(_body) -> void:
	pass  # (the part sees them standing: _check)


## The line at the top: where you are and what to do, in your own keys.
func hud_text() -> String:
	var d := step()
	if d.is_empty():
		return String(TEXT["done_title"]) % (phase + 1)
	var goal := words(d, "goal")
	if String(d.get("kind", "")) == "bank" and floor != null and not floor.bank.is_empty():
		goal = String(TEXT["banking"])
	if String(d.get("kind", "")) == "bout":
		var who := bout_name if bout_name != "" else String(ROSTER.get(bout_line[int(d.get("bout", 0))] if int(d.get("bout", 0)) < bout_line.size() else "", BOUTS[clampi(int(d.get("bout", 0)), 0, BOUTS.size() - 1)])["who"])
		goal = goal % who
	var need := int(d.get("need", 0))
	if String(d.get("kind", "")) == "wave" and floor != null:
		need = floor.mobs.size()
	var count := ""
	if need > 1:
		count = "  ·  " + String(TEXT["count"]) % [mini(n, need), need]
	var line := String(TEXT["hud"]) % [phase + 1, String(steps_of(phase)[step_at()]["name"]), step_at() + 1, steps_of(phase).size(), goal, count]
	return Abilities.fill(main, line)


## Where the part being done wants you (an arrow at the screen's edge points
## there while it's off the screen: arena.gd ArenaLine), or Vector2.INF.
func goal_point() -> Vector2:
	var d := step()
	if d.is_empty() or floor == null:
		return Vector2.INF
	var room := int(d.get("room", 0))
	if room < 0 or room >= floor.rooms.size():
		return Vector2.INF
	var r: Dictionary = floor.rooms[room]
	var bands: Array = r["bands"]
	match String(d.get("kind", "")):
		"cross":
			var k := int(d.get("band", 0))
			return (bands[k]["rect"] as Rect2).get_center() if k < bands.size() else Vector2.INF
		"lanes":
			for k in d.get("bands", []):
				if not bool(floor.bands.get("%d:%d" % [room, int(k)], {}).get("crossed", false)):
					return (bands[int(k)]["rect"] as Rect2).get_center()
		"shield", "bell", "target":
			var look: String = {"shield": "shield", "bell": "bell", "target": "target"}[String(d["kind"])]
			if floor.props.has(look) and is_instance_valid(floor.props[look]):
				return floor.props[look].global_position
		"braziers":
			for b in floor.braziers:
				if not b["lit"]:
					return b["pos"]
		"vines", "crack_mark":
			var w: Dictionary = floor.wall("vines" if String(d["kind"]) == "vines" else "crack")
			if not w.is_empty():
				return (w["rect"] as Rect2).get_center()
		"belt":
			var mr: Rect2 = floor.mist_rect()
			return Vector2(mr.end.x + 40.0, mr.get_center().y) if mr.has_area() else Vector2.INF
		"bank", "gate":
			return main.stair_pos
		"cross_room":
			return Vector2((r["rect"] as Rect2).end.x - 20.0, (r["rect"] as Rect2).get_center().y)
		"parry", "block", "wave", "puzzle":
			if floor.room_at != room:
				return (r["rect"] as Rect2).get_center()
	return Vector2.INF


## The chips under the line: the practice mark's pool (the shrine and the
## stair), the crowd (the final).
func chips() -> Array:
	var out: Array = []
	if mark_part != "" and main.player != null and main.player.bonds.has(mark_part):
		var b = main.player.bonds[mark_part]
		var cap: float = b.capacity()
		out.append({"id": "practice_pool", "text": String(TEXT["pool"]) % [int(round(b.essence)), int(round(cap))], "gauge": clampf(b.essence / maxf(cap, 0.01), 0.0, 1.0),
			"gauge_color": Color(0.55, 0.75, 1.0), "color": Color(0.8, 0.88, 1.0), "edge": UI.GILT})
	if ring != null:
		out.append({"id": "crowd", "text": String(TEXT["crowd"]), "gauge": clampf(float(ring.crowd), 0.0, 1.0), "gauge_color": Color(1.0, 0.78, 0.35),
			"color": UI.GILT_HI, "edge": UI.GILT, "pulse": float(ring.crowd) >= 1.0})
	return out


## The step to resume from if the run is left now.
func reached() -> int:
	return clampi(step_at(), 0, steps_of(phase).size() - 1)


# --- what each part sets up ---------------------------------------------------------------------

## Where the weapon in hand is carried: "fists", "melee" or "ranged".
func _slot(p) -> String:
	return String(_weapons().WEAPONS.get(String(p.weapon), {}).get("slot", ""))


## The phase is over: its traps and rooms go.
func _clear_course() -> void:
	hazards = []
	if main.get("traps") != null and not (main.traps as Array).is_empty():
		main.traps = []
		if main.trap_view != null:
			main.trap_view.reset()
	if not (main.chasms as Array).is_empty():
		main.grid.set_chasms([])
	if floor != null and is_instance_valid(floor):
		floor.clear()
		floor.queue_free()
	floor = null
	if ring != null and is_instance_valid(ring):
		ring.clear()
		ring.queue_free()
	ring = null


## One of the final's rivals steps up (the roster's pick for this bout); the
## herald calls them from the Noble's box.
func _send_bout(k: int) -> void:
	var room: Rect2 = main.OPEN_ROOM
	var key: String = bout_line[k] if k < bout_line.size() else String(BOUTS[k]["from"][0])
	var b: Dictionary = ROSTER.get(key, ROSTER["spear"])
	var at := Vector2(room.get_center().x, room.position.y + 150.0)
	if ring != null:
		at = ring.gate_spot(main.player)
	bout_body = _rival_body(b, at, k + 1)
	if bout_body == null:
		beaten += 1  # (no rival could be made: the bout is given)
		return
	bout_name = String(bout_body.rival_name)
	main.fx_ring(bout_body.global_position, Color(1.0, 0.8, 0.5), 44.0, 0.4, 3.0)
	var call := String(BOUTS[clampi(k, 0, BOUTS.size() - 1)]["herald"]) % bout_name
	main.banner = {"title": (String(TEXT["bout_banner"]) % [k + 1, BOUTS.size()]).to_upper(), "lines": [String(TEXT["herald"]) % call], "t": 3.0}
	if ring != null:
		ring.herald_t = 2.6
	main.sfx("gong", 1.0, -4.0, 0.0)
	main.sfx("on_guard", 1.0, -6.0, 0.0)


## A rival climber's body for the course or the final (rival.gd): its
## weapon, armour and marks from `b`, its health and blows scaled, its
## spells winding up slowly; it yields when beaten.
func _rival_body(b: Dictionary, at: Vector2, seed_n: int):
	if main.get("rivals") == null:
		return null
	var rec: Dictionary = main.rivals.new_rival(1, "")
	for tries in 6:
		if not names_used.has(String(rec.get("name", ""))):
			break
		rec = main.rivals.new_rival(1, "")  # (a different climber each bout)
	names_used.append(String(rec.get("name", "")))
	rec["weapon"] = String(b.get("weapon", "sword"))
	var bl: Array = []
	for m in b.get("marks", []):
		bl.append([_mark_bond(String(m[0]), seed_n), String(m[1]), int(m[2])])
	rec["bonds"] = bl
	var arm = Gear.make(String(b.get("armor", "")))
	rec["gear"] = [Gear.code(arm)] if arm is Dictionary and not arm.is_empty() else []
	var body = load("res://scripts/combat/rival.gd").new()
	body.setup_rival(main, main.rivals.body_data(rec), false, arena)
	body.position = main.grid.clear_spot(at, body.radius, [])
	if main.player != null:
		body.face = (main.player.global_position - body.position).normalized()
	main.add_child(body)
	body.max_hp *= float(b.get("hp", 1.0))
	body.hp = body.max_hp
	body.dmg *= float(b.get("dmg", 1.0))
	body.spell_wind_k = float(b.get("wind", 1.0))
	body.aware = true
	body.notice_t = 0.0
	return body


## A rival's bond: "home" one of the home tower's essence, "any" another.
func _mark_bond(how: String, k: int) -> String:
	var kind := String(Towers.TOWERS.get(main.tower, {}).get("essence", "air"))
	var ids: Array = Bonds.BONDS.keys()
	var own: Array = ids.filter(func(b): return String(Bonds.BONDS[b].get("affinity", "")) == kind)
	if how == "home" and not own.is_empty():
		return String(own[k % own.size()])
	var other: Array = ids.filter(func(b): return not own.has(b))
	return String(other[(k * 5) % other.size()]) if not other.is_empty() else String(ids[0])


## The practice mark: lent on the part the first mark is likeliest to take
## (what the body did most, here and in training so far), at step 1, full.
func _lend_mark(p) -> void:
	_drop_mark()
	var id := String(PRACTICE_MARK.get(main.tower, "hunter"))
	if not Bonds.BONDS.has(id):
		return
	var part := lead_part()
	if p.bonds.has(part):
		return  # (a climber who already has a mark there casts their own)
	var b = BondScript.new(id, part)
	b.step = 1
	b.essence = b.capacity()
	p.bonds[part] = b
	mark_part = part
	if main.touch != null:
		main.touch.queue_redraw()


## Where the first mark would most likely appear: the part that did the
## most (this run, and training's soak kept toward it).
func lead_part() -> String:
	var tally := {}
	var src: Array = [main.run_soak]
	if main.profile != null:
		src.append(load("res://scripts/tutorial/training.gd").state(main.profile)["soak"])
		src.append(main.profile.soak)
	for dct in src:
		for part in dct:
			tally[part] = float(tally.get(part, 0.0)) + float(dct[part])
	var best := "hand"
	var most := -1.0
	for part in Bonds.PARTS:
		var v := float(tally.get(part, 0.0))
		if v > most and (main.player == null or not main.player.bonds.has(part)):
			most = v
			best = String(part)
	return best


func _drop_mark() -> void:
	if mark_part == "" or main == null or main.player == null:
		return
	var p = main.player
	p.bonds.erase(mark_part)
	if String(p.cast_part) == mark_part:
		p.cast_part = ""
		p.cast_t = 0.0
	main.fx_text(p.global_position + Vector2(0, -52), TEXT["mark_gone"], Color(0.8, 0.85, 1.0))
	mark_part = ""
	if main.touch != null:
		main.touch.queue_redraw()


func _whole(p) -> void:
	p.hp = p.max_health()
	p.rest_fatigue()
	p.sta = p.max_sta
	p.states.clear()
	p.poison_t = 0.0
	_hp_last = p.hp
	arena._fill_marks(p)


# --- the words: the climber's own weapons ----------------------------------------------------

## A part's words (field "goal", "say" or "hint") for this climber: the
## variant for their weapons if the part has one, the weapons named.
func words(d: Dictionary, field: String) -> String:
	var p = main.player if main != null else null
	var melee := String(p.gear_id("melee")) if p != null else ""
	var ranged := String(p.gear_id("ranged")) if p != null else ""
	var text := fill_words(pick_words(d, field, variant_for(d, ranged, two_w)), melee, ranged, two_w)
	if text.contains("{mark_"):
		var part := mark_part if mark_part != "" else lead_part()
		text = text.replace("{mark_part}", String(Bonds.PART_NAMES.get(part, part)).to_lower())
		var key: String = Abilities.press(main, part)
		var b = main.player.bonds.get(part) if main.player != null else null
		if Abilities.mode(main) == 2 and b != null:
			key = String(TEXT["mark_button"]) % String(b.spell().get("name", ""))  # (a phone: the button by its spell's name, as it's drawn)
		text = text.replace("{mark_key}", key)
	return text


## Which words a part uses for these weapons: "sling", "crossbow" or "gun"
## on the ranged part (a bow: ""), "lent" on a free-hand part when a
## two-handed melee weapon was swapped for the lent sword.
static func variant_for(d: Dictionary, ranged: String, two := "") -> String:
	match String(d.get("kind", "")):
		"ranged", "target":
			var w: Dictionary = _weapons().WEAPONS.get(ranged, {})
			if bool(w.get("stone", false)):
				return "sling"
			match String(w.get("kind", "")):
				"crossbow":
					return "crossbow"
				"gun":
					return "gun"
	if bool(d.get("free_hand", false)) and two != "":
		return "lent"
	return ""


## The field's words for a variant (the plain words when it has none).
static func pick_words(d: Dictionary, field: String, variant: String) -> String:
	if variant != "" and d.has(field + "_" + variant):
		return String(d[field + "_" + variant])
	return String(d.get(field, ""))


## Names the weapons in a part's words: {melee_w}, {ranged_w}, {two_w} and a
## pistol's {shots} (keys and pronouns are filled after, by the Entity).
static func fill_words(text: String, melee: String, ranged: String, two := "") -> String:
	var W = _weapons()
	var name_of := func(id: String, fallback: String) -> String:
		return String(W.WEAPONS.get(id, W.WEAPONS[fallback])["name"]).to_lower()
	text = text.replace("{melee_w}", name_of.call(melee, W.START_MELEE))
	text = text.replace("{ranged_w}", name_of.call(ranged, W.START_RANGED))
	text = text.replace("{two_w}", name_of.call(two, "greatsword"))
	var shots := int(W.WEAPONS.get(ranged, {}).get("shots", 1))
	text = text.replace("{shots}", String(TEXT["shots_one"]) if shots <= 1 else String(TEXT["shots_many"]) % shots)
	return text


static func _weapons():
	return Weapons


## A part's sparring foes ("foes", soft by "weak"), at its room's spot
## ("spot": a map letter) or somewhere clear.
func _set_foes(kinds: Array, weak: float, d := {}) -> void:
	if kinds == _foes:
		return
	_clear_foes()
	_foes = kinds.duplicate()
	arena.ev["weak"] = weak  # (arena.gd _spawn: a soft foe)
	arena.ev["foes"] = _foes.duplicate()
	for k in _foes:
		var e = arena._spawn(String(k), _foe_spot(d), true)
		if e != null:
			main.fx_burst(e.global_position, Vector2.UP, Color(0.9, 0.85, 0.7), 10, 120.0)


func _foe_spot(d: Dictionary) -> Vector2:
	if floor != null and d.has("spot"):
		var r: Dictionary = floor.rooms[clampi(int(d.get("room", 0)), 0, floor.rooms.size() - 1)]
		var list: Array = r["pos"].get(String(d["spot"]), [])
		if not list.is_empty():
			return list[0]
		return (r["rect"] as Rect2).get_center()
	return arena._spot()


## The practice foes in the room (the floor's props are "enemies" too, and
## stay; a wave's creatures, casters and rivals are counted on their own).
func foes() -> Array:
	var own: Array = []
	if floor != null:
		own = floor.mobs + floor.casters
	return main.enemies().filter(func(e): return String(e.kind) != "dummy" and not own.has(e) and e != bout_body)


func _clear_foes() -> void:
	for e in foes():
		if is_instance_valid(e):
			main.fx_burst(e.global_position, Vector2.UP, Color(0.9, 0.85, 0.7), 10, 120.0)
			e.queue_free()
			e.remove_from_group("enemies")
	main.foes_changed()
	_foes = []
	arena.ev["foes"] = []


## A practice foe felled comes back after a moment.
func _refill_foes(delta: float, d: Dictionary) -> void:
	var have := foes().size()
	if _foes.is_empty() or have >= _foes.size():
		return
	arena.refill_t -= delta
	if arena.refill_t <= 0.0:
		arena.refill_t = arena.REFILL
		arena._spawn(String(_foes[have % _foes.size()]), _foe_spot(d), true)


## A free hand for the off-hand parts: a melee weapon that needs both hands
## gives way to the basic sword, lent for the rest of the phase.
func _free_hand(p) -> void:
	var id := String(p.gear_id("melee"))
	if id == "" or not Offhand.two_handed(id):
		return
	two_w = id
	p.gear["melee"] = BasicGift.piece("melee")
	if not lent_weapons.has("melee"):
		lent_weapons.append("melee")
	if String(p.weapon) == id:
		p.pending_weapon = String(p.gear_id("melee"))
	p.refresh_gear()
	main.sfx("equip_sword", 1.0, -6.0, 0.0)


## An off-hand piece lent for the phase ("" keeps what's lent).
func _lend(id: String) -> void:
	if id == "" or id == _lent:
		return
	_lent = id
	var p = main.player
	p.gear["offhand"] = Gear.make(id)
	p.refresh_gear()
	main.sfx("equip_sword", 1.2, -6.0, 0.0)


## The powering part: the wand's pool full and a little essence carried.
func _top_up(p) -> void:
	var g = p.gear.get("offhand", {})
	if g is Dictionary:
		g.erase("charge")
	var k: String = ItemPool.kind(g)
	if k == "":
		k = "fire"
	var want := float(step().get("carry", 0.0))
	if ItemPool.carried(main) < want:
		main.run_essence[k] = float(main.run_essence.get(k, 0.0)) + want - ItemPool.carried(main)


## Put back what the phase lent (the real game starts the scene afresh;
## tests run it in place).
func restore() -> void:
	if main == null or main.player == null or _keep.is_empty():
		return
	_drop_mark()
	_clear_course()
	if main.puzzle != null and phase == 1:
		main.puzzle.clear()
	var p = main.player
	p.gear["offhand"] = _keep["offhand"]
	for slot in ["melee", "ranged"]:
		var g: Dictionary = _keep.get(slot, {})
		if g.is_empty():
			p.gear.erase(slot)
		else:
			p.gear[slot] = g
	var was := String(_keep.get("weapon", "fists"))
	p.weapon = was if p.slots().has(was) else (p.gear_id("melee") if p.gear_id("melee") != "" else "fists")
	p.pending_weapon = ""
	p.drawing = false
	if String(p.wkind()) == "melee":
		p.swing = p.wdata()["combo"][0]
	p.items = _keep["items"]
	p.item_sel = String(_keep["item_sel"])
	main.run_essence = _keep["essence"]
	p.item_power = {}
	p.refresh_gear()
	_keep = {}


## The Trainee title is earned only by finishing the training (phase 1),
## not by skipping it. Old saves that finished the six lessons count.
static func earned_title(profile) -> bool:
	if profile == null:
		return false
	return bool(state(profile)["ph"][0]["done"])  # (played through; old saves' six lessons, all done, count: _migrate)
