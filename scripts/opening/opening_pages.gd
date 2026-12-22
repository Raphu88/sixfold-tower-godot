extends RefCounted
## THE DRESSING ROOM'S PANELS (menu.gd pages "armory" and "statue"), opened
## by stepping up to the armory counter or the body statue and pressing Use
## (opening_floor.gd, opening_run.gd use_thing). Both spend the purse of
## plain essence the run holds (opening_run.gd purse); anything bought or
## poured can be put back for all of it until you go through the door.
##
## The armory: your essence, what you're wearing now (weapons, armour, the
## off-hand, the belt), then the stock with its prices (opening_run.gd STOCK):
## Buy puts a piece on at once (a belt item onto the belt), Put back returns
## it. The statue: the six body parts, each with what's been poured into it;
## Pour gives it another measure (opening_run.gd POUR), Take back returns one.
## Back closes the panel. Every word is in TEXT.

const UI := preload("res://scripts/ui/ui.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Items := preload("res://scripts/items/items.gd")
const Bonds := preload("res://scripts/growth/bonds.gd")
const Entity := preload("res://scripts/story/entity.gd")

static var TEXT := {
	"armory": "The armory",
	"armory_say": "Spend what you like. Whatever you put on, you'll see on you. Put anything back for all of it, until you go through the door.",
	"purse": "Your essence: %d",
	"wearing": "Wearing",
	"stock": "For sale",
	"none": "nothing",
	"buy": "Buy  ·  %d",
	"back": "Put back",
	"short": "Not enough essence",
	"full": "Your belt can't hold more of that",
	"slots": {"melee": "Weapon", "ranged": "Ranged", "armor": "Armour", "offhand": "Off-hand"},
	"belt": "Belt",
	"statue": "The body statue",
	"statue_say": "Pour essence into a part of you. That's where your first mark is likeliest to land, and it starts stronger there. Or keep it: it's yours either way.",
	"poured": "%d poured",
	"pour": "Pour  ·  %d",
	"take": "Take back",
}


static func _run(m):
	if m.main == null or m.main.arena == null or m.main.arena.tut == null or not m.main.arena.tut.has_method("buy"):
		return null
	return m.main.arena.tut


static func build_armory(m) -> void:
	var run = _run(m)
	if run == null:
		m._note("?")
		return
	var small: bool = m.compact()
	m.box.add_child(Entity.says(String(TEXT["armory_say"]), 30.0 if small else 40.0, String(TEXT["armory"]), false))
	m._gap(4)
	m._text(String(TEXT["purse"]) % int(run.purse), UI.GOLD)
	var p = m.main.player
	m._section(String(TEXT["wearing"]))
	var wear: GridContainer = m._grid(2, 6, 2)
	for slot in ["melee", "ranged", "armor", "offhand"]:
		var g = p.gear.get(slot, {})
		var name := Gear.display(Gear.base_id(g)) if g is Dictionary and not g.is_empty() else String(TEXT["none"])
		m._pair(wear, String(TEXT["slots"][slot]), name)
	var belt: Array = []
	for id in p.items:
		belt.append("%s x%d" % [Items.item_name(String(id)), int(p.items[id])])
	m._pair(wear, String(TEXT["belt"]), ", ".join(belt) if not belt.is_empty() else String(TEXT["none"]))
	m._section(String(TEXT["stock"]))
	for row in run.STOCK:
		var id := String(row["id"])
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		m.box.add_child(line)
		var is_item := Items.ITEMS.has(id)
		var name := Items.item_name(id) if is_item else Gear.display(id)
		var desc := String(Items.ITEMS[id].get("desc", "")) if is_item else Gear.desc(id)
		var l: Label = m._label("%s  ·  %s" % [name, desc], 0.0, UI.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 200.0
		line.add_child(l)
		var b: Button = m._button(String(TEXT["buy"]) % int(row["price"]), _buy.bind(m, row), line)
		b.set_meta("shop", id)
		b.custom_minimum_size.x = 110.0
		b.disabled = int(row["price"]) > int(run.purse)
		if run.bought_count(id) > 0:
			var pb: Button = m._button(String(TEXT["back"]), _put_back.bind(m, id), line)
			pb.custom_minimum_size.x = 100.0
	m._footer()  # (Close: back to the room, on a phone too)


static func _buy(m, row: Dictionary) -> void:
	var run = _run(m)
	if run == null:
		return
	var why: String = run.buy(row)
	if why != "":
		m.main.fx_text(m.main.player.global_position + Vector2(0, -50), String(TEXT.get(why, why)), UI.BAD)
	m._want_focus = {"meta": "shop", "value": String(row["id"])}
	m.open("armory")


static func _put_back(m, id: String) -> void:
	var run = _run(m)
	if run == null:
		return
	run.put_back(id)
	m._want_focus = {"meta": "shop", "value": id}
	m.open("armory")


static func build_statue(m) -> void:
	var run = _run(m)
	if run == null:
		m._note("?")
		return
	var small: bool = m.compact()
	m.box.add_child(Entity.says(String(TEXT["statue_say"]), 30.0 if small else 40.0, String(TEXT["statue"]), false))
	m._gap(4)
	m._text(String(TEXT["purse"]) % int(run.purse), UI.GOLD)
	for part in Bonds.PARTS:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		m.box.add_child(line)
		var have := int(run.invested.get(part, 0))
		var l: Label = m._label("%s  ·  %s" % [String(Bonds.PART_NAMES.get(part, part)), String(TEXT["poured"]) % have], 0.0, UI.TEXT if have > 0 else UI.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 160.0
		line.add_child(l)
		var b: Button = m._button(String(TEXT["pour"]) % int(run.POUR), _pour.bind(m, String(part), false), line)
		b.set_meta("pour", String(part))
		b.custom_minimum_size.x = 110.0
		b.disabled = int(run.purse) < int(run.POUR)
		if have > 0:
			var tb: Button = m._button(String(TEXT["take"]), _pour.bind(m, String(part), true), line)
			tb.custom_minimum_size.x = 100.0
	m._footer()  # (Close: back to the room, on a phone too)


static func _pour(m, part: String, back: bool) -> void:
	var run = _run(m)
	if run == null:
		return
	run.pour(part, back)
	m._want_focus = {"meta": "pour", "value": part}
	m.open("statue")
