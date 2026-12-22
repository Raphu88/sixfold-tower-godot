extends RefCounted
## The new opening's rooms under the Noble's court (storyboard scenes 6 and
## 7: scenes/opening/*.tscn read by scene_rooms.gd, played by opening_run.gd
## and opening_floor.gd, tried from Dev tools): the editor scenes become a
## chain of seven rooms; the HUD is hidden until the dressing room's door;
## the mirror, the armory and the statue open their panels with Use (keys and
## the phone's Use button); the armory gives two Healing and two Stamina
## Vials, sells for the purse and puts back for all of it; the statue takes
## and returns pours; the HUD hall frames health, stamina and the belt in
## turn and its log knocks you back; a missed jump puts you back unhurt; the
## gallery gives no stamina back; the spikes, the mist (poison, the
## Antivenom on its shelf, a vial from the belt), the fire making you whole,
## the shrine's two boosts on the climber screen. Then the combat trial (a
## slow partner's glints, parries, a riposte, a backstab at the post, two
## archers, three at once, the marked guard stopping a fall) and the
## tournament (the crafter's wand on the poured part, its three powers, its
## slow refill, the wheel, the arena laid in the yard's place, a bout lost
## and tried again, three bouts, the Grace); nothing is kept after, the wand
## handed back.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const SceneRooms := preload("res://scripts/opening/scene_rooms.gd")
const Run := preload("res://scripts/opening/opening_run.gd")
const Pages := preload("res://scripts/opening/opening_pages.gd")
const Kinds := preload("res://scripts/opening/kit/kinds.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Items := preload("res://scripts/items/items.gd")
const LentWand := preload("res://scripts/opening/lent_wand.gd")
const Bonds := preload("res://scripts/growth/bonds.gd")

var t


func run(smoke) -> void:
	t = smoke
	print("under_court: the new opening's dressing room, gauntlet, combat trial and tournament")
	_scenes()
	await t._fresh_main()
	var main = t.main
	main.touch._set_active(false)
	main.pad._set_active(false)
	for e in main.enemies():
		e.queue_free()
	await _play(main)
	main.menu.close()
	t.paused = false
	await t._frames(2)


func _phys(n := 2) -> void:
	for i in n:
		await t.physics_frame


func _put(main, at: Vector2) -> void:
	var p = main.player
	p.global_position = at
	p.last_safe = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()


## The scenes as rooms: every part's room is there, every spot in its room.
func _scenes() -> void:
	var rooms: Array = SceneRooms.chain()
	var ids: Array = rooms.map(func(r): return String(r["id"]))
	t._check(ids == ["dressing", "hud_hall", "pit_run", "gallery", "spike_beat", "mist", "rest", "ring", "yard"], "the editor scenes read as nine rooms in order: %s" % [ids])
	var all_there := true
	for d in Run.O_PARTS:
		all_there = all_there and ids.has(String(d["room"]))
	t._check(all_there, "every part of the run has its room in the scenes")
	var starts := 0
	for r in rooms:
		starts += String("".join(r["map"])).count("S")
	t._check(starts == 1, "one start in the whole chain (the dressing room's doorway)")
	var d: Dictionary = rooms[0]
	t._check(d["spots"].has("mirror") and d["spots"].has("armory") and d["spots"].has("statue"), "the dressing room has its mirror, armory and statue")
	var items_ok := true
	for row in Run.STOCK:
		var id := String(row["id"])
		items_ok = items_ok and (Items.ITEMS.has(id) or Gear.is_piece(id) or Gear.wearable(id))
	t._check(items_ok, "everything the armory sells exists")
	for k in Kinds.SPOT_ORDER:
		t._check(Kinds.SPOTS.has(k) and Kinds.spot_kind(Kinds.spot_char(k)) == k, "spot kind %s has its own letter" % k)


func _thing(fl, kind: String) -> Vector2:
	var th: Dictionary = fl.thing(kind)
	return th.get("pos", Vector2.ZERO)


func _use_at(main, kind: String) -> void:
	var fl = main.arena.tut.floor
	_put(main, _thing(fl, kind) + Vector2(0, 40))
	await _phys(2)
	t._check(main.use_here == kind, "%s: standing at it, Use is offered (%s)" % [kind, main.use_here])
	fl.use()
	await t._frames(2)


func _play(main) -> void:
	var menu = main.menu
	var arena = main.arena
	main.await_tower()
	main.open_train()
	await t._frames(2)
	menu.dev_page._try_opening()
	await t._frames(3)
	var tut = arena.tut
	t._check(arena.on and tut != null and tut.has_method("buy") and bool(arena.ev.get("opening", false)), "Dev tools' Try the new opening starts its run")
	if tut == null or not tut.has_method("buy"):
		return
	var fl = tut.floor
	var p = main.player
	p.iframes = 999.0
	t._check(fl != null and fl.rooms.size() == 9 and main.door_view.list.size() == 8, "...nine rooms in a chain, eight doors")
	t._check(not main.hud.visible and p.items.is_empty() and tut.purse == Run.PURSE_TRY, "...the HUD hidden, an empty belt, the purse full (%d)" % tut.purse)
	# The mirror: the look.
	await _use_at(main, "mirror")
	t._check(menu.is_open() and menu.page == "appearance", "mirror: Use opens the look (%s)" % menu.page)
	main.touch._set_active(true)
	await t._frames(1)
	t._check(main.use_here != "", "...the phone shows a Use button there")
	main.touch._set_active(false)
	menu.close()
	await _phys(3)
	t._check(tut.i == 1, "mirror: closed, on to the armory")
	# The armory.
	await _use_at(main, "armory")
	t._check(menu.page == "armory" and p.item_count("draught") == 2 and p.item_count("stamina") == 2, "armory: its shop opens, two Healing and two Stamina Vials given")
	var row: Dictionary = Run.STOCK.filter(func(r): return String(r["id"]) == "dagger")[0]
	var purse0: int = tut.purse
	Pages._buy(menu, row)
	await t._frames(1)
	t._check(tut.purse == purse0 - int(row["price"]) and p.gear_id("melee") == "dagger", "armory: Buy puts the dagger on and spends its price")
	Pages._put_back(menu, "dagger")
	await t._frames(1)
	t._check(tut.purse == purse0 and p.gear_id("melee") != "dagger", "armory: Put back returns it for all of it")
	Pages._buy(menu, Run.STOCK.filter(func(r): return String(r["id"]) == "draught")[0])
	t._check(p.item_count("draught") == 3, "armory: a vial bought goes on the belt")
	var all_buy: Array = t._all_buttons(menu.box).filter(func(b): return b.has_meta("shop"))
	t._check(all_buy.size() == Run.STOCK.size(), "armory: a Buy button for each piece of stock")
	t._check(t._all_buttons(menu.box).any(func(b): return b.has_meta("back")), "armory: a Close button (a phone's way out)")
	menu.close()
	await _phys(3)
	t._check(tut.i == 2, "armory: closed, on to the statue")
	# The statue.
	await _use_at(main, "statue")
	t._check(menu.page == "statue", "statue: its panel opens")
	var purse1: int = tut.purse
	Pages._pour(menu, "hand", false)
	Pages._pour(menu, "hand", false)
	Pages._pour(menu, "legs", false)
	Pages._pour(menu, "legs", true)
	t._check(tut.purse == purse1 - 2 * Run.POUR and int(tut.invested.get("hand", 0)) == 2 * Run.POUR and tut.lead_invested() == "hand", "statue: pours spend, a take-back returns (hand %d)" % int(tut.invested.get("hand", 0)))
	var close_b: Array = t._all_buttons(menu.box).filter(func(b): return b.has_meta("back"))
	t._check(close_b.size() == 1, "statue: a Close button (a phone's way out)")
	if not close_b.is_empty():
		close_b[0].pressed.emit()  # (pressed like a tap)
		await t._frames(1)
	t._check(menu.page == "", "statue: Close shuts the panel")
	menu.close()
	await _phys(3)
	t._check(tut.i == 3, "statue: closed, on to the door")
	# The door: the HUD shows.
	var dr: Rect2 = fl.rooms[0]["rect"]
	_put(main, Vector2(dr.end.x - 40.0, dr.get_center().y))
	await _phys(3)
	t._check(main.hud.visible and tut.i == 4, "the door: the HUD shows for the first time, the way opens")
	# The HUD hall.
	var hr: Rect2 = fl.rooms[1]["rect"]
	_put(main, Vector2(hr.position.x + 90.0, hr.get_center().y))
	await _phys(4)
	t._check(main.hud.spot == "health", "HUD hall: health framed first (%s)" % main.hud.spot)
	await _phys(2)
	main.hud.queue_redraw()
	await t._frames(2)
	t._check(main.hud.spot_rects.has("health") and main.hud.spot_rects.has("belt"), "HUD hall: the frame knows where health and the belt are")
	tut.hud_t = 5.0
	await _phys(2)
	t._check(main.hud.spot == "stamina", "...then stamina")
	tut.hud_t = 100.0
	await _phys(2)
	t._check(main.hud.spot == "", "...then the frame goes")
	var lg: Dictionary = fl.logs[0]
	p.iframes = 0.0
	var hp0: float = p.hp
	_put(main, Vector2(lg["pos"].x, float(lg["y"])))
	await _phys(2)
	t._check(p.hp < hp0 and absf(p.global_position.x - lg["pos"].x) > 20.0, "HUD hall: the log knocks you back and costs a little health")
	p.iframes = 999.0
	_put(main, Vector2(hr.end.x - 30.0, hr.position.y + 20.0))
	await _phys(3)
	t._check(tut.i == 5, "HUD hall: past the log, on to the pits")
	# The pits: a fall puts you back unhurt.
	var pit: Rect2 = fl.rooms[2]["bands"][0]["rect"]
	_put(main, Vector2(pit.position.x - 30.0, pit.get_center().y))
	await _phys(2)
	var hp1: float = p.hp
	p.global_position = pit.get_center()
	p.last_safe = Vector2(pit.position.x - 40.0, pit.get_center().y)
	await _phys(3)
	t._check(p.global_position.x < pit.position.x and is_equal_approx(p.hp, hp1), "pit run: fallen in, back where you jumped, unhurt")
	for k in 3:
		var pr: Rect2 = fl.rooms[2]["bands"][k]["rect"]
		_put(main, Vector2(pr.position.x - 4.0, pr.get_center().y))
		await _phys()
		p.jump_vel = Vector2(p.WALK, 0)
		p.jump_t = p.JUMP_TIME
		p.jump_total = p.JUMP_TIME
		await t._until(func(): return p.jump_t <= 0.0, 2.0)
		await _phys(2)
		if p.global_position.x < pr.end.x:
			_put(main, Vector2(pr.end.x + 10.0, pr.get_center().y))  # (the wide one wants a run-up: the part still needs the jump seen)
			await _phys(2)
	t._check(tut.i >= 7, "pit run: jumped (at part %d)" % tut.i)
	if tut.i < 8:
		for k in 3:
			fl.bands["2:%d" % k]["crossed"] = true
		await _phys(3)
	# The gallery: no stamina comes back.
	var gr: Rect2 = fl.rooms[3]["rect"]
	_put(main, Vector2(gr.position.x + 70.0, gr.get_center().y))
	await _phys(3)
	p.sta = 20.0
	await _phys(20)
	t._check(p.sta <= 20.5, "gallery: stamina doesn't come back in here (%.1f)" % p.sta)
	for k in 5:
		var ln: Rect2 = fl.rooms[3]["bands"][k]["rect"]
		_put(main, Vector2(ln.position.x - 40.0, ln.get_center().y))
		await t._until(func(): return fl.lane_state(3, k) == "fire", 3.0)
		_put(main, ln.get_center())
		p.roll_t = 0.2
		await _phys()
		_put(main, Vector2(ln.end.x + 20.0, ln.get_center().y))
		p.roll_t = 0.0
		await _phys(2)
	t._check(tut.i == 10, "gallery: rolled through all five, on to the spikes (%d)" % tut.i)
	# The spikes.
	for k in 3:
		var sb: Rect2 = fl.rooms[4]["bands"][k]["rect"]
		for at in [Vector2(sb.position.x - 20.0, sb.get_center().y), sb.get_center(), Vector2(sb.end.x + 20.0, sb.get_center().y)]:
			_put(main, at)
			await _phys()
	await _phys(2)
	t._check(tut.i == 11, "spike beat: crossed, on to the mist (%d)" % tut.i)
	# The mist: poison, the shelf, a vial.
	var mr: Rect2 = fl.rooms[5]["rect"]
	_put(main, Vector2(mr.position.x + 70.0, mr.get_center().y))
	await _phys(3)
	var mist: Rect2 = fl.mist_rect()
	t._check(fl.mist_on and mist.has_area(), "mist: it rises as you walk in")
	for at in [Vector2(mist.position.x - 20.0, mist.get_center().y), mist.get_center(), Vector2(mist.end.x + 20.0, mist.get_center().y)]:
		_put(main, at)
		await _phys(2)
	t._check(p.poison_t > 0.0 and tut.i == 12, "mist: crossed, and it poisoned you")
	await _use_at(main, "antidote")
	t._check(p.item_count("antidote") == 1, "mist: the shelf puts an Antivenom on your belt")
	p.item_sel = "antidote"
	p.use_item()
	await _phys(3)
	t._check(p.poison_t <= 0.0 and tut.i == 13, "mist: drunk, the poison's gone (part %d)" % tut.i)
	p.ring_open = true
	await _phys(2)
	p.ring_open = false
	p.hp = p.max_health() * 0.5
	p.item_sel = "draught"
	p.use_item()
	await _phys(3)
	t._check(tut.i == 14, "mist: a vial from the belt (the wheel opened first), on to the rest room")
	# The rest room: the fire, then the shrine.
	var fire := _thing(fl, "fire")
	_put(main, fire + Vector2(0, 40))
	p.hp = p.max_health() * 0.5
	await t._until(func(): return tut.i == 15, 8.0)
	t._check(tut.i == 15 and p.hp >= p.max_health() - 1.0, "rest room: by the fire you're made whole")
	await _use_at(main, "shrine")
	t._check(p.buff_left("shrine_might") > 0.0 and p.buff_left("shrine_breath") > 0.0, "shrine: its two boosts are on you")
	t._check(menu.page == "climber", "shrine: the climber screen opens (%s)" % menu.page)
	var words := "".join(t._all_labels(menu.box).map(func(l): return String(l.text))) if t.has_method("_all_labels") else ""
	if words != "":
		t._check(words.contains("Shrine's Might"), "...and lists them under Working on you")
	var chips: Array = tut.chips()
	t._check(chips.size() == 2, "...two boost chips on the HUD")
	menu.close()
	await _phys(3)
	t._check(not arena.done and tut.i == 16, "shrine: closed, on to the combat trial (part %d)" % tut.i)
	await _trial(main, tut, fl)
	await _tournament(main, tut)
	await t._until(func(): return not arena.on, 10.0)
	await t._frames(3)
	t._check(not arena.on and main.hud.visible and p.buff_left("shrine_might") <= 0.0 and main.use_here == "", "afterwards: the HUD back, the boosts gone, nothing to use")
	t._check(not Bonds.BONDS.has(LentWand.ID) and Bonds.BONDS.size() == 18 and not p.bonds.values().any(func(b): return String(b.id) == LentWand.ID), "afterwards: the wand is handed back (18 marks, none lent)")


## The combat trial: the partner's rounds, the archers, the crowd, the
## marked guard.
func _trial(main, tut, fl) -> void:
	var p = main.player
	var ring: Rect2 = fl.rooms[7]["rect"]
	_put(main, Vector2(ring.position.x + 70.0, ring.get_center().y))
	await _phys(4)
	var foes: Array = tut.foes()
	t._check(foes.size() == 1 and String(foes[0].kind) == "knight" and is_equal_approx(float(foes[0].wind_k), 1.8), "trial: the sparring partner steps up, its wind-ups slow")
	p.close_dodges += 3
	await _phys(3)
	t._check(tut.i == 17, "trial: three glinting blows rolled through, on to parrying")
	main.arena.parries += 2
	await _phys(3)
	t._check(tut.i == 18, "trial: two parries, on to the riposte")
	foes = tut.foes()
	if not foes.is_empty():
		var e = foes[0]
		_put(main, e.global_position + Vector2(-40, 0))
		e.stun = 1.0
		p._strike(e, 4.0, Vector2.RIGHT, 40.0, false)
	await _phys(3)
	t._check(int(p.ripostes) >= 1 and tut.i == 19, "trial: a blow on the stunned partner is a riposte (part %d)" % tut.i)
	await _phys(4)
	foes = tut.foes()
	var post: Vector2 = fl.things_of("post", 7)[0]["pos"] if not fl.things_of("post", 7).is_empty() else Vector2.ZERO
	t._check(not foes.is_empty() and not foes[0].is_physics_processing() and foes[0].face.dot((post - foes[0].global_position).normalized()) > 0.9, "trial: the partner stands at the post, swinging at it")
	if not foes.is_empty():
		var e2 = foes[0]
		_put(main, e2.global_position + Vector2(-36, 0))
		p._strike(e2, 4.0, Vector2.RIGHT, 40.0, false)
	await _phys(3)
	t._check(int(p.backstabs) >= 1 and tut.i == 20, "trial: struck from behind, a backstab (part %d)" % tut.i)
	await _phys(4)
	foes = tut.foes()
	t._check(foes.size() == 2 and foes.all(func(e): return String(e.kind) == "archer"), "trial: two archers")
	p.blocked += 2
	main.arena.parries += 1
	await _phys(3)
	t._check(tut.i == 21, "trial: shots blocked or parried back, on to the crowd")
	await _phys(4)
	foes = tut.foes()
	t._check(foes.size() == 3 and foes.any(func(e): return String(e.kind) == "shellback"), "trial: three at once, the shellback among them")
	var spots: Array = foes.map(func(e): return e.global_position)
	t._check(spots[0].distance_to(spots[1]) > 30.0 and spots[1].distance_to(spots[2]) > 30.0, "trial: each of the three on its own spot")
	for e in foes:
		e.queue_free()
		e.remove_from_group("enemies")
	main.foes_changed()
	await _phys(4)
	t._check(tut.i == 22, "trial: the three felled (none comes back), on to the marked guard (part %d)" % tut.i)
	var g = tut.guard_body
	t._check(g != null and is_instance_valid(g) and String(g.rival_name) == String(Run.GUARD["name"]) and g.bond_ids().has("stormcaller"), "trial: the marked guard steps in, marked")
	tut.spare()
	await _phys(3)
	t._check(tut.i == 23 and not tut.scroll_won and tut.guard_body == null, "trial: fallen to the guard, the arms-master stops it, no scroll")
	tut.scroll_won = true
	t._check(tut.done_line().contains("scroll"), "trial: lasting it would earn the scroll, said at the end")
	tut.scroll_won = false


## The crafter's yard (the wand, casting, the wheel), then the arena's bouts.
func _tournament(main, tut) -> void:
	var p = main.player
	var fl = tut.floor
	var yard: Rect2 = fl.rooms[8]["rect"]
	_put(main, Vector2(yard.position.x + 60.0, yard.get_center().y))
	await _phys(3)
	await _use_at(main, "crafter")
	var w = p.bonds.get("hand")
	t._check(w != null and String(w.id) == LentWand.ID and Bonds.BONDS.has(LentWand.ID), "yard: the crafter lends the wand, on the part you poured most into")
	if w == null:
		return
	var names: Array = w.spells().map(func(sp): return String(sp["name"]))
	t._check(names == ["Burst", "Bolt", "Ward"] and is_equal_approx(w.essence, w.capacity()), "yard: three powers, its pool full (%s)" % [names])
	t._check(tut.i == 24, "yard: lent, on to casting")
	for k in 2:
		p._try_cast("hand")
		await t._until(func(): return p.cast_t <= 0.0, 2.0)
		await _phys(2)
		p.attack_cd = 0.0
		await t._frames(10)
	t._check(tut.i == 25 and w.essence < w.capacity(), "yard: two casts, essence spent (part %d)" % tut.i)
	var e0: float = w.essence
	await _phys(30)
	t._check(w.essence > e0, "yard: the wand refills slowly")
	for sel in [2, 1]:
		w.select(sel)
		p._try_cast("hand")
		await t._until(func(): return p.cast_t <= 0.0, 2.0)
		await _phys(3)
		await t._frames(10)
	t._check(p.barrier_hp > 0.0 or p.barrier_max > 0.0, "yard: the Ward raised a shell")
	await _phys(3)
	t._check(tut.ring != null and tut.floor == null and tut.i == 26, "yard: another power cast, the gate opens on the arena (part %d)" % tut.i)
	t._check(main.arena.ev.get("opening_at", "") == "arena", "...the floor laid again as the arena")
	await t._until(func(): return tut.bout_bodies.size() == 2, 4.0)
	t._check(tut.bout_bodies.size() == 2, "bout 1: two rivals step up at once")
	tut.spare()
	await _phys(2)
	t._check(tut.i == 26 and tut.bout_tries == 1 and tut.bout_bodies.is_empty(), "bout 1: fallen, you try the bout again")
	for k in 3:
		await t._until(func(): return tut.bout_bodies.size() == Run.O_BOUTS[k]["who"].size(), 4.0)
		t._check(tut.bout_bodies.size() == (Run.O_BOUTS[k]["who"] as Array).size(), "bout %d: its rivals step up" % (k + 1))
		if k == 2 and not tut.bout_bodies.is_empty():
			t._check(String(tut.bout_bodies[0].rival_name) == String(Run.GUARD["name"]), "bout 3: the marked guard again")
		for b in tut.bout_bodies:
			b.queue_free()
		await _phys(4)
	t._check(main.arena.done, "the third bout won: the run is done")
	t._check(tut.done_line().contains("Grace"), "the Noble grants the Grace (%s)" % tut.done_line())
