@tool
extends Node2D
## A CHAIN OF OPENING ROOMS (the root of scenes/opening/*.tscn): its child
## rooms (opening_room.gd) are played left to right in the order they have
## in the scene tree, each joined to the next by a short passage through a
## door in its east wall. To reorder rooms, drag them up or down in the
## Scene panel; to resize one, change its Size in the Inspector.
##
## In the editor this node lays its rooms out the way the game will (so
## dragging a room on the canvas puts it straight back) and draws the
## passages between them. In the game it's only read (scene_rooms.gd).

const CELL := 40.0
## As training_rooms.gd LAYOUT: rock round the chain, the passage's length,
## the chain's height in tiles and the door's row (its two tiles).
const MARGIN := 2
const PASSAGE := 3
const ROWS := 14
const DOOR_ROW := 6

@export var title := "Rooms"


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(true)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		arrange()


## Puts each room where the game lays it (editor only).
func arrange() -> void:
	var x := MARGIN
	var moved := false
	for r in rooms():
		var sz: Vector2i = r.size_tiles
		var top := top_row(sz.y)
		var at := Vector2(x, top) * CELL
		if r.position != at:
			r.position = at
			moved = true
		x += sz.x + PASSAGE
	if moved:
		queue_redraw()


## The rooms, in play order.
func rooms() -> Array:
	var out: Array = []
	for c in get_children():
		if c.get_script() != null and c.has_method("is_opening_room"):
			out.append(c)
	return out


## The row a room `h` tiles tall starts on (centred in the chain).
static func top_row(h: int) -> int:
	return int(float(ROWS) * 0.5 - float(h) * 0.5)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var list := rooms()
	var x := MARGIN
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(MARGIN * CELL, -28), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.86, 0.45))
	for k in list.size():
		var sz: Vector2i = list[k].size_tiles
		x += sz.x
		if k < list.size() - 1:
			var hall := Rect2(Vector2(x, DOOR_ROW) * CELL, Vector2(PASSAGE, 2) * CELL)
			draw_rect(hall, Color(0.32, 0.3, 0.34))
			draw_rect(hall, Color(0.6, 0.55, 0.5), false, 2.0)
			x += PASSAGE
