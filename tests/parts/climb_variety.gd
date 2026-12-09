extends RefCounted
## Variety between climbs:
##   starting from a camp (camp_start.gd, engine_page.gd, main.gd choose_tower):
##     never on the first climb, only camps reached in that tower (an old
##     save's from its best floor), past floor 6 only after the Regard and a
##     won Proving there; the climb starts on the floor after the camp with
##     the camps below given up, pays only for the floors climbed; the
##     Engine shows the choice with the Entity's help
##   floor 1 varies after the first climb (floors.gd first_vary, first_hall.gd
##     variant): still four weak monsters from the tower's floor 1-2 kinds,
##     one of six halls, the cover clear and everything reachable; the first
##     climb's hall unchanged
##   what you've seen (climb_memory.gd): a short rolling history; seen tasks,
##     scenarios, puzzles and rooms weigh less; a tower's own scenario drops
##     from 3 once seen; it is saved
##   wider floors 2-3 (every tower has a middle monster on floor 2) and the
##     Chimera's slimes as rare as intended
##   inscription stones in story order, and a rare, kind rival meeting on the
##     bondless first climb
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const CampStart := preload("res://scripts/climb/camp_start.gd")
const Memory := preload("res://scripts/climb/climb_memory.gd")
const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Hall := preload("res://scripts/world/first_hall.gd")
const Train := preload("res://scripts/train/train.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")
const Scenarios := preload("res://scripts/world/scenarios.gd")
const Ins := preload("res://scripts/world/inscriptions.gd")
const Rv := preload("res://scripts/climb/rivals.gd")
const Unbound := preload("res://scripts/growth/unbound.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const TestRun := preload("res://scripts/core/test_run.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t
var main
var P = load("res://scripts/core/profile.gd")


func run(smoke) -> void:
	t = smoke
	print("climb variety: camps to start from, floor 1, what you've seen, floors 2-3, stones, a first rival")
	_camp_rules()
	_memory()
	_mix()
	_stones()
	_first_rival()
	await _camp_start_live()
	await _engine()
	await _floor_one()
	await _stone_live()
	Floors.first_vary = -1
	Memory.recent = []
	_words()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _fresh_profile():
	var p = P.new()
	p.saving = false
	return p


# --- starting from a camp: the rules --------------------------------------------------

func _camp_rules() -> void:
	var p = _fresh_profile()
	p.record["best"] = {"kraken": 9}
	_check(CampStart.starts(p, "kraken") == [1], "the first climb always starts on floor 1, whatever is reached (%s)" % [CampStart.starts(p, "kraken")])
	p.regarded = true
	_check(CampStart.starts(p, "kraken") == [1, 4], "after the Regard: an old save's camps come from its best floor, but past floor 6 only with the Proving won (%s)" % [CampStart.starts(p, "kraken")])
	p.note_proving("kraken")
	_check(CampStart.starts(p, "kraken") == [1, 4, 7], "...with the Proving won there, the camp after floor 6 too (camp 9 not yet: best floor 9) (%s)" % [CampStart.starts(p, "kraken")])
	_check(CampStart.starts(p, "gryphon") == [1], "...only in the tower where it was reached")
	CampStart.note(p, "gryphon", 3)
	_check(CampStart.reached(p, "gryphon") == 3 and CampStart.starts(p, "gryphon") == [1, 4], "a camp stood at is kept with the climber (%s)" % [p.memory.get("camps", {})])
	CampStart.note(p, "gryphon", 6)
	_check(CampStart.starts(p, "gryphon") == [1, 4], "...one past the Proving waits for the Proving won in that tower")
	_check(CampStart.start_floor(p, "gryphon", 7) == 1 and CampStart.start_floor(p, "gryphon", 4) == 4 and CampStart.start_floor(p, "gryphon", 5) == 1, "asking for a start that isn't open starts on floor 1")
	var u = _fresh_profile()
	Unbound.become(u)
	u.regarded = false
	CampStart.note(u, "wyvern", 3)
	_check(CampStart.starts(u, "wyvern") == [1, 4], "the Unbound may start from a camp too")
	_check(CampStart.any_open(p) and not CampStart.any_open(_fresh_profile()), "any_open says when the Engine shows the choice")
	# Pay and renown count only the floors climbed (slow growth: nothing makes up for the rest).
	_check(Train.climb_pay(6, 6, 1) == 6 * int(Train.CLIMB_PAY["per_floor"]) and Train.climb_pay(6, 6, 4) == 3 * int(Train.CLIMB_PAY["per_floor"]) and Train.climb_pay(6, 0, 4) < Train.climb_pay(6, 0, 1),
		"a climb from a camp is paid only for the floors it climbed (%d vs %d)" % [Train.climb_pay(6, 6, 4), Train.climb_pay(6, 6, 1)])
	var r1 = _fresh_profile()
	var r4 = _fresh_profile()
	Renown.on_climb_end(r1, "Test", 6, 6, false, 1)
	Renown.on_climb_end(r4, "Test", 6, 6, false, 4)
	_check(int(Renown.state(r4)["points"]) < int(Renown.state(r1)["points"]), "...and earns renown only for them (%d vs %d)" % [int(Renown.state(r4)["points"]), int(Renown.state(r1)["points"])])


## The real start: from the Engine's choice to the floor after the camp.
func _camp_start_live() -> void:
	await t._fresh_main()
	main = t.main
	var prof = main.profile
	main.floor_num = 3
	var kinds := {}
	for i in 40:
		kinds[main.rivals._meeting({})] = true
	_check(main.first_climb and kinds.keys().all(func(k): return k in Rv.RULES["first_kinds"]), "a rival met on the bondless first climb is a kind meeting: a trade or company, never a duel (%s)" % [kinds.keys()])
	main.choosing_tower = true
	prof.record["best"] = {"kraken": 5}
	main.choose_tower("kraken", 4)
	await t._frames(2)
	_check(main.floor_num == 1 and main.climb_from == 1, "the bondless first climb starts on floor 1 even when a camp is asked for")
	prof.regarded = true
	main.first_climb = false
	main.choosing_tower = true
	main.choose_tower("kraken", 4)
	await t._frames(2)
	_check(main.floor_num == 4 and main.climb_from == 4 and main.layout_on, "a later climb starts on floor 4, from the camp after floor 3 (floor %d)" % main.floor_num)
	_check(main.camps_done.has(3) and not main.camps_done.has(6), "...the camp below is given up with its floors (no camp card), the next ones wait (%s)" % [main.camps_done])
	var said: String = String(CampStart.TEXT["log"]) % 3
	_check(String(main.notices.current.get("title", "")) == String(CampStart.TEXT["banner"]) or main.notices.queue.any(func(b): return String(b.get("title", "")) == String(CampStart.TEXT["banner"])), "...and the banner says where you set out from")
	_check(main.notices.log.any(func(l): return String(l.get("text", "")) == said), "...kept in the Entity's log of the climb")
	main.choosing_tower = true
	main.choose_tower("kraken", 7)
	await t._frames(2)
	_check(main.floor_num == 1, "past floor 6 is refused without the Proving won there: floor 1")
	# Reaching a camp keeps it.
	main.floor_num = 3
	main.tower = "manticore"
	main.cards.enter_camp([])
	await t._frames(2)
	_check(CampStart.reached(prof, "manticore") == 3, "standing at a camp keeps it for later climbs in that tower")


## The Engine's placard: Floor 1 and each open camp above the lever, each with
## the Entity's help; the chosen one is where the lever departs from.
func _engine() -> void:
	await t._fresh_main()
	main = t.main
	var menu = main.menu
	var prof = main.profile
	prof.regarded = true
	main.first_climb = false
	prof.station = ""
	main.open_train()
	await t._frames(2)
	menu.train_car = "engine"
	menu.train_tower = ""
	menu.open("train")
	await t._frames(3)
	var tw: String = menu.train_tower
	_check(t._all_buttons(menu.train_page.roots["engine"]).filter(func(b): return b.has_meta("camp_start")).is_empty(), "no camp reached: the placard shows no start choice")
	prof.record["best"] = {tw: 4}
	menu.open("train")
	await t._frames(3)
	var starts: Array = t._all_buttons(menu.train_page.roots["engine"]).filter(func(b): return b.has_meta("camp_start"))
	_check(starts.size() == 2 and starts.all(func(b): return not Help.missing(b) and not Help.explain(menu, b).contains("{")), "a camp reached: Floor 1 and the camp, each with the Entity's help, filled in (%d)" % starts.size())
	_check(Travel_tips(prof).has("camp_start"), "...and the Engine's first-time words include it")
	var camp: Array = starts.filter(func(b): return int(b.get_meta("camp_start")) == 4)
	if camp.size() == 1:
		camp[0].pressed.emit()
		await t._frames(3)
	var lever: Array = t._car_buttons("depart", tw)
	_check(lever.size() == 1 and menu.train_page.engine.start_from() == 4, "...choosing the camp lights it, and the lever stays")
	if lever.size() == 1:
		lever[0].pressed.emit()
		await t._frames(3)
	_check(not main.on_train and main.floor_num == 4 and main.tower == tw, "pulling the lever departs from the chosen camp: floor 4 (floor %d)" % main.floor_num)


func Travel_tips(prof) -> Array:
	return load("res://scripts/train/travel.gd").engine_tips(prof)


# --- floor 1 after the first climb ---------------------------------------------------------

func _floor_one() -> void:
	# The first climb's floor 1 is exactly the approved hall.
	Floors.first_vary = -1
	var room: Rect2 = Rect2(80, 100, 1120, 530)
	var same := true
	for id in Towers.ORDER:
		var plan: Dictionary = Floors.build(1, room, Vector2(300, 365), Towers.TOWERS[id])
		var kinds: Array = plan["monsters"].map(func(m): return m[0])
		same = same and kinds == Array(Towers.TOWERS[id]["first"]) and plan["monsters"][0][1] == room.position + Vector2(680, 265) and int(plan["hall"].get("variant", 0)) == 0
	_check(same, "the first climb's floor 1: the tower's own four, in the familiar spots, the approved hall")
	# Later climbs: weak monsters from the floor 1-2 kinds, six halls.
	var bad: Array = []
	var variants := {}
	var kinds_seen := {}
	for id in Towers.ORDER:
		var pool := Floors.first_pool(Towers.TOWERS[id])
		for s in 36:
			Floors.first_vary = s * 7 + 3
			var plan: Dictionary = Floors.build(1, room, Vector2(300, 365), Towers.TOWERS[id])
			var kinds: Array = plan["monsters"].map(func(m): return m[0])
			variants[int(plan["hall"]["variant"])] = true
			var newer := kinds.filter(func(k): return int(Floors.MONSTERS[k]["from"]) >= 2).size()
			var most := 0
			for k in kinds:
				most = maxi(most, kinds.count(k))
				kinds_seen[id + ":" + String(k)] = true
			if kinds.size() != 4 or not kinds.all(func(k): return pool.has(k)) or newer > int(Floors.FIRST_VARY["newer"]) or most > int(Floors.FIRST_VARY["same"]):
				bad.append("%s %s" % [id, kinds])
	Floors.first_vary = -1
	_check(bad.is_empty(), "a later climb's floor 1: four monsters from the tower's floor 1-2 kinds, at most two newer, at most three of a kind (%s)" % [bad.slice(0, 4)])
	_check(variants.size() == Hall.VARIANTS and Hall.VARIANTS == 6, "...in one of six halls (%s)" % [variants.keys()])
	_check(Towers.ORDER.all(func(id): return kinds_seen.keys().filter(func(k): return String(k).begins_with(id + ":")).size() >= 3), "...and each tower's floor 1 varies its kinds")
	# In play: each hall's cover is clear, everything reachable, mirrored halls start on the other side.
	await t._fresh_main()
	main = t.main
	main.player.iframes = 9999.0
	var FH = load("res://tests/parts/first_hall.gd").new()
	FH.t = t
	FH.main = main
	var probs: Array = []
	for v in Hall.VARIANTS:
		var ids: Array = ["kraken", "wyvern", "chimera"] if v % 2 == 0 else ["gryphon", "manticore", "firebird"]
		for id in ids:
			Floors.first_vary = v + 6 * (11 + v)
			main.dev.dev_tower(id)
			await t._frames(2)
			for e in main.enemies():
				e.set_physics_process(false)
			var h = main.hall
			if h == null or not is_instance_valid(h) or main.floor_num != 1 or main.enemies().size() != 4:
				probs.append("%s v%d: no hall or not four" % [id, v])
				continue
			var mirrored := v >= 3
			if h.mirror != mirrored or (mirrored != (main.player_start.x > main.room.get_center().x)):
				probs.append("%s v%d: mirror %s, start %s" % [id, v, h.mirror, main.player_start])
			if main.pillars.size() != 3:
				probs.append("%s v%d: %d cover" % [id, v, main.pillars.size()])
			for pl in main.pillars:
				for at in [main.stair_pos, main.player_start] + main.enemies().map(func(e): return e.global_position):
					if pl["pos"].distance_to(at) <= float(pl["r"]) + 60.0:
						probs.append("%s v%d: cover at %s near %s" % [id, v, pl["pos"], at])
				if main.is_solid(pl["pos"]):
					probs.append("%s v%d: cover in a wall" % [id, v])
			var reach: Dictionary = FH._reachable(main.player_start)
			for g in [main.stair_pos] + main.enemies().map(func(e): return e.global_position):
				if not reach.has(FH._cell(g)):
					probs.append("%s v%d: %s cut off" % [id, v, g])
			if id == "kraken" and not main.puddles.is_empty() and not main.in_water(main.puddles[0]["pos"]):
				probs.append("kraken v%d: its pools aren't water" % v)
			if not Hall.dais_rect(main.room).has_point(main.stair_pos):
				probs.append("%s v%d: the stair is off the dais" % [id, v])
	Floors.first_vary = -1
	_check(probs.is_empty(), "every hall: four monsters, three low pieces of cover clear of the stair, start and monsters, all reachable, mirrored halls start on the right (%s)" % [probs.slice(0, 4)])
	# The climb decides: the first climb keeps the hall, a later one varies it.
	await t._fresh_main()
	main = t.main
	main.choosing_tower = true
	main.choose_tower("kraken")
	await t._frames(2)
	_check(Floors.first_vary == -1, "the bondless first climb's departure keeps floor 1 as it was")
	main.profile.regarded = true
	main.first_climb = false
	main.choosing_tower = true
	main.choose_tower("kraken")
	await t._frames(2)
	_check(Floors.first_vary >= 0 and main.floor_num == 1 and main.enemies().size() == 4, "a later climb's departure varies it (seed %d)" % Floors.first_vary)
	Floors.first_vary = -1


# --- what you've seen ------------------------------------------------------------------

func _memory() -> void:
	var p = _fresh_profile()
	Memory.attach(p)
	_check(Memory.factor("scenarios", "defend") == 1.0, "nothing seen: every weight as it was")
	for i in 8:
		Memory.new_climb(p)
	_check(Memory.seen_list(p).size() == Memory.HISTORY and Memory.HISTORY == 6, "a short rolling history: the last six climbs")
	Memory.note("scenarios", "defend")
	Memory.note("tasks", "slay")
	_check(Memory.factor("scenarios", "defend") < 0.5 and Memory.factor("scenarios", "collapse") == 1.0, "seen this climb: less likely (%.2f), never banned" % Memory.factor("scenarios", "defend"))
	Memory.new_climb(p)
	Memory.new_climb(p)
	Memory.new_climb(p)
	var f3: float = Memory.factor("scenarios", "defend")
	_check(f3 > 0.35 and f3 < 1.0, "...and a little likelier again with every climb since (%.2f)" % f3)
	for i in 6:
		Memory.new_climb(p)
	_check(Memory.factor("scenarios", "defend") == 1.0, "...until it's forgotten")
	# Picks favour the unseen.
	Memory.new_climb(p)
	Memory.note("rooms", "a")
	var got := {"a": 0, "b": 0}
	seed(4242)
	for i in 600:
		got[Memory.pick("rooms", ["a", "b"])] += 1
	_check(got["b"] > got["a"] * 2, "a seen room is picked less often than an unseen one (%s)" % [got])
	# Tasks.
	Objectives.climb_used.clear()
	var tid := "kraken"
	var table := {}
	for i in 1500:
		var k := Objectives.pick(3, tid)
		table[k] = int(table.get(k, 0)) + 1
	var top: String = table.keys()[0]
	for k in table:
		if int(table[k]) > int(table[top]):
			top = k
	var before := int(table[top])
	Memory.note("tasks", top)
	Memory.note("puzzles", top)
	var after := 0
	for i in 1500:
		if Objectives.pick(3, tid) == top:
			after += 1
	_check(after < before * 0.6, "a floor task seen lately comes up less (%s: %d -> %d of 1500)" % [top, before, after])
	# A tower's own scenario: weight 3, then as a shared one once seen.
	Memory.new_climb(p)
	var first := 0
	for i in 600:
		if Scenarios.order_for(3, "kraken")[0] == "flood":
			first += 1
	Memory.note("scenarios", "flood")
	var first_seen := 0
	for i in 600:
		var order: Array = Scenarios.order_for(3, "kraken")
		if order[0] == "flood":
			first_seen += 1
		if order.count("flood") != 1:
			first_seen = -9999
	_check(first > first_seen * 3 and first_seen > 0, "the tower's own scenario leads often, then rarely once seen (%d -> %d of 600), each kind once" % [first, first_seen])
	Memory.new_climb(p)
	Memory.new_climb(p)
	Memory.new_climb(p)
	_check(not Memory.seen_within("scenarios", "flood", Memory.OWN_RECENT), "...its weight comes back after %d climbs without it" % Memory.OWN_RECENT)
	# A real floor's plan is noted.
	Memory.new_climb(p)
	var plan: Dictionary = Floors.rooms_floor(4, Towers.TOWERS["gryphon"])
	Memory.note_plan(plan)
	var e: Dictionary = Memory.seen_list(p)[0]
	_check(Array(e["tasks"]).has(String(plan.get("objective", {}).get("kind", "?"))), "a planned floor's task is remembered (%s)" % [e["tasks"]])
	# Saved with the climber.
	var path := TestRun.path("user://climb_memory_test.cfg")
	p.save_path = path
	p.saving = true
	p.save()
	var again = P.new()
	again.save_path = path
	again.load_save()
	_check(again.memory.get("seen", []).size() == Memory.seen_list(p).size() and again.memory.get("seen", [])[0].get("tasks", []) == e["tasks"], "the history is saved and loads again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var old = P.new()
	old.save_path = TestRun.path("user://climb_memory_none.cfg")
	old.load_save()
	_check(old.memory.is_empty() and CampStart.reached(old, "kraken") == 0, "an old save remembers nothing yet, and has no camps beyond its best floors")
	Memory.attach(null)


# --- floors 2 and 3 ----------------------------------------------------------------------

func _mix() -> void:
	var thin: Array = []
	for id in Towers.ORDER:
		var mix: Dictionary = Towers.TOWERS[id]["weights"]
		var on2: Array = Floors.MONSTERS.keys().filter(func(k): return int(Floors.MONSTERS[k]["from"]) <= 2 and (not Floors.MONSTERS[k].get("only", false) or mix.has(k)))
		var middle: Array = on2.filter(func(k): return int(Floors.MONSTERS[k]["from"]) == 2 and mix.has(k))
		if on2.size() < 3 or middle.is_empty():
			thin.append("%s %s" % [id, on2])
	_check(thin.is_empty(), "every tower has a middle monster on floor 2 beside its first ones (%s)" % [thin])
	seed(777)
	var counts := {}
	for i in 3000:
		var k := Floors._pick(2, 99.0, 0, Towers.TOWERS["chimera"]["weights"])
		counts[k] = int(counts.get(k, 0)) + 1
	var share := float(counts.get("slime", 0)) / 3000.0
	_check(Towers.TOWERS["chimera"]["weights"].has("slime") and share < 0.12 and counts.get("thornhound", 0) > counts.get("slime", 0) * 4, "the Chimera's slimes are as rare as intended (%.0f%% of floor 2's picks)" % (share * 100.0))


# --- inscription stones --------------------------------------------------------------------

func _stones() -> void:
	var p = _fresh_profile()
	_check(Memory.next_stone(p, "gryphon") == 0, "a climber who has read nothing sees each tower's first stone first")
	Memory.read_stone(p, "gryphon", 0)
	_check(Memory.next_stone(p, "gryphon") == 1 and Memory.next_stone(p, "kraken") == 0, "...reading it, the next stone in that tower shows the second")
	Memory.read_stone(p, "gryphon", 4)
	_check(Memory.next_stone(p, "gryphon") == 1, "...a stone read out of order doesn't skip ahead")
	for i in range(1, 6):
		Memory.read_stone(p, "gryphon", i)
	_check(Memory.next_stone(p, "gryphon") == 0, "...once all six are read they come round again")


func _stone_live() -> void:
	await t._fresh_main()
	main = t.main
	main.dev.grant_test_bonds()
	main.player.iframes = 9999.0
	Ins.forced = true
	main.dev.dev_tower("manticore")
	await t._frames(2)
	var shown: Array = []
	for f in [5, 2, 4, 3, 7, 8, 5, 2]:
		main.dev.dev_floor(f)
		await t._frames(2)
		var st: Dictionary = main.inscriptions.stone
		if st.is_empty():
			continue
		shown.append(int(st["index"]))
		main.player.global_position = st["pos"] + Vector2(0, 20)
		await t._frames(6)
	Ins.forced = false
	_check(shown.size() >= 2 and range(shown.size()).all(func(i): return int(shown[i]) == i % 6), "stones show in story order whatever the floor (round again after six): %s on floors 5, 2, 4, 3, 7, 8, 5, 2" % [shown])


# --- a rival on the first climb -----------------------------------------------------------

func _first_rival() -> void:
	var p = _fresh_profile()
	var was_tests: bool = Rv.in_tests
	Rv.in_tests = true
	Rv.force = false
	Rv.new_climb(p, true)
	_check(Rv.climb_first and not Rv.climb_ok and not Rv.climb_owed, "the bondless first climb: no rival owed, but one may come")
	seed(1357)
	var met := 0
	var tried := 0
	var climbs_with := 0
	for c in 60:
		Rv.climb_met = 0
		for f in [2, 3, 4, 5]:
			tried += 1
			var n: int = Floors.rooms_floor(f, Towers.TOWERS[Towers.ORDER[c % 6]]).get("rivals", []).size()
			Rv.climb_met += n
			met += n
		climbs_with += mini(Rv.climb_met, 1)
	_check(met > 0 and climbs_with < 40 and Rv.climb_met <= int(Rv.RULES["first_per_climb"]), "...rarely: %d of 60 first climbs met one (%d floors)" % [climbs_with, tried])
	var over := 0
	for c in 30:
		Rv.climb_met = 1
		over += Floors.rooms_floor(3, Towers.TOWERS["kraken"]).get("rivals", []).size()
	_check(over == 0, "...and never a second one")
	Rv.new_climb(p, false)
	_check(not Rv.climb_first and Rv.climb_ok, "a later climb: rivals as usual")
	Rv.in_tests = was_tests
	Rv.climb_first = false
	Rv.climb_met = 0


# --- words ---------------------------------------------------------------------------------

func _words() -> void:
	_check(Entity.TIPS.has("camp_start") and Talk.DIALOGUE.has("how_camp_start") and Talk.DIALOGUE["how"]["choices"].has("how_camp_start"), "the Entity explains starting from a camp: a first-time line and a How does it work? topic")
	var words := JSON.stringify(CampStart.TEXT) + str(Entity.TIPS["camp_start"]) + JSON.stringify(Talk.DIALOGUE["how_camp_start"]) + String(Help.HELP["camp_start:camp"])
	var found: Array = BANNED.filter(func(w): return words.to_lower().contains(w))
	_check(found.is_empty(), "no banned words in the new words (%s)" % [found])
