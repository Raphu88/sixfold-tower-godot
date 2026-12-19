extends "res://scripts/tutorial/training_floor.gd"
## THE OPENING'S ROOMS IN PLAY: the dressing room and the gauntlet under
## the court (scenes/opening/*.tscn, read by scene_rooms.gd), played the
## training floor's way (training_floor.gd: its bands, volleys, pits, mist and
## doors) with the opening's own things on top (kinds.gd SPOTS):
##   mirror   step up, press Use: the look (the appearance editor)
##   armory   step up, press Use: the armory's shop (opening_pages.gd)
##   statue   step up, press Use: pour essence into a body part
##   log      a log on chains sweeping across the hall (a little health)
##   antidote a shelf: Use takes an Antivenom onto the belt
##   fire     stand by it: health and stamina come back
##   shrine   Use: two boosts for the trial (opening_run.gd BOOSTS)
##   lamp     a lamp on a post (a light)
##   post     a target post (the combat trial's partner swings at it; the
##            yard's posts take the wand's casts)
##   crafter  the crafter at the arena's gate: Use, and the wand is lent
##   bench    a bench (it's in the way)
## In the arrow gallery your stamina doesn't come back (RULES "gallery"), so
## the last volley is crossed with nothing left. The mist poisons as well as
## saps. A fall into a pit puts you back where you jumped, unhurt.
## Its words, colours and numbers are here (O_LOOK, O_RULES, O_TEXT).

const Kinds := preload("res://scripts/opening/kit/kinds.gd")

static var O_LOOK := {
	"gilt": Color(0.95, 0.78, 0.38), "glass": Color(0.72, 0.84, 0.98), "wood": Color(0.45, 0.3, 0.18), "wood_hi": Color(0.62, 0.44, 0.26),
	"steel": Color(0.7, 0.72, 0.78), "stone": Color(0.46, 0.43, 0.48), "cloth": Color(0.55, 0.22, 0.24), "flame": Color(1.0, 0.6, 0.2),
	"flame_hi": Color(1.0, 0.9, 0.5), "glow": Color(1.0, 0.82, 0.45), "bottle": Color(0.62, 0.86, 0.36), "chain": Color(0.5, 0.5, 0.55),
	"prompt": Color(1.0, 0.92, 0.7), "part": Color(0.75, 0.7, 1.0),
	"straw": Color(0.86, 0.72, 0.42), "scorch": Color(0.16, 0.12, 0.1), "robe": Color(0.24, 0.42, 0.44), "apron": Color(0.5, 0.36, 0.22),
	"skin": Color(0.86, 0.68, 0.54), "wand": Color(0.5, 0.95, 0.88),
}
## reach: how near (px) you must stand to use a thing. log: its sweep (px
## each way from the room's middle), seconds a sweep, its blow (health) and
## push, its length. fire: how near, health and stamina a second back.
## mist: seconds of poison while you're in it. gallery: stamina refill in
## the arrow gallery (0: none).
static var O_RULES := {
	"reach": 58.0,
	"log": {"sweep": 82.0, "period": 2.4, "dmg": 6.0, "push": 60.0, "len": 70.0},
	"fire": {"reach": 80.0, "hp": 22.0, "sta": 40.0},
	"mist": {"poison": 4.0},
	"gallery": 0.0,
}
static var O_TEXT := {
	"use": "{use}: %s",
	"names": {"mirror": "the mirror", "armory": "the armory", "statue": "the body statue", "antidote": "take the Antivenom", "shrine": "the shrine", "crafter": "the crafter"},
	"taken": "Antivenom on your belt",
	"empty": "The shelf is empty",
	"warm": "The fire's warmth",
	"spent": "No breath to spare in here",
	"back": "Back where you jumped",
}

var things: Array = []  # {kind, pos, room, body, t, used}
var near := ""  # the thing you could use now ("" none)
var near_i := -1
var logs: Array = []  # {pos (its pivot), room, t, hit_cd}
var fires: Array = []
var invested := {}  # part -> 0..1 (the statue's glow, opening_run.gd)


func setup(m, t, laid: Array, ph: int) -> void:
	super(m, t, laid, ph)
	for r in rooms:
		var pos: Dictionary = r["pos"]
		var i := int(r["index"])
		for ch in ["m", "c", "s", "n", "f", "h", "L", "p", "w", "e"]:
			for at in pos.get(ch, []):
				var kind := Kinds.spot_kind(ch)
				var th := {"kind": kind, "pos": at, "room": i, "t": 0.0, "used": false, "body": null}
				if kind in ["mirror", "armory", "statue", "shrine", "antidote", "crafter", "post"]:
					th["body"] = _body_circle(at, 14.0 if kind == "post" else 16.0)
				elif kind == "bench":
					th["body"] = _body_rect(Rect2(at - Vector2(18, 8), Vector2(36, 16)))
				things.append(th)
				if kind == "fire":
					fires.append(th)
		for at in pos.get("l", []):
			logs.append({"pos": at, "room": i, "t": 0.0, "hit_cd": 0.0, "y": at.y, "mid": (r["rect"] as Rect2).get_center().y})
	queue_redraw()


func clear() -> void:
	for th in things:
		if th["body"] != null and is_instance_valid(th["body"]):
			th["body"].queue_free()
	things.clear()
	logs.clear()
	fires.clear()
	near = ""
	near_i = -1
	if main != null:
		main.use_here = ""
	super()


func tick(delta: float, p) -> void:
	super(delta, p)
	for th in things:
		if th.has("hit"):
			th["hit"] = maxf(0.0, float(th["hit"]) - delta)
	_near(p)
	_logs(delta, p)
	_fires(delta, p)
	_room_rules(delta, p)


## The thing you're standing at (its prompt, the phone's Use button).
func _near(p) -> void:
	var best := ""
	var best_i := -1
	var best_d := float(O_RULES["reach"])
	for k in things.size():
		var th: Dictionary = things[k]
		if not bool(Kinds.SPOTS.get(String(th["kind"]), {}).get("use", false)):
			continue
		if th["kind"] == "antidote" and th["used"]:
			continue
		var d: float = p.global_position.distance_to(th["pos"]) - 16.0
		if d < best_d:
			best_d = d
			best = String(th["kind"])
			best_i = k
	if best != near:
		near = best
		main.use_here = best
		if main.get("touch") != null:
			main.touch.queue_redraw()
	near_i = best_i


## Use (Y, Triangle, the phone's Use) at the thing you stand at.
func use() -> bool:
	if near == "" or near_i < 0 or near_i >= things.size():
		return false
	var th: Dictionary = things[near_i]
	th["t"] = 0.0
	match near:
		"antidote":
			th["used"] = true
			main.player.add_item("antidote")
			main.fx_text(th["pos"] + Vector2(0, -40), O_TEXT["taken"], O_LOOK["bottle"])
			main.sfx("pickup", 1.0, -4.0, 0.0)
		_:
			th["used"] = true
	tut.use_thing(near)
	return true


func thing(kind: String) -> Dictionary:
	for th in things:
		if th["kind"] == kind:
			return th
	return {}


## Every thing of a kind in room `room` (-1: anywhere).
func things_of(kind: String, room := -1) -> Array:
	return things.filter(func(th): return th["kind"] == kind and (room < 0 or int(th["room"]) == room))


## A post struck (the combat trial's partner swinging at it): it shakes.
func shake_post(th: Dictionary) -> void:
	th["hit"] = 0.35


## A solid box (a bench).
func _body_rect(r: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	shape.position = r.get_center()
	body.add_child(shape)
	main.add_child(body)
	return body


## The swinging logs: across the hall and back; a touch knocks you back
## the way you came and costs a little health (not mid-roll).
func _logs(delta: float, p) -> void:
	var L: Dictionary = O_RULES["log"]
	for lg in logs:
		lg["t"] = float(lg["t"]) + delta
		lg["hit_cd"] = maxf(0.0, float(lg["hit_cd"]) - delta)
		var y: float = float(lg["mid"]) + float(L["sweep"]) * sin(TAU * float(lg["t"]) / float(L["period"]))
		lg["y"] = y
		var rect := Rect2(Vector2(lg["pos"].x - 14.0, y - float(L["len"]) * 0.5), Vector2(28.0, float(L["len"])))
		if rect.grow(p.radius).has_point(p.global_position) and float(lg["hit_cd"]) <= 0.0 and not p.dead:
			if float(p.roll_t) > 0.0 and float(p.iframes) > 0.0:
				continue
			lg["hit_cd"] = 0.8
			var west: bool = _last_x <= rect.get_center().x
			p.global_position.x = rect.position.x - p.radius - float(L["push"]) * 0.5 if west else rect.end.x + p.radius + float(L["push"]) * 0.5
			p.reset_physics_interpolation()
			p.receive_attack(float(L["dmg"]), null, true)
			main.fx_burst(p.global_position, Vector2.LEFT if west else Vector2.RIGHT, O_LOOK["wood_hi"], 6, 140.0)
			main.sfx("hit_blunt", 0.8, -4.0, 0.0)
			main.shake(3.0)


## By the fire, health and stamina come back.
func _fires(delta: float, p) -> void:
	var F: Dictionary = O_RULES["fire"]
	for f in fires:
		f["t"] = float(f["t"]) + delta
		if p.global_position.distance_to(f["pos"]) < float(F["reach"]):
			var was: float = p.hp
			p.hp = minf(p.max_health(), p.hp + float(F["hp"]) * delta)
			p.sta = minf(p.sta_cap(), p.sta + float(F["sta"]) * delta)
			if p.fatigue > 0.0:
				p.rest_fatigue()
			tut._hp_last = p.hp
			if was < p.hp and fmod(float(f["t"]), 0.5) < delta:
				main.fx_burst(p.global_position + Vector2(0, -10), Vector2.UP, O_LOOK["glow"], 2, 40.0)


## Each room's own rule: the gallery gives no stamina back; the mist poisons.
func _room_rules(_delta: float, p) -> void:
	if room_at < 0:
		return
	match String(rooms[room_at]["id"]):
		"gallery":
			if float(O_RULES["gallery"]) <= 0.0:
				p.sta_delay = maxf(float(p.sta_delay), 0.2)  # (the refill never starts in here)
		"mist":
			if mist_on and mist_rect().has_point(p.global_position):
				p.poison(float(O_RULES["mist"]["poison"]))


## Mist rises as you walk into its room (the opening's mist room needs no
## belt part to start it).
func _entered(i: int) -> void:
	super(i)
	if String(rooms[i]["id"]) == "mist":
		raise_mist()


## A fall into a pit: back where you jumped, unhurt.
func catch_fall() -> bool:
	var p = main.player
	var hp0: float = p.hp if p != null else 0.0
	var ok := super()
	if ok and p != null:
		p.hp = hp0
		tut._hp_last = p.hp
	return ok


# --- drawing ------------------------------------------------------------------------------------

func _draw() -> void:
	super()
	if main == null:
		return
	var b := Draw.Batch.new()
	var cam_c: Vector2 = main.player.global_position if main.player != null else Vector2.ZERO
	for th in things:
		if (th["pos"] as Vector2).distance_to(cam_c) > 1400.0:
			continue
		_draw_thing(b, th)
	for lg in logs:
		_draw_log(b, lg)
	b.flush(self)
	if near != "" and near_i >= 0 and near_i < things.size():
		var th: Dictionary = things[near_i]
		var words := _fill_keys(String(O_TEXT["use"]) % String(O_TEXT["names"].get(near, near)))
		var font := UI.font("display")
		var at: Vector2 = th["pos"] + Vector2(-80, -46)
		draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color(0, 0, 0, 0.85))
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, O_LOOK["prompt"])


func _fill_keys(text: String) -> String:
	return load("res://scripts/ui/abilities.gd").fill(main, text)


func _draw_thing(b, th: Dictionary) -> void:
	var c: Vector2 = th["pos"]
	var t := _clock
	var L := O_LOOK
	var lit: bool = th["kind"] == near
	match String(th["kind"]):
		"mirror":
			# A tall gilt mirror with a wardrobe's doors beside it.
			b.contact(c + Vector2(0, 18), 26.0)
			b.box(Rect2(c + Vector2(14, -30), Vector2(26, 46)), L["wood"])
			b.rect(Rect2(c + Vector2(26, -26), Vector2(2, 38)), L["wood"].darkened(0.4))
			b.oval(c + Vector2(-6, -8), Vector2(15, 24), 0.0, L["gilt"])
			b.oval(c + Vector2(-6, -8), Vector2(11, 20), 0.0, L["glass"].darkened(0.15))
			b.line(c + Vector2(-12, -18), c + Vector2(-4, -2), Color(1, 1, 1, 0.45 + 0.25 * sin(t * 2.0)), 2.0)
		"armory":
			# A counter with a rack of weapons behind it.
			b.contact(c + Vector2(0, 16), 34.0)
			for k in 4:
				var x := -18.0 + k * 12.0
				b.stroke(c + Vector2(x, -36), c + Vector2(x + 2, -6), L["steel"], 3.0)
				b.rect(Rect2(c + Vector2(x - 4, -14), Vector2(10, 2)), L["gilt"].darkened(0.3))
			b.box(Rect2(c + Vector2(-30, -6), Vector2(60, 20)), L["wood_hi"])
			b.rect(Rect2(c + Vector2(-30, -6), Vector2(60, 3)), L["wood_hi"].lightened(0.25))
		"statue":
			# A stone figure on a plinth, six glowing points on it.
			b.contact(c + Vector2(0, 20), 26.0)
			b.box(Rect2(c + Vector2(-18, 6), Vector2(36, 14)), L["stone"].darkened(0.2))
			b.poly(PackedVector2Array([c + Vector2(-11, -22), c + Vector2(11, -22), c + Vector2(8, 6), c + Vector2(-8, 6)]), L["stone"])
			b.ball(c + Vector2(0, -30), 8.0, L["stone"].lightened(0.1))
			var spots := {"brow": Vector2(0, -32), "throat": Vector2(0, -22), "heart": Vector2(-4, -14), "hand": Vector2(-14, -10), "back": Vector2(5, -6), "legs": Vector2(-4, 4)}
			for part in spots:
				var k := float(invested.get(part, 0.0))
				b.dot(c + spots[part], 2.6 + 3.0 * k, Color(L["part"], 0.45 + 0.4 * k + 0.15 * sin(t * 3.0)))
		"antidote":
			b.contact(c + Vector2(0, 14), 24.0)
			b.box(Rect2(c + Vector2(-20, -14), Vector2(40, 24)), L["wood"])
			b.rect(Rect2(c + Vector2(-20, -4), Vector2(40, 2)), L["wood"].darkened(0.4))
			if not th["used"]:
				for k in 3:
					b.ball(c + Vector2(-10 + k * 10, -8), 4.0, L["bottle"])
		"fire":
			b.contact(c + Vector2(0, 10), 30.0, 0.3)
			for a in [0.4, -0.4]:
				b.stroke(c + Vector2(-16, 6).rotated(a), c + Vector2(16, 6).rotated(a), L["wood"], 6.0)
			for k in 5:
				var a2 := float(k) / 5.0 * TAU + t * 1.3
				var h := 16.0 + 8.0 * sin(t * 7.0 + k)
				var base := c + Vector2(cos(a2), 0.4 * sin(a2)) * 7.0
				b.polygon(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(0, -h), base + Vector2(5, 0)]), Color(L["flame"], 0.85))
			b.ball(c + Vector2(0, -4), 5.0, L["flame_hi"], false)
			b.soft(c + Vector2(0, -6), Vector2(70, 50), Color(L["glow"], 0.12))
		"shrine":
			b.contact(c + Vector2(0, 16), 22.0)
			b.box(Rect2(c + Vector2(-12, -6), Vector2(24, 22)), L["stone"])
			var k2 := 1.0 if th["used"] else 0.5 + 0.5 * sin(t * 2.0)
			b.ball(c + Vector2(0, -14), 7.0, L["gilt"].lerp(Color.WHITE, 0.3 * k2))
			b.soft(c + Vector2(0, -14), Vector2(26, 26), Color(L["glow"], 0.18 * k2))
		"lamp":
			b.contact(c + Vector2(0, 12), 10.0)
			b.bar(c + Vector2(0, 12), c + Vector2(0, -22), L["chain"].darkened(0.3), 3.0)
			b.ball(c + Vector2(0, -26), 5.0, L["flame_hi"], false)
			b.soft(c + Vector2(0, -26), Vector2(40, 40), Color(L["glow"], 0.14))
		"post":
			# A wooden post with a straw target bound to it, scorched.
			var sway := 3.0 * sin(t * 40.0) * float(th.get("hit", 0.0)) / 0.35
			b.contact(c + Vector2(0, 14), 14.0)
			b.bar(c + Vector2(0, 14), c + Vector2(sway, -30), L["wood"], 8.0)
			b.ball(c + Vector2(sway, -16), 11.0, L["straw"])
			b.dot(c + Vector2(sway, -16), 6.0, L["cloth"])
			b.dot(c + Vector2(sway, -16), 2.5, L["straw"].lightened(0.3))
			b.dot(c + Vector2(sway + 6, -8), 4.0, Color(L["scorch"], 0.7))
		"bench":
			b.contact(c + Vector2(0, 10), 22.0)
			for x in [-14.0, 14.0]:
				b.rect(Rect2(c + Vector2(x - 2, -2), Vector2(4, 10)), L["wood"].darkened(0.3))
			b.box(Rect2(c + Vector2(-20, -8), Vector2(40, 8)), L["wood_hi"])
		"crafter":
			# The crafter: a robed figure in a leather apron, a wand glowing in hand.
			b.contact(c + Vector2(0, 16), 16.0)
			b.poly(PackedVector2Array([c + Vector2(-11, 14), c + Vector2(11, 14), c + Vector2(7, -14), c + Vector2(-7, -14)]), L["robe"])
			b.poly(PackedVector2Array([c + Vector2(-6, 10), c + Vector2(6, 10), c + Vector2(5, -8), c + Vector2(-5, -8)]), L["apron"])
			b.ball(c + Vector2(0, -21), 7.5, L["skin"])
			b.stroke(c + Vector2(9, -4), c + Vector2(20, -16), L["wood"], 3.0)
			b.ball(c + Vector2(21, -17), 3.5, L["wand"], false)
			b.soft(c + Vector2(21, -17), Vector2(26, 26), Color(L["wand"], 0.2 + 0.1 * sin(t * 3.0)))
	if lit:
		b.arc(c, 26.0, 0.0, TAU, 28, Color(L["prompt"], 0.5 + 0.3 * sin(t * 6.0)), 2.0)


func _draw_log(b, lg: Dictionary) -> void:
	var L: Dictionary = O_RULES["log"]
	var c := Vector2(lg["pos"].x, float(lg["y"]))
	var top := Vector2(lg["pos"].x, float(lg["mid"]) - float(L["sweep"]) - 60.0)
	b.line(top, c + Vector2(-6, -float(L["len"]) * 0.5), O_LOOK["chain"], 2.0)
	b.line(top, c + Vector2(6, -float(L["len"]) * 0.5), O_LOOK["chain"], 2.0)
	b.contact(c + Vector2(0, float(L["len"]) * 0.5 + 4.0), 16.0)
	b.bar(c + Vector2(0, -float(L["len"]) * 0.5), c + Vector2(0, float(L["len"]) * 0.5), O_LOOK["wood"], 24.0)
	for k in 3:
		b.rect(Rect2(c + Vector2(-12, -20 + k * 18), Vector2(24, 2)), O_LOOK["wood"].darkened(0.35))
