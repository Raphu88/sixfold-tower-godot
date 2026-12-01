extends RefCounted
## The first tournament, which is the training (tutorial.gd, arena.gd
## "basics", station_page.gd's tile and card): three phases, their steps
## and parts in order (the training floor: the course, the weapons in the
## owner's order melee -> unarmed -> ranged -> off-hand, parry and block,
## the belt, a practice mark; the obstacle course: traps, the Hall of Bells,
## summoned creatures, young marked casters; the final: two unmarked rivals
## and one marked at step 6); phase 1 played part by part, each advancing
## only on its own action (the wrong weapon, a weak shot, a standing jump, a
## post reached without the roll it teaches don't count), its traps laid
## and outlined, its gap jumped, the practice mark lent and taken back;
## phase 2's puzzle (no stair opened), creatures and casters; the final's
## bouts, and losing it still earning the Grace; stars and feats; every past
## and loadout finishing phase 1's weapon steps (weapons lent and put back);
## the off-hand put away by a two-handed weapon; leaving part way, Resume
## and Start over, the run carrying on; skipping (refused for a first-timer
## before the Grace; after it, the final next); old saves; the prompts in
## keys, controller buttons and touch buttons; the Entity's words and button
## help; no banned words; a new climber's first station (start_flow.gd):
## the arrival's bar, each phase going on to the next after its stars (a
## phase left from the pause menu doesn't), the Grace, the station's tour and
## on to the train. Run by smoke_test.gd (_part_tests); `t` is the smoke
## test.

const Tutorial := preload("res://scripts/tutorial.gd")
const Stations := preload("res://scripts/stations.gd")
const Training := preload("res://scripts/training.gd")
const Travel := preload("res://scripts/travel.gd")
const Renown := preload("res://scripts/renown.gd")
const Entity := preload("res://scripts/entity.gd")
const Talk := preload("res://scripts/entity_talk.gd")
const Help := preload("res://scripts/entity_help.gd")
const Offhand := preload("res://scripts/offhand.gd")
const ItemPool := preload("res://scripts/item_pool.gd")
const Gear := preload("res://scripts/gear.gd")
const Registry := preload("res://scripts/data_registry.gd")
const ProfileScript := preload("res://scripts/profile.gd")
const Weapons := preload("res://scripts/weapons.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const ORDER := ["walk", "jump", "roll", "finisher", "fists", "ranged", "wand", "power", "parry", "block", "belt", "mark"]
const STEPS1 := ["course", "weapons", "offhand", "guard", "belt", "mark"]
## The pasts and loadouts that must all finish it: [what, melee, ranged].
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
	await _phase2(main)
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


# --- what it is ------------------------------------------------------------------------------

func _structure() -> void:
	t._check(Tutorial.PHASES.size() == 3 and Tutorial.steps_of(0).map(func(s): return s["id"]) == STEPS1, "three phases; phase 1's steps: %s" % [Tutorial.steps_of(0).map(func(s): return s["id"])])
	var ok_six := true
	for ph in 3:
		var n := Tutorial.steps_of(ph).size()
		ok_six = ok_six and (n == 3 or n % 6 == 0)
	t._check(ok_six and Tutorial.count() == 12, "each phase's steps count by sixes or are three (%d in all)" % Tutorial.count())
	var ids: Array = Tutorial.parts_of(0).map(func(d): return String(d["id"]))
	t._check(ids == ORDER, "phase 1's parts, in order: %s" % [ids])
	var at := func(id): return ORDER.find(id)
	t._check(at.call("finisher") < at.call("fists") and at.call("fists") < at.call("ranged") and at.call("ranged") < at.call("wand"), "the weapons in the owner's order: melee, unarmed, ranged, off-hand")
	for id in ["wand", "power", "block"]:
		t._check(bool(Tutorial.parts_of(0)[ORDER.find(id)].get("free_hand", false)), "%s: done with a free hand (a two-handed melee weapon gives way to a lent sword)" % id)
	var course: Array = Tutorial.parts_of(0).slice(0, 3)
	t._check(not (course[0].get("hazards", []) as Array).is_empty() and course[1].has("chasm") and String(course[1].get("must", "")) == "jump"
		and String(course[2].get("must", "")) == "roll" and (course[2].get("hazards", []) as Array).any(func(h): return String(h["kind"]) == "dart"),
		"the course: spike plates to walk round, a gap to jump, darts to roll through")
	var p2: Array = Tutorial.parts_of(1).map(func(d): return String(d["kind"]))
	t._check(p2 == ["reach", "puzzle", "fell", "fell"] and bool(Tutorial.parts_of(1)[3].get("casters", false)), "phase 2: a trap hall, a puzzle, creatures, marked casters (%s)" % [p2])
	t._check(Tutorial.CASTERS.map(func(c): return int(c["marks"][0][2])) == [1, 2] and Tutorial.CASTERS.all(func(c): return float(c.get("wind", 1.0)) > 1.0), "the casters: a step 1 and a step 2 mark, slow to wind up")
	t._check(Tutorial.BOUTS.size() == 3 and (Tutorial.BOUTS[0]["marks"] as Array).is_empty() and (Tutorial.BOUTS[1]["marks"] as Array).is_empty()
		and String(Tutorial.BOUTS[0]["weapon"]) != String(Tutorial.BOUTS[1]["weapon"]) and int(Tutorial.BOUTS[2]["marks"][0][2]) == 6,
		"the final: two unmarked rivals with different weapons, then one marked at step 6")
	for d in Tutorial.PARTS:
		var ok: bool = String(d.get("goal", "")) != "" and String(d.get("say", "")).length() > 40 and (String(d["kind"]) == "bout" or String(d.get("hint", "")).length() > 20)
		t._check(ok, "%s: a goal, a hint and the Entity's word" % d["id"])
	t._check(Tutorial.FEATS.size() == 6, "six feats")
	var gives: Array = Tutorial.REWARDS.map(func(r): return String(r["give"]))
	t._check(gives.all(func(g): return g in ["vial", "scroll", "piece", "tinctures"]) and gives.size() == 4, "the rewards are the old first tournament's, no more (%s)" % [gives])
	t._check(Tutorial.PRACTICE_MARK.size() == 6 and Tutorial.PRACTICE_MARK.values().all(func(b): return load("res://scripts/bonds.gd").BONDS.has(b)), "a practice mark for every home tower")


## Stars and feats from a run.
func _scoring() -> void:
	t._check(Tutorial.stars_for(0, false, 0, 1.0) == 0, "not finished: no stars")
	t._check(Tutorial.stars_for(0, true, 99, 9999.0) == 1, "finished: one star")
	t._check(Tutorial.stars_for(0, true, int(Tutorial.STARS[0]["few"]), 9999.0) == 2, "few hits: two")
	t._check(Tutorial.stars_for(0, true, 0, 10.0) == 3 and Tutorial.stars_for(0, true, 0, float(Tutorial.STARS[0]["par"]) + 1.0) == 2, "clean and quick: three (slow: two)")
	t._check(Tutorial.stars_for(2, true, 0, 10.0, 2) == 1 and Tutorial.stars_for(2, true, 0, 10.0, 3) == 3, "the final: more than one star only with all three beaten")
	t._check(Tutorial.feats_for(1, {"hits": 0, "puzzle": true, "fails": 0}).has("first_try") and not Tutorial.feats_for(1, {"hits": 0, "puzzle": true, "fails": 1}).has("first_try"), "first try: the bells with no wrong note")
	t._check(Tutorial.feats_for(2, {"hits": 0, "beaten": 3}).has("flawless") and not Tutorial.feats_for(2, {"hits": 1, "beaten": 3}).has("flawless") and Tutorial.feats_for(2, {"hits": 1, "beaten": 3}).has("champion"), "flawless and champion")
	t._check(Tutorial.feats_for(0, {"hits": 2, "parries": 6, "perfects": 3}) == ["glint", "perfect"], "glint reader and perfect timing")


## Old saves: basic training done -> phase 1 done; the old first tournament
## done -> all three done, its rewards as given; part way through old basic
## training -> phase 1 fresh; skipped -> the final next.
func _old_saves() -> void:
	var a = _fresh_profile()
	Renown.state(a)["tutorial"] = {"step": 0, "done": true, "skipped": false}
	t._check(Tutorial.phase_done(a, 0) and not Tutorial.phase_done(a, 1) and Tutorial.next_phase(a) == 1 and Tutorial.earned_title(a), "an old save with basic training done: phase 1 done, the obstacle course next")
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
	var StarRow = load("res://scripts/station_page.gd").StarRow
	var stars: Array = menu.station_page.card.find_children("*", "Control", true, false).filter(func(c): return is_instance_of(c, StarRow))
	t._check(stars.size() == 3, "...each phase's stars on the card (%d rows)" % stars.size())
	var want_skip := Tutorial.can_skip(prof)
	t._check(want_skip == (Training.can_skip(prof) or Tutorial.experienced()) and not Training.can_skip(prof), "before the Grace only an experienced player may skip it")
	t._check(_buttons(menu, "station_do", "skip").size() == (1 if want_skip else 0), "...and the card shows Skip only then")
	var begin: Array = _buttons(menu, "station_do", "phase_1")
	t._check(begin.size() == 1 and not Help.missing(begin[0]), "Begin phase 1 explains itself")
	var renown0 := Renown.points(prof)
	if begin.size() == 1:
		begin[0].pressed.emit()
	await t._frames(3)
	var p = main.player
	var tut = arena.tut
	t._check(arena.on and String(arena.ev.get("type", "")) == "basics" and tut != null and tut.phase == 0 and tut.i == 0 and not main.on_train and not menu.is_open(), "Begin: phase 1 starts in the arena at its first part")
	t._check(main.hall != null and is_instance_valid(main.hall) and String(main.hall.tower) == "kraken", "...on a floor of the home tower (floor 1's hall in its style)")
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
		var want_step: int = STEPS1.find(String(tut.step()["step"])) + 1
		t._check(not chip.is_empty() and String(chip[0]["text"]).contains("Step %d of 6" % want_step) and not String(chip[0]["text"]).contains("{") and bool(chip[0].get("wrap", false)), "%s: the line at the top says the step and what to do, whole, in your keys (%s)" % [id, chip[0]["text"] if not chip.is_empty() else ""])
		await _do(main, id)
		await _phys(3)
		if k < ORDER.size() - 1:
			t._check(arena.on and arena.tut != null and arena.tut.i == k + 1, "%s: done, on to the next part at once" % id)
		stayed = stayed and arena.on and not main.on_train and not menu.is_open()
		if not arena.on:
			break
	t._check(stayed, "the whole phase ran in one sitting")
	t._check(arena.done and arena.result_stars == 3, "the last part done ends the phase, its stars shown (%d)" % arena.result_stars)
	t._check(p.bonds.is_empty(), "the practice mark is gone")
	await _wait_done(main)
	p.iframes = 0.0
	t._check(Tutorial.phase_done(prof, 0) and Tutorial.stars(prof, 0) == 3 and Tutorial.feat_done(prof, "untouched"), "phase 1 done: three stars, a feat (no hit)")
	t._check(Stations.LESSON_ORDER.all(func(id): return Stations.lesson_state(prof, id) == 1), "...every part of the old basic training marked done")
	t._check(Renown.points(prof) == renown0 + Stations.LESSON_REWARD, "...its renown paid once (%d)" % (Renown.points(prof) - renown0))
	t._check(menu.page == "station" and menu.station_page.stop == "gym" and not menu.station_page.lines.is_empty(), "back at Training, the result on its card")
	t._check(_buttons(menu, "station_do", "phase_2").size() == 1 and _buttons(menu, "station_do", "phase_1").size() == 1, "...phase 2 now open, phase 1 to play again")
	t._check(Offhand.piece(p).is_empty() and main.traps.is_empty() and main.chasms.is_empty(), "nothing lent is kept, no trap or gap left")


## Does one part's action (the way the game's own buttons would leave it),
## after checking that the wrong thing doesn't count.
func _do(main, id: String) -> void:
	var arena = main.arena
	var tut = arena.tut
	var p = main.player
	p.sta = p.max_sta
	match id:
		"walk":
			t._check(arena.posts.size() == 1 and main.traps.size() == 3 and tut.hazards.size() == 3 and main.traps.all(func(tr): return String(tr["kind"]) == "spikes" and not bool(tr["hidden"])), "walk: one lit post, three spike plates, never hidden, outlined")
			p.global_position = arena.posts[0]
			await _phys()
		"jump":
			t._check(main.chasms.size() == 1 and main.traps.is_empty(), "jump: a gap across the hall (the plates gone)")
			p.global_position = arena.posts[0]
			await _phys(2)
			t._check(tut.i == 1, "jump: reaching the post without a jump doesn't count")
			p.jump_vel = Vector2(120, 0)
			p.jump_t = 0.3
			await _phys()
			p.jump_t = 0.0
			await _phys()
		"roll":
			t._check(main.traps.size() == 2 and main.traps.all(func(tr): return String(tr["kind"]) == "dart") and float(main.traps[0]["warn"]) >= 0.8, "roll: two dart slots, a little longer to warn")
			p.global_position = arena.posts[0]
			await _phys(2)
			t._check(tut.i == 2, "roll: reaching the post without a roll doesn't count")
			p.roll_t = 0.3
			await _phys()
			p.roll_t = 0.0
			await _phys()
		"finisher":
			t._check(main.chasms.is_empty() and main.traps.is_empty() and arena.dummies.size() == 2, "finisher: the course cleared, two dummies close by")
			var melee := String(p.gear_id("melee"))
			t._check(tut.words(tut.step(), "say").contains(String(Weapons.WEAPONS[melee]["name"]).to_lower()), "finisher: the Entity names your melee weapon")
			p.pending_weapon = ""
			p.weapon = melee
			var chain: Array = Offhand.chain(p, p.wdata()["combo"])
			_face(p, arena.dummies[0])
			p.combo = 0
			p.combo_t = 0.0
			for i in chain.size() - 1:
				p.attack_cd = 0.0
				p._melee()
				_face(p, arena.dummies[0])
				await _phys()
			t._check(tut.i == 3 and tut.n == 0, "finisher: plain blows aren't a finisher")
			p.attack_cd = 0.0
			p._melee()
			await _phys()
		"fists":
			p.weapon = String(p.gear_id("melee"))
			arena.dummies[0].take_hit(1.0, Vector2.ZERO)
			await _phys()
			t._check(tut.n == 0, "fists: a melee weapon's hit doesn't count")
			p.weapon = "fists"
			p.swing = p.wdata()["combo"][0]
			for i in 2:
				_face(p, arena.dummies[0], 22.0)
				p.attack_cd = 0.0
				p.combo_t = 0.0
				p._melee()
				await _phys()
		"ranged":
			var rid := String(p.gear_id("ranged"))
			var w: Dictionary = Weapons.WEAPONS.get(rid, {})
			t._check(arena.dummies.size() == 2 and arena.dummies[0].position.y < main.OPEN_ROOM.position.y + 160.0, "ranged: two far dummies")
			p.weapon = String(p.gear_id("melee"))
			arena.dummies[0].take_hit(1.0, Vector2.ZERO)
			await _phys()
			t._check(tut.n == 0, "ranged: a melee hit doesn't count")
			p.weapon = rid
			p.global_position = arena.dummies[0].position + Vector2(0, 120)
			p.aim = Vector2.UP
			p.attack_cd = 0.0
			p.reload_t = 0.0
			if String(w.get("kind", "")) == "bow":
				p.last_draw_full = false
				arena.dummies[0].take_hit(1.0, Vector2.ZERO)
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
			t._check(tut.i == ORDER.find("wand"), "ranged: a %s's %s on a far dummy is the part done" % [rid, "full draw" if String(w.get("kind", "")) == "bow" else "shot"])
		"wand":
			t._check(Offhand.use_of(Offhand.piece(p)) == "wand", "wand: a wand is lent")
			t._check(not Offhand.two_handed(String(p.gear_id("melee"))), "wand: a one-handed melee weapon to hold (%s)" % p.gear_id("melee"))
			p.off_cd = 0.0
			Offhand.cast(p)
			await _phys()
			t._check(tut.i == ORDER.find("wand"), "wand: with the ranged weapon still in hand it isn't done")
			p.off_cd = 0.0
			await _phys()
			p.weapon = String(p.gear_id("melee"))
			Offhand.cast(p)
			await _phys()
		"power":
			t._check(ItemPool.carried(main) >= float(tut.step()["carry"]) - 0.01, "power: a little essence is carried to power with")
			p.off_cd = 0.0
			t._check(ItemPool.prime(p) == "offhand", "power: holding the off-hand button primes the wand")
			Offhand.cast(p)
			await _phys()
		"parry":
			var foes: Array = tut.foes()
			t._check(foes.size() == 1 and String(foes[0].kind) == "knight" and float(foes[0].dmg) > 0.0, "parry: a soft knight whose blows glint first")
			for i in 2:
				p.on_parry.emit(null, false)
			await _phys()
		"block":
			t._check(Offhand.use_of(Offhand.piece(p)) == "shield", "block: the wand swapped for a shield")
			var foes: Array = tut.foes()
			if foes.is_empty():
				return
			var k = foes[0]
			p.aim = (k.global_position - p.global_position).normalized()
			p.parry_t = 0.0
			p.attack_cd = 0.0
			p.roll_t = 0.0
			p.jump_t = 0.0
			p.cast_t = 0.0
			p.guard_force = true
			var left: float = Offhand.block(p, 10.0, k)
			p.guard_force = false
			t._check(left >= 0.0 and left < 10.0, "block: held parry with a shield cuts the blow (%.1f of 10)" % left)
			await _phys()
		"belt":
			t._check(p.hp < p.max_health() and p.item_count("draught") >= 1 and p.item_count("stamina") >= 1, "belt: hurt a little, with vials on the belt")
			p.item_sel = "stamina"
			p.use_item()
			await _phys()
			t._check(tut.i == ORDER.find("belt"), "belt: an item used without the wheel isn't enough")
			p.ring_open = true
			await _phys()
			p.ring_open = false
			p.item_sel = "draught"
			p.use_item()
			await _phys()
		"mark":
			var part: String = tut.mark_part
			t._check(part != "" and p.bonds.has(part) and String(p.bonds[part].id) == String(Tutorial.PRACTICE_MARK["kraken"]) and main.profile.bonds.is_empty(), "mark: a practice mark lent on the %s (the climber's own record untouched)" % part)
			t._check(tut.words(tut.step(), "say").contains("Regard") and tut.words(tut.step(), "say").contains("stair") and not tut.words(tut.step(), "goal").contains("{"), "mark: the Entity explains marks (the Regard, growing from use, refilling at stairs)")
			p.spells_cast += 1  # (a cast of it: player.gd _release_cast counts them)
			await _phys()


func _face(p, d, gap := 30.0) -> void:
	p.global_position = d.position + Vector2(0, gap)
	p.aim = Vector2.UP


# --- every past and loadout ---------------------------------------------------------------------

## Each loadout plays phase 1 from its weapons step to its end: the parts
## adapt to the weapons (lent where one is missing or needs both hands),
## and everything lent goes back afterward.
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
		var why: String = arena.start(Stations.basics_event("kraken", 0, 1))
		await t._frames(3)
		var tut = arena.tut
		t._check(why == "" and arena.on and tut != null and tut.i == first, "%s: Resume at step 2 starts at the weapons" % what)
		if tut == null:
			continue
		var want_lent: Array = ([] if lo[1] != "" else ["melee"]) + ([] if lo[2] != "" else ["ranged"])
		t._check(tut.lent_weapons == want_lent and p.gear_id("melee") != "" and p.gear_id("ranged") != "", "%s: only the missing weapons are lent (%s)" % [what, tut.lent_weapons])
		p.iframes = 999.0
		p.mouse_aim = false
		for k in range(first, ORDER.size()):
			if not arena.on or arena.tut == null or arena.tut.i != k:
				t._check(false, "%s: part %d is %s" % [what, k + 1, ORDER[k]])
				break
			if ORDER[k] == "wand":
				var two: bool = lo[1] != "" and Offhand.two_handed(String(lo[1]))
				t._check(tut.two_w == (String(lo[1]) if two else ""), "%s: %s" % [what, "the two-handed weapon gives way to a lent sword" if two else "your own melee weapon leaves a hand free"])
				if two:
					var say: String = tut.words(tut.step(), "say")
					t._check(p.gear_id("melee") == "sword" and say.contains(String(Weapons.WEAPONS[String(lo[1])]["name"]).to_lower()) and say.contains("both hands") and not say.contains("{two_w}"),
						"%s: the Entity says it needs both hands, and lends a sword" % what)
			await _do(main, ORDER[k])
			await _phys(3)
		t._check(arena.done, "%s: the phase completes" % what)
		await _wait_done(main)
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
	# The HUD: the off-hand's coin at the weapon slot's corner, its card saying why.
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
	Offhand.tick(p, 0.0)  # (player.gd _tick_timers, each frame in a climb)
	t._check(p.has_meta("two_told"), "...the first time one puts the off-hand away in a climb")
	p.gear["melee"] = keep["melee"]
	p.gear["offhand"] = keep["offhand"]
	p.weapon = String(keep["weapon"])
	p.refresh_gear()


# --- phase 2: the obstacle course --------------------------------------------------------------

func _phase2(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var p = main.player
	var why: String = Tutorial.start_next(main, "kraken")
	await t._frames(3)
	var tut = arena.tut
	t._check(why == "" and tut != null and tut.phase == 1 and String(tut.step()["id"]) == "traps", "phase 2 begins: the trap hall")
	if tut == null:
		return
	p.iframes = 999.0
	var kinds: Array = main.traps.map(func(tr): return String(tr["kind"]))
	t._check(kinds.has("sluice") and kinds.has("spikes") and kinds.has("flame"), "a sweeping sluice, spike plates and a flame vent (%s)" % [kinds])
	t._check(main.hall != null and is_instance_valid(main.hall), "...on the home tower's hall")
	p.global_position = arena.posts[0]
	await _phys(3)
	t._check(String(tut.step()["id"]) == "puzzle" and main.puzzle != null and String(main.puzzle.kind) == "bells" and int(main.puzzle.tier) == 1, "the post reached: the Hall of Bells, an easy one (tier 1)")
	main.puzzle.fail("test")
	await _phys(2)
	t._check(tut.fails == 1, "a wrong note is counted (no first try)")
	for e in main.puzzle.ambushers.duplicate():
		if is_instance_valid(e):
			e.submerged = false
			e.take_hit(999999.0, Vector2.ZERO)
	main.puzzle.locked = false
	main.puzzle.solve()
	await _phys(3)
	t._check(String(tut.step()["id"]) == "creatures" and not main.stair_open, "solved: on to the creatures; no stair opens in the arena")
	var starter: Array = load("res://scripts/tournaments.gd").location("kraken")["starter"]
	var mk: Array = tut.mobs.filter(func(e): return is_instance_valid(e)).map(func(e): return String(e.kind))
	t._check(mk == starter[0], "summoned creatures: the home station's own (%s)" % [mk])
	for w in 2:
		for e in tut.mobs.duplicate():
			if is_instance_valid(e):
				e.submerged = false
				e.take_hit(999999.0, Vector2.ZERO)
		await _phys(3)
	t._check(String(tut.step()["id"]) == "casters", "every wave felled: on to the marked casters")
	var casters: Array = tut.mobs.filter(func(e): return is_instance_valid(e) and String(e.kind) == "rival")
	var steps: Array = casters.map(func(c): return int(c.bonds_held[0][2]) if not (c.bonds_held as Array).is_empty() else 0)
	t._check(casters.size() == 2 and steps == [1, 2] and casters.all(func(c): return float(c.spell_wind_k) > 1.0 and not (c.spells as Array).is_empty()), "two casters, a step 1 and a step 2 mark, their spells slow to wind up (%s)" % [steps])
	for c in casters:
		c._yield()
	await _phys(3)
	t._check(arena.done, "both yield: the phase is done")
	await _wait_done(main)
	p.iframes = 0.0
	t._check(Tutorial.phase_done(prof, 1) and not Tutorial.feat_done(prof, "first_try") and Training.closed(prof), "phase 2 done (a wrong note: no First try feat), still no Grace")
	t._check(main.puzzle == null or String(main.puzzle.kind) == "", "the puzzle is cleared away")


# --- phase 3: the final --------------------------------------------------------------------------

func _final(main) -> void:
	var prof = main.profile
	var arena = main.arena
	var p = main.player
	var why: String = Tutorial.start_next(main, "kraken")
	await t._frames(3)
	var tut = arena.tut
	t._check(why == "" and tut != null and tut.phase == 2, "the final begins")
	if tut == null:
		return
	var seen: Array = []
	for k in 3:
		p.iframes = 999.0
		await t._until(func(): return tut.bout_body != null, 5.0)
		var o = tut.bout_body
		if o == null:
			t._check(false, "bout %d: a rival steps up" % (k + 1))
			break
		seen.append({"weapon": String(o.w_id), "marks": (o.bonds_held as Array).map(func(b): return int(b[2])), "name": String(o.rival_name)})
		if k == 0:
			p.hp -= 30.0  # (a blow lands: counted)
			await _phys(2)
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
	t._check(arena.on and arena.tut.step_at() == 1, "the course done, on to step 2")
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
	t._check(arena.on and arena.tut != null and arena.tut.step_at() == 1 and String(arena.tut.step()["id"]) == "finisher", "Resume: back in at the step it stopped before")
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
	var SF = load("res://scripts/start_flow.gd")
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
	t._check(go.size() == 1 and go[0].text == String(SF.TEXT["go_phase"]) % String(Tutorial.PHASES[1]["short"]), "...Begin for the obstacle course")
	if go.size() == 1:
		go[0].pressed.emit()
	await t._frames(3)
	t._check(arena.on and arena.tut != null and arena.tut.phase == 1, "...which starts phase 2")
	# Left from the pause menu: the plain gym card, with Resume.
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
		if String(d["kind"]) in ["bout", "mark"]:
			continue
		for lo in [["shortbow", ""], ["flintlock", ""], ["crossbow", ""], ["sling", "war_hammer"]]:
			var all := _said(d, "say", lo[0], lo[1]) + " " + _said(d, "goal", lo[0], lo[1]) + " " + _said(d, "hint", lo[0], lo[1])
			var keys := Entity.fill_keys(all, "keys")
			var pad := Entity.fill_keys(all, "pad")
			var touch := Entity.fill_keys(all, "touch")
			t._check(not keys.contains("{") and not pad.contains("{") and not touch.contains("{"), "%s (%s): every key and weapon named for keys, a controller and touch" % [d["id"], lo[0]])
	var p1: Array = Tutorial.parts_of(0)
	var touch_words := {"roll": "Roll", "jump": "Jump", "parry": "Parry", "fists": "Swap", "ranged": "Swap", "wand": "Off-hand", "belt": "Item"}
	for id in touch_words:
		var d: Dictionary = p1[ORDER.find(id)]
		t._check(Entity.fill_keys(String(d["say"]), "touch").contains(touch_words[id]), "%s: the touch prompt names the %s button" % [id, touch_words[id]])
	var rd: Dictionary = p1[ORDER.find("ranged")]
	t._check(_said(rd, "goal", "shortbow").contains("full draw"), "a bow: a full draw (%s)" % _said(rd, "goal", "shortbow"))
	t._check(_said(rd, "say", "flintlock").contains("reload") and _said(rd, "say", "revolver").contains("6 shots"), "a pistol: its shots and reload explained")
	t._check(_said(rd, "goal", "crossbow").contains("fire") and _said(rd, "goal", "sling").contains("whirl"), "a crossbow fires; a sling whirls")
	var od: Dictionary = p1[ORDER.find("wand")]
	t._check(_said(od, "say", "shortbow").contains("both hands") and _said(od, "say", "shortbow", "war_hammer").contains("war hammer"), "the off-hand part says two-handed weapons leave no hand free")


# --- the Entity, help, the Data editor, words -----------------------------------------------------

func _words(main) -> void:
	for id in ["first_phase1", "first_phase2", "first_phase3", "first_tournament", "basic_training"]:
		t._check(Entity.TIPS.has(id) and String(Entity.TIPS[id]["tip"]).length() <= 170 and String(Entity.TIPS[id]["more"]).length() > 100, "the Entity's first word and more: %s" % id)
	var said := Talk.line_for(main, "how_training")
	t._check(said.contains("phases") and said.contains("practice mark") and not said.contains("{"), "'How does it work?' explains the three phases")
	var grace := Talk.line_for(main, "how_grace")
	t._check(grace.contains(str(Tutorial.count())) and grace.contains("stars") and not grace.contains("{"), "...and the Grace and the rewards")
	for k in ["pick:basics", "pick:first", "station_do:phase_1", "station_do:phase_2", "station_do:phase_3", "station_do:restart", "station_do:skip"]:
		t._check(Help.HELP.has(k), "button help: %s" % k)
	var tables: Array = []
	for s in Registry.SECTIONS:
		tables.append_array(s.get("tables", []))
	t._check(tables.has("tutorial/PARTS") and tables.has("tutorial/TEXT") and tables.has("tutorial/STARS") and tables.has("tutorial/REWARDS"), "its parts, stars, rewards and words are in the Data editor")
	var all := JSON.stringify([Tutorial.PHASES, Tutorial.PARTS, Tutorial.FEATS, Tutorial.BOUTS, Tutorial.TEXT, Entity.TIPS["basic_training"], Entity.TIPS["first_tournament"], Entity.TIPS["first_phase1"],
		Entity.TIPS["first_phase2"], Entity.TIPS["first_phase3"], Entity.TIPS["training"], said, grace]).to_lower()
	var re := RegEx.create_from_string("\\b(" + "|".join(BANNED) + ")\\b")
	t._check(re.search(all) == null, "no banned words in the first tournament")
	var readme := FileAccess.get_file_as_string("res://README.md")
	t._check(readme.contains("three phases") and readme.contains("obstacle course"), "the README explains the three phases")
