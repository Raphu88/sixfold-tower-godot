extends Control
## The climber, drawn like the one in the tower (hooded, cloaked, outlined
## and shaded) but facing you, with each mark glowing on its body part in
## the bond's colour and a thin ring of the essence settled there. Unmarked
## parts are dark sockets; where the next mark is forming, a gold one.

const Appearance := preload("res://scripts/draw/appearance.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Bonds := preload("res://scripts/growth/bonds.gd")
const UnboundRef := preload("res://scripts/growth/unbound.gd")
const MakersRef := preload("res://scripts/story/makers.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const AnimRef := preload("res://scripts/draw/anim.gd")
var main

const ORDER := ["brow", "throat", "heart", "back", "hand", "legs"]  # top to bottom, as on the body
## Where each mark sits on the figure (it's about 290 tall, centred).
const SPOTS := {
	"brow": Vector2(0, -110), "throat": Vector2(0, -77), "heart": Vector2(-11, -47),
	"back": Vector2(24, -36), "hand": Vector2(-50, 9), "legs": Vector2(-11, 62),
}
const LEFT := ["heart", "hand", "legs"]  # labelled on the left
const LABEL_Y := {"brow": -124, "throat": -84, "back": -40, "heart": -52, "hand": 8, "legs": 62}

func _process(_delta: float) -> void:
	queue_redraw()  # the marks glow and pulse

## A mark that has grown a step since last seen (essence drunk, a tincture, a
## stair's banking) flares: a ring swelling out and rays turning (anim.gd "grow").
var _steps := {}  # part -> the step its mark was last seen at
var _grown := {}  # part -> when (msec) it last grew

func _note_growth() -> void:
	var prof = main.profile
	var now := Time.get_ticks_msec()
	for part in prof.bonds:
		var st: int = prof.step_for_xp(float(prof.bonds[part]["xp"]))
		if _steps.has(part) and st > int(_steps[part]):
			_grown[part] = now
		_steps[part] = st

func _flourish(k: float, c: Vector2) -> void:
	_note_growth()
	if _grown.is_empty():
		return
	var now := Time.get_ticks_msec()
	var span: float = AnimRef.num("grow", "time") * 1000.0
	for part in _grown.keys():
		var age := float(now - int(_grown[part]))
		if age > span or not main.profile.bonds.has(part):
			_grown.erase(part)
			continue
		var e := age / span
		var at: Vector2 = c + SPOTS[part] * k
		var col: Color = Bonds.BONDS[main.profile.bonds[part]["id"]]["color"]
		var reach: float = AnimRef.num("grow", "reach") * k * (1.0 - (1.0 - e) * (1.0 - e))
		var fade := 1.0 - e
		draw_arc(at, reach, 0.0, TAU, 32, Color(col.lightened(0.4), 0.8 * fade), 2.5 * k + 1.0, true)
		draw_arc(at, reach * 0.6, 0.0, TAU, 24, Color(col.lightened(0.6), 0.5 * fade), 1.5, true)
		for i in int(AnimRef.num("grow", "rays")):
			var a := TAU * float(i) / AnimRef.num("grow", "rays") + e * 1.5
			draw_line(at + Vector2.from_angle(a) * reach * 0.5, at + Vector2.from_angle(a) * reach * (0.9 + 0.3 * e), Color(1.0, 0.95, 0.8, 0.8 * fade), 1.5, true)
		draw_circle(at, 8.0 * k * (1.0 + e), Color(col.lightened(0.5), 0.35 * fade))

func _draw() -> void:
	var font := UI.font("display")
	var k := minf(size.y / 292.0, size.x / 316.0)
	var c := Vector2(size.x * 0.5, size.y * 0.5 + 4.0 * k)
	var t := Time.get_ticks_msec() / 1000.0
	draw_set_transform(c, 0.0, Vector2(k, k))
	var b := UI.Draw.Batch.new()
	_backdrop(b)
	_figure(b, main.climbers.dressed_look())  # (in what you wear: gear_look.gd)
	MakersRef.core_figure_into(b, main.profile, SPOTS, t)  # (a core mark, beneath the marks)
	var unbound: bool = UnboundRef.is_on(main.profile)
	for part in ORDER:
		if unbound:
			_veins(b, part, t)  # (the Unbound: veins of raw essence)
		else:
			_mark(b, part, t)
	b.flush(self)
	_flourish(k, c)  # (a mark that has just grown: a ring and rays)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Names beside the marks, on leader lines.
	var prof = main.profile
	for part in ORDER:
		var info: Dictionary = prof.bonds.get(part, {})
		var side := -1.0 if part in LEFT else 1.0
		var at: Vector2 = c + SPOTS[part] * k
		var ly: float = c.y + float(LABEL_Y[part]) * k
		var col_x := c.x + side * 78.0 * k
		var line_col := Color(1, 1, 1, 0.16)
		draw_polyline(PackedVector2Array([at + Vector2(side * 9.0 * k, 0), Vector2(col_x - side * 6.0, ly), Vector2(col_x, ly)]), line_col, 1.0, true)
		var name: String = Bonds.PART_NAMES[part]
		var sub := "unmarked"
		var sub_col := UI.FAINT
		if UnboundRef.is_on(prof):
			# (a Node: its level once awake; a sleeping one shows no numbers)
			sub = ("level %d" % UnboundRef.level(prof, part)) if UnboundRef.awake(prof, part) else (String(UnboundRef.TEXT["sealed"]) if UnboundRef.sealed(prof, part) else "asleep")
			sub_col = _vein_col(part, t) if UnboundRef.awake(prof, part) else UI.FAINT
		elif not info.is_empty():
			var data: Dictionary = Bonds.BONDS[info["id"]]
			sub = data["name"]
			sub_col = data["color"] if not info.get("faint", false) else Color(data["color"], 0.6)
		elif main.player != null and prof.bonds.size() < 6 and main.intake.leading_part() == part:
			sub = "forming"
			sub_col = Color(UI.GOLD, 0.8)
		if part == "back":
			name = "Back (behind)"
		# The part and its mark are names (the gothic face); "unmarked" and
		# the like are plain words.
		var sf: Font = font if not info.is_empty() else UI.font("body")
		var small := k < 0.8
		var ns := 15 if small else 16
		var ss := 13 if small else 14
		var w1 := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x
		var w2 := sf.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
		var x1 := col_x + 4.0 if side > 0.0 else col_x - 4.0 - w1
		var x2 := col_x + 4.0 if side > 0.0 else col_x - 4.0 - w2
		draw_string_outline(font, Vector2(x1, ly + 3.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, 3, Color(0, 0, 0, 0.6))
		UI.draw_text(self, font, Vector2(x1, ly + 3.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, UI.TEXT if not info.is_empty() else UI.DIM)
		UI.draw_text(self, sf, Vector2(x2, ly + (15.0 if small else 18.0)), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, sub_col)

func _backdrop(b) -> void:
	for i in 6:
		b.dot(Vector2(0, -12), 150.0 - i * 20.0, Color(0.55, 0.5, 0.7, 0.022))
	var prof = main.profile
	if prof.path != "":
		# Your shadow holds your path's flow (secret.gd): faint before its first step.
		Secret.draw_shadow(b, Vector2(0, 124), 38.0, prof.path, prof.flow_step(), Time.get_ticks_msec() * 0.001, 1.0, 0.24)
		return
	b.polygon(UI.Draw.oval(Vector2(0, 126), Vector2(74, 12), 24), Color(0, 0, 0, 0.3))
	b.polygon(UI.Draw.oval(Vector2(0, 126), Vector2(48, 7), 24), Color(0, 0, 0, 0.3))

static func _p(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		out.append(Vector2(pts[i], pts[i + 1]))
	return out


## The climber picker's figure: the climber screen's drawing in a slot's
## look, with a soft light on each mark in its bond's colour.
static func figure_into(b, look: Dictionary, bonds: Dictionary) -> void:
	_figure(b, look)
	for part in bonds:
		var info: Dictionary = bonds[part]
		if not SPOTS.has(part) or not Bonds.BONDS.has(info.get("id", "")):
			continue
		var col: Color = Bonds.BONDS[info["id"]]["color"]
		var a := 0.5 if bool(info.get("faint", false)) else 1.0
		UI.glow_into(b, SPOTS[part], 22.0, col, 1.6 * a)
		b.dot(SPOTS[part], 6.0, Color(col.lightened(0.35), 0.9 * a))

## The figure, in a frame about 290 tall centred on the waist, lit from
## the top-left, in the climber's look (appearance.gd look(); drawn in
## layers by appearance.gd draw_front, which the appearance page's
## preview, the book and the climber picker share).
static func _figure(b, look: Dictionary) -> void:
	Appearance.draw_front(b, look)

## The Unbound: veins of raw essence from the part, in its main colour,
## more and brighter with its level; hot with strain; raw essence after an eruption.
func _veins(b, part: String, t: float) -> void:
	var prof = main.profile
	var at: Vector2 = SPOTS[part]
	if UnboundRef.sealed(prof, part):
		load("res://scripts/growth/node_seal.gd").draw_seal(b, at)  # (a sealed Node: an iron seal over it)
		return
	if not UnboundRef.awake(prof, part):
		b.dot(at, 3.0, Color(0.7, 0.68, 0.8, 0.25))  # (a sleeping Node: a faint dim seed)
		return
	var lv := UnboundRef.level(prof, part)
	var col := _vein_col(part, t)
	UI.glow_into(b, at, 10.0 + 2.2 * lv, col, 0.35 + 0.12 * lv)
	var n := 3 + lv
	var length := 8.0 + 1.6 * lv
	for i in n:
		var ang := float(i) * 2.399 + float(hash(part) % 40) * 0.1
		var p0 := at
		var p1 := at + Vector2.from_angle(ang) * length * 0.5 + Vector2.from_angle(ang + 1.5) * 2.5
		var p2 := at + Vector2.from_angle(ang + 0.3) * length
		var p3 := p1 + Vector2.from_angle(ang - 0.9) * length * 0.35
		b.line(p0, p1, Color(col, 0.75), 1.8)
		b.line(p1, p2, Color(col, 0.55), 1.3)
		b.line(p1, p3, Color(col, 0.4), 1.0)
	b.dot(at, 3.0 + 0.3 * lv, col.lightened(0.3))
	var run = main.unbound
	if run != null and run.glow.has(part):
		for i in 6:
			var ma := t * 3.0 + float(i) * TAU / 6.0
			b.dot(at + Vector2.from_angle(ma) * 14.0, 2.0, Color(0.92, 0.9, 1.0, 0.85))

func _vein_col(part: String, t: float) -> Color:
	var run = main.unbound
	if run != null:
		return run.vein_color(main.profile, part, t)
	return UI.TEXT

func _mark(b, part: String, t: float) -> void:
	var prof = main.profile
	var at: Vector2 = SPOTS[part]
	var info: Dictionary = prof.bonds.get(part, {})
	# The essence settled here: a thin ring, a share for each type.
	var pd: Dictionary = prof.part_density.get(part, {})
	var total := 0.0
	for e in pd:
		total += float(pd[e])
	if info.is_empty():
		var lead: bool = main.player != null and prof.bonds.size() < 6 and main.intake.leading_part() == part
		if lead:
			UI.glow_into(b, at, 22.0, UI.GOLD, 0.7 + 0.4 * sin(t * 3.0))
		UI.socket_into(b, at, 5.5, main.intake.soak_fraction(part) if lead else 0.0)
	else:
		var data: Dictionary = Bonds.BONDS[info["id"]]
		var col: Color = data["color"]
		var faint: bool = info.get("faint", false)
		var pulse := 0.75 + 0.25 * sin(t * 2.2 + at.y * 0.05)
		UI.glow_into(b, at, 30.0 * (0.7 if faint else 1.0), col, (0.9 if faint else 1.8) * pulse)
		b.dot(at, 9.4, Color(UI.OUTLINE, 0.9))
		b.dot(at, 8.0, col.darkened(0.7))
		UI.emblem_into(b, at, 6.4 if not faint else 5.0, data["affinity"], col.lightened(0.12 * pulse), 0.0)
	if total > 0.0:
		var a0 := -PI / 2.0
		for e in pd:
			var sweep := TAU * float(pd[e]) / total
			b.arc(at, 12.5, a0 + 0.06, a0 + sweep - 0.06, 10, Essence.color(e), 2.2)
			a0 += sweep
