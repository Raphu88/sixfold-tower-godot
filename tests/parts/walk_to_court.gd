extends RefCounted
## The opening with its walks (city_walk.gd; start_pages.gd "home", "intro"
## and "walk"): a new climber's start asks where you grew up first, then the
## Entity tells the story in pictures (opening.gd) broken up by three short
## walks through that city, in city_walk.gd ORDER: the market (the lamps
## light; you learn to walk; the overlook's tower), the parade (a cart breaks
## loose from it, its lane flashing, and waits for your roll while you're in
## its way; the crowd is packed too deep to see over, so you hop up on the
## fountain's rim and the view lifts over their heads), and the gates (the
## Entity beside you; walk in or Go in for the court of the city chosen).
## Each line is set off once; Skip (or Esc, Start) goes on to the court at
## any time, Back to the picture before; the title's "The opening" plays it
## too and ends on the title; with the walks turned off the six pictures play
## as before. Keys, a controller (real joypad events: the stick, the d-pad,
## A, B and Start, as the menu pauses the game) and touch (the walk's own
## stick and buttons), the prompts for each, the story music and a gong a
## picture, and no banned words. Run by smoke_test.gd (_part_tests); `t` is
## the smoke test.

const StartPages := preload("res://scripts/story/start_pages.gd")
const CityWalk := preload("res://scripts/story/city_walk.gd")
const Court := preload("res://scripts/story/court.gd")
const NewStart := preload("res://scripts/story/new_start.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Music := preload("res://scripts/core/music.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Controls := preload("res://scripts/core/controls.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const DT := 1.0 / 30.0

var t
var main
var menu
var w


func run(smoke) -> void:
	t = smoke
	print("the opening's walks: the city first, then the story with its walks to the Noble's gates")
	await t._fresh_main()
	main = t.main
	menu = main.menu
	w = menu.walk
	main.touch._set_active(false)
	main.pad._set_active(false)
	_words()
	await _city_first()
	await _the_story()
	await _skip_and_back()
	await _controller()
	await _touch()
	await _replay_and_pictures()
	_release()
	w.set_process(true)
	StartPages.reset()
	menu.close()
	main.touch._set_active(false)
	main.pad._set_active(false)
	await t._frames(2)


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _release() -> void:
	for a in ["move_right", "move_left", "move_up", "move_down", "jump", "roll", "pause"]:
		Input.action_release(a)


func _buttons() -> Array:
	return menu.box.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())


func _button_with(meta: String) -> Button:
	for b in _buttons():
		if b.has_meta(meta):
			return b
	return null


## Steps the walk by hand (fast: no waiting on the clock) for `secs`, holding `hold`.
func _go(secs: float, hold := "") -> void:
	if hold != "":
		Input.action_press(hold)
	for i in int(secs / DT):
		w.step(DT)
		if w.ended:
			break
	if hold != "":
		Input.action_release(hold)


## Walks right until x reaches `x` (or `secs` run out).
func _walk_to(x: float, secs := 40.0) -> void:
	Input.action_press("move_right")
	var n := 0
	while w.pos.x < x and n < int(secs / DT) and not w.ended:
		w.step(DT)
		n += 1
	Input.action_release("move_right")


## On to the walk `seg` from where the story is (by its Next buttons); the
## walk is stepped by hand from there.
func _next_to_walk(seg: String) -> void:
	for i in 8:
		if menu.page == "walk" and w.segment == seg:
			break
		var nx := _button_with("intro_next")
		if nx == null:
			break
		nx.pressed.emit()
		await t._frames(2)
	w.set_process(false)


func _words() -> void:
	print("the opening's walks: their words and order")
	var says: Dictionary = CityWalk.SAYS
	var text := JSON.stringify(says) + JSON.stringify(CityWalk.TEXT)
	var bad := BANNED.filter(func(b): return text.to_lower().contains(b))
	_check(says.size() >= 6 and says.values().all(func(l): return String(l[1]).length() > 20 and String(l[0]).length() > 5 and not String(l[1]).contains("[")), "the walks' lines are all written (%d)" % says.size())
	_check(bad.is_empty() and not text.contains("{they}") and not text.contains("{them}"), "no banned words, and no pronouns (they're chosen later, at court) %s" % [bad])
	var order: Array = CityWalk.ORDER
	var pics: Array = order.filter(func(it): return not (it is String))
	var walks: Array = order.filter(func(it): return it is String)
	_check(pics == range(NewStart.INTRO.size()) and walks == ["market", "parade", "gates"] and not (order[0] is String) and order[order.size() - 1] == "gates",
		"the story's six pictures in order, broken up by the three walks, ending at the gates (%s)" % [order])
	_check(String(says["market"][1]).contains("Crystals from the towers light every lamp") and String(says["overlook"][1]).contains("{tower}") and String(says["gates"][1]).contains("gates"),
		"the market's lamps, the tower on the horizon, the gates")
	_check(CityWalk.read_time("market") >= float(CityWalk.WALK["read_min"]) and CityWalk.read_time("view") <= float(CityWalk.WALK["read_max"]), "each line stays long enough to read")
	_check(Help.HELP.has("start:walk_skip") and Help.HELP.has("start:walk_back") and Help.HELP.has("start:walk_go") and Entity.TIPS.has("walk") and String(Entity.TIPS["walk"]["more"]).contains("roll"),
		"the Entity explains the walks (its tip and topic) and their buttons")
	_check(Stations.STATIONS.all(func(st): return CityWalk.STYLES.has(String(st["id"]))), "every city has its own look")
	var roll := _roll_reach()
	_check(roll > CityWalk.LANE_W + CityWalk.R * 0.5 + 2.0, "one roll clears the cart's lane from its middle (%.0f)" % roll)


static func _roll_reach() -> float:
	var C = load("res://scripts/combat/combat.gd")
	return float(C.CLIMBER["roll_time"]) * float(C.CLIMBER["roll_speed"])


func _city_first() -> void:
	print("the opening's walks: where you grew up, first")
	main.profile.created = false
	StartPages.begin_start(menu)
	await t._frames(3)
	var cities: Array = _buttons().filter(func(b): return b.has_meta("city"))
	_check(menu.page == "home" and w.visible and w.mode == "preview" and not menu.shade.visible and not menu.backdrop.visible and not menu.court_view.visible,
		"a new climber begins with the Entity asking where you grew up, over that city's overlook (%s)" % menu.page)
	_check(cities.size() == Stations.STATIONS.size() and cities.all(func(b): return not Help.missing(b) and String(b.get_meta("help_desc", "")).contains(String(Stations.station(Court.home_station({"home": String(b.get_meta("city"))}))["noble"]))),
		"one button a city, its Noble named in its help")
	_check(Music.place_of(main) == "story" and Music.ambience_place(main) == "title", "the city question plays the story music, no ambience")
	var wy: Button = null
	for b in cities:
		if String(b.get_meta("city")) == "wyvern":
			wy = b
	if wy != null:
		wy.focus_entered.emit()
		await t._frames(1)
	_check(w.city == "wyvern" and w.mode == "preview", "moving onto a city shows its overlook behind the question")
	if wy != null:
		wy.pressed.emit()
	await t._frames(3)
	_check(menu.page == "intro" and StartPages.line == 0 and menu.opening.visible and not w.visible and StartPages.picks.get("home", "") == "wyvern",
		"choosing it begins the story: the first picture (%s)" % menu.page)
	_check(Music.place_of(main) == "story", "the story music plays")


func _the_story() -> void:
	print("the opening's walks: the pictures and the walks, in order")
	var nx := _button_with("intro_next")
	_check(nx != null and _button_with("intro_skip") != null, "a picture: Next and Skip (the words wait for Next)")
	var A = main.audio
	if A != null:
		A.set_mood(A.director.update(main, 0.5), 0.0)  # (the music's director, at once: tests/parts/opening.gd does the same)
	await t._frames(4)
	_check(A == null or A.toll_at == 0, "a gong as the first picture shows (%s)" % [A.toll_at if A != null else "-"])
	await _next_to_walk("market")
	_check(menu.page == "walk" and w.segment == "market" and w.mode == "walk" and w.city == "wyvern" and not menu.center.visible and w.visible,
		"after the second picture, the first walk: the market of the city chosen (%s %s)" % [menu.page, w.segment])
	_check(Music.place_of(main) == "story", "the walks play the story music")
	_check(w.prompt() == String(CityWalk.TEXT["walk_keys"]) and w.prompt_l.text.contains("WASD"), "first, the prompt to walk, with the keys (%s)" % w.prompt_l.text)
	await _go(0.5)
	_check(w.said.has("market") and w.line == "market" and w.bubble != null and String(w.bubble.get_meta("walk_line", "")) == "market", "the lamps light and the Entity says so")
	await _walk_to(CityWalk.OVERLOOK_AT + 20.0)
	_check(w.said.has("overlook") and w.moved > 90.0 and w.prompt() == "", "the overlook sets off the tower's line (and the walk's prompt has gone)")
	_check(w.line_text("overlook").contains("the Wyvern's Tower") and not w.line_text("overlook").contains("{"), "the tower named is the city's own")
	await _walk_to(float(CityWalk.SEGMENTS["market"]["to"]) + 10.0)
	await _go(2.0, "move_right")
	if A != null:
		A.set_mood(A.director.update(main, 0.5), 0.0)
	await t._frames(4)
	_check(menu.page == "intro" and StartPages.line == 2, "walking on past the overlook: the third picture, the Turning (%s %d)" % [menu.page, StartPages.line])
	_check(A == null or A.toll_at == 2, "...with its gong")
	# The parade.
	await _next_to_walk("parade")
	_check(menu.page == "walk" and w.segment == "parade" and w.said.has("parade") and w.pos == CityWalk.SEGMENTS["parade"]["start"], "the next walk: the parade")
	await _walk_to(CityWalk.LANE_X - CityWalk.LANE_W - 60.0)
	_check(w.cart_t >= 0.0 and w.said.has("cart"), "coming near its lane, the cart breaks loose: the shout and the line")
	await _walk_to(CityWalk.LANE_X)
	var y0: float = w.pos.y
	await _go(2.5)
	_check(CityWalk.in_lane(w.pos.x) and w.cart_held and not w.dodged and w.cart_y < w.pos.y and w.prompt() == String(CityWalk.TEXT["roll"]),
		"standing in its way, it bears down and waits for the roll, the prompt up (%.0f / %.0f)" % [w.cart_y, w.pos.y])
	var x0: float = w.pos.x
	await _go(0.5, "move_right")
	_check(CityWalk.in_lane(w.pos.x) and w.pos.x - x0 < 30.0, "...walking is slowed as it bears down (%.0f)" % (w.pos.x - x0))
	w.press("roll")
	await _go(0.4)
	_check(w.rolled and not CityWalk.in_lane(w.pos.x) and absf(w.pos.y - y0) < 4.0, "a roll carries you out of its lane, across it")
	await _go(1.5)
	_check(w.dodged and w.said.has("rolled") and w.line == "rolled", "it careers on by, and the Entity says so at once")
	# The crowd packed across the street's end: no way through.
	await _walk_to(CityWalk.PACKED_X + 40.0, 8.0)
	_check(w.pos.x < CityWalk.PACKED_X and not w.ended, "the crowd is packed across the street's end (%.0f)" % w.pos.x)
	_check(w.said.has("fountain") and w.prompt() == String(CityWalk.TEXT["jump"]), "by the fountain: hop up on its rim (%s)" % w.prompt())
	# A jump away from the fountain is a plain hop.
	w.pos = Vector2(CityWalk.FOUNTAIN.x - CityWalk.BASIN.x - 120.0, 120.0)
	w.press("jump")
	await _go(0.6)
	_check(not w.up and not w.jumped, "a jump far from the fountain is a hop in place")
	w.pos = Vector2(CityWalk.FOUNTAIN.x - CityWalk.BASIN.x - 16.0, CityWalk.FOUNTAIN.y)
	w.press("jump")
	await _go(0.6)
	_check(w.up and w.jumped and w.said.has("view") and w.line == "view" and CityWalk.basin_d(w.pos) < 1.05, "a jump near it lands on the rim: the parade over the crowd")
	await _go(1.5)
	_check(w.view_k > 0.9 and w.cam.y < -30.0, "the view lifts over their heads (%.2f, %.0f)" % [w.view_k, w.cam.y])
	await _go(0.4, "move_right")
	_check(not w.ended and w.up and w.leaving < 0.0, "...and you watch a moment before walking on")
	await _go(1.0)
	_check(w.prompt() == String(CityWalk.TEXT["walk_on"]), "then the prompt to walk on")
	await _go(1.5, "move_right")
	await t._frames(4)
	_check(menu.page == "intro" and StartPages.line == 3, "walking on: the fourth picture, why people climb (%s %d)" % [menu.page, StartPages.line])
	_check(w.said.values().all(func(n): return int(n) == 1), "each line was set off once")
	# The last walk, to the gates.
	await _next_to_walk("gates")
	_check(StartPages.line == 5 and menu.page == "walk" and w.segment == "gates" and w.said.has("gates") and w.entity_t >= 0.0, "after the sixth picture the last walk: the gates, the Entity beside you now")
	await _walk_to(CityWalk.GATES_OPEN + 10.0)
	await _go(0.1)
	_check(w.gate_t >= 0.0 and w.go_b.visible and w.prompt() == String(CityWalk.TEXT["gates"]), "the gates open: Go in, and the prompt to walk in")
	await _walk_to((CityWalk.GATE.x + CityWalk.GATE.y) * 0.5)
	await _go(3.0, "move_up")
	await t._frames(3)
	_check(menu.page == "court" and Court.step == "greet" and menu.court_view.visible and menu.court_view.station == "wyvern" and not w.visible,
		"walking through the gates: the Noble's court, in the city chosen first (%s, %s)" % [menu.page, menu.court_view.station])
	_check(not NewStart.opening_due(), "...and the opening counts as seen")
	menu.go_back()
	await t._frames(2)
	_check(menu.page == "home", "Back from the Noble's greeting: the city question")


func _skip_and_back() -> void:
	print("the opening's walks: Skip, Esc and Back")
	StartPages.choose_home(menu, "kraken")
	await t._frames(2)
	StartPages.go_step(menu, StartPages.order().find("market"))
	await t._frames(2)
	w.set_process(false)
	_check(menu.page == "walk" and w.city == "kraken" and w.pos == CityWalk.START and not w.said.has("overlook"), "choosing again walks again, from the market")
	_check(w.skip_b.is_visible_in_tree() and w.back_b.is_visible_in_tree() and not Help.missing(w.skip_b) and w.skip_b.text.contains("Esc"), "Skip (with its key) and Back are there")
	w.back_b.pressed.emit()
	await t._frames(2)
	_check(menu.page == "intro" and StartPages.line == 1, "Back from a walk: the picture before it (%s %d)" % [menu.page, StartPages.line])
	menu.go_back()
	await t._frames(2)
	menu.go_back()
	await t._frames(2)
	_check(menu.page == "home", "Back from the first picture: the city question (%s)" % menu.page)
	StartPages.choose_home(menu, "kraken")
	await t._frames(2)
	StartPages.go_step(menu, StartPages.order().find("parade"))
	await t._frames(2)
	w.skip_b.pressed.emit()
	await t._frames(2)
	_check(menu.page == "court" and Court.step == "greet" and menu.court_view.station == "kraken", "Skip goes straight to the court, in the city chosen")
	StartPages.choose_home(menu, "firebird")
	await t._frames(2)
	StartPages.go_step(menu, StartPages.order().find("gates"))
	await t._frames(2)
	w.set_process(false)
	await _go(0.5, "move_right")
	Input.action_press("pause")
	w.step(DT)
	Input.action_release("pause")
	await t._frames(2)
	_check(menu.page == "court" and menu.court_view.station == "firebird", "Esc (or Start) skips too (%s, %s, %s)" % [menu.page, menu.court_view.station, w.ended])
	menu.open("home")
	await t._frames(2)
	menu.go_back()
	await t._frames(2)
	_check(menu.page == "title", "Back from the city question: the title")


## A controller, as the game gets it from a real pad (pad.gd turns it into
## the game's controller): the menu pauses the game, so the walk reads A, B
## and the d-pad itself; the stick comes through the move actions.
func _controller() -> void:
	print("the opening's walks: with a controller")
	StartPages.begin_start(menu)
	await t._frames(2)
	StartPages.choose_home(menu, "gryphon")
	await t._frames(2)
	StartPages.go_step(menu, StartPages.order().find("market"))
	await t._frames(2)
	w.set_process(false)
	_check(main.get_tree().paused, "(the menu pauses the game under the walk)")
	await _go(0.4)
	var x0: float = w.pos.x
	t._pad_axis(JOY_AXIS_LEFT_X, 1.0)
	await t._frames(3)
	await _go(0.5)
	t._pad_axis(JOY_AXIS_LEFT_X, 0.0)
	await t._frames(3)
	_check(w.pos.x > x0 + 30.0 and main.pad_active, "the left stick walks (%.0f), and the controller's prompts take over" % (w.pos.x - x0))
	await _go(0.2)
	_check(w.prompt_l.text == "" or not w.prompt_l.text.contains("WASD"), "(no keyboard words with a controller: %s)" % w.prompt_l.text)
	x0 = w.pos.x
	t._pad_button(JOY_BUTTON_DPAD_RIGHT, true)
	await t._frames(3)
	await _go(0.5)
	t._pad_button(JOY_BUTTON_DPAD_RIGHT, false)
	await t._frames(3)
	_check(w.pos.x > x0 + 30.0, "the d-pad walks too (%.0f)" % (w.pos.x - x0))
	# A and B in the parade: a roll out of the cart's way, a jump onto the rim.
	StartPages.go_step(menu, StartPages.order().find("parade"))
	await t._frames(2)
	w.set_process(false)
	await _go(0.4)
	w.pos = Vector2(CityWalk.LANE_X, 100.0)
	await _go(2.5)
	_check(w.cart_held and w.prompt_l.text.contains(Controls.pad_name("b", main.pad_ps)) and not w.prompt_l.text.contains("Space"),
		"the cart waits for the roll, the prompt naming B (%s)" % w.prompt_l.text)
	var presses: int = w.pad_presses
	t._pad_button(JOY_BUTTON_B, true)
	await t._frames(3)
	t._pad_button(JOY_BUTTON_B, false)
	await _go(0.4)
	_check(w.pad_presses > presses and w.rolled and not CityWalk.in_lane(w.pos.x), "B rolls out of its way")
	await _go(1.5)
	w.pos = Vector2(CityWalk.FOUNTAIN.x - CityWalk.BASIN.x - 16.0, CityWalk.FOUNTAIN.y)
	await _go(0.1)
	_check(w.prompt_l.text.contains(Controls.pad_name("a", main.pad_ps)), "by the fountain the prompt names A (%s)" % w.prompt_l.text)
	t._pad_button(JOY_BUTTON_A, true)
	await t._frames(3)
	t._pad_button(JOY_BUTTON_A, false)
	await _go(0.6)
	_check(w.up and w.jumped, "A jumps onto the fountain's rim")
	_check(w.skip_b.text.contains(Controls.pad_name("start", main.pad_ps)), "Skip names Start (%s)" % w.skip_b.text)
	w.set_process(true)  # (as in the game: the walk reads Start's press the frame it comes)
	t._pad_button(JOY_BUTTON_START, true)
	await t._frames(3)
	t._pad_button(JOY_BUTTON_START, false)
	await t._frames(3)
	_check(menu.page == "court", "Start skips to the court (%s)" % menu.page)
	main.pad._set_active(false)
	await t._frames(1)


func _touch() -> void:
	print("the opening's walks: on a phone")
	main.touch._set_active(true)
	StartPages.begin_start(menu)
	await t._frames(2)
	StartPages.choose_home(menu, "manticore")
	await t._frames(2)
	StartPages.go_step(menu, StartPages.order().find("market"))
	await t._frames(2)
	w.set_process(false)
	w.step(DT)
	_check(w.prompt() == String(CityWalk.TEXT["walk_touch"]) and w.touch_buttons().is_empty() and w.skip_b.text == String(CityWalk.TEXT["skip"]), "the touch prompt to walk; no Jump or Roll yet")
	var s: Vector2 = w._view_s
	w._touch_down(0, Vector2(s.x * 0.2, s.y * 0.6))
	w.stick_pos = w.stick_origin + Vector2(50, 0)
	w._update_stick()
	var x0: float = w.pos.x
	await _go(0.5)
	_check(w.stick_touch == 0 and w.pos.x > x0 + 20.0, "a thumb on the left of the screen walks (the walk's own stick)")
	w._touch_up(0, w.stick_pos)
	_check(w.stick_touch == -1 and w.stick_vec == Vector2.ZERO, "...and lifting it stops")
	StartPages.go_step(menu, StartPages.order().find("parade"))
	await t._frames(2)
	w.set_process(false)
	w.pos = Vector2(CityWalk.LANE_X, 100.0)
	await _go(2.5)
	var tb: Array = w.touch_buttons()
	_check(tb.size() == 1 and String(tb[0][0]) == "roll", "as the cart comes the Roll button appears, where the game's own is")
	if not tb.is_empty():
		w._touch_down(1, tb[0][1])
		_check(w._want.get("roll", false), "...and pressing it rolls")
		w._touch_up(1, tb[0][1])
	await _go(2.0)
	tb = w.touch_buttons()
	_check(tb.any(func(b): return String(b[0]) == "jump"), "then the Jump button, for the fountain")
	var r: Rect2 = w.skip_b.get_global_rect()
	w._touch_down(2, r.get_center())
	w._touch_up(2, r.get_center())
	await t._frames(2)
	_check(menu.page == "court" and menu.court_view.station == "manticore", "a tap on Skip goes to the court")
	main.touch._set_active(false)


func _replay_and_pictures() -> void:
	print("the opening's walks: replayed from the title, and the pictures alone")
	menu.open("title")
	await t._frames(1)
	StartPages.play_opening(menu)
	await t._frames(2)
	_check(menu.page == "home" and StartPages.intro_to == "title", "the title's opening asks the city, then tells the story")
	StartPages.choose_home(menu, "gryphon")
	await t._frames(2)
	StartPages.go_step(menu, StartPages.order().find("parade"))
	await t._frames(2)
	w.skip_b.pressed.emit()
	await t._frames(2)
	_check(menu.page == "title", "...and ends back on the title")
	var was: bool = CityWalk.WALK["on"]
	CityWalk.WALK["on"] = false
	StartPages.begin_start(menu)
	await t._frames(2)
	_check(menu.page == "intro" and menu.opening.visible and not w.visible and StartPages.order() == range(NewStart.INTRO.size()), "with the walks off (the Data editor), the six pictures play alone")
	CityWalk.WALK["on"] = was
	menu.open("title")
	await t._frames(1)
