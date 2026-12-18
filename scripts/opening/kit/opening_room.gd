@tool
extends Node2D
## ONE ROOM OF THE OPENING (a child of an opening chain, opening_chain.gd).
## Its spots (opening_spot.gd: the mirror, a pillar, the fire...) and bands
## (opening_band.gd: a pit, a volley, the mist...) are its children: drag
## them where you want them. The game turns it into a room of the training
## floor's kind (scene_rooms.gd -> training_rooms.gd build) and plays it
## (opening_floor.gd); what has to be done in it is in opening_run.gd PARTS,
## by the room's id.

const CELL := 40.0
const Kinds := preload("res://scripts/opening/kit/kinds.gd")
const Chain := preload("res://scripts/opening/kit/opening_chain.gd")

## The room's name in the game's data (opening_run.gd PARTS use it). Keep it
## short, lower case, no spaces.
@export var id := "room"
## What the room is called (shown in the editor; the game may show it).
@export var title := "A room"
## Its size in tiles (40 px each). At most 14 tall.
@export var size_tiles := Vector2i(16, 8):
	set(v):
		size_tiles = Vector2i(clampi(v.x, 4, 60), clampi(v.y, 4, Chain.ROWS))
		queue_redraw()
## How you leave it: "door" (a door in its east wall that opens once the
## room's thing is done) or "none" (the last room).
@export_enum("door", "none") var exit := "door"
## The Entity's one line as you walk in (empty: says nothing).
@export_multiline var say := ""


func is_opening_room() -> bool:
	return true


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(true)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()


## The two rows (in this room's tiles) its east door is on, as the chain
## lays it (opening_chain.gd DOOR_ROW).
func door_rows() -> Vector2i:
	var top := Chain.top_row(size_tiles.y)
	return Vector2i(Chain.DOOR_ROW - top, Chain.DOOR_ROW - top + 1)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var px := Vector2(size_tiles) * CELL
	draw_rect(Rect2(Vector2.ZERO, px), Color(0.24, 0.22, 0.26))
	for x in range(1, size_tiles.x):
		draw_line(Vector2(x * CELL, 0), Vector2(x * CELL, px.y), Color(1, 1, 1, 0.06))
	for y in range(1, size_tiles.y):
		draw_line(Vector2(0, y * CELL), Vector2(px.x, y * CELL), Color(1, 1, 1, 0.06))
	draw_rect(Rect2(Vector2.ZERO, px), Color(0.62, 0.56, 0.5), false, 4.0)
	# The west door (from the room before) and the east door (to the next).
	var dr := door_rows()
	var door := Color(0.9, 0.7, 0.4)
	draw_line(Vector2(0, dr.x * CELL), Vector2(0, (dr.y + 1) * CELL), door.darkened(0.4), 6.0)
	if exit == "door":
		draw_line(Vector2(px.x, dr.x * CELL), Vector2(px.x, (dr.y + 1) * CELL), door, 6.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(4, -8), "%s  (%s)" % [title, id], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.9, 0.8))
	if say != "":
		draw_string(font, Vector2(4, px.y + 20), "\"%s\"" % say, HORIZONTAL_ALIGNMENT_LEFT, px.x - 8, 14, Color(0.75, 0.85, 1.0, 0.8))
