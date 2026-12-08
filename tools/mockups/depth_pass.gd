extends Node2D
## A mockup for the owner to choose a look (not part of the game): the
## "tilted top-down" depth pass, drawn over the real game's room by
## tools/mockups/shot_tilted.gd. Each layer is one of these nodes, in world
## space, slotted between the game's own layers:
##   "under"  z -2 (with the chests, under everyone): the walls' long soft
##            shadows and ambient occlusion on the floor, corners darkest,
##            the objects' cast shadows (away from the top-left light).
##   "walls"  z 5 (over the creatures, under the darkness): every wall raised
##            to a tall block, its top cap lit and shifted up by HEIGHT, its
##            south face of bricks darker toward its foot; door posts as
##            taller pillars; doors and gates standing in their doorways;
##            torches back on the faces.
##   "lip"    z 42 (over the darkness and its glow): the molten pool sunk
##            into the floor, a dark inner lip on its far sides; the walls'
##            top edges catching the light; the torches' flames.
##   "shine"  z 43 (over the darkness, added): specular glints on metal,
##            the chest's iron, the key, the blade, the molten metal, rims
##            of light on the creatures' lit sides.
## The darkness layer (lighting.gd, z 40) still lights the walls and shadows,
## so the depth reads in the game's own light.

const Palette := preload("res://scripts/draw/palette.gd")
const Shade := preload("res://scripts/draw/shade.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")

const TILE := 40.0
## How tall a wall stands (world px): its top is drawn this far up the screen.
const HEIGHT := 44.0
## Toward where shadows fall (away from the top-left light).
const AWAY := Vector2(0.6, 0.8)

var main
var layer := "under"
var lift := 6.0  # the creatures stand this far up off their shadows
var feet: Dictionary = {}  # node -> where it stands on the floor (before the lift)


func _ready() -> void:
	z_as_relative = false
	match layer:
		"under":
			z_index = -2
		"walls":
			z_index = 5
		"lip":
			z_index = 42
		"shine":
			z_index = 43
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = add


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var b := Draw.Batch.new()
	match layer:
		"under":
			_under(b)
		"walls":
			_walls(b)
		"lip":
			_lip(b)
		"shine":
			_shine(b)
	b.flush(self)
	if layer == "walls":
		_doors()


# --- the tiles ---------------------------------------------------------

func _solid(x: int, y: int) -> bool:
	var rv = main.room_view
	if x < 0 or y < 0 or x >= rv.grid.x or y >= rv.grid.y:
		return true
	if rv.block_tiles.has(Vector2i(x, y)):
		return false
	return rv.paint_solid[y * rv.grid.x + x] != 0


func _molten(x: int, y: int) -> bool:
	var tf = main.tower_floor
	return tf != null and tf.molten.has(Vector2i(x, y))


func _tile(x: int, y: int) -> Rect2:
	return Rect2(main.room_view.room.position + Vector2(x, y) * TILE, Vector2(TILE, TILE))


## The world rect of _view().
func _area() -> Rect2:
	var v := _view()
	return Rect2(Vector2(v.position) * TILE + main.room_view.room.position, Vector2(v.size) * TILE)


## The tiles on screen (and a margin, for the shifted tops).
func _view() -> Rect2i:
	var c: Vector2 = main.camera.get_screen_center_position()
	var half: Vector2 = get_viewport_rect().size / main.camera.zoom / 2.0
	var o: Vector2 = main.room_view.room.position
	var a := Vector2i(((c - half - o) / TILE).floor()) - Vector2i(1, 1)
	var e := Vector2i(((c + half - o) / TILE).ceil()) + Vector2i(1, 3)
	# Only round the room in the picture (the fog hides the rest anyway).
	var rr: Rect2 = main.room_info[int(main.get_tree().get_meta("mock_room"))]["rect"]
	var ra := Vector2i(((rr.position - o) / TILE).floor()) - Vector2i(2, 2)
	var re := Vector2i(((rr.end - o) / TILE).ceil()) + Vector2i(2, 3)
	return Rect2i(a, e - a).intersection(Rect2i(ra, re - ra))


# --- under: shadows and occlusion on the floor -------------------------

func _under(b) -> void:
	var v := _view()
	var shadow := Color(0.02, 0.0, 0.03)
	for y in range(v.position.y, v.end.y):
		for x in range(v.position.x, v.end.x):
			if _solid(x, y):
				continue
			var t := _tile(x, y)
			var n := _solid(x, y - 1)
			var w := _solid(x - 1, y)
			var e := _solid(x + 1, y)
			var s := _solid(x, y + 1)
			# A north wall's long shadow on the floor at its foot (it stands
			# HEIGHT tall, lit from above and the left).
			if n:
				b.grad_rect(Rect2(t.position, Vector2(TILE, 30.0)), Color(shadow, 0.62), Color(shadow, 0.0))
				b.grad_rect(Rect2(t.position, Vector2(TILE, 7.0)), Color(shadow, 0.5), Color(shadow, 0.0))
			# A west wall throws its shadow to the right, across the floor.
			if w:
				b.grad_rect(Rect2(t.position, Vector2(34.0, TILE)), Color(shadow, 0.55), Color(shadow, 0.0), false)
				b.grad_rect(Rect2(t.position, Vector2(6.0, TILE)), Color(shadow, 0.45), Color(shadow, 0.0), false)
			# The east and south feet: only a thin crease of occlusion.
			if e:
				b.grad_rect(Rect2(Vector2(t.end.x - 10.0, t.position.y), Vector2(10.0, TILE)), Color(shadow, 0.0), Color(shadow, 0.4), false)
			if s:
				b.grad_rect(Rect2(Vector2(t.position.x, t.end.y - 8.0), Vector2(TILE, 8.0)), Color(shadow, 0.0), Color(shadow, 0.35))
			# Inner corners gather the most shadow.
			if n and w:
				b.soft(t.position, Vector2(34, 30), Color(shadow, 0.55))
			elif _solid(x - 1, y - 1) and not n and not w:
				b.soft(t.position, Vector2(16, 14), Color(shadow, 0.35))  # (a wall's corner just off this tile)
			if n and e:
				b.soft(Vector2(t.end.x, t.position.y), Vector2(22, 22), Color(shadow, 0.4))
	# Objects with height cast soft shadows away from the light.
	var tf = main.tower_floor
	if tf != null:
		for pl in tf.posts:
			_cast(b, pl["pos"], float(pl.get("r", 16.0)), 34.0, 0.75)
		for f in tf.furnaces:
			_cast(b, f["pos"], 18.0, 40.0, 0.55)
		for br in tf.barrels:
			_cast(b, br["pos"], 10.0, 18.0, 0.45)
	for c in main.room_rewards.chests:
		_cast(b, c["pos"] + Vector2(2, 8), 14.0, 22.0, 0.8)
	for node in feet:
		if is_instance_valid(node) and node.visible:
			var r: float = node.radius
			_cast(b, feet[node], r, r * 2.6, 0.75)
			b.contact(feet[node] + Vector2(1, 1), r * 0.95, 0.85, 0.5)  # (the dark spot right under the feet)


## The molten pool sits lower than the floor: a dark inner lip on its far
## (north and west) sides where the pit's wall shows, a lit rim on its near
## ones. (Drawn over the light's glow, which would wash it out.)
func _lip(b) -> void:
	var v := _view()
	for y in range(v.position.y, v.end.y):
		for x in range(v.position.x, v.end.x):
			if not _molten(x, y):
				continue
			var t := _tile(x, y)
			if not _molten(x, y - 1):
				b.grad_rect(Rect2(t.position, Vector2(TILE, 14.0)), Color(0.16, 0.04, 0.02, 0.95), Color(0.5, 0.1, 0.0, 0.0))
				b.rect(Rect2(t.position, Vector2(TILE, 4.0)), Color(0.07, 0.03, 0.03, 1.0))
			if not _molten(x - 1, y):
				b.grad_rect(Rect2(t.position, Vector2(10.0, TILE)), Color(0.16, 0.04, 0.02, 0.85), Color(0.5, 0.1, 0.0, 0.0), false)
				b.rect(Rect2(t.position, Vector2(3.0, TILE)), Color(0.07, 0.03, 0.03, 1.0))
			if not _molten(x, y + 1):
				b.rect(Rect2(Vector2(t.position.x, t.end.y - 1.5), Vector2(TILE, 3.0)), Color(0.55, 0.35, 0.28, 0.9))
			if not _molten(x + 1, y):
				b.rect(Rect2(Vector2(t.end.x - 1.5, t.position.y), Vector2(3.0, TILE)), Color(0.4, 0.24, 0.2, 0.85))
	# The walls' top edges catch the light (the darkness would hide where the
	# tops stand up): a thin warm line on the edges facing the room.
	var hi := Color(1.0, 0.78, 0.6)
	var rr: Rect2 = main.room_info[int(main.get_tree().get_meta("mock_room"))]["rect"]
	for y in range(v.position.y, v.end.y):
		for x in range(v.position.x, v.end.x):
			if not _solid(x, y) or not rr.grow(TILE + 2.0).encloses(_tile(x, y)):
				continue  # (only the room's own walls: the fog hides the rest)
			var cap := Rect2(_tile(x, y).position - Vector2(0, HEIGHT), Vector2(TILE, TILE))
			if not _solid(x, y + 1):
				b.rect(Rect2(Vector2(cap.position.x, cap.end.y - 1.5), Vector2(TILE, 2.0)), Color(hi, 0.3))
			if not _solid(x, y - 1):
				b.rect(Rect2(cap.position, Vector2(TILE, 1.5)), Color(hi, 0.2))
			if not _solid(x + 1, y):
				b.rect(Rect2(Vector2(cap.end.x - 1.5, cap.position.y), Vector2(1.5, TILE)), Color(hi, 0.14))
			if not _solid(x - 1, y):
				b.rect(Rect2(cap.position, Vector2(1.5, TILE)), Color(hi, 0.14))
	# The torches' flames on the raised faces (their light stays where it was).
	for to in main.room_view.torches:
		var p: Vector2 = to["pos"]
		if not _area().has_point(p):
			continue
		var at := p + Vector2(0, -HEIGHT * 0.3)
		var fl := PackedVector2Array()
		for i in 13:
			var a := PI * float(i) / 12.0
			var r := 4.5 * (1.0 - 0.0 * a)
			fl.append(at + Vector2(cos(a) * r, sin(a) * r * 0.8))
		fl.append(at + Vector2(-3.5, -5))
		fl.append(at + Vector2(-0.5, -12))
		fl.append(at + Vector2(3.0, -6))
		b.polygon(fl, Color(0.95, 0.38, 0.1))
		b.circle(at + Vector2(0, -1), 2.6, Color(1.0, 0.85, 0.45))


## A soft shadow of something `r` wide and `h` tall standing at `at`.
func _cast(b, at: Vector2, r: float, h: float, alpha: float) -> void:
	var steps := 6
	for i in steps:
		var k := float(i) / float(steps - 1)
		var p := at + AWAY * h * k * 0.9
		var rr := r * lerpf(1.0, 0.75, k)
		b.soft(p, Vector2(rr * 1.35, rr * 0.85), Color(0.0, 0.0, 0.02, alpha * lerpf(1.0, 0.35, k)))


# --- walls: tall blocks with lit tops and brick faces --------------------

func _walls(b) -> void:
	var v := _view()
	var face_col := Palette.WALL_FACE.lightened(0.12)
	var top := Palette.WALL_TOP.lightened(0.06)
	for y in range(v.position.y, v.end.y):
		for x in range(v.position.x, v.end.x):
			if not _solid(x, y):
				continue
			var t := _tile(x, y)
			var open_s := not _solid(x, y + 1)
			var open_n := not _solid(x, y - 1)
			var open_w := not _solid(x - 1, y)
			var open_e := not _solid(x + 1, y)
			var edge := open_s or open_n or open_w or open_e or not _solid(x - 1, y - 1) or not _solid(x + 1, y - 1) or not _solid(x - 1, y + 1) or not _solid(x + 1, y + 1)
			var cap := Rect2(t.position - Vector2(0, HEIGHT), t.size)
			if not edge:
				b.rect(cap, Palette.VOID.lerp(top, 0.22))
				continue
			# The top: lit stone, brighter toward the top-left, capstones.
			b.rect(cap, top.darkened(0.25))
			var cs := cap.grow(-1.5)
			b.box(cs, top.lightened(0.07 + _hash(x, y) * 0.06), Shade.SLAB)
			if open_n:
				b.rect(Rect2(cap.position, Vector2(TILE, 2.0)), Palette.WALL_EDGE.lightened(0.3))
			if open_w:
				b.rect(Rect2(cap.position, Vector2(2.0, TILE)), Palette.WALL_EDGE.lightened(0.25))
			if open_e:
				b.rect(Rect2(Vector2(cap.end.x - 2.5, cap.position.y), Vector2(2.5, TILE)), Palette.OUTLINE)
			if open_s:
				_face(b, Rect2(Vector2(t.position.x, t.end.y - HEIGHT), Vector2(TILE, HEIGHT)), face_col, x, y, open_w, open_e)
				b.rect(Rect2(Vector2(cap.position.x, cap.end.y - 1.0), Vector2(TILE, 2.0)), Palette.WALL_EDGE.lightened(0.45))  # (the top's lit front edge)
	# Door posts: squared pillars a little taller than the walls.
	for d in main.room_view.doors:
		var r: Rect2 = d
		if not Rect2(Vector2(v.position) * TILE + main.room_view.room.position, Vector2(v.size) * TILE).intersects(r):
			continue
		var post := r.grow(3.0)
		var hh := HEIGHT + 4.0
		var fr := Rect2(Vector2(post.position.x, post.end.y - hh), Vector2(post.size.x, hh))
		b.rect(fr.grow(1.5), Palette.OUTLINE)
		_face(b, fr, face_col.lightened(0.04), int(r.position.x), int(r.position.y), true, true)
		var capr := Rect2(post.position - Vector2(0, hh), post.size)
		b.rect(capr.grow(1.5), Palette.OUTLINE)
		b.box(capr, top.lightened(0.2), Shade.SLAB)
		b.box(capr.grow(-5.0), top.lightened(0.12), Shade.SLAB)
		b.rect(Rect2(capr.position, Vector2(capr.size.x, 2.0)), Palette.WALL_EDGE.lightened(0.45))
		b.rect(Rect2(Vector2(capr.position.x, capr.end.y - 1.5), Vector2(capr.size.x, 2.0)), Palette.WALL_EDGE.lightened(0.5))
	# The torches, back on the raised faces.
	for to in main.room_view.torches:
		var p: Vector2 = to["pos"]
		if not Rect2(Vector2(v.position) * TILE + main.room_view.room.position, Vector2(v.size) * TILE).has_point(p):
			continue
		var at := p + Vector2(0, -HEIGHT * 0.3)
		b.rect(Rect2(at + Vector2(-5, 2), Vector2(10, 4)), Palette.OUTLINE)
		b.box(Rect2(at + Vector2(-4, 2.5), Vector2(8, 3)), Color(0.45, 0.42, 0.45), Shade.METAL)
		b.bar(at + Vector2(0, 14), at + Vector2(0, 2), Palette.WOOD.darkened(0.2), 4.0)


## The doors and gates, standing in their doorways in front of the raised
## walls: a door across a north or south doorway as a full-height portcullis
## face (or a stone lintel when it's open); one in a west or east doorway
## drawn the game's own way, lifted half a wall up so it stands.
func _doors() -> void:
	var dv = main.door_view
	if dv == null:
		return
	var v := _view()
	var area := Rect2(Vector2(v.position) * TILE + main.room_view.room.position, Vector2(v.size) * TILE)
	var gates: Array = []  # [rect, closed, door or null]
	for d in dv.list:
		gates.append([d["rect"], not d["open"], d])
	for i in dv.lock_rooms:
		if dv.lock_rooms[i]["state"] == "shut":
			for g in dv.lock_rooms[i]["gates"]:
				gates.append([dv._tiles_rect(g), true, null])
	var flat := Draw.Batch.new()  # (the side doors, lifted)
	var b := Draw.Batch.new()
	for g in gates:
		var r: Rect2 = g[0]
		if not area.intersects(r):
			continue
		if r.size.x >= r.size.y:
			var f := Rect2(Vector2(r.position.x, r.end.y - HEIGHT), Vector2(r.size.x, HEIGHT))
			var lintel := Rect2(f.position - Vector2(0, 8), Vector2(f.size.x, 12))
			if g[1]:
				b.grad_rect(f, Color(0.02, 0.015, 0.02), Color(0.07, 0.05, 0.05))
				var n := int(f.size.x / 9.0)
				for k in n:
					var x := f.position.x + (k + 0.5) * f.size.x / n
					b.bar(Vector2(x, f.position.y), Vector2(x, f.end.y - 2.0), Color(0.36, 0.35, 0.4), 3.2, Shade.METAL)
					b.rect(Rect2(Vector2(x - 1.5, f.end.y - 5.0), Vector2(3.0, 5.0)), Color(0.5, 0.48, 0.52))  # (the spikes' tips)
				for yy in [f.position.y + f.size.y * 0.35, f.position.y + f.size.y * 0.7]:
					b.bar(Vector2(f.position.x, yy), Vector2(f.end.x, yy), Color(0.3, 0.29, 0.33), 3.0, Shade.METAL)
			b.rect(lintel.grow(1.0), Palette.OUTLINE)
			b.box(lintel, Palette.WALL_FACE.lightened(0.12), Shade.SLAB)
			b.rect(Rect2(lintel.position, Vector2(lintel.size.x, 1.5)), Palette.WALL_EDGE.lightened(0.4))
			b.grad_rect(Rect2(Vector2(f.position.x, lintel.end.y), Vector2(f.size.x, 6.0)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0))
		elif g[2] != null:
			if g[1]:
				dv._draw_closed(flat, g[2])
				if g[2]["lock"] != "":
					dv._draw_lock(flat, g[2])
			else:
				dv._draw_open(flat, g[2])
		else:
			dv._draw_bars(flat, r, Color(0.42, 0.4, 0.46))
	draw_set_transform(Vector2(0, -HEIGHT * 0.5))
	flat.flush(self)
	draw_set_transform(Vector2.ZERO)
	b.flush(self)


## A wall's south face: brick courses, lit under the top's lip and darker
## toward its foot, the ends edged where the wall turns a corner.
func _face(b, f: Rect2, col: Color, x: int, y: int, open_w: bool, open_e: bool) -> void:
	b.rect(f, col.darkened(0.55))  # (the mortar)
	var rows := 4
	var rh := f.size.y / rows
	for row in rows:
		var k := float(row) / float(rows - 1)
		var base := col.lightened(0.14).lerp(col.darkened(0.42), k)
		var off := 10.0 if row % 2 == 1 else 0.0
		var bx := f.position.x - off
		var i := 0
		while bx < f.end.x:
			var br := Rect2(Vector2(bx, f.position.y + row * rh), Vector2(20.0, rh)).intersection(f).grow(-0.9)
			if br.size.x > 1.5:
				var c := base.lightened(_hash(x * 7 + i, y * 5 + row) * 0.1)
				b.grad_rect(br, c.lightened(0.08), c.darkened(0.1))
				b.rect(Rect2(br.position, Vector2(br.size.x, 1.0)), c.lightened(0.18))  # (each brick's lit upper edge)
			bx += 20.0
			i += 1
	b.grad_rect(Rect2(f.position, Vector2(f.size.x, 7.0)), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.0))  # (under the top's lip)
	b.grad_rect(Rect2(Vector2(f.position.x, f.end.y - 14.0), Vector2(f.size.x, 14.0)), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45))  # (the foot, in its own shadow)
	if open_w:
		b.rect(Rect2(f.position, Vector2(2.0, f.size.y)), col.lightened(0.25))
	if open_e:
		b.grad_rect(Rect2(Vector2(f.end.x - 6.0, f.position.y), Vector2(6.0, f.size.y)), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.5), false)


func _hash(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 1000) / 1000.0


# --- shine: specular glints ---------------------------------------------

func _shine(b) -> void:
	var v := _view()
	for to in main.room_view.torches:
		if _area().has_point(to["pos"]):
			b.soft(to["pos"] + Vector2(0, -HEIGHT * 0.3 - 4.0), Vector2(22, 22), Color(1.0, 0.45, 0.12, 0.3))
			b.soft(to["pos"] + Vector2(0, -HEIGHT * 0.45), Vector2(90, 34), Color(1.0, 0.5, 0.2, 0.16))  # (the torch lighting its own wall face)
	# Molten metal: a glossy surface catching the light in streaks.
	for y in range(v.position.y, v.end.y):
		for x in range(v.position.x, v.end.x):
			if not _molten(x, y):
				continue
			var t := _tile(x, y)
			var h := _hash(x, y)
			var p := t.position + Vector2(10 + h * 18.0, 9 + _hash(y, x) * 18.0)
			_streak(b, p, 9.0 + h * 6.0, Color(1.0, 0.9, 0.6, 0.55))
			if h > 0.55:
				_star(b, p + Vector2(6, 8), 5.0, Color(1.0, 0.95, 0.8, 0.8))
	# The chest's iron bands, rivets and lock.
	for c in main.room_rewards.chests:
		var at: Vector2 = c["pos"]
		_star(b, at + Vector2(-9, -7), 5.5, Color(1, 0.95, 0.85, 0.9))
		_star(b, at + Vector2(0, 4), 4.0, Color(1, 0.9, 0.7, 0.7))
		b.rect(Rect2(at + Vector2(-10, -8.5), Vector2(14, 1.2)), Color(1, 0.95, 0.85, 0.35))
	# The essence cache's crystal.
	if not main.cache.is_empty() and not main.cache.get("taken", false):
		var cp: Vector2 = main.cache["pos"]
		_star(b, cp + Vector2(-4, -8), 7.0, Color(1, 1, 0.85, 0.9))
		_star(b, cp + Vector2(5, -2), 3.5, Color(1, 1, 0.9, 0.7))
	# Keys on the floor.
	if main.door_view != null:
		for k in main.door_view.keys:
			if not k.get("taken", false):
				_star(b, k["pos"] + Vector2(-3, -3), 7.0, Color(1, 0.92, 0.6, 0.9))
	# The climber's blade: a bright glint along its edge, a star at the tip.
	var p = main.player
	if is_instance_valid(p):
		var a: Vector2 = p.aim.normalized()
		var hand: Vector2 = p.global_position + Vector2(0, -lift) + a * 12.0 + Vector2(0, -4)
		b.line(hand + a * 6.0, hand + a * 24.0, Color(1, 1, 1, 0.45), 1.5)
		_star(b, hand + a * 22.0, 6.0, Color(1, 1, 0.95, 0.95))
		_rim(b, p.global_position + Vector2(0, -lift), p.radius, Color(1.0, 0.9, 0.75, 0.32))
	# The creatures' lit sides: a rim of light toward the top-left.
	for node in feet:
		if node != main.player and is_instance_valid(node) and node.visible:
			_rim(b, node.global_position, node.radius, Color(1.0, 0.85, 0.7, 0.3))
			if String(node.kind) == "archer":
				_star(b, node.global_position + Vector2(-4, -node.radius * 0.7), 3.5, Color(1, 1, 0.9, 0.7))  # (the helm)


## A short diagonal highlight (a reflection of the light).
func _streak(b, p: Vector2, len: float, col: Color) -> void:
	var d := Vector2(1, -0.55).normalized()
	var n := Vector2(-d.y, d.x)
	var a := p - d * len * 0.5
	var e := p + d * len * 0.5
	b.polygon(PackedVector2Array([a, p + n * 1.6, e, p - n * 1.6]), col)
	b.soft(p, Vector2(len * 0.8, len * 0.5), Color(col, col.a * 0.4))


## A four-point star glint with a soft bloom.
func _star(b, p: Vector2, r: float, col: Color) -> void:
	b.soft(p, Vector2(r * 1.6, r * 1.6), Color(col, col.a * 0.45))
	var w := r * 0.18
	b.polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, -w), p + Vector2(r, 0), p + Vector2(0, w)]), col)
	b.polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(w, 0), p + Vector2(0, r), p + Vector2(-w, 0)]), col)
	b.circle(p, r * 0.22, Color(1, 1, 1, col.a))


## A crescent of light on a round body's top-left.
func _rim(b, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var n := 12
	var from := deg_to_rad(-200.0)
	var to := deg_to_rad(-60.0)
	for i in n + 1:
		var a := lerpf(from, to, float(i) / n)
		pts.append(c + Vector2.from_angle(a) * (r + 1.0))
	for i in range(n, -1, -1):
		var a := lerpf(from, to, float(i) / n)
		var mid := 1.0 - absf(float(i) / n - 0.5) * 2.0
		pts.append(c + Vector2.from_angle(a) * (r - 1.0 - 3.0 * mid))
	b.polygon(pts, col)
