extends Node2D
## THE FIRST TOURNAMENT'S ROOMS IN PLAY (phases 1 and 2: tutorial.gd begins
## it, training_rooms.gd holds the maps). It lays out what the rooms hold,
## runs it, watches each part's skill being done, opens the room's door once
## its thing is done, and draws it all (flat warnings, shaded things).
##
## What it runs, room by room:
##   pits      gaps across the whole room (main.gd chasms): fall in and you're
##             back on the lip, a little hurt (catch_fall); a pit is crossed
##             only by a jump over it
##   spikes    a band of spike plates on one beat (traps.gd, outlined)
##   volleys   arrow slits in the north wall: a lane wakes as you come near
##             (its slits glow first), then fires without end; walk in and the
##             arrows throw you back; only a roll's untouchable moment gets
##             through (two lanes close together: two rolls back to back)
##   armory    a shield dummy (only a finisher breaks it), a bell (fists ring it
##             to full), a target across a chasm (a shot lowers the bridge),
##             two braziers (the wand lights them: the door opens) and thick
##             vines past the door (a powered wand shot burns them)
##   yard      a crowd along the north wall that cheers each parry; sapping mist
##             across the room (it drains health to RULES "mist" "floor")
##   shrine    a body outline that glows where the body worked hardest, the
##             practice mark lit on that part, and a cracked wall (a cast of the
##             mark breaks it, its pool draining as you cast)
##   stair     the bank: what the floor gave flies from the counter into the
##             stair, then into you (the mark's pool refills and grows a notch)
##   gauntlet  creatures in two waves, the home tower's traps, a real puzzle,
##             and the stair's iron gate forming as you arrive (roll under it in
##             time, or beat its two guards, or break it)
## Its words and numbers are here (LOOK, RULES, TEXT).

const UI := preload("res://scripts/ui/ui.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const Traps := preload("res://scripts/world/traps.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Prop := preload("res://scripts/tutorial/training_prop.gd")
const Rooms := preload("res://scripts/tutorial/training_rooms.gd")
const Catalog := preload("res://scripts/world/puzzles/catalog.gd")
const Offhand := preload("res://scripts/items/offhand.gd")

static var LOOK := {
	"warn": Color(1.0, 0.72, 0.3, 0.55), "hot": Color(1.0, 0.35, 0.25, 0.95), "arrow": Color(0.86, 0.8, 0.66), "fletch": Color(0.85, 0.3, 0.25),
	"slit": Color(0.06, 0.05, 0.07), "glow": Color(1.0, 0.55, 0.3), "mist": Color(0.55, 0.78, 0.42), "plank": Color(0.46, 0.31, 0.18),
	"chain": Color(0.55, 0.55, 0.6), "brazier": Color(0.36, 0.34, 0.38), "fire": Color(1.0, 0.58, 0.22), "vine": Color(0.24, 0.42, 0.18),
	"leaf": Color(0.36, 0.58, 0.26), "stone": Color(0.36, 0.33, 0.38), "crack": Color(1.0, 0.8, 0.45), "outline": Color(0.75, 0.8, 1.0),
	"lead": Color(1.0, 0.86, 0.45), "gate": Color(0.62, 0.6, 0.66), "orb": Color(0.95, 0.85, 0.55), "skin": Color(0.86, 0.72, 0.58),
	"cloth": [Color(0.55, 0.22, 0.2), Color(0.24, 0.36, 0.58), Color(0.3, 0.5, 0.3), Color(0.6, 0.5, 0.22), Color(0.45, 0.3, 0.55), Color(0.5, 0.48, 0.44)],
}
## fall_hurt: the share of health a fall into a pit costs. volley: how near
## (px) a lane wakes, how long its slits glow first, a blow when walked into
## (health), how hard it throws you back (px), its arrows' speed and gap.
## mist: health a second while in it, never below "floor" of your health.
## wand / vines / crack: how far and how true (degrees) a wand shot, a powered
## shot or a cast must be aimed to reach them, and the shot's speed. enter:
## tiles into a room before its door behind you shuts. bank: the stair's
## show, in seconds, and how much the mark's pool deepens (a share of a step).
## gate: the stair's iron gate in the gauntlet (seconds to form, blows to
## break: a plain blow 1, a finisher 2). stair_reach: how near the stair.
static var RULES := {
	"fall_hurt": 0.08,
	"volley": {"wake": 150.0, "warn": 0.9, "dmg": 4.0, "push": 26.0, "speed": 820.0, "gap": 26.0},
	"mist": {"drain": 55.0, "floor": 0.45},
	"wand": {"reach": 420.0, "angle": 24.0, "speed": 540.0},
	"vines": {"reach": 400.0, "angle": 28.0},
	"crack": {"reach": 360.0, "angle": 32.0},
	"enter": 1.6,
	"bank": {"fly": 1.2, "into": 1.0, "grow": 0.9, "hold": 0.7, "deepen": 0.25},
	"gate": {"window": 10.0, "hp": 12.0},
	"stair_reach": 34.0,
	"cheer": 1.2,
}
static var TEXT := {
	"lip": "Back on the lip",
	"thrown": "Thrown back",
	"too_thick": "Too thick: power it",
	"aim_crack": "Aim at the cracked wall",
	"lit": "Lit",
	"burned": "The vines burn away",
	"broke": "The wall gives way",
	"cheer": "The crowd cheers!",
	"bridge": "The bridge lowers",
	"banked": "Banked",
	"into_mark": "Into your mark",
	"into_body": "Into you",
	"grows": "Your mark grows",
	"gate_forming": "The gate closes in %d",
	"gate_up": "The gate is down",
	"gate_slip": "Under the gate!",
	"gate_lifts": "Its guards beaten, the gate lifts",
	"gate_broken": "The gate breaks",
	"door_opens": "The door opens",
	"mist_rises": "The mist rises",
	"lead_part": "Your %s worked hardest",
}

var main
var tut
var phase := 0
var rooms: Array = []
var room_at := -1
var entered := {}
var bands := {}  # "room:band" -> {"inside", "air", "rolled", "crossed"}
var lanes := {}  # "room:band" -> {"state": sleep|warn|fire, "t"}
var props := {}  # look -> prop (training_prop.gd)
var braziers: Array = []  # {pos, lit, t, body}
var walls: Array = []  # {kind: vines|crack, rect, tiles, body, broken, t, room}
var bridge := 0.0  # 0 raised .. 1 down
var bridge_on := false
var cheer := 0.0
var mist_on := false
var bank := {}  # the stair's show while it plays
var gate := {}  # the gauntlet's iron gate
var stair_live := false  # the stair is open to step on (drawn open)
var pending: Array = []  # {t, what, i}: a wand shot or a cast on its way
var waves_sent := {}
var mobs: Array = []
var casters: Array = []
var hazards: Array = []
var stands: Array = []  # the onlookers' stands' bodies (not walked on)
var trap_start := {}  # trap rooms walked into on the near side of their traps
var lead_shown := 0.0  # the shrine's outline, lighting up
var soak_view := {}  # the body's shares as the shrine shows them
var _was_off := false
var _powered0 := 0
var _spells0 := 0
var _parries0 := 0
var _last_x := 0.0
var _clock := 0.0
var over: Node2D  # drawn over the bodies: arrows, mist, the crowd, the bank's orbs


func setup(m, t, laid: Array, ph: int) -> void:
	main = m
	tut = t
	phase = ph
	rooms = laid
	z_index = -3  # (over the floor and its traps' tells, under everyone)
	over = Node2D.new()
	over.z_index = 3
	over.draw.connect(_draw_over)
	add_child(over)
	var p = main.player
	_powered0 = int(p.powered_uses)
	_spells0 = int(p.spells_cast)
	_parries0 = int(main.arena.parries)
	_last_x = p.global_position.x
	for r in rooms:
		var i := int(r["index"])
		for k in (r["bands"] as Array).size():
			bands["%d:%d" % [i, k]] = {"inside": false, "air": false, "rolled": false, "crossed": false}
			if String(r["bands"][k]["kind"]) == "volley":
				lanes["%d:%d" % [i, k]] = {"state": "sleep", "t": 0.0}
		var pos: Dictionary = r["pos"]
		for pair in [["d", "shield"], ["b", "bell"], ["t", "target"]]:
			if pos.has(pair[0]):
				var pr = Prop.new()
				pr.setup_prop(main, String(pair[1]))
				pr.position = pos[pair[0]][0]
				main.add_child(pr)
				props[pair[1]] = pr
		if pos.has("g"):
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for at in pos["g"]:
				lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.y))
				hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.y))
			var stand := Rect2(lo - Vector2(Rooms.CELL, Rooms.CELL) * 0.5, hi - lo + Vector2(Rooms.CELL, Rooms.CELL))
			r["stand"] = stand
			stands.append(_body_rect(stand))
		for at in pos.get("r", []):
			braziers.append({"pos": at, "lit": false, "t": 0.0, "body": _body_circle(at, 13.0)})
		match String(r.get("passage", "")):
			"vines":
				var h: Rect2 = r["passage_rect"]
				_wall("vines", Rect2(h.position + Vector2(Rooms.CELL, 0), Vector2(Rooms.CELL, h.size.y)), i)
		if String(r.get("exit", "")) == "crack":
			var h2: Rect2 = r["passage_rect"]
			_wall("crack", Rect2(h2.position, Vector2(Rooms.CELL, h2.size.y)), i)
	_lay_chasms()
	_lay_traps()
	_lay_puzzle()
	queue_redraw()


## Takes everything away (the phase over, or the arena left).
func clear() -> void:
	for pr in props.values():
		if is_instance_valid(pr):
			pr.queue_free()
	props.clear()
	for b in braziers:
		if is_instance_valid(b["body"]):
			b["body"].queue_free()
	braziers.clear()
	for w in walls:
		if is_instance_valid(w["body"]):
			w["body"].queue_free()
	walls.clear()
	for sb in stands:
		if is_instance_valid(sb):
			sb.queue_free()
	stands.clear()
	for e in mobs + casters:
		if is_instance_valid(e):
			e.queue_free()
			e.remove_from_group("enemies")
	mobs.clear()
	casters.clear()
	if main != null and main.room_view != null:
		main.room_view.stair_open = false


func _body_circle(at: Vector2, r: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = r
	shape.shape = c
	body.add_child(shape)
	main.add_child(body)
	return body


func _body_rect(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	main.add_child(body)
	return body


## A wall across a passage (vines, a cracked wall): solid until it goes.
func _wall(kind: String, rect: Rect2, room: int) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	main.add_child(body)
	var tiles: Array = []
	for y in int(rect.size.y / Rooms.CELL):
		tiles.append(Vector2i(int((rect.position.x - main.room.position.x) / Rooms.CELL), int((rect.position.y - main.room.position.y) / Rooms.CELL) + y))
	main.set_tiles_solid(tiles, true)
	walls.append({"kind": kind, "rect": rect, "tiles": tiles, "body": body, "broken": false, "t": 0.0, "room": room})


func _break_wall(w: Dictionary) -> void:
	if w["broken"]:
		return
	w["broken"] = true
	w["t"] = 0.0
	if is_instance_valid(w["body"]):
		w["body"].queue_free()
	main.set_tiles_solid(w["tiles"], false)
	if main.fog != null:
		main.fog.set("last_tile", Vector2i(-999, -999))
	var c: Rect2 = w["rect"]
	if String(w["kind"]) == "vines":
		main.fx_burst(c.get_center(), Vector2.ZERO, LOOK["fire"], 22, 200.0)
		main.light_flash(c.get_center(), LOOK["fire"], 1.8, 1.8, 0.4)
		main.fx_text(c.get_center() + Vector2(0, -50), TEXT["burned"], LOOK["fire"])
		main.sfx("burn", 0.9, -2.0, 0.0)
	else:
		main.fx_burst(c.get_center(), Vector2.RIGHT, LOOK["stone"].lightened(0.3), 26, 240.0)
		main.fx_text(c.get_center() + Vector2(0, -50), TEXT["broke"], LOOK["crack"])
		main.sfx("stone_thud", 0.8, 0.0, 0.0)
		main.sfx("glass_break", 0.6, -8.0, 0.0)
	main.shake(6.0)
	queue_redraw()


func wall(kind: String) -> Dictionary:
	for w in walls:
		if String(w["kind"]) == kind:
			return w
	return {}


## Every gap of the floor (pits and the armory's chasm, but its bridge once lowered).
func _lay_chasms() -> void:
	var list: Array = []
	for r in rooms:
		for b in r["bands"]:
			var rect: Rect2 = b["rect"]
			match String(b["kind"]):
				"pit":
					list.append(rect)
				"chasm":
					var rows: Array = b.get("bridge", [])
					if rows.is_empty() or not bridge_on:
						list.append(rect)
					else:
						var top := rect.position.y + float(rows[0]) * Rooms.CELL
						var bot := rect.position.y + (float(rows[-1]) + 1.0) * Rooms.CELL
						list.append(Rect2(rect.position, Vector2(rect.size.x, top - rect.position.y)))
						list.append(Rect2(rect.position.x, bot, rect.size.x, rect.end.y - bot))
	main.grid.set_chasms(list)


## The traps: the corridor's spike band (one beat), the gauntlet's trap room
## (the home tower's own kind, at half damage), outlined (arena.gd).
func _lay_traps() -> void:
	hazards = []
	for r in rooms:
		for b in r["bands"]:
			if String(b["kind"]) != "spikes":
				continue
			var rect: Rect2 = b["rect"]
			var y := rect.position.y + Rooms.CELL * 0.5
			while y < rect.end.y:
				var tr: Dictionary = Traps.make(Vector2(rect.get_center().x, y), "spikes", false, 2)
				tr["trigger"] = "timed"
				tr["cycle"] = float(b.get("beat", 2.6))
				tr["warn"] = 0.7
				tr["fire"] = 0.7
				tr["timer"] = 1.2
				tr["dmg"] = float(tr["dmg"]) * 0.5
				tr["band"] = rect  # (outlined as one band: arena.gd _draw_warnings)
				hazards.append(tr)
				y += Rooms.CELL
		if String(r.get("slot", "")) == "traps":
			var kind := String(load("res://scripts/train/tournaments.gd").location(String(main.arena.ev.get("station", ""))).get("hazard", "spikes"))
			if not Traps.KINDS.has(kind):
				kind = "spikes"
			var how: Dictionary = Rooms.TRAP_LAYOUT.get(kind, {})
			var k := 0
			for at in r["pos"].get("T", []):
				var tr: Dictionary = Traps.make(at, kind, false, 2)
				tr["dmg"] = float(tr["dmg"]) * 0.5
				tr["warn"] = maxf(Traps.val(tr, "warn"), 0.8)
				if how.has("dir"):
					tr["dir"] = Vector2(how["dir"])
					var room_end: float = (r["rect"] as Rect2).end.y
					tr["len"] = clampi(int(how.get("len", 3)), 1, maxi(1, int((room_end - at.y) / Rooms.CELL + 0.5)))  # (never past the room's far wall)
					Traps.fit(tr)
				if bool(how.get("timed", false)):
					tr["trigger"] = "timed"
					tr["cycle"] = 2.4
					tr["fire"] = 0.7
				if String(tr.get("trigger", "")) == "timed":
					tr["timer"] = 1.0 + float(how.get("stagger", 0.4)) * float(k % 4)
				hazards.append(tr)
				k += 1
	main.traps = hazards.duplicate()
	if main.trap_view != null:
		main.trap_view.reset()
	tut.hazards = hazards


## The gauntlet's puzzle room: one easy puzzle (tier 1) of its kind in its hall.
func _lay_puzzle() -> void:
	if main.puzzle == null:
		return
	for r in rooms:
		if String(r.get("puzzle", "")) == "":
			continue
		var rect: Rect2 = r["rect"]
		var sz := Rooms.size_of(r)
		var rows: Array = []
		for y in sz.y:
			rows.append(".".repeat(sz.x))
		var spec: Dictionary = Catalog.make(String(r["puzzle"]), {"rect": rect, "rows": rows, "id": "training"}, {}, 1, main.tower, [])
		if spec.is_empty():
			spec = Catalog.make("bells", {"rect": rect, "rows": rows, "id": "training"}, {}, 1, main.tower, [])
		if spec.is_empty():
			return
		spec["rewards"] = []  # (no essence orbs: the part pays its own)
		spec["mode"] = ""
		main.puzzle.setup(spec)
		r["laid_puzzle"] = String(spec.get("kind", r["puzzle"]))
		return


# --- each frame -----------------------------------------------------------------------------------

func tick(delta: float, p) -> void:
	_clock += delta
	cheer = maxf(0.0, cheer - delta)
	var was := room_at
	var now := room_of(p.global_position)
	if now >= 0 and not entered.has(now):
		var r: Dictionary = rooms[now]
		var deep: float = p.global_position.x - (r["rect"] as Rect2).position.x
		if deep >= float(RULES["enter"]) * Rooms.CELL or now == 0:
			room_at = now
			entered[now] = true
			_entered(now)  # (well inside: the door behind shuts; the first room as you start)
		else:
			room_at = was
	elif now >= 0:
		room_at = now
	_bands(delta, p)
	_lanes(delta, p)
	_mist(delta, p)
	_watch_casts(p)
	_tick_pending(delta)
	_tick_bridge(delta)
	_tick_gate(delta, p)
	_tick_bank(delta, p)
	if arena_parries() > _parries0:
		_parries0 = arena_parries()
		if room_at >= 0 and String(rooms[room_at]["id"]) == "yard":
			cheer = float(RULES["cheer"])
			main.fx_text(p.global_position + Vector2(0, -70), TEXT["cheer"], LOOK["lead"])
			main.sfx("clear", 1.5, -10.0, 0.0)
	for w in walls:
		if w["broken"]:
			w["t"] = float(w["t"]) + delta
	for b in braziers:
		if b["lit"]:
			b["t"] = float(b["t"]) + delta
	if lead_shown > 0.0 and lead_shown < 3.0:
		lead_shown += delta
	_last_x = p.global_position.x
	queue_redraw()
	over.queue_redraw()


func arena_parries() -> int:
	return int(main.arena.parries)


## The room (index) a point is in, or -1 (a passage).
func room_of(pos: Vector2) -> int:
	for r in rooms:
		if (r["rect"] as Rect2).grow(2.0).has_point(pos):
			return int(r["index"])
	return -1


## A room walked into for the first time: the door behind shuts, the
## Entity's one line, what the room starts with.
func _entered(i: int) -> void:
	var r: Dictionary = rooms[i]
	if i > 0:
		var prev: Dictionary = rooms[i - 1]
		if prev.has("door_id"):
			for d in main.door_view.list:
				if int(d["lock_id"]) == int(prev["door_id"]) and d["open"]:
					if main.door_view.close_door(d):
						d["lock"] = "training"
	tut.room_entered(i, r)
	match String(r.get("slot", "")):
		"den":
			_send_wave(i, 0)
		"stair":
			_form_gate(i)


## Sends a den's wave `w` (the home station's creatures, soft) at its spots.
func _send_wave(i: int, w: int) -> void:
	var key := "%d:%d" % [i, w]
	if waves_sent.has(key):
		return
	waves_sent[key] = true
	var T = load("res://scripts/train/tournaments.gd")
	var starter: Array = T.location(String(main.arena.ev.get("station", ""))).get("starter", [["slime", "slime"], ["slime", "archer"]])
	var kinds: Array = (starter[clampi(w, 0, starter.size() - 1)] as Array).duplicate()
	var spots: Array = rooms[i]["pos"].get("M", [])
	if w == 1:
		kinds.append(kinds[0])  # (the second wave: one more)
	var weak := 0.6
	for k in kinds.size():
		var at: Vector2 = spots[(k * 2 + w) % maxi(1, spots.size())] if not spots.is_empty() else (rooms[i]["rect"] as Rect2).get_center()
		var e = main.spawn_enemy(String(kinds[k]), at)
		if e == null:
			continue
		e.dmg *= weak
		e.aware = true
		e.notice_t = 0.0
		if e.get("submerged") != null:
			e.submerged = false
		main.fx_ring(e.global_position, e.color, 36.0, 0.35, 3.0)
		mobs.append(e)
	main.sfx("on_guard", 1.0, -4.0, 0.0)


## A trap room's traps from west to east (x of the first less a tile, x of
## the last plus a tile): it's crossed going from before the one to past the other.
func trap_span(i: int) -> Vector2:
	var r: Dictionary = rooms[clampi(i, 0, rooms.size() - 1)]
	var rect: Rect2 = r["rect"]
	var xs: Array = r["pos"].get("T", []).map(func(v): return float(v.x))
	if xs.is_empty():
		return Vector2(rect.position.x + Rooms.CELL * 2.0, rect.end.x - Rooms.CELL * 2.0)
	return Vector2(float(xs.min()) - Rooms.CELL, float(xs.max()) + Rooms.CELL)


func wave_left() -> int:
	return mobs.filter(func(e): return is_instance_valid(e) and e.get("dead") != true).size()


# --- bands: pits, spikes and volleys crossed ------------------------------------------------------

func _bands(_delta: float, p) -> void:
	var at: Vector2 = p.global_position
	for r in rooms:
		var i := int(r["index"])
		var list: Array = r["bands"]
		for k in list.size():
			var rect: Rect2 = list[k]["rect"]
			if absf(at.x - rect.get_center().x) > 400.0:
				continue
			var st: Dictionary = bands["%d:%d" % [i, k]]
			if st["crossed"]:
				continue
			if at.x < rect.position.x and at.y >= rect.position.y and at.y <= rect.end.y:
				st["inside"] = false
				st["air"] = false
				st["rolled"] = false
			elif rect.has_point(at):
				st["inside"] = true
				if p.in_air():
					st["air"] = true
				if float(p.roll_t) > 0.0:
					st["rolled"] = true
			elif at.x > rect.end.x and st["inside"] and at.y >= rect.position.y - 4.0 and at.y <= rect.end.y + 4.0:
				var kind := String(list[k]["kind"])
				if kind == "pit" and not st["air"]:
					continue
				if kind == "volley" and not st["rolled"]:
					continue
				st["crossed"] = true


## How many of these bands (indices in room `i`) have been crossed.
func crossed(i: int, list: Array) -> int:
	var n := 0
	for k in list:
		if bool(bands.get("%d:%d" % [i, int(k)], {}).get("crossed", false)):
			n += 1
	return n


## The volleys: asleep until you come near, then the slits glow, then they
## fire without end. In a firing lane only a roll is safe: anything else is
## thrown back out the way it came.
func _lanes(delta: float, p) -> void:
	var V: Dictionary = RULES["volley"]
	for key in lanes:
		var ln: Dictionary = lanes[key]
		var i := int(String(key).get_slice(":", 0))
		var k := int(String(key).get_slice(":", 1))
		var rect: Rect2 = rooms[i]["bands"][k]["rect"]
		match String(ln["state"]):
			"sleep":
				if absf(p.global_position.x - rect.get_center().x) < float(V["wake"]) and room_of(p.global_position) == i:
					ln["state"] = "warn"
					ln["t"] = 0.0
					main.sfx("trap_click", 0.8, -4.0, 0.0)
			"warn":
				ln["t"] = float(ln["t"]) + delta
				if float(ln["t"]) >= float(V["warn"]):
					ln["state"] = "fire"
					ln["t"] = 0.0
					main.sfx("bow", 1.3, -6.0, 0.0)
			"fire":
				ln["t"] = float(ln["t"]) + delta
				if fmod(float(ln["t"]), 0.45) < delta and absf(p.global_position.x - rect.get_center().x) < 500.0:
					main.sfx_at(Vector2(rect.get_center().x, rect.position.y), "bow", 1.6, -16.0, 0.1)
				var at: Vector2 = p.global_position
				if rect.has_point(at) and not p.dead:
					var safe: bool = float(p.roll_t) > 0.0 and float(p.iframes) > 0.0
					if not safe:
						var west := _last_x <= rect.get_center().x
						p.global_position.x = (rect.position.x - p.radius - float(V["push"])) if west else (rect.end.x + p.radius + float(V["push"]))
						p.roll_t = 0.0
						p.reset_physics_interpolation()
						if float(p.iframes) <= 0.0:
							p.receive_attack(float(V["dmg"]), null, true)
						main.fx_text(p.global_position + Vector2(0, -44), TEXT["thrown"], LOOK["hot"])
						main.fx_burst(at, Vector2.LEFT if west else Vector2.RIGHT, LOOK["arrow"], 6, 160.0)
						main.sfx("arrow_hit", 1.0, -4.0, 0.0)
					elif float(p.dodge_cd) <= 0.0:
						p.on_dodge()


func lane_state(i: int, k: int) -> String:
	return String(lanes.get("%d:%d" % [i, k], {}).get("state", ""))


## The yard's mist: once the belt's part is on, it saps health while you're in it.
func _mist(delta: float, p) -> void:
	if not mist_on:
		return
	for r in rooms:
		for b in r["bands"]:
			if String(b["kind"]) != "mist":
				continue
			if mist_rect().has_point(p.global_position):
				var floor_hp: float = p.max_health() * float(RULES["mist"]["floor"])
				if p.hp > floor_hp:
					p.hp = maxf(floor_hp, p.hp - float(RULES["mist"]["drain"]) * delta)
					if fmod(_clock, 0.3) < delta:
						main.fx_burst(p.global_position, Vector2.UP, LOOK["mist"], 3, 50.0)


func mist_rect() -> Rect2:
	for r in rooms:
		for b in r["bands"]:
			if String(b["kind"]) == "mist":
				var rect: Rect2 = b["rect"]
				if r.has("stand"):
					var top: float = (r["stand"] as Rect2).end.y
					rect = Rect2(rect.position.x, top, rect.size.x, rect.end.y - top)
				return rect
	return Rect2()


## The mist rises (the belt's part): a climber past it already is still caught in it.
func raise_mist() -> void:
	if mist_on:
		return
	mist_on = true
	var mr := mist_rect()
	main.fx_text(mr.get_center() + Vector2(0, -60), TEXT["mist_rises"], LOOK["mist"])
	main.sfx("hiss", 0.7, -4.0, 0.0)
	var p = main.player
	if mr != Rect2() and p.global_position.x > mr.end.x:
		p.hp = minf(p.hp, p.max_health() * float(RULES["mist"]["floor"]) + 6.0)


# --- the armory's wand, the vines, the shrine's crack ---------------------------------------------

## A wand cast (a tap: its cooldown starts) or a powered use, or a mark cast:
## what they're aimed at answers once the shot gets there.
func _watch_casts(p) -> void:
	var cd: bool = float(p.off_cd) > 0.0
	var wand_cast: bool = cd and not _was_off and String(Offhand.ready_use(p)) == "wand"
	_was_off = cd
	var powered: bool = int(p.powered_uses) > _powered0
	_powered0 = int(p.powered_uses)
	var cast: bool = int(p.spells_cast) > _spells0
	_spells0 = int(p.spells_cast)
	if wand_cast:
		var W: Dictionary = RULES["wand"]
		var vw := wall("vines")
		if powered and not vw.is_empty() and not vw["broken"] and _aimed(p, (vw["rect"] as Rect2).get_center(), float(RULES["vines"]["reach"]), float(RULES["vines"]["angle"])):
			pending.append({"t": p.global_position.distance_to((vw["rect"] as Rect2).get_center()) / float(W["speed"]), "what": "vines"})
		elif not powered and not vw.is_empty() and not vw["broken"] and _aimed(p, (vw["rect"] as Rect2).get_center(), float(RULES["vines"]["reach"]), float(RULES["vines"]["angle"])):
			main.fx_text((vw["rect"] as Rect2).get_center() + Vector2(0, -50), TEXT["too_thick"], LOOK["leaf"])
		var best := -1
		var best_dot := cos(deg_to_rad(float(W["angle"])))
		for k in braziers.size():
			var b: Dictionary = braziers[k]
			if b["lit"] or pending.any(func(x): return String(x["what"]) == "brazier" and int(x["i"]) == k):
				continue
			var to: Vector2 = b["pos"] - p.global_position
			if to.length() > float(W["reach"]) or to.length() < 1.0:
				continue
			var d: float = (p.aim as Vector2).normalized().dot(to.normalized())
			if d > best_dot:
				best_dot = d
				best = k
		if best >= 0:
			pending.append({"t": p.global_position.distance_to(braziers[best]["pos"]) / float(W["speed"]), "what": "brazier", "i": best})
	if cast and tut.mark_part != "":
		var cw := wall("crack")
		if not cw.is_empty() and not cw["broken"]:
			if _aimed(p, (cw["rect"] as Rect2).get_center(), float(RULES["crack"]["reach"]), float(RULES["crack"]["angle"])):
				pending.append({"t": 0.35, "what": "crack"})
			elif room_at >= 0 and String(rooms[room_at]["id"]) == "shrine":
				main.fx_text(p.global_position + Vector2(0, -60), TEXT["aim_crack"], LOOK["crack"])


func _aimed(p, at: Vector2, reach: float, angle: float) -> bool:
	var to: Vector2 = at - p.global_position
	if to.length() > reach:
		return false
	if to.length() < 50.0:
		return true
	return (p.aim as Vector2).normalized().dot(to.normalized()) >= cos(deg_to_rad(angle))


func _tick_pending(delta: float) -> void:
	for x in pending.duplicate():
		x["t"] = float(x["t"]) - delta
		if float(x["t"]) > 0.0:
			continue
		pending.erase(x)
		match String(x["what"]):
			"brazier":
				light_brazier(int(x["i"]))
			"vines":
				_break_wall(wall("vines"))
			"crack":
				_break_wall(wall("crack"))


func light_brazier(k: int) -> void:
	if k < 0 or k >= braziers.size() or braziers[k]["lit"]:
		return
	var b: Dictionary = braziers[k]
	b["lit"] = true
	b["t"] = 0.0
	main.fx_burst(b["pos"], Vector2.UP, LOOK["fire"], 14, 160.0)
	main.light_flash(b["pos"], LOOK["fire"], 1.4, 1.6, 0.3)
	main.fx_text(b["pos"] + Vector2(0, -40), TEXT["lit"], LOOK["fire"])
	main.sfx("fire_blast", 1.3, -6.0, 0.0)
	if main.lighting != null:
		b["light"] = main.lighting.add_light(b["pos"], 110.0, LOOK["fire"], 0.5, 0.15)


func lit_count() -> int:
	return braziers.filter(func(b): return b["lit"]).size()


## The target was struck: the drawbridge comes down over the chasm.
func lower_bridge() -> void:
	if bridge_on:
		return
	bridge_on = true
	main.fx_text(_bridge_rect().get_center() + Vector2(0, -50), TEXT["bridge"], LOOK["lead"])
	main.sfx("lever", 0.8, -2.0, 0.0)
	main.sfx("stone_slide", 0.7, -6.0, 0.0)


func _tick_bridge(delta: float) -> void:
	if bridge_on and bridge < 1.0:
		bridge = minf(1.0, bridge + delta / 0.9)
		if bridge >= 1.0:
			_lay_chasms()
			main.shake(3.0)
			main.sfx("stone_thud", 1.2, -4.0, 0.0)


func _bridge_rect() -> Rect2:
	for r in rooms:
		for b in r["bands"]:
			if String(b["kind"]) == "chasm" and not (b.get("bridge", []) as Array).is_empty():
				var rect: Rect2 = b["rect"]
				var rows: Array = b["bridge"]
				return Rect2(rect.position.x, rect.position.y + float(rows[0]) * Rooms.CELL, rect.size.x, (float(rows[-1]) - float(rows[0]) + 1.0) * Rooms.CELL)
	return Rect2()


## Opens room `i`'s door (its thing done).
func open_exit(i: int) -> void:
	if i < 0 or i >= rooms.size() or not rooms[i].has("door_id"):
		return
	for d in main.door_view.list:
		if int(d["lock_id"]) == int(rooms[i]["door_id"]):
			main.door_view.unlock(int(d["lock_id"]))
			main.door_view.open_door(d)
			main.fx_text((d["rect"] as Rect2).get_center() + Vector2(0, -40), TEXT["door_opens"], LOOK["lead"])


func exit_open(i: int) -> bool:
	if i < 0 or i >= rooms.size() or not rooms[i].has("door_id"):
		return false
	for d in main.door_view.list:
		if int(d["lock_id"]) == int(rooms[i]["door_id"]):
			return bool(d["open"]) or String(d["lock"]) == ""
	return false


## A climber resuming at room `k`: everything before it is as if done, and
## they stand just inside it.
func skip_to(k: int) -> void:
	for i in mini(k, rooms.size()):
		entered[i] = true
		open_exit(i)
		var r: Dictionary = rooms[i]
		for kk in (r["bands"] as Array).size():
			bands["%d:%d" % [i, kk]]["crossed"] = true
		match String(r["id"]):
			"armory":
				if props.has("shield"):
					props["shield"].broken = true
				if props.has("bell"):
					props["bell"].rung = true
				bridge_on = true
				bridge = 1.0
				for b in braziers.size():
					light_brazier(b)
				_break_wall(wall("vines"))
			"shrine":
				_break_wall(wall("crack"))
		if String(r.get("slot", "")) == "puzzle" and main.puzzle != null and String(main.puzzle.kind) != "":
			main.puzzle.solve()
		for w in 2:
			waves_sent["%d:%d" % [i, w]] = true
	_lay_chasms()
	if k > 0 and k < rooms.size():
		var rect: Rect2 = rooms[k]["rect"]
		var p = main.player
		p.global_position = Vector2(rect.position.x + Rooms.CELL * 2.2, rect.get_center().y)
		p.last_safe = p.global_position
		p.reset_physics_interpolation()
		room_at = k
		entered[k] = true
		_entered(k)
		if main.camera != null:
			main.camera.position = p.global_position
			main.camera.reset_smoothing()


## A fall into a pit (main.gd fall_through, by way of arena.gd): back on the
## lip it fell from, a little hurt, never felled by it.
func catch_fall() -> bool:
	var p = main.player
	if p == null:
		return false
	var lip: Vector2 = p.last_safe
	if lip == Vector2.ZERO or main.in_chasm(lip):
		lip = p.global_position
	var away := Vector2.ZERO
	for c in main.chasms:
		var rect: Rect2 = c
		if rect.grow(30.0).has_point(lip):
			away = Vector2(-1.0 if lip.x < rect.get_center().x else 1.0, 0.0)
	p.global_position = lip + away * 8.0
	p.velocity = Vector2.ZERO
	p.knock = Vector2.ZERO
	p.roll_t = 0.0
	p.teeter_t = 0.0
	p.reset_physics_interpolation()
	var hurt: float = p.max_health() * float(RULES["fall_hurt"])
	p.hp = maxf(1.0, p.hp - hurt)
	tut._hp_last = p.hp  # (a fall's bump isn't a hit against the stars)
	p.iframes = maxf(p.iframes, 0.6)
	main.fx_text(p.global_position + Vector2(0, -44), TEXT["lip"], Color(0.9, 0.8, 0.7))
	main.sfx("hurt", 0.8, -6.0, 0.0)
	main.shake(3.0)
	return true


# --- the gauntlet's gate ------------------------------------------------------------------------

## The stair room is entered: the iron gate starts forming across its stair,
## and its two marked guards step up.
func _form_gate(i: int) -> void:
	var sp: Vector2 = main.stair_pos
	gate = {"room": i, "t": 0.0, "window": float(RULES["gate"]["window"]), "hp": float(RULES["gate"]["hp"]), "dmg": 0.0, "state": "forming",
		"rect": Rect2(sp + Vector2(-44.0, -26.0), Vector2(88.0, 52.0)), "shudder": 0.0}
	var spots: Array = rooms[i]["pos"].get("K", [])
	for k in mini(spots.size(), tut.CASTERS.size()):
		var body = tut._rival_body(tut.CASTERS[k], spots[k], k + 1)
		if body != null:
			casters.append(body)
	main.sfx("on_guard", 0.9, -2.0, 0.0)
	main.banner = {"title": String(TEXT["gate_forming"] % int(RULES["gate"]["window"])).to_upper(), "lines": [], "t": 2.0}


func casters_left() -> int:
	return casters.filter(func(c): return is_instance_valid(c) and c.get("dead") != true and c.get("standing") != true).size()


## True once the climber is past the gate (slipped under, lifted or broken).
func gate_passed() -> bool:
	return not gate.is_empty() and String(gate["state"]) in ["slipped", "lifted", "broken"]


func _tick_gate(delta: float, p) -> void:
	if gate.is_empty():
		return
	gate["shudder"] = maxf(0.0, float(gate["shudder"]) - delta)
	var st := String(gate["state"])
	if st in ["slipped", "lifted", "broken"]:
		return
	if st == "forming":
		gate["t"] = float(gate["t"]) + delta
		if float(gate["t"]) >= float(gate["window"]):
			gate["state"] = "up"
			main.shake(2.0)
			main.sfx("stone_thud", 0.7, -2.0, 0.0)
			main.fx_text(main.stair_pos + Vector2(0, 54), TEXT["gate_up"], LOOK["gate"])
	if casters_left() == 0 and not casters.is_empty():
		gate["state"] = "lifted"
		main.fx_text(main.stair_pos + Vector2(0, 54), TEXT["gate_lifts"], LOOK["lead"])
		main.sfx("lever", 0.8, -2.0, 0.0)
		return
	var r: Rect2 = gate["rect"]
	if r.grow(p.radius).has_point(p.global_position):
		if float(p.roll_t) > 0.0 and String(gate["state"]) == "forming":
			gate["state"] = "slipped"
			p.global_position = main.stair_pos + Vector2(0, -2)
			p.reset_physics_interpolation()
			main.fx_burst(main.stair_pos + Vector2(0, 20), Vector2.UP, LOOK["gate"], 16, 160.0)
			main.fx_text(main.stair_pos + Vector2(0, -40), TEXT["gate_slip"], LOOK["lead"])
			main.sfx("roll", 0.8, 0.0, 0.0)
			main.shake(4.0)
			for c in casters:
				if is_instance_valid(c) and c.has_method("stand_down"):
					c.stand_down()
		else:
			p.global_position.y = maxf(p.global_position.y, r.end.y + p.radius + 1.0)
			p.reset_physics_interpolation()


## A melee swing (player.gd, by way of tutorial.gd): against the gate if it's
## in reach and the swing struck no foe.
func strike(from: Vector2, dir: Vector2, reach: float, arc_deg: float, heavy: bool, hits: int) -> void:
	if gate.is_empty() or hits > 0 or not String(gate["state"]) in ["forming", "up"]:
		return
	var r: Rect2 = gate["rect"]
	var near := Vector2(clampf(from.x, r.position.x, r.end.x), clampf(from.y, r.position.y, r.end.y))
	var to := near - from
	if to.length() > reach + 30.0:
		return
	if to.length() > 4.0 and absf(dir.angle_to(to)) > deg_to_rad(maxf(arc_deg, 45.0)):
		return
	gate["dmg"] = float(gate["dmg"]) + (2.0 if heavy else 1.0)
	gate["shudder"] = 0.35
	main.fx_burst(near, Vector2.UP, LOOK["gate"], 8, 160.0)
	main.sfx("hit_armor", 0.8, -4.0, 0.0)
	main.shake(3.0)
	if float(gate["dmg"]) >= float(gate["hp"]):
		gate["state"] = "broken"
		main.fx_burst(r.get_center(), Vector2.ZERO, LOOK["gate"], 28, 260.0)
		main.fx_text(main.stair_pos + Vector2(0, 54), TEXT["gate_broken"], LOOK["lead"])
		main.sfx("hit_heavy", 0.6, 0.0, 0.0)
		main.shake(7.0)


# --- the stair's bank -----------------------------------------------------------------------------

## The stair is open to step on (its room's part has begun).
func open_stair() -> void:
	stair_live = true
	if main.room_view != null:
		main.room_view.stair_open = true  # (drawn open: main.gd's own stair stays shut, the training banks it here)


func at_stair(p) -> bool:
	return stair_live and p.global_position.distance_to(main.stair_pos) < float(RULES["stair_reach"]) + p.radius


## The bank's show begins: what the floor gave flies from the counter into
## the stair, then into you; a mark refills and grows a notch.
func start_bank(p) -> void:
	if not bank.is_empty():
		return
	var held := 0.0
	for k in main.run_essence:
		held += float(main.run_essence[k])
	var b = p.bonds.get(tut.mark_part) if tut.mark_part != "" else null
	if b == null and not p.bonds.is_empty():
		b = p.bonds.values()[0]
	bank = {"t": 0.0, "held": held, "left": held, "kinds": main.run_essence.duplicate(), "bond": b, "from": b.essence if b != null else 0.0,
		"cap0": b.capacity() if b != null else 0.0, "said": 0, "done": false}
	p.set_physics_process(false)
	p.velocity = Vector2.ZERO
	p.global_position = main.stair_pos + Vector2(0, 26)
	p.reset_physics_interpolation()
	p.iframes = 999.0
	main.sfx("step", 0.8, 0.0, 0.0)


func bank_done() -> bool:
	return not bank.is_empty() and bool(bank["done"])


func _tick_bank(delta: float, p) -> void:
	if bank.is_empty() or bank["done"]:
		return
	var B: Dictionary = RULES["bank"]
	bank["t"] = float(bank["t"]) + delta
	var t := float(bank["t"])
	if main.hud != null:
		main.hud.essence_t = main.hud.ESSENCE_SHOW  # (the counter stays up while it empties)
	var fly := float(B["fly"])
	var into := float(B["into"])
	var grow := float(B["grow"])
	# 1: the counter empties into the stair.
	var k := clampf(t / fly, 0.0, 1.0)
	var held := float(bank["held"])
	for kind in bank["kinds"]:
		main.run_essence[kind] = float(bank["kinds"][kind]) * (1.0 - k)
	if int(bank["said"]) == 0:
		bank["said"] = 1
		main.fx_text(main.stair_pos + Vector2(0, -48), TEXT["banked"] + (" +%d" % int(round(held)) if held >= 1.0 else ""), LOOK["orb"])
		main.sfx("crystal", 1.1, -4.0, 0.0)
	# 2: the stair pours it into you (the mark refills).
	var b = bank["bond"]
	if t >= fly and int(bank["said"]) == 1:
		bank["said"] = 2
		main.fx_text(p.global_position + Vector2(0, -60), TEXT["into_mark"] if b != null else TEXT["into_body"], LOOK["orb"])
		main.sfx("pour", 1.0, -4.0, 0.0)
	if t >= fly and b != null:
		var k2 := clampf((t - fly) / into, 0.0, 1.0)
		b.essence = lerpf(float(bank["from"]), b.capacity(), k2)
	# 3: it grows a notch.
	if t >= fly + into and int(bank["said"]) == 2:
		bank["said"] = 3
		if b != null:
			b.depth_k = minf(1.0, float(b.depth_k) + float(B["deepen"]))
			b.essence = b.capacity()
			main.fx_ring(p.global_position, LOOK["lead"], 70.0, 0.6, 4.0)
			main.light_flash(p.global_position, LOOK["lead"], 2.0, 1.8, 0.6)
			main.fx_text(p.global_position + Vector2(0, -78), TEXT["grows"], LOOK["lead"])
			main.sfx("mark_form", 1.35, -6.0, 0.0)
	if t >= fly + into + grow + float(B["hold"]):
		bank["done"] = true
		for kind in bank["kinds"]:
			main.run_essence[kind] = 0.0
		p.set_physics_process(true)
		p.iframes = 0.5


## Where the HUD's essence counter is, in the world (the bank's orbs fly from it).
func counter_world() -> Vector2:
	var h = main.hud
	if h == null:
		return main.player.global_position + Vector2(-300, -200)
	var sp := Vector2(float(h.BAR_X) + 30.0, float(h.ROW_Y) + float(h.SLOT) + 19.0) * float(h.hud_scale)
	return get_viewport().get_canvas_transform().affine_inverse() * sp


# --- drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	if main == null:
		return
	var b := Draw.Batch.new()
	var t := _clock
	for r in rooms:
		var i := int(r["index"])
		var list: Array = r["bands"]
		for k in list.size():
			var bd: Dictionary = list[k]
			var rect: Rect2 = bd["rect"]
			match String(bd["kind"]):
				"volley":
					var st := lane_state(i, k)
					var hot := st == "fire"
					var col: Color = LOOK["hot"] if hot else LOOK["warn"]
					if st == "warn":
						col = LOOK["warn"].lerp(LOOK["hot"], 0.5 + 0.5 * sin(t * 18.0))
					b.rect(rect.grow(-2.0), Color(col, 0.16 if hot else 0.07))
					b.rect(Rect2(rect.position.x, rect.position.y, 2.0, rect.size.y), col)
					b.rect(Rect2(rect.end.x - 2.0, rect.position.y, 2.0, rect.size.y), col)
					# The slits in the north wall above it.
					var sy := rect.position.y - 20.0
					var glow := 0.0 if st == "sleep" else (0.5 + 0.5 * sin(t * 18.0) if st == "warn" else 0.8)
					for sx in [-9.0, 0.0, 9.0]:
						b.rect(Rect2(rect.get_center().x + sx - 2.5, sy - 12.0, 5.0, 18.0), LOOK["slit"])
						if glow > 0.0:
							b.rect(Rect2(rect.get_center().x + sx - 1.5, sy - 10.0, 3.0, 14.0), Color(LOOK["glow"], glow))
				"mist":
					rect = mist_rect()
					if mist_on:
						b.rect(rect, Color(LOOK["mist"], 0.12))
					b.rect(Rect2(rect.position.x, rect.position.y, 2.0, rect.size.y), Color(LOOK["mist"], 0.6 if mist_on else 0.25))
					b.rect(Rect2(rect.end.x - 2.0, rect.position.y, 2.0, rect.size.y), Color(LOOK["mist"], 0.6 if mist_on else 0.25))
				"chasm":
					_draw_bridge(b, bd)
	for k in braziers.size():
		var br: Dictionary = braziers[k]
		var at: Vector2 = br["pos"]
		b.contact(at + Vector2(0, 10), 14.0)
		b.bar(at + Vector2(-8, 12), at + Vector2(-4, -2), LOOK["brazier"], 3.0, Draw.Shade.METAL)
		b.bar(at + Vector2(8, 12), at + Vector2(4, -2), LOOK["brazier"], 3.0, Draw.Shade.METAL)
		b.oval(at + Vector2(0, -4), Vector2(14, 7), 0.0, LOOK["brazier"], Draw.Shade.METAL)
		b.oval(at + Vector2(0, -6), Vector2(10, 4), 0.0, Color(0.12, 0.1, 0.1))
		if br["lit"]:
			var fl := 1.0 + 0.15 * sin(t * 13.0 + float(k))
			b.fill(PackedVector2Array([at + Vector2(-8, -6), at + Vector2(0, -26 * fl), at + Vector2(8, -6)]), LOOK["fire"], Draw.Shade.SOFT)
			b.fill(PackedVector2Array([at + Vector2(-4, -6), at + Vector2(0, -16 * fl), at + Vector2(4, -6)]), Color(1.0, 0.9, 0.55), Draw.Shade.SOFT)
		elif tut.part_kind() == "braziers":
			b.arc(at + Vector2(0, -4), 22.0 + 2.0 * sin(t * 5.0), 0.0, TAU, 24, LOOK["warn"], 2.0)
	for w in walls:
		_draw_wall(b, w, t)
	for r in rooms:
		if r.has("stand"):
			_draw_stand(b, r["stand"], t)
	for r in rooms:
		if (r["pos"] as Dictionary).has("B"):
			_draw_body(b, r["pos"]["B"][0], t)
	if not gate.is_empty():
		_draw_gate(b, t)
	b.flush(self)


func _draw_bridge(b, bd: Dictionary) -> void:
	var rows: Array = bd.get("bridge", [])
	if rows.is_empty():
		return
	var br := _bridge_rect()
	# Lowered: planks across; raised: standing up on the far side, its chains taut.
	var len := br.size.x * bridge
	var r := Rect2(br.end.x - len, br.position.y + 4.0, len, br.size.y - 8.0)
	if bridge > 0.02:
		b.box(r, LOOK["plank"], Draw.Shade.WOOD)
		var x := r.position.x + 10.0
		while x < r.end.x - 4.0:
			b.rect(Rect2(x, r.position.y, 2.0, r.size.y), Color(0.1, 0.07, 0.05, 0.6))
			x += 14.0
	if bridge < 0.98:
		var up := Rect2(br.end.x - 8.0, br.position.y - 6.0, 10.0, br.size.y + 12.0)
		b.box(up, LOOK["plank"].darkened(0.15), Draw.Shade.WOOD)
	b.line(Vector2(br.end.x + 6.0, br.position.y + 2.0), Vector2(br.end.x - len, br.position.y + 6.0), LOOK["chain"], 2.0)
	b.line(Vector2(br.end.x + 6.0, br.end.y - 2.0), Vector2(br.end.x - len, br.end.y - 6.0), LOOK["chain"], 2.0)


func _draw_wall(b, w: Dictionary, t: float) -> void:
	var r: Rect2 = w["rect"]
	var gone := float(w["t"]) if w["broken"] else 0.0
	if w["broken"] and gone > 1.2:
		return
	var a := 1.0 - clampf(gone / 1.2, 0.0, 1.0)
	if String(w["kind"]) == "vines":
		b.box(r.grow(-2.0), Color(LOOK["vine"].darkened(0.3), a), Draw.Shade.CLOTH)
		for k in 9:
			var y := r.position.y + 6.0 + float(k) * (r.size.y - 12.0) / 8.0
			var x0 := r.position.x + 4.0
			b.stroke(Vector2(x0, y), Vector2(r.end.x - 4.0, y + 6.0 * sin(float(k) * 1.7)), Color(LOOK["vine"], a), 3.0)
			b.ball(Vector2(r.get_center().x + 10.0 * sin(float(k) * 2.3), y), 4.0, Color(LOOK["leaf"], a))
		if w["broken"]:
			b.fill(PackedVector2Array([r.position + Vector2(0, r.size.y), r.get_center() + Vector2(0, -30.0 * a), r.end]), Color(LOOK["fire"], a), Draw.Shade.SOFT)
		elif tut.part_kind() == "vines":
			b.rect(Rect2(r.position.x - 3.0, r.position.y, 2.0, r.size.y), LOOK["warn"])
	else:
		b.box(r, Color(LOOK["stone"], a), Draw.Shade.SLAB)
		var c := r.get_center()
		var hot := 0.6 + 0.4 * sin(t * 4.0)
		var col := Color(LOOK["crack"], a * (hot if tut.part_kind() == "crack_mark" else 0.35))
		b.line(c + Vector2(-4, -34), c + Vector2(3, -10), col, 2.4)
		b.line(c + Vector2(3, -10), c + Vector2(-6, 8), col, 2.4)
		b.line(c + Vector2(-6, 8), c + Vector2(5, 32), col, 2.4)
		b.line(c + Vector2(3, -10), c + Vector2(12, -4), col, 1.6)
		b.line(c + Vector2(-6, 8), c + Vector2(-14, 14), col, 1.6)


## The shrine's body outline: each part glows by how much it did; the part
## that did most (where the practice mark lights) pulses gold.
func _draw_body(b, c: Vector2, t: float) -> void:
	var col: Color = LOOK["outline"]
	# The shrine's dais: a round stone step, a ring of runes cut in it.
	b.contact(c + Vector2(0, 6), 86.0)
	b.disc(c, 80.0, LOOK["stone"].darkened(0.45), Draw.Shade.SLAB)
	b.disc(c, 70.0, LOOK["stone"].darkened(0.62), Draw.Shade.SLAB)
	for k in 12:
		var a := TAU * float(k) / 12.0 + t * 0.05
		b.rect(Rect2(c + Vector2.from_angle(a) * 75.0 - Vector2(2, 2), Vector2(4, 4)), Color(col, 0.35))
	# The body: a pale figure lying in the stone, filled and outlined.
	var fill := Color(col, 0.16)
	var edge := Color(col, 0.75)
	var limbs := [[c + Vector2(-24, -14), c + Vector2(-34, 14)], [c + Vector2(24, -14), c + Vector2(34, 14)],
		[c + Vector2(-6, 16), c + Vector2(-14, 50)], [c + Vector2(6, 16), c + Vector2(14, 50)]]
	for l in limbs:
		b.line(l[0], l[1], edge, 10.0)
		b.line(l[0], l[1], fill.lightened(0.1), 7.0)
	var torso := PackedVector2Array([c + Vector2(-24, -20), c + Vector2(24, -20), c + Vector2(16, 18), c + Vector2(-16, 18)])
	b.polygon(torso, edge)
	b.polygon(PackedVector2Array([c + Vector2(-21, -18), c + Vector2(21, -18), c + Vector2(14, 16), c + Vector2(-14, 16)]), Color(0.12, 0.14, 0.2))
	b.polygon(PackedVector2Array([c + Vector2(-21, -18), c + Vector2(21, -18), c + Vector2(14, 16), c + Vector2(-14, 16)]), fill)
	b.circle(c + Vector2(0, -36), 12.0, edge)
	b.circle(c + Vector2(0, -36), 10.0, Color(0.12, 0.14, 0.2))
	b.circle(c + Vector2(0, -36), 10.0, fill)
	if lead_shown <= 0.0:
		return
	var k := clampf(lead_shown / 1.5, 0.0, 1.0)
	var lead: String = tut.mark_part
	var spots := body_spots(c)
	for part in spots:
		var share := float(soak_view.get(part, 0.0))
		var glow := share * k
		var on: bool = String(part) == lead
		var gc: Color = LOOK["lead"] if on else col
		var r := 5.0 + 9.0 * glow + (3.0 * sin(t * 6.0) if on and k >= 1.0 else 0.0)
		b.circle(spots[part], r + 5.0, Color(gc, 0.2 * maxf(glow, 0.3)))
		b.circle(spots[part], r, Color(gc, 0.25 + 0.65 * glow))
	if lead != "" and spots.has(lead) and k >= 1.0:
		b.arc(spots[lead], 18.0 + 4.0 * sin(t * 6.0), 0.0, TAU, 20, Color(LOOK["lead"], 0.7), 2.0)


## The onlookers' stand along a wall: stone tiers behind a rail, a crowd on
## them that jumps and cheers at each parry (cheer).
func _draw_stand(b, rect: Rect2, t: float) -> void:
	b.box(rect, LOOK["stone"].darkened(0.35), Draw.Shade.SLAB)
	var tier := rect.size.y / 2.0
	for k in 2:
		var tr := Rect2(rect.position.x, rect.position.y + tier * float(k), rect.size.x, tier - 3.0)
		b.box(tr, LOOK["stone"].darkened(0.25 - 0.1 * float(k)), Draw.Shade.SLAB)
	var cloth: Array = LOOK["cloth"]
	var mr := mist_rect()
	var n := 0
	for row in 2:
		var x := rect.position.x + 18.0 + float(row) * 14.0
		while x < rect.end.x - 12.0:
			if mr != Rect2() and x > mr.position.x - 14.0 and x < mr.end.x + 14.0:
				x += 28.0
				continue
			var hop := 0.0
			if cheer > 0.0:
				hop = absf(sin(t * 12.0 + float(n) * 1.3)) * 6.0 * clampf(cheer, 0.0, 1.0)
			var y := rect.position.y + tier * (float(row) + 0.55) - hop
			var cc: Color = cloth[(n * 5 + row) % cloth.size()]
			b.ball(Vector2(x, y + 6.0), 8.5, cc)
			b.ball(Vector2(x, y - 3.0), 5.5, LOOK["skin"].darkened(float(n % 3) * 0.12))
			if cheer > 0.0:
				b.stroke(Vector2(x - 6.0, y + 3.0), Vector2(x - 10.0, y - 10.0), cc, 2.6)
				b.stroke(Vector2(x + 6.0, y + 3.0), Vector2(x + 10.0, y - 10.0), cc, 2.6)
			x += 28.0
			n += 1
	# The rail in front of them.
	b.bar(Vector2(rect.position.x, rect.end.y - 2.0), Vector2(rect.end.x, rect.end.y - 2.0), LOOK["plank"], 5.0, Draw.Shade.WOOD)
	var px := rect.position.x + 6.0
	while px < rect.end.x:
		b.bar(Vector2(px, rect.end.y - 10.0), Vector2(px, rect.end.y + 2.0), LOOK["plank"].darkened(0.2), 4.0, Draw.Shade.WOOD)
		px += 56.0


## Where each body part sits on the shrine's outline.
static func body_spots(c: Vector2) -> Dictionary:
	return {"brow": c + Vector2(0, -40), "throat": c + Vector2(0, -22), "heart": c + Vector2(-7, -8), "back": c + Vector2(8, 6),
		"hand": c + Vector2(34, 14), "legs": c + Vector2(-12, 44)}


func _draw_gate(b, t: float) -> void:
	var r: Rect2 = gate["rect"]
	var st := String(gate["state"])
	if st == "broken":
		return
	var k := 1.0
	if st in ["slipped", "lifted"]:
		k = 0.15  # (raised: only its teeth show under the lintel)
	elif st == "forming":
		k = clampf(float(gate["t"]) / float(gate["window"]), 0.0, 1.0)
	var col: Color = LOOK["gate"]
	var sh := float(gate["shudder"]) * 4.0 * sin(t * 50.0)
	var drop := r.size.y * k
	b.rect(Rect2(r.position.x - 4.0, r.position.y - 6.0, r.size.x + 8.0, 8.0), col.darkened(0.3))
	var n := 7
	for i in n:
		var x := r.position.x + (float(i) + 0.5) * r.size.x / float(n) + sh
		b.bar(Vector2(x, r.position.y), Vector2(x, r.position.y + drop), col, 4.0, Draw.Shade.METAL)
		b.fill(PackedVector2Array([Vector2(x - 3.0, r.position.y + drop), Vector2(x + 3.0, r.position.y + drop), Vector2(x, r.position.y + drop + 7.0)]), col.lightened(0.2), Draw.Shade.METAL)
	b.bar(Vector2(r.position.x + sh, r.position.y + drop * 0.5), Vector2(r.end.x + sh, r.position.y + drop * 0.5), col.darkened(0.15), 4.0, Draw.Shade.METAL)


func _draw_over() -> void:
	if main == null:
		return
	var b := Draw.Batch.new()
	var t := _clock
	var V: Dictionary = RULES["volley"]
	# The volleys' arrows, raining across each firing lane.
	for key in lanes:
		if String(lanes[key]["state"]) != "fire":
			continue
		var i := int(String(key).get_slice(":", 0))
		var k := int(String(key).get_slice(":", 1))
		var rect: Rect2 = rooms[i]["bands"][k]["rect"]
		var h := rect.size.y + 30.0
		var n := int(h / float(V["gap"]))
		for a in n:
			var y := rect.position.y - 20.0 + fmod(t * float(V["speed"]) + float(a) * float(V["gap"]) + float(k) * 7.0, h)
			var x := rect.get_center().x + (float((a * 7 + k * 3) % 5) - 2.0) * 5.0
			b.line(Vector2(x, y - 16.0), Vector2(x, y), Palette.OUTLINE, 3.4)
			b.line(Vector2(x, y - 15.0), Vector2(x, y - 1.0), LOOK["arrow"], 2.0)
			b.line(Vector2(x - 3.0, y - 16.0), Vector2(x + 3.0, y - 16.0), LOOK["fletch"], 2.4)
	# The mist, drifting.
	if mist_on:
		var mr := mist_rect()
		for k in 10:
			var y := mr.position.y + fmod(float(k) * 37.0 + t * 12.0, mr.size.y)
			var x := mr.get_center().x + sin(t * 0.8 + float(k)) * mr.size.x * 0.3
			b.soft(Vector2(x, y), Vector2(46, 26), Color(LOOK["mist"], 0.28))
	# The bank: orbs from the counter to the stair, then from the stair into you.
	if not bank.is_empty() and not bank["done"]:
		var B: Dictionary = RULES["bank"]
		var tt := float(bank["t"])
		var fly := float(B["fly"])
		var from := counter_world()
		var to: Vector2 = main.stair_pos
		var me: Vector2 = main.player.global_position
		var n3 := 10
		for k in n3:
			var s := clampf((tt - float(k) * fly * 0.06) / (fly * 0.6), 0.0, 1.0)
			if s > 0.0 and s < 1.0:
				var pos := from.lerp(to, s) + Vector2(0, -sin(s * PI) * 60.0)
				b.circle(pos, 7.0, Color(LOOK["orb"], 0.3))
				b.circle(pos, 4.0, LOOK["orb"])
			var s2 := clampf((tt - fly - float(k) * 0.06) / (float(B["into"]) * 0.6), 0.0, 1.0)
			if s2 > 0.0 and s2 < 1.0:
				var pos2 := to.lerp(me + Vector2(0, -8), s2) + Vector2(sin(float(k) * 1.9) * 20.0 * (1.0 - s2), -sin(s2 * PI) * 30.0)
				b.circle(pos2, 7.0, Color(LOOK["orb"], 0.3))
				b.circle(pos2, 4.0, LOOK["orb"])
	# The gate's countdown.
	if not gate.is_empty() and String(gate["state"]) == "forming":
		var left := ceili(float(gate["window"]) - float(gate["t"]))
		b.flush(over)
		b = Draw.Batch.new()
		UI.draw_label(over, main.stair_pos + Vector2(-40, 56), str(left), 22, LOOK["lead"], HORIZONTAL_ALIGNMENT_CENTER, 80, 3, Color(0, 0, 0, 0.7))
	b.flush(over)
