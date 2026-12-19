@tool
extends Node2D
## A BAND ACROSS AN OPENING ROOM (opening_room.gd), from wall to wall: a pit
## to jump, spikes on a beat, an arrow volley to roll through, sapping mist,
## a chasm. Only its left-right place counts: drag it sideways. Its kind and
## numbers are in the Inspector (kinds.gd BANDS).

const CELL := 40.0
const Kinds := preload("res://scripts/opening/kit/kinds.gd")

@export_enum("pit", "spikes", "volley", "mist", "chasm") var kind := "pit":
	set(v):
		kind = v
		queue_redraw()
## Its width in px (a running jump clears about 60).
@export var width := 40.0:
	set(v):
		width = maxf(8.0, v)
		queue_redraw()
## Spikes: seconds a beat (they rise and drop once a beat).
@export var beat := 2.6
## Volleys: its place in the firing pattern (0 first).
@export var lane := 0
## Volleys: two volleys with the same pair number (0 or more) fire one
## after the other, so they're crossed with two rolls back to back; -1 none.
@export var pair := -1


func is_opening_band() -> bool:
	return true


func _ready() -> void:
	if Engine.is_editor_hint():
		set_notify_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and Engine.is_editor_hint():
		queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var h := 8 * CELL
	var p = get_parent()
	if p != null and p.get("size_tiles") != null:
		h = float(p.size_tiles.y) * CELL
	var info: Dictionary = Kinds.BANDS.get(kind, {})
	var col: Color = info.get("color", Color.WHITE)
	var r := Rect2(Vector2(-width * 0.5, -position.y), Vector2(width, h))
	draw_rect(r, Color(col, 0.7))
	draw_rect(r, col.lightened(0.4), false, 2.0)
	var font := ThemeDB.fallback_font
	draw_string(font, r.position + Vector2(2, 14), String(info.get("name", kind)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
