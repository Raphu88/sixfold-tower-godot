extends RefCounted
## Training and tournaments (training.gd, tournaments.gd, stations.gd,
## arena.gd, station_page.gd, engine_page.gd): the required start (a new
## climber arrives at their home station, the towers closed until the Noble's
## Grace: the engine's lever locked, depart refused); the first tournament,
## which is the training (three phases played in order, each in detail in
## tutorial.gd's test; no skipping before the Grace for a first-timer), run
## start to end: the Grace with its final, the rewards by rivals beaten,
## stars and feats, each once, a later run earning one missed; training's
## essence (a quarter of the usual, into the body only, what each part did kept
## toward the first mark; half, flowing naturally, for later training and
## tournaments); advanced training in tiers by title with fees in the essence
## that fits, mark training after the first mark (dummies, creatures, a
## sparring rival); the travelling Tournament Manager (rotation, the brackets
## only where they are, each location's layout, hazards, creatures and rivals,
## the shared minor reward and the location's own prize); the Entity's words
## for all of it (tips, "How does it work?", button help, hints); the pages
## at a phone's size. Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const Training := preload("res://scripts/tutorial/training.gd")
const Tournaments := preload("res://scripts/train/tournaments.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Travel := preload("res://scripts/train/travel.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Bonds := preload("res://scripts/growth/bonds.gd")
const Flow := preload("res://scripts/growth/essence_flow.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Registry := preload("res://scripts/core/data_registry.gd")
const ProfileScript := preload("res://scripts/core/profile.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Tutorial := preload("res://scripts/tutorial/tutorial.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("training: the Grace, basic training, the first tournament, advanced and mark training, the Tournament Manager")
	await t._fresh_main()
	var main = t.main
	main.touch._set_active(false)
	main.pad._set_active(false)
	for e in main.enemies():
		e.queue_free()
	await _gate(main)
	await _tournament(main)
	_rewards()
	_essence(main)
	await _advanced(main)
	await _manager(main)
	_entity(main)
	await _phone(main)
	main.menu.station_page.station = ""
	main.menu.close()
	t.paused = false
	main.on_train = false
	await t._frames(2)


func _station_buttons(menu, meta: String, val) -> Array:
	return t._all_buttons(menu.box).filter(func(b): return b.has_meta(meta) and b.get_meta(meta) == val)


func _wait_done(main, seconds := 8.0) -> void:
	await t._until(func(): return not main.arena.on, seconds)
	await t._frames(3)


func _fresh_profile():
	var p = ProfileScript.new()
	p.saving = false
	return p


# --- the required start ------------------------------------------------------------------------

## A new climber waits at their home station; the towers are closed until the Grace.
func _gate(main) -> void:
	var prof = main.profile
	var menu = main.menu
	prof.home = "kraken"
	prof.station = ""
	t._check(not Training.closed(prof) and not Training.lives_on_train(prof), "a climber not made with the new start isn't held back (old saves and tests climb as before)")
	Training.require(prof)
	main.await_tower()
	t._check(Training.closed(prof) and main.on_train and main.choosing_tower, "a new climber waits on the train at their station, the towers closed (training.gd)")
	main.open_train()
	menu.go_station(Travel.home(prof))
	await t._frames(3)
	t._check(menu.page == "station" and menu.station_page.station == "kraken" and menu.station_page.stop == "gym", "...at their home station, at the gym")
	var lessons: Array = _station_buttons(menu, "pick", "basics:basics")
	t._check(lessons.size() == 1 and _station_buttons(menu, "pick", "advanced:belt").is_empty(), "the gym shows basic training; the rest opens with the Grace")
	if not Tutorial.experienced():
		t._check(_station_buttons(menu, "station_do", "skip").is_empty() and t._all_labels(menu.box).any(func(l): return l.text == Tutorial.TEXT["no_skip"]), "...and it can't be skipped before the Grace")
		var words: Array = Tutorial.skip(prof)
		t._check(not Tutorial.passed(prof) and words == [Tutorial.TEXT["no_skip"]], "...not even by asking (tutorial.gd skip)")
	menu.leave_station()
	await t._frames(2)
	menu.train_car = "engine"
	menu.train_tower = "kraken"
	menu.open("train")
	await t._frames(3)
	var root: Node = menu.train_page.roots.get("engine", menu)
	var lock: Array = root.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("grace_lock"))
	var lever: Array = root.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("depart"))
	t._check(lock.size() == 1 and lever.is_empty(), "the engine's lever is locked until the Grace (%d locks, %d levers)" % [lock.size(), lever.size()])
	t._check(not Help.missing(lock[0]) if not lock.is_empty() else false, "...and the lock explains itself")
	main.depart("kraken")
	await t._frames(2)
	t._check(main.on_train and Training.closed(prof), "depart is refused without the Grace (main.gd)")
	t._check(not Tutorial.phase_open(prof, 1) and not Tutorial.phase_open(prof, 2) and main.arena.start(Stations.basics_event("kraken", 2)) != "", "the gauntlet and the final wait for the training")
	t._check(Stations.why_not(prof, "tourney", "novice") == Tournaments.TEXT["why_first"], "...and the Manager's brackets for the first tournament")


# --- the first tournament, start to end ---------------------------------------------------------

## Plays the phase that's running to its end (its parts done as the test
## wishes: creatures felled, casters and rivals made to yield, the bells
## solved; every blow on a rival comes from a dagger).
func _play_phase(main) -> void:
	var arena = main.arena
	var p = main.player
	for k in 80:
		var tut = arena.tut
		if tut == null or not arena.on or arena.done:
			break
		p.iframes = 999.0
		var d: Dictionary = tut.step()
		match String(d.get("kind", "")):
			"wave":
				var mobs: Array = tut.floor.mobs.filter(func(e): return is_instance_valid(e) and not e.dead) if tut.floor != null else []
				if mobs.is_empty():
					tut._part_done(p)
				for e in mobs:
					e.submerged = false  # (a lurker under the water can't be struck)
					e.take_hit(999999.0, Vector2.ZERO)
			"puzzle":
				if main.puzzle != null and String(main.puzzle.kind) != "":
					main.puzzle.solve()
			"bout":
				await t._until(func(): return tut.bout_body != null or arena.done, 4.0)
				var o = tut.bout_body
				if o != null and is_instance_valid(o) and not bool(o.standing):
					p.weapon = "dagger"
					for n in 6:
						main.on_hit.emit(o, 1.0, "blow")  # (blows with a dagger: the piece follows the weapon used most)
					o._yield()
			_:
				tut._part_done(p)
		await t._frames(3)
	await _wait_done(main)
	p.iframes = 0.0


## The whole tournament, phase by phase from the start the opening uses
## (tutorial.gd start_next): the training gives a quarter of the usual
## essence into the body (once), the final grants the Grace and every
## reward its result earns.
func _tournament(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var station := "kraken"
	t._check(Stations.LESSON_ORDER.size() == 6, "basic training's old six parts are kept as a record (%d)" % Stations.LESSON_ORDER.size())
	var dens0 := _density(prof)
	var chest0: int = prof.chest.size()
	var why: String = Tutorial.start_next(main, station)
	await t._frames(3)
	t._check(why == "" and arena.on and arena.tut != null and arena.tut.phase == 0, "start_next: the first tournament begins at phase 1 (the opening's way in)")
	main.intake.add_soak("legs", 3.0)  # (what the body did in here goes with the result)
	await _play_phase(main)
	t._check(Tutorial.phase_done(prof, 0) and Stations.LESSON_ORDER.all(func(id): return Stations.lesson_state(prof, id) == 1), "phase 1 done: the old basic parts marked done, and remembered")
	t._check(Tutorial.passed(prof) and Tutorial.phase_open(prof, 1) and not Tutorial.phase_open(prof, 2) and Training.closed(prof), "...the gauntlet opens; the towers stay closed")
	var gained := _density(prof) - dens0
	var want := Tutorial.STEP_ESSENCE * float(Tutorial.parts_of(0).filter(func(d): return d.has("essence")).size()) * float(Training.RATES["basics"]["rate"])
	t._check(absf(gained - want) < 0.5 and prof.bonds.is_empty(), "its steps gave a quarter of the usual essence, into the body (%.1f of %.1f)" % [gained, want])
	t._check(float(Training.state(prof)["soak"].get("legs", 0.0)) > 0.0 and float(prof.soak.get("legs", 0.0)) > 0.0, "...and what each body part did is kept toward the first mark")
	var dens1 := _density(prof)
	why = arena.start(Stations.basics_event(station, 0))
	await t._frames(3)
	await _play_phase(main)
	t._check(_density(prof) - dens1 < 0.5, "played again, the training pays no more essence (%.1f)" % (_density(prof) - dens1))
	why = Tutorial.start_next(main, station)
	await t._frames(3)
	t._check(why == "" and arena.tut != null and arena.tut.phase == 1, "start_next: then the gauntlet")
	await _play_phase(main)
	t._check(Tutorial.phase_done(prof, 1) and Tutorial.phase_open(prof, 2) and Training.closed(prof), "phase 2 done: the final opens; still no Grace")
	why = Tutorial.start_next(main, station)
	await t._frames(3)
	t._check(why == "" and arena.tut != null and arena.tut.phase == 2, "start_next: then the final")
	await _play_phase(main)
	t._check(Training.has_grace(prof) and not Training.closed(prof) and Training.first_done(prof) and int(Tutorial.state(prof)["beaten"]) == 3, "the final played: the Noble grants the Grace (all three beaten)")
	t._check(Tutorial.total_stars(prof) == 9, "a clean, quick run: three stars a phase (%d)" % Tutorial.total_stars(prof))
	t._check(Tutorial.feat_done(prof, "champion") and Tutorial.feat_done(prof, "flawless") and Tutorial.feat_done(prof, "untouched") and Tutorial.feat_done(prof, "first_try"), "...feats: champion, flawless, untouched, first try (%s)" % [Tutorial.state(prof)["feats"]])
	t._check(int(prof.supplies.get("draught", 0)) >= 1 and int(prof.supplies.get("scroll", 0)) >= 1, "...a Healing Vial and a recall scroll, packed for the next climb")
	var piece = prof.chest.back() if prof.chest.size() > chest0 else {}
	t._check(Gear.base_id(piece) == "dagger" and Gear.rarity(piece) == Training.PIECE_RARITY, "...a Fine piece of the weapon used most (%s)" % Gear.display(piece))
	t._check(Flow.tinctures().all(func(id): return int(prof.supplies.get(id, 0)) >= 1), "...and, for four feats, a tincture of each kind from the Noble")
	t._check(main.menu.page == "station" and main.menu.station_page.lines.any(func(l): return String(l) == Training.TEXT["grace_granted"]), "back at the station, the result says the Grace is granted")
	t._check(Train_put_back_gives_nothing(prof), "a gift put back gives no crystals for it")
	var menu = main.menu
	menu.leave_station()
	await t._frames(2)
	menu.train_car = "engine"
	menu.train_tower = "kraken"
	menu.open("train")
	await t._frames(3)
	var root: Node = menu.train_page.roots.get("engine", menu)
	t._check(root.find_children("*", "Control", true, false).any(func(c): return c.has_meta("depart")), "with the Grace the engine's lever is there")


func _density(prof) -> float:
	var n := 0.0
	for k in prof.density:
		n += float(prof.density[k])
	return n


func Train_put_back_gives_nothing(prof) -> bool:
	var Train = load("res://scripts/train/train.gd")
	var held: float = prof.crystals_held()
	Train.pack_supply(prof, "stamina", {"air": 0})
	Train.put_back(prof, "stamina")
	return prof.crystals_held() == held


## A climber whose training is behind them (phases 1 and 2 done with
## `stars` each), the final next.
func _ready_for_final(stars := 1):
	var p = _fresh_profile()
	Training.require(p)
	var s: Dictionary = Tutorial.state(p)
	for i in [0, 1]:
		s["ph"][i]["done"] = true
		s["ph"][i]["stars"] = stars
	return p


## Every reward row, by the final's result: the Grace always; a vial for
## one rival beaten, a Fine piece for all three, a scroll for six stars,
## tinctures for four feats; each once; a later run earns a row missed.
func _rewards() -> void:
	for n in [0, 1, 2, 3]:
		var p = _ready_for_final()
		var lines: Array = Tutorial.apply(p, {"phase": 2, "done": true, "beaten": n, "hits": 3, "t": 100.0, "used": {"war_hammer": 4, "sword": 1}, "armor": "chain"})
		var got: Array = Tutorial.state(p)["given"]
		var want: Array = (["vial"] if n >= 1 else []) + (["piece"] if n >= 3 else [])
		var pc: bool = (p.chest.size() == 1 and Gear.base_id(p.chest[0]) == "war_hammer" and Gear.rarity(p.chest[0]) == "fine") if n >= 3 else p.chest.is_empty()
		t._check(Training.has_grace(p) and got == want and pc and int(p.supplies.get("draught", 0)) == (1 if n >= 1 else 0) and not lines.is_empty(),
			"the final with %d beaten: the Grace%s (%s)" % [n, "" if want.is_empty() else " + " + ", ".join(want), got])
	var f = _ready_for_final(3)
	for id in ["untouched", "glint", "perfect"]:
		Tutorial.state(f)["feats"][id] = true
	Tutorial.apply(f, {"phase": 2, "done": true, "beaten": 3, "hits": 0, "t": 90.0, "used": {}, "armor": ""})
	t._check(int(f.supplies.get("scroll", 0)) == 1, "six stars or more: a recall scroll")
	t._check(Flow.tinctures().size() == 6 and Flow.tinctures().all(func(id): return int(f.supplies.get(id, 0)) == 1), "four feats: one essence tincture of each kind")
	t._check(Gear.base_id(f.chest[0]) == Training.PIECE_ARMOR, "...and with no weapon used, the piece is armour")
	var again: Array = Tutorial.apply(f, {"phase": 2, "done": true, "beaten": 3, "hits": 0, "t": 90.0})
	t._check(f.chest.size() == 1 and int(f.supplies.get("draught", 0)) == 1 and int(f.supplies.get("scroll", 0)) == 1 and not again.is_empty(), "the rewards are given once")
	var late = _ready_for_final()
	Tutorial.apply(late, {"phase": 2, "done": true, "beaten": 1, "hits": 9, "t": 300.0})
	t._check(late.chest.is_empty() and int(late.supplies.get("draught", 0)) == 1, "one rival beaten: a vial, no piece")
	Tutorial.apply(late, {"phase": 2, "done": true, "beaten": 3, "hits": 9, "t": 300.0, "used": {"spear": 3}})
	t._check(late.chest.size() == 1 and Gear.base_id(late.chest[0]) == "spear" and int(late.supplies.get("draught", 0)) == 1, "the final played again, all three beaten: the piece missed comes (the vial doesn't again)")
	var none = _fresh_profile()
	Training.require(none)
	Tutorial.apply(none, {"phase": 0, "done": true, "hits": 0, "t": 10.0})
	Tutorial.apply(none, {"phase": 1, "done": true, "hits": 0, "t": 10.0, "puzzle": true})
	t._check(Tutorial.state(none)["given"].is_empty() and none.supplies.is_empty() and not Training.has_grace(none), "nothing is given before the final is played (six stars already)")


# --- training's essence -----------------------------------------------------------------------------

## A quarter into the body only (unmarked or marked), half the natural way later.
func _essence(main) -> void:
	var p = _fresh_profile()
	Training.settle(p, {"type": "basics", "essence": {"water": 40.0}, "soak": {"hand": 8.0, "legs": 2.0}})
	t._check(is_equal_approx(float(p.density.get("water", 0.0)), 10.0) and p.crystals.is_empty(), "the first tournament's essence: a quarter, into the body, no crystals (%.1f)" % float(p.density.get("water", 0.0)))
	t._check(float(p.soak.get("hand", 0.0)) > float(p.soak.get("legs", 0.0)) and is_equal_approx(float(Training.state(p)["soak"].get("hand", 0.0)), 8.0 * Training.SOAK_SHARE), "...spread by what each part did, and kept toward the first mark")
	t._check(Training.first_soak(p).get("hand", 0.0) > Training.first_soak(p).get("legs", 0.0), "the first climb starts with training's soak (main.gd seeds climb_soak)")
	main.climb_soak = Training.first_soak(p)
	var was_first: bool = main.first_climb
	main.first_climb = true
	var lead: String = main.intake.leading_part()
	main.first_climb = was_first
	main.climb_soak = {}
	t._check(lead == "hand" or main.profile.bonds.has("hand"), "...so the part used most in training is where the first mark would form (%s)" % lead)
	var m = _fresh_profile()
	var bid: String = Bonds.BONDS.keys()[0]
	m.add_bond("brow", bid, false)
	var xp0 := float(m.bonds["brow"]["xp"])
	Training.settle(m, {"type": "lesson", "essence": {"air": 20.0}, "soak": {"hand": 4.0}})
	t._check(float(m.bonds["brow"]["xp"]) == xp0 and float(m.density.get("air", 0.0)) > 0.0, "a marked climber refreshing basic training: the body only, never the marks")
	Training.settle(m, {"type": "tourney", "essence": {"air": 20.0}, "soak": {"hand": 4.0}})
	t._check(float(m.bonds["brow"]["xp"]) > xp0, "later tournaments: half the usual, flowing into the marks too")
	t._check(float(Training.RATES["first"]["rate"]) == 0.25 and float(Training.RATES["lesson"]["rate"]) == 0.25 and float(Training.RATES["tourney"]["rate"]) == 0.5 and float(Training.RATES["advanced"]["rate"]) == 0.5,
		"a quarter for basic training and the first tournament, a half for advanced training and later tournaments")


# --- advanced and mark training ---------------------------------------------------------------------

func _advanced(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var menu = main.menu
	var station := "kraken"
	var r := Renown.state(prof)
	r["titles"] = []
	t._check(Training.ADVANCED_ORDER.size() == 6 and Training.MARK_ORDER.size() == 6 and Training.TIERS.size() == 3, "six advanced lessons, six of mark training, three tiers")
	t._check(Training.why_not(prof, "belt") == Training.locked_text(0), "advanced training waits for a title (%s)" % Training.why_not(prof, "belt"))
	r["titles"] = ["newcomer"]
	t._check(Training.tier_open(prof, 0) and not Training.tier_open(prof, 1) and Training.why_not(prof, "wall") == Training.locked_text(1), "a first title opens the first tier only")
	var kind := Training.fee_kind(prof, "belt")
	t._check(kind == "water" and Stations.fee_kind(prof, "advanced", "belt") == "water" and Stations.fee_kind(prof, "drill", "parry") == "any", "a lesson's fee is paid in the essence that fits it (%s)" % kind)
	while prof.crystal_total("water") > 0.0:
		prof.take_crystal("water", 999.0)
	t._check(Training.why_not(prof, "belt").contains("Water") or Training.why_not(prof, "belt").contains("water"), "...short of it, it says so (%s)" % Training.why_not(prof, "belt"))
	prof.add_crystal("water", 10.0)
	var fee := Training.fee(prof, "belt")
	var pts := Renown.points(prof)
	var why: String = arena.start(Stations.event("advanced", "belt", station))
	t._check(why == "" and prof.crystal_total("water") == 10.0 - float(fee) and fee > 0 and fee <= 6, "it takes its small fee (%d water)" % fee)
	await t._frames(3)
	var p = main.player
	p.item_sel = "draught" if p.item_count("draught") > 0 else "tonic"
	p.use_item()
	await _wait_done(main)
	t._check(Training.done(prof, "belt") and Renown.points(prof) == pts + int(Training.TIERS[0]["renown"]), "done: remembered, and its first time pays a little renown (+%d)" % int(Training.TIERS[0]["renown"]))
	menu.go_station(station, "gym")
	await t._frames(3)
	t._check(_station_buttons(menu, "pick", "advanced:belt").size() == 1 and _station_buttons(menu, "pick", "advanced:cast").size() == 1, "the gym lists advanced and mark training")
	var tile: Array = _station_buttons(menu, "pick", "advanced:wall")
	if tile.size() == 1:
		tile[0].pressed.emit()
		await t._frames(2)
	var btn: Array = _station_buttons(menu, "station_do", "advanced")
	t._check(btn.size() == 1 and btn[0].disabled and not Help.missing(btn[0]), "a locked tier's card says why, its button off (and explained)")
	# Mark training: after the first mark.
	t._check(Training.why_not(prof, "cast") == Training.TEXT["mark_locked"], "mark training opens with the first mark")
	var bid: String = Bonds.BONDS.keys()[0]
	prof.add_bond("hand", bid, false)
	var mk := Training.fee_kind(prof, "cast")
	t._check(mk == String(Bonds.BONDS[bid]["affinity"]), "...its fee in your mark's own essence (%s)" % mk)
	prof.add_crystal(mk, 50.0)
	t._check(Training.why_not(prof, "cast") == "", "...open with a mark and a title")
	r["titles"] = ["newcomer", "ironclad"]
	t._check(Training.tier_open(prof, 2), "a title of a higher rank opens the third tier")
	why =arena.start(Stations.event("advanced", "spar", station))
	await t._frames(3)
	t._check(why == "" and arena.spar_body != null and (arena.spar_body.bonds_held as Array).size() == 1, "sparring: a human rival with a mark of their own")
	if arena.spar_body != null:
		arena.spar_body.take_hit(999999.0, Vector2.ZERO)
	await _wait_done(main)
	t._check(Training.done(prof, "spar"), "...who yields when beaten")
	var partners: Array = Training.MARK_ORDER.map(func(id): return String(Training.MARK[id]["partner"]))
	t._check(partners.has("dummies") and partners.has("creatures") and partners.has("rivals"), "mark training's partners: dummies, summoned creatures, human rivals")


# --- the Tournament Manager -------------------------------------------------------------------------

func _manager(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var menu = main.menu
	prof.climbs = 0
	var order: Array = Tournaments.ROTATION["order"]
	t._check(order.size() == 6 and Tournaments.here(prof) == order[0] and Tournaments.next(prof) == order[1], "the Manager starts at %s, next %s" % [order[0], order[1]])
	prof.climbs = 1
	t._check(Tournaments.here(prof) == order[1], "...and moves on after each climb (rotation by climbs)")
	prof.climbs = 6
	t._check(Tournaments.here(prof) == order[0], "...round the loop")
	prof.climbs = 1
	var here: String = Tournaments.here(prof)
	var away: String = order[3]
	t._check(Stations.why_not(prof, "tourney", "novice", away) == Tournaments.TEXT["why_away"] % Tournaments.station_name(here), "brackets run only where the Manager is")
	var seen_layout := {}
	var seen_hazard := {}
	for st in order:
		var ev := Stations.event("tourney", "open", st)
		var loc := Tournaments.location(st)
		var mons: Array = ev["rounds"][0].get("monsters", [])
		var ok: bool = String(ev["tower"]) == Travel.tower_of(st) and mons.size() == int(Tournaments.BRACKET_CREATURES["open"]) and mons.all(func(k): return (loc["creatures"] as Array).has(k)) \
			and String(ev["marks_kind"]) == String(Towers.TOWERS[Travel.tower_of(st)]["essence"])
		var pil: Array = Tournaments.pillars(String(ev["layout"]), main.OPEN_ROOM)
		var hz: Array = Tournaments.hazards(st, main.OPEN_ROOM, 5)
		ok = ok and not pil.is_empty() and pil.all(func(pl): return main.OPEN_ROOM.has_point(pl["pos"])) and not hz.is_empty() and hz.all(func(h): return main.OPEN_ROOM.has_point(h["pos"]) and String(h["kind"]) == String(loc["hazard"]))
		seen_layout[ev["layout"]] = true
		seen_hazard[loc["hazard"]] = true
		t._check(ok, "%s: its arena (%s, %s), its creatures first, rivals leaning to its tower" % [st, ev["layout"], loc["hazard"]])
	t._check(seen_layout.size() == 6 and seen_hazard.size() == 6, "each location has its own layout and hazard")
	# A bracket where the Manager is: its layout and hazards in the room.
	prof.add_crystal("fire", 200.0)
	menu.go_station(here, "arena")
	await t._frames(3)
	t._check(_station_buttons(menu, "pick", "manager:here").size() == 1, "the grounds say where the Manager is")
	var held: float = prof.crystals_held()
	var why: String = arena.start(Stations.event("tourney", "novice", here))
	await t._frames(3)
	t._check(why == "" and prof.crystals_held() < held, "a later tournament costs an entry fee")
	t._check(main.traps.size() == int(Tournaments.HAZARD["count"]) and main.pillars.size() == (Tournaments.LAYOUTS[Tournaments.location(here)["layout"]] as Array).size(), "...in the location's arena: its pillars and hazards (%d traps, %d pillars)" % [main.traps.size(), main.pillars.size()])
	arena.give_up()
	await t._frames(3)
	t._check(main.traps.is_empty(), "the hazards go when it's over")
	# The rewards: the shared minor one, and the location's own prize once.
	var p = _fresh_profile()
	var lines: Array = Tournaments.reward(p, here, "novice")
	t._check(int(p.supplies.get("draught", 0)) == 1 and p.chest.is_empty() and lines.size() == 1, "a bracket won anywhere: the shared minor reward")
	lines = Tournaments.reward(p, here, "open")
	var named := Gear.named_id(Gear.rec(p.chest[0])) if not p.chest.is_empty() else ""
	t._check(named == String(Tournaments.location(here)["prize"]), "a higher bracket won here: this location's own prize (%s)" % named)
	Tournaments.reward(p, here, "masters")
	t._check(p.chest.size() == 1, "...once")
	var prizes := {}
	for st in order:
		prizes[Tournaments.location(st)["prize"]] = true
	t._check(prizes.size() == 6 and prizes.keys().all(func(k): return Gear.NAMED.has(k)), "every location's prize is its own")
	var pz := Stations.prize(prof, "novice", here)
	t._check(String(pz["kind"]) == String(Towers.TOWERS[Travel.tower_of(here)]["essence"]), "the prize crystals are the location's tower's kind")


# --- the Entity ---------------------------------------------------------------------------------------

func _entity(main) -> void:
	for id in ["grace", "basic_training", "first_tournament", "first_rewards", "first_phase1", "first_phase2", "first_phase3", "advanced_training", "mark_training", "tourney_manager"]:
		t._check(Entity.TIPS.has(id) and String(Entity.TIPS[id]["group"]) == "station" and String(Entity.TIPS[id]["tip"]).length() <= 170, "the Entity has a first-time moment: %s" % id)
	var how: Array = Talk.DIALOGUE["how"]["choices"]
	t._check(how.has("how_grace") and how.has("how_training") and how.has("how_manager"), "...and 'How does it work?' topics for the Grace, training and the Manager")
	var prof = main.profile
	for id in ["how_grace", "how_training", "how_manager"]:
		var said := Talk.line_for(main, id)
		t._check(said.length() > 60 and not said.contains("{"), "%s reads whole" % id)
	var p = _fresh_profile()
	Training.require(p)
	t._check(Training.hint(p).contains(str(Tutorial.count())) and Training.hint(p).contains("training floor"), "'What should I do next?' points a new climber at the first tournament (the phase next, the steps left)")
	for k in ["pick:advanced", "pick:first", "pick:basics", "pick:grace", "pick:manager", "station_do:phase_1", "station_do:phase_2", "station_do:phase_3", "station_do:advanced", "furnish:grace_lock"]:
		t._check(Help.HELP.has(k), "button help: %s" % k)
	var ids: Array = Registry.SECTIONS.map(func(s): return String(s["id"]))
	t._check(ids.has("training_words") and ids.has("training_numbers"), "training and the Manager are in the Data editor")
	var all := JSON.stringify([Training.GRACE, Training.TIERS, Training.ADVANCED, Training.MARK, Training.TEXT, Tournaments.MANAGER, Tournaments.LINES, Tournaments.LOCATIONS, Tournaments.TEXT]).to_lower()
	var re := RegEx.create_from_string("\\b(" + "|".join(BANNED) + ")\\b")
	t._check(re.search(all) == null, "no banned words in training's and the Manager's words")
	var readme := FileAccess.get_file_as_string("res://README.md")
	t._check(readme.contains("## Training, the Grace and tournaments") and readme.contains("Tournament Manager"), "the README explains training, the Grace and the Manager")


# --- a phone --------------------------------------------------------------------------------------------

func _phone(main) -> void:
	var menu = main.menu
	var was: Vector2i = t.root.size
	t.root.size = Vector2i(844, 390)
	main.touch._set_active(true)
	await t._frames(2)
	var vw: float = menu.get_viewport_rect().size.x
	var over: Array = []
	for stop in ["gym", "arena", "noble"]:
		menu.go_station("kraken", stop)
		await t._frames(3)
		for b in t._all_buttons(menu.box):
			if b.is_visible_in_tree():
				var r: Rect2 = b.get_global_rect()
				if r.position.x < -1.0 or r.end.x > vw + 1.0:
					over.append("%s %s" % [stop, b.get_meta("pick", b.text)])
		if not menu.panel.get_global_rect().end.x <= vw + 1.0:
			over.append(stop + " panel")
	t._check(over.is_empty(), "at 844x390 the gym, the grounds and the Noble fit across the screen (%s)" % [over.slice(0, 6)])
	main.touch._set_active(false)
	t.root.size = was
	await t._frames(2)
