extends RefCounted
## ITEMS WITH ESSENCE: every essence item carries its OWN POOL (the owner's
## rules: "Items like wands, charms, magical ranged and melee weapons should
## all have their own essence pool", and, 6 December: "They should have an
## essence pool that passively refills but if it's emptied the player's own
## essence of the required type(s) will be used from the body's essence
## pools. Enchanted wearables should always augment the player or add a
## utility.").
##
## Which items: every charm that holds a charge, every enchanted off-hand
## piece (the six wands, the Ember Dirk, the Tide Ward), every ENCHANTED
## WEAPON (a Fine or better melee weapon, bow, crossbow or pistol, and every
## enchanted relic: gear.gd enchanted) and every ENCHANTED WEARABLE (armour,
## helm, gloves, legs, boots, cloak, rings, amulet and an enchanted shield:
## WEAR_SLOTS). Plain pieces have no pool.
##
## THE POOL: a few uses of the item's own essence (its kind: a charm's, a
## wand's, a weapon's or wearable's enchantment), each use worth "refill"
## essence. It is kept on the item's record ("charge"; a record with none
## noted is full, so every piece from an old save comes with a full pool).
## Charms and off-hand pieces keep their numbers in charms.gd CHARGES;
## weapons in WEAPON below, wearables in WEAR.
##
## USING IT (draw): a use comes out of the item's own pool first. Only when
## that is empty does it draw on the climber's OWN POOLS of the item's kind:
## the essence a marked climber's marks hold for casting in this climb (a
## mark whose essence is that kind; several: the fullest first), or for an
## Unbound what their open, awake Nodes of that kind hold (its natural kind
## or the essence that leads it; the fullest first). It takes only what is
## there: never past empty, so it never burns, paralyzes or strains a mark
## or Node, and it never grows one (an item's draw is not the mark's use:
## mark_use.gd note_item keeps it apart). The stair puts back what an item
## drew like any spent essence (a mark's refill: mark_use.gd settle; a
## Node's top-up: unbound.gd settle_into) but adds no depth or size. With
## neither, its essence effect doesn't fire: a charm's charge stays quiet, a
## wand won't cast, a weapon still strikes and shoots plainly (an enchanted
## pistol fires lead and reloads like any other), a wearable's power waits.
## What spends a use:
##   a charm          its charge firing (charms.gd)
##   a wand           a cast (the off-hand button; offhand.gd)
##   the Ember Dirk   its off-hand stab setting a foe burning
##   the Tide Ward    the wave a blocked blow sends out
##   a melee weapon   a landed finisher: its EDGE (below) on every foe it hits
##   a bow            a full draw: an essence shot (weapons.gd ESSENCE_SHOT)
##   a crossbow       every bolt: an essence shot
##   a pistol         every essence shot (its chambers still fill themselves)
##   a wearable       its POWER firing at its moment (WEAR_FX, below)
##
## A WEARABLE'S POWER: an enchanted wearable keeps its always-on traits AND
## carries one powered effect (WEAR_FX, keyed by effect id): it fires by
## itself at its moment ("when": a hard blow, a blow that would knock you
## back, a foe striking you up close, low health, a roll, a parry), spends a
## use, and waits "cd" seconds. A piece's effect is its kind's (WEAR_KIND:
## stone, iron, air, fire, water, blade) unless the piece names its own: a
## PIECES entry, an ARMOR entry or a NAMED relic may carry "power" (an
## effect id in WEAR_FX), "pool" (uses when full) and "pool_refill" (essence
## a use is worth), and a hand-crafted piece declares them there. Several
## worn pieces with the same effect fire it once a moment, from the fullest
## pool: more pieces, more uses.
## THE MARK READER (a utility, no pool cost): a water-enchanted helm or
## amulet (READER; or any piece whose entry says "reads": true) reads your
## marks: while one is worn the climber screen shows how near each mark's
## next step is, and the stair says why a mark grew little (mark_use.gd
## settle "why"). Marked climbers otherwise never see those numbers.
##
## FILTERING your own essence into it, two ways:
##   REFILL  fills its pool again. In the tower from the inventory (the
##           item's card: Filter in, with essence you carry, any kind, each
##           kind in its share), but not while a monster is after you (as
##           the Body tab's moves: body_move.gd hunted; at a camp, always).
##           On the train at the workshop bench's Charms counter, with
##           crystals of its kind. Beside these, only the tower's slow
##           refill below fills a pool (an enchanted pistol's chambers still
##           fill themselves, as they always did, but its shots draw on the
##           pool). A new climb doesn't refill it.
##   POWER   pushes extra essence through for one stronger use. Hold the
##           off-hand button (POWER "hold" seconds): the wand in your free
##           off hand casts at once, powered; otherwise the enchanted weapon
##           in your hand (else your Ember Dirk or Tide Ward) is primed and
##           its next use is powered. It costs POWER "essence" of what you
##           carry (its kind first); a powered use hits "mult" times as hard
##           (its essence effect too), and pays for itself if its pool and
##           your own pools of its kind are dry. A tap still casts a wand.
##           (A wearable's power isn't primed: it fires by itself.)
## THE TOWER'S REFILL (REGEN): every worn essence item (p.gear) refills
## itself, slowly, whenever it's below full, while you're in a tower (a
## climb: not the train, the arena, the practice room or a painter's try):
## the tower's essence seeps in, REGEN "seconds" for each essence of a use
## (twice as slow in a tower of another essence: "other"; a wild tower a
## little quicker: "wild"), a use at a time, never past full (a 3-essence
## weapon use: 36 seconds in its own tower, 72 elsewhere). It creates no
## crystals and no banked essence. The seeping is kept on the record as
## "regen" (essence toward the next use; a record's copy, gear.gd rec, drops
## it). Slow growth: refills and power cost essence you would otherwise
## bank, draws from your marks or Nodes come back only at a stair, and no
## pool grows; the numbers are small and plain data, easy to change.

const Gear := preload("res://scripts/gear.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Essence := preload("res://scripts/essence.gd")
const Charms := preload("res://scripts/charms.gd")  # (charms.gd loads this one only when needed)
const Towers := preload("res://scripts/towers.gd")
const BODY_MOVE := "res://scripts/body_move.gd"
const WILD := "res://scripts/wild_towers.gd"
const MARK_USE := "res://scripts/mark_use.gd"
const UNBOUND := "res://scripts/unbound.gd"
const OFFHAND := "res://scripts/offhand.gd"  # (loaded when needed: it preloads this)

## An enchanted weapon's pool, by its kind (weapons.gd "kind"):
##   max     how many uses it holds when full
##   refill  the essence one use is worth (to refill it, or drawn from yours)
static var WEAPON := {
	"melee": {"max": 6, "refill": 3},
	"bow": {"max": 6, "refill": 3},
	"crossbow": {"max": 6, "refill": 3},
	"gun": {"max": 12, "refill": 2},
}

## An enchanted melee weapon's EDGE: what a landed finisher does with a use
## of its pool, by the weapon's essence:
##   stagger  seconds the foe staggers (half on a beast)
##   extra    it cuts again for this share of the blow
##   push     it hurls the foe back this hard
##   burn, burn_t  it sets the foe burning: this much every half second, this long
##   chill    seconds the foe is slowed
## An essence it doesn't list cuts as "iron".
static var EDGE := {
	"stone": {"name": "Stone edge", "desc": "a finisher staggers what it hits", "stagger": 0.4},
	"blade": {"name": "Blade edge", "desc": "a finisher cuts again, for a third of the blow", "extra": 0.33},
	"iron": {"name": "Iron edge", "desc": "a finisher bites deeper and drives the foe back", "extra": 0.15, "push": 300.0},
	"air": {"name": "Air edge", "desc": "a finisher's gust hurls the foe back", "extra": 0.1, "push": 520.0},
	"fire": {"name": "Fire edge", "desc": "a finisher sets the foe burning", "burn": 3.0, "burn_t": 3.0},
	"water": {"name": "Water edge", "desc": "a finisher chills the foe for 2 seconds", "chill": 2.0},
}
const EDGE_DEFAULT := "iron"

## An enchanted wearable's pool (unless its entry names its own "pool" and
## "pool_refill"):
##   max     how many uses it holds when full
##   refill  the essence one use is worth (to refill it, or drawn from yours)
static var WEAR := {"max": 3, "refill": 4}
## The slots whose enchanted pieces carry a wearable's pool and power (a
## ring in either ring slot; an off-hand piece only when it's a shield or
## another piece that isn't a weapon or wand and has no charge of its own).
const WEAR_SLOTS := ["armor", "helm", "gloves", "legs", "boots", "cloak", "amulet", "ring", "offhand"]

## A wearable's POWERS, by effect id (a piece names one with "power", else
## it has its kind's: WEAR_KIND):
##   kind       its essence (the colour, and what a use draws on when the
##              piece itself has no enchantment)
##   name, desc what the card says it does
##   when       its moment: "hard_blow" (a blow that lands on you, before
##              armour, of at least "above" of your health), "knocked" (a
##              blow that would knock you back), "struck_close" (a foe
##              strikes you from up close), "low" (struck below "below" of
##              your health), "roll" (you roll, with a foe within
##              "radius"), "parry" (you parry, with a foe within "radius")
##   does       what it does: "soften" (the blow is cut by "cut"), "brace"
##              (no knockback; a striker up close takes "dmg"), "ignite"
##              (the striker burns: "burn" every half second for "burn_t"),
##              "heal" ("heal" over "time" seconds), "gust" (foes within
##              "radius" take "dmg" and are hurled back "push"), "blades"
##              (foes within "radius" take "dmg" each)
##   cd         seconds before it can fire again
##   sound      the sound it makes when it fires
static var WEAR_FX := {
	"stone_skin": {"kind": "stone", "name": "Stone skin", "desc": "a hard blow (a fifth of your health or more) is halved",
		"when": "hard_blow", "does": "soften", "above": 0.2, "cut": 0.5, "cd": 10.0, "sound": "spell_stone"},
	"iron_brace": {"kind": "iron", "name": "Iron brace", "desc": "a blow that would knock you back is braced: you hold your ground, and a striker up close takes 6",
		"when": "knocked", "does": "brace", "dmg": 6.0, "cd": 6.0, "sound": "spell_iron"},
	"air_gust": {"kind": "air", "name": "Roll gust", "desc": "a roll releases a gust that shoves the foes around you back, for 2",
		"when": "roll", "does": "gust", "radius": 110.0, "push": 460.0, "dmg": 2.0, "cd": 6.0, "sound": "gust"},
	"fire_ember": {"kind": "fire", "name": "Ember skin", "desc": "a foe that strikes you up close catches fire (2 every half second for 3 seconds)",
		"when": "struck_close", "does": "ignite", "burn": 2.0, "burn_t": 3.0, "cd": 5.0, "sound": "spell_fire"},
	"water_ripple": {"kind": "water", "name": "Healing ripple", "desc": "struck below a third of your health, a ripple heals you 12 over 2 seconds",
		"when": "low", "does": "heal", "below": 0.34, "heal": 12.0, "time": 2.0, "cd": 30.0, "sound": "spell_water"},
	"blade_ring": {"kind": "blade", "name": "Blade ring", "desc": "a parry sends a ring of cutting blades into the foes around you, 6 each",
		"when": "parry", "does": "blades", "radius": 100.0, "dmg": 6.0, "cd": 4.0, "sound": "spell_blade"},
}
## The power a wearable has by its enchantment's kind (when its entry names none).
static var WEAR_KIND := {"stone": "stone_skin", "iron": "iron_brace", "air": "air_gust", "fire": "fire_ember", "water": "water_ripple", "blade": "blade_ring"}

## The MARK READER: an enchanted piece in one of "slots" whose enchantment
## is "kind" reads your marks (a piece's entry may also say "reads": true).
static var READER := {"slots": ["helm", "amulet"], "kind": "water"}
## How far toward its next step a mark is, in words, for the reader: the
## first row whose share is above the mark's (%d: the next step).
static var READ_WORDS := [
	[0.1, "only just started toward step %d"],
	[0.2, "a little way toward step %d"],
	[0.3, "about a quarter of the way to step %d"],
	[0.42, "about a third of the way to step %d"],
	[0.58, "about halfway to step %d"],
	[0.72, "about two thirds of the way to step %d"],
	[0.88, "about three quarters of the way to step %d"],
	[1.01, "nearly at step %d"],
]

## Powering an item (holding the off-hand button):
##   hold     seconds to hold it
##   essence  carried essence it takes (its kind first, then any)
##   mult     how much harder the powered use hits
static var POWER := {"hold": 0.5, "essence": 6.0, "mult": 1.5}

## The tower's refill into every worn essence item below full (above):
##   seconds  seconds for one essence to seep in, in a tower of the item's own essence
##   other    how many times slower in a tower of another essence
##   wild     how many times quicker in a wild tower (wild_towers.gd)
static var REGEN := {"seconds": 12.0, "other": 2.0, "wild": 1.25}

## The words (cards, the HUD's help, the inventory, over the climber).
static var TEXT := {
	"pool": "Its own essence  ·  %d of %d uses",
	"pool_full": "Its pool is full.",
	"pool_dry": "Its pool is dry: each use now draws on your marks' (or Nodes') essence of its kind; with none, it waits for the tower to refill it.",
	"pool_note": "Used first; when it's dry, a use draws on your marks' (or Nodes') essence of its kind, never past empty. It refills itself slowly in a tower; filter essence you carry in to fill it at once: the inventory (no monster after you), or the workshop bench's Charms counter on the train.",
	"regen": "Refills slowly from the tower while below full (faster in %s)",
	"regen_any": "Refills slowly from the tower while below full",
	"regen_back": "%s: a use seeps back from the tower",
	"hud_regen": "Refilling from the tower: %d%% of the next use",
	"hover": "%s: the bar along its top. A use draws on it first, then on your marks' (or Nodes') essence of its kind; it refills slowly in a tower, and you can filter essence you carry in, or hold the off-hand button to power a weapon or wand.",
	"edge": "%s: %s",
	"shot": "%s: %s (a full draw)",
	"bolt": "%s: %s (every bolt)",
	"gun_dry": "Its shots draw on its pool, then on your marks' essence of its kind; with neither, it fires lead and reloads.",
	"emptied": "%s: its own essence is spent",
	"wear": "%s: %s",
	"wear_cd": "Fires by itself, a use each time, at most every %d seconds.",
	"wear_fired": "%s: %s",
	"reader": "Reads your marks: the climber screen shows how near each mark's next step is, and the stair says why a mark grew little.",
	"read_line": "%s (%d%%), read by your %s",
	"read_faint": "%d%% of its faint debt paid, read by your %s",
	"read_top": "The highest step, read by your %s",
	"read_short": "%d%% of the way to step %d",
	"read_short_faint": "%d%% of its faint debt paid",
	"filter": "Filter in %d essence",
	"filter_note": "Essence you carry flows into it, any kind, each kind in its share.",
	"filter_short": "needs %d essence you carry (you have %d)",
	"filter_hunted": "Not while a monster is after you.",
	"filtered": "%s: its pool is full again",
	"power_hint": "Hold to power it: %s",
	"powered": "Powered: %s",
	"power_none": "Nothing in hand to power",
	"power_short": "Too little essence carried to power it",
	"power_again": "Already powered",
	"power_touch": "Power",
	"hud_power": "Powered: its next use hits harder.",
	"hud_hold": "Hold %s to power its next use with essence you carry.",
}


# --- which items have a pool, and how big --------------------------------------------------

static func _charms():
	return Charms


## An enchanted weapon's pool size (WEAPON "max"); 0 for anything else.
static func weapon_max(g) -> int:
	var row := _weapon_row(g)
	return int(row.get("max", 0))


## The essence one use of an enchanted weapon is worth (0 for anything else).
static func weapon_refill(g) -> int:
	return int(_weapon_row(g).get("refill", 0))


static func _weapon_row(g) -> Dictionary:
	var id := Gear.base_id(g)
	if not Weapons.WEAPONS.has(id) or id == "fists":
		return {}
	if Gear.enchant_kind(g) == "":
		return {}
	return WEAPON.get(String(Weapons.WEAPONS[id]["kind"]), {})


## A piece's own entry, where a hand-crafted piece names its "power",
## "pool", "pool_refill" and "reads": a NAMED relic's, else its base's
## (gear.gd PIECES, or ARMOR for a chest piece).
static func _entry(g) -> Dictionary:
	var n := Gear.named_id(g)
	if Gear.NAMED.has(n):
		return Gear.NAMED[n]
	var b := Gear.base_id(g)
	return Gear.PIECES.get(b, Gear.ARMOR.get(b, {}))


## A wearable's power (an effect id in WEAR_FX), or "" for anything else:
## an enchanted piece in WEAR_SLOTS, not a weapon, not a charm, no charge
## of its own (charms.gd CHARGES), not an off-hand weapon or wand. Its
## entry's "power" (or its base's) if it names one, else its kind's.
static func wear_power(g) -> String:
	if g == null or not Gear.is_gear(g):
		return ""
	var b := Gear.base_id(g)
	if Weapons.WEAPONS.has(b) or not (Gear.slot_of(g) in WEAR_SLOTS):
		return ""
	if Gear.PIECES.get(b, {}).has("charge"):
		return ""  # (its own charge: charms.gd CHARGES)
	if Gear.slot_of(g) == "offhand" and String(load(OFFHAND).use_of(g)) in ["weapon", "wand"]:
		return ""
	for d in [_entry(g), Gear.PIECES.get(b, Gear.ARMOR.get(b, {}))]:
		var own := String(d.get("power", ""))
		if WEAR_FX.has(own):
			return own  # (a hand-crafted piece's own power)
	return String(WEAR_KIND.get(Gear.enchant_kind(g), ""))


## A wearable's power's row (WEAR_FX), or {}.
static func wear_fx(g) -> Dictionary:
	return WEAR_FX.get(wear_power(g), {})


## A wearable's number from its entry (a hand-crafted piece's own), else WEAR's.
static func _wear_num(g, key: String, def_key: String) -> int:
	for d in [_entry(g), Gear.PIECES.get(Gear.base_id(g), Gear.ARMOR.get(Gear.base_id(g), {}))]:
		if d.has(key):
			return int(d[key])
	return int(WEAR[def_key])


## An enchanted wearable's pool size (WEAR "max", or its entry's "pool"); 0 for anything else.
static func wear_max(g) -> int:
	if wear_power(g) == "":
		return 0
	return _wear_num(g, "pool", "max")


## The essence one use of a wearable's pool is worth (0 for anything else).
static func wear_refill(g) -> int:
	if wear_power(g) == "":
		return 0
	return _wear_num(g, "pool_refill", "refill")


## A weapon's or wearable's pool size (charms and off-hand pieces with a
## charge: charms.gd CHARGES); 0 for anything else.
static func item_max(g) -> int:
	var w := weapon_max(g)
	return w if w > 0 else wear_max(g)


static func item_refill(g) -> int:
	var w := weapon_refill(g)
	return w if w > 0 else wear_refill(g)


## A weapon's or wearable's own essence: its enchantment's (a hand-crafted
## piece with no enchantment of its own: its power's kind).
static func item_kind(g) -> String:
	var k := Gear.enchant_kind(g)
	if k == "" and wear_power(g) != "":
		k = String(wear_fx(g).get("kind", ""))
	return k


## Is this an essence item (a pool of its own)?
static func has_pool(g) -> bool:
	return g != null and Gear.is_gear(g) and cap(g) > 0


## Uses when full.
static func cap(g) -> int:
	return _charms().charge_max(g)


## Uses left (a record with none noted is full).
static func left(g) -> int:
	return _charms().charges(g)


## How full it is, 0 to 1 (1 for an item with no pool).
static func share(g) -> float:
	var most := cap(g)
	return 1.0 if most <= 0 else float(left(g)) / float(most)


## The essence one use is worth.
static func per_use(g) -> int:
	return _charms().refill_per(g)


## The item's own essence (its pool's kind).
static func kind(g) -> String:
	return _charms().kind(g)


# --- the essence you carry (gathered since the last stair, not yet banked) -----------------
# (Filtering and powering still use it; a use no longer draws on it.)

static func carried(main) -> float:
	if main == null or not ("run_essence" in main):
		return 0.0
	var held := 0.0
	for k in main.run_essence:
		held += float(main.run_essence[k])
	return held


## Takes `amount` of the essence you carry: of `kind` first, then the rest
## from every other kind in its share. False (and nothing taken) if you
## carry too little.
static func take_carried(main, kind: String, amount: float) -> bool:
	if amount <= 0.0:
		return true
	if carried(main) + 0.001 < amount:
		return false
	var need := amount
	var own := float(main.run_essence.get(kind, 0.0))
	if own > 0.0:
		var t := minf(own, need)
		main.run_essence[kind] = own - t
		need -= t
	if need > 0.0:
		var rest := 0.0
		for k in main.run_essence:
			if k != kind:
				rest += float(main.run_essence[k])
		for k in main.run_essence.keys():
			if k != kind and rest > 0.0:
				main.run_essence[k] = maxf(0.0, float(main.run_essence[k]) - need * float(main.run_essence[k]) / rest)
	for k in main.run_essence.keys():
		if float(main.run_essence[k]) <= 0.001:
			main.run_essence.erase(k)
	return true


# --- the climber's own pools: a mark's, or an Unbound's Node's ------------------------------

## Where a dry item's use can come from: [[how ("mark" or "node"), part,
## held], ...], the fullest first. A marked climber's lit marks of `kind`
## (what each holds for casting in this climb; not a dark or paralyzed
## one), or an Unbound's open, awake Nodes whose natural kind or lead is
## `kind` (what of that kind each holds).
static func _body_sources(main, kind: String) -> Array:
	var out: Array = []
	if main == null or kind == "":
		return out
	var prof = main.get("profile")
	var p = main.get("player")
	if p != null and is_instance_valid(p) and "bonds" in p:
		var MU = load(MARK_USE)
		for part in p.bonds:
			var b = p.bonds[part]
			if b == null or b.paralyzed or String(b.data().get("affinity", "")) != kind:
				continue
			if prof != null and MU.dark(prof, part):
				continue
			if b.essence > 0.001:
				out.append(["mark", part, b.essence])
	if prof != null:
		var U = load(UNBOUND)
		if U.is_on(prof):
			for part in U.PARTS:
				if U.sealed(prof, part) or not U.awake(prof, part):
					continue
				if kind != String(U.PART_KIND.get(part, "")) and kind != U.lead(prof, part):
					continue
				var have: float = U.amount(prof, part, kind)
				if have > 0.001:
					out.append(["node", part, have])
	out.sort_custom(func(a, b): return float(a[2]) > float(b[2]))
	return out


## What the climber's own pools of `kind` hold now (marks, or an Unbound's Nodes).
static func body_held(main, kind: String) -> float:
	var held := 0.0
	for s in _body_sources(main, kind):
		held += float(s[2])
	return held


## Takes `amount` from the climber's own pools of `kind`, the fullest first:
## "mark", "node", or "" (too little there: nothing taken). Never past
## empty, so it never burns, paralyzes or strains; a mark's draw is noted
## apart from its spells' use (mark_use.gd note_item: the stair puts it
## back but it adds no depth); a Node's comes back as the stair tops it up.
static func take_body(main, kind: String, amount: float) -> String:
	var src := _body_sources(main, kind)
	var held := 0.0
	for s in src:
		held += float(s[2])
	if amount <= 0.0 or held + 0.001 < amount:
		return ""
	var need := amount
	var how := ""
	for s in src:
		if need <= 0.0001:
			break
		var t := minf(float(s[2]), need)
		if String(s[0]) == "mark":
			var b = main.player.bonds[s[1]]
			b.essence = maxf(0.0, b.essence - t)
			load(MARK_USE).note_item(main.profile, String(s[1]), t)
		else:
			load(UNBOUND).take(main.profile, String(s[1]), kind, t)
		need -= t
		if how == "":
			how = String(s[0])
	return how


# --- using it ---------------------------------------------------------------------------------

## Could it fire its essence now (a use in its pool, or enough in your own
## pools of its kind)?
static func can_use(main, g) -> bool:
	if not has_pool(g):
		return false
	return left(g) > 0 or body_held(main, kind(g)) + 0.001 >= float(per_use(g))


## Draws one use: from its own pool first, else from your own pools of its
## kind (take_body). "pool", "mark", "node", or "" (neither: its essence
## effect doesn't fire). A pool that runs dry says so once over the
## climber, and the first time the Entity explains. An heirloom's pool
## follows the climb's (keep_heirloom).
static func draw(main, g: Dictionary) -> String:
	if not has_pool(g):
		return ""
	var was := left(g)
	if was > 0:
		g["charge"] = was - 1
		keep_heirloom(main, g, was)
		if was - 1 <= 0 and main != null and main.get("player") != null:
			var p = main.player
			main.fx_text(p.global_position + Vector2(0, -60), TEXT["emptied"] % Gear.display(g), Color(0.95, 0.55, 0.42))
			main.tip("item_pool_empty")
		return "pool"
	return take_body(main, kind(g), float(per_use(g)))


## A use with the power (if primed for this item): its multiplier (1.0 for
## a plain use, POWER "mult" powered), or 0.0 when it can't fire its
## essence. A powered use pays for itself if its pool and your own pools of
## its kind are dry.
static func use(main, p, g: Dictionary) -> float:
	var mult := take_power(p, g)
	var how := draw(main, g)
	if how == "" and mult <= 1.0:
		return 0.0
	return mult


## A use of the weapon in a slot ("melee" or "ranged"): as use().
static func use_weapon(p, slot: String) -> float:
	var g = p.gear.get(slot, {})
	if not (g is Dictionary) or weapon_max(g) <= 0:
		return 0.0
	return use(p.main, p, g)


## A piece kept as an heirloom starts every climb as the heirloom is: so
## a use spent (or a pool refilled) on the climb is noted on the heirloom
## too, or it would come back full on its own. `was`: its uses before.
static func keep_heirloom(main, g: Dictionary, was: int) -> void:
	if main == null or main.get("profile") == null:
		return
	var hs := Gear.heirloom_slot(Gear.base_id(g))
	if hs == "":
		return
	var h = main.profile.heirlooms.get(hs, null)
	if not (h is Dictionary) or not Gear.same(h, g) or left(h) != was:
		return
	h["charge"] = left(g)
	main.profile.save()


# --- a wearable's power (WEAR_FX) ------------------------------------------------------------

## The worn pieces (records) whose power is `id`.
static func worn_with(p, id: String) -> Array:
	var out: Array = []
	if p == null or not ("gear" in p):
		return out
	for slot in p.gear:
		var g = p.gear[slot]
		if g is Dictionary and not g.is_empty() and wear_power(g) == id:
			if slot == "offhand" and not load(OFFHAND).usable(p):
				continue  # (a shield put away while both hands are busy)
			out.append(g)
	return out


## The powers among the worn pieces (each once).
static func worn_powers(p) -> Array:
	var out: Array = []
	if p == null or not ("gear" in p):
		return out
	for slot in p.gear:
		var id := wear_power(p.gear[slot])
		if id != "" and not (id in out):
			out.append(id)
	return out


## Seconds before a power can fire again (0: ready).
static func wear_wait(p, id: String) -> float:
	if p == null or not ("wear_cd" in p):
		return 0.0
	return maxf(0.0, float(p.wear_cd.get(id, 0.0)))


## Fires a power once, from the fullest worn piece that has it (its pool,
## else your own pools of its kind): spends a use, starts its wait, and says
## so (its name over the climber in its essence's colour, a ring, its
## sound; the first time, the Entity explains). Its row, or {} if it
## couldn't (waiting, nothing worn, nothing to draw on).
static func fire_wear(p, id: String) -> Dictionary:
	if p == null or not is_instance_valid(p) or p.dead:
		return {}
	var fx: Dictionary = WEAR_FX.get(id, {})
	if fx.is_empty() or wear_wait(p, id) > 0.0:
		return {}
	var pieces := worn_with(p, id)
	if pieces.is_empty():
		return {}
	pieces.sort_custom(func(a, b): return left(a) > left(b))
	var by := {}
	for g in pieces:
		if draw(p.main, g) != "":
			by = g
			break
	if by.is_empty():
		return {}
	if "wear_cd" in p:
		p.wear_cd[id] = float(fx.get("cd", 6.0))
	var m = p.main
	if m != null:
		var k := String(fx.get("kind", kind(by)))
		var col := Essence.color(k) if Essence.KINDS.has(k) else Gear.color(by)
		m.fx_text(p.global_position + Vector2(0, -56), TEXT["wear_fired"] % [Gear.display(by), fx["name"]], col)
		m.fx_ring(p.global_position, col, 46.0, 0.35, 3.0)
		m.sfx(String(fx.get("sound", "charge")), 1.1, -4.0)
		m.tip("wear_power")
	return fx


## A moment for the wearables' powers (player.gd): `when` is a WEAR_FX
## "when"; `ctx` carries what the moment knows ("dmg", "source") and comes
## back with what the powers changed ("dmg" cut, "no_knock" true). Each
## worn power of that moment whose condition holds fires once.
static func wear_moment(p, when: String, ctx := {}) -> Dictionary:
	if p == null or not is_instance_valid(p) or p.dead:
		return ctx
	for id in worn_powers(p):
		var fx: Dictionary = WEAR_FX[id]
		if String(fx.get("when", "")) != when or not _wear_ready(p, fx, ctx):
			continue
		if fire_wear(p, id).is_empty():
			continue
		_wear_does(p, fx, ctx)
	return ctx


## A foe close enough to have struck from up close (as thorns: gear.gd THORNS_REACH).
static func _close(p, e) -> bool:
	if e == null or not is_instance_valid(e) or not (e is Node2D) or not ("dead" in e) or e.dead:
		return false
	var r := float(e.get("radius")) if "radius" in e else 0.0
	return e.global_position.distance_to(p.global_position) <= Gear.THORNS_REACH + r


## The foes within `r` of the climber.
static func _near(p, r: float) -> Array:
	if p.main == null:
		return []
	return p.main.enemies().filter(func(e): return is_instance_valid(e) and not e.dead and e.global_position.distance_to(p.global_position) <= r + float(e.radius))


## Does a power's condition hold at this moment?
static func _wear_ready(p, fx: Dictionary, ctx: Dictionary) -> bool:
	match String(fx.get("when", "")):
		"hard_blow":
			return float(ctx.get("dmg", 0.0)) >= float(fx.get("above", 0.2)) * p.max_health()
		"knocked":
			return ctx.get("source") != null
		"struck_close":
			return _close(p, ctx.get("source")) and ctx["source"].has_method("ignite")
		"low":
			return p.hp > 0.0 and p.hp < float(fx.get("below", 0.34)) * p.max_health()
		"roll", "parry":
			return not _near(p, float(fx.get("radius", 100.0))).is_empty()
	return false


## What a power does (WEAR_FX "does").
static func _wear_does(p, fx: Dictionary, ctx: Dictionary) -> void:
	var k := String(fx.get("kind", ""))
	var col := Essence.color(k) if Essence.KINDS.has(k) else Color.WHITE
	var m = p.main
	match String(fx.get("does", "")):
		"soften":
			ctx["dmg"] = float(ctx.get("dmg", 0.0)) * (1.0 - clampf(float(fx.get("cut", 0.5)), 0.0, 1.0))
			m.fx_ring(p.global_position, col, float(p.radius) + 12.0, 0.3, 4.0)
		"brace":
			ctx["no_knock"] = true
			var src = ctx.get("source")
			if _close(p, src) and src.has_method("take_hit"):
				var dir: Vector2 = (src.global_position - p.global_position).normalized()
				src.take_hit(float(fx.get("dmg", 6.0)), dir, 60.0)
				m.fx_burst(src.global_position, dir, col, 6, 200.0)
		"ignite":
			var src = ctx.get("source")
			if _close(p, src):
				src.ignite(float(fx.get("burn", 2.0)), float(fx.get("burn_t", 3.0)))
				m.fx_burst(src.global_position, Vector2.ZERO, col, 8, 160.0)
		"heal":
			var h := float(fx.get("heal", 12.0))
			p.heal_left += h
			p.heal_rate = maxf(p.heal_rate, h / maxf(float(fx.get("time", 2.0)), 0.1))
			m.fx_ring(p.global_position, col, 70.0, 0.5, 3.0)
		"gust", "blades":
			var r := float(fx.get("radius", 100.0))
			var gust := String(fx["does"]) == "gust"
			for e in _near(p, r):
				var dir: Vector2 = (e.global_position - p.global_position).normalized()
				var push := float(fx.get("push", 0.0)) if gust else 80.0
				e.take_hit(float(fx.get("dmg", 0.0)), dir, 60.0 if e.is_boss() else push)
				m.fx_burst(e.global_position, dir, col, 5, 220.0)
			m.fx_ring(p.global_position, col, r, 0.35, 3.0)


# --- the mark reader ---------------------------------------------------------------------------

## Does this piece read your marks (READER, or its entry's "reads")?
static func reads_marks(g) -> bool:
	if g == null or not Gear.is_gear(g):
		return false
	if bool(_entry(g).get("reads", false)):
		return true
	return Gear.slot_of(g) in READER["slots"] and Gear.enchant_kind(g) == String(READER["kind"])


## The worn piece that reads your marks ({} for none): the climber's gear
## in a climb, else what they'll wear (the train).
static func reader(main) -> Dictionary:
	if main == null:
		return {}
	var worn = {}
	var p = main.get("player")
	if p != null and is_instance_valid(p) and "gear" in p and not bool(main.get("on_train")):
		worn = p.gear
	elif main.get("profile") != null:
		worn = main.profile.wear
	for slot in worn:
		var g = worn[slot]
		if g is Dictionary and reads_marks(g):
			return g
	return {}


## The reader's words for a mark ("" when none is worn, or no mark there):
## how near its next step it is ("about two thirds of the way to step 3
## (68%), read by your Fine Iron Helm of the Well"); `short`, for a small
## card, only the share ("68% of the way to step 3").
static func read_words(main, part: String, short := false) -> String:
	var g := reader(main)
	if g.is_empty() or main.get("profile") == null:
		return ""
	var prof = main.profile
	var info: Dictionary = prof.bonds.get(part, {})
	if info.is_empty() or load(MARK_USE).dark(prof, part):
		return ""
	var nm := Gear.display(g)
	if bool(info.get("faint", false)):
		var paid := 1.0 - clampf(float(info.get("debt", 0.0)) / maxf(float(prof.FAINT_DEBT), 0.0001), 0.0, 1.0)
		if short:
			return TEXT["read_short_faint"] % int(floor(paid * 100.0))
		return TEXT["read_faint"] % [int(floor(paid * 100.0)), nm]
	var xp := float(info["xp"])
	var st: int = prof.step_for_xp(xp)
	if st >= prof.STEP_XP.size():
		return "" if short else TEXT["read_top"] % nm
	var k: float = load(MARK_USE).step_fraction(prof.STEP_XP, xp)
	if short:
		return TEXT["read_short"] % [int(floor(k * 100.0)), st + 1]
	var words := ""
	for row in READ_WORDS:
		words = String(row[1])
		if k < float(row[0]):
			break
	return TEXT["read_line"] % [words % (st + 1), int(floor(k * 100.0)), nm]


# --- the tower's refill (REGEN) --------------------------------------------------------------

## Is the climber in a tower, where its essence can seep into an item? Not
## on the train, in the arena or practice room, or a painter's try.
static func in_tower(main) -> bool:
	if main == null or main.get("player") == null or bool(main.get("on_train")):
		return false
	if main.has_method("practice_or_arena") and main.practice_or_arena():
		return false
	var tried = main.get("painter_try")
	return not (tried is Dictionary and not tried.is_empty())


## Seconds for one essence of the tower's to seep into this item here (0
## where nothing seeps: not in a tower, or no pool).
static func regen_seconds(main, g) -> float:
	if not has_pool(g) or not in_tower(main):
		return 0.0
	var tk := String(Towers.TOWERS.get(String(main.get("tower")), {}).get("essence", ""))
	var secs := float(REGEN["seconds"]) * (1.0 if tk == kind(g) else float(REGEN["other"]))
	if load(WILD).is_wild(main.get("profile"), String(main.get("tower"))):
		secs /= maxf(float(REGEN["wild"]), 0.01)
	return maxf(secs, 0.01)


## Is it refilling now: in a tower and below full.
static func regenerating(main, g) -> bool:
	return has_pool(g) and left(g) < cap(g) and regen_seconds(main, g) > 0.0


## How far the next use has seeped back, 0 to 1 (0 when full).
static func regen_share(g) -> float:
	if not (g is Dictionary) or not has_pool(g) or left(g) >= cap(g) or per_use(g) <= 0:
		return 0.0
	return clampf(float(g.get("regen", 0.0)) / float(per_use(g)), 0.0, 1.0)


## Each tick (player.gd): the wearables' powers' waits run down, and in a
## tower every worn essence item below full refills a little. A use back
## into a dry item says so over the climber; the first refill, the Entity
## explains.
static func regen_tick(main, p, delta: float) -> void:
	if p == null or not is_instance_valid(p):
		return
	if "wear_cd" in p and not p.wear_cd.is_empty():
		for id in p.wear_cd.keys():
			p.wear_cd[id] = float(p.wear_cd[id]) - delta
			if float(p.wear_cd[id]) <= 0.0:
				p.wear_cd.erase(id)
	if not in_tower(main):
		return
	for slot in p.gear:
		var g = p.gear[slot]
		if not (g is Dictionary) or not has_pool(g):
			continue
		var was := left(g)
		if was >= cap(g):
			g.erase("regen")
			continue
		var secs := regen_seconds(main, g)
		if secs <= 0.0:
			continue
		var r0 := float(g.get("regen", 0.0))
		var got := r0 + delta / secs
		if r0 <= 0.0:
			main.tip("item_pool_regen")
		var per := float(maxi(per_use(g), 1))
		if got + 0.0001 < per:
			g["regen"] = got
			continue
		g["charge"] = was + 1
		if left(g) >= cap(g):
			g.erase("regen")
		else:
			g["regen"] = maxf(0.0, got - per)
		keep_heirloom(main, g, was)
		if was <= 0:
			main.fx_text(p.global_position + Vector2(0, -60), TEXT["regen_back"] % Gear.display(g), bar_color(g))


## The card's line on the refill: which tower it seeps quickest in.
static func regen_line(g) -> String:
	if not has_pool(g):
		return ""
	var k := kind(g)
	for id in Towers.ORDER:
		if String(Towers.TOWERS[id].get("essence", "")) == k:
			return TEXT["regen"] % String(Towers.TOWERS[id]["name"]).replace("The ", "the ")
	return TEXT["regen_any"]


# --- filtering: refill ---------------------------------------------------------------------

## What refilling its pool costs, in essence (less your renown's cut).
static func refill_cost(g, profile = null) -> int:
	return _charms().refill_amount(g, profile)


## Can you filter essence into an item here? "" if so, else why not: in a
## climb, not while a monster is after you (at a camp, always).
static func filter_why(main) -> String:
	if main == null:
		return ""
	if load(BODY_MOVE).hunted(main):
		return TEXT["filter_hunted"]
	return ""


## Refills a piece's pool from the essence you carry (any kind, each in its
## share). "" if done, else why not.
static func refill_carried(main, g: Dictionary) -> String:
	var amount := float(refill_cost(g, main.profile if main != null else null))
	if amount <= 0.0:
		return TEXT["pool_full"]
	var held := carried(main)
	if held + 0.001 < amount:
		return TEXT["filter_short"] % [int(amount), int(held)]
	for k in main.run_essence.keys():
		main.run_essence[k] = maxf(0.0, float(main.run_essence[k]) - amount * float(main.run_essence[k]) / held)
	var was := left(g)
	g["charge"] = cap(g)
	keep_heirloom(main, g, was)
	return ""


# --- filtering: power ---------------------------------------------------------------------

static func hold_time() -> float:
	return float(POWER["hold"])


## What holding the off-hand button would power: [slot, record] (the wand in
## a free off hand, else the enchanted weapon in hand, else an off-hand
## piece with a pool), or [] for nothing.
static func power_target(p) -> Array:
	if p == null:
		return []
	var Off = load("res://scripts/offhand.gd")
	var off: Dictionary = Off.piece(p)
	if Off.usable(p) and Off.use_of(off) == "wand" and has_pool(off):
		return ["offhand", off]
	for slot in ["melee", "ranged"]:
		var g = p.gear.get(slot, {})
		if g is Dictionary and p.weapon != "fists" and Gear.base_id(g) == String(p.weapon) and has_pool(g):
			return [slot, g]
	if Off.usable(p) and has_pool(off) and wear_power(off) == "":
		return ["offhand", off]  # (an enchanted shield's power fires by itself: nothing to prime)
	return []


## Is this item primed?
static func primed_for(p, g) -> bool:
	if p == null or not ("item_power" in p) or p.item_power.is_empty() or not (g is Dictionary) or g.is_empty():
		return false
	return String(p.item_power.get("code", "")) == Gear.code(g) and String(p.item_power.get("slot", "")) == Gear.slot_of(g)


## Takes the primed power for this item: POWER "mult", or 1.0 if none.
static func take_power(p, g) -> float:
	if not primed_for(p, g):
		return 1.0
	p.item_power = {}
	if "powered_uses" in p:
		p.powered_uses += 1  # (basic training watches for it: tutorial.gd)
	return float(POWER["mult"])


## Holding the off-hand button: primes the power target with essence you
## carry. Returns the slot primed ("" if nothing was: it says why).
static func prime(p) -> String:
	var m = p.main
	var t := power_target(p)
	var at: Vector2 = p.global_position + Vector2(0, -46)
	if t.is_empty():
		m.fx_text(at, TEXT["power_none"], Color(0.7, 0.68, 0.75))
		return ""
	var g: Dictionary = t[1]
	if primed_for(p, g):
		m.fx_text(at, TEXT["power_again"], Color(0.85, 0.8, 0.6))
		return ""
	var k := kind(g)
	if not take_carried(m, k, float(POWER["essence"])):
		m.fx_text(at, TEXT["power_short"], Color(0.95, 0.55, 0.42))
		m.sfx("denied", 0.8, -8.0)
		m.tip("item_power")
		return ""
	p.item_power = {"slot": Gear.slot_of(g), "code": Gear.code(g), "kind": k}
	var col := Essence.color(k) if Essence.KINDS.has(k) else Gear.color(g)
	m.fx_text(at, TEXT["powered"] % Gear.display(g), col)
	m.fx_ring(p.global_position, col, 34.0, 0.35, 3.0)
	m.sfx("charge", 1.3, -6.0)
	m.tip("item_power")
	return String(t[0])


# --- what the weapons do with a use ----------------------------------------------------------

static func edge(kind: String) -> Dictionary:
	return EDGE.get(kind, EDGE[EDGE_DEFAULT])


## A powered or plain finisher's edge on a foe it hit (`mult`: use()'s).
static func edge_hit(p, e, kind: String, mult: float, dmg: float, dir: Vector2) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	var ed := edge(kind)
	var col := Essence.color(kind) if Essence.KINDS.has(kind) else Color.WHITE
	p.main.fx_burst(e.global_position, dir, col, 7, 200.0)
	if ed.has("stagger"):
		e.stagger(float(ed["stagger"]) * mult * (0.5 if e.is_boss() else 1.0))
	if ed.has("chill"):
		e.chill_t = maxf(e.chill_t, float(ed["chill"]) * mult)
	if ed.has("burn"):
		e.ignite(float(ed["burn"]) * mult, float(ed.get("burn_t", 3.0)))
	if ed.has("extra") or ed.has("push"):
		var push := float(ed.get("push", 0.0)) * mult
		e.take_hit(dmg * float(ed.get("extra", 0.0)) * mult, dir, 60.0 if e.is_boss() else push)


## A bow's full draw or a crossbow's bolt carrying its essence: the essence
## shot's rider when it strikes (player.gd _essence_shot_hit), and what it
## does as it flies (pierce, faster, shards: weapons.gd ESSENCE_SHOT).
static func shot_extras(p, shot, kind: String) -> void:
	if shot == null or not is_instance_valid(shot):
		return
	var es := Weapons.essence_shot(kind)
	var col := Essence.color(kind) if Essence.KINDS.has(kind) else Color.WHITE
	shot.shot = kind
	shot.tint = col
	if es.has("pierce"):
		shot.pierce = true
	if es.has("speed"):
		shot.vel *= float(es["speed"])
		shot.life *= float(es.get("life", 1.0))
	var n := int(es.get("shards", 1))
	if n > 1:
		var sh := float(es.get("share", 0.5))
		for i in [-1.0, 1.0]:
			var s = p.main.spawn_player_arrow(shot.position, shot.vel.rotated(i * float(es.get("fan", 0.15))), shot.dmg * sh, shot.force * sh, false)
			s.weapon = true
			s.fills = false  # (the shards are the weapon's essence, not your hand's)
			s.life = shot.life
			s.style = "blade"
			s.tint = col
	p.main.fx_burst(shot.position, shot.vel.normalized(), col, 6, 200.0)


# --- cards and bars ---------------------------------------------------------------------------

## An enchanted weapon's pool for its card: [[text, colour], ...] (charms and
## off-hand pieces have their own lines: charms.gd, offhand.gd).
static func weapon_lines(g) -> Array:
	var out: Array = []
	if weapon_max(g) <= 0:
		return out
	var k := Gear.enchant_kind(g)
	var col := Essence.color(k) if Essence.KINDS.has(k) else Gear.color(g)
	var full := left(g) >= cap(g)
	out.append([TEXT["pool"] % [left(g), cap(g)], Color(1.0, 0.86, 0.36) if full else Color(0.95, 0.55, 0.42)])
	var wk := String(Weapons.WEAPONS[Gear.base_id(g)]["kind"])
	match wk:
		"melee":
			var ed := edge(k)
			out.append([TEXT["edge"] % [ed["name"], ed["desc"]], col.lightened(0.2)])
		"bow", "crossbow":
			var es := Weapons.essence_shot(k)
			out.append([TEXT["shot" if wk == "bow" else "bolt"] % [es["name"], es["desc"]], col.lightened(0.2)])
		"gun":
			out.append([TEXT["gun_dry"], col.lightened(0.2)])
	out.append([TEXT["pool_full"] if full else (TEXT["pool_dry"] if left(g) <= 0 else TEXT["pool_note"]), Color(0.8, 0.78, 0.7)])
	out.append([regen_line(g), Color(0.72, 0.7, 0.66)])
	return out


## An enchanted wearable's pool and power for its card: [[text, colour], ...]
## (and, on a piece that reads your marks, that it does).
static func wear_lines(g) -> Array:
	var out: Array = []
	if wear_max(g) <= 0:
		return out
	var fx := wear_fx(g)
	var col := bar_color(g)
	var full := left(g) >= cap(g)
	out.append([TEXT["pool"] % [left(g), cap(g)], Color(1.0, 0.86, 0.36) if full else Color(0.95, 0.55, 0.42)])
	out.append([TEXT["wear"] % [fx["name"], fx["desc"]], col.lightened(0.2)])
	out.append([TEXT["wear_cd"] % int(round(float(fx.get("cd", 6.0)))), Color(0.8, 0.78, 0.7)])
	if reads_marks(g):
		out.append([TEXT["reader"], col.lightened(0.3)])
	out.append([TEXT["pool_full"] if full else (TEXT["pool_dry"] if left(g) <= 0 else TEXT["pool_note"]), Color(0.8, 0.78, 0.7)])
	out.append([regen_line(g), Color(0.72, 0.7, 0.66)])
	return out


## The bar's colour: the item's essence.
static func bar_color(g) -> Color:
	var k := kind(g)
	return Essence.color(k) if Essence.KINDS.has(k) else Gear.color(g)


## A small flat bar of how full its pool is, into a Draw.Batch (the HUD,
## touch buttons). Flat, as every HUD bar: no shading. A use seeping back
## from the tower shows as a faint fill; `live` (seeping now: regenerating)
## makes the bar's empty part pulse faintly too.
static func bar_into(b, r: Rect2, g, live := false) -> void:
	if not has_pool(g):
		return
	b.rect(r.grow(1.0), Color(0, 0, 0, 0.7))
	b.rect(r, Color(0.16, 0.14, 0.2, 0.9))
	if live:
		b.rect(r, Color(bar_color(g), _pulse()))
	var seep := _seep_rect(r, g)
	if seep.size.x > 0.0:
		b.rect(seep, Color(bar_color(g), 0.45))
	b.rect(Rect2(r.position, Vector2(r.size.x * share(g), r.size.y)), bar_color(g))


## The same, straight onto a CanvasItem (the inventory's and stash's slots).
static func draw_bar(c: CanvasItem, r: Rect2, g) -> void:
	if not has_pool(g):
		return
	c.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.7))
	c.draw_rect(r, Color(0.16, 0.14, 0.2, 0.9))
	var seep := _seep_rect(r, g)
	if seep.size.x > 0.0:
		c.draw_rect(seep, Color(bar_color(g), 0.45))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * share(g), r.size.y)), bar_color(g))


## The faint part of the bar, just past its full part: the next use seeping
## back (regen_share of one use).
static func _seep_rect(r: Rect2, g) -> Rect2:
	var k := regen_share(g)
	if k <= 0.0 or cap(g) <= 0:
		return Rect2()
	return Rect2(r.position + Vector2(r.size.x * share(g), 0.0), Vector2(maxf(1.0, r.size.x * k / float(cap(g))), r.size.y))


## A slow, faint pulse (seeping now).
static func _pulse() -> float:
	return 0.1 + 0.12 * (0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.004))
