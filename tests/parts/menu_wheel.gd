extends RefCounted
## The mouse wheel scrolls every menu that scrolls (scroller.gd, menu_input.gd
## scroll): every page and every train car is opened at a computer's size, and
## wherever a list or page has more than fits, a notch of the wheel over it
## must move it. Run by smoke_test.gd (_part_tests).

var t
var main
var menu


func _check(ok: bool, what: String) -> void:
	t._check(ok, "menu wheel: " + what)


func run(smoke) -> void:
	t = smoke
	await t._fresh_main()
	main = t.main
	menu = main.menu
	main.profile.saving = false
	main.dev.grant_test_bonds()
	main.profile.regarded = true
	main.first_climb = false
	main.touch._set_active(false)
	var was: Vector2i = t.root.size
	t.root.size = Vector2i(1280, 720)
	main.screen.apply_view_scale()
	await t._frames(3)
	var pages := ["title", "pause", "settings", "controls", "library", "climber", "inventory", "dev", "data", "talk", "loadout", "stash", "climbers"]
	for p in pages:
		menu.close()
		await t._frames(2)
		menu.open(p)
		await _try(p)
	# The climber screen's every tab.
	if menu.climber_page.has_method("tabs"):
		for tab in menu.climber_page.tabs():
			menu.climber_tab = tab[0]
			menu.open("climber")
			await _try("climber:" + str(tab[0]))
	# Every car of the train.
	for car in preload("res://scripts/train/train.gd").CARS:
		menu.train_car = car[0]
		menu.open("train")
		await _try("train:" + car[0])
	menu.close()
	t.root.size = was
	main.screen.apply_view_scale()
	await t._frames(2)


## Every list or page on screen with more than fits: a notch of the wheel
## over its middle moves it (or one inside it, under the pointer).
func _try(name: String) -> void:
	await t._frames(6)
	var tried := 0
	for n in menu.find_children("*", "ScrollContainer", true, false):
		var sc: ScrollContainer = n
		if not is_instance_valid(sc) or not sc.is_visible_in_tree() or sc.size.y < 40.0:
			continue
		var bar := sc.get_v_scroll_bar()
		if bar.max_value - bar.page <= 4.0:
			continue
		var r := sc.get_global_rect().intersection(t.root.get_visible_rect())
		if r.size.y < 20.0:
			continue
		sc.scroll_vertical = 0
		await t._frames(2)
		var before := _positions()
		var at := r.get_center()
		t._mouse_button(at, MOUSE_BUTTON_WHEEL_DOWN, true)
		await t._frames(1)
		t._mouse_button(at, MOUSE_BUTTON_WHEEL_DOWN, false)
		await t._wait(0.3)
		var moved := false
		var after := _positions()
		for k in after:
			if before.has(k) and after[k] != before[k]:
				moved = true
		_check(moved, "%s: the wheel over %s (%s) scrolls it" % [name, sc.name, r])
		tried += 1
		if tried >= 3:
			break


func _positions() -> Dictionary:
	var out := {}
	for n in menu.find_children("*", "ScrollContainer", true, false):
		out[n.get_instance_id()] = n.scroll_vertical
	return out
