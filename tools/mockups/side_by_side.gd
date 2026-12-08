extends SceneTree
## A mockup for the owner to choose a look (not part of the game): puts the
## three pictures (current.png, tilted.png, isometric.png from the other
## scripts in tools/mockups/) side by side at half size in a 2x2 grid with
## labels, and saves side_by_side.png.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tools/mockups/side_by_side.gd -- out=<folder>

const UI := preload("res://scripts/ui/ui.gd")

const SHOTS := [["current.png", "Now"], ["tilted.png", "Tilted top-down"], ["isometric.png", "Isometric"]]
const NOTE := "Same room in all three.\n\nTilted top-down: the game as it is, with tall walls, soft shadows, colour falling off away from the lights, and glints.\n\nIsometric: a new diamond grid. Every drawing, the collisions, the movement and the touch controls would change."

var out := "user://mockups"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	_run.call_deferred()


func _run() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.045, 0.06)
	bg.size = Vector2(1280, 720)
	root.add_child(bg)
	for i in SHOTS.size():
		var img := Image.load_from_file(out.path_join(SHOTS[i][0]))
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(img)
		tr.position = Vector2((i % 2) * 640, (i / 2) * 360)
		root.add_child(tr)
		_label(SHOTS[i][1], tr.position + Vector2(10, 8), 22)
	var note := Label.new()
	note.text = NOTE
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.position = Vector2(680, 400)
	note.size = Vector2(560, 300)
	note.add_theme_font_size_override("font_size", 19)
	note.add_theme_color_override("font_color", Color(0.85, 0.8, 0.72))
	root.add_child(note)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out.path_join("side_by_side.png"))
	print("saved ", out.path_join("side_by_side.png"))
	quit(0)


func _label(text: String, at: Vector2, size: int) -> void:
	var plate := ColorRect.new()
	plate.color = Color(0, 0, 0, 0.6)
	plate.position = at - Vector2(6, 3)
	plate.size = Vector2(text.length() * size * 0.55 + 12, size + 10)
	root.add_child(plate)
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	root.add_child(l)
