extends RefCounted
## A mark's page (menu.gd's "mark" page, opened from its card on the
## climber screen's Marks tab; Q and E, LB and RB step to the next part): its
## emblem drawn large (MarkHero), its growth and steps, its body and passive
## effects, and every spell, those not learned yet dimmed with the step that
## teaches them. An unmarked part shows what is forming there.

const Bonds := preload("res://scripts/growth/bonds.gd")
const ProfileScript := preload("res://scripts/core/profile.gd")
const Controls := preload("res://scripts/core/controls.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const TreeView := preload("res://scripts/ui/tree_view.gd")

var m  # the menu (menu.gd)


func _init(menu) -> void:
	m = menu


## Opens the detail page for the mark on a body part (or what's forming there).
func open(part: String) -> void:
	m.mark_part = part
	m.open("mark", m.opened_direct)


## A mark in detail: its emblem, growth and steps, its body and passive
## effects, and every spell, those not learned yet included (dimmed, with
## the step that teaches them). An unmarked part shows what is forming there.
func build() -> void:
	var info: Dictionary = m.main.profile.bonds.get(m.mark_part, {})
	var hero := MarkHero.new()
	hero.main = m.main
	hero.part = m.mark_part
	hero.custom_minimum_size = Vector2(0, 136.0 if m.compact() else 152.0)
	m.box.add_child(hero)
	if not info.is_empty():
		# (hover it, or hold a finger on it: the Entity says what the depth bar is)
		var hb := Button.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			hb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		hb.focus_mode = Control.FOCUS_NONE
		hb.set_meta("help", "mark_depth_bar")
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hero.add_child(hb)
	if info.is_empty():
		_mark_unmarked()
	else:
		_mark_bond(info)
	m._footer()


func _mark_bond(info: Dictionary) -> void:
	var data: Dictionary = Bonds.BONDS[info["id"]]
	var col: Color = data["color"]
	var step := ProfileScript.step_for_xp(float(info["xp"]))
	if info.get("faint", false):
		m._rich("[color=#%s]Faint:[/color] taken in a fall, it must soak up %d more essence before it grows. Until then its spells cost a quarter more and hit a quarter softer." % [UI.BAD.to_html(false), int(ceil(float(info.get("debt", 0.0))))], 13, UI.DIM)
	# Body and passive, side by side.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	m.box.add_child(row)
	_effect_panel(row, "Body", data["body"], col)
	var pa: Dictionary = Bonds.passive_at(String(info["id"]), step)  # (its rank, and the ranks ahead)
	var ahead: String = ". ".join(pa["ahead"].map(func(s): return String(s).left(1).to_upper() + String(s).substr(1)))
	_effect_panel(row, "Passive", {"name": pa["name"], "desc": String(pa["desc"]) + (". " + ahead if ahead != "" else "")}, col)
	m._section("Spells")
	m._rich(_cast_line(), 12, UI.DIM)
	var i := 0
	for sp in TreeView.TreeRules.bond_spells(String(info["id"]), TreeView.TreeRules.MAX_STEP, TreeView.TreeRules.mark_choices(m.main.profile, String(info["id"]))):  # (the tree: forks chosen)
		i += 1
		_spell_card(sp, step, col, data["affinity"], i)
	m._section("Steps")
	for s in range(1, ProfileScript.STEP_XP.size() + 1):
		var what: String = Bonds.step_note(info["id"], s) if s > 1 else "the mark takes hold"
		if what == "":
			what = "its spells grow stronger"
		var reached := s <= step
		var head := "Step %d" % s
		var c := UI.GOLD if s == step else (UI.TEXT if reached else UI.FAINT)
		m._rich("[color=#%s]%s[/color]  [color=#%s]%s[/color]  %s" % [c.to_html(false), head, UI.FAINT.to_html(false),
			"from the start" if s == 1 else "as its pool deepens", what], 13, UI.TEXT if reached else UI.FAINT)


## A panel for the body or passive effect.
func _effect_panel(parent: Node, title: String, eff: Dictionary, col: Color) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.card(Color(col, 0.55), false, 10.0))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = 1.0
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	pc.add_child(v)
	var t: Label = m._small_label(title, Color(UI.GOLD, 0.7))
	UI.style_label(t, "eyebrow", UI.SIZE_EYEBROW, Color(UI.GOLD, 0.75))
	v.add_child(t)
	var n: Label = m._label(eff["name"], 0.0, col.lightened(0.15))
	UI.style_label(n, "display", 21, col.lightened(0.15))
	v.add_child(n)
	var d := Label.new()
	d.text = sentence(eff["desc"])
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 160.0
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", UI.TEXT)
	v.add_child(d)


## How to cast this mark's spells, on every kind of input.
func _cast_line() -> String:
	var key: String = Bonds.PART_KEYS[m.mark_part]
	var ps: bool = m.main.pad_ps
	var pad := "%s + %s" % [Controls.pad_name("lb", ps), Controls.pad_name(Controls.PART_PAD[m.mark_part], ps)]
	var g := UI.GOLD.to_html(false)
	return "Cast with [color=#%s]%s[/color] (keys), [color=#%s]%s[/color] (controller) or its mark's button (phone). With more than one spell learned, hold it and pick one." % [g, key, g, pad]


## One spell: its name and the step that teaches it, what it does, its cost
## and wind-up, and what each later step changes. Not learned yet: dimmed,
## locked, "learned at step N".
func _spell_card(sp: Dictionary, step: int, col: Color, affinity: String, index: int) -> void:
	var learn := int(sp["learn"])
	var known := learn <= step
	var pc := PanelContainer.new()
	var st := UI.card(Color(col, 0.7) if known else Color(0, 0, 0, 0), known, 10.0)
	if not known:
		st.top = Color(0.085, 0.076, 0.11, 0.85)
		st.bottom = Color(0.07, 0.062, 0.09, 0.85)
	pc.add_theme_stylebox_override("panel", st)
	pc.set_meta("spell", sp["id"])
	pc.set_meta("learn", learn)
	pc.set_meta("locked", not known)
	m.box.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	var icon := SpellIcon.new()
	icon.col = col
	icon.affinity = affinity
	icon.locked = not known
	icon.index = index
	icon.custom_minimum_size = Vector2(44, 44)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var name: Label = m._label(sp["name"], 0.0, col.lightened(0.2) if known else UI.DIM)
	UI.style_label(name, "display", 19, col.lightened(0.2) if known else UI.DIM)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	var tag: Label = m._small_label("learned  ·  step %d" % learn if known else "learned at step %d" % learn, UI.GOOD if known else UI.FAINT)
	tag.add_theme_font_size_override("font_size", 14)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tag)
	var d := Label.new()
	d.text = sentence(sp["desc"])
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 200.0
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", UI.TEXT if known else UI.DIM)
	v.add_child(d)
	var at := step if known else learn
	var stats := spell_stats(sp, at)
	if stats != "":
		m._rich("%s%s" % ["" if known else "At step %d:  " % learn, stats], 12, UI.DIM if known else UI.FAINT, v)
	var changes := spell_changes(sp, step)
	if changes != "":
		m._rich(changes, 12, UI.FAINT, v)


func spell_stats(sp: Dictionary, at: int) -> String:
	var vals := Bonds.spell_values(sp, at)
	var bits: Array = []
	for k in ["cost", "windup"]:
		if vals.has(k):
			bits.append(_stat_text(k, vals[k]))
	for k in vals:
		if k != "cost" and k != "windup":
			var t := _stat_text(k, vals[k])
			if t != "":
				bits.append(t)
	return "  ·  ".join(bits)


## What each step after the one that teaches it changes (in numbers and words).
func spell_changes(sp: Dictionary, step: int) -> String:
	var learn := int(sp["learn"])
	var steps: Dictionary = sp["steps"]
	var words: Dictionary = sp.get("changes", {})
	var at: Array = []
	for s in steps.keys() + words.keys():
		if int(s) > learn and not (int(s) in at):
			at.append(int(s))
	at.sort()
	var lines: Array = []
	for s in at:
		var bits: Array = []
		if words.has(s):
			bits.append(String(words[s]))
		if steps.has(s):
			for k in steps[s]:
				var t := _stat_text(k, steps[s][k])
				if t != "":
					bits.append(t.to_lower())
		var c := (UI.GOLD if s == step else UI.DIM) if s <= step else UI.FAINT
		lines.append("[color=#%s]Step %d:[/color] %s" % [c.to_html(false), s, ", ".join(bits)])
	return "\n".join(lines)


## A spell value in words: "Cost 12 essence", "Wind-up 0.45 s", "Damage 10".
static func _stat_text(key: String, v) -> String:
	if v is bool:
		return key.capitalize() if v else ""
	if not (v is float or v is int):
		return ""
	var n := _num(float(v))
	match key:
		"cost":
			return "Cost %s essence" % n
		"windup":
			return "Wind-up %s s" % n
		"duration":
			return "Lasts %s s" % n
		"stun", "lift", "sustain":
			return "%s %s s" % [key.capitalize(), n]
		"arc":
			return "Arc %s°" % n
	return "%s %s" % [key.capitalize(), n]


static func _num(f: float) -> String:
	if absf(f - roundf(f)) < 0.001:
		return "%d" % int(roundf(f))
	return ("%.2f" % f).rstrip("0").rstrip(".")


static func sentence(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1) + ("" if t.ends_with(".") else ".")


## An unmarked body part: what soaks into it and what would form there.
func _mark_unmarked() -> void:
	var prof = m.main.profile
	var fills: String = Bonds.PART_FILLS[m.mark_part].replace("fills when", "soaks up essence when")
	m._section("Forming")
	m._text("Your %s %s." % [Bonds.PART_NAMES[m.mark_part].to_lower(), fills], UI.TEXT)
	var lead := ""
	if m.main.player != null and prof.bonds.size() < 6:
		lead = m.main.intake.leading_part()
	if lead == m.mark_part:
		var bid: String = m.main.intake.predicted_bond()
		var t := "Your next mark is forming here."
		if bid != "":
			var b: Dictionary = Bonds.BONDS[bid]
			t += " If it took now it would be [color=#%s]%s[/color], a bond of %s essence." % [b["color"].to_html(false), b["name"], Essence.display(b["affinity"])]
		m._rich(t, 14, UI.GOLD)
	if m.main.first_climb:
		m._note("Your first climb is bondless. At the Regard the body part you used most takes your first mark, shaped by the essence you gathered.")
	else:
		m._note("Essence you bank soaks into the parts that earned it. Once an unmarked part has soaked up enough, the next stair marks it; the bond it forms follows the essence you banked and the way you fought.")


## The top of a mark's page: its medallion large and glowing, its name, the
## body part and essence, growth toward the next step, and every step
## (twelve), the one reached ringed.
class MarkHero extends Control:
	const Bonds := preload("res://scripts/growth/bonds.gd")
	const Charms := preload("res://scripts/items/charms.gd")
	const ProfileScript := preload("res://scripts/core/profile.gd")
	const MarkUse := preload("res://scripts/growth/mark_use.gd")
	const Essence := preload("res://scripts/growth/essence.gd")
	const UI := preload("res://scripts/ui/ui.gd")
	var main
	var part := ""

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var prof = main.profile
		var info: Dictionary = prof.bonds.get(part, {})
		var t := Time.get_ticks_msec() / 1000.0
		var h := size.y
		var r := minf(h * 0.34, 50.0)
		var mc := Vector2(r + 28.0, h * 0.5)
		var x := mc.x + r + 30.0
		var w := minf(size.x - x - 10.0, 420.0)
		if info.is_empty():
			var lead := ""
			if main.player != null and prof.bonds.size() < 6:
				lead = main.intake.leading_part()
			var soak: float = main.intake.soak_fraction(part)
			var b := UI.Draw.Batch.new()
			if lead == part:
				UI.glow_into(b, mc, r * 1.3, UI.GOLD, 0.6 + 0.3 * sin(t * 2.5))
			UI.socket_into(b, mc, r * 0.8, soak if lead == part else 0.0)
			b.flush(self)
			UI.draw_title(self, Vector2(x, 42), Bonds.PART_NAMES[part], 34, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, 0.4)
			UI.draw_text(self, font, Vector2(x, 62), "Unmarked  ·  cast key %s" % Bonds.PART_KEYS[part], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.FAINT)
			UI.draw_bar(self, Rect2(Vector2(x, 76), Vector2(w, 9)), soak, UI.GOLD)
			UI.draw_text(self, font, Vector2(x, 104), "Soaked: %d%%%s" % [int(round(soak * 100.0)), "  ·  the next mark forms here" if lead == part else ""], HORIZONTAL_ALIGNMENT_LEFT, w, 14, UI.GOLD if lead == part else UI.DIM)
			return
		var data: Dictionary = Bonds.BONDS[info["id"]]
		var col: Color = data["color"]
		var xp := float(info["xp"])
		var step := ProfileScript.step_for_xp(xp)
		var faint: bool = info.get("faint", false)
		var k := 1.0
		var grow := "The highest step: every spell learned."
		if MarkUse.dark(prof, part):
			k = 0.0
			grow = "Burned out, " + MarkUse.dark_words(prof, part) + ". The guardians frown on it."
		elif faint:
			k = 1.0 - clampf(float(info.get("debt", 0.0)) / ProfileScript.FAINT_DEBT, 0.0, 1.0)
			grow = "Faint: it must take in more essence before it grows"
		elif step < ProfileScript.STEP_XP.size():
			k = MarkUse.step_fraction(ProfileScript.STEP_XP, xp)  # (how deep its pool feels: never numbers)
			grow = MarkUse.depth_words(prof, part) + ". Cast it to deepen it."
		var read: String = Charms.read_words(main, part)
		if read != "":
			grow = read.left(1).to_upper() + read.substr(1) + "."  # (a worn mark reader, the Well-Glass: how near its next step)
		elif Charms.assay_depth(main, part) != "" and not MarkUse.dark(prof, part):
			grow = Charms.assay_depth(main, part) + "."  # (the Assayer's Scales: its depth and use, exactly)
		var gb := UI.Draw.Batch.new()
		UI.glow_into(gb, mc, r * 1.3, col, (0.9 if faint else 1.6) * (0.8 + 0.2 * sin(t * 2.0)))
		gb.flush(self)
		UI.draw_medallion(self, mc, r, col, data["affinity"], k, step, 0.0, faint)
		UI.draw_title(self, Vector2(x, 42), data["name"], 34, col.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.5)
		var sub := "%s mark  ·  %s essence  ·  %s" % [Bonds.PART_NAMES[part], Essence.display(data["affinity"]), "faint" if faint else "step %d of %d" % [step, ProfileScript.STEP_XP.size()]]
		UI.draw_text(self, font, Vector2(x, 60), sub, HORIZONTAL_ALIGNMENT_LEFT, w, 15, UI.DIM)
		UI.draw_bar(self, Rect2(Vector2(x, 70), Vector2(w, 9)), k, col)
		UI.draw_text(self, font, Vector2(x, 96), grow, HORIZONTAL_ALIGNMENT_LEFT, w, 14, Color(UI.BAD, 0.9) if faint else UI.TEXT)
		# Every step (twelve), the one reached ringed in gold.
		var ly := h - 24.0
		var n_steps: int = ProfileScript.STEP_XP.size()
		var gap := w / float(n_steps - 1)
		var dr := clampf(gap * 0.36, 5.0, 8.6)  # (the dots shrink to fit twelve on a phone)
		var b := UI.Draw.Batch.new()
		b.rect(Rect2(Vector2(x, ly - 1.0), Vector2(w, 2.0)), Color(1, 1, 1, 0.08))
		b.rect(Rect2(Vector2(x, ly - 1.0), Vector2(gap * (step - 1), 2.0)), Color(col, 0.7))
		for s in n_steps:
			var p := Vector2(x + gap * s, ly)
			var reached := s + 1 <= step
			b.dot(p, dr, UI.OUTLINE)
			b.dot(p, dr - 1.4, col.darkened(0.25) if reached else Color(0.13, 0.12, 0.16))
			if reached:
				b.dot(p + Vector2(-1.2, -1.2), dr * 0.5, Color(col.lightened(0.3), 0.6))
			if s + 1 == step:
				b.arc(p, dr + 2.0, 0.0, TAU, 24, UI.GOLD, 1.6)
		b.flush(self)
		var fs := 13 if dr >= 7.0 else 10
		for s in n_steps:
			var p := Vector2(x + gap * s, ly)
			UI.draw_text(self, font, p + Vector2(-8, 4), str(s + 1), HORIZONTAL_ALIGNMENT_CENTER, 16, fs, UI.OUTLINE if s + 1 <= step else UI.DIM)


## A spell's little badge on a mark's page: the mark's emblem, or a lock
## for one not learned yet.
class SpellIcon extends Control:
	const UI := preload("res://scripts/ui/ui.gd")
	var col := Color.WHITE
	var affinity := ""
	var locked := false
	var index := 1

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x * 0.5 - 3.0
		if locked:
			var b := UI.Draw.Batch.new()
			b.dot(c, r + 1.6, UI.OUTLINE)
			b.dot(c, r, Color(0.1, 0.095, 0.13))
			b.arc(c, r - 2.0, 0.0, TAU, 28, Color(col, 0.25), 2.0)
			UI.lock_into(b, c, r * 0.62, Color(UI.FAINT, 0.95))
			b.flush(self)
		else:
			UI.draw_medallion(self, c, r, col, affinity, 1.0, 0, 0.35, false)
