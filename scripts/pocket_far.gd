extends Node2D
## FAR AWAY: what makes a pocket dimension (pockets.gd) feel like a place
## outside the tower, not a room under the floor. pockets.gd makes one.
##
##   THE JOURNEY  stepping through a pocket's portal plays a short trip
##                (RULES "trip", under a second): streaks of the tower's
##                colour rush past as the view stretches and darkens, with a
##                deep whoosh, then the arrival with a soft ring. Coming back
##                plays it reversed (the streaks rush in, the view draws
##                back). You're already there as it plays: nothing waits on it.
##   THE VOID     beyond a pocket's walls, instead of plain black: drifting
##                motes and stars in the tower's colours, moving slower than
##                the camera (parallax: they're far), faint clouds of its
##                colour, and far off a small, faint silhouette of the tower
##                itself. Drawn in one batch over the darkness and cut to the
##                void by a tiny mask (one pixel a tile: the chambers and
##                their walls) in a shader, so its edge is soft and it costs
##                almost nothing on a phone. The chambers' edges are shaded
##                a little colder and dimmer (pockets.gd _draw_cold).
##   THE ECHO     while you're inside, the game's sounds ring with a hall
##                echo and the floor's music goes distant and muffled
##                (audio.gd set_far), switched off as you leave.
##
## Numbers and colours: LOOK, RULES (the Data editor).

const Draw := preload("res://scripts/draw_util.gd")
const Essence := preload("res://scripts/essence.gd")

## trip: the journey's length (s); zoom: how far the view stretches (a share);
## dark: how dark it gets at its deepest; ring_at: when the arrival rings (a
## share of the trip); streaks: how many; stars: motes in the void; depth:
## their parallax (how much of the camera's move they follow; small = far);
## drift: px a second they wander; tower_depth: the far tower's parallax.
static var RULES := {"trip": 0.8, "zoom": 0.1, "dark": 0.82, "ring_at": 0.6, "streaks": 44, "stars": 200,
	"depth": [0.08, 0.18, 0.34], "drift": 6.0, "tower_depth": 0.03, "field": Vector2(1500, 1000)}
## void: the void's own colour; cold: the chambers' edges (colour, how far in,
## px); tower: the far tower's size (px tall) and where it stands (a share of
## the view from its middle); clouds: how strong its colour's clouds are.
static var LOOK := {"void": Color(0.012, 0.014, 0.035), "cold": Color(0.08, 0.14, 0.3, 0.22), "cold_in": 56.0,
	"tower": 72.0, "tower_at": Vector2(0.3, -0.24), "clouds": 0.1, "star": Color(0.92, 0.94, 1.0)}

const SHADER := """
shader_type canvas_item;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec2 uv = (world - mask_rect.xy) / mask_rect.zw;
	float inside = 0.0;
	if (uv.x >= 0.0 && uv.y >= 0.0 && uv.x <= 1.0 && uv.y <= 1.0) {
		inside = texture(mask, uv).r;
	}
	COLOR *= texture(TEXTURE, UV);
	COLOR.a *= 1.0 - smoothstep(0.2, 0.8, inside);
}
"""

var main
var pockets
var void_node: Node2D
var trip_layer: CanvasLayer
var trip_node: Node2D
## The journey now: seconds into it (-1: none), which way (1 in, -1 back out),
## its colour, and whether its ring has sounded.
var trip_t := -1.0
var trip_dir := 1
var trip_col := Color(0.62, 0.52, 1.0)
var trips := 0  # journeys played (tests)
var _rang := false
var echo_on := false
var void_drawn := 0  # frames the void was drawn (tests)
var _mat: ShaderMaterial
var _mask_for := ""  # the pocket the mask was made for
var _stars: Array = []  # [field pos, depth index, radius, phase, tint]
var _streaks: Array = []  # [angle, phase, width]


func _ready() -> void:
	void_node = Node2D.new()
	void_node.z_as_relative = false
	void_node.z_index = 42  # (over the darkness and its glow, under the monsters' warnings)
	void_node.top_level = true
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	void_node.material = _mat
	void_node.visible = false
	void_node.draw.connect(_draw_void)
	add_child(void_node)
	trip_layer = CanvasLayer.new()
	trip_layer.layer = 1  # (with the HUD's layer, drawn before it: the HUD stays on top)
	add_child(trip_layer)
	trip_node = Node2D.new()
	trip_node.visible = false
	trip_node.draw.connect(_draw_trip)
	trip_layer.add_child(trip_node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6006
	var depths: Array = RULES["depth"]
	var field: Vector2 = RULES["field"]
	for i in int(RULES["stars"]):
		var di := rng.randi_range(0, depths.size() - 1)
		_stars.append([Vector2(rng.randf() * field.x, rng.randf() * field.y), di, rng.randf_range(0.9, 1.8) + di * 0.6,
			rng.randf() * TAU, rng.randf()])
	for i in int(RULES["streaks"]):
		_streaks.append([rng.randf() * TAU, rng.randf(), rng.randf_range(1.0, 2.6)])


## The tower's colour (its essence's).
func tower_col() -> Color:
	if main == null:
		return trip_col
	return Essence.color(String(main.tower_data().get("essence", "air")))


# --- the journey -----------------------------------------------------------------------------

## Plays the journey: `dir` 1 into a pocket, -1 back out of it.
func journey(dir: int) -> void:
	trip_t = 0.0
	trip_dir = 1 if dir >= 0 else -1
	trip_col = tower_col()
	trips += 1
	_rang = false
	trip_node.visible = true
	if main != null:
		main.sfx("rift", 0.55 if trip_dir > 0 else 0.62, -3.0, 0.0)  # (the deep whoosh)
		main.sfx("gust", 0.5, -6.0, 0.0)
	trip_node.queue_redraw()


func travelling() -> bool:
	return trip_t >= 0.0


## How strong the journey is now (1 at its start, 0 when it's over).
func trip_k() -> float:
	if trip_t < 0.0:
		return 0.0
	var u := clampf(trip_t / maxf(float(RULES["trip"]), 0.01), 0.0, 1.0)
	return 1.0 - smoothstep(0.25, 1.0, u)


## The camera's zoom, stretched by the journey (main.gd multiplies by it).
func zoom_k() -> float:
	var k := trip_k()
	if k <= 0.0:
		return 1.0
	return 1.0 + float(RULES["zoom"]) * k * (1.0 if trip_dir > 0 else -0.6)


# --- the echo --------------------------------------------------------------------------------

## The hall echo on (in a pocket) or off.
func set_echo(on: bool) -> void:
	echo_on = on
	if main != null and main.get("audio") != null and main.audio.has_method("set_far"):
		main.audio.set_far(on)


# --- each frame ------------------------------------------------------------------------------

func tick(delta: float, s: Dictionary) -> void:
	var inside := not s.is_empty()
	if inside != echo_on:
		set_echo(inside)
	if inside and _mask_for != String(s.get("id", "")):
		_make_mask(s)
	void_node.visible = inside
	if inside:
		void_node.queue_redraw()
	if trip_t >= 0.0:
		trip_t += delta
		if not _rang and trip_t >= float(RULES["trip"]) * float(RULES["ring_at"]):
			_rang = true
			if main != null:
				main.sfx("chime", 0.78 if trip_dir > 0 else 0.66, -8.0, 0.0)  # (the soft ring of arriving)
		if trip_t >= float(RULES["trip"]):
			trip_t = -1.0
			trip_node.visible = false
		trip_node.queue_redraw()


## Back on the floor for good (a new floor, the pocket gone): no echo, no void.
func reset() -> void:
	if echo_on:
		set_echo(false)
	void_node.visible = false
	_mask_for = ""


## The mask: one pixel a tile over the pocket (and a margin), lit on the
## chambers, the passages and the walls round them; the void is the rest.
func _make_mask(s: Dictionary) -> void:
	_mask_for = String(s.get("id", ""))
	var P = load("res://scripts/pockets.gd")
	var tiles: Rect2i = s["tiles"]
	var box := tiles.grow(3)
	var img := Image.create(box.size.x, box.size.y, false, Image.FORMAT_L8)
	img.fill(Color(0, 0, 0))
	for t in P.walk_tiles(s):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var q: Vector2i = t + Vector2i(dx, dy) - box.position
				if q.x >= 0 and q.y >= 0 and q.x < box.size.x and q.y < box.size.y:
					img.set_pixel(q.x, q.y, Color(1, 1, 1))
	_mat.set_shader_parameter("mask", ImageTexture.create_from_image(img))
	_mat.set_shader_parameter("mask_rect", Color(P.ORIGIN.x + box.position.x * P.CELL, P.ORIGIN.y + box.position.y * P.CELL, box.size.x * P.CELL, box.size.y * P.CELL))


func _view() -> Rect2:
	if main == null or main.camera == null:
		return Rect2(Vector2.ZERO, Vector2(1280, 720))
	var cam: Camera2D = main.camera
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size)


## Where something `depth` far (its parallax) seen at `p` in the field shows:
## it follows the camera all but `depth` of the way, so it drifts slowly past.
static func far_pos(p: Vector2, depth: float, cam: Vector2, field: Vector2) -> Vector2:
	var o := p - cam * depth
	return cam + Vector2(fposmod(o.x, field.x), fposmod(o.y, field.y)) - field * 0.5


# --- drawing ---------------------------------------------------------------------------------

## The void: its colour, clouds of the tower's colour, motes and stars, and
## far off the tower itself (one batch; the shader cuts it to the void).
func _draw_void() -> void:
	if pockets == null:
		return
	var s: Dictionary = pockets.here()
	if s.is_empty():
		return
	void_drawn += 1
	var view := _view().grow(40.0)
	var cam := view.get_center()
	var col := tower_col()
	var t := Time.get_ticks_msec() * 0.001
	var field: Vector2 = RULES["field"]
	var depths: Array = RULES["depth"]
	var b := Draw.Batch.new()
	var vc: Color = LOOK["void"]
	b.grad_rect(view, Color(vc.lerp(col, 0.1), 1.0), Color(vc, 1.0))
	# Clouds of its colour, very far.
	var ck := float(LOOK["clouds"])
	for i in 4:
		var p := far_pos(Vector2(i * 397.0 + 120.0, i * 263.0 + 80.0) + Vector2(t * 2.0, 0.0), 0.05, cam, field)
		b.soft(p, Vector2(360, 220) * (0.8 + 0.15 * i), Color(col.lerp(vc, 0.3 * (i % 2)), ck))
	# The tower, far off: small, faint, its crown glowing a little.
	var at: Vector2 = LOOK["tower_at"]
	var rc: Rect2 = s["rect"]
	var tw: Vector2 = cam + Vector2(view.size.x * at.x, view.size.y * at.y) - (cam - rc.get_center()) * float(RULES["tower_depth"])
	_draw_far_tower(b, tw, float(LOOK["tower"]), col, t)
	# Motes and stars, three depths, twinkling.
	var drift := float(RULES["drift"])
	for st in _stars:
		var d: float = depths[int(st[1])]
		var p: Vector2 = far_pos(st[0] + Vector2(t * drift * (0.4 + d), sin(t * 0.2 + st[3]) * 6.0), d, cam, field)
		if not view.has_point(p):
			continue
		var tw2 := 0.55 + 0.45 * sin(t * (0.8 + st[4]) + st[3])
		var sc: Color = Color(LOOK["star"]).lerp(col.lightened(0.25), 0.25 + 0.6 * float(st[4]))
		var r: float = st[2]
		if r > 1.8:
			b.circle(p, r * 2.6, Color(sc, 0.1 * tw2), 10)
		b.circle(p, r, Color(sc, (0.45 + 0.5 * d / 0.34) * tw2), 8)
	b.flush(void_node)


## A tower's silhouette, `h` tall standing at `at` (its foot), six tiers.
func _draw_far_tower(b, at: Vector2, h: float, col: Color, t: float) -> void:
	var body := Color(Color(LOOK["void"]).lerp(col, 0.16), 0.95)
	var w := h * 0.4
	b.soft(at + Vector2(0, -h * 0.55), Vector2(w * 2.4, h * 0.8), Color(col, 0.06))
	var pts := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 6:
		var y0 := -h * i / 6.0
		var y1 := -h * (i + 1) / 6.0
		var ww := w * (1.0 - i * 0.1)
		pts.append(at + Vector2(-ww * 0.5, y0))
		pts.append(at + Vector2(-ww * 0.5 + 1.5, y1 + 2.0))
		right.append(at + Vector2(ww * 0.5, y0))
		right.append(at + Vector2(ww * 0.5 - 1.5, y1 + 2.0))
	var top := at + Vector2(0, -h * 1.16)
	pts.append(top)
	right.reverse()
	pts.append_array(right)
	b.polygon(pts, body)
	b.rim(pts, Color(col.lightened(0.3), 0.35), 1.2)  # (lit from the top-left, like everything)
	# Its crown's light, breathing slowly; a few lit windows.
	var br := 0.6 + 0.4 * sin(t * 0.9)
	b.circle(top + Vector2(0, 4), 5.0, Color(col, 0.18 * br), 12)
	b.circle(top + Vector2(0, 4), 1.8, Color(col.lightened(0.5), 0.7 * br), 8)
	for i in 4:
		var wy := -h * (0.18 + i * 0.19)
		b.rect(Rect2(at + Vector2(-1.0 + (i % 2) * 2.0, wy), Vector2(1.6, 2.4)), Color(col.lightened(0.3), 0.45))


## The journey, over the screen: the dark closing in, streaks rushing past
## (out from the middle going in, in toward it coming back), an arrival ring.
func _draw_trip() -> void:
	if trip_t < 0.0:
		return
	var size := trip_node.get_viewport_rect().size
	var c := size * 0.5
	var u := clampf(trip_t / maxf(float(RULES["trip"]), 0.01), 0.0, 1.0)
	var k := trip_k()
	var far := c.length()
	var b := Draw.Batch.new()
	# The dark, deepest at the edges (the view narrowing to a tunnel).
	var dk := float(RULES["dark"]) * k
	var ring := PackedVector2Array()
	b.rect(Rect2(Vector2.ZERO, size), Color(LOOK["void"], dk * 0.7))
	for i in 24:
		ring.append(c + Vector2.from_angle(i * TAU / 24.0) * Vector2(size.x * 0.36, size.y * 0.36) * (1.0 - 0.3 * k))
	for i in 24:
		var a := ring[i]
		var e := ring[(i + 1) % 24]
		var a2 := c + (a - c).normalized() * far * 1.3
		var e2 := c + (e - c).normalized() * far * 1.3
		b.pts.append_array(PackedVector2Array([a, e, e2, a, e2, a2]))
		var cl := Color(LOOK["void"], 0.0)
		var cd := Color(LOOK["void"], dk * 0.85)
		b.cols.append_array(PackedColorArray([cl, cl, cd, cl, cd, cd]))
	# Streaks of the tower's colour.
	var speed := 1.0 - pow(1.0 - u, 2.0)  # (fast, then easing as you arrive)
	for st in _streaks:
		var f := fposmod(float(st[1]) + speed * 1.6 * float(trip_dir), 1.0)
		var r0 := lerpf(0.12, 1.15, f * f) * far
		var len := (30.0 + 150.0 * f) * (0.6 + 0.6 * k)
		var d := Vector2.from_angle(st[0])
		var a := c + d * r0
		var e := c + d * (r0 + len)
		var al := k * smoothstep(0.0, 0.25, f) * 0.75
		b.line(a, e, Color(trip_col.lightened(0.35 * f), al), float(st[2]) * (0.8 + 1.6 * f))
	# The arrival: a ring of its colour (opening going in, closing coming back).
	var ra := float(RULES["ring_at"])
	if u >= ra - 0.15:
		var v := clampf((u - (ra - 0.15)) / (1.0 - ra + 0.15), 0.0, 1.0)
		var rr := lerpf(40.0, far * 0.7, v) if trip_dir > 0 else lerpf(far * 0.7, 40.0, v)
		b.arc(c, rr, 0.0, TAU, 48, Color(trip_col.lightened(0.4), 0.5 * (1.0 - v)), 3.0)
	b.flush(trip_node)
