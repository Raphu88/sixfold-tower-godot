extends RefCounted
## The Chimera's hand-built rooms (scripts/world/towers/chimera_rooms.gd, placed
## by scripts/world/tower_rooms.gd): every map is sound (rows, tiles, sizes,
## doorways on every side, the stair's spot), every room can be walked from
## any of its doorways (all its floor, its chest, its monsters' spots, its
## rising spots, bushes, ferns and nests), and also round its thorns, closing
## thickets and pods with them as walls (only a strongbox or chest may wait
## in a small nook you cut into, never a creature), thorn walls grow in
## straight pieces, the counts go by sixes, the words are clean; over many
## floors every room is one of them, every floor can be finished, every
## floor has its thorn room, calm rooms hold no creature, thorn, bramble or
## pod, nothing of the thorns lies on the start or the stair, a lurker's
## bush has its briar, the rooms bring their thorns, thickets, brambles,
## pods and props, and every kind of room turns up; the planner stays
## healthy (with the Hungry Grove too); a room made in the room painter and
## switched on for the tower keeps its place; in play the props, posts and
## low walls are drawn, a room's own thorn wall stands and is cut, its pods
## glow, and the Entity explains the rooms.
## Run by smoke_test.gd (_part_tests).

const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Grid := preload("res://scripts/world/towers/water_wind_grid.gd")
const TR := preload("res://scripts/world/tower_rooms.gd")
const CR := preload("res://scripts/world/towers/chimera_rooms.gd")
const Chi := preload("res://scripts/world/towers/chimera_floor.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const CALM := ["start", "spring", "camp", "rest", "cache", "trader", "rival", "hall", "trap", "puzzle"]
## The marks a creature waits on (a room's own spots), and the thorns' own.
const SPOTS := ["chest", "rise", "lurk", "mantis", "whelp"]
const THORNY := ["thorn", "closing", "pod"]
## The most tiles a nook behind thorns may hold.
const NOOK_MAX := 6

var t


func run(smoke) -> void:
	t = smoke
	print("chimera rooms: the maps")
	_maps()
	_walkable()
	print("chimera rooms: many floors")
	_floors()
	_rates()
	_painted()
	await _in_play()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Every map is sound; the counts and words; the thorns.
func _maps() -> void:
	var probs: Array = TR.problems(CR)
	_check(probs.is_empty(), "every Chimera room's map is sound %s" % [probs])
	_check(CR.ROOMS.size() % 6 == 0, "the Chimera has rooms by sixes (%d)" % CR.ROOMS.size())
	var slots := {}
	for id in CR.ROOMS:
		var sl := String(CR.ROOMS[id]["slot"])
		slots[sl] = int(slots.get(sl, 0)) + 1
	var missing: Array = TR.SLOTS.filter(func(s): return not slots.has(s))
	_check(missing.is_empty(), "every job has a room of its own, the thorn room too %s" % [missing])
	_check(slots.values().all(func(n): return int(n) % 3 == 0 or int(n) == 1), "...each job's rooms by threes, a calm room each %s" % [slots])
	_check(TR.tower_has("chimera", "chasm"), "the Chimera's set has thorn rooms (so every floor gets one)")
	var words_ok := true
	var named := true
	var bad_words: Array = []
	var calm_clear := true
	var thorny := 0
	var podded := 0
	var brambled := 0
	var bent: Array = []
	for id in CR.ROOMS:
		var def: Dictionary = CR.ROOMS[id]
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
		var all := "".join(PackedStringArray(def["grid"]))
		if all.contains("t") or all.contains("k"):
			thorny += 1
		if all.contains("g") or all.contains("p"):
			podded += 1
		if all.contains("b"):
			brambled += 1
		# Calm rooms, halls, traps, puzzles and the entrance: no thorn, bramble, pod or creature.
		if String(def["slot"]) in CALM:
			for ch in "tkbgpudjR":
				calm_clear = calm_clear and not all.contains(ch)
			if String(def["slot"]) != "puzzle":
				calm_clear = calm_clear and not all.contains("M")
		# Thorn walls grow in straight pieces of THORN_PIECE tiles at most.
		var d: Dictionary = TR.design(CR, def, false, false)
		var tiles: Array = d["marks"].get("thorn", []) + d["marks"].get("closing", [])
		var n := 0
		for piece in Chi.pieces(d["marks"].get("thorn", [])) + Chi.pieces(d["marks"].get("closing", [])):
			n += piece.size()
			var lo: Vector2i = piece[0]
			var hi: Vector2i = piece[0]
			for tt in piece:
				lo = Vector2i(mini(lo.x, tt.x), mini(lo.y, tt.y))
				hi = Vector2i(maxi(hi.x, tt.x), maxi(hi.y, tt.y))
			if piece.size() > Chi.THORN_PIECE or (hi.x != lo.x and hi.y != lo.y) or (hi - lo).x + (hi - lo).y + 1 != piece.size():
				bent.append(id)
		if n != tiles.size():
			bent.append(id)
	_check(named, "every room has its name, and the rooms with a job their own theme (themes.gd get_theme)")
	_check(words_ok, "the rooms' words keep to the game's own terms %s" % [bad_words])
	_check(calm_clear, "the entrance, calm rooms, halls, traps and puzzles have no thorn, bramble, pod or creature")
	_check(bent.is_empty(), "every thorn wall grows in straight pieces of %d tiles at most %s" % [Chi.THORN_PIECE, bent])
	_check(thorny >= 6 and podded >= 12 and brambled >= 9, "many rooms are built round thorns, pods and brambles (%d, %d, %d)" % [thorny, podded, brambled])
	var sets := {}
	for id in CR.ROOMS:
		if CR.ROOMS[id].has("set"):
			sets[CR.ROOMS[id]["set"]] = true
	_check(sets.keys().all(func(s): return load("res://scripts/world/traps.gd").THEME_KINDS.has(s)) and sets.size() == 3 and sets.has("bramble") and sets.has("miasma"), "the trap rooms lay three trap sets, the Chimera's brambles and miasma among them %s" % [sets.keys()])


## Each room, every way it may be turned, walked from each of its doorways.
func _walkable() -> void:
	var bad: Array = []
	for id in CR.ROOMS:
		var def: Dictionary = CR.ROOMS[id]
		var flips: Array = [[false, false]]
		if TR.flips_x(def):
			flips.append([true, false])
		if TR.flips_y(def):
			flips.append([false, true])
			if TR.flips_x(def):
				flips.append([true, true])
		for f in flips:
			var d: Dictionary = TR.design(CR, def, f[0], f[1])
			var why := walk_room(def, d)
			if why != "":
				bad.append("%s %s: %s" % [id, f, why])
				break
	_check(bad.is_empty(), "every room can be walked from each doorway, and round its thorns and pods, with only a chest's nook to cut into %s" % [bad])


## "" if the room walks (see the top), else why not.
static func walk_room(def: Dictionary, d: Dictionary) -> String:
	var rows: Array = d["rows"]
	var size: Vector2i = d["size"]
	var marks: Dictionary = d["marks"]
	var thorns := {}
	for m in THORNY:
		for tt in marks.get(m, []):
			thorns[tt] = true
	var walkable := func(tt: Vector2i, cut: bool) -> bool:
		if tt.x < 0 or tt.y < 0 or tt.x >= size.x or tt.y >= size.y or (not cut and thorns.has(tt)):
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
	for m in SPOTS:
		need.append_array(marks.get(m, []))
	var creatures: Array = []
	for y in size.y:
		for x in size.x:
			if String(rows[y])[x] == "M":
				creatures.append(Vector2i(x, y))
	creatures.append_array(marks.get("rise", []))
	if String(def["slot"]) == "stair":
		need.append(Vector2i(size.x / 2, 1))
	var doors: Array = []
	for side in 4:
		for k in Rooms.door_slots(rows, side):
			doors.append([Vector2i(k, 0), Vector2i(k, size.y - 1), Vector2i(0, k), Vector2i(size.x - 1, k)][side])
	var flood := func(from: Vector2i, cut: bool) -> Dictionary:
		var seen := {from: true}
		var stack: Array = [from]
		while not stack.is_empty():
			var tt: Vector2i = stack.pop_back()
			for dd in Grid.N4:
				var n: Vector2i = tt + dd
				if not seen.has(n) and walkable.call(n, cut):
					seen[n] = true
					stack.append(n)
		return seen
	for from in doors:
		# Cutting through: everything.
		var seen: Dictionary = flood.call(from, true)
		for tt in floor_tiles + need:
			if not seen.has(tt):
				return "tile %s isn't reached from the doorway at %s" % [tt, from]
		# Round the thorns and pods: every doorway, every creature and the stair;
		# what's left behind thorns is a small nook with no creature in it.
		var round: Dictionary = flood.call(from, false)
		for tt in doors + creatures:
			if not round.has(tt):
				return "%s is cut off by thorns from the doorway at %s" % [tt, from]
		if String(def["slot"]) == "stair" and not round.has(Vector2i(size.x / 2, 1)):
			return "the stair is cut off by thorns"
		var left: Array = floor_tiles.filter(func(x): return not round.has(x) and not thorns.has(x))
		for tt in left:
			var nook: Dictionary = {tt: true}
			var q: Array = [tt]
			while not q.is_empty():
				var c: Vector2i = q.pop_back()
				for dd in Grid.N4:
					var n: Vector2i = c + dd
					if not nook.has(n) and walkable.call(n, false):
						nook[n] = true
						q.append(n)
			if nook.size() > NOOK_MAX:
				return "a nook of %d tiles behind thorns at %s" % [nook.size(), tt]
	return ""


## Many floors: every room hand-built; finished; a thorn room on each; calm
## rooms clear; nothing of the thorns on the start or the stair; bushes have
## their briars; the thorns and props in play; every kind of room turns up.
func _floors() -> void:
	var tower: Dictionary = Towers.TOWERS["chimera"]
	TR.STATS = {"placed": 0, "fallback": 0, "painted": 0, "failed": 0}
	var seen := {}
	var slots := {}
	var bad: Array = []
	var all_hand := true
	var calm_ok := true
	var clear_ok := true
	var thorn_room := 0
	var bushes := 0
	var briars := 0
	var props := 0
	var covers := 0
	var posts := 0
	var room_thorns := 0
	var room_closing := 0
	var brambles := 0
	var pods := 0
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
		var w: Dictionary = plan.get("thornwild", {})
		props += w.get("props", []).size()
		covers += w.get("covers", {}).size()
		posts += plan["pillars"].filter(func(pl): return String(pl.get("look", "")) in Chi.POSTS).size()
		pods += w.get("pods", []).size()
		var bset := {}
		for b in w.get("brambles", []):
			for tt in b["tiles"]:
				bset[tt] = true
		brambles += bset.size()
		var thorn_rects: Array = []
		for th in w.get("thorns", []):
			if th.get("hand", false):
				room_thorns += 1
				room_closing += 1 if th["kind"] == "closing" else 0
			for tt in th["tiles"]:
				thorn_rects.append(Chi._tile_rect(tt))
		for p in [plan["start"], plan["stair"]]:
			clear_ok = clear_ok and not thorn_rects.any(func(r): return r.grow(8.0).has_point(p))
			clear_ok = clear_ok and not w.get("pods", []).any(func(pd): return Vector2(pd["pos"]).distance_to(p) < 60.0)
		var themes: Array = plan["themes"]
		var has_thorn_room := false
		for i in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][i]
			var id := String(ri["id"])
			if not (ri["shape"] == "hand" and CR.ROOMS.has(id)):
				all_hand = false
				continue
			seen[id] = int(seen.get(id, 0)) + 1
			var sl := String(CR.ROOMS[id]["slot"])
			slots[sl] = true
			has_thorn_room = has_thorn_room or sl == "chasm"
			var th: Dictionary = Themes.get_theme(String(themes[i]))
			var rect := Rect2(ri["rect"])
			if String(th["kind"]) in ["good", "calm"] or String(th["feature"]) in ["rest", "trader", "rival"]:
				if plan["monsters"].any(func(m): return rect.grow(-4.0).has_point(m[1])):
					calm_ok = false
				if w.get("pods", []).any(func(pd): return rect.has_point(pd["pos"])) or thorn_rects.any(func(r): return rect.encloses(r)):
					calm_ok = false
				if bset.keys().any(func(tt): return rect.has_point(Chi._world(tt))):
					calm_ok = false
			if CR.ROOMS[id]["grid"].any(func(r): return String(r).contains("u")) and fl >= int(Floors.MONSTERS["briar"]["from"]):
				bushes += 1
				if plan["monsters"].any(func(m): return m[0] == "briar" and rect.has_point(m[1])):
					briars += 1
		if has_thorn_room:
			thorn_room += 1
	print("  (60 floors in %d ms; %s; room thorns %d (closing %d), bramble tiles %d, pods %d, props %d, posts %d, covers %d)" % [Time.get_ticks_msec() - t0, TR.STATS, room_thorns, room_closing, brambles, pods, props, posts, covers])
	_check(bad.is_empty(), "every Chimera floor can be finished: the stair, every room, lock and chest %s" % [bad.slice(0, 4)])
	_check(all_hand and TR.STATS["fallback"] == 0, "every room of every floor is one of the Chimera's hand-built rooms %s" % [TR.STATS])
	_check(thorn_room == floors_n and floors_n > 0, "every floor has its thorn room (%d of %d)" % [thorn_room, floors_n])
	_check(calm_ok, "calm and good rooms (the spring, the shrine, a camp...) hold no creature, thorn, bramble or pod")
	_check(clear_ok, "no thorn wall or pod lies on the start or the stair")
	_check(bushes > 0 and briars * 2 >= bushes, "a room built with a lurker's bush has its briar (%d of %d)" % [briars, bushes])
	_check(props > floors_n and covers > 0 and posts > floors_n, "the rooms are furnished: bones, ferns, vines, caps, nests, glowworms, logs, pools, trees, toadstools, shrines, stones, root arches (%d, %d, %d)" % [props, covers, posts])
	_check(room_thorns >= floors_n and room_closing > 0 and brambles >= floors_n * 4 and pods >= floors_n * 2, "the rooms bring their own thorn walls, closing thickets, brambles and pods (%d, %d, %d, %d over %d floors)" % [room_thorns, room_closing, brambles, pods, floors_n])
	var must: Array = ["start", "stair", "den", "archers", "post", "trap", "chasm", "hall", "puzzle"]
	var not_seen: Array = must.filter(func(s): return not slots.has(s))
	_check(not_seen.is_empty(), "every kind of room turns up %s" % [not_seen])
	_check(seen.size() >= 30, "...and most of the rooms themselves (%d of %d)" % [seen.size(), CR.ROOMS.size()])


## The planner's own success, one try at a time (Floors.plan_floor, no
## retries): the hand-built rooms join up (tower_rooms.gd reskin) and most
## floors come out whole, with or without the tower's own task (the Hungry
## Grove, whose heart-roots need room across the floor). Each failed try is
## planned again in play (rooms_floor), so a low rate costs time.
func _rates() -> void:
	var tower: Dictionary = Towers.TOWERS["chimera"]
	var n := 36
	var whole := {"": 0, "heartroots": 0}
	var empty := 0
	var t0 := Time.get_ticks_msec()
	for kind in ["", "heartroots"]:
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
	print("  (planner: %d of %d floors whole, %d of %d with the Hungry Grove, %d rooms that wouldn't join; %d ms)" % [whole[""], n, whole["heartroots"], n, empty, Time.get_ticks_msec() - t0])
	_check(empty <= 1, "the hand-built rooms join up on (nearly) every floor planned (%d of %d didn't)" % [empty, n * 2])
	_check(whole[""] * 2 >= n, "most Chimera floors come out whole at the first try (%d of %d)" % [whole[""], n])
	_check(whole["heartroots"] * 2 >= n, "floors with the Hungry Grove come out whole at the first try as often (%d of %d)" % [whole["heartroots"], n])


## A room made in the room painter and switched on for the tower still
## reaches its climbs: the planner lays it now and then for its job and
## tower_rooms.gd reskin keeps it (never as the floor's thorn room, which
## must be one of the set's).
func _painted() -> void:
	var tower: Dictionary = Towers.TOWERS["chimera"]
	var was: Array = Rooms.custom.duplicate()
	var room := {"id": "test_painted_ring", "role": "combat", "from": 1, "flip": true, "towers": ["chimera"], "ok": ["chimera"], "on": true, "grid": [
		".............",
		".............",
		"...M.....M...",
		".............",
		"....#...#....",
		".............",
		"....#...#....",
		".............",
		"......M......",
		".............",
	]}
	Rooms.custom = [room]
	TR.STATS = {"placed": 0, "fallback": 0, "painted": 0, "failed": 0}
	var found := 0
	var kept := true
	var empty := 0
	for i in 120:
		var plan: Dictionary = Floors.plan_floor(3 + i % 6, tower)
		if plan.is_empty():
			empty += 1
			continue
		for k in plan["room_info"].size():
			var ri: Dictionary = plan["room_info"][k]
			if String(ri["id"]) == room["id"]:
				found += 1
				kept = kept and String(ri["shape"]) == "prefab" and String(plan["themes"][k]) != "chasm" and not ri.has("hand")
	Rooms.custom = [room.merged({"towers": ["gryphon"], "ok": ["gryphon", "chimera"]}, true)]
	var elsewhere := false
	for i in 30:
		var plan: Dictionary = Floors.plan_floor(3 + i % 6, tower)
		elsewhere = elsewhere or (not plan.is_empty() and room["id"] in plan["room_ids"])
	Rooms.custom = was
	print("  (a painted room: on %d of 120 floors, %s, %d floors replanned)" % [found, TR.STATS, empty])
	_check(found >= 3 and kept and int(TR.STATS["painted"]) == found, "a painted room switched on for the tower keeps its place among the hand-built rooms (%d floors)" % found)
	_check(empty <= 4, "...and the floor's rooms still join round it (%d of 120 didn't)" % empty)
	_check(not elsewhere, "...but only in the towers it's switched on for")


## In play: the props, posts and low walls are drawn as the Thornwild's own,
## a room's own thorn wall stands and is cut, its pods glow, and the Entity
## explains the rooms the first time a room built round thorns is walked into.
func _in_play() -> void:
	print("chimera rooms: in play")
	await t._fresh_main()
	var main = t.main
	main.profile.regarded = true
	main.first_climb = false
	main.tower = "chimera"
	var found := false
	for n in 30:
		main._start_floor([3, 4, 5, 7][n % 4])
		await t._ticks(1)
		var tf = main.tower_floor
		if tf != null and is_instance_valid(tf) and not tf.props.is_empty() and not tf.posts.is_empty() and not tf.tip_rooms.is_empty() and tf.thorns.any(func(x): return x.has("room") or _in_hand_room(main, x)) and tf.pods.any(func(pd): return pd.get("hand", false)):
			found = true
			break
	_check(found, "a Chimera floor has its props, posts, a room's own thorn wall and pods, and rooms built round thorns")
	if not found:
		return
	var tf = main.tower_floor
	_check(tf.props_layer != null and is_instance_valid(tf.props_layer) and tf.props_layer.get_parent() == main.room_view, "the props are drawn into the rooms' look")
	_check(tf.posts.all(func(pl): return String(pl["look"]) in Chi.POSTS), "the rooms' trees, toadstools, shrines, stones and root arches stand as pillars of their own look")
	var cover_ok := true
	for b in main.room_view.blocks:
		var all_c := true
		for tt in Chi.Grid.tiles_in(b):
			all_c = all_c and tf.covers.has(tt)
		cover_ok = cover_ok and (tf.draw_cover(main.room_view, null, b) == all_c)
	_check(cover_ok, "a fallen log or a pool is drawn as the Thornwild's own, any other low wall as a root clump")
	var tips: Dictionary = load("res://scripts/story/entity.gd").TIPS
	_check(tips.has("chimera_rooms") and String(tips["chimera_rooms"]["tip"]).length() <= 170 and String(tips["chimera_rooms"].get("more", "")).length() >= 60, "the Entity can explain the Chimera's rooms, briefly (and says more when asked)")
	if main.lighting != null:
		_check(tf.pods.filter(func(pd): return pd.get("hand", false)).all(func(pd): return pd.has("light")), "a room's own pods glow for real")
	for e in main.enemies():
		e.queue_free()
	await t._ticks(1)
	var p = main.player
	t.paused = false
	p.set_physics_process(true)
	p.velocity = Vector2.ZERO
	# A room's own thorn wall stands across its floor, and a blow's worth cuts it.
	var own: Array = tf.thorns.filter(func(x): return _in_hand_room(main, x) and x["state"] == "grown")
	if not own.is_empty():
		var th: Dictionary = own[0]
		_check(th["body"] != null and is_instance_valid(th["body"]), "a room's own thorn wall stands")
		tf.cut(th)
		_check(th["state"] == "cut" and th["body"] == null, "...and cuts like any other")
	# Walking into a room built round thorns, the Entity explains.
	var room: int = tf.tip_rooms[0]
	var ri: Dictionary = main.room_info[room]
	var at := Rect2(ri["rect"]).get_center()
	for tt in Rooms.open_tiles(ri["rows"], 1):
		var q: Vector2 = Rect2(ri["rect"]).position + (Vector2(tt) + Vector2(0.5, 0.5)) * 40.0
		if not main.is_solid(q) and not tf.pods.any(func(pd): return Vector2(pd["pos"]).distance_to(q) < 50.0):
			at = q
			break
	p.global_position = at
	await t._until(func(): return tf.tip_rooms.is_empty(), 1.0)
	_check(tf.tip_rooms.is_empty(), "walking into a room built round thorns, the Entity explains the rooms")
	main._start_floor(3)
	await t._ticks(1)
	_check(tf == null or not is_instance_valid(tf) or tf.props_layer == null or not is_instance_valid(tf.props_layer) or tf.props_layer.is_queued_for_deletion(), "the props go with their floor")


## Whether a thorn wall in play stands in a hand-built room (not a passage).
func _in_hand_room(main, th: Dictionary) -> bool:
	var c: Vector2 = Rect2(th["rect"]).get_center()
	return main.room_info.any(func(r): return String(r.get("shape", "")) == "hand" and Rect2(r["rect"]).has_point(c))
