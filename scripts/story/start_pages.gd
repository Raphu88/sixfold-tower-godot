extends RefCounted
## A new climber's start, as menu pages (menu.gd's "intro", "court",
## "create_name" and "quiz"; the look between them is appearance_page.gd's
## "create"; the court's own steps are court.gd's), built with menu.gd's own
## helpers so mouse, keys, controller and touch all work.
##
##   New Climber (the title), Start over, or a device's first launch:
##     home -> the opening (city_walk.gd ORDER: intro 1, intro 2, walk
##     "market", intro 3, walk "parade", intro 4, 5, 6, walk "gates")
##     -> court (greet) -> create_name -> create -> quiz -> court (send)
##     -> To the station
##   The title's "The opening": the same, ending on the title
##   (With city_walk.gd WALK "on" false, the opening is the six pictures
##   only: intro -> court (gate, greet) -> ..., and intro -> the title.)
##
##   home         the Entity asks where you grew up (the home question): one
##                button a city, its overlook drawn behind the one in focus
##                (city_walk.gd preview)
##   intro        a picture of the story: the Entity tells it (new_start.gd
##                INTRO), a screen at a time, each over its own scene
##                (opening.gd), the words waiting for Next (or a tap on the
##                picture); Back, Skip
##   walk         a short walk through that city between the pictures
##                (city_walk.gd: the market, the parade, the gates); its end
##                goes on with the story, the gates to the court's greeting;
##                Skip (Esc, Start) goes straight to the court, Back to the
##                picture before
##   The opening ends at the Noble's court (or, replayed from the title, on
##   the title).
##   court        the Noble's court (court.gd): at its gates the city you
##                grew up in (the home question), then the herald and the
##                Noble's greeting
##   create_name  the name (the Dice offers one) and pronouns (pronouns.gd),
##                with a line showing how others will speak of you, under
##                the Noble's line
##   quiz         the Noble asks new_start.gd QUESTIONS (all but the home,
##                asked at the gates), one at a time, then a summary of what
##                you'll begin with, Change answers and Ask for the Grace
## The court's last step: the Noble sends you to the station's gym, and To
## the station (begin) gives the answers' results (new_start.gd apply),
## makes the climber and takes them to their home station, where the first
## tournament (their training) earns the Noble's Grace before any climb
## (training.gd), then the station's tour and the train (start_flow.gd).
## Back (Esc, B, the Back buttons) goes a step back all the way to the title.
##
## Every word is in new_start.gd TEXT and INTRO and court.gd LINES and TEXT
## (and the Entity's tips in entity.gd: "slots", "intro", "court",
## "create_name", "questionnaire"); each button's explanation is
## entity_help.gd's "start:..." entries.

const NewStart := preload("res://scripts/story/new_start.gd")
const Appearance := preload("res://scripts/draw/appearance.gd")
const Pronouns := preload("res://scripts/story/pronouns.gd")
const Entity := preload("res://scripts/story/entity.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Slots := preload("res://scripts/core/slots.gd")
const Court := preload("res://scripts/story/court.gd")
const CityWalk := preload("res://scripts/story/city_walk.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const StartFlow := preload("res://scripts/story/start_flow.gd")
const Train := preload("res://scripts/train/train.gd")
const Training := preload("res://scripts/tutorial/training.gd")
const Travel := preload("res://scripts/train/travel.gd")

static var T := NewStart.TEXT

## Where the start is: the intro's line (the picture showing), the walk
## walked (city_walk.gd SEGMENTS), the question (QUESTIONS.size() is the
## summary) and the answers so far ({question id: answer id}).
static var line := 0
static var walk_seg := "market"
static var q := 0
static var picks := {}
static var name_edit: LineEdit = null
static var _after_name: Button = null
## Where the opening ends: "court" (a new climber's start) or "title" (the
## title's "The opening").
static var intro_to := "title"


static func reset() -> void:
	line = 0
	walk_seg = "market"
	q = 0
	picks = {}
	Court.reset()


## The questions the Noble asks on the quiz page: all but the home, which
## the court's gates ask (court.gd).
static func asked() -> Array:
	return NewStart.QUESTIONS.filter(func(qd): return String(qd["id"]) != "home")


## New Climber on the title: a new climber in this slot if it's empty, else
## in the first empty slot (with all six full, the Climbers page says so).
static func new_climber(m) -> void:
	var main = m.main
	if not main.profile.created:
		begin_start(m)
		return
	var slot := Slots.first_empty()
	if slot == 0:
		m.toast = T["full"]
		m.toast_t = 4.0
		m.open("climbers")
		return
	main.sfx("ui_confirm")
	main.climbers.switch_climber(slot)  # (the game starts again in that slot, on the name)


## The start of a new climber: the Entity's opening first (the walk to
## court, Skip at any time; or the six pictures), then the Noble's court.
static func begin_start(m) -> void:
	reset()
	intro_to = "court"
	m.open("home" if walk_on() else "intro")


## The opening's pictures are broken up by walks through your city
## (city_walk.gd WALK "on"), not the pictures only.
static func walk_on() -> bool:
	return bool(CityWalk.WALK.get("on", true))


## The opening's order: the pictures (numbers: new_start.gd INTRO) and the
## walks between them (names: city_walk.gd SEGMENTS), or the pictures only.
static func order() -> Array:
	var all: Array = range(NewStart.INTRO.size())
	if not walk_on():
		return all
	var out: Array = CityWalk.ORDER.filter(func(it): return (it is String and CityWalk.SEGMENTS.has(it)) or (not (it is String) and int(it) >= 0 and int(it) < all.size()))
	return out if not out.is_empty() else all


## Where the opening is now in order() (the picture or the walk showing).
static func at(m) -> int:
	var o := order()
	var i := o.find(walk_seg) if String(m.page) == "walk" else o.find(line)
	return maxi(i, 0)


## Shows step `i` of the opening: a picture or a walk.
static func go_step(m, i: int) -> void:
	var o := order()
	var it = o[clampi(i, 0, o.size() - 1)]
	if it is String:
		walk_seg = String(it)
		m.open("walk")
	else:
		line = int(it)
		m.open("intro")


## On from the picture or walk showing; past the last, the court (or the title).
static func next_step(m) -> void:
	var i := at(m) + 1
	if i >= order().size():
		_end_intro(m)
		return
	go_step(m, i)


## Back a step (Esc, B, a Back button).
static func back(m) -> void:
	match String(m.page):
		"intro", "walk":
			var i := at(m)
			if i > 0:
				go_step(m, i - 1)
			elif walk_on():
				line = 0
				m.open("home")  # (the city question comes before the story)
			else:
				line = 0
				NewStart.note_opening_seen()
				m.open("title")
		"home":
			NewStart.note_opening_seen()
			m.open("title")
		"court":
			Court.back(m)
		"create_name":
			Court.step = "greet"
			m.open("court")
		"quiz":
			if q > 0:
				q -= 1
				m.open("quiz")
			else:
				m.open("create")


# --- the opening ------------------------------------------------------------------

## How the game opens (main.gd, a fresh start): the first launch on a device
## plays the opening before the title (new_start.gd opening_due); later
## launches go straight to the title.
static func launch(m) -> void:
	if NewStart.opening_due():
		begin_start(m)  # (the opening, then the Noble's court: the first climber)
	else:
		m.open("title")


## The opening from its first screen (the title's "The opening"). It ends
## on the title.
static func play_opening(m) -> void:
	line = 0
	walk_seg = "market"
	intro_to = "title"
	m.open("home" if walk_on() else "intro")


# --- the walk to court ----------------------------------------------------------------

## The city question (menu.gd "home"): the Entity asks where you grew up;
## one button a city (its overlook behind the one in focus: city_walk.gd).
## Choosing one walks it (or, replayed from the title, it plays the same).
static func build_home(m) -> void:
	var main = m.main
	var small: bool = m.compact()
	m.backdrop.visible = false
	var vw: float = m.get_viewport_rect().size.x
	var wide := minf(vw - (24.0 if small else 80.0), 760.0)
	var W: Dictionary = CityWalk.TEXT
	var told: String = main.tip_now("walk") if main != null else ""
	if told != "":
		var tip: Label = m._label(Entity.fill_keys(told, _mode(main), main.pad_ps), 0.0, UI.DIM)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.custom_minimum_size.x = wide
		tip.add_theme_font_size_override("font_size", 13 if small else 14)
		m.box.add_child(tip)
	var said: Control = Entity.says(String(W["home"]), 34.0 if small else 46.0, String(Entity.TEXT["tag"]), false)
	said.custom_minimum_size.x = wide
	said.set_meta("home_line", true)
	m.box.add_child(said)
	# The city in focus to begin with: the one chosen before, else this climber's home.
	var was := String(picks.get("home", ""))
	if was == "" and main != null and main.profile != null and main.profile.created:
		was = String(main.profile.home)
	var grid: GridContainer = m._grid(3, 8, 6 if small else 8)
	var first := ""
	for st in Stations.STATIONS:
		var tw := String(st["tower"])
		var tname: String = NewStart._the(String(Towers.TOWERS.get(tw, {}).get("name", tw)))
		var b: Button = m._button(String(W["city"]) % [String(st["name"]), tname], choose_home.bind(m, tw), grid)
		b.custom_minimum_size = Vector2((wide - 16.0) / 3.0, 48.0 if small else 56.0)
		b.add_theme_font_size_override("font_size", 14 if small else 16)
		b.set_meta("help", "start:city")
		b.set_meta("help_desc", String(W["city_help"]) % [String(st["name"]), tname, String(st["noble"])])
		b.set_meta("city", tw)
		var sid := String(st["id"])
		b.focus_entered.connect(func(): if is_instance_valid(m.walk): m.walk.preview(sid))
		b.mouse_entered.connect(func(): if is_instance_valid(m.walk): m.walk.preview(sid))
		if tw == was:
			m._primary(b)
			b.set_meta("court_next", true)
			first = sid
	m.walk.preview(first if first != "" else String(Stations.STATIONS[0]["id"]))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	m.box.add_child(row)
	var bk: Button = m._button(T["back"], back.bind(m), row)
	bk.set_meta("help", "start:home_back")
	bk.custom_minimum_size.x = 120.0 if small else 140.0


## A city chosen: you grew up there (the home question), and the story
## begins (its walks go through that city).
static func choose_home(m, tower: String) -> void:
	picks["home"] = tower
	m.main.sfx("ui_confirm")
	go_step(m, 0)


## A walk (menu.gd "walk"): the city chosen, walked (city_walk.gd). The
## page has nothing of its own: the walk draws its words and buttons.
static func build_walk(m) -> void:
	m.backdrop.visible = false
	var st := Court.home_station(picks)
	m.walk.begin(st if st != "" else String(Stations.STATIONS[0]["id"]), walk_seg)


## A walk's end (its last steps; the gates): on with the story, or, after
## the last, to the Noble's greeting.
static func walk_done(m) -> void:
	next_step(m)


## Skip (Esc, Start) from a walk: seen, and on to the Noble's greeting in
## the city chosen (a new climber's start) or the title.
static func end_walk(m) -> void:
	_end_intro(m)


static func build_intro(m) -> void:
	var main = m.main
	var small: bool = m.compact()
	var lines: Array = NewStart.INTRO
	line = clampi(line, 0, lines.size() - 1)
	m.backdrop.visible = false  # (the opening draws its own scene: opening.gd, under the words)
	if m.opening != null:
		m.opening.show_line(line)
	var vw: float = m.get_viewport_rect().size.x
	var wide := minf(vw - (24.0 if small else 80.0), 760.0)
	# The first time, the Entity's tip on the opening itself (kept in the Archive).
	var told: String = main.tip_now("intro") if line == 0 and main != null else ""
	if told != "":
		var tip: Label = m._label(Entity.fill_keys(told, _mode(main), main.pad_ps), 0.0, UI.DIM)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.custom_minimum_size.x = wide
		tip.add_theme_font_size_override("font_size", 13 if small else 14)
		m.box.add_child(tip)
	var said: Control = Entity.says(String(lines[line][1]), 38.0 if small else 54.0, String(Entity.TEXT["tag"]), false)
	said.custom_minimum_size.x = wide
	said.set_meta("intro_line", line)
	m.box.add_child(said)
	# The buttons, with a dot for each screen between them.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10 if small else 14)
	m.box.add_child(row)
	var bw := 96.0 if small else 120.0
	if line > 0 or walk_on():
		var bk: Button = m._button(T["back"], back.bind(m), row)
		bk.set_meta("help", "start:intro_back")
		bk.custom_minimum_size.x = bw
	var last := at(m) >= order().size() - 1
	if not last:
		var sk: Button = m._button(T["intro_skip"], _end_intro.bind(m), row)
		sk.set_meta("help", "start:intro_skip")
		sk.set_meta("intro_skip", true)
		sk.custom_minimum_size.x = bw
	var dots: Label = m._label(" ".join(range(lines.size()).map(func(i): return "●" if i == line else "○")), 0.0, UI.DIM)
	dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dots.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(dots)
	var nx: Button = m._button((T["intro_court"] if intro_to == "court" else T["intro_go"]) if last else T["intro_next"], _intro_next.bind(m), row)
	nx.set_meta("help", "start:intro_go" if last else "start:intro_next")
	nx.set_meta("intro_next", true)
	nx.custom_minimum_size.x = (150.0 if last else 120.0) if small else (180.0 if last else 140.0)
	m._primary(nx)


static func _intro_next(m) -> void:
	next_step(m)


## A click or tap on the opening's picture: the next screen.
static func tap_scene(m) -> void:
	if String(m.page) != "intro" or m.opening == null or not m.opening.can_tap():
		return
	m.main.sfx("ui_move")
	_intro_next(m)


## The opening's end (its last Next or walk, or Skip): seen, and on to the
## Noble's court (a new climber's start) or the title (replayed from it).
## With the walks, the city was asked first: the court begins with the
## Noble's greeting; without them, at its gates, with the city question.
static func _end_intro(m) -> void:
	line = 0
	walk_seg = "market"
	NewStart.note_opening_seen()
	m._back_frame = Engine.get_process_frames()  # (the Esc or Start that skipped doesn't also step back from the court)
	if intro_to == "court":
		Court.step = "greet" if walk_on() else "gate"
		m.open("court")
		return
	m.open("title")


# --- the name and pronouns ---------------------------------------------------------

static func build_name(m) -> void:
	var main = m.main
	var small: bool = m.compact()
	var app: Dictionary = Appearance.normalized(main.profile.appearance)
	m._header(T["name_title"], T["name_sub"])
	var st := Court.home_station(picks)
	if st != "":
		m.box.add_child(Court.noble_says(Court.line("name", st), st, small))  # (the Noble asks: court.gd)
	var told: String = main.tip_now("create_name")
	if told != "":
		m.box.add_child(Entity.says(Entity.fill_keys(told, _mode(main), main.pad_ps), 30.0 if small else 40.0))
	# The name, and the Dice.
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 8)
	m.box.add_child(nr)
	var nl: Label = m._label(T["name"], 100.0 if small else 120.0, UI.DIM)
	nr.add_child(UI.style_label(nl, "display", 18, UI.DIM))
	name_edit = LineEdit.new()
	name_edit.text = String(app["name"])
	name_edit.placeholder_text = T["name_hint"]
	name_edit.max_length = Appearance.NAME_MAX
	name_edit.custom_minimum_size = Vector2(0, 40)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.add_theme_stylebox_override("normal", UI.box(Color(UI.VOID, 0.95), UI.LINE_HI, 6, 1, 8.0))
	var focus := UI.box(Color(0.08, 0.07, 0.11), UI.GILT_HI, 6, 2, 8.0)
	name_edit.add_theme_stylebox_override("focus", focus)
	name_edit.add_theme_color_override("font_color", UI.TEXT)
	name_edit.add_theme_color_override("font_placeholder_color", UI.FAINT)
	name_edit.set_meta("help", "start:name")
	name_edit.text_changed.connect(func(t): _set_look(m, "name", Appearance.clean_name(t)))
	name_edit.text_submitted.connect(func(_t): focus_after_name(m))
	nr.add_child(name_edit)
	var dice: Button = m._button(T["dice"], func():
		var n := Appearance.random_name(String(name_edit.text))
		name_edit.text = n
		_set_look(m, "name", n)
		main.sfx("ui_move"), nr)
	dice.custom_minimum_size = Vector2(72, 40)
	dice.set_meta("help", "start:dice")
	_after_name = dice
	# The pronouns.
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 8)
	m.box.add_child(pr)
	pr.add_child(UI.style_label(m._label(T["pronouns"], 100.0 if small else 120.0, UI.DIM), "display", 18, UI.DIM))
	var mine := Pronouns.of_look(app)
	for c in Pronouns.CHOICES:
		var id := String(c[0])
		var b: Button = m._button(String(c[1]), func():
			_set_look(m, "pronouns", id)
			# (the look comes next: it starts from the body that goes with them, changeable there)
			_set_look(m, "body", String(Appearance.BODY_OF.get(id, Appearance.DEFAULTS["body"])))
			main.sfx("ui_move")
			m.open("create_name"), pr)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("help", "start:pronoun")
		b.set_meta("help_desc", Pronouns.fill_for(String(T["pronoun_help"]), id))
		b.set_meta("pronoun", id)
		if id == mine:
			m._primary(b)
	# How it reads.
	m._gap(2)
	var ex: Label = m._label(Pronouns.fill_for(String(T["pronoun_example"]), mine), 0.0, UI.DIM)
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ex.custom_minimum_size.x = 300.0
	ex.add_theme_font_size_override("font_size", 14 if small else 16)
	m.box.add_child(ex)
	m._gap(4 if small else 10)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	m.box.add_child(row)
	var bk: Button = m._button(T["back"], back.bind(m), row)
	bk.set_meta("help", "start:name_back")
	bk.custom_minimum_size.x = 140.0
	var nx: Button = m._button(T["next"], func():
		main.sfx("ui_confirm")
		m.open("create"), row)
	nx.set_meta("help", "start:name_next")
	nx.set_meta("name_next", true)
	nx.custom_minimum_size.x = 180.0
	m._primary(nx)


## One choice of the look changed (the name, the pronouns): kept at once.
static func _set_look(m, key: String, value: String) -> void:
	var app: Dictionary = Appearance.normalized(m.main.profile.appearance)
	app[key] = value
	m.main.climbers.set_appearance(app)


## A tap on the name on a phone: in a browser, the browser's own text box;
## elsewhere the field takes the keys.
static func edit_name(m) -> void:
	if name_edit == null or not is_instance_valid(name_edit):
		return
	if OS.has_feature("web") and m.main.touch_active:
		var v = JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(T["name"]), JSON.stringify(name_edit.text)], true)
		if v != null:
			name_edit.text = Appearance.clean_name(str(v))
			_set_look(m, "name", name_edit.text)
		return
	name_edit.grab_focus()


## Out of the name (Enter, Esc): on to the Dice.
static func focus_after_name(_m) -> void:
	if _after_name != null and is_instance_valid(_after_name):
		_after_name.grab_focus()


# --- the questionnaire -----------------------------------------------------------------

static func build_quiz(m) -> void:
	var main = m.main
	var small: bool = m.compact()
	var qs: Array = asked()
	var st := Court.home_station(picks)
	q = clampi(q, 0, qs.size())
	if q < qs.size():
		m._header(T["quiz_title"], T["quiz_sub"], T["question"] % [q + 1, qs.size()])
	else:
		m._header(T["quiz_title"], T["quiz_sub"])
	var told: String = main.tip_now("questionnaire") if q == 0 else ""
	if told != "":
		m.box.add_child(Entity.says(Entity.fill_keys(told, _mode(main), main.pad_ps), 30.0 if small else 38.0))
	if q < qs.size():
		var qd: Dictionary = qs[q]
		var qid := String(qd["id"])
		var ask := Court.line(qid, st) if Court.LINES.has(qid) and st != "" else String(qd["ask"])
		var said: Control = Court.noble_says(ask, st, small) if st != "" else Entity.says(ask, 34.0 if small else 46.0, String(Entity.TEXT["tag"]), false)
		said.set_meta("quiz_ask", qid)
		m.box.add_child(said)  # (the Noble asks: court.gd)
		var answers: Array = NewStart.answers(qd)
		var cols := 2 if answers.size() <= 4 or small else 3
		var grid: GridContainer = m._grid(cols, 8, 6 if small else 8)
		for a in answers:
			var aid := String(a["id"])
			var b: Button = m._button(String(a["name"]), _answer.bind(m, qid, aid), grid)
			b.custom_minimum_size.y = 40.0 if small else 46.0
			b.set_meta("help", "start:answer")
			b.set_meta("help_desc", String(a["help"]))
			b.set_meta("answer", aid)
			if String(picks.get(qid, "")) == aid:
				m._primary(b)
		# What the answer under the pointer gives, on a computer (the
		# Entity's bubble says it too; a phone holds a button for it).
		m._gap(2)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		m.box.add_child(row)
		var bk: Button = m._button(T["back"], back.bind(m), row)
		bk.set_meta("help", "start:quiz_back")
		bk.custom_minimum_size.x = 160.0
		return
	# The summary: what you'll begin with, under the Noble's word.
	if st != "":
		m.box.add_child(Court.noble_says(Court.line("summary", st), st, small))
	var sum := "\n".join(NewStart.summary(picks))
	m.box.add_child(Entity.says(sum, 34.0 if small else 46.0, String(T["summary"]).to_upper(), false))
	m._gap(4)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	m.box.add_child(row2)
	var ch: Button = m._button(T["change"], func():
		q = 0
		m.open("quiz"), row2)
	ch.set_meta("help", "start:change")
	ch.custom_minimum_size.x = 170.0
	var go: Button = m._button(T["begin"], request.bind(m), row2)
	go.set_meta("help", "start:request")
	go.set_meta("request", true)
	go.custom_minimum_size.x = 240.0
	m._primary(go)


## Ask for the Grace (the summary): the Noble's answer, the court's last step.
static func request(m) -> void:
	if not NewStart.complete(picks):
		_ask_missing(m)
		return
	Court.step = "send"
	m.main.sfx("ui_confirm")
	m.open("court")


## An answer is missing: the gates if it's the home, else the questions.
static func _ask_missing(m) -> void:
	if NewStart.answer("home", String(picks.get("home", ""))).is_empty():
		Court.step = "gate"
		m.open("court")
		return
	q = 0
	m.open("quiz")


static func _answer(m, qid: String, aid: String) -> void:
	picks[qid] = aid
	q += 1
	m.main.sfx("ui_confirm")
	m.open("quiz")


## To the station (the court's last step): the answers' results, the
## climber made, and their home station, where the first tournament begins
## (start_flow.gd).
static func begin(m) -> void:
	var main = m.main
	var prof = main.profile
	if not NewStart.complete(picks):
		_ask_missing(m)
		return
	NewStart.apply(prof, picks)
	Training.require(prof)  # (the towers wait for the Noble's Grace: training.gd)
	StartFlow.set_on(prof, true)  # (then the first station, one press at a time: start_flow.gd)
	prof.created = true
	prof.save()
	NewStart.note_made()
	if main.player != null:
		Train.dress(prof, main.player)  # (the start's heirlooms, and the basic sword or bow where they leave a slot empty: basic_gift.gd)
		NewStart.dress(prof, main.player)
	main.climbers.apply_appearance()
	main.sfx("ui_confirm")
	Engine.set_meta("sixfold_title_seen", true)
	reset()
	m.close()
	if main.choosing_tower and not main.on_train:
		# To the home station: the first tournament (the training) begins,
		# then the station's tour and the train (start_flow.gd).
		prof.station = ""
		prof.last_tower = prof.home
		main.tower = prof.home
		main.open_train()
		m.station_page.flow_shown = true  # (the Entity's bar at the gym: Begin the tournament)
		m.go_station(Travel.home(prof), "gym", "", [], false)  # (no whistle: no train brought them)


static func _mode(main) -> String:
	return "touch" if main.touch_active else ("pad" if main.pad_active else "keys")
