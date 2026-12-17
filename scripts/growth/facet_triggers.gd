extends RefCounted
## The Triggers after Echo of the Body (facets.gd holds their words and
## numbers, RULES and LOOK): Reaping, Sentinel, Encore, Last Stand,
## Heartbeat. Each fires through facets.gd trigger_cast, the same way as an
## Echo: free, at a share of its strength (RULES "<name>_power"), aimed at
## the foe that set it off, your aim put back after, its worth noted for
## itself alone (no growth, strain or essence); then its own wait. Each shows
## its own way in the mark's colour (show), and what waits to fire is drawn
## on the climber (draw_on: Sentinel's eye, Encore's pips, Heartbeat's ring).
##   Reaping     a foe dying within RULES "reap_reach" of you: toward the
##               nearest other foe; a scythe of light from the fallen to you.
##   Sentinel    you haven't cast the mark for "sentinel_rest": an eye opens
##               over your head, watching the nearest foe; one stepping within
##               "sentinel_reach" sets it off at that foe.
##   Encore      every "encore_every" casts of the mark (yours, not free
##               ones): a free copy "encore_delay" later at full strength.
##   Last Stand  a blow that leaves you under "stand_at" of your health: at
##               full strength toward who struck you; a red heartbeat pulse.
##   Heartbeat   while an aware foe is within "heart_reach": every
##               "heart_every" seconds toward the nearest foe; a thin ring
##               round you closes as the beat comes.

const F := preload("res://scripts/growth/facets.gd")
const FX := preload("res://scripts/draw/spell_fx.gd")

var f  # the facets (main.facets)
var main
var encore_n := {}  # part -> casts counted toward its next Encore
var last_cast := {}  # part -> the clock at its last cast (Sentinel rests after it)
var beat := {}  # part -> Heartbeat's seconds toward its next beat
var eye := {}  # part -> where Sentinel's open eye looks (a direction)
var on := {}  # part -> its Trigger (refreshed each tick)


func _init(facets) -> void:
	f = facets
	main = facets.main


func clear() -> void:
	encore_n = {}
	last_cast = {}
	beat = {}
	eye = {}
	on = {}


## The marks with Trigger `id` on.
func _with(p, id: String) -> Array:
	var out: Array = []
	if p == null or not is_instance_valid(p):
		return out
	for part in p.bonds:
		if String(f.active(String(part)).get("trigger", "")) == id:
			out.append(String(part))
	return out


## Can the mark on `part` fire by itself now?
func _ready_to(p, part: String) -> bool:
	var b = p.bonds.get(part)
	return b != null and float(f.echo_cd.get(part, 0.0)) <= 0.0 and not b.paralyzed and not bool(b.spell().get("passive", false))


static func _nearest(main, at: Vector2, reach: float, aware := false):
	var best = null
	var bd := INF
	for e in main.targets():
		if e.dead or (aware and not bool(e.get("aware"))):
			continue
		var d: float = e.global_position.distance_to(at) - float(e.radius)
		if d < reach and d < bd:
			bd = d
			best = e
	return best


## A cast of yours (facets.gd cast, not a free one): Sentinel's rest starts
## again; Encore counts it, and on its third a free copy follows.
func on_cast(p, part: String) -> void:
	last_cast[part] = f.clock
	if String(f.active(part).get("trigger", "")) != "encore":
		return
	encore_n[part] = int(encore_n.get(part, 0)) + 1
	if int(encore_n[part]) < int(F.RULES["encore_every"]):
		return
	encore_n[part] = 0
	FX.later(main, float(F.RULES["encore_delay"]), func():
		if is_instance_valid(p) and not p.dead:
			f.trigger_cast(p, part, "encore", float(F.RULES["encore_power"]), _nearest(main, p.global_position + p.aim * 120.0, 400.0)))


## Each tick: Sentinel watches, Heartbeat beats.
func tick(p, delta: float) -> void:
	on = {}
	for part in p.bonds:
		var t := String(f.active(String(part)).get("trigger", ""))
		if t != "":
			on[String(part)] = t
	for part in on:
		match String(on[part]):
			"sentinel":
				_sentinel(p, part)
			"heartbeat":
				_heartbeat(p, part, delta)


## Sentinel: armed once the mark has rested; the eye watches the nearest
## foe; one within reach sets it off at that foe.
func _sentinel(p, part: String) -> void:
	var armed: bool = _ready_to(p, part) and f.clock - float(last_cast.get(part, -999.0)) >= float(F.RULES["sentinel_rest"]) and not p.dead
	if not armed:
		eye.erase(part)
		return
	var near = _nearest(main, p.global_position, 240.0)
	var was: Vector2 = eye.get(part, Vector2.ZERO)
	eye[part] = (near.global_position - p.global_position).normalized() if near != null else was * 0.9
	if near != null and near.global_position.distance_to(p.global_position) - float(near.radius) < float(F.RULES["sentinel_reach"]):
		if f.trigger_cast(p, part, "sentinel", float(F.RULES["sentinel_power"]), near):
			eye.erase(part)


## Heartbeat: in a fight (an aware foe within reach), the beat builds; at
## its full it casts toward the nearest foe. Out of a fight it fades back.
func _heartbeat(p, part: String, delta: float) -> void:
	var foe = _nearest(main, p.global_position, float(F.RULES["heart_reach"]), true)
	if foe == null or p.dead:
		beat[part] = maxf(0.0, float(beat.get(part, 0.0)) - delta * 2.0)
		return
	beat[part] = float(beat.get(part, 0.0)) + delta
	if float(beat[part]) >= float(F.RULES["heart_every"]):
		beat[part] = 0.0
		f.trigger_cast(p, part, "heartbeat", float(F.RULES["heart_power"]), foe)


## A foe fell (facets.gd _work): Reaping, when it fell near you.
func fell(p, fl: Dictionary) -> void:
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var at: Vector2 = fl["at"]
	if at.distance_to(p.global_position) > float(F.RULES["reap_reach"]):
		return
	for part in _with(p, "reaping"):
		if not _ready_to(p, part):
			continue
		var next = _nearest(main, p.global_position, 520.0)
		if next == null:
			continue
		if f.trigger_cast(p, part, "reaping", float(F.RULES["reap_power"]), next):
			_scythe(at, p, p.bonds[part].color())


## You were struck and live (player.gd receive_attack): Last Stand, when
## the blow left you under RULES "stand_at" of your health.
func hurt(p, source) -> void:
	if p == null or not is_instance_valid(p) or p.dead or p.hp >= p.max_health() * float(F.RULES["stand_at"]):
		return
	for part in _with(p, "last_stand"):
		var at = source if is_instance_valid(source) and source is Node2D and "dead" in source and not source.dead else _nearest(main, p.global_position, 400.0)
		f.trigger_cast(p, part, "last_stand", float(F.RULES["stand_power"]), at)


# --- how each shows ----------------------------------------------------------------------------

## A Trigger fires (facets.gd trigger_cast, before the cast): Echo and
## Encore's afterimage of you casting it, the mark's sigil and a chime;
## Sentinel's eye snapping to the foe; Last Stand's red heartbeat; Heartbeat's
## ring closing into a flash; Reaping's scythe is drawn where the foe fell.
func show(p, b, part: String, id: String, toward) -> void:
	var col: Color = b.color()
	var k := F.loud()
	match id:
		"echo":
			f._echo_show(p, b, part)
		"encore":
			f._echo_show(p, b, part)
			main.sfx("chime", 1.5, -4.0, 0.0)
		"reaping":
			main.sfx("swing_heavy", 0.75, -4.0)
			main.sfx("chime", 0.9, -6.0, 0.0)
		"sentinel":
			var c: Vector2 = p.global_position + Vector2(0, -50.0 - p.jump_height())
			var to: Vector2 = toward.global_position if is_instance_valid(toward) and toward is Node2D else c + p.aim * 80.0
			F._glow(main, 0.3, func(bt, it):
				var g: float = 1.0 - clampf(float(it["age"]) / 0.3, 0.0, 1.0)
				F._wedge(bt, c, to, 10.0 * g + 2.0, Color(col.lightened(0.4), 0.85 * g * k))
				bt.dot(c, 16.0 * g + 4.0, Color(col, 0.5 * g * k))
				bt.dot(to, 14.0 * g, Color(1.0, 1.0, 1.0, 0.7 * g * k)))
			main.light_flash(c, col, 1.0, 1.6, 0.2)
			main.sfx("eye_open", 1.3, -4.0)
		"last_stand":
			var red := Color(1.0, 0.22, 0.2)
			F._glow(main, 0.9, func(bt, it):
				if not is_instance_valid(p):
					return
				var at: Vector2 = p.global_position
				for q in 2:
					var g: float = clampf((float(it["age"]) - q * 0.32) / 0.5, 0.0, 1.0)
					if g <= 0.0 or g >= 1.0:
						continue
					F._ring(bt, at, lerpf(20.0, 120.0, ease(g, 0.4)), 12.0 * (1.0 - g) + 2.0, Color(red, 0.75 * (1.0 - g) * k), 40)
				bt.dot(at, 50.0, Color(red, 0.22 * (1.0 - clampf(float(it["age"]) / 0.9, 0.0, 1.0)) * k)))
			main.light_flash(p.global_position, red, 1.6, 1.8, 0.4)
			main.shake(5.0 * k)
			main.sfx("heartbeat", 0.7, 0.0, 0.0)
			main.sfx("crit", 0.6, -8.0)
		"heartbeat":
			var at0: Vector2 = p.global_position
			F._glow(main, 0.3, func(bt, it):
				var g: float = clampf(float(it["age"]) / 0.3, 0.0, 1.0)
				var at: Vector2 = p.global_position if is_instance_valid(p) else at0
				F._ring(bt, at, lerpf(18.0, 70.0, ease(g, 0.4)), 8.0 * (1.0 - g) + 1.5, Color(col.lightened(0.3), 0.85 * (1.0 - g) * k), 36))
			main.light_flash(at0, col, 1.0, 1.2, 0.2)
			main.sfx("heartbeat", 1.0, -5.0, 0.0)


## Reaping's look: a scythe-arc of light sweeping from the fallen foe to you.
func _scythe(from: Vector2, p, col: Color) -> void:
	var k := F.loud()
	var to: Vector2 = p.global_position
	var mid := (from + to) * 0.5 + (to - from).orthogonal().normalized() * from.distance_to(to) * 0.35
	var life := 0.45
	F._glow(main, life, func(bt, it):
		var g: float = clampf(float(it["age"]) / life, 0.0, 1.0)
		var head := ease(g * 1.4, 0.5)
		var spine := PackedVector2Array()
		var widths := PackedFloat32Array()
		var n := 14
		for i in n:
			var t := float(i) / (n - 1) * clampf(head, 0.0, 1.0)
			var a := from.lerp(mid, t)
			var b := mid.lerp(to, t)
			spine.append(a.lerp(b, t))
			widths.append(16.0 * sin(float(i) / (n - 1) * PI) * (1.0 - g * 0.6) + 1.0)
		F._ribbon(bt, spine, widths, Color(col, 0.0), Color(col.lightened(0.4), 0.85 * (1.0 - g) * k))
		bt.dot(from, 20.0 * (1.0 - g), Color(col, 0.45 * (1.0 - g) * k)))
	main.light_flash(from, col, 1.0, 1.4, 0.25)


## Drawn on the climber (facets.gd draw_on, local, into its batch): an eye
## over your head while Sentinel is armed (its pupil on the nearest foe);
## Encore's pips by the mark, filling as you cast; Heartbeat's thin ring
## closing round you as the beat comes.
func draw_on(p, bt, k: float) -> void:
	if on.is_empty():
		return
	var lift := Vector2(0, -p.jump_height())
	var n_eye := 0
	var t := Time.get_ticks_msec() * 0.001
	for part in on:
		var b = p.bonds.get(part)
		if b == null:
			continue
		var col: Color = b.color()
		match String(on[part]):
			"sentinel":
				if not eye.has(part):
					continue
				var c := lift + Vector2(22.0 * n_eye, -50.0)
				n_eye += 1
				var s := float(F.LOOK["eye_size"])
				var lid := PackedVector2Array()
				for i in 9:
					var a := PI * i / 8.0
					lid.append(c + Vector2(-cos(a) * s * 1.6, -sin(a) * s * 0.9))
				for i in range(1, 8):
					var a := PI * i / 8.0
					lid.append(c + Vector2(cos(a) * s * 1.6, sin(a) * s * 0.9))
				bt.dot(c, s * 2.2, Color(col, 0.16 * k))
				bt.polygon(lid, Color(0.06, 0.05, 0.08, 0.85))
				lid.append(lid[0])
				bt.polyline(lid, Color(col.lightened(0.4), 0.95 * k), 2.0)
				var look: Vector2 = eye[part]
				var iris := c + look * s * 0.45
				bt.dot(iris, s * 0.62, Color(col, 0.95))
				bt.dot(iris, s * 0.28, Color(0.02, 0.02, 0.04, 1.0))
				bt.dot(iris + Vector2(-1.5, -1.5), 1.4, Color(1.0, 1.0, 1.0, 0.9))
			"encore":
				var at: Vector2 = lift + p._mark_anchor(part, p.aim.orthogonal()) + Vector2(0, -14.0)
				var got := int(encore_n.get(part, 0))
				var every := int(F.RULES["encore_every"])
				for i in every:
					var pip := at + Vector2((float(i) - (every - 1) * 0.5) * 8.0, 0.0)
					bt.dot(pip, 3.6, Color(0.05, 0.05, 0.08, 0.7))
					bt.dot(pip, 2.6, Color(col.lightened(0.35), 0.95) if i < got else Color(col, 0.3))
			"heartbeat":
				var fr := clampf(float(beat.get(part, 0.0)) / float(F.RULES["heart_every"]), 0.0, 1.0)
				if fr <= 0.02:
					continue
				var r := lerpf(68.0, 20.0, fr)
				var thump := 1.0 + 0.06 * maxf(0.0, sin(t * 7.0)) * fr
				bt.polyline(F._arc_pts(lift, r * thump, 0.0, TAU, 36), Color(col.lightened(0.2), (0.15 + 0.6 * fr) * k), 1.5 + 1.5 * fr)
