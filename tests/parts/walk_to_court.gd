extends RefCounted
## The walk to court (city_walk.gd; start_pages.gd "home" and "walk"): a new
## climber's start asks where you grew up first, then walks that city to its
## Noble's gates while the Entity tells the story. Each of the six lines is
## set off once as you pass its place; the crates block until you jump onto
## them (which shows the parade), the fallen beam until you roll under it
## (then the Entity shows itself); the gates (or Go in) and Skip (or Esc) go
## on to the court of the city chosen first; Back goes to the city question;
## the title's "The opening" walks it too and ends on the title; with the
## walk turned off the six pictures play as before. Prompts for keys,
## controller and touch, the phone's own stick and buttons, the story music,
## and no banned words. Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const StartPages := preload("res://scripts/start_pages.gd")
const CityWalk := preload("res://scripts/city_walk.gd")
const Court := preload("res://scripts/court.gd")
const NewStart := preload("res://scripts/new_start.gd")
const Stations := preload("res://scripts/stations.gd")
const Music := preload("res://scripts/music.gd")
const Help := preload("res://scripts/entity_help.gd")
const Entity := preload("res://scripts/entity.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const DT := 1.0 / 30.0

var t
var main
var menu
var w


func run(smoke) -> void:
	t = smoke
	print("the walk to court: the city first, then its streets to the Noble's gates")
	await t._fresh_main()
	main = t.main
	menu = main.menu
	w = menu.walk
	main.touch._set_active(false)
	main.pad._set_active(false)
	_words()
	await _city_first()
	await _the_walk()
	await _skip_and_back()
	await _touch()
	await _replay_and_pictures()
	_release()
	w.set_process(true)
	StartPages.reset()
	menu.close()
	main.touch._set_active(false)
	await t._frames(2)


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _release() -> void:
	for a in ["move_right", "move_left", "move_up", "move_down", "jump", "roll", "pause"]:
		Input.action_release(a)


func _buttons() -> Array:
	return menu.box.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())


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


func _words() -> void:
	print("walk to court: its words")
	var says: Array = CityWalk.SAYS
	var text := JSON.stringify(says) + JSON.stringify(CityWalk.TEXT)
	var bad := BANNED.filter(func(b): return text.to_lower().contains(b))
	_check(says.size() == 6 and says.all(func(l): return String(l[1]).length() > 30 and not String(l[1]).contains("[")), "six lines, every one written")
	_check(bad.is_empty() and not text.contains("{they}") and not text.contains("{them}"), "no banned words, and no pronouns (they're chosen later, at court) %s" % [bad])
	_check(String(says[0][1]).contains("Crystals from the towers light every lamp") and String(says[1][1]).contains("six towers over six wells") and String(says[2][1]).contains("Only the Turning crosses it")
		and String(says[3][1]).contains("Marked climbers win fame") and String(says[4][1]).contains("Nobody else can see me") and String(says[5][1]).contains("ask for the Grace"),
		"the opening's own words, each where it's set off: lamps, towers, the Turning, fame, the Entity, the Grace")
	_check(range(6).all(func(i): return CityWalk.read_time(i) >= float(CityWalk.WALK["read_min"]) and CityWalk.read_time(i) <= float(CityWalk.WALK["read_max"])), "each line stays long enough to read")
	_check(Help.HELP.has("start:walk_skip") and Help.HELP.has("start:walk_back") and Help.HELP.has("start:walk_go") and Entity.TIPS.has("walk"), "the Entity explains the walk (its tip) and its buttons")
	_check(Stations.STATIONS.all(func(st): return CityWalk.STYLES.has(String(st["id"]))), "every city has its own look")


func _city_first() -> void:
	print("walk to court: where you grew up, first")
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
	_check(menu.page == "walk" and w.mode == "walk" and w.city == "wyvern" and StartPages.picks.get("home", "") == "wyvern" and not menu.center.visible,
		"choosing it walks its streets (%s, %s)" % [menu.page, w.city])
	_check(Music.place_of(main) == "story", "the walk plays the story music")


func _the_walk() -> void:
	print("walk to court: the six beats")
	w.set_process(false)  # (stepped by hand from here)
	_check(w.prompt() == String(CityWalk.TEXT["walk_keys"]) and w.prompt_l.text.contains("WASD"), "first, the prompt to walk, with the keys (%s)" % w.prompt_l.text)
	await _go(0.8)
	_check(w.told[0] and w.tells[0] == 1 and w.line == 0 and w.bubble != null and String(w.bubble.get_meta("entity_line", "")).contains("lamp"), "the lamps light and the first line is told")
	await _walk_to(CityWalk.BEATS[1] + 20.0)
	_check(w.told[1] and w.tells[1] == 1 and w.moved > 90.0 and w.prompt() == "", "the overlook sets off the second (and the walk's prompt has gone)")
	await _walk_to(CityWalk.BEATS[2] + 20.0)
	_check(w.told[2] and w.tells[2] == 1 and w.train_t >= 0.0, "the bridge the third, and the Turning comes")
	_check(w.line_text(1).contains("the Wyvern's Tower") and not w.line_text(1).contains("{"), "the tower named is the city's own")
	# The crates: they block until you jump onto them.
	await _walk_to(CityWalk.CRATES.position.x - 60.0)
	_check(w.prompt() == String(CityWalk.TEXT["jump"]), "near the crates: the prompt to jump")
	await _go(2.0, "move_right")
	_check(w.pos.x < CityWalk.CRATES.position.x and not w.up and not w.told[3], "the crates block the street (%.0f)" % w.pos.x)
	Input.action_press("move_right")
	w.press("jump")
	await _go(0.6)
	Input.action_release("move_right")
	_check(w.up and w.jumped and w.told[3] and w.tells[3] == 1, "a jump lands on them: the parade over the crowd, the fourth line")
	await _walk_to(CityWalk.CRATES.end.x + 40.0)
	_check(not w.up, "...and walking off the far side drops you down again")
	# The beam: it blocks until you roll under it (a jump won't do).
	await _walk_to(CityWalk.BEAM.position.x - 40.0)
	_check(w.prompt() == String(CityWalk.TEXT["roll"]), "near the beam: the prompt to roll")
	await _go(1.5, "move_right")
	Input.action_press("move_right")
	w.press("jump")
	await _go(0.8)
	Input.action_release("move_right")
	_check(w.pos.x < CityWalk.BEAM.position.x and not w.rolled and not w.told[4], "the fallen beam blocks the alley, even to a jump (%.0f)" % w.pos.x)
	Input.action_press("move_right")
	w.press("roll")
	await _go(0.6)
	Input.action_release("move_right")
	_check(w.rolled and w.pos.x > CityWalk.BEAM.end.x, "a roll goes under it")
	await _walk_to(CityWalk.BEATS[4] + 10.0)
	_check(w.told[4] and w.tells[4] == 1 and w.entity_t >= 0.0, "past it the fifth line, and the Entity shows itself")
	await _walk_to(CityWalk.BEATS[5] + 10.0)
	await _go(0.1)
	_check(w.told[5] and w.tells[5] == 1 and w.gate_t >= 0.0 and w.go_b.visible and w.prompt() == String(CityWalk.TEXT["gates"]), "the gates: the sixth line, Go in, and the prompt to walk in")
	_check(w.tells.all(func(n): return n == 1), "each line was set off once (%s)" % [w.tells])
	# Lines wait their turn: all six shown in order, none skipped.
	var seen := [w.line]
	for i in 300:
		w.step(DT)
		if w.line != seen[seen.size() - 1]:
			seen.append(w.line)
		if w.line == 5:
			break
	_check(w.line == 5 and w.queue.is_empty(), "the lines show in turn, each long enough to read, ending on the sixth (%s)" % [seen])
	# Through the gates: the court of the city chosen first.
	await _walk_to((CityWalk.GATE.x + CityWalk.GATE.y) * 0.5)
	await _go(3.0, "move_up")
	await t._frames(3)
	_check(menu.page == "court" and Court.step == "greet" and menu.court_view.visible and menu.court_view.station == "wyvern" and not w.visible,
		"walking through the gates: the Noble's court, in the city chosen first (%s, %s)" % [menu.page, menu.court_view.station])
	_check(not NewStart.opening_due(), "...and the opening counts as seen")
	menu.go_back()
	await t._frames(2)
	_check(menu.page == "home", "Back from the Noble's greeting: the city question (the walk comes after it)")


func _skip_and_back() -> void:
	print("walk to court: Skip, Esc and Back")
	StartPages.choose_home(menu, "kraken")
	await t._frames(2)
	w.set_process(false)
	_check(menu.page == "walk" and w.city == "kraken" and w.pos == CityWalk.START and not w.told[1], "choosing again walks again, from the market")
	_check(w.skip_b.is_visible_in_tree() and w.back_b.is_visible_in_tree() and not Help.missing(w.skip_b) and w.skip_b.text.contains("Esc"), "Skip (with its key) and Back are there from the start")
	w.skip_b.pressed.emit()
	await t._frames(2)
	_check(menu.page == "court" and Court.step == "greet" and menu.court_view.station == "kraken", "Skip goes straight to the court, in the city chosen")
	StartPages.choose_home(menu, "firebird")
	await t._frames(2)
	w.set_process(false)
	await _go(0.5, "move_right")
	Input.action_press("pause")
	w.step(DT)
	Input.action_release("pause")
	await t._frames(2)
	_check(menu.page == "court" and menu.court_view.station == "firebird", "Esc (or Start) skips too (%s, %s, %s)" % [menu.page, menu.court_view.station, w.ended])
	StartPages.choose_home(menu, "chimera")
	await t._frames(2)
	w.back_b.pressed.emit()
	await t._frames(2)
	_check(menu.page == "home" and w.mode == "preview", "Back goes to the city question")
	menu.go_back()
	await t._frames(2)
	_check(menu.page == "title", "Back from the city question: the title")


func _touch() -> void:
	print("walk to court: on a phone")
	main.touch._set_active(true)
	StartPages.begin_start(menu)
	await t._frames(2)
	StartPages.choose_home(menu, "manticore")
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
	w.pos = Vector2(CityWalk.JUMP_FROM + 10.0, 100.0)
	w.step(DT)
	var tb: Array = w.touch_buttons()
	_check(tb.size() == 1 and String(tb[0][0]) == "jump", "near the crates the Jump button appears, where the game's own is")
	if not tb.is_empty():
		w._touch_down(1, tb[0][1])
		_check(w._want.get("jump", false), "...and pressing it jumps")
		w._touch_up(1, tb[0][1])
	var r: Rect2 = w.skip_b.get_global_rect()
	w._touch_down(2, r.get_center())
	w._touch_up(2, r.get_center())
	await t._frames(2)
	_check(menu.page == "court" and menu.court_view.station == "manticore", "a tap on Skip goes to the court")
	main.touch._set_active(false)


func _replay_and_pictures() -> void:
	print("walk to court: replayed from the title, and the pictures")
	menu.open("title")
	await t._frames(1)
	StartPages.play_opening(menu)
	await t._frames(2)
	_check(menu.page == "home" and StartPages.intro_to == "title", "the title's opening asks the city and walks it")
	StartPages.choose_home(menu, "gryphon")
	await t._frames(2)
	w.skip_b.pressed.emit()
	await t._frames(2)
	_check(menu.page == "title", "...and ends back on the title")
	var was: bool = CityWalk.WALK["on"]
	CityWalk.WALK["on"] = false
	StartPages.begin_start(menu)
	await t._frames(2)
	_check(menu.page == "intro" and menu.opening.visible and not w.visible, "with the walk off (the Data editor), the six pictures play instead")
	CityWalk.WALK["on"] = was
	menu.open("title")
	await t._frames(1)
