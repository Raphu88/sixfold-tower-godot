extends RefCounted
## THE NOBLE'S COURT: where a new climber asks for the Grace (menu.gd's
## "court" page, drawn over court_view.gd; the steps between are
## start_pages.gd's). It follows the opening, whose last screen urges you to
## become a climber and go to your Noble's court.
##
##   gate    at the court's gates the Entity asks which city you grew up in
##           (the questionnaire's home question, new_start.gd QUESTIONS
##           "home"): one button a station, its city and its tower. The
##           court is that city's Noble's; its tower is your first climb and
##           its station your home (new_start.gd apply)
##   greet   inside, the herald announces you and the Noble greets you (the
##           Entity's first-time word on the court above); Step forward goes
##           on to the name and pronouns, the look and the Noble's questions
##           (start_pages.gd "create_name", appearance_page.gd "create",
##           start_pages.gd "quiz"), each page with the court behind it and
##           the Noble's line over it
##   send    after the summary's "Ask for the Grace": the Noble sends you to
##           the station's gym (the first tournament is your training, and
##           the Grace comes after its final); To the station makes the
##           climber (start_pages.gd begin) and the station begins
##           (start_flow.gd)
## Back goes a step back all the way to the title.
##
## Every word is here (LINES: what the herald and the Noble say; TEXT: the
## page's words) and each Noble's look (LOOKS), all in the Data editor; the
## Nobles' names are stations.gd STATIONS "noble". {noble}, {city}, {tower}
## and {name} are filled in, and the pronoun tokens (pronouns.gd) once the
## climber has chosen them. All first drafts, to be rewritten.

const Stations := preload("res://scripts/train/stations.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Pronouns := preload("res://scripts/story/pronouns.gd")
const Appearance := preload("res://scripts/draw/appearance.gd")
const StationView := preload("res://scripts/train/station_view.gd")
const UI := preload("res://scripts/ui/ui.gd")
const NewStart := preload("res://scripts/story/new_start.gd")

## What's said in the court: the Entity at the gates ("gate"), the herald
## ("herald", "herald_send") and the Noble (the rest; "past" and "why" ask
## the questionnaire's questions, "name" and "look" head those pages).
static var LINES := {
	"gate": "Which court? The one in the city where you grew up. Its Noble grants your Grace, its tower will be your first, and its station your home.",
	"herald": "One who would climb stands before {noble}, Noble of {city}, to ask the Grace!",
	"greet": "\"So. You want my Grace. Everyone who climbs from {city} stands where you're standing now. Before I give anything, tell me who you are.\"",
	"name": "\"Your name, and how my court should speak of you.\"",
	"look": "\"Let me look at you.\"",
	"past": "\"What did you do before you chose to climb?\"",
	"why": "\"And what made you choose it?\"",
	"summary": "\"Then this is how you'll begin.\"",
	"send": "\"The Grace isn't given, {name}. It's earned. Go to the station: in its gym your first tournament is waiting, and it's your training. Finish its final, win or lose, and the Grace is yours. Then the towers will open to you.\"",
	"herald_send": "The Noble has heard {them}. {They} go{es} to the gym!",
}

static var TEXT := {
	"title": "The Noble's court",
	"gate_sub": "Every climber asks a Noble for the Grace first",
	"near": "near %s",
	"city_help": "You grew up in %s, near %s. Its Noble, %s, holds court there. Your first climb is in that tower, and its station is your home.",
	"herald": "THE HERALD",
	"noble_tag": "%s, NOBLE OF %s",
	"step_forward": "Step forward",
	"to_station": "To the station",
	"back": "Back",
	"no_name": "climber",
	"look_sub": "%s, Noble of %s: %s",
}

## Each Noble's look (appearance.gd ids, or "#rrggbb" on a colour row), by
## station; anything not named is appearance.gd DEFAULTS. Every Noble wears
## a circlet.
static var LOOKS := {
	"gryphon": {"body": "feminine", "build": "slight", "skin": "fair", "hair": "long", "hair_color": "grey", "eyes": "dark",
		"clothes": "robe", "tunic": "#2e3f6e", "cloak_style": "mantle", "cloak": "#45609e", "trim": "gold", "pattern": "embroidered", "hood": "down", "accessory": "circlet", "belt": "gold"},
	"kraken": {"body": "feminine", "build": "average", "skin": "olive", "hair": "braid", "hair_color": "black", "eyes": "dark",
		"clothes": "longcoat", "tunic": "#1d4a4e", "cloak_style": "long", "cloak": "teal", "trim": "silver", "pattern": "banded", "hood": "down", "accessory": "circlet", "belt": "black"},
	"wyvern": {"body": "masculine", "build": "broad", "skin": "fair", "hair": "short", "hair_color": "copper", "beard": "full", "eyes": "brown",
		"clothes": "doublet", "tunic": "oxblood", "cloak_style": "mantle", "cloak": "crimson", "trim": "gold", "pattern": "fur", "hood": "down", "accessory": "circlet", "belt": "studded"},
	"manticore": {"body": "masculine", "build": "tall", "skin": "deep", "hair": "locks", "hair_color": "black", "eyes": "dark",
		"clothes": "robe", "tunic": "cream", "cloak_style": "long", "cloak": "ochre", "trim": "gold", "pattern": "striped", "hood": "down", "accessory": "circlet", "belt": "gold"},
	"firebird": {"body": "feminine", "build": "athletic", "skin": "tan", "hair": "tied", "hair_color": "copper", "eyes": "hazel",
		"clothes": "tabard", "tunic": "#8a3014", "cloak_style": "half", "cloak": "crimson", "trim": "gold", "pattern": "embroidered", "hood": "down", "accessory": "circlet", "belt": "red"},
	"chimera": {"body": "masculine", "build": "lean", "skin": "brown", "hair": "swept", "hair_color": "black", "beard": "goatee", "eyes": "dark",
		"clothes": "coat", "tunic": "olive", "cloak_style": "long", "cloak": "moss", "trim": "gold", "pattern": "quilted", "hood": "down", "accessory": "circlet", "belt": "green"},
}
## The herald's look: a tabard in the city's colour (filled in), no cloak.
static var HERALD := {"body": "masculine", "build": "lean", "skin": "olive", "hair": "cropped", "hair_color": "brown",
	"clothes": "tabard", "cloak_style": "none", "hood": "down", "belt": "black", "accessory": "none"}

## Where the court is: "gate", "greet" or "send".
static var step := "gate"


static func reset() -> void:
	step = "gate"


## The home station chosen at the gates ("" before).
static func home_station(picks: Dictionary) -> String:
	var tw := String(picks.get("home", ""))
	for st in Stations.STATIONS:
		if String(st["tower"]) == tw:
			return String(st["id"])
	return ""


## A line with the Noble, the city, the tower and the climber's name filled in.
static func fill(text: String, station: String, climber := "") -> String:
	var st := Stations.station(station) if station != "" else {}
	var tw := String(st.get("tower", ""))
	text = text.replace("{noble}", String(st.get("noble", "")))
	text = text.replace("{city}", String(st.get("name", "")))
	text = text.replace("{tower}", String(Towers.TOWERS.get(tw, {}).get("name", "")))
	text = text.replace("{name}", climber if climber != "" else String(TEXT["no_name"]))
	return Pronouns.fill(text)


## A line of LINES, filled.
static func line(key: String, station: String, climber := "") -> String:
	return fill(String(LINES.get(key, "")), station, climber)


## The Noble's look, ready to draw (appearance.gd look()).
static func noble_look(station: String) -> Dictionary:
	var app: Dictionary = Appearance.DEFAULTS.duplicate()
	app.merge(LOOKS.get(station, {}), true)
	return Appearance.look(app)


static func herald_look(station: String) -> Dictionary:
	var app: Dictionary = Appearance.DEFAULTS.duplicate()
	app.merge(HERALD, true)
	var st := Stations.station(station) if station != "" else {}
	app["tunic"] = Appearance.custom_id(Color(st.get("banner", Color(0.34, 0.3, 0.4))).darkened(0.1))
	return Appearance.look(app)


## The court behind the page showing (menu.gd, as a page opens): the city's
## colours and its Noble once chosen, the throne in the middle on the
## court's own page and to the right beside the creation pages' panel.
static func sync_view(m, which: String) -> void:
	var v = m.get("court_view")
	if v == null:
		return
	var st := home_station(load("res://scripts/story/start_pages.gd").picks)
	if which == "court" and step == "gate":
		st = ""  # (at the gates: the hall waits, the throne empty)
	if v.station != st:
		v.station = st
		v.noble_look = noble_look(st) if st != "" else {}
		v.herald_look = herald_look(st)
	v.focus_x = 0.5 if which == "court" else 0.82
	if which != "court":
		v.stage = -1.0
	v.queue_redraw()


# --- the page --------------------------------------------------------------------------

static func build(m) -> void:
	var small: bool = m.compact()
	var vw: float = m.get_viewport_rect().size.x
	var wide := minf(vw - (24.0 if small else 80.0), 760.0)
	match step:
		"gate":
			_gate(m, small, wide)
		"send":
			_send(m, small, wide)
		_:
			_greet(m, small, wide)


static func _climber(m) -> String:
	return String(Appearance.normalized(m.main.profile.appearance).get("name", "")) if m.main != null else ""


static func _gate(m, small: bool, wide: float) -> void:
	var picks: Dictionary = load("res://scripts/story/start_pages.gd").picks
	var said: Control = Entity.says(String(LINES["gate"]), 34.0 if small else 46.0, String(TEXT["title"]).to_upper(), false)
	said.custom_minimum_size.x = wide
	said.set_meta("court_line", "gate")
	m.box.add_child(said)
	var grid: GridContainer = m._grid(3, 8, 6 if small else 8)
	for st in Stations.STATIONS:
		var tw := String(st["tower"])
		var tname: String = NewStart._the(String(Towers.TOWERS.get(tw, {}).get("name", tw)))
		var b: Button = m._button("%s\n%s" % [String(st["name"]), TEXT["near"] % tname], _choose.bind(m, tw), grid)
		b.custom_minimum_size = Vector2((wide - 16.0) / 3.0, 48.0 if small else 56.0)
		b.add_theme_font_size_override("font_size", 14 if small else 16)
		b.set_meta("help", "start:city")
		b.set_meta("help_desc", String(TEXT["city_help"]) % [String(st["name"]), tname, String(st["noble"])])
		b.set_meta("city", tw)
		if String(picks.get("home", "")) == tw:
			m._primary(b)
			b.set_meta("court_next", true)
	var row := _row(m, small)
	var bk: Button = m._button(TEXT["back"], back.bind(m), row)
	bk.set_meta("help", "start:court_back")
	bk.custom_minimum_size.x = 120.0 if small else 140.0


static func _choose(m, tower: String) -> void:
	load("res://scripts/story/start_pages.gd").picks["home"] = tower
	step = "greet"
	m.main.sfx("ui_confirm")
	m.open("court")


static func _greet(m, small: bool, wide: float) -> void:
	var main = m.main
	var st := home_station(load("res://scripts/story/start_pages.gd").picks)
	m.box.add_child(_herald(line("herald", st), wide, small))
	var told: String = main.tip_now("court") if main != null else ""
	if told != "":
		var tip: Control = Entity.says(Entity.fill_keys(told, _mode(main), main.pad_ps), 28.0 if small else 34.0)
		tip.custom_minimum_size.x = wide
		m.box.add_child(tip)
	var said := noble_says(line("greet", st), st, small)
	said.custom_minimum_size.x = wide
	said.set_meta("court_line", "greet")
	m.box.add_child(said)
	var row := _row(m, small)
	var bk: Button = m._button(TEXT["back"], back.bind(m), row)
	bk.set_meta("help", "start:court_back")
	bk.custom_minimum_size.x = 120.0 if small else 140.0
	var go: Button = m._button(TEXT["step_forward"], func():
		main.sfx("ui_confirm")
		m.open("create_name"), row)
	go.set_meta("help", "start:court_next")
	go.set_meta("court_next", true)
	go.custom_minimum_size.x = 170.0 if small else 200.0
	m._primary(go)


static func _send(m, small: bool, wide: float) -> void:
	var SP = load("res://scripts/story/start_pages.gd")
	var st := home_station(SP.picks)
	var said := noble_says(line("send", st, _climber(m)), st, small)
	said.custom_minimum_size.x = wide
	said.set_meta("court_line", "send")
	m.box.add_child(said)
	m.box.add_child(_herald(line("herald_send", st), wide, small))
	var row := _row(m, small)
	var bk: Button = m._button(TEXT["back"], back.bind(m), row)
	bk.set_meta("help", "start:court_back")
	bk.custom_minimum_size.x = 120.0 if small else 140.0
	var go: Button = m._button(TEXT["to_station"], SP.begin.bind(m), row)
	go.set_meta("help", "start:begin")
	go.set_meta("begin", true)
	go.set_meta("court_next", true)
	go.custom_minimum_size.x = 190.0 if small else 220.0
	m._primary(go)


## Back a step: the send step to the summary, the greeting to the gates,
## the gates to the title.
static func back(m) -> void:
	var SP = load("res://scripts/story/start_pages.gd")
	match step:
		"send":
			step = "greet"
			SP.q = SP.asked().size()
			m.open("quiz")
		"greet":
			if SP.walk_on():
				m.open("home")  # (the city question: the walk comes after it)
			else:
				step = "gate"
				m.open("court")
		_:
			m.open("title")


static func _row(m, small: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10 if small else 14)
	m.box.add_child(row)
	return row


static func _mode(main) -> String:
	return "touch" if main.touch_active else ("pad" if main.pad_active else "keys")


## The herald's proclamation: flat gilt words under their tag.
static func _herald(text: String, wide: float, small: bool) -> Control:
	var l := Label.new()
	l.text = "%s:  %s" % [TEXT["herald"], text]
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = wide
	l.add_theme_font_size_override("font_size", 13 if small else 15)
	l.add_theme_color_override("font_color", Color(UI.GILT_HI, 0.92))
	l.set_meta("herald", true)
	return l


## What the Noble says: a gilt-framed bubble with the Noble's crest beside
## it and their name over the words (like the Entity's, in the court's gold).
static func noble_says(text: String, station: String, small := false) -> HBoxContainer:
	var st := Stations.station(station) if station != "" else {}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crest := Crest.new()
	crest.col = Color(st.get("banner", Color(0.4, 0.3, 0.5)))
	var face := 40.0 if small else 52.0
	crest.custom_minimum_size = Vector2(face, face)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", UI.box(Color(0.11, 0.075, 0.07, 0.95), Color(UI.GILT, 0.75), 8, 1, 10.0))
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bubble)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	bubble.add_child(col)
	var tag := Label.new()
	tag.text = (String(TEXT["noble_tag"]) % [String(st.get("noble", "")), String(st.get("name", ""))]).to_upper()
	UI.style_label(tag, "eyebrow", 13 if small else 14, Color(UI.GILT, 0.95))
	col.add_child(tag)
	var l := Label.new()
	l.text = Pronouns.fill(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 160.0
	l.add_theme_font_size_override("font_size", UI.SIZE_BODY + 1)
	l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.84))
	col.add_child(l)
	row.set_meta("noble_line", l.text)
	return row


## The Noble's crest beside their words: a gilt ring in the city's colour
## with a crown (station_view.gd's icon).
class Crest extends Control:
	var col := Color(0.4, 0.3, 0.5)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		var b := UI.Draw.Batch.new()
		b.contact(c + Vector2(2, r * 0.9), r * 0.8, 0.35)
		b.disc(c, r, UI.GILT.darkened(0.2))
		b.disc(c, r * 0.82, col.darkened(0.35))
		b.flush(self)
		StationView.icon(self, "noble", c, r * 0.75, UI.GILT_HI, 1.8)
