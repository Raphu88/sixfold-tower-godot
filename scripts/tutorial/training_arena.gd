extends Node2D
## THE FINAL'S ARENA (phase 3 of the first tournament: tutorial.gd runs the
## bouts). A real arena seen from above: an oval of raked sand inside a low
## stone wall, tiered stands all round it full of people, the Noble's box
## at the top with the Noble and the herald (who calls each bout), braziers
## lighting the stands. The arena changes between bouts (BOUT_LOOK):
##   open     bare sand: nowhere to hide
##   pillars  four stone pillars rise out of the sand (cover from shots)
##   jets     the pillars sink; fire jets round the wall fire in a turning
##            pattern (traps.gd flame lanes, outlined, at half damage),
##            pushing you into the middle
## THE CROWD: its meter fills with every parry and every close dodge (and
## slowly empties); full, someone throws a Healing Vial onto the sand near
## you (once a bout). Drawn in code, colours LOOK, numbers RULES.

const UI := preload("res://scripts/ui/ui.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const Traps := preload("res://scripts/world/traps.gd")

static var LOOK := {
	"sand": Color(0.5, 0.4, 0.27), "rake": Color(0.4, 0.31, 0.2), "wall": Color(0.3, 0.27, 0.3), "cap": Color(0.5, 0.46, 0.5),
	"tier": Color(0.27, 0.24, 0.28), "tier_edge": Color(0.36, 0.32, 0.36), "box": Color(0.45, 0.16, 0.16), "gold": Color(0.95, 0.78, 0.35),
	"skin": Color(0.86, 0.72, 0.58), "fire": Color(1.0, 0.58, 0.22), "pillar": Color(0.5, 0.47, 0.5), "nozzle": Color(0.62, 0.46, 0.26),
	"cloth": [Color(0.6, 0.24, 0.2), Color(0.25, 0.38, 0.6), Color(0.32, 0.52, 0.3), Color(0.62, 0.52, 0.22), Color(0.48, 0.3, 0.56), Color(0.55, 0.52, 0.48)],
}
## The arena's size round the sand (px: the stands' depth, the box's room
## above), the crowd's meter (what a parry and a close dodge add, how fast
## it empties a second), the thrown vial's flight (s) and how far from you it
## lands (px), the pillars (where, as shares of the sand's radii, and how
## big), the jets (how many, their lanes' length in tiles, their beat).
static var RULES := {
	"stands": 200.0, "box": 330.0,
	"crowd": {"parry": 0.34, "dodge": 0.25, "fade": 0.015},
	"vial": {"fly": 0.9, "near": 90.0},
	"pillars": [[-0.42, -0.2], [0.42, -0.2], [-0.2, 0.32], [0.2, 0.32]], "pillar_r": 24.0, "rise": 1.2,
	"jets": {"count": 8, "len": 3, "cycle": 3.2, "step": 0.4},
}
## What the arena does in each bout (tutorial.gd BOUTS "arena").
static var BOUT_LOOK := {"open": {}, "pillars": {"pillars": true}, "jets": {"jets": true}}

var main
var tut
var centre := Vector2.ZERO
var radii := Vector2.ZERO
var crowd := 0.0  # the crowd's meter, 0..1
var thrown := false  # the vial thrown this bout
var vial := {}  # a vial in flight: {from, to, t}
var herald_t := 0.0  # the herald calling (raised arm)
var cheer_t := 0.0
var bout := -1
var rise := 0.0  # the pillars rising (0..1); -1 none
var pillars_up := false
var jets: Array = []
var seats: Array = []  # [pos, colour, row]
var barrier: StaticBody2D
var lights: Array = []
var _parries0 := 0
var _dodges0 := 0
var _clock := 0.0


## The final's plan (main.gd _start_floor by way of arena.gd): an open room
## bigger than the sand (the stands fill the rest), the climber at the
## sand's south end.
static func plan_for(room: Rect2) -> Dictionary:
	var big := Rect2(room.position - Vector2(float(RULES["stands"]), float(RULES["box"]) - 130.0), room.size + Vector2(float(RULES["stands"]) * 2.0, float(RULES["box"]) + 40.0))
	return {"arena": big, "monsters": [], "pillars": [], "start": room.get_center() + Vector2(-170, 40), "stair": Vector2(room.get_center().x, big.position.y - 4000.0), "practice": true}


## Where a bout's rival steps out: a gate on the far side of the sand from
## the climber (the east gate when they stand west), level with them, so
## both are in sight on a phone's wide screen.
func gate_spot(p) -> Vector2:
	var side := 1.0 if p == null or p.global_position.x < centre.x else -1.0
	return centre + Vector2(side * radii.x * 0.42, -10.0)


func setup(m, t) -> void:
	main = m
	tut = t
	z_index = -9  # (over the room's floor, under the doors, traps and everyone)
	var room: Rect2 = main.OPEN_ROOM
	centre = room.get_center()
	radii = room.size * 0.5 - Vector2(6, 6)
	# The low wall round the sand: solid all the way round.
	barrier = StaticBody2D.new()
	barrier.collision_layer = 1
	barrier.collision_mask = 0
	var poly := CollisionPolygon2D.new()
	poly.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	var pts := ring_points(1.0, 48)
	pts.append(pts[0])
	poly.polygon = pts
	barrier.add_child(poly)
	main.add_child(barrier)
	# The crowd in the stands (seeded: the same faces every time).
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	for row in 3:
		var k := 1.0 + (34.0 + 32.0 * float(row)) / radii.y
		var n := int(58 + row * 8)
		for s in n:
			var a := TAU * (float(s) + rng.randf() * 0.4) / float(n)
			var at := centre + Vector2(cos(a) * radii.x * (1.0 + (34.0 + 32.0 * float(row)) / radii.x), sin(a) * radii.y * k)
			if absf(at.x - centre.x) < 90.0 and at.y < centre.y:
				continue  # (the Noble's box)
			if rng.randf() < 0.12:
				continue  # (an empty seat or two)
			seats.append([at, LOOK["cloth"][rng.randi() % (LOOK["cloth"] as Array).size()], row, rng.randf() * TAU])
	if main.lighting != null:
		for k in 6:
			var a := TAU * (float(k) + 0.5) / 6.0
			lights.append(main.lighting.add_light(centre + Vector2(cos(a) * (radii.x + 50.0), sin(a) * (radii.y + 50.0)), 260.0, LOOK["fire"], 0.5, 0.12))
		lights.append(main.lighting.add_light(centre, 480.0, Color(1.0, 0.9, 0.75), 0.18, 0.0))
	var p = main.player
	_parries0 = int(main.arena.parries)
	_dodges0 = int(p.close_dodges) if p != null else 0
	queue_redraw()


func clear() -> void:
	if is_instance_valid(barrier):
		barrier.queue_free()
	_drop_pillars()
	_clear_jets()
	if main != null and main.lighting != null:
		for l in lights:
			main.lighting.remove_light(l)
	lights.clear()


## Points round the sand's edge, scaled by `k` (1: the wall).
func ring_points(k: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in n:
		var a := TAU * float(s) / float(n)
		out.append(centre + Vector2(cos(a) * radii.x * k, sin(a) * radii.y * k))
	return out


## Whether a point is on the sand (inside the wall).
func on_sand(at: Vector2, margin := 0.0) -> bool:
	var d := (at - centre)
	var rx := radii.x - margin
	var ry := radii.y - margin
	return (d.x * d.x) / (rx * rx) + (d.y * d.y) / (ry * ry) <= 1.0


## A bout begins: the arena changes for it (BOUT_LOOK), the crowd's vial is
## ready again.
func set_bout(k: int) -> void:
	bout = k
	thrown = false
	crowd = 0.0
	var kind := String(tut.BOUTS[clampi(k, 0, tut.BOUTS.size() - 1)].get("arena", "open"))
	var look: Dictionary = BOUT_LOOK.get(kind, {})
	if bool(look.get("pillars", false)):
		if not pillars_up:
			rise = 0.0
			main.sfx("stone_slide", 0.6, -2.0, 0.0)
			main.shake(4.0)
	elif pillars_up or rise >= 0.0:
		_drop_pillars()
	if bool(look.get("jets", false)):
		_lay_jets()
	else:
		_clear_jets()


func pillar_spots() -> Array:
	var out: Array = []
	for f in RULES["pillars"]:
		out.append(centre + Vector2(float(f[0]) * radii.x, float(f[1]) * radii.y))
	return out


func _commit_pillars() -> void:
	pillars_up = true
	var list: Array = []
	for at in pillar_spots():
		list.append({"pos": at, "r": float(RULES["pillar_r"])})
	main.pillars = list
	for pl in list:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pl["pos"]
		var shape := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = pl["r"]
		shape.shape = c
		body.add_child(shape)
		main.add_child(body)
		main.pillar_bodies.append(body)
	main.room_view.set_pillars(list)


func _drop_pillars() -> void:
	rise = -1.0
	if not pillars_up or main == null:
		return
	pillars_up = false
	for b in main.pillar_bodies:
		if is_instance_valid(b):
			b.queue_free()
	main.pillar_bodies.clear()
	main.pillars = []
	main.room_view.set_pillars([])
	for at in pillar_spots():
		main.fx_burst(at, Vector2.UP, LOOK["sand"], 10, 120.0)
	main.sfx("stone_slide", 0.5, -4.0, 0.0)


## The fire jets round the wall, firing in a turning pattern (half damage,
## outlined like the training's other traps).
func _lay_jets() -> void:
	_clear_jets()
	var J: Dictionary = RULES["jets"]
	var spots := jet_spots()
	for k in spots.size():
		var edge: Vector2 = spots[k][0]
		var tr: Dictionary = Traps.make(edge, "flame", false, 2)
		tr["dir"] = spots[k][1]
		tr["len"] = int(J["len"])
		Traps.fit(tr)
		tr["dmg"] = float(tr["dmg"]) * 0.5
		tr["warn"] = maxf(Traps.val(tr, "warn"), 0.9)
		tr["cycle"] = float(J["cycle"])
		tr["timer"] = 1.0 + float(J["step"]) * float(k)
		jets.append(tr)
	main.traps = jets.duplicate()
	if main.trap_view != null:
		main.trap_view.reset()
	tut.hazards = jets
	main.sfx("fire_blast", 0.7, -4.0, 0.0)


## The jets' grates in the wall and which way each fires (into the sand,
## along the floor's grid: two in each side of the wall), turning round the
## arena in that order.
func jet_spots() -> Array:
	var out: Array = []
	var f := 0.36
	var inset := 26.0
	for e in [[Vector2(-f, -1.0), Vector2.DOWN], [Vector2(f, -1.0), Vector2.DOWN], [Vector2(1.0, -f), Vector2.LEFT], [Vector2(1.0, f), Vector2.LEFT],
			[Vector2(f, 1.0), Vector2.UP], [Vector2(-f, 1.0), Vector2.UP], [Vector2(-1.0, f), Vector2.RIGHT], [Vector2(-1.0, -f), Vector2.RIGHT]]:
		var u: Vector2 = e[0]
		var at := centre
		if absf(u.y) >= 1.0:
			var x := u.x * radii.x
			var y := sqrt(maxf(0.0, 1.0 - (x * x) / (radii.x * radii.x))) * radii.y * signf(u.y)
			at = centre + Vector2(x, y - signf(u.y) * inset)
		else:
			var y2 := u.y * radii.y
			var x2 := sqrt(maxf(0.0, 1.0 - (y2 * y2) / (radii.y * radii.y))) * radii.x * signf(u.x)
			at = centre + Vector2(x2 - signf(u.x) * inset, y2)
		out.append([at, e[1]])
	return out


func _clear_jets() -> void:
	if jets.is_empty() or main == null:
		return
	jets = []
	main.traps = []
	if main.trap_view != null:
		main.trap_view.reset()
	tut.hazards = []


func tick(delta: float, p) -> void:
	_clock += delta
	herald_t = maxf(0.0, herald_t - delta)
	cheer_t = maxf(0.0, cheer_t - delta)
	if rise >= 0.0 and not pillars_up:
		rise = minf(1.0, rise + delta / float(RULES["rise"]))
		if fmod(_clock, 0.15) < delta:
			for at in pillar_spots():
				main.fx_burst(at, Vector2.UP, LOOK["sand"], 2, 80.0)
		if rise >= 1.0:
			_commit_pillars()
			main.shake(3.0)
			main.sfx("stone_thud", 0.9, -2.0, 0.0)
	# The crowd: parries and close dodges fill it; it fades slowly.
	var C: Dictionary = RULES["crowd"]
	var par := int(main.arena.parries)
	if par > _parries0:
		_cheer(float(C["parry"]) * float(par - _parries0))
		_parries0 = par
	var dod := int(p.close_dodges)
	if dod > _dodges0:
		_cheer(float(C["dodge"]) * float(dod - _dodges0))
		_dodges0 = dod
	if crowd >= 1.0 and not thrown and vial.is_empty() and tut.bout_body != null and is_instance_valid(tut.bout_body):
		_throw(p)
	elif not thrown and crowd < 1.0:
		crowd = maxf(0.0, crowd - float(C["fade"]) * delta)
	if not vial.is_empty():
		vial["t"] = float(vial["t"]) + delta
		if float(vial["t"]) >= float(RULES["vial"]["fly"]):
			main.item_drops.append({"pos": vial["to"], "id": "draught", "t": 40.0})
			main.fx_burst(vial["to"], Vector2.UP, LOOK["sand"], 10, 120.0)
			main.sfx("glass_break", 1.6, -12.0, 0.0)
			main.sfx("pickup", 0.9, -6.0, 0.0)
			vial = {}
	queue_redraw()


func _cheer(amount: float) -> void:
	if thrown:
		return
	crowd = minf(1.0, crowd + amount)
	cheer_t = 1.0
	main.sfx("clear", 1.5, -12.0, 0.0)


## The crowd's meter is full: a Healing Vial comes flying from the stands
## and lands on the sand near you.
func _throw(p) -> void:
	thrown = true
	var to_c: Vector2 = centre - p.global_position
	var land: Vector2 = p.global_position + (to_c.normalized() if to_c.length() > 1.0 else Vector2.UP) * float(RULES["vial"]["near"])
	if not on_sand(land, 30.0):
		land = centre.lerp(land, 0.5)
	var dir: Vector2 = (p.global_position - centre).normalized()
	if dir.length() < 0.1:
		dir = Vector2.DOWN
	var from := centre + Vector2(dir.x * (radii.x + 80.0), dir.y * (radii.y + 80.0))
	vial = {"from": from, "to": land, "t": 0.0}
	cheer_t = 2.0
	main.fx_text(p.global_position + Vector2(0, -70), String(tut.TEXT["vial_thrown"]), LOOK["gold"])
	main.sfx("throw", 1.0, -4.0, 0.0)


# --- drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	if main == null:
		return
	var b := Draw.Batch.new()
	var t := _clock
	var big: Rect2 = main.room
	# The stands: dark stone tiers all round, the crowd seated on them.
	b.rect(big, LOOK["tier"].darkened(0.25))
	for row in range(3, -1, -1):
		var k := 1.0 + (20.0 + 32.0 * float(row) + 16.0) / radii.y
		var pts := PackedVector2Array()
		for s in 48:
			var a := TAU * float(s) / 48.0
			pts.append(centre + Vector2(cos(a) * (radii.x + 20.0 + 32.0 * float(row) + 16.0), sin(a) * radii.y * k))
		b.fill(pts, LOOK["tier"].lightened(0.05 * float(3 - row)), Draw.Shade.SLAB)
		b.rim(pts, LOOK["tier_edge"], 1.5)
	# The wall round the sand, and the sand itself, raked.
	b.fill(ring_points(1.0 + 16.0 / radii.y, 48), LOOK["wall"], Draw.Shade.SLAB)
	b.rim(ring_points(1.0 + 16.0 / radii.y, 48), LOOK["cap"], 2.0)
	b.fill(ring_points(1.0, 48), LOOK["sand"], Draw.Shade.SLAB)
	for k in 7:
		var rk := 0.2 + 0.11 * float(k)
		b.path(ring_points(rk, 40), Color(LOOK["rake"], 0.5), 1.2, true)
	# The jets' bronze grates by the wall.
	for js in jet_spots():
		var at: Vector2 = js[0] - (js[1] as Vector2) * 14.0
		b.disc(at, 10.0, LOOK["nozzle"] if not jets.is_empty() else LOOK["nozzle"].darkened(0.4), Draw.Shade.METAL)
		b.circle(at, 4.5, Color(0.08, 0.06, 0.05))
	# Braziers on the wall.
	for k in 6:
		var a := TAU * (float(k) + 0.5) / 6.0
		var at := centre + Vector2(cos(a) * (radii.x + 26.0), sin(a) * (radii.y + 26.0))
		b.disc(at, 8.0, Color(0.3, 0.28, 0.3), Draw.Shade.METAL)
		var fl := 1.0 + 0.15 * sin(t * 11.0 + float(k))
		b.fill(PackedVector2Array([at + Vector2(-6, -2), at + Vector2(0, -18 * fl), at + Vector2(6, -2)]), LOOK["fire"], Draw.Shade.SOFT)
	# The crowd: heads and shoulders, bobbing; cheering, arms up.
	var cheer := clampf(cheer_t, 0.0, 1.0)
	for s in seats:
		var at: Vector2 = s[0]
		var hop := absf(sin(t * 10.0 + float(s[3]))) * 5.0 * cheer + sin(t * 1.3 + float(s[3])) * 0.8
		var cc: Color = s[1]
		var head := at + Vector2(0, -6.0 - hop)
		b.ball(at + Vector2(0, 2.0 - hop * 0.5), 7.5, cc)
		b.ball(head, 5.0, LOOK["skin"].darkened(float(int(s[3] * 10.0) % 3) * 0.12))
		if cheer > 0.3:
			b.stroke(at + Vector2(-5, -2 - hop), at + Vector2(-8, -12 - hop), cc, 2.2)
			b.stroke(at + Vector2(5, -2 - hop), at + Vector2(8, -12 - hop), cc, 2.2)
	# The Noble's box at the top: a canopy, the Noble seated, the herald by the rail.
	var bx := Rect2(centre.x - 80.0, centre.y - radii.y - 96.0, 160.0, 72.0)
	b.box(bx, LOOK["box"], Draw.Shade.CLOTH)
	b.rim(PackedVector2Array([bx.position, Vector2(bx.end.x, bx.position.y), bx.end, Vector2(bx.position.x, bx.end.y)]), LOOK["gold"], 2.0)
	for k in 6:
		var x := bx.position.x + 10.0 + float(k) * 28.0
		b.fill(PackedVector2Array([Vector2(x, bx.position.y), Vector2(x + 28.0, bx.position.y), Vector2(x + 14.0, bx.position.y + 12.0)]), LOOK["gold"].darkened(0.2), Draw.Shade.CLOTH)
	var noble := Vector2(centre.x - 20.0, bx.get_center().y + 6.0)
	b.ball(noble + Vector2(0, 8), 11.0, Color(0.4, 0.26, 0.55))
	b.ball(noble, 7.0, LOOK["skin"])
	b.fill(PackedVector2Array([noble + Vector2(-6, -5), noble + Vector2(-4, -12), noble + Vector2(0, -7), noble + Vector2(4, -12), noble + Vector2(6, -5)]), LOOK["gold"], Draw.Shade.METAL)
	var herald := Vector2(centre.x + 34.0, bx.end.y - 14.0)
	b.ball(herald + Vector2(0, 7), 9.0, Color(0.7, 0.2, 0.18))
	b.ball(herald, 6.0, LOOK["skin"])
	if herald_t > 0.0:
		b.stroke(herald + Vector2(5, 4), herald + Vector2(12, -12 - 3.0 * sin(t * 8.0)), Color(0.7, 0.2, 0.18), 2.6)
		b.fill(PackedVector2Array([herald + Vector2(12, -12), herald + Vector2(26, -20), herald + Vector2(24, -8)]), LOOK["gold"], Draw.Shade.METAL)
	# The pillars rising out of the sand, then standing (drawn here: the sand
	# covers the room's own drawing of them).
	if pillars_up or rise >= 0.0:
		var k := 1.0 if pillars_up else clampf(rise, 0.0, 1.0)
		for at in pillar_spots():
			var r: float = float(RULES["pillar_r"])
			b.contact(at + Vector2(0, 6), r * 1.3)
			var top: Vector2 = at + Vector2(0, -r * 0.9 * k)
			b.box(Rect2(at.x - r, top.y, r * 2.0, at.y - top.y), LOOK["pillar"].darkened(0.25), Draw.Shade.SLAB)
			b.disc(at, r, LOOK["pillar"].darkened(0.3), Draw.Shade.SLAB)
			b.disc(top, r * (0.7 + 0.3 * k), LOOK["pillar"], Draw.Shade.SLAB)
			b.arc(top, r * (0.7 + 0.3 * k), 0.0, TAU, 20, Palette.OUTLINE, 1.6)
	b.flush(self)
	# The vial in flight (over everyone: drawn here at the end, high in its arc).
	if not vial.is_empty():
		var vb := Draw.Batch.new()
		var k2 := clampf(float(vial["t"]) / float(RULES["vial"]["fly"]), 0.0, 1.0)
		var pos: Vector2 = (vial["from"] as Vector2).lerp(vial["to"], k2) + Vector2(0, -sin(k2 * PI) * 90.0)
		vb.contact((vial["from"] as Vector2).lerp(vial["to"], k2), 6.0)
		vb.ball(pos, 6.0, Color(0.85, 0.2, 0.25))
		vb.ball(pos + Vector2(0, -7), 2.5, Color(0.8, 0.75, 0.7))
		vb.flush(self)
