extends RefCounted
## Charms: the climber's one charm slot (the owner's design: "charms should
## be different than consumables; perhaps they are a thing that can be
## equipped", and since the item rework, 8 December: "armour keeps the
## powers; charms should become a utility item like the one I mentioned
## that allows the player to track progress and specific essence amounts").
## A charm is worn gear, never used up, and NEVER A COMBAT BONUS (no
## damage, defence, healing, stamina or speed): every enchanted wearable
## already carries a power (item_pool.gd WEAR_FX). A charm KNOWS, FINDS,
## TRACKS or CARRIES:
##   - its USE (gear.gd PIECES "use", an id in USES below): what it shows
##     you that the game otherwise keeps to itself (how near a mark's next
##     step is, the exact essence amounts, where the stair is, what a chest
##     holds, a foe's health...)
##   - or room (its numbers in gear.gd PIECES, read like any worn piece's:
##     one more pack space, one more belt kind, a safe pocket)
## None of them spends essence, so a charm has no pool of its own (the
## off-hand's pieces keep their charges in CHARGES below; item_pool.gd).
## Nothing a charm does hands out essence, crystals or renown (slow growth),
## and none tells the climber the guardians' lessons.
## Charms come from the workshop bench (CRAFT), the outfitter's rail
## (SHOP) and, now and then, the towers (LOOT: vaults, secret rooms, a rare
## drop). They come home like other worn gear (a recall or the summit) and
## are lost on a fall like it (but the Keeper's Purse keeps itself and its
## pocket), and can be kept as an heirloom (the Charm heirloom slot).
## OLD SAVES: every charm from before (gear.gd OLD_CHARMS) becomes the
## utility charm nearest it in spirit and rarity, wherever it is (worn, the
## stash, the pack, heirlooms, the outfitter's rail, learned recipes).
##
## Names, words and numbers live here and in gear.gd PIECES (the Data
## editor: Words -> Gear and Charms, and Numbers -> Charms), so they're easy
## to change.

const Gear := preload("res://scripts/gear.gd")
const RuneArtistName := preload("res://scripts/rune_artist_name.gd")
const Essence := preload("res://scripts/essence.gd")
const TRAIN := "res://scripts/train.gd"  # (loaded when needed: the train preloads this)
const MARK_USE := "res://scripts/mark_use.gd"
const UNBOUND := "res://scripts/unbound.gd"
const FLOW := "res://scripts/essence_flow.gd"

## The off-hand's own essence pools (offhand.gd; gear.gd PIECES "charge"):
## an enchanted off-hand piece's power, a use spent each time it fires,
## refilled by filtering essence in (item_pool.gd):
##   name, desc  what the card says it does
##   max         how many uses it holds
##   refill      essence to refill one use (the bench: crystals of the
##               piece's kind; the tower: essence you carry, any kind)
## and its own numbers.
static var CHARGES := {
	"ember_strike": {"name": "Ember strike", "desc": "its off-hand stab sets the foe burning (3 every half second for 3 seconds)",
		"max": 6, "refill": 3, "dmg": 3.0, "time": 3.0},
	"tide_block": {"name": "Undertow", "desc": "a blow you block sends a wave out that hurls the foes around you back",
		"max": 3, "refill": 6, "radius": 110.0, "push": 480.0, "dmg": 4.0},
	"wand_stone": {"name": "Hurl stone", "desc": "a stone that hits for 12 and staggers the foe",
		"max": 6, "refill": 3, "dmg": 12.0, "stagger": 0.6, "speed": 520.0},
	"wand_blade": {"name": "Shard fan", "desc": "three spinning shards, 6 each",
		"max": 6, "refill": 3, "dmg": 6.0, "shards": 3, "fan": 0.22, "speed": 640.0},
	"wand_iron": {"name": "Iron ward", "desc": "a 20-point barrier round you for 6 seconds",
		"max": 3, "refill": 6, "shield": 20.0, "time": 6.0},
	"wand_air": {"name": "Gust", "desc": "a gust that hurls the foes in front of you back, for 4",
		"max": 6, "refill": 3, "dmg": 4.0, "reach": 130.0, "half": 40.0, "push": 520.0},
	"wand_fire": {"name": "Cinder bolt", "desc": "a bolt for 8 that sets the foe burning",
		"max": 6, "refill": 3, "dmg": 8.0, "burn": 3.0, "burn_t": 3.0, "speed": 560.0},
	"wand_water": {"name": "Chill bolt", "desc": "a cold bolt for 8 that slows the foe for 2 seconds",
		"max": 6, "refill": 3, "dmg": 8.0, "chill": 2.0, "speed": 560.0},
}

## What a utility charm DOES (gear.gd PIECES "use"):
##   name  a short name for what it does (cards, the Entity's notes)
##   line  what its card says, in full
##   tip   the Entity's first-time moment for it (entity.gd TIPS)
## and its own numbers:
##   stair   the LODESTONE NEEDLE: a needle by the climber points to the
##           floor's stair, seen or not; it hides within "hide" px of a
##           stair in sight (player.gd draws it)
##   tally   the HUNTER'S TALLY: a line at the top of the screen counts the
##           creatures still standing on the floor and the chests still
##           shut (the portals wake once every creature is slain)
##   reader  the WELL-GLASS: reads your marks (how near each mark's next
##           step is, in words and a share, on the climber screen) and at
##           the stair why a mark grew little (mark_use.gd settle "why");
##           for the Unbound, each Node's share of the way to its next
##           level. Without it a marked climber sees no numbers.
##   assay   the ASSAYER'S SCALES: exact essence: what each mark holds,
##           what a cast takes and what it used since the stair (the HUD's
##           hover and the climber screen), what the next stair will bank
##           and where it will flow (the pause menu), an item pool's
##           essence and when its next use seeps back (the inventory)
##   foes    the WATCHER'S EYE: every foe's health shows as a bar with its
##           numbers from first sight, and its states (burning, soaked...)
##           show at any Combat cues setting (enemy.gd)
##   dowse   the DOWSING PENDULUM: arriving on a floor it says whether a
##           secret wall hides there, and outlines one from "mult" times as
##           far as keen eyes do (wings.gd SECRET "keen_near")
##   lens    the SEER'S LENS: within "near" px of a shut chest it shows
##           what the chest holds (its essence, an item, a piece of gear),
##           and a mimic for what it is (room_rewards.gd)
##   map     the CARTOGRAPHER'S SLATE: the floor map shows the whole floor
##           from the start (rooms, corridors, the stair), unseen parts
##           faint (floor_map.gd); pockets and hidden rooms stay off it
##   seek    the SEEKER'S THREAD: arriving on the floor where this tower's
##           Summit Blade lies, it says so, and the blade shows from "mult"
##           times as far (summit_blades.gd RULES "near", "glint")
static var USES := {
	"stair": {"name": "Points to the stair", "tip": "charm_stair", "hide": 150.0,
		"line": "A needle by your feet points to the floor's stair, seen or not. It sleeps once the stair is close."},
	"tally": {"name": "Counts the floor", "tip": "charm_tally",
		"line": "A line at the top of the screen counts the creatures still standing on this floor and the chests still shut."},
	"reader": {"name": "Reads your marks", "tip": "mark_reader",
		"line": "The climber screen shows how near each mark's next step is, and the stair says why a mark grew little. For the Unbound: each Node's share of the way to its next level."},
	"assay": {"name": "Weighs essence", "tip": "charm_assay",
		"line": "Weighs essence exactly: what each mark holds, what a cast takes and what it used since the stair; what the next stair will bank and where it goes (the pause menu); an item pool's essence."},
	"foes": {"name": "Watches foes", "tip": "charm_foes",
		"line": "Every foe's health shows, in numbers, from the first sight of it, and its states show at any Combat cues setting."},
	"dowse": {"name": "Dowses for secrets", "tip": "charm_dowse", "mult": 2.0,
		"line": "Arriving on a floor, it tells you if a secret wall hides there, and it outlines that wall from twice as far as keen eyes do."},
	"lens": {"name": "Sees into chests", "tip": "charm_lens", "near": 220.0,
		"line": "Near a shut chest it shows what's inside (its essence, an item, a piece of gear), and a mimic for what it is."},
	"map": {"name": "Charts the floor", "tip": "charm_map",
		"line": "The floor map shows the whole floor from the moment you arrive: its rooms, its corridors and its stair, the parts you haven't seen faint."},
	"seek": {"name": "Seeks Summit Blades", "tip": "charm_seek", "mult": 3.0,
		"line": "Arriving on the floor where this tower's Summit Blade lies, it says so, and the blade shows from three times as far."},
}

## The mark reader's words: how far toward its next step a mark is (the
## first row whose share is above the mark's; %d: the next step).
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

## Charms are crafted at the workshop bench (bench.gd, its Charms counter:
## by a Rune Artist, or the workshop's Rune Artist for anyone else, materials
## + premium): what each costs, in crystals. A crafted charm goes into your
## stash (your pack if the stash is full).
static var CRAFT := {
	"pocket_clasp": {"iron": 12}, "belt_hook": {"iron": 12}, "lodestone": {"iron": 10}, "hunters_tally": {"iron": 10},
	"well_glass": {"water": 32}, "assayers_scales": {"iron": 32}, "watchers_eye": {"blade": 30}, "dowsing_pendulum": {"stone": 30}, "seers_lens": {"air": 30},
	"keepers_purse": {"iron": 70}, "cartographers_slate": {"fire": 65}, "seekers_thread": {"blade": 65},
}

## Recipes a climber must LEARN before crafting (the rest are known
## from the start): a renown rank teaches some (renown.gd RANK_OPENS
## "recipe"), and a noble's contract now and then teaches one (contracts.gd;
## the Seer's Lens only so). Learned ones are kept with the climber
## (renown.gd state "recipes").
static var LOCKED := ["watchers_eye", "keepers_purse", "dowsing_pendulum", "cartographers_slate", "seekers_thread", "seers_lens"]

## The outfitter's rail (train.gd roll_outfit): "rack" charms hang on it
## every visit, Common by nature, or a Fine charm "fine" times in 100.
static var SHOP := {"rack": 1, "fine": 30}

## Found in the towers: a vault's third card is a charm this often ("vault"),
## a secret room's crystals this often add a charm ("secret"), and a slain
## monster (not a beast) leaves one this rarely ("monster"). A found charm's
## rarity rolls like other finds (gear.gd RARITY_ODDS), "higher" rows up;
## a Storied roll is a Rare charm.
static var LOOT := {"vault": 0.2, "secret": 0.3, "monster": 0.004, "higher": 1}

## Consumables that became charms: an old save's packed ones give back what
## was paid for them (else "refund"), as crystals.
static var OLD_ITEMS := {"wardbreaker": {"refund": {"blade": 10}}}

## The words charms use (cards, the bench, the tower's inventory, the HUD).
static var TEXT: Dictionary = RuneArtistName.named({
	"charge": "Charge  ·  %d of %d",
	"charge_line": "%s: %s",
	"charge_empty": "Spent: now its use draws on your marks' (or Nodes') essence of its kind. It refills itself slowly in a tower; filter essence in to refill it at once, at the workshop bench or from the inventory in a tower.",
	"charge_full": "Charged.",
	"never_used": "A charm is never used up and spends no essence: what it does is on while you wear it.",
	"use_line": "%s: %s",
	"use_hover": "A charm, never used up: %s",
	"refill": "Refill: %s",
	"refill_ask": "Refill this for %s?",
	"refill_run": "Feed it %d unbanked essence",
	"refill_run_ask": "Feed this %d of the essence you carry?",
	"refilled": "%s is charged again",
	"short_run": "needs %d unbanked essence (you carry %d)",
	"run_note": "Essence you haven't banked at a stair feeds it here, any kind.",
	"train_note": "On the train, refill it at the workshop bench with %s crystals.",
	"spent": "%s: %s",
	"safe": "Safe",
	"safe_note": "Safe pocket: the first piece in your pack comes home even if you fall.",
	"kept": "Your %s keeps: %s",
	"kept_purse": "Your %s comes home with you",
	"craft": "Craft it",
	"craft_ask": "Craft this charm? What it costs is spent.",
	"crafted": "Crafted: %s, in your stash",
	"crafted_pack": "Crafted: %s, in your pack",
	"no_room": "your stash and pack are full",
	"refill_head": "Pools to refill",
	"craft_head": "Craft a charm",
	"nothing_spent": "Every essence item you own is full.",
	"note": "Refill an essence item's pool with crystals of its kind. Charms are crafted here too: by you if you carry the Rune Artist's mark, else by {rune_artist}, the workshop's Rune Artist.",
	"old_refund": "%s became a charm: what you paid came back (%s)",
	"recipe_locked": "A recipe not yet learned. Your renown rank teaches it (%s), or a noble's contract may.",
	"recipe_contract": "A recipe not yet learned. A noble's contract may teach it.",
	"refill_cut": "Your renown makes refills %d%% cheaper.",
	# The mark reader (the Well-Glass).
	"read_line": "%s (%d%%), read by your %s",
	"read_faint": "%d%% of its faint debt paid, read by your %s",
	"read_top": "The highest step, read by your %s",
	"read_short": "%d%% of the way to step %d",
	"read_short_faint": "%d%% of its faint debt paid",
	"read_node": "%d%% of the way to level %d",
	# The Assayer's Scales.
	"assay_pool": "Its pool: %d of %d essence  ·  a cast takes %d",
	"assay_used": "Used since the stair: %d  ·  the stair refills that, and deepens it by %d",
	"assay_depth": "Depth %d (step %d at %d)  ·  used %d since the stair",
	"assay_depth_top": "Depth %d (the highest step)  ·  used %d since the stair",
	"assay_debt": "Faint debt: %d of %d left  ·  used %d since the stair",
	"assay_next_head": "Next stair",
	"assay_next": "%d carried: %d to your body, %d to your marks (their use asks %d), %d as crystals",
	"assay_next_body": "%d carried: %d to your body, %d as crystals",
	"assay_next_raw": "%d carried: %d to your Nodes, %d as crystals",
	"assay_next_none": "nothing carried yet",
	"assay_item": "Exactly: %d of %d essence (%d a use)",
	"assay_seep": "The next use seeps back in %d s",
	# The Hunter's Tally.
	"tally": "Tally: %d %s standing  ·  %d %s shut",
	"tally_clear": "Tally: every creature slain  ·  %d %s shut",
	"creature": "creature", "creatures": "creatures", "chest": "chest", "chests": "chests",
	# The Seer's Lens.
	"lens": "%s: %s",
	"lens_essence": "about %d essence",
	"lens_item": "an item",
	"lens_gear": "a piece of gear",
	"lens_mimic": "%s: a mimic waits in this one",
	# Arriving on a floor.
	"dowse_floor": "Your %s swings: a secret wall hides on this floor",
	"dowse_none": "Your %s hangs still: no secret wall on this floor",
	"seek_floor": "Your %s tugs: a Summit Blade lies on this floor",
})
# --- what a charm is -------------------------------------------------------------------

static func is_charm(g) -> bool:
	return Gear.is_gear(g) and Gear.slot_of(g) == "charm"


## An off-hand piece's charged effect id (CHARGES), or "" (a charm has none).
static func charge_id(g) -> String:
	var id := String(Gear.PIECES.get(Gear.base_id(g), {}).get("charge", ""))
	return id if CHARGES.has(id) else ""


## How many charges it holds when full (0 for none). An enchanted weapon's
## or wearable's own essence pool counts the same way (item_pool.gd WEAPON,
## WEAR): every essence item keeps its pool as "charge" uses, refilled as a
## charm's charge is.
static func charge_max(g) -> int:
	var id := charge_id(g)
	if id != "":
		return int(CHARGES[id]["max"])
	return _pool().item_max(g)


## The essence one charge (one use of its pool) is worth.
static func refill_per(g) -> int:
	var id := charge_id(g)
	if id != "":
		return int(CHARGES[id]["refill"])
	return _pool().item_refill(g)


const POOL := "res://scripts/item_pool.gd"  # (loaded when needed: it loads this)


static func _pool():
	return load(POOL)


## How many charges it has left (a record with none noted is full).
static func charges(g) -> int:
	var most := charge_max(g)
	if most <= 0:
		return 0
	if g is Dictionary and g.has("charge"):
		return clampi(int(g["charge"]), 0, most)
	return most


static func missing(g) -> int:
	return charge_max(g) - charges(g)


## A charged effect's number (CHARGES), or `def`.
static func num(id: String, key: String, def := 0.0) -> float:
	return float(CHARGES.get(id, {}).get(key, def))


## Spends one charge from a charm record (in place). True if it had one.
static func spend(g: Dictionary) -> bool:
	if charges(g) <= 0:
		return false
	g["charge"] = charges(g) - 1
	return true


## What refilling every spent charge costs, in essence (less your renown's
## cut, refill_cut, given the climber).
static func refill_amount(g, profile = null) -> int:
	if charge_max(g) <= 0 or missing(g) <= 0:
		return 0
	var full := refill_per(g) * missing(g)
	return maxi(1, int(round(float(full) * (1.0 - refill_cut(profile)))))


## The share your renown rank takes off a charm's refill (RANK_OPENS "refill").
static func refill_cut(profile) -> float:
	if profile == null:
		return 0.0
	var cut := 0.0
	for e in load("res://scripts/renown.gd").opened(profile, "refill"):
		cut = maxf(cut, float(e.get("cut", 0.0)))
	return clampf(cut, 0.0, 0.9)


# --- recipes -------------------------------------------------------------------------------

## Does the climber know how to craft this charm (not LOCKED, learned, or
## taught by their rank)?
static func recipe_known(profile, id: String) -> bool:
	if not LOCKED.has(id):
		return true
	if profile == null:
		return false
	var R = load("res://scripts/renown.gd")
	if R.state(profile)["recipes"].has(id):
		return true
	for e in R.opened(profile, "recipe"):
		if String(e.get("id", "")) == id:
			return true
	return false


## Learns a recipe (a contract's reward). True if it was new.
static func learn(profile, id: String) -> bool:
	if recipe_known(profile, id) or not CRAFT.has(id):
		return false
	load("res://scripts/renown.gd").state(profile)["recipes"].append(id)
	profile.save()
	return true


static func recipe_name(id: String) -> String:
	return String(Gear.PIECES.get(id, {}).get("name", id))


## Why a recipe isn't known yet, in words ("" if it is).
static func recipe_why(profile, id: String) -> String:
	if recipe_known(profile, id):
		return ""
	var R = load("res://scripts/renown.gd")
	var at: int = R.rank_opening("recipe", id)
	return TEXT["recipe_locked"] % R.rank_name(at) if at >= 0 else TEXT["recipe_contract"]


## The crystal kind an essence item is refilled (and priced) with: its own
## essence; a charm's, its kind (an ordinary charm's: water).
static func kind(g) -> String:
	if charge_id(g) == "" and _pool().item_max(g) > 0:
		return _pool().item_kind(g)  # (an enchanted weapon's or wearable's pool: its enchantment's essence)
	var k := String(Gear.PIECES.get(Gear.base_id(g), {}).get("kind", ""))
	return k if k != "" else "water"


## The charge's lines for a card: ["Charge · 1 of 2", "Undertow: ..."]; an
## enchanted weapon's or wearable's own pool; none for a charm.
static func charge_lines(g) -> Array:
	var id := charge_id(g)
	if id == "":
		var wl: Array = _pool().weapon_lines(g) if _pool().weapon_max(g) > 0 else _pool().wear_lines(g)  # (an enchanted weapon's or wearable's own pool: item_pool.gd)
		return wl.map(func(l): return l[0])
	var c: Dictionary = CHARGES[id]
	return [TEXT["charge"] % [charges(g), charge_max(g)], TEXT["charge_line"] % [c["name"], c["desc"]],
		TEXT["charge_full"] if missing(g) <= 0 else TEXT["charge_empty"], _pool().regen_line(g)]


# --- refilling ---------------------------------------------------------------------------

## Refills a charm (a record, in place) with crystals of its kind (the
## bench). "" if done, else why not.
static func refill_crystals(profile, g: Dictionary) -> String:
	var amount := refill_amount(g, profile)
	if amount <= 0:
		return TEXT["charge_full"]
	var k := kind(g)
	var why: String = load(TRAIN).short_of(profile, k, amount)
	if why != "":
		return why
	profile.spend(k, float(amount))
	g["charge"] = charge_max(g)
	return ""


## All the essence you carry unbanked (gathered since the last stair).
static func unbanked(main) -> float:
	var held := 0.0
	for k in main.run_essence:
		held += float(main.run_essence[k])
	return held


## Refills the charm you wear in the tower from unbanked essence (each kind
## in its share, as a Tithe Door takes it). "" if done, else why not.
static func refill_unbanked(main, g: Dictionary) -> String:
	var amount := float(refill_amount(g, main.profile if main != null else null))
	if amount <= 0.0:
		return TEXT["charge_full"]
	var held := unbanked(main)
	if held + 0.001 < amount:
		return TEXT["short_run"] % [int(amount), int(held)]
	return _pool().refill_carried(main, g)  # (filtering your essence in: item_pool.gd; an heirloom follows)


# --- worn charms in the tower --------------------------------------------------------

## The charm the climber wears (a record), or {}.
static func worn(p) -> Dictionary:
	if p == null:
		return {}
	var g = p.gear.get("charm", {})
	return g if g is Dictionary and is_charm(g) else {}


## A charm kept as an heirloom starts every climb as the heirloom is: so a
## charge spent (or refilled) on the climb is noted on the heirloom too,
## or it would come back full on its own. `was`: its charges before.
static func keep_heirloom(main, g: Dictionary, was: int) -> void:
	_pool().keep_heirloom(main, g, was)  # (every essence item's the same way: item_pool.gd)


# --- the safe pocket ----------------------------------------------------------------------

## Does the climber's charm keep a safe pocket (the Keeper's Purse)?
static func safe_pocket(p) -> bool:
	return p != null and float(Gear.effects(worn(p)).get("safe_pocket", 0.0)) > 0.0


## A fall: the safe pocket's piece (the first in your pack) and the purse
## itself come home to the train (unless the purse is your heirloom, which
## is never lost anyway). Takes them off the climber so the fall doesn't
## count them lost. Returns the lines for the fall screen.
static func keep_on_fall(profile, p) -> Array:
	var out: Array = []
	if not safe_pocket(p):
		return out
	var purse := worn(p)
	if not p.pack.is_empty():
		var kept := Gear.rec(p.pack[0])
		p.pack.remove_at(0)
		if not kept.is_empty():
			profile.pack.append(kept)
			out.append(TEXT["kept"] % [Gear.display(purse), Gear.display(kept)])
	var heir := Gear.heirloom_pieces(profile.heirlooms, "charm").any(func(h): return Gear.same(h, purse))
	if not heir:
		profile.wear["charm"] = Gear.rec(purse)
		out.append(TEXT["kept_purse"] % Gear.display(purse))
	return out


# --- where charms come from ---------------------------------------------------------------

## Every charm, in the order gear.gd lists them.
static func all() -> Array:
	return Gear.PIECE_ORDER.filter(func(id): return Gear.PIECES[id].get("slot", "") == "charm")


## The charms of one rarity ("common", "fine" or "rare").
static func of_rarity(r: String) -> Array:
	return all().filter(func(id): return Gear.natural_rarity(id) == r)


## A charm found in a tower on this floor: its rarity rolled like other
## finds, LOOT "higher" rows up (a Storied roll is Rare).
static func roll(floor_num: int, higher := -1) -> Dictionary:
	var r := Gear.roll_rarity(floor_num, int(LOOT["higher"]) if higher < 0 else higher)
	if Gear.rarity_rank(r) > Gear.rarity_rank("rare"):
		r = "rare"
	var pool := of_rarity(r)
	if pool.is_empty():
		pool = all()
	return Gear.make(pool[randi() % pool.size()])


## Charms for the outfitter's rail this visit (SHOP): Common, now and then Fine.
static func shop_stock(count := -1) -> Array:
	var out: Array = []
	for i in (int(SHOP["rack"]) if count < 0 else count):
		var fine: bool = randi() % 100 < int(SHOP["fine"])
		var pool := of_rarity("fine" if fine else "common")
		pool = pool.filter(func(id): return not out.any(func(o): return o["base"] == id))
		if pool.is_empty():  # (every charm of that rarity is out already: one of the other, so the tray holds as many as it should)
			pool = of_rarity("common" if fine else "fine").filter(func(id): return not out.any(func(o): return o["base"] == id))
		if not pool.is_empty():
			out.append(Gear.make(pool[randi() % pool.size()]))
	return out


## The charms the bench can craft, in order.
static func craftable() -> Array:
	return all().filter(func(id): return CRAFT.has(id))


## Old saves: packed consumables that are charms now give back what was paid.
static func old_supplies(profile) -> void:
	for id in OLD_ITEMS:
		var n := int(profile.supplies.get(id, 0))
		if n <= 0:
			profile.supplies.erase(id)
			profile.supply_paid.erase(id)
			continue
		var paid: Array = profile.supply_paid.get(id, [])
		for i in n:
			var back: Dictionary = paid[i] if i < paid.size() and paid[i] is Dictionary else OLD_ITEMS[id]["refund"]
			for k in back:
				profile.add_crystal(String(k), float(back[k]))
		profile.supplies.erase(id)
		profile.supply_paid.erase(id)


# --- what a utility charm does (USES) ------------------------------------------------------

## A charm's use (USES), or "" (a charm of room, or not a charm).
static func use_of(g) -> String:
	var u := String(Gear.PIECES.get(Gear.base_id(g), {}).get("use", ""))
	return u if USES.has(u) else ""


## A use's number (USES), or `def`.
static func use_num(use: String, key: String, def := 0.0) -> float:
	return float(USES.get(use, {}).get(key, def))


## The charm worn now: the climber's (a player node, or main's player in a
## climb), else what the climber will wear (the train: profile.wear). {}
## for none.
static func charm_of(who) -> Dictionary:
	if who == null or (who is Object and not is_instance_valid(who)):
		return {}
	var gear = null
	if who is Node and "gear" in who and not who.has_method("tower_data"):
		gear = who.gear  # (a climber)
	else:
		var p = who.get("player")
		if p != null and is_instance_valid(p) and "gear" in p and not bool(who.get("on_train")):
			gear = p.gear
		elif who.get("profile") != null:
			gear = who.profile.wear
	if not (gear is Dictionary):
		return {}
	var g = gear.get("charm", {})
	return g if g is Dictionary and is_charm(g) else {}


## Does the charm worn now do this (USES id)? `who`: a climber or main.
static func uses(who, use: String) -> bool:
	return use_of(charm_of(who)) == use


## The charm worn now if it does this, else {}.
static func worn_use(who, use: String) -> Dictionary:
	var g := charm_of(who)
	return g if use_of(g) == use else {}


## A charm's card lines: [[text, colour], ...]: what it does (its use, in
## full), in its colour. A charm of room says it in its own description.
static func use_lines(g) -> Array:
	var u := use_of(g)
	if u == "":
		return []
	return [[TEXT["use_line"] % [String(USES[u]["name"]), String(USES[u]["line"])], Gear.color(g).lightened(0.25)]]


## The Entity's first-time moment for a charm (entity.gd TIPS): its use's,
## else charms in general.
static func tip_id(g) -> String:
	var u := use_of(g)
	return String(USES[u].get("tip", "charm")) if u != "" else "charm"


## A charm put on in a climb (player.gd take_gear), or worn at a floor's
## start: the Entity explains it, the first time.
static func on_worn(main, g) -> void:
	if main == null or not main.has_method("tip") or not is_charm(g):
		return
	main.tip("charm")
	var id := tip_id(g)
	if id != "charm":
		main.tip(id)


## A floor begins (main.gd _start_floor): the worn charm says what it
## knows of it (the Dowsing Pendulum: a secret wall here or not; the
## Seeker's Thread: this tower's Summit Blade on this floor). Returns the
## lines said.
static func on_floor(main) -> Array:
	var out: Array = []
	if main == null or main.get("player") == null or bool(main.get("in_camp")) or bool(main.get("on_train")):
		return out
	var g := charm_of(main)
	if g.is_empty():
		return out
	on_worn(main, g)
	var nm := Gear.display(g)
	var col := Gear.color(g).lightened(0.2)
	match use_of(g):
		"dowse":
			var w = main.get("wings")
			if w != null and bool(main.get("layout_on")):
				var hidden: bool = w.secrets.any(func(s): return not bool(s.get("open", false)))
				out.append(TEXT["dowse_floor" if hidden else "dowse_none"] % nm)
		"seek":
			var sb = main.get("summit_blades")
			if sb != null and not sb.spot.is_empty() and not sb.lead():
				out.append(TEXT["seek_floor"] % nm)
	for l in out:
		main.note_event("news", l, col, true)
	return out


# --- the mark reader (the Well-Glass) ------------------------------------------------------

## The worn charm that reads your marks ({} for none): the climber's in a
## climb, else what they'll wear (the train).
static func reader(main) -> Dictionary:
	return worn_use(main, "reader")


## The reader's words for a mark ("" when none is worn, or no mark there):
## how near its next step it is ("about two thirds of the way to step 3
## (68%), read by your Well-Glass"); `short`, for a small card, only the
## share ("68% of the way to step 3").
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


## The reader's words for an Unbound's Node ("" with none worn, or the Node
## asleep, sealed or at its top level): "62% of the way to level 4".
static func read_node(main, part: String) -> String:
	if reader(main).is_empty() or main.get("profile") == null:
		return ""
	var U = load(UNBOUND)
	var prof = main.profile
	if not U.is_on(prof) or not U.awake(prof, part):
		return ""
	var lv: int = U.level(prof, part)
	if lv >= int(U.MAX_LEVEL):
		return ""
	var lo: float = float(U.LEVELS[lv - 1]) if lv > 0 else 0.0
	var hi: float = float(U.LEVELS[lv])
	var k := clampf((float(U.size(prof, part)) - lo) / maxf(hi - lo, 0.0001), 0.0, 1.0)
	return TEXT["read_node"] % [int(floor(k * 100.0)), lv + 1]


# --- exact essence (the Assayer's Scales) ---------------------------------------------------

static func assaying(main) -> bool:
	return uses(main, "assay")


## A mark's pool, exactly, for the HUD's hover ("" without the Scales):
## "Its pool: 14 of 30 essence · a cast takes 6".
static func assay_pool(main, bd) -> String:
	if bd == null or not assaying(main):
		return ""
	return TEXT["assay_pool"] % [int(floor(bd.essence)), int(round(bd.capacity())), int(ceil(bd.cost()))]


## What a mark used since the stair, exactly, and what the stair will do
## with it ("" without the Scales).
static func assay_used(main, part: String) -> String:
	if not assaying(main) or main.get("profile") == null:
		return ""
	var u: float = load(MARK_USE).used(main.profile, part)
	var deepen := float(load(MARK_USE).USE["deepen"])
	return TEXT["assay_used"] % [int(round(u)), int(round(u * deepen))]


## A mark's depth, exactly, for the climber screen ("" without the Scales):
## "Depth 170 (step 3 at 225) · used 18 since the stair".
static func assay_depth(main, part: String) -> String:
	if not assaying(main) or main.get("profile") == null:
		return ""
	var prof = main.profile
	var info: Dictionary = prof.bonds.get(part, {})
	if info.is_empty():
		return ""
	var u := int(round(float(load(MARK_USE).used(prof, part))))
	if bool(info.get("faint", false)):
		return TEXT["assay_debt"] % [int(ceil(float(info.get("debt", 0.0)))), int(round(float(prof.FAINT_DEBT))), u]
	var xp := float(info.get("xp", 0.0))
	var st: int = prof.step_for_xp(xp)
	if st >= prof.STEP_XP.size():
		return TEXT["assay_depth_top"] % [int(floor(xp)), u]
	return TEXT["assay_depth"] % [int(floor(xp)), st + 1, int(round(float(prof.STEP_XP[st]))), u]


## What the next stair will bank, exactly, and where it goes (essence_flow.gd
## SPLIT, as profile.gd pour splits it): {total, body, marks, crystals, asks}
## ("asks": what the marks' use since the stair asks for: its refill and
## its deepening). What the marks can't take partly condenses at the stair
## (essence_flow.gd OVERFLOW); the split itself is exact.
static func forecast(main) -> Dictionary:
	var out := {"total": 0.0, "body": 0.0, "marks": 0.0, "crystals": 0.0, "asks": 0.0, "unbound": false, "marked": false}
	if main == null or main.get("profile") == null:
		return out
	var prof = main.profile
	var sh: Dictionary = load(FLOW).shares(load(TRAIN).condense_share())
	var unbound: bool = load(UNBOUND).is_on(prof)
	var marked: bool = not prof.bonds.is_empty() and not unbound
	out["unbound"] = unbound
	out["marked"] = marked
	var bm := float(sh["body"]) + float(sh["marks"])
	var run: Dictionary = main.get("run_essence") if main.get("run_essence") is Dictionary else {}
	for kind in run:
		var amount := float(run[kind])
		if amount <= 0.0:
			continue
		out["total"] += amount
		var c := floorf(amount * float(sh["crystals"]))
		if c < 1.0:
			c = 0.0
		out["crystals"] += c
		var rest := amount - c
		var m := rest * float(sh["marks"]) / bm if marked and bm > 0.0 else 0.0
		out["marks"] += m
		out["body"] += rest - m
	if marked:
		var MU = load(MARK_USE)
		var per := 1.0 + float(MU.USE["deepen"]) * float(MU.USE["cost"])
		for part in prof.bonds:
			if not MU.dark(prof, part):
				out["asks"] += float(MU.used(prof, part)) * per + float(MU.item_used(prof, part))
	return out


## The forecast in words, for the pause menu ("" without the Scales).
static func forecast_text(main) -> String:
	if not assaying(main):
		return ""
	var f := forecast(main)
	var total := int(round(float(f["total"])))
	if total <= 0:
		return TEXT["assay_next_none"]
	var c := int(round(float(f["crystals"])))
	var b := int(round(float(f["body"])))
	if bool(f["unbound"]):
		return TEXT["assay_next_raw"] % [total, b, c]
	if not bool(f["marked"]):
		return TEXT["assay_next_body"] % [total, b, c]
	return TEXT["assay_next"] % [total, b, int(round(float(f["marks"]))), int(round(float(f["asks"]))), c]


## An essence item's pool, exactly, for its inventory card ([] without the
## Scales): its essence and, refilling in a tower, when its next use is back.
static func assay_item(main, g) -> Array:
	var out: Array = []
	var P = _pool()
	if not assaying(main) or not P.has_pool(g):
		return out
	var per: int = P.per_use(g)
	out.append(TEXT["assay_item"] % [P.left(g) * per, P.cap(g) * per, per])
	if P.regenerating(main, g):
		var secs: float = P.regen_seconds(main, g) * float(per) * (1.0 - P.regen_share(g))
		out.append(TEXT["assay_seep"] % int(ceil(secs)))
	return out


# --- the Hunter's Tally ----------------------------------------------------------------------

## The floor's count: {foes (still standing), chests (still shut)}.
static func tally(main) -> Dictionary:
	var foes: int = main.enemies().size() if main != null and main.has_method("enemies") else 0
	var chests := 0
	var rr = main.get("room_rewards") if main != null else null
	if rr != null:
		for c in rr.chests:
			if not bool(c.get("open", false)) and not bool(c.get("taken", false)):
				chests += 1
	return {"foes": foes, "chests": chests}


## The Tally's line at the top of the screen (hud.gd status_chips), or none.
static func chips(main) -> Array:
	var out: Array = []
	if main == null or main.get("player") == null or not bool(main.get("layout_on")) or bool(main.get("in_camp")) or bool(main.get("on_train")):
		return out
	if (main.get("practice") != null and main.practice.on) or (main.get("arena") != null and main.arena.on):
		return out
	var g := worn_use(main, "tally")
	if g.is_empty():
		return out
	var n := tally(main)
	var f := int(n["foes"])
	var c := int(n["chests"])
	var cw: String = TEXT["chest" if c == 1 else "chests"]
	var text: String = TEXT["tally_clear"] % [c, cw] if f <= 0 else TEXT["tally"] % [f, TEXT["creature" if f == 1 else "creatures"], c, cw]
	var col := Gear.color(g)
	out.append({"id": "tally", "text": text, "color": col.lightened(0.3), "edge": col.darkened(0.2), "alpha": 0.85})
	return out


# --- the Lodestone Needle ---------------------------------------------------------------------

## Which way the needle points (a unit vector from the climber to the
## floor's stair), or Vector2.ZERO when it sleeps: no needle worn, no stair
## on this floor (a camp, the train, the practice room, a pocket), or the
## stair close.
static func needle(main, p) -> Vector2:
	if main == null or p == null or not uses(p, "stair"):
		return Vector2.ZERO
	if not bool(main.get("layout_on")) or bool(main.get("in_camp")) or bool(main.get("on_train")) or bool(main.get("climbing")):
		return Vector2.ZERO
	if (main.get("practice") != null and main.practice.on) or (main.get("arena") != null and main.arena.on):
		return Vector2.ZERO
	var pt = main.get("portals")
	if pt != null and pt.has_method("in_pocket") and pt.in_pocket():
		return Vector2.ZERO
	var to: Vector2 = main.stair_pos - p.global_position
	if main.stair_pos == Vector2.ZERO or to.length() < use_num("stair", "hide", 150.0):
		return Vector2.ZERO
	return to.normalized()
