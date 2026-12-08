extends RefCounted
## The Wyvern's hand-built rooms (scripts/world/towers/wyvern_rooms.gd, placed by
## scripts/world/tower_rooms.gd): every map is sound (rows, tiles, sizes,
## doorways on every side, the stair's spot), every room can be walked from
## any of its doorways without crossing molten metal (all its floor, its
## chest, its monsters' spots, its rising spots, its golems' stands, its
## bridges; a raised bridge only once its crank is reached), a stretch of
## metal holds chain bridges or one raised bridge, a furnace has a water
## barrel beside it, the counts go by sixes, the words are clean; over many
## floors every room is one of them, every floor can be finished (stair,
## rooms, locks, chests) even with every raised bridge left up, every floor
## has its metal room, calm rooms hold no creature, no furnace and no metal,
## the metal keeps off what the floor needs, a golem's stand has its golem,
## and every kind of room turns up; the planner stays healthy; in play the
## metal is real, the props, benches, troughs and cages are drawn, the
## furnaces breathe and the Entity explains the rooms. Run by
## smoke_test.gd (_part_tests).

const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Grid := preload("res://scripts/world/towers/water_wind_grid.gd")
const TR := preload("res://scripts/world/tower_rooms.gd")
const WR := preload("res://scripts/world/towers/wyvern_rooms.gd")
const Wyv := preload("res://scripts/world/towers/wyvern_floor.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const CALM := ["start", "spring", "camp", "rest", "cache", "trader", "rival", "hall", "trap", "puzzle"]

var t


func run(smoke) -> void:
	t = smoke
	print("wyvern rooms: the maps")
	_maps()
	_walkable()
	print("wyvern rooms: many floors")
	_floors()
	_rates()
	await _in_play()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Every map is sound; the counts and words; the metal and the fires.
func _maps() -> void:
	var probs: Array = TR.problems(WR)
	_check(probs.is_empty(), "every Wyvern room's map is sound %s" % [probs])
	_check(WR.ROOMS.size() % 6 == 0, "the Wyvern has rooms by sixes (%d)" % WR.ROOMS.size())
	var slots := {}
	for id in WR.ROOMS:
		var sl := String(WR.ROOMS[id]["slot"])
		slots[sl] = int(slots.get(sl, 0)) + 1
	var missing: Array = TR.SLOTS.filter(func(s): return not slots.has(s))
	_check(missing.is_empty(), "every job has a room of its own, the metal room too %s" % [missing])
	_check(slots.values().all(func(n): return int(n) % 3 == 0 or int(n) == 1), "...each job's rooms by threes, a calm room each %s" % [slots])
	_check(TR.tower_has("wyvern", "chasm"), "the Wyvern's set has metal rooms (so every floor gets one)")
	var words_ok := true
	var named := true
	var bad_words: Array = []
	var calm_clear := true
	var mixed: Array = []
	var no_crank: Array = []
	var cold: Array = []
	for id in WR.ROOMS:
		var def: Dictionary = WR.ROOMS[id]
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
		# Calm rooms, halls, traps, puzzles and the entrance: no metal, no furnace, no barrel, no creature's stand.
		if String(def["slot"]) in CALM:
			for ch in "lbkcFuyR":
				calm_clear = calm_clear and not all.contains(ch)
			if String(def["slot"]) != "puzzle":
				calm_clear = calm_clear and not all.contains("M")
		# Each stretch of metal: chain bridges or one raised bridge (its crank in the room), never both.
		var metal := {}
		for y in grid.size():
			for x in String(grid[y]).length():
				var ch := String(grid[y])[x]
				if ch in ["l", "b", "k"]:
					metal[Vector2i(x, y)] = ch
		for comp in Wyv.Grid.components(metal.keys(), Wyv.Grid.SIDES):
			var kinds := {}
			for tt in comp:
				kinds[metal[tt]] = true
			if kinds.has("b") and kinds.has("k"):
				mixed.append(id)
			if kinds.has("k") and not all.contains("c"):
				no_crank.append(id)
		# A furnace has a water barrel near enough to quench it (wyvern_floor.gd BARREL "reach").
		for y in grid.size():
			for x in String(grid[y]).length():
				if String(grid[y])[x] != "F":
					continue
				var near := false
				for y2 in grid.size():
					for x2 in String(grid[y2]).length():
						if String(grid[y2])[x2] == "u" and Vector2(x2 - x, y2 - y).length() * 40.0 < float(Wyv.BARREL["reach"]):
							near = true
				if not near:
					cold.append(id)
	_check(named, "every room has its name, and the rooms with a job their own theme (themes.gd get_theme)")
	_check(words_ok, "the rooms' words keep to the game's own terms %s" % [bad_words])
	_check(calm_clear, "the entrance, calm rooms, halls, traps and puzzles have no metal, furnace, barrel or creature")
	_check(mixed.is_empty() and no_crank.is_empty(), "a stretch of metal holds chain bridges or one raised bridge with its crank, never both %s %s" % [mixed, no_crank])
	_check(cold.is_empty(), "every furnace has a water barrel near enough to quench it %s" % [cold])
	var sets := {}
	for id in WR.ROOMS:
		if WR.ROOMS[id].has("set"):
			sets[WR.ROOMS[id]["set"]] = true
	_check(sets.keys().all(func(s): return load("res://scripts/world/traps.gd").THEME_KINDS.has(s)) and sets.size() == 3 and sets.has("furnace"), "the trap rooms lay three trap sets, the Furnace's among them %s" % [sets.keys()])


## Each room, every way it may be turned, walked from each of its doorways:
## all its floor is reached without crossing metal (bridges are floor; a
## raised bridge once its crank is reached), its chest, monsters' spots,
## rising spots and stands among it, the stair's spot in a stair room.
func _walkable() -> void:
	var bad: Array = []
	for id in WR.ROOMS:
		var def: Dictionary = WR.ROOMS[id]
		var flips: Array = [[false, false]]
		if TR.flips_x(def):
			flips.append([true, false])
		if TR.flips_y(def):
			flips.append([false, true])
			if TR.flips_x(def):
				flips.append([true, true])
		for f in flips:
			var d: Dictionary = TR.design(WR, def, f[0], f[1])
			var why := walk_room(def, d)
			if why != "":
				bad.append("%s %s: %s" % [id, f, why])
				break
	_check(bad.is_empty(), "every room can be walked from each doorway without crossing molten metal %s" % [bad])


static func walk_room(def: Dictionary, d: Dictionary) -> String:
	var rows: Array = d["rows"]
	var size: Vector2i = d["size"]
	var marks: Dictionary = d["marks"]
	var metal := {}
	for tt in marks.get("molten", []):
		metal[tt] = true
	var raised := {}
	for tt in marks.get("raised", []):
		raised[tt] = true
	var cranks: Array = marks.get("crank", [])
	# A bridge spans the metal: along its row or its column, past the other
	# bridge tiles, there is metal on both sides.
	var deck := {}
	for tt in marks.get("bridge", []) + marks.get("raised", []):
		deck[tt] = true
	var metal_past := func(tt: Vector2i, dd: Vector2i) -> bool:
		var q: Vector2i = tt + dd
		while deck.has(q):
			q += dd
		return metal.has(q)
	for tt in deck:
		var across: bool = metal_past.call(tt, Vector2i.LEFT) and metal_past.call(tt, Vector2i.RIGHT)
		var down: bool = metal_past.call(tt, Vector2i.UP) and metal_past.call(tt, Vector2i.DOWN)
		if not across and not down:
			return "a bridge at %s isn't over metal" % [tt]
	var walkable := func(tt: Vector2i, lowered: bool) -> bool:
		if tt.x < 0 or tt.y < 0 or tt.x >= size.x or tt.y >= size.y or metal.has(tt) or (raised.has(tt) and not lowered):
			return false
		return ".M~wPL".contains(String(rows[tt.y])[tt.x])
	var floor_tiles: Array = []
	for y in size.y:
		for x in size.x:
			if walkable.call(Vector2i(x, y), true):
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
				if not seen_c.has(n) and walkable.call(n, true):
					seen_c[n] = true
					comp.append(n)
		if railed and not edge:
			for c in comp:
				penned[c] = true
	floor_tiles = floor_tiles.filter(func(x): return not penned.has(x))
	var need: Array = []
	for m in ["chest", "rise", "stand", "bridge", "raised", "crank"]:
		need.append_array(marks.get(m, []))
	if String(def["slot"]) == "stair":
		need.append(Vector2i(size.x / 2, 1))
	for side in 4:
		for k in Rooms.door_slots(rows, side):
			var from: Vector2i = [Vector2i(k, 0), Vector2i(k, size.y - 1), Vector2i(0, k), Vector2i(size.x - 1, k)][side]
			var seen := {}
			var lowered := false
			for phase in 2:
				# (first without the raised bridge; if its crank was reached, again with it down)
				seen = {from: true}
				var stack: Array = [from]
				while not stack.is_empty():
					var tt: Vector2i = stack.pop_back()
					for dd in Grid.N4:
						var n: Vector2i = tt + dd
						if not seen.has(n) and walkable.call(n, lowered):
							seen[n] = true
							stack.append(n)
				if lowered or raised.is_empty() or not cranks.any(func(c): return seen.has(c)):
					break
				lowered = true
			for tt in floor_tiles + need:
				if not seen.has(tt):
					return "tile %s isn't reached from the doorway at side %d, %d" % [tt, side, k]
	return ""


## Many floors: every room hand-built; finished (stair, rooms, locks,
## chests), even with every raised bridge left up and every room's metal as
## rock; a metal room on each; calm rooms empty and cool; metal off what
## matters; stands have their golems; every kind of room turns up.
func _floors() -> void:
	var tower: Dictionary = Towers.TOWERS["wyvern"]
	TR.STATS = {"placed": 0, "fallback": 0, "failed": 0}
	var seen := {}
	var slots := {}
	var bad: Array = []
	var all_hand := true
	var calm_ok := true
	var clear_ok := true
	var metal_room := 0
	var golems := 0
	var stands := 0
	var props := 0
	var covers := 0
	var furnaces := 0
	var cranks := 0
	var hand_channels := 0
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
		# Every raised bridge left up (its crank never struck): still everything reached but what lies beyond it on purpose.
		var g := Reach.plan_grid(plan)
		var start := Reach.tile(plan["start"])
		var walls := {}
		var beyond := {}  # rooms whose strongbox lies beyond a raised bridge (a lever's door: reach.gd proves the crank)
		for ch in spec.get("channels", []):
			if ch.has("crank"):
				cranks += 1
				for tt in ch["bridge"]:
					walls[tt] = true
				beyond[int(ch["room"])] = true
		var walked := Grid.walk(g, start, walls)
		if not Reach.near_reached(walked, g["size"], plan["stair"]):
			bad.append("%d: the stair is beyond a raised bridge" % fl)
		for ch in plan.get("chests", []):
			if not beyond.has(int(ch["room"])) and not Reach.near_reached(walked, g["size"], ch["pos"]):
				bad.append("%d: a chest in room %d is beyond the metal" % [fl, int(ch["room"])])
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var reached := false
			for r in ri["walk"]:
				reached = reached or Reach.rect_reached(walked, g["size"], r)
			if not reached:
				bad.append("%d: room %d is beyond the metal" % [fl, i])
		var metal := {}
		for ch in spec.get("channels", []):
			if ch.get("hand", false):
				hand_channels += 1
			for tt in ch["tiles"]:
				if not (tt in ch["bridge"]):
					metal[tt] = true
		for p in [plan["start"], plan["stair"]] + plan.get("chests", []).map(func(x): return x["pos"]) + plan["monsters"].map(func(m): return m[1]):
			clear_ok = clear_ok and not metal.has(Wyv.grid_tile(p))
		props += spec.get("props", []).size()
		covers += spec.get("covers", {}).size()
		furnaces += spec.get("furnaces", []).size()
		var themes: Array = plan["themes"]
		var has_metal_room := false
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var id := String(ri["id"])
			if not (ri["shape"] == "hand" and WR.ROOMS.has(id)):
				all_hand = false
				continue
			seen[id] = int(seen.get(id, 0)) + 1
			var sl := String(WR.ROOMS[id]["slot"])
			slots[sl] = true
			has_metal_room = has_metal_room or sl == "chasm"
			var th: Dictionary = Themes.get_theme(String(themes[i]))
			var rect := Rect2(ri["rect"])
			if String(th["kind"]) in ["good", "calm"] or String(th["feature"]) in ["rest", "trader", "rival"]:
				if plan["monsters"].any(func(m): return rect.grow(-4.0).has_point(m[1])):
					calm_ok = false
				if spec.get("furnaces", []).any(func(f): return rect.has_point(f["pos"])) or spec.get("channels", []).any(func(ch): return int(ch["room"]) == i):
					calm_ok = false
			if fl >= int(Floors.MONSTERS["golem"]["from"]) and WR.ROOMS[id]["grid"].any(func(r): return String(r).contains("y")):
				stands += 1
				if plan["monsters"].any(func(m): return m[0] == "golem" and rect.has_point(m[1])):
					golems += 1
		if has_metal_room:
			metal_room += 1
	print("  (60 floors in %d ms; %s)" % [Time.get_ticks_msec() - t0, TR.STATS])
	_check(bad.is_empty(), "every floor can be finished, with every raised bridge left up: the stair, every room, lock and chest %s" % [bad.slice(0, 4)])
	_check(all_hand and TR.STATS["fallback"] == 0, "every room of every floor is one of the Wyvern's hand-built rooms %s" % [TR.STATS])
	_check(metal_room == floors_n and floors_n > 0, "every floor has its metal room (%d of %d)" % [metal_room, floors_n])
	_check(calm_ok, "calm and good rooms (the cistern, the shrine, a camp...) hold no creature, no furnace and no metal")
	_check(clear_ok, "no metal lies under the start, the stair, a chest or a monster")
	_check(stands > 0 and golems * 2 >= stands, "a room built with golems' stands has its golem (%d of %d)" % [golems, stands])
	_check(props > 0 and covers > 0, "the rooms are furnished: slag, moulds, rails, chains, benches, troughs, cages (%d, %d)" % [props, covers])
	_check(hand_channels >= floors_n and furnaces * 2 >= floors_n and cranks >= 3, "rooms are built round metal, furnaces breathe in them and some bridges are raised (%d channels, %d furnaces, %d cranks over %d floors)" % [hand_channels, furnaces, cranks, floors_n])
	var must: Array = ["start", "stair", "den", "archers", "post", "trap", "chasm", "hall", "puzzle"]
	var not_seen: Array = must.filter(func(s): return not slots.has(s))
	_check(not_seen.is_empty(), "every kind of room turns up %s" % [not_seen])
	_check(seen.size() >= 30, "...and most of the rooms themselves (%d of %d)" % [seen.size(), WR.ROOMS.size()])


## The planner's own success, one try at a time (Floors.plan_floor, no
## retries): the hand-built rooms join up (tower_rooms.gd reskin) and most
## floors come out whole, with or without the tower's own task (Stoke the
## Furnaces). Each failed try is planned again in play (rooms_floor), so a
## low rate costs time.
func _rates() -> void:
	var tower: Dictionary = Towers.TOWERS["wyvern"]
	var n := 36
	var whole := {"": 0, "furnaces": 0}
	var empty := 0
	var t0 := Time.get_ticks_msec()
	for kind in ["", "furnaces"]:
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
	print("  (planner: %d of %d floors whole, %d of %d with the furnaces, %d rooms that wouldn't join; %d ms)" % [whole[""], n, whole["furnaces"], n, empty, Time.get_ticks_msec() - t0])
	_check(empty <= 1, "the hand-built rooms join up on (nearly) every floor planned (%d of %d didn't)" % [empty, n * 2])
	_check(whole[""] * 2 >= n, "most Wyvern floors come out whole at the first try (%d of %d)" % [whole[""], n])
	_check(whole["furnaces"] * 2 >= n, "floors with Stoke the Furnaces come out whole at the first try as often (%d of %d)" % [whole["furnaces"], n])


## In play: the metal is real, the props, posts and low walls are drawn as
## the forge's own, the furnaces breathe heat, and the Entity explains the
## rooms the first time a room built round metal is walked into.
func _in_play() -> void:
	print("wyvern rooms: in play")
	await t._fresh_main()
	var main = t.main
	main.profile.regarded = true
	main.first_climb = false
	main.tower = "wyvern"
	var found := false
	for n in 30:
		main._start_floor([3, 4, 5, 7][n % 4])
		await t._ticks(1)
		var tf = main.tower_floor
		if tf != null and is_instance_valid(tf) and not tf.props.is_empty() and not tf.metal_rooms.is_empty() and not tf.posts.is_empty() and not tf.covers.is_empty():
			found = true
			break
	_check(found, "a Wyvern floor has its props, posts, low walls and rooms built round metal")
	if not found:
		return
	var tf = main.tower_floor
	_check(tf.props_layer != null and is_instance_valid(tf.props_layer) and tf.props_layer.get_parent() == main.room_view, "the props are drawn into the rooms' look")
	_check(tf.posts.all(func(pl): return String(pl["look"]) in Wyv.POSTS), "the rooms' anvils, columns, slag heaps, carts, crucibles and cold furnaces stand as pillars of their own look")
	var cover_ok := true
	for b in main.room_view.blocks:
		var all_c := true
		for tt in Wyv.Grid.tiles_in(b):
			all_c = all_c and tf.covers.has(tt)
		cover_ok = cover_ok and (tf.draw_cover(main.room_view, null, b) == all_c)
	_check(cover_ok, "a bench, trough or cage is drawn as the forge's own, any other low wall as a block")
	_check(load("res://scripts/story/entity.gd").TIPS.has("wyvern_rooms"), "the Entity can explain the Wyvern's rooms")
	# A room's metal is real: nobody walks it, and monsters path round it.
	var room: int = tf.metal_rooms[0]
	var ri: Dictionary = main.room_info[room]
	var mt := Vector2i(-1, -1)
	for ch in tf.channels:
		if ch.get("hand", false) and int(ch["room"]) == room:
			for tt in ch["tiles"]:
				if not (tt in ch["bridge"]):
					mt = tt
					break
		if mt != Vector2i(-1, -1):
			break
	_check(mt != Vector2i(-1, -1) and tf.is_molten(Wyv._world(mt)) and main.is_solid(Wyv._world(mt)) and main.astar.is_point_solid(mt), "a room's metal is real: no one walks it, out of the monsters' paths")
	# A hand-built furnace breathes heat.
	var hand_f: Array = tf.furnaces.filter(func(f): return main.pillars.any(func(pl): return String(pl.get("look", "")) == "furnace" and Vector2(pl["pos"]).distance_to(f["pos"]) < 2.0))
	if not hand_f.is_empty():
		var f: Dictionary = hand_f[0]
		f["quench"] = 0.0
		f["phase"] = 1.0 - Time.get_ticks_msec() / 1000.0 / float(Wyv.HEAT["cycle"]) - 0.02  # (just into its hot spell)
		_check(tf.heat_at(f["pos"] + Vector2(0, 40)) >= 1.0, "a room's furnace breathes heat")
		f["phase"] = 0.0
	# Walking into a room built round metal, the Entity explains.
	for e in main.enemies():
		e.queue_free()
	await t._ticks(1)
	var at := Rect2(ri["rect"]).get_center()
	for tt in Rooms.open_tiles(ri["rows"], 1):
		var q: Vector2 = Rect2(ri["rect"]).position + (Vector2(tt) + Vector2(0.5, 0.5)) * 40.0
		if not tf.is_molten(q) and not main.is_solid(q) and tf.heat_at(q) <= 0.0:
			at = q
			break
	main.player.global_position = at
	await t._ticks(3)
	_check(tf.metal_rooms.is_empty(), "walking into a room built round metal, the Entity explains the rooms")
	main._start_floor(3)
	await t._ticks(1)
	_check(tf == null or not is_instance_valid(tf) or tf.props_layer == null or not is_instance_valid(tf.props_layer) or tf.props_layer.is_queued_for_deletion(), "the props go with their floor")
