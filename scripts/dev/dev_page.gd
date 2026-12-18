extends RefCounted
## Dev Tools (menu.gd's "dev" page): for testing. Arrange layout, Paint
## rooms, the Data editor's door, and buttons that set marks and steps, jump
## towers and floors, force puzzles and pockets, spawn monsters, beasts,
## mirror images and rival climbers, give gear, finds and items, set a path
## and its flow, try the Makers, the secret bonds, the Unbound and the tree,
## and a few cheats. Changes to marks are saved.

const Bonds := preload("res://scripts/growth/bonds.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const EnemyScript := preload("res://scripts/combat/enemy.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Weapons := preload("res://scripts/items/weapons.gd")
const Items := preload("res://scripts/items/items.gd")
const SecretPage := preload("res://scripts/ui/secret_page.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Makers := preload("res://scripts/story/makers.gd")
const TechniquePage := preload("res://scripts/ui/technique_page.gd")
const TreeView := preload("res://scripts/ui/tree_view.gd")
const Arrange := preload("res://scripts/ui/arrange.gd")
const Catalog := preload("res://scripts/world/puzzles/catalog.gd")
const VesselPage := preload("res://scripts/ui/vessel_page.gd")
const UI := preload("res://scripts/ui/ui.gd")

var m  # the menu (menu.gd)


func _init(menu) -> void:
	m = menu


func build() -> void:
	m._header("Dev Tools", "For testing. Changes to marks are saved.", "Menu")
	Arrange.dev_section(m)  # Arrange layout (move the HUD and the buttons yourself)
	load("res://scripts/dev/painter.gd").dev_section(m)  # Paint rooms (the room painter)
	# The new opening (scenes/opening, being built): try its rooms; nothing is kept.
	var orow: HBoxContainer = m._row()
	var ob: Button = m._button("Try the new opening", _try_opening, orow)
	ob.set_meta("setting", "try_opening")
	ob.custom_minimum_size.x = 200.0
	var on: Label = m._label("The dressing room and the gauntlet under the court, from the editor scenes in scenes/opening. Nothing in it is kept.", 0.0, UI.DIM)
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	on.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	orow.add_child(on)

	# A mock-up to compare: the train's rail as a menu, or drawn as the train on end (rail.gd).
	m.settings_page.choice("Train rail", "train_rail", [["menu", "Menu"], ["end", "Train on end"]])
	# The Data editor (data_page.gd): the game's words, numbers and colours.
	var drow: HBoxContainer = m._row()
	var db: Button = m._button(m.data_page.TEXT["button"], m.open.bind("data"), drow)
	db.set_meta("setting", "data")
	db.custom_minimum_size.x = 200.0
	m._primary(db)
	var dn: Label = m._label(m.data_page.TEXT["button_note"], 0.0, UI.DIM)
	dn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drow.add_child(dn)

	m._section("Marks")
	var p = m.main.player
	for part in Bonds.PARTS:
		var row: HBoxContainer = m._row()
		row.add_child(m._label(Bonds.PART_NAMES[part], 70.0))
		var info: Dictionary = m.main.profile.bonds.get(part, {})
		var id: String = info.get("id", "")
		row.add_child(m._small("<", cycle_bond.bind(part, -1)))
		row.add_child(m._label(Bonds.BONDS[id]["name"] if id != "" else "none", 150.0, UI.GOLD if id != "" else UI.DIM))
		row.add_child(m._small(">", cycle_bond.bind(part, 1)))
		if id != "":
			var step: int = p.bonds[part].step if p.bonds.has(part) else 1
			row.add_child(m._small("-", _set_step.bind(part, step - 1)))
			row.add_child(m._label("step %d" % step, 64.0))
			row.add_child(m._small("+", _set_step.bind(part, step + 1)))
	var mrow: HBoxContainer = m._row()
	m._button("Fill essence", _fill, mrow)
	m._button("Clear all marks", _clear_marks, mrow)

	m._section("Climb")
	var trow: HBoxContainer = m._row()
	for id in Towers.ORDER:
		var b: Button = m._button(Towers.TOWERS[id]["short"], _dev_tower.bind(id), trow)
		b.disabled = id == m.main.tower and not m.main.choosing_tower
	var frow: HBoxContainer = m._row()
	frow.add_child(m._label("Floor", 70.0))
	frow.add_child(m._small("-", _dev_floor.bind(m.main.floor_num - 1)))
	frow.add_child(m._label("%d" % m.main.floor_num, 40.0, UI.GOLD))
	frow.add_child(m._small("+", _dev_floor.bind(m.main.floor_num + 1)))
	var summit := int(m.main.tower_data().get("summit", 0))
	if summit > 0:
		m._button("Go to %s" % m.main.beast_name(), _dev_floor.bind(summit), frow)

	m._section("Puzzles (every floor of rooms gets this kind)")
	var zrow: GridContainer = m._grid(3, 6)
	var zb: Button = m._button("Usual mix", _dev_puzzle.bind(""), zrow)
	zb.disabled = Catalog.forced == ""
	for kind in Catalog.TYPES:
		var kb: Button = m._button(Catalog.display_name(kind, m.main.tower), _dev_puzzle.bind(kind), zrow)
		kb.disabled = Catalog.forced == kind

	m._section("Practice a beast (full health)")
	var brow: GridContainer = m._grid(3, 6)
	for id in Towers.ORDER:
		if Towers.TOWERS[id].has("beast_kind"):
			m._button(Towers.TOWERS[id]["short"], _dev_beast.bind(id), brow)

	m._section("Spawn a monster")
	var grid: GridContainer = m._grid(4, 6)
	for kind in EnemyScript.TYPES.keys().filter(func(k): return k != "familiar"):
		m._button(kind.capitalize(), _dev_spawn.bind(kind), grid)

	m._section("Mirror images (mirror.gd)")
	var irow: HBoxContainer = m._row()
	m._button("Spawn a mirror image", _dev_spawn.bind(m.main.MirrorScript.THEME), irow)

	m._section("Pocket dimensions (pockets.gd): one on the next floor of rooms")
	var kgrid: GridContainer = m._grid(3, 6)
	for id in m.main.PocketsScript.SCENARIOS:
		var kb: Button = m._button(String(m.main.PocketsScript.SCENARIOS[id]["name"]).trim_prefix("The "), _dev_pocket.bind(String(id)), kgrid)
		kb.disabled = m.main.PocketsScript.force == String(id)

	m._section("Rival climbers (rivals.gd): one beside you")
	var rrow: GridContainer = m._grid(3, 6)
	for k in [["trade", "Trade"], ["duel", "Duel"], ["team", "Team up"], ["rescue", "Wounded"]]:
		m._button(k[1], _dev_rival.bind(k[0]), rrow)
	var rb: Button = m._button("Next floor", _dev_rival_floor, rrow)
	rb.disabled = m.main.RivalsScript.force

	m._section("Gear (give yourself any weapon, armor or piece)")
	var ggrid: GridContainer = m._grid(4, 6)
	var worn: Array = p.carried_gear()
	for id in Weapons.ORDER:
		if id != "fists":
			var gb: Button = m._button(Weapons.WEAPONS[id]["name"], _dev_gear.bind(id), ggrid)
			gb.disabled = id in worn
	for id in Gear.ARMOR_ORDER:
		var ab: Button = m._button(Gear.ARMOR[id]["name"], _dev_gear.bind(id), ggrid)
		ab.disabled = id == p.gear_id("armor")
	for id in Gear.PIECE_ORDER:
		var pb: Button = m._button(Gear.PIECES[id]["name"], _dev_gear.bind(id), ggrid)
		pb.disabled = id in worn and Gear.slot_of(id) != "ring"
	m._button("Take off the pieces", _dev_strip, ggrid)

	m._section("Finds (dropped at your feet) and named pieces")
	var fgrid: GridContainer = m._grid(4, 6)
	for r in ["fine", "rare", "masterwork", "storied"]:
		m._button("A %s find" % Gear.RARITIES[r]["name"], _dev_find.bind(r), fgrid)
	for n in Gear.NAMED_ORDER:
		m._button(Gear.NAMED[n]["name"], _dev_named.bind(n), fgrid)

	m._section("Items (onto your belt)")
	var igrid: GridContainer = m._grid(4, 6)
	for id in Items.ORDER:
		var ib: Button = m._button(Items.ITEMS[id]["name"], _dev_item.bind(id), igrid)
		ib.disabled = p.item_room(id) != ""
	m._button("Empty the belt", _dev_empty_belt, igrid)

	m._section("Secret essences (your path and its flow)")
	var srow: HBoxContainer = m._row()
	var prof = m.main.profile
	srow.add_child(m._label("%s  ·  %d banked  ·  step %d" % [Secret.display(prof.path) if prof.path != "" else "no path", int(prof.flow), prof.flow_step()], 230.0, UI.GOLD if prof.path != "" else UI.DIM))
	for k in Secret.ORDER:
		var pb: Button = m._button(Secret.display(k), _dev_path.bind(k), srow)
		pb.disabled = prof.path == k
	var frow2: HBoxContainer = m._row()
	for fb in [m._button("+25 flow", _dev_flow.bind(25.0), frow2), m._button("+100 flow", _dev_flow.bind(100.0), frow2), m._button("Reset path", _dev_reset_path, frow2)]:
		fb.disabled = prof.path == ""
	m._button("Show the choice", _dev_offer_path, frow2)
	VesselPage.dev_row(m)  # an empty or a full vessel
	_dev_makers()

	SecretPage.dev_section(m)  # the secret bonds: grant one at depth 1 or 2, or clear it
	TechniquePage.dev_section(m)  # the Unbound (technique_page.gd)
	TreeView.dev_section(m)  # the tree's choices (tree_view.gd)

	m._section("Cheats")
	var crow: HBoxContainer = m._row()
	m._button("No dying: %s" % ("on" if m.main.dev_no_death else "off"), _toggle_no_death, crow)
	m._button("Heal", _heal, crow)
	m._button("Clear the room", _clear_room, crow)
	if m.main.trap_view != null:
		m._button("Show traps: %s" % ("on" if m.main.trap_view.show_all else "off"), _toggle_traps, crow)
	var prow: HBoxContainer = m._row()
	m._button("Speed readout: %s" % ("on" if m.main.hud.show_perf else "off"), _toggle_perf, prow)
	if m.toast != "":
		m._text(m.toast, UI.GOLD, true)
	m._footer()


## Dev tools for the Makers (makers.gd), to try them on the phone.
## Starts a try of the new opening's rooms (opening_run.gd) where you are.
func _try_opening() -> void:
	var main = m.main
	if main == null or main.arena == null or main.arena.on:
		return
	var S = load("res://scripts/train/stations.gd")
	var station := String(load("res://scripts/train/travel.gd").home(main.profile))
	var ev: Dictionary = S.basics_event(station, 0)
	ev["opening"] = true
	ev["name"] = "Under the court"
	m.close()
	var why: String = main.arena.start(ev)
	if why != "":
		main.fx_text(main.player.global_position + Vector2(0, -50), why, UI.BAD)


func _dev_makers() -> void:
	var mk = m.main.makers
	if mk == null:
		return
	m._section("The Makers (fragments, interest, meetings)")
	var prof = m.main.profile
	var bits: Array = ["Fragments %d (%d needed)" % [Makers.fragment_count(prof), int(Makers.REVEAL["fragments"])]]
	for mid in Makers.ORDER:
		bits.append("%s %d / %d" % [Makers.MAKERS[mid]["short"], int(mk.interest(mid)), int(mk.threshold(mid))])
	var c: Dictionary = Makers.core(prof)
	if not c.is_empty():
		bits.append("core: " + Makers.SECRET_BONDS[c["bond"]]["Name"])
	m._text("  ·  ".join(bits), UI.DIM)
	var row: GridContainer = m._grid(4, 6)
	m._button("Add a fragment", _dev_fragment, row)
	for mid in Makers.ORDER:
		m._button("+100 %s" % Makers.MAKERS[mid]["short"], _dev_interest.bind(mid), row)
	var row2: GridContainer = m._grid(4, 6)
	m._button("Meet a Maker now", _dev_meet, row2)
	m._button("A glimpse now", _dev_glimpse, row2)
	m._button("A fragment on this floor", _dev_place_fragment, row2)
	m._button("Clear the Makers", _dev_clear_makers, row2)


func _dev_fragment() -> void:
	var mid: String = m.main.makers.dev_fragment()
	m._say("A fragment of %s (%d found)" % [Makers.MAKERS[mid]["name"], Makers.fragment_count(m.main.profile)])


func _dev_interest(mid: String) -> void:
	m.main.makers.dev_interest(mid, 100.0)
	m._say("%s: interest %d" % [Makers.MAKERS[mid]["Name"], int(m.main.makers.interest(mid))])


func _dev_meet() -> void:
	if m.main.makers.dev_meet() == "":
		m._say("No Maker to meet")
		return
	m.close()  # (it shows itself once the menu has closed)


func _dev_glimpse() -> void:
	m.main.makers.start_glimpse(m.main.makers.dev_choice(), Makers.GLIMPSE["kinds"][randi() % Makers.GLIMPSE["kinds"].size()])
	m.close()


func _dev_place_fragment() -> void:
	var mk = m.main.makers
	mk.setup_floor(true)
	if mk.fragment.is_empty():
		m._say("No secret room or vault on this floor")
	else:
		m._say("A fragment waits in this floor's %s" % ("secret room" if mk.fragment["src"] == "secret" else "vault"))


func _dev_clear_makers() -> void:
	m.main.makers.dev_clear()
	m._say("The Makers forget you")


func cycle_bond(part: String, by: int) -> void:
	var ids: Array = [""]
	ids.append_array(Bonds.BONDS.keys())
	var cur: String = m.main.profile.bonds.get(part, {}).get("id", "")
	var i := (ids.find(cur) + by + ids.size()) % ids.size()
	m.main.dev.dev_set_mark(part, ids[i], 1)
	m.open("dev")


func _set_step(part: String, step: int) -> void:
	var id: String = m.main.profile.bonds.get(part, {}).get("id", "")
	if id != "":
		m.main.dev.dev_set_mark(part, id, clampi(step, 1, 5))
	m.open("dev")


func _fill() -> void:
	for b in m.main.player.bonds.values():
		b.essence = b.capacity()
		b.burned = false
		b.paralyzed = false
	m._say("Every mark is full")


func _clear_marks() -> void:
	for part in Bonds.PARTS:
		m.main.dev.dev_set_mark(part, "", 1)
	m._say("Marks cleared")


func _dev_tower(id: String) -> void:
	m.main.dev.dev_tower(id)
	m._say("Now in %s" % Towers.TOWERS[id]["name"])


func _dev_floor(n: int) -> void:
	m.main.dev.dev_floor(maxi(n, 1))
	m._say("Floor %d" % m.main.floor_num)


func _dev_beast(id: String) -> void:
	m.main.dev.dev_beast(id)
	m.close()  # straight into the fight


func _dev_puzzle(kind: String) -> void:
	m.main.dev.dev_puzzle(kind)
	m._say("Puzzles: %s (floor %d)" % [kind.capitalize() if kind != "" else "the usual mix", m.main.floor_num])


func _dev_spawn(kind: String) -> void:
	m.main.dev.dev_spawn(kind)
	m._say("Spawned: %s" % kind.capitalize())


## A rival climber beside you, wanting `kind` (rivals.gd MEETINGS).
func _dev_rival(kind: String) -> void:
	var p = m.main.player
	if p == null or m.main.rivals == null:
		return
	var at: Vector2 = m.main.grid.walkable_point(p.global_position, p.global_position + Vector2(90, 0), 20.0)
	var enc: Dictionary = m.main.rivals.add(at, -1, kind)
	m._say("%s waits beside you" % enc["rival"]["name"])


func _dev_rival_floor() -> void:
	m.main.RivalsScript.force = true
	m._say("The next floor of rooms will hold another climber")


func _dev_pocket(id: String) -> void:
	m.main.PocketsScript.force = id
	m._say("The next floor of rooms will hold %s" % String(m.main.PocketsScript.SCENARIOS[id]["name"]))


func _dev_gear(id: String) -> void:
	m.main.dev.dev_give_gear(id)
	m._say("Now carrying: %s" % Gear.display(id))


func _dev_find(r: String) -> void:
	var g: Dictionary = m.main.loot.find_gear("", 0, r)
	m.main.loot.drop_gear(m.main.player.global_position + Vector2(0, 30), g, true)
	m._say("At your feet: %s" % Gear.display(g))


func _dev_named(n: String) -> void:
	var g: Dictionary = Gear.make_named(n)
	m.main.loot.drop_gear(m.main.player.global_position + Vector2(0, 30), g, true)
	m._say("At your feet: %s" % Gear.display(g))


func _dev_item(id: String) -> void:
	m.main.player.add_item(id)
	m._say("On your belt: %s (%d)" % [Items.ITEMS[id]["name"], m.main.player.item_count(id)])


func _dev_empty_belt() -> void:
	m.main.player.items = {}
	m.main.player.item_sel = ""
	m._say("Your belt is empty")


func _dev_strip() -> void:
	for slot in Gear.PIECE_SLOTS:
		m.main.dev.dev_give_gear("-" + slot)
	m._say("Took off every piece but the weapons and the chest piece")


func _toggle_no_death() -> void:
	m.main.dev_no_death = not m.main.dev_no_death
	m.open("dev")


## The dev readout: frame rate, frame time, draw calls, nodes, monsters, traps and lights.
func _toggle_perf() -> void:
	m.main.hud.show_perf = not m.main.hud.show_perf
	Engine.set_meta("sixfold_perf", m.main.hud.show_perf)  # (kept across a restart)
	m.open("dev")


func _toggle_traps() -> void:
	m.main.trap_view.show_all = not m.main.trap_view.show_all
	m.open("dev")


func _dev_path(kind: String) -> void:
	m.main.secrets.dev_set_path(kind)
	m._say("Path: %s" % Secret.display(kind))


func _dev_flow(amount: float) -> void:
	m.main.secrets.dev_add_flow(amount)
	m._say("Flow %d (step %d)" % [int(m.main.profile.flow), m.main.profile.flow_step()])


func _dev_reset_path() -> void:
	m.main.secrets.reset_path()
	m._say("Path reset")


func _dev_offer_path() -> void:
	m.main.secrets.reset_path()
	m.close()
	m.main.secrets.offer_path()


func _heal() -> void:
	var p = m.main.player
	p.hp = p.max_hp
	p.rest_fatigue()
	p.sta = p.max_sta
	if p.dead:
		p.dead = false
		p.set_physics_process(true)
	m._say("Healed")


func _clear_room() -> void:
	for e in m.main.enemies():
		e.submerged = false
		e.take_hit(99999.0, Vector2.ZERO, 0.0)
	m._say("Room cleared")
