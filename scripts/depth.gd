extends RefCounted
## THE TILTED TOP-DOWN LOOK (the owner's choice, from the mockup in
## tools/mockups/depth_pass.gd): the walls of a floor of rooms stand tall,
## lit from the top-left like everything else. Only the drawing changes:
## the walls block exactly where they always did (main.gd solid tiles).
##
##   * Every wall tile is a block HEIGHT tall: its top (cap) is drawn that
##     far up the screen, lit stone with capstones; where floor lies south of
##     it, its south face shows below the cap, courses of brick in the
##     tower's stone, lit under the cap's lip and darker toward its foot.
##   * A wall with walkable floor just NORTH of it would hide that floor (its
##     cap lands on it), so it is cut down to CUT: the room's south walls and
##     thin walls stand low, and you see into every room and corridor. Those
##     low caps are drawn over everyone (room.gd "tops", z TOPS_Z): a monster
##     walking along a south wall passes behind it. Where the climber or a
##     monster stands behind one, the cap fades around them (TOPS_SHADER, up
##     to HOLES at once), so nobody is ever hidden in a way that hurts play.
##   * Door posts stand POST taller than the walls, squared pillars; a stone
##     lintel spans every doorway in an east-west wall, at the posts' tops.
##   * On the floor: each wall's long soft shadow falls away from the light
##     (down and to the right), the floor darkens along every wall's foot and
##     most in the corners (ambient occlusion). Lighting Low leaves the
##     shadows out (the plain look, at the old cost).
##
## All of it is drawn ONCE per floor into room.gd's squares (Draw.Chunked):
## nothing here runs per frame except room.gd moving the fade holes (a few
## numbers sent to the tops' shader).
##
## A tower that paints its own walls (tower_floor.gd paint_layout: the
## Firebird's abyss, the Chimera's grown caves) may still call floor_shade()
## for the shadows; a tower whose rock is partly open sky (the Gryphon's air
## beyond its halls, tower_floor.gd sky_tiles) has its caps over the sky drawn
## with the tops, so the sky never covers them.

const Palette := preload("res://scripts/palette.gd")
const Shade := preload("res://scripts/shade.gd")

const TILE := 40.0
## How tall a wall stands (world px): its top is drawn this far up the screen.
const HEIGHT := 40.0
## A wall with walkable floor just north of it stands only this tall.
const CUT := 16.0
## Door posts stand this much taller than the walls beside them.
const POST := 4.0
## The colour of the shadows on the floor.
const SHADOW := Color(0.02, 0.0, 0.03)
## The tops' layer (over every creature at z 0, under the effects at 10).
const TOPS_Z := 5
## Most fade holes in the tops at once (the climber and the nearest foes).
const HOLES := 8
## What's left of a low wall's top over someone standing behind it.
const SEE := 0.28

const TOPS_SHADER := """
shader_type canvas_item;
uniform vec4 holes[8];  // x, y (world), radius, unused
uniform int count = 0;
uniform float see = 0.28;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float k = 1.0;
	for (int i = 0; i < 8; i++) {
		if (i >= count) {
			break;
		}
		vec4 h = holes[i];
		float d = length((world - h.xy) * vec2(1.0, 1.2));
		k = min(k, mix(see, 1.0, smoothstep(h.z * 0.55, h.z, d)));
	}
	COLOR.a *= k;
}
"""

static var _tops_shader: Shader


static func tops_material() -> ShaderMaterial:
	if _tops_shader == null:
		_tops_shader = Shader.new()
		_tops_shader.code = TOPS_SHADER
	var m := ShaderMaterial.new()
	m.shader = _tops_shader
	m.set_shader_parameter("see", SEE)
	return m


# --- the grid ------------------------------------------------------------------

## The room view's walls as the look sees them (room.gd's paint map: every
## doorway is floor; low cover is floor here, drawn by room.gd itself).
class Walls:
	var grid := Vector2i.ZERO
	var s := PackedByteArray()
	var blocks := {}
	var sky := {}  # Vector2i -> true: rock drawn as open sky by the tower (no wall drawn there)
	var origin := Vector2.ZERO

	func _init(rv, sky_tiles := {}) -> void:
		grid = rv.grid
		s = rv.paint_solid
		blocks = rv.block_tiles
		sky = sky_tiles
		origin = rv.room.position

	## A wall (rock) here: beyond the grid too.
	func wall(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= grid.x or y >= grid.y:
			return true
		if blocks.has(Vector2i(x, y)):
			return false
		return s[y * grid.x + x] != 0

	## Walkable floor here (low cover counts: it stands on the floor).
	func open(x: int, y: int) -> bool:
		return not wall(x, y)

	## How tall the wall here is drawn: cut down when floor lies just north.
	func lift(x: int, y: int) -> float:
		return CUT if open(x, y - 1) else HEIGHT

	func tile(x: int, y: int) -> Rect2:
		return Rect2(origin + Vector2(x, y) * TILE, Vector2(TILE, TILE))

	func edge(x: int, y: int) -> bool:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if (dx != 0 or dy != 0) and open(x + dx, y + dy):
					return true
		return false


static func _hash(x: int, y: int, salt := 0) -> float:
	var h := (x * 374761393 + y * 668265263 + salt * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 1000) / 1000.0


# --- on the floor: long shadows and ambient occlusion ---------------------------

## The walls' long soft shadows on the floor, falling away from the top-left
## light, and the floor darkening along every wall's foot, corners darkest.
## `b` is a Draw.Chunked (drawn once with the floor).
static func floor_shade(b, w: Walls) -> void:
	if not Shade.on:
		return
	var sh := SHADOW
	for y in w.grid.y:
		for x in w.grid.x:
			if w.wall(x, y) or w.blocks.has(Vector2i(x, y)):
				continue
			var t := w.tile(x, y)
			var n := w.wall(x, y - 1)
			var we := w.wall(x - 1, y)
			var e := w.wall(x + 1, y)
			var s := w.wall(x, y + 1)
			# A north wall's shadow on the floor at its foot: as long as the wall is tall.
			if n:
				var k := w.lift(x, y - 1) / HEIGHT
				b.fade_rect(Rect2(t.position, Vector2(TILE, 30.0 * k)), Color(sh, 0.5), Vector2.UP)
				b.fade_rect(Rect2(t.position, Vector2(TILE, 7.0)), Color(sh, 0.4), Vector2.UP)
			# A west wall throws its shadow to the right, across the floor.
			if we:
				var k := w.lift(x - 1, y) / HEIGHT
				b.fade_rect(Rect2(t.position, Vector2(30.0 * k, TILE)), Color(sh, 0.42), Vector2.LEFT)
				b.fade_rect(Rect2(t.position, Vector2(6.0, TILE)), Color(sh, 0.36), Vector2.LEFT)
			# The east and south feet: a thin crease of occlusion only.
			if e:
				b.fade_rect(Rect2(Vector2(t.end.x - 10.0, t.position.y), Vector2(10.0, TILE)), Color(sh, 0.32), Vector2.RIGHT)
			if s:
				b.fade_rect(Rect2(Vector2(t.position.x, t.end.y - 8.0), Vector2(TILE, 8.0)), Color(sh, 0.28), Vector2.DOWN)
			# Inner corners gather the most shadow.
			if n and we:
				b.part_at(t.position).soft(t.position, Vector2(30, 26), Color(sh, 0.42))
			elif w.wall(x - 1, y - 1) and not n and not we:
				b.part_at(t.position).soft(t.position, Vector2(14, 12), Color(sh, 0.3))  # (a wall's corner just off this tile)
			if n and e:
				b.part_at(Vector2(t.end.x - 1.0, t.position.y)).soft(Vector2(t.end.x, t.position.y), Vector2(20, 20), Color(sh, 0.32))
			if s and we:
				b.part_at(Vector2(t.position.x, t.end.y - 1.0)).soft(Vector2(t.position.x, t.end.y), Vector2(16, 14), Color(sh, 0.26))


# --- the walls -----------------------------------------------------------------

## Every wall tile raised to a block: `low` gets the faces and the tall tops
## (under everyone), `high` the cut-down tops over walkable floor and the
## tops over the tower's sky (over everyone). Both are Draw.Chunked.
static func walls(low, high, w: Walls) -> void:
	var face_col := Palette.WALL_FACE.lightened(0.1)
	var top := Palette.WALL_TOP.lightened(0.06)
	var rock := Palette.VOID.lerp(Palette.WALL_TOP, 0.24)
	# The rock itself, everywhere a wall stands (the tops and faces go over it).
	for y in w.grid.y:
		var run := -1
		for x in w.grid.x + 1:
			var on := x < w.grid.x and w.wall(x, y) and not w.sky.has(Vector2i(x, y))
			if on and run < 0:
				run = x
			elif not on and run >= 0:
				low.rect(Rect2(w.origin + Vector2(run, y) * TILE, Vector2((x - run) * TILE, TILE)), rock)
				run = -1
	# Back to front (row by row, top to bottom): what stands nearer the
	# viewer is drawn over what stands behind it.
	for y in w.grid.y:
		for x in w.grid.x:
			if not w.wall(x, y) or w.sky.has(Vector2i(x, y)) or not w.edge(x, y):
				continue
			var t := w.tile(x, y)
			var h := w.lift(x, y)
			var open_s := w.open(x, y + 1)
			var open_n := w.open(x, y - 1)
			var open_w := w.open(x - 1, y)
			var open_e := w.open(x + 1, y)
			if open_s:
				_face(low, Rect2(Vector2(t.position.x, t.end.y - h), Vector2(TILE, h)), face_col, x, y, open_w, open_e)
			var cap := Rect2(t.position - Vector2(0, h), t.size)
			var dst = high if (h < HEIGHT or w.sky.has(Vector2i(x, y - 1))) else low
			_cap(dst, cap, top, x, y, open_n, open_w, open_e, open_s)


## A wall's top: lit stone, brighter toward the top-left, its edges catching
## the light where they face open floor.
static func _cap(b, cap: Rect2, top: Color, x: int, y: int, open_n: bool, open_w: bool, open_e: bool, open_s: bool) -> void:
	var p = b.part_at(cap.position + cap.size * 0.5)
	p.rect(cap, top.darkened(0.25))
	p.box(cap.grow(-1.5), top.lightened(0.05 + _hash(x, y) * 0.06), Shade.SLAB)
	if open_n:
		p.rect(Rect2(cap.position, Vector2(TILE, 2.0)), Palette.WALL_EDGE.lightened(0.3))
	if open_w:
		p.rect(Rect2(cap.position, Vector2(2.0, TILE)), Palette.WALL_EDGE.lightened(0.22))
	if open_e:
		p.rect(Rect2(Vector2(cap.end.x - 2.5, cap.position.y), Vector2(2.5, TILE)), Palette.OUTLINE)
	if open_s:
		p.rect(Rect2(Vector2(cap.position.x, cap.end.y - 2.0), Vector2(TILE, 2.0)), Palette.WALL_EDGE.lightened(0.45))  # (the top's lit front edge)
	elif not open_n:
		p.rect(Rect2(Vector2(cap.position.x, cap.end.y - 1.5), Vector2(TILE, 1.5)), Color(0, 0, 0, 0.35))


## A wall's south face: brick courses, lit under the top's lip and darker
## toward its foot, the ends edged where the wall turns a corner.
static func _face(b, f: Rect2, col: Color, x: int, y: int, open_w: bool, open_e: bool) -> void:
	var p = b.part_at(f.position + f.size * 0.5)
	p.rect(f, col.darkened(0.55))  # (the mortar)
	var rows := maxi(1, int(round(f.size.y / 10.0)))
	var rh := f.size.y / rows
	for row in rows:
		var k := float(row) / maxf(1.0, float(rows - 1))
		var base := col.lightened(0.12).lerp(col.darkened(0.4), k)
		var off := 10.0 if (row + y) % 2 == 1 else 0.0
		var bx := f.position.x - off
		var i := 0
		while bx < f.end.x:
			var br := Rect2(Vector2(bx, f.position.y + row * rh), Vector2(20.0, rh)).intersection(f).grow(-0.9)
			if br.size.x > 1.5 and br.size.y > 0.5:
				var c := base.lightened(_hash(x * 7 + i, y * 5 + row, 3) * 0.1)
				p.grad_rect(br, c.lightened(0.07), c.darkened(0.1))
				p.rect(Rect2(br.position, Vector2(br.size.x, 1.0)), c.lightened(0.16))  # (each brick's lit upper edge)
			bx += 20.0
			i += 1
	p.grad_rect(Rect2(f.position, Vector2(f.size.x, minf(7.0, f.size.y * 0.4))), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0))  # (under the top's lip)
	var foot := minf(14.0, f.size.y * 0.5)
	p.grad_rect(Rect2(Vector2(f.position.x, f.end.y - foot), Vector2(f.size.x, foot)), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.42))  # (the foot, in its own shadow)
	if open_w:
		p.rect(Rect2(f.position, Vector2(2.0, f.size.y)), col.lightened(0.22))
	if open_e:
		p.grad_rect(Rect2(Vector2(f.end.x - 6.0, f.position.y), Vector2(6.0, f.size.y)), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45), false)


## A door post: a squared pillar standing POST taller than the wall it's in
## (its top with the tops when the wall there is cut down).
static func post(low, high, w: Walls, t: Rect2) -> void:
	var gx := int(roundf((t.position.x - w.origin.x) / TILE))
	var gy := int(roundf((t.position.y - w.origin.y) / TILE))
	var h := w.lift(gx, gy) + POST
	var face_col := Palette.WALL_FACE.lightened(0.14)
	var top := Palette.WALL_TOP.lightened(0.06)
	var pr := t.grow(3.0)
	var fr := Rect2(Vector2(pr.position.x, pr.end.y - h), Vector2(pr.size.x, h))
	var fp = low.part_at(fr.get_center())
	fp.contact(Vector2(pr.get_center().x + 6.0, pr.end.y + 3.0), pr.size.x * 0.5, 0.35, 0.3)
	fp.rect(fr.grow(1.5), Palette.OUTLINE)
	_face(low, fr, face_col, gx, gy, true, true)
	var capr := Rect2(pr.position - Vector2(0, h), pr.size)
	var dst = high if h < HEIGHT else low
	var p = dst.part_at(capr.get_center())
	p.rect(capr.grow(1.5), Palette.OUTLINE)
	p.box(capr, top.lightened(0.2), Shade.SLAB)
	p.box(capr.grow(-5.0), top.lightened(0.12), Shade.SLAB)
	p.rect(Rect2(capr.position, Vector2(capr.size.x, 2.0)), Palette.WALL_EDGE.lightened(0.45))
	p.rect(Rect2(Vector2(capr.position.x, capr.end.y - 1.5), Vector2(capr.size.x, 2.0)), Palette.WALL_EDGE.lightened(0.5))


## A stone lintel over every doorway in an east-west wall, at the posts'
## tops (with the tops: what walks through passes under it). The doorways
## are the gaps between two posts in a row (`posts`: their tiles, Rect2)
## and every doorway tile with rock to its west and east (`door_tiles`).
static func lintels(high, w: Walls, door_tiles: Dictionary, posts: Array) -> void:
	var post_at := {}
	for r in posts:
		var pr: Rect2 = r
		post_at[Vector2i(int(roundf((pr.position.x - w.origin.x) / TILE)), int(roundf((pr.position.y - w.origin.y) / TILE)))] = true
	var spans: Array = []  # [x0, x1, y]
	var done := {}
	for pt in post_at:
		var x := int(pt.x) + 1
		while x <= int(pt.x) + 4 and w.open(x, pt.y) and not post_at.has(Vector2i(x, pt.y)):
			x += 1
		if x > int(pt.x) + 1 and (post_at.has(Vector2i(x, pt.y)) or (door_tiles.has(Vector2i(x - 1, pt.y)) and w.wall(x, pt.y))):
			spans.append([int(pt.x) + 1, x - 1, int(pt.y)])
			for xx in range(int(pt.x) + 1, x):
				done[Vector2i(xx, pt.y)] = true
	for d in door_tiles:
		var dt: Vector2i = d
		if done.has(dt) or not w.open(dt.x, dt.y):
			continue
		var x0 := dt.x
		var x1 := dt.x
		while door_tiles.has(Vector2i(x0 - 1, dt.y)) and w.open(x0 - 1, dt.y):
			x0 -= 1
		while door_tiles.has(Vector2i(x1 + 1, dt.y)) and w.open(x1 + 1, dt.y):
			x1 += 1
		for xx in range(x0, x1 + 1):
			done[Vector2i(xx, dt.y)] = true
		if w.wall(x0 - 1, dt.y) and w.wall(x1 + 1, dt.y):
			spans.append([x0, x1, dt.y])
	for sp in spans:
		var x0: int = sp[0]
		var x1: int = sp[1]
		var y: int = sp[2]
		# (the walls the doorway goes through: open floor on both sides of it, north and south)
		if not (w.open(x0, y - 1) or w.open(x0, y + 1)):
			continue
		var h := minf(w.lift(x0 - 1, y), w.lift(x1 + 1, y)) + POST
		var a := w.tile(x0, y)
		var span := Rect2(Vector2(a.position.x - 3.0, a.end.y - h - 10.0), Vector2((x1 - x0 + 1) * TILE + 6.0, 10.0))
		var p = high.part_at(span.get_center())
		p.rect(span.grow(1.5), Palette.OUTLINE)
		p.box(span, Palette.WALL_TOP.lightened(0.14), Shade.SLAB)
		p.rect(Rect2(span.position, Vector2(span.size.x, 1.5)), Palette.WALL_EDGE.lightened(0.4))
		var fc := Rect2(Vector2(span.position.x, span.end.y), Vector2(span.size.x, 6.0))
		p.rect(fc.grow(1.0), Palette.OUTLINE)
		p.grad_rect(fc, Palette.WALL_FACE.lightened(0.08), Palette.WALL_FACE.darkened(0.3))
		p.grad_rect(Rect2(Vector2(fc.position.x, fc.end.y), Vector2(fc.size.x, 6.0)), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.0))


## Where a torch hangs on a room's north wall at `x` (world), above floor
## starting at world row `floor_y`: on the face, a little above the middle
## of a tall wall (low on a cut-down one). Returns [pos, below].
static func torch_spot(w: Walls, x: float, floor_y: float) -> Array:
	var gx := int(floor((x - w.origin.x) / TILE))
	var gy := int(roundf((floor_y - w.origin.y) / TILE)) - 1
	var h := HEIGHT if w.grid == Vector2i.ZERO else w.lift(gx, gy)
	var up := h * 0.55
	return [Vector2(x, floor_y - up), up + 22.0]
