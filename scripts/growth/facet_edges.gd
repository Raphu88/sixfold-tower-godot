extends RefCounted
## The Edges after Gravity (facets.gd holds their words and numbers, RULES
## and LOOK): Frost, Leech, Bloom, Brand, Repulse. They work from the blows
## a facet's cast lands (facets.gd _on_hit queues them; struck() sees to
## them on the next tick), or, on a spell that stays on you (facets.gd
## TOUCH), from a touch on the foes close round you as it's cast (touch()).
## Each shows in the mark's colour through the facets' shared glow layer;
## the signs a foe wears (a chill's crystals, a frozen shell, a brand's
## sigil) are all drawn by ONE glow item for every foe (`tracked`).
##   Frost    chilled (slower: enemy.gd frost_t on top of the slowed state);
##            struck again while chilled, frozen solid a moment (staggered,
##            in an ice shell that shatters). Beasts only chilled.
##   Leech    a share of what it deals heals you; motes stream back to you.
##   Bloom    a foe that falls soon after it struck bursts like a flower,
##            striking the foes round it (a share of its health, capped);
##            a burst's own blows may bloom again, a few deep at most.
##   Brand    a sigil hovers over a struck foe: your weapon's blows on it hit
##            harder (player.gd _strike asks brand_hit), each flashing it.
##   Repulse  struck foes are blown away from you; one slammed into a wall
##            is staggered and takes a blow more, the wall cracks. Beasts only nudged.

const F := preload("res://scripts/growth/facets.gd")
const FX := preload("res://scripts/draw/spell_fx.gd")
const Reactions := preload("res://scripts/combat/reactions.gd")
const Shapes := preload("res://scripts/growth/facet_shapes.gd")

var f  # the facets (main.facets)
var main
var tracked: Array = []  # foes wearing a facet's sign (chilled, frozen, branded)
var _signs := {}  # the one glow item that draws them
var bloom_gen := 0  # while a Bloom bursts: how deep in a chain of bursts it is
var _healed := 0.0  # Leech: what this tick's blows gave back (one number shows)
var _heal_col := Color.WHITE
var _sounds := {}  # this tick's sounds already played (one of each a tick)
var _motes := 0  # Leech's streams of motes this tick


func _init(facets) -> void:
	f = facets
	main = facets.main


func clear() -> void:
	tracked = []
	_signs = {}
	bloom_gen = 0


## A blow of a cast with Bloom or Brand lands (facets.gd _on_hit, at once:
## it may be the blow that kills): the foe takes the sign.
func marked_now(foe, rec: Dictionary) -> void:
	match String(rec["edge"]):
		"bloom":
			var gen := bloom_gen + 1 if f.via == "bloom" else 0
			if gen < int(F.RULES["bloom_chain"]):
				foe.set_meta("facet_bloom", {"until": f.clock + float(F.RULES["bloom_window"]), "col": rec["col"], "gen": gen, "id": rec["id"]})
		"brand":
			foe.set_meta("facet_brand", {"until": f.clock + float(F.RULES["brand_time"]), "col": rec["col"], "flash": -9.0})
			_track(foe)


## The blows since the last tick (facets.gd _work): Chain's leaps and each Edge.
func struck(p, q: Array) -> void:
	_sounds = {}
	_motes = 0
	for s in q:
		var rec: Dictionary = f.casts.get(int(s["id"]), {})
		if rec.is_empty():
			continue
		var e = s["e"]
		var alive: bool = is_instance_valid(e) and not e.dead
		var how := String(s["via"])
		if String(rec["shape"]) == "chain" and how == "":
			f.shapes.chain_from(p, rec, e, s["at"], float(s["dmg"]))
		match String(rec["edge"]):
			"frost":
				if alive:
					frost(e, rec)
			"leech":
				leech(p, s["at"], float(s["dmg"]), rec)
			"brand":
				if alive and how == "":
					_brand_pop(e, rec)
			"repulse":
				if alive and how != "pool" and how != "slam":
					repulse(p, e, rec)
	if _healed > 0.0 and is_instance_valid(p):
		if _healed >= 1.0:
			main.fx_text(p.global_position + Vector2(0, -44), "+%d" % int(round(_healed)), _heal_col.lerp(Color(0.5, 1.0, 0.6), 0.5))
		main.sfx("life_mend", 1.35, -8.0)
		main.light_flash(p.global_position, _heal_col, 0.9, 1.0, 0.25)
		_healed = 0.0


## A spell that stays on you (facets.gd TOUCH) cast with an Edge: a ring
## runs out from you, and the foes within RULES "touch_reach" take the Edge
## as if struck (no damage, so no Leech): chilled, ready to bloom, branded,
## blown away.
func touch(p, rec: Dictionary) -> void:
	var edge := String(rec["edge"])
	var ty := String(rec["ty"])
	if not edge in ["frost", "bloom", "brand", "repulse"] or not ty in F.TOUCH:
		return
	if ty == "aura" and p.aura_part == "":
		return  # (not as an aura is put out)
	var reach := float(F.RULES["touch_reach"])
	var at: Vector2 = p.global_position
	var col: Color = rec["col"]
	var k := F.loud()
	F._glow(main, 0.35, func(bt, it):
		var g: float = clampf(float(it["age"]) / 0.35, 0.0, 1.0)
		var rr := lerpf(20.0, reach, ease(g, 0.35))
		F._ring(bt, at, rr, 10.0 * (1.0 - g) + 2.0, Color(col, 0.65 * (1.0 - g) * k), 40)
		F._ring(bt, at, rr * 0.8, 2.0, Color(col.lightened(0.5), 0.8 * (1.0 - g) * k), 40))
	_sounds = {}
	for e in main.targets():
		if e.dead or e.global_position.distance_to(at) > reach + float(e.radius):
			continue
		match edge:
			"frost":
				frost(e, rec)
			"bloom":
				marked_now(e, rec)
				F._pt().burst(main, e.global_position, "bloom", 0.4 * k, Vector2.ZERO, col)
			"brand":
				marked_now(e, rec)
				_brand_pop(e, rec)
			"repulse":
				repulse(p, e, rec)


func _once(sound: String) -> bool:
	if _sounds.has(sound):
		return false
	_sounds[sound] = true
	return true


## Keeps a foe among those whose signs are drawn (one glow item draws them all).
func _track(e) -> void:
	if not e in tracked:
		tracked.append(e)
	if _signs.is_empty() or _signs["done"] or not is_instance_valid(_signs.get("node")):
		_signs = F._glow(main, INF, func(bt, _it): _signs_paint(bt),
			func(it, _delta):
				tracked = tracked.filter(func(o): return is_instance_valid(o) and not o.dead and _wears(o))
				if tracked.is_empty():
					it["done"] = true)


func _wears(e) -> bool:
	var now: float = f.clock
	return float(e.get_meta("facet_frost", 0.0)) > now or float(e.get_meta("facet_frozen", 0.0)) > now \
		or (e.has_meta("facet_brand") and float(e.get_meta("facet_brand")["until"]) > now)


# --- Frost -----------------------------------------------------------------------------------

## Frost: a struck foe is chilled for RULES "frost_time" (the slowed state,
## and slower again by "frost_slow": about 40% slower all told); struck again
## while chilled, it freezes solid for "freeze_time" (staggered, in an ice
## shell that shatters), then can't freeze again for "freeze_again". Beasts
## are only chilled.
func frost(e, rec: Dictionary) -> void:
	var now: float = f.clock
	var col: Color = rec["col"]
	var ice := Color(0.78, 0.92, 1.0)
	var k := F.loud()
	var chilled: bool = float(e.get_meta("facet_frost", 0.0)) > now
	if chilled and not e.is_boss() and float(e.get_meta("facet_thaw", 0.0)) <= now:
		var ft := float(F.RULES["freeze_time"])
		e.stagger(ft)
		e.set_meta("facet_frozen", now + ft)
		e.set_meta("facet_thaw", now + ft + float(F.RULES["freeze_again"]))
		e.set_meta("facet_frost", 0.0)
		e.frost_t = 0.0
		_track(e)
		main.fx_text(e.global_position + Vector2(0, -float(e.radius) - 30.0), String(F.TEXT["frozen"]), ice)
		main.fx_ring(e.global_position, ice, float(e.radius) + 26.0, 0.3, 4.0 * k)
		main.light_flash(e.global_position, ice, 1.2, 1.6, 0.25)
		F._pt().burst(main, e.global_position, "frost", 1.2 * k, Vector2.ZERO, col.lerp(ice, 0.5))
		if _once("freeze"):
			main.sfx_at(e.global_position, "spell_frost", 0.8, -2.0)
			main.sfx_at(e.global_position, "ice_bump", 1.0, -4.0)
		var hold := {"e": e}  # (held in a dictionary: a lambda must not capture a node that may be freed)
		FX.later(main, ft, func(): _shatter(hold["e"], col))
		return
	var fresh: bool = not chilled
	e.set_meta("facet_frost", now + float(F.RULES["frost_time"]))
	e.set_meta("facet_frost_col", col)
	e.frost_t = float(F.RULES["frost_time"])
	e.frost_k = float(F.RULES["frost_slow"])
	Reactions.apply(main, e, "slowed", float(F.RULES["frost_time"]), "frost")
	_track(e)
	if fresh:
		F._pt().burst(main, e.global_position, "frost", 0.6 * k, Vector2.ZERO, ice)
		if _once("chill"):
			main.sfx_at(e.global_position, "spell_frost", 1.3, -8.0)


## The ice shell breaks: shards fly, glass breaks.
func _shatter(e, col: Color) -> void:
	if not is_instance_valid(e):
		return
	var at: Vector2 = e.global_position
	var ice := Color(0.8, 0.94, 1.0)
	var k := F.loud()
	var r := float(e.radius) * 1.3 + 4.0
	F._glow(main, 0.4, func(bt, it):
		var g: float = clampf(float(it["age"]) / 0.4, 0.0, 1.0)
		for i in 7:
			var d := Vector2.from_angle(TAU * i / 7.0 + 0.4)
			var c := at + d * (r + 50.0 * ease(g, 0.4))
			var s := 7.0 * (1.0 - g * 0.5)
			var rot := g * 6.0 + i
			bt.polygon(PackedVector2Array([c + Vector2.from_angle(rot) * s, c + Vector2.from_angle(rot + 2.4) * s * 0.6, c + Vector2.from_angle(rot + 4.1) * s * 0.7]), Color(ice, 0.85 * (1.0 - g) * k))
		bt.dot(at, r * (1.0 - g * 0.5), Color(col.lerp(ice, 0.6), 0.3 * (1.0 - g) * k)))
	F._pt().burst(main, at, "glint", 1.0 * k, Vector2.ZERO, ice)
	main.sfx_at(at, "glass_break", 1.2, -4.0)


# --- Leech -----------------------------------------------------------------------------------

## Leech: RULES "leech_share" of the blow comes back as health (your
## healing as it is: heal_mult), with motes streaming from the foe to you
## (a few blows' worth at most a tick) and, once a tick, the sum and a soft pop.
func leech(p, at: Vector2, dmg: float, rec: Dictionary) -> void:
	if dmg <= 0.0 or not is_instance_valid(p) or p.dead:
		return
	var heal: float = dmg * float(F.RULES["leech_share"]) * p.heal_mult()
	p.hp = minf(p.max_health(), p.hp + heal)
	_healed += heal
	var col: Color = rec["col"]
	_heal_col = col
	if _motes >= 4:
		return  # (a few streams a tick at most)
	_motes += 1
	var n := int(F.LOOK["leech_motes"])
	var k := F.loud()
	var bend := randf_range(-1.0, 1.0)
	var life := 0.6
	F._glow(main, life + 0.2, func(bt, it):
		if not is_instance_valid(p):
			return
		var to: Vector2 = p.global_position + Vector2(0, -8)
		var side := (to - at).orthogonal().normalized() * 40.0 * bend
		for i in n:
			var t: float = clampf((float(it["age"]) - i * 0.03) / life, 0.0, 1.0)
			if t <= 0.0 or t >= 1.0:
				continue
			var e2 := ease(t, 0.6)
			var pos := at.lerp(to, e2) + side * sin(e2 * PI)
			bt.dot(pos, 5.0, Color(col, 0.35 * k))
			bt.dot(pos, 2.4, Color(col.lightened(0.6), 0.95 * k)))


# --- Bloom -----------------------------------------------------------------------------------

## A foe fell (facets.gd _work): if a Bloom's sign on it is still fresh, it
## bursts like a flower: petals open in the mark's colour and the foes
## within RULES "bloom_reach" take "bloom_share" of its health (at most
## "bloom_most" times the mark's power). Their own falls may bloom again,
## "bloom_chain" deep at most.
func fell(p, fl: Dictionary) -> void:
	var m = fl.get("bloom", {})
	if not (m is Dictionary) or m.is_empty() or float(m.get("until", 0.0)) < f.clock:
		return
	var at: Vector2 = fl["at"]
	var col: Color = m["col"]
	var rec: Dictionary = f.casts.get(int(m.get("id", 0)), {})
	var power: float = float(rec.get("power", 1.0))
	var dmg := minf(float(fl["max_hp"]) * float(F.RULES["bloom_share"]), float(F.RULES["bloom_most"]) * power)
	var reach := float(F.RULES["bloom_reach"])
	_bloom_look(at, col, reach)
	var was: Dictionary = main.blow_ctx
	main.blow_ctx = rec.get("ctx", {})
	bloom_gen = int(m.get("gen", 0))
	f.via = "bloom"
	for e in main.targets():
		if e.dead:
			continue
		var to: Vector2 = e.global_position - at
		if to.length() > reach + float(e.radius):
			continue
		e.take_hit(dmg, to.normalized() if to.length() > 0.1 else Vector2.ZERO, 160.0)
	f.via = ""
	bloom_gen = 0
	main.blow_ctx = was


## A Bloom's burst: petals unfolding out from where the foe fell, a bright
## heart, a ring as wide as its reach, motes, a soft pop.
func _bloom_look(at: Vector2, col: Color, reach: float) -> void:
	var k := F.loud()
	var n := int(F.LOOK["petals"])
	var turn := randf() * TAU
	F._glow(main, 0.55, func(bt, it):
		var g: float = clampf(float(it["age"]) / 0.55, 0.0, 1.0)
		var open := ease(g, 0.3)
		var a := (1.0 - g * g) * k
		var hot := col.lightened(0.45)
		for i in n:
			var d := Vector2.from_angle(turn + TAU * i / n + g * 0.6)
			var tip := at + d * reach * (0.35 + 0.65 * open)
			var base := at + d * 10.0
			var side := d.orthogonal() * reach * 0.22 * (0.4 + 0.6 * open)
			var mid := base.lerp(tip, 0.45)
			bt.polygon(PackedVector2Array([base, mid + side, tip, mid - side]), Color(col, 0.42 * a))
			bt.line(base, tip, Color(hot, 0.85 * a), 2.0)
		bt.dot(at, 22.0 * (1.0 - g) + 6.0, Color(1.0, 1.0, 1.0, 0.85 * a))
		F._ring(bt, at, reach * open, 4.0 * (1.0 - g) + 1.0, Color(hot, 0.7 * a), 40))
	F._pt().burst(main, at, "bloom", 1.4 * k, Vector2.ZERO, col)
	main.light_flash(at, col, 1.6, 1.8, 0.3)
	main.shake(3.0 * k)
	if _once("bloom"):
		main.sfx_at(at, "spell_life", 1.2, -3.0)
		main.sfx_at(at, "bubble", 1.1, -4.0)


# --- Brand -----------------------------------------------------------------------------------

## A brand goes on (or is renewed): a flash of its sigil.
func _brand_pop(e, rec: Dictionary) -> void:
	var col: Color = rec["col"]
	main.fx_ring(e.global_position + Vector2(0, -float(e.radius) - 22.0), col, 26.0, 0.25, 3.0 * F.loud())
	if _once("brand"):
		main.sfx_at(e.global_position, "spell_rune", 1.2, -7.0)


## A blow your weapon lands on `e` (player.gd _strike): RULES "brand_mult"
## on a branded foe, and its sigil flashes; else 1.
func brand_hit(e) -> float:
	if e == null or not is_instance_valid(e) or not e.has_meta("facet_brand"):
		return 1.0
	var m: Dictionary = e.get_meta("facet_brand")
	if float(m.get("until", 0.0)) <= f.clock:
		return 1.0
	m["flash"] = f.clock
	var col: Color = m["col"]
	var at: Vector2 = e.global_position + Vector2(0, -float(e.radius) - 22.0)
	main.fx_ring(at, col, 34.0, 0.25, 4.0 * F.loud())
	main.light_flash(at, col, 1.0, 1.6, 0.18)
	main.sfx_at(at, "spell_rune", 1.45, -5.0)
	return float(F.RULES["brand_mult"])


# --- Repulse ---------------------------------------------------------------------------------

## Repulse: the foe is blown RULES "repulse_dist" away from you over
## "repulse_time", streaks behind it; driven into a wall it's slammed:
## staggered ("slam_stagger"), a blow more ("slam_damage" times the mark's
## power), a crack on the wall and a thud. A beast is only nudged.
func repulse(p, e, rec: Dictionary) -> void:
	if not is_instance_valid(p) or not is_instance_valid(e) or e.dead:
		return
	if float(e.get_meta("facet_pushed", -9.0)) > f.clock:
		return  # (already on its way)
	var dir: Vector2 = e.global_position - p.global_position
	dir = dir.normalized() if dir.length() > 1.0 else p.aim
	var col: Color = rec["col"]
	var k := F.loud()
	if e.is_boss():
		F._shift(e, dir * float(F.RULES["boss_nudge"]))
		main.fx_ring(e.global_position, col, float(e.radius) + 16.0, 0.25, 3.0 * k)
		return
	var total := float(F.RULES["repulse_time"])
	var dist := float(F.RULES["repulse_dist"])
	e.set_meta("facet_pushed", f.clock + total + 0.1)
	var power: float = float(rec.get("power", 1.0))
	var it := F._glow(main, total + 0.25, func(bt, item):
		var fo = item.get("e")
		if not is_instance_valid(fo):
			return
		var g: float = clampf(float(item["age"]) / (total + 0.25), 0.0, 1.0)
		var pos: Vector2 = fo.global_position
		var side := dir.orthogonal()
		for q in 3:
			var off := side * (float(q) - 1.0) * float(fo.radius) * 0.7
			F._wedge(bt, pos - dir * (float(fo.radius) + 50.0 + 20.0 * q) + off, pos - dir * float(fo.radius) * 0.6 + off, 6.0, Color(col.lightened(0.3), 0.8 * (1.0 - g) * k))
		bt.dot(pos, float(fo.radius) + 6.0, Color(col, 0.2 * (1.0 - g) * k)),
		func(item, delta):
			var fo = item.get("e")
			if bool(item.get("stopped", false)) or not is_instance_valid(fo) or fo.dead:
				return
			if float(item["age"]) > total:
				item["stopped"] = true
				return
			var step: Vector2 = dir * dist * delta / total
			var hit = fo.move_and_collide(step) if fo.has_method("move_and_collide") else null
			if not fo.has_method("move_and_collide"):
				fo.global_position += step
			var ahead: Vector2 = fo.global_position + dir * (float(fo.radius) + 8.0)
			if main.wall_at(ahead) or (hit != null and main.is_solid(ahead)):
				item["stopped"] = true
				_slam(fo, dir, col, power))
	it["stopped"] = false
	it["e"] = e
	F._pt().burst(main, e.global_position, "wind", 0.7 * k, dir, col)
	if _once("gust"):
		main.sfx_at(e.global_position, "gust", 1.25, -5.0)


## Slammed into a wall: staggered (stars), a blow more, the wall cracks, a thud.
func _slam(e, dir: Vector2, col: Color, power: float) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	var at: Vector2 = e.global_position + dir * float(e.radius)
	var k := F.loud()
	e.stagger(float(F.RULES["slam_stagger"]))
	var was: Dictionary = main.blow_ctx
	main.blow_ctx = {}
	f.via = "slam"
	e.take_hit(float(F.RULES["slam_damage"]) * power, -dir, 0.0, true)
	f.via = ""
	main.blow_ctx = was
	if is_instance_valid(e) and not e.dead:
		main.fx_text(e.global_position + Vector2(0, -float(e.radius) - 30.0), String(F.TEXT["slammed"]), col.lightened(0.3))
	var cracks: Array = []
	for i in 5:
		cracks.append(Shapes._jag(at, at + dir.orthogonal().rotated(randf_range(-0.6, 0.6)) * randf_range(16.0, 30.0) * (1.0 if i % 2 == 0 else -1.0) + dir * randf_range(-6.0, 6.0), 3, 4.0))
	F._glow(main, 1.1, func(bt, it):
		var g: float = clampf(float(it["age"]) / 1.1, 0.0, 1.0)
		var a := (1.0 - g) * k
		bt.dot(at, 26.0 * (1.0 - g) + 6.0, Color(col, 0.4 * a))
		for c in cracks:
			bt.polyline(c, Color(col.lightened(0.5), 0.9 * a), 2.2))
	F._pt().burst(main, at, "chips", 0.9 * k, -dir, Color(0.7, 0.66, 0.6))
	main.light_flash(at, col, 1.0, 1.4, 0.2)
	main.shake(float(F.LOOK["slam_shake"]) * k)
	main.sfx_at(at, "stone_thud", 0.85, -1.0)
	main.sfx_at(at, "hit_heavy", 0.9, -5.0)


# --- the signs foes wear ------------------------------------------------------------------------

## Every tracked foe's signs, in one go: a chill's pale tint and ice crystals
## on it; a frozen foe's ice shell (bright edges, a glint); a brand's sigil
## hovering over it, turning, brighter as a blow flashes it.
func _signs_paint(bt) -> void:
	var now: float = f.clock
	var k := F.loud()
	var t := Time.get_ticks_msec() * 0.001
	var ice := Color(0.78, 0.92, 1.0)
	for e in tracked:
		if not is_instance_valid(e) or e.dead:
			continue
		var pos: Vector2 = e.global_position
		var r := float(e.radius)
		if float(e.get_meta("facet_frozen", 0.0)) > now:
			var shell := PackedVector2Array()
			for i in 7:
				shell.append(pos + Vector2.from_angle(TAU * i / 7.0 + 0.3) * (r * 1.3 + 4.0) * (0.92 + 0.12 * float((i * 5) % 3) / 2.0))
			bt.polygon(shell, Color(ice, 0.34 * k))
			shell.append(shell[0])
			bt.polyline(shell, Color(1.0, 1.0, 1.0, 0.85 * k), 2.2)
			for i in 3:
				var c := pos + Vector2.from_angle(TAU * i / 3.0 + 1.0) * r * 0.5
				bt.line(c, c + Vector2.from_angle(TAU * i / 3.0 + 1.6) * r * 0.6, Color(1.0, 1.0, 1.0, 0.6 * k), 1.6)
			bt.dot(pos + Vector2(-r * 0.45, -r * 0.5), 3.0, Color(1.0, 1.0, 1.0, (0.6 + 0.4 * sin(t * 6.0)) * k))
		elif float(e.get_meta("facet_frost", 0.0)) > now:
			var left := float(e.get_meta("facet_frost")) - now
			var a := clampf(left / 0.4, 0.0, 1.0) * k
			bt.dot(pos, r * 1.05, Color(ice, 0.22 * a))
			for i in 4:
				var c := pos + Vector2.from_angle(t * 0.8 + TAU * i / 4.0) * r * 0.85
				var s := 4.5
				bt.polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.55, 0), c + Vector2(0, s), c + Vector2(-s * 0.55, 0)]), Color(1.0, 1.0, 1.0, 0.8 * a))
		if e.has_meta("facet_brand"):
			var m: Dictionary = e.get_meta("facet_brand")
			var left := float(m.get("until", 0.0)) - now
			if left > 0.0:
				var col: Color = m["col"]
				var a := clampf(left / 0.5, 0.0, 1.0) * k
				var fl := clampf(1.0 - (now - float(m.get("flash", -9.0))) / 0.35, 0.0, 1.0)
				var c := pos + Vector2(0, -r - 22.0 + 2.0 * sin(t * 3.0))
				var sr := 10.0 + 6.0 * fl
				var hot := col.lightened(0.45)
				bt.dot(c, sr * 1.6, Color(col, (0.18 + 0.4 * fl) * a))
				F._ring(bt, c, sr, 2.2 + 2.0 * fl, Color(hot, 0.9 * a), 24)
				var pts := PackedVector2Array()
				for v in 4:
					pts.append(c + Vector2.from_angle(t * 2.0 + TAU * v / 3.0) * sr * 0.75)
				bt.polyline(pts, Color(hot, 0.9 * a), 1.8)
				bt.dot(c, 2.4 + 2.0 * fl, Color(1.0, 1.0, 1.0, 0.9 * a))
