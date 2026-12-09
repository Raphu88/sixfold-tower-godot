extends RefCounted
## Floor 1's hall (first_hall.gd, floors.gd first_floor, floor_builder.gd _setup_hall):
## in every tower floor 1 is still ONE open room (no layout of rooms, no
## doors, side room, cache or traps; its four monsters in their spots), but
## shaped (cut corners and side piers that are real walls: shots stop there,
## is_solid says so), with a dais, a breach and the tower's own features and
## lights; its only cover is three low round pieces (the rubble heap and two
## in the tower's look), well clear of the stair, the start and the monsters;
## the stair and every monster can be walked to; the Kraken's pools are real
## water; leaving floor 1 takes it all away, coming back brings it again.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const Hall := preload("res://scripts/world/first_hall.gd")
const Towers := preload("res://scripts/climb/towers.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t
var main


func run(smoke) -> void:
	t = smoke
	print("floor 1's hall: one room, shaped and dressed in each tower's style")
	await t._fresh_main()
	main = t.main
	main.player.iframes = 9999.0
	for id in Towers.ORDER:
		await _tower(id)
	await _leaving()
	var words := JSON.stringify(Hall.HALL) + JSON.stringify(Hall.STYLES)
	var found: Array = BANNED.filter(func(w): return words.to_lower().contains(w))
	_check(found.is_empty(), "no banned words in the hall's data (%s)" % [found])


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _tower(id: String) -> void:
	main.dev.dev_tower(id)
	await t._frames(2)
	for e in main.enemies():
		e.set_physics_process(false)
	var h = main.hall
	var st: Dictionary = Hall.STYLES[id]
	_check(main.floor_num == 1 and not main.layout_on and main.room == main.OPEN_ROOM and main.layout_rooms.is_empty(), "%s: floor 1 is still one open room" % id)
	_check(main.door_view.list.is_empty() and main.room_view.doors.is_empty() and main.cache.is_empty() and main.side_room == Rect2() and main.traps.is_empty() and main.layout_blocks.is_empty(),
		"%s: ...no doors, side room, cache, traps or wall-block cover" % id)
	_check(main.enemies().size() == 4, "%s: ...its four monsters (%d)" % [id, main.enemies().size()])
	_check(h != null and is_instance_valid(h) and h.tower == id, "%s: it's the tower's hall" % id)
	if h == null:
		return
	# Its shape: cut corners and side piers are walls.
	var r: Rect2 = main.room
	var corners := [r.position + Vector2(12, 12), Vector2(r.end.x - 12, r.position.y + 12), Vector2(r.position.x + 12, r.end.y - 12), r.end - Vector2(12, 12)]
	var piers := [Vector2(r.position.x + 20, r.get_center().y), Vector2(r.end.x - 20, r.get_center().y)]
	_check(corners.all(func(p): return main.is_solid(p) and main.wall_at(p)) and piers.all(func(p): return main.is_solid(p)), "%s: its corners are cut and piers jut from its side walls (walls)" % id)
	_check(not main.is_solid(r.get_center()) and not main.is_solid(main.stair_pos) and not main.is_solid(main.player_start), "%s: ...the middle, the stair and the start are open floor" % id)
	_check(Hall.dais_rect(r).has_point(main.stair_pos), "%s: the stair stands on the dais" % id)
	# Its cover: three low round pieces, the tower's look, clear of what matters.
	var looks: Array = main.pillars.map(func(p): return String(p.get("look", "")))
	_check(main.pillars.size() == 3 and looks.count("rubble") == 1 and looks.count(String(st["cover"])) == 2, "%s: three low pieces of cover, in its look (%s)" % [id, looks])
	var clear := true
	for p in main.pillars:
		for at in [main.stair_pos, main.player_start] + main.enemies().map(func(e): return e.global_position):
			clear = clear and p["pos"].distance_to(at) > float(p["r"]) + 60.0
		clear = clear and not main.is_solid(p["pos"])
	_check(clear, "%s: ...well clear of the stair, the start and the monsters" % id)
	# Its features and lights.
	var kinds := {}
	for f in st["features"]:
		kinds[String(f[0])] = true
	_check(kinds.size() >= 3 and st["features"].size() >= 6, "%s: the tower's own features (%s)" % [id, kinds.keys()])
	var live: int = h.lights.filter(func(l): return main.lighting.lights.has(l)).size()
	_check(live == st["lights"].size() and live > 0, "%s: soft light accents (%d)" % [id, live])
	if id == "kraken":
		_check(main.puddles.size() == st["pools"].size() and main.in_water(main.room.position + Vector2(st["pools"][0][0])), "kraken: shallow pools, real water")
	# The stair and every monster can be walked to.
	var goals: Array = [main.stair_pos]
	for e in main.enemies():
		goals.append(e.global_position)
	var reach := _reachable(main.player_start)
	var bad: Array = goals.filter(func(g): return not reach.has(_cell(g)))
	_check(bad.is_empty(), "%s: the stair and every monster can be walked to (cut off: %s)" % [id, bad])
	# A shot stops at a cut corner.
	var from: Vector2 = r.position + Vector2(72, 72)
	_check(not main.is_solid(from), "(the shot starts on open floor)")
	var shot = main.spawn_projectile(from, Vector2(-400, -400), 5.0)
	for i in 20:
		await t.physics_frame
	await t._frames(1)
	_check(not is_instance_valid(shot), "%s: a shot stops at a cut corner" % id)


## Leaving floor 1 takes the hall away (its walls, cover and lights); back
## on floor 1 it's there again.
func _leaving() -> void:
	var h = main.hall
	var lights: Array = h.lights.duplicate() if h != null else []
	var cover: Array = main.pillars.filter(func(p): return p.has("look"))  # (the hall's cover; a hand-built room's posts on floor 2 have looks of their own: tower_rooms.gd)
	main.dev.dev_floor(2)
	await t._frames(2)
	var left: Array = main.pillars.filter(func(p): return cover.any(func(c): return c["look"] == p.get("look", "") and c["pos"] == p["pos"]))
	_check(main.hall == null and not cover.is_empty() and left.is_empty() and lights.all(func(l): return not main.lighting.lights.has(l)), "floor 2: no hall, its cover and lights gone")
	main.dev.dev_floor(1)
	await t._frames(2)
	_check(main.hall != null and is_instance_valid(main.hall) and not main.layout_on, "back on floor 1, the hall again")


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / 20.0)), int(floor(p.y / 20.0)))


## Every 20 px cell a climber (radius 12) can walk to from `from`.
func _reachable(from: Vector2) -> Dictionary:
	var seen := {_cell(from): true}
	var todo: Array = [_cell(from)]
	var r: Rect2 = main.room
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n):
				continue
			var p := Vector2(n) * 20.0 + Vector2(10, 10)
			if not r.grow(-12.0).has_point(p) or _blocked(p):
				continue
			seen[n] = true
			todo.append(n)
	return seen


func _blocked(p: Vector2) -> bool:
	for o in [Vector2.ZERO, Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
		if main.is_solid(p + o):
			return true
	for pl in main.pillars:
		if p.distance_to(pl["pos"]) < float(pl["r"]) + 12.0:
			return true
	return false
