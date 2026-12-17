extends RefCounted
## FACETS (main.facets): the stair's pick works through the climber's marks.
##
## At every stair climbed the card screen (stage "facet", cards
## "fc:<part>:<facet>") offers three facets, a Shape, an Edge and a Trigger
## when each fits (deal); each card names the mark it's for. A facet changes
## how that mark's spells behave for the rest of the climb. Three types
## (TYPES), six facets each (FACETS): a SHAPE (how its spell lands), an EDGE
## (what its spell adds) and a TRIGGER (when it casts by itself). A mark holds
## one facet of each type at a time: a new pick in a filled type replaces the
## old (the card says so). A card only offers what works for that mark's
## first spell (works): Chain and Leech need a spell that strikes (STRIKES),
## Nova an aimed one (NOVA), Seeking one that throws shots (SEEKING); on a
## spell that stays on you (TOUCH) an Edge touches the foes close round you.
##
## Temporary first: the facets taken at stairs (`temp`) last this climb only;
## they're cleared when a climb starts and when it ends, never saved.
##
## USE. Every cast notes the essence it spent (player.gd _release_cast, the
## same as mark_use.gd note_use) for each facet active on that mark; a
## Trigger's free cast notes what it would have cost, for that Trigger alone.
## The record keeps it per mark (profile.bonds part -> "facet_use": facet ->
## essence, since the mark's last step).
##
## KEPT. When a mark grows a step (mark_use.gd deepen_mark calls on_step_up),
## the facet it used most since its last step becomes its own for good in
## that facet's type (profile.bonds part -> "facets": type -> facet),
## replacing what it kept there before, and the stair says so (TEXT "kept").
## A kept facet is always on; a stair's pick of the same type covers it for
## this climb. Use starts again from nothing after each step.
##
## Who gets picks: a marked climber (no mark, no pick: the first climb's
## first pick comes at floor 3's stair, after the Regard). Not the Unbound
## for now, not at a summit, the arena, the practice room, a pocket or the
## painter's Try it; on a camp floor the pick comes before the camp's cards.
## Tests keep the pick off unless they turn it on (`in_tests`).
##
## HOW THEY WORK (the cast pipeline: player.gd _release_cast calls cast(),
## which calls synergies.gd cast for each copy, which calls bond.gd cast).
## Each cast is noted (`casts`, its id in main.blow_ctx "facet", carried by
## its shots, waves and runes), so every blow it lands, now or later, reaches
## _on_hit: the Edges and Chain work from there (facet_edges.gd), a moment
## later (a blow mustn't be changed while it lands).
## SHAPES (Split here; the rest in facet_shapes.gd):
##   Split     SPLIT's way by spell type: "fan" three copies across a spread at
##             half strength (each aimed copy finds a different foe: bond.gd
##             facet_skip); "pulse" three widening rings a moment apart;
##             "more" more of what it reaches; "own" the spell's own code reads
##             bond.facet_split (barrier shards, kindled darts, veil clouds,
##             aura wisps, rekindling rings, small creatures).
##   Gathered  it waits RULES "gather_wait" as a turning sigil where it will
##             land (your aim fixed as you cast), then lands harder and wider.
##   Chain     each foe it strikes sends a forked leap on to the nearest foe
##             not yet struck, a share of the blow, a few leaps, each from the last.
##   Nova      an aimed spell fires six copies all round you, each a third as strong.
##   Lingering where it lands (LINGER_AT) a glowing pool strikes what stands in
##             it every half second, with the spell's own state (POOL_STATE).
##   Seeking   its shots bend toward the nearest foe in front of them.
## EDGES (Gravity here; the rest in facet_edges.gd):
##   Gravity   where it lands (the foes it struck, where its shot strikes or
##             ends; GRAVITY_AT "self": in front of you; "own": a rune where it
##             bursts, a kindled blade's first blow) the foes nearby are dragged
##             into a tight knot, held, then let go (knot()). Beasts only nudged.
##   Frost     struck foes are chilled (slower); struck again while chilled
##             they freeze solid a moment. Beasts only chilled.
##   Leech     a share of what it deals comes back as health.
##   Bloom     a foe it kills (or that dies soon after it struck) bursts,
##             striking the foes round it; bursts may chain, a few at most.
##   Brand     struck foes are branded: your weapon hits them harder (player.gd
##             _strike asks brand_hit).
##   Repulse   struck foes are blown away from you; one slammed into a wall
##             is staggered and takes a blow more. Beasts only nudged.
## TRIGGERS (all through trigger_cast: free, at a share of strength, at the
## foe that set it off, then its wait; Echo here, the rest in facet_triggers.gd):
##   Echo        the mark's body part doing its own move (MOVES; player.gd
##               calls body_move).
##   Reaping     a foe dying near you (kills.gd calls foe_fell).
##   Sentinel    a foe stepping close while you haven't cast it a moment.
##   Encore      every third cast, a free copy follows.
##   Last Stand  a blow that leaves you under a third of your health (player.gd calls hurt).
##   Heartbeat   in a fight, it beats out by itself every few seconds.
## A toggled or lasting self-spell (ECHO_WAY "flare": the aura, a rekindling)
## flares instead of casting freely: one burst of fire around you.
## LOOKS. Everything shows in the mark's colour through two shared layers
## (_glow: added light over the dark; _floor_fx: on the floor), each ONE
## batch a frame however many facets show (cheap on a phone), a new floor
## clearing them; capped particles; full under the Clear combat cues, toned
## down under Minimal (`loud`).
## Words in TEXT, FACETS, TYPES, MOVES and SPLIT; numbers in RULES and LOOK
## (the Data editor shows them). tests/parts/facets.gd checks it.

const Bonds := preload("res://scripts/growth/bonds.gd")
const FX := preload("res://scripts/draw/spell_fx.gd")
const DrawUtil := preload("res://scripts/draw/draw_util.gd")
const MarkUse := preload("res://scripts/growth/mark_use.gd")

## The three types, in the order the HUD and the climber screen show them.
const ORDER := ["shape", "edge", "trigger"]
static var TYPES := {
	"shape": {"name": "Shape", "says": "how its spell lands"},
	"edge": {"name": "Edge", "says": "what its spell adds"},
	"trigger": {"name": "Trigger", "says": "when it casts by itself"},
}

## The facets, six of each type. "glyph": its letters on a chip and a card;
## "says": its words on a card ({names} are filled from RULES: facts();
## Echo's: %s the body part, %s its move, %s the wait in seconds).
static var FACETS := {
	"split": {"type": "shape", "name": "Split", "glyph": "SP",
		"says": "Its spell splits into three smaller copies, each about half as strong."},
	"gathered": {"type": "shape", "name": "Gathered", "glyph": "GA",
		"says": "Its spell gathers for {gather_wait} seconds as a turning sigil where it will land, then lands at {gather_pct}% strength, its bursts and clouds wider. Your aim is fixed as you cast."},
	"chain": {"type": "shape", "name": "Chain", "glyph": "CH",
		"says": "Each foe its spell strikes sends a forked leap of light on to the nearest foe not yet struck, for {chain_pct}% of the blow: up to {chain_leaps} leaps, each from the last."},
	"nova": {"type": "shape", "name": "Nova", "glyph": "NV",
		"says": "Its aimed spell fires {nova_copies} copies all round you, each {nova_pct}% as strong."},
	"lingering": {"type": "shape", "name": "Lingering", "glyph": "LG",
		"says": "Where its spell lands it leaves a glowing pool for {pool_time} seconds that strikes the foes standing in it every {pool_every} seconds."},
	"seeking": {"type": "shape", "name": "Seeking", "glyph": "SK",
		"says": "What its spell throws bends toward the nearest foe in front of it as it flies."},
	"gravity": {"type": "edge", "name": "Gravity", "glyph": "GR",
		"says": "Where its spell lands, the foes nearby are dragged into a tight knot for a moment, then let go. Beasts are only nudged."},
	"frost": {"type": "edge", "name": "Frost", "glyph": "FR",
		"says": "Foes its spell strikes are chilled, much slower, for {frost_time} seconds; struck again while chilled, they freeze solid for {freeze_time} seconds. Beasts are only chilled."},
	"leech": {"type": "edge", "name": "Leech", "glyph": "LE",
		"says": "{leech_pct}% of the damage its spell deals flows back to you as health."},
	"bloom": {"type": "edge", "name": "Bloom", "glyph": "BL",
		"says": "A foe that falls within {bloom_window} seconds of its spell striking bursts like a flower, striking the foes around it."},
	"brand": {"type": "edge", "name": "Brand", "glyph": "BR",
		"says": "Foes its spell strikes are branded for {brand_time} seconds: your weapon's blows on a branded foe hit {brand_x} times as hard."},
	"repulse": {"type": "edge", "name": "Repulse", "glyph": "RP",
		"says": "Foes its spell strikes are blown away from you; one slammed into a wall is staggered and takes a blow more. Beasts are only nudged."},
	"echo": {"type": "trigger", "name": "Echo of the Body", "glyph": "EC",
		"says": "When your %s does its own move (%s), its spell fires by itself at half strength, free, at most every %s seconds."},
	"reaping": {"type": "trigger", "name": "Reaping", "glyph": "RE",
		"says": "When a foe dies near you, its spell casts itself at {reap_pct}% strength toward the nearest other foe, free, at most every {reap_wait} seconds."},
	"sentinel": {"type": "trigger", "name": "Sentinel", "glyph": "SE",
		"says": "When you haven't cast it for {sentinel_rest} seconds, a foe stepping close sets it off at {sentinel_pct}% strength, free, at that foe; then it waits {sentinel_wait} seconds."},
	"encore": {"type": "trigger", "name": "Encore", "glyph": "EN",
		"says": "After every {encore_every} casts of it, a free copy follows a moment later at full strength."},
	"last_stand": {"type": "trigger", "name": "Last Stand", "glyph": "LS",
		"says": "A blow that leaves you under {stand_at_pct}% of your health casts it at full strength, free; then it waits {stand_wait} seconds."},
	"heartbeat": {"type": "trigger", "name": "Heartbeat", "glyph": "HB",
		"says": "In a fight it casts itself every {heart_every} seconds at {heart_pct}% strength, free, toward the nearest foe."},
}

## Each body part's own move, the one that sets off its Echo (from the moves
## each part soaks from: part_soak.gd SOAK).
static var MOVES := {
	"hand": "a finisher landing",
	"legs": "a roll",
	"brow": "a parry",
	"heart": "a hit you take and survive",
	"throat": "one swing catching several foes",
	"back": "a backstab",
}

## How Split shapes each mark's first spell (by spell type): "way" (fan,
## pulse, more, own), "scale" (its numbers on each copy: key -> times),
## "spread" (a fan's degrees between copies), and "says" (what it does, on
## the card and the climber screen).
static var SPLIT := {
	"call_lightning": {"way": "fan", "says": "Three bolts fall at once, each on a different foe in front of you."},
	"lift": {"way": "fan", "scale": {"arc": 0.5}, "says": "Three narrow gusts fan out, each lifting what it meets."},
	"shot": {"way": "fan", "spread": 14.0, "says": "Three arrows of essence fly out in a fan."},
	"surge": {"way": "pulse", "says": "The wave breaks out three times, each ring wider than the last."},
	"barrier": {"way": "own", "says": "Three crystal shards circle you instead of a shell; each stops one whole blow (up to the full shell) and shatters."},
	"drain": {"way": "more", "scale": {"targets": 3.0, "reach": 1.3}, "says": "Thin tethers reach three times as many foes, each drinking half as deep."},
	"blades": {"way": "fan", "spread": 26.0, "says": "Three smaller fans of blades leave at once, wide across your front."},
	"kindle": {"way": "own", "says": "While it burns, every swing that lands throws three flame darts out in a fan."},
	"trap": {"way": "fan", "spread": 34.0, "scale": {"blast": 0.75}, "says": "Three smaller runes are laid in a fan in front of you."},
	"quake": {"way": "pulse", "says": "The ground shatters three times, each ring wider than the last."},
	"spit": {"way": "fan", "spread": 16.0, "scale": {"stacks": 0.5}, "says": "Three globs of venom spray out in a fan."},
	"veil": {"way": "own", "says": "Three smaller clouds: one on you, one out to either side ahead."},
	"fireball": {"way": "fan", "spread": 16.0, "scale": {"radius": 0.75}, "says": "Three smaller fireballs fly out in a fan."},
	"aura": {"way": "own", "says": "The ring breaks into three fire wisps circling you farther out, burning what they pass."},
	"rekindle": {"way": "own", "says": "The ring of fire around you breaks into three rings that roll out ahead, setting foes burning."},
	"call": {"way": "own", "says": "Each creature comes as three smaller ones, half as strong."},
	"graftburst": {"way": "pulse", "says": "The flesh lashes out three times, each ring wider than the last."},
	"sever": {"way": "fan", "says": "Three cuts at once, each on a different foe in reach."},
}

## Which spells (by type) each facet works on; deal() offers a facet for a
## mark only when its first spell is among them. STRIKES: spells that strike
## foes as they're cast (or as their rune bursts): Chain and Leech need one.
## TOUCH: spells that stay on you: an Edge touches the foes close round you
## as one is cast (RULES "touch_reach"). NOVA: aimed spells (Split's fans,
## but runes: only three lie at once). SEEKING: spells that throw shots.
## Gathered, Lingering, Gravity and the Triggers work on every spell.
static var STRIKES := ["call_lightning", "lift", "shot", "surge", "drain", "blades", "trap", "quake", "spit", "fireball", "graftburst", "sever"]
static var TOUCH := ["barrier", "veil", "aura", "rekindle", "call", "kindle"]
static var NOVA := ["call_lightning", "lift", "shot", "blades", "spit", "fireball", "sever"]
static var SEEKING := ["shot", "blades", "spit", "fireball"]
## The Edges that work through the blows a spell lands (and touch on a TOUCH spell).
const HIT_EDGES := ["frost", "leech", "bloom", "brand", "repulse"]

## Where Gravity's knot forms when the spell struck nothing: "self" in front
## of you, "own" the spell knots by itself (bond.gd facet_gravity). Any
## other spell knots where it struck, or where its shot strikes or ends.
static var GRAVITY_AT := {"barrier": "self", "veil": "self", "aura": "self", "rekindle": "self", "call": "self", "kindle": "own", "trap": "own"}

## Where Lingering's pool lies: "self" at your feet (a spell on you, a burst
## round you); any other where it struck, its shot strikes or ends, its rune
## lies, or (it struck nothing) where you aimed.
static var LINGER_AT := {"barrier": "self", "veil": "self", "aura": "self", "rekindle": "self", "call": "self", "kindle": "self",
	"surge": "self", "quake": "self", "graftburst": "self"}

## The state a Lingering pool leaves on what stands in it (by spell type; none if not named).
static var POOL_STATE := {"call_lightning": "charged", "surge": "soaked", "spit": "poisoned", "fireball": "burning", "aura": "burning",
	"rekindle": "burning", "kindle": "burning", "sever": "bleeding", "blades": "bleeding", "veil": "unseen", "quake": "slowed"}

## How an Echo (any Trigger) casts a spell that stays on you: "flare", one burst of fire around you.
static var ECHO_WAY := {"aura": "flare", "rekindle": "flare"}

## cards: a stair's cards. copies, split_power: Split's copies and their
## strength; split_spread: a fan's degrees between copies; pulse_sizes and
## pulse_gap: a pulse's rings (times the radius) and the seconds between.
## gravity_*: the knot's reach, its pull and hold (seconds), how tight it
## draws, how far it forms from you at least (knot_off), how far a beast is
## nudged. echo_*: an Echo's strength, its wait and its mark's flash
## (seconds). flare: a flare's damage before its power; flare_reach.
## shard_share: of the shell, what one shard stops. dart_*: a kindled
## blade's darts. wisp_*: an aura's wisps. veil_*: a veil's clouds.
## ring_*: a rekindling's rolling rings. ally_size: a small creature's share.
## gather_*: Gathered's wait, strength and size (bursts, clouds). chain_*:
## a leap's reach, its share of the blow, leaps from each foe struck and at
## most a cast, and the seconds between leaps as they show. nova_*: copies
## and each one's strength. pool_*: a pool's seconds, how often it strikes,
## its share of the spell's damage, the least it counts the spell at
## (pool_floor times the spell's power: a spell that deals none), its
## radius and how many lie at once. seek_*: how fast a shot turns (radians
## a second), how far ahead it looks and across how wide a cone (degrees).
## frost_*: a chill's seconds and pace (on top of the slowed state's own),
## freeze_*: frozen seconds and how long after before it can freeze again.
## leech_share: of what it deals. bloom_*: how long after a strike a fall
## still bursts, its share of the fallen's health, at most (times power),
## its reach, how many bursts may chain. brand_*: seconds, how much harder
## your weapon strikes. repulse_*: how far a foe is blown and how fast;
## slam_*: a wall's extra blow and stagger; touch_reach: an Edge's reach on
## a spell that stays on you. reap_*, sentinel_*, encore_*, stand_*,
## heart_*: each Trigger's reach, rest, wait or beat, and strength.
## keep_cast: seconds a cast is remembered (its rune may burst later).
static var RULES := {
	"cards": 3, "copies": 3, "split_power": 0.5, "split_spread": 22.0, "pulse_sizes": [0.55, 0.8, 1.05], "pulse_gap": 0.22,
	"gravity_reach": 130.0, "gravity_pull": 0.3, "gravity_hold": 1.1, "gravity_tight": 18.0, "knot_off": 60.0, "boss_nudge": 24.0,
	"echo_power": 0.5, "echo_wait": 2.5, "echo_flash": 0.7, "flare": 8.0, "flare_reach": 90.0,
	"shard_share": 1.0, "dart_power": 2.0, "dart_speed": 560.0,
	"wisp_out": 1.35, "wisp_reach": 30.0, "wisp_power": 0.5, "wisp_spin": 2.6,
	"veil_size": 0.6, "veil_out": 1.1, "veil_turn": 55.0,
	"ring_width": 46.0, "ring_travel": 300.0, "ring_power": 3.0, "ally_size": 0.5,
	"gather_wait": 0.8, "gather_power": 1.8, "gather_size": 1.3,
	"chain_reach": 170.0, "chain_share": 0.6, "chain_leaps": 3, "chain_most": 9, "chain_gap": 0.07,
	"nova_copies": 6, "nova_power": 0.34,
	"pool_time": 3.0, "pool_every": 0.5, "pool_share": 0.15, "pool_floor": 8.0, "pool_r": 62.0, "pool_most": 4,
	"seek_turn": 5.5, "seek_reach": 340.0, "seek_cone": 70.0,
	"frost_time": 3.0, "frost_slow": 0.8, "freeze_time": 1.2, "freeze_again": 3.0,
	"leech_share": 0.15,
	"bloom_window": 1.5, "bloom_share": 0.3, "bloom_most": 30.0, "bloom_reach": 95.0, "bloom_chain": 3,
	"brand_time": 5.0, "brand_mult": 1.5,
	"repulse_dist": 130.0, "repulse_time": 0.22, "slam_damage": 6.0, "slam_stagger": 0.9, "touch_reach": 110.0,
	"reap_reach": 260.0, "reap_wait": 3.0, "reap_power": 0.5,
	"sentinel_rest": 2.0, "sentinel_reach": 90.0, "sentinel_wait": 4.0, "sentinel_power": 0.5,
	"encore_every": 3, "encore_delay": 0.4, "encore_power": 1.0,
	"stand_at": 0.334, "stand_wait": 12.0, "stand_power": 1.0,
	"heart_every": 6.0, "heart_reach": 400.0, "heart_power": 0.34,
	"keep_cast": 45.0,
}

## How the facets show (sizes in pixels, times in seconds): the knot's
## arms, inward streaks, its eye's darkness and the jolts as it forms and
## lets go; a pulse's ring width and jolt; a barrier's plates (half-length,
## orbit, turns a second); an aura's wisps; a shot's trail (points; a
## seeking shot's longer); an Echo's afterimage, its sigil's time and rise;
## at most this many bursts where one copy lands; under Minimal combat cues,
## how much of it shows; most: at most this many passing looks at once
## (more are skipped: the phone's frame rate); a Gathered sigil's size and
## its landing's jolt; a Nova's ring; a leap's forks; motes a Leech sends; a
## Bloom's petals; a pool's motes; Sentinel's eye; a wall slam's jolt.
static var LOOK := {
	"knot_arms": 5, "knot_streaks": 18, "knot_dark": 0.5, "knot_shake": 4.0, "release_shake": 2.5,
	"pulse_width": 14.0, "pulse_shake": 1.6,
	"shard_size": 15.0, "shard_orbit": 44.0, "shard_spin": 2.6, "wisp_size": 10.0, "trail": 9, "seek_trail": 18,
	"echo_ghost": 0.45, "echo_sigil": 0.95, "echo_rise": 40.0, "impacts": 6, "minimal": 0.55, "most": 140,
	"sigil_size": 48.0, "gather_shake": 7.0, "nova_ring": 170.0, "forks": 2, "leech_motes": 7, "petals": 8,
	"pool_motes": 7, "eye_size": 9.0, "slam_shake": 4.0,
}

static var TEXT := {
	"title": "The stair offers a facet",
	"sub": "A facet changes one of your marks for the rest of this climb. A mark holds one of each type.",
	"new": "%s  ·  for your %s mark",
	"replaces": "%s  ·  replaces %s on your %s mark",
	"covers": "%s  ·  covers %s (kept) this climb",
	"taken": "Facet: %s on your %s mark",
	"kept": "Your %s keeps %s.",
	"section": "Facets",
	"this_climb": "this climb",
	"kept_tag": "kept",
	"used": "used %d",
	"would_keep": "At its next step your %s would keep %s.",
	"keeps_nothing": "Cast it with a facet on, and at its next step your %s keeps the one it used most.",
	"none": "No facets yet: each stair you climb offers one.",
	"hud_kept": "Kept by your %s mark: always on.",
	"hud_temp": "On your %s mark for this climb.",
	"not_shaped": "Its other spells keep their shape for now.",
	"not_all": "Its other spells go on without it for now.",
	"touch": " Its spell stays on you, so it touches the foes close round you as it's cast.",
	"echo": "Echo",
	"frozen": "Frozen",
	"slammed": "Slammed",
	"list": "Shapes: %s. Edges: %s. Triggers: %s.",
}

static var just_kept: Array = []  # facets that became kept since the last stair looked (for the Entity's tip)

var main  # the game's root (main.gd)
var temp := {}  # part -> {type: facet}: taken at stairs this climb
var climb_use := {}  # part -> essence its casts spent this climb (which mark the cards favour)
var echo_cd := {}  # part -> seconds before its Trigger can fire again (Echo's, Reaping's...)
var pending := Callable()  # the rest of the stair, once a card is taken
var in_tests := false  # tests: offer the pick (off in tests unless they turn it on)
var picks := 0  # cards taken this climb
var clock := 0.0  # the fight's own seconds (tick): brands, chills and blooms run out by it
var casts := {}  # cast id -> {id, part, b, shape, edge, ty, col, power, free, born, ctx, leaps}: recent casts
var via := ""  # while a facet deals a blow of its own: "leap", "pool", "bloom", "slam"
var struck_q: Array = []  # blows a facet's cast landed, waiting for the next tick ({e, dmg, id, via, at})
var fell_q: Array = []  # foes that fell, waiting for the next tick (Bloom, Reaping)
var _cast_n := 0
var shapes  # facet_shapes.gd: Gathered, Chain, Nova, Lingering, Seeking
var edges  # facet_edges.gd: Frost, Leech, Bloom, Brand, Repulse
var trig  # facet_triggers.gd: Reaping, Sentinel, Encore, Last Stand, Heartbeat


func _init(m) -> void:
	main = m
	shapes = load("res://scripts/growth/facet_shapes.gd").new(self)
	edges = load("res://scripts/growth/facet_edges.gd").new(self)
	trig = load("res://scripts/growth/facet_triggers.gd").new(self)


static func type_of(id: String) -> String:
	return String(FACETS.get(id, {}).get("type", ""))


static func name_of(id: String) -> String:
	return String(FACETS.get(id, {}).get("name", id))


## The facets a mark keeps for good (type -> facet) on the record.
static func kept(prof, part: String) -> Dictionary:
	if prof == null or not prof.bonds.has(part):
		return {}
	return prof.bonds[part].get("facets", {})


## Each facet's use on the record since the mark's last step.
static func use_of(prof, part: String) -> Dictionary:
	if prof == null or not prof.bonds.has(part):
		return {}
	return prof.bonds[part].get("facet_use", {})


## The facets on a mark now (type -> facet): what it keeps, covered by this climb's picks.
func active(part: String) -> Dictionary:
	var out: Dictionary = kept(main.profile, part).duplicate()
	out.merge(temp.get(part, {}), true)
	return out


func has(part: String, id: String) -> bool:
	return String(active(part).get(type_of(id), "")) == id


## A cast of the mark on `part` spent `amount` essence: each facet on it
## notes it (`only`: just that one, an Echo's free cast).
func note_use(part: String, amount: float, only := "") -> void:
	var prof = main.profile
	if amount <= 0.0 or prof == null or not prof.bonds.has(part):
		return
	climb_use[part] = float(climb_use.get(part, 0.0)) + amount
	var act := active(part)
	if act.is_empty():
		return
	var rec: Dictionary = prof.bonds[part]
	var use: Dictionary = rec.get("facet_use", {})
	for t in act:
		var id := String(act[t])
		if only != "" and id != only:
			continue
		use[id] = float(use.get(id, 0.0)) + amount
	rec["facet_use"] = use


## The facet a mark used most since its last step ("" if none).
static func most_used(prof, part: String) -> String:
	var use := use_of(prof, part)
	var best := ""
	for id in FACETS:
		if float(use.get(id, 0.0)) > 0.0 and (best == "" or float(use[id]) > float(use[best])):
			best = id
	return best


## A mark grew a step (mark_use.gd deepen_mark): the facet it used most since
## its last step becomes its own for good in that type. Returns the stair's line.
static func on_step_up(prof, part: String) -> Array:
	if prof == null or not prof.bonds.has(part):
		return []
	var rec: Dictionary = prof.bonds[part]
	var best := most_used(prof, part)
	rec["facet_use"] = {}
	if best == "":
		return []
	var k: Dictionary = rec.get("facets", {})
	k[type_of(best)] = best
	rec["facets"] = k
	just_kept.append(best)
	return [TEXT["kept"] % [String(Bonds.BONDS.get(String(rec.get("id", "")), {}).get("name", "mark")), name_of(best)]]


## After a stair's banking: the Entity's word the first time a facet was kept.
func after_stair() -> void:
	if not just_kept.is_empty():
		just_kept.clear()
		main.tip("facet_kept")


# --- the pick ------------------------------------------------------------------------

## The marks that can take a facet now (lit, not the Unbound's), the most cast this climb first.
func _marks() -> Array:
	var p = main.player
	if p == null or not is_instance_valid(p):
		return []
	var out: Array = []
	for part in Bonds.PARTS:
		var b = p.bonds.get(part)
		if b == null or b.has_method("tech_part") or not main.profile.bonds.has(part):
			continue
		if load("res://scripts/growth/mark_use.gd").dark(main.profile, part):
			continue
		out.append(part)
	out.sort_custom(func(a, b): return float(climb_use.get(a, 0.0)) > float(climb_use.get(b, 0.0)))
	return out


## The stair offers a pick now: a marked climber in a tower's climb (not a
## summit: the caller asks before), not the practice room, the arena, a
## pocket or the painter's Try it.
func due() -> bool:
	if Engine.has_meta("sixfold_test") and not in_tests:
		return false
	if main.on_train or main.practice_or_arena() or not main.painter_try.is_empty():
		return false
	if main.get("portals") != null and is_instance_valid(main.portals) and main.portals.in_pocket():
		return false
	if main.unbound != null and main.unbound.on:
		return false
	return not _marks().is_empty()


## The cards ("fc:<part>:<facet>"): a Shape, an Edge and a Trigger (in a
## shuffled order; another type when one has nothing left to offer), each
## for a mark that doesn't hold it yet and whose first spell it works on,
## spread across the marks (the one cast most this climb first).
func deal() -> Array:
	var marks := _marks()
	var n := int(RULES["cards"])
	var types: Array = ORDER.duplicate()
	types.shuffle()
	var given := {}
	var used := {}
	var out: Array = []
	for _r in 3:
		for t in types:
			if out.size() >= n:
				return out
			var pick := _deal_one(marks, String(t), given, used)
			if pick != "":
				out.append(pick)
	return out


func _deal_one(marks: Array, t: String, given: Dictionary, used: Dictionary) -> String:
	var ids: Array = FACETS.keys().filter(func(id): return type_of(String(id)) == t and not used.has(id))
	ids.shuffle()
	for pass_n in 2:
		for part in marks:
			if pass_n == 0 and given.has(part):
				continue
			for id in ids:
				if has(part, id) or not fits(part, id):
					continue
				given[part] = true
				used[id] = true
				return "fc:%s:%s" % [part, id]
	return ""


## Does facet `id` work on spells of type `ty`? (a facet not in the tables works on all)
static func works(id: String, ty: String) -> bool:
	match id:
		"split":
			return SPLIT.has(ty)
		"chain", "leech":
			return ty in STRIKES
		"nova":
			return ty in NOVA
		"seeking":
			return ty in SEEKING
		"frost", "bloom", "brand", "repulse":
			return ty in STRIKES or ty in TOUCH
	return true


## The type of mark `b`'s first spell (what a stair's card is dealt for).
static func first_type(b) -> String:
	if b == null:
		return ""
	if Bonds.BONDS.has(b.id):
		return String(Bonds.BONDS[b.id]["spells"][0]["type"])
	return String(b.spell().get("type", ""))


## Does facet `id` work on the first spell of the mark on `part`?
func fits(part: String, id: String) -> bool:
	var p = main.player
	var b = p.bonds.get(part) if p != null and is_instance_valid(p) else null
	return b != null and works(id, first_type(b))


## At a stair: shows the pick and holds the stair's way on (`go_on`) until a
## card is taken. False (nothing shown) when no pick is due.
func offer(go_on: Callable) -> bool:
	if not due():
		return false
	var choices := deal()
	if choices.is_empty():
		return false
	pending = go_on
	main.camp = {"stage": "facet", "choices": choices, "lines": [TEXT["sub"]], "title": TEXT["title"]}
	main.camp_choosing = true
	main.card_focus = 0
	main.banner = {}
	var p = main.player
	p.set_physics_process(false)
	p.iframes = maxf(p.iframes, 9999.0)  # (nothing reaches you while you choose)
	if main.wings != null:
		main.wings.freeze()
	main.stairs.hold_fade()  # (the screen stays dark: the next floor fades in once you've chosen)
	main.tip("facets")
	main.sfx("cards", 1.0, -2.0)
	return true


static func _split_pick(pick: String) -> Array:
	var bits := pick.split(":")
	return [bits[1] if bits.size() > 1 else "", bits[2] if bits.size() > 2 else ""]


## A facet's words for one mark (its spell's own Split, its part's Echo,
## the numbers filled from RULES).
func describe(part: String, id: String) -> String:
	var f: Dictionary = FACETS.get(id, {})
	var b = main.player.bonds.get(part) if main.player != null else null
	var ty := String(b.spell().get("type", "")) if b != null else ""
	var first := first_type(b) if b != null else ty
	match id:
		"split":
			var said: String = String(SPLIT.get(ty, SPLIT.get(first, {})).get("says", f["says"]))
			if ty != first and not SPLIT.has(ty):
				said += " " + String(TEXT["not_shaped"])
			return said
		"echo":
			return String(f["says"]) % [String(Bonds.PART_NAMES.get(part, part)).to_lower(), String(MOVES.get(part, "")), secs(float(RULES["echo_wait"]))]
	var out := String(f.get("says", "")).format(facts())
	if id in HIT_EDGES and first in TOUCH:
		out += String(TEXT["touch"])
	if b != null and ty != first and works(id, first) and not works(id, ty):
		out += " " + String(TEXT["not_shaped"] if type_of(id) == "shape" else TEXT["not_all"])
	return out


## The numbers the facets' words name (FACETS "says"), from RULES.
static func facts() -> Dictionary:
	var r := RULES
	return {"gather_wait": secs(float(r["gather_wait"])), "gather_pct": _pct(r["gather_power"]),
		"chain_pct": _pct(r["chain_share"]), "chain_leaps": str(int(r["chain_leaps"])),
		"nova_copies": str(int(r["nova_copies"])), "nova_pct": _pct(r["nova_power"]),
		"pool_time": secs(float(r["pool_time"])), "pool_every": secs(float(r["pool_every"])),
		"frost_time": secs(float(r["frost_time"])), "freeze_time": secs(float(r["freeze_time"])),
		"leech_pct": _pct(r["leech_share"]), "bloom_window": secs(float(r["bloom_window"])),
		"brand_time": secs(float(r["brand_time"])), "brand_x": secs(float(r["brand_mult"])),
		"reap_pct": _pct(r["reap_power"]), "reap_wait": secs(float(r["reap_wait"])),
		"sentinel_rest": secs(float(r["sentinel_rest"])), "sentinel_wait": secs(float(r["sentinel_wait"])), "sentinel_pct": _pct(r["sentinel_power"]),
		"encore_every": str(int(r["encore_every"])), "stand_at_pct": _pct(r["stand_at"]), "stand_wait": secs(float(r["stand_wait"])),
		"heart_every": secs(float(r["heart_every"])), "heart_pct": _pct(r["heart_power"])}


static func _pct(x) -> String:
	return str(int(round(float(x) * 100.0)))


## What a facet's card shows (card_screen.gd camp_card).
func card(pick: String) -> Dictionary:
	var pk := _split_pick(pick)
	var part: String = pk[0]
	var id: String = pk[1]
	var t := type_of(id)
	var mark: String = String(Bonds.PART_NAMES.get(part, part)).to_lower()
	var now := String(active(part).get(t, ""))
	var was_kept := String(kept(main.profile, part).get(t, ""))
	var tname := String(TYPES.get(t, {}).get("name", ""))
	var note: String = TEXT["new"] % [tname, mark]
	if now != "" and now == was_kept and not temp.get(part, {}).has(t):
		note = TEXT["covers"] % [tname, name_of(now)]
	elif now != "":
		note = TEXT["replaces"] % [tname, name_of(now), mark]
	var b = main.player.bonds.get(part) if main.player != null else null
	var col: Color = b.color() if b != null else Color(0.8, 0.8, 0.85)
	return {"name": name_of(id), "desc": describe(part, id), "color": col, "item": "", "glyph": String(FACETS[id]["glyph"]), "note": note, "facet": id, "part": part}


## Takes a facet on a mark for this climb (tests call it too). Returns the line to show.
func take(part: String, id: String) -> String:
	if not FACETS.has(id) or main.player == null or not main.player.bonds.has(part):
		return ""
	var mine: Dictionary = temp.get(part, {})
	mine[type_of(id)] = id
	temp[part] = mine
	picks += 1
	return TEXT["taken"] % [name_of(id), String(Bonds.PART_NAMES.get(part, part)).to_lower()]


## Takes card `i` of the pick, then the stair goes on.
func choose(i: int) -> void:
	var picks_now: Array = main.camp.get("choices", [])
	if i < 0 or i >= picks_now.size():
		return
	var pk := _split_pick(String(picks_now[i]))
	var said := take(pk[0], pk[1])
	main.camp_choosing = false
	main.camp = {}
	var p = main.player
	var col := Color(0.8, 0.8, 0.85)
	if is_instance_valid(p):
		p.iframes = 2.0
		p.set_physics_process(true)
		var b = p.bonds.get(pk[0])
		if b != null:
			col = b.color()
		main.fx_ring(p.global_position, col, 34.0, 0.4, 3.0)
	if main.wings != null:
		main.wings.unfreeze()
	if said != "":
		main.note_event("camp", said, col, true)  # (in the log, and the feed as the next floor fades in)
	main.sfx("pickup", 0.95, -2.0, 0.0)
	var go: Callable = pending
	pending = Callable()
	if go.is_valid():
		go.call()
	main.stairs.release_fade()


## A climb starts or ends: no facets but the kept ones.
func clear() -> void:
	temp = {}
	climb_use = {}
	echo_cd = {}
	picks = 0
	pending = Callable()
	casts = {}
	struck_q = []
	fell_q = []
	via = ""
	shapes.clear()
	edges.clear()
	trig.clear()
	var p = main.player
	if p != null and is_instance_valid(p):
		p.facet_shards = {}
		p.facet_flash = {}
		p.kindle_split = false
		p.kindle_knot = false
		p.aura_split = false


# --- what shows --------------------------------------------------------------------------

## The HUD's chips: [{part, id, glyph, color, kept, name, lines}], mark by mark.
func chips() -> Array:
	var out: Array = []
	var p = main.player
	if p == null or not is_instance_valid(p) or main.on_train:
		return out
	var m := 0  # (the marks with a facet so far: two marks to a row, a column for each type)
	for part in Bonds.PARTS:
		var b = p.bonds.get(part)
		if b == null or b.has_method("tech_part"):
			continue
		var act := active(part)
		if act.is_empty():
			continue
		var k := kept(main.profile, part)
		var mark := String(Bonds.PART_NAMES.get(part, part)).to_lower()
		for t in ORDER:
			if not act.has(t) or not FACETS.has(String(act[t])):
				continue
			var id := String(act[t])
			var is_kept: bool = String(k.get(t, "")) == id and not temp.get(part, {}).has(t)
			out.append({"part": part, "id": id, "glyph": String(FACETS[id]["glyph"]), "color": b.color(), "kept": is_kept,
				"row": m / 2, "col": (m % 2) * ORDER.size() + ORDER.find(t),
				"name": "%s: %s" % [String(Bonds.PART_NAMES.get(part, part)), name_of(id)],
				"lines": [describe(part, id), (TEXT["hud_kept"] if is_kept else TEXT["hud_temp"]) % mark]})
		m += 1
	return out


## The climber screen's lines for a mark: [{id, name, type, kept, use}], and what it would keep.
func sheet(part: String) -> Dictionary:
	var act := active(part)
	var k := kept(main.profile, part)
	var use := use_of(main.profile, part)
	var rows: Array = []
	for t in ORDER:
		if act.has(t):
			var id := String(act[t])
			rows.append({"id": id, "name": name_of(id), "type": String(TYPES[t]["name"]), "kept": String(k.get(t, "")) == id and not temp.get(part, {}).has(t), "use": float(use.get(id, 0.0))})
	return {"rows": rows, "would": most_used(main.profile, part)}


## The Entity's "How does it work?" topic: its numbers, and the facets by type.
static func talk_facts(_main) -> Dictionary:
	var f := facts()
	f.merge({"facet_cards": str(int(RULES["cards"])), "facet_count": str(FACETS.size()), "split_copies": str(int(RULES["copies"])),
		"split_power": str(int(round(float(RULES["split_power"]) * 100.0))), "echo_power": str(int(round(float(RULES["echo_power"]) * 100.0))),
		"echo_wait": secs(float(RULES["echo_wait"])), "facet_list": list_words()}, true)
	return f


## The facets by type, in words ("Shapes: Split, Gathered... Edges: ...").
static func list_words() -> String:
	var by := {}
	for t in ORDER:
		by[t] = []
	for id in FACETS:
		var t := type_of(String(id))
		if by.has(t):
			by[t].append(name_of(String(id)))
	return String(TEXT["list"]) % [", ".join(by["shape"]), ", ".join(by["edge"]), ", ".join(by["trigger"])]


## Seconds in words: "3", "2.5".
static func secs(x: float) -> String:
	return str(int(round(x))) if is_equal_approx(x, round(x)) else "%.1f" % x


# --- the cast ---------------------------------------------------------------------------

## Casts mark `b`'s spell through its facets (player.gd _release_cast; a
## Trigger's free cast with `free`, at `pw` of its strength: Echo's half if
## not given).
func cast(p, b, free := false, pw := -1.0) -> void:
	var part := String(b.part)
	var act := active(part)
	var ty := String(b.spell().get("type", ""))
	var shape := String(act.get("shape", ""))
	if shape != "" and not works(shape, ty):
		shape = ""  # (a spell it doesn't work on keeps its shape)
	var edge := String(act.get("edge", ""))
	var grav: bool = edge == "gravity"
	var base: float = (pw if pw >= 0.0 else float(RULES["echo_power"])) if free else 1.0
	var echo_scale := {"duration": 0.5} if free and base < 0.99 else {}
	_listen()
	var rec := _record(p, b, shape, edge, ty, free)
	var was: Dictionary = main.blow_ctx
	main.blow_ctx = rec["ctx"]  # (every blow it lands, now or later, is known as this cast's: _on_hit)
	if not free:
		trig.on_cast(p, part)  # (Encore's count, Sentinel's rest)
	b.facet_echo = free
	b.facet_gravity = grav
	if free and String(ECHO_WAY.get(ty, "")) == "flare":
		b.facet_power = base
		_flare(p, b, grav)
		_reset(b)
		main.blow_ctx = was
		return
	var look := SHOW_ECHO if free else 0
	match shape:
		"split":
			_split(p, b, rec, ty, base, echo_scale, grav, look)
		"gathered":
			shapes.gather(p, b, rec, base, echo_scale, grav, look)
		"nova":
			shapes.nova(p, b, rec, base, echo_scale, grav, look)
		_:
			b.facet_power = base
			b.facet_scale = echo_scale
			_one(p, b, grav, ty, look, rec)
	if shape != "gathered":
		edges.touch(p, rec)  # (an Edge on a spell that stays on you: the foes close round you)
	_reset(b)
	main.blow_ctx = was


## Split: the spell's way in SPLIT (fan, more, own, pulse).
func _split(p, b, rec: Dictionary, ty: String, base: float, echo_scale: Dictionary, grav: bool, look: int) -> void:
	look |= SHOW_SPLIT
	var row: Dictionary = SPLIT[ty]
	var scale: Dictionary = echo_scale.duplicate()
	scale.merge(row.get("scale", {}), true)
	var half: float = base * float(RULES["split_power"])
	match String(row.get("way", "fan")):
		"fan":
			var aim: Vector2 = p.aim
			var n := int(RULES["copies"])
			var spread := deg_to_rad(float(row.get("spread", RULES["split_spread"])))
			b.facet_skip = []
			b.facet_scale = scale
			var dirs: Array = []
			for i in n:
				p.aim = aim.rotated(spread * (float(i) - float(n - 1) * 0.5))
				dirs.append(p.aim)
				_launch(p, p.aim, b.color())
				b.facet_power = half
				_one(p, b, grav, ty, look, rec)
			p.aim = aim
			_fan_trails(p, dirs, b.color())
		"more":
			b.facet_scale = scale
			b.facet_power = half
			_one(p, b, grav, ty, look, rec)
		"own":
			b.facet_split = true
			b.facet_scale = scale
			b.facet_power = base
			_one(p, b, grav, ty, 0, rec)
		"pulse":
			var sizes: Array = RULES["pulse_sizes"]
			var om: float = b.overdraw_mult
			var sel: int = b.selected
			for i in sizes.size():
				var sc: Dictionary = scale.duplicate()
				sc["radius"] = float(sizes[i]) * float(scale.get("radius", 1.0))
				if i == 0:
					b.facet_scale = sc
					b.facet_power = half
					_beat(p, b, 1.0, 0)
					_one(p, b, grav, ty, look, rec)
				else:
					FX.later(main, float(RULES["pulse_gap"]) * i, func(): _pulse(p, b, sel, sc, half, grav, om, rec, i))


## A pulse after the first (Split's widening rings), as the cast began.
func _pulse(p, b, sel: int, sc: Dictionary, pw: float, grav: bool, om: float, rec: Dictionary, beat := 1) -> void:
	if not is_instance_valid(p) or p.dead or not p.bonds.values().has(b):
		return
	var keep: int = b.selected
	var echo: bool = bool(rec.get("free", false))
	b.selected = sel
	b.facet_scale = sc
	b.facet_power = pw
	b.facet_gravity = grav
	b.facet_echo = echo
	b.overdraw_mult = om
	var was: Dictionary = main.blow_ctx
	main.blow_ctx = rec.get("ctx", load("res://scripts/climb/guardian_lessons.gd").cast_ctx(b, String(b.part)))
	_beat(p, b, 1.0, beat)
	_one(p, b, grav, String(b.spell().get("type", "")), SHOW_SPLIT | (SHOW_ECHO if echo else 0), rec)
	main.blow_ctx = was
	b.overdraw_mult = 1.0
	_reset(b)
	b.selected = keep


func _reset(b) -> void:
	b.facet_power = 1.0
	b.facet_scale = {}
	b.facet_skip = null
	b.facet_split = false
	b.facet_gravity = false
	b.facet_echo = false


## One copy of the cast (synergies.gd cast: the spell and what other marks
## lend it); with Gravity, the knot where it lands; with Lingering, the pool
## where it lands; with Seeking, its shots steered. `look`: SHOW_SPLIT and
## SHOW_ECHO dress what it throws (a trail on each shot, a burst where each
## lands; an Echo's shimmer). The waves and runes it leaves carry the cast
## (`rec` "ctx"), so what they strike later is known as its blows.
func _one(p, b, grav: bool, ty: String, look := 0, rec := {}) -> void:
	var Syn = load("res://scripts/growth/synergies.gd")
	var at := String(GRAVITY_AT.get(ty, ""))
	var knots: bool = grav and at != "own"
	var shape := String(rec.get("shape", ""))
	var pool: bool = shape == "lingering"
	var seek: bool = shape == "seeking"
	if (not knots and look == 0 and rec.is_empty()) or not main.has_signal("on_hit"):
		Syn.cast(main, p, b)
		return
	var struck: Array = []
	var listen := func(foe, _dmg: float, source: String) -> void:
		if source == "blow" and foe != null and is_instance_valid(foe) and not foe in struck:
			struck.append(foe)
	main.on_hit.connect(listen)
	var n0: int = main.get_child_count()
	var w0: int = main.waves.size()
	var last_rune = main.runes.back() if not main.runes.is_empty() else null
	var worth := maxf(float(b.damage()), float(RULES["pool_floor"]) * float(b.power()))  # (what a pool counts the spell at)
	Syn.cast(main, p, b)
	if main.on_hit.is_connected(listen):
		main.on_hit.disconnect(listen)
	var col: Color = b.color()
	var echo: bool = look & SHOW_ECHO != 0
	# What it left that strikes later: a wave, a rune.
	var rune_at = null
	if not rec.is_empty():
		for i in range(w0, main.waves.size()):
			main.waves[i]["facet_ctx"] = rec["ctx"]
		if not main.runes.is_empty() and (last_rune == null or not is_same(main.runes.back(), last_rune)):
			main.runes.back()["facet_ctx"] = rec["ctx"]
			rune_at = main.runes.back()["pos"]
	# What it threw (a shot, a dart): where it first strikes a foe, or where it ends.
	var kids: Array = main.get_children()
	var shots: Array = []
	for i in range(n0, kids.size()):
		var k = kids[i]
		if "on_strike" in k and "friendly" in k and k.friendly:
			shots.append(k)
	if look != 0 or seek:
		var shown := 0
		for e in struck:
			if look != 0 and is_instance_valid(e) and shown < int(LOOK["impacts"]):
				_impact(main, e.global_position, col, echo)
				shown += 1
		for s in shots:
			_follow(main, s, col, echo, int(LOOK["seek_trail"]) if seek else int(LOOK["trail"]))
	if seek:
		for s in shots:
			shapes.seek(s, col)
	if pool:
		_pool_at(p, b, rec, ty, struck, shots, rune_at, worth)
	if not knots:
		return
	var where := Vector2.ZERO
	var n := 0
	for e in struck:
		if is_instance_valid(e):
			where += e.global_position
			n += 1
	if n > 0:
		knot(main, _off(p, where / n), col)
		return
	if not shots.is_empty():
		for s in shots:
			var done := [false]
			var land := func(pos: Vector2) -> void:
				if done[0]:
					return
				done[0] = true
				knot(main, pos, col)
			s.on_strike.append(func(shot, e): land.call(e.global_position if is_instance_valid(e) else shot.position))
			s.on_end.append(func(_shot, pos): land.call(pos))
		return
	if at == "self" and not (ty == "aura" and p.aura_part == ""):  # (not as an aura is put out)
		knot(main, _off(p, p.global_position), col)


## Lingering: where this copy landed, a pool (LINGER_AT): at your feet, where
## its rune lies, where it struck, where its shot strikes or ends, or where you aimed.
func _pool_at(p, b, rec: Dictionary, ty: String, struck: Array, shots: Array, rune_at, worth: float) -> void:
	if String(LINGER_AT.get(ty, "")) == "self":
		if not (ty == "aura" and p.aura_part == ""):
			shapes.pool(p, b, rec, p.global_position, worth)
		return
	if rune_at != null:
		shapes.pool(p, b, rec, rune_at, worth)
		return
	var where := Vector2.ZERO
	var n := 0
	for e in struck:
		if is_instance_valid(e):
			where += e.global_position
			n += 1
	if n > 0:
		shapes.pool(p, b, rec, where / n, worth)
		return
	if not shots.is_empty():
		var s = shots[0]
		var done := [false]
		var land := func(pos: Vector2) -> void:
			if done[0] or not is_instance_valid(p):
				return
			done[0] = true
			shapes.pool(p, b, rec, pos, worth)
		s.on_strike.append(func(shot, e): land.call(e.global_position if is_instance_valid(e) else shot.position))
		s.on_end.append(func(_shot, pos): land.call(pos))
		return
	var reach = b.stat("reach")
	var far := minf(float(reach) if reach != null else 140.0, 140.0)
	shapes.pool(p, b, rec, main.grid.walkable_point(p.global_position, p.global_position + p.aim * far, 12.0), worth)


# --- the casts' blows -----------------------------------------------------------------------

## A cast noted (`casts`): what its blows bring (its Shape and Edge), its
## colour and power; `ctx` is main.blow_ctx with its id, carried by what it throws or leaves.
func _record(p, b, shape: String, edge: String, ty: String, free: bool) -> Dictionary:
	for id in casts.keys():
		if clock - float(casts[id]["born"]) > float(RULES["keep_cast"]):
			casts.erase(id)
	while casts.size() >= 24:
		casts.erase(casts.keys().min())
	_cast_n += 1
	var ctx: Dictionary = main.blow_ctx.duplicate(true)
	ctx["facet"] = _cast_n
	var rec := {"id": _cast_n, "part": String(b.part), "b": b, "shape": shape, "edge": edge, "ty": ty, "col": b.color(),
		"power": float(b.power()), "free": free, "born": clock, "ctx": ctx, "leaps": int(RULES["chain_most"])}
	casts[_cast_n] = rec
	return rec


func _listen() -> void:
	if main.has_signal("on_hit") and not main.on_hit.is_connected(_on_hit):
		main.on_hit.connect(_on_hit)


## Any foe lost health (main.gd on_hit): a blow of a cast whose Edge or
## Chain works from its blows waits for the next tick (while it lands, a
## blow mustn't be changed); a Bloom's or a Brand's sign goes on at once (the
## blow may be the one that kills).
func _on_hit(foe, dmg: float, source: String) -> void:
	if source != "blow" or foe == null or not is_instance_valid(foe) or bool(foe.get("ally")):
		return
	var id := int(main.blow_ctx.get("facet", 0))
	if id == 0 or not casts.has(id):
		return
	var rec: Dictionary = casts[id]
	if not (String(rec["edge"]) in HIT_EDGES or String(rec["shape"]) == "chain"):
		return
	edges.marked_now(foe, rec)
	if struck_q.size() < 48:
		struck_q.append({"e": foe, "dmg": dmg, "id": id, "via": via, "at": foe.global_position})


## A foe fell (kills.gd): Bloom and Reaping see to it on the next tick.
func foe_fell(e) -> void:
	if e == null or not is_instance_valid(e) or fell_q.size() >= 24:
		return
	var bloom = e.get_meta("facet_bloom") if e.has_meta("facet_bloom") else {}
	fell_q.append({"at": e.global_position, "max_hp": float(e.max_hp), "boss": e.is_boss(), "bloom": bloom, "radius": float(e.radius)})


## Each tick: the blows and falls since the last.
func _work(p) -> void:
	if not struck_q.is_empty():
		var q := struck_q
		struck_q = []
		edges.struck(p, q)
	if not fell_q.is_empty():
		var q := fell_q
		fell_q = []
		for f in q:
			edges.fell(p, f)
			trig.fell(p, f)


## A blow your weapon lands (player.gd _strike): times this on a branded foe.
func brand_hit(e) -> float:
	return edges.brand_hit(e)


## You were struck and live (player.gd receive_attack): Last Stand.
func hurt(p, source) -> void:
	trig.hurt(p, source)


## A knot never forms on top of you: at least RULES "knot_off" out, toward it (or where you aim).
func _off(p, at: Vector2) -> Vector2:
	var to: Vector2 = at - p.global_position
	var least := float(RULES["knot_off"])
	if to.length() >= least:
		return at
	var dir: Vector2 = to.normalized() if to.length() > 4.0 else p.aim
	return main.grid.walkable_point(p.global_position, p.global_position + dir * least, 12.0)


## Gravity: the foes within reach of `at` are dragged into a tight knot,
## held (staggered) a moment, then let go; a beast only nudged toward it.
## It shows as a vortex in the mark's colour (a dark eye on the ground,
## glowing arms winding in, streaks sucked toward it, each held foe's drag
## line), a jolt and a deep whomp as it forms, a shockwave as it lets go.
static func knot(main, at: Vector2, col: Color) -> void:
	var reach := float(RULES["gravity_reach"])
	var pull := float(RULES["gravity_pull"])
	var hold := float(RULES["gravity_hold"])
	var now := Time.get_ticks_msec() * 0.001
	var foes: Array = []
	for e in main.targets():
		if e.dead or e.global_position.distance_to(at) > reach + e.radius:
			continue
		if e.has_meta("facet_knot") and float(e.get_meta("facet_knot")) > now:
			continue  # (already in a knot)
		if e.has_method("is_boss") and e.is_boss():
			var to: Vector2 = at - e.global_position
			_shift(e, to.limit_length(minf(float(RULES["boss_nudge"]), maxf(0.0, to.length() - e.radius))))
			continue
		foes.append(e)
	var slots: Array = []
	var starts: Array = []
	for i in foes.size():
		var e = foes[i]
		e.set_meta("facet_knot", now + pull + hold)
		slots.append(Vector2.from_angle(TAU * i / maxf(1.0, foes.size()) + 0.4) * (float(RULES["gravity_tight"]) if foes.size() > 1 else 0.0))
		starts.append(e.global_position)
		if e.has_method("stagger"):
			e.stagger(pull + hold)
	var item := _floor_fx(main, pull + hold + 0.35, func(bt, it): _knot_floor(bt, it, at, pull, hold, reach),
		func(it, delta):
			var age: float = it["age"]
			if age > pull + hold:
				return
			for i in foes.size():
				var e = foes[i]
				if not is_instance_valid(e) or e.dead:
					continue
				var d: Vector2 = at + slots[i] - e.global_position
				var k := clampf(delta / maxf(pull - age, delta), 0.0, 1.0) if age < pull else 0.5
				_shift(e, d * k))
	item["at"] = at
	_glow(main, pull + hold + 0.4, func(bt, it): _knot_glow(bt, it, at, col, foes, starts, pull, hold, reach))
	main.shake(float(LOOK["knot_shake"]) * loud())
	main.light_flash(at, col, 2.4, 1.8, pull + hold)
	main.sfx_at(at, "slam_beast", 0.55, -1.0)  # (the whomp)
	main.sfx_at(at, "gust", 0.5, -3.0)
	FX.later(main, pull + hold, func(): _let_go(main, at, col, reach))


## The knot lets go: a shockwave ring, a burst of sparks, a jolt.
static func _let_go(main, at: Vector2, col: Color, reach: float) -> void:
	var k := loud()
	main.fx_ring(at, col, reach * 1.2, 0.45, 9.0 * k)
	main.fx_ring(at, col.lightened(0.5), reach * 0.75, 0.3, 4.0)
	_glow(main, 0.4, func(bt, it):
		var f: float = clampf(float(it["age"]) / 0.4, 0.0, 1.0)
		var r := lerpf(20.0, reach * 1.3, ease(f, 0.4))
		_ring(bt, at, r, 16.0 * (1.0 - f) + 2.0, Color(col, 0.7 * (1.0 - f) * k))
		_ring(bt, at, r * 0.8, 6.0 * (1.0 - f) + 1.0, Color(col.lightened(0.6), 0.6 * (1.0 - f) * k)))
	_pt().burst(main, at, "reaction", 1.6 * k, Vector2.ZERO, col)
	main.shake(float(LOOK["release_shake"]) * k)
	main.light_flash(at, col, 1.8, 1.6, 0.3)
	main.sfx_at(at, "stone_thud", 0.65, -3.0)


## Moves a foe by `step`, stopping at walls.
static func _shift(e, step: Vector2) -> void:
	if step.length() < 0.01:
		return
	if e.has_method("move_and_collide"):
		e.move_and_collide(step)
	else:
		e.global_position += step


## The knot's eye on the ground: a dark pool that darkens the floor while it holds.
static func _knot_floor(bt, it: Dictionary, at: Vector2, pull: float, hold: float, reach: float) -> void:
	var age: float = it["age"]
	var a := clampf(age / 0.12, 0.0, 1.0) * (clampf(1.0 - (age - pull - hold) / 0.35, 0.0, 1.0) if age > pull + hold else 1.0)
	var r := lerpf(reach * 0.75, 46.0, clampf(age / maxf(pull, 0.01), 0.0, 1.0))
	var dark := float(LOOK["knot_dark"]) * a * loud()
	bt.soft(at, Vector2(r * 1.5, r * 1.5), Color(0.0, 0.0, 0.02, dark))
	bt.dot(at, 22.0, Color(0.01, 0.0, 0.03, dark * 1.3))


## The vortex (additive, over the dark): a collapsing rim, glowing arms
## winding in, streaks sucked toward the eye, a drag line from where each
## held foe stood and a band round it, and a bright ring round the dark eye.
static func _knot_glow(bt, it: Dictionary, at: Vector2, col: Color, foes: Array, starts: Array, pull: float, hold: float, reach: float) -> void:
	var age: float = it["age"]
	var end := pull + hold
	var a := clampf(age / 0.06, 0.0, 1.0) * (clampf(1.0 - (age - end) / 0.35, 0.0, 1.0) if age > end else 1.0) * loud()
	if a <= 0.0:
		return
	var draw_in := clampf(age / maxf(pull, 0.01), 0.0, 1.0)
	var r: float = lerpf(reach, float(RULES["gravity_tight"]) + 52.0, ease(draw_in, 0.6))
	var spin := age * 5.0
	var hot := col.lightened(0.45)
	# The rim, drawing in.
	_ring(bt, at, r, 6.0, Color(col, 0.55 * a))
	_ring(bt, at, r + 7.0, 10.0, Color(col, 0.16 * a))
	# The arms: tapered ribbons winding into the eye.
	var arms := int(LOOK["knot_arms"])
	for arm in arms:
		var base := spin + TAU * arm / arms
		var spine := PackedVector2Array()
		var widths := PackedFloat32Array()
		for s in 13:
			var f := float(s) / 12.0
			spine.append(at + Vector2.from_angle(base + f * 2.8) * r * (1.0 - f * 0.86))
			widths.append((2.0 + 22.0 * pow(sin(minf(f * 1.6, 1.0) * PI * 0.5), 0.8) * (1.0 - f)) * (0.6 + 0.4 * r / reach))
		_ribbon(bt, spine, widths, Color(col, 0.38 * a), Color(hot, 0.75 * a))
		bt.polyline(spine, Color(hot, 0.55 * a), 2.0)
	# Streaks sucked inward while it pulls and holds.
	if age < end:
		var n := int(float(LOOK["knot_streaks"]) * loud())
		for i in n:
			var life := fmod(age * 1.5 + float(i) * 0.618, 1.0)
			var rr := reach * 1.1 * (1.0 - life) + 14.0
			var ang := float(i) * 2.39996 + life * 2.2 + spin * 0.3
			var head := at + Vector2.from_angle(ang) * rr
			var tail := at + Vector2.from_angle(ang - 0.22) * (rr + 30.0 * (1.0 - life * 0.6))
			_wedge(bt, tail, head, 3.0, Color(hot, 0.85 * a * sin(life * PI)))
	# Each held foe: the line it was dragged along, and a band round it.
	for i in foes.size():
		var e = foes[i]
		if not is_instance_valid(e) or e.dead:
			continue
		var pos: Vector2 = e.global_position
		var drag := clampf(1.0 - age / (pull + 0.35), 0.0, 1.0)
		if drag > 0.0 and i < starts.size():
			var s0: Vector2 = starts[i]
			_wedge(bt, s0, pos, 10.0, Color(col, 0.5 * a * drag))
			_wedge(bt, s0, pos, 3.0, Color(hot, 0.8 * a * drag))
			var side := (pos - s0).normalized().orthogonal() * 9.0
			for sgn in [-1.0, 1.0]:
				_wedge(bt, s0 + side * sgn, pos + side * sgn * 0.6, 2.0, Color(hot, 0.4 * a * drag))
		if age < end:
			var er: float = float(e.radius) + 7.0
			for q in 3:
				var qa := -spin * 1.6 + TAU * q / 3.0
				bt.polyline(_arc_pts(pos, er, qa, qa + 1.2, 8), Color(hot, 0.7 * a), 2.5)
	# The eye: a bright ring round the dark, pulsing.
	var pulse := 1.0 + 0.12 * sin(age * 30.0)
	bt.dot(at, 30.0 * pulse, Color(col, 0.18 * a))
	_ring(bt, at, 15.0 * pulse, 5.0, Color(hot, 0.95 * a))
	_ring(bt, at, 22.0 * pulse, 3.0, Color(col, 0.5 * a))


# --- the facets' looks: glow helpers ---------------------------------------------------

const SHOW_SPLIT := 1
const SHOW_ECHO := 2
static var _add_mat: CanvasItemMaterial
static var _mirror: Script


## How loud the facets show: full under Full and Clear combat cues (they are
## your own spells, not a foe's warning), toned down a little under Minimal.
static func loud() -> float:
	return float(LOOK["minimal"]) if String(load("res://scripts/combat/combat.gd").cue_level) == "minimal" else 1.0


static func _pt() -> Script:
	return load("res://scripts/draw/particles.gd")


## Something glowing for `seconds` (added light, over the darkness):
## paint(bt, it) each frame, tick(it, delta) (set it.done to end it; it.t
## counts down, it.age up). Everything goes into one shared layer painted
## as ONE batch a frame (_layer); a passing look (no tick) is skipped while
## LOOK "most" are already showing.
static func _glow(main, seconds: float, paint: Callable, tick := Callable()) -> Dictionary:
	return _item(main, seconds, paint, tick, true)


## The same on the floor (under the climber and the foes, not added light).
static func _floor_fx(main, seconds: float, paint: Callable, tick := Callable()) -> Dictionary:
	return _item(main, seconds, paint, tick, false)


static func _item(main, seconds: float, paint: Callable, tick: Callable, high: bool) -> Dictionary:
	var it := {"t": seconds, "age": 0.0, "done": false, "paint": paint, "tick": tick}
	var n = _layer(main, high)
	if n == null:
		return it
	var items: Array = n.data["items"]
	if not tick.is_valid() and items.size() >= int(LOOK["most"]):
		it["done"] = true
		return it
	items.append(it)
	it["node"] = n
	return it


## The shared layer (one node under the spell effects, spell_fx.gd: it
## pauses with the fight, and a new floor clears it), made when first needed
## and gone again once it holds nothing.
static func _layer(main, high: bool):
	var fx = FX.of(main)
	if fx == null:
		return null
	var key := "facet_glow" if high else "facet_floor"
	var n = fx.get_meta(key) if fx.has_meta(key) else null
	if n != null and is_instance_valid(n) and not n.is_queued_for_deletion():
		return n
	n = FX.lasting(main, INF, func(node, delta): return _layer_tick(node, delta), func(node): _layer_paint(node), {"items": []}, {"z": 46 if high else 11, "fade_in": false})
	if n == null:
		return null
	if high:
		if _add_mat == null:
			_add_mat = CanvasItemMaterial.new()
			_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		n.material = _add_mat
	fx.set_meta(key, n)
	return n


static func _layer_tick(node, delta: float) -> bool:
	var items: Array = node.data["items"]
	if items.is_empty():
		return false
	var n := items.size()
	var keep: Array = []
	for i in n:
		var it: Dictionary = items[i]
		it["t"] = float(it["t"]) - delta
		it["age"] = float(it["age"]) + delta
		var tk: Callable = it["tick"]
		if tk.is_valid() and not it["done"]:
			tk.call(it, delta)
		if float(it["t"]) > 0.0 and not it["done"]:
			keep.append(it)
	for i in range(n, items.size()):
		keep.append(items[i])  # (added by a tick just now)
	node.data["items"] = keep
	return true


static func _layer_paint(node) -> void:
	var bt := DrawUtil.Batch.new()
	for it in node.data["items"]:
		var pt: Callable = it["paint"]
		if pt.is_valid():
			pt.call(bt, it)
	bt.flush(node)


static func _arc_pts(c: Vector2, r: float, from: float, to: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n + 1)
	for i in n + 1:
		out[i] = c + Vector2.from_angle(lerpf(from, to, float(i) / n)) * r
	return out


## A ring `w` wide (a closed strip; no round caps).
static func _ring(bt, c: Vector2, r: float, w: float, col: Color, n := 40) -> void:
	if r <= 0.5 or col.a <= 0.0:
		return
	bt.polyline(_arc_pts(c, r, 0.0, TAU, n), col, w)


## A streak from `from` (faded out) to `to` (bright), `w` wide at its head.
static func _wedge(bt, from: Vector2, to: Vector2, w: float, col: Color) -> void:
	if col.a <= 0.0 or from.distance_squared_to(to) < 1.0:
		return
	var s := (to - from).normalized().orthogonal() * w * 0.5
	bt.pts.append_array([from, to + s, to - s])
	bt.cols.append_array([Color(col, 0.0), col, col])


## A tapered ribbon along `spine` (widths per point), its edge `col`, its middle `mid`.
static func _ribbon(bt, spine: PackedVector2Array, widths: PackedFloat32Array, col: Color, mid: Color) -> void:
	var n := spine.size()
	var side := PackedVector2Array()
	side.resize(n)
	for i in n:
		var d := spine[mini(i + 1, n - 1)] - spine[maxi(i - 1, 0)]
		side[i] = d.normalized().orthogonal()
	for i in n - 1:
		var a0 := spine[i] + side[i] * widths[i] * 0.5
		var a1 := spine[i] - side[i] * widths[i] * 0.5
		var b0 := spine[i + 1] + side[i + 1] * widths[i + 1] * 0.5
		var b1 := spine[i + 1] - side[i + 1] * widths[i + 1] * 0.5
		bt.pts.append_array([a0, b0, spine[i + 1], a0, spine[i + 1], spine[i], spine[i], spine[i + 1], b1, spine[i], b1, a1])
		bt.cols.append_array([col, col, mid, col, mid, mid, mid, mid, col, mid, col, col])


## A bright flash where a copy leaves you: a star of rays and a cone.
func _launch(p, dir: Vector2, col: Color) -> void:
	var at: Vector2 = p.global_position + dir * (float(p.radius) + 12.0) + Vector2(0, -p.jump_height())
	var k := loud()
	_glow(main, 0.2, func(bt, it):
		var f: float = clampf(float(it["age"]) / 0.2, 0.0, 1.0)
		var g := 1.0 - f
		bt.dot(at, 16.0 * g + 4.0, Color(col, 0.5 * g * k))
		bt.dot(at, 7.0 * g + 2.0, Color(1.0, 1.0, 1.0, 0.9 * g * k))
		for i in 6:
			var ra := dir.angle() + TAU * i / 6.0 + 0.3
			var len := (38.0 if i == 0 else 18.0) * (0.5 + f)
			_wedge(bt, at, at + Vector2.from_angle(ra) * len, 4.0 * g, Color(col.lightened(0.4), 0.9 * g * k))
		_wedge(bt, at, at + dir * (30.0 + 60.0 * f), 18.0 * g, Color(col, 0.6 * g * k)))
	_pt().burst(main, at, "spray", 0.7 * k, dir, col)
	main.light_flash(at, col, 1.0, 1.4, 0.15)


## The fan's trails: a bright streak out along each copy's way.
func _fan_trails(p, dirs: Array, col: Color) -> void:
	var at: Vector2 = p.global_position + Vector2(0, -p.jump_height())
	var k := loud()
	_glow(main, 0.34, func(bt, it):
		var f: float = clampf(float(it["age"]) / 0.34, 0.0, 1.0)
		for d in dirs:
			var tip: Vector2 = at + d * (30.0 + 240.0 * ease(f, 0.4))
			var tail: Vector2 = at + d * (20.0 + 150.0 * f * f)
			_wedge(bt, tail, tip, 14.0 * (1.0 - f) + 2.0, Color(col, 0.55 * (1.0 - f) * k))
			_wedge(bt, tail, tip, 4.0, Color(col.lightened(0.5), 0.9 * (1.0 - f) * k)))


## A thick bright ring for one beat of a pulse (Split's widening rings), and a jolt.
func _beat(p, b, size: float, i: int) -> void:
	var rad = b.stat("radius")
	_beat_at(p.global_position, (float(rad) if rad != null else 90.0) * size, b.color(), i)


func _beat_at(at: Vector2, r: float, col: Color, i: int) -> void:
	var k := loud()
	var w := float(LOOK["pulse_width"])
	_glow(main, 0.32, func(bt, it):
		var f: float = clampf(float(it["age"]) / 0.32, 0.0, 1.0)
		var rr := lerpf(r * 0.35, r, ease(f, 0.35))
		_ring(bt, at, rr, w * (1.0 - f) + 3.0, Color(col, 0.75 * (1.0 - f * 0.7) * k), 48)
		_ring(bt, at, rr - w * 0.4, 3.0, Color(col.lightened(0.6), 0.9 * (1.0 - f) * k), 48)
		_ring(bt, at, rr * 0.8, w * 0.6 * (1.0 - f), Color(col, 0.25 * (1.0 - f) * k), 48))
	main.shake((float(LOOK["pulse_shake"]) + 0.6 * i) * k)
	main.sfx("stone_thud", 0.85 + 0.16 * i, -5.0, 0.0)  # (not the slam: that sound means a brute's heavy blow to dodge)
	main.light_flash(at, col, 1.2 + 0.4 * i, 1.2, 0.18)


## A burst where a copy lands (an Echo's with a pale shimmer ring).
static func _impact(main, at: Vector2, col: Color, echo: bool) -> void:
	var k := loud()
	main.fx_ring(at, col, 44.0, 0.28, 5.0 * k)
	if echo:
		main.fx_ring(at, Color(0.95, 0.95, 1.0), 30.0, 0.35, 2.5)
	_glow(main, 0.22, func(bt, it):
		var f: float = clampf(float(it["age"]) / 0.22, 0.0, 1.0)
		bt.dot(at, 26.0 * (1.0 - f) + 4.0, Color(col, 0.45 * (1.0 - f) * k))
		bt.dot(at, 10.0 * (1.0 - f), Color(1.0, 1.0, 1.0, 0.8 * (1.0 - f) * k)))
	_pt().burst(main, at, "reaction", 0.6 * k, Vector2.ZERO, col)


## A trail behind something a copy threw (a shot, a dart), a burst where it
## lands; an Echo's shot also wears a pale shimmering rim: free, from your body.
static func _follow(main, shot, col: Color, echo: bool, keep := -1) -> void:
	if shot == null or not is_instance_valid(shot):
		return
	var k := loud()
	var trail := PackedVector2Array()
	var it := _glow(main, 4.0, func(bt, item):
		var tr: PackedVector2Array = item["trail"]
		var n := tr.size()
		if n < 2:
			return
		var fade: float = clampf(float(item["t"]) / 0.15, 0.0, 1.0) if bool(item.get("gone", false)) else 1.0
		var tint: Color = col.lerp(Color(0.92, 0.95, 1.0), 0.45) if echo else col
		var widths := PackedFloat32Array()
		widths.resize(n)
		for i in n:
			widths[i] = 1.0 + 15.0 * pow(float(i) / float(n - 1), 1.5)
		_ribbon(bt, tr, widths, Color(tint, 0.0), Color(tint.lightened(0.25), 0.7 * fade * k))
		var head := tr[n - 1]
		bt.dot(head, 18.0, Color(tint, 0.3 * fade * k))
		if echo:
			var ang := float(item["age"]) * 9.0
			for q in 4:
				var qa := ang + TAU * q / 4.0
				bt.polyline(_arc_pts(head, 15.0, qa, qa + 0.9, 6), Color(0.95, 0.97, 1.0, 0.85 * fade * k), 2.0),
		func(item, _delta):
			if bool(item.get("gone", false)):
				return
			var s = item.get("shot")
			if s == null or not is_instance_valid(s) or s.is_queued_for_deletion():
				item["gone"] = true
				item["t"] = minf(float(item["t"]), 0.15)
				return
			var tr: PackedVector2Array = item["trail"]
			tr.append(s.global_position)
			if tr.size() > int(LOOK["trail"]):
				tr.remove_at(0)
			item["trail"] = tr)
	it["shot"] = shot
	it["trail"] = trail
	if "on_strike" in shot:
		shot.on_strike.append(func(s, e):
			_impact(main, e.global_position if is_instance_valid(e) else s.global_position, col, echo))
	if "on_end" in shot:
		shot.on_end.append(func(_s, pos): _impact(main, pos, col, echo))


## An Echo of a spell that stays on you: one burst of fire around you.
func _flare(p, b, grav: bool) -> void:
	var at: Vector2 = p.global_position
	var r := maxf(float(RULES["flare_reach"]), float(b.stat("radius") if b.stat("radius") != null else 0.0) * 1.3)
	var dmg: float = float(RULES["flare"]) * b.power() * b.flow_power
	var col: Color = b.color()
	var hit: Array = []
	for e in main.targets():
		if e.dead or e.global_position.distance_to(at) > r + e.radius:
			continue
		e.take_hit(dmg, (e.global_position - at).normalized(), 140.0)
		if is_instance_valid(e) and not e.dead:
			load("res://scripts/combat/reactions.gd").apply(main, e, "burning", 2.0, "flare", maxf(1.0, dmg * 0.25))
		hit.append(e)
	main.fx_ring(at, col, r, 0.35, 5.0)
	_beat_at(at, r, col, 0)
	main.fx_burst(at, Vector2.ZERO, col, 16, 260.0)
	_pt().burst(main, at, "ember_burst", 1.5 * loud(), Vector2.ZERO, col)
	main.light_flash(at, col, 1.4, 1.2, 0.3)
	main.sfx("burn", 1.1, -2.0)
	if grav:
		var where := Vector2.ZERO
		for e in hit:
			if is_instance_valid(e):
				where += e.global_position
		knot(main, _off(p, where / hit.size() if not hit.is_empty() else at), col)


# --- Echo of the body --------------------------------------------------------------------

## The climber's `part` did its own move (player.gd: a finisher landing, a
## roll, a parry...): with Echo on that mark and its wait run down, its spell
## fires by itself at half strength, free, toward `toward` if given; the mark
## flares, a glowing afterimage of you casts it and the mark's sigil rises.
func body_move(p, part: String, toward = null) -> void:
	trigger_cast(p, part, "echo", float(RULES["echo_power"]), toward)


## How long a Trigger waits after it fires (Encore and Heartbeat keep their own count).
static func wait_of(id: String) -> float:
	match id:
		"echo":
			return float(RULES["echo_wait"])
		"reaping":
			return float(RULES["reap_wait"])
		"sentinel":
			return float(RULES["sentinel_wait"])
		"last_stand":
			return float(RULES["stand_wait"])
	return 0.0


## A Trigger fires: the mark on `part` (with Trigger `id` on, its wait run
## down, not paralyzed, dark or passive) casts by itself at `pw` of its
## strength, free, aimed at `toward` (a foe) if given, your aim put back
## after; it notes its own worth for itself (no growth, strain or essence).
## Each Trigger shows its own way (facet_triggers.gd show). True if it fired.
func trigger_cast(p, part: String, id: String, pw: float, toward = null) -> bool:
	if p == null or not is_instance_valid(p) or p.dead or main.on_train:
		return false
	var b = p.bonds.get(part)
	if b == null or b.has_method("tech_part") or String(active(part).get("trigger", "")) != id:
		return false
	if float(echo_cd.get(part, 0.0)) > 0.0 or b.paralyzed or bool(b.spell().get("passive", false)):
		return false
	if MarkUse.dark(main.profile, part):
		return false
	var wait := wait_of(id)
	if wait > 0.0:
		echo_cd[part] = wait
	p.facet_flash[part] = float(RULES["echo_flash"])
	var aim: Vector2 = p.aim
	if is_instance_valid(toward) and toward is Node2D:
		var d: Vector2 = toward.global_position - p.global_position
		if d.length() > 1.0:
			p.aim = d.normalized()
	trig.show(p, b, part, id, toward)
	var om: float = b.overdraw_mult
	b.overdraw_mult = 1.0
	var was: Dictionary = main.blow_ctx
	var wb: bool = main.weapon_blow
	main.weapon_blow = false
	main.blow_ctx = load("res://scripts/climb/guardian_lessons.gd").cast_ctx(b, part)
	cast(p, b, true, pw)
	main.blow_ctx = was
	main.weapon_blow = wb
	b.overdraw_mult = om
	if is_instance_valid(p):
		p.aim = aim
	note_use(part, b.cost() * pw, id)
	return true


## An Echo's moment: the mark flares, a glowing afterimage of you lunges
## into the cast, the mark's sigil rises over your head, a crisp chime.
func _echo_show(p, b, part: String) -> void:
	var col: Color = b.color()
	var k := loud()
	var spot: Vector2 = p.global_position + p._mark_anchor(part, p.aim.orthogonal())
	main.fx_ring(spot, col, 34.0, 0.3, 4.0)
	main.fx_ring(p.global_position, Color(0.95, 0.96, 1.0), 46.0, 0.35, 2.5)
	_pt().burst(main, spot, "flourish", 0.8 * k, Vector2.ZERO, col)
	main.light_flash(spot, col, 1.4, 1.6, 0.3)
	main.sfx("chime", 1.25, -3.0, 0.0)
	main.sfx("ready", 1.45, -6.0)
	# The afterimage: your figure in the mark's light, lunging into the cast.
	if _mirror == null:
		_mirror = load("res://scripts/combat/mirror.gd")
	var look: Dictionary = _mirror.climber_look(p)
	var at: Vector2 = p.global_position + Vector2(0, -p.jump_height())
	var f: Vector2 = p.aim
	var seconds := float(LOOK["echo_ghost"])
	FX.item(main, seconds, Callable(), func(bt, it):
		var g: float = clampf(float(it["age"]) / seconds, 0.0, 1.0)
		var node = it.get("node")
		if node == null or not is_instance_valid(node):
			return
		var gb = DrawUtil.Batch.new()
		gb.shaded = false
		_mirror.draw_climber(gb, look, {"f": f, "sd": f.orthogonal(), "t": 0.0, "weapon": "fists", "w": load("res://scripts/items/weapons.gd").info("fists"), "radius": 14.0,
			"swing": clampf(g * 2.0, 0.0, 1.0), "arc": 1.2, "side": 1.0})
		var alpha := 0.7 * (1.0 - g * g) * k
		var tint: Color = Color.from_hsv(col.h, maxf(col.s, 0.45), 1.0)
		var shape: PackedVector2Array = gb.pts.duplicate()
		var halo: PackedColorArray = gb.cols.duplicate()
		for i in gb.cols.size():
			var c: Color = gb.cols[i]
			var l := 0.45 + 0.75 * c.get_luminance()
			gb.cols[i] = Color(tint.r * l, tint.g * l, tint.b * l, alpha * c.a)
			halo[i] = Color(tint, 0.3 * alpha * c.a)
		var where: Vector2 = at + f * (16.0 + 34.0 * ease(g, 0.4))
		var sc := 1.35 + 0.3 * g
		bt.soft(where, Vector2(40.0, 40.0), Color(tint, 0.4 * (1.0 - g) * k))
		bt.pts = Transform2D(0.0, Vector2.ONE * (sc + 0.22), 0.0, where) * shape
		bt.cols = halo
		bt.flush(node)
		gb.pts = Transform2D(0.0, Vector2.ONE * sc, 0.0, where) * gb.pts
		gb.flush(node), true)
	# The sigil: the mark's sign rising over your head.
	var sig := float(LOOK["echo_sigil"])
	var steps: int = maxi(1, int(b.step))
	_glow(main, sig, func(bt, it):
		var g: float = clampf(float(it["age"]) / sig, 0.0, 1.0)
		var pop := clampf(g / 0.15, 0.0, 1.0)
		var a := (1.0 - clampf((g - 0.6) / 0.4, 0.0, 1.0)) * k
		var c: Vector2 = (p.global_position if is_instance_valid(p) else at) + Vector2(0, -44.0 - float(LOOK["echo_rise"]) * ease(g, 0.5))
		var r := 18.0 * (0.6 + 0.4 * ease(pop, 0.3)) * (1.0 + 0.25 * (1.0 - pop))
		var spin := g * 2.4
		bt.dot(c, r * 1.7, Color(col, 0.22 * a))
		_ring(bt, c, r, 3.5, Color(col.lightened(0.3), 0.95 * a), 36)
		_ring(bt, c, r * 1.32, 1.8, Color(col, 0.6 * a), 36)
		for tri in 2:
			var pts := PackedVector2Array()
			for v in 4:
				pts.append(c + Vector2.from_angle(spin * (1.0 if tri == 0 else -1.0) + TAU * v / 3.0 + PI * tri) * r * 0.86)
			bt.polyline(pts, Color(col.lightened(0.5), 0.9 * a), 2.2)
		for s in steps:
			var sa := -PI / 2.0 + (float(s) - (steps - 1) * 0.5) * 0.42
			bt.dot(c + Vector2.from_angle(sa) * r * 1.32, 3.0, Color(1.0, 1.0, 1.0, 0.9 * a))
		bt.dot(c, 4.5, Color(1.0, 1.0, 1.0, 0.95 * a)))


## Each tick (player.gd): the Triggers' waits, a barrier's shards, a mark's
## flash; the blows and falls since the last tick; the Triggers that watch.
func tick(p, delta: float) -> void:
	clock += delta
	for part in echo_cd.keys():
		echo_cd[part] = float(echo_cd[part]) - delta
		if float(echo_cd[part]) <= 0.0:
			echo_cd.erase(part)
	_work(p)
	trig.tick(p, delta)
	for part in p.facet_flash.keys():
		p.facet_flash[part] = float(p.facet_flash[part]) - delta
		if float(p.facet_flash[part]) <= 0.0:
			p.facet_flash.erase(part)
	if not p.facet_shards.is_empty():
		p.facet_shards["t"] = float(p.facet_shards["t"]) - delta
		if float(p.facet_shards["t"]) <= 0.0:
			p.facet_shards = {}


# --- Split's own shapes -------------------------------------------------------------------

## A barrier split: three crystal plates circle the climber, each stopping
## one whole blow (up to RULES "shard_share" of the shell) before it shatters.
func shards(p, b, shield: float, seconds: float) -> void:
	var n := int(RULES["copies"])
	var col: Color = b.color()
	var id := Time.get_ticks_usec()
	p.facet_shards = {"n": n, "total": n, "t": seconds, "dur": seconds, "block": shield * float(RULES["shard_share"]), "color": col, "id": id}
	_glow(main, seconds + 0.1, func(bt, _it): _shard_glow(bt, p, id),
		func(it, _delta):
			if not is_instance_valid(p) or p.dead or p.facet_shards.get("id", 0) != id:
				it["done"] = true)
	main.fx_ring(p.global_position, col, float(LOOK["shard_orbit"]) + 20.0, 0.35, 5.0)
	_pt().burst(main, p.global_position, "frost", 1.2 * loud(), Vector2.ZERO, col)
	main.light_flash(p.global_position, col, 1.3, 1.4, 0.25)
	main.sfx("crystal", 1.1, -4.0)
	main.sfx("parry", 0.8, -7.0)


## The shards' light (added, over the dark): a halo on each and a trail along its orbit.
static func _shard_glow(bt, p, id: int) -> void:
	if not is_instance_valid(p):
		return
	var sh: Dictionary = p.facet_shards
	if sh.get("id", 0) != id:
		return
	var k := loud()
	var col: Color = sh["color"]
	var hot := col.lightened(0.5)
	var orbit := float(LOOK["shard_orbit"])
	var size := float(LOOK["shard_size"])
	var c: Vector2 = p.global_position + Vector2(0, -p.jump_height())
	for i in int(sh["n"]):
		var ang := shard_angle(i, int(sh["total"]))
		var spine := _arc_pts(c, orbit, ang - 1.1, ang, 10)
		var widths := PackedFloat32Array()
		widths.resize(spine.size())
		for j in spine.size():
			widths[j] = size * 1.6 * pow(float(j) / float(spine.size() - 1), 1.4)
		_ribbon(bt, spine, widths, Color(col, 0.0), Color(hot, 0.85 * k))
		var at := c + Vector2.from_angle(ang) * orbit
		bt.dot(at, size * 1.5, Color(col, 0.16 * k))
		bt.dot(at, size * 0.6, Color(hot, 0.35 * k))


## The angle shard `i` circles at now.
static func shard_angle(i: int, total: int, back := 0.0) -> float:
	return (Time.get_ticks_msec() * 0.001 - back) * float(LOOK["shard_spin"]) + TAU * i / maxf(1.0, total)


## Where shard `i` circles now (local to the climber).
static func shard_spot(i: int, total: int) -> Vector2:
	return Vector2.from_angle(shard_angle(i, total)) * float(LOOK["shard_orbit"])


## A blow meets the shards: one shatters and takes what it can. Returns what's left of the blow.
func shard_block(p, dmg: float) -> float:
	var sh: Dictionary = p.facet_shards
	var n := int(sh.get("n", 0))
	if n <= 0:
		return dmg
	var take := minf(float(sh["block"]), dmg)
	sh["n"] = n - 1
	var col: Color = sh["color"]
	var at: Vector2 = p.global_position + shard_spot(n - 1, int(sh["total"]))
	_shatter(at, (at - p.global_position).normalized(), col)
	main.fx_text(p.global_position + Vector2(0, -34), "Shard", col)
	if int(sh["n"]) <= 0:
		p.facet_shards = {}
	return dmg - take


## A crystal plate shatters: its pieces fly out spinning, a flash, a ring, glass breaking.
func _shatter(at: Vector2, out: Vector2, col: Color) -> void:
	var k := loud()
	var size := float(LOOK["shard_size"])
	_glow(main, 0.45, func(bt, it):
		var f: float = clampf(float(it["age"]) / 0.45, 0.0, 1.0)
		var g := 1.0 - f
		bt.dot(at, 30.0 * g + 6.0, Color(col, 0.5 * g * k))
		bt.dot(at, 12.0 * g, Color(1.0, 1.0, 1.0, 0.9 * g * k))
		for i in 7:
			var d := out.rotated(TAU * i / 7.0 * 0.9 - 1.2 + 0.3 * sin(i * 3.1))
			var c := at + d * (10.0 + 90.0 * ease(f, 0.4) * (0.7 + 0.08 * i))
			var rot := f * (8.0 + i) + i
			var s := size * 0.8 * (1.0 - f * 0.4)
			var tri := PackedVector2Array([c + Vector2.from_angle(rot) * s, c + Vector2.from_angle(rot + 2.3) * s * 0.6, c + Vector2.from_angle(rot + 4.0) * s * 0.7])
			bt.polygon(tri, Color(col.lightened(0.35), 0.9 * g * k))
			_wedge(bt, at + d * 6.0, c, 3.0, Color(col, 0.5 * g * k)))
	main.fx_ring(at, col, 48.0, 0.28, 5.0)
	_pt().burst(main, at, "glint", 1.4 * k, out, col)
	main.light_flash(at, col, 1.2, 1.6, 0.2)
	main.shake(2.0 * k)
	main.sfx("glass_break", 1.25, -3.0)


## A kindled blade split: a landed swing throws three flame darts in a fan.
func flame_darts(p) -> void:
	var n := int(RULES["copies"])
	var spread := deg_to_rad(float(RULES["split_spread"]))
	var dmg: float = p.kindle_dmg * float(RULES["dart_power"])
	for i in n:
		var dir: Vector2 = p.aim.rotated(spread * (float(i) - float(n - 1) * 0.5))
		var d = main.spawn_player_arrow(p.global_position + dir * (p.radius + 8.0), dir * float(RULES["dart_speed"]), dmg, 60.0, false)
		d.style = "essence"
		d.tint = p.kindle_color
		d.life = 0.45
		d.on_strike.append(func(_shot, e):
			if is_instance_valid(e) and not e.dead:
				load("res://scripts/combat/reactions.gd").apply(main, e, "burning", 2.0, "kindle", maxf(1.0, dmg * 0.3)))
		_follow(main, d, p.kindle_color, false)
	_launch(p, p.aim, p.kindle_color)
	main.sfx("burn", 1.4, -6.0)


## A rekindling split: three rings of fire roll out ahead in a fan.
func fire_rings(p, b, burn: float, _r: float) -> void:
	var n := int(RULES["copies"])
	var spread := deg_to_rad(float(RULES["split_spread"]) * 1.4)
	var dirs: Array = []
	for i in n:
		var dir: Vector2 = p.aim.rotated(spread * (float(i) - float(n - 1) * 0.5))
		dirs.append(dir)
		main.fields.add_wave(p.global_position, dir, float(RULES["ring_width"]), float(RULES["ring_travel"]), burn * float(RULES["ring_power"]), 60.0, false, b.color(),
			{"states": {"burning": 3.0}, "amount": maxf(1.0, burn * 0.5), "source": b})
		_launch(p, dir, b.color())
	_fan_trails(p, dirs, b.color())


## A called creature split: a smaller one, a share of the strength.
func small_ally(a) -> void:
	var k := float(RULES["ally_size"])
	a.max_hp *= k
	a.hp = a.max_hp
	a.dmg *= k
	a.scale = Vector2.ONE * 0.75


## Where wisp `i` circles (`back` seconds ago), from the climber.
static func _wisp_off(i: int, r: float, back := 0.0) -> Vector2:
	var t := (Time.get_ticks_msec() * 0.001 - back) * float(RULES["wisp_spin"])
	return Vector2.from_angle(t + TAU * i / float(RULES["copies"])) * r * float(RULES["wisp_out"])


## An aura split: its three wisps (in the world) now.
func wisps(p, r: float) -> Array:
	var out: Array = []
	for i in int(RULES["copies"]):
		out.append(p.global_position + _wisp_off(i, r))
	return out


func wisp_power() -> float:
	return float(RULES["wisp_power"])


func wisp_reach() -> float:
	return float(RULES["wisp_reach"])


## Drawn on the climber (player.gd overlay, local): a barrier's crystal
## plates, an aura's wisps, a mark's Echo flare, each in its mark's colour.
func draw_on(p, c: CanvasItem) -> void:
	var bt := DrawUtil.Batch.new()
	var k := loud()
	var sh: Dictionary = p.facet_shards
	if not sh.is_empty():
		var col: Color = sh["color"]
		var hot := col.lightened(0.5)
		var total := int(sh["total"])
		var orbit := float(LOOK["shard_orbit"])
		var age: float = float(sh.get("dur", sh["t"])) - float(sh["t"])
		var size := float(LOOK["shard_size"]) * (0.4 + 0.6 * ease(clampf(age / 0.25, 0.0, 1.0), 0.4))
		var lift := Vector2(0, -p.jump_height())
		bt.polyline(_arc_pts(lift, orbit, 0.0, TAU, 40), Color(col, 0.16 * k), 2.0)
		for i in int(sh["n"]):
			var ang := shard_angle(i, total)
			var out := Vector2.from_angle(ang)
			var at := lift + out * orbit
			var tan := out.orthogonal()
			var bob := 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.008 + i * 2.0)
			var sz := size * bob
			var plate := PackedVector2Array([at + tan * sz, at + tan * sz * 0.45 + out * sz * 0.5, at - tan * sz * 0.45 + out * sz * 0.5,
				at - tan * sz, at - tan * sz * 0.45 - out * sz * 0.5, at + tan * sz * 0.45 - out * sz * 0.5])
			bt.poly(plate, col.lightened(0.1))
			bt.polygon(PackedVector2Array([at + tan * sz * 0.8, at + out * sz * 0.38, at - tan * sz * 0.8]), Color(hot, 0.55))
			bt.line(at + tan * sz * 0.85, at - tan * sz * 0.85, Color(1.0, 1.0, 1.0, 0.55), 1.4)
			bt.dot(at + tan * sz * 0.35 + out * sz * 0.18, 2.2, Color(1, 1, 1, 0.9))
	if p.aura_part != "" and p.aura_split:
		var r: float = p.aura_r * (p.firebird_aura if p.firebird_t > 0.0 else 1.0)
		var reach := float(RULES["wisp_reach"])
		var ws := float(LOOK["wisp_size"])
		for i in int(RULES["copies"]):
			for g in range(6, 0, -1):
				bt.dot(_wisp_off(i, r, 0.03 * g), ws * (1.0 - 0.12 * g), Color(p.aura_color, (0.42 - 0.06 * g) * k))
			var lw := _wisp_off(i, r)
			bt.dot(lw, reach, Color(p.aura_color, 0.14 * k))
			bt.dot(lw, ws * 1.5, Color(p.aura_color, 0.3 * k))
			bt.ball(lw, ws, p.aura_color.lightened(0.25))
			bt.dot(lw + Vector2(-ws * 0.3, -ws * 0.3), ws * 0.35, Color(1.0, 1.0, 0.9, 0.85))
	var tt := Time.get_ticks_msec() * 0.001
	for part in p.facet_flash:
		var b = p.bonds.get(part)
		if b == null:
			continue
		var f: float = clampf(float(p.facet_flash[part]) / float(RULES["echo_flash"]), 0.0, 1.0)
		var col: Color = b.color()
		var at: Vector2 = p._mark_anchor(part, p.aim.orthogonal()) + Vector2(0, -p.jump_height())
		bt.dot(at, 10.0 + 26.0 * f, Color(col, 0.28 * f * k))
		bt.dot(at, 6.0 + 10.0 * f, Color(col.lightened(0.4), 0.6 * f * k))
		for q in 4:
			var qa := tt * 4.0 + TAU * q / 4.0
			_wedge(bt, at, at + Vector2.from_angle(qa) * 30.0 * f, 4.0 * f, Color(1.0, 1.0, 1.0, 0.85 * f * k))
			_wedge(bt, at, at + Vector2.from_angle(qa + PI / 4.0) * 16.0 * f, 3.0 * f, Color(col.lightened(0.5), 0.8 * f * k))
		bt.polyline(_arc_pts(at, 8.0 + 26.0 * (1.0 - f), 0.0, TAU, 24), Color(col.lightened(0.3), f * k), 2.5)
		bt.dot(at, 5.0, Color(1.0, 1.0, 1.0, f))
	trig.draw_on(p, bt, k)  # (Sentinel's eye, Encore's pips, Heartbeat's closing ring)
	bt.flush(c)
