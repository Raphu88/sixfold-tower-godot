extends RefCounted
## THE FIRST TOURNAMENT, WHICH IS THE TRAINING. A new climber's start at
## their home station (the Noble's Grace needs it: training.gd), run in the
## station's arena (arena.gd, event type "basics") as THREE PHASES, each its
## own entry on the card (Begin, Resume, Go through it again), each flowing
## from step to step without going back to the menu:
##
##   1  THE TRAINING FLOOR  a floor of the climber's home tower (floor 1's
##      hall in its style: first_hall.gd), taught in order: the course
##      (walk past spike plates, jump a gap, roll through darts), your
##      weapons in the owner's order (MELEE -> UNARMED -> RANGED: a combo's
##      finisher, the fists, a full draw or a shot), the OFF-HAND (a lent
##      wand: tap it, then hold to power it; bows, crossbows and two-handed
##      weapons leave no hand free: offhand.gd two_handed, so a two-handed
##      melee weapon gives way to the lent basic sword), parry and block (a
##      soft knight; a lent shield), the belt (the wheel, then a Healing
##      Vial), and how MARKS work: a practice mark lent for the phase (on the
##      part your first mark is likeliest to take), cast once, gone after.
##   2  THE OBSTACLE COURSE  what to expect in the home tower: a trap hall
##      (spike plates and a sweeping sluice, their warnings outlined), an
##      easy puzzle (the Hall of Bells, tier 1: puzzles/bells.gd), the home
##      station's summoned creatures (its starter monsters), then two low
##      marked casters (rival.gd bodies with a step 1 and a step 2 mark,
##      casting slowly with clear wind-ups) who yield when beaten.
##   3  THE FINAL  three rival bouts in a row, made whole between: two
##      unmarked (different weapons), then one with a mark at step 6.
##      Knocked down, you yield and the final ends. Finishing it (win or
##      lose) is what earns THE NOBLE'S GRACE.
##
## Nobody dies: in phases 1 and 2 a blow that would fell you leaves you
## standing; in the final you yield. STARS (1 to 3) score each phase:
## finished; few hits (STARS "few"); clean and quick ("clean" hits or fewer,
## within "par" seconds; the final: all three beaten and "clean"). The best
## stars are kept and shown on the card and at the end of each phase. FEATS
## (six, FEATS) are kept once earned and noted on the Renown Board's deeds.
## REWARDS (REWARDS) come once each, when the final has been finished (and a
## later run can still earn a row not earned yet): the current first
## tournament's ceiling, never more (slow growth).
##
## Each step has PARTS (PARTS: what it watches for, "kind"):
##   reach    touch the lit post ("must": "jump" / "roll" first); its
##            "hazards" (traps.gd kinds, outlined in warning colours) and
##            "chasm" (a gap across the hall, jumped) are laid as it begins
##   finisher, fists, ranged, wand, power, parry, block, belt
##            the moveset (as the old basic training: see _check)
##   mark     cast the lent practice mark once
##   puzzle   solve the Hall of Bells ("fails": wrong notes)
##   fell     fell every foe of its waves ("waves": "starter" rounds of the
##            home station: tournaments.gd LOCATIONS) or casters (CASTERS)
##   bout     the final's bout `bout` (BOUTS)
## and what it sets up ("dummies", "foes" with "weak", "lend", "free_hand",
## "carry", "hurt", "give", "hold", as before), and "essence": the kind a
## part done gives (STEP_ESSENCE of the usual; training.gd RATES "basics":
## a quarter, into the body, soaking toward where the first mark appears).
## A part's essence is paid only the first time it's done (Start over or a
## run again pays nothing more): the course's essence can't be farmed.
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

const Traps := preload("res://scripts/traps.gd")

## The three phases: their names, a short line, the steps (a name each, a
## part list in PARTS), the stars' rule and the first-time tip (entity.gd).
static var PHASES := [
	{"id": "training", "name": "The training floor", "short": "Training floor", "tip": "first_phase1",
		"line": "Every move, on a floor of your home tower",
		"steps": [{"id": "course", "name": "The course"}, {"id": "weapons", "name": "Your weapons"}, {"id": "offhand", "name": "The off-hand"},
			{"id": "guard", "name": "Parry and block"}, {"id": "belt", "name": "The belt"}, {"id": "mark", "name": "How marks work"}]},
	{"id": "course", "name": "The obstacle course", "short": "Obstacle course", "tip": "first_phase2",
		"line": "Traps, a puzzle, creatures and marked casters",
		"steps": [{"id": "tricks", "name": "Traps and a puzzle"}, {"id": "creatures", "name": "Summoned creatures"}, {"id": "casters", "name": "Marked casters"}]},
	{"id": "final", "name": "The final", "short": "The final", "tip": "first_phase3",
		"line": "Three rival climbers, one after another",
		"steps": [{"id": "bout1", "name": "First bout"}, {"id": "bout2", "name": "Second bout"}, {"id": "bout3", "name": "Third bout"}]},
]

## Stars for a finished phase, by phase: 2 stars at "few" hits or fewer; 3
## at "clean" or fewer within "par" seconds (0: no clock). "win": the final
## needs all three rivals beaten for more than one star.
static var STARS := [
	{"few": 6, "clean": 1, "par": 420.0},
	{"few": 5, "clean": 1, "par": 300.0},
	{"few": 6, "clean": 2, "par": 0.0, "win": true},
]
## A hit is counted once for every blow, trap or spell that hurts you (a
## gas cloud's ticks this far apart count once).
const HIT_GAP := 0.4

## Every part, in order, by phase and step (see the top).
static var PARTS := [
	# --- phase 1: the training floor ----------------------------------------------------------
	{"id": "walk", "phase": 0, "step": "course", "kind": "reach", "post": Vector2(360, 250), "essence": "air",
		"hazards": [{"kind": "spikes", "at": Vector2(250, 360)}, {"kind": "spikes", "at": Vector2(300, 305)}, {"kind": "spikes", "at": Vector2(215, 300)}],
		"goal": "Walk to the lit post with {move}. Step round the spikes",
		"say": "This is your tournament, and your training. First the course. Walk to the lit post with {move}. Those holes in the floor are spike plates: step on one and it bites. Walk round them.",
		"hint": "The lit post is next; an arrow at the edge points to it when it's off the screen. Walk with {move}, round the spike plates."},
	{"id": "jump", "phase": 0, "step": "course", "kind": "reach", "post": Vector2(600, 250), "must": "jump", "chasm": Rect2(440, -20, 46, 570), "essence": "air",
		"goal": "Jump the gap with {jump} while moving",
		"say": "A gap in the floor. Run at it and press {jump}: a jump while moving carries you across. Once you're off the ground you can't turn, but you can still parry.",
		"hint": "Walk toward the gap with {move} and press {jump} just before the edge."},
	{"id": "roll", "phase": 0, "step": "course", "kind": "reach", "post": Vector2(920, 330), "must": "roll", "essence": "air",
		"hazards": [{"kind": "dart", "at": Vector2(700, 110), "dir": Vector2.DOWN, "len": 10, "off": 0.0}, {"kind": "dart", "at": Vector2(780, 110), "dir": Vector2.DOWN, "len": 10, "off": 1.3}],
		"goal": "Roll through the darts with {roll}",
		"say": "Dart slots. The outline marks where they fly, and turns red just before. Press {roll} to roll a short way: nothing touches you mid-roll. Roll through the darts to the post. A roll costs stamina, the green bar.",
		"hint": "Press {roll} as you cross a dart's red line. Move with {move} as you press it to roll that way."},
	{"id": "finisher", "phase": 0, "step": "weapons", "kind": "finisher", "need": 1, "dummies": "near", "hold": "melee", "essence": "blade",
		"goal": "Strike a dummy with your {melee_w}: {attack} three times",
		"say": "Your weapons, melee first: your {melee_w}. {attack} strikes toward where you aim ({aim}). Press it again as each blow lands and they chain: the third, the finisher, hits hardest and breaks guards. Mashing runs your stamina dry.",
		"hint": "Stand by a dummy and press {attack} three times in a steady rhythm. Your {melee_w} must be in hand: swap with {weapon}."},
	{"id": "fists", "phase": 0, "step": "weapons", "kind": "fists", "need": 2, "dummies": "near", "essence": "blade",
		"goal": "Swap to your fists with {weapon}, then strike",
		"say": "You carry three weapons: your fists, your {melee_w} and your {ranged_w}. {weapon} swaps them. Fists next: quick, light, never lost. Land two blows.",
		"hint": "Press {weapon} until your fists are up (the slot at the top left shows what's in hand), then strike with {attack}."},
	{"id": "ranged", "phase": 0, "step": "weapons", "kind": "ranged", "need": 1, "dummies": "far", "essence": "blade",
		"goal": "Swap to your {ranged_w}: hold {attack}, let go at full draw",
		"say": "Now swap to your {ranged_w} with {weapon}. Hold {attack} to draw, let go to loose. Wait for the flash: a full draw flies furthest and hits hardest. Hit a far dummy.",
		"hint": "Swap with {weapon} until your {ranged_w} is out. Hold {attack} until a ring flashes, then let go aiming at a far dummy.",
		"goal_sling": "Swap to your sling: hold {attack}, let go at a full whirl",
		"say_sling": "Now swap to your sling with {weapon}. Hold {attack} to whirl it, let go to throw. Wait for the flash: a full whirl flies furthest. Hit a far dummy.",
		"hint_sling": "Swap with {weapon} until your sling is out. Hold {attack} until a ring flashes, then let go aiming at a far dummy.",
		"goal_crossbow": "Swap to your crossbow, then fire with {attack}",
		"say_crossbow": "Now swap to your crossbow with {weapon}. No drawing: {attack} fires a bolt at once, hard and fast. The reload can't be hurried, but you can walk meanwhile. Hit a far dummy.",
		"hint_crossbow": "Swap with {weapon} until your crossbow is out, aim at a far dummy and press {attack}.",
		"goal_gun": "Swap to your {ranged_w}, then fire with {attack}",
		"say_gun": "Now swap to your {ranged_w} with {weapon}. {attack} fires at once. It holds {shots}; empty, it reloads by itself while you walk slowly, and a roll or a swap starts the reload over. Hit a far dummy.",
		"hint_gun": "Swap with {weapon} until your {ranged_w} is out, aim at a far dummy and press {attack}. Empty, wait for the reload; don't roll."},
	{"id": "wand", "phase": 0, "step": "offhand", "kind": "wand", "need": 1, "dummies": "near", "lend": "cinder_wand", "free_hand": true, "essence": "fire",
		"goal": "Swap to your {melee_w}, then tap {offhand}",
		"say": "Your off-hand holds a second blade, a shield or a wand. I've lent you a wand. Bows, crossbows and two-handed weapons need both hands, so swap to your {melee_w} with {weapon}, then tap {offhand}.",
		"hint": "Bows and two-handed weapons put the off-hand away. Swap with {weapon} until your {melee_w} is out, then tap {offhand}.",
		"say_lent": "Your off-hand holds a second blade, a shield or a wand. I've lent you a wand. Your {two_w} needs both hands, so I've lent you a {melee_w} for now. Swap to it with {weapon}, then tap {offhand}.",
		"hint_lent": "Your {two_w} needs both hands, so I lent you a {melee_w}. Swap with {weapon} until it's out, then tap {offhand}."},
	{"id": "power", "phase": 0, "step": "offhand", "kind": "power", "need": 1, "dummies": "near", "lend": "cinder_wand", "carry": 12.0, "hold": "melee", "free_hand": true, "essence": "fire",
		"goal": "Hold {power} to power the wand",
		"say": "Items with essence carry a pool of their own. Hold {power} and the essence you carry powers the next use: the wand casts harder. I've given you a little essence to try it.",
		"hint": "Keep {power} held for half a second, then let go. Your {melee_w} must be in hand."},
	{"id": "parry", "phase": 0, "step": "guard", "kind": "parry", "need": 2, "foes": ["knight"], "weak": 0.2, "essence": "iron",
		"goal": "Press {parry} as the blow glints",
		"say": "Every blow glints a moment before it lands. Press {parry} on the glint: no damage, the attacker reels, and you get stamina back. Then strike while it reels: a riposte hits far harder.",
		"hint": "Watch the knight: a white star flashes just before its blow. Press {parry} right then, not before."},
	{"id": "block", "phase": 0, "step": "guard", "kind": "block", "need": 1, "foes": ["knight"], "weak": 0.2, "lend": "buckler", "hold": "melee", "free_hand": true, "essence": "iron", "free_hits": true,
		"goal": "Block a blow: keep {block}",
		"say": "I've swapped the wand for a shield, an off-hand piece too. Keep {parry} held after the glint and you block: blows from the front hurt far less, each costing stamina. A parry is still better.",
		"hint": "Face the knight and keep {parry} held as its blow lands. Hold your {melee_w} or fists: a bow puts the shield away."},
	{"id": "belt", "phase": 0, "step": "belt", "kind": "belt", "need": 1, "hurt": 0.6, "give": ["draught", "stamina"], "lend": "buckler", "essence": "water", "free_hits": true,
		"goal": "Hold {item} for the wheel, then drink the Healing Vial",
		"say": "Your belt holds vials and the like. Tap {item} to use the one shown. Hold {item} and the wheel opens and time slows: point at another and let go. Open the wheel, choose the Healing Vial, then drink it.",
		"hint": "Hold {item} until the wheel opens, point at the Healing Vial and let go. Then tap {item} to drink it."},
	{"id": "mark", "phase": 0, "step": "mark", "kind": "mark", "need": 1, "dummies": "near", "essence": "air",
		"goal": "Cast the practice mark: {mark_key}",
		"say": "Last, marks. On your first climb, floor 6 opens with the Regard: the guardian marks the body part you've used most. A mark casts spells, grows from use, and refills at each stair. For now I've lent you a practice mark on your {mark_part}. Cast it: {mark_key}.",
		"hint": "Press {mark_key} to cast the practice mark. Aim at a dummy if you like; casting it once is enough. It's gone when you leave."},
	# --- phase 2: the obstacle course --------------------------------------------------------
	{"id": "traps", "phase": 1, "step": "tricks", "kind": "reach", "post": Vector2(330, 120), "essence": "air",
		"hazards": [{"kind": "sluice", "at": Vector2(80, 300), "dir": Vector2.RIGHT, "len": 9, "off": 0.0}, {"kind": "spikes", "at": Vector2(170, 210)},
			{"kind": "spikes", "at": Vector2(250, 190)}, {"kind": "spikes", "at": Vector2(330, 220)}, {"kind": "flame", "at": Vector2(420, 180), "dir": Vector2.LEFT, "len": 2, "off": 1.0}],
		"goal": "Cross the trap hall to the lit post",
		"say": "Your home tower is full of traps. A sluice sweeps the hall; spike plates and a flame vent wait past it. I've outlined each one: they glow before they fire. Roll through the wave, step round the plates, reach the post.",
		"hint": "Wait for the wave to pass, or roll through it with {roll}. Step round the spike plates; the flame vent fires on a beat."},
	{"id": "puzzle", "phase": 1, "step": "tricks", "kind": "puzzle", "essence": "water",
		"goal": "Ring the bells back in the song's order",
		"say": "Every floor has a puzzle, and its stair waits on it. This one is the Hall of Bells. Walk in and the bells ring a song. Strike or shoot them back in the same order. The shell plays it again.",
		"hint": "Strike the conch shell in the middle to hear the song again, then strike the bells in that order with {attack}."},
	{"id": "creatures", "phase": 1, "step": "creatures", "kind": "fell", "waves": [0, 1], "weak": 0.6, "essence": "blade",
		"goal": "Fell the summoned creatures",
		"say": "Creatures of your home tower, summoned for the course. Watch for the glint before each blow: parry, roll, strike back.",
		"hint": "Fight one at a time: strike, roll out, strike again. Keep moving so they can't surround you."},
	{"id": "casters", "phase": 1, "step": "casters", "kind": "fell", "casters": true, "essence": "iron",
		"goal": "Beat the two marked casters: they yield",
		"say": "Two climbers with a young mark each. A caster winds up before every spell: its name flashes and a ring gathers. Roll out of the circle or the cone, then close in.",
		"hint": "When a spell's name flashes over a caster, roll clear. Strike them between spells."},
	# --- phase 3: the final ----------------------------------------------------------------------
	{"id": "bout1", "phase": 2, "step": "bout1", "kind": "bout", "bout": 0,
		"goal": "Beat %s: they yield",
		"say": "The final. Three rivals, one after another; your health is made whole between. Knocked down, you yield and it ends. Win or lose, the Noble grants you the Grace."},
	{"id": "bout2", "phase": 2, "step": "bout2", "kind": "bout", "bout": 1,
		"goal": "Beat %s: they yield",
		"say": "A different fighter. Watch how they move before you close in."},
	{"id": "bout3", "phase": 2, "step": "bout3", "kind": "bout", "bout": 2,
		"goal": "Beat %s: they yield",
		"say": "The last one carries a mark at step 6. Its spells wind up slowly: learn the flash, roll clear, then strike."},
]

## The final's rivals: their weapon and armour, marks ([bond, part, step];
## "home" for a bond of the home tower's essence), health and blows (times
## a rival's usual), and how slowly their spells wind up. Names come from
## rivals.gd (a different climber each time); "who" says what they are.
static var BOUTS := [
	{"who": "an unmarked spear fighter", "weapon": "spear", "armor": "leather", "marks": [], "hp": 0.6, "dmg": 0.6},
	{"who": "an unmarked archer", "weapon": "shortbow", "armor": "leather", "marks": [], "hp": 0.65, "dmg": 0.6},
	{"who": "a climber with a mark at step 6", "weapon": "sword", "armor": "chain", "marks": [["home", "hand", 6]], "hp": 0.55, "dmg": 0.65, "wind": 1.35},
]
## The course's marked casters: a young mark each, little health, soft
## blows, slow wind-ups (the casts read clearly).
static var CASTERS := [
	{"weapon": "fists", "marks": [["home", "hand", 1]], "hp": 0.35, "dmg": 0.5, "wind": 1.7},
	{"weapon": "dagger", "marks": [["any", "throat", 2]], "hp": 0.35, "dmg": 0.5, "wind": 1.7},
]
## The practice mark lent in phase 1, by home tower (a mark of its essence
## whose first spell is a plain cast).
static var PRACTICE_MARK := {"gryphon": "hunter", "kraken": "tidecaller", "wyvern": "blade_forger", "manticore": "venomist", "firebird": "flame_contractor", "chimera": "surgeon"}
## Where each phase begins (from the open room's top-left), and the bells'
## gallery in the obstacle course.
static var LAYOUT := {"start": [Vector2(170, 430), Vector2(170, 440), Vector2(560, 415)], "bells": Rect2(660, 110, 400, 400)}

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
	"card_what": "Your first tournament is your training. Each phase is played on its own; leave part way and your place is kept. Finish the final, win or lose, and the Noble grants you the Grace.",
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
	"stars_how": "Stars: 1 for finishing, 2 for few hits, 3 for a clean, quick run.",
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
	"hud": "Phase %d  ·  Step %d of %d%s\n%s",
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
		"That's every move. Next: the obstacle course, what your home tower will throw at you.",
		"That's what a tower holds. Next: the final, three rivals. The Grace comes win or lose.",
		"That's the tournament done. The Noble grants you the Grace: the towers are open to you.",
	],
	"end_say_again": "Done. Play any phase again for better stars and the feats you haven't got yet.",
	"bout_banner": "Bout %d of %d",
	"vs": "vs %s, %s",
	"shots_one": "one shot",
	"shots_many": "%d shots",
	"mark_gone": "The practice mark fades",
	"mark_button": "the %s button",
}


# --- the record (kept in renown.gd's state, which saves with the climber) ---------------------

## The record: {"done" (phase 1, kept for old saves), "skipped", "ph": a row
## a phase ({"done", "stars" (best), "at" (the step to resume), "run" (hits,
## time and counts so far of a run left part way), "skipped"}), "feats",
## "given" (reward rows), "beaten" (the best final), "paid" (parts whose
## essence was paid), "used" (blows by weapon, for the piece)}.
static func state(profile) -> Dictionary:
	var r: Dictionary = load("res://scripts/renown.gd").state(profile)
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
		var rd := {"done": false, "stars": 0, "at": 0, "skipped": false}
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
	var S = load("res://scripts/stations.gd")
	var all_done: bool = S.LESSON_ORDER.all(func(id): return S.lesson_state(profile, id) == 1)
	var none_left: bool = S.LESSON_ORDER.all(func(id): return S.lesson_state(profile, id) != 0)
	if bool(s["done"]) or all_done:
		ph[0]["done"] = true
		ph[0]["stars"] = maxi(1, int(ph[0]["stars"]))
	elif bool(s["skipped"]) or none_left:
		s["skipped"] = true
		ph[0]["skipped"] = true
		ph[1]["skipped"] = true  # (the old skip went straight to the first tournament: now the final)
	var Tr = load("res://scripts/training.gd")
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


static func phase_count() -> int:
	return PHASES.size()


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
	if load("res://scripts/training.gd").has_grace(profile):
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
	return load("res://scripts/training.gd").can_skip(profile) or experienced()


## An experienced player: a climber was made on this device before this one
## (new_start.gd counts them as they're made).
static func experienced() -> bool:
	return int(load("res://scripts/new_start.gd").made()) > 1


## Skips the training (phases 1 and 2, when allowed): the final is next and
## still earns the Grace; the old basic lessons count as skipped. Lines.
static func skip(profile) -> Array:
	if not can_skip(profile):
		return [TEXT["no_skip"]]
	var S = load("res://scripts/stations.gd")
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
	var st := stars_for(ph, true, hits, float(run.get("t", 0.0)), beaten)
	row["stars"] = maxi(int(row["stars"]), st)
	if ph == 2:
		lines.append(String(TEXT["result_final"]) % [beaten, BOUTS.size()])
	lines.append(String(TEXT["result_phase"]) % [ph + 1, st])
	for id in feats_for(ph, run):
		if not feat_done(profile, id):
			s["feats"][id] = true
			var nm := String(FEATS.filter(func(f): return String(f["id"]) == id)[0]["name"])
			lines.append(String(TEXT["feat_got"]) % nm)
			load("res://scripts/renown.gd").earn(profile, 0, String(TEXT["deed_feat"]) % nm)
	row["run"] = {}
	var S = load("res://scripts/stations.gd")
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
	var Tr = load("res://scripts/training.gd")
	var Renown = load("res://scripts/renown.gd")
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
	var Tr = load("res://scripts/training.gd")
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


## The room for a phase (arena.gd plan): phases 1 and 2 on floor 1's hall
## of the home tower (first_hall.gd; its cover kept off the bells'
## gallery), the final in the tournament grounds' own arena.
static func plan_for(ev: Dictionary, room: Rect2) -> Dictionary:
	var ph := clampi(int(ev.get("phase", 0)), 0, PHASES.size() - 1)
	var tid := String(ev.get("tower", "gryphon"))
	var out := {"monsters": [], "pillars": [], "start": room.position + Vector2(LAYOUT["start"][ph]),
		"stair": Vector2(room.get_center().x, room.position.y - 4000.0), "practice": true}
	if ph == 2:
		if String(ev.get("layout", "")) != "":
			out["pillars"] = load("res://scripts/tournaments.gd").pillars(String(ev["layout"]), room)
		return out
	var hall: Dictionary = load("res://scripts/first_hall.gd").plan_for(room, tid)
	var g: Rect2 = LAYOUT["bells"]
	var gallery := Rect2(room.position + g.position, g.size).grow(30.0)
	out["pillars"] = (hall["pillars"] as Array).filter(func(c): return ph != 1 or not gallery.has_point(c["pos"]))
	out["hall"] = {"tower": hall["tower"]}
	if not (hall["pools"] as Array).is_empty():
		out["pools"] = hall["pools"]
	return out


## Starts the tournament's next phase from code (the opening, on arriving
## at the home station): the phase not yet done, from where it was left.
## "" if begun, else why not.
static func start_next(main, station := "") -> String:
	if main == null or main.profile == null or main.arena == null:
		return "?"
	var prof = main.profile
	var S = load("res://scripts/stations.gd")
	if station == "":
		station = String(load("res://scripts/travel.gd").home(prof))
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
var moved := 0
var rolled := 0
var jumped := 0
var seen := false  # (belt) the wheel opened
var _was := false
var _was_roll := false
var _was_jump := false
var _hits := 0  # the dummies' hits seen so far
var _base := 0
var _dummies := ""
var _foes: Array = []
var _lent := ""
var lent_weapons: Array = []
var two_w := ""
var _keep := {}
# The run's score: hits taken, parries, perfect parries, the puzzle's
# wrong notes, rivals beaten.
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
# What a part brought in: its foes, a wave at a time; the final's rival.
var mobs: Array = []
var waves: Array = []
var bout_body = null
var bout_name := ""
var bout_wait := 0.0
var mark_part := ""  # the practice mark's body part ("" when none is lent)
var hazards: Array = []  # the traps laid by the training (warnings drawn by arena.gd)
var names_used: Array = []  # the rivals' names so far this run


## Begins phase `ph` at step `from` (Resume), the arena already set up.
func begin(a, ph := 0, from := 0) -> void:
	arena = a
	main = a.main
	phase = clampi(ph, 0, PHASES.size() - 1)
	parts = parts_of(phase)
	var p = main.player
	_keep = {"offhand": p.gear.get("offhand", {}).duplicate(true), "items": p.items.duplicate(), "essence": main.run_essence.duplicate(), "item_sel": p.item_sel,
		"melee": p.gear.get("melee", {}).duplicate(true), "ranged": p.gear.get("ranged", {}).duplicate(true), "weapon": String(p.weapon)}
	if main.profile != null:
		paid = state(main.profile)["paid"].duplicate()
	if phase == 0:
		# Every past can do every step: an empty weapon slot is lent the basic piece.
		for slot in ["melee", "ranged"]:
			if p.gear_id(slot) == "":
				p.gear[slot] = load("res://scripts/basic_gift.gd").piece(slot)
				lent_weapons.append(slot)
		if not lent_weapons.is_empty():
			p.refresh_gear()
	_hp_last = p.hp
	parries0 = arena.parries
	perfects0 = arena.perfects
	main.tip(String(PHASES[phase]["tip"]))  # (the Entity's first-time word for the phase)
	i = -1
	_enter(step_start(phase, clampi(from, 0, steps_of(phase).size() - 1)))


## The part being done ({} once over).
func step() -> Dictionary:
	return parts[i] if i >= 0 and i < parts.size() else {}


## The step (index) being done.
func step_at() -> int:
	return step_index(phase, step()) if not step().is_empty() else steps_of(phase).size() - 1


func _enter(k: int) -> void:
	var before := step_at() if not step().is_empty() else -1
	i = k
	t = 0.0
	n = 0
	moved = 0
	rolled = 0
	jumped = 0
	seen = false
	next_hint = HINT_AFTER
	var d := step()
	var p = main.player
	if step_at() != before:
		_clear_course()
	_lay_dummies(String(d.get("dummies", "")))
	_set_foes(d.get("foes", []), float(d.get("weak", 1.0)))
	_lend(String(d.get("lend", "")))
	if bool(d.get("free_hand", false)):
		_free_hand(p)
	arena.posts.clear()
	arena.post = 0
	var room: Rect2 = main.OPEN_ROOM
	if d.has("post"):
		arena.posts = [room.position + Vector2(d["post"])]
	if not (d.get("hazards", []) as Array).is_empty():
		_lay_hazards(d["hazards"])
	elif String(d.get("kind", "")) == "reach" and not hazards.is_empty():
		_lay_hazards([])  # (the last part's traps go; a gap stays till the step ends)
	if d.has("chasm"):
		var c: Rect2 = d["chasm"]
		main.set_chasms([Rect2(room.position + c.position, c.size)])
	for id in d.get("give", []):
		if p.has_method("add_item"):
			p.add_item(String(id))
	if float(d.get("hurt", 0.0)) > 0.0:
		p.hp = minf(p.hp, p.max_health() * float(d["hurt"]))
		_hp_last = p.hp
	if float(d.get("carry", 0.0)) > 0.0:
		_top_up(p)
	var hold := String(d.get("hold", ""))
	if hold != "" and String(_weapons().WEAPONS.get(String(p.weapon), {}).get("slot", "")) != hold:
		var g = p.gear.get(hold, {})
		if g is Dictionary and not g.is_empty():
			p.pending_weapon = load("res://scripts/gear.gd").base_id(g)
	_was = false
	_was_roll = float(p.roll_t) > 0.0
	_was_jump = float(p.jump_t) > 0.0
	_hits = _dummy_hits()
	match String(d.get("kind", "")):
		"parry":
			_base = arena.parries
		"block":
			_base = int(p.blocked)
		"power":
			_base = int(p.powered_uses)
		"belt":
			_base = arena._items_held(p)
		"wand":
			_was = float(p.off_cd) > 0.0
		"mark":
			_lend_mark(p)
			_base = int(p.spells_cast)
		"puzzle":
			_lay_puzzle()
		"fell":
			waves = []
			if bool(d.get("casters", false)):
				waves.append(["casters"])
			else:
				var T = load("res://scripts/tournaments.gd")
				var starter: Array = T.location(String(arena.ev.get("station", ""))).get("starter", [["slime", "slime"], ["slime", "archer"]])
				for w in d.get("waves", [0]):
					waves.append((starter[clampi(int(w), 0, starter.size() - 1)] as Array).duplicate())
			_send_wave()
		"bout":
			bout_wait = 1.2 if k == 0 else 0.4
			bout_body = null
			bout_name = ""
	arena.queue_redraw()
	main.GuideScript.say_text(words(d, "say"), true)  # (the Entity says how, as it begins)


## Each frame (arena.gd): the score, then the part's action; done, the next.
func tick(delta: float, p) -> void:
	if i >= parts.size() or lost:
		return
	t += delta
	run_t += delta
	var d := step()
	_watch_hits(delta, p, d)
	if float(d.get("carry", 0.0)) > 0.0:
		_top_up(p)
	_refill_foes(delta, d)
	if _check(d, p, delta):
		_part_done(p)
		return
	if t >= next_hint and d.has("hint"):
		next_hint = t + HINT_AGAIN
		main.GuideScript.say_text(words(d, "hint"), true)


## A hit: health lost to a blow, a trap or a spell (a part that needs you
## hit, like blocking, doesn't count it).
func _watch_hits(delta: float, p, d: Dictionary) -> void:
	_hit_gap = maxf(0.0, _hit_gap - delta)
	if p.hp < _hp_last - 0.5 and _hit_gap <= 0.0 and not bool(d.get("free_hits", false)):
		hits += 1
		_hit_gap = HIT_GAP
	_hp_last = p.hp


func _check(d: Dictionary, p, delta: float) -> bool:
	var need := int(d.get("need", 1))
	var roll_now: bool = float(p.roll_t) > 0.0
	if roll_now and not _was_roll:
		rolled += 1
	_was_roll = roll_now
	var jump_now: bool = float(p.jump_t) > 0.0
	if jump_now and not _was_jump:
		jumped += 1
		if (p.jump_vel as Vector2).length() > 20.0:
			moved += 1
	_was_jump = jump_now
	match String(d.get("kind", "")):
		"reach":
			var must := String(d.get("must", ""))
			var ready := must == "" or (must == "jump" and jumped > 0) or (must == "roll" and rolled > 0)
			if ready:
				arena._touch_posts(p)
			elif not arena.posts.is_empty() and p.global_position.distance_to(arena.posts[0]) <= arena.POST_REACH and t >= next_hint - HINT_AFTER + 1.0:
				next_hint = t + HINT_AGAIN
				main.GuideScript.say_text(words(d, "hint"), true)  # (at the post without the move it teaches: say it again)
			n = arena.post
			return arena.post >= arena.posts.size()
		"finisher", "fists", "ranged":
			var total := _dummy_hits()
			if total > _hits:
				var slot := _slot(p)
				match String(d["kind"]):
					"finisher":
						if slot == "melee" and bool(p.swing.get("heavy", false)):
							n += 1
					"fists":
						if slot == "fists":
							n += total - _hits
					"ranged":
						# (a bow or sling at full draw; a crossbow's bolt or a pistol's shot, any that lands)
						if slot == "ranged" and (String(p.wkind()) != "bow" or bool(p.last_draw_full)):
							n += 1
				_hits = total
			return n >= need
		"wand":
			var cd: bool = float(p.off_cd) > 0.0
			if cd and not _was and String(load("res://scripts/offhand.gd").ready_use(p)) == "wand" and _slot(p) != "ranged":
				n += 1
			_was = cd
			return n >= need
		"power":
			n = int(p.powered_uses) - _base
			return n >= need
		"parry":
			n = arena.parries - _base
			return n >= need
		"block":
			n = int(p.blocked) - _base
			return n >= need
		"belt":
			if bool(p.ring_open):
				seen = true
			n = maxi(0, _base - arena._items_held(p))
			return seen and n >= need
		"mark":
			n = int(p.spells_cast) - _base
			return n >= need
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
		"fell":
			var left := mobs.filter(func(e): return is_instance_valid(e) and e.get("dead") != true and e.get("standing") != true)
			n = mobs.size() - left.size()
			if not left.is_empty():
				return false
			if not waves.is_empty():
				_send_wave()
				return false
			return true
		"bout":
			if bout_body == null:
				bout_wait -= delta
				if bout_wait <= 0.0:
					_send_bout(int(d.get("bout", 0)))
				return false
			if not is_instance_valid(bout_body) or bool(bout_body.get("dead")) or bool(bout_body.get("standing")):
				beaten += 1
				if pays():
					arena._gain(String(load("res://scripts/towers.gd").TOWERS.get(main.tower, {}).get("essence", "air")), float(load("res://scripts/training.gd").USUAL["round"]))
				bout_body = null
				return true
			return false
	return false


func _part_done(p) -> void:
	var d := step()
	var id := String(d.get("id", ""))
	if not paid.has(id):
		if d.has("essence"):
			arena._gain(String(d.get("essence", "air")), STEP_ESSENCE)
		paid[id] = true  # (a part's essence, and its creatures' and rival's, only the first time)
		new_paid.append(id)
	main.fx_ring(p.global_position, Color(1.0, 0.86, 0.45), 46.0, 0.4, 4.0)
	main.fx_text(p.global_position + Vector2(0, -44), TEXT["step_done"], Color(1.0, 0.86, 0.45))
	main.sfx("chime", 1.1, -4.0, 0.0)
	if i + 1 >= parts.size():
		i = parts.size()
		_clear_foes()
		_clear_course()
		_drop_mark()
		arena.finish(result(true))
		return
	if String(d.get("kind", "")) == "bout":
		_whole(p)  # (made whole between bouts)
		main.banner = {"title": (String(TEXT["bout_banner"]) % [beaten + 1, BOUTS.size()]).to_upper(), "lines": [load("res://scripts/stations.gd").master_line("final" if beaten == BOUTS.size() - 1 else "round")], "t": 2.0}
	_enter(i + 1)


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


## A rival yielded (arena.gd on_yield): a caster or the final's rival.
func on_yield(_body) -> void:
	pass  # (the part sees them standing: _check)


## The line at the top: where you are and what to do, in your own keys.
func hud_text() -> String:
	var d := step()
	if d.is_empty():
		return String(TEXT["done_title"]) % (phase + 1)
	var goal := words(d, "goal")
	if String(d.get("kind", "")) == "bout":
		goal = goal % (bout_name if bout_name != "" else String(BOUTS[clampi(int(d.get("bout", 0)), 0, BOUTS.size() - 1)]["who"]))
	var need := int(d.get("need", 0))
	if String(d.get("kind", "")) == "fell":
		need = mobs.size()
	var count := ""
	if need > 1:
		count = "  ·  " + String(TEXT["count"]) % [mini(n, need), need]
	var line := String(TEXT["hud"]) % [phase + 1, step_at() + 1, steps_of(phase).size(), count, goal]
	return load("res://scripts/abilities.gd").fill(main, line)


## The step to resume from if the run is left now.
func reached() -> int:
	return clampi(step_at(), 0, steps_of(phase).size() - 1)


# --- what each part sets up ---------------------------------------------------------------------

## Where the weapon in hand is carried: "fists", "melee" or "ranged".
func _slot(p) -> String:
	return String(_weapons().WEAPONS.get(String(p.weapon), {}).get("slot", ""))


## The traps of a part (traps.gd kinds), at their spots in the room, on
## their beats, soft, never hidden, and given a little longer to warn.
func _lay_hazards(list: Array) -> void:
	var room: Rect2 = main.OPEN_ROOM
	hazards = []
	for h in list:
		var kind := String(h.get("kind", "spikes"))
		if not Traps.KINDS.has(kind):
			continue
		var tr: Dictionary = Traps.make(room.position + Vector2(h.get("at", Vector2.ZERO)), kind, false, 2)
		tr["dmg"] = float(tr["dmg"]) * 0.5
		tr["warn"] = maxf(Traps.val(tr, "warn"), 0.8)
		if h.has("dir"):
			tr["dir"] = Vector2(h["dir"])
		if h.has("len"):
			tr["len"] = int(h["len"])
			Traps.fit(tr)
		if String(tr.get("trigger", "")) == "timed":
			tr["timer"] = 1.0 + float(h.get("off", 0.0))
		hazards.append(tr)
	main.traps = hazards.duplicate()
	if main.trap_view != null:
		main.trap_view.reset()


## A step's course is over: its traps and gap go.
func _clear_course() -> void:
	hazards = []
	if main.get("traps") != null and not (main.traps as Array).is_empty():
		main.traps = []
		if main.trap_view != null:
			main.trap_view.reset()
	if not (main.chasms as Array).is_empty():
		main.set_chasms([])


## The Hall of Bells (tier 1) in its gallery: an easy puzzle of the kind a
## floor of the home tower has.
func _lay_puzzle() -> void:
	if main.puzzle == null:
		return
	var room: Rect2 = main.OPEN_ROOM
	var g: Rect2 = LAYOUT["bells"]
	var rect := Rect2(room.position + g.position, g.size)
	var cols := int(g.size.x / 40.0)
	var rows: Array = []
	for y in int(g.size.y / 40.0):
		rows.append(".".repeat(cols))
	var Catalog = load("res://scripts/puzzles/catalog.gd")
	var spec: Dictionary = Catalog.make("bells", {"rect": rect, "rows": rows, "id": "training"}, {}, 1, main.tower, [])
	if spec.is_empty():
		return
	spec["rewards"] = []  # (no essence orbs: the part pays its own)
	spec["mode"] = ""
	main.puzzle.setup(spec)
	fails = 0
	_was_locked = false


## The next wave of a part's foes: summoned creatures, or the marked casters.
func _send_wave() -> void:
	if waves.is_empty():
		return
	var kinds: Array = waves.pop_front()
	var room: Rect2 = main.OPEN_ROOM
	mobs = []
	if kinds == ["casters"]:
		for k in CASTERS.size():
			var at := Vector2(room.get_center().x + (float(k) - 0.5) * 300.0, room.position.y + 150.0)
			var body = _rival_body(CASTERS[k], at, k + 1)
			if body != null:
				mobs.append(body)
		return
	var weak := float(step().get("weak", 1.0))
	for k in kinds.size():
		var at := Vector2(room.get_center().x + (float(k) - float(kinds.size() - 1) * 0.5) * 160.0, room.position.y + 140.0)
		var e = main.spawn_enemy(String(kinds[k]), at)
		if e == null:
			continue
		e.dmg *= weak
		e.aware = true
		e.notice_t = 0.0
		main.fx_ring(e.global_position, e.color, 36.0, 0.35, 3.0)
		mobs.append(e)
	main.sfx("on_guard", 1.0, -4.0, 0.0)


## One of the final's rivals steps up.
func _send_bout(k: int) -> void:
	var room: Rect2 = main.OPEN_ROOM
	var b: Dictionary = BOUTS[clampi(k, 0, BOUTS.size() - 1)]
	bout_body = _rival_body(b, Vector2(room.get_center().x, room.position.y + 150.0), 1)
	if bout_body == null:
		beaten += 1  # (no rival could be made: the bout is given)
		return
	bout_name = String(bout_body.rival_name)
	main.fx_ring(bout_body.global_position, Color(1.0, 0.8, 0.5), 44.0, 0.4, 3.0)
	main.banner = {"title": (String(TEXT["bout_banner"]) % [k + 1, BOUTS.size()]).to_upper(), "lines": [String(TEXT["vs"]) % [bout_name, String(b["who"])]], "t": 2.4}
	main.sfx("on_guard", 1.0, -4.0, 0.0)


## A rival climber's body for the course or the final (rival.gd): its
## weapon, armour and marks from `b`, its health and blows scaled, its
## spells winding up slowly; it yields when beaten.
func _rival_body(b: Dictionary, at: Vector2, seed_n: int):
	if main.get("rivals") == null:
		return null
	var Gear = load("res://scripts/gear.gd")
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
	var body = load("res://scripts/rival.gd").new()
	body.setup_rival(main, main.rivals.body_data(rec), false, arena)
	body.position = main.clear_spot(at, body.radius, [])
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
	var Bonds = load("res://scripts/bonds.gd")
	var kind := String(load("res://scripts/towers.gd").TOWERS.get(main.tower, {}).get("essence", "air"))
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
	var Bonds = load("res://scripts/bonds.gd")
	var id := String(PRACTICE_MARK.get(main.tower, "hunter"))
	if not Bonds.BONDS.has(id):
		return
	var part := lead_part()
	if p.bonds.has(part):
		return  # (a climber who already has a mark there casts their own)
	var b = load("res://scripts/bond.gd").new(id, part)
	b.step = 1
	b.essence = b.capacity()
	p.bonds[part] = b
	mark_part = part
	if main.touch != null:
		main.touch.queue_redraw()


## Where the first mark would most likely appear: the part that did the
## most (this run, and training's soak kept toward it).
func lead_part() -> String:
	var Bonds = load("res://scripts/bonds.gd")
	var tally := {}
	var src: Array = [main.run_soak]
	if main.profile != null:
		src.append(load("res://scripts/training.gd").state(main.profile)["soak"])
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
		var Bonds = load("res://scripts/bonds.gd")
		text = text.replace("{mark_part}", String(Bonds.PART_NAMES.get(part, part)).to_lower())
		var Ab = load("res://scripts/abilities.gd")
		var key: String = Ab.press(main, part)
		var b = main.player.bonds.get(part) if main.player != null else null
		if Ab.mode(main) == 2 and b != null:
			key = String(TEXT["mark_button"]) % String(b.spell().get("name", ""))  # (a phone: the button by its spell's name, as it's drawn)
		text = text.replace("{mark_key}", key)
	return text


## Which words a part uses for these weapons: "sling", "crossbow" or "gun"
## on the ranged part (a bow: ""), "lent" on a free-hand part when a
## two-handed melee weapon was swapped for the lent sword.
static func variant_for(d: Dictionary, ranged: String, two := "") -> String:
	match String(d.get("kind", "")):
		"ranged":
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
	return load("res://scripts/weapons.gd")


func _dummy_hits() -> int:
	var total := 0
	for dm in arena.dummies:
		if is_instance_valid(dm):
			total += int(dm.hits_taken)
	return total


## The dummies: "near" (close by, for blades and the wand), "far" (up the
## room, out of a blade's reach, for the bow), "" none.
func _lay_dummies(kind: String) -> void:
	if kind == _dummies:
		return
	_dummies = kind
	for dm in arena.dummies:
		if is_instance_valid(dm):
			dm.queue_free()
	arena.dummies.clear()
	if kind == "":
		return
	var Dummy = load("res://scripts/dummy.gd")
	var room: Rect2 = main.OPEN_ROOM
	var c := room.get_center()
	var far := kind == "far"
	for k in 2:
		var dm = Dummy.new()
		dm.setup_dummy(main)
		dm.position = Vector2(c.x + (float(k) - 0.5) * (360.0 if far else 90.0), room.position.y + (120.0 if far else 260.0))
		main.add_child(dm)
		arena.dummies.append(dm)


func _set_foes(kinds: Array, weak: float) -> void:
	if kinds == _foes:
		return
	_clear_foes()
	_foes = kinds.duplicate()
	arena.ev["weak"] = weak  # (arena.gd _spawn: a soft foe)
	arena.ev["foes"] = _foes.duplicate()
	for k in _foes:
		arena._spawn(String(k), arena._spot(), true)


## The practice foes in the room (the dummies are "enemies" too, and stay;
## a wave's creatures and rivals are counted on their own).
func foes() -> Array:
	return main.enemies().filter(func(e): return String(e.kind) != "dummy" and not mobs.has(e))


func _clear_foes() -> void:
	for e in main.get_tree().get_nodes_in_group("enemies"):
		if String(e.get("kind")) == "dummy" or mobs.has(e):
			continue
		e.queue_free()
		e.remove_from_group("enemies")
	main.foes_changed()
	_foes = []
	arena.ev["foes"] = []


## A practice foe felled comes back after a moment.
func _refill_foes(delta: float, _d: Dictionary) -> void:
	var have := foes().size()
	if _foes.is_empty() or have >= _foes.size():
		return
	arena.refill_t -= delta
	if arena.refill_t <= 0.0:
		arena.refill_t = arena.REFILL
		arena._spawn(String(_foes[have % _foes.size()]), arena._spot(), true)


## A free hand for the off-hand parts: a melee weapon that needs both hands
## gives way to the basic sword, lent for the rest of the phase.
func _free_hand(p) -> void:
	var Offhand = load("res://scripts/offhand.gd")
	var id := String(p.gear_id("melee"))
	if id == "" or not Offhand.two_handed(id):
		return
	two_w = id
	p.gear["melee"] = load("res://scripts/basic_gift.gd").piece("melee")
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
	p.gear["offhand"] = load("res://scripts/gear.gd").make(id)
	p.refresh_gear()
	main.sfx("equip_sword", 1.2, -6.0, 0.0)


## The powering part: the wand's pool full and a little essence carried.
func _top_up(p) -> void:
	var g = p.gear.get("offhand", {})
	if g is Dictionary:
		g.erase("charge")
	var ItemPool = load("res://scripts/item_pool.gd")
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
