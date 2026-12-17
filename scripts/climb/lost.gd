extends RefCounted
## What falling costs, and finding lost things again.
##
## Fall in the tower and the haul is lost: your pack (its pieces, supplies
## and treasure) and your belt. Everything you wear comes home with you
## (floor_loot.gd keep_worn, the same path as a survived climb). The lost
## pieces are remembered in your profile (profile.gd `lost`, the last KEEP of them, with the tower
## and floor where they fell). On a later climb of that tower, a floor near
## where they fell may hold a **lost cache**: a fallen pack with a broken
## strap, lit faintly, in an ordinary room. Walk onto it and your things come
## back (into your pack if there's room, else at your feet). Treasure is
## simply gone: a cache never holds it (treasure.gd).
##
## Names, words and numbers live here so they're easy to change.

const Gear := preload("res://scripts/items/gear.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Shade := preload("res://scripts/draw/shade.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Themes := preload("res://scripts/world/themes.gd")
const BasicGift := preload("res://scripts/items/basic_gift.gd")
const Treasure := preload("res://scripts/items/treasure.gd")

## How many lost pieces are remembered (the oldest are forgotten first).
const KEEP := 6
## On each floor of rooms of a tower, the chance of a lost cache, when that
## tower holds lost pieces that fell within NEAR floors of it.
static var CACHE_CHANCE := 0.25
const NEAR := 2
## At most this many pieces lie in one cache (those lost nearest first).
const CACHE_MAX := 3
## Walk this close to the cache to take it.
const REACH := 26.0
## Rooms a cache may lie in (their theme's feature): ordinary rooms, never a
## puzzle hall, a trap room, a chasm room or a good room's feature.
const ROOM_FEATURES := ["", "pillars", "den", "ambush"]
## If none of those has space, these will do.
const FALLBACK_FEATURES := ["start", "stair"]
## Its faint light: [reach, strength, glow].
const LIGHT := [120.0, 0.5, 0.1]
const LIGHT_COLOR := Color(0.72, 0.78, 1.0)

static var TEXT := {
	"lost": "Lost on the way down: %s",
	"pack": "your pack (%d %s)",
	"treasure": "%d treasure (%d crystals' worth)",
	"belt": "your belt",
	"kept": "Everything you wore came home with you.",
	"and": " and ",
	"join": ", ",
	"may_return": "What you lost may turn up again, on a later climb of this tower.",
	"name": "Your lost things",
	"found": "Found again: %s",
	"at_feet": "No room in your pack: %s left at your feet",
	# The fall screen, after the Regard: [keys, controller, touch] for going now.
	"fell": "YOU FELL ON FLOOR %d",
	"back": "Best: floor %d.  Back to the train in %d",
	"now": ["Press Enter or R to go now", "Press {a} or {back} to go now", "Tap to go now"],
}


## A fall: what it takes. `p` is the climber, `profile` the profile.
## Records the lost pieces in profile.lost (capped at KEEP) and returns
## {"pack": count, "treasure": count, "treasure_worth": crystals,
## "belt": bool, "lines": [...]}. Treasure is never remembered: it's gone.
## The climber's own lists are left as they are (the climb is over).
static func fall(profile, p, tower: String, floor_num: int) -> Dictionary:
	var out := {"pack": 0, "treasure": 0, "treasure_worth": 0, "belt": false, "lines": []}
	if p == null:
		return out
	var pieces: Array = []
	var basics := 0  # (the basic sword or bow in the pack: lost, never remembered: a fall gives one back)
	for g in p.pack:
		var r := Gear.rec(g)
		if r.is_empty():
			continue
		if Treasure.is_treasure(r):
			out["treasure"] += 1
			out["treasure_worth"] += Treasure.worth(r)
		elif BasicGift.is_basic(r):
			basics += 1
		else:
			pieces.append(r)
	out["pack"] = pieces.size() + basics
	out["belt"] = not p.carried().is_empty()
	remember(profile, pieces, tower, floor_num)
	var said: Array = []
	if out["pack"] > 0:
		said.append(TEXT["pack"] % [out["pack"], "piece" if out["pack"] == 1 else "pieces"])
	if out["treasure"] > 0:
		said.append(TEXT["treasure"] % [out["treasure"], out["treasure_worth"]])
	if out["belt"]:
		said.append(TEXT["belt"])
	if not said.is_empty():
		out["lines"].append(TEXT["lost"] % String(TEXT["join"]).join(said))
	if not pieces.is_empty():
		out["lines"].append(TEXT["may_return"])
	return out


## Remembers lost pieces (the newest last; only the last KEEP are kept).
static func remember(profile, pieces: Array, tower: String, floor_num: int) -> void:
	for r in pieces:
		profile.lost.append({"rec": Gear.rec(r), "tower": tower, "floor": floor_num})
	if profile.lost.size() > KEEP:
		profile.lost = profile.lost.slice(profile.lost.size() - KEEP)


## The lost pieces a cache on this floor of this tower would hold (those
## lost nearest this floor first, at most CACHE_MAX), or [] for none.
static func for_floor(profile, tower: String, floor_num: int) -> Array:
	var near: Array = profile.lost.filter(func(e): return String(e["tower"]) == tower and absi(int(e["floor"]) - floor_num) <= NEAR)
	near.sort_custom(func(a, b): return absi(int(a["floor"]) - floor_num) < absi(int(b["floor"]) - floor_num))
	return near.slice(0, CACHE_MAX)


## Forgets lost pieces once found (each entry the first that matches).
static func forget(profile, entries: Array) -> void:
	for e in entries:
		for i in profile.lost.size():
			var l: Dictionary = profile.lost[i]
			if String(l["tower"]) == String(e["tower"]) and int(l["floor"]) == int(e["floor"]) and Gear.same(l["rec"], e["rec"]):
				profile.lost.remove_at(i)
				break


## Lost entries from a save (broken ones are dropped; old saves have none).
static func load_list(raw) -> Array:
	var out: Array = []
	if raw is Array:
		for e in raw:
			if e is Dictionary:
				var r := Gear.rec(e.get("rec", {}))
				if not r.is_empty():
					out.append({"rec": r, "tower": String(e.get("tower", "")), "floor": int(e.get("floor", 1))})
	return out.slice(maxi(0, out.size() - KEEP))


## Where a cache can lie on a floor of rooms (floors.gd plan): the middle of
## a clear 3x3 patch of floor in an ordinary room, clear of doorways, keys
## and levers. Vector2.INF if there's nowhere.
static func spot(plan: Dictionary) -> Vector2:
	var infos: Array = plan.get("room_info", [])
	var themes: Array = plan.get("themes", [])
	if infos.is_empty():
		return Vector2.INF
	var cell := 40.0
	var keep_clear: Array = []
	for d in plan.get("doorways", []):
		keep_clear.append(d.get_center())
	for l in plan.get("locks", []):
		if l.has("pos"):
			keep_clear.append(l["pos"])
	keep_clear.append(plan.get("stair", Vector2.INF))
	keep_clear.append(plan.get("start", Vector2.INF))
	for feats in [ROOM_FEATURES, FALLBACK_FEATURES]:
		var spots: Array = []
		for i in infos.size():
			var info: Dictionary = infos[i]
			var theme: String = themes[i] if i < themes.size() else String(info.get("theme", ""))
			if info.get("role", "") == "gallery" or not (String(Themes.get_theme(theme)["feature"]) in feats):
				continue
			var rows: Array = info["rows"]
			var h := rows.size()
			var w := String(rows[0]).length()
			for y in range(1, h - 3):
				for x in range(1, w - 3):
					var ok := true
					for dy in 3:
						for dx in 3:
							ok = ok and String(rows[y + dy])[x + dx] == "."
					if not ok:
						continue
					var pos: Vector2 = info["rect"].position + (Vector2(x, y) + Vector2(1.5, 1.5)) * cell
					if keep_clear.all(func(k): return k == Vector2.INF or pos.distance_to(k) > cell * 2.0):
						spots.append(pos)
		if not spots.is_empty():
			return spots[randi() % spots.size()]
	return Vector2.INF


## Draws a lost cache: a fallen pack with a broken strap and a blade poking
## out, under a faint pale glimmer (dark and empty once taken).
## `c`: a canvas item, or a Draw.Batch to add it to (one draw call either way).
static func draw(c, pos: Vector2, t: float, taken: bool) -> void:
	var b: Draw.Batch = c if c is Draw.Batch else Draw.Batch.new()
	_draw_into(b, pos, t, taken)
	if b != c:
		b.flush(c)


static func _draw_into(b: Draw.Batch, pos: Vector2, t: float, taken: bool) -> void:
	var c := b
	var leather := Color(0.40, 0.27, 0.17) if not taken else Color(0.24, 0.18, 0.14)
	var strap := leather.darkened(0.3)
	# (leather, strap and steel in the shading toolkit, lit from the top-left
	# like the room; the pale glimmer and its motes stay soft and flat)
	b.contact(pos + Vector2(2, 10), 20.0, 0.42)
	if not taken:
		var pulse := 0.5 + 0.5 * sin(t * 1.6)
		b.soft(pos, Vector2.ONE * (40.0 + pulse * 5.0), Color(LIGHT_COLOR, 0.14 + 0.08 * pulse))
	# The broken strap: one end still on the pack, the torn end lying apart.
	var s0 := pos + Vector2(10, 4)
	b.stroke(s0, s0 + Vector2(8, 6), strap, 2.6, Shade.CLOTH)
	b.stroke(s0 + Vector2(8, 6), s0 + Vector2(15, 7), strap, 2.6, Shade.CLOTH)
	var s1 := pos + Vector2(-26, 12)
	b.stroke(s1, s1 + Vector2(7, -3), strap, 2.6, Shade.CLOTH)
	b.stroke(s1 + Vector2(7, -3), s1 + Vector2(14, -1), strap, 2.6, Shade.CLOTH)
	for k in 3:  # frayed ends
		var e0 := s0 + Vector2(15, 7)
		b.line(e0, e0 + Vector2(3, -2 + k * 2), strap.lightened(0.15), 1.0)
		var e1 := s1 + Vector2(14, -1)
		b.line(e1, e1 + Vector2(3, -2 + k * 2), strap.lightened(0.15), 1.0)
	# A blade poking out from under the flap.
	if not taken:
		var a := pos + Vector2(-4, -6)
		var tip := pos + Vector2(-20, -18)
		b.stroke(a, tip, Palette.STEEL.darkened(0.25), 2.6, Shade.METAL)
	# The pack, fallen on its side.
	var body := PackedVector2Array()
	var squash := 1.0 if not taken else 0.6
	for i in 16:
		var ang := TAU * i / 16.0
		var v := Vector2(cos(ang) * 15.0, sin(ang) * 11.0 * squash)
		v.x += signf(v.x) * 2.0  # (squarer than an egg)
		body.append(pos + v.rotated(-0.3))
	b.poly(body, leather, 1.4, Shade.BALL)
	# Its flap, hanging open, and a dull buckle.
	var flap := PackedVector2Array([pos + Vector2(-12, -4), pos + Vector2(4, -10), pos + Vector2(8, 0), pos + Vector2(-8, 4)])
	for i in flap.size():
		flap[i] = pos + (flap[i] - pos).rotated(-0.3)
	b.poly(flap, leather.darkened(0.18), 0.6, Shade.CLOTH)
	var buckle := pos + Vector2(4, 2).rotated(-0.3)
	c.draw_rect(Rect2(buckle - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.62, 0.52, 0.3) if not taken else Color(0.32, 0.28, 0.22), false, 1.5)
	if taken:
		return
	# A few motes drifting up, slowly.
	for i in 3:
		var k := fmod(t * 0.35 + i / 3.0, 1.0)
		c.draw_circle(pos + Vector2(sin(t * 1.4 + i * 2.1) * 8.0 - 4.0 + i * 4.0, -8.0 - k * 26.0), 1.8 * (1.0 - k) + 0.4, Color(LIGHT_COLOR, 0.7 * (1.0 - k)))
