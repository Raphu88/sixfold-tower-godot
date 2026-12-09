extends RefCounted
## Talking with the Entity (menu.gd's "talk" page): its line, then 3 to
## 5 choices as buttons; Goodbye, Esc or B leave, back to the page the talk
## began on (or the climb). The dialogue itself is entity_talk.gd (menu.gd
## talk).

const Controls := preload("res://scripts/core/controls.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Entity := preload("res://scripts/story/entity.gd")
const EntityTalk := preload("res://scripts/story/entity_talk.gd")

var m  # the menu (menu.gd)


func _init(menu) -> void:
	m = menu


## Opens a talk with the Entity: from the train (its sphere, L or the right
## stick) or a climb (its panel's Talk). Leaving goes back where it began.
func open(at := "") -> void:
	if m.page == "talk" or m.page == "title" or (m.main != null and m.main.profile == null):
		return
	m.talk_from = m.page
	m.talk.begin(m.main)
	if at != "" and m.talk.DIALOGUE.has(at):
		m.talk.node = at  # (straight to one question: a button that asks the Entity, e.g. the Sworn's)
		m.talk.say(m.main)
	if m.main != null:
		m.main.sfx("tip_chime", 1.1, -3.0, 0.03)
	m.open("talk", m.page == "")


## Goodbye, Esc or B: back to the page the talk began on (or the climb).
func leave() -> void:
	var back: String = m.talk_from
	m.talk_from = ""
	if m.main != null:
		m.main.sfx("ui_back")
	if back == "" or back == "talk":
		m.close()
		return
	m._returning = true
	m.open(back)
	m._returning = false


## The talk: the Entity's line, then the choices (3 to 5 at a time) as
## buttons; Goodbye (or Esc, B) leaves.
func build() -> void:
	var small: bool = m.compact()
	var said := Entity.says(m.talk.line, 38.0 if small else 52.0, "", false)
	said.set_meta("talk_line", m.talk.line)
	m.box.add_child(said)
	m._gap(2 if small else 6)
	var list: Array = m.talk.choices(m.main)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4 if small else 6)
	col.set_meta("arrange", "talk_choices")
	m.box.add_child(col)
	for i in list.size():
		var c: Dictionary = list[i]
		var b: Button = m._button(c["ask"], choose.bind(i), col)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 34 if small else 38
		UI.keep_text(b)  # (its words whole: smaller, then wrapped, never cut)
		b.set_meta("talk", String(c["id"]))
		if bool(EntityTalk.DIALOGUE.get(String(c["id"]), {}).get("leave", false)):
			b.add_theme_color_override("font_color", UI.DIM)
	if m.main != null and not m.main.touch_active:
		var l: Label = m._label(String(EntityTalk.TEXT["leave_key"]) % (Controls.pad_text("{b}", m.main.pad_ps) if m.main.pad_active else "Esc"), 0.0, UI.FAINT)
		UI.style_label(l, "mono", 11, UI.FAINT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		m.box.add_child(l)


## A choice: the Entity answers it (the page is built again, the keys on
## the first new choice), or the talk ends.
func choose(i: int) -> void:
	if not m.talk.choose(m.main, i):
		leave()
		if String(m.talk.act) != "":
			m.tour.act(String(m.talk.act))  # (Show me around again: the Entity's tour)
		return
	var list: Array = m.talk.choices(m.main)
	if not list.is_empty():
		m._want_focus = {"meta": "talk", "value": String(list[0]["id"])}
	if m.main != null:
		m.main.sfx("tip_chime", 1.2, -8.0, 0.03)
	m.open("talk")
