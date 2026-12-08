extends RefCounted
## The first tournament, which is the training (tutorial.gd, arena.gd
## "basics", training_rooms.gd's hand-built rooms, training_floor.gd and
## training_arena.gd, station_page.gd's tile and card): three phases, their
## steps and parts in order; phase 1's six rooms played room by room, each
## room's door opening only once its skill is used and NOT by getting round
## it (a pit crossed without a jump, a volley walked into, the wrong weapon,
## a weak shot, a plain wand shot at the vines, a cast aimed away: none
## counts), a fall putting you back on the lip, the stair's bank (the counter
## emptied, the mark refilled and grown); the gauntlet's remix (every draw a
## valid floor, 81 of them, each puzzle variant laid), its den waves, its trap
## hall crossed from the near side only, its puzzle, the gate rolled under or
## its guards beaten; the final's bouts from the roster, the arena changing
## (pillars rising, then fire jets), the crowd's meter throwing one vial a
## bout; losing it still earning the Grace; stars, best times and feats; every
## past and loadout through the armory (weapons lent and put back); the
## off-hand put away by a two-handed weapon; leaving part way, Resume and
## Start over; skipping; old saves; the prompts in keys, controller and touch
## buttons; the Entity's words and button help; no banned words; a new
## climber's first station (start_flow.gd). Run by smoke_test.gd
## (_part_tests); `t` is the smoke test.

const Tutorial := preload("res://scripts/tutorial/tutorial.gd")
const Rooms := preload("res://scripts/tutorial/training_rooms.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Training := preload("res://scripts/tutorial/training.gd")
const Travel := preload("res://scripts/train/travel.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Offhand := preload("res://scripts/items/offhand.gd")
const ItemPool := preload("res://scripts/items/item_pool.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Registry := preload("res://scripts/core/data_registry.gd")
const ProfileScript := preload("res://scripts/core/profile.gd")
const Weapons := preload("res://scripts/items/weapons.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const ORDER := ["leap", "beat", "long_leap", "volley", "double", "finisher", "fists", "ranged", "wand", "power", "parry", "block", "belt", "mark", "bank"]
const STEPS1 := ["corridor", "gallery", "armory", "yard", "shrine", "stair"]
## The pasts and loadouts that must all get through the armory: [what, melee, ranged].
const LOADOUTS := [["Soldier", "sword", "shortbow"], ["Sailor", "sword", "flintlock"],
	["a two-handed war hammer (the Labourer)", "war_hammer", "shortbow"], ["no ranged weapon", "sword", ""], ["no melee weapon, a crossbow", "", "crossbow"],
	["a spear and a sling", "spear", "sling"]]

var t


func run(smoke) -> void:
	t = smoke
	print("tutorial: the first tournament, which is the training")
	await t._fresh_main()
	var main = t.main
	main.touch._set_active(false)
	main.pad._set_active(false)
	for e in main.enemies():
		e.queue_free()
	_structure()
	_scoring()
	_old_saves()
	await _two_hands(main)
	await _phase1(main)
	await _loadouts(main)
	await _remix(main)
	await _phase2(main)
	await _gate_fight(main)
	await _final(main)
	await _lose_final(main)
	await _leave_and_resume(main)
	await _skip(main)
	await _first_station(main)
	_prompts(main)
	_words(main)
	main.menu.station_page.station = ""
	main.menu.close()
	t.paused = false
	main.on_train = false
	await t._frames(2)


func _buttons(menu, meta: String, val) -> Array:
	return t._all_buttons(menu.box).filter(func(b): return b.has_meta(meta) and b.get_meta(meta) == val)


func _phys(n := 2) -> void:
	for i in n:
		await t.physics_frame


func _wait_done(main, seconds := 8.0) -> void:
	await t._until(func(): return not main.arena.on, seconds)
	await t._frames(3)


func _to_gym(main) -> void:
	main.menu.go_station(Travel.home(main.profile), "gym")
	await t._frames(3)


func _fresh_profile():
	var p = ProfileScript.new()
	p.saving = false
	return p


## A clean record for the climber in play.
func _fresh_record(prof) -> void:
	Renown.state(prof).erase("tutorial")
	Renown.state(prof)["lessons"] = {}
	Training.state(prof)["first"] = {}
	Training.state(prof)["grace"] = false


## Puts the climber at a spot (and the camera with them).
func _put(main, at: Vector2) -> void:
	var p = main.player
	p.global_position = at
	p.last_safe = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()


# --- what it is ------------------------------------------------------------------------------

func _structure() -> void:
	t._check(Tutorial.PHASES.size() == 3 and Tutorial.steps_of(0).map(func(s): return s["id"]) == STEPS1, "three phases; phase 1's steps are its six rooms: %s" % [Tutorial.steps_of(0).map(func(s): return s["id"])])
	var ok_six := true
	for ph in 3:
		var n := Tutorial.steps_of(ph).size()
		ok_six = ok_six and (n == 3 or n % 6 == 0)
	t._check(ok_six and Tutorial.count() == 12, "each phase's steps count by sixes or are three (%d in all)" % Tutorial.count())
	var ids: Array = Tutorial.parts_of(0).map(func(d): return String(d["id"]))
	t._check(ids == ORDER, "phase 1's parts, in order: %s" % [ids])
	var at := func(id): return ORDER.find(id)
	t._check(at.call("finisher") < at.call("fists") and at.call("fists") < at.call("ranged") and at.call("ranged") < at.call("wand"), "the weapons in order: melee, unarmed, ranged, off-hand")
	for id in ["wand", "power", "block"]:
		t._check(bool(Tutorial.parts_of(0)[ORDER.find(id)].get("free_hand", false)), "%s: done with a free hand (a two-handed melee weapon gives way to a lent sword)" % id)
	t._check(Rooms.FLOOR1.size() == 6 and Rooms.FLOOR1.map(func(r): return String(r["id"])) == STEPS1, "the training floor is six hand-built rooms in a chain, one a step")
	var corridor: Array = Rooms.FLOOR1[0]["bands"].map(func(b): return String(b["kind"]))
	t._check(corridor == ["pit", "spikes", "pit"] and float(Rooms.FLOOR1[0]["bands"][2]["w"]) > float(Rooms.FLOOR1[0]["bands"][0]["w"]), "the broken corridor: a pit, a spike band, a wider pit (%s)" % [corridor])
	var gallery: Array = Rooms.FLOOR1[1]["bands"].map(func(b): return String(b["kind"]))
	t._check(gallery == ["volley", "volley", "volley", "volley"], "the arrow gallery: volley lanes, the last two close together")
	t._check(String(Rooms.FLOOR1[2]["passage"]) == "vines" and String(Rooms.FLOOR1[4]["exit"]) == "crack" and Rooms.FLOOR1[3]["bands"][0]["kind"] == "mist", "the armory's vines, the yard's mist, the shrine's cracked wall")
	for r in Rooms.FLOOR1 + Rooms.GAUNTLET["den"] + Rooms.GAUNTLET["traps"] + Rooms.GAUNTLET["puzzle"] + Rooms.GAUNTLET["stair"]:
		var rows: Array = r["map"]
		t._check(rows.all(func(row): return String(row).length() == String(rows[0]).length()), "%s: its map's rows are all one length" % r["id"])
	var p2: Array = Tutorial.parts_of(1).map(func(d): return String(d["kind"]))
	t._check(p2 == ["wave", "wave", "cross_room", "puzzle", "gate", "bank"], "phase 2: the den's two waves, the traps, a puzzle, the gate, the bank (%s)" % [p2])
	t._check(Rooms.SLOTS == ["den", "traps", "puzzle", "stair"] and Rooms.SLOTS.all(func(s): return (Rooms.GAUNTLET[s] as Array).size() == 3), "the gauntlet: four slots of three rooms each (81 floors)")
	t._check(Tutorial.CASTERS.map(func(c): return int(c["marks"][0][2])) == [1, 2] and Tutorial.CASTERS.all(func(c): return float(c.get("wind", 1.0)) > 1.0), "the stair's casters: a step 1 and a step 2 mark, slow to wind up")
	t._check(Tutorial.ROSTER.size() == 6 and Tutorial.BOUTS.size() == 3 and Tutorial.BOUTS.map(func(b): return String(b["arena"])) == ["open", "pillars", "jets"], "the final: a roster of six, three bouts (open sand, pillars, jets)")
	var all_from: Array = []
	for b in Tutorial.BOUTS:
		all_from.append_array(b["from"])
	t._check(all_from.size() == 6 and all_from.all(func(k): return Tutorial.ROSTER.has(k)), "...each bout drawn from two of the roster")
	t._check(Tutorial.BOUTS[0]["from"].all(func(k): return (Tutorial.ROSTER[k]["marks"] as Array).is_empty()) and Tutorial.BOUTS[1]["from"].all(func(k): return (Tutorial.ROSTER[k]["marks"] as Array).is_empty())
		and Tutorial.BOUTS[2]["from"].all(func(k): return int(Tutorial.ROSTER[k]["marks"][0][2]) == 6), "...two unmarked bouts, then one marked at step 6")
	for d in Tutorial.PARTS:
		var ok: bool = String(d.get("goal", "")) != "" and (String(d["kind"]) == "bout" or String(d.get("hint", "")).length() > 20)
		t._check(ok, "%s: a goal and a hint" % d["id"])
	for k in STEPS1 + ["den", "traps", "puzzle", "stair2", "final"]:
		t._check(Tutorial.SAY.has(k) and String(Tutorial.SAY[k]).length() <= 70, "the Entity's one short line for %s" % k)
	t._check(Tutorial.FEATS.size() == 6, "six feats")
	var gives: Array = Tutorial.REWARDS.map(func(r): return String(r["give"]))
	t._check(gives.all(func(g): return g in ["vial", "scroll", "piece", "tinctures"]) and gives.size() == 4, "the rewards are the old first tournament's, no more (%s)" % [gives])
	t._check(Tutorial.PRACTICE_MARK.size() == 6 and Tutorial.PRACTICE_MARK.values().all(func(b): return load("res://scripts/growth/bonds.gd").BONDS.has(b)), "a practice mark for every home tower")
	var paying := Tutorial.parts_of(0).filter(func(d): return d.has("essence")).size()
	t._check(paying == 12 and Tutorial.parts_of(1).filter(func(d): return d.has("essence")).size() == 4, "the essence paid stays as before: 12 parts in phase 1, 4 in phase 2 (slow growth)")


## Stars and feats from a run.
func _scoring() -> void:
	t._check(Tutorial.stars_for(0, false, 0, 1.0) == 0, "not finished: no stars")
	t._check(Tutorial.stars_for(0, true, 99, 9999.0) == 1, "finished: one star")
	t._check(Tutorial.stars_for(0, true, int(Tutorial.STARS[0]["few"]), 9999.0) == 2, "few hits: two")
	t._check(Tutorial.stars_for(0, true, 0, 10.0) == 3 and Tutorial.stars_for(0, true, 0, float(Tutorial.STARS[0]["par"]) + 1.0) == 2, "clean and quick: three (slow: two)")
	t._check(float(Tutorial.STARS[0]["par"]) <= 240.0 and float(Tutorial.STARS[1]["par"]) <= 300.0, "the pars fit the time budget: 4 and 5 minutes")
	t._check(Tutorial.stars_for(2, true, 0, 10.0, 2) == 1 and Tutorial.stars_for(2, true, 0, 10.0, 3) == 3, "the final: more than one star only with all three beaten")
	t._check(Tutorial.feats_for(1, {"hits": 0, "puzzle": true, "fails": 0}).has("first_try") and not Tutorial.feats_for(1, {"hits": 0, "puzzle": true, "fails": 1}).has("first_try"), "first try: the puzzle with no wrong answer")
	t._check(Tutorial.feats_for(2, {"hits": 0, "beaten": 3}).has("flawless") and not Tutorial.feats_for(2, {"hits": 1, "beaten": 3}).has("flawless") and Tutorial.feats_for(2, {"hits": 1, "beaten": 3}).has("champion"), "flawless and champion")
	t._check(Tutorial.feats_for(0, {"hits": 2, "parries": 6, "perfects": 3}) == ["glint", "perfect"], "glint reader and perfect timing")
	t._check(Tutorial.clock(222.0) == "3:42" and Tutorial.clock(9.4) == "0:09", "times read as minutes and seconds")
	var a = _fresh_profile()
	Tutorial.apply(a, {"phase": 0, "done": true, "hits": 0, "t": 230.0})
	Tutorial.apply(a, {"phase": 0, "done": true, "hits": 0, "t": 250.0})
	t._check(absf(Tutorial.best_time(a, 0) - 230.0) < 0.1, "the best time is kept (%.0f)" % Tutorial.best_time(a, 0))
	Tutorial.apply(a, {"phase": 0, "done": true, "hits": 0, "t": 200.0})
	t._check(absf(Tutorial.best_time(a, 0) - 200.0) < 0.1, "...and beaten by a quicker run")


## Old saves: basic training done -> phase 1 done; the old first tournament
## done -> all three done, its rewards as given; part way through old basic
## training -> phase 1 fresh; skipped -> the final next.
func _old_saves() -> void:
	var a = _fresh_profile()
	Renown.state(a)["tutorial"] = {"step": 0, "done": true, "skipped": false}
	t._check(Tutorial.phase_done(a, 0) and not Tutorial.phase_done(a, 1) and Tutorial.next_phase(a) == 1 and Tutorial.earned_title(a), "an old save with basic training done: phase 1 done, the gauntlet next")
	var b = _fresh_profile()
	Renown.state(b)["tutorial"] = {"step": 5, "done": false, "skipped": false}
	t._check(not Tutorial.phase_done(b, 0) and Tutorial.resume_step(b, 0) == 0 and Tutorial.next_phase(b) == 0, "part way through old basic training: phase 1 starts fresh")
	var c = _fresh_profile()
	Renown.state(c)["tutorial"] = {"step": 0, "done": true, "skipped": false}
	Training.state(c)["first"] = {"rounds": 2, "flawless": false, "rewards": ["vial", "scroll"]}
	Training.state(c)["grace"] = true
	t._check(Tutorial.finished(c) and Tutorial.state(c)["given"] == ["vial", "scroll"] and int(Tutorial.state(c)["beaten"]) == 2, "the old first tournament done: all three phases done, its rewards as given")
	var d = _fresh_profile()
	Renown.state(d)["tutorial"] = {"step": 0, "done": false, "skipped": true}
	t._check(Tutorial.passed(d) and Tutorial.next_phase(d) == 2 and not Tutorial.earned_title(d), "an old skip: the final next, no Trainee title")
	var e = _fresh_profile()
	Renown.state(e)["tutorial"] = {"v": 2, "ph": [{"done": true, "stars": 2, "at": 0, "skipped": false, "run": {}}, {}, {}]}
	t._check(Tutorial.stars(e, 0) == 2 and Tutorial.best_time(e, 0) == 0.0, "a save from before best times: its stars kept, no best time yet")


# --- phase 1: the training floor --------------------------------------------------------------

func _phase1(main) -> void:
	var prof = main.profile
	var menu = main.menu
	var arena = main.arena
	prof.home = "kraken"
	prof.station = ""
	_fresh_record(prof)
	Training.require(prof)
	main.await_tower()
	main.open_train()
	menu.go_station(Travel.home(prof))
	await t._frames(3)
	t._check(menu.page == "station" and menu.station_page.stop == "gym" and String(menu.station_page.picks.get("gym", "")) == "basics:basics", "a new climber's station opens on the first tournament")
	var tiles: Array = t._all_buttons(menu.box).filter(func(b): return b.has_meta("pick") and String(b.get_meta("pick")).begins_with("lesson:"))
	t._check(_buttons(menu, "pick", "basics:basics").size() == 1 and tiles.is_empty(), "the gym has one tile for it, not separate lessons")
	t._check(_buttons(menu, "station_do", "phase_1").size() == 1 and _buttons(menu, "station_do", "phase_2").is_empty() and _buttons(menu, "station_do", "phase_3").is_empty(), "its card offers phase 1; the others wait their turn")
	var StarRow = load("res://scripts/train/station_page.gd").StarRow
	var stars: Array = menu.station_page.card.find_children("*", "Control", true, false).filter(func(c): return is_instance_of(c, StarRow))
	t._check(stars.size() == 3, "...each phase's stars on the card (%d rows)" % stars.size())
	var want_skip := Tutorial.can_skip(prof)
	t._check(want_skip == (Training.can_skip(prof) or Tutorial.experienced()) and not Training.can_skip(prof), "before the Grace only an experienced player may skip it")
	var begin: Array = _buttons(menu, "station_do", "phase_1")
	t._check(begin.size() == 1 and not Help.missing(begin[0]), "Begin phase 1 explains itself")
	var renown0 := Renown.points(prof)
	if begin.size() == 1:
		begin[0].pressed.emit()
	await t._frames(3)
	var p = main.player
	var tut = arena.tut
	t._check(arena.on and String(arena.ev.get("type", "")) == "basics" and tut != null and tut.phase == 0 and tut.i == 0 and not main.on_train and not menu.is_open(), "Begin: phase 1 starts in the arena at its first part")
	if tut == null:
		return
	var fl = tut.floor
	t._check(fl != null and main.layout_on and fl.rooms.size() == 6 and main.door_view.list.size() == 4 and main.door_view.list.all(func(d): return String(d["lock"]) == "training") and fl.walls.size() == 2, "...a real floor of six rooms, four doors barred, vines and a cracked wall barring the other two ways")
	t._check(main.chasms.size() >= 3 and not main.traps.is_empty() and main.traps.all(func(tr): return String(tr["kind"]) == "spikes" and String(tr["trigger"]) == "timed"), "...its pits and the corridor's spike band on one beat")
	p.iframes = 999.0
	p.mouse_aim = false
	var stayed := true
	for k in ORDER.size():
		var id: String = ORDER[k]
		tut = arena.tut
		var here: bool = arena.on and tut != null and tut.i == k
		t._check(here, "part %d is %s" % [k + 1, id])
		if not here:
			return
		var chip: Array = main.hud.status_chips().filter(func(c): return String(c.get("id", "")) == "arena")
		var room_name := String(Tutorial.steps_of(0)[STEPS1.find(String(tut.step()["step"]))]["name"])
		t._check(not chip.is_empty() and String(chip[0]["text"]).contains(room_name) and not String(chip[0]["text"]).contains("{") and bool(chip[0].get("wrap", false)), "%s: the line at the top names the room and what to do, whole, in your keys (%s)" % [id, chip[0]["text"] if not chip.is_empty() else ""])
		await _do(main, id)
		await _phys(3)
		if k < ORDER.size() - 1:
			t._check(arena.on and arena.tut != null and arena.tut.i == k + 1, "%s: done, on to the next part at once" % id)
		stayed = stayed and arena.on and not main.on_train and not menu.is_open()
		if not arena.on or arena.done:
			break
	t._check(stayed, "the whole phase ran in one sitting")
	t._check(arena.done and arena.result_stars == 3, "the stair's bank ends the phase, its stars shown (%d)" % arena.result_stars)
	t._check(arena.result_lines.size() >= 2 and String(arena.result_lines[0]).begins_with("Time") and String(arena.result_lines[1]).contains("best"), "...with its time and best time under them (%s)" % [arena.result_lines])
	t._check(p.bonds.is_empty(), "the practice mark is gone")
	await _wait_done(main)
	p.iframes = 0.0
	t._check(Tutorial.phase_done(prof, 0) and Tutorial.stars(prof, 0) == 3 and Tutorial.feat_done(prof, "untouched") and Tutorial.best_time(prof, 0) > 0.0, "phase 1 done: three stars, a best time, a feat (no hit)")
	t._check(Stations.LESSON_ORDER.all(func(id): return Stations.lesson_state(prof, id) == 1), "...every part of the old basic training marked done")
	t._check(Renown.points(prof) == renown0 + Stations.LESSON_REWARD, "...its renown paid once (%d)" % (Renown.points(prof) - renown0))
	t._check(menu.page == "station" and menu.station_page.stop == "gym" and not menu.station_page.lines.is_empty(), "back at Training, the result on its card")
	t._check(_buttons(menu, "station_do", "phase_2").size() == 1 and _buttons(menu, "station_do", "phase_1").size() == 1, "...phase 2 now open, phase 1 to play again")
	t._check(Offhand.piece(p).is_empty() and main.traps.is_empty() and main.chasms.is_empty(), "nothing lent is kept, no trap or gap left")


func _door(main, room: int) -> Dictionary:
	var fl = main.arena.tut.floor
	for d in main.door_view.list:
		if int(d["lock_id"]) == int(fl.rooms[room].get("door_id", -1)):
			return d
	return {}


## A band's rect (room `i`, band `k`).
func _band(main, i: int, k: int) -> Rect2:
	return main.arena.tut.floor.rooms[i]["bands"][k]["rect"]


## A jump east from just before a band: the climber's own jump carries them.
func _jump_over(main, rect: Rect2, gap := 4.0) -> void:
	var p = main.player
	_put(main, Vector2(rect.position.x - gap, rect.get_center().y))
	await _phys()
	p.jump_vel = Vector2(p.WALK, 0)
	p.jump_t = p.JUMP_TIME
	p.jump_total = p.JUMP_TIME
	await t._until(func(): return p.jump_t <= 0.0, 2.0)
	await _phys(2)


## Rolls east through a volley lane (inside it with a roll's untouchable moment, then past).
func _roll_through(main, rect: Rect2) -> void:
	var p = main.player
	_put(main, Vector2(rect.get_center().x, rect.get_center().y))
	p.roll_t = 0.2
	await _phys()
	_put(main, Vector2(rect.end.x + 20.0, rect.get_center().y))
	p.roll_t = 0.0
	await _phys(2)


## Does one part's action (the way the game's own buttons would leave it),
## after checking that the wrong thing doesn't count.
func _do(main, id: String) -> void:
	var arena = main.arena
	var tut = arena.tut
	var fl = tut.floor
	var p = main.player
	p.sta = p.max_sta
	match id:
		"leap":
			var pit := _band(main, 0, 0)
			_put(main, Vector2(pit.end.x + 30.0, pit.get_center().y))
			await _phys(3)
			t._check(tut.i == 0 and not _door(main, 0)["open"], "leap: put past the pit without a jump: not crossed, the door stays barred")
			_put(main, Vector2(pit.position.x - 30.0, pit.get_center().y))
			await _phys(2)
			var hp0: float = p.hp
			p.global_position = pit.get_center()  # (dropped in, no jump)
			p.last_safe = Vector2(pit.position.x - 60.0, pit.get_center().y)
			await _phys(3)
			t._check(not main.in_chasm(p.global_position) and p.global_position.x < pit.position.x and p.hp < hp0 and tut.i == 0 and not main.climbing, "leap: fallen in, back on the lip, a little hurt (%.0f to %.0f)" % [hp0, p.hp])
			await _jump_over(main, pit)
			t._check(p.global_position.x > pit.end.x, "leap: a jump while moving carries you over (%.0f past %.0f)" % [p.global_position.x, pit.end.x])
		"beat":
			var band := _band(main, 0, 1)
			t._check(fl.hazards.size() >= 6 and fl.hazards.all(func(tr): return band.grow(4.0).has_point(tr["pos"])), "beat: the spike band fills the corridor's width")
			_put(main, Vector2(band.end.x + 30.0, band.get_center().y))
			await _phys(2)
			t._check(tut.i == 1, "beat: put past it without crossing: not counted")
			_put(main, Vector2(band.position.x - 20.0, band.get_center().y))
			await _phys()
			_put(main, band.get_center())
			await _phys()
			_put(main, Vector2(band.end.x + 20.0, band.get_center().y))
			await _phys()
		"long_leap":
			var pit := _band(main, 0, 2)
			t._check(pit.size.x > p.JUMP_TIME * p.WALK * 0.7 and pit.size.x < p.JUMP_TIME * p.WALK, "long_leap: wide enough to need a jump from the lip (%.0f of a %.0f px jump)" % [pit.size.x, p.JUMP_TIME * p.WALK])
			await _jump_over(main, pit, 2.0)
			await _phys(2)
			t._check(_door(main, 0)["open"], "long_leap: the corridor's door opens")
		"volley":
			var lane := _band(main, 1, 0)
			_put(main, Vector2(lane.position.x - 40.0, lane.get_center().y))
			await t._until(func(): return fl.lane_state(1, 0) == "fire", 3.0)
			t._check(fl.lane_state(1, 0) == "fire", "volley: the lane wakes as you near it, glows, then fires")
			_put(main, Vector2(lane.position.x - 30.0, lane.get_center().y))
			await _phys()
			p.global_position = lane.get_center()
			p.roll_t = 0.0
			await _phys(2)
			t._check(p.global_position.x < lane.position.x and not fl.bands["1:0"]["crossed"], "volley: walked into, it throws you back out")
			await _roll_through(main, lane)
			t._check(fl.bands["1:0"]["crossed"], "volley: a roll gets through")
			var lane2 := _band(main, 1, 1)
			_put(main, Vector2(lane2.position.x - 40.0, lane2.get_center().y))
			await t._until(func(): return fl.lane_state(1, 1) == "fire", 3.0)
			await _roll_through(main, lane2)
		"double":
			var a := _band(main, 1, 2)
			var b := _band(main, 1, 3)
			t._check(b.position.x - a.end.x < p.WALK * 0.5 and b.position.x - a.end.x > 20.0, "double: the last two lanes close together (%.0f px between)" % (b.position.x - a.end.x))
			_put(main, Vector2(a.position.x - 40.0, a.get_center().y))
			await t._until(func(): return fl.lane_state(1, 2) == "fire" and fl.lane_state(1, 3) == "fire", 3.0)
			await _roll_through(main, a)
			t._check(tut.i == ORDER.find("double") and not _door(main, 1)["open"], "double: one roll isn't enough")
			await _roll_through(main, b)
			await _phys(2)
			t._check(_door(main, 1)["open"], "double: rolled twice, the gallery's door opens")
		"finisher":
			var sh = fl.props["shield"]
			var melee := String(p.gear_id("melee"))
			_put(main, sh.global_position + Vector2(0, 30))
			p.aim = Vector2.UP
			p.pending_weapon = ""
			p.weapon = "fists"
			sh.take_hit(5.0, Vector2.UP, 140.0, true)
			t._check(not sh.broken, "finisher: the fists' finisher doesn't break it: your melee weapon's does")
			p.weapon = melee
			for i in 2:
				sh.take_hit(4.0, Vector2.UP, 140.0, false)
			await _phys()
			t._check(not sh.broken and tut.i == ORDER.find("finisher"), "finisher: plain blows clang off the shield")
			var chain: Array = Offhand.chain(p, p.wdata()["combo"])
			p.combo = 0
			p.combo_t = 0.0
			for i in chain.size():
				p.attack_cd = 0.0
				p._melee()
				_put(main, sh.global_position + Vector2(0, 30))
				p.aim = Vector2.UP
				await _phys()
			await _phys(2)
			t._check(sh.broken, "finisher: the combo's finisher breaks the guard")
		"fists":
			var bl = fl.props["bell"]
			p.weapon = String(p.gear_id("melee"))
			for i in 8:
				bl.take_hit(1.0, Vector2.UP)
			t._check(not bl.rung, "fists: a melee weapon never rings it to full")
			p.weapon = "fists"
			for i in 6:
				bl.take_hit(1.0, Vector2.UP)
			t._check(bl.rung, "fists: fists ring it to full")
		"ranged":
			var tg = fl.props["target"]
			var rid := String(p.gear_id("ranged"))
			var w: Dictionary = Weapons.WEAPONS.get(rid, {})
			var gap: Rect2 = _band(main, 2, 0)
			t._check(tg.global_position.x > gap.end.x and main.in_chasm(Vector2(gap.get_center().x, tg.global_position.y)), "ranged: the target stands across the chasm")
			p.weapon = String(p.gear_id("melee"))
			tg.take_hit(1.0, Vector2.ZERO)
			await _phys()
			t._check(tut.n == 0, "ranged: a melee hit doesn't count")
			p.weapon = rid
			_put(main, Vector2(gap.position.x - 24.0, tg.global_position.y + 30.0))
			p.aim = (tg.global_position - p.global_position).normalized()
			p.attack_cd = 0.0
			p.reload_t = 0.0
			if String(w.get("kind", "")) == "bow":
				p.last_draw_full = false
				tg.take_hit(1.0, Vector2.ZERO)
				await _phys()
				t._check(tut.n == 0, "ranged: a weak draw doesn't count")
				p.drawing = true
				p.draw_t = 5.0
				p.release_draw()
			elif String(w.get("kind", "")) == "gun":
				p.ammo_left()
				p.ammo = maxi(1, int(p.ammo))
				p._fire_gun()
			else:
				p._fire_bolt()
			await t._until(func(): return tut.i != ORDER.find("ranged"), 3.0)
			t._check(tut.i == ORDER.find("wand"), "ranged: a %s's %s on the target is the part done" % [rid, "full draw" if String(w.get("kind", "")) == "bow" else "shot"])
			await t._until(func(): return fl.bridge >= 1.0, 2.0)
			t._check(fl.bridge_on and not main.in_chasm(fl._bridge_rect().get_center()), "ranged: the bridge lowers over the chasm")
		"wand":
			t._check(Offhand.use_of(Offhand.piece(p)) == "wand", "wand: a wand is lent")
			t._check(not Offhand.two_handed(String(p.gear_id("melee"))), "wand: a one-handed melee weapon to hold (%s)" % p.gear_id("melee"))
			var br: Array = fl.braziers
			_put(main, br[0]["pos"] + Vector2(-140, 20))
			p.aim = (br[0]["pos"] - p.global_position).normalized()
			p.off_cd = 0.0
			Offhand.cast(p)
			await _phys(3)
			if Offhand.two_handed(String(p.weapon)):
				t._check(fl.lit_count() == 0, "wand: with a two-handed ranged weapon in hand it can't be cast")
			await t._until(func(): return p.off_cd <= 0.0, 2.0)
			await _phys(12)
			for b in fl.braziers:
				b["lit"] = false  # (a pistol leaves a hand free: its shot may have lit one; light them again below)
			p.weapon = String(p.gear_id("melee"))
			p.off_cd = 0.0
			await _phys()
			p.aim = Vector2.DOWN
			Offhand.cast(p)
			await t._until(func(): return p.off_cd <= 0.0, 2.0)
			await _phys(10)
			t._check(fl.lit_count() == 0, "wand: a shot aimed away lights nothing")
			for k in 2:
				p.aim = (br[k]["pos"] - p.global_position).normalized()
				p.off_cd = 0.0
				Offhand.cast(p)
				await t._until(func(): return fl.lit_count() > k, 2.0)
				await t._until(func(): return p.off_cd <= 0.0, 2.0)
			await _phys(3)
			t._check(fl.lit_count() == 2 and _door(main, 2)["open"], "wand: both braziers lit, the armory's door opens")
		"power":
			var vw: Dictionary = fl.wall("vines")
			var vc: Vector2 = (vw["rect"] as Rect2).get_center()
			t._check(ItemPool.carried(main) >= float(tut.step()["carry"]) - 0.01, "power: a little essence is carried to power with")
			_put(main, vc + Vector2(-110, 0))
			p.aim = Vector2.RIGHT
			p.off_cd = 0.0
			await _phys()
			Offhand.cast(p)
			await t._until(func(): return p.off_cd <= 0.0, 2.0)
			await _phys(10)
			t._check(not vw["broken"], "power: a plain shot is too weak for the vines")
			p.off_cd = 0.0
			t._check(ItemPool.prime(p) == "offhand", "power: holding the off-hand button primes the wand")
			Offhand.cast(p)
			await t._until(func(): return vw["broken"], 2.0)
			t._check(vw["broken"], "power: a powered shot burns the vines away")
		"parry":
			var yard: Rect2 = fl.rooms[3]["rect"]
			t._check(tut.foes().is_empty(), "parry: the knight waits until you walk into the yard")
			_put(main, yard.get_center())
			await _phys(3)
			var foes: Array = tut.foes()
			t._check(foes.size() == 1 and String(foes[0].kind) == "knight" and float(foes[0].dmg) > 0.0 and yard.has_point(foes[0].global_position), "parry: a soft knight in the yard, whose blows glint first")
			t._check(fl.room_at == 3 and not _door(main, 2)["open"], "parry: in the yard, the door behind shuts")
			for i in 3:
				p.on_parry.emit(null, false)
				await _phys()
			t._check(fl.cheer > 0.0, "parry: the crowd on the wall cheers")
		"block":
			t._check(Offhand.use_of(Offhand.piece(p)) == "shield", "block: the wand swapped for a shield")
			var foes: Array = tut.foes()
			t._check(foes.size() == 1 and String(foes[0].kind) == "archer", "block: an archer steps up")
			if foes.is_empty():
				return
			var k = foes[0]
			for i in 3:
				p.aim = (k.global_position - p.global_position).normalized()
				p.parry_t = 0.0
				p.attack_cd = 0.0
				p.roll_t = 0.0
				p.jump_t = 0.0
				p.cast_t = 0.0
				p.guard_force = true
				var left: float = Offhand.block(p, 10.0, k)
				p.guard_force = false
				if i == 0:
					t._check(left >= 0.0 and left < 10.0, "block: held parry with a shield cuts the blow (%.1f of 10)" % left)
				await _phys()
		"belt":
			var mr: Rect2 = fl.mist_rect()
			t._check(fl.mist_on and mr.has_area(), "belt: the mist rises across the yard")
			t._check(p.item_count("draught") >= 1 and p.item_count("stamina") >= 1, "belt: vials on the belt")
			_put(main, Vector2(mr.position.x - 20.0, mr.get_center().y))
			await _phys()
			var hp0: float = p.hp
			_put(main, mr.get_center())
			await _phys(30)
			t._check(p.hp < hp0 and p.hp >= p.max_health() * float(fl.RULES["mist"]["floor"]) - 0.5, "belt: the mist saps health, never below its floor (%.0f to %.0f)" % [hp0, p.hp])
			p.ring_open = true
			await _phys()
			p.ring_open = false
			p.item_sel = "draught"
			p.use_item()
			await _phys(2)
			t._check(tut.i == ORDER.find("belt"), "belt: drunk inside the mist, before crossing it, it isn't done")
			p.heal_left = 0.0  # (its healing done)
			p.hp = p.max_health() * 0.5
			p.add_item("draught")
			_put(main, Vector2(mr.end.x + 30.0, mr.get_center().y))
			await _phys()
			p.item_sel = "stamina"
			p.use_item()
			await _phys()
			t._check(tut.i == ORDER.find("belt"), "belt: an item used without the wheel isn't enough")
			var before: float = p.hp
			p.ring_open = true
			await _phys()
			p.ring_open = false
			p.item_sel = "draught"
			p.use_item()
			await _phys(3)
			t._check(p.hp > before and _door(main, 3)["open"], "belt: the wheel opened, the vial drunk past the mist: the bar refills, the door opens")
		"mark":
			var part: String = tut.mark_part
			t._check(part != "" and p.bonds.has(part) and String(p.bonds[part].id) == String(Tutorial.PRACTICE_MARK["kraken"]) and main.profile.bonds.is_empty(), "mark: a practice mark lent on the %s (the climber's own record untouched)" % part)
			t._check(fl.lead_shown > 0.0 and fl.soak_view.has(part) and float(fl.soak_view[part]) >= 0.99, "mark: the shrine's outline shows the part that worked hardest")
			var chip: Array = main.hud.status_chips().filter(func(c): return String(c.get("id", "")) == "practice_pool")
			t._check(not chip.is_empty() and float(chip[0]["gauge"]) > 0.99, "mark: its pool shown at the top, full")
			var cw: Dictionary = fl.wall("crack")
			var cc: Vector2 = (cw["rect"] as Rect2).get_center()
			_put(main, cc + Vector2(-160, 0))
			p.aim = Vector2.LEFT
			p.spells_cast += 1
			await _phys(30)
			t._check(not cw["broken"], "mark: cast away from the cracked wall, it holds")
			p.bonds[part].essence = p.bonds[part].capacity() * 0.4
			p.aim = Vector2.RIGHT
			p.spells_cast += 1  # (a cast of it: player.gd _release_cast counts them)
			await t._until(func(): return cw["broken"], 2.0)
			t._check(cw["broken"], "mark: cast at the cracked wall, it gives way")
		"bank":
			t._check(fl.stair_live and main.room_view.stair_open and not main.stair_open, "bank: the stair opens to step on (the climb's own stair never runs here)")
			var held := 0.0
			for k in main.run_essence:
				held += float(main.run_essence[k])
			t._check(held > 10.0, "bank: what the floor gave sits on the counter, unbanked (%.0f)" % held)
			var b = p.bonds.get(tut.mark_part)
			var cap0: float = b.capacity() if b != null else 0.0
			_put(main, main.stair_pos + Vector2(0, 10))
			await t._until(func(): return not fl.bank.is_empty(), 1.0)
			await _phys(20)
			var mid := 0.0
			for k in main.run_essence:
				mid += float(main.run_essence[k])
			t._check(mid < held, "bank: the counter empties into the stair (%.0f of %.0f left)" % [mid, held])
			await t._until(func(): return arena.done, 6.0)
			t._check(b != null and b.capacity() > cap0 and b.essence >= b.capacity() - 0.01, "bank: the mark's pool refills and grows a notch (%.1f to %.1f)" % [cap0, b.capacity() if b != null else 0.0])


# --- every past and loadout ---------------------------------------------------------------------

## Each loadout plays the armory (Resume at step 3): the parts adapt to the
## weapons (lent where one is missing or needs both hands), and everything
## lent goes back afterward.
func _loadouts(main) -> void:
	var arena = main.arena
	var p = main.player
	var keep: Dictionary = {"melee": p.gear.get("melee", {}).duplicate(true), "ranged": p.gear.get("ranged", {}).duplicate(true), "offhand": p.gear.get("offhand", {}).duplicate(true)}
	var first := ORDER.find("finisher")
	for lo in LOADOUTS:
		var what: String = lo[0]
		for k in [["melee", lo[1]], ["ranged", lo[2]]]:
			p.gear[k[0]] = Gear.make(String(k[1])) if String(k[1]) != "" else {}
		p.gear["offhand"] = {}
		p.weapon = String(lo[1]) if String(lo[1]) != "" else "fists"
		p.pending_weapon = ""
		p.drawing = false
		p.refresh_gear()
		var why: String = arena.start(Stations.basics_event("kraken", 0, 2))
		await t._frames(3)
		var tut = arena.tut
		t._check(why == "" and arena.on and tut != null and tut.i == first and tut.floor != null and tut.floor.room_at == 2, "%s: Resume at step 3 starts in the armory" % what)
		if tut == null:
			continue
		t._check(_door(main, 0)["open"] or _door(main, 0)["lock"] == "training", "%s: the rooms before it passed" % what)
		var want_lent: Array = ([] if lo[1] != "" else ["melee"]) + ([] if lo[2] != "" else ["ranged"])
		t._check(tut.lent_weapons == want_lent and p.gear_id("melee") != "" and p.gear_id("ranged") != "", "%s: only the missing weapons are lent (%s)" % [what, tut.lent_weapons])
		p.iframes = 999.0
		p.mouse_aim = false
		for k in range(first, ORDER.find("parry")):
			if not arena.on or arena.tut == null or arena.tut.i != k:
				t._check(false, "%s: part %d is %s" % [what, k + 1, ORDER[k]])
				break
			if ORDER[k] == "wand":
				var two: bool = lo[1] != "" and Offhand.two_handed(String(lo[1]))
				t._check(tut.two_w == (String(lo[1]) if two else ""), "%s: %s" % [what, "the two-handed weapon gives way to a lent sword" if two else "your own melee weapon leaves a hand free"])
				if two:
					var goal: String = tut.words(tut.step(), "goal")
					t._check(p.gear_id("melee") == "sword" and goal.contains(String(Weapons.WEAPONS[String(lo[1])]["name"]).to_lower()) and goal.contains("both hands") and not goal.contains("{two_w}"),
						"%s: the line says it needs both hands, and a sword is lent" % what)
			await _do(main, ORDER[k])
			await _phys(3)
		t._check(arena.on and arena.tut != null and arena.tut.i == ORDER.find("parry"), "%s: the armory done, on to the yard" % what)
		arena.give_up()
		await t._frames(3)
		p.iframes = 0.0
		t._check(p.gear_id("melee") == String(lo[1]) and p.gear_id("ranged") == String(lo[2]) and Offhand.piece(p).is_empty() and p.bonds.is_empty(), "%s: what was lent goes back (%s, %s)" % [what, p.gear_id("melee"), p.gear_id("ranged")])
	for k in keep:
		p.gear[k] = keep[k]
	p.weapon = p.gear_id("melee") if p.gear_id("melee") != "" else "fists"
	p.refresh_gear()


# --- two-handed weapons: no off-hand ----------------------------------------------------------------

## The game's rule: while a weapon that needs both hands is in hand (a
## greatsword, war hammer or spear, every bow, crossbow and sling), the
## off-hand is put away: no wand, no block, no off-hand strike. One-handed
## weapons, pistols and the fists leave it free. The HUD's coin dims and its
## card says why; the Entity explains the first time.
func _two_hands(main) -> void:
	var p = main.player
	var keep: Dictionary = {"melee": p.gear.get("melee", {}).duplicate(true), "offhand": p.gear.get("offhand", {}).duplicate(true), "weapon": p.weapon}
	for id in ["greatsword", "war_hammer", "spear", "shortbow", "longbow", "crossbow", "sling"]:
		t._check(Offhand.two_handed(id), "%s needs both hands" % id)
	for id in ["sword", "dagger", "axe", "mace", "rapier", "flail", "cane", "sword_cane", "flintlock", "revolver", "fists"]:
		t._check(not Offhand.two_handed(id), "%s leaves a hand free" % id)
	p.gear["melee"] = Gear.make("war_hammer")
	p.gear["offhand"] = Gear.make("cinder_wand")
	p.weapon = "war_hammer"
	p.refresh_gear()
	p.off_cd = 0.0
	p.sta = p.max_sta
	Offhand.cast(p)
	t._check(p.off_cd <= 0.0 and Offhand.ready_use(p) == "" and not Offhand.usable(p), "a war hammer in hand: the wand can't be cast")
	p.gear["offhand"] = Gear.make("buckler")
	p.guard_force = true
	p.parry_t = 0.0
	p.attack_cd = 0.0
	t._check(not Offhand.guarding(p) and Offhand.block(p, 10.0, main.player) < 0.0, "...nor a shield block")
	p.guard_force = false
	p.gear["offhand"] = Gear.make("parrying_dagger")
	var base: Array = p.wdata()["combo"]
	t._check(Offhand.chain(p, base).size() == base.size(), "...nor an off-hand strike in the chain")
	p.weapon = "sword"
	t._check(Offhand.ready_use(p) == "weapon" and Offhand.chain(p, p.wdata()["combo"]).size() == p.wdata()["combo"].size() + 1, "a one-handed sword: the off-hand strikes again")
	main.on_train = false
	p.weapon = "war_hammer"
	main.hud.core.queue_redraw()
	await t._frames(3)
	var cards: Array = main.hud.tips.filter(func(tp): return String(tp[1]).begins_with(String(Offhand.TEXT["where"])))
	t._check(cards.size() == 1 and " ".join(cards[0][2]).contains("both hands") and " ".join(cards[0][2]).contains("war hammer"), "the HUD shows the off-hand put away, and its card says why: %s" % [cards[0][2] if not cards.is_empty() else "none"])
	p.weapon = "sword"
	await t._frames(3)
	cards = main.hud.tips.filter(func(tp): return String(tp[1]).begins_with(String(Offhand.TEXT["where"])))
	t._check(cards.size() == 1 and not " ".join(cards[0][2]).contains("both hands"), "...and ready with a one-handed weapon")
	t._check(Entity.TIPS.has("two_hands") and String(Entity.TIPS["two_hands"]["tip"]).contains("both hands") and String(Entity.TIPS["two_hands"]["more"]).contains("bow"), "the Entity explains two-handed weapons")
	p.weapon = "war_hammer"
	if p.has_meta("two_told"):
		p.remove_meta("two_told")
	Offhand.tick(p, 0.0)
	t._check(p.has_meta("two_told"), "...the first time one puts the off-hand away in a climb")
	p.gear["melee"] = keep["melee"]
	p.gear["offhand"] = keep["offhand"]
	p.weapon = String(keep["weapon"])
	p.refresh_gear()


# --- phase 2: the gauntlet --------------------------------------------------------------------

## The remix: any draw is a valid floor (four rooms in order, three doors,
## each room with what its slot needs), every one of the 81 can be named,
## and each puzzle room's puzzle can be laid.
func _remix(main) -> void:
	var seen := {}
	var ok := true
	var why := ""
	for n in 40:
		var rooms: Array = Rooms.gauntlet()
		var key := ",".join(rooms.map(func(r): return str(r["variant"])))
		seen[key] = true
		var plan: Dictionary = Rooms.build(rooms)
		var laid: Array = plan["training_rooms"]
		var good: bool = laid.size() == 4 and laid.map(func(r): return String(r["slot"])) == Rooms.SLOTS and (plan["doors"] as Array).size() == 3 and not (plan["walk"] as Array).is_empty()
		good = good and (laid[0]["pos"].get("M", []) as Array).size() >= 3 and (laid[1]["pos"].get("T", []) as Array).size() >= 4 and laid[2]["pos"].has("P") and (laid[3]["pos"].get("K", []) as Array).size() == 2
		good = good and (laid[3]["rect"] as Rect2).has_point(plan["stair"]) and (plan["arena"] as Rect2).encloses(laid[3]["rect"])
		if not good:
			ok = false
			why = key
	t._check(ok, "40 remixed gauntlets: each a valid floor (den, traps, puzzle, stair; three doors; every room with its spots) %s" % why)
	t._check(seen.size() >= 12, "...and they vary (%d different draws of 81)" % seen.size())
	var Catalog = load("res://scripts/world/puzzles/catalog.gd")
	for r in Rooms.GAUNTLET["puzzle"]:
		var plan: Dictionary = Rooms.build(Rooms.gauntlet([0, 0, Rooms.GAUNTLET["puzzle"].find(r), 0]))
		var room: Dictionary = plan["training_rooms"][2]
		var sz := Rooms.size_of(room)
		var rows: Array = []
		for y in sz.y:
			rows.append(".".repeat(sz.x))
		var spec: Dictionary = Catalog.make(String(r["puzzle"]), {"rect": room["rect"], "rows": rows, "id": "training"}, {}, 1, "kraken", [])
		t._check(not spec.is_empty(), "%s: its %s puzzle can be laid in it" % [r["id"], r["puzzle"]])


func _phase2(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var p = main.player
	var ev: Dictionary = Stations.basics_event("kraken", 1)
	ev["pick"] = [1, 2, 0, 1]
	var why: String = arena.start(ev)
	await t._frames(3)
	var tut = arena.tut
	t._check(why == "" and tut != null and tut.phase == 1 and String(tut.step()["id"]) == "den1" and tut.floor != null, "phase 2 begins: the gauntlet, at the den")
	if tut == null or tut.floor == null:
		return
	var fl = tut.floor
	t._check(fl.rooms.map(func(r): return String(r["id"])) == ["den_pens", "traps_cross", "puzzle_bells", "stair_pillars"], "...the rooms drawn for this run (%s)" % [fl.rooms.map(func(r): return String(r["id"]))])
	p.iframes = 999.0
	_put(main, (fl.rooms[0]["rect"] as Rect2).get_center())
	await _phys(3)
	var starter: Array = load("res://scripts/train/tournaments.gd").location("kraken")["starter"]
	var mk: Array = fl.mobs.filter(func(e): return is_instance_valid(e)).map(func(e): return String(e.kind))
	t._check(mk == starter[0] and fl.mobs.all(func(e): return (fl.rooms[0]["rect"] as Rect2).grow(40.0).has_point(e.global_position)), "the den: its first wave out, the home station's own creatures (%s)" % [mk])
	var held0 := 0.0
	for k in main.run_essence:
		held0 += float(main.run_essence[k])
	for w in 2:
		for e in fl.mobs.duplicate():
			if is_instance_valid(e) and not e.dead:
				e.submerged = false
				e.take_hit(999999.0, Vector2.ZERO)
		await _phys(4)
	var held1 := 0.0
	for k in main.run_essence:
		held1 += float(main.run_essence[k])
	t._check(String(tut.step()["id"]) == "traps" and fl.exit_open(0), "both waves felled: the den's door opens")
	t._check(held1 > held0, "...their drops flew to the counter (%.0f)" % held1)
	var span: Vector2 = fl.trap_span(1)
	var tr_room: Rect2 = fl.rooms[1]["rect"]
	t._check(main.traps.any(func(tr): return tr_room.has_point(tr["pos"]) and String(tr["kind"]) == "sluice"), "the trap hall: the home tower's own trap (a sluice)")
	_put(main, Vector2(span.y + 30.0, tr_room.get_center().y))
	await _phys(3)
	t._check(String(tut.step()["id"]) == "traps" and not fl.exit_open(1), "put past the traps without crossing them: the door stays barred")
	_put(main, Vector2(span.x - 20.0, tr_room.get_center().y))
	await _phys(2)
	_put(main, Vector2(span.y + 30.0, tr_room.get_center().y))
	await _phys(3)
	t._check(String(tut.step()["id"]) == "puzzle" and fl.exit_open(1), "crossed from the near side: on to the puzzle")
	t._check(main.puzzle != null and String(main.puzzle.kind) == "bells" and int(main.puzzle.tier) == 1, "the puzzle room: a real puzzle, an easy one (tier 1)")
	main.puzzle.fail("test")
	await _phys(2)
	t._check(tut.fails == 1 and not fl.exit_open(2), "a wrong answer is counted; the door waits")
	for e in main.puzzle.ambushers.duplicate():
		if is_instance_valid(e):
			e.submerged = false
			e.take_hit(999999.0, Vector2.ZERO)
	main.puzzle.locked = false
	main.puzzle.solve()
	await _phys(3)
	t._check(String(tut.step()["id"]) == "gate" and fl.exit_open(2) and not main.stair_open, "solved: the door opens (no stair opens in the arena)")
	var sr: Rect2 = fl.rooms[3]["rect"]
	_put(main, Vector2(sr.position.x + 80.0, sr.get_center().y))
	await _phys(3)
	t._check(not fl.gate.is_empty() and String(fl.gate["state"]) == "forming" and fl.casters.size() == 2, "the stair room: the gate forms as you arrive, two marked casters guard it")
	var steps: Array = fl.casters.map(func(c): return int(c.bonds_held[0][2]) if not (c.bonds_held as Array).is_empty() else 0)
	t._check(steps == [1, 2], "...a step 1 and a step 2 mark (%s)" % [steps])
	var gr: Rect2 = fl.gate["rect"]
	_put(main, Vector2(gr.get_center().x, gr.end.y + 2.0))
	p.roll_t = 0.0
	await _phys(2)
	t._check(p.global_position.y > gr.end.y and not fl.gate_passed(), "walked into, the gate holds you back")
	p.roll_t = 0.2
	_put(main, Vector2(gr.get_center().x, gr.end.y + 4.0))
	await _phys(2)
	p.roll_t = 0.0
	t._check(fl.gate_passed() and String(fl.gate["state"]) == "slipped", "rolled under while it forms: through")
	await _phys(3)
	t._check(String(tut.step()["id"]) == "bank2" and fl.stair_live, "on to the stair")
	_put(main, main.stair_pos + Vector2(0, 10))
	await t._until(func(): return arena.done, 7.0)
	var left := 0.0
	for k in main.run_essence:
		left += float(main.run_essence[k])
	t._check(arena.done and left < 0.5, "the bank empties the counter; the phase is done")
	await _wait_done(main)
	p.iframes = 0.0
	t._check(Tutorial.phase_done(prof, 1) and not Tutorial.feat_done(prof, "first_try") and Training.closed(prof), "phase 2 done (a wrong answer: no First try feat), still no Grace")
	t._check(main.puzzle == null or String(main.puzzle.kind) == "", "the puzzle is cleared away")


## The gate's other way: too late to roll, its guards beaten lift it.
func _gate_fight(main) -> void:
	var arena = main.arena
	var p = main.player
	var ev: Dictionary = Stations.basics_event("kraken", 1, 2)
	ev["pick"] = [0, 0, 0, 2]
	var why: String = arena.start(ev)
	await t._frames(3)
	var tut = arena.tut
	t._check(why == "" and tut != null and String(tut.step()["id"]) == "gate" and tut.floor != null and tut.floor.room_at == 3, "Resume at step 3: straight into the stair room")
	if why != "" or tut == null or tut.floor == null:
		return
	var fl = tut.floor
	p.iframes = 999.0
	fl.gate["t"] = 99.0
	await _phys(3)
	t._check(String(fl.gate["state"]) == "up", "the gate comes down when its time runs out")
	p.roll_t = 0.2
	var gr: Rect2 = fl.gate["rect"]
	_put(main, Vector2(gr.get_center().x, gr.end.y + 4.0))
	await _phys(2)
	p.roll_t = 0.0
	t._check(not fl.gate_passed(), "...a roll can't get under it then")
	for c in fl.casters:
		if is_instance_valid(c):
			c._yield()
	await _phys(3)
	t._check(fl.gate_passed() and String(fl.gate["state"]) == "lifted" and String(tut.step()["id"]) == "bank2", "its guards beaten: the gate lifts")
	arena.give_up()
	await t._frames(3)
	p.iframes = 0.0


# --- phase 3: the final --------------------------------------------------------------------------

func _final(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var p = main.player
	var why: String = Tutorial.start_next(main, "kraken")
	await t._frames(3)
	var tut = arena.tut
	t._check(why == "" and tut != null and tut.phase == 2 and tut.ring != null, "the final begins, in the arena")
	if tut == null:
		return
	var ring = tut.ring
	t._check(ring.seats.size() > 120 and ring.on_sand(main.player.global_position) and not ring.on_sand(main.OPEN_ROOM.position + Vector2(4, 4)), "...an oval of sand, the stands full of people")
	t._check(tut.bout_line.size() == 3 and tut.bout_line.all(func(k): return Tutorial.ROSTER.has(k)), "the line-up drawn from the roster (%s)" % [tut.bout_line])
	var seen: Array = []
	for k in 3:
		p.iframes = 999.0
		await t._until(func(): return tut.bout_body != null, 5.0)
		var o = tut.bout_body
		if o == null:
			t._check(false, "bout %d: a rival steps up" % (k + 1))
			break
		seen.append({"weapon": String(o.w_id), "marks": (o.bonds_held as Array).map(func(b): return int(b[2])), "name": String(o.rival_name)})
		t._check(String(main.banner.get("lines", [""])[0]).contains(String(o.rival_name)), "bout %d: the herald calls %s" % [k + 1, o.rival_name])
		match k:
			0:
				t._check(main.pillars.is_empty() and main.traps.is_empty(), "bout 1: open sand")
				p.hp -= 30.0  # (a blow lands: counted)
				await _phys(2)
				var drops0: int = main.item_drops.size()
				for n in 3:
					p.on_parry.emit(null, false)
				await _phys(2)
				t._check(ring.crowd >= 1.0 and ring.thrown, "bout 1: three parries fill the crowd's meter")
				await t._until(func(): return main.item_drops.size() > drops0, 2.0)
				t._check(main.item_drops.size() == drops0 + 1 and String(main.item_drops.back()["id"]) == "draught" and ring.on_sand(main.item_drops.back()["pos"]), "bout 1: the crowd throws a Healing Vial onto the sand")
				for n in 4:
					p.on_parry.emit(null, false)
				await t._until(func(): return false, 1.2)
				t._check(main.item_drops.size() == drops0 + 1, "...once a bout")
			1:
				await t._until(func(): return main.pillars.size() == 4, 3.0)
				t._check(main.pillars.size() == 4 and main.pillar_bodies.size() == 4, "bout 2: four pillars rise for cover")
				var d0: int = int(p.close_dodges)
				p.dodge_cd = 0.0
				p.on_dodge()
				await _phys(2)
				t._check(int(p.close_dodges) == d0 + 1 and ring.crowd > 0.0, "bout 2: a close dodge stirs the crowd")
			2:
				t._check(main.pillars.is_empty() and main.traps.size() == 8 and main.traps.all(func(tr): return String(tr["kind"]) == "flame") and tut.hazards.size() == 8, "bout 3: the pillars sink, fire jets ring the wall")
		o._yield()
		await _phys(3)
		if k < 2:
			t._check(p.hp >= p.max_health() - 0.1, "bout %d won: made whole for the next" % (k + 1))
	t._check(seen.size() == 3 and seen[0]["marks"].is_empty() and seen[1]["marks"].is_empty() and seen[2]["marks"] == [6], "two unmarked rivals, then one marked at step 6 (%s)" % [seen])
	t._check(seen.size() == 3 and seen[0]["weapon"] != seen[1]["weapon"] and seen[0]["name"] != seen[1]["name"] and seen[1]["name"] != seen[2]["name"], "...with different weapons, a different climber each bout")
	await _wait_done(main)
	p.iframes = 0.0
	t._check(Training.has_grace(prof) and Tutorial.finished(prof) and int(Tutorial.state(prof)["beaten"]) == 3 and Tutorial.feat_done(prof, "champion") and not Tutorial.feat_done(prof, "flawless"), "all three beaten: the Grace, the Champion feat (a hit taken: not flawless)")
	t._check(Tutorial.stars(prof, 2) == 3, "...three stars for the final (%d)" % Tutorial.stars(prof, 2))
	t._check(Tutorial.state(prof)["given"].has("vial") and Tutorial.state(prof)["given"].has("piece"), "...a Healing Vial and a Fine piece (%s)" % [Tutorial.state(prof)["given"]])
	t._check(main.pillars.is_empty() and main.traps.is_empty(), "the arena's pillars and jets are gone")
	var lines := {}
	for n in 30:
		lines[",".join(Tutorial.pick_bouts())] = true
	t._check(lines.size() >= 4, "replays bring other line-ups (%d of 8 seen)" % lines.size())


## Knocked down in the final: you yield, it's played, and the Grace comes.
func _lose_final(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var p = main.player
	_fresh_record(prof)
	Training.require(prof)
	var s: Dictionary = Tutorial.state(prof)
	s["ph"][0]["done"] = true
	s["ph"][1]["done"] = true
	var why: String = arena.start(Stations.basics_event("kraken", 2))
	await t._frames(3)
	var tut = arena.tut
	await t._until(func(): return tut != null and tut.bout_body != null, 5.0)
	p.iframes = 0.0
	p.hurt_t = 0.0
	p.parry_t = 0.0
	p.roll_t = 0.0
	p.receive_attack(99999.0, null)
	t._check(not p.dead and p.hp >= 1.0, "a blow that would fell you in the final doesn't")
	await _wait_done(main)
	t._check(why == "" and Training.has_grace(prof) and Tutorial.finished(prof) and int(Tutorial.state(prof)["beaten"]) == 0, "...you yield: the final is played and the Grace is yours")
	t._check(not Tutorial.state(prof)["given"].has("vial") and Tutorial.stars(prof, 2) == 1, "...no rival beaten: no vial, one star")


# --- leaving part way, resuming, starting over ---------------------------------------------------

func _leave_and_resume(main) -> void:
	var prof = main.profile
	var menu = main.menu
	var arena = main.arena
	_fresh_record(prof)
	Training.require(prof)
	await _to_gym(main)
	var begin: Array = _buttons(menu, "station_do", "phase_1")
	if begin.size() == 1:
		begin[0].pressed.emit()
	await t._frames(3)
	var p = main.player
	p.iframes = 999.0
	for k in 3:
		arena.tut._part_done(p)
		await _phys()
	t._check(arena.on and arena.tut.step_at() == 1, "the corridor done, on to the gallery")
	p.hp -= 20.0
	await _phys(2)
	menu.open("pause")
	await t._frames(2)
	var leave: Array = t._all_buttons(menu.box).filter(func(bb): return bb.has_meta("give_up"))
	t._check(leave.size() == 1 and leave[0].text == Tutorial.TEXT["leave"], "the pause menu can leave, keeping the place")
	if leave.size() == 1:
		leave[0].pressed.emit()
	await t._frames(3)
	t._check(not arena.on and menu.page == "station" and Tutorial.resume_step(prof, 0) == 1, "left part way: back at the gym, the place kept (step %d)" % (Tutorial.resume_step(prof, 0) + 1))
	t._check(int(Tutorial.state(prof)["ph"][0]["run"].get("hits", 0)) == 1, "...and the run so far (a hit) carries on into the stars")
	t._check(Tutorial.tile_line(prof).contains("2"), "the tile says which step is next (%s)" % Tutorial.tile_line(prof))
	var resume: Array = _buttons(menu, "station_do", "phase_1")
	var restart: Array = _buttons(menu, "station_do", "restart")
	t._check(resume.size() == 1 and resume[0].text == String(Tutorial.TEXT["resume"]) % [1, 2] and restart.size() == 1, "the card offers Resume at step 2 and Start over")
	t._check(restart.size() == 1 and not Help.missing(restart[0]), "...Start over explains itself")
	if resume.size() == 1:
		resume[0].pressed.emit()
	await t._frames(3)
	t._check(arena.on and arena.tut != null and arena.tut.step_at() == 1 and String(arena.tut.step()["id"]) == "volley" and arena.tut.floor.room_at == 1, "Resume: back in the arrow gallery, where it stopped")
	t._check(arena.tut.floor.bands["0:2"]["crossed"] and not _door(main, 0)["open"], "...the corridor behind it passed, its door shut behind you")
	arena.give_up()
	await t._frames(3)
	restart = _buttons(menu, "station_do", "restart")
	if restart.size() == 1:
		restart[0].pressed.emit()
	await t._frames(3)
	t._check(arena.on and arena.tut != null and arena.tut.i == 0, "Start over: from the first step")
	arena.give_up()
	await t._frames(3)
	p.iframes = 0.0


# --- skipping ------------------------------------------------------------------------------------

func _skip(main) -> void:
	var prof = main.profile
	var menu = main.menu
	_fresh_record(prof)
	Training.require(prof)
	if not Tutorial.experienced():
		var said: Array = Tutorial.skip(prof)
		t._check(not Tutorial.passed(prof) and said == [Tutorial.TEXT["no_skip"]], "a first-timer can't skip the training before the Grace")
	Training.state(prof)["grace"] = true
	await _to_gym(main)
	var skip: Array = _buttons(menu, "station_do", "skip")
	t._check(skip.size() == 1 and not Help.missing(skip[0]), "after the Grace the card has Skip, which explains itself")
	if skip.size() == 1:
		skip[0].pressed.emit()
	await t._frames(2)
	t._check(menu.asking() and menu.pop.text_l.text.contains("Trainee") and not Tutorial.passed(prof), "Skip asks first, warning that it forfeits the Trainee title")
	await t._confirm(true)
	await t._frames(2)
	t._check(Tutorial.passed(prof) and Tutorial.next_phase(prof) == 2 and Stations.lessons_done(prof), "skipped: the training behind, the final next, the old parts marked")
	t._check(not Tutorial.earned_title(prof) and not Renown.grantable(prof, "trainee"), "...but no Trainee title: it's earned by finishing, not skipping")
	t._check(_buttons(menu, "station_do", "phase_1").size() == 1 and _buttons(menu, "station_do", "phase_3").size() == 1, "...and every phase can still be played")


# --- a new climber's first station (start_flow.gd) -----------------------------------------------

func _flow_bar(menu) -> Control:
	for c in menu.box.find_children("*", "Control", true, false):
		if c.has_meta("flow_bar") and c.is_visible_in_tree():
			return c
	return null


## Finishes the phase running now (its parts done at once), and waits for
## the result to bring the climber back to the gym.
func _finish_phase(main) -> void:
	var arena = main.arena
	if arena.tut != null:
		arena.finish(arena.tut.result(true))
	await _wait_done(main)


func _first_station(main) -> void:
	var SF = load("res://scripts/story/start_flow.gd")
	var prof = main.profile
	var menu = main.menu
	var arena = main.arena
	var p = main.player
	_fresh_record(prof)
	Training.require(prof)
	SF.set_on(prof, true)
	menu.station_page.station = ""
	menu.station_page.flow_shown = true
	main.on_train = true
	menu.go_station(Travel.home(prof), "gym", "", [], false)
	await t._frames(3)
	var bar := _flow_bar(menu)
	var go: Array = _buttons(menu, "flow", "go")
	t._check(SF.stage(prof) == "arrival" and bar != null and String(bar.get_meta("flow_bar")) == "arrival" and not menu.tour.active(), "arriving home: the Entity's bar at the gym (the tour waits for the Grace)")
	t._check(go.size() == 1 and go[0].text == String(SF.TEXT["go_phase"]) % String(Tutorial.PHASES[0]["short"]) and not Help.missing(go[0]), "...with Begin for the training floor, explained")
	t._check(_buttons(menu, "flow", "skip").size() == (1 if Tutorial.experienced() else 0), "...and Skip only for an experienced player")
	var f: Control = menu.get_viewport().gui_get_focus_owner()
	t._check(main.touch_active or (f != null and f.get_meta("flow", "") == "go"), "...Begin has the focus (Enter or A starts it)")
	if go.size() == 1:
		go[0].pressed.emit()
	await t._frames(3)
	t._check(arena.on and arena.tut != null and arena.tut.phase == 0, "Begin: the first phase starts")
	p.iframes = 999.0
	await _finish_phase(main)
	bar = _flow_bar(menu)
	go = _buttons(menu, "flow", "go")
	t._check(not arena.on and menu.page == "station" and Tutorial.phase_done(prof, 0) and bar != null and String(bar.get_meta("flow_bar")) == "next", "phase 1 done: back at the gym, the bar goes on")
	t._check(menu.station_page.lines.any(func(l): return String(l).contains("star")), "...the phase's stars on the card (%s)" % [menu.station_page.lines])
	t._check(go.size() == 1 and go[0].text == String(SF.TEXT["go_phase"]) % String(Tutorial.PHASES[1]["short"]), "...Begin for the gauntlet")
	if go.size() == 1:
		go[0].pressed.emit()
	await t._frames(3)
	t._check(arena.on and arena.tut != null and arena.tut.phase == 1, "...which starts phase 2")
	arena.give_up()
	await t._frames(3)
	t._check(not arena.on and menu.page == "station" and _flow_bar(menu) == null and SF.on(prof) and _buttons(menu, "station_do", "phase_2").size() == 1, "left from the pause menu: no bar, the gym's card offers the phase again")
	var resume: Array = _buttons(menu, "station_do", "phase_2")
	if resume.size() == 1:
		resume[0].pressed.emit()
	await t._frames(3)
	await _finish_phase(main)
	go = _buttons(menu, "flow", "go")
	t._check(Tutorial.phase_done(prof, 1) and _flow_bar(menu) != null and go.size() == 1 and go[0].text == String(SF.TEXT["go_phase"]) % String(Tutorial.PHASES[2]["short"]), "resumed and finished from the card: the bar again, Begin for the final")
	if go.size() == 1:
		go[0].pressed.emit()
	await t._frames(3)
	t._check(arena.on and arena.tut != null and arena.tut.phase == 2, "...which starts the final")
	await _finish_phase(main)
	bar = _flow_bar(menu)
	go = _buttons(menu, "flow", "go")
	t._check(Training.has_grace(prof) and SF.stage(prof) == "grace" and bar != null and go.size() == 1 and go[0].text == SF.TEXT["go_tour"] and not Help.missing(go[0]), "the final played: the Grace, the Noble's word, and Show me round")
	t._check(String(bar.get_meta("entity_line", "")).contains(String(Stations.station(Travel.home(prof))["noble"])), "...the Noble named (%s)" % String(bar.get_meta("entity_line", "")))
	if go.size() == 1:
		go[0].pressed.emit()
	await t._frames(3)
	t._check(menu.tour.active() and menu.tour.which == "station" and menu.tour.then == "train" and menu.page == "station", "Show me round: the station's tour")
	for k in 8:
		if not menu.tour.active() or menu.tour.which != "station":
			break
		menu.tour.next()
		await t._frames(2)
	t._check(menu.page == "train" and not menu.at_station() and not SF.on(prof), "the tour's end: on to the train, the first station behind")
	t._check(menu.tour.active() and menu.tour.which == "train", "...where the train's own tour begins")
	menu.tour.skip()
	await t._frames(2)
	p.iframes = 0.0
	menu.station_page.flow_shown = false


# --- prompts: keys, a controller, touch ----------------------------------------------------------

## A part's words for a loadout (its variant, the weapons named).
func _said(d: Dictionary, field: String, ranged: String, two := "") -> String:
	return Tutorial.fill_words(Tutorial.pick_words(d, field, Tutorial.variant_for(d, ranged, two)), "sword", ranged, two)


func _prompts(_main) -> void:
	for d in Tutorial.PARTS:
		if String(d["kind"]) in ["bout", "crack_mark"]:
			continue
		for lo in [["shortbow", ""], ["flintlock", ""], ["crossbow", ""], ["sling", "war_hammer"]]:
			var all := _said(d, "goal", lo[0], lo[1]) + " " + _said(d, "hint", lo[0], lo[1])
			var keys := Entity.fill_keys(all, "keys")
			var pad := Entity.fill_keys(all, "pad")
			var touch := Entity.fill_keys(all, "touch")
			t._check(not keys.contains("{") and not pad.contains("{") and not touch.contains("{"), "%s (%s): every key and weapon named for keys, a controller and touch" % [d["id"], lo[0]])
	var p1: Array = Tutorial.parts_of(0)
	var touch_words := {"volley": "Roll", "leap": "Jump", "parry": "Parry", "fists": "Swap", "ranged": "Swap", "wand": "Off-hand", "belt": "Item"}
	for id in touch_words:
		var d: Dictionary = p1[ORDER.find(id)]
		t._check(Entity.fill_keys(String(d["goal"]) + " " + String(d["hint"]), "touch").contains(touch_words[id]), "%s: the touch prompt names the %s button" % [id, touch_words[id]])
	var rd: Dictionary = p1[ORDER.find("ranged")]
	t._check(_said(rd, "hint", "shortbow").contains("ring flashes"), "a bow: a full draw (%s)" % _said(rd, "hint", "shortbow"))
	t._check(_said(rd, "hint", "flintlock").contains("reload") and _said(rd, "hint", "revolver").contains("6 shots"), "a pistol: its shots and reload explained")
	t._check(_said(rd, "goal", "crossbow").contains("fire") and _said(rd, "goal", "sling").contains("whirl"), "a crossbow fires; a sling whirls")
	var od: Dictionary = p1[ORDER.find("wand")]
	t._check(_said(od, "hint", "shortbow").contains("both hands") and _said(od, "goal", "shortbow", "war_hammer").contains("war hammer"), "the off-hand part says two-handed weapons leave no hand free")


# --- the Entity, help, the Data editor, words -----------------------------------------------------

func _words(main) -> void:
	for id in ["first_phase1", "first_phase2", "first_phase3", "first_tournament", "basic_training"]:
		t._check(Entity.TIPS.has(id) and String(Entity.TIPS[id]["tip"]).length() <= 170 and String(Entity.TIPS[id]["more"]).length() > 100, "the Entity's first word and more: %s" % id)
	var said := Talk.line_for(main, "how_training")
	t._check(said.contains("phases") and said.contains("practice mark") and said.contains("gauntlet") and not said.contains("{"), "'How does it work?' explains the three phases")
	var grace := Talk.line_for(main, "how_grace")
	t._check(grace.contains(str(Tutorial.count())) and grace.contains("stars") and grace.contains("best time") and not grace.contains("{"), "...and the Grace and the rewards")
	for k in ["pick:basics", "pick:first", "station_do:phase_1", "station_do:phase_2", "station_do:phase_3", "station_do:restart", "station_do:skip"]:
		t._check(Help.HELP.has(k), "button help: %s" % k)
	var tables: Array = []
	for s in Registry.SECTIONS:
		tables.append_array(s.get("tables", []))
	t._check(tables.has("tutorial/PARTS") and tables.has("tutorial/TEXT") and tables.has("tutorial/STARS") and tables.has("tutorial/REWARDS") and tables.has("tutorial/ROSTER") and tables.has("tutorial/SAY") and tables.has("training_floor/RULES") and tables.has("training_arena/RULES"), "its parts, stars, rewards, rooms and words are in the Data editor")
	var all := JSON.stringify([Tutorial.PHASES, Tutorial.PARTS, Tutorial.FEATS, Tutorial.BOUTS, Tutorial.ROSTER, Tutorial.SAY, Tutorial.TEXT, Rooms.FLOOR1.map(func(r): return r["name"]), load("res://scripts/tutorial/training_floor.gd").TEXT,
		Entity.TIPS["basic_training"], Entity.TIPS["first_tournament"], Entity.TIPS["first_phase1"], Entity.TIPS["first_phase2"], Entity.TIPS["first_phase3"], Entity.TIPS["training"], said, grace]).to_lower()
	var re := RegEx.create_from_string("\\b(" + "|".join(BANNED) + ")\\b")
	t._check(re.search(all) == null, "no banned words in the first tournament")
	var readme := FileAccess.get_file_as_string("res://README.md")
	t._check(readme.contains("three phases") and readme.contains("gauntlet") and readme.contains("arrow gallery"), "the README explains the three phases")
