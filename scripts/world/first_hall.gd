extends Node2D
## FLOOR 1'S HALL: the first room of every climb stays one big open room (no
## doors, side rooms, cache or traps; its four weak monsters in their usual
## spots: floors.gd first_floor), but it's shaped and dressed in its tower's
## style so it's worth looking at:
##   the shape    its four corners cut off on the diagonal, a pier jutting
##                from the middle of each side wall (an alcove above and
##                below it), a raised dais with steps under the stair, and a
##                breach in the north wall (the sky through it, its rubble
##                heaped below)
##   cover        the rubble heap and two low pieces in the tower's style (a
##                wind-worn column, a barnacled rock, an anvil, a statue,
##                burnt timbers, a root stump): round, like pillars, so
##                monsters slide round them, well clear of the stair, the
##                monsters' spots and the start
##   features     drawn in the tower's style, harmless, never in the way:
##                Gryphon banners in the wind, feathers and a stone perch;
##                Kraken shallow pools (real water: it slows) with kelp and
##                fish, shells and weed on the wall; Wyvern forge braziers,
##                chains and soot; Manticore sand drifts, half-buried urns;
##                Firebird ember pits ringed with stones, scorch marks;
##                Chimera roots creeping from the corners, thorns and moss
##   light        soft accents (braziers, pits, pools, the breach's sky)
##   life         a harmless touch in each: birds overhead, fish in the
##                pools, sparks, a sand trickle, embers, fireflies
## The corners and piers are walls (main.gd is_solid / wall_at ask solid_at:
## shots stop there, nothing is placed there); the cover is round pillars
## (main.gd pillars, with a "look" so this draws them, not room.gd).
## floor_builder.gd makes it on floor 1 (_setup_hall) and frees it on any other floor.
## The first climb's hall is always the same (LAYOUTS[0], as approved). From the second climb on, each climb picks one of six
## (VARIANTS): three layouts of the monsters' spots and the two low pieces of
## cover, each as drawn or mirrored left to right (the breach, the features,
## the lights, the pools and the start mirrored with it; the stair and its
## dais stay in the middle). floors.gd first_floor asks variant().
## Every number and position is here (HALL, STYLES), relative to the open
## room's top-left corner.

const Palette := preload("res://scripts/draw/palette.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Essence := preload("res://scripts/growth/essence.gd")

## The hall's shape and cover (positions from the room's top-left; the open
## room is 1120 x 530). "corner": the cut corners' legs; "face": the height
## of a cut corner's brick face (north corners) or a pier's; "pier": how far
## each side pier juts and how tall it is, centred at "at" (a share of the
## room's height); "dais": the raised floor under the stair (width, depth,
## the steps' depth); "breach": where the north wall is broken (from, to);
## "rubble": the heap under it (cover); "cover": the two low pieces and
## their radius.
static var HALL := {
	"corner": 120.0, "face": 30.0,
	"pier": {"depth": 56.0, "height": 60.0, "at": 0.5},
	"dais": {"width": 320.0, "depth": 100.0, "step": 14.0},
	"breach": {"from": 236.0, "to": 316.0},
	"rubble": {"at": Vector2(276, 56), "r": 18.0},
	"cover": [Vector2(210, 385), Vector2(930, 145)],
	"cover_r": 20.0,
	"start": Vector2(220, 265),  # where the climber starts (main.gd's floor 1 start, from the room's corner)
}

## The hall's layouts: the four monsters' spots and the two low pieces of
## cover (from the room's top-left; the rubble heap stays under the breach).
## The first is the first climb's (HALL "cover"); the cover keeps well clear
## of the stair, the start and the spots (tests/parts/first_hall.gd).
static var LAYOUTS := [
	{"spots": [Vector2(680, 265), Vector2(740, 145), Vector2(780, 385), Vector2(1000, 265)], "cover": [Vector2(210, 385), Vector2(930, 145)]},
	{"spots": [Vector2(640, 330), Vector2(780, 200), Vector2(880, 380), Vector2(960, 290)], "cover": [Vector2(380, 160), Vector2(760, 460)]},
	{"spots": [Vector2(600, 420), Vector2(700, 250), Vector2(860, 150), Vector2(940, 400)], "cover": [Vector2(250, 150), Vector2(780, 330)]},
]
## How many halls a later climb picks from: each layout as drawn, then mirrored.
const VARIANTS := 6

## Each tower's dress: its cover's look, the dais runner's colour, the sky
## through the breach (top, bottom), its features ([kind, position, size]),
## its lights ([position, reach, colour, strength]) and its life.
static var STYLES := {
	"gryphon": {
		"cover": "column", "runner": Color(0.42, 0.55, 0.78), "sky": [Color(0.32, 0.45, 0.72), Color(0.78, 0.84, 0.95)],
		"features": [["banner", Vector2(352, -40), 1.0], ["banner", Vector2(768, -40), 1.0], ["perch", Vector2(30, 172), 1.0], ["perch", Vector2(1090, 172), 1.0],
			["feathers", Vector2(40, 360), 1.0], ["feathers", Vector2(1078, 356), 1.0], ["feathers", Vector2(330, 470), 0.8], ["streaks", Vector2(780, 420), 1.0], ["streaks", Vector2(300, 250), 0.8]],
		"lights": [[Vector2(276, 30), 150.0, Color(0.75, 0.85, 1.0), 0.35], [Vector2(560, 60), 170.0, Color(0.8, 0.88, 1.0), 0.3]],
		"life": "birds",
	},
	"kraken": {
		"cover": "coral", "runner": Color(0.2, 0.5, 0.52), "sky": [Color(0.12, 0.3, 0.36), Color(0.45, 0.68, 0.7)],
		"pools": [[Vector2(96, 362), 56.0], [Vector2(1026, 180), 50.0]],
		"features": [["weed", Vector2(150, -44), 1.0], ["weed", Vector2(860, -44), 1.0], ["weed", Vector2(1010, -44), 0.8], ["shells", Vector2(36, 178), 1.0], ["shells", Vector2(1086, 356), 1.0],
			["shells", Vector2(700, 500), 0.7], ["kelp", Vector2(96, 362), 56.0], ["kelp", Vector2(1026, 180), 50.0]],
		"lights": [[Vector2(96, 362), 130.0, Color(0.4, 0.9, 0.95), 0.4], [Vector2(1026, 180), 120.0, Color(0.4, 0.9, 0.95), 0.4], [Vector2(276, 30), 130.0, Color(0.55, 0.85, 0.85), 0.3]],
		"life": "fish",
	},
	"wyvern": {
		"cover": "anvil", "runner": Color(0.55, 0.22, 0.16), "sky": [Color(0.22, 0.12, 0.1), Color(0.75, 0.42, 0.2)],
		"features": [["brazier", Vector2(34, 172), 1.0], ["brazier", Vector2(1086, 172), 1.0], ["chains", Vector2(352, -44), 1.0], ["chains", Vector2(768, -44), 1.0],
			["soot", Vector2(40, 360), 1.0], ["soot", Vector2(1080, 360), 1.0], ["soot", Vector2(820, 470), 0.8], ["slag", Vector2(330, 300), 1.0]],
		"lights": [[Vector2(34, 166), 190.0, Color(1.0, 0.55, 0.22), 0.75], [Vector2(1086, 166), 190.0, Color(1.0, 0.55, 0.22), 0.75], [Vector2(276, 30), 130.0, Color(1.0, 0.6, 0.3), 0.3]],
		"life": "sparks",
	},
	"manticore": {
		"cover": "statue", "runner": Color(0.66, 0.42, 0.2), "sky": [Color(0.5, 0.3, 0.22), Color(0.95, 0.72, 0.42)],
		"features": [["sand", Vector2(60, 470), 1.2], ["sand", Vector2(1060, 470), 1.1], ["sand", Vector2(40, 175), 0.8], ["sand", Vector2(1080, 360), 0.9], ["sand", Vector2(276, 40), 0.9],
			["urn", Vector2(34, 352), 1.0], ["urn", Vector2(1086, 178), 1.0], ["urn", Vector2(1092, 196), 0.7], ["sunbeam", Vector2(276, 80), 1.0], ["bones", Vector2(820, 470), 1.0]],
		"lights": [[Vector2(276, 30), 170.0, Color(1.0, 0.8, 0.5), 0.45], [Vector2(560, 60), 150.0, Color(1.0, 0.78, 0.5), 0.25]],
		"life": "sand",
	},
	"firebird": {
		"cover": "timbers", "runner": Color(0.62, 0.2, 0.12), "sky": [Color(0.3, 0.08, 0.06), Color(0.95, 0.45, 0.18)],
		"features": [["pit", Vector2(52, 358), 1.0], ["pit", Vector2(1068, 176), 1.0], ["scorch", Vector2(330, 470), 1.0], ["scorch", Vector2(800, 300), 0.9], ["scorch", Vector2(40, 176), 0.7],
			["ash", Vector2(1080, 360), 1.0], ["ash", Vector2(700, 505), 0.8]],
		"lights": [[Vector2(52, 358), 170.0, Color(1.0, 0.48, 0.18), 0.7], [Vector2(1068, 176), 170.0, Color(1.0, 0.48, 0.18), 0.7], [Vector2(276, 30), 130.0, Color(1.0, 0.5, 0.25), 0.3]],
		"life": "embers",
	},
	"chimera": {
		"cover": "stump", "runner": Color(0.3, 0.45, 0.24), "sky": [Color(0.16, 0.22, 0.2), Color(0.55, 0.7, 0.45)],
		"features": [["roots", Vector2(0, 0), 1.0], ["roots", Vector2(1120, 0), 1.0], ["roots", Vector2(0, 530), 1.0], ["roots", Vector2(1120, 530), 1.0],
			["thorns", Vector2(34, 172), 1.0], ["thorns", Vector2(1086, 356), 1.0], ["moss", Vector2(40, 360), 1.0], ["moss", Vector2(1080, 176), 1.0], ["moss", Vector2(760, 480), 0.8], ["flowers", Vector2(330, 300), 1.0]],
		"lights": [[Vector2(276, 30), 140.0, Color(0.7, 0.95, 0.6), 0.35], [Vector2(560, 60), 150.0, Color(0.75, 0.95, 0.65), 0.25]],
		"life": "fireflies",
	},
}

var main
var room := Rect2()
var tower := ""
var style: Dictionary = {}
var mirror := false  # this climb's hall is mirrored left to right (variant)
var walls: Array = []  # PackedVector2Array: the cut corners and piers (solid)
var bodies: Array = []
var lights: Array = []
var shell: Node2D  # the shape (tinted like the room's stone)
var decor: Node2D  # the tower's features and the cover (drawn once)
var live: Node2D  # what moves (about 30 times a second)
var _live_t := 0.0


## A hall variant (0 to VARIANTS - 1; 0 is the first climb's): its layout
## and whether it's mirrored. {layout, mirror, spots, cover, start}, all
## from the room's top-left.
static func variant(v: int, width := 1120.0) -> Dictionary:
	v = posmod(v, VARIANTS)
	var lay: Dictionary = LAYOUTS[v % LAYOUTS.size()]
	var mirror := v >= LAYOUTS.size()
	var spots: Array = []
	for p in lay["spots"]:
		spots.append(_mirrored(Vector2(p), mirror, width))
	var cover: Array = []
	for p in lay["cover"]:
		cover.append(_mirrored(Vector2(p), mirror, width))
	return {"layout": v % LAYOUTS.size(), "mirror": mirror, "spots": spots, "cover": cover, "start": _mirrored(Vector2(HALL["start"]), mirror, width)}


## The hall's plan (floors.gd first_floor): its cover, as pillars with a
## look, and the Kraken's pools. `tid` is the tower's id, `v` the variant.
static func plan_for(room_rect: Rect2, tid: String, v := 0) -> Dictionary:
	var st: Dictionary = STYLES.get(tid, STYLES["gryphon"])
	var o := room_rect.position
	var va := variant(v, room_rect.size.x)
	var mirror: bool = va["mirror"]
	var cover: Array = []
	var rb: Dictionary = HALL["rubble"]
	cover.append({"pos": o + _mirrored(Vector2(rb["at"]), mirror, room_rect.size.x), "r": float(rb["r"]), "look": "rubble"})
	for p in va["cover"]:
		cover.append({"pos": o + Vector2(p), "r": float(HALL["cover_r"]), "look": String(st["cover"])})
	var pools: Array = []
	for pl in st.get("pools", []):
		pools.append({"pos": o + _mirrored(Vector2(pl[0]), mirror, room_rect.size.x), "r": float(pl[1])})
	return {"tower": tid if STYLES.has(tid) else "gryphon", "pillars": cover, "pools": pools, "variant": posmod(v, VARIANTS), "mirror": mirror}


## A spot from the room's top-left, mirrored left to right if `mirror`.
static func _mirrored(p: Vector2, mirror: bool, width: float) -> Vector2:
	return Vector2(width - p.x, p.y) if mirror else p


## The walls' outlines for a room (the cut corners and the piers).
static func wall_polys(r: Rect2) -> Array:
	var c := float(HALL["corner"])
	var pd: Dictionary = HALL["pier"]
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	var out: Array = [
		PackedVector2Array([Vector2(x0, y0), Vector2(x0 + c, y0), Vector2(x0, y0 + c)]),
		PackedVector2Array([Vector2(x1, y0), Vector2(x1, y0 + c), Vector2(x1 - c, y0)]),
		PackedVector2Array([Vector2(x0, y1), Vector2(x0, y1 - c), Vector2(x0 + c, y1)]),
		PackedVector2Array([Vector2(x1, y1), Vector2(x1 - c, y1), Vector2(x1, y1 - c)]),
	]
	var py := y0 + r.size.y * float(pd["at"]) - float(pd["height"]) * 0.5
	var pw := float(pd["depth"])
	var ph := float(pd["height"])
	out.append(PackedVector2Array([Vector2(x0, py), Vector2(x0 + pw, py), Vector2(x0 + pw, py + ph), Vector2(x0, py + ph)]))
	out.append(PackedVector2Array([Vector2(x1 - pw, py), Vector2(x1, py), Vector2(x1, py + ph), Vector2(x1 - pw, py + ph)]))
	return out


## The dais under the stair (drawn; walkable).
static func dais_rect(r: Rect2) -> Rect2:
	var d: Dictionary = HALL["dais"]
	return Rect2(Vector2(r.get_center().x - float(d["width"]) * 0.5, r.position.y), Vector2(float(d["width"]), float(d["depth"])))


## True inside a wall of the hall (a cut corner or a pier).
func solid_at(p: Vector2) -> bool:
	for w in walls:
		if Geometry2D.is_point_in_polygon(p, w):
			return true
	return false


func _ready() -> void:
	shell = Node2D.new()
	shell.draw.connect(_draw_shell)
	add_child(shell)
	decor = Node2D.new()
	decor.draw.connect(_draw_decor)
	add_child(decor)
	live = Node2D.new()
	live.draw.connect(_draw_live)
	add_child(live)


## Builds it for the floor (floor_builder.gd _setup_hall): the walls' bodies, the
## lights, the drawings.
func setup(r: Rect2, info: Dictionary) -> void:
	room = r
	tower = String(info.get("tower", "gryphon"))
	mirror = bool(info.get("mirror", false))
	style = STYLES.get(tower, STYLES["gryphon"])
	walls = wall_polys(r)
	for w in walls:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var poly := ConvexPolygonShape2D.new()
		poly.points = w
		shape.shape = poly
		body.add_child(shape)
		add_child(body)
		bodies.append(body)
	if main != null and main.lighting != null:
		for l in style.get("lights", []):
			lights.append(main.lighting.add_light(_at(Vector2(l[0])), float(l[1]), Color(l[2]), float(l[3]), 0.1))
	shell.queue_redraw()
	decor.queue_redraw()
	live.queue_redraw()


## Leaving floor 1: its lights go (the bodies go with the node).
func clear() -> void:
	if main != null and main.lighting != null and is_instance_valid(main.lighting):
		for id in lights:
			main.lighting.remove_light(id)
	lights.clear()


func _process(delta: float) -> void:
	if shell != null and get_parent() != null:
		shell.self_modulate = get_parent().self_modulate  # (the tower's stone colour, like the room's squares)
	_live_t -= delta
	if _live_t <= 0.0:
		_live_t = 1.0 / 30.0
		live.queue_redraw()


func _o() -> Vector2:
	return room.position


## A spot of the hall's data (from the room's top-left) in the world, mirrored if this hall is.
func _at(p: Vector2) -> Vector2:
	return room.position + _mirrored(p, mirror, room.size.x)


## The breach's ends along the north wall (from the room's left edge), mirrored if this hall is.
func _breach() -> Vector2:
	var br: Dictionary = HALL["breach"]
	if mirror:
		return Vector2(room.size.x - float(br["to"]), room.size.x - float(br["from"]))
	return Vector2(float(br["from"]), float(br["to"]))


func _hash(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453, 1.0)


# --- the shape -----------------------------------------------------------------------

func _draw_shell() -> void:
	if room.size == Vector2.ZERO:
		return
	var b := Draw.Batch.new()
	var o := _o()
	var r := room
	var c := float(HALL["corner"])
	var f := float(HALL["face"])
	# The dais: a raised slab of pale flagstones, two steps down to the floor
	# on its three open sides, a runner in the tower's colour up its middle.
	var d := dais_rect(r)
	var step := float(HALL["dais"]["step"])
	var low := Rect2(d.position - Vector2(step, 0), d.size + Vector2(step * 2.0, step))
	b.contact(Vector2(d.get_center().x, low.end.y), d.size.x * 0.5, 0.28, 0.12)
	b.box(low, Palette.FLOOR_LIGHT.lightened(0.04))
	b.rect(Rect2(low.position.x, low.end.y - 4.0, low.size.x, 4.0), Palette.FLOOR_GAP)
	b.box(d, Palette.FLOOR_LIGHT.lightened(0.12))
	b.rect(Rect2(d.position.x, d.end.y - 5.0, d.size.x, 5.0), Palette.FLOOR.darkened(0.25))
	b.line(Vector2(d.position.x, d.position.y), Vector2(d.position.x, d.end.y - 5.0), Palette.FLOOR_LIGHT.lightened(0.3), 1.5)
	b.line(Vector2(low.position.x, low.position.y), Vector2(low.position.x, low.end.y - 4.0), Palette.FLOOR_LIGHT.lightened(0.2), 1.0)
	for i in 6:
		var x := d.position.x + d.size.x * (float(i) + 1.0) / 7.0
		b.line(Vector2(x, d.position.y), Vector2(x, d.end.y - 5.0), Color(Palette.FLOOR_GAP, 0.6), 1.0)
	b.line(Vector2(d.position.x, d.position.y + 48.0), Vector2(d.end.x, d.position.y + 48.0), Color(Palette.FLOOR_GAP, 0.6), 1.0)
	# The cut corners: dark stone tops like the walls between rooms (room.gd
	# _draw_layout); the north ones stand up toward the viewer and show a
	# brick face; a shadow falls on the floor at their foot.
	var top_col := Palette.VOID.lerp(Palette.WALL_TOP, 0.3)
	for i in 4:
		var w: PackedVector2Array = walls[i] if walls.size() > i else PackedVector2Array()
		if w.is_empty():
			continue
		var corner := w[0]
		var a := w[1]
		var e := w[2]
		var inward := (a.lerp(e, 0.5) - corner).normalized()
		if i < 2:
			var up := Vector2(0, -f)
			b.polygon(PackedVector2Array([corner + up, a + up, e + up]), top_col)
			_capstones(b, corner + up, a + up, e + up)
			b.polygon(PackedVector2Array([a + up, a, e, e + up]), Palette.WALL_FACE)
			_bricks(b, a + up, e + up, a, e)
			b.line(a + up, e + up, Palette.WALL_EDGE.lightened(0.25), 3.0)
			b.line(a, e, Palette.OUTLINE, 1.5)
			_foot_shadow(b, a, e, inward, 16.0, 0.4)
		else:
			b.polygon(w, top_col)
			_capstones(b, corner, a, e)
			b.line(a, e, Palette.WALL_EDGE.lightened(0.25), 3.0)
			_foot_shadow(b, a, e, inward, 10.0, 0.25)
	# The piers: a dark stone top and a brick face toward the viewer.
	for i in range(4, walls.size()):
		var w: PackedVector2Array = walls[i]
		var foot := Rect2(w[0], w[2] - w[0])
		var face_h := minf(f, foot.size.y * 0.45)
		var top := Rect2(foot.position - Vector2(0, face_h), foot.size)
		var left := foot.position.x <= r.position.x + 1.0
		_foot_shadow(b, Vector2(foot.position.x, foot.end.y), foot.end, Vector2(0, 1), 14.0, 0.4)
		_foot_shadow(b, Vector2(foot.end.x if left else foot.position.x, foot.position.y), Vector2(foot.end.x if left else foot.position.x, foot.end.y), Vector2(1, 0) if left else Vector2(-1, 0), 9.0, 0.25)
		b.rect(Rect2(top.position, Vector2(top.size.x, top.size.y - face_h)), top_col)
		_capstones(b, top.position, Vector2(top.end.x, top.position.y), Vector2(top.position.x, top.end.y - face_h))
		var fr := Rect2(Vector2(foot.position.x, foot.end.y - face_h), Vector2(foot.size.x, face_h))
		b.rect(fr, Palette.WALL_FACE)
		_bricks(b, fr.position, Vector2(fr.end.x, fr.position.y), Vector2(fr.position.x, fr.end.y), fr.end)
		b.line(top.position, Vector2(top.end.x, top.position.y), Palette.WALL_EDGE, 2.0)
		var inner_x := top.end.x if left else top.position.x
		b.line(Vector2(inner_x, top.position.y), Vector2(inner_x, fr.position.y), Palette.WALL_EDGE, 2.0)
		b.line(Vector2(fr.position.x, fr.end.y), fr.end, Palette.OUTLINE, 1.5)
	b.flush(shell)


## Capstones on a wall's top (a triangle or a box's corner triple): a few
## paler stones with a lit top edge, so it reads as masonry, not floor.
func _capstones(b, p0: Vector2, p1: Vector2, p2: Vector2) -> void:
	var tri := PackedVector2Array([p0, p1, p2])
	for k in 9:
		var u := _hash(k, int(p0.x) + 3)
		var v := _hash(k, int(p0.y) + 5) * (1.0 - u)
		var q := p0 + (p1 - p0) * u + (p2 - p0) * v
		var sz := Vector2(14.0, 9.0)
		var rr := Rect2(q - sz * 0.5, sz)
		if Geometry2D.is_point_in_polygon(rr.position, tri) and Geometry2D.is_point_in_polygon(rr.end, tri):
			b.rect(rr, Palette.WALL_TOP.lightened(0.12 + 0.1 * _hash(k, 7)))
			b.line(rr.position, Vector2(rr.end.x, rr.position.y), Color(Palette.WALL_EDGE, 0.8), 1.0)


## Brick courses on a wall's face: its top edge t0..t1, its foot f0..f1.
func _bricks(b, t0: Vector2, t1: Vector2, f0: Vector2, f1: Vector2) -> void:
	var rows := 3
	var dark := Palette.WALL_FACE.darkened(0.3)
	for row in rows:
		var k0 := float(row) / rows
		var k1 := float(row + 1) / rows
		var a0 := t0.lerp(f0, k0)
		var a1 := t1.lerp(f1, k0)
		if row > 0:
			b.line(a0, a1, dark, 1.0)
		var n := maxi(2, int(a0.distance_to(a1) / 18.0))
		for j in n:
			var t := (float(j) + (0.5 if row % 2 == 1 else 0.0)) / n
			if t <= 0.02 or t >= 0.98:
				continue
			b.line(a0.lerp(a1, t), t0.lerp(f0, k1).lerp(t1.lerp(f1, k1), t), dark, 1.0)
	b.line(t0.lerp(f0, 0.08), t1.lerp(f1, 0.08), Color(Palette.WALL_FACE.lightened(0.2), 0.7), 1.0)


## A shadow on the floor at a wall's foot (a..b), falling `toward` the room.
func _foot_shadow(b, a: Vector2, e: Vector2, toward: Vector2, depth: float, alpha: float) -> void:
	for k in 4:
		var d := depth * (float(k) + 1.0) / 4.0
		b.polygon(PackedVector2Array([a, e, e + toward * d, a + toward * d]), Color(0, 0, 0, alpha * 0.25))


## The breach's jagged outline, from the wall's top almost to the floor.
func _breach_poly(x0: float, x1: float, top: float, floor_y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 7
	for k in n + 1:
		var t := float(k) / n
		pts.append(Vector2(lerpf(x0 + 8.0, x1 - 8.0, t), top + 2.0 + _hash(k, 9) * 6.0))
	pts.append(Vector2(x1 - 2.0, top + 18.0))
	pts.append(Vector2(x1 - 10.0, floor_y - 10.0))
	for k in range(n, -1, -1):
		var t := float(k) / n
		pts.append(Vector2(lerpf(x0 + 12.0, x1 - 12.0, t), floor_y - 8.0 - _hash(k, 11) * 7.0))
	pts.append(Vector2(x0 + 6.0, floor_y - 12.0))
	pts.append(Vector2(x0, top + 16.0))
	return pts


# --- the tower's features and the cover ---------------------------------------------------

func _draw_decor() -> void:
	if room.size == Vector2.ZERO:
		return
	var b := Draw.Batch.new()
	var o := _o()
	# The sky through the breach (flat bands, a few stars, a drift of cloud).
	var br := _breach()
	var sky: Array = style.get("sky", [Color(0.3, 0.4, 0.6), Color(0.7, 0.8, 0.9)])
	var hole := _breach_poly(o.x + br.x, o.x + br.y, o.y - 46.0, o.y)
	b.polygon(hole, Color(sky[0]).lerp(Color(sky[1]), 0.35))
	var hb := Rect2(Vector2(o.x + br.x, o.y - 46.0), Vector2(br.y - br.x, 46.0))
	b.polygon(_shrunk(hole, hb, 0.55, 8.0), Color(sky[1], 0.75))
	for k in 5:
		b.circle(hb.position + Vector2(12.0 + _hash(k, 1) * (hb.size.x - 24.0), 8.0 + _hash(k, 2) * 14.0), 1.0, Color(1, 1, 1, 0.7))
	b.soft(hb.get_center() + Vector2(-10, 4), Vector2(26, 6), Color(1, 1, 1, 0.25))
	# The broken edge: a dark rim, loose bricks jutting round it.
	b.path(hole, Palette.OUTLINE, 3.0, true)
	for k in hole.size():
		if k % 2 == 0:
			var q: Vector2 = hole[k]
			var out := (q - hb.get_center()).normalized()
			var brick := PackedVector2Array([q - out.orthogonal() * 5.0, q + out.orthogonal() * 5.0, q + out.orthogonal() * 5.0 + out * 5.0, q - out.orthogonal() * 5.0 + out * 5.0])
			b.polygon(brick, Palette.WALL_FACE.lightened(0.06 * _hash(k, 4)))
			b.path(brick, Palette.OUTLINE, 1.0, true)
	# Its rubble spilt on the floor below: chips and flat shards of brick.
	for k in 12:
		var p := o + Vector2(lerpf(br.x - 14.0, br.y + 14.0, _hash(k, 5)), 8.0 + _hash(k, 6) * 30.0)
		var s := 2.0 + _hash(k, 7) * 3.0
		var rot := _hash(k, 9) * PI
		var chip := PackedVector2Array()
		for j in 5:
			chip.append(p + Vector2.from_angle(rot + TAU * float(j) / 5.0) * s * (0.7 + 0.5 * _hash(j, k)))
		b.polygon(chip, Palette.WALL_FACE.darkened(0.1 - 0.15 * _hash(k, 8)))
		b.path(chip, Color(Palette.OUTLINE, 0.8), 1.0, true)
	# The tower's features.
	for fe in style.get("features", []):
		_feature(b, String(fe[0]), _at(Vector2(fe[1])), float(fe[2]))
	# The cover (pillars with a look).
	if main != null:
		for p in main.pillars:
			if p.has("look"):
				_cover(b, String(p["look"]), p["pos"], float(p["r"]))
	b.flush(decor)


## A polygon pulled toward the bottom middle of `box` (the sky's paler low part).
func _shrunk(poly: PackedVector2Array, box: Rect2, k: float, drop: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := Vector2(box.get_center().x, box.end.y)
	for p in poly:
		out.append(p.lerp(c, 1.0 - k) + Vector2(0, drop * 0.2))
	return out


func _feature(b, kind: String, p: Vector2, s: float) -> void:
	match kind:
		"banner":
			pass  # (drawn in the wind: _draw_live)
		"perch":
			b.contact(p + Vector2(2, 14), 14.0, 0.35)
			b.box(Rect2(p + Vector2(-12, -2), Vector2(24, 16)), Palette.WALL_FACE.lightened(0.1))
			b.oval(p + Vector2(0, -8), Vector2(9, 7), 0.0, Color(0.62, 0.62, 0.66))
			b.poly(PackedVector2Array([p + Vector2(-4, -12), p + Vector2(-16, -20), p + Vector2(-12, -6)]), Color(0.55, 0.55, 0.6), 1.0)
			b.poly(PackedVector2Array([p + Vector2(4, -12), p + Vector2(16, -20), p + Vector2(12, -6)]), Color(0.55, 0.55, 0.6), 1.0)
			b.ball(p + Vector2(0, -16), 4.5, Color(0.66, 0.66, 0.7))
			b.poly(PackedVector2Array([p + Vector2(-1.5, -14), p + Vector2(1.5, -14), p + Vector2(0, -10)]), Color(0.8, 0.7, 0.4), 0.6)
		"feathers":
			for k in 7:
				var q := p + Vector2((_hash(k, int(p.x)) - 0.5) * 44.0 * s, (_hash(k, int(p.y)) - 0.5) * 30.0 * s)
				var dir := Vector2.from_angle(_hash(k, 3) * TAU)
				b.line(q - dir * 5.0, q + dir * 5.0, Color(0.85, 0.87, 0.92, 0.75), 2.2)
				b.line(q - dir * 5.0, q + dir * 6.0, Color(0.5, 0.52, 0.6, 0.7), 0.8)
		"streaks":
			for k in 4:
				var y := p.y + (float(k) - 1.5) * 12.0 * s
				var x0 := p.x - (40.0 + _hash(k, 2) * 30.0) * s
				var pts := PackedVector2Array()
				for j in 8:
					var t := float(j) / 7.0
					pts.append(Vector2(x0 + t * 90.0 * s, y + sin(t * PI * 1.5 + float(k)) * 4.0))
				b.polyline(pts, Color(0.8, 0.86, 1.0, 0.08), 2.0)
		"weed":
			for k in 4:
				var x := p.x + (float(k) - 1.5) * 7.0 * s
				var pts := PackedVector2Array()
				var len := (20.0 + _hash(k, int(p.x)) * 22.0) * s
				for j in 6:
					var t := float(j) / 5.0
					pts.append(Vector2(x + sin(t * 4.0 + float(k)) * 2.5, p.y + t * len))
				b.polyline(pts, Color(0.2, 0.42, 0.3, 0.9), 2.4)
			b.soft(p + Vector2(0, 30), Vector2(18, 14), Color(0.1, 0.25, 0.25, 0.25))
		"shells":
			for k in 6:
				var q := p + Vector2((_hash(k, 1) - 0.5) * 34.0 * s, (_hash(k, 2) - 0.5) * 40.0 * s)
				if k % 2 == 0:
					b.disc(q, 3.2, Color(0.85, 0.75, 0.66))
					b.line(q + Vector2(-2, 0), q + Vector2(2, 0), Color(0.6, 0.5, 0.45), 0.8)
				else:
					b.disc(q, 2.4, Color(0.55, 0.62, 0.66))
		"kelp":
			pass  # (in the water: _draw_live)
		"brazier":
			b.contact(p + Vector2(2, 16), 16.0, 0.4)
			for lg: float in [-1.0, 0.0, 1.0]:
				b.bar(p + Vector2(lg * 4.0, 0), p + Vector2(lg * 11.0, 15), Color(0.25, 0.23, 0.25), 2.4, 6)
			b.oval(p, Vector2(13, 6), 0.0, Color(0.3, 0.28, 0.3), 6)
			b.oval(p + Vector2(0, -1), Vector2(10, 4), 0.0, Color(0.12, 0.08, 0.06))
		"chains":
			for side: float in [-1.0, 1.0]:
				var x := p.x + side * 8.0
				for k in 5:
					var q := Vector2(x, p.y + 4.0 + float(k) * 7.0)
					b.arc(q, 2.6, 0.0, TAU, 8, Color(0.4, 0.38, 0.42), 1.4)
			b.bar(Vector2(p.x - 14, p.y + 2), Vector2(p.x + 14, p.y + 2), Color(0.3, 0.28, 0.3), 3.0, 6)
		"soot":
			b.soft(p, Vector2(30, 20) * s, Color(0.02, 0.02, 0.02, 0.4))
			for k in 4:
				b.disc(p + Vector2((_hash(k, 4) - 0.5) * 36.0 * s, (_hash(k, 5) - 0.5) * 22.0 * s), 2.2, Color(0.2, 0.17, 0.17))
		"slag":
			b.soft(p, Vector2(24, 14), Color(0.05, 0.03, 0.02, 0.35))
			for k in 5:
				var q := p + Vector2((_hash(k, 6) - 0.5) * 34.0, (_hash(k, 7) - 0.5) * 18.0)
				b.disc(q, 3.0 + _hash(k, 8) * 2.0, Color(0.22, 0.17, 0.16))
				b.circle(q + Vector2(-0.5, -0.5), 1.0, Color(1.0, 0.45, 0.15, 0.6))
		"sand":
			# A drift: soft mounds of sand, its crest catching the light, ripples.
			for k in 3:
				var q := p + Vector2((float(k) - 1.0) * 26.0 * s, (_hash(k, int(p.x)) - 0.5) * 8.0 * s)
				b.soft(q, Vector2(40, 22) * s, Color(0.78, 0.62, 0.4, 0.7))
			b.soft(p + Vector2(-6, -4) * s, Vector2(46, 14) * s, Color(0.92, 0.78, 0.55, 0.35))
			for k in 3:
				var y := p.y + (float(k) - 1.0) * 7.0 * s
				var w := (34.0 - absf(float(k) - 1.0) * 10.0) * s
				b.arc(Vector2(p.x, y + w), w, -PI * 0.8, -PI * 0.2, 10, Color(0.6, 0.46, 0.28, 0.55), 1.4)
		"urn":
			b.contact(p + Vector2(2, 8), 10.0 * s, 0.35)
			b.oval(p, Vector2(9, 11) * s, 0.0, Color(0.62, 0.4, 0.26))
			b.oval(p + Vector2(0, -10) * s, Vector2(5, 2.5) * s, 0.0, Color(0.3, 0.18, 0.12))
			b.line(p + Vector2(-8, -1) * s, p + Vector2(8, -1) * s, Color(0.85, 0.65, 0.35, 0.7), 1.4)
			b.soft(p + Vector2(0, 8) * s, Vector2(16, 7) * s, Color(0.72, 0.58, 0.38, 0.8))
		"sunbeam":
			# Sunlight through the breach, lying warm on the floor below it.
			b.polygon(PackedVector2Array([p + Vector2(-34, -78), p + Vector2(34, -78), p + Vector2(60, 40) * s, p + Vector2(-40, 40) * s]), Color(1.0, 0.85, 0.55, 0.08))
			b.soft(p + Vector2(8, 26) * s, Vector2(56, 24) * s, Color(1.0, 0.86, 0.58, 0.22))
		"bones":
			for k in 5:
				var q := p + Vector2((_hash(k, 1) - 0.5) * 40.0 * s, (_hash(k, 2) - 0.5) * 22.0 * s)
				var d := Vector2.from_angle(_hash(k, 3) * TAU) * (5.0 + _hash(k, 4) * 4.0)
				b.line(q - d, q + d, Color(0.86, 0.82, 0.72, 0.85), 2.0)
				b.circle(q - d, 1.8, Color(0.88, 0.84, 0.74, 0.85))
				b.circle(q + d, 1.8, Color(0.88, 0.84, 0.74, 0.85))
		"pit":
			b.soft(p, Vector2(30, 22), Color(0, 0, 0, 0.35))
			b.oval(p, Vector2(20, 14), 0.0, Color(0.12, 0.06, 0.04))
			for k in 10:
				var a := TAU * float(k) / 10.0
				b.disc(p + Vector2(cos(a) * 22.0, sin(a) * 16.0), 4.2 + _hash(k, 3), Color(0.38, 0.35, 0.36))
		"scorch":
			b.soft(p, Vector2(34, 22) * s, Color(0.03, 0.02, 0.02, 0.45))
			for k in 5:
				var a := _hash(k, 2) * TAU
				b.line(p, p + Vector2.from_angle(a) * (20.0 + _hash(k, 3) * 14.0) * s, Color(0.05, 0.03, 0.03, 0.35), 2.0)
		"ash":
			b.soft(p, Vector2(22, 12) * s, Color(0.55, 0.52, 0.5, 0.35))
			for k in 4:
				b.disc(p + Vector2((_hash(k, 2) - 0.5) * 24.0 * s, (_hash(k, 3) - 0.5) * 10.0 * s), 2.0, Color(0.6, 0.57, 0.55))
		"roots":
			_roots(b, p)
		"thorns":
			for k in 7:
				var q := p + Vector2((_hash(k, 1) - 0.5) * 30.0, (_hash(k, 2) - 0.5) * 40.0)
				b.disc(q, 6.0, Color(0.2, 0.3, 0.16))
				for j in 4:
					var a := TAU * float(j) / 4.0 + _hash(k, 3)
					b.line(q + Vector2.from_angle(a) * 5.0, q + Vector2.from_angle(a) * 9.0, Color(0.55, 0.5, 0.35), 1.2)
		"moss":
			for k in 8:
				b.circle(p + Vector2((_hash(k, 1) - 0.5) * 40.0 * s, (_hash(k, 2) - 0.5) * 26.0 * s), 3.0 + _hash(k, 3) * 5.0, Color(Palette.MOSS.lightened(0.15), 0.5))
		"flowers":
			for k in 9:
				var q := p + Vector2((_hash(k, 1) - 0.5) * 60.0, (_hash(k, 2) - 0.5) * 34.0)
				b.circle(q, 1.6, [Color(0.95, 0.6, 0.7), Color(0.95, 0.9, 0.6), Color(0.75, 0.7, 0.98)][k % 3])
				b.line(q + Vector2(0, 1.5), q + Vector2(0.5, 5.0), Color(0.3, 0.5, 0.25), 1.0)


## Roots creeping out from a corner of the room along the cut corner and
## the walls, thinning as they go.
func _roots(b, corner: Vector2) -> void:
	var to_mid := (room.get_center() - corner).normalized()
	for k in 4:
		var a := to_mid.angle() + (float(k) - 1.5) * 0.42
		var p := corner + to_mid * (float(HALL["corner"]) * 0.55)
		var pts := PackedVector2Array([p])
		var dir := Vector2.from_angle(a)
		var len := 60.0 + _hash(k, int(corner.x)) * 60.0
		for j in 6:
			dir = dir.rotated((_hash(j, k + int(corner.y)) - 0.5) * 0.6)
			p += dir * len / 6.0
			pts.append(p)
		for j in pts.size() - 1:
			var w := 5.0 * (1.0 - float(j) / pts.size()) + 1.0
			b.bar(pts[j], pts[j + 1], Color(0.36, 0.26, 0.17), w, 5)


## A piece of cover (main.gd pillars with a "look"): round, `r` across.
func _cover(b, look: String, p: Vector2, r: float) -> void:
	b.soft(p + Vector2(r * 0.45, r * 0.6), Vector2(r * 1.6, r * 1.05), Color(0, 0, 0, 0.42))
	match look:
		"rubble":
			for k in 7:
				var a := TAU * float(k) / 7.0
				var q := p + Vector2(cos(a), sin(a) * 0.8) * r * (0.45 + 0.25 * _hash(k, 1))
				b.ball(q, r * (0.32 + 0.12 * _hash(k, 2)), Palette.WALL_FACE.lightened(0.05 + 0.1 * _hash(k, 3)))
			b.ball(p + Vector2(0, -2), r * 0.45, Palette.WALL_FACE.lightened(0.12))
		"column":
			b.circle(p, r + 2.0, Palette.OUTLINE)
			b.disc(p, r, Color(0.62, 0.64, 0.7))
			for k in 10:
				var a := TAU * float(k) / 10.0
				b.line(p + Vector2.from_angle(a) * r * 0.55, p + Vector2.from_angle(a) * r * 0.95, Color(0.45, 0.47, 0.54), 1.2)
			b.poly(PackedVector2Array([p + Vector2(-r * 0.5, -r * 0.2), p + Vector2(r * 0.1, -r * 0.55), p + Vector2(r * 0.55, -r * 0.05), p + Vector2(0, r * 0.4)]), Color(0.7, 0.72, 0.78), 1.0)
			b.arc(p, r * 1.25, PI * 0.9, PI * 1.5, 10, Color(0.85, 0.9, 1.0, 0.35), 1.4)
		"coral":
			b.circle(p, r + 2.0, Palette.OUTLINE)
			b.disc(p, r, Color(0.32, 0.36, 0.38))
			for k in 6:
				b.disc(p + Vector2.from_angle(float(k) * 1.1) * r * 0.6, r * 0.18, Color(0.75, 0.72, 0.62))
			for k in 3:
				var a := -PI * 0.5 + (float(k) - 1.0) * 0.7
				var base := p + Vector2.from_angle(a) * r * 0.2
				b.bar(base, base + Vector2.from_angle(a) * r * 0.75, Color(0.95, 0.45, 0.42), 3.0)
				b.bar(base + Vector2.from_angle(a) * r * 0.45, base + Vector2.from_angle(a + 0.6) * r * 0.85, Color(0.95, 0.5, 0.45), 2.0)
		"anvil":
			b.circle(p + Vector2(0, 4), r * 0.75 + 2.0, Palette.OUTLINE)
			b.disc(p + Vector2(0, 4), r * 0.75, Color(0.45, 0.3, 0.2), 5)
			var top := PackedVector2Array([p + Vector2(-r * 1.0, -r * 0.35), p + Vector2(r * 0.55, -r * 0.35), p + Vector2(r * 1.05, -r * 0.1), p + Vector2(r * 0.55, r * 0.15), p + Vector2(-r * 0.6, r * 0.15), p + Vector2(-r * 0.75, -r * 0.05)])
			b.poly(top, Color(0.42, 0.42, 0.46), 1.4, 6)
		"statue":
			b.box(Rect2(p - Vector2(r, r * 0.7), Vector2(r * 2.0, r * 1.5)), Color(0.6, 0.48, 0.34))
			b.rect(Rect2(p + Vector2(-r, r * 0.8 - 3.0), Vector2(r * 2.0, 3.0)), Color(0.38, 0.28, 0.2))
			b.oval(p + Vector2(0, -2), Vector2(r * 0.75, r * 0.42), 0.0, Color(0.78, 0.62, 0.42))
			b.ball(p + Vector2(-r * 0.55, -r * 0.35), r * 0.36, Color(0.8, 0.64, 0.44))
			b.bar(p + Vector2(r * 0.6, 0), p + Vector2(r * 0.85, -r * 0.7), Color(0.75, 0.6, 0.4), 3.0)
			b.ball(p + Vector2(r * 0.86, -r * 0.75), 3.0, Color(0.78, 0.62, 0.42))
		"timbers":
			for k in 3:
				var a := 0.4 + float(k) * 1.05
				var d := Vector2.from_angle(a) * r * 1.1
				b.bar(p - d, p + d, Color(0.2, 0.13, 0.1), 8.0, 5)
				b.line(p - d * 0.6, p + d * 0.2, Color(1.0, 0.45, 0.15, 0.55), 1.4)
			b.disc(p, 4.0, Color(0.15, 0.1, 0.08))
		"stump":
			b.circle(p, r + 2.0, Palette.OUTLINE)
			b.disc(p, r, Color(0.4, 0.29, 0.19), 5)
			b.arc(p, r * 0.65, 0.0, TAU, 20, Color(0.55, 0.42, 0.28), 1.2)
			b.arc(p, r * 0.35, 0.0, TAU, 14, Color(0.55, 0.42, 0.28), 1.2)
			for k in 4:
				var a := float(k) * 1.57 + 0.4
				b.bar(p + Vector2.from_angle(a) * r * 0.9, p + Vector2.from_angle(a) * r * 1.5, Color(0.36, 0.26, 0.17), 4.0, 5)
		_:
			b.circle(p, r + 2.0, Palette.OUTLINE)
			b.disc(p, r, Palette.WALL_FACE)


# --- life: what moves -------------------------------------------------------------------

func _draw_live() -> void:
	if room.size == Vector2.ZERO:
		return
	var t := Time.get_ticks_msec() * 0.001
	var b := Draw.Batch.new()
	var o := _o()
	for fe in style.get("features", []):
		var p: Vector2 = _at(Vector2(fe[1]))
		match String(fe[0]):
			"banner":
				_banner(b, p, t, Color(style.get("runner", Color(0.4, 0.5, 0.8))))
			"kelp":
				_kelp(b, p, float(fe[2]), t)
			"brazier":
				_flame(b, p + Vector2(0, -3), t + p.x)
			"pit":
				for k in 7:
					var q := p + Vector2((_hash(k, 1) - 0.5) * 26.0, (_hash(k, 2) - 0.5) * 16.0)
					var glow := 0.55 + 0.45 * sin(t * (2.0 + _hash(k, 3) * 2.0) + float(k))
					b.circle(q, 3.2, Color(1.0, 0.35 + 0.3 * glow, 0.1, 0.9))
				b.soft(p, Vector2(22, 15), Color(1.0, 0.5, 0.15, 0.3 + 0.1 * sin(t * 3.0)))
	match String(style.get("life", "")):
		"birds":
			for k in 2:
				var a := t * (0.35 + 0.1 * float(k)) + float(k) * 2.4
				var c := room.get_center() + Vector2(cos(a) * room.size.x * 0.38, sin(a * 1.3) * room.size.y * 0.3)
				var dir := Vector2(-sin(a), cos(a * 1.3) * 1.3).normalized()
				var flap := sin(t * 9.0 + float(k)) * 4.0
				b.soft(c + Vector2(10, 26), Vector2(8, 4), Color(0, 0, 0, 0.18))
				var side := dir.orthogonal()
				b.polyline(PackedVector2Array([c + side * 8.0 - dir * 2.0 + Vector2(0, flap), c, c - side * 8.0 - dir * 2.0 + Vector2(0, flap)]), Color(0.12, 0.12, 0.16, 0.9), 2.0)
		"fish":
			for pl in style.get("pools", []):
				var pc: Vector2 = _at(Vector2(pl[0]))
				var pr := float(pl[1])
				for k in 2:
					var a := t * (0.8 + 0.3 * float(k)) + float(k) * 3.0 + pc.x
					var q := pc + Vector2(cos(a), sin(a) * 0.7) * pr * 0.55
					var d := Vector2(-sin(a), cos(a) * 0.7).normalized()
					b.oval(q, Vector2(5, 2.4), d.angle(), Color(0.95, 0.6, 0.3, 0.85))
					b.polygon(PackedVector2Array([q - d * 4.0, q - d * 8.0 + d.orthogonal() * 3.0, q - d * 8.0 - d.orthogonal() * 3.0]), Color(0.95, 0.55, 0.25, 0.8))
		"sparks":
			for fe in style.get("features", []):
				if String(fe[0]) != "brazier":
					continue
				var p: Vector2 = _at(Vector2(fe[1]))
				for k in 4:
					var f := fposmod(t * 0.7 + float(k) * 0.25, 1.0)
					var q := p + Vector2(sin(f * 7.0 + float(k)) * 6.0, -8.0 - f * 40.0)
					b.circle(q, 1.4, Color(1.0, 0.7, 0.3, 1.0 - f))
		"sand":
			var br := _breach()
			var x := o.x + (br.x + br.y) * 0.5
			for k in 10:
				var f := fposmod(t * 0.9 + float(k) * 0.1, 1.0)
				b.circle(Vector2(x + sin(float(k) * 2.1) * 6.0, o.y - 12.0 + f * 42.0), 1.1, Color(0.95, 0.8, 0.55, 0.7 * (1.0 - f)))
		"embers":
			for fe in style.get("features", []):
				if String(fe[0]) != "pit":
					continue
				var p: Vector2 = _at(Vector2(fe[1]))
				for k in 5:
					var f := fposmod(t * 0.45 + float(k) * 0.2, 1.0)
					var q := p + Vector2(sin(f * 5.0 + float(k) * 1.7) * 10.0, -f * 60.0)
					b.circle(q, 1.5, Color(1.0, 0.6, 0.2, 0.9 * (1.0 - f)))
		"fireflies":
			for k in 8:
				var c := o + Vector2(80.0 + _hash(k, 1) * (room.size.x - 160.0), 80.0 + _hash(k, 2) * (room.size.y - 160.0))
				var q := c + Vector2(sin(t * 0.7 + float(k)) * 24.0, cos(t * 0.5 + float(k) * 1.3) * 16.0)
				var glow := 0.5 + 0.5 * sin(t * 2.5 + float(k) * 2.0)
				b.soft(q, Vector2(7, 7), Color(0.85, 1.0, 0.5, 0.25 * glow))
				b.circle(q, 1.4, Color(0.95, 1.0, 0.6, 0.6 + 0.4 * glow))
	b.flush(live)


## A banner on the north wall, rippling in the wind (its rod, the cloth in
## the tower's colour, a pale sign on it).
func _banner(b, p: Vector2, t: float, col: Color) -> void:
	var w := 22.0
	var h := 40.0
	b.bar(p + Vector2(-w * 0.7, 0), p + Vector2(w * 0.7, 0), Color(0.35, 0.3, 0.26), 3.0, 6)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for j in 7:
		var k := float(j) / 6.0
		var sway := sin(t * 2.4 + k * 3.0 + p.x) * 3.0 * k
		left.append(p + Vector2(-w * 0.5 + sway, 2.0 + k * h))
		right.append(p + Vector2(w * 0.5 + sway, 2.0 + k * h))
	var pts := PackedVector2Array()
	pts.append_array(left)
	pts.append(p + Vector2(sin(t * 2.4 + 3.0 + p.x) * 3.0, h + 10.0))
	right.reverse()
	pts.append_array(right)
	b.fill(pts, col, 7)
	var mid := p + Vector2(sin(t * 2.4 + 1.5 + p.x) * 1.5, h * 0.45)
	b.poly(PackedVector2Array([mid + Vector2(0, -7), mid + Vector2(6, 0), mid + Vector2(0, 7), mid + Vector2(-6, 0)]), Color(0.92, 0.9, 0.82), 0.8)


## Kelp swaying in a pool (`r` its radius).
func _kelp(b, c: Vector2, r: float, t: float) -> void:
	for k in 5:
		var base := c + Vector2((_hash(k, 1) - 0.5) * r * 1.1, (_hash(k, 2) - 0.2) * r * 0.6)
		var pts := PackedVector2Array()
		var len := r * (0.45 + 0.3 * _hash(k, 3))
		for j in 6:
			var f := float(j) / 5.0
			pts.append(base + Vector2(sin(t * 1.6 + f * 2.5 + float(k)) * 5.0 * f, -f * len))
		b.polyline(pts, Color(0.25, 0.6, 0.35, 0.8), 3.0 - float(k % 2))


## A brazier's fire: layered tongues that flicker.
func _flame(b, base: Vector2, t: float) -> void:
	var h := 15.0 + 3.0 * sin(t * 11.0) + 1.5 * sin(t * 23.0)
	for layer in 3:
		var k := 1.0 - float(layer) * 0.3
		var col: Color = [Color(0.95, 0.35, 0.12, 0.9), Color(1.0, 0.62, 0.2, 0.95), Color(1.0, 0.92, 0.65)][layer]
		var pts := PackedVector2Array()
		for i in 12:
			var a := float(i) / 12.0 * TAU
			var q := Vector2(sin(a) * 7.0 * k, -cos(a) * 5.0 * k)
			if q.y < 0.0:
				q.y *= h * k / (7.0 * k)
				q.x += sin(t * 7.0) * 1.5 * (-q.y / h)
			pts.append(base + q)
		b.polygon(pts, col)
