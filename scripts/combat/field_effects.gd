extends RefCounted
## What lingers in the room (main.fields): spell fields (the Lightning Rod,
## wind walls, cyclones, waves, whirlpools, rain of arrows), Rune Artist's
## runes and wards, Sandshaper's stone walls, rubble, smoke, decoys and
## toxic clouds, grafts lying on the floor, burning ground and meteors, and
## the climber's fire exploding. The lists themselves (main.waves,
## main.flames, main.runes...) stay on main.gd, where they're drawn and
## cast into; this script ticks them (from main._physics_process).

const BondScript := preload("res://scripts/growth/bond.gd")
const AnimScript := preload("res://scripts/draw/anim.gd")
const Reactions := preload("res://scripts/combat/reactions.gd")
const Synergies := preload("res://scripts/growth/synergies.gd")

var main  # the game's root (main.gd)


func _init(m) -> void:
	main = m


## Ticks the spells that linger in the room: rods, wind walls, cyclones, rain.
func tick(delta: float) -> void:
	update_ground(delta)
	update_runes(delta)
	_update_flames(delta)
	if main.trap_view != null:
		main.trap_view.tick(delta)
	main.track_t -= delta
	BondScript.tick_rod(main, delta)  # Lightning Rod: its beats and its burst
	for w in main.walls:
		w["t"] -= delta
	main.walls = main.walls.filter(func(w): return w["t"] > 0.0)
	for c in main.cyclones:
		c["t"] -= delta
		BondScript.gryphon().steer_cyclone(main, c, delta)  # (Eye of the Storm's Apex: you steer it)
		for e in main.enemies():
			var to: Vector2 = c["pos"] - e.global_position
			if to.length() < c["r"] + e.radius:
				e.airborne = maxf(e.airborne, 0.3)
				e.knock = to.normalized() * minf(to.length() * 3.0, 120.0)
	main.cyclones = main.cyclones.filter(func(c): return c["t"] > 0.0)
	_update_waves(delta)
	for m in main.maelstroms:
		m["t"] -= delta
		m["tick"] -= delta
		var hurt: bool = m["tick"] <= 0.0
		if hurt:
			m["tick"] = 0.5
		for e in main.enemies():
			var to: Vector2 = m["pos"] - e.global_position
			if to.length() < m["r"] + e.radius:
				e.knock = to.normalized() * minf(to.length() * 4.0, 260.0)
				if float(m.get("drench", 0.0)) > 0.0:
					BondScript.kraken().drench(e, float(m["drench"]), float(m.get("linger", 2.0)))  # (its Apex)
				if hurt:
					e.take_hit(m["damage"], Vector2.ZERO, 0.0)
					Reactions.apply(main, e, "soaked", float(Reactions.STATES["soaked"]["seconds"]), "maelstrom")
	main.maelstroms = main.maelstroms.filter(func(m): return m["t"] > 0.0)
	for r in main.rains:
		r["t"] -= delta
		r["tick"] -= delta
		BondScript.gryphon().follow_quarry(main, r, delta)  # (Rain of Arrows' Apex: it follows your Quarry)
		if r["tick"] <= 0.0:
			r["tick"] = 0.12
			# Each volley: one arrow at random, one at a foe caught in the area.
			var spots: Array = [r["pos"] + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * r["r"]]
			var inside: Array = main.enemies().filter(func(e): return e.global_position.distance_to(r["pos"]) < r["r"] + e.radius)
			if not inside.is_empty():
				spots.append(inside[randi() % inside.size()].global_position + Vector2(randf_range(-8, 8), randf_range(-8, 8)))
			for at in spots:
				if main.fx != null:
					main.fx.falling_arrow(at, r["color"])
				for e in main.enemies():
					if e.global_position.distance_to(at) < e.radius + 16.0:
						e.take_hit(r["damage"], Vector2.ZERO, 0.0)
	main.rains = main.rains.filter(func(r): return r["t"] > 0.0)


func add_wave(origin: Vector2, dir: Vector2, width: float, travel: float, dmg: float, push: float, carry: bool, color: Color, extra := {}) -> void:
	var w := {"pos": origin + dir * 16.0, "dir": dir, "width": width, "left": travel, "dmg": dmg, "push": push, "carry": carry, "hit": [], "color": color}
	w.merge(extra)
	main.waves.append(w)


## Waves roll forward. An aimed surge shoves each foe it meets once; Carry
## (bond.gd _carry) sweeps foes along with it: struck as they're picked up,
## drawn together, hurt when they crash into each other, harder against a
## wall or pillar; where the wave runs out it lets them go.
func _update_waves(delta: float) -> void:
	var was_ctx: Dictionary = main.blow_ctx
	for w in main.waves:
		main.blow_ctx = w.get("facet_ctx", was_ctx)  # (a wave a facet shaped strikes as its cast: facets.gd)
		var step := 520.0 * delta
		w["left"] -= step
		var dir: Vector2 = w["dir"]
		var side := dir.orthogonal()
		w["pos"] += dir * step
		for e in main.enemies():
			if e.dead:
				continue
			var rel: Vector2 = e.global_position - w["pos"]
			if absf(rel.dot(side)) > w["width"] * 0.5 + e.radius:
				continue
			var along := rel.dot(dir)
			if along < -e.radius - step or along > e.radius + 10.0:
				continue
			if w["carry"]:
				if not (e in w["hit"]):
					w["hit"].append(e)
					e.take_hit(w["dmg"], dir, 0.0)
					_wave_states(e, w)
					if not is_instance_valid(e) or e.dead:
						continue
				var lateral := rel.dot(side)
				var pull := -side * lateral * minf(1.0, float(w.get("gather", 0.0)) * delta)
				var col = e.move_and_collide(dir * step + pull)
				if col != null:
					_break_against_wall(e, w)
			elif not (e in w["hit"]):
				w["hit"].append(e)
				e.tide_push(dir * w["push"])
				e.take_hit(w["dmg"], dir, w["push"])
				_wave_states(e, w)
		if w["carry"]:
			_carried_collide(w)
		if not main.room.grow(-10.0).has_point(w["pos"]) or w["left"] <= 0.0:
			if w["carry"]:
				var inside: bool = main.room.grow(-10.0).has_point(w["pos"])
				for e in w["hit"]:
					if is_instance_valid(e) and not e.dead and e.global_position.distance_to(w["pos"]) < w["width"]:
						if inside:
							e.knock = dir * 160.0  # (the wave ran out: it lets go)
						else:
							_break_against_wall(e, w)
			w["left"] = -1.0
	main.blow_ctx = was_ctx
	main.waves = main.waves.filter(func(w): return w["left"] > 0.0)


## What a wave leaves on each foe it meets (its "states": {state: seconds},
## reactions.gd). Tempest (Stormcaller and Tidecaller): a soaking wave
## charges them as well.
func _wave_states(e, w: Dictionary) -> void:
	var sts: Dictionary = w.get("states", {})
	if sts.is_empty() or not is_instance_valid(e) or e.dead:
		return
	for st in sts:
		Reactions.apply(main, e, String(st), float(sts[st]), w.get("source"), float(w.get("amount", 0.0)))
	if sts.has("soaked") and Synergies.has(main.player, "tempest") and is_instance_valid(e) and not e.dead:
		Reactions.apply(main, e, "charged", Synergies.num("tempest", "charged"), "tempest")


## Carry: foes the wave holds that touch both take its collision hit (each
## pair once; each foe at most `max_collide` times a wave).
func _carried_collide(w: Dictionary) -> void:
	var dmg := float(w.get("collide", 0.0))
	if dmg <= 0.0:
		return
	if not w.has("pairs"):
		w["pairs"] = {}
		w["bumps"] = {}
	var held: Array = w["hit"].filter(func(e): return is_instance_valid(e) and not e.dead and absf((e.global_position - w["pos"]).dot(w["dir"])) < e.radius + 24.0)
	var cap := int(w.get("max_collide", 3))
	for i in held.size():
		for j in range(i + 1, held.size()):
			var a = held[i]
			var b = held[j]
			if not is_instance_valid(a) or not is_instance_valid(b) or a.dead or b.dead:
				continue
			if a.global_position.distance_to(b.global_position) > a.radius + b.radius + 6.0:
				continue
			var key := "%d:%d" % [mini(a.get_instance_id(), b.get_instance_id()), maxi(a.get_instance_id(), b.get_instance_id())]
			if w["pairs"].has(key):
				continue
			w["pairs"][key] = true
			main.fx_burst((a.global_position + b.global_position) * 0.5, -w["dir"], w["color"], 8, 180.0)
			for e in [a, b]:
				var n: int = int(w["bumps"].get(e.get_instance_id(), 0))
				if n < cap and is_instance_valid(e) and not e.dead:
					w["bumps"][e.get_instance_id()] = n + 1
					e.take_hit(dmg, Vector2.ZERO, 0.0)
			main.sfx_at((a.global_position + b.global_position) * 0.5, "hit_heavy", 1.1, -6.0)


func _break_against_wall(e, w: Dictionary) -> void:
	if e in w.get("broken", []):
		return
	if not w.has("broken"):
		w["broken"] = []
	w["broken"].append(e)
	main.fx_burst(e.global_position, -w["dir"], w["color"], 10, 220.0)
	main.sfx_at(e.global_position, "hit_heavy", 0.8, -2.0)
	e.take_hit(float(w.get("crash", w["dmg"])), Vector2.ZERO, 0.0, true)
	if main.player.has_bond("tidecaller"):
		e.stagger(1.2)  # Undercurrent: driven into a wall, stunned


## Rune Artist's fields: traps that go off under foes, circles foes can't enter.
func update_runes(delta: float) -> void:
	for w in main.wards:
		w["t"] -= delta
	main.wards = main.wards.filter(func(w): return w["t"] > 0.0)
	for s in main.sigils:
		s["t"] -= delta
	main.sigils = main.sigils.filter(func(s): return s["t"] > 0.0)
	for w in main.wards:
		for e in main.enemies():
			var to: Vector2 = e.global_position - w["pos"]
			var edge: float = w["r"] + e.radius
			if to.length() < edge:
				var out := to.normalized() if to.length() > 0.1 else Vector2.RIGHT
				var dest: Vector2 = w["pos"] + out * edge
				if not main.is_solid(dest):  # never through a wall
					e.global_position = dest
				e.knock = out * 140.0
	for r in main.runes:
		r["t"] -= delta
		r["arm"] = float(r.get("arm", 0.0)) - delta  # (a Forge Rune arms a moment after it's left)
	main.runes = main.runes.filter(func(r): return r["t"] > 0.0)
	var fired := false
	for r in main.runes:
		if float(r["arm"]) > 0.0:
			continue
		for e in main.targets():
			if e.global_position.distance_to(r["pos"]) < r["r"] + e.radius:
				fired = true
				r["fire"] = true
				if r["linked"]:
					for other in main.runes:
						other["fire"] = true
				break
	if fired:
		var went: Array = main.runes.filter(func(x): return x.get("fire", false))
		for r in went:
			_detonate_rune(r)
		main.runes = main.runes.filter(func(x): return not x.get("fire", false))
		BondScript.wyvern().runes_fired(main, went)  # (Linked Runes: fire runs between them)


func _detonate_rune(r: Dictionary) -> void:
	var was_ctx: Dictionary = main.blow_ctx
	main.blow_ctx = r.get("facet_ctx", was_ctx)  # (a rune a facet shaped strikes as its cast: facets.gd)
	for e in main.targets():
		var to: Vector2 = e.global_position - r["pos"]
		if to.length() < r["blast"] + e.radius:
			e.take_hit(r["damage"], to.normalized(), 180.0, true)
			if not e.dead:
				e.stagger(0.6)
			if not e.dead and r.has("burn"):  # (a Forge Rune: fire)
				Reactions.apply(main, e, "burning", float(r.get("burn_t", 3.0)), "forge rune", float(r["burn"]))
	main.blow_ctx = was_ctx
	main.fx_ring(r["pos"], r["color"], r["blast"], 0.35, 5.0)
	main.fx_burst(r["pos"], Vector2.ZERO, r["color"], 14, 260.0)
	main.light_flash(r["pos"], r["color"], 1.3, 1.4, 0.3)
	main.sfx_at(r["pos"], "zap", 0.8)
	main.shake(4.0)
	if r.get("knot", false):
		load("res://scripts/growth/facets.gd").knot(main, r["pos"], r["color"])  # (a rune laid with Gravity: facets.gd)


## Sandshaper's walls: a row of stones that blocks foes (not you) and their shots.
func add_stone_wall(points: Array, r: float, t: float, fault := false) -> void:
	for pt in points:
		var pos: Vector2 = pt
		if not main.room.has_point(pos):
			continue
		var body := StaticBody2D.new()
		body.collision_layer = 8  # only monsters collide with these
		body.collision_mask = 0
		body.position = pos
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = r
		shape.shape = circle
		body.add_child(shape)
		main.add_child(body)
		main.stone_walls.append({"pos": pos, "r": r, "t": t, "body": body, "fault": fault})


func blocks_shot(pos: Vector2) -> bool:
	for w in main.stone_walls:
		if pos.distance_to(w["pos"]) < w["r"] + 3.0:
			return true
	return false


func update_ground(delta: float) -> void:
	for w in main.stone_walls:
		w["t"] -= delta
		if w["t"] <= 0.0 and is_instance_valid(w["body"]):
			w["body"].queue_free()
	main.stone_walls = main.stone_walls.filter(func(w): return w["t"] > 0.0)
	for list in [main.rubble, main.pits, main.smokes, main.decoys]:
		for x in list:
			x["t"] -= delta
	main.rubble = main.rubble.filter(func(x): return x["t"] > 0.0)
	main.pits = main.pits.filter(func(x): return x["t"] > 0.0)
	main.smokes = main.smokes.filter(func(x): return x["t"] > 0.0)
	main.decoys = main.decoys.filter(func(x): return x["t"] > 0.0)
	main.ashfall_t -= delta
	# Toxic Clouds poison foes inside them, a stack every half second.
	for c in main.clouds:
		c["t"] -= delta
		c["tick"] -= delta
		if c["tick"] <= 0.0:
			c["tick"] = 0.5
			for e in main.targets():
				if e.global_position.distance_to(c["pos"]) < c["r"] + e.radius:
					e.add_venom(1)
	main.clouds = main.clouds.filter(func(c): return c["t"] > 0.0)
	# Smoke and decoys: foes lose track of you.
	for e in main.enemies():
		if e.is_boss():
			continue
		for sm in main.smokes:
			if e.global_position.distance_to(sm["pos"]) < sm["r"] + e.radius:
				e.lose_track(0.6, null)
		for d in main.decoys:
			if e.global_position.distance_to(d["pos"]) < 320.0:
				e.lose_track(0.4, d)
				if e.global_position.distance_to(d["pos"]) < e.radius + 14.0 and d["t"] > 0.8:
					d["t"] = 0.8  # struck: the ash copy crumbles
					main.fx_burst(d["pos"], Vector2.ZERO, Color(0.6, 0.55, 0.55), 12, 180.0)


## How much rubble slows a foe here (1 is not at all).
func rubble_slow(pos: Vector2) -> float:
	for r in main.rubble:
		if pos.distance_to(r["pos"]) < r["r"]:
			return 0.5
	return 1.0


## Binds a graft to its body part, if that part is still free.
func add_graft(kind: String) -> bool:
	var part: String = main.graft_part(kind)
	if main.grafts.has(part):
		return false
	main.grafts[part] = kind
	main.graft_order.append(part)
	main.fx_text(main.player.global_position + Vector2(0, -44), "Grafted: %s to your %s" % [kind, part], Color(0.75, 0.55, 0.7))
	main.sfx("hit_slime", 0.8)
	# Grafting III: a new graft heals its body part's burn.
	if main.player.passive_rank("grafter") >= 3 and main.player.bonds.has(part) and main.player.bonds[part].burned:
		main.player.bonds[part].burned = false  # (below Burned, a stair's way: strain.gd)
		main.fx_text(main.player.global_position + Vector2(0, -60), "your %s heals" % part, Color(0.75, 0.55, 0.7))
	return true


func update_grafts(delta: float) -> void:
	for g in main.graft_drops:
		g["t"] -= delta
		if main.player != null and main.player.global_position.distance_to(g["pos"]) < 24.0 and add_graft(g["kind"]):
			g["t"] = 0.0
	main.graft_drops = main.graft_drops.filter(func(g): return g["t"] > 0.0)


func in_sigil(pos: Vector2) -> bool:
	for s in main.sigils:
		if pos.distance_to(s["pos"]) < s["r"]:
			return true
	return false


## Burning floor: hurts the climber standing in it, a little at a time.
## `friendly` fire (the climber's own) burns monsters instead.
func add_flame(pos: Vector2, r: float, t: float, friendly := false) -> void:
	main.flames.append({"pos": pos, "r": r, "t": t, "max": t, "friendly": friendly, "tick": 0.0})


func _update_flames(delta: float) -> void:
	# Kindled II (Flame Contractor): your burning ground slowly spreads.
	var spread := 0.0
	if main.player != null and main.player.passive_rank("flame_contractor") >= 2:
		spread = BondScript.Bonds.passive_num("flame_contractor", 2, "spread", 4.0)
	for f in main.flames:
		f["t"] -= delta
		if f.get("friendly", false):
			if spread > 0.0:
				if not f.has("r0"):
					f["r0"] = f["r"]
				f["r"] = minf(float(f["r0"]) * BondScript.Bonds.passive_num("flame_contractor", 2, "spread_most", 1.6), float(f["r"]) + spread * delta)
			f["tick"] -= delta
			if f["tick"] <= 0.0:
				f["tick"] = 0.5
				for e in main.targets():
					if e.global_position.distance_to(f["pos"]) < f["r"] + e.radius:
						e.take_hit(3.0, Vector2.ZERO, 0.0)
						kindled(e)
						if not e.dead:
							Synergies.scald(main, e)  # (Scald, Tidecaller and Flame Contractor: a soaked foe bursts into steam)
						if not e.dead:
							Reactions.apply(main, e, "burning", float(Reactions.STATES["burning"]["seconds"]), "fire ground")
						# Wildfire (Flame Contractor and Flamewing): burning ground feeds the aura's heat.
						if main.player != null and main.player.aura_part != "" and Synergies.has(main.player, "wildfire"):
							main.player.aura_heat = minf(60.0, main.player.aura_heat + Synergies.num("wildfire", "heat"))
	main.flames = main.flames.filter(func(f): return f["t"] > 0.0)
	# Meteors land.
	for m in main.meteors:
		m["t"] -= delta
		if m["t"] <= 0.0:
			explode(m["pos"], m["r"], m["dmg"], m["color"])
			main.shake(10.0)
	main.meteors = main.meteors.filter(func(m): return m["t"] > 0.0)
	if main.player == null or main.player.dead:
		return
	var underfoot := false  # (any fire, yours or not: Fireproof II)
	var hostile := false
	for f in main.flames:
		if main.player.global_position.distance_to(f["pos"]) < f["r"] + main.player.radius * 0.5:
			underfoot = true
			if not f.get("friendly", false):
				hostile = true
				main.player.stand_in_fire(delta)
				break
	if underfoot:
		main.player.fire_underfoot(delta, hostile)


## The climber's fire explodes: hurts every foe in the circle.
func explode(pos: Vector2, r: float, dmg: float, color: Color) -> void:
	if main.cracks != null:
		main.cracks.blast(pos, r)  # (a burst breaks a cracked wall)
		if main.wings != null:
			main.wings.blast(pos, r)  # (and a hidden wall or sealed door: its portal opens)
	if main.pockets != null:
		main.pockets.blast(pos, r)  # (a pocket's panes shatter, its levers throw)
	if main.tower_floor != null:
		main.tower_floor.blast(pos, r)  # (a tower's own ground: the Thornwild's thorns burn)
	for e in main.targets():
		var to: Vector2 = e.global_position - pos
		if to.length() < r + e.radius:
			e.take_hit(dmg, to.normalized() if to.length() > 0.1 else Vector2.ZERO, 200.0, true)
			kindled(e)
			if not e.dead:
				Reactions.apply(main, e, "burning", float(Reactions.STATES["burning"]["seconds"]), "fire")
	main.fx_ring(pos, color, r, 0.35, 6.0)
	main.fx_burst(pos, Vector2.ZERO, color, 18, 300.0)
	main.light_flash(pos, color, 1.0 + r / 60.0, 2.0, 0.35)
	main.sfx_at(pos, "hit_heavy", 0.7)
	main.shake(4.0 + AnimScript.num("shake", "blast") * clampf(r / 120.0, 0.0, 1.0))


## Flame Contractor's Kindled: a foe your fire kills leaves burning ground.
func kindled(e) -> void:
	if e.dead and main.player != null and main.player.has_bond("flame_contractor"):
		add_flame(e.global_position, 26.0, 3.0, true)
		# Kindled III: each foe your fire kills gives the mark back some essence (once a foe).
		if main.player.passive_rank("flame_contractor") >= 3 and not e.has_meta("kindled_refund"):
			e.set_meta("kindled_refund", true)
			for b in main.player.bonds.values():
				if b.id == "flame_contractor":
					b.essence = minf(b.capacity(), b.essence + BondScript.Bonds.passive_num("flame_contractor", 3, "refund", 2.0))
