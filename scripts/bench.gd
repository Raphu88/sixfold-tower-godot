extends RefCounted
## The bench in the workshop car (train.gd), between climbs. Its counters:
##   brew      make a consumable, packed onto your belt for your next climb
##             (anyone can; a Rune Artist brews for less)
##   temper    raise a piece's rank, +1 to +3 (crafted)
##   retrait   swap one trait for a new one of the essence you pay (crafted)
##   join      two Fine pieces for the same slot become one Rare (crafted)
##   break     a piece or a packed item becomes a crystal of its kind, as the
##             store's Sell does
##   inscribe  a lasting rune on a piece, at half the Inscribe spell's
##             strength (crafted; gear.gd LASTING_RUNES)
##   recall    bind a recall scroll (crafted; carry 1)
##   vessel    brew a vessel, or work a full vessel of core essence into a
##             piece: a core rune, +4, a deep rune (crafted; vessel.gd,
##             vessel_page.gd)
##   tincture  craft a tincture from crystals of its kind, or make one from
##             raw essence in a vessel (vessel.gd RAW) (anyone; a Rune
##             Artist for less), packed for your next climb, or drink one
##             (essence_flow.gd; its own section below)
##   charm     refill a charm's spent charge with crystals of its kind
##             (anyone), or craft a new charm (crafted; charms.gd CRAFT)
##   exchange  THE EXCHANGE (anyone): the Rune Artist recasts crystals of
##             one kind into another, at a loss (EXCHANGE: 3 for 2), so a
##             kind you don't climb for isn't stuck, and the kinds still
##             mean something. Its own section below.
## The Rune Artist is the master crafter: given the essence and the skill,
## they can make pretty much anything. The CRAFTED work is open to every
## climber: one with the Rune Artist's mark crafts it with their own
## essence; anyone else has the workshop's Rune Artist (someone standing at
## the bench: ARTIST below) craft it for them, paying the same materials
## plus the Rune Artist's premium (PREMIUM: a share on top of the
## materials, or a small fee for work that takes no crystals).
##
## The bench works on your heirlooms and on the pieces in your pack and
## chest. A piece is named by a "ref": "heir:melee", "heir:rings:1",
## "pack:2" or "chest:0".
##
## Essence crystals are the only currency, paid as the store pays
## (profile.gd spend: from your crystal of that kind). Every cost here is
## {kind: amount}. Names, words and
## numbers live here so they're easy to change.

const Gear := preload("res://scripts/gear.gd")
const Items := preload("res://scripts/items.gd")
const Essence := preload("res://scripts/essence.gd")
const OutfitterName := preload("res://scripts/outfitter_name.gd")
const RuneArtistName := preload("res://scripts/rune_artist_name.gd")
const Train := preload("res://scripts/train.gd")
const Charms := preload("res://scripts/charms.gd")

## The bond that enchants (bonds.gd).
const RUNE_ARTIST := "rune_artist"
## The counters, in order: [id, name, short name (a phone)].
const COUNTERS := [
	["brew", "Brew", "Brew"], ["temper", "Temper", "Temper"], ["retrait", "Retrait", "Retrait"], ["join", "Join", "Join"],
	["break", "Break down", "Break"], ["inscribe", "Inscribe", "Inscribe"], ["recall", "Recall scroll", "Recall"],
	["vessel", "Vessel", "Vessel"], ["tincture", "Tinctures", "Tinct."], ["charm", "Charms", "Charms"],
	["exchange", "Exchange", "Exchange"],
]
## The crafted work: a Rune Artist does it, or the workshop's Rune Artist
## does it for you (materials + premium). (The vessel's counter: brewing
## one, and working a full one into a piece; vessel.gd holds its rules. The
## Charms counter's crafting is crafted too; its refilling is anyone's.)
const CRAFTED := ["temper", "retrait", "join", "inscribe", "recall", "vessel", "charm"]

## The Rune Artist who works the workshop's bench for those without the
## mark: Rayne (she/her; her name is in rune_artist_name.gd), how the
## counters say it, and what she says.
static var ARTIST := {
	"name": RuneArtistName.NAME,
	"greeting": "Bring me the essence and I'll craft what your marks can't. My hands cost a little on top.",
	"lines": ["Temper, retrait, join, a lasting rune, a charm: bring the crystals.", "The materials are yours. The craft is mine, and so is the premium.", "Mind the slate. The runes on it bite."],
	"marked": "A Rune Artist yourself. The bench is yours: I'll keep out of your light.",
	"you_craft": "You craft it with your own essence: %s.",
	"crafts": "%s crafts it for you: %s materials + %s premium.",
	"crafts_work": "%s does the work for you: %s premium.",
}
## What the Rune Artist charges on top: `share` of the materials (rounded
## up, at least 1 of each kind), or, for work that takes no crystals (a full
## vessel worked into a piece), `work` of the piece's own kind. Kept modest:
## everything else in the game grows slowly.
static var PREMIUM := {"share": 0.5, "work": 10}

## Brewing: what each consumable costs at the bench (a little less than the
## store asks: you do the work; the basic supplies follow the store's
## halved prices, train.gd SUPPLY_PRICE). The recall scroll is only for a Rune Artist.
static var BREW := {
	"draught": {"stone": 2}, "stamina": {"iron": 2}, "tonic": {"water": 4}, "vial": {"water": 3}, "smoke": {"fire": 4},
	"fire_flask": {"fire": 10}, "edge_oil": {"blade": 12}, "warding_oil": {"iron": 12}, "haste": {"air": 10},
	"stoneskin": {"stone": 10}, "salts": {"iron": 4}, "flare": {"air": 3},
	"antidote": {"stone": 6}, "heartroot": {"water": 13}, "net": {"water": 8}, "lodestone": {"iron": 10}, "briar_tonic": {"blade": 8},
	"lantern_oil": {"fire": 5}, "unmaking_ash": {"fire": 13}, "gale_feather": {"air": 8}, "seeing_scroll": {"air": 11},
	"thunder_jar": {"air": 11}, "springheel": {"iron": 8}, "stillwater": {"water": 10},
	"scroll": {"air": 30, "water": 30},
}
## A Rune Artist brews for this share of the cost.
const RUNE_ARTIST_BREW := 0.8

## Tempering to +1, +2, +3: the essence of the piece's kind (its trait's),
## times its rarity's TEMPER_RARITY. +2 and +3 also need that much density
## of the kind settled in you (profile.gd density).
static var TEMPER := [20, 45, 80]
static var TEMPER_RARITY := {"common": 1.0, "fine": 1.0, "rare": 1.5, "masterwork": 1.75, "storied": 2.0, "regarded": 2.0}
static var TEMPER_DENSITY := [0, 100, 300]
## Retrait: this much of the new trait's kind (times RETRAIT_RARE on Rare and better).
const RETRAIT := 15
const RETRAIT_RARE := 2.0
## Join: this much of the first piece's trait's kind.
const JOIN := 30
## Inscribe: a lasting rune for this.
static var INSCRIBE := {"iron": 25}

## The words of the bench. ({rune_artist} is her name: rune_artist_name.gd.)
static var TEXT: Dictionary = RuneArtistName.named({
	"title": "The bench",
	"rune_artist": "Rune Artist",
	"notes": {
		"brew": "Anyone can brew. What you make is packed onto your belt for your next climb.",
		"temper": "Raise a piece's rank, +1 to +3. Each rank makes its traits 25% stronger (of their base), and a weapon hit 4% harder.",
		"retrait": "Swap one trait. The crystal you pay chooses the essence of the new trait.",
		"join": "Two Fine pieces for the same slot, a trait on each, become one Rare piece with both traits.",
		"break": "A piece from your pack or stash, or a packed item, becomes a crystal of its kind at 40% of its price.",
		"inscribe": "A lasting rune on one piece: it stays on it, at half the strength of the Inscribe spell.",
		"recall": "Bind a recall scroll for your next climb: read it in the tower to leave safely, keeping everything. You carry one.",
		"vessel": "Brew a vessel that keeps essence raw, or work a full vessel of core essence into a piece: a core rune, one rank past +3, or a deep rune.",
		"tincture": "Craft a tincture from crystals of its kind. Drink it to send its essence where you choose: one mark, or an unmarked body part.",
		"exchange": "Trade crystals of one kind for another. {rune_artist}, the Rune Artist, recasts them, and some is lost in the working.",
		"charm": "Refill a charm's spent charge, an off-hand piece's pool or an enchanted weapon's (every essence item's own pool), with crystals of its kind (anyone). New charms are crafted here too: by you with the Rune Artist's mark, else by {rune_artist}, the workshop's Rune Artist."
	},
	"where_wear": "You'll wear it when you set off.",
	"heirlooms": "Heirlooms",
	"packed_items": "Packed for your next climb",
	"where_heir": "Your heirloom: every climb begins with it.",
	"where_pack": "In your pack.",
	"where_chest": "In your stash.",
	"nothing": "Nothing here to work on. Bring pieces home in your pack, or keep an heirloom.",
	"nothing_join": "Nothing to join: you need two Fine pieces for the same slot, each with a trait.",
	"nothing_break": "Nothing to break down. Bring finds home in your pack, or pack some supplies.",
	"cost": "Costs",
	"rune_artist_less": "A Rune Artist brews for %d%% less.",
	"brew": "Brew",
	"bind": "Bind a recall scroll",
	"brewed": "Brewed: %s, packed for your next climb",
	"cant": "Can't: %s",
	"packed": "Packed for your next climb: %d  ·  your belt holds %d",
	"put_back": "Put one back (what you paid comes back)",
	"put_back_done": "Put back: %s",
	"belt_full": "your belt can't hold more",
	"rank": "Rank +%d of +%d",
	"rank_top": "Rank +%d: tempered as far as it goes.",
	"no_temper": "Nothing on it to temper: it has no trait, and isn't a weapon.",
	"temper_to": "Temper to +%d",
	"temper_ask": "Temper this piece to +%d? What it costs is spent.",
	"tempered": "Tempered: %s",
	"weapon_rank": "Hits %s harder (rank +%d)",
	"density": "needs %d %s density (you have %d)",
	"retrait_which": "Replace:",
	"retrait_kind": "%s · %d",
	"retrait_ask": "Swap the chosen trait for %s · %d? The old trait is gone for good.",
	"retrait_gives": "%s gives %s",
	"retraited": "Retraited: %s (was %s)",
	"no_retrait": "No trait to swap: only pieces with a trait can be retraited.",
	"no_new_trait": "no other trait of that essence fits this slot",
	"join_with": "Join with %s",
	"join_ask": "Join this piece with %s? They become one Rare piece, and the other is used up.",
	"join_makes": "Makes a Rare %s with %s.",
	"joined": "Joined: %s",
	"no_join": "Only a Fine piece with a trait can be joined.",
	"no_partner": "No other Fine piece for this slot with a trait. Find one, or buy today's piece.",
	"break_for": "Break down for %d %s",
	"break_ask": "Break this piece down for %d %s? The piece is gone for good.",
	"broke": "Broken down: %s for %s",
	"break_heir": "Heirlooms aren't broken down here: keep a new piece for the slot to replace it.",
	"rune_on": "Inscribed: %s",
	"inscribe": "%s",
	"inscribe_ask": "Inscribe %s on this piece? A new rune replaces any rune on it.",
	"inscribed": "Inscribed: %s on %s",
	"replaces_rune": "A new rune replaces the one on it.",
	"scroll_carry": "You carry one recall scroll at a time.",
})


# --- who crafts -------------------------------------------------------------------------

## Do you carry the Rune Artist's mark?
static func rune_artist(profile) -> bool:
	for part in profile.bonds:
		if String(profile.bonds[part].get("id", "")) == RUNE_ARTIST:
			return true
	return false


## True when the workshop's Rune Artist crafts for you (you lack the mark).
static func artist_crafts(profile) -> bool:
	return profile != null and not rune_artist(profile)


## The Rune Artist's premium on crafted work's materials ({kind: amount};
## {} when you craft it yourself, or there's nothing to pay for).
static func premium(profile, cost: Dictionary) -> Dictionary:
	var out := {}
	if not artist_crafts(profile):
		return out
	for k in cost:
		if int(cost[k]) > 0:
			out[k] = maxi(1, ceili(float(cost[k]) * float(PREMIUM["share"])))
	return out


## What crafted work costs you: its materials, plus the premium when the
## workshop's Rune Artist crafts it for you. (With no profile: the materials.)
static func price(profile, cost: Dictionary) -> Dictionary:
	var out := cost.duplicate()
	var extra := premium(profile, cost)
	for k in extra:
		out[k] = int(out.get(k, 0)) + int(extra[k])
	return out


## The fee for crafted work that takes no crystals of its own (a full vessel
## worked into a piece), in `kind`: {} for a Rune Artist.
static func work_fee(profile, kind: String) -> Dictionary:
	return {kind: int(PREMIUM["work"])} if artist_crafts(profile) and kind != "" else {}


## Who crafts this and what it costs, in one line: "You craft it with your
## own essence: 20 Blade." or "Rayne crafts it for you: 20 Blade
## materials + 10 Blade premium." `cost` is the materials; `fee` a work fee
## (for work that takes no crystals).
static func crafter_line(profile, cost: Dictionary, fee := {}) -> String:
	if not artist_crafts(profile):
		return ARTIST["you_craft"] % cost_text(cost) if not cost.is_empty() else ""
	if cost.is_empty():
		return ARTIST["crafts_work"] % [ARTIST["name"], cost_text(fee)] if not fee.is_empty() else ""
	return ARTIST["crafts"] % [ARTIST["name"], cost_text(cost), cost_text(premium(profile, cost))]


# --- costs and paying -------------------------------------------------------------------

## Why a cost can't be paid, in words ("needs 12 more Fire, needs 4 more
## Air"), or "" if it can.
static func short_of(profile, cost: Dictionary) -> String:
	var out: Array = []
	for k in cost:
		var why := Train.short_of(profile, k, int(cost[k]))
		if why != "":
			out.append(why)
	return ", ".join(out)


## Pays a cost (every kind, or nothing). "" if paid, else why not.
static func pay(profile, cost: Dictionary) -> String:
	var why := short_of(profile, cost)
	if why != "":
		return why
	for k in cost:
		profile.spend(k, float(cost[k]))
	return ""


static func cost_text(cost: Dictionary) -> String:
	var out: Array = []
	for k in cost:
		out.append(Train.price_text(k, int(cost[k])))
	return " + ".join(out)


# --- the pieces it works on --------------------------------------------------------------

## Every piece the bench can work on, as refs: heirlooms (in the doll's
## order), then your pack, then your chest.
static func pieces(profile, heirlooms := true) -> Array:
	var out: Array = []
	if heirlooms:
		for hs in Gear.HEIRLOOM_SLOTS:
			var list := Gear.heirloom_pieces(profile.heirlooms, hs["id"])
			for i in list.size():
				out.append("heir:" + hs["id"] + (":%d" % i if hs["id"] == "rings" else ""))
	for i in profile.pack.size():
		out.append("pack:%d" % i)
	for i in profile.chest.size():
		out.append("chest:%d" % i)
	return out


## The piece a ref names (a record), or {}.
static func piece(profile, ref: String) -> Dictionary:
	var where := ref.get_slice(":", 0)
	match where:
		"wear":
			return Gear.rec(profile.wear.get(ref.get_slice(":", 1), {}))
		"heir":
			var list := Gear.heirloom_pieces(profile.heirlooms, ref.get_slice(":", 1))
			var i := int(ref.get_slice(":", 2)) if ref.get_slice_count(":") > 2 else 0
			return list[i] if i < list.size() else {}
		"pack", "chest":
			var list: Array = profile.pack if where == "pack" else profile.chest
			var i := int(ref.get_slice(":", 1))
			return Gear.rec(list[i]) if i >= 0 and i < list.size() else {}
	return {}


## Puts a changed piece back where the ref names.
static func put(profile, ref: String, g: Dictionary) -> void:
	var where := ref.get_slice(":", 0)
	if where == "wear":
		if profile.wear.has(ref.get_slice(":", 1)):
			profile.wear[ref.get_slice(":", 1)] = g
		return
	if where == "heir":
		var hs := ref.get_slice(":", 1)
		if hs == "rings":
			var list: Array = Gear.heirloom_pieces(profile.heirlooms, hs)
			var i := int(ref.get_slice(":", 2))
			if i < list.size():
				list[i] = g
				profile.heirlooms[hs] = list
		else:
			profile.heirlooms[hs] = g
	elif where == "pack" or where == "chest":
		var list: Array = profile.pack if where == "pack" else profile.chest
		var i := int(ref.get_slice(":", 1))
		if i >= 0 and i < list.size():
			list[i] = g


## Takes a piece away from where the ref names.
static func remove(profile, ref: String) -> void:
	var where := ref.get_slice(":", 0)
	if where == "heir":
		var hs := ref.get_slice(":", 1)
		if hs == "rings":
			var list: Array = Gear.heirloom_pieces(profile.heirlooms, hs)
			var i := int(ref.get_slice(":", 2))
			if i < list.size():
				list.remove_at(i)
			if list.is_empty():
				profile.heirlooms.erase(hs)
			else:
				profile.heirlooms[hs] = list
		else:
			profile.heirlooms.erase(hs)
	elif where == "pack" or where == "chest":
		var list: Array = profile.pack if where == "pack" else profile.chest
		var i := int(ref.get_slice(":", 1))
		if i >= 0 and i < list.size():
			list.remove_at(i)


# --- brewing --------------------------------------------------------------------------------

## What the bench brews for you, in order (the recall scroll is its own counter).
static func brews() -> Array:
	return Items.ORDER.filter(func(id): return BREW.has(id) and id != "scroll")


## What brewing one costs you ({kind: amount}): a Rune Artist pays less.
## The recall scroll is crafted work: its materials, plus the Rune Artist's
## premium for anyone without the mark.
static func brew_cost(profile, id: String) -> Dictionary:
	var base: Dictionary = BREW.get(id, {})
	if id == "scroll":
		return price(profile, base)
	var out := {}
	var k := RUNE_ARTIST_BREW if rune_artist(profile) else 1.0
	for kind in base:
		out[kind] = maxi(1, int(round(float(base[kind]) * k)))
	return out


## Brews one consumable, packed for your next climb. "" if brewed, else why not.
static func brew(profile, player, id: String) -> String:
	if not BREW.has(id):
		return TEXT["belt_full"]
	if Train.supply_room(profile, player, id) <= 0:
		return TEXT["belt_full"] if id != "scroll" else TEXT["scroll_carry"].to_lower().trim_suffix(".")
	var cost := brew_cost(profile, id)
	var why := pay(profile, cost)
	if why != "":
		return why
	Train.pack_supply(profile, id, cost)
	profile.save()
	return ""


# --- tempering --------------------------------------------------------------------------------

## Can this piece be tempered at all (a trait to strengthen, or a weapon)?
static func temperable(g) -> bool:
	var r := Gear.rec(g)
	if r.is_empty():
		return false
	return not r["traits"].is_empty() or Gear.slot_of(r) in ["melee", "ranged"]


## What tempering a piece to its next rank costs ({kind: amount}; {} at +3):
## its materials, plus the premium when the Rune Artist crafts it for
## `profile` (none given: the materials alone).
static func temper_cost(g, profile = null) -> Dictionary:
	var r := Gear.rec(g)
	var k := int(r.get("rank", 0))
	if r.is_empty() or k >= Gear.MAX_RANK:
		return {}
	return price(profile, {Train.gear_kind(r): int(round(float(TEMPER[k]) * float(TEMPER_RARITY.get(r["rarity"], 1.0))))})


## Why the next rank needs more density, in words, or "".
static func density_short(profile, g) -> String:
	var r := Gear.rec(g)
	var k := int(r.get("rank", 0))
	if r.is_empty() or k >= Gear.MAX_RANK:
		return ""
	var need := int(TEMPER_DENSITY[k])
	var kind := Train.gear_kind(r)
	var have := int(profile.body_density(kind) if profile.has_method("body_density") else profile.density.get(kind, 0.0))  # (the Unbound: their Nodes' sizes)
	if have >= need:
		return ""
	return TEXT["density"] % [need, Essence.display(kind), have]


## Why a piece can't be tempered now, or "".
static func temper_why(profile, ref: String) -> String:
	var g := piece(profile, ref)
	if not temperable(g):
		return TEXT["no_temper"]
	if int(g["rank"]) >= Gear.MAX_RANK:
		return TEXT["rank_top"] % Gear.MAX_RANK
	var dens := density_short(profile, g)
	if dens != "":
		return dens
	return short_of(profile, temper_cost(g, profile))


## Tempers a piece one rank higher. "" if done, else why not.
static func temper(profile, ref: String) -> String:
	var why := temper_why(profile, ref)
	if why != "":
		return why
	var g := piece(profile, ref)
	pay(profile, temper_cost(g, profile))
	g["rank"] = int(g["rank"]) + 1
	put(profile, ref, g)
	profile.save()
	return ""


# --- retraiting -------------------------------------------------------------------------------

## The traits a piece could get in place of trait number `which`, by kind:
## {kind: [trait ids]} (only traits that fit its slot and aren't on it).
static func retrait_options(g, which: int) -> Dictionary:
	var r := Gear.rec(g)
	var out := {}
	if r.is_empty() or which < 0 or which >= r["traits"].size():
		return out
	for t in Gear.traits_for(Gear.trait_slot(r)):
		if t in r["traits"]:
			continue
		var kind := String(Gear.TRAITS[t]["kind"])
		if not out.has(kind):
			out[kind] = []
		out[kind].append(t)
	return out


## Retraiting's materials (and the premium for `profile`, as temper_cost).
static func retrait_cost(g, kind: String, profile = null) -> Dictionary:
	var r := Gear.rec(g)
	var k := RETRAIT_RARE if Gear.rarity_rank(r.get("rarity", "common")) >= Gear.rarity_rank("rare") else 1.0
	return price(profile, {kind: int(round(RETRAIT * k))})


## Why a piece's trait can't be swapped for one of `kind` now, or "".
static func retrait_why(profile, ref: String, which: int, kind: String) -> String:
	var g := piece(profile, ref)
	if g.is_empty() or g["traits"].is_empty():
		return TEXT["no_retrait"]
	if not retrait_options(g, which).has(kind):
		return TEXT["no_new_trait"]
	return short_of(profile, retrait_cost(g, kind, profile))


## Swaps trait number `which` for a random trait of `kind` that fits.
## "" if done, else why not.
static func retrait(profile, ref: String, which: int, kind: String) -> String:
	var why := retrait_why(profile, ref, which, kind)
	if why != "":
		return why
	var g := piece(profile, ref)
	var pool: Array = retrait_options(g, which)[kind]
	pay(profile, retrait_cost(g, kind, profile))
	var traits: Array = g["traits"].duplicate()
	traits[which] = pool[randi() % pool.size()]
	g["traits"] = traits
	put(profile, ref, g)
	profile.save()
	return ""


# --- joining ------------------------------------------------------------------------------------

## A piece that can be joined: Fine, one trait, not a named piece.
static func joinable(g) -> bool:
	var r := Gear.rec(g)
	return not r.is_empty() and r["rarity"] == "fine" and r["traits"].size() == 1 and not r.has("named")


## The pieces `ref` could be joined with (refs): joinable, the same slot.
static func partners(profile, ref: String) -> Array:
	var g := piece(profile, ref)
	if not joinable(g):
		return []
	return pieces(profile).filter(func(o): return o != ref and joinable(piece(profile, o)) and Gear.slot_of(piece(profile, o)) == Gear.slot_of(g))


## Joining's materials (and the premium for `profile`, as temper_cost).
static func join_cost(g, profile = null) -> Dictionary:
	return price(profile, {Train.gear_kind(g): JOIN})


## The Rare piece two Fine pieces make: the first's base, a trait from each
## (if both had the same, another that fits), the higher rank, the first's rune.
static func joined(a, b) -> Dictionary:
	var ra := Gear.rec(a)
	var rb := Gear.rec(b)
	var traits: Array = [ra["traits"][0]]
	var tb: String = rb["traits"][0]
	if tb == traits[0]:
		var pool: Array = Gear.traits_for(Gear.trait_slot(ra)).filter(func(t): return t != tb)
		tb = pool[0] if not pool.is_empty() else ""
	if tb != "":
		traits.append(tb)
	var rune := String(ra.get("rune", rb.get("rune", "")))
	return Gear.make(ra["base"], "rare", traits, maxi(int(ra["rank"]), int(rb["rank"])), "", rune)


static func join_why(profile, ref: String, other: String) -> String:
	var g := piece(profile, ref)
	if not joinable(g):
		return TEXT["no_join"]
	if not (other in partners(profile, ref)):
		return TEXT["no_partner"]
	return short_of(profile, join_cost(g, profile))


## Joins two Fine pieces into one Rare. It takes the place of an heirloom
## if either was one, else the first piece's. "" if done, else why not.
static func join(profile, ref: String, other: String) -> String:
	var why := join_why(profile, ref, other)
	if why != "":
		return why
	var a := piece(profile, ref)
	var b := piece(profile, other)
	pay(profile, join_cost(a, profile))
	var made := joined(a, b)
	var keep := other if _keeps_other(ref, other) else ref
	put(profile, keep, made)
	remove(profile, ref if keep == other else other)
	profile.save()
	return ""


static func _keeps_other(ref: String, other: String) -> bool:
	return other.begins_with("heir:") and not ref.begins_with("heir:")


## Where the joined piece ends up (a ref), once the other piece is gone: an
## heirloom's place if either was one, else the first piece's (a place
## higher in its list if the other was before it in the same list).
static func join_place(ref: String, other: String) -> String:
	var keep := other if _keeps_other(ref, other) else ref
	var drop := ref if keep == other else other
	var last := keep.get_slice_count(":") - 1
	var same_list := keep.substr(0, keep.rfind(":")) == drop.substr(0, drop.rfind(":")) and not (keep.begins_with("heir:") and not keep.begins_with("heir:rings"))
	if same_list and int(drop.get_slice(":", last)) < int(keep.get_slice(":", last)):
		return keep.substr(0, keep.rfind(":") + 1) + str(int(keep.get_slice(":", last)) - 1)
	return keep


# --- breaking down -------------------------------------------------------------------------------

## What breaking a piece or a packed item down gives: [kind, amount] (the
## store's Sell price for a piece; SELL_SHARE of an item's price).
static func break_value(profile, thing: String) -> Array:
	if thing.begins_with("supply:"):
		return Train.item_sell(thing.substr(7), profile)  # (what was paid for it, when noted)
	var g := piece(profile, thing)
	return [Train.gear_kind(g), Train.gear_sell(g, profile)] if not g.is_empty() else ["", 0]


## Breaks down a piece from your pack or chest ("pack:0") or a packed item
## ("supply:draught"): a crystal of its kind. Returns what it gave ("5
## Blade"), or "" if nothing was there.
static func break_down(profile, thing: String) -> String:
	if thing.begins_with("supply:"):
		var id := thing.substr(7)
		var v := break_value(profile, thing)
		if Train.unpack_supply(profile, id).is_empty():
			return ""
		profile.add_crystal(v[0], v[1])
		profile.save()
		return Train.price_text(v[0], v[1])
	var where := thing.get_slice(":", 0)
	if where != "pack" and where != "chest":
		return ""
	return Train.sell(profile, where, int(thing.get_slice(":", 1)))


# --- inscribing ------------------------------------------------------------------------------------

## A lasting rune's materials (and the premium for `profile`, as temper_cost).
static func inscribe_cost(profile = null) -> Dictionary:
	return price(profile, INSCRIBE)


static func inscribe_why(profile, ref: String, rune: String) -> String:
	var g := piece(profile, ref)
	if g.is_empty() or not Gear.LASTING_RUNES.has(rune) or Gear.LASTING_RUNES[rune].get("deep", false):  # (a deep rune takes a vessel)
		return TEXT["nothing"]
	return short_of(profile, inscribe_cost(profile))


## Inscribes a lasting rune on a piece (replacing one already there).
## "" if done, else why not.
static func inscribe(profile, ref: String, rune: String) -> String:
	var why := inscribe_why(profile, ref, rune)
	if why != "":
		return why
	var g := piece(profile, ref)
	pay(profile, inscribe_cost(profile))
	g["rune"] = rune
	put(profile, ref, g)
	profile.save()
	return ""


# --- tinctures (essence_flow.gd) -------------------------------------------------------------
# Crafted from crystals of the tincture's own kind (Flow.TINCTURE "craft";
# a Rune Artist pays RUNE_ARTIST_BREW of it), packed for your next climb.

const Flow := preload("res://scripts/essence_flow.gd")


## The tinctures the bench crafts, in the kinds' order.
static func tinctures() -> Array:
	return Flow.tinctures().filter(func(id): return Items.ITEMS.has(id))


## What crafting a tincture costs you ({kind: amount}).
static func tincture_cost(profile, id: String) -> Dictionary:
	var kind := Flow.tincture_kind(id)
	if kind == "":
		return {}
	var k := RUNE_ARTIST_BREW if rune_artist(profile) else 1.0
	return {kind: maxi(1, int(round(float(Flow.TINCTURE["craft"]) * k)))}


## Crafts one tincture, packed for your next climb. "" if crafted, else why not.
static func craft_tincture(profile, player, id: String) -> String:
	var cost := tincture_cost(profile, id)
	if cost.is_empty():
		return TEXT["belt_full"]
	if Train.supply_room(profile, player, id) <= 0:
		return TEXT["belt_full"]
	var why := pay(profile, cost)
	if why != "":
		return why
	Train.pack_supply(profile, id, cost)
	profile.save()
	return ""


# --- charms ---------------------------------------------------------------------------------------

## The charms you own that hold a charge (refs): the one you'll wear, your
## heirloom, then your pack and stash.
static func charm_refs(profile) -> Array:
	var out: Array = []
	if Charms.charge_max(profile.wear.get("charm", {})) > 0:
		out.append("wear:charm")
	var off = profile.wear.get("offhand", {})
	if Charms.charge_max(off) > 0 and (Charms.charge_id(off) != "" or _weapon_spent(off)):
		out.append("wear:offhand")  # (an enchanted off-hand piece's own pool: offhand.gd; an enchanted shield only when spent)
	for slot in ["melee", "ranged", "armor", "helm", "gloves", "legs", "boots", "cloak", "amulet", "ring1", "ring2"]:
		if _weapon_spent(profile.wear.get(slot, {})):
			out.append("wear:" + slot)  # (an enchanted weapon's or wearable's own pool, not full: item_pool.gd)
	for ref in pieces(profile):
		var g := piece(profile, ref)
		if Charms.charge_max(g) > 0 and (Charms.charge_id(g) != "" or _weapon_spent(g)):
			out.append(ref)
	return out


## An enchanted weapon or wearable whose own pool isn't full (only those are
## listed at the Charms counter, so a stash of full pieces doesn't crowd it).
static func _weapon_spent(g) -> bool:
	return Charms.charge_id(g) == "" and Charms.charge_max(g) > 0 and Charms.missing(g) > 0


## What refilling a charm costs ({kind: amount}; {} when it's full), less
## the climber's renown cut (charms.gd refill_cut) given the climber.
static func refill_cost(g, profile = null) -> Dictionary:
	var amount := Charms.refill_amount(g, profile)
	return {Charms.kind(g): amount} if amount > 0 else {}


static func refill_why(profile, ref: String) -> String:
	var g := piece(profile, ref)
	if Charms.charge_max(g) <= 0 or Charms.missing(g) <= 0:
		return Charms.TEXT["charge_full"]
	return short_of(profile, refill_cost(g, profile))


## Refills a charm's spent charges with crystals of its kind (anyone can).
## "" if done, else why not.
static func refill(profile, ref: String) -> String:
	var why := refill_why(profile, ref)
	if why != "":
		return why
	var g := piece(profile, ref)
	why = Charms.refill_crystals(profile, g)
	if why != "":
		return why
	put(profile, ref, g)
	profile.save()
	return ""


## What crafting a charm costs (charms.gd CRAFT): its materials, plus the
## premium when the Rune Artist crafts it for `profile`.
static func craft_cost(id: String, profile = null) -> Dictionary:
	return price(profile, Charms.CRAFT.get(id, {}))


## Why a charm can't be crafted now, or "".
static func craft_why(profile, id: String) -> String:
	if not Charms.CRAFT.has(id):
		return TEXT["nothing"]
	if not Charms.recipe_known(profile, id):
		return Charms.recipe_why(profile, id)  # (a recipe your rank or a contract teaches: charms.gd LOCKED)
	if profile.chest.size() >= Train.CHEST_SIZE and profile.pack.size() >= Train.pack_size_with(profile, profile.wear):
		return Charms.TEXT["no_room"]
	return short_of(profile, craft_cost(id, profile))


## A charm is crafted (by you, or the Rune Artist for you): into the stash (the pack if the stash is
## full). Returns "chest" or "pack" (where it went), or why not ("!why").
static func craft(profile, id: String) -> String:
	var why := craft_why(profile, id)
	if why != "":
		return "!" + why
	pay(profile, craft_cost(id, profile))
	var g := Gear.make(id)
	var to := "chest" if profile.chest.size() < Train.CHEST_SIZE else "pack"
	(profile.chest if to == "chest" else profile.pack).append(g)
	profile.save()
	return to



# --- the exchange ---------------------------------------------------------------------------------
# The Rune Artist recasts crystals of one kind into another, at a loss:
# every EXCHANGE "give" essence of the kind you hand over becomes "get" of
# the kind you choose (3 for 2), in whole lots only. It never makes essence:
# a trade always ends with less than it began, and nothing bought with any
# kind sells or breaks back for more, nor as another kind at a better rate
# (train.gd item_sell and belt_worth give back no more than was paid, in
# what paid). Open to anyone, mark or none.

## The rate and when it asks:
##   give, get   this much given makes that much (3 for 2)
##   big         a trade giving this much or more asks first (the
##               confirmation pop-up, menu.gd ask)
static var EXCHANGE := {"give": 3, "get": 2, "big": 60}
## The amount's quick steps on the card (an "All" button sits beside them).
static var EXCHANGE_STEPS := [3, 30]
## The exchange's words. ({outfitter} is his name: outfitter_name.gd;
## {rune_artist} hers: rune_artist_name.gd.)
static var EXCHANGE_TEXT: Dictionary = RuneArtistName.named(OutfitterName.named({
	"title": "The Exchange",
	"give_head": "Give: choose a crystal",
	"get_head": "Get",
	"amount": "Amount",
	"all": "All",
	"hold": "You hold %d %s.",
	"rate": "Every %d given becomes %d of the kind you choose: the rest is lost in the recasting.",
	"preview": "Give %d %s, get %d %s",
	"trade": "Trade",
	"ask": "Give %d %s for %d %s? {rune_artist} recasts it, and what's lost in the working is gone for good.",
	"done": "Traded: %d %s for %d %s",
	"none": "no %s crystal to give",
	"short": "needs %d more %s",
	"same": "choose another kind to get",
	"lots": "trades go in lots of %d",
	"how": "Everyday goods on {outfitter}'s shelf take any kind already; the Exchange is for the rest.",
	"artist": "Bring me a crystal you can't use. I'll recast it, but the working eats some of it.",
}))


## What giving `amount` essence makes (whole lots only: the rest isn't used).
static func exchange_get(amount: int) -> int:
	var lot := maxi(1, int(EXCHANGE["give"]))
	return int(maxi(amount, 0) / lot) * int(EXCHANGE["get"])


## The most of a kind that can be given (whole lots of what you hold).
static func exchange_most(profile, kind: String) -> int:
	var lot := maxi(1, int(EXCHANGE["give"]))
	return int(int(profile.crystal_total(kind)) / lot) * lot


## An amount kept to whole lots: at least one lot, and at most `most` when
## that's a lot or more.
static func exchange_amount(amount: int, most: int) -> int:
	var lot := maxi(1, int(EXCHANGE["give"]))
	var a := int(maxi(amount, lot) / lot) * lot
	return mini(a, most) if most >= lot else lot


## Why a trade can't be made, in words, or "".
static func exchange_why(profile, give: String, get_kind: String, amount: int) -> String:
	var T: Dictionary = EXCHANGE_TEXT
	if not Essence.KINDS.has(give) or not Essence.KINDS.has(get_kind) or give == get_kind:
		return String(T["same"])
	var lot := maxi(1, int(EXCHANGE["give"]))
	if amount < lot or amount % lot != 0:
		return String(T["lots"]) % lot
	var have := int(profile.crystal_total(give))
	if have <= 0:
		return String(T["none"]) % Essence.display(give)
	if have < amount:
		return String(T["short"]) % [amount - have, Essence.display(give)]
	return ""


## Does a trade of this size ask first?
static func exchange_asks(amount: int) -> bool:
	return amount >= int(EXCHANGE["big"])


## "Give 30 Fire, get 20 Stone".
static func exchange_text(give: String, get_kind: String, amount: int) -> String:
	return String(EXCHANGE_TEXT["preview"]) % [amount, Essence.display(give), exchange_get(amount), Essence.display(get_kind)]


## Makes the trade. "" if done, else why not.
static func exchange(profile, give: String, get_kind: String, amount: int) -> String:
	var why := exchange_why(profile, give, get_kind, amount)
	if why != "":
		return why
	if not profile.spend(give, float(amount)):
		return String(EXCHANGE_TEXT["short"]) % [amount, Essence.display(give)]
	profile.add_crystal(get_kind, float(exchange_get(amount)))
	profile.save()
	return ""
