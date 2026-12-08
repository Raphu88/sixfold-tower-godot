extends Node2D
## A pocket's DOORWAY IN THE WALL, and the vaults' rewards (the cards a
## strongroom, an optional puzzle, a crack or a camp hands out: vault_choices,
## crystal_amount). floors.gd keeps a cell beside the spine for it when the
## floor's pocket comes in through a wall (pockets.gd DOORWAYS), and carves
## only the one tile where its passage meets the spine room (the "mouth"):
##
## A HIDDEN WALL looks like any other. Its hints: dust drifting down near it
## now and then when you're close, a hollow knock when you strike it, and
## Hunter's Keen Eyes (or a Dowsing Pendulum, or a Flare) outline it. Lean
## into it (walk into it) for a moment, or break it with a finishing blow or
## a burst, and it gives way.
##
## A SEALED DOOR is a carved slab in a gold frame with the Regard's eye on
## it, seen from across the room: no secret, but a question. Lean on it a
## little or strike it once and it grinds open. Behind a sealed door the
## tower most often asks the WARDEN'S question (pockets.gd "warden": waves
## with a stated rule, and answered on the early floors it may carry a
## Maker's grant of a new mark), though it may lead to any pocket.
##
## Either way a portal opens in the doorway, to the floor's POCKET DIMENSION
## (portals.gd, pockets.gd): hand-built chambers that hold you until their
## task is done, their hoard vaults.gd's chests. (The old sealed WINGS, rooms
## with a vault alcove on the floor itself, are gone: what they asked lives
## on as the Warden's Hall.)
##
## Cheap: nothing runs for a far doorway but a distance check, and the
## drawing is redrawn 30 times a second only while a sealed door or an
## outline is on screen (otherwise only when something changes).

const Palette := preload("res://scripts/palette.gd")
const Draw := preload("res://scripts/draw_util.gd")
const Essence := preload("res://scripts/essence.gd")
const Items := preload("res://scripts/items.gd")
const Gear := preload("res://scripts/gear.gd")
const Makers := preload("res://scripts/makers.gd")
const Charms := preload("res://scripts/charms.gd")
const Pockets := preload("res://scripts/pockets.gd")
const Objectives := preload("res://scripts/objectives.gd")

## Every line the doorways and vaults say, in one place.
static var TEXT := {
	"vault_title": "THE VAULT",
	"vault_sub": "Choose one to take.",
	"vault_lesser_sub": "A lesser prize. Choose one to take.",
	"knock": "A hollow knock",
	"secret_open": "A portal opens",
	"secret_title": "A HIDDEN PORTAL",
	"secret_line": "It leads somewhere outside the floor. Step in.",
	"sealed_open": "The seal gives",
	"sealed_title": "THE SEAL OPENS",
	"sealed_line": "A portal waits behind it. The tower has a question for you there.",
	"sealed_name": "A sealed door",
	"crystals_title": "HIDDEN CRYSTALS",
	"crystals_sub": "Essence crystals, left here. Choose one to take.",
}

## Rewards. Crystals hold base + per_floor * floor essence; a lesser prize
## or a hidden one holds that fraction, a camp's crystal card "camp" of it.
## (Half what they were, 16 and 4, as a climb still left too many crystals:
## the camp's crystal card, the Proving sentinel's crystal, a pocket's hoard
## and a strongroom's or a crack's vault are shares of it too.)
static var REWARD := {"crystal_base": 8.0, "crystal_per_floor": 2.0, "camp": 0.6, "lesser": 0.5, "hidden": 0.75, "reach": 30.0,
	"gear": 0.45, "scroll": 0.3, "item": 0.25}
## The doorways: lean on a hidden wall this long (a sealed door "sealed_lean");
## dust falls every few seconds within `dust_near`; Keen Eyes outline a
## hidden wall within `keen_near`. (What a pocket holds: pockets.gd, vaults.gd.)
static var SECRET := {"lean": 0.75, "sealed_lean": 0.35, "dust_every": [2.5, 5.0], "dust_near": 230.0, "keen_near": 300.0}
const GOLD := Color(0.95, 0.75, 0.35)
const DUST := Color(0.6, 0.55, 0.48)
const PORTAL_COL := Color(0.62, 0.52, 1.0)
## Redraws a second while something animated is on screen.
const ANIM_HZ := 30.0

var main
var secrets: Array = []  # the floor's doorway in the wall (and its pocket), at most one
var knocks := 0  # hollow knocks heard this floor (tests)
var anim_t := 0.0
var dirty := false
var frozen: Array = []  # monsters held still while a vault's cards show
var _hint_t := 0.0  # (how often to look whether a sealed door is in sight)


func _ready() -> void:
	z_index = -3  # on the floor, over doors, under everyone


## A new floor: forget the old doorway, and set up this one's.
func setup(plan: Dictionary) -> void:
	clear()
	if main == null or not main.layout_on:
		return
	for k in plan.get("secrets", []):
		var s: Dictionary = k.duplicate()
		s["via"] = String(s.get("via", "wall"))
		s["open"] = false
		s["lean_t"] = 0.0
		s["dust_t"] = randf_range(SECRET["dust_every"][0], SECRET["dust_every"][1])
		s["taken"] = false
		s["told"] = false
		# Until it opens, the whole passage and room are rock (nothing shows
		# through: walls, fog and paths all see solid stone), and its first
		# tile is a wall with a body of its own.
		main.set_tiles_solid(_secret_tiles(s), true)
		s["body"] = _close([s["mouth"][0]])
		s["portal_out"] = _tile_center(s["mouth"][0])
		if s["via"] == "sealed":
			s["light"] = main.lighting.add_light(s["portal_out"] - Vector2(s["into"]) * 26.0, 90.0, GOLD, 0.35, 0.15)  # (the seal's glow on the floor before it)
		if s.has("chambers"):
			Pockets.lay_out(s, main.floor_num, main.first_climb)  # (its scenario: chests, wheels, riddles or brood, the way back dark)
		else:
			s["portal_in"] = s["rect"].get_center()  # (a bare pocket: an empty room, the way back always open)
			s["chests"] = []
		secrets.append(s)
	dirty = true
	queue_redraw()


func clear() -> void:
	for s in secrets:
		for key in ["body"]:
			if s.get(key) != null and is_instance_valid(s[key]):
				s[key].queue_free()
		for key in ["light", "niche_light"]:
			if s.has(key) and main.lighting != null:
				main.lighting.remove_light(s[key])
	secrets.clear()
	knocks = 0
	_unfreeze()
	queue_redraw()


## The floor's hidden walls (not a sealed door: that one is no secret).
func hidden_walls() -> Array:
	return secrets.filter(func(s): return String(s.get("via", "wall")) == "wall")


# --- tiles that open and close -----------------------------------------------------


## Closes tiles: solid for sight and paths, and a body of their own.
func _close(tiles: Array) -> StaticBody2D:
	main.set_tiles_solid(tiles, true)
	var rect := _tile_rect(tiles)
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


func _open(tiles: Array, body) -> void:
	main.set_tiles_solid(tiles, false)
	if body != null and is_instance_valid(body):
		body.queue_free()
	if main.fog != null:
		main.fog.set("last_tile", Vector2i(-999, -999))  # look again: there's more to see


func _tile_rect(tiles: Array) -> Rect2:
	var c: float = main.Floors.CELL
	var r := Rect2(main.room.position + Vector2(tiles[0]) * c, Vector2(c, c))
	for t in tiles:
		r = r.merge(Rect2(main.room.position + Vector2(t) * c, Vector2(c, c)))
	return r


func _tile_center(t: Vector2i) -> Vector2:
	return main.room.position + (Vector2(t) + Vector2(0.5, 0.5)) * main.Floors.CELL


## Every tile of a doorway and its pocket: its one passage tile and its
## pocket's chambers and passages (pockets.gd).
func _secret_tiles(s: Dictionary) -> Array:
	var out: Array = []
	if s.has("chambers"):
		out.append_array(Pockets.walk_tiles(s))
		out.append_array(main._tiles_in(s["corridor"]))
		return out
	for r in [s["rect"], s["corridor"]]:
		out.append_array(main._tiles_in(r))
	return out


# --- each frame --------------------------------------------------------------------

func _process(delta: float) -> void:
	if secrets.is_empty() or main == null or main.player == null:
		return
	var p = main.player
	for s in secrets:
		_tick_secret(s, delta, p)
	_hint_t -= delta
	if _hint_t <= 0.0:
		_hint_t = 0.5
		_hint_seen()
	# Animated bits on screen: 30 redraws a second; otherwise only on a change.
	anim_t -= delta
	if dirty or (anim_t <= 0.0 and _anim_on_screen()):
		anim_t = 1.0 / ANIM_HZ
		dirty = false
		queue_redraw()
		_pulse_lights()


## The first sight of a sealed door: the Entity says what it is
## ("sealed_door"), and to a marked climber on the early floors that a
## Maker may be watching behind it ("wing_watch").
func _hint_seen() -> void:
	var view := _view_rect()
	for s in secrets:
		if s["open"] or s["via"] != "sealed":
			continue
		var at: Vector2 = s["portal_out"]
		if not (view.has_point(at) and _seen(at)):
			continue
		main.tip("sealed_door")
		if not main.first_climb and main.floor_num <= int(main.Flow.EARNED["last_floor"]) and not main.UnboundRun.Unbound.is_on(main.profile) and not main.profile.bonds.is_empty():
			main.tip("wing_watch")
		return


func _view_rect() -> Rect2:
	var cam: Camera2D = main.camera
	if cam == null:
		return Rect2(-1e6, -1e6, 2e6, 2e6)
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(60.0)


func _seen(pos: Vector2) -> bool:
	var fog = main.fog
	if fog == null or not fog.visible or fog.grid == Vector2i.ZERO:
		return true
	var t: Vector2i = main._tile_of(pos)
	if t.x < 0 or t.y < 0 or t.x >= fog.grid.x or t.y >= fog.grid.y:
		return false
	return fog.seen[t.y * fog.grid.x + t.x] == 1


func _anim_on_screen() -> bool:
	var view := _view_rect()
	for s in secrets:
		if s["open"] or not view.has_point(s["portal_out"]):
			continue
		if s["via"] == "sealed" and _seen(s["portal_out"]):
			return true
		if keen_outlined(s):
			return true
	return false


## Hunter's Keen Eyes see a hidden wall's outline when close; a Dowsing
## Pendulum charm (charms.gd USES "dowse") from farther still. A Flare
## (main.flare_reveals) shows it too, near where it burst. (A sealed door
## needs no outline: it shows itself.)
func keen_outlined(s: Dictionary) -> bool:
	var p = main.player
	if s["open"] or p == null or String(s.get("via", "wall")) == "sealed":
		return false
	var at := _tile_center(s["mouth"][0])
	var d: float = p.global_position.distance_to(at)
	if Charms.uses(p, "dowse") and d < float(SECRET["keen_near"]) * Charms.use_num("dowse", "mult", 2.0):
		return true
	return (p.has_bond("hunter") and d < float(SECRET["keen_near"])) or main.flare_reveals(at)


## The glow before a sealed door breathes with its frame.
func _pulse_lights() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for s in secrets:
		if s["via"] == "sealed" and not s["open"] and s.has("light") and main.lighting.lights.has(s["light"]):
			var l: Dictionary = main.lighting.lights[s["light"]]
			l["glow"] = 0.12 + 0.06 * sin(t * 2.4)
			l["k"] = 0.32 + 0.08 * sin(t * 2.4)


# --- rewards --------------------------------------------------------------------------

## How much essence a vault's crystal holds on this floor.
func crystal_amount() -> float:
	return float(REWARD["crystal_base"]) + float(REWARD["crystal_per_floor"]) * main.floor_num


## A vault's cards: two kinds of crystal (the tower's own and another, a
## slight steer of the next bond) and gear, a recall scroll or an item; a
## lesser prize is a smaller crystal and an item.
func vault_choices(lesser: bool) -> Array:
	var tk: String = main.tower_data().get("essence", "air")
	var others: Array = Essence.KINDS.keys().filter(func(k): return k != tk)
	others.shuffle()
	var marked: bool = not main.player.bonds.is_empty()
	if lesser:
		var amt := roundi(crystal_amount() * float(REWARD["lesser"]))
		return ["crystal:%s:%d" % [tk if randf() < 0.5 else others[0], amt], Items.random_item(marked)]
	var amt := roundi(crystal_amount())
	var out: Array = ["crystal:%s:%d" % [tk, amt], "crystal:%s:%d" % [others[0], amt]]
	var table := {"gear": float(REWARD["gear"]), "item": float(REWARD["item"])}
	if can_take_scroll():
		table["scroll"] = float(REWARD["scroll"])
	if not main.first_climb:
		table["tincture"] = float(main.Flow.TINCTURE["vault_chance"])
	match Objectives.weighted(table):
		"gear":
			out.append("gear:" + better_gear())
		"scroll":
			out.append("scroll")
		"tincture":
			out.append(main.Flow.tincture_id(tk if randf() < 0.5 else String(others[1])))
		_:
			out.append(Items.random_item(marked))
	if not main.first_climb and randf() < charm_chance("vault"):
		out[2] = "gear:" + Gear.code(Charms.roll(main.floor_num))  # (now and then a charm instead: charms.gd LOOT)
	load("res://scripts/vessel.gd").vault_card(main, out)  # (very rarely, a vessel instead)
	return out


## A recall scroll is offered only to a marked climber not already carrying one.
func can_take_scroll() -> bool:
	return not main.first_climb and main.player.item_count("scroll") < Items.max_stack("scroll")


## Gear from a vault (as a card code, gear.gd code()): Fine at the least,
## rolled one rarity row higher than the floor's.
func better_gear() -> String:
	return Gear.code(main.find_gear("", 1, "fine"))


## While a vault's cards show, the monsters wait (and start again after).
func freeze() -> void:
	_unfreeze()
	for e in main.enemies():
		if e.is_physics_processing():
			e.set_physics_process(false)
			frozen.append(e)


func _unfreeze() -> void:
	for e in frozen:
		if is_instance_valid(e):
			e.set_physics_process(true)
	frozen.clear()


func unfreeze() -> void:
	_unfreeze()


## Three kinds of crystal, a little smaller than a vault's (a pocket's hoard chest).
func hidden_crystals() -> Array:
	var kinds: Array = Essence.KINDS.keys()
	kinds.shuffle()
	var amt := roundi(crystal_amount() * float(REWARD["hidden"]))
	var out: Array = kinds.slice(0, 3).map(func(k): return "crystal:%s:%d" % [k, amt])
	if not main.first_climb and randf() < float(main.Flow.TINCTURE["hidden_chance"]):
		out[2] = main.Flow.tincture_id(String(kinds[2]))  # (now and then a tincture in place of a crystal)
	if not main.first_climb and randf() < charm_chance("secret"):
		out.append("gear:" + Gear.code(Charms.roll(main.floor_num)))  # (now and then a charm too: charms.gd LOOT)
	return out


## How often a vault or a pocket's hoard holds a charm (charms.gd LOOT; tests
## set charm_odds to be sure).
var charm_odds := 0.0 if Engine.has_meta("sixfold_test") else -1.0
func charm_chance(where: String) -> float:
	return charm_odds if charm_odds >= 0.0 else float(Charms.LOOT[where])


# --- the doorway --------------------------------------------------------------------

func _tick_secret(s: Dictionary, delta: float, p) -> void:
	var pos: Vector2 = p.global_position
	if s["open"]:
		return  # (open: its portal is portals.gd's, its hoard vaults.gd's)
	var c := _tile_center(s["mouth"][0])
	var d := pos.distance_to(c)
	if d > SECRET["dust_near"] + 200.0:
		return
	# Dust drifting down from a hidden wall now and then.
	if s["via"] == "wall" and d < float(SECRET["dust_near"]):
		s["dust_t"] -= delta
		if s["dust_t"] <= 0.0:
			s["dust_t"] = randf_range(SECRET["dust_every"][0], SECRET["dust_every"][1])
			dust(s)
	if _leaning(s["mouth"][0], s["into"], p, s, delta, float(SECRET["sealed_lean" if s["via"] == "sealed" else "lean"])):
		_open_secret(s)


## Dust sifting down from a secret wall.
func dust(s: Dictionary) -> void:
	var c := _tile_center(s["mouth"][0])
	var into: Vector2 = s["into"]
	for i in 3:
		main.fx_burst(c - into * 14.0 + into.orthogonal() * randf_range(-14.0, 14.0), Vector2.DOWN, DUST, 2, 30.0)


## True once the climber has leaned into tile `t` (moving into it, pressed
## against it) for `need` seconds. `st` keeps the time leaned.
func _leaning(t: Vector2i, into: Vector2, p, st: Dictionary, delta: float, need: float = -1.0) -> bool:
	var r := _tile_rect([t])
	var want := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var pressing: bool = r.grow(p.radius + 8.0).has_point(p.global_position) and want.length() > 0.2 and want.normalized().dot(into) > 0.6 and not p.dead
	if pressing:
		st["lean_t"] = float(st["lean_t"]) + delta
		if randf() < 6.0 * delta:
			main.fx_burst(r.get_center() - into * 18.0, -into, DUST, 2, 50.0)
		return st["lean_t"] >= (need if need > 0.0 else float(SECRET["lean"]))
	st["lean_t"] = maxf(0.0, float(st["lean_t"]) - delta * 2.0)
	return false


## The doorway gives way: a hidden wall crumbles, a sealed door grinds open,
## into a niche holding a portal, and the pocket beyond opens (its room no
## longer rock). `quiet` skips the show (the Designer's rift).
func _open_secret(s: Dictionary, quiet := false) -> void:
	if s["open"]:
		return
	s["open"] = true
	Makers.feed(main, "secret_room")
	var tiles := _secret_tiles(s)
	tiles.erase(s["mouth"][0])
	main.set_tiles_solid(tiles, false)
	_open([s["mouth"][0]], s.get("body"))
	s["body"] = null
	if s.has("light") and main.lighting != null:
		main.lighting.remove_light(s["light"])
		s.erase("light")
	main.room_view.queue_redraw()  # (the niche and the pocket are floor now)
	if s.has("chambers") and main.get("pockets") != null:
		main.pockets.on_open(s)  # (its furniture, deep water, bars and light)
	else:
		s["light"] = main.lighting.add_light(s["rect"].get_center(), 170.0, PORTAL_COL, 0.55, 0.2)
	s["niche_light"] = main.lighting.add_light(s["portal_out"], 90.0, PORTAL_COL, 0.5, 0.25)
	if main.get("portals") != null:
		main.portals.refresh_fog()  # (seen from the floor, the pocket stays dark: it isn't part of it)
	dirty = true
	if quiet:
		return
	var sealed: bool = s["via"] == "sealed"
	var c: Vector2 = s["portal_out"]
	main.fx_burst(c, -Vector2(s["into"]), GOLD if sealed else Color(0.62, 0.72, 0.79), 16, 140.0)
	main.fx_burst(c, Vector2.ZERO, PORTAL_COL, 18, 160.0)
	main.fx_ring(c, GOLD if sealed else PORTAL_COL, 60.0, 0.5, 3.0)
	main.fx_text(c + Vector2(0, -24), TEXT["sealed_open" if sealed else "secret_open"], GOLD.lightened(0.2) if sealed else Color(0.75, 0.68, 1.0))
	main.sfx_at(c, "stone_thud", 0.6 if sealed else 0.7, -2.0, 0.0)
	main.sfx("rift", 0.9, -4.0, 0.0)
	main.shake(4.0)
	main.banner = {"title": TEXT["sealed_title" if sealed else "secret_title"], "lines": [TEXT["sealed_line" if sealed else "secret_line"]], "t": 2.4}
	main.note_event("secret", main.notices.TEXT["secret"], null, false)
	main.tip("pocket")


# --- strikes ---------------------------------------------------------------------------

## A melee swing (player.gd): a hidden wall knocks hollow (a finishing blow
## breaks it open: a portal); a sealed door opens to any blow.
func strike(from: Vector2, dir: Vector2, reach: float, arc_deg: float, heavy := false) -> void:
	for s in secrets:
		if s["open"]:
			continue
		if _in_swing(from, dir, _tile_center(s["mouth"][0]), reach, arc_deg):
			if heavy or s["via"] == "sealed":
				_open_secret(s)
			else:
				knock(s)


## A burst (bombs, flasks, spells: main.explode) breaks a doorway open too.
func blast(pos: Vector2, r: float) -> void:
	for s in secrets:
		if not s["open"] and _tile_center(s["mouth"][0]).distance_to(pos) < r + 24.0:
			_open_secret(s)


func _in_swing(from: Vector2, dir: Vector2, at: Vector2, reach: float, arc_deg: float) -> bool:
	var to := at - from
	return to.length() <= reach + 26.0 and absf(dir.angle_to(to)) <= deg_to_rad(arc_deg) + 0.3


## A secret wall struck: a hollow knock (a deep thud and its echo) and dust.
func knock(s: Dictionary) -> void:
	knocks += 1
	var c := _tile_center(s["mouth"][0])
	main.fx_text(c + Vector2(0, -22), TEXT["knock"], Color(0.81, 0.78, 0.72))
	main.sfx("hit_blunt", 0.5, -2.0, 0.0)
	get_tree().create_timer(0.13, false).timeout.connect(main.sfx.bind("hit_blunt", 0.42, -10.0, 0.0))
	dust(s)


# --- drawing ---------------------------------------------------------------------------

func _draw() -> void:
	if secrets.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	var b := Draw.Batch.new()
	for s in secrets:
		if s["open"]:
			continue
		if s["via"] == "sealed":
			_draw_sealed(b, s["mouth"][0], Vector2(s["into"]), t)
		elif keen_outlined(s):
			_draw_keen(b, s["mouth"][0], t)
	b.flush(self)


## A sealed door: a carved slab in a gold frame that breathes, the Regard's
## eye over a keyhole, and gold light leaking from its seams onto the floor
## before it (lit top-left like everything else: shade.gd through the Batch).
func _draw_sealed(b, t0: Vector2i, into: Vector2, t: float) -> void:
	var r := _tile_rect([t0])
	var c := r.get_center()
	var pulse := 0.5 + 0.5 * sin(t * 2.4)
	var gold := Color(GOLD.lerp(Color(1.0, 0.92, 0.65), pulse * 0.5), 0.75 + 0.25 * pulse)
	# The glow spilling out onto the room's floor.
	var edge := c - into * r.size.y * 0.5
	var along := into.orthogonal()
	for i in 4:
		var depth := 4.0 + i * 6.0
		var a := edge - along * 16.0
		var e := edge + along * 16.0 - into * depth
		b.rect(Rect2(Vector2(minf(a.x, e.x), minf(a.y, e.y)), (e - a).abs()), Color(GOLD, (0.15 - i * 0.033) * (0.7 + 0.3 * pulse)))
	# The slab.
	b.rect(r, Palette.OUTLINE)
	b.box(r.grow(-2.0), Palette.DOOR_STONE.darkened(0.12))
	var f := r.grow(-5.0)
	var lw := 2.0
	b.rect(Rect2(f.position, Vector2(f.size.x, lw)), gold)
	b.rect(Rect2(Vector2(f.position.x, f.end.y - lw), Vector2(f.size.x, lw)), gold)
	b.rect(Rect2(f.position, Vector2(lw, f.size.y)), gold)
	b.rect(Rect2(Vector2(f.end.x - lw, f.position.y), Vector2(lw, f.size.y)), gold)
	for k in [f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)]:
		b.circle(k, 2.0, gold)
	# The eye of the Regard, and a keyhole under it.
	Pockets.emblem(b, c + Vector2(0, -4), 5.0, "eye", gold)
	b.circle(c + Vector2(0, -4), 1.6, Color(0.9, 0.22, 0.15, 0.6 + 0.4 * pulse))
	var kc := c + Vector2(0, 6)
	b.circle(kc, 2.6, gold)
	b.polygon(PackedVector2Array([kc + Vector2(-1.0, 0.6), kc + Vector2(1.0, 0.6), kc + Vector2(1.8, 5.0), kc + Vector2(-1.8, 5.0)]), Palette.OUTLINE)


## A stone pedestal; while its prize waits, a gold light floats over it (the
## Proving's reliquary draws its prize on one: proving.gd).
func _draw_pedestal(b, c: Vector2, waiting: bool, t: float) -> void:
	b.dot(c + Vector2(0, 12), 13.0, Color(0, 0, 0, 0.3))
	b.rect(Rect2(c + Vector2(-11, 2), Vector2(22, 10)), Palette.OUTLINE)
	b.rect(Rect2(c + Vector2(-10, 3), Vector2(20, 8)), Palette.DOOR_STONE.lightened(0.05))
	b.rect(Rect2(c + Vector2(-7, -6), Vector2(14, 10)), Palette.OUTLINE)
	b.rect(Rect2(c + Vector2(-6, -5), Vector2(12, 9)), Palette.DOOR_STONE.lightened(0.12))
	b.rect(Rect2(c + Vector2(-9, -9), Vector2(18, 4)), Palette.OUTLINE)
	b.rect(Rect2(c + Vector2(-8, -8), Vector2(16, 3)), Palette.DOOR_STONE.lightened(0.2))
	if waiting:
		var bob := sin(t * 2.6) * 2.5
		var oc := c + Vector2(0, -20 + bob)
		for i in 4:
			b.dot(oc, 12.0 - i * 2.5, Color(GOLD, 0.08))
		b.ball(oc, 4.5, Color(1.0, 0.86, 0.5))
		b.dot(oc + Vector2(-1.4, -1.6), 1.4, Color(1, 1, 1, 0.8))


## Keen Eyes: a faint outline around a secret wall.
func _draw_keen(b, t0: Vector2i, t: float) -> void:
	var r := _tile_rect([t0]).grow(-3.0)
	var col := Color(0.75, 0.9, 1.0, 0.25 + 0.15 * sin(t * 2.0))
	var n := 5
	for side in 4:
		var a: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][side]
		var e: Vector2 = [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][side]
		for i in n:
			if i % 2 == 0:
				b.line(a.lerp(e, float(i) / n), a.lerp(e, float(i + 1) / n), col, 1.5)
