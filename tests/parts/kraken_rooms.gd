extends RefCounted
## The Kraken's hand-built rooms (scripts/world/towers/kraken_rooms.gd, placed by
## scripts/world/tower_rooms.gd): every map is sound (rows, tiles, sizes, doorways
## on every side, the stair's spot), every room can be walked from any of
## its doorways without wading deep water (all its floor, its chest, its
## monsters' spots, its wheel; a sunken strongbox once drained), the counts
## go by sixes, the words are clean; over many floors every room is one of
## them, every floor can be finished (stair, rooms, locks, chests, wheels),
## calm rooms hold no creature, deep water keeps off what the floor needs,
## a room's waiting deepfin swims, and every kind of room turns up; in play
## the props, lanterns and timbers are there and the Entity explains the
## rooms. Run by smoke_test.gd (_part_tests).

const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Grid := preload("res://scripts/world/towers/water_wind_grid.gd")
const TR := preload("res://scripts/world/tower_rooms.gd")
const KR := preload("res://scripts/world/towers/kraken_rooms.gd")
const K := preload("res://scripts/world/towers/kraken_floor.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("kraken rooms: the maps")
	_maps()
	_walkable()
	print("kraken rooms: many floors")
	_floors()
	_rates()
	await _in_play()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Every map is sound; the counts and words.
func _maps() -> void:
	var probs: Array = TR.problems(KR)
	_check(probs.is_empty(), "every Kraken room's map is sound %s" % [probs])
	_check(KR.ROOMS.size() % 6 == 0, "the Kraken has rooms by sixes (%d)" % KR.ROOMS.size())
	var slots := {}
	for id in KR.ROOMS:
		slots[String(KR.ROOMS[id]["slot"])] = true
	var missing: Array = TR.SLOTS.filter(func(s): return not slots.has(s) and not (s in TR.OPTIONAL_SLOTS))  # (no chasms in the Kraken's tower)
	_check(missing.is_empty(), "every job has a room of its own %s" % [missing])
	var words_ok := true
	var named := true
	var bad_words: Array = []
	for id in KR.ROOMS:
		var def: Dictionary = KR.ROOMS[id]
		named = named and String(def.get("name", "")) != ""
		if String(def["slot"]) in TR.OWN_SLOTS:
			var th: Dictionary = Themes.get_theme(id)
			named = named and th.get("hand", false) and String(th["name"]) == String(def["name"]) and th.has("kind") and th.has("tint") and th.has("door")
			if String(def.get("kind", "")) in ["bad", "mixed", "good"]:
				named = named and String(def.get("sub", "")) != ""  # (a room with something in it says so)
		for w in BANNED:
			for txt in [String(def.get("name", "")), String(def.get("sub", ""))]:
				if RegEx.create_from_string("(?i)\\b" + w + "\\b").search(txt) != null:
					words_ok = false
					bad_words.append(id)
	_check(named, "every room has its name, and the rooms with a job their own theme (themes.gd get_theme)")
	_check(words_ok, "the rooms' words keep to the game's own terms %s" % [bad_words])
	var sets := {}
	for id in KR.ROOMS:
		if KR.ROOMS[id].has("set"):
			sets[KR.ROOMS[id]["set"]] = true
	_check(sets.keys().all(func(s): return load("res://scripts/world/traps.gd").THEME_KINDS.has(s)) and sets.size() == 3, "the trap rooms lay the Kraken's three trap sets %s" % [sets.keys()])


## Each room, every way it may be turned, walked from each of its doorways:
## all its floor is reached without wading deep water (or a sunken floor),
## its chest, monsters' spots, rising spots and wheel among it, the stair's
## spot in a stair room; a sunken strongbox is reached once its floor drains.
func _walkable() -> void:
	var bad: Array = []
	for id in KR.ROOMS:
		var def: Dictionary = KR.ROOMS[id]
		var flips: Array = [[false, false]]
		if TR.flips_x(def):
			flips.append([true, false])
		if TR.flips_y(def):
			flips.append([false, true])
			if TR.flips_x(def):
				flips.append([true, true])
		for f in flips:
			var d: Dictionary = TR.design(KR, def, f[0], f[1])
			var why := _walk_room(def, d)
			if why != "":
				bad.append("%s %s: %s" % [id, f, why])
				break
	_check(bad.is_empty(), "every room can be walked from each doorway without wading deep water %s" % [bad])


func _walk_room(def: Dictionary, d: Dictionary) -> String:
	var rows: Array = d["rows"]
	var size: Vector2i = d["size"]
	var marks: Dictionary = d["marks"]
	var wet := {}
	for m in ["deep", "sunken"]:
		for tt in marks.get(m, []):
			wet[tt] = true
	var walkable := func(tt: Vector2i, drained: bool) -> bool:
		if tt.x < 0 or tt.y < 0 or tt.x >= size.x or tt.y >= size.y:
			return false
		if wet.has(tt) and not (drained and not marks.get("deep", []).has(tt)):
			return false
		return ".M~wPL".contains(String(rows[tt.y])[tt.x])
	var floor_tiles: Array = []
	for y in size.y:
		for x in size.x:
			if walkable.call(Vector2i(x, y), false):
				floor_tiles.append(Vector2i(x, y))
	var need: Array = []
	for m in ["chest", "rise", "wheel"]:
		need.append_array(marks.get(m, []).filter(func(tt): return not wet.has(tt)))
	if String(def["slot"]) == "stair":
		need.append(Vector2i(size.x / 2, 1))
	for side in 4:
		for k in Rooms.door_slots(rows, side):
			var from: Vector2i = [Vector2i(k, 0), Vector2i(k, size.y - 1), Vector2i(0, k), Vector2i(size.x - 1, k)][side]
			for drained in [false, true]:
				var seen := {from: true}
				var stack: Array = [from]
				while not stack.is_empty():
					var tt: Vector2i = stack.pop_back()
					for dd in Grid.N4:
						var n: Vector2i = tt + dd
						if not seen.has(n) and walkable.call(n, drained):
							seen[n] = true
							stack.append(n)
				if not drained:
					for tt in floor_tiles + need:
						if not seen.has(tt):
							return "tile %s isn't reached from the doorway at side %d, %d" % [tt, side, k]
				else:
					for tt in marks.get("chest", []):
						if not seen.has(tt):
							return "its chest %s isn't reached even drained" % tt
	return ""


## Many floors: every room hand-built; finished (stair, rooms, locks,
## chests, wheels); calm rooms empty; deep water off what matters; deepfins
## in their water; every kind of room turns up.
func _floors() -> void:
	var tower: Dictionary = Towers.TOWERS["kraken"]
	TR.STATS = {"placed": 0, "fallback": 0, "failed": 0}
	var seen := {}
	var slots := {}
	var bad: Array = []
	var all_hand := true
	var calm_ok := true
	var dry_ok := true
	var fins := 0
	var fin_rooms := 0
	var wheels := 0
	var t0 := Time.get_ticks_msec()
	for k in 60:
		var fl: int = [2, 3, 4, 5, 7, 8, 9, 10, 11, 12][k % 10]
		var plan: Dictionary = Floors.rooms_floor(fl, tower)
		var c := Reach.plan_check(plan)
		if plan.is_empty() or not plan.get("ok", false) or not c["ok"]:
			bad.append("%d: %s" % [fl, c["problems"]])
			continue
		var g := Reach.plan_grid(plan)
		var start := Reach.tile(plan["start"])
		var open := Grid.walk(g, start, {})  # (every gate open: the wheels turned)
		var shut := {}
		for gt in plan.get("gates", []):
			for tt in gt["tiles"]:
				shut[tt] = true
		var walked := Grid.walk(g, start, shut)
		for ch in plan.get("chests", []):
			if not Reach.near_reached(open, g["size"], ch["pos"]):
				bad.append("%d: a chest in room %d can't be reached" % [fl, int(ch["room"])])
		for v in plan.get("water", {}).get("valves", []):
			wheels += 1
			if not Reach.near_reached(walked, g["size"], v["pos"]):
				bad.append("%d: a sluice wheel stands behind its own water" % fl)
		var deep := {}  # (deep for good: a sunken floor drains, so its strongbox may lie there)
		for b in plan.get("water", {}).get("basins", []):
			if b["kind"] == "pool":
				for tt in b["tiles"]:
					deep[tt] = true
		for p in [plan["start"], plan["stair"]] + plan.get("chests", []).map(func(x): return x["pos"]):
			dry_ok = dry_ok and not deep.has(Grid.tile(p))
		var themes: Array = plan["themes"]
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var id := String(ri["id"])
			if not (ri["shape"] == "hand" and KR.ROOMS.has(id)):
				all_hand = false
				continue
			seen[id] = int(seen.get(id, 0)) + 1
			slots[String(KR.ROOMS[id]["slot"])] = true
			var th: Dictionary = Themes.get_theme(String(themes[i]))
			if String(th["kind"]) in ["good", "calm"] or String(th["feature"]) in ["rest", "trader", "rival"]:
				if plan["monsters"].any(func(m): return Rect2(ri["rect"]).grow(-4.0).has_point(m[1])):
					calm_ok = false
			if KR.ROOMS[id]["grid"].any(func(r): return String(r).contains("F")):
				fin_rooms += 1
				if plan["monsters"].any(func(m): return m[0] == "deepfin" and Rect2(ri["rect"]).has_point(m[1])):
					fins += 1
	print("  (60 floors in %d ms; %s)" % [Time.get_ticks_msec() - t0, TR.STATS])
	_check(bad.is_empty(), "every floor can be finished: the stair, every room, lock and chest, every wheel this side of its water %s" % [bad.slice(0, 4)])
	_check(all_hand and TR.STATS["fallback"] == 0, "every room of every floor is one of the Kraken's hand-built rooms %s" % [TR.STATS])
	_check(calm_ok, "calm and good rooms (the spring, the shrine, a camp...) hold no creature")
	_check(dry_ok, "deep water never covers the start, the stair or a chest")
	_check(fin_rooms > 0 and fins * 2 >= fin_rooms, "a room built with a deepfin in its water has one there (%d of %d)" % [fins, fin_rooms])
	_check(wheels > 0, "sunken floors and their wheels turn up (%d)" % wheels)
	var must: Array = ["start", "stair", "den", "ambush", "archers", "post", "trap", "spring", "hall", "puzzle"]
	var not_seen: Array = must.filter(func(s): return not slots.has(s))
	_check(not_seen.is_empty(), "every kind of room turns up %s" % [not_seen])
	_check(seen.size() >= 28, "...and most of the rooms themselves (%d of %d)" % [seen.size(), KR.ROOMS.size()])


## The planner's own success, one try at a time (Floors.plan_floor, no
## retries): the hand-built rooms join up (tower_rooms.gd reskin), and most
## floors come out whole, with or without the task that floods the stair's
## way in (the sluices: the stair room's corridor laid long enough for the
## moat, nothing hanging off the stair room; once only about a third of
## those came out, now most do). Each failed
## try is planned again in play (rooms_floor), so a low rate costs time.
func _rates() -> void:
	var tower: Dictionary = Towers.TOWERS["kraken"]
	var n := 36
	var whole := {"": 0, "sluices": 0}
	var empty := 0
	var t0 := Time.get_ticks_msec()
	for kind in ["", "sluices"]:
		for k in n:
			Objectives.forced = kind
			Objectives.climb_used.clear()
			var plan: Dictionary = Floors.plan_floor([2, 3, 4, 5, 7, 8, 9, 10, 11][k % 9], tower)
			Objectives.forced = ""
			if plan.is_empty():
				empty += 1
			elif plan.get("ok", false) and (kind == "" or String(plan.get("objective", {}).get("kind", "")) == kind):
				whole[kind] += 1
	Objectives.climb_used.clear()
	print("  (planner: %d of %d floors whole, %d of %d with the sluices, %d rooms that wouldn't join; %d ms)" % [whole[""], n, whole["sluices"], n, empty, Time.get_ticks_msec() - t0])
	_check(empty <= 1, "the hand-built rooms join up on (nearly) every floor planned (%d of %d didn't)" % [empty, n * 2])
	_check(whole[""] * 2 >= n, "most Kraken floors come out whole at the first try (%d of %d)" % [whole[""], n])
	_check(whole["sluices"] * 2 >= n, "most floors with the sluices come out whole at the first try (%d of %d)" % [whole["sluices"], n])


## In play: the props are drawn, the lanterns lit, the timbers drawn as
## timber, and the Entity explains the rooms the first time deep water shows.
func _in_play() -> void:
	print("kraken rooms: in play")
	await t._fresh_main()
	var main = t.main
	main.profile.regarded = true
	main.first_climb = false
	main.tower = "kraken"
	var found := false
	for n in 30:
		main._start_floor([3, 4, 5, 7][n % 4])
		await t._ticks(1)
		var tf = main.tower_floor
		if tf != null and not tf.props.is_empty() and not tf.lights.is_empty() and not tf.deep_rooms.is_empty():
			found = true
			break
	_check(found, "a Kraken floor has its props, lanterns and deep water")
	if not found:
		return
	var tf = main.tower_floor
	_check(tf.props_layer != null and is_instance_valid(tf.props_layer) and tf.props_layer.get_parent() == main.room_view, "the props are drawn into the rooms' look")
	_check(tf.posts.all(func(pl): return String(pl["look"]) in ["barnacle", "crate"]), "the rooms' pillars are barnacled posts and crates")
	var timber_ok := true
	for b in main.room_view.blocks:
		var all_t := true
		for tt in Grid.tiles_of(b):
			all_t = all_t and tf.timbers.has(tt)
		timber_ok = timber_ok and (tf.draw_cover(main.room_view, null, b) == all_t)
	_check(timber_ok, "a ship's timber is drawn as timber, any other low wall as stone")
	_check(GuideHas.tip_known("kraken_rooms"), "the Entity can explain the Kraken's rooms")
	var room: int = tf.deep_rooms[0]
	main.player.global_position = Rect2(main.room_info[room]["rect"]).get_center()
	await t._ticks(3)
	_check(tf.deep_rooms.is_empty(), "walking into a room with deep water, the Entity explains it")
	var ids: Array = tf.lights.duplicate()
	main._start_floor(3)
	await t._ticks(1)
	_check(ids.all(func(id): return not main.lighting.lights.has(id)), "the lanterns' lights go with their floor")


class GuideHas:
	static func tip_known(id: String) -> bool:
		return load("res://scripts/story/entity.gd").TIPS.has(id)
