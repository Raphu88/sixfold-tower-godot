extends Button
## An inventory slot: a square button with its icon drawn in code. The one
## in hand (or the quick item) is gilded; empty slots are dim; planned ones
## are locked.

const Vessel := preload("res://scripts/items/vessel.gd")
const Art := preload("res://scripts/draw/icon_art.gd")
const ItemPool := preload("res://scripts/items/item_pool.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const UI := preload("res://scripts/ui/ui.gd")

var kind := ""  # gear, item, heir, rune or floor
var id := ""
var slot_id := ""  # heirlooms: the slot
var on := false
var picked := false  # its details are showing
var empty := false
var locked := false
var count := -1
var tint := Color.WHITE
var corner := ""  # a small label in the top left (the weapon key)
var rec = null  # gear: the record, so wear shows (cracks and a condition bar)
var slot_name := ""  # gear and heirlooms: shown faintly in an empty slot
var wear := -1.0  # a Common piece's condition, 0 to 1 (-1: doesn't wear)
var kept := false  # gear you wear that is also your heirloom
var price := 0  # the train's store: a price, drawn as a gem and a number
var price_kind := ""
var price_ok := true  # false: you can't pay it (the number is red)
var better := 0  # the Loadout and store: +1 beats what you'd wear (a green up arrow), -1 worse (red, down)
var tag := ""  # a small tag in the bottom left ("Pack", "Set": where a worn piece comes from)
var line := ""  # a row of a list (the store's, store_page.gd): its name, drawn beside the icon, the price and arrow at its right

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	var normal := UI.slot(on)
	var hover := UI.slot(on)
	hover.bg_color = hover.bg_color.lightened(0.06)
	hover.border_color = UI.GOLD if on else Color(UI.GOLD, 0.45)
	if kind == "floor":
		normal.border_color = Color(UI.GOLD, 0.6)
		normal.set_border_width_all(1)
		normal.draw_center = true
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", hover)
	add_theme_stylebox_override("disabled", normal)
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = UI.GOLD
	f.set_border_width_all(2)
	f.set_corner_radius_all(7)
	f.set_expand_margin_all(3)
	add_theme_stylebox_override("focus", f)

func _draw() -> void:
	if line != "":
		_draw_row()
		return
	# A slot's name is a label (the gothic face); counts and prices are
	# numbers (tabular figures).
	var font := UI.font("mono")
	var label := UI.font("display")
	var c := size / 2.0
	var s := size.x * 0.33
	# Gear better than Common glows in its rarity's colour (the icon draws
	# the glow) and has a faint edge of it; anything else gets a soft
	# inner light in its own colour.
	var fancy: bool = rec != null and kind in ["gear", "heir", "floor"] and Gear.rarity(rec) != "common"
	if not empty and not locked and not fancy:
		var b := UI.Draw.Batch.new()
		Art.soft(b, c, size.x * 0.5, Color(tint if kind != "item" else Items.color(id), 0.26 if on else 0.17))
		b.flush(self)
	if picked:
		draw_rect(Rect2(Vector2(4, size.y - 4), Vector2(size.x - 8, 2)), Color(UI.GOLD, 0.85))
	if fancy:
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(Gear.rarity_color(rec), 0.45), false, 1.0)
	if locked:
		UI.draw_lock(self, c + (Vector2(0, -5) if slot_name != "" else Vector2.ZERO), s * 0.7, Color(UI.FAINT, 0.8))
		if slot_name != "":
			UI.draw_text(self, label, Vector2(0, size.y - 6.0), slot_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(UI.FAINT, 0.9))
		return
	match kind:
		"gear", "heir", "floor":
			if id != "" or (kind == "gear" and not empty):
				Gear.draw_icon(self, rec if rec != null else id, c, s, tint if not empty else Color(tint, 0.3))
			elif slot_name != "":
				UI.draw_text(self, label, Vector2(0, c.y + 5.0), slot_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(UI.FAINT, 0.9))
			else:
				draw_arc(c, s * 0.55, 0.0, TAU, 24, Color(UI.FAINT, 0.45), 1.5, true)
			if wear >= 0.0:
				var wb := UI.Draw.Batch.new()
				UI.wear_into(wb, Rect2(Vector2(6, size.y - 8), Vector2(size.x - 12, 3)), wear)
				wb.flush(self)
			if rec != null and not empty and ItemPool.has_pool(rec):
				# An essence item's own pool (item_pool.gd): a small flat bar along the top.
				ItemPool.draw_bar(self, Rect2(Vector2(14, 3), Vector2(size.x - 28, 3)), rec)
			if kept:
				var kb := UI.Draw.Batch.new()
				UI.gem_into(kb, Vector2(size.x - 8, 8), 3.5, UI.GOLD)
				kb.flush(self)
		"item":
			Items.draw_icon(self, id, c + Vector2(0, -1), s, 1.0 if count > 0 else 0.22)
			if count >= 0:
				var t := str(count)
				var fs := 16
				var at := Vector2(size.x - 6.0 - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, size.y - 6.0)
				draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
				UI.draw_text(self, font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.GOLD if on else (UI.TEXT if count > 0 else UI.FAINT))
		"belt":
			for k in 8:
				var a0 := TAU * k / 8.0
				draw_arc(c, s * 0.55, a0, a0 + TAU / 16.0, 4, Color(UI.FAINT, 0.5), 1.5, true)
		"rune":
			Items.draw_rune_icon(self, tint, c, s)
		"vessel":  # (id: the vessel's code, vessel.gd)
			Vessel.draw_icon(self, c + Vector2(0, -1), s, Vessel.decode(id))
		"crystal":
			Items.draw_crystal_icon(self, tint, c, s, 1.0 if count > 0 else 0.22)
			if count > 0:
				var t := str(count)
				var at := Vector2(size.x - 5.0 - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, size.y - 5.0)
				draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9))
				UI.draw_text(self, font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.TEXT)
	if corner != "":
		UI.draw_text(self, font, Vector2(5, 13), corner.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.GOLD if on else UI.DIM)
	if on and kind == "item":
		# The quick item: a small gilt-edged tag in the bottom left.
		var qw := label.get_string_size("Quick", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
		var qr := Rect2(Vector2(3, size.y - 15.0), Vector2(qw, 12.0))
		draw_style_box(UI.box(Color(UI.VOID, 0.85), Color(UI.GILT, 0.7), 3), qr)
		UI.draw_text(self, label, Vector2(qr.position.x + 4.0, qr.end.y - 2.5), "Quick", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.GILT_HI)
	if kind == "floor":
		UI.draw_text(self, label, Vector2(5, 14), "New", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.GOLD)
	if better != 0 and not empty:
		var ab := UI.Draw.Batch.new()
		ab.dot(Vector2(size.x - 9, 9), 6.0, Color(UI.VOID, 0.75))
		UI.arrow_into(ab, Vector2(size.x - 9, 9), 4.2, better > 0, UI.GOOD if better > 0 else UI.BAD)
		ab.flush(self)
	if tag != "":
		var tw := label.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
		var trect := Rect2(Vector2(3, size.y - 15.0), Vector2(tw, 12.0))
		draw_style_box(UI.box(Color(UI.VOID, 0.85), Color(UI.GILT, 0.6), 3), trect)
		UI.draw_text(self, label, Vector2(trect.position.x + 4.0, trect.end.y - 2.5), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.GILT_HI)
	if price > 0:
		var gb := UI.Draw.Batch.new()
		if price_kind == "any":  # (train.gd ANY: any kind: a gold gem flanked by two small ones)
			UI.gem_into(gb, Vector2(6, 11), 3.0, Essence.color("fire"))
			UI.gem_into(gb, Vector2(12, 11), 3.0, Essence.color("water"))
			UI.gem_into(gb, Vector2(9, 7), 4.0, UI.GOLD)
		else:
			UI.gem_into(gb, Vector2(9, 9), 4.5, Essence.color(price_kind))
		gb.flush(self)
		var pt := str(price)
		draw_string_outline(font, Vector2(16, 14), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9))
		UI.draw_text(self, font, Vector2(16, 14), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.TEXT if price_ok else UI.BAD)


## A row of a list: the icon in a square at the left (its count over
## it), the name, then a tag ("Handy", "Best"), the price and the
## better-or-worse arrow at the right.
func _draw_row() -> void:
	var font := UI.font("mono")
	var label := UI.font("display")
	var h := size.y
	var c := Vector2(h * 0.5, h * 0.5)
	var s := h * 0.32
	var fancy: bool = rec != null and kind == "gear" and Gear.rarity(rec) != "common"
	var b := UI.Draw.Batch.new()
	if not empty:
		Art.soft(b, c, h * 0.45, Color(tint if kind != "item" else Items.color(id), 0.2))
	b.flush(self)
	if picked:
		draw_rect(Rect2(Vector2(4, h - 3), Vector2(size.x - 8, 2)), Color(UI.GOLD, 0.85))
	if fancy:
		draw_rect(Rect2(Vector2(2, 2), Vector2(h - 4, h - 4)), Color(Gear.rarity_color(rec), 0.45), false, 1.0)
	match kind:
		"gear":
			if not empty:
				Gear.draw_icon(self, rec if rec != null else id, c, s, tint)
			else:
				draw_arc(c, s * 0.55, 0.0, TAU, 20, Color(UI.FAINT, 0.45), 1.5, true)
		"item":
			Items.draw_icon(self, id, c + Vector2(0, -1), s, 1.0)
			if count > 0:
				var t := str(count)
				var at := Vector2(h - 4.0 - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, h - 4.0)
				draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.9))
				UI.draw_text(self, font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.GOLD)
	var right := size.x - 6.0
	var mid := h * 0.5
	if better != 0 and not empty:
		var ab := UI.Draw.Batch.new()
		UI.arrow_into(ab, Vector2(right - 6.0, mid), 5.0, better > 0, UI.GOOD if better > 0 else UI.BAD)
		ab.flush(self)
		right -= 16.0
	if price > 0:
		var pt := str(price)
		var pw := font.get_string_size(pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		UI.draw_text(self, font, Vector2(right - pw, mid + 5.0), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.TEXT if price_ok else UI.BAD)
		right -= pw + 4.0
		var gb := UI.Draw.Batch.new()
		if price_kind == "any":
			UI.gem_into(gb, Vector2(right - 9.0, mid + 2.0), 2.6, Essence.color("fire"))
			UI.gem_into(gb, Vector2(right - 3.0, mid + 2.0), 2.6, Essence.color("water"))
			UI.gem_into(gb, Vector2(right - 6.0, mid - 2.0), 3.6, UI.GOLD)
		else:
			UI.gem_into(gb, Vector2(right - 5.0, mid), 4.2, Essence.color(price_kind))
		gb.flush(self)
		right -= 14.0
	if tag != "":
		var tw := label.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
		var trect := Rect2(Vector2(right - tw, mid - 7.0), Vector2(tw, 13.0))
		draw_style_box(UI.box(Color(UI.VOID, 0.85), Color(UI.GILT, 0.6), 3), trect)
		UI.draw_text(self, label, Vector2(trect.position.x + 4.0, trect.end.y - 3.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.GILT_HI)
		right -= tw + 4.0
	var x := h + 4.0
	var room := maxf(right - x - 2.0, 20.0)
	var col: Color = UI.FAINT if empty else (Gear.rarity_color(rec).lightened(0.25) if fancy else UI.TEXT)
	var body := UI.font("body")
	var fs := UI.fit_floor(body, line, 15, room, 11)
	if body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room:
		UI.draw_text(self, body, Vector2(x, mid + 5.0), line, HORIZONTAL_ALIGNMENT_LEFT, room, fs, col)
	else:
		# A long name ("Fine Padded Armor of the Lantern" beside a price, an
		# arrow and a tag) wraps onto two lines, smaller if it must, then
		# three, so every letter shows (the hover help names it in full too).
		var most := 2
		var fs2 := 12
		while fs2 > UI.FIT_FLOOR and _row_lines(body, line, room, fs2) > most:
			fs2 -= 1
		if _row_lines(body, line, room, fs2) > most:
			most = 3
		var lh := body.get_height(fs2)
		var n := mini(_row_lines(body, line, room, fs2), most)
		var top := mid - lh * n * 0.5 + body.get_ascent(fs2)
		UI.draw_text_lines(self, body, Vector2(x, top), line, HORIZONTAL_ALIGNMENT_LEFT, room, fs2, most, col)

## How many lines a row's name takes wrapped to `room` at size `fs`.
func _row_lines(f: Font, text: String, room: float, fs: int) -> int:
	return maxi(1, int(round(f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, fs).y / maxf(f.get_height(fs), 1.0))))


## The big icon at the top of the inventory's details (and the record's heirlooms).
class SlotIcon extends Control:
	const Gear := preload("res://scripts/items/gear.gd")
	const Items := preload("res://scripts/items/items.gd")
	const UI := preload("res://scripts/ui/ui.gd")
	var kind := ""
	var id := ""
	var rec = null  # gear: the record (wear shows as cracks)
	var tint := Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x * 0.5
		var b := UI.Draw.Batch.new()
		b.dot(c, r, UI.OUTLINE)
		b.dot(c, r - 1.5, Color(0.11, 0.1, 0.14))
		if kind != "lock" and kind != "empty" and kind != "heir":
			UI.glow_into(b, c, r * 0.95, tint if kind != "item" else Items.color(id), 0.9)
		b.arc(c, r - 1.5, PI * 1.05, PI * 1.6, 10, Color(1, 1, 1, 0.12), 1.5)
		b.flush(self)
		var s := size.x * 0.33
		match kind:
			"gear":
				Gear.draw_icon(self, rec if rec != null else id, c, s, tint)
			"item":
				Items.draw_icon(self, id, c, s)
			"rune":
				Items.draw_rune_icon(self, tint, c, s)
			"vessel":
				Vessel.draw_icon(self, c, s, Vessel.decode(id))
			"crystal":
				Items.draw_crystal_icon(self, tint, c, s)
			"lock":
				UI.draw_lock(self, c, s * 0.7, UI.FAINT)
			_:
				draw_arc(c, s * 0.55, 0.0, TAU, 24, Color(UI.FAINT, 0.5), 1.5, true)


## A small arrow beside a compared number: up (better) or down (worse).
class CompareArrow extends Control:
	const UI := preload("res://scripts/ui/ui.gd")
	var up := true
	var tint := Color.WHITE

	func _draw() -> void:
		var b := UI.Draw.Batch.new()
		UI.arrow_into(b, size / 2.0, minf(size.x, size.y) * 0.45, up, tint)
		b.flush(self)
