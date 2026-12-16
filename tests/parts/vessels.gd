extends RefCounted
## The vessel (vessel.gd, vessel_page.gd): the one way to carry core
## essence out of a tower (core essence never crystallizes). It catches the
## core essence that isn't your path, from great foes, and nothing else: a
## stair banks everything with one on the belt (the old "raw essence" is
## gone). It comes home whole and is lost on a fall; brewed by a Rune Artist
## or found in a vault. A full one powers a core rune (gear.gd CORE_RUNES),
## +4 or a deep rune; a Noble asks a climber with a path for one
## (contracts.gd ASK); it can be offered (a plea, the bribe). Tinctures come
## from crystals only. The outfitter doesn't buy them. Old saves (a raw
## vessel crystallizes at half; an old raw ask turns core), the Entity's
## words, hover help, a phone's screen and no banned words.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const V := preload("res://scripts/items/vessel.gd")
const VP := preload("res://scripts/ui/vessel_page.gd")
const G := preload("res://scripts/items/gear.gd")
const B := preload("res://scripts/train/bench.gd")
const Flow := preload("res://scripts/growth/essence_flow.gd")
const Contracts := preload("res://scripts/train/contracts.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Train := preload("res://scripts/train/train.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Help := preload("res://scripts/story/entity_help.gd")

const TestRun := preload("res://scripts/core/test_run.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("vessels: core essence only, the stair, the city's ask, core runes")
	await _core_catch()
	await _stair_banks_all()
	await _store_and_bench()
	await _no_tinctures()
	await _core_runes()
	await _offerings()
	await _contract()
	_old_saves()
	_words()
	t.paused = false


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _buttons(meta: String, val) -> Array:
	return t._all_buttons(t.main.menu).filter(func(b): return b.is_visible_in_tree() and b.has_meta(meta) and b.get_meta(meta) == val)


func _fresh() -> void:
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.touch._set_active(false)
	main.pad._set_active(false)
	main.dev.grant_test_bonds()
	for e in main.enemies():
		e.queue_free()
	await t._frames(1)


# --- core essence: caught from great foes, as ever --------------------------------------------

func _core_catch() -> void:
	await _fresh()
	var main = t.main
	var Items = main.Items
	var p = main.player
	var prof = main.profile
	_check(Items.ITEMS.has("vessel") and Items.max_stack("vessel") == 1 and not ("vessel" in Train.supplies()) and not ("vessel" in B.brews()) and Items.random_item(true, [], false) != "vessel",
		"the vessel is an item of its own: one at a time, never sold, brewed with the rest or dropped")
	prof.path = "life"
	var at: Vector2 = p.global_position + Vector2(120, 0)
	var m0: int = main.fx.motes_list.size()
	main.secrets.rise_secret("unmaking", 9.0, at)
	_check(main.fx.motes_list.slice(m0).any(func(m): return m.get("through", false)) and V.carried(p).is_empty(), "without a vessel, Unmaking passes through you")
	# An empty vessel given with a path catches core essence.
	_check(V.give(main, {}) and p.item_count("vessel") == 1 and V.carried(p)["amount"] == 0.0 and V.carried(p)["kind"] == "", "a vessel goes on the belt, empty")
	m0 = main.fx.motes_list.size()
	var f0: float = main.run_flow
	main.secrets.rise_secret("unmaking", 12.0, at)
	_check(is_equal_approx(V.carried(p)["amount"], 12.0) and V.carried(p)["kind"] == "unmaking" and main.fx.motes_list.size() == m0 and is_equal_approx(main.run_flow, f0),
		"with one, the Unmaking is caught (12), none passes, the flow is untouched")
	main.secrets.rise_secret("life", 9.0, at)
	_check(is_equal_approx(main.run_flow, f0 + 9.0) and is_equal_approx(V.carried(p)["amount"], 12.0), "your path's Making still soaks into you, not the vessel")
	m0 = main.fx.motes_list.size()
	main.secrets.rise_secret("unmaking", 25.0, at)
	_check(V.full_on_belt(p) and is_equal_approx(V.carried(p)["amount"], V.CAPACITY) and main.fx.motes_list.slice(m0).any(func(m): return m.get("through", false)),
		"it fills to %d; the rest passes through" % int(V.CAPACITY))
	_check(Items.use("vessel", p) == false and p.item_count("vessel") == 1 and V.is_full(V.carried(p)), "using a filled one only says what it holds")
	var full_kind: String = V.carried(p)["kind"]
	prof.path = ""
	_check(is_equal_approx(V.capture(main, "life", 5.0, at), 5.0), "before a path is chosen it catches nothing")
	var keep: Dictionary = p.vessel
	p.vessel = V.make()
	_check(V.hud_lines(p.vessel, prof).has(V.TEXT["hud_no_path"]) and V.catch_line(prof).contains(V.TEXT["hud_no_path"]), "...and its hover and card say it waits for a path")
	prof.path = "life"
	_check(not V.hud_lines(p.vessel, prof).has(V.TEXT["hud_no_path"]), "...not once there's one")
	_check(Items.use("vessel", p) == false and V.fill(p.vessel) == 0.0 and V.carried(p)["kind"] == "", "using an empty one from the belt only says it waits (nothing to switch)")
	_check(V.make("fire", 20.0)["amount"] == 0.0 and V.make("fire", 20.0)["kind"] == "", "a vessel can't hold the six kinds' essence")
	p.vessel = keep
	for k in 3:
		p.add_item(["draught", "tonic", "smoke"][k])
	main.cards.offer_belt_swap({"id": "flare", "pos": p.global_position, "t": 10.0})
	var swap_choices: Array = main.camp.get("choices", [])
	main.cards.take_belt_pick("belt:")
	_check(not ("belt:vessel" in swap_choices) and swap_choices.size() >= 2, "a full belt's swap card never offers the vessel (what it holds would spill)")
	# Home on a survived climb or a recall, never broken into crystals; lost on a fall.
	prof.crystals = []
	prof.vessels = []
	main.belt_broken = false
	var broke: String = main.loot.break_belt()
	_check(p.item_count("vessel") == 1 and broke != "" and prof.crystal_total("stone") > 0.0, "the belt breaks into crystals, the vessel aside")
	var home: String = V.bring_home(main)
	_check(prof.vessels.size() == 1 and V.is_full(prof.vessels[0]) and prof.vessels[0]["kind"] == full_kind and p.item_count("vessel") == 0 and home.contains("comes home"),
		"...it comes home to your stash, full (%s)" % home)
	V.give(main, V.make("unmaking", 7.0))
	main.belt_broken = false
	main.ending.read_recall()
	_check(prof.vessels.size() == 2 and is_equal_approx(prof.vessels[1]["amount"], 7.0) and prof.vessels[1]["kind"] == "unmaking" and main.victory.get("lines", []).any(func(l): return String(l).contains("vessel")),
		"a recall scroll brings it home too, partly filled (7 Unmaking)")
	main.victory = {}
	p.set_physics_process(true)
	V.give(main, V.make("unmaking", 20.0))
	main.ending.on_player_died()
	_check(p.item_count("vessel") == 0 and prof.vessels.size() == 2 and main.fall_note.any(func(l): return String(l).contains("vessel")), "a fall loses it with the belt, and says so")
	# Packed from the stash, it goes up on the belt.
	p.items = {}
	_check(V.pack(prof, p, 1) == "" and V.packed_index(prof) == 1, "a vessel in the stash can be packed for the next climb")
	_check(Train.supply_room(prof, p, "draught") > 0, "(it leaves room for the rest of the belt)")
	Train.pack_up(prof, p)
	_check(p.item_count("vessel") == 1 and is_equal_approx(V.carried(p)["amount"], 7.0) and V.carried(p)["kind"] == "unmaking" and prof.vessels.size() == 1, "...and departing puts it on your belt, still holding 7 Unmaking")
	p.items.erase("vessel")
	p.vessel = {}
	# Brewing: the materials and the Rune Artist's premium; a Rune Artist the materials alone.
	prof.vessels = []
	prof.crystals = []
	var any_k: String = load("res://scripts/train/train.gd").ANY
	prof.add_crystal("fire", float(V.BREW[any_k]))  # (any kind pays for a vessel: a glass, not gear)
	_check(V.brew(prof) != "" and prof.vessels.is_empty() and int(V.brew_cost(prof)[any_k]) == int(V.BREW[any_k]) + ceili(float(V.BREW[any_k]) * float(B.PREMIUM["share"])), "without the mark, a vessel costs its materials and the Rune Artist's premium (%s)" % B.cost_text(V.brew_cost(prof)))
	prof.add_bond("brow", "rune_artist", false)
	_check(V.brew(prof) == "" and prof.vessels.size() == 1 and V.fill(prof.vessels[0]) == 0.0 and prof.crystals_held() == 0.0, "a Rune Artist brews one (%s, of any kind), empty" % B.cost_text(V.BREW))
	var total := 0
	for k in V.BREW:
		total += int(V.BREW[k])
	_check(total >= 120, "brewing a vessel stays a real cost (%d crystals of materials)" % total)
	# Very rarely, a vault offers one.
	V.vault_force = 1.0
	var cards: Array = main.wings.vault_choices(false)
	_check(cards.size() == 3 and cards[2] == "vessel", "a vault's third card can be a vessel")
	main.cards.offer_vault(cards, "THE VAULT", [""])
	main.cards.take_vault_pick("vessel")
	_check(p.item_count("vessel") == 1 and V.carried(p)["amount"] == 0.0, "...taken onto the belt, empty")
	_check(main.wings.vault_choices(false)[2] != "vessel", "...never while you carry one")
	p.items.erase("vessel")
	p.vessel = {}
	V.vault_force = 0.0
	_check(main.wings.vault_choices(false)[2] != "vessel", "(and only by chance)")
	V.vault_force = -1.0


# --- the stair: a vessel takes none of the tower's essence -----------------------------------

func _stair_banks_all() -> void:
	await _fresh()
	var main = t.main
	var p = main.player
	var prof = main.profile
	prof.path = "life"
	V.give(main, V.make("unmaking", 7.0))
	main.floor_num = 2
	main.run_essence = {"air": 50.0}
	main.run_soak = {"heart": 4.0}
	var air0: float = prof.crystal_total("air")
	main.stairs.arrive()
	await t._frames(2)
	var sh: Dictionary = Flow.shares(Train.condense_share())
	var c := int(floorf(50.0 * float(sh["crystals"])))
	var m := int(round((50.0 - c) * float(sh["marks"]) / (float(sh["marks"]) + float(sh["body"]))))
	var line: String = Flow.TEXT["split"] % [50, 50 - m - c, m, c]
	var lines: Array = main.banner.get("lines", [])
	_check(is_equal_approx(float(V.carried(p).get("amount", 0.0)), 7.0) and V.carried(p)["kind"] == "unmaking", "at a stair, a vessel on the belt takes none of the tower's essence (still 7 Unmaking)")
	_check(lines.has(line), "...all 50 Air is banked: \"%s\" (%s)" % [line, lines])
	_check(prof.crystal_total("air") - air0 >= float(c) - 0.01, "...and makes its crystals as ever")
	_check(not FileAccess.get_file_as_string("res://scripts/items/vessel.gd").contains("func take_raw") and not FileAccess.get_file_as_string("res://scripts/core/main.gd").contains("stair_raw"), "(the raw share at the stairs is gone)")
	p.items.erase("vessel")
	p.vessel = {}


# --- the store and the bench's Vessel counter --------------------------------------------

func _store_and_bench() -> void:
	await _fresh()
	var main = t.main
	var prof = main.profile
	var menu = main.menu
	prof.vessels = [V.make("unmaking", V.CAPACITY), V.make("life", 10.0)]
	prof.crystals = []
	main.await_tower()
	main.open_train()
	menu.train_car = "store"
	menu.train_store = "sell"
	menu.inv_sel = "vessel:0"
	menu.open("train")
	await t._frames(2)
	var words: Array = t._all_labels(menu).map(func(l): return l.text)
	_check(words.has(String(V.TEXT["no_trade"])) and t._all_buttons(menu).filter(func(b): return b.has_meta("vessel_trade")).is_empty() and prof.vessels.size() == 2,
		"the store lists vessels but doesn't buy them: the cities do (no trade, no crystals)")
	_check(not FileAccess.get_file_as_string("res://scripts/items/vessel.gd").contains("static var TRADE"), "(the old 120-crystal trade is gone)")
	# The stash card: what it catches and packing, nothing to switch.
	prof.vessels.append(V.make())
	menu.train_car = "personal"
	menu.inv_sel = "vessel:2"
	menu.open("train")
	await t._frames(2)
	words = t._all_labels(menu).map(func(l): return l.text)
	_check(words.any(func(w): return String(w).begins_with(String(V.TEXT["catches"]))) and _buttons("help", "vessel_catch").is_empty() and not t._all_buttons(menu).filter(func(b): return b.is_visible_in_tree() and b.has_meta("vessel_pack")).is_empty(),
		"an empty vessel's card says it catches core essence and offers packing, with no switch")
	# The bench: +4 and a deep rune from a full vessel of core essence (the vessel stays, empty).
	prof.wear["melee"] = G.make("spear", "fine", ["edges"], 3)
	prof.vessels = [V.make("unmaking", V.CAPACITY)]
	prof.add_bond("brow", "rune_artist", false)
	var strike3: float = G.effects(prof.wear["melee"])["strike"]
	menu.train_car = "workshop"
	menu.train_bench = "vessel"
	menu.inv_sel = "bench:wear:melee"
	menu.open("train")
	await t._frames(2)
	var dt: Array = _buttons("bench_do", "vtemper")
	_check(dt.size() == 1 and not dt[0].disabled, "the Vessel counter offers to temper a +3 piece past the limit")
	if dt.size() == 1:
		dt[0].pressed.emit()
		await t._frames(2)
		await t._confirm(true)
		await t._frames(1)
	var spear: Dictionary = prof.wear["melee"]
	_check(int(spear["rank"]) == G.RANK_CAP and prof.vessels.size() == 1 and V.fill(prof.vessels[0]) == 0.0 and is_equal_approx(G.effects(spear)["strike"], strike3 * (1.0 + G.RANK_TRAIT * 4) / (1.0 + G.RANK_TRAIT * 3)),
		"...to +%d, using the core essence: the vessel stays, empty" % G.RANK_CAP)
	_check(V.deep_rune(prof, "wear:melee", "sharpness") != "" and not spear.has("rune"), "a deep rune needs a full vessel of core essence")
	prof.vessels = [V.make("life", V.CAPACITY - 1.0)]
	_check(V.deep_rune(prof, "wear:melee", "sharpness") != "", "...a vessel short of full won't do")
	prof.vessels = [V.make("life", V.CAPACITY)]
	var strike4: float = G.effects(prof.wear["melee"])["strike"]
	_check(V.deep_rune(prof, "wear:melee", "sharpness") == "" and prof.wear["melee"]["rune"] == "deep_sharpness" and V.fill(prof.vessels[0]) == 0.0
		and is_equal_approx(G.effects(prof.wear["melee"])["strike"], strike4 + 0.2), "...with one, a deep rune at the spell's full strength (+20% strikes)")
	_check(B.inscribe(prof, "wear:melee", "deep_warding") != "", "the bench's own Inscribe can't cut a deep rune")
	main.on_train = false
	menu.close()
	t.paused = false
	await t._frames(1)


# --- tinctures: from crystals only -----------------------------------------------------------

func _no_tinctures() -> void:
	await _fresh()
	var main = t.main
	var prof = main.profile
	var p = main.player
	var menu = main.menu
	prof.vessels = [V.make("life", V.CAPACITY)]
	prof.supplies = {}
	p.items = {}
	main.open_train()
	menu.train_car = "workshop"
	menu.train_bench = "tincture"
	menu.inv_sel = "bench:tincture:tincture_fire"
	menu.open("train")
	await t._frames(2)
	_check(_buttons("help", "vessel_tincture").is_empty() and not _buttons("help", "tincture_craft").is_empty(), "the Tinctures counter crafts from crystals only: no tincture from a vessel")
	_check(not FileAccess.get_file_as_string("res://scripts/items/vessel.gd").contains("func make_tincture") and V.full_core(prof.vessels[0]), "(a full vessel of core essence stays whole)")
	var said: String = Talk.fill(String(Talk.DIALOGUE["how_tinctures"]["lines"][0]), Talk._fact_rules())
	_check(said.contains(str(int(Flow.TINCTURE["craft"]))) and not said.contains("raw essence"), "'What are tinctures?' says crystals, not raw essence")
	main.on_train = false
	menu.close()
	t.paused = false
	await t._frames(1)


# --- core runes ------------------------------------------------------------------------------

func _core_runes() -> void:
	await _fresh()
	var main = t.main
	var prof = main.profile
	var p = main.player
	var menu = main.menu
	_check(G.CORE_RUNES.size() % 6 == 0 and V.core_runes("life").size() == 3 and V.core_runes("unmaking").size() == 3, "six core runes: three of Making, three of Unmaking (by sixes)")
	prof.wear["melee"] = G.make("spear", "fine", ["edges"], 1)
	prof.vessels = [V.make("unmaking", V.CAPACITY), V.make("life", 12.0)]
	_check(V.core_rune_why(prof, "wear:melee", "mending") != "", "a core rune of Making needs a full vessel of Making (12 isn't full)")
	prof.crystals = []
	_check(V.core_rune_why(prof, "wear:melee", "breaking") != "" and not V.work_fee(prof, "wear:melee").is_empty(), "without the mark, the Rune Artist's small fee for the work (%s)" % B.cost_text(V.work_fee(prof, "wear:melee")))
	for k in V.work_fee(prof, "wear:melee"):
		prof.add_crystal(k, float(V.work_fee(prof, "wear:melee")[k]))
	main.open_train()
	menu.train_car = "workshop"
	menu.train_bench = "vessel"
	menu.inv_sel = "bench:wear:melee"
	menu.open("train")
	await t._frames(2)
	var br: Array = _buttons("bench_do", "vcore:breaking")
	_check(br.size() == 1 and not br[0].disabled and Help.key_for(br[0]) == "core_rune", "the Vessel counter offers Unmaking's core runes from a full vessel of it (with hover help)")
	_check(_buttons("bench_do", "vcore:mending").size() == 1 and _buttons("bench_do", "vcore:mending")[0].disabled, "...Making's are there but off without a full vessel of Making")
	# The counter's card fits an 800x400 phone (scrolled to its buttons).
	var was: Vector2i = t.root.size
	t.root.size = Vector2i(800, 400)
	main.touch._set_active(true)
	main.screen.apply_view_scale()
	menu.open("train")
	await t._frames(4)
	menu.train_page.reveal_card()
	await t._frames(2)
	var view: Rect2 = t.root.get_visible_rect()
	var bad: Array = []
	var cbs: Array = t._all_buttons(menu).filter(func(b): return b.is_visible_in_tree() and String(b.get_meta("bench_do", "")).begins_with("v"))
	for b in cbs:
		var r: Rect2 = b.get_global_rect()
		if b.size.y < 34.0 or r.position.x < view.position.x - 1.0 or r.end.x > view.end.x + 1.0:
			bad.append("%s %s" % [b.text, r])
	_check(bad.is_empty() and cbs.size() >= 10, "the Vessel counter's card fits an 800x400 phone: %d buttons, each big enough to touch and on screen across (%s)" % [cbs.size(), bad])
	main.touch._set_active(false)
	t.root.size = was
	main.screen.apply_view_scale()
	menu.open("train")
	await t._frames(2)
	br = _buttons("bench_do", "vcore:breaking")  # (the page was built again: fresh buttons)
	if br.size() == 1 and is_instance_valid(br[0]):
		br[0].pressed.emit()
		await t._frames(2)
		_check(menu.asking(), "a press asks first (the confirmation pop-up)")
		await t._confirm(true)
		await t._frames(1)
	var spear: Dictionary = prof.wear["melee"]
	_check(String(spear.get("core", {}).get("id", "")) == "breaking" and int(spear["core"]["left"]) == int(V.CORE["floors"]) and V.fill(prof.vessels[0]) == 0.0 and prof.vessels.size() == 2,
		"worked in: the Core Rune of Breaking for %d floors; the vessel stays, empty" % int(V.CORE["floors"]))
	_check(G.rec(spear).has("core") and G.same(G.rec(spear), spear) and G.trait_lines(spear).any(func(l): return String(l[0]).contains("Breaking") and String(l[0]).contains(str(int(V.CORE["floors"])))), "it's kept on the piece's record (copied, saved) and its card says it, with its floors left")
	main.on_train = false
	menu.close()
	t.paused = false
	await t._frames(1)
	# Worn, it works: blows go through guards; Mending closes wounds.
	Train.dress(prof, p)
	p.refresh_gear()
	_check(p.gfx("guardbreak") > 0.0, "worn, the Core Rune of Breaking sends blows through shells and guards")
	p.gear["helm"] = G.make("leather_cap")
	p.gear["helm"]["core"] = {"id": "mending", "left": 2}
	p.refresh_gear()
	p.hp = 10.0
	var hp0: float = p.hp
	p._tick_timers(0.5)
	_check(p.gfx("mend") >= 0.39 and p.hp > hp0 + 0.15, "the Core Rune of Mending closes wounds (%.1f to %.1f in half a second)" % [hp0, p.hp])
	# Each stair counts a floor down; at zero it fades (what's worn is noted at the stair: it comes home as it is).
	var lines: Array = V.wear_core_runes(main)
	main.loot.keep_worn()
	_check(int(p.gear["melee"]["core"]["left"]) == int(V.CORE["floors"]) - 1 and int(prof.wear["melee"]["core"]["left"]) == int(V.CORE["floors"]) - 1, "a stair counts it down, on the piece that comes home too (%d left)" % int(p.gear["melee"]["core"]["left"]))
	lines = V.wear_core_runes(main)
	_check(not p.gear["helm"].has("core") and lines.any(func(l): return String(l).contains("fades")) and p.gfx("mend") == 0.0, "a core rune at its last floor fades, and says so")
	for i in int(V.CORE["floors"]):
		V.wear_core_runes(main)
	main.loot.keep_worn()
	_check(not p.gear["melee"].has("core") and not prof.wear["melee"].has("core") and p.gfx("guardbreak") == 0.0, "...and the Breaking rune runs out too: gone from the piece")


# --- offerings: a full vessel of core essence ----------------------------------------------

func _offerings() -> void:
	await _fresh()
	var main = t.main
	var prof = main.profile
	var p = main.player
	var mk = main.makers
	var SB = main.SecretBonds
	prof.path = "life"
	_check(not mk.answers().any(func(o): return o["id"] == "plea_vessel"), "no vessel, no offering card")
	V.give(main, V.make("unmaking", 12.0))
	_check(not mk.answers().any(func(o): return o["id"] == "plea_vessel"), "a vessel short of full isn't an offering a Maker takes")
	V.take(p)
	V.give(main, V.make("unmaking", V.CAPACITY))
	var ids: Array = mk.answers().map(func(o): return o["id"])
	_check("plea" in ids and "plea_vessel" in ids, "carrying a full vessel of core essence, a meeting offers it with a plea")
	_check(mk.plea_odds("marks", true) > mk.plea_odds("marks", false), "...likelier to be granted")
	mk.plea_force = 0
	var res: Dictionary = mk.answer("marks", "plea_vessel")
	_check(p.item_count("vessel") == 0 and prof.path == "life" and mk.TEXT["vessel_taken"] in res["lines"], "refused, it still keeps the vessel")
	V.give(main, V.make("unmaking", V.CAPACITY))
	mk.plea_force = 1
	res = mk.answer("marks", "plea_vessel")
	_check(p.item_count("vessel") == 0 and prof.path == "" and res["good"], "granted: the path is cleared and the vessel is gone")
	mk.plea_force = -1
	SB.grant(prof, "developer", 2)
	prof.vessels = [V.make("life", 12.0), V.make("unmaking", V.CAPACITY), V.make()]
	var offers: Array = SB.bribe_offers(prof, G)
	_check(offers.any(func(o): return o["id"] == "vessel:1" and o["ok"]) and not offers.any(func(o): return o["id"] == "vessel:0" or o["id"] == "vessel:2"), "the bribe offers a full vessel of core essence (not a partly filled one, nor an empty one)")
	SB.bribe_force = 1
	res = SB.offer_bribe(prof, "vessel:1", G)
	_check(res["ok"] and prof.vessels.size() == 2 and int(SB.bribe_state(prof).get("for", 0)) == 3, "...accepted, the vessel is gone")
	SB.bribe_force = -1
	SB.clear(prof)


# --- the city's ask --------------------------------------------------------------------------

func _contract() -> void:
	await _fresh()
	var main = t.main
	var prof = main.profile
	var menu = main.menu
	prof.path = ""
	_check(Contracts.roll_ask(prof).is_empty(), "with no path, the city asks for nothing (nothing would fill the vessel)")
	Contracts.data(prof)["ask"] = {"want": "fire", "core": false, "renown": 12, "gear": "fine"}
	_check(Contracts.ask(prof).is_empty(), "an old save's ask for raw essence goes, with no path")
	prof.path = "life"
	Contracts.data(prof)["ask"] = {"want": "fire", "core": false, "renown": 12, "gear": "fine"}
	_check(String(Contracts.ask(prof).get("want", "")) == "unmaking", "...with one, it becomes an ask for the core essence that isn't it")
	var a: Dictionary = Contracts.roll_ask(prof)
	_check(String(a.get("want", "")) == "unmaking" and int(a["renown"]) == int(Contracts.ASK["renown"]) and String(a["gear"]) == "rare", "the city asks for a full vessel of the core essence that isn't your path (%s)" % Contracts.ask_name(a))
	var old := float(Contracts.ASK["chance"])
	Contracts.ASK["chance"] = 1.0
	Contracts.data(prof)["ask"] = {}
	Contracts.data(prof)["visit"] = -5
	Contracts.offers(prof)
	_check(not Contracts.ask(prof).is_empty(), "now and then a station visit brings an ask")
	Contracts.ASK["chance"] = old
	Contracts.data(prof)["ask"] = a
	prof.vessels = []
	prof.chest = []
	_check(Contracts.deliver_why(prof) != "" and Contracts.deliver(prof).is_empty(), "with no full vessel of it in your stash, it can't be delivered")
	prof.vessels = [V.make(String(a["want"]), V.CAPACITY)]
	var pts0: int = Renown.points(prof)
	var done0: int = int(Contracts.data(prof)["done"])
	var crystals0: float = prof.crystals_held()
	# At the Noble: its tile, its card, Deliver (asks first).
	main.open_train()
	await t._frames(1)
	menu.go_station(String(Stations.STATIONS[0]["id"]), "noble")
	await t._frames(3)
	var tile: Array = _buttons("pick", "ask:vessel")
	_check(tile.size() == 1, "the Noble's stop shows the city's ask")
	if tile.size() == 1:
		tile[0].pressed.emit()
		await t._frames(2)
	var dl: Array = _buttons("station_do", "deliver")
	_check(dl.size() == 1 and not dl[0].disabled and Help.key_for(dl[0]) == "station_do:deliver" and Help.HELP.has("station_do:deliver"), "its card offers Deliver (with hover help)")
	_check(not _buttons("station_do", "decline").is_empty() and Help.HELP.has("station_do:decline") and Help.HELP.has("pick:ask"), "...and Decline")
	# Fits a phone.
	var was: Vector2i = t.root.size
	t.root.size = Vector2i(800, 400)
	main.touch._set_active(true)
	main.screen.apply_view_scale()
	menu.go_station(String(Stations.STATIONS[0]["id"]), "noble", "ask:vessel")
	await t._frames(4)
	var view: Rect2 = t.root.get_visible_rect()
	var bad: Array = []
	for b in _buttons("station_do", "deliver") + _buttons("station_do", "decline"):
		var r: Rect2 = b.get_global_rect()
		if b.size.y < 34.0 or r.position.x < view.position.x - 1.0 or r.end.x > view.end.x + 1.0:
			bad.append("%s %s" % [b.text, r])
	_check(bad.is_empty() and not _buttons("station_do", "deliver").is_empty(), "the ask's card fits an 800x400 phone, its buttons big enough to touch (%s)" % [bad])
	main.touch._set_active(false)
	t.root.size = was
	main.screen.apply_view_scale()
	menu.go_station(String(Stations.STATIONS[0]["id"]), "noble", "ask:vessel")
	await t._frames(3)
	dl = _buttons("station_do", "deliver")
	if dl.size() == 1:
		dl[0].pressed.emit()
		await t._frames(2)
		_check(menu.asking(), "Deliver asks first (the confirmation pop-up)")
		await t._confirm(true)
		await t._frames(2)
	_check(prof.vessels.is_empty() and Contracts.ask(prof).is_empty() and int(Contracts.data(prof)["done"]) == done0 + 1, "delivered: the vessel is the city's, and it counts as a contract done")
	var gained: int = Renown.points(prof) - pts0
	_check(gained >= int(a["renown"]) and prof.chest.size() == 1 and G.rarity(prof.chest[0]) != "common", "it pays renown (+%d) and a piece from the city's stores (%s)" % [gained, G.display(prof.chest[0]) if not prof.chest.is_empty() else "none"])
	_check(prof.crystals_held() == crystals0, "...never crystals (slow growth)")
	# Declining.
	Contracts.data(prof)["ask"] = Contracts.roll_ask(prof)
	Contracts.decline(prof)
	_check(Contracts.ask(prof).is_empty(), "declined, the ask is gone (another may come later)")
	menu.close()
	main.on_train = false
	t.paused = false
	await t._frames(1)


# --- old saves -------------------------------------------------------------------------------

func _old_saves() -> void:
	var old_full := V.norm({"kind": "unmaking", "amount": 30.0, "packed": true, "catch": "core"})
	_check(V.full_core(old_full) and bool(old_full.get("packed", false)) and not old_full.has("catch"), "an old save's full vessel is a full vessel of core essence, still packed (its \"catch\" dropped)")
	var old_empty := V.norm({"kind": "", "amount": 0.0, "catch": "raw"})
	_check(V.fill(old_empty) == 0.0 and old_empty["kind"] == "", "an old empty vessel set for raw essence is simply empty")
	_check(V.norm({"kind": "stone", "amount": 12.0}) == V.make(), "without a profile, an old raw vessel reads as empty")
	# An old raw vessel crystallizes at OLD_RAW, once, and the Entity says so.
	var lp = load("res://scripts/core/profile.gd").new()
	lp.saving = false
	lp.crystals = []
	var got: Array = V.load_list([{"kind": "fire", "amount": 30.0, "catch": "raw"}, {"kind": "stone", "amount": 7.0, "catch": "raw"}, {"kind": "life", "amount": 30.0}], lp)
	var rate := float(V.OLD_RAW["crystals"])
	_check(got.size() == 3 and V.fill(got[0]) == 0.0 and V.fill(got[1]) == 0.0 and V.full_core(got[2]), "an old raw vessel loads empty; a core one stays full")
	_check(lp.crystal_total("fire") == floorf(30.0 * rate) and lp.crystal_total("stone") == floorf(7.0 * rate) and rate <= 0.5,
		"...its raw essence crystallizes at %d%% into its kind (%d Fire, %d Stone): never a windfall" % [int(rate * 100.0), int(lp.crystal_total("fire")), int(lp.crystal_total("stone"))])
	var told: String = V.take_line(lp)
	_check(told.contains(str(int(floorf(30.0 * rate)))) and told.contains("Fire") and V.take_line(lp) == "", "...and the Entity says so on the train, once (%s)" % told)
	_check(V.norm("junk").get("amount", -1.0) == 0.0 and V.load_list([{"kind": "life", "amount": 5.0}, 3]).size() == 1, "broken entries read as empty or are skipped")
	_check(V.decode(V.code(V.make("life", 7.0))) == V.make("life", 7.0) and V.decode("life:30") == V.make("life", 30.0) and V.decode("unmaking:12:core") == V.make("unmaking", 12.0), "a slot's code reads back (old codes too)")
	var g := G.rec({"base": "spear", "rarity": "fine", "traits": ["edges"], "rank": 1, "core": {"id": "rending", "left": 5}})
	_check(String(g.get("core", {}).get("id", "")) == "rending" and G.rec({"base": "spear", "core": {"id": "nope", "left": 5}}).get("core") == null and G.rec({"base": "spear"}).get("core") == null,
		"a piece's core rune is kept on its record; an unknown one, or none (old saves), reads as none")
	# Saved with the stash, and an old save with none.
	var path := TestRun.path("user://smoke_vessel_test.cfg")
	var prof = load("res://scripts/core/profile.gd").new()
	prof.vessels = [V.make("life", V.CAPACITY), {"kind": "unmaking", "amount": 4.5, "packed": true}, {"kind": "nonsense", "amount": 9}, {"kind": "", "amount": 0.0, "catch": "raw"}, {"kind": "water", "amount": 11.0, "catch": "raw"}]
	prof.crystals = []
	prof.chest = [g]
	prof.save_path = path
	prof.saving = true
	prof.save()
	prof.saving = false
	var again = load("res://scripts/core/profile.gd").new()
	again.save_path = path
	again.load_save()
	_check(again.vessels.size() == 5 and V.full_core(again.vessels[0]) and again.vessels[0]["kind"] == "life" and is_equal_approx(again.vessels[1]["amount"], 4.5)
		and again.vessels[1].get("packed", false) and again.vessels[2]["kind"] == "" and again.vessels[2]["amount"] == 0.0 and V.fill(again.vessels[3]) == 0.0 and V.fill(again.vessels[4]) == 0.0
		and again.crystal_total("water") == floorf(11.0 * float(V.OLD_RAW["crystals"])) and V.take_line(again) != "",
		"vessels are saved and load again (a broken one reads as empty; an old save's 11 raw Water crystallizes into %d Water crystals)" % int(again.crystal_total("water")))
	_check(not again.chest.is_empty() and String(G.rec(again.chest[0]).get("core", {}).get("id", "")) == "rending", "a piece's core rune is saved with it")
	var old := ConfigFile.new()
	old.set_value("profile", "regarded", true)
	old.save(path)
	again = load("res://scripts/core/profile.gd").new()
	again.save_path = path
	again.load_save()
	_check(again.vessels.is_empty(), "an old save loads with no vessels")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# --- words ------------------------------------------------------------------------------------

func _words() -> void:
	var ids := ["vessel", "vessel_capture", "vessel_full", "vessel_core", "vessel_contract", "core_rune"]
	_check(ids.all(func(id): return Entity.TIPS.has(id) and String(Entity.TIPS[id]["tip"]) != "" and String(Entity.TIPS[id]["more"]) != ""), "the Entity has first-time words for the vessel, a capture, a full one, core essence only (old saves), the city's ask and a core rune")
	_check(not Entity.TIPS.has("vessel_raw") and not Entity.TIPS.has("vessel_tincture"), "...and none left for raw essence or a tincture from a vessel")
	var lore: String = String(Entity.TIPS["vessel"]["tip"]) + String(Entity.TIPS["vessel"]["more"])
	_check(lore.contains("crystallizes") and lore.contains("never") and lore.contains("core essence") and not lore.contains("raw"), "...it says essence crystallizes as it leaves the tower, core essence never does, and a vessel carries only that")
	var core_only: String = String(Entity.TIPS["vessel_core"]["more"])
	_check(core_only.contains("half") == is_equal_approx(float(V.OLD_RAW["crystals"]), 0.5) and core_only.contains("crystals"), "...the old-save word matches the rate (half)")
	_check(String(Entity.TIPS["core_rune"]["tip"]).contains(str(int(V.CORE["floors"]))), "...and the core rune's floors")
	var how: Array = Talk.DIALOGUE["how"]["choices"]
	_check(how.has("how_vessel") and String(Talk.DIALOGUE["how_vessel"]["ask"]) == "What's a vessel for?" and (Talk.DIALOGUE["how_tinctures"]["choices"] as Array).has("how_vessel") and (Talk.DIALOGUE["how_contracts"]["choices"] as Array).has("how_vessel"),
		"'How does it work?' has 'What's a vessel for?' (from tinctures and contracts too)")
	var said: String = Talk.fill(String(Talk.DIALOGUE["how_vessel"]["lines"][0]), Talk._fact_rules())
	_check(not said.contains("{") and said.contains(str(int(V.CAPACITY))) and said.contains(str(int(V.CORE["floors"]))) and not said.contains("raw essence"), "...its blanks all filled from the tables, with no raw essence (%s)" % said.left(100))
	_check(not Help.HELP.has("vessel_catch") and not Help.HELP.has("vessel_tincture"), "no hover help left for switching what a vessel catches or a tincture from one")
	for k in ["slot:vessel", "core_rune", "station_do:deliver", "station_do:decline", "pick:ask", "vessel_pack", "vessel_brew"]:
		_check(Help.HELP.has(k) and String(Help.HELP[k]) != "", "hover help: %s" % k)
	var texts: Array = [str(V.TEXT), str(Contracts.ASK_TEXT), str(G.CORE_RUNES), str(Talk.DIALOGUE["how_vessel"]), str(VP.V)]
	for id in ids:
		texts.append(str(Entity.TIPS[id]))
	for k in ["slot:vessel", "vessel_brew", "core_rune", "station_do:deliver", "station_do:decline"]:
		texts.append(String(Help.HELP[k]))
	var all := " ".join(texts).to_lower()
	var found: Array = BANNED.filter(func(w): return all.contains(w))
	_check(found.is_empty(), "no banned words in the vessel's words (%s)" % [found])
	_check(not all.contains("120 crystal"), "the old 120-crystal trade is gone from the words")
	_check(not all.contains("raw essence") and not str(Items_desc()).contains("raw"), "no raw essence left in the vessel's words")


func Items_desc() -> String:
	return String(load("res://scripts/items/items.gd").ITEMS["vessel"]["desc"])
