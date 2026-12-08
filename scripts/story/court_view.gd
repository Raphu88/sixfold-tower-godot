extends Control
## THE NOBLE'S COURT, drawn behind a new climber's start (menu.gd shows it
## under the "court" page and the creation pages: court.gd, start_pages.gd).
## A throne hall at night in the home station's own colours (stations.gd
## STATIONS "banner", "trim", "lamp", "sky"): a stone back wall with tall
## arched windows (the home tower stands in the middle one, its torch lit:
## station_view.gd _near_tower), pillars with gilt capitals, the city's
## banners hanging between them with its crest, a polished floor with a
## carpet running up three steps to a dais, a high-backed throne, braziers
## burning either side, the Noble standing before the throne (appearance.gd's
## front figure, in the Noble's own look: court.gd LOOKS, with a circlet) and
## the herald with a staff at the foot of the steps. Before a city is chosen
## (`station` ""), the hall is drawn in plain colours with an empty throne.
##
## The hall is drawn symmetric round `focus_x` (0..1 across the screen: the
## middle on the court's own page, to the right beside the creation pages'
## panel) down to `stage` (the top of the words' band on the court's page;
## the whole screen otherwise), where a flat dark band holds the words.
## Lit from the top-left (the shading toolkit, shade.gd via draw_util.gd
## Batch); the braziers and candles flicker a little.

const UI := preload("res://scripts/ui/ui.gd")
const Art := preload("res://scripts/train/train_art.gd")
const Shade := preload("res://scripts/draw/shade.gd")
const Appearance := preload("res://scripts/draw/appearance.gd")
const StationView := preload("res://scripts/train/station_view.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Towers := preload("res://scripts/climb/towers.gd")

## The hall's plain colours before a city is chosen.
const PLAIN := {"banner": Color(0.34, 0.3, 0.4), "trim": Color(0.18, 0.17, 0.22), "lamp": Color(1.0, 0.76, 0.48), "sky": Color(0.46, 0.42, 0.6), "tower": ""}
const STONE := Color(0.2, 0.18, 0.23)
const FLOOR := Color(0.16, 0.14, 0.17)

var station := ""  # the home station ("": not chosen yet: an empty throne)
var focus_x := 0.5  # where the throne stands across the screen
var stage := -1.0  # the top of the words' band (-1: no band, the whole screen)
var beside := Rect2()  # the page's panel (menu.gd): the throne stands to its right when there's room
var noble_look := {}  # the Noble's look (appearance.gd look()), from court.gd
var herald_look := {}  # the herald's
var draws := 0  # (tests)
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_t += delta
	if visible and Engine.get_process_frames() % 4 == 0:
		queue_redraw()  # (the braziers and candles flicker)


## The station's colours (plain before one is chosen).
func look() -> Dictionary:
	if station == "" or not Stations.station_ids().has(station):
		return PLAIN
	return Stations.station(station)


func _draw() -> void:
	var s := size if size.x > 1.0 else get_viewport_rect().size
	var h := clampf(stage, s.y * 0.35, s.y) if stage > 0.0 else s.y
	var u := clampf(minf(h / 430.0, s.x / 760.0), 0.5, 1.8)
	var lk := look()
	var banner: Color = lk.get("banner", PLAIN["banner"])
	var trim: Color = lk.get("trim", PLAIN["trim"])
	var lamp: Color = lk.get("lamp", PLAIN["lamp"])
	var sky: Color = lk.get("sky", PLAIN["sky"])
	var cx := s.x * focus_x
	if beside.size.x > 0.0 and s.x - beside.end.x >= 120.0 * u:
		cx = beside.end.x + (s.x - beside.end.x) * 0.5  # (beside the creation pages' panel, the Noble in view)
	var floor_y := h * 0.66
	var b := UI.Draw.Batch.new()
	# The back wall: stone in courses, darker toward the top, lit by the fires.
	Art.vgrad(b, Rect2(0, 0, s.x, floor_y), STONE.darkened(0.55), STONE)
	var course := 22.0 * u
	for k in int(floor_y / course) + 1:
		var y := k * course
		b.rect(Rect2(0, y, s.x, 1.0), Color(0, 0, 0, 0.22))
		var off := (k % 2) * 34.0 * u
		var x := -off
		while x < s.x:
			b.rect(Rect2(x, y, 1.0, course), Color(0, 0, 0, 0.14))
			x += 68.0 * u
	# The windows: the middle one tall behind the throne (the home tower in
	# it), and a pair either side; the night sky glowing in the city's colour.
	var mid := Rect2(cx - 62.0 * u, h * 0.06, 124.0 * u, floor_y * 0.62)
	_window(b, mid, sky, String(lk.get("tower", "")), u, true)
	for sg in [-1.0, 1.0]:
		for k in 2:
			var wx: float = cx + sg * (195.0 + 170.0 * k) * u
			_window(b, Rect2(wx - 34.0 * u, h * 0.12, 68.0 * u, floor_y * 0.42), sky, "", u, false)
	# The floor: polished stone, its tiles running toward the throne, the
	# fires' glow on it.
	Art.vgrad(b, Rect2(0, floor_y, s.x, h - floor_y), FLOOR.darkened(0.2), FLOOR.darkened(0.6))
	for k in 7:
		var fy := floor_y + (h - floor_y) * pow(float(k) / 6.0, 1.6)
		b.rect(Rect2(0, fy, s.x, 1.0), Color(0, 0, 0, 0.3))
	for k in range(-9, 10):
		var top := Vector2(cx + k * 40.0 * u, floor_y)
		var bot := Vector2(cx + k * 110.0 * u, h)
		b.line(top, bot, Color(0, 0, 0, 0.22), 1.0)
	b.rect(Rect2(0, floor_y, s.x, 2.0 * u), Color(0, 0, 0, 0.5))
	# The carpet, up the middle to the steps, in the city's colour with a gilt edge.
	var cw0 := 60.0 * u
	var cw1 := 150.0 * u
	var steps_y := floor_y + (h - floor_y) * 0.16
	var carpet := PackedVector2Array([Vector2(cx - cw0, steps_y), Vector2(cx + cw0, steps_y), Vector2(cx + cw1, h), Vector2(cx - cw1, h)])
	b.fill(carpet, banner.darkened(0.45), Shade.CLOTH)
	b.line(carpet[0], carpet[3], Color(Art.GILT, 0.6), 2.0 * u)
	b.line(carpet[1], carpet[2], Color(Art.GILT, 0.45), 2.0 * u)
	# The pillars, either side, gilt at their capitals and feet.
	for sg in [-1.0, 1.0]:
		for k in 3:
			var px: float = cx + sg * (110.0 + 170.0 * k) * u
			_pillar(b, px, floor_y, h, trim, u)
	# The banners, hanging from the pillars' capitals, the city's crest on each.
	for sg in [-1.0, 1.0]:
		for k in 3:
			var bx: float = cx + sg * (110.0 + 170.0 * k) * u
			_banner(b, Vector2(bx, h * 0.03 + 16.0 * u), 36.0 * u, floor_y * 0.5, banner, u)
	# The dais: three steps, gilt-edged, and the throne on it.
	var dais_top := floor_y - 4.0 * u
	for k in 3:
		var sw := (150.0 - k * 24.0) * u
		var sy := steps_y - k * 9.0 * u
		var r := Rect2(cx - sw, sy - 9.0 * u, sw * 2.0, 9.0 * u)
		b.rect(r.grow(1.0), Art.OUTLINE)
		b.box(r, STONE.lightened(0.12 - k * 0.02), Shade.SLAB)
		b.rect(Rect2(r.position.x, r.position.y, r.size.x, 1.5 * u), Color(Art.GILT, 0.5))
		dais_top = r.position.y
	_throne(b, Vector2(cx, dais_top), u, banner)
	# The braziers either side of the dais, and their light.
	var flick := 0.88 + 0.12 * sin(_t * 7.3) * sin(_t * 2.9 + 1.0)
	for sg in [-1.0, 1.0]:
		var bp := Vector2(cx + sg * 190.0 * u, steps_y + 6.0 * u)
		_brazier(b, bp, u, lamp, flick)
	Art.light(b, Vector2(cx, dais_top - 40.0 * u), Vector2(260.0, 180.0) * u, Color(lamp, 0.12 * flick))
	b.flush(self)
	# The Noble before the throne, and the herald at the foot of the steps.
	if station != "" and not noble_look.is_empty():
		_figure(noble_look, Vector2(cx, dais_top - 2.0 * u), h * 0.44)
	if not herald_look.is_empty() and (beside.size.x <= 0.0 or cx - 150.0 * u > beside.end.x):
		_figure(herald_look, Vector2(cx - 128.0 * u, steps_y + 38.0 * u), h * 0.36, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# The edges darkened, and the words' band (flat and dark).
	var vg := UI.Draw.Batch.new()
	for k in 6:
		var a := 0.07 * (k + 1)
		var e := 24.0 * u * (6 - k)
		vg.rect(Rect2(0, 0, e, h), Color(0, 0, 0, a * 0.5))
		vg.rect(Rect2(s.x - e, 0, e, h), Color(0, 0, 0, a * 0.5))
	if stage > 0.0:
		Art.vgrad(vg, Rect2(0, h - 70.0 * u, s.x, 70.0 * u + 14.0), Color(Art.SHADOW, 0.0), Color(Art.SHADOW, 1.0))
		vg.rect(Rect2(0, h + 14.0, s.x, maxf(s.y - h - 14.0, 0.0)), Art.SHADOW)
	vg.flush(self)
	draws += 1


## A tall arched window in the wall: the night sky in the city's colour,
## stars, and in the throne's window the home tower; leaded panes, a stone
## frame lit on its left.
func _window(b, r: Rect2, sky: Color, tower: String, u: float, big: bool) -> void:
	var arch := PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + r.size.x * 0.5)])
	for j in 13:
		arch.append(Vector2(r.get_center().x, r.position.y + r.size.x * 0.5) + Vector2.from_angle(PI + PI * j / 12.0) * r.size.x * 0.5)
	arch.append(r.end)
	var frame := PackedVector2Array()
	for p in arch:
		frame.append(r.get_center() + (p - r.get_center()) * Vector2((r.size.x + 14.0 * u) / r.size.x, (r.size.y + 12.0 * u) / r.size.y))
	b.poly(frame, STONE.lightened(0.15), 1.6, Shade.SLAB)
	b.polygon(arch, Art.SKY[1])
	Art.vgrad(b, Rect2(r.position.x, r.position.y + r.size.y * 0.35, r.size.x, r.size.y * 0.65), Color(sky, 0.0), Color(sky, 0.45))
	for i in (14 if big else 5):
		var sp := r.position + Vector2(Art.rnd(i * 5 + int(r.position.x)) * r.size.x, Art.rnd(i * 11 + 3) * r.size.y * 0.6 + r.size.x * 0.2)
		if sp.y > r.position.y + r.size.x * 0.25 or absf(sp.x - r.get_center().x) < r.size.x * 0.3:
			b.rect(Rect2(sp, Vector2(1.5, 1.5)), Color(Art.STAR, 0.4 + 0.4 * Art.rnd(i)))
	if tower != "" and Towers.TOWERS.has(tower):
		StationView._near_tower(b, Vector2(r.get_center().x, r.end.y), r.size.y * 0.62, tower, _t)
	# Far hills along the sill.
	var hills := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	for i in 7:
		hills.append(Vector2(r.position.x + r.size.x * i / 6.0, r.end.y - (6.0 + 8.0 * Art.rnd(i + int(r.position.x))) * u))
	hills.append(r.end)
	b.polygon(hills, Art.NEAR)
	# The leading: a mullion, transoms.
	b.rect(Rect2(r.get_center().x - 1.5 * u, r.position.y, 3.0 * u, r.size.y), Color(0.06, 0.05, 0.07, 0.85))
	for k in 3:
		b.rect(Rect2(r.position.x, r.position.y + r.size.y * (0.35 + 0.22 * k), r.size.x, 2.0 * u), Color(0.06, 0.05, 0.07, 0.75))
	b.rect(Rect2(r.position.x - 9.0 * u, r.end.y, r.size.x + 18.0 * u, 6.0 * u), STONE.lightened(0.2))


## A pillar: a shaded round shaft, a gilt capital and a stepped foot.
func _pillar(b, x: float, floor_y: float, h: float, trim: Color, u: float) -> void:
	var w := 26.0 * u
	var col := STONE.lerp(trim, 0.35).lightened(0.08)
	b.rect(Rect2(x - w * 0.5 - 1.5, -10.0, w + 3.0, floor_y + 12.0), Art.OUTLINE)
	b.box(Rect2(x - w * 0.5, -10.0, w, floor_y + 10.0), col, Shade.TUBE)
	for k in 5:
		b.rect(Rect2(x - w * 0.5 + w * (0.18 + 0.16 * k), -10.0, 1.0, floor_y + 10.0), Color(0, 0, 0, 0.18))
	var cap := Rect2(x - w * 0.85, h * 0.03, w * 1.7, 12.0 * u)
	b.rect(cap.grow(1.0), Art.OUTLINE)
	b.box(cap, Art.GILT.darkened(0.15), Shade.METAL)
	var foot := Rect2(x - w * 0.8, floor_y - 12.0 * u, w * 1.6, 12.0 * u)
	b.rect(foot.grow(1.0), Art.OUTLINE)
	b.box(foot, col.lightened(0.1), Shade.SLAB)
	b.rect(Rect2(foot.position.x, foot.position.y, foot.size.x, 1.5 * u), Color(Art.GILT, 0.55))
	b.soft(Vector2(x + 6.0 * u, floor_y + 6.0 * u), Vector2(w * 1.2, 6.0 * u), Color(0, 0, 0, 0.35))


## A long banner from a gilt rod, in the city's colour, a swallowtail hem,
## a gilt border and the crest (a crown in a ring).
func _banner(b, top: Vector2, w: float, hh: float, col: Color, u: float) -> void:
	var r := Rect2(top.x - w * 0.5, top.y, w, hh)
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.get_center().x, r.end.y - w * 0.35), Vector2(r.position.x, r.end.y)])
	b.poly(pts, col.darkened(0.15), 1.4, Shade.CLOTH)
	for k in 3:
		var fx := r.position.x + w * (0.25 + 0.25 * k)
		b.line(Vector2(fx, r.position.y + 4.0), Vector2(fx, r.end.y - w * 0.2), Color(0, 0, 0, 0.14), 2.0 * u)
	b.line(Vector2(r.position.x + 4.0 * u, r.position.y + 4.0 * u), Vector2(r.position.x + 4.0 * u, r.end.y - 6.0 * u), Color(Art.GILT, 0.55), 1.5 * u)
	b.line(Vector2(r.end.x - 4.0 * u, r.position.y + 4.0 * u), Vector2(r.end.x - 4.0 * u, r.end.y - 6.0 * u), Color(Art.GILT, 0.45), 1.5 * u)
	var c := Vector2(r.get_center().x, r.position.y + hh * 0.34)
	b.disc(c, w * 0.3, col.darkened(0.45), Shade.BALL)
	b.arc(c, w * 0.3, 0.0, TAU, 24, Art.GILT, 2.0 * u)
	var k2 := w * 0.018
	var crown := PackedVector2Array()
	for q in [Vector2(-8, 5), Vector2(-9, -5), Vector2(-4, 0), Vector2(0, -8), Vector2(4, 0), Vector2(9, -5), Vector2(8, 5)]:
		crown.append(c + q * k2)
	b.polygon(crown, Art.GILT_HI)
	b.bar(Vector2(r.position.x - 8.0 * u, r.position.y), Vector2(r.end.x + 8.0 * u, r.position.y), Art.GILT, 4.0 * u, Shade.METAL)
	b.disc(Vector2(r.position.x - 8.0 * u, r.position.y), 3.5 * u, Art.GILT_HI, Shade.BALL)
	b.disc(Vector2(r.end.x + 8.0 * u, r.position.y), 3.5 * u, Art.GILT_HI, Shade.BALL)


## The throne on the dais: a tall gilt-framed back with a pointed crest,
## a cushion in the city's colour, carved arms.
func _throne(b, foot: Vector2, u: float, col: Color) -> void:
	var w := 92.0 * u
	var hh := 170.0 * u
	var back := PackedVector2Array([foot + Vector2(-w * 0.5, -36.0 * u), foot + Vector2(-w * 0.5, -hh * 0.82), foot + Vector2(-w * 0.2, -hh * 0.9), foot + Vector2(0, -hh),
		foot + Vector2(w * 0.2, -hh * 0.9), foot + Vector2(w * 0.5, -hh * 0.82), foot + Vector2(w * 0.5, -36.0 * u)])
	b.contact(foot + Vector2(4.0 * u, 0), w * 0.6, 0.45)
	b.poly(back, Art.GILT.darkened(0.25), 1.8, Shade.METAL)
	var inner := PackedVector2Array()
	for p in back:
		inner.append(foot + Vector2(0, -hh * 0.5) + (p - (foot + Vector2(0, -hh * 0.5))) * 0.8)
	b.fill(inner, col.darkened(0.3), Shade.CLOTH)
	for k in 3:
		for j in 2:
			b.disc(foot + Vector2((-0.18 + 0.36 * j) * w, -hh * (0.36 + 0.14 * k)), 2.2 * u, col.darkened(0.55), Shade.BALL)
	b.disc(foot + Vector2(0, -hh * 0.93), 6.0 * u, Art.GILT_HI, Shade.BALL)
	var seat := Rect2(foot + Vector2(-w * 0.62, -40.0 * u), Vector2(w * 1.24, 14.0 * u))
	b.rect(seat.grow(1.2), Art.OUTLINE)
	b.box(seat, col.darkened(0.1), Shade.CLOTH)
	for sg in [-1.0, 1.0]:
		var arm := Rect2(foot + Vector2(sg * w * 0.62 - (14.0 * u if sg > 0 else 0.0), -66.0 * u), Vector2(14.0 * u, 66.0 * u))
		b.rect(arm.grow(1.2), Art.OUTLINE)
		b.box(arm, Art.GILT.darkened(0.3), Shade.METAL)
		b.disc(Vector2(arm.get_center().x, arm.position.y), 8.0 * u, Art.GILT.darkened(0.1), Shade.BALL)


## A brazier on a tripod: a shaded iron bowl, coals and a flickering flame,
## its light on the wall and floor.
func _brazier(b, foot: Vector2, u: float, lamp: Color, flick: float) -> void:
	b.contact(foot, 18.0 * u, 0.4)
	for sg in [-1.0, 0.0, 1.0]:
		b.stroke(foot + Vector2(sg * 12.0 * u, 0), foot + Vector2(sg * 5.0 * u, -38.0 * u), Art.IRON.lightened(0.15), 3.0 * u)
	var bowl := PackedVector2Array([foot + Vector2(-20, -50) * u, foot + Vector2(20, -50) * u, foot + Vector2(13, -36) * u, foot + Vector2(-13, -36) * u])
	b.poly(bowl, Art.IRON.lightened(0.2), 1.4, Shade.METAL)
	b.oval(foot + Vector2(0, -50.0 * u), Vector2(19.0, 4.0) * u, 0.0, lamp.darkened(0.4), Shade.SOFT)
	var tip := foot + Vector2(0, -50.0 * u - 26.0 * u * flick)
	Art.light(b, foot + Vector2(0, -64.0 * u), Vector2(120.0, 100.0) * u, Color(lamp, 0.22 * flick))
	b.polygon(PackedVector2Array([foot + Vector2(-13, -51) * u, tip + Vector2(-2.0 * u, 6.0 * u), tip, foot + Vector2(13, -51) * u]), Color(lamp, 0.85))
	b.polygon(PackedVector2Array([foot + Vector2(-6, -51) * u, foot + Vector2(0, -51.0 * u - 16.0 * u * flick), foot + Vector2(6, -51) * u]), lamp.lightened(0.5))


## A person from the front (appearance.gd's figure, about 290 tall round the
## waist), standing with their feet at `feet`, `tall` high.
func _figure(lk: Dictionary, feet: Vector2, tall: float, staff := false) -> void:
	var k := tall / 290.0
	var at := feet - Vector2(0, 140.0 * k)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var sb := UI.Draw.Batch.new()
	sb.contact(feet + Vector2(6.0 * k, 0), 60.0 * k, 0.45)
	if staff:
		sb.stroke(feet + Vector2(52.0 * k, 4.0 * k), feet + Vector2(58.0 * k, -300.0 * k), Art.WALNUT.lightened(0.2), 6.0 * k)
		sb.disc(feet + Vector2(58.0 * k, -306.0 * k), 9.0 * k, Art.GILT, Shade.BALL)
	sb.flush(self)
	draw_set_transform_matrix(Transform2D(0.0, Vector2(k, k), 0.0, at))
	var fb := UI.Draw.Batch.new()
	Appearance.draw_front(fb, lk)
	fb.flush(self)
