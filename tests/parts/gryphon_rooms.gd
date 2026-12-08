extends RefCounted
## The Gryphon's hand-built rooms (scripts/world/towers/gryphon_rooms.gd, placed
## by scripts/world/tower_rooms.gd): every map is sound (rows, tiles, sizes,
## doorways on every side, the stair's spot), every room can be walked from
## any of its doorways without crossing a drop (all its floor, its chest,
## its monsters' spots, its rising spots, its perches, the planks), the
## counts go by sixes, the words are clean; over many floors every room is
## one of them, every floor can be finished (stair, rooms, locks, chests)
## even with every room's drop as a wall, every floor has its drop room,
## calm rooms hold no creature and no drop, drops keep off what the floor
## needs, a perch has its harrier, and every kind of room turns up; the
## planner stays healthy; in play the drops are real, the props, banners,
## chimes and railings are there, the banners show the next gust and the
## chimes ring as it gathers, and the Entity explains the rooms. Run by
## smoke_test.gd (_part_tests).

const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Grid := preload("res://scripts/world/towers/water_wind_grid.gd")
const TR := preload("res://scripts/world/tower_rooms.gd")
const GR := preload("res://scripts/world/towers/gryphon_rooms.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("gryphon rooms: the maps")
	_maps()
	_walkable()
	print("gryphon rooms: many floors")
	_floors()
	_rates()
	await _in_play()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Every map is sound; the counts and words.
func _maps() -> void:
	var probs: Array = TR.problems(GR)
	_check(probs.is_empty(), "every Gryphon room's map is sound %s" % [probs])
	_check(GR.ROOMS.size() % 6 == 0, "the Gryphon has rooms by sixes (%d)" % GR.ROOMS.size())
	var slots := {}
	for id in GR.ROOMS:
		var sl := String(GR.ROOMS[id]["slot"])
		slots[sl] = int(slots.get(sl, 0)) + 1
	var missing: Array = TR.SLOTS.filter(func(s): return not slots.has(s))
	_check(missing.is_empty(), "every job has a room of its own, the drop room too %s" % [missing])
	_check(slots.values().all(func(n): return int(n) % 3 == 0 or int(n) == 1), "...each job's rooms by threes, a calm room each %s" % [slots])
	_check(TR.tower_has("gryphon", "chasm") and not TR.tower_has("kraken", "chasm"), "the Gryphon's set has drop rooms (so every floor gets one), the Kraken's none")
	var words_ok := true
	var named := true
	var bad_words: Array = []
	var calm_clear := true
	for id in GR.ROOMS:
		var def: Dictionary = GR.ROOMS[id]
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
		# Calm rooms, halls, traps, puzzles and the entrance keep their floor whole (no drop: what they hold lays itself out).
		if String(def["slot"]) in ["start", "spring", "camp", "rest", "cache", "trader", "rival", "hall", "trap", "puzzle"]:
			calm_clear = calm_clear and not def["grid"].any(func(r): return String(r).contains("v"))
	_check(named, "every room has its name, and the rooms with a job their own theme (themes.gd get_theme)")
	_check(words_ok, "the rooms' words keep to the game's own terms %s" % [bad_words])
	_check(calm_clear, "the entrance, calm rooms, halls, traps and puzzles have no drop of their own")
	var sets := {}
	for id in GR.ROOMS:
		if GR.ROOMS[id].has("set"):
			sets[GR.ROOMS[id]["set"]] = true
	_check(sets.keys().all(func(s): return load("res://scripts/world/traps.gd").THEME_KINDS.has(s)) and sets.size() == 3 and sets.has("windhall"), "the trap rooms lay three trap sets, the Windhall's among them %s" % [sets.keys()])


## Each room, every way it may be turned, walked from each of its doorways:
## all its floor is reached without crossing a drop (planks and nests are
## floor), its chest, monsters' spots, rising spots and perches among it,
## the stair's spot in a stair room; every plank lies over a drop.
func _walkable() -> void:
	var bad: Array = []
	for id in GR.ROOMS:
		var def: Dictionary = GR.ROOMS[id]
		var flips: Array = [[false, false]]
		if TR.flips_x(def):
			flips.append([true, false])
		if TR.flips_y(def):
			flips.append([false, true])
			if TR.flips_x(def):
				flips.append([true, true])
		for f in flips:
			var d: Dictionary = TR.design(GR, def, f[0], f[1])
			var why := walk_room(def, d)
			if why != "":
				bad.append("%s %s: %s" % [id, f, why])
				break
	_check(bad.is_empty(), "every room can be walked from each doorway without crossing a drop %s" % [bad])


static func walk_room(def: Dictionary, d: Dictionary) -> String:
	var rows: Array = d["rows"]
	var size: Vector2i = d["size"]
	var marks: Dictionary = d["marks"]
	var voids := {}
	for tt in marks.get("void", []):
		voids[tt] = true
	for tt in marks.get("plank", []):
		if not Grid.N4.any(func(dd): return voids.has(tt + dd)):
			return "a plank at %s isn't over a drop" % [tt]
	var walkable := func(tt: Vector2i) -> bool:
		if tt.x < 0 or tt.y < 0 or tt.x >= size.x or tt.y >= size.y or voids.has(tt):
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
	for m in ["chest", "rise", "perch", "plank"]:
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


## Many floors: every room hand-built; finished (stair, rooms, locks,
## chests), even with every room's drop a wall; a drop room on each; calm
## rooms empty; drops off what matters; perches have their harriers; every
## kind of room turns up.
func _floors() -> void:
	var tower: Dictionary = Towers.TOWERS["gryphon"]
	TR.STATS = {"placed": 0, "fallback": 0, "failed": 0}
	var seen := {}
	var slots := {}
	var bad: Array = []
	var all_hand := true
	var calm_ok := true
	var clear_ok := true
	var drop_room := 0
	var harriers := 0
	var perches := 0
	var banners := 0
	var chimes := 0
	var void_rooms := 0
	var floors_n := 0
	var t0 := Time.get_ticks_msec()
	for k in 60:
		var fl: int = [2, 3, 4, 5, 7, 8, 9, 10, 11, 12][k % 10]
		var plan: Dictionary = Floors.rooms_floor(fl, tower)
		var c := Reach.plan_check(plan)
		if plan.is_empty() or not plan.get("ok", false) or not c["ok"]:
			bad.append("%d: %s" % [fl, c["problems"]])
			continue
		floors_n += 1
		var spec: Dictionary = plan.get("tower_floor", {})
		# Every room's drop as a wall (all of each map's, as built): still everything reached.
		var g := Reach.plan_grid(plan)
		var start := Reach.tile(plan["start"])
		var walls := {}
		for tt in spec.get("hand_voids", []):
			walls[tt] = true
		var walked := Grid.walk(g, start, walls)
		if not Reach.near_reached(walked, g["size"], plan["stair"]):
			bad.append("%d: the stair is beyond a room's drop" % fl)
		for ch in plan.get("chests", []):
			if not Reach.near_reached(walked, g["size"], ch["pos"]):
				bad.append("%d: a chest in room %d is beyond a drop" % [fl, int(ch["room"])])
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var reached := false
			for r in ri["walk"]:
				reached = reached or Reach.rect_reached(walked, g["size"], r)
			if not reached:
				bad.append("%d: room %d is beyond a drop" % [fl, i])
		var live := {}
		for r in plan.get("voids", []):
			for tt in Grid.tiles_of(r):
				live[tt] = true
		for p in [plan["start"], plan["stair"]] + plan.get("chests", []).map(func(x): return x["pos"]):
			clear_ok = clear_ok and not live.has(Grid.tile(p))
		banners += spec.get("banners", []).size()
		chimes += spec.get("chimes", []).size()
		void_rooms += spec.get("void_rooms", []).size()
		var themes: Array = plan["themes"]
		var has_drop_room := false
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var id := String(ri["id"])
			if not (ri["shape"] == "hand" and GR.ROOMS.has(id)):
				all_hand = false
				continue
			seen[id] = int(seen.get(id, 0)) + 1
			var sl := String(GR.ROOMS[id]["slot"])
			slots[sl] = true
			has_drop_room = has_drop_room or sl == "chasm"
			var th: Dictionary = Themes.get_theme(String(themes[i]))
			var rect := Rect2(ri["rect"])
			if String(th["kind"]) in ["good", "calm"] or String(th["feature"]) in ["rest", "trader", "rival"]:
				if plan["monsters"].any(func(m): return rect.grow(-4.0).has_point(m[1])):
					calm_ok = false
			if GR.ROOMS[id]["grid"].any(func(r): return String(r).contains("m")):
				perches += 1
				if plan["monsters"].any(func(m): return m[0] == "harrier" and rect.has_point(m[1])):
					harriers += 1
		if has_drop_room:
			drop_room += 1
	print("  (60 floors in %d ms; %s)" % [Time.get_ticks_msec() - t0, TR.STATS])
	_check(bad.is_empty(), "every floor can be finished, with every room's drop as a wall: the stair, every room, lock and chest %s" % [bad.slice(0, 4)])
	_check(all_hand and TR.STATS["fallback"] == 0, "every room of every floor is one of the Gryphon's hand-built rooms %s" % [TR.STATS])
	_check(drop_room == floors_n and floors_n > 0, "every floor has its drop room (%d of %d)" % [drop_room, floors_n])
	_check(calm_ok, "calm and good rooms (the cistern, the shrine, a camp...) hold no creature")
	_check(clear_ok, "no drop lies under the start, the stair or a chest")
	_check(perches > 0 and harriers * 2 >= perches, "a room built with perches has its harriers (%d of %d)" % [harriers, perches])
	_check(banners > 0 and chimes > 0, "banners and chimes stand in the rooms (%d, %d)" % [banners, chimes])
	_check(void_rooms >= floors_n, "rooms are built round drops, at least one a floor (%d over %d floors)" % [void_rooms, floors_n])
	var must: Array = ["start", "stair", "den", "archers", "post", "trap", "chasm", "hall", "puzzle"]
	var not_seen: Array = must.filter(func(s): return not slots.has(s))
	_check(not_seen.is_empty(), "every kind of room turns up %s" % [not_seen])
	_check(seen.size() >= 30, "...and most of the rooms themselves (%d of %d)" % [seen.size(), GR.ROOMS.size()])


## The planner's own success, one try at a time (Floors.plan_floor, no
## retries): the hand-built rooms join up (tower_rooms.gd reskin) and most
## floors come out whole, with or without the tower's own task (the wind
## vanes). Each failed try is planned again in play (rooms_floor), so a low
## rate costs time.
func _rates() -> void:
	var tower: Dictionary = Towers.TOWERS["gryphon"]
	var n := 36
	var whole := {"": 0, "vanes": 0}
	var empty := 0
	var t0 := Time.get_ticks_msec()
	for kind in ["", "vanes"]:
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
	print("  (planner: %d of %d floors whole, %d of %d with the vanes, %d rooms that wouldn't join; %d ms)" % [whole[""], n, whole["vanes"], n, empty, Time.get_ticks_msec() - t0])
	_check(empty <= 1, "the hand-built rooms join up on (nearly) every floor planned (%d of %d didn't)" % [empty, n * 2])
	_check(whole[""] * 2 >= n, "most Gryphon floors come out whole at the first try (%d of %d)" % [whole[""], n])
	_check(whole["vanes"] * 4 >= n, "floors with the wind vanes come out whole often enough at the first try (%d of %d)" % [whole["vanes"], n])


## In play: the drops are real chasms, the props, banners, chimes and
## railings are drawn, the banners stream the way the next gust will blow
## and the chimes ring as it gathers, and the Entity explains the rooms the
## first time a room's drop shows.
func _in_play() -> void:
	print("gryphon rooms: in play")
	await t._fresh_main()
	var main = t.main
	main.profile.regarded = true
	main.first_climb = false
	main.tower = "gryphon"
	var found := false
	for n in 30:
		main._start_floor([3, 4, 5, 7][n % 4])
		await t._ticks(1)
		var tf = main.tower_floor
		if tf != null and is_instance_valid(tf) and not tf.props.is_empty() and not tf.void_rooms.is_empty() and not tf.banners.is_empty():
			found = true
			break
	_check(found, "a Gryphon floor has its props, banners and rooms built round drops")
	if not found:
		return
	var tf = main.tower_floor
	_check(tf.props_layer != null and is_instance_valid(tf.props_layer) and tf.props_layer.get_parent() == main.room_view, "the props are drawn into the rooms' look")
	_check(tf.posts.all(func(pl): return String(pl["look"]) in ["banner", "chime", "statue"]) and not tf.posts.is_empty(), "the rooms' banners, chimes and stone gryphons stand as pillars of their own look")
	var rail_ok := true
	for b in main.room_view.blocks:
		var all_r := true
		for tt in Grid.tiles_of(b):
			all_r = all_r and tf.rails.has(tt)
		rail_ok = rail_ok and (tf.draw_cover(main.room_view, null, b) == all_r)
	_check(rail_ok, "a stone railing is drawn as a railing, any other low wall as a block")
	_check(load("res://scripts/story/entity.gd").TIPS.has("gryphon_rooms"), "the Entity can explain the Gryphon's rooms")
	# A room's drop is a real one: you'd fall through it, and monsters path round it.
	var room: int = tf.void_rooms[0]
	var ri: Dictionary = main.room_info[room]
	var vt := Vector2i(-1, -1)
	for tt in tf.voids:
		if Rect2(ri["rect"]).has_point(Grid.centre(tt)):
			vt = tt
			break
	_check(vt != Vector2i(-1, -1) and main.in_chasm(Grid.centre(vt)) and main.astar.is_point_solid(main._tile_of(Grid.centre(vt))), "a room's drop is a real drop (a chasm), out of the monsters' paths")
	# The banners show the next gust before it comes.
	for e in main.enemies():
		e.queue_free()
	await t._ticks(1)
	tf.gust_state = "calm"
	tf.gust_t = 0.0
	tf.next_dir = Vector2.LEFT
	tf.forced = {}
	var chimed0: int = tf.chimed
	main.player.global_position = tf.chimes[0] + Vector2(0, 50) if not tf.chimes.is_empty() else main.player.global_position
	tf._tick_gust(1.0 / 60.0)
	_check(tf.gust_state == "warn" and tf.gust_dir == Vector2.LEFT, "the gust blows the way the banners showed")
	if not tf.chimes.is_empty():
		_check(tf.chimed > chimed0, "the chimes ring as the gust gathers")
	tf.gust_state = "calm"
	tf.gust_t = 99.0
	# Walking into a room built round a drop, the Entity explains.
	var at := Rect2(ri["rect"]).get_center()
	for tt in Rooms.open_tiles(ri["rows"], 1):
		var q: Vector2 = Rect2(ri["rect"]).position + (Vector2(tt) + Vector2(0.5, 0.5)) * 40.0
		if not tf.is_void(q) and not tf.exposed.has(Grid.tile(q)):
			at = q  # (on solid floor, out of the wind)
			break
	main.player.global_position = at
	await t._ticks(3)
	_check(tf.void_rooms.is_empty(), "walking into a room built round a drop, the Entity explains the rooms")
	main._start_floor(3)
	await t._ticks(1)
	_check(tf == null or not is_instance_valid(tf) or tf.props_layer == null or not is_instance_valid(tf.props_layer) or tf.props_layer.is_queued_for_deletion(), "the props go with their floor")
