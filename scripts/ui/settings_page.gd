extends RefCounted
## Settings & Controls (menu.gd's "settings" page): its two tabs, the
## settings themselves (rows of choices, sliders and toggles, saved as they
## change: menu.gd settings) and every key and button; the Controls page and
## controller setup (pad_setup.gd). The train's Settings & Controls car fills
## its panel with the same bodies (train_page.gd).

const Controls := preload("res://scripts/core/controls.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Guide := preload("res://scripts/story/guide.gd")
const Particles := preload("res://scripts/draw/particles.gd")
const CombatData := preload("res://scripts/combat/combat.gd")
const EntityHelp := preload("res://scripts/story/entity_help.gd")
const Arrange := preload("res://scripts/ui/arrange.gd")

var m  # the menu (menu.gd)


func _init(menu) -> void:
	m = menu


## Settings & Controls: its tabs (the settings, or every key and button),
## and, set apart at the bottom, Start over this climber (it asks first).
## The train's Settings & Controls car holds the same (train_page.gd).
func build() -> void:
	m._header("Settings & Controls", "", "Menu")
	m._entity_says("settings")
	m._tabs(m.SETTINGS_TABS, m.settings_tab, set_tab)
	if m.settings_tab == "controls":
		controls_body()
	else:
		settings_body()
	if not m.opened_from_title and m.main != null and m.main.profile != null:
		m.title_page.over_section()
	m._footer()


func set_tab(id: String) -> void:
	m.settings_tab = id
	m.open(m.page if m.page == "train" else "settings", m.opened_direct)


## The settings themselves, into `box` (the page, or the train's car).
func settings_body() -> void:
	# (first: on a phone, the size of everything is what's looked for first)
	choice("Interface size", "ui_size", UI.UI_SIZE_ORDER.map(func(k): return [k, UI.UI_SIZE_NAMES[k]]))
	choice("World zoom", "world_zoom", UI.WORLD_ZOOM_ORDER.map(func(k): return [k, UI.WORLD_ZOOM_NAMES[k]]))
	_slider("Music", "music")
	_slider("Sounds", "sounds")
	_toggle("Screen shake", "shake")
	_toggle("Controls list on screen (H)", "help")
	choice("HUD size", "hud_scale", [["small", "Small"], ["normal", "Normal"], ["large", "Large"]])
	choice("Lighting", "lighting", [["low", "Low"], ["medium", "Medium"], ["high", "High"]])
	choice(Particles.TEXT["setting"], "effects", Particles.LEVEL_ORDER.map(func(k): return [k, Particles.EFFECTS[k]["name"]]))
	choice(String(CombatData.CUES["setting"]), "cues", Array(CombatData.CUES["order"]).map(func(k): return [k, String(CombatData.CUES["names"][k])]))
	_guide_settings()
	_pad_settings()
	Arrange.settings_button(m)  # Arrange this screen (the train) yourself: the way in on a phone


func _pad_settings() -> void:
	var PadSetup = load("res://scripts/ui/pad_setup.gd")
	m._button(PadSetup.TEXT["settings_button"], m.open.bind("padsetup")).set_meta("setting", "padsetup")


## Settings -> Controller setup: records a controller's layout (pad_setup.gd).
func build_padsetup() -> void:
	var PadSetup = load("res://scripts/ui/pad_setup.gd")
	m._header(PadSetup.TEXT["title"], "")
	var setup = PadSetup.new()
	setup.main = m.main
	setup.menu = m
	m.box.add_child(setup)
	m._footer()


## A row of buttons for a setting with a few values; the current one gilded.
func choice(text: String, key: String, values: Array) -> void:
	var row: HBoxContainer = m._row()
	row.add_child(UI.style_label(m._label(text, 120.0), "display", 18, UI.TEXT))
	for v in values:
		var b: Button = m._button(v[1], func():
			m._set_setting(key, v[0])
			m.open(m.page), row)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("choice", v[0])
		b.set_meta("choice_key", key)
		if str(m.settings[key]) == v[0]:
			m._primary(b)


## Every key and button on its own (Settings & Controls shows the same on its Controls tab).
func build_controls() -> void:
	m._header("Controls", "", "Menu")
	controls_body()
	m._footer()


## The controls list, into `box` (the page, or the train's car).
func controls_body() -> void:
	var ps: bool = m.main != null and m.main.pad_ps
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 3)
	var rows: Array = [["", "Keyboard and mouse", "Controller"]]
	rows.append_array(Controls.HELP)
	for i in rows.size():
		var r: Array = rows[i]
		for c in 3:
			var l := Label.new()
			l.text = Controls.pad_text(r[c], ps) if c == 2 else r[c]
			if c == 0 and i > 0:
				l.text = l.text.left(1).to_upper() + l.text.substr(1)
			if i == 0:
				UI.style_label(l, "eyebrow", UI.SIZE_EYEBROW, Color(UI.GOLD, 0.75))  # (the columns' heads)
			elif c == 0:
				UI.style_label(l, "display", 17, UI.TEXT)  # (the action's name: a label)
			else:
				UI.style_label(l, "mono", 13, UI.GOLD)  # (keys and buttons)
			grid.add_child(l)
	m.box.add_child(grid)
	m._gap(2)
	m._note(Controls.pad_text("Controller casts: hold {lb} and press {x} hand, {a} legs, {b} heart, {y} brow, {rb} throat or {rt} back. Aim with the right stick; let go of it and you aim at the nearest monster, or the way you move. Press {back} for the climber screen, hold it to restart. In menus and on the cards: d-pad or stick to choose (hold to repeat), {a} to take, {b} to go back, the right stick to scroll. With the mouse, point to choose, click to take, right-click to go back.", ps))
	m._note("On a phone: the left side is a joystick, the buttons on the right attack, roll, parry, swap and cast; Item uses your item and the small arrow beside it picks the next; Take appears while you stand on gear. Hold a mark's button and slide to pick a spell. Climber, Bag and Menu sit at the top right.")


## Settings: the Entity's tips on or off, its explanations of the train's
## buttons on or off, and Replay.
func _guide_settings() -> void:
	var tog := CheckButton.new()
	tog.text = Entity.TEXT["tips_setting"]
	tog.button_pressed = Guide.tips_on()
	tog.custom_minimum_size.y = 38
	tog.toggled.connect(set_tips)
	tog.set_meta("setting", "tips")
	m.box.add_child(tog)
	_toggle(EntityHelp.TEXT["setting"], "entity_help")
	m._button(Entity.TEXT["replay"], replay_tips).set_meta("help", "help:replay")


func set_tips(on: bool) -> void:
	Guide.set_on(on)
	m._say(Entity.line("tips_on" if on else "tips_off"))


func replay_tips() -> void:
	Guide.replay()
	if not Guide.tips_on():
		Guide.set_on(true)
	m._say(Entity.line("replay"))


func _slider(text: String, key: String) -> void:
	var row: HBoxContainer = m._row()
	var name_label := UI.style_label(m._label(text, 120.0), "display", 18, UI.TEXT)
	row.add_child(name_label)
	var s := HSlider.new()
	# Keys and controller: a focused slider lights up gold (left and right move it).
	s.focus_entered.connect(func():
		name_label.add_theme_color_override("font_color", UI.GOLD)
		s.modulate = Color(1.0, 0.85, 0.55))
	s.focus_exited.connect(func():
		name_label.add_theme_color_override("font_color", UI.TEXT)
		s.modulate = Color.WHITE)
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(m.settings[key])
	s.custom_minimum_size = Vector2(220, 38)
	s.scrollable = false  # (the mouse wheel scrolls the page, not the volume)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(v): m._set_setting(key, v))
	s.set_meta("setting", key)  # (the Entity's explanation of it: entity_help.gd)
	row.add_child(s)


func _toggle(text: String, key: String) -> void:
	var b := CheckButton.new()
	b.text = text
	b.button_pressed = bool(m.settings[key])
	b.custom_minimum_size.y = 38
	b.toggled.connect(func(on): m._set_setting(key, on))
	b.set_meta("setting", key)  # (the Entity's explanation of it: entity_help.gd)
	m.box.add_child(b)
