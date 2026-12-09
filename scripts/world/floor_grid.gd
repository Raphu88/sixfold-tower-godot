extends RefCounted
## The floor's walls and paths (main.grid): the outer walls, the tile grid of a
## floor of rooms and its collision, the chasms' bodies, the monsters' paths
## around the walls, clear spots to place things, and bodies shoved apart.
## The grid itself (layout_on, solid, grid_size, astar) and the quick
## questions about it (is_solid, wall_at, clear_line, _tile_of) stay on
## main.gd, where everything asks them.

const RoomScript := preload("res://scripts/world/room.gd")
const Floors := preload("res://scripts/world/floors.gd")

var main  # the game's root (main.gd)

var outer_walls: Array = []
var chasm_bodies: Array = []
## Monsters looking for a path around the walls: at most this many per tick.
const PATHS_PER_TICK := 3
var path_turns := 0
var path_turns_tick := -1


func _init(m) -> void:
	main = m


## A wall body of the last floor: it stops colliding at once (a freed body
## lingers until the frame ends, and would shove the new floor's monsters).
func drop_body(b) -> void:
	if is_instance_valid(b):
		b.collision_layer = 0
		b.collision_mask = 0
		b.queue_free()


func build_walls() -> void:
	for b in outer_walls:
		drop_body(b)
	outer_walls.clear()
	var r: Rect2 = main.room
	var sides := [
		Rect2(r.position.x - main.WALL, r.position.y - main.WALL, r.size.x + main.WALL * 2.0, main.WALL),
		Rect2(r.position.x - main.WALL, r.end.y, r.size.x + main.WALL * 2.0, main.WALL),
		Rect2(r.position.x - main.WALL, r.position.y, main.WALL, r.size.y),
		Rect2(r.end.x, r.position.y, main.WALL, r.size.y),
	]
	for s in sides:
		var rect: Rect2 = s
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = rect.get_center()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		body.add_child(shape)
		main.add_child(body)
		outer_walls.append(body)


## Switches between the open room and the bigger area of a rooms floor.
func set_arena(r: Rect2) -> void:
	if r == main.room:
		return
	main.room = r
	build_walls()
	main.room_view.reconfigure(main.room)
	if main.camera != null:
		main.camera.limit_left = int(main.room.position.x - main.WALL - 20.0)
		main.camera.limit_right = int(main.room.end.x + main.WALL + 20.0)
		main.camera.limit_top = int(main.room.position.y - RoomScript.WALL_FACE - main.WALL - 20.0)
		main.camera.limit_bottom = int(main.room.end.y + main.WALL + 70.0)


## Builds the tile grid of a rooms floor: walkable inside the rooms and
## corridors, solid everywhere else; walls where solid meets walkable; and
## a path grid so monsters can find their way around the walls.
## `blocks` (cover inside rooms) are made solid too, one by one, and any that
## would cut `start` off from one of the `targets` is left out.
func build_layout(walk: Array, blocks: Array = [], start := Vector2.ZERO, targets: Array = []) -> void:
	for b in main.layout_bodies:
		drop_body(b)
	main.layout_bodies.clear()
	main.layout_blocks = []
	main.layout_on = not walk.is_empty()
	if not main.layout_on:
		main.solid = PackedByteArray()
		main.room_view.set_layout(Vector2i.ZERO, main.solid, [], [])
		return
	var c := Floors.CELL
	main.grid_size = Vector2i(int(main.room.size.x / c), int(main.room.size.y / c))
	main.solid = PackedByteArray()
	main.solid.resize(main.grid_size.x * main.grid_size.y)
	main.solid.fill(1)
	for r in walk:
		for t in tiles_in(r):
			main.solid[t.y * main.grid_size.x + t.x] = 0
	main.astar = AStarGrid2D.new()
	main.astar.region = Rect2i(Vector2i.ZERO, main.grid_size)
	main.astar.cell_size = Vector2(c, c)
	main.astar.offset = main.room.position + Vector2(c, c) * 0.5
	main.astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	main.astar.update()
	for y in main.grid_size.y:
		for x in main.grid_size.x:
			if main.solid[y * main.grid_size.x + x] == 1:
				main.astar.set_point_solid(Vector2i(x, y), true)
	# Cover: keep each block only if everything that matters stays reachable.
	var from: Vector2i = main._tile_of(start)
	var goals: Array = []
	if not main._is_solid_tile(from.x, from.y):
		for g in targets:
			var t: Vector2i = main._tile_of(g)
			if not main._is_solid_tile(t.x, t.y):
				goals.append(t)
	# (rooms.gd cover_kept: the same check the room painter runs on one room)
	for i in Floors.Rooms.cover_kept(main.grid_size, main.solid, blocks.map(tiles_in), from, goals, main.astar):
		main.layout_blocks.append(blocks[i])
	# Collision: solid tiles next to walkable ones, merged into runs per row.
	for y in main.grid_size.y:
		var run_start := -1
		for x in main.grid_size.x + 1:
			var edge: bool = x < main.grid_size.x and main._is_solid_tile(x, y) and _near_walkable(x, y)
			if edge and run_start < 0:
				run_start = x
			elif not edge and run_start >= 0:
				var rect := Rect2(main.room.position + Vector2(run_start, y) * c, Vector2(x - run_start, 1) * c)
				var body := StaticBody2D.new()
				body.collision_layer = 1
				body.collision_mask = 0
				body.position = rect.get_center()
				var shape := CollisionShape2D.new()
				var box := RectangleShape2D.new()
				box.size = rect.size
				shape.shape = box
				body.add_child(shape)
				main.add_child(body)
				main.layout_bodies.append(body)
				run_start = -1
	# One torch per room, over the middle of its north wall (floors.gd picks the spot).
	var lit: Array = main.layout_torches if not main.layout_torches.is_empty() else main.layout_rooms.duplicate()
	main.room_view.set_layout(main.grid_size, main.solid, lit, main.layout_blocks)


## The grid tiles a rect covers (inside the grid).
func tiles_in(r: Rect2) -> Array:
	var c := Floors.CELL
	var list: Array = []
	for y in range(int((r.position.y - main.room.position.y) / c), int(ceil((r.end.y - main.room.position.y) / c))):
		for x in range(int((r.position.x - main.room.position.x) / c), int(ceil((r.end.x - main.room.position.x) / c))):
			if x >= 0 and y >= 0 and x < main.grid_size.x and y < main.grid_size.y:
				list.append(Vector2i(x, y))
	return list


func _near_walkable(x: int, y: int) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if not main._is_solid_tile(x + d.x, y + d.y):
			return true
	return false


## Which way to walk from `from` to reach `to` around the walls.
func path_dir(from: Vector2, to: Vector2) -> Vector2:
	var straight := (to - from).normalized()
	if not main.layout_on or main.astar == null:
		return straight
	var a: Vector2i = main._tile_of(from)
	var b: Vector2i = main._tile_of(to)
	if main._is_solid_tile(a.x, a.y) or main._is_solid_tile(b.x, b.y):
		return straight
	var pts: PackedVector2Array = main.astar.get_point_path(a, b)
	if pts.size() < 2:
		return straight
	# Head for the farthest point along the path that can be reached in a
	# straight line with room for a body on either side, so monsters round
	# corners cleanly instead of snagging on them.
	var next: Vector2 = pts[1]
	for i in range(mini(pts.size() - 1, 8), 0, -1):
		if _wide_clear(from, pts[i], 14.0):
			next = pts[i]
			break
	return (next - from).normalized()


## The farthest open floor on the way from `from` to `to` (rooms floors have
## solid ground between rooms with no collision past the wall's first tile,
## so teleports, swaps and spawns must never land there).
func walkable_point(from: Vector2, to: Vector2, margin := 12.0) -> Vector2:
	var inset: Rect2 = main.room.grow(-margin)
	var steps := int(from.distance_to(to) / 8.0) + 1
	for i in range(steps, -1, -1):
		var p: Vector2 = from.lerp(to, float(i) / steps)
		if not inset.has_point(p):
			continue
		if not main.layout_on and main.hall == null:
			return p
		if not main.is_solid(p) and not main.is_solid(p + Vector2(margin, 0)) and not main.is_solid(p - Vector2(margin, 0)) and not main.is_solid(p + Vector2(0, margin)) and not main.is_solid(p - Vector2(0, margin)):
			return p
	return from


## A spot near pos where a body of radius r stands clear of walls and of
## the given spots (bodies placed on a wall's edge, or on top of each other,
## get shoved apart, sometimes into the wall).
func clear_spot(pos: Vector2, r: float, others: Array = []) -> Vector2:
	if not main.layout_on or _clear_around(pos, r, others):
		return pos
	var inside: bool = main.is_solid(pos)  # (from inside a wall, any clear spot near will do)
	for ring in range(1, 11):
		var d := ring * 8.0
		for k in 12:
			var q := pos + Vector2.from_angle(k * TAU / 12.0 + ring) * d
			if _clear_around(q, r, others) and (inside or main.clear_line(pos, q)):
				return q
	return pos


func _clear_around(p: Vector2, r: float, others: Array = []) -> bool:
	if main.is_solid(p):
		return false
	for o in others:
		if p.distance_to(o) < r * 2.0 + 6.0:
			return false
	for k in 8:
		if main.is_solid(p + Vector2.from_angle(k * TAU / 8.0) * (r + 2.0)):
			return false
	return true


## A clear line with room on either side (a body's width).
func _wide_clear(a: Vector2, b: Vector2, half: float) -> bool:
	var side := (b - a).normalized().orthogonal() * half
	return main.clear_line(a, b) and main.clear_line(a + side, b + side) and main.clear_line(a - side, b - side)


## True if a monster may look for a path this tick (enemy.gd).
func take_path_turn() -> bool:
	var tick := Engine.get_physics_frames()
	if tick != path_turns_tick:
		path_turns_tick = tick
		path_turns = 0
	if path_turns >= PATHS_PER_TICK:
		return false
	path_turns += 1
	return true


## Bodies can't share space: overlapping ones are pushed apart, and the
## lighter one gives way more. Foes lifted into the air pass over everyone.
func separate_bodies() -> void:
	var bodies: Array = main.enemies().filter(func(e): return e.airborne <= 0.0 and not e.submerged)
	if main.player != null and not main.player.dead:
		bodies.append(main.player)
	# Where each body stands and how big it is, read once (every pair below
	# reads them; a push moves a body, and its place is read again then).
	var count := bodies.size()
	var at := PackedVector2Array()
	var rad := PackedFloat64Array()
	at.resize(count)
	rad.resize(count)
	for i in count:
		at[i] = bodies[i].global_position
		rad[i] = bodies[i].radius
	for i in count:
		for j in range(i + 1, count):
			var d: Vector2 = at[j] - at[i]
			var min_d: float = rad[i] + rad[j]
			var dist := d.length()
			if dist >= min_d:
				continue
			var a = bodies[i]
			var b = bodies[j]
			var n := d / dist if dist > 0.01 else Vector2.from_angle(randf() * TAU)
			var overlap := min_d - dist
			var share: float = b.weight / (a.weight + b.weight)  # a's part of the push
			# (Never into a wall: walls built this frame don't stop a body yet.)
			var da: Vector2 = -n * overlap * share
			var db: Vector2 = n * overlap * (1.0 - share)
			if not main.is_solid(at[i] + da + da.normalized() * rad[i] * 0.5):
				a.move_and_collide(da)
				at[i] = a.global_position
			if not main.is_solid(at[j] + db + db.normalized() * rad[j] * 0.5):
				b.move_and_collide(db)
				at[j] = b.global_position


## Gaps in the floor. Walking monsters can't enter them (they collide with
## them on layer 16); fliers cross; the climber falls in unless jumping.
func set_chasms(list: Array) -> void:
	for b in chasm_bodies:
		drop_body(b)
	chasm_bodies.clear()
	main.chasms = list
	for r in main.chasms:
		var rect: Rect2 = r
		var body := StaticBody2D.new()
		body.collision_layer = 16
		body.collision_mask = 0
		body.position = rect.get_center()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		body.add_child(shape)
		main.add_child(body)
		chasm_bodies.append(body)
	main.room_view.hole_tower = main.tower  # (holes.gd: the tower's haze over the floor below)
	main.room_view.set_chasms(main.chasms)
