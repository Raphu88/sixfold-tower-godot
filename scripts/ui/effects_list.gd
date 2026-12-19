extends RefCounted
## WHAT'S WORKING ON YOU (the climber screen's Abilities tab, at the top):
## every timed effect on the climber (player.gd buffs: an item's, like an
## Antivenom, or a boost, like the new opening's shrine), its name, what it
## does and the seconds left; then what your worn gear's traits add. Shown
## only when something is on you. Words in TEXT.

const Items := preload("res://scripts/items/items.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Gear := preload("res://scripts/items/gear.gd")

static var TEXT := {
	"title": "Working on you",
	"row": "%s  ·  %s  ·  %ds left",
	"gear": "From your gear: %s",
}


## A boost's name and line by id: the new opening's shrine, then items.
static func about(id: String) -> Array:
	var run = load("res://scripts/opening/opening_run.gd")
	for bt in run.BOOSTS:
		if String(bt["id"]) == id:
			return [String(bt["name"]), String(bt["line"])]
	if Items.ITEMS.has(id):
		return [Items.item_name(id), String(Items.ITEMS[id].get("desc", ""))]
	return [id, ""]


static func build(menu) -> void:
	var p = menu.main.player if menu.main != null else null
	if p == null:
		return
	var rows: Array = []
	for id in p.buffs:
		var left := float(p.buffs[id].get("t", 0.0))
		if left <= 0.0:
			continue
		var a := about(String(id))
		rows.append(String(TEXT["row"]) % [a[0], a[1], int(ceil(left))])
	var traits: Array = []
	for slot in p.gear:
		var g = p.gear[slot]
		if g is Dictionary and not g.is_empty():
			for t in g.get("traits", []):
				if t is String and Gear.TRAITS.has(t):
					traits.append(Gear.trait_text(String(t), Gear.rarity(g), int(g.get("rank", 0))))
	if rows.is_empty():
		return
	menu._section(String(TEXT["title"]))
	for r in rows:
		menu._text(r, UI.GOLD)
	if not traits.is_empty():
		menu._note(String(TEXT["gear"]) % ", ".join(traits))
	menu._gap(4)
