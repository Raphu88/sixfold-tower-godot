extends RefCounted
## The Library (menu.gd's "library" page in a climb; the Library car on the
## train, train_page.gd, builds its shelves with the same functions): the
## Entity's Archive, everything it has told you by subject (what you
## haven't met shows as ???), the named synergies you've formed, the
## Makers' forbidden shelf, and the Bestiary tab (bestiary.gd).

const Synergies := preload("res://scripts/growth/synergies.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Guide := preload("res://scripts/story/guide.gd")
const Train := preload("res://scripts/train/train.gd")
const Makers := preload("res://scripts/story/makers.gd")
const Bestiary := preload("res://scripts/combat/bestiary.gd")

var m  # the menu (menu.gd)


func _init(menu) -> void:
	m = menu


## The Library: the Entity's Archive. On the train, its own car; in a climb, a page beside the rail.
func open_archive() -> void:
	if m._on_train() and not m.opened_from_title:
		m._go_car("library", false)
		return
	m.open("library")


## The Bestiary (bestiary.gd): the Library's Bestiary tab; on the train,
## its volume on the Library car's lectern.
func open_bestiary(kind := "") -> void:
	m.bestiary_open = kind
	m.library_tab = "bestiary"
	m.library_shelf = "bestiary"
	if m._on_train() and not m.opened_from_title:
		m._go_car("library", false)
		return
	m.open("library")


## The Library in a climb: its two tabs, the whole Archive on one page and
## the Bestiary (bestiary.gd).
func build() -> void:
	m._header(Train.CARS.filter(func(c): return c[0] == "library")[0][1], "", "Menu")
	m._tabs(tabs(), m.library_tab, set_tab)
	if m.library_tab == "bestiary":
		Bestiary.shelf(m, m._page_width() - (24.0 if m.compact() else 44.0), m.compact())
	else:
		_climber_archive()
	m._footer()


func tabs() -> Array:
	return [["archive", Bestiary.TEXT["archive_tab"]], ["bestiary", Bestiary.TEXT["tab"]]]


func set_tab(id: String) -> void:
	m.library_tab = id
	m.open("library", m.opened_direct)


## A Bestiary entry opened or closed (the page, or the train's lectern).
func bestiary_toggle(kind: String) -> void:
	m.bestiary_open = "" if m.bestiary_open == kind else kind
	m._want_focus = {"meta": "bestiary", "value": kind}
	m.open(m.page if m.page == "train" else "library", m.opened_direct)


## The Archive: everything the Entity has told you, by subject. Each entry
## is a button; choose it to read the Entity's line and a fuller account.
## Subjects not met yet show as ???.
func _climber_archive() -> void:
	# (the Makers' tips count only once heard: before then nothing hints at them)
	var listed: Array = Entity.TIPS.keys().filter(func(k): return Entity.TIPS[k]["group"] != "forbidden" or Guide.known(k))
	var total := listed.size()
	var heard: int = listed.filter(func(k): return Guide.known(k)).size()
	m._entity_says("archive", "%s  ·  %s" % [Entity.TEXT["tag"], Entity.TEXT["heard"] % [heard, total]])
	var mode := "keys"
	if m.main != null and m.main.touch_active:
		mode = "touch"
	elif m.main != null and m.main.pad_active:
		mode = "pad"
	var ps: bool = m.main != null and m.main.pad_ps
	for g in Entity.GROUPS:
		m._section(g[1])
		archive_group(g[0], mode, ps)
	synergy_shelf()
	maker_shelves(mode, ps)
	m._gap(4)
	archive_tools()


## The Archive's tools: Replay the tips, and the tips on or off.
func archive_tools() -> void:
	var row: GridContainer = m._grid(2)
	m._button(Entity.TEXT["replay"], m.settings_page.replay_tips, row).set_meta("help", "help:replay")
	var tog := CheckButton.new()
	tog.text = "Guide tips"
	tog.button_pressed = Guide.tips_on()
	tog.custom_minimum_size.y = 38
	tog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tog.toggled.connect(m.settings_page.set_tips)
	tog.set_meta("help", "help:tips")
	row.add_child(tog)


## One of the Archive's groups (a shelf of the Library), into `box`: what
## you've met as buttons, the rest as ???, and the open entry's words.
func archive_group(gid: String, mode: String, ps: bool, columns := 2) -> void:
	if true:
		var ids: Array = Entity.ordered(gid)
		# What you've met first, then the rest as ???.
		ids = ids.filter(func(k): return Guide.known(k)) + ids.filter(func(k): return not Guide.known(k))
		var grid: GridContainer = m._grid(columns, 6, 4)
		for id in ids:
			if not Guide.known(id):
				var l: Label = m._label(Entity.TEXT["locked"], 0.0, UI.FAINT)
				l.custom_minimum_size.y = 32.0
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				var st := UI.box(Color(UI.VOID, 0.45), Color(UI.LINE, 0.6), 6)
				st.content_margin_left = 14.0
				l.add_theme_stylebox_override("normal", st)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.set_meta("archive_locked", id)
				grid.add_child(l)
				continue
			var e: Dictionary = Entity.TIPS[id]
			var b: Button = m._button(("v  " if m.archive_open == id else ">  ") + e["name"], _archive_toggle.bind(id), grid)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 32.0
			b.set_meta("archive", id)
			if m.archive_open == id:
				m._primary(b)
		if m.archive_open != "" and m.archive_open in ids:
			var e: Dictionary = Entity.TIPS[m.archive_open]
			var said := Entity.says(Entity.fill_keys(e["tip"], mode, ps), 30.0, String(e["name"]).to_upper(), false)
			said.set_meta("archive_open", m.archive_open)
			m.box.add_child(said)
			m._rich(Entity.fill_keys(e["more"], mode, ps), UI.SIZE_BODY, UI.DIM)


## The Library's shelf of named synergies (synergies.gd): each one this climber
## has formed, with its two marks and what it does; the rest as ???. Nothing
## shows before the first is formed.
func synergy_shelf(columns := 2) -> void:
	var prof = m.main.profile if m.main != null else null
	var formed: Array = Synergies.formed(prof)
	if formed.is_empty():
		return
	m._section(Synergies.TEXT["shelf"])
	m._note(Synergies.TEXT["shelf_note"])
	var grid: GridContainer = m._grid(columns, 6, 4)
	grid.set_meta("synergy_shelf", true)
	for id in Synergies.SYNERGIES:
		var pd: Dictionary = Synergies.SYNERGIES[id]
		if not id in formed:
			var l: Label = m._label(Synergies.TEXT["locked"], 0.0, UI.FAINT)
			l.custom_minimum_size.y = 32.0
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var st := UI.box(Color(UI.VOID, 0.45), Color(UI.LINE, 0.6), 6)
			st.content_margin_left = 14.0
			l.add_theme_stylebox_override("normal", st)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.set_meta("synergy_locked", id)
			grid.add_child(l)
			continue
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.box(Color(Color(pd["color"]).darkened(0.85), 0.6), Color(pd["color"], 0.35), 6, 1, 8.0))
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.set_meta("synergy", id)
		pc.add_child(v)
		v.add_child(UI.style_label(m._label(String(pd["name"]), 0.0, pd["color"]), "display", 17, pd["color"]))
		var says: Label = m._label("%s: %s" % [Synergies.pair_text(id), String(pd["says"])], 0.0, UI.DIM)
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(says)


## The forbidden shelf (makers.gd): a shelf for each Maker whose first
## fragment you've found (or that you've met), with its fragments (their
## words redacted) and how many; then the Entity's tips about them. Nothing
## shows before then. The Entity speaks of its siblings (redacted) only once
## you've met one.
func maker_shelves(mode: String, ps: bool, columns := 2) -> void:
	var prof = m.main.profile
	var shown: Array = Makers.ORDER.filter(func(mk): return Makers.shelf_shown(prof, mk))
	if shown.is_empty():
		return
	m._section(Makers.TEXT["shelf"])
	var st: Dictionary = Makers.state(prof)
	var met_any: bool = Makers.has_met(prof)
	var c: Dictionary = Makers.core(prof)
	for mk in shown:
		var d: Dictionary = Makers.MAKERS[mk]
		var col: Color = d["color"]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.box(Color(col.darkened(0.88), 0.7), Color(col, 0.35), 6, 1, 10.0))
		pc.set_meta("shelf", mk)
		m.box.add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		pc.add_child(v)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		v.add_child(head)
		var icon := Makers.SignIcon.new()
		icon.maker = mk
		icon.custom_minimum_size = Vector2(30, 30)
		head.add_child(icon)
		var frags: Array = st["fragments"].filter(func(f): return f.get("maker", "") == mk)
		var title := UI.style_label(m._label(d["Name"], 0.0, col.lightened(0.2)), "display", 19, col.lightened(0.2))
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		head.add_child(m._label(Makers.TEXT["shelf_count"] % [frags.size(), "fragment" if frags.size() == 1 else "fragments"], 0.0, UI.DIM))
		if met_any:
			v.add_child(_entity_redacted(d["entity"][0]))
		var words: Array = d["fragments"]
		for i in frags.size():
			var f: Dictionary = frags[i]
			var tw: String = Towers.TOWERS.get(f.get("tower", ""), {}).get("short", String(f.get("tower", "")).capitalize())
			v.add_child(m._small_label(Makers.TEXT["fragment_where"] % [i + 1, tw, int(f.get("floor", 0))], UI.FAINT))
			var r := Makers.Redacted.new()
			r.text = words[int(f.get("n", i)) % words.size()]
			r.color = Color(col.lightened(0.1), 0.8)
			r.font_size = 15.0  # (an inscription: the fine italic)
			r.set_meta("fragment_text", r.text)
			v.add_child(r)
		var bits: Array = []
		var met := int(st["met"].get(mk, 0))
		var turned := int(st["turned"].get(mk, 0))
		if met > 0:
			bits.append(Makers.TEXT["met"] % [met, "time" if met == 1 else "times"])
		if turned > 0:
			bits.append(Makers.TEXT["turned"] % [turned, "time" if turned == 1 else "times"])
		if c.get("maker", "") == mk:
			bits.append(Makers.TEXT["core"] % [Makers.SECRET_BONDS[c["bond"]]["name"], int(c.get("depth", 1))])
		if not bits.is_empty():
			v.add_child(m._small_label("  ·  ".join(bits), UI.DIM))
	# The Entity's tips about them (fragments, glimpses, meetings, the core mark).
	var known: Array = Entity.ordered("forbidden").filter(func(k): return Guide.known(k))
	if known.is_empty():
		return
	var grid: GridContainer = m._grid(columns, 6, 4)
	for id in known:
		var b: Button = m._button(("v  " if m.archive_open == id else ">  ") + Entity.TIPS[id]["name"], _archive_toggle.bind(id), grid)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 32.0
		b.set_meta("archive", id)
		if m.archive_open == id:
			m._primary(b)
	if m.archive_open in known:
		var e: Dictionary = Entity.TIPS[m.archive_open]
		var said := Entity.says(Entity.fill_keys(e["tip"], mode, ps), 30.0, String(e["name"]).to_upper(), false)
		said.set_meta("archive_open", m.archive_open)
		m.box.add_child(said)
		m._rich(Entity.fill_keys(e["more"], mode, ps), UI.SIZE_BODY, UI.DIM)


## The Entity speaking of a sibling: its face and a bubble of redacted words.
func _entity_redacted(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := Entity.Face.new()
	f.custom_minimum_size = Vector2(40, 30)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(f)
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", UI.entity_bubble(8.0))
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bubble)
	var r := Makers.Redacted.new()
	r.text = text
	r.color = Color(Entity.GLOW, 0.8)
	r.font_size = 15.0
	bubble.add_child(r)
	row.set_meta("entity_sibling", text)
	return row


func _archive_toggle(id: String) -> void:
	m.archive_open = "" if m.archive_open == id else id
	m.open(m.page if m.page == "train" else "library", m.opened_direct)
