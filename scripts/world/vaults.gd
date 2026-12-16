extends Node2D
## A POCKET'S HOARD (pockets.gd lays a pocket's chambers out and spreads its
## chests; portals.gd takes you there). Richer than a chest, and still
## modest (slow growth: the draw is the gear, not piles of essence):
##   three CHESTS: one holds a guaranteed piece of GEAR a rarity row above
##     the floor's usual (Fine at the least, a hand-made design); one holds
##     TREASURE (treasure.gd FIND "hoard" pieces a rarity row finer, now and
##     then a charm beside them: where a choice of crystals was, at about
##     the same worth); these two wait in the pocket's last chamber. The
##     third, in a middle chamber, holds one treasure at the floor's odds
##     (where a smaller crystal was), or, from floor 3, may be a MIMIC
##     (mimic.gd) that springs when opened. Treasure rides home in the pack:
##     a fall loses it (the haul);
##   rarely a LEAD to the tower's Summit Blade (kept in the profile).
## A chest marked "locked" (sunk under deep water, chained while the den's
## champion stands) won't open until its pocket's goal is done.
## The den's CHAMPION (raise_champion): a crowned champion of the tower's
## monsters, scaled to the floor (the old vault Keeper).
## Words and numbers: TEXT, RULES (the Data editor).

const Palette := preload("res://scripts/draw/palette.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const ChestArt := preload("res://scripts/draw/chest_art.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Treasure := preload("res://scripts/items/treasure.gd")

static var TEXT := {
	"vault": "A pocket's hoard: three chests.",
	"chained": "Chained shut",
	"gear": "Hidden away: %s",
	"lead_title": "A LEAD",
	"lead": "A scrap of a map, marked by hand: a lead to %s's Summit Blade.",
	"keeper_name": "Champion",
}

## reach: how near you walk to open a chest (px); mimic: how often the
## lesser chest is a mimic (from mimic.gd's floor); lead: how often a hoard
## holds a lead to the Summit Blade.
static var RULES := {"reach": 30.0, "mimic": 0.25, "lead": 0.05}

const GOLD := Color(0.95, 0.75, 0.35)
const RUNE := Color(0.62, 0.52, 1.0)

var main
var leads := 0  # (tests) leads found this run
var _redraw_t := 0.0


func _ready() -> void:
	z_index = -2


# --- in play -------------------------------------------------------------------------------

## The climber came through the portal into this pocket (portals.gd).
func on_enter(s: Dictionary) -> void:
	if s.get("chests", []).is_empty():
		return
	if s["chests"].any(func(c): return not c["taken"]):
		main.tip("pocket_vault")


func _process(delta: float) -> void:
	if main == null or main.player == null or main.portals == null:
		return
	var s: Dictionary = main.portals.pocket
	_redraw_t -= delta
	if _redraw_t <= 0.0:
		_redraw_t = 1.0 / 20.0
		queue_redraw()
	if s.is_empty() or s.get("chests", []).is_empty():
		return
	var p = main.player
	if p.dead or main.camp_choosing or get_tree().paused:
		return
	var pos: Vector2 = p.global_position
	var reach: float = float(RULES["reach"]) + p.radius
	for c in s["chests"]:
		if not c["taken"] and not c.has("locked") and pos.distance_to(c["pos"]) < reach:
			open_chest(s, c)
			return


## Opens a chest (walked up to it, the vault unguarded): what it holds.
func open_chest(s: Dictionary, c: Dictionary) -> void:
	if c["taken"] or c.has("locked"):
		return
	c["taken"] = true
	if s["chests"].all(func(x): return x["taken"]):
		s["taken"] = true
	var at: Vector2 = c["pos"]
	match String(c["kind"]):
		"mimic":
			c["sprung"] = true
			var e = main.spawn_enemy("mimic", at)
			e.global_position = at
			main.floor_total += 1
			var M = load("res://scripts/combat/mimic.gd")
			main.fx_text(at + Vector2(0, -36), M.TEXT["spring"], Palette.DANGER.lightened(0.25))
			main.fx_burst(at, Vector2.UP, Color(0.62, 0.45, 0.3), 12, 160.0)
			main.sfx_at(at, "on_guard", 1.1, -2.0)
			main.sfx_at(at, "door_open", 1.4, -4.0)  # (the lid creaks up: a mimic)
			main.shake(3.0)
			main.tip("mimic")
			return
		"gear":
			var g = main.loot.find_gear("", 1, "fine")  # (a rarity row above the floor's, Fine at the least, a hand-made design)
			if not g.is_empty():
				main.loot.drop_gear(at + Vector2(0, 26), g, true)
				main.notices.feed(TEXT["gear"] % Gear.display(g), Gear.color(g), "gear")
		"treasure":
			var finds := hoard_finds()
			for k in finds.size():
				var spot := at + Vector2((k - (finds.size() - 1) * 0.5) * 30.0, 26)
				var f := String(finds[k])
				if f == "treasure":
					main.loot.find_treasure(spot, int(Treasure.FIND["hoard_higher"]))
				elif f.begins_with("gear:"):
					main.loot.drop_gear(spot, Gear.rec(f.substr(5)), true)
				else:
					main.item_drops.append({"pos": spot, "id": f, "t": 1e9})
		_:
			main.loot.find_treasure(at + Vector2(0, 26))  # (the lesser chest: one at the floor's odds)
	if bool(s.get("lead", false)) and c["kind"] in ["treasure", "small", "gear"] and s["chests"].all(func(x): return x["taken"] or x["kind"] == "mimic"):
		give_lead(s)
	main.fx_ring(at, Color(1.0, 0.85, 0.5), 50.0, 0.4, 3.0)
	main.sfx("chime", 1.25, -3.0)


## What the hoard's treasure chest holds: "treasure" FIND "hoard" times (a
## row finer: open_chest), now and then a tincture in place of one, and now
## and then a charm too ("gear:<code>": charms.gd LOOT). Never on the first
## climb's tinctures or charms.
func hoard_finds() -> Array:
	var out: Array = []
	for k in int(Treasure.FIND["hoard"]):
		out.append("treasure")
	if not main.first_climb and randf() < float(main.Flow.TINCTURE["hidden_chance"]):
		var kinds: Array = Essence.KINDS.keys()
		out[out.size() - 1] = main.Flow.tincture_id(String(kinds[randi() % kinds.size()]))  # (now and then a tincture in place of one)
	if not main.first_climb and randf() < main.wings.charm_chance("secret"):
		out.append("gear:" + Gear.code(main.Charms.roll(main.floor_num)))  # (now and then a charm too: charms.gd LOOT)
	return out


## A lead to the tower's Summit Blade (another part of the game finds the
## blade): kept in the profile, counted per tower.
func give_lead(s: Dictionary) -> void:
	s["lead"] = false
	leads += 1
	var prof = main.profile
	var tower: String = String(main.tower)
	var have = prof.get("summit_leads")
	if have is Dictionary:
		have[tower] = int(have.get(tower, 0)) + 1
	else:
		prof.note("summit_leads:" + tower)
	prof.save()
	main.banner = {"title": TEXT["lead_title"], "lines": [TEXT["lead"] % main.beast_name()], "t": 3.4}
	main.sfx("pedestal", 1.0, -4.0, 0.0)


## How many leads to this tower's Summit Blade the climber holds.
static func lead_count(prof, tower: String) -> int:
	var have = prof.get("summit_leads")
	if have is Dictionary:
		return int(have.get(tower, 0))
	return int(prof.record.get("summit_leads:" + tower, 0.0))


# --- the den's champion -------------------------------------------------------------------

## A crowned champion of the tower's monsters (the strongest of a few
## picked for the floor, one that walks a small room), scaled to the floor,
## rising at `at` (pockets.gd: the Beast's Den). Returns it.
func raise_champion(at: Vector2):
	var weights: Dictionary = main.tower_data().get("weights", {})
	var kind := ""
	for i in 12:
		var k: String = main.Floors._pick(maxi(main.floor_num, 2), 9.0, 0, weights)
		if k != "" and (kind == "" or float(main.Floors.MONSTERS[k]["cost"]) > float(main.Floors.MONSTERS[kind]["cost"])):
			kind = k
	if kind == "" or kind in ["bloomcap", "lurker", "deepfin", "harrier"]:
		kind = "knight"  # (one that walks a small room)
	var e = main.EnemyScript.make(kind)
	e.setup(kind, main)
	e.make_champion()
	var tough: Vector2 = main.Floors.toughness(main.floor_num)
	e.max_hp *= tough.x
	e.hp = e.max_hp
	e.dmg *= tough.y
	e.position = at
	e.state_t = 0.8
	main.add_child(e)
	e.wake()
	main.floor_total += 1
	main.foes_changed()
	main.fx_burst(at, Vector2.UP, GOLD, 26, 200.0)
	main.fx_ring(at, GOLD, 70.0, 0.5, 4.0)
	main.light_flash(at, GOLD, 1.8, 1.8, 0.5)
	main.fx_text(at + Vector2(0, -50), TEXT["keeper_name"], GOLD)
	main.sfx("on_guard", 0.8, -2.0, 0.0)
	main.shake(6.0)
	return e


# --- drawing -------------------------------------------------------------------------------

func _draw() -> void:
	if main == null or main.portals == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var b := Draw.Batch.new()
	var mimics: Array = []  # (drawn by mimic.gd straight onto this node, after the batch)
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	for s in main.portals.pockets():
		if not s["open"] or s.get("chests", []).is_empty():
			continue
		_draw_floor(b, s, t)
		for c in s["chests"]:
			if c.get("sprung", false):
				continue
			var held: bool = c.has("locked")
			if c["kind"] == "mimic" and not c["taken"]:
				mimics.append([{"pos": c["pos"], "open": not held}, held])
			else:
				_draw_chest(b, c, not held, pulse)
				if String(c.get("locked", "")) == "chained" and not c["taken"]:
					_draw_chains(b, c["pos"])
	b.flush(self)
	if not mimics.is_empty():
		var cb := Draw.Batch.new()
		for m in mimics:
			load("res://scripts/combat/mimic.gd").draw_waiting(cb, m[0], pulse, t)
			if m[1]:
				_draw_chains(cb, m[0]["pos"])
		cb.flush(self)


## The pocket's floor: a faint ring of light inlaid in it (a place outside the floor).
func _draw_floor(b, s: Dictionary, t: float) -> void:
	var c: Vector2 = s.get("portal_in", s["rect"].get_center())
	var rad := 70.0
	var rune: Color = RUNE if s.get("exit_lit", true) else Color(0.55, 0.55, 0.6)  # (grey while the way back is dark)
	b.arc(c, rad, 0.0, TAU, 40, Color(rune, 0.16), 2.0)
	b.arc(c, rad * 0.8, t * 0.1, t * 0.1 + TAU, 40, Color(rune, 0.08), 1.5)
	for i in 6:
		var ang := TAU * i / 6.0 + t * 0.1
		b.dot(c + Vector2.from_angle(ang) * rad, 3.0, Color(rune, 0.25))
	# Motes drifting up, slowly (the air of somewhere else).
	for i in 8:
		var f := fmod(t * 0.12 + i * 0.137, 1.0)
		var x := c.x - rad + fmod(i * 61.0 + 13.0, rad * 2.0)
		b.dot(Vector2(x, c.y + rad - f * rad * 2.0), 1.5, Color(0.8, 0.75, 1.0, 0.5 * sin(f * PI)))


## A vault's chest (chest_art.gd): rich, its gear chest in a darker,
## plum-stained wood; chained while the vault is sealed.
func _draw_chest(b, c: Dictionary, unchained: bool, pulse: float) -> void:
	var at: Vector2 = c["pos"]
	var wood := Color(0.5, 0.36, 0.2) if c["kind"] != "gear" else Color(0.42, 0.3, 0.36)
	ChestArt.draw(b, at, {"rich": true, "wood": wood, "ready": unchained, "taken": c["taken"], "pulse": pulse, "t": Time.get_ticks_msec() * 0.001})
	if c["taken"]:
		return
	if unchained:
		b.arc(at + Vector2(0, 4), 20.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.45, 0.2 + 0.25 * pulse), 2.0)


func _draw_chains(b, at: Vector2) -> void:
	var col := Color(0.58, 0.58, 0.62)
	for k in 2:
		var a := at + Vector2(-15, -8 + k * 14)
		var e := at + Vector2(15, 6 - k * 14)
		for i in 6:
			b.arc(a.lerp(e, (i + 0.5) / 6.0), 2.6, 0.0, TAU, 8, col, 1.3)
