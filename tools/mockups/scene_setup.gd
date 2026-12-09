extends RefCounted
## Shared by the look mockups (tools/mockups/, for the owner to choose a
## look; not part of the game): builds a real Wyvern floor, finds an ordinary
## room with monsters, a chest, a light and props, puts the climber in it, and
## frames it. Every mockup draws this same room.

const TOWER := "wyvern"
const FLOORS := [4, 5, 3, 7]


static func build(tree: SceneTree, seed_n := 7):
	var main = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	for i in 3:
		await tree.process_frame
	seed(seed_n)  # (after main's own randomize(): the same floors every run)
	main.player.mouse_aim = false
	main.profile.regarded = true
	main.first_climb = false
	main.tower = TOWER
	main._apply_tower_look()
	var best := -1
	for n in 80:
		main._start_floor(FLOORS[n % FLOORS.size()])  # (no frames between: the same floors every run)
		var r := _pick_room(main)
		if r >= 0:
			best = r
			break
	if best < 0:
		push_error("no room found")
		return null
	for k in 12:
		await tree.physics_frame
	var info: Dictionary = main.room_info[best]
	var rect: Rect2 = info["rect"]
	var foes: Array = _foes_in(main, rect)
	for e in main.enemies():
		e.set_physics_process(false)
		if not foes.has(e):
			e.visible = false
	# The climber stands in the room, a little left of its middle, facing the foes.
	var spot: Vector2 = _free_spot(main, rect, foes)
	main.player.global_position = spot
	main.player.reset_physics_interpolation()
	main.player.aim = Vector2.RIGHT
	main.screen.cam_prev = spot
	main.screen.cam_curr = spot
	main.camera.position = spot
	main.camera.reset_smoothing()
	main.room_entered[best] = true
	main.room_at = best
	if main.fog != null and main.fog.has_method("reveal_room"):
		main.fog.reveal_room(best)
	if main.hud != null:
		main.hud.get_parent().visible = false  # (the HUD's whole layer: the world alone)
	main.banner = {}
	tree.set_meta("mock_room", best)
	for i in 30:
		await tree.process_frame
	main.camera.position = spot
	main.camera.reset_smoothing()
	for i in 4:
		await tree.process_frame
	print("room ", best, " ", rect, " player ", main.player.global_position, " foes ", _foes_in(main, rect).size())
	return main


## A room with three or four foes (no champion) and a chest, and the
## forge's things: molten metal and a furnace or a pillar of its own look,
## that the camera can centre on. Returns its index, else -1.
static func _pick_room(main) -> int:
	var chests: Array = main.room_rewards.chests
	var tf = main.tower_floor
	for i in main.room_info.size():
		var info: Dictionary = main.room_info[i]
		var rect: Rect2 = info["rect"]
		if rect.size.x < 360 or rect.size.y < 260 or rect.size.x > 760 or rect.size.y > 520:
			continue
		var foes := _foes_in(main, rect)
		if foes.size() < 3 or foes.size() > 4 or foes.any(func(e): return e.champion):
			continue
		if not chests.any(func(c): return int(c["room"]) == i):
			continue
		if tf == null:
			continue
		# The camera can centre on it (not against the floor's edge).
		var half := Vector2(640, 360) / 1.35
		var c := rect.get_center()
		var fl: Rect2 = main.room
		if c.x - half.x < fl.position.x - 40 or c.x + half.x > fl.end.x + 40 or c.y - half.y < fl.position.y - 80 or c.y + half.y > fl.end.y + 90:
			continue
		var furnace: bool = tf.furnaces.any(func(f): return rect.has_point(f["pos"]))
		var post: bool = tf.posts.any(func(pl): return rect.has_point(pl["pos"]))
		var metal := false
		for t in tf.molten:
			metal = metal or rect.has_point(Vector2(t) * 40.0 + Vector2(80, 100))
		if (furnace or post) and metal:
			return i
	return -1


static func _foes_in(main, rect: Rect2) -> Array:
	return main.enemies().filter(func(e): return rect.grow(-8).has_point(e.global_position))


## A clear floor tile near the room's middle, a little left (the foes and the
## chest a step away), so the camera shows the whole room.
static func _free_spot(main, rect: Rect2, foes: Array) -> Vector2:
	var best := rect.get_center()
	var best_d := INF
	var avoid: Array = []
	for e in foes:
		avoid.append(e.global_position)
	for c in main.room_rewards.chests:
		avoid.append(c["pos"])
	var tf = main.tower_floor
	for f in tf.furnaces:
		avoid.append(f["pos"])
	for pl in tf.posts:
		avoid.append(pl["pos"])
	for y in range(int(rect.position.y) + 60, int(rect.end.y) - 40, 20):
		for x in range(int(rect.position.x) + 60, int(rect.end.x) - 60, 20):
			var p := Vector2(x, y)
			var t := Vector2i(((p - Vector2(80, 100)) / 40.0).floor())
			if tf.molten.has(t) or main.solid[t.y * main.grid_size.x + t.x] != 0:
				continue
			if avoid.any(func(a): return a.distance_to(p) < 70.0):
				continue
			var d := p.distance_to(rect.get_center() + Vector2(-rect.size.x * 0.12, rect.size.y * 0.08))
			if d < best_d:
				best_d = d
				best = p
	return best


## Points the camera at the room's middle every frame (after main moves it
## to the climber, before the darkness layer reads it), so the whole room and
## its walls are in the picture.
class Aim extends Node:
	var main
	var at := Vector2.ZERO

	func _ready() -> void:
		process_priority = 50

	func _process(_d: float) -> void:
		main.camera.position = at


static func aim_at_room(tree: SceneTree, main) -> void:
	var rect: Rect2 = main.room_info[int(tree.get_meta("mock_room"))]["rect"]
	var aim := Aim.new()
	aim.main = main
	aim.at = rect.get_center() + Vector2(0, -6)
	main.camera.position_smoothing_enabled = false
	main.add_child(aim)
	for i in 6:
		await tree.process_frame


## Where everything stands, for the isometric mockup: the room, the tiles
## round it (solid walls, molten metal), the climber, foes, chest, props,
## posts, furnaces, barrels, torches, doors.
static func save_info(main, path: String) -> void:
	var i: int = main.get_tree().get_meta("mock_room")
	var info: Dictionary = main.room_info[i]
	var rect: Rect2 = info["rect"]
	var rv = main.room_view
	var tf = main.tower_floor
	var origin: Vector2 = rv.room.position
	var d := {"room": _r(rect), "origin": [origin.x, origin.y], "tile": 40.0, "zoom": main.camera.zoom.x}
	var c: Vector2 = main.camera.get_screen_center_position()
	d["camera"] = [c.x, c.y]
	var t0 := Vector2i(((rect.position - origin) / 40.0).floor()) - Vector2i(3, 3)
	var t1 := Vector2i(((rect.end - origin) / 40.0).ceil()) + Vector2i(3, 3)
	d["t0"] = [t0.x, t0.y]
	var rows: Array = []
	for y in range(t0.y, t1.y):
		var row := ""
		for x in range(t0.x, t1.x):
			var ch := "."
			if x < 0 or y < 0 or x >= rv.grid.x or y >= rv.grid.y:
				ch = "#"
			elif rv.block_tiles.has(Vector2i(x, y)):
				ch = "b"
			elif rv.paint_solid[y * rv.grid.x + x] != 0:
				ch = "#"
			elif tf != null and tf.molten.has(Vector2i(x, y)):
				ch = "~"
			row += ch
		rows.append(row)
	d["rows"] = rows
	d["player"] = [main.player.global_position.x, main.player.global_position.y]
	d["aim"] = [main.player.aim.x, main.player.aim.y]
	d["foes"] = []
	for e in _foes_in(main, rect):
		d["foes"].append({"kind": e.kind, "pos": [e.global_position.x, e.global_position.y], "r": e.radius})
	d["chests"] = []
	for ch in main.room_rewards.chests:
		if int(ch["room"]) == i:
			d["chests"].append([ch["pos"].x, ch["pos"].y])
	var near := rect.grow(80)
	d["props"] = []
	d["posts"] = []
	d["furnaces"] = []
	d["barrels"] = []
	if tf != null:
		for pr in tf.props:
			if near.has_point(pr["pos"]):
				d["props"].append({"kind": pr["kind"], "pos": [pr["pos"].x, pr["pos"].y]})
		for pl in tf.posts:
			if near.has_point(pl["pos"]):
				d["posts"].append({"look": pl.get("look", ""), "pos": [pl["pos"].x, pl["pos"].y], "r": pl.get("r", 14.0)})
		for f in tf.furnaces:
			if near.has_point(f["pos"]):
				d["furnaces"].append([f["pos"].x, f["pos"].y])
		for b in tf.barrels:
			if near.has_point(b["pos"]):
				d["barrels"].append([b["pos"].x, b["pos"].y])
	d["torches"] = []
	for to in rv.torches:
		if near.has_point(to["pos"]):
			d["torches"].append([to["pos"].x, to["pos"].y])
	d["doors"] = []
	if main.door_view != null:
		for dr in main.door_view.list:
			var r: Rect2 = dr["rect"]
			if near.intersects(r):
				d["doors"].append({"rect": _r(r), "horiz": dr.get("horiz", false)})
	d["cache"] = []
	if not main.cache.is_empty() and not main.cache.get("taken", false) and near.has_point(main.cache["pos"]):
		d["cache"] = [main.cache["pos"].x, main.cache["pos"].y]
	d["drops"] = []
	for it in main.item_drops:
		if near.has_point(it["pos"]):
			d["drops"].append([it["pos"].x, it["pos"].y])
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(d, "  "))


static func _r(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]
