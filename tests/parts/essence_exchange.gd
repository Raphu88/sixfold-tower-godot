extends RefCounted
## Any kind pays (train.gd ANY_GOODS: crystal kinds matter only for growth,
## eating or forcing a crystal into a mark or Node of its kind, and for
## crafting gear and charms at the bench). Everything on Joel's shelf but tinctures, his rail,
## today's piece, his charms, a fellow climber's goods, the bench's brewing,
## recall scroll and vessel take crystals of any kind (the kinds held most
## first, noted); tinctures, tempering, inscribing, core runes, crafting a
## charm and training's lessons keep their kinds. No loop: nothing bought
## with any kind is put back, sold, broken down, sold to a climber or comes
## home as more than it cost, or as a kind it wasn't paid with (a bought
## piece carries its "paid" note, kept through gear.gd rec). The prices say
## "of any kind" with three gems; the Entity's first-time words, topic and
## hover help; no banned words. Run by smoke_test.gd (_part_tests).

const Train := preload("res://scripts/train/train.gd")
const Bench := preload("res://scripts/train/bench.gd")
const Items := preload("res://scripts/items/items.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Flow := preload("res://scripts/growth/essence_flow.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Guide := preload("res://scripts/story/guide.gd")
const Out := preload("res://scripts/train/outfitter.gd")
const Dining := preload("res://scripts/train/dining.gd")
const Vessel := preload("res://scripts/items/vessel.gd")
const Training := preload("res://scripts/tutorial/training.gd")
const Charms := preload("res://scripts/items/charms.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("Any kind pays; kinds matter only for growth and crafting (no Exchange)")
	_rules()
	await t._fresh_main()
	t.paused = false
	await _buying()
	_pieces()
	await _in_the_car()
	_words()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Held essence, every kind.
func _held(prof) -> float:
	return float(prof.crystals_held())


func _sum(d: Dictionary) -> float:
	var s := 0.0
	for k in d:
		s += float(d[k])
	return s


# --- the rules -----------------------------------------------------------------------------------

func _rules() -> void:
	var prof = load("res://scripts/core/profile.gd").new()
	var wrong: Array = []
	for id in Train.supplies():
		var p: Array = Train.item_price(id)
		var any: bool = p[0] == Train.ANY
		if Flow.is_tincture(id) == any:
			wrong.append(id)
	_check(wrong.is_empty() and Train.supplies().size() >= 18, "every supply on the shelf takes any essence, every tincture keeps its own kind (wrong: %s)" % [wrong])
	_check(Train.item_price("tincture_fire")[0] == "fire" and not Train.everyday("tincture_fire") and not Train.everyday("vessel"), "a tincture (and the vessel) keeps its own kind: it is growth")
	_check(Train.item_price("draught") == [Train.ANY, int(Train.SUPPLY_PRICE["draught"])] and Train.item_price("tonic")[1] == int(Items.ITEMS["tonic"]["value"]["water"])
		and Train.item_price("scroll") == [Train.ANY, int(Train.ANY_PRICE["scroll"])], "...at the same amounts as before (a Healing Vial %d, a tonic %d, the scroll %d)" % [Train.item_price("draught")[1], Train.item_price("tonic")[1], Train.item_price("scroll")[1]])
	_check(Train.home_kind("draught") == "stone" and Train.price_text(Train.ANY, 3) == "3 of any kind", "its own kind is kept for breaking a found one; its price reads \"3 of any kind\"")
	# Gear and charms: bought with any kind, but still of a kind (for selling a found one, tempering, crafting).
	var own: Array = []
	var bought: Array = []
	for id in ["sword", "shortbow", "leather", "satchel", "well_glass", "buckler"]:
		if Gear.PIECES.has(id) or Gear.is_gear(id):
			var g := Gear.make(id)
			if not Essence.KINDS.has(Train.gear_kind(g)):
				own.append(id)
			if Train.buy_kind(g) != Train.ANY:
				bought.append(id)
	_check(own.is_empty() and bought.is_empty(), "gear and charms are bought with any kind (%s), yet each keeps its own kind (%s)" % [bought, own])
	# The bench: brewing, the recall scroll and the vessel take any kind; the work on a piece or a charm, and tinctures, keep theirs.
	var brew_own: Array = Bench.BREW.keys().filter(func(id): return Bench.BREW[id].keys() != [Train.ANY])
	_check(brew_own.is_empty() and Bench.BREW.has("scroll"), "the bench's brewing (and the recall scroll) takes any kind (%s)" % [brew_own])
	_check(Vessel.BREW.keys() == [Train.ANY], "so does brewing a vessel (%s)" % [Vessel.BREW])
	var piece := Gear.make("spear", "fine", ["edges"])
	_check(Bench.temper_cost(piece).keys() == [Train.gear_kind(piece)] and Bench.inscribe_cost().keys().all(func(k): return Essence.KINDS.has(k)), "tempering and inscribing keep the piece's kind: crafting gear")
	var craft_ok := true
	for id in Charms.CRAFT:
		if Bench.craft_cost(String(id)).keys().any(func(k): return not Essence.KINDS.has(String(k))):
			craft_ok = false
	_check(craft_ok and not Charms.CRAFT.is_empty(), "crafting a charm keeps its kinds")
	_check(Bench.tincture_cost(prof, "tincture_air").keys() == ["air"], "crafting a tincture keeps its kind: it is growth (%s)" % [Bench.tincture_cost(prof, "tincture_air")])
	var lid := String(Training.ADVANCED.keys()[0])
	_check(Essence.KINDS.has(Training.fee_kind(prof, lid)) and load("res://scripts/train/stations.gd").fee_kind(prof, "advanced", lid) != Train.ANY, "training's lessons keep their kind: a lesson pays that essence into you")
	# The Exchange is gone, all of it.
	var bench_src := FileAccess.get_file_as_string("res://scripts/train/bench.gd")
	var page_src := FileAccess.get_file_as_string("res://scripts/train/train_page.gd")
	_check(not Bench.COUNTERS.any(func(c): return c[0] == "exchange") and not bench_src.contains("static var EXCHANGE") and not bench_src.contains("func exchange")
		and not page_src.contains("_exchange_counter") and not page_src.contains("EXCHANGE"), "the Exchange is gone: no counter, no table, no code")
	# Paying a mixed cost: named kinds from their own crystals, ANY from the rest.
	prof.crystals = []
	prof.add_crystal("fire", 10.0)
	prof.add_crystal("water", 4.0)
	_check(Train.cost_short(prof, {"fire": 8, Train.ANY: 7}) == Train.TEXT["needs_any"] % 1 and Train.take(prof, {"fire": 8, Train.ANY: 7}).is_empty() and _held(prof) == 14.0,
		"8 Fire and 7 of any kind from 10 Fire and 4 Water: 1 short, and nothing taken")
	var paid := Train.take(prof, {"fire": 8, Train.ANY: 5})
	_check(paid == {"fire": 9.0, "water": 4.0} and _held(prof) == 1.0, "8 Fire and 5 of any kind: the Fire first, then the fullest of the rest (%s)" % [paid])


# --- buying, putting back, breaking and the belt ---------------------------------------------------

func _buying() -> void:
	print("everyday goods and the bench: paying with any kind")
	var main = t.main
	var prof = main.profile
	var p = main.player
	prof.supplies = {}
	prof.supply_paid = {}
	prof.crystals = []
	prof.add_crystal("fire", 10.0)
	var price := int(Train.supply_price(prof, "draught")[1])
	_check(Train.buy_supply(prof, p, "draught") == "" and prof.crystal_total("fire") == 10.0 - price and Train.last_paid(prof, "draught") == {"fire": float(price)},
		"a Healing Vial bought with Fire alone: %d Fire taken, and noted" % price)
	prof.add_crystal("stone", 20.0)
	var sp := int(Train.supply_price(prof, "stamina")[1])
	_check(Train.buy_supply(prof, p, "stamina") == "" and prof.crystal_total("stone") == 20.0 - sp and prof.crystal_total("fire") == 10.0 - price,
		"a Stamina Vial takes the kind held most (Stone, not Fire)")
	_check(Train.put_back(prof, "stamina") and prof.crystal_total("stone") == 20.0, "put back: exactly what it took comes back")
	# A mix of kinds.
	prof.crystals = []
	prof.add_crystal("fire", 2.0)
	prof.add_crystal("water", 2.0)
	prof.supplies = {}
	prof.supply_paid = {}
	var before := _held(prof)
	var dp := int(Train.supply_price(prof, "draught")[1])
	var ok := Train.buy_supply(prof, p, "draught") == ""
	var mix: Dictionary = Train.last_paid(prof, "draught")
	_check(ok and _sum(mix) == float(dp) and _held(prof) == before - dp and mix.size() == 2, "short of one kind, it takes a mix (%s), no more than the price" % [mix])
	prof.crystals = []
	prof.add_crystal("air", 1.0)
	_check(Train.buy_supply(prof, p, "draught") == Train.TEXT["needs_any"] % (dp - 1) and prof.crystal_total("air") == 1.0, "with too little it says how much more, of any kind, and takes nothing")
	# Brewing at the bench: any kind, noted, put back or broken down as what paid.
	prof.supplies = {}
	prof.supply_paid = {}
	prof.crystals = []
	prof.add_crystal("air", 50.0)
	var bc: int = int(Bench.brew_cost(prof, "tonic")[Train.ANY])
	_check(Bench.brew(prof, p, "tonic") == "" and prof.crystal_total("air") == 50.0 - bc and Train.last_paid(prof, "tonic") == {"air": float(bc)}, "brewing a tonic takes %d Air, noted" % bc)
	var bv: Array = Bench.break_value(prof, "supply:tonic")
	_check(bv[0] == "air" and int(bv[1]) <= int(floor(bc * Train.SELL_SHARE)) and int(bv[1]) >= 1, "...broken down it gives %d Air, not Water" % int(bv[1]))
	_check(Train.put_back(prof, "tonic") and prof.crystal_total("air") == 50.0 and prof.crystal_total("water") == 0.0, "...or put back, exactly the Air comes back")
	prof.crystals = []
	prof.add_crystal("water", 3.0)
	_check(Bench.brew(prof, p, "tonic") == Train.TEXT["needs_any"] % (bc - 3) and prof.crystal_total("water") == 3.0, "short, brewing says how much more of any kind and takes nothing")
	# The vessel and the recall scroll at the bench.
	prof.crystals = []
	var vc := int(Vessel.brew_cost(prof)[Train.ANY])
	prof.add_crystal("blade", float(vc))
	_check(Vessel.brew_why(prof) == "" and Vessel.brew(prof) == "" and _held(prof) == 0.0, "a vessel is brewed from %d Blade: any kind" % vc)
	prof.vessels = []
	# Breaking a bought supply down at the bench: what was paid, in what paid.
	prof.supplies = {}
	prof.supply_paid = {}
	prof.crystals = []
	prof.add_crystal("fire", 100.0)
	Train.buy_supply(prof, p, "tonic")
	var tp := int(Train.supply_price(prof, "tonic")[1])
	bv = Bench.break_value(prof, "supply:tonic")
	_check(bv[0] == "fire" and int(bv[1]) <= int(floor(tp * Train.SELL_SHARE)) and int(bv[1]) >= 1, "a tonic bought with Fire breaks down for %d Fire, not Water (paid %d)" % [int(bv[1]), tp])
	var held_before := _held(prof)
	Bench.break_down(prof, "supply:tonic")
	_check(_held(prof) < held_before + tp and prof.crystal_total("water") == 0.0, "...so buying and breaking it down never gains essence")
	# The loop sweep: every supply, at the most he takes off.
	var loops: Array = []
	var cap := float(Out.FX["discount_cap"])
	for id in Train.supplies():
		if not Train.everyday(id):
			continue
		var amount := int(Train.item_price(id)[1])
		var cheapest := maxi(1, int(round(float(amount) * (1.0 - cap))))
		var note := {"air": float(cheapest)}  # (paid in a kind it isn't worth)
		prof.supplies = {id: 1}
		prof.supply_paid = {id: [note]}
		var back: Array = Train.item_sell(id, prof)
		if back[0] != "air" or int(back[1]) > cheapest:
			loops.append("%s breaks for %s from %d" % [id, back, cheapest])
		prof.belt_paid = {id: [note]}
		var home: Dictionary = Train.belt_worth(prof, {id: 1})
		for k in home:
			if k != "air":
				loops.append("%s comes home as %s" % [id, k])
		if int(round(_sum(home))) > cheapest:
			loops.append("%s comes home as %.1f from %d" % [id, _sum(home), cheapest])
	prof.supplies = {}
	prof.supply_paid = {}
	prof.belt_paid = {}
	_check(loops.is_empty(), "no loop: no supply, even at the deepest discount, breaks down or comes home as more than it cost, or as another kind (%s)" % [loops])
	var w: Dictionary = Train.belt_worth(prof, {"draught": 1})
	_check(w == Items.break_value({"draught": 1}), "a found Healing Vial still breaks at half its worth (%s)" % [w])
	# Packed, carried up and left unused: home as what paid.
	prof.crystals = []
	prof.add_crystal("fire", 100.0)
	Train.buy_supply(prof, p, "tonic")
	var tonic_paid: Dictionary = Train.last_paid(prof, "tonic")
	Train.pack_up(prof, p)
	_check(prof.belt_paid.get("tonic", []) == [tonic_paid] and p.item_count("tonic") >= 1, "setting off, the tonic goes on the belt and what it cost goes with it")
	var fire_before: float = prof.crystal_total("fire")
	var water_before: float = prof.crystal_total("water")
	main.belt_broken = false
	var line: String = main.loot.break_belt()
	_check(prof.crystal_total("water") == water_before and prof.crystal_total("fire") > fire_before and prof.crystal_total("fire") - fire_before <= float(tp) * Items.BREAK_SHARE + 0.5 and prof.belt_paid.is_empty(),
		"left unused at the end of a climb, it breaks back into Fire (half what it cost), not Water: %s" % line)


# --- gear and charms: bought with any kind, sold back only as what paid -----------------------------

func _pieces() -> void:
	print("gear and charms: any kind buys them, nothing loops")
	var main = t.main
	var prof = main.profile
	var p = main.player
	prof.store = {}
	prof.pack = []
	prof.chest = []
	Train.stock(prof)
	prof.crystals = []
	prof.add_crystal("fire", 500.0)
	var rack: Array = Train.outfit(prof)
	var at := -1
	for i in rack.size():
		if Gear.is_gear(rack[i]) and Train.gear_kind(rack[i]) != "fire" and Train.can_sell(rack[i]):
			at = i
			break
	_check(at >= 0, "a rail piece of another kind to buy")
	if at < 0:
		return
	var g: Dictionary = rack[at]
	var cost := Train.buy_price(prof, g)
	_check(Train.buy_gear(prof, p, at, "chest") == "" and prof.crystal_total("fire") == 500.0 - cost and prof.chest.size() == 1, "a %s (%s) bought with Fire alone: %d Fire" % [Gear.display(g), Essence.display(Train.gear_kind(g)), cost])
	var mine: Dictionary = prof.chest[0]
	_check(Train.paid_note(mine) == {"fire": float(cost)} and Gear.same(mine, g), "...and the piece carries what paid for it (%s)" % [Train.paid_note(mine)])
	_check(Train.paid_note(Gear.rec(mine.duplicate(true))) == Train.paid_note(mine) and Train.paid_note(prof._records([mine])[0]) == Train.paid_note(mine), "the note is kept wherever the piece goes (gear.gd rec, a save's records)")
	_check(Train.sell_kind(mine) == "fire" and Train.gear_sell(mine, prof) <= cost, "selling it gives Fire, not %s, never more than it cost (%d of %d)" % [Essence.display(Train.gear_kind(g)), Train.gear_sell(mine, prof), cost])
	var fire0: float = prof.crystal_total("fire")
	var own0: float = prof.crystal_total(Train.gear_kind(g))
	var got := Train.gear_sell(mine, prof)
	_check(Train.sell(prof, "chest", 0) != "" and prof.crystal_total("fire") == fire0 + got and prof.crystal_total(Train.gear_kind(g)) == own0, "...and it does: %d Fire back" % got)
	# Broken down at the bench: the same.
	var b2: Dictionary = Gear.make(String(g["base"]))
	b2["paid"] = {"water": 30.0}
	prof.pack = [b2]
	var bv: Array = Bench.break_value(prof, "pack:0")
	_check(bv[0] == "water" and int(bv[1]) <= 30, "a piece bought with Water breaks down into Water (%s)" % [bv])
	# The sweep: every common piece and charm, at the deepest discount and the best share he pays, to him or a fellow climber.
	var loops: Array = []
	var best: float = float(Out.FX["share"].values().max())
	var keep_share := Train.SELL_SHARE
	Train.SELL_SHARE = maxf(float(best), Train.SELL_SHARE)
	var pool: Array = Train.common_pool(null) + Charms.all()
	for id in pool:
		var r := Gear.make(String(id))
		if not Train.can_sell(r):
			continue
		var cheapest := maxi(1, int(round(float(Train.gear_price(r)) * (1.0 - float(Out.FX["discount_cap"])))))
		r["paid"] = {"air": float(cheapest)}
		r = Gear.rec(r)
		var sold := Train.gear_sell(r)
		var diner := Train.sell_cap(r, maxi(1, int(round(float(Train.gear_price(r)) * float(Dining.RULES["buy_share"])))))
		if Train.sell_kind(r) != "air" or sold > cheapest or diner > cheapest:
			loops.append("%s: %s %d / %d from %d" % [id, Train.sell_kind(r), sold, diner, cheapest])
	Train.SELL_SHARE = keep_share
	_check(loops.is_empty() and pool.size() >= 12, "no loop: no piece or charm bought at the deepest discount sells to him or a fellow climber for more than it cost, nor as another kind (%d checked: %s)" % [pool.size(), loops.slice(0, 4)])
	# A found piece still sells for its own kind.
	var found := Gear.make("leather_cap")
	_check(Train.paid_note(found).is_empty() and Train.sell_kind(found) == Train.gear_kind(found), "a found piece sells for its own kind, as ever")
	# The dining car: a fellow climber's piece takes any kind, and buys yours back as what paid.
	prof.crystals = []
	prof.add_crystal("iron", 400.0)
	prof.chest = []
	var rec := {"id": "x_test", "name": "Tester", "gear": [Gear.code(Gear.make("axe"))], "marks": [["blade", "hand", 2]]}
	var offers: Array = Dining.trade_offers(prof, rec)
	var gear_offers: Array = offers.filter(func(o): return String(o["type"]) == "give" and String(o["thing"]["type"]) == "gear")
	_check(not gear_offers.is_empty() and gear_offers.all(func(o): return String(o["kind"]) == Train.ANY), "a fellow climber's charm or piece takes any kind")
	var tinct: Array = offers.filter(func(o): return String(o["type"]) == "give" and Flow.is_tincture(String(o["thing"].get("id", ""))))
	_check(tinct.all(func(o): return String(o["kind"]) == Flow.tincture_kind(String(o["thing"]["id"]))), "...their tincture keeps its own kind")
	prof.chest = []
	prof.pack = []
	prof.store = {}


# --- in the train ----------------------------------------------------------------------------------

func _in_the_car() -> void:
	print("any kind in the store car and the Workshop")
	var main = t.main
	var prof = main.profile
	var keep_guide: Dictionary = Guide.state.duplicate(true)
	Engine.set_meta("sixfold_tips", true)
	Guide.forget()
	main.touch._set_active(false)
	main.pad._set_active(false)
	prof.crystals = []
	prof.add_crystal("fire", 300.0)
	prof.store = {}
	main.await_tower()
	main.open_train()
	await t._frames(3)
	var menu = main.menu
	menu.train_car = "store"
	menu.inv_sel = ""
	menu.open("train")
	await t._frames(4)
	var slots: Array = t._car_buttons("slot", "outfit:0")
	_check(slots.size() == 1 and String(slots[0].get("price_kind")) == Train.ANY, "a rail piece's price shows the any-kind gems (%s)" % (slots[0].get("price_kind") if slots.size() == 1 else "none"))
	var h := Help.explain(menu, slots[0]) if slots.size() == 1 and not Help.missing(slots[0]) else ""
	_check(h.contains("of any kind") and h.contains(String(Help.TEXT["any_kind"]).strip_edges()), "...and its hover help says any kind pays: %s" % h)
	_check(Guide.told("any_kind"), "the first time in the store, the Entity says any kind pays")
	menu.train_car = "workshop"
	menu.train_bench = "brew"
	menu.inv_sel = ""
	menu.open("train")
	await t._frames(4)
	var tabs: Array = t._car_buttons("bench_tab", "exchange")
	var brew_slots: Array = t._car_buttons("slot", "bench:item:draught")
	_check(tabs.is_empty() and brew_slots.size() == 1 and String(brew_slots[0].get("price_kind")) == Train.ANY, "the Workshop has no Exchange counter, and brewing shows the any-kind price")
	menu.close()
	await t._frames(2)
	main.on_train = false
	Engine.remove_meta("sixfold_tips")
	Guide.state = keep_guide
	Guide.queue.clear()
	Guide.held.clear()
	Entity.gone.clear()
	t.paused = false
	await t._frames(1)


# --- the Entity's words ----------------------------------------------------------------------------

func _words() -> void:
	print("any kind pays: the Entity's words")
	_check(Entity.TIPS.has("any_kind") and not Entity.TIPS.has("exchange") and not Entity.TIPS.has("any_goods") and String(Entity.TIPS["any_kind"]["group"]) == "train", "the Entity has a first-time word for it (in the Library too), and none for the Exchange")
	for parent in ["how", "how_shop", "how_workshop"]:
		_check("how_crystal_kinds" in Talk.DIALOGUE[parent]["choices"] and not "how_exchange" in Talk.DIALOGUE[parent]["choices"], "\"How does it work?\" (%s) answers \"Crystals of a kind I can't use?\"" % parent)
	var lines: String = " ".join(Talk.DIALOGUE["how_crystal_kinds"]["lines"].map(func(l): return Talk.fill(String(l), Talk._fact_rules())))
	_check(not lines.contains("{") and lines.contains("growth") and lines.contains("crafting") and lines.contains("any kind") and not lines.contains("Exchange"), "...growth and crafting want their kind, the rest any kind: %s" % lines.left(140))
	_check(String(Talk.DIALOGUE["how_shop"]["lines"][0]).contains("any kind") and String(Talk.DIALOGUE["how_workshop"]["lines"][0]).contains("any kind"), "the shop and Workshop topics say so too")
	_check(String(Entity.TIPS["store"]["more"]).contains("any kind") and not String(Entity.TIPS["store"]["more"]).contains("Exchange"), "the store's Archive entry tells of it, without the Exchange")
	var gone: Array = Help.HELP.keys().filter(func(k): return String(k).contains("exchange") or String(k) == "slot:bench:x")
	_check(gone.is_empty(), "no hover help left for the Exchange (%s)" % [gone])
	for k in ["slot:supply", "buy:supply", "slot:outfit", "slot:today", "buy", "buy:chest", "buy:wear", "slot:bench:item"]:
		_check(String(Help.HELP[k]).contains("{any}"), "%s's hover help says any kind pays" % k)
	_check(not str(Train.OUTFITTER["any"]).contains("Exchange") and not String(Train.TEXT["money"]).contains("one kind of essence"), "%s's words fit: no Exchange, gear in any kind" % load("res://scripts/train/outfitter_name.gd").NAME)
	var words := JSON.stringify([Entity.TIPS["any_kind"], Entity.TIPS["store"], Talk.DIALOGUE["how_crystal_kinds"], Talk.DIALOGUE["how_shop"], Talk.DIALOGUE["how_workshop"],
		Bench.TEXT["notes"], Train.OUTFITTER["any"], Train.TEXT, Help.HELP, Help.TEXT]).to_lower()
	var found: Array = BANNED.filter(func(w): return RegEx.create_from_string("\\b" + w + "s?\\b").search(words) != null)
	_check(found.is_empty(), "none of the banned words (%s)" % [found])
	_check(not words.contains("{outfitter}") and not words.contains("{rune_artist}") and not words.contains("the exchange"), "no {outfitter} left unfilled, no Exchange")
