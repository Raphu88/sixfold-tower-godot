extends RefCounted
## The Shapes after Split (facets.gd holds their words and numbers, RULES
## and LOOK, and the cast pipeline that calls these): Gathered, Chain, Nova,
## Lingering, Seeking. Each changes how the spell lands and shows it in the
## mark's colour, through the facets' shared glow layer (facets.gd _glow: one
## batch a frame), with capped particles and only existing sounds.
##   gather(...)    Gathered: a turning sigil where it will land, then the
##                  spell lands harder and wider, a white flash and a boom.
##   chain_from(...) Chain: forked leaps from a struck foe to the next.
##   nova(...)      Nova: six copies all round you, six streaks, a ring.
##   pool(...)      Lingering: a glowing pool that strikes what stands in it.
##   seek(shot)     Seeking: a shot steered toward the nearest foe ahead.

const F := preload("res://scripts/growth/facets.gd")
const FX := preload("res://scripts/draw/spell_fx.gd")
const Reactions := preload("res://scripts/combat/reactions.gd")

var f  # the facets (main.facets)
var main
var pools: Array = []  # Lingering's pools alive (their glow items), oldest first


func _init(facets) -> void:
	f = facets
	main = facets.main


func clear() -> void:
	pools = []


# --- Gathered ---------------------------------------------------------------------------------

## Gathered: the spell waits RULES "gather_wait" as a growing, turning sigil
## (where it will land for an aimed spell: the foe in your aim, or where you
## aim; on you for a burst or a spell on you), your aim fixed as you cast;
## then it lands at RULES "gather_power" strength, its bursts and clouds
## RULES "gather_size" wide, with a white flash, a jolt and a heavy boom.
func gather(p, b, rec: Dictionary, base: float, scale0: Dictionary, grav: bool, look: int) -> void:
	var ty := String(rec["ty"])
	var col: Color = b.color()
	var wait := float(F.RULES["gather_wait"])
	var aim: Vector2 = p.aim
	var sel: int = b.selected
	var om: float = b.overdraw_mult
	var aimed: bool = String(F.SPLIT.get(ty, {}).get("way", "")) == "fan"
	var spot: Vector2 = p.global_position
	if aimed:
		var reach = b.stat("reach")
		var far := float(reach) if reach != null else 220.0
		var foe = b._aim_pick(p, far, []) if b.has_method("_aim_pick") else null
		if foe != null and ty != "trap":
			spot = foe.global_position
		else:
			spot = main.grid.walkable_point(p.global_position, p.global_position + aim * minf(far, 200.0) * (0.3 if ty == "trap" else 1.0), 12.0)
	var size := float(F.LOOK["sigil_size"]) * (1.0 if aimed else 1.25)
	var k := F.loud()
	F._glow(main, wait + 0.05, func(bt, it):
		var at: Vector2 = spot if aimed or not is_instance_valid(p) else p.global_position
		_sigil(bt, at, size, clampf(float(it["age"]) / wait, 0.0, 1.0), col, k))
	main.sfx("form_hum", 1.15, -5.0)
	main.light_flash(spot, col, 0.8, 0.8, wait)
	FX.later(main, wait, func(): _gather_land(p, b, rec, base, scale0, grav, look, aim, sel, om, spot, aimed))


func _gather_land(p, b, rec: Dictionary, base: float, scale0: Dictionary, grav: bool, look: int, aim: Vector2, sel: int, om: float, spot: Vector2, aimed: bool) -> void:
	if not is_instance_valid(p) or p.dead or not p.bonds.values().has(b):
		return
	var keep_aim: Vector2 = p.aim
	var keep_sel: int = b.selected
	p.aim = aim
	b.selected = sel
	b.overdraw_mult = om
	var was: Dictionary = main.blow_ctx
	main.blow_ctx = rec["ctx"]
	b.facet_echo = bool(rec["free"])
	b.facet_gravity = grav
	b.facet_power = base * float(F.RULES["gather_power"])
	var sc: Dictionary = scale0.duplicate()
	sc["radius"] = float(F.RULES["gather_size"]) * float(scale0.get("radius", 1.0))
	b.facet_scale = sc
	var ty := String(b.spell().get("type", ""))
	f._one(p, b, grav, ty, look, rec)
	f.edges.touch(p, rec)
	f._reset(b)
	b.overdraw_mult = 1.0
	main.blow_ctx = was
	b.selected = keep_sel
	p.aim = keep_aim
	# It lands: a white flash, a ring in the mark's colour, a jolt and a heavy boom.
	var at: Vector2 = spot if aimed else p.global_position
	var col: Color = b.color()
	var k := F.loud()
	F._glow(main, 0.35, func(bt, it):
		var g: float = 1.0 - clampf(float(it["age"]) / 0.35, 0.0, 1.0)
		bt.dot(at, 70.0 * (1.2 - g * 0.5), Color(col, 0.35 * g * k))
		bt.dot(at, 34.0 * g + 6.0, Color(1.0, 1.0, 1.0, 0.95 * g * k))
		F._ring(bt, at, 40.0 + 90.0 * (1.0 - g), 10.0 * g + 2.0, Color(col.lightened(0.4), 0.8 * g * k), 48))
	main.fx_ring(at, col, 110.0, 0.4, 7.0 * k)
	main.light_flash(at, Color(1.0, 1.0, 1.0), 2.2, 2.2, 0.25)
	F._pt().burst(main, at, "flourish", 1.0 * k, Vector2.ZERO, col)
	main.shake(float(F.LOOK["gather_shake"]) * k)
	main.sfx_at(at, "fire_blast", 0.7, -2.0)  # (the boom)
	main.sfx_at(at, "stone_thud", 0.6, -4.0)


## The gathering sigil: an outer ring drawing closed, two triangles turning
## against each other, ticks round the rim, a bright heart; it grows and
## spins faster as the cast comes (`g` 0 to 1).
static func _sigil(bt, at: Vector2, size: float, g: float, col: Color, k: float) -> void:
	var hot := col.lightened(0.45)
	var r := size * (0.45 + 0.55 * ease(g, 0.5))
	var spin := g * g * 7.0
	var a := clampf(g / 0.12, 0.0, 1.0) * k
	bt.dot(at, r * 1.15, Color(col, 0.12 * a + 0.12 * g * a))
	bt.polyline(F._arc_pts(at, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(g * 1.25, 0.05, 1.0), 40), Color(hot, 0.95 * a), 3.5)
	F._ring(bt, at, r * 0.72, 1.6, Color(col, 0.6 * a), 32)
	for tri in 2:
		var pts := PackedVector2Array()
		var turn := spin * (1.0 if tri == 0 else -1.3) + PI * tri
		for v in 4:
			pts.append(at + Vector2.from_angle(turn + TAU * v / 3.0) * r * 0.7)
		bt.polyline(pts, Color(hot, 0.85 * a), 2.2)
	for i in 12:
		var ang := -spin * 0.5 + TAU * i / 12.0
		var d := Vector2.from_angle(ang)
		bt.line(at + d * r * 1.04, at + d * r * (1.14 if i % 3 == 0 else 1.08), Color(hot, 0.8 * a), 2.0)
	bt.dot(at, 5.0 + 9.0 * g, Color(1.0, 1.0, 1.0, (0.4 + 0.6 * g) * a))


# --- Chain -----------------------------------------------------------------------------------

## Chain: from a foe the spell struck (at `at`; it may already have fallen),
## a forked leap of light on to the nearest foe it hasn't struck within
## RULES "chain_reach", for RULES "chain_share" of that blow; up to
## "chain_leaps" leaps, each from the last (at most "chain_most" a cast).
## A crackle each. The leaps' own blows don't chain again (via "leap").
func chain_from(p, rec: Dictionary, start, at: Vector2, dmg: float) -> void:
	if dmg <= 0.0:
		return
	var hit: Array = [start.get_instance_id() if is_instance_valid(start) else 0]
	var share := dmg * float(F.RULES["chain_share"])
	var reach := float(F.RULES["chain_reach"])
	var col: Color = rec["col"]
	var from := at
	var gap := float(F.RULES["chain_gap"])
	for k in int(F.RULES["chain_leaps"]):
		if int(rec["leaps"]) <= 0:
			break
		var next = null
		var best := INF
		for e in main.targets():
			if e.dead or e.get_instance_id() in hit:
				continue
			var d: float = e.global_position.distance_to(from) - float(e.radius)
			if d < reach and d < best:
				best = d
				next = e
		if next == null:
			break
		rec["leaps"] = int(rec["leaps"]) - 1
		hit.append(next.get_instance_id())
		var to: Vector2 = next.global_position
		_leap(from, to, col, gap * k)
		var was: Dictionary = main.blow_ctx
		main.blow_ctx = rec["ctx"]
		f.via = "leap"
		next.take_hit(share, (to - from).normalized(), 60.0)
		f.via = ""
		main.blow_ctx = was
		from = to


## A leap's look, `delay` seconds in: a jagged bolt with forks, bright at
## its heart, a flash and a crackle where it lands.
func _leap(a: Vector2, b: Vector2, col: Color, delay: float) -> void:
	var k := F.loud()
	var main_line := _jag(a, b, 7, 15.0)
	var forks: Array = []
	for i in int(F.LOOK["forks"]):
		var from: Vector2 = main_line[2 + i * 2]
		var dir := (b - a).normalized().rotated(randf_range(-0.9, 0.9))
		forks.append(_jag(from, from + dir * randf_range(26.0, 46.0), 3, 7.0))
	var life := 0.3
	F._glow(main, delay + life, func(bt, it):
		var age: float = float(it["age"]) - delay
		if age < 0.0:
			return
		var g: float = 1.0 - clampf(age / life, 0.0, 1.0)
		var hot := col.lightened(0.55)
		bt.polyline(main_line, Color(col, 0.45 * g * k), 9.0 * g + 2.0)
		bt.polyline(main_line, Color(hot, 0.95 * g * k), 2.6)
		for fk in forks:
			bt.polyline(fk, Color(hot, 0.7 * g * k), 1.6)
		bt.dot(b, 18.0 * g + 4.0, Color(col, 0.5 * g * k))
		bt.dot(b, 7.0 * g, Color(1.0, 1.0, 1.0, 0.9 * g * k)))
	FX.later(main, delay, func():
		main.light_flash(b, col, 1.0, 1.6, 0.18)
		F._pt().burst(main, b, "crackle", 0.8 * k, Vector2.ZERO, col)
		main.sfx_at(b, "zap", 1.15 + randf() * 0.25, -5.0))


## A jagged line from a to b in `n` pieces, each bend up to `jag` aside.
static func _jag(a: Vector2, b: Vector2, n: int, jag: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (b - a).normalized().orthogonal()
	for i in n + 1:
		var t := float(i) / n
		var off := 0.0 if i == 0 or i == n else randf_range(-jag, jag)
		out.append(a.lerp(b, t) + side * off)
	return out


# --- Nova ------------------------------------------------------------------------------------

## Nova: an aimed spell fires RULES "nova_copies" copies evenly all round
## you, each at "nova_power" strength (each aimed copy finds a different foe
## when there is one), with a flash and a streak out along each and a ring.
func nova(p, b, rec: Dictionary, base: float, scale: Dictionary, grav: bool, look: int) -> void:
	var ty := String(rec["ty"])
	var aim: Vector2 = p.aim
	var n := int(F.RULES["nova_copies"])
	var col: Color = b.color()
	b.facet_skip = []
	b.facet_scale = scale
	var dirs: Array = []
	for i in n:
		p.aim = aim.rotated(TAU * i / n)
		dirs.append(p.aim)
		f._launch(p, p.aim, col)
		b.facet_power = base * float(F.RULES["nova_power"])
		f._one(p, b, grav, ty, look | F.SHOW_SPLIT, rec)
	p.aim = aim
	f._fan_trails(p, dirs, col)
	var at: Vector2 = p.global_position
	var r := float(F.LOOK["nova_ring"])
	var k := F.loud()
	F._glow(main, 0.4, func(bt, it):
		var g: float = clampf(float(it["age"]) / 0.4, 0.0, 1.0)
		var rr := lerpf(24.0, r, ease(g, 0.3))
		F._ring(bt, at, rr, 14.0 * (1.0 - g) + 2.0, Color(col, 0.7 * (1.0 - g) * k), 48)
		F._ring(bt, at, rr * 0.85, 3.0, Color(col.lightened(0.6), 0.9 * (1.0 - g) * k), 48)
		bt.dot(at, 30.0 * (1.0 - g), Color(1.0, 1.0, 1.0, 0.6 * (1.0 - g) * k)))
	main.light_flash(at, col, 1.8, 1.6, 0.25)
	main.shake(3.0 * k)
	main.sfx("flare", 1.1, -3.0)


# --- Lingering -------------------------------------------------------------------------------

## Lingering: a glowing pool at `at` for RULES "pool_time": every
## "pool_every" it strikes the foes standing in it for "pool_share" of the
## spell (`worth`), with its own state if it has one (POOL_STATE). Drawn as
## a pulsing, rippling pool with motes rising. At most "pool_most" lie at
## once (the oldest fades).
func pool(p, b, rec: Dictionary, at: Vector2, worth: float) -> void:
	pools = pools.filter(func(it): return not it["done"] and float(it["t"]) > 0.0 and is_instance_valid(it.get("node")))
	while pools.size() >= int(F.RULES["pool_most"]):
		var old: Dictionary = pools.pop_front()
		old["t"] = minf(float(old["t"]), 0.3)
		old["fading"] = true
	var ty := String(rec["ty"])
	var rad = b.stat("radius")
	var r: float = clampf(float(rad) * 0.75, 48.0, 96.0) if rad != null and ty != "trap" else float(F.RULES["pool_r"])
	var dmg := worth * float(F.RULES["pool_share"])
	var state := String(F.POOL_STATE.get(ty, ""))
	var col: Color = rec["col"]
	var ctx: Dictionary = rec["ctx"]
	var total := float(F.RULES["pool_time"])
	var every := float(F.RULES["pool_every"])
	var k := F.loud()
	var it := F._glow(main, total, func(bt, item): _pool_paint(bt, item, at, r, col, total, k),
		func(item, delta):
			item["beat"] = float(item["beat"]) - delta
			if float(item["beat"]) > 0.0 or bool(item.get("fading", false)):
				return
			item["beat"] = every
			item["struck"] = float(item["age"])
			var was: Dictionary = main.blow_ctx
			main.blow_ctx = ctx
			f.via = "pool"
			for e in main.targets():
				if e.dead or e.global_position.distance_to(at) > r + float(e.radius) * 0.5:
					continue
				e.take_hit(dmg, Vector2.ZERO, 0.0)
				if is_instance_valid(e) and not e.dead and state != "":
					_state(e, state, dmg)
			f.via = ""
			main.blow_ctx = was)
	it["beat"] = 0.2
	it["struck"] = -1.0
	pools.append(it)
	main.fx_ring(at, col, r, 0.35, 4.0 * k)
	main.light_flash(at, col, 1.0 + r / 80.0, 1.0, total)
	main.sfx_at(at, "bubble", 0.8, -4.0)


func _state(e, state: String, dmg: float) -> void:
	match state:
		"poisoned":
			e.add_venom(1)
		"burning", "bleeding":
			Reactions.apply(main, e, state, 1.5, "lingering", maxf(1.0, dmg * 0.3))
		_:
			Reactions.apply(main, e, state, 1.2, "lingering")


## The pool: a soft disc that pulses, a bright rim, ripples running out from
## the middle (a fresh one each time it strikes), motes rising and fading.
static func _pool_paint(bt, it: Dictionary, at: Vector2, r: float, col: Color, total: float, k: float) -> void:
	var age: float = it["age"]
	var a := clampf(age / 0.2, 0.0, 1.0) * clampf(float(it["t"]) / 0.45, 0.0, 1.0) * k
	if a <= 0.0:
		return
	var hot := col.lightened(0.45)
	var pulse := 1.0 + 0.05 * sin(age * 9.0)
	bt.dot(at, r * pulse, Color(col, 0.2 * a))
	bt.dot(at, r * 0.6 * pulse, Color(col, 0.14 * a))
	F._ring(bt, at, r * pulse, 3.0, Color(hot, 0.75 * a), 40)
	for q in 2:
		var ph := fmod(age * 0.9 + q * 0.5, 1.0)
		F._ring(bt, at, r * (0.15 + 0.8 * ph), 2.0, Color(hot, 0.45 * (1.0 - ph) * a), 32)
	var struck: float = it.get("struck", -1.0)
	if struck >= 0.0 and age - struck < 0.3:
		var g := 1.0 - (age - struck) / 0.3
		F._ring(bt, at, r * (1.0 - 0.3 * g), 6.0 * g + 1.0, Color(1.0, 1.0, 1.0, 0.5 * g * a), 40)
	for i in int(F.LOOK["pool_motes"]):
		var life := fmod(age * 0.8 + float(i) * 0.37, 1.0)
		var off := Vector2.from_angle(float(i) * 2.39996) * r * (0.2 + 0.7 * fmod(float(i) * 0.618, 1.0))
		var pos := at + off + Vector2(0, -36.0 * life)
		bt.dot(pos, 3.0 * (1.0 - life) + 1.0, Color(hot, 0.85 * sin(life * PI) * a))


# --- Seeking ---------------------------------------------------------------------------------

## Seeking: what the spell threw bends toward the nearest foe in front of
## it (within RULES "seek_reach" and half of "seek_cone" either side), turning
## up to "seek_turn" radians a second, keeping its speed (its trail curves:
## facets.gd _follow).
func seek(shot, _col: Color) -> void:
	if shot == null or not is_instance_valid(shot) or not ("vel" in shot):
		return
	var turn := float(F.RULES["seek_turn"])
	var reach := float(F.RULES["seek_reach"])
	var cone := deg_to_rad(float(F.RULES["seek_cone"]))
	var it := F._glow(main, 4.0, Callable(), func(item, delta):
		var s = item["shot"]
		if s == null or not is_instance_valid(s) or s.is_queued_for_deletion():
			item["done"] = true
			return
		var v: Vector2 = s.vel
		if v.length() < 1.0:
			return
		var best = null
		var score := INF
		for e in main.targets():
			if e.dead:
				continue
			var to: Vector2 = e.global_position - s.global_position
			var d := to.length()
			if d > reach or d < 1.0:
				continue
			var ang := absf(v.angle_to(to))
			if ang > cone:
				continue
			var sc := d * (1.0 + ang)
			if sc < score:
				score = sc
				best = to
		if best != null:
			s.vel = v.rotated(clampf(v.angle_to(best), -turn * delta, turn * delta)))
	it["shot"] = shot
