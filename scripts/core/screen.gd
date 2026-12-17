extends RefCounted
## The screen (main.screen): the camera that follows the climber (smoothly at
## any refresh rate) and shakes, its zoom, how big the interface is drawn, a
## phone's screen (kept fullscreen, kept at the phone's size when a
## controller takes over), and the dev readout of how fast the game runs.
## The camera node itself is main.camera.

const MenuScript := preload("res://scripts/ui/menu.gd")
const UI := preload("res://scripts/ui/ui.gd")
const RoomScript := preload("res://scripts/world/room.gd")
const AnimScript := preload("res://scripts/draw/anim.gd")

var main  # the game's root (main.gd)

## The camera's zoom (world px to view px) at World zoom Normal: on a
## computer, and on a phone (a 1.5x view, at 1.1).
## The view's own scale (the Interface size) is taken back out, so the
## world keeps its size whatever the interface's (see camera_zoom).
const CAMERA_ZOOM := 1.35
const PHONE_CAMERA_ZOOM := 1.5 * 1.1
# The climber's position at the last two physics ticks: the camera follows
# the point between them, as the drawing does (physics interpolation), so it
# glides at any screen refresh rate instead of jittering on 90/120 Hz screens.
var cam_prev := Vector2.ZERO
var cam_curr := Vector2.ZERO
var shake_amount := 0.0
var shake_ms := 0  # when the shake offset last changed
## A phone's screen: it keeps the phone's size (bigger interface, closer
## camera) whatever is in the hand, a controller too (so the screen doesn't
## jump when a controller connects). A phone or tablet browser, or a
## controller picked up after touch; a keyboard or mouse on a computer ends it.
var phone_screen := OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")
var stay_windowed := false  # the Fullscreen button took a phone out of fullscreen: leave it there
var _full_try_ms := -100000
## The dev readout (menu.gd's dev tools, hud.gd draws it): how fast the game
## runs and what's in the room. Frame time is real time, smoothed.
var frame_ms := 16.7
var _frame_us := 0
## In a browser: how sharp the game draws, lowered if frames come too slowly (web_res.gd).
var web_res = preload("res://scripts/core/web_res.gd").new()


func _init(m) -> void:
	main = m


## The camera follows the climber, zoomed in, but never past the walls
## (main._ready makes it; floor_grid.gd set_arena moves the limits).
func make_camera() -> void:
	var camera := Camera2D.new()
	main.camera = camera
	camera.zoom = Vector2.ONE * camera_zoom()
	camera.position = main.player.position
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.limit_left = int(main.room.position.x - main.WALL - 20.0)
	camera.limit_right = int(main.room.end.x + main.WALL + 20.0)
	camera.limit_top = int(main.room.position.y - RoomScript.WALL_FACE - main.WALL - 20.0)
	camera.limit_bottom = int(main.room.end.y + main.WALL + 70.0)  # room for the bond HUD
	cam_prev = main.player.position
	cam_curr = main.player.position
	main.add_child(camera)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # moved every frame, in update
	camera.make_current()


## Each frame (main._process, first): the frame time for the dev readout.
func time_frame() -> void:
	var now_us := Time.get_ticks_usec()
	if _frame_us > 0:
		frame_ms = lerpf(frame_ms, (now_us - _frame_us) / 1000.0, 0.1)
		web_res.frame((now_us - _frame_us) / 1000.0)  # (in a browser: draw less sharply if frames come too slowly)
	_frame_us = now_us


## Each frame in play (main._process): the camera glides after the climber,
## zooms, and shakes.
func update(delta: float) -> void:
	var camera: Camera2D = main.camera
	if main.player != null:
		camera.position = cam_prev.lerp(cam_curr, Engine.get_physics_interpolation_fraction())
	camera.zoom = Vector2.ONE * camera_zoom() * (main.pockets.far.zoom_k() if main.pockets != null and main.pockets.far != null else 1.0)  # (a pocket's journey stretches the view: pocket_far.gd)
	# A new shake offset at most 60 times a second, so a 120 Hz screen shakes
	# like a 60 Hz one instead of buzzing.
	var now_ms := Time.get_ticks_msec()
	if now_ms - shake_ms >= 16 or shake_amount <= 0.0:
		shake_ms = now_ms
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amount
	shake_amount = move_toward(shake_amount, 0.0, 30.0 * delta)


## The screen shakes (main.shake), unless Settings has Screen shake off.
func shake(amount: float) -> void:
	if not MenuScript.settings["shake"]:
		return
	shake_amount = maxf(shake_amount, amount * AnimScript.num("shake", "mult"))


func perf_lines() -> Array:
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	return [
		"%d fps  ·  frame %.1f ms  ·  %s" % [int(fps), frame_ms, web_res.describe()],
		"draw calls %d  ·  objects %d" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))],
		"nodes %d" % int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"monsters %d  ·  traps %d" % [main.enemies().size(), main.traps.size()],
		"lights %d  (one darkness layer, %s)" % [main.lighting.on_screen if main.lighting != null else 0, main.lighting.quality if main.lighting != null else ""],
	]


## Notes where the climber stands this tick, for the camera. A jump too big to
## be a step (a blink, a swap, a fall back out of a chasm) snaps instead of
## sliding across the room for a frame.
func track_player() -> void:
	if main.player == null:
		return
	var now: Vector2 = main.player.global_position
	if now.distance_to(cam_curr) > 64.0:
		main.player.reset_physics_interpolation()
		cam_curr = now
	cam_prev = cam_curr
	cam_curr = now


## Tests: start with two marks instead of a bondless first climb.
## The camera's zoom: the World zoom setting (closer on a phone), less the
## Interface size's scale (that already draws the view bigger).
func camera_zoom() -> float:
	var world := float(UI.WORLD_ZOOMS.get(str(MenuScript.settings.get("world_zoom", "normal")), 1.0))
	var want := PHONE_CAMERA_ZOOM * UI.PHONE_WORLD * world if phone_view() else CAMERA_ZOOM * world
	return want / maxf(main.get_tree().root.content_scale_factor, 0.01)


## How big the interface is drawn: the Interface size setting, bigger on a
## phone (ui.gd UI_SIZES). The root's content scale factor scales every view
## px; the camera takes it back out of the world (camera_zoom).
func apply_view_scale() -> void:
	if not main.is_inside_tree():
		return
	main.get_tree().root.content_scale_factor = UI.view_scale(str(MenuScript.settings.get("ui_size", "normal")), phone_view())


## Drawn at the phone's size: touch in use, or a phone's screen (phone_screen).
func phone_view() -> bool:
	return main.touch_active or phone_screen


## A phone in the browser stays fullscreen all the time: a tap (a gesture the browser accepts) takes it back if it left,
## say by a controller's Back. Not after the Fullscreen button left it.
func keep_fullscreen() -> void:
	if not OS.has_feature("web") or not phone_screen or stay_windowed:
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return
	var now := Time.get_ticks_msec()
	if now - _full_try_ms < 1000:
		return
	_full_try_ms = now
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
