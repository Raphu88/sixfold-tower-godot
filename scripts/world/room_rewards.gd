extends Node2D
## What rooms give, so no room is a pointless dead end (floors.gd plans
## them, main.gd sets them up each floor):
##   chests      a danger room's spoils (a guard post's strongbox, a den's
##               hoard): shut while the monsters that wait in the room still
##               stand, then open to walk up to (essence, sometimes an item
##               or gear; richer in a dead end). Now and then one is a mimic
##               (mimic.gd): walk up to it and it springs, a monster.
##   vaults      a strongroom behind a lock: a pedestal with a vault's cards
##   rests       a calm rest room: stand in it and your wounds slowly close
##   traders     a wandering trader: three things for unbanked essence
## Words and numbers are in TEXT and RULES (the Data editor).

const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const ChestArt := preload("res://scripts/draw/chest_art.gd")
const Treasure := preload("res://scripts/items/treasure.gd")  # (now and then a chest holds treasure: treasure.gd FIND)
const Charms := preload("res://scripts/items/charms.gd")  # (a Seer's Lens shows what a chest holds: charms.gd USES "lens")

static var TEXT := {
	"chest": "Spoils: +%d essence",
	"vault_title": "STRONGROOM",
	"vault_sub": "Locked away, and worth the trouble.",
	"trader_title": "WANDERING TRADER",
	"trader_sub": "Unbanked essence for what's in the pack. You hold %d.",
	"trade_name": "%s",
	"trade_desc": "%s  ·  costs %d unbanked essence",
	"trade_short": "You can't pay %d",
	"leave_name": "Walk on",
	"leave_desc": "Keep your essence.",
	"bought": "Bought: %s",
}
## chest: essence (base, per floor, a dead end's times); item chance (seldom:
## one with no item holds "no_item" times the essence) and gear chance;
## rest: health a second; trader: what an item costs (base, per floor).
## (The essence is about three fifths of what it was: real, thorough play
## gave far more than the pace model holds; essence.gd DROPS. Then 87% of
## that, the trader's prices too, as a stair's crystal share went to 8%:
## essence_flow.gd SPLIT.)
static var RULES := {"chest_base": 1.827, "chest_per_floor": 0.696, "chest_rich": 1.6, "item_chance": 0.04, "no_item": 1.25, "gear_chance": 0.12, "gear_rich": 0.25,
	"rest_heal": 3.0, "trade_base": 8.7, "trade_per_floor": 1.74, "reach": 28.0, "check": 0.3}

var main
var chests: Array = []  # {pos, room, rich, open, taken}
var vaults: Array = []  # {pos, room, taken}
var rests: Array = []  # {pos, room, rect}
var traders: Array = []  # {pos, room, used}
var bridges: Array = []  # {rect, vertical}: planks across a chasm (floors.gd)
var check_t := 0.0
var redraw_t := 0.0


func _ready() -> void:
	z_index = -2


func setup(plan: Dictionary) -> void:
	clear()
	for c in plan.get("chests", []):
		chests.append({"pos": c["pos"], "room": c["room"], "rich": c.get("rich", false), "open": false, "taken": false, "mimic": c.get("mimic", false)})
	for v in plan.get("vaults", []):
		vaults.append({"pos": v["pos"], "room": v["room"], "taken": false})
	for r in plan.get("rests", []):
		rests.append(r.duplicate())
	for t in plan.get("traders", []):
		traders.append({"pos": t["pos"], "room": t["room"], "used": false})
	bridges = plan.get("bridges", []).duplicate()
	check_t = 0.0
	queue_redraw()


## A fallen climber's pack that holds essence instead of an item (main.gd
## _start_floor): a small cache where it lies, open at once.
func add_cache(pos: Vector2) -> void:
	chests.append({"pos": pos, "room": 1 << 20, "rich": false, "open": true, "taken": false})
	queue_redraw()


func clear() -> void:
	chests.clear()
	vaults.clear()
	rests.clear()
	traders.clear()
	bridges.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if main == null or main.player == null or not main.layout_on:
		return
	var p = main.player
	var pos: Vector2 = p.global_position
	check_t -= delta
	if check_t <= 0.0:
		check_t = float(RULES["check"])
		for c in chests:
			if not c["open"]:
				var r: Rect2 = main.room_info[c["room"]]["rect"] if c["room"] < main.room_info.size() else Rect2()
				var guarded := false
				for e in main.enemies():
					if r.grow(-4.0).has_point(e.global_position):
						guarded = true
						break
				if not guarded:
					c["open"] = true
	if p.dead or main.climbing or main.camp_choosing:
		return
	var reach: float = float(RULES["reach"]) + p.radius
	if Charms.uses(p, "lens"):
		_lens(p)
	for c in chests:
		if c["open"] and not c["taken"] and pos.distance_to(c["pos"]) < reach:
			if c.get("mimic", false):
				spring(c)
			else:
				_take_chest(c)
	for v in vaults:
		if not v["taken"] and pos.distance_to(v["pos"]) < reach:
			v["taken"] = true
			main.cards.offer_vault(main.wings.vault_choices(false), TEXT["vault_title"], [TEXT["vault_sub"]])
			main.MakersScript.feed(main, "vault")
	for r in rests:
		if r["rect"].has_point(pos) and p.hp < p.max_health():
			p.hp = minf(p.max_health(), p.hp + float(RULES["rest_heal"]) * delta * p.heal_mult())
	for t in traders:
		if t.get("rearm", false) and pos.distance_to(t["pos"]) > reach + 50.0:
			t["rearm"] = false
			t["used"] = false
		if not t["used"] and not t.get("rearm", false) and pos.distance_to(t["pos"]) < reach + 8.0:
			t["used"] = true
			_offer_trade(t)
	redraw_t -= delta
	if redraw_t <= 0.0:
		redraw_t = 1.0 / 15.0
		queue_redraw()


## What a chest holds, rolled once (when it's opened, or when a Seer's Lens
## looks into it first: what it showed is what it gives): {amount, item
## (an item id or ""), gear (true if a piece of gear waits in it), treasure
## (true if a treasure does: treasure.gd FIND, finer and likelier higher)}.
func _roll(c: Dictionary) -> Dictionary:
	if c.has("holds"):
		return c["holds"]
	var amount: float = (float(RULES["chest_base"]) + float(RULES["chest_per_floor"]) * main.floor_num) * (float(RULES["chest_rich"]) if c["rich"] else 1.0)
	# (fewer caches hold an item than before; one that doesn't holds more essence: "no_item")
	var with_item := randf() < float(RULES["item_chance"])
	if not with_item:
		amount *= float(RULES["no_item"])
	var id: String = Items.random_item(not main.player.bonds.is_empty(), [], false, String(main.tower)) if with_item else ""
	var gear: bool = randf() < float(RULES["gear_rich"] if c["rich"] else RULES["gear_chance"])
	var treasure: bool = randf() < Treasure.chest_chance(main.floor_num, bool(c["rich"]))
	c["holds"] = {"amount": amount, "item": id, "gear": gear, "treasure": treasure}
	return c["holds"]


## A Seer's Lens (charms.gd USES "lens"): each shut chest near you says once
## what it holds, over it; a waiting mimic shows itself for what it is.
func _lens(p) -> void:
	var near := Charms.use_num("lens", "near", 220.0)
	var g := Charms.worn_use(p, "lens")
	var nm := Gear.display(g)
	for c in chests:
		if c["taken"] or c.get("lensed", false) or p.global_position.distance_to(c["pos"]) > near:
			continue
		c["lensed"] = true
		if c.get("mimic", false):
			main.fx_text(c["pos"] + Vector2(0, -40), Charms.TEXT["lens_mimic"] % nm, Palette.DANGER.lightened(0.3))
			continue
		var h := _roll(c)
		var bits: Array = [Charms.TEXT["lens_essence"] % int(float(h["amount"]))]
		if String(h["item"]) != "":
			bits.append(String(Items.ITEMS.get(String(h["item"]), {}).get("name", Charms.TEXT["lens_item"])))
		if bool(h["gear"]):
			bits.append(Charms.TEXT["lens_gear"])
		if bool(h.get("treasure", false)):
			bits.append(Charms.TEXT["lens_treasure"])
		main.fx_text(c["pos"] + Vector2(0, -40), Charms.TEXT["lens"] % [nm, ", ".join(bits)], Gear.color(g).lightened(0.3))


func _take_chest(c: Dictionary) -> void:
	c["taken"] = true
	var kind: String = main.tower_data().get("essence", "air")
	var h := _roll(c)
	var amount := float(h["amount"])
	main.intake.gather_essence(kind, amount, c["pos"], "chest")
	main.notices.feed(TEXT["chest"] % int(amount), Essence.color(kind), "essence")  # (the log has it with the essence)
	if String(h["item"]) != "":
		main.item_drops.append({"pos": c["pos"] + Vector2(18, 10), "id": String(h["item"]), "t": 1e9})
	if bool(h["gear"]):
		var g = main.loot.find_gear("", 0)
		if not g.is_empty():
			main.loot.drop_gear(c["pos"] + Vector2(-18, 10), g, true)
	if bool(h.get("treasure", false)):
		main.loot.find_treasure(c["pos"] + Vector2(0, 22))
	main.fx_ring(c["pos"], Color(1.0, 0.85, 0.5), 50.0, 0.4, 3.0)
	main.sfx("chime", 1.25, -3.0)


## A mimic's chest, opened: it springs, a monster where the chest stood
## (mimic.gd). Returns it.
func spring(c: Dictionary):
	c["taken"] = true
	c["sprung"] = true
	var e = main.spawn_enemy("mimic", c["pos"])
	e.global_position = c["pos"]
	main.floor_total += 1
	var M = load("res://scripts/combat/mimic.gd")
	main.fx_text(c["pos"] + Vector2(0, -36), M.TEXT["spring"], Palette.DANGER.lightened(0.25))
	main.fx_burst(c["pos"], Vector2.UP, Color(0.62, 0.45, 0.3), 12, 160.0)
	main.sfx_at(c["pos"], "on_guard", 1.1, -2.0)
	main.sfx_at(c["pos"], "door_open", 1.4, -4.0)  # (the lid creaks up: a mimic)
	main.shake(3.0)
	main.tip("mimic")
	queue_redraw()
	return e


## Unbanked essence the climber holds.
func purse() -> float:
	var held := 0.0
	for k in main.run_essence:
		held += float(main.run_essence[k])
	return held


func price() -> int:
	return int(float(RULES["trade_base"]) + float(RULES["trade_per_floor"]) * main.floor_num)


func _offer_trade(_t: Dictionary) -> void:
	var marked: bool = not main.player.bonds.is_empty()
	var choices: Array = []
	var seen: Array = []
	for k in 3:
		var id := Items.random_item(marked, seen)
		seen.append(id)
		choices.append("trade:%s:%d" % [id, price() + k * 2])
	choices.append("trade:leave")
	main.cards.offer_vault(choices, TEXT["trader_title"], [TEXT["trader_sub"] % int(purse())])


## A trader's card (main.gd camp_card).
func card(pick: String) -> Dictionary:
	if pick == "trade:leave":
		return {"name": TEXT["leave_name"], "desc": TEXT["leave_desc"], "color": Color(0.6, 0.58, 0.66), "item": ""}
	var id := pick.get_slice(":", 1)
	var cost := int(pick.get_slice(":", 2))
	var d := Items.info(id)
	var note: String = "" if purse() + 0.001 >= cost else TEXT["trade_short"] % cost
	return {"name": TEXT["trade_name"] % d["name"], "desc": TEXT["trade_desc"] % [d["desc"], cost], "color": d["color"], "item": id, "note": note}


## A trader's card taken (main.gd _take_vault_pick): pay and take it, or walk on.
## Returns what to say.
func take(pick: String) -> String:
	if pick == "trade:leave":
		for t in traders:
			t["rearm"] = true  # (step away and come back to trade again)
		return ""
	var id := pick.get_slice(":", 1)
	var cost := float(pick.get_slice(":", 2))
	var held := purse()
	if held + 0.001 < cost:
		for t in traders:
			t["rearm"] = true  # (come back when you can pay: once you've stepped away)
		return TEXT["trade_short"] % int(cost)
	for k in main.run_essence.keys():
		main.run_essence[k] = maxf(0.0, float(main.run_essence[k]) - cost * float(main.run_essence[k]) / held)
	return main.loot.take_item(id, "Bought")


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	for br in bridges:
		_draw_bridge(br["rect"], br["vertical"])
	var cb := Draw.Batch.new()  # every chest (and waiting mimic) in one draw call
	for c in chests:
		if c.get("sprung", false):
			continue
		if c.get("mimic", false):
			load("res://scripts/combat/mimic.gd").draw_waiting(cb, c, pulse, t)
		else:
			_draw_chest(cb, c, pulse, t)
	cb.flush(self)
	# (vaults, bedrolls and traders in the shading toolkit, lit from the
	# top-left like the room; their rings stay flat)
	var pb := Draw.Batch.new()
	for v in vaults:
		var at: Vector2 = v["pos"]
		pb.contact(at + Vector2(1, 13), 14.0, 0.38)
		pb.rect(Rect2(at + Vector2(-12, -6), Vector2(24, 18)), Palette.OUTLINE)
		pb.box(Rect2(at + Vector2(-10, -4), Vector2(20, 14)), Color(0.48, 0.44, 0.4))
		pb.rect(Rect2(at + Vector2(-15, -10), Vector2(30, 7)), Palette.OUTLINE)
		pb.box(Rect2(at + Vector2(-14, -9), Vector2(28, 5)), Color(0.75, 0.62, 0.38), Draw.Shade.METAL)
		if not v["taken"]:
			pb.soft(at + Vector2(0, -16), Vector2.ONE * (11.0 + pulse * 3.0), Color(1.0, 0.84, 0.45, 0.45))
			pb.ball(at + Vector2(0, -16), 4.6 + pulse * 1.0, Color(1.0, 0.84, 0.45))
	for r in rests:
		var at: Vector2 = r["pos"]
		# A bedroll and a low lamp.
		pb.contact(at + Vector2(2, 9), 22.0, 0.3, 0.35)
		pb.rect(Rect2(at + Vector2(-23, -9), Vector2(46, 18)), Palette.OUTLINE)
		pb.box(Rect2(at + Vector2(-22, -8), Vector2(44, 16)), Color(0.35, 0.42, 0.55), Draw.Shade.CLOTH)
		pb.box(Rect2(at + Vector2(-22, -8), Vector2(12, 16)), Color(0.55, 0.6, 0.7), Draw.Shade.CLOTH)
		pb.soft(at + Vector2(28, 0), Vector2.ONE * 12.0, Color(0.7, 0.85, 1.0, 0.3 + 0.2 * pulse))
		pb.ball(at + Vector2(28, 0), 4.0, Color(0.7, 0.85, 1.0))
	for tr in traders:
		var at: Vector2 = tr["pos"]
		# A cloaked figure beside a laden pack.
		pb.contact(at + Vector2(1, 12), 12.0, 0.4)
		pb.poly(PackedVector2Array([at + Vector2(-11, 12), at + Vector2(0, -14), at + Vector2(11, 12)]), Color(0.36, 0.3, 0.42), 1.0, Draw.Shade.CLOTH)
		pb.ball(at + Vector2(0, -12), 5.6, Color(0.3, 0.25, 0.35))
		pb.circle(at + Vector2(-2, -12), 1.2, Color(1.0, 0.85, 0.5), 8)
		pb.circle(at + Vector2(2, -12), 1.2, Color(1.0, 0.85, 0.5), 8)
		pb.contact(at + Vector2(22, 12), 8.0, 0.35)
		pb.rect(Rect2(at + Vector2(13, -3), Vector2(16, 16)), Palette.OUTLINE)
		pb.box(Rect2(at + Vector2(14, -2), Vector2(14, 14)), Color(0.5, 0.38, 0.24), Draw.Shade.CLOTH)
	pb.flush(self)
	for tr in traders:
		var at: Vector2 = tr["pos"]
		if not tr["used"]:
			draw_arc(at, 24.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.45, 0.3 + 0.3 * pulse), 2.0)


## Planks across the chasm, rope along both sides (the band runs north-south
## when `vertical`, so you cross it east-west).
func _draw_bridge(r: Rect2, vertical: bool) -> void:
	var b := Draw.Batch.new()  # (wood grain and a lit rope: the shading toolkit)
	b.rect(r.grow(1.0), Color(0.08, 0.06, 0.05))
	var wood := Color(0.46, 0.33, 0.2)
	var n := 6
	for k in n:
		var f := float(k) / n
		var plank: Rect2
		if vertical:
			plank = Rect2(r.position.x + f * r.size.x + 1.0, r.position.y + 2.0, r.size.x / n - 2.0, r.size.y - 4.0)
		else:
			plank = Rect2(r.position.x + 2.0, r.position.y + f * r.size.y + 1.0, r.size.x - 4.0, r.size.y / n - 2.0)
		b.box(plank, wood.lightened(0.06 * (k % 2)), Draw.Shade.WOOD)
	var rope := Color(0.7, 0.6, 0.42)
	if vertical:
		b.bar(r.position + Vector2(-4, 3), Vector2(r.end.x + 4, r.position.y + 3), rope, 2.4)
		b.bar(Vector2(r.position.x - 4, r.end.y - 3), r.end + Vector2(4, -3), rope, 2.4)
	else:
		b.bar(r.position + Vector2(3, -4), Vector2(r.position.x + 3, r.end.y + 4), rope, 2.4)
		b.bar(Vector2(r.end.x - 3, r.position.y - 4), r.end + Vector2(-3, 4), rope, 2.4)
	b.flush(self)


## A chest (chest_art.gd): shut while its guards stand, its lock glowing and
## a gold ring round it once it can be opened, standing open once taken.
func _draw_chest(b, c: Dictionary, pulse: float, t: float) -> void:
	var at: Vector2 = c["pos"]
	ChestArt.draw(b, at, {"rich": c["rich"], "ready": c["open"], "taken": c["taken"], "pulse": pulse, "t": t})
	if c["open"] and not c["taken"]:
		b.arc(at + Vector2(0, 4), 20.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.45, 0.2 + 0.25 * pulse), 2.0)
