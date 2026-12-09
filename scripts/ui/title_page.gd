extends RefCounted
## The title screen's buttons (title.gd draws the screen behind them), the
## pause menu, and the ways out of a climb: Continue, Restart this climb,
## Exit to the title, Quit game and Start over (it asks first). Built with
## menu.gd's own helpers (menu.gd's "title" and "pause" pages).

const Bonds := preload("res://scripts/growth/bonds.gd")
const ProfileScript := preload("res://scripts/core/profile.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Train := preload("res://scripts/train/train.gd")
const ClimbersPage := preload("res://scripts/ui/climbers_page.gd")
const Slots := preload("res://scripts/core/slots.gd")
const StartPages := preload("res://scripts/story/start_pages.gd")  # (a new climber's start: the intro, the name, the questionnaire)
const NewStart := preload("res://scripts/story/new_start.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Charms := preload("res://scripts/items/charms.gd")

var m  # the menu (menu.gd)


func _init(menu) -> void:
	m = menu


## The title screen: the drawing (title.gd) shows the name; these are its
## buttons and a line about the climber.
func build_title() -> void:
	var prof = m.main.profile
	# Climbers made before the new start were cleared once (new_start.gd): say why.
	if NewStart.notice_pending():
		m.box.add_child(Entity.says(NewStart.TEXT["cleared"], 30.0, "", false))
		var ok: Button = m._button(NewStart.TEXT["cleared_ok"], func():
			NewStart.dismiss_notice()
			m.open("title"))
		ok.set_meta("help", "start:cleared")
		_title_button(ok)
		m._gap(4)
	# Continue (the current climber) above New Climber, once a climber exists.
	if prof.created:
		var cont: Button = m._button(NewStart.TEXT["continue"], leave_title)
		cont.set_meta("help", "start:continue")
		_title_button(cont, true)
	var nc: Button = m._button(NewStart.TEXT["new_climber"], StartPages.new_climber.bind(m))
	nc.set_meta("help", "start:new")
	_title_button(nc, not prof.created)
	if Slots.any():
		# The climber picker (climbers_page.gd), naming the current climber: pick, start or delete a slot.
		var cb: Button = m._button(ClimbersPage.button_text(prof, Slots.current()), m.open.bind("climbers"))
		cb.set_meta("climbers", true)
		cb.set_meta("help", "start:climbers")
		_title_button(cb)
	var op: Button = m._button(NewStart.TEXT["opening"], StartPages.play_opening.bind(m))  # (the opening again: opening.gd)
	op.set_meta("help", "start:opening")
	op.set_meta("opening", true)
	_title_button(op)
	_title_button(m._button("Settings", m.open.bind("settings")))
	_title_button(m._button("Dev tools", m.open.bind("dev")))
	if prof.regarded:
		_title_button(m._button(ClimbersPage.TEXT["over"], ask_new.bind("title")))
	m._gap(2)
	m._text(_title_status(), UI.DIM, true)
	var l: Label = m.box.get_child(m.box.get_child_count() - 1)
	l.add_theme_font_size_override("font_size", 15)
	l.custom_minimum_size.x = 0.0


## Marks carried and best floor (or a word for a new climber).
func _title_status() -> String:
	var prof = m.main.profile
	if not prof.created:
		return NewStart.TEXT["title_none"] if not Slots.any() else NewStart.TEXT["title_empty"]
	if not prof.regarded:
		return "A new climber. You bear no mark yet."
	var names: Array = []
	for part in Bonds.PARTS:
		if prof.bonds.has(part):
			names.append(Bonds.BONDS[prof.bonds[part]["id"]]["name"])
	return "Marks: %s\nBest floor %d" % [", ".join(names) if not names.is_empty() else "none", prof.best_floor]


## The title's buttons: see-through violet over the sky, edged in gilt;
## the first one gilded (Grenze Gotisch, like the old title's main button).
func _title_button(b: Button, primary := false) -> void:
	b.custom_minimum_size.y = 42.0 if primary else 36.0
	b.add_theme_font_size_override("font_size", 22 if primary else 18)
	for state in ["normal", "hover", "pressed"]:
		var st: StyleBox
		if primary:
			st = UI.primary_box("hover" if state == "hover" else "normal")
		else:
			var o := UI.Ornate.new()
			o.radius = 6.0
			o.highlight = true
			o.top = Color(0.16, 0.14, 0.21, 0.82 if state == "normal" else 0.92)
			o.bottom = Color(0.08, 0.07, 0.11, 0.82 if state == "normal" else 0.92)
			o.edge = Color(UI.GOLD, 0.24 if state == "normal" else 0.55)
			if state == "pressed":
				o.top = Color(UI.BUTTON_DOWN, 0.95)
				o.bottom = Color(UI.BUTTON_DOWN, 0.95)
			m._button_margins(o)
			st = o
		b.add_theme_stylebox_override(state, st)
	if primary:
		b.add_theme_font_override("font", UI.font("display"))
		b.add_theme_color_override("font_color", UI.GILT_HI)
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.75))
		b.add_theme_color_override("font_focus_color", Color(1.0, 0.93, 0.75))


## The pause menu: the rail's home page. The climb you're on (the tower,
## the floor, what you've gathered and your marks), and Restart this climb
## (and Quit game on a computer). Resume, the other pages, Start over and
## Exit are on the rail.
func build_pause() -> void:
	var practicing: bool = m.main.practice != null and m.main.practice.on
	var fighting: bool = m.main.arena != null and m.main.arena.on  # (the station's arena: arena.gd)
	if m._on_train():
		m._header(Train.TEXT["title"], "", "Menu")
	elif fighting:
		var duel: bool = String(m.main.arena.ev.get("type", "")) == "duel"  # (a duel from the Dining car: dining.gd)
		var basics: bool = String(m.main.arena.ev.get("type", "")) == "basics"  # (basic training's one session: tutorial.gd)
		m._header(String(m.main.arena.ev.get("name", "")), String(m.main.Dining.TEXT["pause_note"]) if duel else (String(m.main.arena.Tutorial.TEXT["pause_note"]) if basics else Stations.TEXT["pause_note"]), Stations.TEXT["paused"])
	elif practicing:
		m._header(m.main.practice.TEXT["paused"], m.main.practice.TEXT["pause_note"], "Paused")
	else:
		m._header("Paused", "")  # (the tower and floor: the rows just below, and the rail's header)
	var g: GridContainer = m._grid(2, 10, 4 if m.compact() else 6)
	if m._on_train():
		var nt: Dictionary = Towers.TOWERS.get(m.train_tower, {})
		if not nt.is_empty():
			m._pair(g, "Next climb", nt["name"], Essence.color(nt["essence"]).lerp(UI.TEXT, 0.25))
	elif not practicing and not fighting:
		var t: Dictionary = m.main.tower_data()
		m._pair(g, "Tower", t["name"], Essence.color(t["essence"]).lerp(UI.TEXT, 0.25))
		m._pair(g, "Floor", "%d   (best %d)" % [m.main.floor_num, m.main.profile.best_floor])
		var gathered: Array = []
		for k in m.main.run_essence:
			if float(m.main.run_essence[k]) >= 1.0:
				gathered.append("%d %s" % [int(m.main.run_essence[k]), Essence.display(k)])
		m._pair(g, "Unbanked", ",  ".join(gathered) if not gathered.is_empty() else "nothing yet", UI.TEXT if not gathered.is_empty() else UI.FAINT)
		var next_stair := Charms.forecast_text(m.main)  # (the Assayer's Scales: what the next stair banks, and where it goes)
		if next_stair != "":
			m._pair(g, Charms.TEXT["assay_next_head"], next_stair, Color(1.0, 0.86, 0.6))
			var nl: Label = g.get_child(g.get_child_count() - 1)
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # (its words whole, on more rows on a phone)
			nl.custom_minimum_size.x = 220.0 if m.compact() else 420.0
	var marks: Array = []
	for part in m.climber_page.mark_order():
		if m.main.profile.bonds.has(part):
			var info: Dictionary = m.main.profile.bonds[part]
			marks.append("%s %d" % [Bonds.BONDS[info["id"]]["name"], ProfileScript.step_for_xp(float(info["xp"]))])
	m._pair(g, "Marks", ",  ".join(marks) if not marks.is_empty() else "none yet", UI.TEXT if not marks.is_empty() else UI.FAINT)
	m._gap(4)
	var row: GridContainer = m._grid(2)
	if fighting:
		var ft := String(m.main.arena.ev.get("type", ""))
		var gb: Button = m._button(String(m.main.Dining.TEXT["give_up"]) if ft == "duel" else (String(m.main.arena.Tutorial.TEXT["leave"]) if ft == "basics" else Stations.TEXT["give_up"]), m.main.arena.give_up, row)
		gb.set_meta("give_up", true)
		m._primary(gb)
	elif practicing:
		var lb: Button = m._button(m.main.practice.TEXT["leave"], m.main.practice.leave, row)
		lb.set_meta("leave_practice", true)
		m._primary(lb)
	elif not m._on_train():
		if m.main.portals != null and m.main.layout_on and not m.main.room_info.is_empty() and not m.main.in_camp:
			var mb: Button = m._button(m._with_key("Floor map", "O", ""), _open_floor_map, row)
			mb.set_meta("help", "floor_map")  # (the Entity explains it: entity_help.gd)
		m._button("Restart this climb", restart, row)
	if m.can_quit():
		m._button("Quit game", quit_game, row)
	if row.get_child_count() == 0:
		row.queue_free()


## The floor map (portals.gd, floor_map.gd): the menu closes and the map opens.
func _open_floor_map() -> void:
	m.close()
	if m.main != null and m.main.portals != null:
		m.main.portals.call_deferred("open_map")


## Start over this climber, set apart under a rule: a red-edged button that
## asks first (the two-step confirm), with what it does.
func over_section() -> void:
	m._gap(6)
	m._rule()
	var b: Button = m._button(Train.TEXT["over"], ask_new.bind("train" if m.page == "train" else m.page))
	b.set_meta("over", true)
	m._danger(b)
	m._note(Train.TEXT["over_note"])


## N in play: the pause menu, asking straight away whether to start over.
func ask_start_over() -> void:
	if m.page == "":
		m.open("pause")
	ask_new()


## Start over (this climber only: their slot starts again; the others are
## kept): it asks first (the confirmation pop-up, Cancel focused).
func ask_new(_back := "") -> void:
	var CT: Dictionary = ClimbersPage.TEXT
	var who: String = str(m.main.profile.appearance.get("name", ""))
	m.ask(CT["over_text"] % (who if who != "" else CT["over_this"]), CT["over"], new_climber, true, CT["over_title"])


func leave_title() -> void:
	if not m.main.profile.created:
		StartPages.begin_start(m)  # a new climber: the introduction, the name, the look, the questions
		return
	Engine.set_meta("sixfold_title_seen", true)
	m.close()


func restart() -> void:
	m.close()
	m.get_tree().reload_current_scene()


## Exit: back to the title screen (the climb is left where it is: the next
## Continue starts a new one).
func exit_to_title() -> void:
	if Engine.has_meta("sixfold_title_seen"):
		Engine.remove_meta("sixfold_title_seen")
	if m.main != null and m.get_tree().current_scene == m.main:
		m.close()
		m.get_tree().reload_current_scene()
	else:
		m.open("title")  # (tests run the room outside a scene: show the title at once)


func quit_game() -> void:
	m.get_tree().quit()


func new_climber() -> void:
	m.close()
	m.main.climbers.new_climber()
