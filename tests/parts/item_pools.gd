extends RefCounted
## Every essence item's own pool (item_pool.gd): which items carry one and
## how big (weapons, off-hand pieces and enchanted wearables; charms carry
## none, they're utility items: charms.gd); a
## use draws on the item's pool first, then on the climber's own marks of
## its kind (an Unbound's Nodes), then nothing (a weapon still works
## plainly), never past empty, never burning or growing a mark (the stair
## puts an item's draw back without depth); filtering essence in to refill
## it (the inventory, not while a monster is after you; the bench with
## crystals) and to power it (holding the off-hand button); heirlooms and a
## new climb don't refill it; old saves' pieces are full; the tower's slow
## refill (every worn item below full refills in a tower, quicker in its
## own kind's, never past full, not on the train, arena or practice room);
## the wearables' powers (each fires at its moment, spends a use, waits;
## two pieces with one power fire once, from the fuller pool; a piece can
## name its own power and pool); the mark reader, now the Well-Glass charm
## (progress only while worn; a water helm no longer reads; the stair's
## reasons); the bars drawn (HUD, slots, touch); the
## phone's Off-hand button; the Entity's words; no banned words. Also the
## intro's line about boarding.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const G := preload("res://scripts/gear.gd")
const C := preload("res://scripts/charms.gd")
const O := preload("res://scripts/offhand.gd")
const Pool := preload("res://scripts/item_pool.gd")
const W := preload("res://scripts/weapons.gd")
const Bench := preload("res://scripts/bench.gd")
const D := preload("res://scripts/draw_util.gd")
const Entity := preload("res://scripts/entity.gd")
const Talk := preload("res://scripts/entity_talk.gd")
const Help := preload("res://scripts/entity_help.gd")
const Registry := preload("res://scripts/data_registry.gd")
const NewStart := preload("res://scripts/new_start.gd")
const Towers := preload("res://scripts/towers.gd")
const Wild := preload("res://scripts/wild_towers.gd")
const MarkUse := preload("res://scripts/mark_use.gd")
const U := preload("res://scripts/unbound.gd")
const ProfileScript := preload("res://scripts/profile.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t
var _had_bonds := {}
var _had_unbound := {}
var _had_density := {}


func run(smoke) -> void:
	t = smoke
	print("item_pools: every essence item's own pool")
	await t._fresh_main()
	var m = _main()
	_had_bonds = m.profile.bonds.duplicate(true)
	_had_unbound = U.state(m.profile).duplicate(true)
	_had_density = m.profile.part_density.duplicate(true)
	_which()
	await _wand_order()
	await _offhand_order()
	await _melee_edge()
	await _ranged()
	await _pistol()
	await _marks_draw()
	await _nodes_draw()
	await _filtering()
	await _power()
	await _regen()
	await _wear_powers()
	await _reader()
	_bench_and_heirloom()
	_old_saves()
	await _bars()
	await _touch()
	_words()
	m.run_essence = {}
	m.profile.bonds = _had_bonds
	m.profile.unbound = _had_unbound
	m.profile.part_density = _had_density
	m._give_bonds()
	Engine.time_scale = 1.0


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _main():
	return t.main


## A climber in the tower, monsters gone, nothing in the off hand, sword in
## hand, no marks (so a dry item has nothing of its own kind to draw on).
func _fresh_player():
	var m = _main()
	for e in m.enemies():
		if is_instance_valid(e):
			e.queue_free()
	await t._frames(1)
	var p = m.player
	m.profile.bonds = {}
	U.state(m.profile)["on"] = false
	m._give_bonds()
	p.gear = G.start_gear()
	p.weapon = "sword"
	p.swing = p.wdata()["combo"][0]
	p.combo = 0
	p.combo_t = 0.0
	p.refresh_gear()
	p.dead = false
	p.hp = p.max_health()
	p.sta = p.max_sta
	p.fatigue = 0.0
	p.attack_cd = 0.0
	p.reload_t = 0.0
	p.off_cd = 0.0
	p.roll_cd = 0.0
	p.item_power = {}
	p.wear_cd = {}
	p.off_hold_t = -1.0
	p.hurt_t = 0.0
	p.iframes = 0.0
	p.heal_left = 0.0
	p.knock = Vector2.ZERO
	p.aim = Vector2.RIGHT
	p.mouse_aim = false
	p.global_position = Vector2(500, 400)
	p.set_physics_process(false)
	m.run_essence = {}
	return p


## Gives the climber one mark (`id` on `part`) holding `essence` in this climb.
func _mark(part: String, id: String, essence: float):
	var m = _main()
	m.profile.add_bond(part, id, false)
	m.profile.bonds[part]["xp"] = float(ProfileScript.STEP_XP[1]) + 1.0
	m._give_bonds()
	var b = m.player.bonds[part]
	b.essence = essence
	b.burned = false
	b.paralyzed = false
	return b


func _shots() -> Array:
	return _main().get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("projectile.gd") and c.friendly and is_instance_valid(c))


func _clear_shots() -> void:
	for s in _shots():
		s.queue_free()


func _carried() -> float:
	return Pool.carried(_main())


# --- which items carry a pool ----------------------------------------------------------

func _which() -> void:
	var wands: Array = G.PIECE_ORDER.filter(func(id): return O.use_of(id) == "wand")
	_check(wands.size() == 6 and wands.all(func(id): return Pool.has_pool(G.make(id)) and Pool.cap(G.make(id)) in [3, 6]), "every wand carries its own pool (3 or 6 uses)")
	_check(Pool.cap(G.make("ember_dirk")) == 6 and Pool.cap(G.make("tide_ward")) == 3 and not Pool.has_pool(G.make("buckler")), "the Ember Dirk and Tide Ward too; a plain buckler has none")
	_check(C.all().size() == 12 and C.all().all(func(id): return not Pool.has_pool(G.make(id)) and C.charge_id(G.make(id)) == ""), "no charm carries a pool or a charge: charms are utility items")
	var sword := G.make("sword", "fine", ["edges"])
	_check(Pool.has_pool(sword) and Pool.cap(sword) == 6 and Pool.per_use(sword) == 3 and Pool.kind(sword) == "blade", "a Fine sword (of Edges) is enchanted: a pool of 6 blade uses, 3 essence each")
	_check(Pool.cap(G.make("longbow", "fine", ["embers"])) == 6 and Pool.cap(G.make("crossbow", "fine", ["embers"])) == 6 and Pool.cap(G.make("revolver", "fine", ["embers"])) == 12,
		"bows and crossbows hold 6 uses, pistols 12 (by sixes)")
	_check(not Pool.has_pool(G.make("sword")) and not Pool.has_pool(G.make("revolver")) and not Pool.has_pool("fists") and not Pool.has_pool(G.make_named("lastbell_revolver")),
		"plain pieces carry none: a Common sword or revolver, fists, a relic that isn't enchanted")
	_check(Pool.WEAPON.values().all(func(r): return int(r["max"]) % 6 == 0 or int(r["max"]) == 3) and (int(Pool.WEAR["max"]) % 6 == 0 or int(Pool.WEAR["max"]) == 3), "every pool size is a multiple of six (or 3)")
	var lines: Array = G.trait_lines(sword).map(func(l): return String(l[0]))
	_check(lines.any(func(l): return l.begins_with("Its own essence")) and lines.any(func(l): return l.begins_with(Pool.EDGE["blade"]["name"])), "its card shows its pool and its edge %s" % [lines])
	# Enchanted wearables: a pool and a power by their kind.
	var helm := G.make("iron_helm", "fine", ["well"])
	_check(Pool.has_pool(helm) and Pool.cap(helm) == int(Pool.WEAR["max"]) and Pool.per_use(helm) == int(Pool.WEAR["refill"]) and Pool.kind(helm) == "water" and Pool.wear_power(helm) == "water_ripple",
		"a Fine helm of the Well: a pool of %d water uses and the healing ripple" % Pool.cap(helm))
	_check(Pool.wear_power(G.make("garnet_ring")) == "blade_ring" and Pool.wear_power(G.make("tide_locket")) == "water_ripple" and Pool.wear_power(G.make("chain", "fine", ["breath"])) == "iron_brace",
		"rings and amulets (enchanted by nature) and enchanted armour carry their kind's power")
	_check(Pool.wear_power(G.make("buckler", "fine", ["edges"])) == "blade_ring" and Pool.wear_power(G.make("parrying_dagger", "fine", ["edges"])) == "" and Pool.wear_power(G.make("ember_dirk")) == "",
		"an enchanted shield is a wearable; an off-hand weapon and a piece with its own charge aren't")
	_check(not Pool.has_pool(G.make("iron_helm")) and not Pool.has_pool(G.make("soft_boots")) and Pool.wear_power(G.make("lodestone")) == "" and Pool.wear_power(G.make("well_glass")) == "" and Pool.wear_power(sword) == "",
		"a plain Common helm or boots carry none; nor do charms or weapons")
	_check(Pool.WEAR_KIND.size() == 6 and Pool.WEAR_KIND.values().all(func(id): return Pool.WEAR_FX.has(id)) and Pool.WEAR_FX.values().all(func(f): return f.has("name") and f.has("desc") and f.has("when") and f.has("does") and f.has("cd") and f.has("kind")),
		"every kind has a power, and every power names its moment, effect and wait")
	var hl: Array = G.trait_lines(helm).map(func(l): return String(l[0]))
	_check(hl.any(func(l): return l.begins_with("Its own essence")) and hl.any(func(l): return l.begins_with(Pool.WEAR_FX["water_ripple"]["name"])) and hl.any(func(l): return l.begins_with("Fires by itself")),
		"a wearable's card shows its pool, its power and its wait %s" % [hl])
	# A hand-crafted piece names its own power and pool.
	var row: Dictionary = G.PIECES["iron_helm"]
	row["power"] = "blade_ring"
	row["pool"] = 6
	row["pool_refill"] = 2
	var made := G.make("iron_helm", "fine", ["vigor"])
	_check(Pool.wear_power(made) == "blade_ring" and Pool.cap(made) == 6 and Pool.per_use(made) == 2 and G.effects(made).get("power") == null,
		"a piece's entry can name its own power and pool (and they aren't read as bonuses)")
	row.erase("power")
	row.erase("pool")
	row.erase("pool_refill")
	_check(Pool.wear_power(made) == "stone_skin" and Pool.cap(made) == int(Pool.WEAR["max"]), "...without them it has its kind's")


# --- the order: its pool, then your marks of its kind, then nothing ---------------------------

func _wand_order() -> void:
	var m = _main()
	var p = await _fresh_player()
	p._equip("fists")
	p.take_gear(G.make("cinder_wand"))
	var g := O.piece(p)
	m.run_essence = {"fire": 10.0, "air": 10.0}
	for i in 6:
		p.off_cd = 0.0
		p.sta = p.max_sta
		O.cast(p)
	_check(O.pool(g) == 0 and absf(_carried() - 20.0) < 0.01, "a wand casts from its own pool first: six casts, your essence untouched (%.0f)" % _carried())
	_clear_shots()
	await t._frames(1)
	p.off_cd = 0.0
	p.sta = p.max_sta
	O.cast(p)
	_check(_shots().is_empty() and absf(_carried() - 20.0) < 0.01, "its pool dry and no fire mark: it doesn't cast, and the essence you carry isn't touched")
	var b = _mark("brow", "flame_contractor", 10.0)
	_clear_shots()
	await t._frames(1)
	p.off_cd = 0.0
	p.sta = p.max_sta
	O.cast(p)
	var per := float(Pool.per_use(g))
	_check(_shots().size() == 1 and absf(b.essence - (10.0 - per)) < 0.01 and absf(_carried() - 20.0) < 0.01, "with a fire mark, a dry wand's cast draws %d from the mark (%.0f left in it)" % [int(per), b.essence])
	m.run_essence = {}
	_clear_shots()
	await t._frames(1)


func _offhand_order() -> void:
	var m = _main()
	var _p = await _fresh_player()
	var dirk := G.make("ember_dirk")
	dirk["charge"] = 1
	var per := Pool.per_use(dirk)
	m.run_essence = {"fire": 40.0}
	_check(Pool.draw(m, dirk) == "pool" and Pool.left(dirk) == 0 and absf(_carried() - 40.0) < 0.01, "an off-hand piece's charge draws on its own pool first")
	_check(Pool.draw(m, dirk) == "" and absf(_carried() - 40.0) < 0.01, "spent, with no fire mark, it stays quiet (the essence you carry isn't drawn)")
	var b = _mark("brow", "flame_contractor", 35.0)
	_check(Pool.draw(m, dirk) == "mark" and absf(b.essence - (35.0 - per)) < 0.01, "with a fire mark holding enough, it draws its use's worth from the mark (%.0f left)" % b.essence)
	b.essence = per - 1.0
	_check(Pool.draw(m, dirk) == "" and absf(b.essence - (per - 1.0)) < 0.01 and not b.burned, "with too little in the mark, it stays quiet: never past empty, the mark not burned")
	m.run_essence = {}
	await t._frames(1)


func _finisher(p, e) -> float:
	var hp0: float = e.hp
	p.attack_cd = 0.0
	p.sta = p.max_sta
	p.combo = p.wdata()["combo"].size() - 1
	p.combo_t = 1.0
	p._melee()
	_main().hitstop_until = 0
	return hp0 - e.hp


func _melee_edge() -> void:
	var m = _main()
	var p = await _fresh_player()
	p.take_gear(G.make("sword", "fine", ["edges"]))
	p._equip("sword")
	var g: Dictionary = p.gear["melee"]
	var e = await t._dummy(p.global_position + Vector2(30, 0))
	var edged := _finisher(p, e)
	_check(Pool.left(g) == 5, "an enchanted sword's landed finisher spends a use of its own pool (5 of 6)")
	p.combo = 0
	p.attack_cd = 0.0
	p.combo_t = 0.0
	p._melee()
	m.hitstop_until = 0
	_check(Pool.left(g) == 5, "...a lighter blow spends nothing")
	g["charge"] = 0
	var b = _mark("hand", "covenant", 10.0)
	_finisher(p, e)
	_check(Pool.left(g) == 0 and absf(MarkUse.item_used(m.profile, "hand") - 3.0) < 0.01, "its pool dry, a finisher draws 3 from your blade mark (%.1f drawn; its strikes still fill it)" % MarkUse.item_used(m.profile, "hand"))
	b.essence = 0.0
	m.run_essence = {"blade": 20.0}
	var plain := _finisher(p, e)
	_check(plain > 0.0 and edged > plain * 1.2 and absf(_carried() - 20.0) < 0.01, "with neither, it still strikes plainly: no edge (%.1f with its edge, %.1f without)" % [edged, plain])
	# A fire edge sets the foe burning.
	m.run_essence = {}
	p.take_gear(G.make("axe", "fine", ["embers"]))
	p._equip("axe")
	e.burn_t = 0.0
	_finisher(p, e)
	_check(e.burn_t > 0.0, "a fire edge sets the foe burning")
	if is_instance_valid(e):
		e.queue_free()
	await t._frames(1)


func _ranged() -> void:
	var p = await _fresh_player()
	p.take_gear(G.make("crossbow", "fine", ["riposte"]))
	p._equip("crossbow")
	var g: Dictionary = p.gear["ranged"]
	_clear_shots()
	await t._frames(1)
	p.attack_cd = 0.0
	p.reload_t = 0.0
	p._try_attack()
	var s := _shots()
	_check(Pool.left(g) == 5 and s.size() == 3 and s.any(func(x): return x.shot == "blade"), "an enchanted crossbow's bolt carries its essence: a blade shot splits into shards, a use spent (%d shots)" % s.size())
	g["charge"] = 0
	_clear_shots()
	await t._frames(1)
	p.attack_cd = 0.0
	p.reload_t = 0.0
	p._try_attack()
	s = _shots()
	_check(s.size() == 1 and s[0].shot == "" and Pool.left(g) == 0, "dry, with no blade mark: a plain bolt")
	# A bow: only a full draw spends a use.
	p.take_gear(G.make("longbow", "fine", ["embers"]))
	p._equip("longbow")
	var bow: Dictionary = p.gear["ranged"]
	_clear_shots()
	await t._frames(1)
	p.attack_cd = 0.0
	p.drawing = true
	p.draw_t = 0.05
	p.release_draw()
	_check(Pool.left(bow) == 6, "a bow's weak shot spends nothing")
	_clear_shots()
	await t._frames(1)
	p.attack_cd = 0.0
	p.drawing = true
	p.draw_t = float(p.wdata()["draw_time"])
	p.release_draw()
	s = _shots()
	_check(Pool.left(bow) == 5 and s.size() == 1 and s[0].shot == "fire", "a full draw carries its essence (fire shot), a use spent")
	_clear_shots()
	await t._frames(1)


func _pistol() -> void:
	var m = _main()
	var p = await _fresh_player()
	p.take_gear(G.make("revolver", "fine", ["embers"]))
	p._equip("revolver")
	var g: Dictionary = p.gear["ranged"]
	_clear_shots()
	await t._frames(1)
	p.attack_cd = 0.0
	p._try_attack()
	_check(Pool.left(g) == 11 and _shots().any(func(x): return x.shot == "fire"), "an enchanted pistol's essence shot spends a use of its own pool")
	g["charge"] = 0
	m.run_essence = {"fire": 40.0}
	_check(p.gun_magic() == "", "dry, carried essence doesn't feed it any more")
	var b = _mark("brow", "flame_contractor", 4.0)
	_check(p.gun_magic() == "fire", "...but a fire mark holding enough does")
	_clear_shots()
	await t._frames(1)
	p.attack_cd = 0.0
	p._try_attack()
	_check(absf(b.essence - 2.0) < 0.01, "...each shot drawing on it (%.0f left)" % b.essence)
	b.essence = 0.0
	_check(p.gun_magic() == "", "with neither, it fires lead")
	_clear_shots()
	await t._frames(1)
	p.attack_cd = 0.0
	p.ammo = 1
	p._try_attack()
	var s := _shots()
	_check(s.size() == 1 and s[0].shot == "" and s[0].style == "shot", "...a plain lead ball")
	p.attack_cd = 0.0
	p._tick_gun(0.016)
	_check(p.reload_t > 0.0, "...and once empty it reloads like any other")
	p.reload_t = 0.0
	m.run_essence = {}
	_clear_shots()
	await t._frames(1)


# --- drawing on marks: the fullest first, never past empty, never growing --------------------

func _marks_draw() -> void:
	var m = _main()
	var p = await _fresh_player()
	var prof = m.profile
	var g := G.make("sword", "fine", ["embers"])
	g["charge"] = 0
	_mark("brow", "flame_contractor", 2.0)
	_mark("back", "flamewing", 6.0)
	_mark("hand", "covenant", 30.0)
	var a = p.bonds["brow"]
	var b = p.bonds["back"]
	var w = p.bonds["hand"]
	a.essence = 2.0
	b.essence = 6.0
	w.essence = 30.0
	_check(absf(Pool.body_held(m, "fire") - 8.0) < 0.01 and Pool.can_use(m, g), "only marks of its kind count (two fire marks: 8; the blade mark doesn't)")
	_check(Pool.draw(m, g) == "mark" and absf(b.essence - 3.0) < 0.01 and absf(a.essence - 2.0) < 0.01 and absf(w.essence - 30.0) < 0.01, "a use comes from the fullest fire mark first")
	_check(Pool.draw(m, g) == "mark" and a.essence + b.essence < 2.01 and a.essence + b.essence > 1.99, "...then from the next when that runs short (%.1f left in all)" % (a.essence + b.essence))
	_check(Pool.draw(m, g) == "" and absf(a.essence + b.essence - 2.0) < 0.01 and not a.burned and not b.burned and not a.paralyzed, "too little left: nothing taken, never past empty, no mark burned")
	_check(MarkUse.used(prof, "back") == 0.0 and absf(MarkUse.item_used(prof, "back") + MarkUse.item_used(prof, "brow") - 6.0) < 0.01, "an item's draw is kept apart from the marks' own use")
	# A paralyzed or dark mark gives nothing.
	b.essence = 20.0
	b.paralyzed = true
	a.essence = 0.0
	_check(Pool.body_held(m, "fire") == 0.0, "a paralyzed mark gives nothing")
	b.paralyzed = false
	# The stair puts an item's draw back, but it adds no depth.
	prof.bonds["back"].erase("item_used")
	prof.bonds["back"].erase("used")
	prof.bonds["back"]["xp"] = float(ProfileScript.STEP_XP[1]) + 1.0
	var plain: Dictionary = MarkUse.settle(prof, {"fire": 40.0})
	var plain_xp := float(prof.bonds["back"]["xp"])
	prof.bonds["back"]["xp"] = float(ProfileScript.STEP_XP[1]) + 1.0
	MarkUse.note_item(prof, "back", 6.0)
	var with_item: Dictionary = MarkUse.settle(prof, {"fire": 40.0})
	_check(absf(float(with_item["refilled"].get("back", 0.0)) - 6.0) < 0.01 and not ("back" in with_item["deepened"]) and float(prof.bonds["back"]["xp"]) <= plain_xp + 0.01 and not prof.bonds["back"].has("item_used"),
		"the stair refills what an item drew (%.1f) but grows the mark no more than if it hadn't (%.2f against %.2f)" % [float(with_item["refilled"].get("back", 0.0)), float(prof.bonds["back"]["xp"]), plain_xp])
	_check(plain["refilled"].get("back", 0.0) == 0.0, "...(nothing to refill without it)")
	await t._frames(1)


func _nodes_draw() -> void:
	var m = _main()
	var p = await _fresh_player()
	var prof = m.profile
	U.state(prof)["on"] = true
	U.set_nodes(prof, {"brow": {"fire": 40.0}, "hand": {"blade": 40.0}})
	var g := G.make("sword", "fine", ["embers"])
	g["charge"] = 0
	_check(absf(Pool.body_held(m, "fire") - 40.0) < 0.01, "an Unbound's dry item draws on their Nodes of its kind (the Brow Node's fire)")
	var size0 := U.size(prof, "brow")
	_check(Pool.draw(m, g) == "node" and absf(U.amount(prof, "brow", "fire") - (40.0 - Pool.per_use(g))) < 0.01 and absf(U.amount(prof, "hand", "blade") - 40.0) < 0.01, "a use takes its worth from the Node that holds its kind")
	_check(absf(U.size(prof, "brow") - size0) < 0.01 and U.used(prof, "brow") == 0.0, "...its size unchanged and no use noted: items never grow a Node")
	U.set_nodes(prof, {"brow": {"fire": 2.0}})
	_check(Pool.draw(m, g) == "" and absf(U.amount(prof, "brow", "fire") - 2.0) < 0.01, "too little in the Node: nothing taken")
	U.state(prof)["on"] = false
	prof.part_density = _had_density.duplicate(true)
	await t._frames(1)


# --- filtering: refill ---------------------------------------------------------------------

func _filtering() -> void:
	var m = _main()
	var p = await _fresh_player()
	p.take_gear(G.make("sword", "fine", ["edges"]))
	p._equip("sword")
	var g: Dictionary = p.gear["melee"]
	g["charge"] = 2
	m.run_essence = {"blade": 6.0, "air": 4.0}
	_check(Pool.refill_carried(m, g) != "" and Pool.left(g) == 2, "too little carried: not refilled (it needs 12)")
	m.run_essence = {"blade": 20.0, "air": 10.0}
	_check(Pool.refill_carried(m, g) == "" and Pool.left(g) == 6 and absf(_carried() - 18.0) < 0.01, "filtering 12 essence you carry refills its pool (%.0f left)" % _carried())
	_check(Pool.filter_why(m) == "", "no monster after you: filtering is allowed in a climb")
	var was_train: bool = m.on_train
	m.on_train = true
	var on_train := Pool.filter_why(m)
	m.on_train = was_train
	_check(on_train == "", "...and always on the train (the bench, with crystals)")
	# The inventory's card offers it.
	g["charge"] = 1
	m.menu.inv_sel = "gear:melee"
	m.menu.open("inventory")
	await t._frames(3)
	var feed: Array = m.menu.box.find_children("*", "Button", true, false).filter(func(b): return b.get_meta("help", "") == "feed_item")
	_check(feed.size() == 1 and not feed[0].disabled and String(feed[0].text).begins_with("Filter in"), "the inventory's card for an enchanted weapon: Filter in")
	if feed.size() == 1:
		feed[0].pressed.emit()
		await t._frames(3)
	_check(Pool.left(p.gear["melee"]) == 6, "...and pressing it refills the pool")
	m.menu.close()
	await t._frames(2)
	# A wearable too.
	p.take_gear(G.make("iron_helm", "fine", ["well"]))
	p.gear["helm"]["charge"] = 0
	m.run_essence = {"water": 30.0}
	m.menu.inv_sel = "gear:helm"
	m.menu.open("inventory")
	await t._frames(3)
	feed = m.menu.box.find_children("*", "Button", true, false).filter(func(b): return b.get_meta("help", "") == "feed_item")
	if feed.size() == 1:
		feed[0].pressed.emit()
		await t._frames(3)
	_check(feed.size() == 1 and Pool.left(p.gear["helm"]) == Pool.cap(p.gear["helm"]), "an enchanted helm's card offers Filter in too, and it fills its pool")
	m.menu.close()
	await t._frames(2)
	# A monster after you: it waits.
	var e = await t._spawn("slime", p.global_position + Vector2(60, 0))
	if "aware" in e:
		e.aware = true
	if "notice_t" in e:
		e.notice_t = 0.0
	e.set_physics_process(false)
	_check(Pool.filter_why(m) != "", "a monster after you: filtering waits (as the Body tab's moves)")
	p.gear["melee"]["charge"] = 1
	m.menu.inv_sel = "gear:melee"
	m.menu.open("inventory")
	await t._frames(3)
	feed = m.menu.box.find_children("*", "Button", true, false).filter(func(b): return b.get_meta("help", "") == "feed_item")
	_check(feed.size() == 1 and feed[0].disabled, "...its Filter in button waits too")
	m.menu.close()
	await t._frames(2)
	if is_instance_valid(e):
		e.queue_free()
	m.run_essence = {}
	await t._frames(1)


# --- filtering: power ----------------------------------------------------------------------

func _power() -> void:
	var m = _main()
	var p = await _fresh_player()
	p.take_gear(G.make("sword", "fine", ["edges"]))
	p._equip("sword")
	var g: Dictionary = p.gear["melee"]
	var e = await t._dummy(p.global_position + Vector2(30, 0))
	m.run_essence = {}
	_check(Pool.prime(p) == "" and p.item_power.is_empty(), "nothing carried: nothing to power with")
	m.run_essence = {"blade": 20.0}
	var plain := _finisher(p, e)
	_check(Pool.prime(p) == "melee" and Pool.primed_for(p, g) and absf(_carried() - 14.0) < 0.01, "powering the sword in hand takes 6 essence you carry")
	var powered := _finisher(p, e)
	_check(powered > plain * 1.3 and p.item_power.is_empty(), "its next finisher hits harder (%.1f, not %.1f), and the power is spent" % [powered, plain])
	if is_instance_valid(e):
		e.queue_free()
	# The off-hand button: a tap casts a wand, a hold powers it.
	p._equip("fists")
	p.take_gear(G.make("cinder_wand"))
	var wand := O.piece(p)
	m.run_essence = {"fire": 20.0}
	_clear_shots()
	await t._frames(1)
	p.off_hold_t = 0.0
	p.off_hold_done = false
	p.buffered = ""
	p._update_off_hold(0.016)  # (not held: let go at once, a tap)
	_check(p.buffered == "offhand", "a tap of the off-hand button casts the wand")
	p.buffered = ""
	m.hitstop_until = 0
	Engine.time_scale = 1.0  # (a finisher's hit-pause would speed the hold's clock: it counts real time)
	Input.action_press("offhand")
	p.off_hold_t = 0.0
	p.off_hold_done = false
	p._update_off_hold(0.3)
	_check(p.buffered == "" and p.item_power.is_empty(), "...held a moment, nothing yet")
	p._update_off_hold(0.3)
	_check(p.buffered == "offhand" and Pool.primed_for(p, wand), "...held half a second, the wand is powered and its cast is on its way")
	p.off_cd = 0.0
	p.sta = p.max_sta
	p._try_action("offhand", Vector2.ZERO)
	Input.action_release("offhand")
	p._update_off_hold(0.016)
	var s := _shots()
	var want: float = float(C.CHARGES["wand_fire"]["dmg"]) * 1.5 * (1.0 + float(p.gfx("spell")))
	_check(s.size() == 1 and absf(float(s[0].dmg) - want) < 0.05 and p.item_power.is_empty() and p.off_hold_t < 0.0, "...a powered bolt, half again as hard (%.1f)" % (float(s[0].dmg) if s.size() > 0 else -1.0))
	# Powered with its pool and your marks dry: the power pays for itself.
	wand["charge"] = 0
	m.run_essence = {"fire": 6.0}
	_clear_shots()
	await t._frames(1)
	_check(Pool.prime(p) == "offhand" and _carried() < 0.01, "a dry wand can still be powered with the last 6 you carry")
	p.off_cd = 0.0
	p.sta = p.max_sta
	O.cast(p)
	_check(_shots().size() == 1, "...and the powered cast pays for itself")
	# A shield's power fires by itself: nothing to prime.
	p.take_gear(G.make("buckler", "fine", ["edges"]))
	_check(Pool.power_target(p).is_empty(), "an enchanted shield isn't primed by a hold (its power fires by itself)")
	_clear_shots()
	m.run_essence = {}
	p.item_power = {}
	await t._frames(1)


# --- the tower's refill (REGEN) ------------------------------------------------------------

## The tower whose essence is `kind` (`own`), or the first whose essence isn't.
func _tower_of(kind: String, own: bool) -> String:
	for id in Towers.ORDER:
		if (String(Towers.TOWERS[id]["essence"]) == kind) == own:
			return id
	return ""


## Ticks the refill `secs` seconds, a second at a time.
func _seep(p, secs: int) -> void:
	for i in secs:
		Pool.regen_tick(_main(), p, 1.0)


func _regen() -> void:
	var m = _main()
	var p = await _fresh_player()
	var had_tower: String = m.tower
	var had_train: bool = m.on_train
	var had_record: Dictionary = m.profile.record.duplicate(true)
	var crystals0 = m.profile.crystals.duplicate(true)
	m.profile.record["beasts_by"] = {}
	p.take_gear(G.make("sword", "fine", ["edges"]))
	p._equip("sword")
	var g: Dictionary = p.gear["melee"]
	var per := float(Pool.per_use(g))
	var secs := float(Pool.REGEN["seconds"])
	_check(per * secs >= 30.0 and per * secs <= 45.0, "a 3-essence use seeps back in 30 to 45 seconds in its own tower (%.0f s)" % (per * secs))
	m.tower = _tower_of("blade", true)
	_check(not Pool.regenerating(m, g), "a full pool doesn't refill")
	# Passive: below full, it refills, whatever else you have.
	g["charge"] = 4
	m.run_essence = {"blade": 10.0}
	_check(Pool.regenerating(m, g), "below full, it refills (not only when dry, and essence carried doesn't stop it)")
	_seep(p, int(per * secs) - 1)
	_check(Pool.left(g) == 4 and Pool.regen_share(g) > 0.9, "almost a use back after %d s in its own tower (%.2f)" % [int(per * secs) - 1, Pool.regen_share(g)])
	_seep(p, 1)
	_check(Pool.left(g) == 5 and Pool.regen_share(g) < 0.05, "one use back after %d s, and it goes on" % int(per * secs))
	_seep(p, int(per * secs))
	_check(Pool.left(g) == 6 and not g.has("regen"), "full again after another use's time")
	_seep(p, 600)
	_check(Pool.left(g) == 6, "never past full")
	_check(absf(_carried() - 10.0) < 0.01, "it takes nothing you carry")
	# Elsewhere: twice as slow.
	m.tower = _tower_of("blade", false)
	g["charge"] = 0
	_seep(p, int(per * secs))
	_check(Pool.left(g) == 0 and absf(Pool.regen_share(g) - 0.5) < 0.02, "in a tower of another essence, half as quick (%.2f of a use)" % Pool.regen_share(g))
	_seep(p, int(per * secs))
	_check(Pool.left(g) == 1, "...a use back after %d s" % int(per * secs * float(Pool.REGEN["other"])))
	m.run_essence = {}
	_check(m.profile.crystals == crystals0, "it makes no crystals")
	# A wild tower: a little quicker.
	if Wild.enabled():
		var plain := Pool.regen_seconds(m, g)
		m.profile.record["beasts_by"] = {m.tower: 1}
		_check(Pool.regen_seconds(m, g) < plain, "a wild tower seeps a little quicker (%.1f s an essence, not %.1f)" % [Pool.regen_seconds(m, g), plain])
		m.profile.record["beasts_by"] = {}
	# Not on the train, in the arena or the practice room.
	g["charge"] = 0
	g.erase("regen")
	m.on_train = true
	_seep(p, 120)
	_check(Pool.regen_share(g) == 0.0 and Pool.left(g) == 0 and not Pool.regenerating(m, g), "nothing seeps on the train")
	m.on_train = had_train
	for place in ["arena", "practice"]:
		var obj = m.get(place)
		if obj == null or not is_instance_valid(obj):
			continue
		var was_on: bool = obj.on
		obj.on = true
		_seep(p, 120)
		_check(Pool.regen_share(g) == 0.0 and Pool.left(g) == 0, "nothing seeps in the %s" % place)
		obj.on = was_on
	# The climber's own tick refills it (player.gd).
	m.tower = _tower_of("blade", true)
	p._tick_timers(6.0)
	_check(absf(float(g.get("regen", 0.0)) - 6.0 / secs) < 0.01, "the climber's tick lets the tower seep in (%.2f essence)" % float(g.get("regen", 0.0)))
	# Off-hand pieces and wearables too; a charm has nothing to refill.
	p.take_gear(G.make("ember_dirk"))
	var dirk: Dictionary = p.gear["offhand"]
	dirk["charge"] = 0
	_check(Pool.regenerating(m, dirk), "a spent off-hand piece refills too")
	p.take_gear(G.make("lodestone"))
	_check(not Pool.regenerating(m, p.gear["charm"]), "a charm has no pool to refill")
	p.take_gear(G.make("iron_helm", "fine", ["well"]))
	p.gear["helm"]["charge"] = 1
	_check(Pool.regenerating(m, p.gear["helm"]), "and a worn helm below full")
	# The bars, the cards and the hover say so.
	var b = D.Batch.new()
	Pool.bar_into(b, Rect2(0, 0, 30, 3), g, true)
	var lit = D.Batch.new()
	Pool.bar_into(lit, Rect2(0, 0, 30, 3), G.make("sword", "fine", ["edges"]))
	_check(b.pts.size() > lit.pts.size(), "its bar shows the use seeping back (a faint fill and a pulse)")
	var lines: Array = G.trait_lines(g).map(func(l): return String(l[0]))
	var tname := String(Towers.TOWERS[_tower_of("blade", true)]["name"]).replace("The ", "the ")
	_check(lines.any(func(l): return l.begins_with("Refills slowly from the tower") and l.contains(tname)), "an enchanted weapon's card: refills slowly from the tower, faster in %s %s" % [tname, lines])
	_check(C.charge_lines(dirk).any(func(l): return String(l).begins_with("Refills slowly from the tower")), "an off-hand piece's card says it too")
	var wand := G.make("cinder_wand")
	wand["charge"] = 2
	_check(O.card_lines(wand).any(func(l): return String(l[0]).begins_with("Refills slowly from the tower")), "a wand's card says it too")
	await t._frames(3)
	var tip: Array = m.hud.tips.filter(func(x): return x[2] is Array and x[2].any(func(l): return String(l).begins_with("Refilling from the tower")))
	_check(tip.size() == 1, "the HUD's weapon slot says it's refilling, on hover")
	var slot = load("res://scripts/menu.gd").Slot.new()
	slot.kind = "gear"
	slot.rec = g
	slot.set_meta("slot", "pack:0")
	var help: String = Help.explain(m.menu, slot)
	slot.free()
	_check(help.contains("refills slowly in a tower") and help.contains("marks'"), "hover help on its slot names its sources: %s" % help)
	_check(Entity.TIPS.has("item_pool_regen") and String(Talk.DIALOGUE["how_item_pool"]["lines"][1]).contains("refills itself"), "the Entity explains the refill, and Items and their essence? says so")
	m.tower = had_tower
	m.profile.record = had_record
	m.run_essence = {}
	await t._frames(1)


# --- the wearables' powers -------------------------------------------------------------------

func _wear_powers() -> void:
	var m = _main()
	var p = await _fresh_player()
	var e = await t._dummy(p.global_position + Vector2(30, 0))
	e.set_physics_process(false)
	# Stone skin: a hard blow halved, a use spent, then a wait.
	p.take_gear(G.make("iron_helm", "fine", ["vigor"]))
	var helm: Dictionary = p.gear["helm"]
	var big: float = p.max_health() * 0.5
	var ctx: Dictionary = Pool.wear_moment(p, "hard_blow", {"dmg": big, "source": e})
	_check(absf(float(ctx["dmg"]) - big * 0.5) < 0.01 and Pool.left(helm) == Pool.cap(helm) - 1 and Pool.wear_wait(p, "stone_skin") > 0.0, "stone skin halves a hard blow, spends a use and waits")
	ctx = Pool.wear_moment(p, "hard_blow", {"dmg": big, "source": e})
	_check(absf(float(ctx["dmg"]) - big) < 0.01 and Pool.left(helm) == Pool.cap(helm) - 1, "...not again while it waits")
	p.wear_cd = {}
	ctx = Pool.wear_moment(p, "hard_blow", {"dmg": 2.0, "source": e})
	_check(absf(float(ctx["dmg"]) - 2.0) < 0.01 and Pool.left(helm) == Pool.cap(helm) - 1, "a light blow doesn't wake it")
	Pool.regen_tick(m, p, float(Pool.WEAR_FX["stone_skin"]["cd"]) + 0.1)
	_check(Pool.wear_wait(p, "stone_skin") == 0.0, "its wait runs down with the climber's tick")
	# Through a real blow.
	p.wear_cd = {}
	var hp0: float = p.hp
	p.receive_attack(big, e)
	var took: float = hp0 - p.hp
	p.hp = p.max_health()
	p.hurt_t = 0.0
	p.gear["helm"] = {}
	p.refresh_gear()
	hp0 = p.hp
	p.receive_attack(big, e)
	var took_plain: float = hp0 - p.hp
	_check(took > 0.0 and took < took_plain * 0.6, "a real hard blow is softened by the helm (%.1f, not %.1f)" % [took, took_plain])
	p.hp = p.max_health()
	p.hurt_t = 0.0
	# Iron brace: no knockback, the striker takes some back.
	p.take_gear(G.make("chain", "fine", ["breath"]))
	p.knock = Vector2.ZERO
	var ehp: float = e.hp
	p.receive_attack(8.0, e)
	_check(p.knock == Vector2.ZERO and e.hp < ehp and Pool.left(p.gear["armor"]) == Pool.cap(p.gear["armor"]) - 1, "iron brace: no knockback, and the striker up close takes %d" % int(ehp - e.hp))
	p.hurt_t = 0.0
	p.hp = p.max_health()
	p.gear["armor"] = {}
	p.refresh_gear()
	# Ember skin: the close striker catches fire.
	p.take_gear(G.make("leather_gloves", "fine", ["embers"]))
	e.burn_t = 0.0
	p.receive_attack(5.0, e)
	_check(e.burn_t > 0.0 and Pool.left(p.gear["gloves"]) == Pool.cap(p.gear["gloves"]) - 1, "ember skin: a foe that strikes you up close catches fire")
	p.hurt_t = 0.0
	p.gear["gloves"] = {}
	p.refresh_gear()
	# Healing ripple: struck while low.
	p.take_gear(G.make("tide_locket"))
	p.hp = p.max_health()
	p.receive_attack(3.0, e)
	_check(p.heal_left == 0.0 and Pool.left(p.gear["amulet"]) == Pool.cap(p.gear["amulet"]), "a healing ripple waits while you're healthy")
	p.hurt_t = 0.0
	p.hp = p.max_health() * 0.25
	p.receive_attack(3.0, e)
	_check(p.heal_left > 0.0 and Pool.left(p.gear["amulet"]) == Pool.cap(p.gear["amulet"]) - 1, "...struck while low, it heals you (%.0f coming)" % p.heal_left)
	p.hurt_t = 0.0
	p.heal_left = 0.0
	p.hp = p.max_health()
	p.gear["amulet"] = {}
	p.refresh_gear()
	# Roll gust: foes round you shoved back as you roll.
	p.take_gear(G.make("soft_boots", "fine", ["wind"]))
	ehp = e.hp
	p.roll_cd = 0.0
	p.attack_cd = 0.0
	p.sta = p.max_sta
	p._try_roll(Vector2.LEFT)
	_check(e.hp < ehp and Pool.left(p.gear["boots"]) == Pool.cap(p.gear["boots"]) - 1, "roll gust: a roll shoves the foes round you")
	p.roll_t = 0.0
	p.iframes = 0.0
	p.global_position = Vector2(500, 400)
	p.gear["boots"] = {}
	p.refresh_gear()
	# Blade ring: a parry cuts the foes round you; two rings fire it once, from the fuller.
	p.take_gear(G.make("garnet_ring"), "ring1")
	p.take_gear(G.make("garnet_ring"), "ring2")
	p.gear["ring1"]["charge"] = 1
	ehp = e.hp
	p._on_parry(e, false)
	_check(e.hp < ehp and Pool.left(p.gear["ring2"]) == Pool.cap(p.gear["ring2"]) - 1 and Pool.left(p.gear["ring1"]) == 1, "blade ring: a parry cuts the foes round you, once, from the fuller ring")
	# Dry: it draws on your marks of its kind, and the stair adds no depth for it.
	p.wear_cd = {}
	p.gear["ring1"]["charge"] = 0
	p.gear["ring2"]["charge"] = 0
	var b = _mark("hand", "covenant", 20.0)
	ehp = e.hp
	p._on_parry(e, false)
	_check(e.hp < ehp and absf(b.essence - (20.0 - Pool.per_use(p.gear["ring1"]))) < 0.01 and MarkUse.used(m.profile, "hand") == 0.0, "dry rings draw a use from your blade mark (not counted as its use)")
	p.wear_cd = {}
	b.essence = 0.0
	ehp = e.hp
	p._on_parry(e, false)
	_check(absf(e.hp - ehp) < 0.01, "with neither, the power waits")
	p.gear["ring1"] = {}
	p.gear["ring2"] = {}
	p.refresh_gear()
	if is_instance_valid(e):
		e.queue_free()
	p.hurt_t = 0.0
	p.hp = p.max_health()
	await t._frames(1)


# --- the mark reader (the Well-Glass charm) ---------------------------------------------------

func _reader() -> void:
	var m = _main()
	var p = await _fresh_player()
	var prof = m.profile
	var had_wear: Dictionary = prof.wear.duplicate(true)
	_mark("hand", "covenant", 10.0)
	var lo := float(ProfileScript.STEP_XP[1])
	var hi := float(ProfileScript.STEP_XP[2])
	prof.bonds["hand"]["xp"] = lo + (hi - lo) * 0.66
	prof.wear["helm"] = {}
	prof.wear["amulet"] = {}
	prof.wear["charm"] = {}
	_check(C.read_words(m, "hand") == "" and C.reader(m).is_empty(), "no reader worn: no numbers for a mark")
	p.take_gear(G.make("iron_helm", "fine", ["well"]))
	p.take_gear(G.make("tide_locket"))
	_check(C.reader(m).is_empty() and C.read_words(m, "hand") == "", "a water helm or amulet no longer reads marks (the reader is a charm now)")
	p.take_gear(G.make("lodestone"))
	_check(C.reader(m).is_empty(), "another charm doesn't read marks")
	p.take_gear(G.make("well_glass"))
	var words := C.read_words(m, "hand")
	_check(not C.reader(m).is_empty() and words.contains("two thirds") and words.contains("step 3") and words.contains("66%") and words.contains("Well-Glass"), "the Well-Glass reads your marks: %s" % words)
	_check(C.read_words(m, "hand", true).contains("66%") and C.read_words(m, "hand", true).contains("step 3"), "...and briefly, for a small card: %s" % C.read_words(m, "hand", true))
	_check(G.trait_lines(p.gear["charm"]).any(func(l): return String(l[0]).contains("Reads your marks")), "its card says it reads your marks")
	# The climber screen shows it (the marks' card draws it: no error with it worn).
	m.menu.open("climber")
	await t._frames(3)
	m.menu.close()
	await t._frames(1)
	# The stair's reasons.
	prof.bonds["hand"].erase("used")
	MarkUse.note_use(prof, "hand", 2.0)
	var s1: Dictionary = MarkUse.settle(prof, {"blade": 60.0})
	_check(s1["why"].any(func(l): return String(l).contains("barely cast")), "the stair says a barely cast mark grew little %s" % [s1["why"]])
	MarkUse.note_use(prof, "hand", 30.0)
	var s2: Dictionary = MarkUse.settle(prof, {"fire": 200.0})
	_check(s2["why"].any(func(l): return String(l).contains("another kind")), "...or that it was paid mostly in another kind %s" % [s2["why"]])
	MarkUse.note_use(prof, "hand", 30.0)
	var s3: Dictionary = MarkUse.settle(prof, {"blade": 5.0})
	_check(s3["why"].any(func(l): return String(l).contains("couldn't pay")), "...or that the bank couldn't pay all its use %s" % [s3["why"]])
	p.gear["charm"] = {}
	_check(C.reader(m).is_empty() and C.read_words(m, "hand") == "", "taken off, the marks go quiet again")
	prof.wear = had_wear
	await t._frames(1)


# --- the bench, heirlooms, a new climb, old saves --------------------------------------------

func _bench_and_heirloom() -> void:
	var m = _main()
	var prof = m.profile
	var had_wear: Dictionary = prof.wear.duplicate(true)
	var had_heir: Dictionary = prof.heirlooms.duplicate(true)
	var full := G.make("sword", "fine", ["edges"])
	prof.wear["melee"] = full
	_check(not ("wear:melee" in Bench.charm_refs(prof)), "a full enchanted weapon doesn't crowd the bench's Charms counter")
	var spent := G.make("sword", "fine", ["edges"])
	spent["charge"] = 2
	prof.wear["melee"] = spent
	_check("wear:melee" in Bench.charm_refs(prof) and Bench.refill_cost(spent) == {"blade": 12}, "a spent one is listed there: refilled with 12 blade crystals (%s)" % [Bench.refill_cost(spent)])
	prof.add_crystal("blade", 20.0)
	_check(Bench.refill(prof, "wear:melee") == "" and Pool.left(prof.wear["melee"]) == 6, "...and the bench refills it")
	var helm := G.make("iron_helm", "fine", ["well"])
	prof.wear["helm"] = helm
	_check(not ("wear:helm" in Bench.charm_refs(prof)), "a full enchanted helm isn't listed")
	helm["charge"] = 0
	_check("wear:helm" in Bench.charm_refs(prof) and Bench.refill_cost(helm).has("water"), "a spent one is, refilled with water crystals (%s)" % [Bench.refill_cost(helm)])
	# An heirloom's pool follows the climb's, and a new climb doesn't refill it.
	prof.heirlooms["melee"] = G.make("sword", "fine", ["edges"])
	var p = m.player
	p.gear["melee"] = G.heirloom_copy(prof.heirlooms["melee"])
	p.weapon = "sword"
	Pool.draw(m, p.gear["melee"])
	_check(Pool.left(prof.heirlooms["melee"]) == 5, "an heirloom's use is kept on the heirloom")
	_check(Pool.left(G.heirloom_copy(prof.heirlooms["melee"])) == 5, "...so the next climb starts with it as it was, not full")
	prof.wear = had_wear
	prof.heirlooms = had_heir
	prof.save()


func _old_saves() -> void:
	var old := G.rec({"base": "sword", "rarity": "fine", "traits": ["edges"], "rank": 0})
	_check(Pool.left(old) == Pool.cap(old) and Pool.cap(old) == 6, "an old save's enchanted weapon (no pool noted) starts full")
	_check(Pool.left(G.rec("revolver;fine;0;embers")) == 12, "...and so does one saved as a code")
	var old_helm := G.rec({"base": "iron_helm", "rarity": "fine", "traits": ["well"], "rank": 0})
	_check(Pool.left(old_helm) == Pool.cap(old_helm) and Pool.cap(old_helm) > 0 and Pool.left(G.rec("garnet_ring")) == Pool.cap(G.make("garnet_ring")), "an old save's enchanted helm and ring start full")
	var kept := G.make("sword", "fine", ["edges"])
	kept["charge"] = 2
	_check(int(G.rec(kept).get("charge", -1)) == 2, "a weapon's pool is kept on its record")
	var kh := G.make("iron_helm", "fine", ["well"])
	kh["charge"] = 1
	_check(int(G.rec(kh).get("charge", -1)) == 1, "a wearable's pool is kept on its record too")
	_check(not G.rec(G.make("sword")).has("charge"), "a plain weapon keeps no pool")


# --- bars, touch, words ----------------------------------------------------------------------

func _bars() -> void:
	var m = _main()
	var g := G.make("sword", "fine", ["edges"])
	g["charge"] = 3
	var b = D.Batch.new()
	Pool.bar_into(b, Rect2(0, 0, 30, 3), g)
	_check(not b.pts.is_empty() and Pool.share(g) == 0.5 and Pool.bar_color(g) == G.Essence.color("blade"), "its bar is drawn flat, half full, in its essence's colour")
	var none = D.Batch.new()
	Pool.bar_into(none, Rect2(0, 0, 30, 3), G.make("sword"))
	_check(none.pts.is_empty(), "a plain piece has no bar")
	# The HUD's weapon slot.
	var p = await _fresh_player()
	p.take_gear(g)
	p._equip("sword")
	await t._frames(3)
	var tip: Array = m.hud.tips.filter(func(x): return x[2] is Array and x[2].any(func(l): return String(l).begins_with("Its own essence")))
	_check(tip.size() == 1 and String(tip[0][1]) == G.display(p.weapon), "the HUD's weapon slot shows its pool (and says so on hover)")
	var slot = load("res://scripts/menu.gd").Slot.new()
	slot.kind = "gear"
	slot.rec = g
	slot.set_meta("slot", "pack:0")
	var help: String = Help.explain(m.menu, slot)
	slot.free()  # (only its tags are read: never shown)
	_check(help.contains("Its own essence"), "hover help on a slot with a pool tells of it: %s" % help)


func _touch() -> void:
	var m = _main()
	var p = await _fresh_player()
	m.touch._set_active(true)
	m.touch._layout()
	_check(not m.touch.buttons.any(func(b): return b["id"] == "offhand"), "a plain sword, no wand: no Off-hand button on the phone")
	p.take_gear(G.make("sword", "fine", ["edges"]))
	p._equip("sword")
	m.touch._layout()
	_check(m.touch.buttons.any(func(b): return b["id"] == "offhand") and "offhand" in m.touch.HOLD_TAP, "an enchanted weapon in hand: the Off-hand button shows (hold it to power)")
	m.touch._set_active(false)
	await t._frames(1)


func _words() -> void:
	var tips := ["item_pool", "item_pool_empty", "item_power", "item_pool_regen", "wear_power", "mark_reader"]
	for id in tips:
		_check(Entity.TIPS.has(id) and String(Entity.TIPS[id].get("tip", "")) != "" and String(Entity.TIPS[id].get("more", "")) != "", "the Entity explains it: %s" % id)
	_check(Talk.DIALOGUE.has("how_item_pool") and String(Talk.DIALOGUE["how_item_pool"]["ask"]) == "Items and their essence?" and "how_item_pool" in Talk.DIALOGUE["how"]["choices"],
		"\"Items and their essence?\" under How do things work here?")
	_check(" ".join(Talk.DIALOGUE["how_item_pool"]["lines"]).contains("your marks") and " ".join(Talk.DIALOGUE["how_item_pool"]["lines"]).contains("reads your marks"), "...it names the marks as the second source, and the reader")
	_check(["feed_item", "feed_charm", "feed_offhand"].all(func(k): return Help.HELP.has(k)) and Entity.KEYS.has("power"), "hover help for the filter buttons, and the power's keys")
	var tables: Array = []
	for sec in Registry.SECTIONS:
		tables.append_array(sec.get("tables", []))
	_check(["item_pool/TEXT", "item_pool/EDGE", "item_pool/WEAPON", "item_pool/POWER", "item_pool/REGEN", "item_pool/WEAR", "item_pool/WEAR_FX", "charms/READ_WORDS", "mark_use/WHY", "mark_use/READ"].all(func(x): return tables.has(x)), "the pools' tables are in the Data editor")
	var words: Array = []
	words.append_array(Pool.TEXT.values())
	for k in Pool.EDGE:
		words.append_array([Pool.EDGE[k]["name"], Pool.EDGE[k]["desc"]])
	for k in Pool.WEAR_FX:
		words.append_array([Pool.WEAR_FX[k]["name"], Pool.WEAR_FX[k]["desc"]])
	for row in C.READ_WORDS:
		words.append(row[1])
	words.append_array(MarkUse.WHY.values())
	for id in tips:
		words.append_array([Entity.TIPS[id]["tip"], Entity.TIPS[id]["more"]])
	words.append_array(Talk.DIALOGUE["how_item_pool"]["lines"])
	words.append_array([Help.HELP["feed_item"], C.TEXT["charge_empty"], O.TEXT["pool_refill"], O.TEXT["no_pool"]])
	var bad: Array = []
	for w in words:
		for b in BANNED:
			if String(w).to_lower().contains(b):
				bad.append(String(w).left(40))
		if String(w).contains("Healing Draught"):
			bad.append(String(w).left(40))
	_check(bad.is_empty(), "no banned words in the pools' words %s" % [bad])
	var intro := String(NewStart.INTRO[4][1])
	_check(intro.contains("the conductor's nod") and not intro.contains("whether you remember"), "the intro: the conductor's nod, pictured")
