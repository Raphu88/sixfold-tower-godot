extends RefCounted
## The Firebird's hand-built rooms (scripts/world/towers/firebird_rooms.gd, placed
## by scripts/world/tower_rooms.gd): every map is sound (rows, tiles, sizes,
## doorways on every side, the stair's spot), every room can be walked from
## any of its doorways without crossing a chasm (all its floor, its chest,
## its monsters' spots, its rising spots, the planks; only a stepping stone
## needs a jump), the counts go by sixes, the words are clean; over many
## floors every room is one of them, every floor can be finished (stair,
## rooms, locks, chests) even with every room's chasm as a wall, calm rooms
## hold no creature, chasms keep off what the floor needs, a roost has its
## flamemoth, and every kind of room turns up; the planner stays healthy;
## in play the props, braziers (lit, drawing flamemoths) and beams are
## there and the Entity explains the rooms. Run by smoke_test.gd
## (_part_tests).

const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Grid := preload("res://scripts/world/towers/water_wind_grid.gd")
const TR := preload("res://scripts/world/tower_rooms.gd")
const FR := preload("res://scripts/world/towers/firebird_rooms.gd")
const FB := preload("res://scripts/world/towers/firebird_floor.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("firebird rooms: the maps")
	_maps()
	_walkable()
	print("firebird rooms: many floors")
	_floors()
	_rates()
	await _in_play()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Every map is sound; the counts and words.
func _maps() -> void:
	var probs: Array = TR.problems(FR)
	_check(probs.is_empty(), "every Firebird room's map is sound %s" % [probs])
	_check(FR.ROOMS.size() % 6 == 0, "the Firebird has rooms by sixes (%d)" % FR.ROOMS.size())
	var slots := {}
	for id in FR.ROOMS:
		var sl := String(FR.ROOMS[id]["slot"])
		slots[sl] = int(slots.get(sl, 0)) + 1
	var missing: Array = TR.SLOTS.filter(func(s): return not slots.has(s))
	_check(missing.is_empty(), "every job has a room of its own, the chasm room too %s" % [missing])
	_check(int(slots.get("chasm", 0)) % 3 == 0 and int(slots.get("chasm", 0)) >= 3, "...and the chasm rooms come in threes (%d)" % int(slots.get("chasm", 0)))
	var words_ok := true
	var named := true
	var bad_words: Array = []
	for id in FR.ROOMS:
		var def: Dictionary = FR.ROOMS[id]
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
	for id in FR.ROOMS:
		if FR.ROOMS[id].has("set"):
			sets[FR.ROOMS[id]["set"]] = true
	_check(sets.keys().all(func(s): return load("res://scripts/world/traps.gd").THEME_KINDS.has(s)) and sets.size() == 3, "the trap rooms lay three fiery trap sets %s" % [sets.keys()])


## Each room, every way it may be turned, walked from each of its doorways:
## all its floor is reached without crossing a chasm (planks are floor; a
## stepping stone is the one thing only a jump reaches), its chest,
## monsters' spots and rising spots among it, the stair's spot in a stair
## room; every plank lies over a chasm, every stone stands in one.
func _walkable() -> void:
	var bad: Array = []
	for id in FR.ROOMS:
		var def: Dictionary = FR.ROOMS[id]
		var flips: Array = [[false, false]]
		if TR.flips_x(def):
			flips.append([true, false])
		if TR.flips_y(def):
			flips.append([false, true])
			if TR.flips_x(def):
				flips.append([true, true])
		for f in flips:
			var d: Dictionary = TR.design(FR, def, f[0], f[1])
			var why := walk_room(def, d)
			if why != "":
				bad.append("%s %s: %s" % [id, f, why])
				break
	_check(bad.is_empty(), "every room can be walked from each doorway without crossing a chasm %s" % [bad])


static func walk_room(def: Dictionary, d: Dictionary) -> String:
	var rows: Array = d["rows"]
	var size: Vector2i = d["size"]
	var marks: Dictionary = d["marks"]
	var stones := {}
	for tt in marks.get("stone", []):
		stones[tt] = true
	var chasm_at := func(tt: Vector2i) -> bool:
		return tt.x >= 0 and tt.y >= 0 and tt.x < size.x and tt.y < size.y and String(rows[tt.y])[tt.x] == "C"
	for m in ["plank", "stone"]:
		for tt in marks.get(m, []):
			if not Grid.N4.any(func(dd): return chasm_at.call(tt + dd)):
				return "a %s at %s isn't over a chasm" % [m, tt]
	var walkable := func(tt: Vector2i) -> bool:
		if tt.x < 0 or tt.y < 0 or tt.x >= size.x or tt.y >= size.y or stones.has(tt):
			return false
		return ".M~wPL".contains(String(rows[tt.y])[tt.x])
	var floor_tiles: Array = []
	for y in size.y:
		for x in size.x:
			if walkable.call(Vector2i(x, y)):
				floor_tiles.append(Vector2i(x, y))
	# (an eye's pen behind its rails is out of reach on purpose: shoot over the rails)
	var penned := {}
	for tt in floor_tiles:
		if penned.has(tt):
			continue
		var comp: Array = [tt]
		var seen_c := {tt: true}
		var railed := false
		var edge := false
		var i := 0
		while i < comp.size():
			var c: Vector2i = comp[i]
			i += 1
			edge = edge or c.x == 0 or c.y == 0 or c.x == size.x - 1 or c.y == size.y - 1
			for dd in Grid.N4:
				var n: Vector2i = c + dd
				if n.x >= 0 and n.y >= 0 and n.x < size.x and n.y < size.y and String(rows[n.y])[n.x] == "=":
					railed = true
				if not seen_c.has(n) and walkable.call(n):
					seen_c[n] = true
					comp.append(n)
		if railed and not edge:
			for c in comp:
				penned[c] = true
	floor_tiles = floor_tiles.filter(func(x): return not penned.has(x))
	var need: Array = []
	for m in ["chest", "rise", "roost", "plank"]:
		need.append_array(marks.get(m, []))
	if String(def["slot"]) == "stair":
		need.append(Vector2i(size.x / 2, 1))
	for side in 4:
		for k in Rooms.door_slots(rows, side):
			var from: Vector2i = [Vector2i(k, 0), Vector2i(k, size.y - 1), Vector2i(0, k), Vector2i(size.x - 1, k)][side]
			var seen := {from: true}
			var stack: Array = [from]
			while not stack.is_empty():
				var tt: Vector2i = stack.pop_back()
				for dd in Grid.N4:
					var n: Vector2i = tt + dd
					if not seen.has(n) and walkable.call(n):
						seen[n] = true
						stack.append(n)
			for tt in floor_tiles + need:
				if not seen.has(tt):
					return "tile %s isn't reached from the doorway at side %d, %d" % [tt, side, k]
	return ""


## The chasm tiles of a planned floor's hand-built rooms (their maps' C),
## less its stepping stones' neighbours left as they are: [tiles].
static func room_chasms(plan: Dictionary) -> Array:
	var out: Array = []
	for ri in plan.get("room_info", []):
		var rows: Array = ri["rows"]
		var at := Grid.tile(Rect2(ri["rect"]).position + Vector2(20, 20))
		for y in rows.size():
			for x in String(rows[y]).length():
				if String(rows[y])[x] == "C":
					out.append(at + Vector2i(x, y))
	return out


## Many floors: every room hand-built; finished (stair, rooms, locks,
## chests), even with every room's chasm a wall; calm rooms empty; chasms
## off what matters; roosts have their flamemoths; every kind of room turns up.
func _floors() -> void:
	var tower: Dictionary = Towers.TOWERS["firebird"]
	TR.STATS = {"placed": 0, "fallback": 0, "failed": 0}
	var seen := {}
	var slots := {}
	var bad: Array = []
	var all_hand := true
	var calm_ok := true
	var clear_ok := true
	var moths := 0
	var roosts := 0
	var braziers := 0
	var t0 := Time.get_ticks_msec()
	for k in 60:
		var fl: int = [2, 3, 4, 5, 7, 8, 9, 10, 11, 12][k % 10]
		var plan: Dictionary = Floors.rooms_floor(fl, tower)
		var c := Reach.plan_check(plan)
		if plan.is_empty() or not plan.get("ok", false) or not c["ok"]:
			bad.append("%d: %s" % [fl, c["problems"]])
			continue
		# Every room's chasm as a wall: still everything reached (a chasm never cuts anything off).
		var g := Reach.plan_grid(plan)
		var start := Reach.tile(plan["start"])
		var walls := {}
		for tt in room_chasms(plan):
			walls[tt] = true
		var walked := Grid.walk(g, start, walls)
		if not Reach.near_reached(walked, g["size"], plan["stair"]):
			bad.append("%d: the stair is beyond a room's chasm" % fl)
		for ch in plan.get("chests", []):
			if not Reach.near_reached(walked, g["size"], ch["pos"]):
				bad.append("%d: a chest in room %d is beyond a chasm" % [fl, int(ch["room"])])
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var reached := false
			for r in ri["walk"]:
				reached = reached or Reach.rect_reached(walked, g["size"], r)
			if not reached:
				bad.append("%d: room %d is beyond a chasm" % [fl, i])
		for p in [plan["start"], plan["stair"]] + plan.get("chests", []).map(func(x): return x["pos"]):
			clear_ok = clear_ok and not walls.has(Grid.tile(p))
		var themes: Array = plan["themes"]
		var spec: Dictionary = plan.get("tower_floor", {})
		braziers += spec.get("braziers", []).size()
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var id := String(ri["id"])
			if not (ri["shape"] == "hand" and FR.ROOMS.has(id)):
				all_hand = false
				continue
			seen[id] = int(seen.get(id, 0)) + 1
			slots[String(FR.ROOMS[id]["slot"])] = true
			var th: Dictionary = Themes.get_theme(String(themes[i]))
			if String(th["kind"]) in ["good", "calm"] or String(th["feature"]) in ["rest", "trader", "rival"]:
				if plan["monsters"].any(func(m): return Rect2(ri["rect"]).grow(-4.0).has_point(m[1])):
					calm_ok = false
			if FR.ROOMS[id]["grid"].any(func(r): return String(r).contains("m")):
				roosts += 1
				if plan["monsters"].any(func(m): return m[0] == "flamemoth" and Rect2(ri["rect"]).has_point(m[1])):
					moths += 1
	print("  (60 floors in %d ms; %s)" % [Time.get_ticks_msec() - t0, TR.STATS])
	_check(bad.is_empty(), "every floor can be finished, with every room's chasm as a wall: the stair, every room, lock and chest %s" % [bad.slice(0, 4)])
	_check(all_hand and TR.STATS["fallback"] == 0, "every room of every floor is one of the Firebird's hand-built rooms %s" % [TR.STATS])
	_check(calm_ok, "calm and good rooms (the spring, the shrine, a camp...) hold no creature")
	_check(clear_ok, "no room's chasm lies under the start, the stair or a chest")
	_check(roosts > 0 and moths * 2 >= roosts, "a room built with a roost has its flamemoths (%d of %d)" % [moths, roosts])
	_check(braziers > 0, "braziers burn on the floors (%d)" % braziers)
	var must: Array = ["start", "stair", "den", "archers", "post", "trap", "chasm", "hall", "puzzle"]
	var not_seen: Array = must.filter(func(s): return not slots.has(s))
	_check(not_seen.is_empty(), "every kind of room turns up %s" % [not_seen])
	_check(seen.size() >= 30, "...and most of the rooms themselves (%d of %d)" % [seen.size(), FR.ROOMS.size()])


## The planner's own success, one try at a time (Floors.plan_floor, no
## retries): the hand-built rooms join up (tower_rooms.gd reskin) and most
## floors come out whole, with or without the tower's own task (Rekindle
## the Beacons). Each failed try is planned again in play (rooms_floor),
## so a low rate costs time.
func _rates() -> void:
	var tower: Dictionary = Towers.TOWERS["firebird"]
	var n := 36
	var whole := {"": 0, "rekindle": 0}
	var empty := 0
	var t0 := Time.get_ticks_msec()
	for kind in ["", "rekindle"]:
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
	print("  (planner: %d of %d floors whole, %d of %d with Rekindle, %d rooms that wouldn't join; %d ms)" % [whole[""], n, whole["rekindle"], n, empty, Time.get_ticks_msec() - t0])
	_check(empty <= 1, "the hand-built rooms join up on (nearly) every floor planned (%d of %d didn't)" % [empty, n * 2])
	_check(whole[""] * 2 >= n, "most Firebird floors come out whole at the first try (%d of %d)" % [whole[""], n])
	_check(whole["rekindle"] * 2 >= n, "most floors with Rekindle the Beacons come out whole at the first try (%d of %d)" % [whole["rekindle"], n])


## In play: the props are drawn, the braziers lit (and drawing flamemoths),
## the beams drawn as beams, and the Entity explains the rooms the first
## time a room's chasm shows.
func _in_play() -> void:
	print("firebird rooms: in play")
	await t._fresh_main()
	var main = t.main
	main.profile.regarded = true
	main.first_climb = false
	main.tower = "firebird"
	var found := false
	for n in 30:
		main._start_floor([3, 4, 5, 7][n % 4])
		await t._ticks(1)
		var tf = main.tower_floor
		if tf != null and is_instance_valid(tf) and not tf.props.is_empty() and not tf.lights.is_empty() and not tf.chasm_rooms.is_empty():
			found = true
			break
	_check(found, "a Firebird floor has its props, lit braziers and rooms with chasms")
	if not found:
		return
	var tf = main.tower_floor
	_check(tf.props_layer != null and is_instance_valid(tf.props_layer) and tf.props_layer.get_parent() == main.room_view, "the props are drawn into the rooms' look")
	var looks := ["obsidian", "brazier", "urn", "effigy"]
	_check(tf.posts.all(func(pl): return String(pl["look"]) in looks) and not tf.posts.is_empty(), "the rooms' pillars are obsidian columns, braziers, urns and stone firebirds")
	_check(not tf.lures.is_empty() and tf.lures.size() == tf.lights.size(), "every brazier is a light, and flamemoths are drawn to it")
	var beam_ok := true
	for b in main.room_view.blocks:
		var all_b := true
		for tt in Grid.tiles_of(b):
			all_b = all_b and tf.beams.has(tt)
		beam_ok = beam_ok and (tf.draw_cover(main.room_view, null, b) == all_b)
	_check(beam_ok, "a scorched beam is drawn as a beam, any other low wall as a rock crag")
	_check(load("res://scripts/story/entity.gd").TIPS.has("firebird_rooms"), "the Entity can explain the Firebird's rooms")
	var room: int = tf.chasm_rooms[0]
	var ri: Dictionary = main.room_info[room]
	var at := Rect2(ri["rect"]).get_center()
	for tt in Rooms.open_tiles(ri["rows"], 1):
		at = Rect2(ri["rect"]).position + (Vector2(tt) + Vector2(0.5, 0.5)) * 40.0  # (on solid floor, not over the chasm)
		break
	main.player.global_position = at
	await t._ticks(3)
	_check(tf.chasm_rooms.is_empty(), "walking into a room with a chasm, the Entity explains the rooms")
	var ids: Array = tf.lights.duplicate()
	main._start_floor(3)
	await t._ticks(1)
	_check(ids.all(func(id): return not main.lighting.lights.has(id)), "the braziers' lights go with their floor")
