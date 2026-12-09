extends RefCounted
## Charms (charms.gd): utility items, worn in the one charm slot and never
## used up. Twelve, by sixes, across the six essences and three rarities;
## none carries a pool, a charge or a combat number. Each does its use while
## worn and stops when taken off: the Lodestone Needle points to the stair,
## the Hunter's Tally counts the floor, the Well-Glass reads marks (and an
## Unbound's Nodes), the Assayer's Scales weigh essence exactly (a mark's
## pool and use, the next stair's split, matching the real pour, an item's
## pool), the Watcher's Eye shows foes' health, the Dowsing Pendulum feels
## for secret walls, the Seer's Lens sees into chests (what it shows is what
## the chest gives), the Cartographer's Slate charts the floor, the Seeker's
## Thread finds the Summit Blade; the charms of room (an extra belt kind, an
## extra pack space, a safe pocket kept on a fall); crafted by a Rune
## Artist, sold by the outfitter, found in towers; old saves (the old
## combat charms, the Wardbreaker consumable, the Ember Charm amulet) load
## as the charms that took their place; the Entity explains them; no
## banned words.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const G := preload("res://scripts/items/gear.gd")
const C := preload("res://scripts/items/charms.gd")
const Train := preload("res://scripts/train/train.gd")
const Bench := preload("res://scripts/train/bench.gd")
const Items := preload("res://scripts/items/items.gd")
const Lost := preload("res://scripts/climb/lost.gd")
const D := preload("res://scripts/draw/draw_util.gd")
const TestRun := preload("res://scripts/core/test_run.gd")
const Registry := preload("res://scripts/core/data_registry.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Pool := preload("res://scripts/items/item_pool.gd")
const U := preload("res://scripts/growth/unbound.gd")
const ProfileScript := preload("res://scripts/core/profile.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
## What a charm may still add to the climber's numbers: room, never a fight.
const ROOM_KEYS := ["pack", "belt", "safe_pocket"]

var t


func run(smoke) -> void:
	t = smoke
	print("charms")
	await t._fresh_main()
	_data()
	await _no_combat()
	await _needle_and_tally()
	await _reader()
	await _assay()
	await _foes_and_seek()
	await _dowse_lens_map()
	await _special_slots()
	await _safe_pocket()
	await _where_from()
	_old_saves()
	await _cards_and_words()


func _main():
	return t.main


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## A fresh climber in the tower, bonded, charmless.
func _fresh_player():
	var m = _main()
	var p = m.player
	p.gear = G.start_gear()
	p.pack = []
	p.refresh_gear()
	p.dead = false
	p.hp = p.max_health()
	return p


func _wear(p, id: String) -> void:
	if id == "":
		p.gear["charm"] = {}
		p.refresh_gear()
	else:
		p.take_gear(G.make(id))


func _data() -> void:
	var all: Array = C.all()
	_check(all.size() == 12, "twelve charms, by sixes (%d)" % all.size())
	var kinds := {}
	var rar := {}
	var ok := true
	var bad: Array = []
	for id in all:
		var d: Dictionary = G.PIECES[id]
		var r := G.natural_rarity(id)
		rar[r] = true
		if r == "common":
			ok = ok and String(d.get("kind", "")) == "" and not G.enchanted(G.make(id))
		else:
			ok = ok and String(d.get("kind", "")) != "" and G.enchanted(G.make(id))
			kinds[d["kind"]] = true
		ok = ok and int(d.get("drop_weight", 0)) == 0 and d.has("desc") and d.has("name") and C.CRAFT.has(id) and Train.BASE_PRICE.has(id)
		ok = ok and not G.wears(G.make(id))
		var fx: Dictionary = G.effects(G.make(id))
		var room: bool = fx.keys().any(func(k): return k in ROOM_KEYS)
		if fx.keys().any(func(k): return not (k in ROOM_KEYS)):
			bad.append(id + ": a combat number " + str(fx.keys()))
		if C.use_of(id) == "" and not room:
			bad.append(id + ": does nothing")
		if Pool.has_pool(G.make(id)) or C.charge_id(G.make(id)) != "" or d.has("charge") or d.has("power"):
			bad.append(id + ": a pool or charge")
	_check(ok, "every charm: Common ones ordinary, Fine and Rare enchanted in their essence; never a plain drop; a craft cost and a price; never wears")
	_check(bad.is_empty(), "every charm has a use (or gives room), and none carries a combat number, a pool or a charge (%s)" % [bad])
	_check(kinds.size() == 6, "charms across all six essences (%s)" % [kinds.keys()])
	_check(rar.has("common") and rar.has("fine") and rar.has("rare"), "Common, Fine and Rare charms")
	_check(C.USES.size() == 9 and C.USES.values().all(func(u): return String(u.get("name", "")) != "" and String(u.get("line", "")) != "" and Entity.TIPS.has(String(u.get("tip", "")))),
		"each use has a name, a card line and the Entity's moment")
	var used := {}
	for id in all:
		if C.use_of(id) != "":
			used[C.use_of(id)] = int(used.get(C.use_of(id), 0)) + 1
	_check(used.size() == C.USES.size() and used.values().all(func(n): return n == 1), "each use belongs to exactly one charm (%s)" % [used])
	_check(G.heirloom_slot("lodestone") == "charm" and G.gear_slot_for("charm") == "charm" and "charm" in Train.WEAR_SLOTS and "charm" in G.SLOTS, "a charm slot to wear, keep as an heirloom and choose in the Loadout")
	_check(C.CHARGES.keys().all(func(k): return G.PIECE_ORDER.any(func(id): return G.slot_of(id) == "offhand" and String(G.PIECES[id].get("charge", "")) == k)),
		"the charges left are all off-hand pieces'")
	# The Data editor knows the tables.
	var tables: Array = []
	for sec in Registry.SECTIONS:
		tables.append_array(sec.get("tables", []))
	_check(tables.has("charms/USES") and tables.has("charms/READ_WORDS") and tables.has("charms/TEXT") and tables.has("charms/CRAFT") and tables.has("charms/SHOP") and tables.has("charms/LOOT") and tables.has("gear/BAG")
		and not tables.has("charms/AURA") and not tables.has("item_pool/READ_WORDS"), "the charm and bag tables are in the Data editor (the uses and the reader's words; no auras)")
	# No banned word in the tables.
	var words: Array = [JSON.stringify(C.USES), JSON.stringify(C.READ_WORDS), JSON.stringify(C.TEXT), JSON.stringify(Entity.TIPS.get("charm", {})), JSON.stringify(Entity.TIPS.get("bag_heavy", {})),
		JSON.stringify(Talk.DIALOGUE.get("how_charms", {})), JSON.stringify(Talk.DIALOGUE.get("how_bags", {})), JSON.stringify(G.BAG)]
	for u in C.USES.values():
		words.append(JSON.stringify(Entity.TIPS.get(String(u["tip"]), {})))
	for id in all + ["satchel", "pack", "great_pack"]:
		words.append(JSON.stringify(G.PIECES[id]))
	var hits: Array = []
	for w in words:
		for b in BANNED:
			if b in String(w).to_lower():
				hits.append(b)
	_check(hits.is_empty(), "no banned words in the charm and bag tables (%s)" % [hits])
	# Every charm drawn in code, at every size.
	var empty: Array = []
	for id in all:
		for s in [10.5, 18.0, 40.0]:
			var b = D.Batch.new()
			G.icon_into(b, G.make(id), Vector2.ZERO, s, G.color(id))
			if b.pts.is_empty():
				empty.append("%s@%s" % [id, s])
	_check(empty.is_empty(), "every charm has its own icon (%s)" % [empty])
	# The consumable is gone from every table.
	_check(not Items.ITEMS.has("wardbreaker") and not ("wardbreaker" in Items.ORDER) and not Bench.BREW.has("wardbreaker") and not ("wardbreaker" in Train.supplies()),
		"the Wardbreaker is off the belt, the shelf and the bench's brews")


## Wearing any charm leaves the climber's fighting numbers as they were.
func _no_combat() -> void:
	var p = _fresh_player()
	var sta0: float = p.max_sta
	var hp0: float = p.max_health()
	var fx0: Dictionary = p.gear_fx.duplicate(true)
	var changed: Array = []
	for id in C.all():
		_wear(p, id)
		var fx: Dictionary = p.gear_fx.duplicate(true)
		for k in ROOM_KEYS:
			fx.erase(k)
		if fx != fx0 or not is_equal_approx(p.max_sta, sta0) or not is_equal_approx(p.max_health(), hp0):
			changed.append(id)
	_check(changed.is_empty(), "no charm changes stamina, health or any fighting number (%s)" % [changed])
	_wear(p, "")
	await t._frames(1)


func _needle_and_tally() -> void:
	var m = _main()
	var p = _fresh_player()
	var had_layout: bool = m.layout_on
	var had_stair: Vector2 = m.stair_pos
	m.layout_on = true
	m.stair_pos = p.global_position + Vector2(600, 0)
	_check(C.needle(m, p) == Vector2.ZERO, "no Lodestone Needle: no needle")
	_wear(p, "lodestone")
	var dir: Vector2 = C.needle(m, p)
	_check(dir.distance_to(Vector2.RIGHT) < 0.01, "the Lodestone Needle points to the stair (%s)" % [dir])
	m.stair_pos = p.global_position + Vector2(0, -400)
	_check(C.needle(m, p).distance_to(Vector2.UP) < 0.01, "...wherever it is")
	m.stair_pos = p.global_position + Vector2(C.use_num("stair", "hide", 150.0) * 0.5, 0)
	_check(C.needle(m, p) == Vector2.ZERO, "...and sleeps once the stair is close")
	m.in_camp = true
	m.stair_pos = p.global_position + Vector2(600, 0)
	_check(C.needle(m, p) == Vector2.ZERO, "...and at a camp")
	m.in_camp = false
	p.queue_redraw()
	await t._frames(2)  # (drawn over the climber: no error)
	m.stair_pos = had_stair
	# The Hunter's Tally.
	_wear(p, "")
	_check(C.chips(m).is_empty(), "no Tally worn: no count at the top")
	_wear(p, "hunters_tally")
	var n: Dictionary = C.tally(m)
	var chips: Array = C.chips(m)
	_check(int(n["foes"]) == m.enemies().size() and chips.size() == 1 and String(chips[0]["id"]) == "tally", "the Hunter's Tally counts the creatures standing (%d) and the chests shut (%d)" % [n["foes"], n["chests"]])
	var foe = await t._spawn("slime", p.global_position + Vector2(400, 0))
	_check(int(C.tally(m)["foes"]) == int(n["foes"]) + 1, "...one more foe, one more on the count")
	t._slay(foe)
	await t._frames(2)
	_check(int(C.tally(m)["foes"]) == int(n["foes"]), "...slain, one fewer")
	var shut := 0
	for c in m.room_rewards.chests:
		if not c["open"] and not c["taken"]:
			shut += 1
	_check(int(C.tally(m)["chests"]) == shut, "...and the shut chests (%d)" % shut)
	m.hud.queue_redraw()
	await t._frames(2)
	_wear(p, "")
	m.layout_on = had_layout


func _reader() -> void:
	var m = _main()
	var p = _fresh_player()
	var prof = m.profile
	var had_bonds: Dictionary = prof.bonds.duplicate(true)
	var had_unbound: Dictionary = U.state(prof).duplicate(true)
	# A marked climber: numbers only with the Well-Glass.
	prof.add_bond("hand", "covenant", false)
	var lo := float(ProfileScript.STEP_XP[1])
	var hi := float(ProfileScript.STEP_XP[2])
	prof.bonds["hand"]["xp"] = lo + (hi - lo) * 0.5
	m._give_bonds()
	_check(C.read_words(m, "hand") == "" and C.assay_depth(m, "hand") == "", "a marked climber without the charms sees no numbers for a mark")
	_wear(p, "well_glass")
	var w := C.read_words(m, "hand")
	_check(w.contains("halfway") and w.contains("50%") and w.contains("step 3"), "the Well-Glass: how near the mark's next step is (%s)" % w)
	m.menu.open("climber")
	await t._frames(3)
	m.menu.close()
	await t._frames(1)
	# The Unbound: each Node's share of the way to its next level.
	prof.bonds = {}
	U.state(prof)["on"] = true
	U.set_size(prof, "hand", 42.0)
	var lv: int = U.level(prof, "hand")
	var lo2 := float(U.LEVELS[lv - 1])
	var hi2 := float(U.LEVELS[lv])
	var share := int(floor((42.0 - lo2) / (hi2 - lo2) * 100.0))
	var nw := C.read_node(m, "hand")
	_check(nw == C.TEXT["read_node"] % [share, lv + 1], "for the Unbound it reads a Node: %s" % nw)
	_wear(p, "")
	_check(C.read_node(m, "hand") == "", "...and not without it")
	_wear(p, "well_glass")
	m.menu.open("climber")
	await t._frames(3)
	m.menu.close()
	await t._frames(1)
	_wear(p, "")
	prof.bonds = had_bonds
	var st: Dictionary = U.state(prof)
	st.clear()
	st.merge(had_unbound, true)
	m._give_bonds()


func _assay() -> void:
	var m = _main()
	var p = _fresh_player()
	var prof = m.profile
	m.dev.grant_test_bonds()
	m.run_essence = {"fire": 100.0, "air": 37.0}
	_check(C.forecast_text(m) == "" and C.assay_pool(m, p.bonds.values()[0]) == "", "no Scales: no exact amounts")
	_wear(p, "assayers_scales")
	var part: String = p.bonds.keys()[0]
	var bd = p.bonds[part]
	bd.essence = 7.0
	var pl := C.assay_pool(m, bd)
	_check(pl.contains("7 of %d" % int(round(bd.capacity()))), "the Assayer's Scales: a mark's pool exactly (%s)" % pl)
	_check(C.assay_used(m, part) != "" and C.assay_depth(m, part) != "", "...its use since the stair and its depth")
	var f: Dictionary = C.forecast(m)
	var text := C.forecast_text(m)
	_check(text != "" and text.contains("137"), "...and the next stair's forecast in the pause menu (%s)" % text)
	m.menu.open("pause")
	await t._frames(3)
	m.menu.close()
	await t._frames(1)
	# The forecast matches what the stair really pours.
	var real: Dictionary = prof.pour(m.run_essence.duplicate(), {}, Train.condense_share())
	_check(absf(float(f["total"]) - float(real["total"])) < 0.01 and absf(float(f["crystals"]) - float(real["crystals"])) < 0.01
		and absf(float(f["marks"]) - float(real["marks"])) < 0.01 and absf(float(f["body"]) - (float(real["total"]) - float(real["crystals"]) - float(real["marks"]))) < 0.01,
		"...exactly what the stair pours: %d carried, %d body, %d marks, %d crystals (the pour: %d, %d, %d)" % [f["total"], f["body"], f["marks"], f["crystals"], real["total"], real["marks"], real["crystals"]])
	# An item's pool, exactly.
	var sword := G.make("sword", "fine", ["edges"])
	sword["charge"] = 2
	var il: Array = C.assay_item(m, sword)
	var per := Pool.per_use(sword)
	_check(not il.is_empty() and String(il[0]).contains("%d of %d" % [2 * per, Pool.cap(sword) * per]), "...and an item's pool in essence (%s)" % [il])
	_check(C.assay_item(m, G.make("lodestone")).is_empty(), "...a charm has none to weigh")
	_wear(p, "")
	_check(C.assay_item(m, sword).is_empty(), "taken off, the amounts go quiet")
	m.run_essence = {}


func _foes_and_seek() -> void:
	var m = _main()
	var p = _fresh_player()
	var foe = await t._spawn("slime", p.global_position + Vector2(300, 0))
	_check(not foe._watched(), "without the Watcher's Eye a foe isn't watched")
	_wear(p, "watchers_eye")
	_check(foe._watched(), "the Watcher's Eye: its health (in numbers) and states show")
	foe.queue_redraw()
	await t._frames(2)  # (drawn with its numbers: no error)
	if is_instance_valid(foe):
		foe.queue_free()
	_wear(p, "")
	var sb = m.summit_blades
	var near := float(sb.RULES["near"])
	_check(is_equal_approx(sb.reach("near"), near), "a Summit Blade shows within %d" % int(near))
	_wear(p, "seekers_thread")
	_check(is_equal_approx(sb.reach("near"), near * C.use_num("seek", "mult", 3.0)) and is_equal_approx(sb.reach("glint"), float(sb.RULES["glint"]) * C.use_num("seek", "mult", 3.0)),
		"the Seeker's Thread: it (and its glint) shows from three times as far")
	_wear(p, "")
	await t._frames(1)


func _dowse_lens_map() -> void:
	var m = _main()
	m.first_climb = false
	m._start_floor(4)  # (a floor of rooms: secret walls, chests, a map)
	await t._frames(3)
	var p = _fresh_player()
	# The Dowsing Pendulum: a secret wall's outline from twice as far.
	var keen := float(m.wings.SECRET["keen_near"])
	var cell: float = m.Floors.CELL
	var tile := Vector2i(((p.global_position - m.room.position) / cell + Vector2(keen * 1.5 / cell, 0)).floor())
	var s := {"open": false, "mouth": [tile]}
	_check(not m.wings.keen_outlined(s), "a secret wall farther than keen eyes reach isn't outlined")
	_wear(p, "dowsing_pendulum")
	_check(m.wings.keen_outlined(s), "the Dowsing Pendulum outlines it from twice as far")
	var said: Array = C.on_floor(m)
	_check(m.layout_on and said.size() == 1, "...and says on arriving whether the floor hides one (%s)" % [said])
	_wear(p, "")
	# The Seer's Lens: what a chest holds, and what it shows is what it gives.
	var rr = m.room_rewards
	var chest := {"pos": p.global_position + Vector2(80, 0), "room": 0, "rich": false, "open": false, "taken": false, "mimic": false}
	var mimic := {"pos": p.global_position + Vector2(-80, 0), "room": 0, "rich": false, "open": false, "taken": false, "mimic": true}
	rr.chests.append(chest)
	rr.chests.append(mimic)
	rr._lens(p)
	_wear(p, "seers_lens")
	rr._lens(p)
	_check(bool(chest.get("lensed", false)) and chest.has("holds") and bool(mimic.get("lensed", false)) and not mimic.has("holds"), "the Seer's Lens looks into a chest near you, and shows a mimic for what it is")
	var shown: Dictionary = chest["holds"].duplicate()
	var before := Pool.carried(m)
	rr._take_chest(chest)
	_check(chest["holds"] == shown and Pool.carried(m) > before, "...and the chest gives what it showed (%s)" % [shown])
	rr.chests.erase(chest)
	rr.chests.erase(mimic)
	_wear(p, "")
	m.run_essence = {}
	# The Cartographer's Slate: the whole floor on the map.
	var FM = load("res://scripts/ui/floor_map.gd")
	var fm = FM.new()
	fm.main = m
	fm.portals = m.portals
	var fog = m.fog
	var had_seen: PackedByteArray = fog.seen.duplicate() if fog != null else PackedByteArray()
	var fogged: bool = fog != null and fog.grid != Vector2i.ZERO and fog.seen.size() > 0
	if fogged:
		fog.seen.fill(0)  # (a floor not walked yet)
	fm._learn()
	_check(fm._charted_by == "" and fm._faint.is_empty() and (not fogged or (fm._tiles.is_empty() and not fm._stair_seen())), "no Slate: the map knows only what you've seen")
	_wear(p, "cartographers_slate")
	fm._learn()
	_check(fm._charted_by != "" and fm._stair_seen() and (not fogged or (fm._tiles.is_empty() and fm._faint.size() > 50)),
		"the Cartographer's Slate charts the floor: the stair, and the unseen floor faint (%d charted)" % fm._faint.size())
	if fogged:
		fog.seen = had_seen
	fm.free()
	_wear(p, "")


func _special_slots() -> void:
	var p = _fresh_player()
	var kinds0: int = p.belt_kinds()
	p.take_gear(G.make("belt_hook"))
	_check(p.belt_kinds() == kinds0 + 1, "a Belt Hook: one more kind of item on the belt (%d)" % p.belt_kinds())
	var size0 := int(G.BAG["none"])
	p.take_gear(G.make("pocket_clasp"))
	_check(p.pack_size() == size0 + 1 and p.belt_kinds() == kinds0, "a Pocket Clasp: one more pack space (%d), and the hook's gone" % p.pack_size())
	p.take_gear(G.make("satchel"))
	_check(p.pack_size() == 5, "...on top of a bag (a Satchel 4 + 1 = %d)" % p.pack_size())
	p.gear["charm"] = {}
	p.gear["backpack"] = {}
	p.refresh_gear()


func _safe_pocket() -> void:
	var m = _main()
	var prof = m.profile
	var p = _fresh_player()
	prof.pack = []
	prof.wear = {}
	prof.heirlooms = {}
	m.first_climb = false
	p.take_gear(G.make("keepers_purse"))
	p.take_gear(G.make("satchel"))
	_check(p.pack_size() == 5 and C.safe_pocket(p), "a Keeper's Purse: one more pack space and a safe pocket")
	p.pack = [G.make("longbow", "rare", ["hunt", "edges"]), G.make("axe"), G.make("plate")]
	var lost0: int = prof.lost.size()
	m.weapon_loss_chance = 0.0
	p.hurt_t = 0.0
	p.iframes = 0.0
	p.parry_t = 0.0
	p.receive_attack(9999.0, null, true)
	_check(p.dead, "a fall...")
	_check(prof.pack.size() == 1 and G.base_id(prof.pack[0]) == "longbow" and G.rarity(prof.pack[0]) == "rare", "...the safe pocket's piece comes home to the train (%s)" % [prof.pack.map(func(g): return G.base_id(g))])
	_check(G.base_id(prof.wear.get("charm", {})) == "keepers_purse", "...and so does the purse")
	_check(prof.lost.size() - lost0 == 2 and not prof.lost.any(func(e): return G.base_id(e["rec"]) == "longbow"), "...while the rest of the pack is lost (%d)" % (prof.lost.size() - lost0))
	m.weapon_loss_chance = Lost.WEAPON_CHANCE
	prof.pack = []
	prof.wear = {}
	await t._fresh_main()


func _where_from() -> void:
	var m = _main()
	var prof = m.profile
	prof.crystals = []
	prof.chest = []
	# Crafted at the bench: by the workshop's Rune Artist for a climber
	# without the mark (materials + premium), by a Rune Artist for the materials.
	prof.bonds = {}
	var mats := int(C.CRAFT["well_glass"]["water"])
	var with_fee := int(Bench.craft_cost("well_glass", prof)["water"])
	_check(Bench.craft(prof, "well_glass").begins_with("!") and prof.chest.is_empty(), "a charm takes its crystals")
	prof.add_crystal("water", 100.0)
	_check(with_fee > mats and Bench.craft(prof, "well_glass") == "chest" and int(prof.crystal_total("water")) == 100 - with_fee,
		"without the mark the Rune Artist crafts it for you: %d materials + a premium (%d in all)" % [mats, with_fee])
	prof.chest = []
	prof.crystals = []
	prof.add_bond("brow", "rune_artist", false)
	_check(Bench.craft(prof, "well_glass").begins_with("!"), "...given the essence")
	prof.add_crystal("water", 100.0)
	_check(Bench.craft(prof, "well_glass") == "chest" and prof.chest.size() == 1 and G.base_id(prof.chest[0]) == "well_glass" and int(prof.crystal_total("water")) == 100 - mats,
		"a Rune Artist crafts a Well-Glass into the stash, for its crystals alone")
	_check(Bench.COUNTERS.any(func(c): return c[0] == "charm"), "the bench has a Charms counter, open to anyone")
	_check(C.LOCKED.size() == 6 and C.LOCKED.all(func(id): return C.CRAFT.has(id) and C.all().has(id)), "six charm recipes are learned (rank or contract)")
	# The outfitter sells them.
	var rack: Array = Train.roll_outfit(prof)
	var charms: Array = rack.filter(func(g): return C.is_charm(g))
	_check(charms.size() == int(C.SHOP["rack"]) and charms.all(func(g): return G.rarity_rank(G.rarity(g)) <= G.rarity_rank("fine")), "the outfitter's rail holds %d charm(s), Common or Fine" % charms.size())
	prof.store = {"outfit": rack.map(func(g): return G.code(g)), "today": ""}
	var at := -1
	for i in rack.size():
		if C.is_charm(rack[i]):
			at = i
	var kind := C.kind(rack[at]) if at >= 0 else "stone"
	prof.add_crystal(kind if kind != "" else "stone", 200.0)
	for k in ["air", "water", "iron", "fire", "stone", "blade"]:
		prof.add_crystal(k, 60.0)
	var n0: int = prof.chest.size()
	_check(at >= 0 and Train.buy_gear(prof, m.player, at, "chest") == "" and prof.chest.size() == n0 + 1 and C.is_charm(prof.chest.back()), "...and you can buy one")
	# Found in towers: a vault, a secret room, a rare drop.
	for i in 20:
		var c := C.roll(4)
		if not C.is_charm(c) or G.rarity(c) == "storied":
			_check(false, "a found charm is a charm, never Storied (%s)" % [c])
			break
	await t._fresh_main()
	m = _main()
	m.dev.grant_test_bonds()
	m.first_climb = false
	m.wings.charm_odds = 1.0
	var V = load("res://scripts/items/vessel.gd")
	var force: float = V.vault_force
	V.vault_force = 0.0  # (no vessel in the way)
	var vault: Array = m.wings.vault_choices(false)
	V.vault_force = force
	_check(String(vault[2]).begins_with("gear:") and C.is_charm(String(vault[2]).substr(5)), "a vault may hold a charm (%s)" % vault[2])
	var hidden: Array = m.wings.hidden_crystals()
	_check(hidden.size() == 4 and C.is_charm(String(hidden[3]).substr(5)), "...and a secret room's crystals")
	m.wings.charm_odds = 0.0
	m.gear_drop_chance = 0.0
	m.charm_drop_chance = 1.0
	var foe = await t._spawn("slime", m.player.global_position + Vector2(300, 0))
	var drops0: int = m.gear_drops.size()
	t._slay(foe)
	await t._frames(2)
	_check(m.gear_drops.size() == drops0 + 1 and C.is_charm(m.gear_drops.back()["rec"]), "...and now and then a slain monster leaves one")
	m.charm_drop_chance = 0.0
	m.gear_drop_chance = G.DROP_CHANCE
	# Charms come home like worn gear.
	var p = m.player
	p.take_gear(G.make("assayers_scales"))
	m.profile.wear = {}
	m.loot.bring_worn_home()
	_check(G.base_id(m.profile.wear.get("charm", {})) == "assayers_scales", "a charm you wear comes home with you (a recall or a summit)")
	m.profile.wear = {}


func _old_saves() -> void:
	# Every old charm maps to one of the twelve, so nothing a climber had is lost.
	var unmapped: Array = []
	for old in G.OLD_CHARMS:
		var to := String(G.OLD_CHARMS[old])
		if not C.all().has(to) or G.PIECES.has(old):
			unmapped.append(old)
	_check(G.OLD_CHARMS.size() == 15 and unmapped.is_empty(), "every old charm becomes one of the twelve (%s)" % [unmapped])
	var gale := G.rec({"base": "gale_charm", "rarity": "rare", "traits": [], "charge": 1})
	_check(G.base_id(gale) == "cartographers_slate" and not gale.has("charge"), "an old record (a Gale Charm with a charge) loads as the Cartographer's Slate, no charge")
	_check(G.base_id(G.rec("lucky_knot")) == "lodestone" and G.base_id(G.rec("tide_shell;fine;0;;;")) == "well_glass" and G.base_id(G.rec("keepers_purse")) == "keepers_purse",
		"...in a plain id or a code too; a charm that stayed keeps its id")
	var path := TestRun.path("user://charms_test.cfg")
	var old := ConfigFile.new()
	old.set_value("profile", "regarded", true)
	old.set_value("profile", "heirlooms", {"amulet": "ember_charm"})
	old.set_value("train", "supplies", {"wardbreaker": 2, "draught": 1})
	old.set_value("train", "supply_paid", {"wardbreaker": [{"blade": 16}, {"blade": 10}], "draught": [{"stone": 3}]})
	old.set_value("train", "wear", {"amulet": {"base": "ember_charm", "rarity": "fine", "traits": []}})
	old.set_value("train", "chest", [{"base": "mending_bead", "rarity": "fine", "traits": [], "charge": 0}, {"base": "wardbreaker", "rarity": "fine", "traits": []}])
	old.save(path)
	var again = load("res://scripts/core/profile.gd").new()
	again.save_path = path
	again.load_save()
	_check(not again.supplies.has("wardbreaker") and int(again.supplies.get("draught", 0)) == 1 and int(again.crystal_total("blade")) == 26,
		"an old save's packed Wardbreaker consumables load as the crystals paid for them (%d Blade)" % int(again.crystal_total("blade")))
	_check(G.base_id(again.heirlooms.get("charm", {})) == "seers_lens" and not again.heirlooms.has("amulet"), "an old Ember Charm heirloom (an amulet then) is the Seer's Lens, the charm heirloom now")
	_check(G.base_id(again.wear.get("charm", {})) == "seers_lens" and not again.wear.has("amulet"), "...and one chosen to wear goes in the charm slot")
	var stash: Array = again.chest.map(func(g): return G.base_id(g))
	_check(stash == ["well_glass", "watchers_eye"], "old charms in the stash load as the new ones (%s)" % [stash])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _cards_and_words() -> void:
	var m = _main()
	_check(Entity.TIPS.has("charm") and Entity.TIPS.has("bag_heavy") and Entity.TIPS.has("mark_reader") and String(Entity.TIPS["mark_reader"]["more"]).contains("Well-Glass"),
		"the Entity's first-time moments: a charm, the Well-Glass reading marks, a big bag slowing you")
	var how: Array = Talk.DIALOGUE["how"]["choices"]
	_check(how.has("how_charms") and how.has("how_bags") and Talk.DIALOGUE.has("how_charms") and Talk.DIALOGUE.has("how_bags"), "\"How do charms work?\" and \"How do bags work?\" in the Entity's How do things work here?")
	var talk := " ".join(Talk.DIALOGUE["how_charms"]["lines"])
	_check(talk.contains("Well-Glass") and talk.contains("Assayer's Scales") and not talk.contains("charge"), "...it says what charms do now: %s" % talk.left(80))
	var all_words := JSON.stringify(Entity.TIPS) + JSON.stringify(Talk.DIALOGUE) + JSON.stringify(Help.HELP)
	_check(not all_words.contains("water helm or amulet") and not all_words.contains("A helm or amulet enchanted with water reads"), "no line still says a water helm or amulet reads your marks")
	for k in ["bench_tab:charm", "slot:bench:craft", "bench_do:craft"]:
		_check(Help.entry(k) != "", "the Entity explains %s" % k)
	_check(not String(Help.entry("bench_tab:charm")).contains("refill"), "...the Charms counter's help no longer offers refills")
	# The first time a charm is worn, the Entity explains it, and its use.
	var p = _fresh_player()
	var Guide = load("res://scripts/story/guide.gd")
	Engine.set_meta("sixfold_tips", true)
	Guide.forget()
	p.take_gear(G.make("hunters_tally"))
	var heard := func(id): return Guide.queue.any(func(q): return q.get("id", "") == id) or Guide.told(id) or Guide.known(id)
	_check(heard.call("charm") and heard.call("charm_tally"), "putting on a charm: the Entity explains charms and what this one does")
	Guide.queue.clear()
	Engine.remove_meta("sixfold_tips")
	_wear(p, "")
	# A charm's card says what it does, and that it's never used up.
	var lines: Array = G.trait_lines(G.make("well_glass")).map(func(l): return String(l[0]))
	_check(lines.any(func(l): return l.begins_with("Reads your marks")) and not lines.any(func(l): return l.begins_with("Charge")), "a charm's card shows its use, and no charge (%s)" % [lines])
	# The bench's Charms counter, on the train: crafting charms (an item's
	# pool is refilled only by the tower now: item_pool.gd).
	var prof = m.profile
	prof.add_bond("brow", "rune_artist", false)
	for k in ["air", "water", "iron", "fire", "stone", "blade"]:
		prof.add_crystal(k, 200.0)
	prof.wear = {"charm": G.make("well_glass"), "offhand": G.make("ember_dirk")}
	prof.wear["offhand"]["charge"] = 0
	prof.chest = []
	_check(not _has_fn(Bench, "charm_refs") and not _has_fn(Bench, "refill"), "the Charms counter lists no pools to refill: it crafts charms")
	m.await_tower()
	m.open_train()
	await t._frames(3)
	var menu = m.menu
	menu.train_car = "workshop"
	menu.train_bench = "charm"
	menu.inv_sel = "bench:craft:well_glass"
	menu.open("train")
	await t._frames(4)
	var shown: Array = menu.find_children("*", "Label", true, false).map(func(l): return String(l.text))
	_check(shown.any(func(s): return s.begins_with("Reads your marks")), "the craft card says what the charm does")
	var n0: int = prof.chest.size()
	var cb: Array = t._car_buttons("bench_do", "craft")
	if cb.size() == 1:
		cb[0].pressed.emit()
		await t._frames(2)
		await t._confirm(true)
		await t._frames(2)
	_check(prof.chest.size() == n0 + 1 and G.base_id(prof.chest.back()) == "well_glass", "...and Craft it makes a charm, into the stash")
	menu.close()
	await t._frames(2)
	prof.wear = {}
	prof.chest = []


## Does this script still have a function by this name? (A removed one
## must stay removed; untyped, so the check isn't made at parse time.)
func _has_fn(script, fn: String) -> bool:
	return script.has_method(fn)
