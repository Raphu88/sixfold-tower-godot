extends RefCounted
## The Manticore's hand-built rooms (scripts/world/towers/manticore_rooms.gd,
## placed by scripts/world/tower_rooms.gd): every map is sound (rows, tiles,
## sizes, doorways on every side, the stair's spot), every room can be
## walked from any of its doorways without setting foot in a sand pit (all
## its floor, its chest, its monsters' spots, its rising spots, its burrows
## and nests), every pit is a 3x3 block, the counts go by sixes, the words
## are clean; over many floors every room is one of them, every floor can be
## finished (stair, rooms, locks, chests) even with every sand pit as rock,
## every floor has its sand room, calm rooms hold no creature, pit or
## crumbling stone, no pit lies under what the floor needs, a burrow has its
## burrower, the rooms bring their shade, sun and props, and every kind of
## room turns up; the planner stays healthy (with Wake the Sun Seals too);
## in play the props, posts and low walls are drawn, an awning's shade hides
## you, a skylight's sun gives you away, and the Entity explains the rooms.
## Run by smoke_test.gd (_part_tests).

const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Grid := preload("res://scripts/world/towers/water_wind_grid.gd")
const TR := preload("res://scripts/world/tower_rooms.gd")
const MR := preload("res://scripts/world/towers/manticore_rooms.gd")
const Man := preload("res://scripts/world/towers/manticore_floor.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const CALM := ["start", "spring", "camp", "rest", "cache", "trader", "rival", "hall", "trap", "puzzle"]

var t


func run(smoke) -> void:
	t = smoke
	print("manticore rooms: the maps")
	_maps()
	_walkable()
	print("manticore rooms: many floors")
	_floors()
	_rates()
	await _in_play()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Every map is sound; the counts and words; the sand.
func _maps() -> void:
	var probs: Array = TR.problems(MR)
	_check(probs.is_empty(), "every Manticore room's map is sound %s" % [probs])
	_check(MR.ROOMS.size() % 6 == 0, "the Manticore has rooms by sixes (%d)" % MR.ROOMS.size())
	var slots := {}
	for id in MR.ROOMS:
		var sl := String(MR.ROOMS[id]["slot"])
		slots[sl] = int(slots.get(sl, 0)) + 1
	var missing: Array = TR.SLOTS.filter(func(s): return not slots.has(s))
	_check(missing.is_empty(), "every job has a room of its own, the sand room too %s" % [missing])
	_check(slots.values().all(func(n): return int(n) % 3 == 0 or int(n) == 1), "...each job's rooms by threes, a calm room each %s" % [slots])
	_check(TR.tower_has("manticore", "chasm"), "the Manticore's set has sand rooms (so every floor gets one)")
	var words_ok := true
	var named := true
	var bad_words: Array = []
	var calm_clear := true
	var pit_shape: Array = []
	var shaded := 0
	var sunny := 0
	for id in MR.ROOMS:
		var def: Dictionary = MR.ROOMS[id]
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
		var grid: Array = def["grid"]
		var all := "".join(PackedStringArray(grid))
		if all.contains("a") or all.contains("c"):
			shaded += 1
		if def.get("sun", false) or all.contains("y"):
			sunny += 1
		# Calm rooms, halls, traps, puzzles and the entrance: no pit, no crumbling stone, no creature.
		if String(def["slot"]) in CALM:
			for ch in "qkbnR":
				calm_clear = calm_clear and not all.contains(ch)
			if String(def["slot"]) != "puzzle":
				calm_clear = calm_clear and not all.contains("M")
			if String(def["slot"]) != "start":
				calm_clear = calm_clear and not all.contains("s")  # (sand where a set piece or a calm room lays itself out: none)
		# Every pit is a 3x3 block (its sink in the middle).
		var pit: Array = []
		for y in grid.size():
			for x in String(grid[y]).length():
				if String(grid[y])[x] == "q":
					pit.append(Vector2i(x, y))
		for comp in Man.Grid.components(pit, Man.Grid.SIDES):
			var lo: Vector2i = comp[0]
			var hi: Vector2i = comp[0]
			for tt in comp:
				lo = Vector2i(mini(lo.x, tt.x), mini(lo.y, tt.y))
				hi = Vector2i(maxi(hi.x, tt.x), maxi(hi.y, tt.y))
			if comp.size() != 9 or hi - lo != Vector2i(2, 2):
				pit_shape.append(id)
	_check(named, "every room has its name, and the rooms with a job their own theme (themes.gd get_theme)")
	_check(words_ok, "the rooms' words keep to the game's own terms %s" % [bad_words])
	_check(calm_clear, "the entrance, calm rooms, halls, traps and puzzles have no pit, crumbling stone or creature")
	_check(pit_shape.is_empty(), "every sand pit is a 3x3 block, its sink in the middle %s" % [pit_shape])
	_check(shaded >= 12 and sunny >= 9, "many rooms are built round shade and sun (%d shaded, %d in the sun)" % [shaded, sunny])
	var sets := {}
	for id in MR.ROOMS:
		if MR.ROOMS[id].has("set"):
			sets[MR.ROOMS[id]["set"]] = true
	_check(sets.keys().all(func(s): return load("res://scripts/world/traps.gd").THEME_KINDS.has(s)) and sets.size() == 3 and sets.has("spikes") and sets.has("miasma"), "the trap rooms lay three trap sets, the Manticore's spikes and miasma among them %s" % [sets.keys()])


## Each room, every way it may be turned, walked from each of its doorways:
## all its floor is reached without stepping into a sand pit (cracked
## flagstones are walked), its chest, monsters' spots, rising spots, burrows
## and nests among it, the stair's spot in a stair room.
func _walkable() -> void:
	var bad: Array = []
	for id in MR.ROOMS:
		var def: Dictionary = MR.ROOMS[id]
		var flips: Array = [[false, false]]
		if TR.flips_x(def):
			flips.append([true, false])
		if TR.flips_y(def):
			flips.append([false, true])
			if TR.flips_x(def):
				flips.append([true, true])
		for f in flips:
			var d: Dictionary = TR.design(MR, def, f[0], f[1])
			var why := walk_room(def, d)
			if why != "":
				bad.append("%s %s: %s" % [id, f, why])
				break
	_check(bad.is_empty(), "every room can be walked from each doorway without stepping into a sand pit %s" % [bad])


static func walk_room(def: Dictionary, d: Dictionary) -> String:
	var rows: Array = d["rows"]
	var size: Vector2i = d["size"]
	var marks: Dictionary = d["marks"]
	var pit := {}
	for tt in marks.get("pit", []):
		pit[tt] = true
	var walkable := func(tt: Vector2i) -> bool:
		if tt.x < 0 or tt.y < 0 or tt.x >= size.x or tt.y >= size.y or pit.has(tt):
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
	for m in ["chest", "rise", "burrow", "nest", "crumble"]:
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
## chests), even with every sand pit as rock; a sand room on each; calm rooms
## empty; pits off what matters; burrows have their burrowers; shade, sun and
## props in play; every kind of room turns up.
func _floors() -> void:
	var tower: Dictionary = Towers.TOWERS["manticore"]
	TR.STATS = {"placed": 0, "fallback": 0, "failed": 0}
	var seen := {}
	var slots := {}
	var bad: Array = []
	var all_hand := true
	var calm_ok := true
	var clear_ok := true
	var sand_room := 0
	var burrowers := 0
	var burrows := 0
	var props := 0
	var covers := 0
	var posts := 0
	var shade := 0
	var suns := 0
	var sunlit := 0
	var pits := 0
	var crumbles := 0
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
		# Every sand pit as rock (nobody wants to walk one): still everything reached.
		var g := Reach.plan_grid(plan)
		var start := Reach.tile(plan["start"])
		var walls := {}
		for pit in spec.get("pits", []):
			var pt := Man.grid_tile(pit["pos"])
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var tt := pt + Vector2i(dx, dy)
					if Man._world(tt).distance_to(pit["pos"]) < float(pit["r"]):
						walls[tt] = true
		var walked := Grid.walk(g, start, walls)
		if not Reach.near_reached(walked, g["size"], plan["stair"]):
			bad.append("%d: the stair is beyond a sand pit" % fl)
		for ch in plan.get("chests", []):
			if not Reach.near_reached(walked, g["size"], ch["pos"]):
				bad.append("%d: a chest in room %d is beyond a sand pit" % [fl, int(ch["room"])])
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var reached := false
			for r in ri["walk"]:
				reached = reached or Reach.rect_reached(walked, g["size"], r)
			if not reached:
				bad.append("%d: room %d is beyond a sand pit" % [fl, i])
		for p in [plan["start"], plan["stair"]] + plan.get("chests", []).map(func(x): return x["pos"]) + plan["monsters"].filter(func(m): return m[0] != "burrower").map(func(m): return m[1]):
			for pit in spec.get("pits", []):
				clear_ok = clear_ok and Vector2(p).distance_to(pit["pos"]) >= float(pit["r"])
		props += spec.get("props", []).size()
		covers += spec.get("covers", {}).size()
		posts += plan["pillars"].filter(func(pl): return String(pl.get("look", "")) in Man.POSTS).size()
		shade += spec.get("shade", []).size()
		suns += spec.get("suns", []).size()
		sunlit += spec.get("sunlit", []).size()
		pits += spec.get("pits", []).size()
		crumbles += spec.get("crumbles", []).size()
		var themes: Array = plan["themes"]
		var has_sand_room := false
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var id := String(ri["id"])
			if not (ri["shape"] == "hand" and MR.ROOMS.has(id)):
				all_hand = false
				continue
			seen[id] = int(seen.get(id, 0)) + 1
			var sl := String(MR.ROOMS[id]["slot"])
			slots[sl] = true
			has_sand_room = has_sand_room or sl == "chasm"
			var th: Dictionary = Themes.get_theme(String(themes[i]))
			var rect := Rect2(ri["rect"])
			if String(th["kind"]) in ["good", "calm"] or String(th["feature"]) in ["rest", "trader", "rival"]:
				if plan["monsters"].any(func(m): return rect.grow(-4.0).has_point(m[1])):
					calm_ok = false
				if spec.get("pits", []).any(func(p): return rect.has_point(p["pos"])) or spec.get("crumbles", []).any(func(cr): return rect.has_point(Man._world(cr))):
					calm_ok = false
			if MR.ROOMS[id]["grid"].any(func(r): return String(r).contains("b")):
				burrows += 1
				if plan["monsters"].any(func(m): return m[0] == "burrower" and rect.has_point(m[1])):
					burrowers += 1
		if has_sand_room:
			sand_room += 1
	print("  (60 floors in %d ms; %s; shade %d, suns %d, sunlit %d, pits %d, crumbles %d)" % [Time.get_ticks_msec() - t0, TR.STATS, shade, suns, sunlit, pits, crumbles])
	_check(bad.is_empty(), "every floor can be finished, with every sand pit as rock: the stair, every room, lock and chest %s" % [bad.slice(0, 4)])
	_check(all_hand and TR.STATS["fallback"] == 0, "every room of every floor is one of the Manticore's hand-built rooms %s" % [TR.STATS])
	_check(sand_room == floors_n and floors_n > 0, "every floor has its sand room (%d of %d)" % [sand_room, floors_n])
	_check(calm_ok, "calm and good rooms (the spring, the shrine, a camp...) hold no creature, no pit and no crumbling stone")
	_check(clear_ok, "no sand pit lies under the start, the stair, a chest or a monster")
	_check(burrows > 0 and burrowers * 2 >= burrows, "a room built with a burrow has its burrower (%d of %d)" % [burrowers, burrows])
	_check(props > 0 and covers > 0 and posts > floors_n, "the rooms are furnished: rugs, bones, mosaics, nests, fallen columns, planters, columns, statues, palms, urns (%d, %d, %d)" % [props, covers, posts])
	_check(shade >= floors_n * 20 and suns >= floors_n and sunlit > 0 and pits >= floors_n / 3 and crumbles > 0, "the rooms bring their shade, sun shafts, skylights, sand pits and cracked flagstones (%d, %d, %d, %d, %d over %d floors)" % [shade, suns, sunlit, pits, crumbles, floors_n])
	var must: Array = ["start", "stair", "den", "archers", "post", "trap", "chasm", "hall", "puzzle"]
	var not_seen: Array = must.filter(func(s): return not slots.has(s))
	_check(not_seen.is_empty(), "every kind of room turns up %s" % [not_seen])
	_check(seen.size() >= 30, "...and most of the rooms themselves (%d of %d)" % [seen.size(), MR.ROOMS.size()])


## The planner's own success, one try at a time (Floors.plan_floor, no
## retries): the hand-built rooms join up (tower_rooms.gd reskin) and most
## floors come out whole, with or without the tower's own task (Wake the
## Sun Seals, whose stones need room round them). Each failed try is planned
## again in play (rooms_floor), so a low rate costs time.
func _rates() -> void:
	var tower: Dictionary = Towers.TOWERS["manticore"]
	var n := 36
	var whole := {"": 0, "sunstones": 0}
	var empty := 0
	var t0 := Time.get_ticks_msec()
	for kind in ["", "sunstones"]:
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
	print("  (planner: %d of %d floors whole, %d of %d with the sun seals, %d rooms that wouldn't join; %d ms)" % [whole[""], n, whole["sunstones"], n, empty, Time.get_ticks_msec() - t0])
	_check(empty <= 1, "the hand-built rooms join up on (nearly) every floor planned (%d of %d didn't)" % [empty, n * 2])
	_check(whole[""] * 2 >= n, "most Manticore floors come out whole at the first try (%d of %d)" % [whole[""], n])
	_check(whole["sunstones"] * 2 >= n, "floors with Wake the Sun Seals come out whole at the first try as often (%d of %d)" % [whole["sunstones"], n])


## In play: the props, posts and low walls are drawn as the sandstone's own,
## an awning's or a colonnade's shade really hides you, a skylight's patch
## of sun gives you away, and the Entity explains the rooms the first time a
## room built round sun or shade is walked into.
func _in_play() -> void:
	print("manticore rooms: in play")
	await t._fresh_main()
	var main = t.main
	main.profile.regarded = true
	main.first_climb = false
	main.tower = "manticore"
	var found := false
	for n in 30:
		main._start_floor([3, 4, 5, 7][n % 4])
		await t._ticks(1)
		var tf = main.tower_floor
		if tf != null and is_instance_valid(tf) and not tf.props.is_empty() and not tf.posts.is_empty() and not tf.covers.is_empty() and not tf.sun_rooms.is_empty() and not tf.sunlit.is_empty():
			found = true
			break
	_check(found, "a Manticore floor has its props, posts, low walls, skylights and rooms built round sun and shade")
	if not found:
		return
	var tf = main.tower_floor
	_check(tf.props_layer != null and is_instance_valid(tf.props_layer) and tf.props_layer.get_parent() == main.room_view, "the props are drawn into the rooms' look")
	_check(tf.posts.all(func(pl): return String(pl["look"]) in Man.POSTS), "the rooms' columns, statues, obelisks, palms, fountains, dials and urns stand as pillars of their own look")
	var cover_ok := true
	for b in main.room_view.blocks:
		var all_c := true
		for tt in Man.Grid.tiles_in(b):
			all_c = all_c and tf.covers.has(tt)
		cover_ok = cover_ok and (tf.draw_cover(main.room_view, null, b) == all_c)
	_check(cover_ok, "a fallen column or a planter is drawn as the sandstone's own, any other low wall as a block")
	_check(load("res://scripts/story/entity.gd").TIPS.has("manticore_rooms") and String(load("res://scripts/story/entity.gd").TIPS["manticore_rooms"].get("more", "")) != "", "the Entity can explain the Manticore's rooms (and says more when asked)")
	for e in main.enemies():
		e.queue_free()
	await t._ticks(1)
	var p = main.player
	t.paused = false
	p.set_physics_process(true)
	p.velocity = Vector2.ZERO
	# A hand-placed awning's or colonnade's shade hides you.
	var room: int = tf.sun_rooms[0]
	var sh := Vector2i(-1, -1)
	for tt in tf.shade:  # (every room is hand-built: its shade is its awnings' and colonnades')
		if not main.is_solid(Man._world(tt)) and main.room_info.any(func(r): return Rect2(r["rect"]).has_point(Man._world(tt)) and String(r.get("shape", "")) == "hand"):
			sh = tt
			break
	if sh.x >= 0:
		p.global_position = Man._world(sh)
		await t._until(func(): return is_equal_approx(main.sight_k(), float(Man.SHADE["sight"])), 1.5)
	_check(sh.x >= 0 and is_equal_approx(main.sight_k(), float(Man.SHADE["sight"])), "a room's awnings and colonnades cast real shade: monsters notice you only from nearer (%.2f)" % main.sight_k())
	# A skylight's patch of sun gives you away.
	var sl: Vector2i = tf.sunlit.keys()[0]
	_check(tf.in_sun(Man._world(sl)) and not tf.in_shade(Man._world(sl)), "a skylight's patch of sun counts as the sun")
	# Walking into a room built round sun or shade, the Entity explains.
	var ri: Dictionary = main.room_info[room]
	var at := Rect2(ri["rect"]).get_center()
	for tt in Rooms.open_tiles(ri["rows"], 1):
		var q: Vector2 = Rect2(ri["rect"]).position + (Vector2(tt) + Vector2(0.5, 0.5)) * 40.0
		if not main.is_solid(q) and tf.pit_at(q).is_empty():
			at = q
			break
	p.global_position = at
	await t._until(func(): return tf.sun_rooms.is_empty(), 1.0)
	_check(tf.sun_rooms.is_empty(), "walking into a room built round sun and shade, the Entity explains the rooms")
	main._start_floor(3)
	await t._ticks(1)
	_check(tf == null or not is_instance_valid(tf) or tf.props_layer == null or not is_instance_valid(tf.props_layer) or tf.props_layer.is_queued_for_deletion(), "the props go with their floor")
