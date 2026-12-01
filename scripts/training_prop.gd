extends "res://scripts/dummy.gd"
## The training floor's struck things (training_floor.gd), each a practice
## dummy underneath (it takes every hit and never falls, counts for nothing)
## with its own look and its own answer to a blow:
##   shield   a dummy behind a tower shield: plain blows clang off ("Blocked"),
##            only a combo's finisher (a heavy blow) breaks the shield
##   bell     a bronze bell on a frame: each blow rings it, the ring fades;
##            fists ring it most (they're the fastest), a heavy weapon
##            barely; rung to full, it sounds out
##   target   an archery target on a stand (across a gap: only a shot reaches)
## Drawn in code with the shading toolkit; colours are PROP_LOOK, numbers
## PROP_RULES.

static var PROP_LOOK := {
	"shield": Color(0.42, 0.3, 0.2), "shield_rim": Color(0.6, 0.6, 0.66), "boss": Color(0.78, 0.66, 0.36),
	"bronze": Color(0.72, 0.52, 0.24), "bronze_hi": Color(0.95, 0.8, 0.45), "frame": Color(0.36, 0.24, 0.14),
	"face": Color(0.93, 0.88, 0.74), "red": Color(0.78, 0.22, 0.2), "blue": Color(0.28, 0.45, 0.72), "gold": Color(0.98, 0.8, 0.32),
}
## The bell: what a blow of each weapon adds to its ring (of 1), how fast the
## ring fades a second; the default for any weapon not listed.
static var PROP_RULES := {"ring": {"fists": 0.2, "default": 0.06}, "fade": 0.28}
static var PROP_TEXT := {"blocked": "Blocked", "broken": "Guard broken!", "full": "It rings out!"}

var look := "shield"
var broken := false  # (the shield's)
var ring := 0.0  # (the bell's, 0..1)
var rung := false  # (rung to full once)
var full_hits := 0  # heavy blows that broke it / shots that struck it (training_floor.gd)
var last_weapon := ""
var want := ""  # (the shield's) the weapon whose finisher breaks it ("" any)
var active := false  # (the bell's) rung only once its part is on


## A prop of `kind` ("shield", "bell" or "target"). Call before adding it.
func setup_prop(room, kind: String) -> void:
	setup_dummy(room)
	look = kind
	radius = 17.0 if kind != "bell" else 16.0
	weight = 50.0


func _physics_process(delta: float) -> void:
	super(delta)
	if look == "bell" and not rung:
		ring = maxf(0.0, ring - float(PROP_RULES["fade"]) * delta)
	if look == "bell" and ring > 0.0:
		_redraw()


func take_hit(amount: float, dir: Vector2, force := 140.0, heavy := false, _pierce := false) -> void:
	var p = main.player
	last_weapon = String(p.weapon) if p != null else ""
	match look:
		"shield":
			if not broken and (not heavy or (want != "" and last_weapon != want)):
				hits_taken += 1
				flash = 0.08
				wobble = 0.5
				main.fx_text(global_position + Vector2(0, -radius - 14.0), PROP_TEXT["blocked"], Color(0.8, 0.82, 0.9))
				main.fx_burst(global_position + dir * -8.0, -dir, PROP_LOOK["shield_rim"], 5, 120.0)
				main.sfx("hit_armor", 1.1, -6.0, 0.0)
				return
			if not broken and heavy:
				broken = true
				full_hits += 1
				main.fx_text(global_position + Vector2(0, -radius - 18.0), PROP_TEXT["broken"], PROP_LOOK["gold"])
				main.fx_burst(global_position, dir, PROP_LOOK["shield"], 16, 220.0)
				main.sfx("hit_heavy", 0.8, -2.0, 0.0)
				main.shake(4.0)
		"bell":
			if not active:
				main.sfx("hit_blunt", 0.6, -10.0, 0.0)  # (a dull knock: its turn hasn't come)
			elif not rung:
				var table: Dictionary = PROP_RULES["ring"]
				ring = minf(1.0, ring + float(table.get(last_weapon, table["default"])))
				main.sfx("chime", 0.55 + ring * 0.7, -10.0 + ring * 6.0, 0.0)
				if ring >= 1.0 and last_weapon == "fists":
					rung = true
					main.fx_text(global_position + Vector2(0, -radius - 22.0), PROP_TEXT["full"], PROP_LOOK["bronze_hi"])
					main.fx_ring(global_position, PROP_LOOK["bronze_hi"], 90.0, 0.6, 4.0)
					main.sfx("clear", 1.3, -2.0, 0.0)
				elif ring >= 1.0:
					ring = 0.92  # (only fists keep it at full: a heavy weapon is too slow)
		"target":
			full_hits += 1
	super(amount, dir, force * 0.3, heavy, _pierce)


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 7)
	var tint := clampf(flash / 0.12, 0.0, 1.0) * 0.6
	var b := Draw.Batch.new()
	b.contact(Vector2(0, radius * 0.8), radius * 1.1)
	match look:
		"shield":
			var lean := wobble * 0.2 * sin(t * 22.0)
			var xf := Transform2D(lean, Vector2.ZERO)
			var post: Color = LOOK["post"]
			b.bar(xf * Vector2(0, radius * 0.7), xf * Vector2(0, -radius * 1.6), post, 5.0)
			b.ball(xf * Vector2(0, -radius * 0.2), radius * 0.8, LOOK["sack"].lerp(Color.WHITE, tint))
			b.ball(xf * Vector2(0, -radius * 1.3), radius * 0.45, LOOK["straw"].lerp(Color.WHITE, tint))
			if not broken:
				# The tower shield: a tall rounded board, iron rimmed, a boss in its middle.
				var c: Vector2 = xf * Vector2(0, radius * 0.1)
				var pts := PackedVector2Array()
				for i in 14:
					var a := TAU * float(i) / 14.0
					pts.append(c + Vector2(cos(a) * radius * 0.95, sin(a) * radius * 1.25))
				b.poly(pts, PROP_LOOK["shield"].lerp(Color.WHITE, tint), 2.0, Draw.Shade.WOOD)
				b.rim(pts, PROP_LOOK["shield_rim"], 2.0)
				b.disc(c, radius * 0.32, PROP_LOOK["boss"], Draw.Shade.METAL)
			else:
				# Its halves on the floor.
				b.poly(PackedVector2Array([Vector2(-radius * 1.6, radius * 0.4), Vector2(-radius * 0.5, radius * 0.1), Vector2(-radius * 0.7, radius * 0.9)]), PROP_LOOK["shield"].darkened(0.2), 1.6, Draw.Shade.WOOD)
				b.poly(PackedVector2Array([Vector2(radius * 1.5, radius * 0.6), Vector2(radius * 0.6, radius * 0.2), Vector2(radius * 0.9, radius * 1.0)]), PROP_LOOK["shield"].darkened(0.2), 1.6, Draw.Shade.WOOD)
		"bell":
			var swing := sin(t * 14.0) * ring * 0.35 + wobble * 0.15 * sin(t * 20.0)
			var fr: Color = PROP_LOOK["frame"]
			b.bar(Vector2(-radius * 1.3, radius * 0.8), Vector2(-radius * 1.3, -radius * 1.9), fr, 5.0, Draw.Shade.WOOD)
			b.bar(Vector2(radius * 1.3, radius * 0.8), Vector2(radius * 1.3, -radius * 1.9), fr, 5.0, Draw.Shade.WOOD)
			b.bar(Vector2(-radius * 1.5, -radius * 1.9), Vector2(radius * 1.5, -radius * 1.9), fr, 5.0, Draw.Shade.WOOD)
			var xf := Transform2D(swing, Vector2(0, -radius * 1.85))
			var pts := PackedVector2Array([xf * Vector2(-radius * 0.35, 0), xf * Vector2(radius * 0.35, 0), xf * Vector2(radius * 0.7, radius * 1.4),
				xf * Vector2(radius * 0.95, radius * 1.85), xf * Vector2(-radius * 0.95, radius * 1.85), xf * Vector2(-radius * 0.7, radius * 1.4)])
			var bronze: Color = PROP_LOOK["bronze"].lerp(PROP_LOOK["bronze_hi"], ring * 0.6).lerp(Color.WHITE, tint)
			b.poly(pts, bronze, 2.0, Draw.Shade.METAL)
			b.disc(xf * Vector2(0, radius * 2.0), radius * 0.22, bronze.darkened(0.3), Draw.Shade.METAL)
			if ring > 0.05:
				b.arc(xf * Vector2(0, radius * 1.2), radius * (1.3 + ring * 0.6), 0.0, TAU, 24, Color(PROP_LOOK["bronze_hi"], ring * 0.5), 2.0)
		"target":
			var fr: Color = PROP_LOOK["frame"]
			b.bar(Vector2(-radius * 0.7, radius * 0.9), Vector2(-radius * 0.3, -radius * 0.2), fr, 4.0, Draw.Shade.WOOD)
			b.bar(Vector2(radius * 0.7, radius * 0.9), Vector2(radius * 0.3, -radius * 0.2), fr, 4.0, Draw.Shade.WOOD)
			var c := Vector2(0, -radius * 0.55) + Vector2(wobble * 2.0 * sin(t * 20.0), 0)
			b.disc(c, radius * 1.05, PROP_LOOK["face"].lerp(Color.WHITE, tint), Draw.Shade.CLOTH)
			b.circle(c, radius * 0.8, PROP_LOOK["blue"])
			b.circle(c, radius * 0.58, PROP_LOOK["red"])
			b.circle(c, radius * 0.36, PROP_LOOK["face"])
			b.circle(c, radius * 0.18, PROP_LOOK["gold"])
			b.arc(c, radius * 1.05, 0.0, TAU, 24, Palette.OUTLINE, 1.6)
	b.flush(self)
