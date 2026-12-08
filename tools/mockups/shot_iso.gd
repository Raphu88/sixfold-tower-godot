extends SceneTree
## A mockup for the owner to choose a look (not part of the game): the same
## Wyvern room as tools/mockups/shot_tilted.gd, redrawn in a true isometric
## view from the room.json that script writes: a diamond floor grid, walls as
## raised isometric blocks (the near walls cut down low so the room shows),
## the molten pool sunk into the floor, slag heaps, the chest, the torch, the
## corridor grates, the climber and the three foes as simple standing
## figures in the game's colours, soft shadows away from the top-left light,
## the game's warm light and cool dark, and glints on metal, molten metal and
## the blade. Simple shapes shaded like shade.gd (lit top-left), so it shows
## the look, not finished art.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tools/mockups/shot_iso.gd -- out=<folder>
## (reads <folder>/room.json, writes <folder>/isometric.png)

const Palette := preload("res://scripts/draw/palette.gd")
const Shade := preload("res://scripts/draw/shade.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")

const TW := 74.0  # a tile's diamond, across
const TH := 37.0  # ...and down
const WALL_H := 70.0  # the far walls
const LOW_H := 16.0  # the near walls, cut down so the room shows
const PIT := 13.0  # how far the molten metal sits below the floor
const FIG := 1.35  # the figures' size
const AWAY := Vector2(0.75, 0.42)  # where shadows fall on screen (away from the top-left light)

# The stone and the forge, in the game's colours (palette.gd with the Wyvern's tint).
const FLOOR := Color(0.36, 0.25, 0.22)
const FLOOR_GAP := Color(0.13, 0.08, 0.08)
const WALL := Color(0.4, 0.29, 0.29)
const WALL_TOP := Color(0.36, 0.28, 0.3)
const ROCK := Color(0.42, 0.37, 0.36)
const EMBER := Color(1.0, 0.45, 0.12)
const MOLTEN := Color(1.0, 0.55, 0.12)
const MOLTEN_HI := Color(1.0, 0.9, 0.45)
const IRON := Color(0.42, 0.42, 0.47)

## The light: a warm light near the lights, the game's cool dark away from
## them (lights in screen px; their pools are flattened onto the floor).
const LIGHT := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec4 lights[10];
uniform vec4 tints[10];
uniform int count = 0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec2 p = SCREEN_UV * vec2(1280.0, 720.0);
	vec3 l = vec3(0.0);
	float s = 0.0;
	for (int i = 0; i < 10; i++) {
		if (i >= count) break;
		vec2 d = (p - lights[i].xy) / lights[i].z;
		d.y *= 1.7;
		float k = lights[i].w * exp(-dot(d, d));
		l += tints[i].rgb * k;
		s += k;
	}
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 cool = mix(c, vec3(lum) * vec3(0.55, 0.66, 1.3), 0.6) * 0.42;
	vec3 lit = c * (0.4 + l * 1.05);
	vec3 o = mix(cool, lit, smoothstep(0.0, 0.7, s));
	vec2 v = SCREEN_UV - 0.5;
	o *= 1.0 - dot(v, v) * 0.9;
	o = clamp(o, 0.0, 1.0);
	o = mix(o, o * o * (3.0 - 2.0 * o), 0.3);
	COLOR = vec4(o, 1.0);
}
"""

var out := "user://mockups"
var d: Dictionary
var rows: Array = []
var gw := 0
var gh := 0
var org := Vector2.ZERO  # screen position of grid point (0, 0)
var lights: Array = []  # [screen pos, reach, strength, colour]
var glints: Array = []  # things the additive layer draws: [kind, pos, size]


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	_run.call_deferred()


func _run() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("room.json")))
	rows = d["rows"]
	gh = rows.size()
	gw = String(rows[0]).length()
	var rr: Array = d["room"]
	var mid := _g(Vector2(rr[0] + rr[2] * 0.5, rr[1] + rr[3] * 0.5))
	org = Vector2(640, 390) - Vector2((mid.x - mid.y) * TW * 0.5, (mid.x + mid.y) * TH * 0.5)
	var bg := ColorRect.new()
	bg.color = Palette.VOID
	bg.size = Vector2(1280, 720)
	root.add_child(bg)
	var world := Node2D.new()
	world.draw.connect(_draw_world.bind(world))
	root.add_child(world)
	# The light, over the world.
	var layer := CanvasLayer.new()
	layer.layer = 5
	root.add_child(layer)
	var shade_rect := ColorRect.new()
	shade_rect.size = Vector2(1280, 720)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = LIGHT
	mat.shader = sh
	shade_rect.material = mat
	layer.add_child(shade_rect)
	# The glints, over the light (added).
	var top := CanvasLayer.new()
	top.layer = 6
	root.add_child(top)
	var shine := Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	shine.material = add
	shine.draw.connect(_draw_shine.bind(shine))
	top.add_child(shine)
	await process_frame  # (the world's draw fills `lights`)
	var lp: Array = []
	var lt: Array = []
	for l in lights:
		lp.append(Vector4(l[0].x, l[0].y, l[1], l[2]))
		lt.append(Vector4(l[3].r, l[3].g, l[3].b, 1.0))
	mat.set_shader_parameter("lights", lp)
	mat.set_shader_parameter("tints", lt)
	mat.set_shader_parameter("count", lp.size())
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out.path_join("isometric.png"))
	print("saved ", out.path_join("isometric.png"))
	quit(0)


# --- where things are ---------------------------------------------------

## World px -> grid (rows) coordinates.
func _g(w: Vector2) -> Vector2:
	return (w - Vector2(d["origin"][0], d["origin"][1])) / float(d["tile"]) - Vector2(d["t0"][0], d["t0"][1])


## Grid point (x, y) at height z -> screen.
func _iso(x: float, y: float, z := 0.0) -> Vector2:
	return org + Vector2((x - y) * TW * 0.5, (x + y) * TH * 0.5 - z)


func _isw(w: Vector2, z := 0.0) -> Vector2:
	var g := _g(w)
	return _iso(g.x, g.y, z)


func _at(x: int, y: int) -> String:
	if x < 0 or y < 0 or y >= gh or x >= gw:
		return "#"
	return String(rows[y])[x]


func _open(x: int, y: int) -> bool:
	return _at(x, y) != "#"


func _hash(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 1000) / 1000.0


## A four-cornered face with a colour at each corner (soft gradients).
func _quad(b, p: Array, c: Array) -> void:
	b.pts.append_array(PackedVector2Array([p[0], p[1], p[2], p[0], p[2], p[3]]))
	b.cols.append_array(PackedColorArray([c[0], c[1], c[2], c[0], c[2], c[3]]))


# --- the world ----------------------------------------------------------

func _draw_world(ci: Node2D) -> void:
	lights.clear()
	glints.clear()
	var b := Draw.Batch.new()
	var rr: Array = d["room"]
	var room := Rect2(rr[0], rr[1], rr[2], rr[3])
	var g0 := _g(room.position)
	var g1 := _g(room.end)
	# The floor, back to front.
	for y in gh:
		for x in gw:
			var ch := _at(x, y)
			if ch == "#":
				continue
			if ch == "~":
				_pit(b, x, y)
			else:
				var inside := x >= g0.x and x < g1.x and y >= g0.y and y < g1.y
				_floor_tile(b, x, y, inside)
	# Ambient occlusion where the floor meets the far walls, corners darkest.
	for y in gh:
		for x in gw:
			if _at(x, y) == "#" or _at(x, y) == "~":
				continue
			if not _open(x, y - 1):
				_quad(b, [_iso(x, y), _iso(x + 1, y), _iso(x + 1, y + 0.45), _iso(x, y + 0.45)], [Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
			if not _open(x - 1, y):
				_quad(b, [_iso(x, y), _iso(x + 0.45, y), _iso(x + 0.45, y + 1), _iso(x, y + 1)], [Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.5)])
			if not _open(x - 1, y - 1) and not _open(x, y - 1) and not _open(x - 1, y):
				b.soft(_iso(x + 0.1, y + 0.1), Vector2(26, 13), Color(0, 0, 0, 0.5))
	# The corridors' iron grates over the forge's fires.
	for y in gh:
		for x in gw:
			if _at(x, y) == "." and not (x >= g0.x and x < g1.x and y >= g0.y and y < g1.y):
				_grate(b, x, y)
	# Shadows on the floor, under everything that stands.
	var things: Array = []  # [depth, kind, data]
	for pl in d["posts"]:
		var p := Vector2(pl["pos"][0], pl["pos"][1])
		_shadow(b, p, 22.0, 34.0)
		things.append([_depth(p), "heap", p])
	for pr in d["props"]:
		var p := Vector2(pr["pos"][0], pr["pos"][1])
		things.append([_depth(p) - 0.2, "slag", p])
	for c in d["chests"]:
		var p := Vector2(c[0], c[1])
		_shadow(b, p, 16.0, 22.0)
		things.append([_depth(p), "chest", p])
	for f in d["foes"]:
		var p := Vector2(f["pos"][0], f["pos"][1])
		_shadow(b, p, float(f["r"]) * 1.3, 44.0)
		things.append([_depth(p), String(f["kind"]), p])
	var pp := Vector2(d["player"][0], d["player"][1])
	_shadow(b, pp, 16.0, 46.0)
	things.append([_depth(pp), "climber", pp])
	# Walls: blocks, sorted with everything that stands.
	for y in gh:
		for x in gw:
			if _at(x, y) != "#" or not _near_floor(x, y):
				continue
			things.append([float(x + y) + 1.0, "wall", Vector2i(x, y)])
	for to in d["torches"]:
		var p := Vector2(to[0], to[1])
		var g := _g(p)
		things.append([floor(g.x) + floor(g.y) + 1.05, "torch", g])
	things.sort_custom(func(a, e): return a[0] < e[0])
	for t in things:
		if t[1] in ["climber", "stoker", "riveter"]:
			# A figure: drawn at FIG times its size round its feet.
			b.flush(ci)
			var fb := Draw.Batch.new()
			var g0n := glints.size()
			var l0n := lights.size()
			match t[1]:
				"climber":
					_climber(fb, t[2])
				"riveter":
					_riveter(fb, t[2])
				_:
					_stoker(fb, t[2])
			var foot := _isw(t[2])
			var xf := Transform2D(0.0, Vector2(FIG, FIG), 0.0, foot - foot * FIG)
			ci.draw_set_transform_matrix(xf)
			fb.flush(ci)
			ci.draw_set_transform_matrix(Transform2D())
			for i in range(g0n, glints.size()):
				glints[i][1] = xf * (glints[i][1] as Vector2)
				glints[i][2] = float(glints[i][2]) * FIG
			for i in range(l0n, lights.size()):
				lights[i][0] = xf * (lights[i][0] as Vector2)
			continue
		match t[1]:
			"wall":
				_wall(b, t[2].x, t[2].y)
			"torch":
				_torch(b, t[2])
			"heap":
				_heap(b, t[2])
			"slag":
				_slag(b, t[2])
			"chest":
				_chest(b, t[2])
			"climber":
				_climber(b, t[2])
			"stoker":
				_stoker(b, t[2])
			"riveter":
				_riveter(b, t[2])
			_:
				_stoker(b, t[2])
	# The molten pool is the room's great light.
	var sum := Vector2.ZERO
	var n := 0
	for y in gh:
		for x in gw:
			if _at(x, y) == "~":
				sum += _iso(x + 0.5, y + 0.5)
				n += 1
	if n > 0:
		lights.append([sum / n, 330.0, 1.25, Color(1.0, 0.55, 0.25)])
	lights.append([_isw(pp, 20.0), 120.0, 0.45, Color(1.0, 0.9, 0.78)])
	b.flush(ci)


func _depth(w: Vector2) -> float:
	var g := _g(w)
	return g.x + g.y


func _near_floor(x: int, y: int) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if _open(x + dx, y + dy):
				return true
	return false


## A flagstone: a diamond, a little lighter toward the top-left, with a gap
## round it; the corridors' darker.
func _floor_tile(b, x: int, y: int, inside: bool) -> void:
	var h := _hash(x, y)
	var base := FLOOR.lightened(h * 0.08) if inside else FLOOR.darkened(0.25)
	var p := [_iso(x, y), _iso(x + 1, y), _iso(x + 1, y + 1), _iso(x, y + 1)]
	_quad(b, p, [FLOOR_GAP, FLOOR_GAP, FLOOR_GAP, FLOOR_GAP])
	var q := [_iso(x + 0.04, y + 0.04), _iso(x + 0.96, y + 0.04), _iso(x + 0.96, y + 0.96), _iso(x + 0.04, y + 0.96)]
	_quad(b, q, [base.lightened(0.1), base, base.darkened(0.12), base])
	if h > 0.8:  # (a crack, its own way on each stone)
		var h2 := _hash(y + 3, x + 11)
		var a: Vector2 = _iso(x + 0.2 + h2 * 0.3, y + 0.2)
		var m: Vector2 = _iso(x + 0.45 + h2 * 0.1, y + 0.5 + h2 * 0.15)
		var e: Vector2 = _iso(x + 0.8 - h2 * 0.3, y + 0.82)
		b.line(a, m, base.darkened(0.45), 1.0)
		b.line(m, e, base.darkened(0.45), 1.0)


## The molten metal, sunk below the floor: the pit's far walls, the glowing
## surface with its crust, a hot rim.
func _pit(b, x: int, y: int) -> void:
	var s := [_iso(x, y, -PIT), _iso(x + 1, y, -PIT), _iso(x + 1, y + 1, -PIT), _iso(x, y + 1, -PIT)]
	_quad(b, s, [MOLTEN_HI, MOLTEN, MOLTEN.darkened(0.15), MOLTEN])
	var h := _hash(x, y)
	# Crust drifting on it.
	if h > 0.35:
		var c := _iso(x + 0.25 + h * 0.5, y + 0.3 + _hash(y, x) * 0.4, -PIT)
		var crust := PackedVector2Array()
		for i in 7:
			var a := TAU * i / 7.0
			var rr := 5.0 + 4.0 * _hash(x * 3 + i, y * 5)
			crust.append(c + Vector2(cos(a) * rr * 1.4, sin(a) * rr * 0.7))
		b.polygon(crust, Color(0.6, 0.2, 0.05, 0.75))
		b.polygon(Transform2D(0.0, Vector2(0.55, 0.55), 0.0, c * 0.45) * crust, Color(0.38, 0.1, 0.03, 0.8))
	if not _at(x, y - 1) == "~":
		_quad(b, [_iso(x, y), _iso(x + 1, y), _iso(x + 1, y, -PIT), _iso(x, y, -PIT)], [Color(0.2, 0.1, 0.08), Color(0.2, 0.1, 0.08), Color(0.7, 0.25, 0.06), Color(0.7, 0.25, 0.06)])
	if not _at(x - 1, y) == "~":
		_quad(b, [_iso(x, y), _iso(x, y + 1), _iso(x, y + 1, -PIT), _iso(x, y, -PIT)], [Color(0.28, 0.14, 0.1), Color(0.28, 0.14, 0.1), Color(0.8, 0.3, 0.08), Color(0.8, 0.3, 0.08)])
	if not _at(x, y + 1) == "~":
		b.line(_iso(x, y + 1), _iso(x + 1, y + 1), Color(0.75, 0.5, 0.4), 2.0)
	if not _at(x + 1, y) == "~":
		b.line(_iso(x + 1, y), _iso(x + 1, y + 1), Color(0.6, 0.4, 0.32), 2.0)
	glints.append(["streak", _iso(x + 0.3 + h * 0.4, y + 0.25 + _hash(x + 9, y) * 0.4, -PIT), 8.0 + h * 6.0])
	if h > 0.5:
		glints.append(["star", _iso(x + 0.6, y + 0.6, -PIT), 4.5])


## An iron grate over fire: bars across a diamond, orange below.
func _grate(b, x: int, y: int) -> void:
	var p := [_iso(x + 0.1, y + 0.1), _iso(x + 0.9, y + 0.1), _iso(x + 0.9, y + 0.9), _iso(x + 0.1, y + 0.9)]
	_quad(b, p, [Color(0.5, 0.16, 0.04), Color(0.7, 0.24, 0.05), Color(0.45, 0.13, 0.03), Color(0.35, 0.1, 0.03)])
	for i in 5:
		var k := 0.15 + i * 0.175
		b.line(_iso(x + k, y + 0.1), _iso(x + k, y + 0.9), Color(0.3, 0.29, 0.32), 2.2)
	b.line(_iso(x + 0.1, y + 0.5), _iso(x + 0.9, y + 0.5), Color(0.26, 0.25, 0.28), 2.0)
	glints.append(["fire", _iso(x + 0.5, y + 0.5), 1.0])


## A soft shadow under something standing at `w`, `r` wide and `h` tall,
## falling away from the light.
func _shadow(b, w: Vector2, r: float, h: float) -> void:
	var p := _isw(w)
	for i in 6:
		var k := float(i) / 5.0
		b.soft(p + AWAY * h * k, Vector2(r * lerpf(1.25, 0.9, k), r * 0.6 * lerpf(1.0, 0.8, k)), Color(0.0, 0.0, 0.02, lerpf(0.7, 0.2, k)))


## A wall block: lit top, its two near faces in brick, the left one lit and
## the right in shade, both darker toward the foot. The near walls (the room
## in front of them) are cut down low.
func _wall(b, x: int, y: int) -> void:
	var front := (_open(x, y - 1) or _open(x - 1, y) or _open(x - 1, y - 1)) and not (_open(x, y + 1) or _open(x + 1, y) or _open(x + 1, y + 1))
	var h := LOW_H if front else WALL_H
	var top := [_iso(x, y, h), _iso(x + 1, y, h), _iso(x + 1, y + 1, h), _iso(x, y + 1, h)]
	# The left face (toward +y), lit.
	if not (_at(x, y + 1) == "#" and _near_floor(x, y + 1)):
		_brick_face(b, _iso(x, y + 1, 0), _iso(x + 1, y + 1, 0), h, WALL.lightened(0.05), x, y)
	# The right face (toward +x), in shade.
	if not (_at(x + 1, y) == "#" and _near_floor(x + 1, y)):
		_brick_face(b, _iso(x + 1, y + 1, 0), _iso(x + 1, y, 0), h, WALL.darkened(0.38), x + 7, y)
	var tc := WALL_TOP.lightened(0.12 + _hash(x, y) * 0.06)
	_quad(b, top, [tc.lightened(0.12), tc, tc.darkened(0.15), tc])
	# The top's edges: lit on the near sides where a face drops away.
	if _open(x, y + 1) or not _near_floor(x, y + 1):
		b.line(top[3], top[2], tc.lightened(0.35), 1.5)
	if _open(x + 1, y) or not _near_floor(x + 1, y):
		b.line(top[1], top[2], tc.lightened(0.2), 1.2)
	b.line(top[0], top[1], Palette.OUTLINE, 1.0)
	b.line(top[0], top[3], Palette.OUTLINE, 1.0)


## Brick courses on a face from foot `a` to foot `e`, `h` tall.
func _brick_face(b, a: Vector2, e: Vector2, h: float, col: Color, x: int, y: int) -> void:
	var up := Vector2(0, -h)
	_quad(b, [a + up, e + up, e, a], [col.lightened(0.08), col.lightened(0.08), col.darkened(0.45), col.darkened(0.45)])
	var rows_n := maxi(1, int(round(h / 12.0)))
	var mortar := col.darkened(0.55)
	for r in rows_n + 1:
		var k := float(r) / rows_n
		b.line(a + up * k, e + up * k, mortar, 1.0)
	for r in rows_n:
		var k0 := float(r) / rows_n
		var k1 := float(r + 1) / rows_n
		var offs := [0.5] if r % 2 == 0 else [0.25, 0.75]
		for o in offs:
			var p := a.lerp(e, o)
			b.line(p + up * k0, p + up * k1, mortar, 1.0)
	b.line(a + up, e + up, col.lightened(0.25), 1.0)  # (lit under the top's edge)


## A torch on a far wall's face, burning.
func _torch(b, g: Vector2) -> void:
	var foot := _iso(g.x, floor(g.y) + 1.0)
	var at := foot + Vector2(0, -WALL_H * 0.62)
	b.rect(Rect2(at + Vector2(-5, 3), Vector2(10, 4)), Palette.OUTLINE)
	b.box(Rect2(at + Vector2(-4, 3.5), Vector2(8, 3)), IRON, Shade.METAL)
	b.bar(at + Vector2(0, 16), at + Vector2(0, 3), Palette.WOOD.darkened(0.25), 4.0)
	glints.append(["flame", at, 1.0])
	lights.append([foot + Vector2(0, 6), 200.0, 1.0, Color(1.0, 0.68, 0.38)])


## A slag heap (the room's pillars): a mound of dark rocks, embers in it.
func _heap(b, w: Vector2) -> void:
	var p := _isw(w)
	var rocks := [[-10, -4, 10], [9, -3, 9], [0, 4, 11], [-3, -12, 9], [6, -10, 7], [1, -20, 6]]
	for r in rocks:
		b.ball(p + Vector2(r[0], r[1]), r[2], ROCK.darkened(0.15 + _hash(int(r[0]), int(r[1])) * 0.2))
	for e in [[-6, -6], [8, -1], [2, -15]]:
		b.circle(p + Vector2(e[0], e[1]), 1.8, EMBER)
	glints.append(["ember", p + Vector2(-6, -6), 1.0])


## Loose slag: a few small stones.
func _slag(b, w: Vector2) -> void:
	var p := _isw(w)
	for r in [[-5, 0, 3.5], [3, -2, 3.0], [1, 3, 2.5]]:
		b.ball(p + Vector2(r[0], r[1]), r[2], ROCK.darkened(0.25), false)
	b.circle(p + Vector2(-5, 0), 1.2, EMBER)


## The chest: an isometric box, wood with iron bands, the lock shut.
func _chest(b, w: Vector2) -> void:
	var g := _g(w)
	var hx := 0.36
	var hy := 0.25
	var hz := 18.0
	var x0 := g.x - hx
	var x1 := g.x + hx
	var y0 := g.y - hy
	var y1 := g.y + hy
	var wood := Color(0.47, 0.31, 0.18)
	var left := [_iso(x0, y1, hz), _iso(x1, y1, hz), _iso(x1, y1, 0), _iso(x0, y1, 0)]
	var right := [_iso(x1, y1, hz), _iso(x1, y0, hz), _iso(x1, y0, 0), _iso(x1, y1, 0)]
	var lid := [_iso(x0, y0, hz + 4), _iso(x1, y0, hz + 4), _iso(x1, y1, hz + 4), _iso(x0, y1, hz + 4)]
	b.polygon(PackedVector2Array([lid[0], lid[1], right[2], left[2], left[3], lid[3]]), Palette.OUTLINE)
	_quad(b, left, [wood, wood, wood.darkened(0.3), wood.darkened(0.3)])
	_quad(b, right, [wood.darkened(0.35), wood.darkened(0.35), wood.darkened(0.55), wood.darkened(0.55)])
	var lip := [_iso(x0, y1, hz + 4), _iso(x1, y1, hz + 4), _iso(x1, y1, hz), _iso(x0, y1, hz)]
	_quad(b, lip, [wood.darkened(0.1), wood.darkened(0.1), wood.darkened(0.2), wood.darkened(0.2)])
	_quad(b, [_iso(x1, y1, hz + 4), _iso(x1, y0, hz + 4), _iso(x1, y0, hz), _iso(x1, y1, hz)], [wood.darkened(0.4), wood.darkened(0.4), wood.darkened(0.5), wood.darkened(0.5)])
	_quad(b, lid, [wood.lightened(0.28), wood.lightened(0.15), wood.lightened(0.05), wood.lightened(0.15)])
	# Iron bands round it, and the lock.
	for k in [0.25, 0.75]:
		var xa := lerpf(x0, x1, k)
		b.line(_iso(xa, y0, hz + 4), _iso(xa, y1, hz + 4), IRON.lightened(0.15), 2.5)
		b.line(_iso(xa, y1, hz + 4), _iso(xa, y1, 0), IRON, 2.5)
	var lock := _iso(g.x, y1, hz * 0.6)
	b.rect(Rect2(lock - Vector2(3, 3), Vector2(6, 6)), Palette.OUTLINE)
	b.rect(Rect2(lock - Vector2(2, 2), Vector2(4, 4)), Color(0.75, 0.25, 0.2))
	glints.append(["star", _iso(lerpf(x0, x1, 0.25), y0 + 0.05, hz + 4), 5.5])
	glints.append(["star", lock + Vector2(1, -1), 3.5])


## A standing figure's base: legs, a body, a head (simple shapes, shaded).
func _figure(b, p: Vector2, body: Color, h: float, w: float) -> Vector2:
	b.stroke(p + Vector2(-4, -2), p + Vector2(-4, -h * 0.35), body.darkened(0.45), 4.0)
	b.stroke(p + Vector2(4, 0), p + Vector2(4, -h * 0.35), body.darkened(0.45), 4.0)
	b.ball(p + Vector2(0, -h * 0.55), w, body)
	return p + Vector2(0, -h * 0.92)


## The climber: a teal cloak, a tunic, a sword held out along the aim.
func _climber(b, w: Vector2) -> void:
	var p := _isw(w)
	var aim := Vector2(d["aim"][0], d["aim"][1])
	var s := (_iso(aim.x, aim.y) - _iso(0, 0)).normalized()  # (the aim, seen on screen)
	b.stroke(p + Vector2(-4, -1), p + Vector2(-4, -12), Palette.CLIMBER_BOOT, 4.0)
	b.stroke(p + Vector2(4, 1), p + Vector2(4, -12), Palette.CLIMBER_BOOT, 4.0)
	b.oval(p + Vector2(0, -20), Vector2(10, 12), 0.0, Palette.CLIMBER_CLOAK)
	b.oval(p + Vector2(2, -21), Vector2(5, 8), 0.0, Palette.CLIMBER_TUNIC)
	var hand := p + Vector2(8, -20)
	b.stroke(hand, hand + s * 26.0 + Vector2(0, -3), Palette.STEEL, 2.6)
	b.line(hand + Vector2(-3, 3), hand + Vector2(3, -3), Palette.WOOD, 3.0)
	b.ball(hand, 2.6, Palette.CLIMBER_SKIN)
	var head := p + Vector2(0, -36)
	b.ball(head, 7.0, Palette.CLIMBER_SKIN)
	b.oval(head + Vector2(-1, -3), Vector2(7.5, 5), 0.0, Palette.CLIMBER_HAIR)
	glints.append(["star", hand + s * 22.0 + Vector2(0, -3), 5.5])
	glints.append(["rim", head, 7.0])
	glints.append(["rim", p + Vector2(0, -20), 10.0])


## A stoker: a stout forge-hand in dark leather with a shovel, coals for eyes.
func _stoker(b, w: Vector2) -> void:
	var p := _isw(w)
	var leather := Color(0.34, 0.27, 0.24)
	b.stroke(p + Vector2(-5, -1), p + Vector2(-5, -12), leather.darkened(0.4), 5.0)
	b.stroke(p + Vector2(5, 1), p + Vector2(5, -12), leather.darkened(0.4), 5.0)
	b.oval(p + Vector2(0, -22), Vector2(13, 13), 0.0, leather)
	b.oval(p + Vector2(1, -18), Vector2(8, 9), 0.0, Color(0.5, 0.36, 0.24))  # (the apron)
	var head := p + Vector2(0, -38)
	b.ball(head, 7.5, Color(0.62, 0.45, 0.36))
	b.oval(head + Vector2(0, -4), Vector2(8, 4), 0.0, leather.darkened(0.3))  # (a cap)
	b.circle(head + Vector2(-2.5, 1), 1.4, EMBER)
	b.circle(head + Vector2(2.5, 1), 1.4, EMBER)
	var hand := p + Vector2(-11, -22)
	b.stroke(hand + Vector2(2, 8), hand + Vector2(-8, -18), Palette.WOOD, 2.6)
	b.poly(PackedVector2Array([hand + Vector2(-12, -26), hand + Vector2(-3, -24), hand + Vector2(-5, -16), hand + Vector2(-13, -18)]), IRON)
	glints.append(["star", hand + Vector2(-10, -24), 4.0])
	glints.append(["rim", p + Vector2(0, -22), 13.0])


## A riveter: a small iron-plated figure with a hot rivet gun.
func _riveter(b, w: Vector2) -> void:
	var p := _isw(w)
	var iron := Color(0.36, 0.36, 0.42)
	b.stroke(p + Vector2(-3, -1), p + Vector2(-3, -9), iron.darkened(0.4), 3.5)
	b.stroke(p + Vector2(3, 1), p + Vector2(3, -9), iron.darkened(0.4), 3.5)
	b.oval(p + Vector2(0, -17), Vector2(9, 10), 0.0, iron)
	var head := p + Vector2(0, -30)
	b.ball(head, 6.0, iron.lightened(0.1))
	b.rect(Rect2(head + Vector2(-4, -1), Vector2(8, 2)), Color(0.1, 0.08, 0.1))  # (the visor)
	var gun := p + Vector2(-9, -17)
	b.stroke(gun, gun + Vector2(-10, 3), IRON.darkened(0.2), 3.5)
	b.circle(gun + Vector2(-11, 3), 2.2, EMBER)
	glints.append(["star", head + Vector2(-3, -3), 4.5])
	glints.append(["rim", p + Vector2(0, -17), 9.0])
	glints.append(["ember", gun + Vector2(-11, 3), 0.6])
	lights.append([gun + Vector2(-11, 3), 40.0, 0.25, Color(1.0, 0.5, 0.2)])


# --- the shine ------------------------------------------------------------

func _draw_shine(ci: Node2D) -> void:
	var b := Draw.Batch.new()
	for gl in glints:
		var p: Vector2 = gl[1]
		match gl[0]:
			"streak":
				var dir := Vector2(1, -0.5).normalized()
				var nrm := Vector2(-dir.y, dir.x)
				var len: float = gl[2]
				b.polygon(PackedVector2Array([p - dir * len * 0.5, p + nrm * 1.5, p + dir * len * 0.5, p - nrm * 1.5]), Color(1.0, 0.92, 0.65, 0.6))
				b.soft(p, Vector2(len, len * 0.5), Color(1.0, 0.7, 0.3, 0.25))
			"star":
				_star(b, p, gl[2], Color(1, 0.96, 0.85, 0.95))
			"rim":
				var r: float = gl[2]
				var pts := PackedVector2Array()
				for i in 13:
					var a := lerpf(deg_to_rad(-200.0), deg_to_rad(-60.0), i / 12.0)
					pts.append(p + Vector2.from_angle(a) * (r + 0.5))
				for i in range(12, -1, -1):
					var a := lerpf(deg_to_rad(-200.0), deg_to_rad(-60.0), i / 12.0)
					pts.append(p + Vector2.from_angle(a) * (r - 1.5 - 2.5 * (1.0 - absf(i / 12.0 - 0.5) * 2.0)))
				b.polygon(pts, Color(1.0, 0.85, 0.7, 0.28))
			"ember":
				b.soft(p, Vector2(8, 8) * gl[2], Color(1.0, 0.45, 0.12, 0.5))
			"fire":
				b.soft(p, Vector2(30, 15), Color(1.0, 0.35, 0.08, 0.16))
			"flame":
				b.soft(p + Vector2(0, -6), Vector2(26, 26), Color(1.0, 0.5, 0.15, 0.45))
				var fl := PackedVector2Array()
				for i in 13:
					var a := PI * float(i) / 12.0
					fl.append(p + Vector2(cos(a) * 5.0, sin(a) * 4.0))
				fl.append(p + Vector2(-4, -6))
				fl.append(p + Vector2(-0.5, -15))
				fl.append(p + Vector2(3.5, -7))
				b.polygon(fl, Color(1.0, 0.42, 0.1))
				b.circle(p + Vector2(0, -2), 2.8, Color(1.0, 0.85, 0.45))
	b.flush(ci)


func _star(b, p: Vector2, r: float, col: Color) -> void:
	b.soft(p, Vector2(r * 1.6, r * 1.6), Color(col, col.a * 0.45))
	var w := r * 0.18
	b.polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, -w), p + Vector2(r, 0), p + Vector2(0, w)]), col)
	b.polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(w, 0), p + Vector2(0, r), p + Vector2(-w, 0)]), col)
	b.circle(p, r * 0.22, Color(1, 1, 1, col.a))
