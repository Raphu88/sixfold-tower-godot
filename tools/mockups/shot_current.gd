extends SceneTree
## A mockup for the owner to choose a look (not part of the game): a real
## in-game picture of an ordinary Wyvern tower room as the game draws it now,
## with the climber, a few monsters, a chest, a light and props, the HUD
## hidden. tools/mockups/shot_tilted.gd draws the same room with a depth pass
## on top, tools/mockups/shot_iso.gd redraws it isometric.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tools/mockups/shot_current.gd -- out=<folder>
## It also writes room.json beside the picture (the room, the camera, where
## everything stands) for the isometric mockup. (shot_tilted.gd saves this
## same picture too, in the same run as its own.)

const Scene := preload("res://tools/mockups/scene_setup.gd")

var out := "user://mockups"


func _init() -> void:
	load("res://scripts/core/test_run.gd").begin()
	Engine.set_meta("sixfold_test", true)
	load("res://scripts/draw/anim.gd").ambient_on = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var main = await Scene.build(self)
	if main == null:
		quit(1)
		return
	await Scene.aim_at_room(self, main)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out.path_join("current.png"))
	Scene.save_info(main, out.path_join("room.json"))
	print("saved ", out.path_join("current.png"))
	quit(0)
