extends RefCounted
## The screen keeps its size when a controller takes over from touch (the
## game must not shrink on a phone when a controller connects), and a
## computer's keyboard or mouse brings its own size back (main.gd phone_screen).

var t
var main


func run(smoke) -> void:
	t = smoke
	print("the screen keeps a phone's size with a controller")
	await t._fresh_main()
	main = t.main
	var phone0: bool = main.screen.phone_screen
	main.screen.phone_screen = false
	main.pad._set_active(false)
	main.touch._set_active(false)
	var desk: float = main.get_tree().root.content_scale_factor
	var desk_zoom: float = main.screen.camera_zoom()
	main.touch._set_active(true)
	var phone: float = main.get_tree().root.content_scale_factor
	var phone_zoom: float = main.screen.camera_zoom() * phone
	t._check(phone > desk, "(touch draws at the phone's size: %.2f, a computer %.2f)" % [phone, desk])
	main.pad._noticed(0)  # a controller button pressed
	await t._frames(2)
	t._check(main.pad_active and not main.touch_active, "(the controller takes over: its prompts)")
	t._check(main.get_tree().root.content_scale_factor == phone, "a controller on a touch screen keeps the phone's size (%.2f)" % main.get_tree().root.content_scale_factor)
	t._check(is_equal_approx(main.screen.camera_zoom() * main.get_tree().root.content_scale_factor, phone_zoom), "...and the camera stays as close")
	var key := InputEventKey.new()
	key.keycode = KEY_A
	key.physical_keycode = KEY_A
	key.pressed = true
	main.pad._input(key)
	await t._frames(2)
	t._check(not main.pad_active and main.get_tree().root.content_scale_factor == desk and is_equal_approx(main.screen.camera_zoom(), desk_zoom),
		"a computer's keyboard brings the computer's size back (%.2f)" % main.get_tree().root.content_scale_factor)
	main.screen.phone_screen = true
	main.screen.apply_view_scale()
	t._check(main.get_tree().root.content_scale_factor == phone, "a phone's browser draws at the phone's size with a controller from the start")
	main.screen.phone_screen = phone0
	main.pad._set_active(false)
	main.touch._set_active(false)
	main.screen.apply_view_scale()
