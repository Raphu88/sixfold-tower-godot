@tool
extends Node2D
## ONE THING IN AN OPENING ROOM, on one tile (opening_room.gd): the mirror,
## the armory counter, a pillar, the campfire... Its kind is in the
## Inspector (kinds.gd SPOTS says what each does). Drag it: it stands on the
## tile it's over (the highlighted square), counted from the room's top-left.

const CELL := 40.0
const Kinds := preload("res://scripts/opening/kit/kinds.gd")

@export_enum("start", "pillar", "wall", "stand", "lamp", "mirror", "armory", "statue", "log", "antidote", "fire", "shrine", "partner", "archer", "foe", "post", "crafter", "bench") var kind := "pillar":
	set(v):
		kind = v
		queue_redraw()


func is_opening_spot() -> bool:
	return true


func _ready() -> void:
	if Engine.is_editor_hint():
		set_notify_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and Engine.is_editor_hint():
		queue_redraw()


## The tile it stands on, in its room's tiles.
func tile() -> Vector2i:
	return Vector2i(floori(position.x / CELL), floori(position.y / CELL))


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var info: Dictionary = Kinds.SPOTS.get(kind, {})
	var col: Color = info.get("color", Color.WHITE)
	var t := tile()
	var box := Rect2(Vector2(t) * CELL - position, Vector2(CELL, CELL))
	draw_rect(box, Color(col, 0.35))
	draw_rect(box, col, false, 2.0)
	var c := box.get_center()
	draw_circle(c, 13.0, col.darkened(0.3))
	var font := ThemeDB.fallback_font
	draw_string(font, c + Vector2(-6, 6), String(info.get("char", "?")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	draw_string(font, box.position + Vector2(0, -3), String(info.get("name", kind)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col.lightened(0.3))
