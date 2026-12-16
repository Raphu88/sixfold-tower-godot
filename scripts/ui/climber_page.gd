extends RefCounted
## The climber screen (menu.gd's "climber" page), drawn as a book
## (book.gd): a ribbon for each tab. Abilities (abilities.gd), the Tree
## (tree_view.gd), Marks (the body with its marks and a card for each part;
## the Body tab of the Unbound's Nodes), Essence, Record and Deeds
## (deeds_page.gd); the Unbound's Techniques (technique_tab.gd) and a secret
## bond's Core tab (secret_page.gd). The tab is remembered between sessions
## (menu.gd climber_tab, settings "climber_tab").

const Bonds := preload("res://scripts/growth/bonds.gd")
const Synergies := preload("res://scripts/growth/synergies.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Gear := preload("res://scripts/items/gear.gd")
const SecretPage := preload("res://scripts/ui/secret_page.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Appearance := preload("res://scripts/draw/appearance.gd")
const Makers := preload("res://scripts/story/makers.gd")
const Unbound := preload("res://scripts/growth/unbound.gd")
const Strain := preload("res://scripts/growth/strain.gd")  # (the one strain ladder: a mark's strain in words, on its card)
const TechniquePage := preload("res://scripts/ui/technique_page.gd")
const TechTab := preload("res://scripts/ui/technique_tab.gd")  # (the Unbound's Techniques tab on the climber screen)
const BodyMove := preload("res://scripts/growth/body_move.gd")  # (the Unbound: moving essence on the Body tab)
const Abilities := preload("res://scripts/ui/abilities.gd")
const Book := preload("res://scripts/ui/book.gd")
const PourPage := preload("res://scripts/ui/pour_page.gd")
const TreeView := preload("res://scripts/ui/tree_view.gd")
const Slot := preload("res://scripts/ui/slot.gd")  # (an inventory slot, drawn in code)
const BodyView := preload("res://scripts/ui/body_view.gd")  # (the climber drawn with their marks)
const Core := preload("res://scripts/growth/core.gd")
const Renown := preload("res://scripts/train/renown.gd")
const SwornScript := preload("res://scripts/story/sworn.gd")

var m  # the menu (menu.gd)

# Peeking at the Abilities page: Tab (or the phone's Climber button) opens
# the climber screen as before; held a moment longer it shows the Abilities
# tab, and letting go returns to the game. (A controller's View is the
# climber screen on a short press and restart on a long one, so it doesn't
# peek.)
## How long Tab or the Climber button is held before it peeks.
const PEEK_MS := 400
var _peek_at := -1  # when the press that opened the climber screen began (msec), or -1
var _peek_down := ""  # what's held: the key (Tab) or the finger on the Climber button (a menu_input.gd down id)
var peeking := false  # held: showing Abilities until it's let go
var _peek_prev := ""  # the tab to go back to after a peek


func _init(menu) -> void:
	m = menu


## The character sheet: marks on the body and each bond's growth, the essence
## settled in you (your attributes), and your record and heirlooms.
func build() -> void:
	var prof = m.main.profile
	var who: String = prof.appearance.get("name", "")
	m._header(who if who != "" else "Climber", climber_line(), Book.TEXT["name"])
	var tabs := tabs()
	if m.climber_tab == "abilities" and not tabs.any(func(t): return t[0] == m.climber_tab):
		m.climber_tab = abilities_tab()  # (an Unbound: their Techniques tab holds what Abilities would)
	Book.ribbons(m, tabs, m.climber_tab if tabs.any(func(t): return t[0] == m.climber_tab) else "marks", set_tab)  # (the book's sections)
	m._gap(0 if m.compact() else 2)
	match m.climber_tab if tabs.any(func(t): return t[0] == m.climber_tab) else "marks":
		"abilities":
			Abilities.build(m)
		"tree":
			TreeView.build(m)
		"core":
			SecretPage.build(m)
		"techniques":
			TechTab.build(m)  # (the Unbound's techniques: technique_tab.gd)
		"essence":
			_essence(prof)
		"record":
			_record(prof)
		"deeds":
			load("res://scripts/ui/deeds_page.gd").build(m)  # (the deeds and the Summit Blades: deeds_page.gd)
		_:
			_marks(prof)
	m._footer()


## The climber screen's tabs: the Unbound have their own (UNBOUND_TABS:
## Body, Techniques, Essence, then the Tree, Record and Deeds); a secret
## bond adds its Core tab (secret_page.gd).
func tabs() -> Array:
	var tabs: Array = m.CLIMBER_TABS.duplicate(true)
	if m.main != null and m.main.profile != null and Unbound.is_on(m.main.profile):
		tabs = m.UNBOUND_TABS.duplicate(true)
	if m.main != null and m.main.profile != null and m.main.SecretBonds.has_bond(m.main.profile):
		tabs.append(SecretPage.TAB)
	return tabs


## The tab "Abilities" opens: Abilities, or for the Unbound their Techniques.
func abilities_tab() -> String:
	if m.main != null and m.main.profile != null and Unbound.is_on(m.main.profile):
		return TechTab.TAB_ID
	return "abilities"


func set_tab(id: String) -> void:
	if id == "abilities":
		id = abilities_tab()
	var ids: Array = tabs().map(func(t): return t[0])
	var dir := signi(ids.find(id) - ids.find(m.climber_tab))
	m.climber_tab = id
	if m.settings["climber_tab"] != id:
		m.settings["climber_tab"] = id  # remembered for next time
		m.save_settings()
	m.open("climber", m.opened_direct)
	if dir != 0 and m.page == "climber":
		Book.turn(m, dir)  # (the page turns)


func climber_line() -> String:
	var prof = m.main.profile
	var worn: String = Renown.worn_title(prof)  # (the title worn: renown.gd)
	var lead := worn + "  ·  " if worn != "" else ""
	if Unbound.is_on(prof):
		return lead + TechniquePage.climber_line(prof)  # (the Unbound: their stage)
	var marks: int = prof.bonds.size()
	var line := "%d of 6 marks  ·  %d %s  ·  best floor %d" % [marks, prof.climbs, "climb" if prof.climbs == 1 else "climbs", prof.best_floor]
	var wound: String = m.main.proving.wound_text() if m.main.proving != null else ""  # (the Proving's lingering wound)
	return lead + line + ("  ·  " + wound if wound != "" else "")


## The body parts in the order the cards show them: marked ones first (top
## to bottom, as on the body), then the rest.
func mark_order() -> Array:
	var prof = m.main.profile
	var order: Array = BodyView.ORDER.filter(func(pt): return prof.bonds.has(pt))
	order.append_array(BodyView.ORDER.filter(func(pt): return not prof.bonds.has(pt)))
	return order


## Marks: the climber with its marks glowing, and a card for each body part
## (press one for its page). For an Unbound it's the Body tab: a card for
## each of their six Nodes (asleep, or awake with its size, level and what
## it holds; press one to choose it), what the chosen Node's levels bring,
## the attributes the Nodes give, then moving essence (body_move.gd).
func _marks(prof) -> void:
	var small: bool = m.compact()
	if Unbound.is_on(prof):
		var told: String = m.main.tip_now("unbound_body")  # (the first time: what the Body tab does)
		if told == "" and Unbound.PARTS.any(func(pt): return not Unbound.awake(prof, pt)):
			told = m.main.tip_now("node_asleep")  # (the first time a sleeping Node shows: it sleeps, no numbers)
		if told != "":
			m.box.add_child(Entity.says(told, 30.0 if small else 38.0))
	TreeView.repick_panel(m)  # (a step-3 choice made before the Transformations: chosen again, once, for free)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	m.box.add_child(row)
	# The figure, and Appearance under it (appearance_page.gd).
	var fig := VBoxContainer.new()
	fig.add_theme_constant_override("separation", 4)
	row.add_child(fig)
	var view := BodyView.new()
	view.main = m.main
	view.custom_minimum_size = Vector2(292, 0) if small else Vector2(310, 0)
	fig.add_child(view)
	var look_b: Button = m._button(Appearance.TEXT["button"], m.look_page.open.bind("climber"), fig)
	look_b.custom_minimum_size.y = 40.0
	look_b.set_meta("appearance", true)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	row.add_child(grid)
	if Unbound.is_on(prof):
		TechniquePage.climber(m, grid)  # (the Unbound: each part's raw density, level and gift)
	for part in (mark_order() if not Unbound.is_on(prof) else []):
		var card := MarkCard.new()
		card.main = m.main
		card.part = part
		card.set_meta("part", part)
		if prof.bonds.has(part):
			card.set_meta("help", "mark_depth")  # (its bar: how deep its pool feels, mark_use.gd)
		# (wide enough for its words: on a narrow screen the cards go under
		# the figure, one to a row if they must: reflow.gd)
		card.custom_minimum_size = Vector2(196.0 if small else 230.0, 76.0 if small else 104.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(m.mark_page.open.bind(part))
		grid.add_child(card)
	view.custom_minimum_size.y = (76.0 if small else 104.0) * 3.0 + 16.0 - 44.0
	var core_line: String = Makers.core_text(prof)
	if core_line != "":
		m._text(core_line, Makers.core_color(prof).lightened(0.2), true)  # (a secret bond: makers.gd)
		_sworn_line(prof, small)  # (its Sworn: whose, and the errand it sent: sworn.gd)
	if not Unbound.is_on(prof):
		_synergies(small)
		_facets(small)
		load("res://scripts/growth/mark_seal.gd").build(m)  # (a faint first mark's seal: broken on the train, it makes you Unbound)
	else:
		TechniquePage.node_levels(m, BodyMove.picked(m))  # (the chosen Node: what its levels bring)
		load("res://scripts/growth/node_seal.gd").build(m, BodyMove.picked(m))  # (on the train: seal or open the chosen Node)
		TechniquePage.attributes(m)  # (Agility, Strength...: from the Nodes' sizes)
		BodyMove.build(m)  # (moving essence from one Node to another: body_move.gd)
	if small:
		return
	if Unbound.is_on(prof):
		m._note(TechniquePage.TEXT["climber_note"])
	elif prof.bonds.is_empty():
		m._note("Your first climb starts with no mark. Reach floor 3 and the tower's guardian takes notice: the body part you used most takes your first mark.")
	else:
		m._note("Bonds grow across climbs from the essence you bank at each stair, up to step 12. Choose a mark to see every spell, what each step brings, and its body and passive effects.")


## One of the Sworn (sworn.gd): a flat button naming the Maker, with the
## errand it sent under it (hover/hold help "sworn"; pressing it asks the
## Entity how the Sworn work). The Entity's first word on it, once.
func _sworn_line(prof, small: bool) -> void:
	var title: String = SwornScript.title(prof)
	if title == "":
		return
	var b: Button = m._button(title, m.talk_page.open.bind("how_sworn"), m.box)
	b.flat = true
	b.add_theme_color_override("font_color", Makers.core_color(prof))
	b.set_meta("help", "sworn")
	if not small:
		m._note(SwornScript.errand_line(prof))
	if m.main != null:
		m.main.tip("sworn")


## The synergies the climber holds (synergies.gd): the traits their marks
## lend each other, and the named synergies (two marks that answer each
## other). On a phone, one line.
func _synergies(small: bool) -> void:
	var held: Array = Synergies.held(m.main.player)
	var lent: Array = Synergies.lent_pairs(m.main.player)
	if held.is_empty() and lent.is_empty():
		if not m.main.profile.bonds.is_empty() and not small:
			m._note(Synergies.TEXT["none"])
		return
	if small:
		var names: Array = held.map(func(id): return String(Synergies.SYNERGIES[id]["name"]))
		for pr in lent:
			var tn := String(Synergies.TRAITS[pr[1]]["name"])
			if not tn in names:
				names.append(tn)
		var col: Color = Synergies.SYNERGIES[held[0]]["color"] if not held.is_empty() else Color(Bonds.BONDS[lent[0][1]]["color"])
		var l: Label = m._label(Synergies.TEXT["held"] % ", ".join(names), 0.0, col)
		l.set_meta("synergies", held)
		l.set_meta("lent", lent)
		m.box.add_child(l)
		return
	m._section(Synergies.TEXT["section"])
	var g: GridContainer = m._grid(2, 12, 2)
	g.set_meta("synergies", held)
	for id in held:
		var pd: Dictionary = Synergies.SYNERGIES[id]
		var name_l := UI.style_label(m._label(String(pd["name"]), 150.0, pd["color"]), "display", 17, pd["color"])
		name_l.set_meta("synergy", id)
		g.add_child(name_l)
		g.add_child(m._label("%s  ·  %s" % [Synergies.pair_text(id), String(pd["says"])], 0.0, UI.DIM))
	if lent.is_empty():
		return
	var lg: GridContainer = m._grid(2, 12, 2)
	lg.set_meta("lent", lent)
	for pr in lent:
		var t: Dictionary = Synergies.TRAITS[pr[1]]
		var tc := Color(Bonds.BONDS[pr[1]]["color"])
		lg.add_child(UI.style_label(m._label(String(t["name"]), 150.0, tc), "display", 15, tc))
		var line: Label = m._label(Synergies.lent_text(pr[0], pr[1]), 0.0, UI.DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lg.add_child(line)


## Essence: density by type (each is an attribute with a small bonus), where
## it has settled in the body, and what you carry unbanked this climb. The
## Unbound's shows no density (their Nodes' sizes are on the Body tab): their
## aura, their core essence and their crystals.
func _essence(prof) -> void:
	if Unbound.is_on(prof):
		_unbound_essence(prof)
		return
	var view := EssenceView.new()
	view.main = m.main
	view.custom_minimum_size = Vector2(0, EssenceView.height(m.compact()))
	m.box.add_child(view)
	# Your path's flow (secret.gd), in your shadow: only a faint sign before
	# its first step.
	if prof.path != "":
		var fv := FlowView.new()
		fv.main = m.main
		fv.custom_minimum_size = Vector2(0, FlowView.height(prof.flow_step(), m.compact()))
		m.box.add_child(fv)
	var pour: Button = m._button(PourPage.Flow.TEXT["open"], m.pour_page.open.bind(""))
	pour.set_meta("help", "pour:open")
	# (keep_text lets words shrink, which drops the button's own minimum width:
	# give it room for its words, or a centred button would close to nothing)
	var pf: Font = pour.get_theme_font("font")
	var pw: float = pf.get_string_size(pour.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pour.get_theme_font_size("font_size")).x if pf != null else 180.0
	pour.custom_minimum_size = Vector2(pw + 40.0, 38)
	pour.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.keep_text(pour)
	if not m.compact():
		m._note("Your body's share of the essence you bank at a stair settles in you as density, in the body parts that earned it. Each type gives a small passive bonus that grows ever slower, up to %d%%." % int(round(prof.ATTRIBUTE_CAP * 100.0)))


## The Unbound's Essence tab: the aura (FlowView), the core essence in
## their body, their crystals by kind (and Crystals and tinctures, to eat or
## drink them), and what they carry unbanked this climb (boosts spend it).
func _unbound_essence(prof) -> void:
	var small: bool = m.compact()
	var told: String = m.main.tip_now("unbound_essence")  # (the first time: what this tab holds now)
	if told != "":
		m.box.add_child(Entity.says(told, 30.0 if small else 38.0))
	m._section(m.UNBOUND_ESSENCE["aura"])
	if prof.path != "":
		var fv := FlowView.new()
		fv.main = m.main
		fv.custom_minimum_size = Vector2(0, FlowView.height(prof.flow_step(), small))
		m.box.add_child(fv)
	else:
		m._note(m.UNBOUND_ESSENCE["no_path"])
	m._section(m.UNBOUND_ESSENCE["core"])
	var cl: Label = m._small_label(m.UNBOUND_ESSENCE["no_core"] if prof.path == "" else Core.TEXT["total"] % [int(round(Core.total(prof))), int(round(Core.capacity(prof)))], UI.DIM)
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.custom_minimum_size.x = 280.0
	cl.set_meta("core_line", true)
	m.box.add_child(cl)
	if prof.path != "" and not small:
		m._note(m.UNBOUND_ESSENCE["core_note"] % Secret.display(prof.path))
	m._section(m.UNBOUND_ESSENCE["crystals"])
	var g: GridContainer = m._grid(3 if small else 6, 6)
	g.set_meta("crystals", true)
	for kind in ["air", "blade", "stone", "iron", "fire", "water"]:
		var n: int = int(prof.crystal_total(kind))
		var l: Label = m._small_label(m.UNBOUND_ESSENCE["crystal"] % [n, Essence.display(kind)], Essence.color(kind).lightened(0.25) if n > 0 else UI.FAINT)
		l.set_meta("crystal", kind)
		g.add_child(l)
	var pour: Button = m._button(PourPage.Flow.TEXT["open"], m.pour_page.open.bind(""))
	pour.set_meta("help", "pour:open")
	pour.custom_minimum_size = Vector2(240, 38)
	pour.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.keep_text(pour)
	var bits: Array = []
	for kind in m.main.run_essence:
		if float(m.main.run_essence[kind]) >= 1.0:
			bits.append("%d %s" % [int(m.main.run_essence[kind]), Essence.display(kind)])
	m._section(m.UNBOUND_ESSENCE["unbanked"])
	var ul: Label = m._small_label(", ".join(bits) if not bits.is_empty() else m.UNBOUND_ESSENCE["unbanked_none"], UI.DIM)
	ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ul.custom_minimum_size.x = 280.0
	ul.set_meta("unbanked", true)
	m.box.add_child(ul)
	if not small:
		m._note(m.UNBOUND_ESSENCE["note"])


## The record's "Kind of climb": the first climb, an Unbound's, or a marked climber's.
static func climb_kind_text(first: bool, unbound: bool, marks: int) -> String:
	if first:
		return "the first climb, before the Regard"
	if unbound:
		return "an Unbound's climb, with your Nodes"
	return "a climb with your mark" if marks == 1 else "a climb with your marks"


## Record: the climb you're on and your record on the left, your heirlooms
## on the right.
func _record(prof) -> void:
	m._entity_says("record", Entity.TEXT["record_title"].to_upper())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	m.box.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	m._section("This climb", left)
	var g := _grid_in(left)
	var t: Dictionary = m.main.tower_data()
	m._pair(g, "Tower", t["name"], Essence.color(t["essence"]))
	m._pair(g, "Floor", "%d" % m.main.floor_num)
	m._pair(g, "Essence", "%s" % Essence.display(t["essence"]), Essence.color(t["essence"]))
	m._pair(g, "Kind of climb", climb_kind_text(m.main.first_climb, Unbound.is_on(prof), prof.bonds.size()))
	m._section("Your record", left)
	var r := _grid_in(left)
	if m.compact():
		r.columns = 4  # (a phone: two to a row, so the tab fits)
	m._pair(r, "Climbs", "%d" % prof.climbs)
	m._pair(r, "Best floor", "%d" % prof.best_floor)
	m._pair(r, "Marks", "%d of 6" % prof.bonds.size())
	if not prof.pacts.is_empty():
		m._pair(r, "Kin", "%d bound" % prof.pacts.size())
	_record_counts(prof, r, left)
	m._section("Heirlooms", right)
	# Only the slots holding one (there are eleven), two to a row.
	var hg := GridContainer.new()
	hg.columns = 2
	hg.add_theme_constant_override("h_separation", 16)
	hg.add_theme_constant_override("v_separation", 4)
	right.add_child(hg)
	var kept_n := 0
	for hs in Gear.HEIRLOOM_SLOTS:
		for hg_rec in Gear.heirloom_pieces(prof.heirlooms, hs["id"]):
			kept_n += 1
			var hr := HBoxContainer.new()
			hr.add_theme_constant_override("separation", 8)
			hg.add_child(hr)
			var icon := Slot.SlotIcon.new()
			icon.kind = "gear"
			icon.id = Gear.base_id(hg_rec)
			icon.rec = hg_rec
			icon.tint = Gear.color(hg_rec)
			icon.custom_minimum_size = Vector2(32, 32)
			hr.add_child(icon)
			var names := VBoxContainer.new()
			names.add_theme_constant_override("separation", -2)
			names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hr.add_child(names)
			names.add_child(m._small_label(hs["name"], UI.DIM))
			names.add_child(m._label(Gear.display(hg_rec), 0.0, Gear.color(hg_rec).lightened(0.1)))
	if kept_n == 0:
		right.add_child(m._label("none yet", 0.0, UI.FAINT))
	_record_towers(prof, right)
	var note := Label.new()
	note.text = "Survive a climb and you keep one piece you wore as an heirloom (or both your rings); every climb begins with them. The Inventory's Heirlooms view shows every slot."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 200.0
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", UI.FAINT)
	right.add_child(note)


## The facets on each mark (facets.gd), under the marks: each mark's
## facets with their type, kept or this climb, and their use since its last
## step; then which it would keep at its next step.
func _facets(small: bool) -> void:
	var F = m.main.facets
	var prof = m.main.profile
	if F == null or prof.bonds.is_empty() or Unbound.is_on(prof):
		return
	m._section(String(F.TEXT["section"]))
	var shown := 0
	var g: GridContainer = m._grid(2, 12, 2)
	g.set_meta("facets", true)
	for part in mark_order():
		if not prof.bonds.has(part):
			continue
		var sh: Dictionary = F.sheet(part)
		var col := Color(Bonds.BONDS[prof.bonds[part]["id"]]["color"])
		var rows: Array = sh["rows"]
		var would := String(sh["would"])
		if rows.is_empty() and would == "":
			continue
		shown += 1
		g.add_child(UI.style_label(m._label(String(Bonds.BONDS[prof.bonds[part]["id"]]["name"]), 0.0 if small else 150.0, col), "display", 15, col))
		var bits: Array = []
		for r in rows:
			bits.append("%s (%s, %s): %s" % [r["name"], r["type"], F.TEXT["kept_tag"] if r["kept"] else F.TEXT["this_climb"], F.TEXT["used"] % int(round(float(r["use"])))])
		var mname := String(Bonds.BONDS[prof.bonds[part]["id"]]["name"])
		bits.append(F.TEXT["would_keep"] % [mname, F.name_of(would)] if would != "" else F.TEXT["keeps_nothing"] % mname)
		var line: Label = m._label("  ·  ".join(bits), 0.0, UI.DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.set_meta("facet_part", part)
		g.add_child(line)
	if shown == 0:
		g.queue_free()
		m._note(String(F.TEXT["none"]))


## The record's counters (profile.gd record), under "Your record".
func _record_counts(prof, grid: GridContainer, _parent: Node) -> void:
	m._pair(grid, "Floors climbed", "%d" % prof.count("floors"))
	m._pair(grid, "Monsters slain", "%d" % prof.count("slain"))
	m._pair(grid, "Beasts slain", "%d" % prof.count("beasts"))
	m._pair(grid, "Falls", "%d" % prof.count("deaths"))
	m._pair(grid, "Puzzles solved", "%d" % prof.count("puzzles"))
	m._pair(grid, "Essence banked", "%d" % prof.count("essence"))
	m._pair(grid, "Heirlooms kept", "%d" % prof.count("heirlooms"))
	if prof.count("falls") > 0:
		m._pair(grid, "Fell through chasms", "%d" % prof.count("falls"))
	if prof.former > 0:
		m._pair(grid, "Climbers before you", "%d" % prof.former, Entity.GLOW)


## Best floor and beasts slain in each tower.
func _record_towers(prof, parent: Node) -> void:
	m._section("By tower", parent)
	var g := _grid_in(parent)
	var best: Dictionary = prof.record.get("best", {})
	var by: Dictionary = prof.record.get("beasts_by", {})
	for id in Towers.ORDER:
		var t: Dictionary = Towers.TOWERS[id]
		var b := int(best.get(id, 0))
		var text := "not climbed" if b == 0 else "best floor %d" % b
		if int(by.get(id, 0)) > 0:
			text += "  ·  beast slain" + (" x%d" % int(by[id]) if int(by[id]) > 1 else "")
		m._pair(g, t["short"], text, Essence.color(t["essence"]) if b > 0 else UI.FAINT)


func _grid_in(parent: Node) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 2)
	parent.add_child(g)
	return g


## The climber screen on the Unbound's Techniques tab (technique_tab.gd).
func open_techniques() -> void:
	set_tab(TechTab.TAB_ID)


func arm_peek() -> void:
	_peek_at = -1
	peeking = false
	if m.main == null or m.main.pad_active:
		return
	# (What opened it is still down: the menu notes presses itself, menu_input.gd track,
	# since opening a page lets go of the game's actions.)
	_peek_down = ""
	if m.main.touch_active and m.main.touch != null:
		# The finger that pressed the Climber button (still down, or it was a tap).
		var cb: Dictionary = {}
		for b in m.main.touch.buttons:
			if b["id"] == "climber":
				cb = b
		for id in m.menu_input.down.keys():
			var w: Array = m.menu_input.down[id]
			if w.size() > 1 and w[0] == "touch" and not cb.is_empty() and w[1].distance_to(cb["c"]) <= float(cb["r"]) + 16.0:
				_peek_down = id
	else:
		for ev in InputMap.action_get_events("climber"):
			if ev is InputEventKey:
				var code: int = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
				if m.menu_input.down.has("k%d" % code):
					_peek_down = "k%d" % code
	if _peek_down == "":
		return
	_peek_at = Time.get_ticks_msec()


func _peek_held() -> bool:
	return m.menu_input.down.has(_peek_down)


func update_peek() -> void:
	if _peek_at < 0:
		return
	if m.page != "climber":
		_peek_at = -1
		peeking = false
		return
	if not _peek_held():
		_peek_at = -1
		if peeking:
			peeking = false
			if _peek_prev != "":
				m.climber_tab = _peek_prev
			m.close()  # (let go: back to the game)
		return
	if not peeking and Time.get_ticks_msec() - _peek_at >= PEEK_MS:
		peeking = true
		_peek_prev = m.climber_tab
		if m.climber_tab != m.climber_page.abilities_tab():
			m._quiet = true
			m.open("abilities", true)
			m._quiet = false


## One body part on the climber screen, as a button: its mark's medallion
## (filling toward the next step), bond, step and growth. Press it for the
## mark's page. Unmarked parts show what's forming there.
class MarkCard extends Button:
	const Bonds := preload("res://scripts/growth/bonds.gd")
	const Charms := preload("res://scripts/items/charms.gd")
	const ProfileScript := preload("res://scripts/core/profile.gd")
	const MarkUse := preload("res://scripts/growth/mark_use.gd")
	const UI := preload("res://scripts/ui/ui.gd")
	var main
	var part := ""

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		var info: Dictionary = main.profile.bonds.get(part, {})
		var col: Color = Bonds.BONDS[info["id"]]["color"] if not info.is_empty() else Color(0, 0, 0, 0)
		var normal := UI.card(Color(col, 0.8) if not info.is_empty() else Color(0, 0, 0, 0))
		if info.is_empty():
			normal.top = Color(0.09, 0.08, 0.115, 0.92)
			normal.bottom = Color(0.07, 0.062, 0.09, 0.92)
		var hover := UI.card(UI.GOLD)
		hover.top = Color(0.16, 0.14, 0.2, 0.98)
		add_theme_stylebox_override("normal", normal)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", hover)
		add_theme_stylebox_override("focus", UI.focus_box())

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var info: Dictionary = prof.bonds.get(part, {})
		var h := size.y
		var r := clampf(h * 0.27, 16.0, 26.0)
		var mc := Vector2(14.0 + r, h * 0.5 - 2.0)
		var x := mc.x + r + 12.0
		var w := size.x - x - 22.0
		var tall := h >= 90.0
		var y := h * 0.5 - (34.0 if tall else 26.0)
		UI.draw_text(self, font, Vector2(size.x - 16.0, h * 0.5 + 5.0), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.FAINT)
		var name: String = Bonds.PART_NAMES[part]
		if info.is_empty():
			var lead := ""
			if main.player != null and prof.bonds.size() < 6:
				lead = main.intake.leading_part()
			var b := UI.Draw.Batch.new()
			UI.socket_into(b, mc, r * 0.78, main.intake.soak_fraction(part) if lead == part else 0.0)
			b.flush(self)
			UI.draw_label(self, Vector2(x, h * 0.5 - 4.0), name, 19, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, w)
			# How much it has soaked up (on the first climb, against the part
			# you've used most); the leader is where the next mark forms.
			var soak: float = main.intake.soak_fraction(part)
			if main.first_climb:
				soak = main.intake.part_soak(part) / maxf(main.intake.part_soak(lead) if lead != "" else 0.0, 1.0)
			var bar_y := h * 0.5 + 20.0
			if lead == part:
				var forming := "your mark is forming" if main.first_climb else "your next mark is forming"
				UI.draw_text_fit(self, font, Vector2(x, h * 0.5 + 13.0), forming, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.GOLD)
				var bid: String = main.intake.predicted_bond()
				if bid != "" and tall:
					var bi: Dictionary = Bonds.BONDS[bid]
					UI.draw_text_fit(self, font, Vector2(x, h * 0.5 + 28.0), "would be %s" % bi["name"], HORIZONTAL_ALIGNMENT_LEFT, w, 13, bi["color"])
					bar_y = h * 0.5 + 34.0
			else:
				UI.draw_text_fit(self, font, Vector2(x, h * 0.5 + 13.0), "unmarked", HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.FAINT)
			if main.player != null:
				UI.draw_bar(self, Rect2(Vector2(x, bar_y), Vector2(w, 6)), soak, UI.GOLD if lead == part else Color(0.6, 0.57, 0.66))
			return
		var data: Dictionary = Bonds.BONDS[info["id"]]
		var col: Color = data["color"]
		var xp := float(info["xp"])
		var step := ProfileScript.step_for_xp(xp)
		var faint: bool = info.get("faint", false)
		var k := 1.0
		var grow := "highest step"
		if MarkUse.dark(main.profile, part):
			k = 0.0
			grow = "burned out: " + MarkUse.dark_words(main.profile, part)
		elif faint:
			k = 1.0 - clampf(float(info.get("debt", 0.0)) / ProfileScript.FAINT_DEBT, 0.0, 1.0)
			grow = "faint: it must take in more before it grows"
		elif step < ProfileScript.STEP_XP.size():
			k = MarkUse.step_fraction(ProfileScript.STEP_XP, xp)  # (how deep its pool feels: never numbers)
			grow = MarkUse.depth_words(main.profile, part)
		var read: String = Charms.read_words(main, part, true)
		if read != "":
			grow = read  # (a worn mark reader, the Well-Glass: how near its next step, as a share; the mark's page says it in words)
		elif Charms.assay_depth(main, part) != "" and not MarkUse.dark(main.profile, part):
			grow = Charms.assay_depth(main, part)  # (the Assayer's Scales: its depth and use, exactly)
		UI.draw_medallion(self, mc, r, col, data["affinity"], k, step, 0.0, faint)
		UI.draw_label(self, Vector2(x, y + 17.0), data["name"], 20, col.lightened(0.12), HORIZONTAL_ALIGNMENT_LEFT, w)
		var sub := "%s  ·  %s  ·  %s" % [name, "faint" if faint else "step %d" % step, Bonds.passive_at(String(info["id"]), step)["name"]]  # (its passive and rank)
		UI.draw_text_fit(self, font, Vector2(x, y + 31.0), sub, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.DIM)
		UI.draw_bar(self, Rect2(Vector2(x, y + 38.0), Vector2(w, 6.0)), k, col)
		# Its strain, the one ladder's words in its step's colour (strain.gd),
		# in place of the spells' line (on a phone, of its growth) while it has any.
		var strained: String = Strain.words_now(main, part, false) if not MarkUse.dark(main.profile, part) else ""
		if strained != "" and not tall:
			grow = strained
		UI.draw_text_fit(self, font, Vector2(x, y + 57.0), grow, HORIZONTAL_ALIGNMENT_LEFT, w, 13, (Strain.color(Strain.step_for(Strain.now(main, part))) if strained != "" and not tall else (UI.FAINT if not faint else Color(UI.BAD, 0.85))))
		if strained != "" and tall:
			UI.draw_text_fit(self, font, Vector2(x, y + 75.0), strained, HORIZONTAL_ALIGNMENT_LEFT, w, 13, Strain.color(Strain.step_for(Strain.now(main, part))))
		elif tall:
			var known: Array = data["spells"].filter(func(sp): return int(sp["learn"]) <= step).map(func(sp): return sp["name"])
			var line := "%d of %d spells: %s" % [known.size(), data["spells"].size(), ", ".join(known)]
			# (the spells' names while they fit, a little smaller if they must be;
			# else how many: the mark's own page names them all)
			if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > w:
				line = "%d of %d spells" % [known.size(), data["spells"].size()]
			UI.draw_text_fit(self, font, Vector2(x, y + 75.0), line, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.DIM)

	static func _fit(font: Font, t: String, w: float, fs: int) -> String:
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
			return t
		while t.length() > 3 and font.get_string_size(t + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			t = t.left(t.length() - 1)
		return t + "..."


## The climber screen's Essence tab: each type's density and bonus (left),
## where it has settled in the body and what you carry unbanked (right).
## The Essence tab's aura (secret.gd, core.gd): your figure in its aura and
## shadow, the core essence in your body, the aura's step, what each of its
## six steps does and how much to the next (and, once the body is saturated,
## Ascendance: coming soon). Before the first step, only a faint sign.
class FlowView extends Control:
	const Secret := preload("res://scripts/growth/secret.gd")
	const UI := preload("res://scripts/ui/ui.gd")
	var main

	static func height(step: int, small: bool) -> float:
		if step <= 0:
			return 60.0
		return 186.0 if small else 214.0

	func _process(_delta: float) -> void:
		queue_redraw()  # the shadow lives

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var path: String = prof.path
		var st: int = prof.flow_step()
		var col := Secret.color(path)
		var light: Color = Secret.KINDS[path]["light"]
		var t := Time.get_ticks_msec() * 0.001
		var b := UI.Draw.Batch.new()
		b.rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.025))
		b.rect(Rect2(Vector2.ZERO, Vector2(2.0, size.y)), Color(col, 0.6))
		var sw := minf(150.0, size.x * 0.28)
		var sc := Vector2(sw * 0.5 + 10.0, size.y * 0.55)
		var rr := minf(sw * 0.17, 24.0)
		Secret.draw_shadow(b, sc + Vector2(0, 18), rr, path, st, t, 1.0 if st > 0 else 0.7)
		if st > 0:
			Secret.draw_aura(b, sc + Vector2(0, 18 - rr * 1.3), rr * 0.9, path, st, t)
			Secret.draw_figure(b, sc + Vector2(0, 18), rr * 2.6, col, t)
		b.flush(self)
		var x := sw + 24.0
		var w := size.x - x - 8.0
		if st <= 0:
			UI.draw_text(self, font, Vector2(x, size.y * 0.5 + 5.0), Secret.TEXT["faint_sign"] % [Secret.display(path), int(Secret.STEPS[0])], HORIZONTAL_ALIGNMENT_LEFT, w, 15, Color(col, 0.75))
			return
		# The path and its step (a label: gothic), then its motto (an inscription).
		var head := "%s aura  ·  Step %d of %d" % [Secret.display(path), st, Secret.STEPS.size()]
		UI.draw_label(self, Vector2(x, 19), head, 18, light, HORIZONTAL_ALIGNMENT_LEFT, w)
		var hw := UI.font("display").get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 16.0
		UI.draw_inscription(self, Vector2(x + hw, 19), Secret.KINDS[path]["motto"], 17, Color(col.lightened(0.15), 0.9), HORIZONTAL_ALIGNMENT_LEFT, maxf(w - hw, 10.0))
		var small := size.y < 200.0
		var y := 38.0
		var lh := 17.0 if small else 20.0
		for i in Secret.STEPS.size():
			var on := i < st
			var pc := Vector2(x + 7.0, y - 4.0)
			draw_circle(pc, 6.5, Color(col, 0.55 if on else 0.12))
			UI.draw_text(self, font, pc + Vector2(-7, 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 14, 12, light if on else UI.FAINT)
			UI.draw_text(self, font, Vector2(x + 20.0, y), "%s  (%d)" % [Secret.STEP_TEXT[path][i], int(Secret.STEPS[i])], HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 14 if not small else 13, UI.TEXT if on else UI.FAINT)
			y += lh
		var need: float = Secret.next_need(prof.flow)
		var line: String = Secret.TEXT["next"] % [int(prof.flow), int(ceil(need - prof.flow)), st + 1] if need > 0.0 else Secret.TEXT["full"] % int(prof.flow)
		if main.run_flow >= 0.5:
			line += "  ·  " + Secret.TEXT["unbanked"] % int(main.run_flow)
		if Core.saturated(prof):
			line += "  ·  " + Core.TEXT["saturated"] + ". " + Core.TEXT["ascendance"]
		UI.draw_text(self, font, Vector2(x, y + 4.0), line, HORIZONTAL_ALIGNMENT_LEFT, w, 13, UI.DIM)


class EssenceView extends Control:
	const Bonds := preload("res://scripts/growth/bonds.gd")
	const Essence := preload("res://scripts/growth/essence.gd")
	const UI := preload("res://scripts/ui/ui.gd")
	const KINDS := ["air", "blade", "stone", "iron", "fire", "water"]
	## Narrower than this the two halves stand one over the other, and each
	## kind's bar and bonus go on a line of their own under its name.
	const SIDE_BY_SIDE := 640.0
	var main

	static func height(small: bool) -> float:
		return 230.0 if small else 300.0

	func _ready() -> void:
		resized.connect(_fit_height)
		_fit_height()

	## Stacked (a narrow screen) it needs more height: everything it draws, measured.
	func _fit_height() -> void:
		var want := 0.0
		if size.x > 1.0 and size.x < SIDE_BY_SIDE:
			want = _lay(false)
		if has_meta("wide_h"):
			want = maxf(want, float(get_meta("wide_h")))
		elif custom_minimum_size.y > 0.0:
			set_meta("wide_h", custom_minimum_size.y)
			want = maxf(want, custom_minimum_size.y)
		if not is_equal_approx(custom_minimum_size.y, want) and want > 0.0:
			custom_minimum_size.y = want

	func _draw() -> void:
		_lay(true)

	## Lays the view out, drawing it if `paint`. Returns how tall it is.
	func _lay(paint: bool) -> float:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var stacked := size.x < SIDE_BY_SIDE
		var small := size.y < 260.0 or stacked
		var row_h := 32.0 if small else 42.0
		var left_w := size.x if stacked else floorf(size.x * 0.58)
		var b := UI.Draw.Batch.new()
		var texts: Array = []  # [pos, text, size, colour, width (right-aligned in it; negative: left, shrunk to fit), font (default body)]
		var gothic := UI.font("display")  # (heads and names)
		var mono := UI.font("mono")  # (numbers)
		var head_col := Color(UI.GOLD, 0.7)
		texts.append([Vector2(0, 12), "Density and Attributes", 15, head_col, -size.x, gothic])
		var y := 22.0
		for kind in KINDS:
			var attr: Dictionary = prof.ATTRIBUTES[kind]
			var col := Essence.color(kind)
			var bonus: float = prof.attribute(kind)
			var bt := "+%.1f%% %s" % [bonus * 100.0, attr["bonus"]]
			var bcol: Color = UI.GOLD if bonus > 0.001 else UI.FAINT
			if stacked:
				# Two lines: the kind, its attribute and density; then its bar and bonus.
				var r2 := Rect2(Vector2(0, y), Vector2(left_w, row_h + 14.0))
				b.rect(r2, Color(1, 1, 1, 0.025))
				b.rect(Rect2(r2.position, Vector2(2.0, r2.size.y)), Color(col, 0.6))
				var c1 := y + 14.0
				UI.gem_into(b, Vector2(16, c1), 7.0, col)
				texts.append([Vector2(30, c1 + 5), Essence.display(kind), 17, col, -52.0, gothic])
				texts.append([Vector2(86, c1 + 5), attr["name"], 14, UI.TEXT, -(left_w - 86.0 - 50.0)])
				texts.append([Vector2(left_w - 48.0, c1 + 5), "%d" % int(prof.density.get(kind, 0.0)), 14, UI.DIM, 44.0, mono])
				var c2 := y + 34.0
				var bw2 := clampf(left_w * 0.3, 40.0, 220.0)
				UI.bar_into(b, Rect2(Vector2(30, c2 - 3.5), Vector2(bw2, 7.0)), clampf(bonus / prof.ATTRIBUTE_CAP, 0.0, 1.0), col)
				texts.append([Vector2(30 + bw2 + 10.0, c2 + 4), bt, 12, bcol, -(left_w - 44.0 - bw2)])
				y += row_h + 18.0
				continue
			var r := Rect2(Vector2(0, y), Vector2(left_w, row_h - 4.0))
			b.rect(r, Color(1, 1, 1, 0.025))
			b.rect(Rect2(r.position, Vector2(2.0, r.size.y)), Color(col, 0.6))
			var cy := y + (row_h - 4.0) * 0.5
			UI.gem_into(b, Vector2(18, cy), 7.5, col)
			texts.append([Vector2(34, cy + 5), Essence.display(kind), 18, col, -52.0, gothic])
			texts.append([Vector2(88, cy + 5), attr["name"], 14, UI.TEXT, -62.0])
			texts.append([Vector2(150, cy + 5), "%d" % int(prof.density.get(kind, 0.0)), 14, UI.DIM, 44.0, mono])
			var bx := 206.0
			var bw := maxf(left_w - bx - 150.0, 60.0)
			UI.bar_into(b, Rect2(Vector2(bx, cy - 3.5), Vector2(bw, 7.0)), clampf(bonus / prof.ATTRIBUTE_CAP, 0.0, 1.0), col)
			texts.append([Vector2(bx + bw + 10.0, cy + 5), bt, 12, bcol, -(left_w - bx - bw - 12.0)])
			y += row_h
		# Settled in the body, and unbanked: on the right, or underneath.
		var rx := 0.0 if stacked else left_w + 22.0
		var rw := size.x - rx
		var top := y + 14.0 if stacked else 0.0
		texts.append([Vector2(rx, top + 12), "Settled in Your Body", 15, head_col, -rw, gothic])
		var most := 1.0
		for part in Bonds.PARTS:
			most = maxf(most, _total(prof, part))
		var py := top + 26.0
		var step := 20.0 if small else 24.0
		var name_w := 56.0
		for part in Bonds.PARTS:
			name_w = maxf(name_w, gothic.get_string_size(Bonds.PART_NAMES[part], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 8.0)
		name_w = minf(name_w, rw * 0.4)
		for part in Bonds.PARTS:
			texts.append([Vector2(rx, py + 11), Bonds.PART_NAMES[part], 15, UI.TEXT if prof.bonds.has(part) else UI.DIM, -(name_w - 4.0), gothic])
			var bar := Rect2(Vector2(rx + name_w, py + 3), Vector2(maxf(rw - name_w - 40.0, 10.0), 8))
			UI.capsule(b, bar.position.x - 1.4, bar.end.x + 1.4, bar.get_center().y, 5.4, UI.OUTLINE)
			UI.capsule(b, bar.position.x, bar.end.x, bar.get_center().y, 4.0, Color(0.14, 0.13, 0.17))
			var pd: Dictionary = prof.part_density.get(part, {})
			var bx := bar.position.x
			for e in KINDS:
				var ww: float = bar.size.x * float(pd.get(e, 0.0)) / most
				if ww > 0.5:
					b.rect(Rect2(Vector2(bx, bar.position.y), Vector2(ww, bar.size.y)), Essence.color(e))
					b.rect(Rect2(Vector2(bx, bar.position.y), Vector2(ww, 3.0)), Color(Essence.color(e).lightened(0.4), 0.5))
					bx += ww
			texts.append([Vector2(bar.end.x + 4, py + 11), "%d" % int(_total(prof, part)), 13, UI.DIM, 34.0, mono])
			py += step
		py += 10.0
		texts.append([Vector2(rx, py + 10), "Unbanked This Climb", 15, head_col, -rw, gothic])
		py += 30.0
		var x := rx
		var any := false
		for kind in KINDS:
			var amt: float = main.run_essence.get(kind, 0.0)
			if amt <= 0.0:
				continue
			any = true
			UI.gem_into(b, Vector2(x + 7, py - 4), 6.5, Essence.color(kind))
			texts.append([Vector2(x + 18, py + 1), "%d %s" % [int(amt), Essence.display(kind)], 14, UI.TEXT, -72.0])
			x += 92.0
			if x + 80.0 > size.x:
				x = rx
				py += 20.0
		var note := "lost if you fall before the stair" if any else "None yet: slain monsters leave essence; bank it at the stair."
		var note_at := Vector2(rx, py + (22 if any else 1))
		var note_h: float = font.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, maxf(rw, 40.0), 13 if any else 14).y
		if paint:
			b.flush(self)
			for tx in texts:
				var f: Font = tx[5] if tx.size() > 5 else font
				if tx[4] > 0.0:
					UI.draw_text(self, f, tx[0], tx[1], HORIZONTAL_ALIGNMENT_RIGHT, tx[4], UI.fit_floor(f, tx[1], tx[2], tx[4]), tx[3])
				else:
					UI.draw_text_fit(self, f, tx[0], tx[1], HORIZONTAL_ALIGNMENT_LEFT, -tx[4], tx[2], tx[3])
			UI.draw_text_lines(self, font, note_at, note, HORIZONTAL_ALIGNMENT_LEFT, rw, 13 if any else 14, -1, UI.FAINT)
		return maxf(y, note_at.y + note_h) + 6.0

	func _total(prof, part: String) -> float:
		var t := 0.0
		var pd: Dictionary = prof.part_density.get(part, {})
		for k in pd:
			t += float(pd[k])
		return t
