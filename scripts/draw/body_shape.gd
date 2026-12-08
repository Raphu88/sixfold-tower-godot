extends RefCounted
## Shapes of the body and the hood that both appearance.gd (the climber's
## body and clothes) and gear_look.gd (worn gear over them) draw by: a
## feminine body's bust and a masculine body's flatter, broader chest, on the
## front figure and in the tower, and the hood's outline on the front figure.
## Kept modest: a soft, readable form under the clothes, lit like everything
## else (top-left), never more.

const Palette := preload("res://scripts/draw/palette.gd")

## How full the bust is by the build's chest (appearance.gd BUILDS torso_r):
## a little smaller on a slight build, a little fuller on a heavy one.
const BUST_MIN := 0.84
const BUST_MAX := 1.22


static func bust_k(torso_r: float) -> float:
	return lerpf(BUST_MIN, BUST_MAX, clampf((torso_r - 7.3) / (10.4 - 7.3), 0.0, 1.0))


## The front figure (frame about 290 tall, centred on the waist): where each
## side of the bust sits and how big it is (`k` from bust_k, `wx` the build's width).
static func front_bust_at(wx: float, k: float) -> Array:
	var rad := Vector2(7.6, 6.4) * k * (0.92 + 0.08 * wx)
	var out: Array = []
	for sg in [-1.0, 1.0]:
		out.append({"c": Vector2(sg * (8.4 + 2.2 * (k - 1.0)) * wx, -45.8 + 2.0 * (k - 1.0)), "r": rad, "sg": sg})
	return out


## A feminine body's bust on the front figure, over whatever covers the chest
## (the tunic, a vest's shirt, a tabard, or armour: `strength` softer on
## stiff armour): shading only, so it takes the colour of what's worn. The
## light from the top-left: lit above and to the left, a soft shadow under
## each side and in the valley between, the right side a little darker.
static func front_bust(b, lk: Dictionary, strength := 1.0) -> void:
	var k: float = lk.get("bust", 0.0)
	if k <= 0.0:
		return
	var wx: float = lk.get("wx", 1.0)
	var s := strength
	for side in front_bust_at(wx, k):
		var c: Vector2 = side["c"]
		var r: Vector2 = side["r"]
		var sg: float = side["sg"]
		# The form: a soft lit dome, its far side turning away.
		b.soft(c + Vector2(-r.x * 0.28, -r.y * 0.3), r * Vector2(0.8, 0.62), Color(1, 1, 1, 0.13 * s))
		if sg > 0.0:
			b.soft(c + Vector2(r.x * 0.55, r.y * 0.1), r * Vector2(0.6, 0.8), Color(0, 0, 0, 0.1 * s))
		# Underneath: a crescent of shadow where it turns under, and its edge.
		var under := PackedVector2Array()
		for i in 13:
			var a := lerpf(0.12, PI - 0.12, float(i) / 12.0)
			under.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		for i in 13:
			var a := lerpf(PI - 0.3, 0.3, float(i) / 12.0)
			under.append(c + Vector2(0, -r.y * 0.28) + Vector2(cos(a) * r.x * 0.92, sin(a) * r.y * 0.92))
		b.polygon(under, Color(0, 0, 0, 0.21 * s))
		var edge := PackedVector2Array()
		for i in 11:
			var a := lerpf(0.3, PI - 0.25, float(i) / 10.0)
			edge.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		b.path(edge, Color(0, 0, 0, 0.32 * s), 1.1)
		# Its outer side: a faint fold where the cloth turns toward the arm.
		var flank := PackedVector2Array()
		for i in 5:
			var a := lerpf(PI * 0.62, PI * 1.05, float(i) / 4.0)
			flank.append(c + Vector2(cos(a) * r.x * sg * -1.0, sin(a) * r.y))
		b.path(flank, Color(0, 0, 0, 0.1 * s), 1.0)
	# The soft valley between, and the cloth's shadow falling below the bust.
	var y: float = front_bust_at(wx, k)[0]["c"].y
	b.soft(Vector2(0.6, y + 1.0), Vector2(2.4, 6.0 * k), Color(0, 0, 0, 0.14 * s))
	b.soft(Vector2(1.5, y + 9.5 * k), Vector2(15.0 * wx * k, 3.6), Color(0, 0, 0, 0.1 * s))


## A masculine body's chest on the front figure: flatter and broader, a
## shallow line under the chest muscles and their lit tops (shading only).
static func front_chest(b, lk: Dictionary, strength := 1.0) -> void:
	if String(lk.get("body", "")) != "masculine":
		return
	var wx: float = lk.get("wx", 1.0)
	var s := strength
	for sg in [-1.0, 1.0]:  # nearly straight: a broad, flat chest
		b.path(PackedVector2Array([Vector2(sg * 2.5, -46.0), Vector2(sg * 11.0 * wx, -46.6), Vector2(sg * 17.0 * wx, -49.5)]), Color(0, 0, 0, 0.09 * s), 1.0)
		b.soft(Vector2(sg * 10.0 * wx - 2.0, -56.0), Vector2(9.0 * wx, 5.0), Color(1, 1, 1, (0.08 if sg < 0.0 else 0.03) * s))
	b.path(PackedVector2Array([Vector2(0.5, -64.0), Vector2(0.5, -48.0)]), Color(0, 0, 0, 0.07 * s), 1.0)  # (the breastbone)


## A feminine body's bust in the tower, seen from above: two soft rounded
## forms at the front of the chest (`c` its middle, `r` its radius, `f`
## forward, `sd` to the side), in `col` (the clothes, or armour over them),
## standing a little proud of the chest so they read past the head.
static func tower_bust(b, c: Vector2, r: float, f: Vector2, sd: Vector2, light: Vector2, lk: Dictionary, col: Color) -> void:
	var k: float = lk.get("bust", 0.0)
	if k <= 0.0:
		return
	var rr := 2.3 * k
	var spots: Array = []
	for sg in [-1.0, 1.0]:
		spots.append(c + f * (r - 1.45 + 0.3 * (k - 1.0)) + sd * (sg * 2.55 * k))
	# One soft shape (the two sides merged, so it reads as one form, not two
	# things), outlined thinly; each side lit like a ball; the valley between.
	var shape: PackedVector2Array = Geometry2D.merge_polygons(_circle(spots[0], rr), _circle(spots[1], rr))[0]
	b.path(shape, Color(Palette.OUTLINE, 0.9), 1.6, true)
	b.polygon(shape, col.darkened(0.2))
	var lt := light.normalized()
	for p in spots:
		b.disc(p, rr * 0.96, col)
		b.dot(p + lt * rr * 0.4, rr * 0.34, Color(col.lightened(0.38), 0.4))
	b.line(c + f * (r - 1.8), c + f * (r + 0.6), Color(Palette.OUTLINE, 0.45), 0.6)


static func _circle(at: Vector2, r: float, n := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(at + Vector2.from_angle(TAU * i / n) * r)
	return out


## The hood up on the front figure: its outline, from the soft peak round
## the crown and down, draping onto the shoulders, to the cowl under the chin
## (gear_look.gd traces a worn hood's edge along it).
static var HOOD := smooth(_p([
	0, -138.5, 6, -137.2, 12, -133, 18.5, -126, 23.5, -116, 25.5, -105, 25.8, -95, 27.5, -87, 32, -80, 38.5, -74.5,
	36, -70, 27, -68.5, 19, -66, 10, -63, 0, -61.5, -10, -63, -19, -66, -27, -68.5, -36, -70, -38.5, -74.5,
	-32, -80, -27.5, -87, -25.8, -95, -25.5, -105, -23.5, -116, -18.5, -126, -12, -133, -6, -137.2,
]), true, 3)

## The hood's face opening, a soft arch narrower than the face, so the
## hood's sides fall over the cheeks.
static var HOOD_OPENING := smooth(_p([
	0, -124.5, 6.5, -123, 11, -119, 13.6, -112, 14.0, -104, 13.2, -96.5, 11.2, -90.5, 7.6, -86, 3.4, -83.4, 0, -82.8,
	-3.4, -83.4, -7.6, -86, -11.2, -90.5, -13.2, -96.5, -14.0, -104, -13.6, -112, -11, -119, -6.5, -123,
]), true, 3)


## A closed (or open) path made smooth through its points (Catmull-Rom),
## `steps` points between each pair.
static func smooth(pts: PackedVector2Array, closed := true, steps := 3) -> PackedVector2Array:
	var n := pts.size()
	if n < 3:
		return pts
	var out := PackedVector2Array()
	var last := n if closed else n - 1
	for i in last:
		var p0: Vector2 = pts[(i - 1 + n) % n] if closed or i > 0 else pts[0]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p3: Vector2 = pts[(i + 2) % n] if closed or i + 2 < n else pts[n - 1]
		for s in steps:
			var t := float(s) / steps
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	if not closed:
		out.append(pts[n - 1])
	return out


static func _p(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		out.append(Vector2(pts[i], pts[i + 1]))
	return out
