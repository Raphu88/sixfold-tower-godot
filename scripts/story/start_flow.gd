extends RefCounted
## A NEW CLIMBER'S FIRST STATION: what follows the Noble's court (court.gd)
## for a climber made through it, one press at a time, on the home
## station's gym (station_page.gd shows this bar at the top of the gym in
## place of the stop's tips, like the Entity's tour bar):
##
##   arrival  the climber steps off at their home station: the Entity says
##            where they are and that the first tournament, their training,
##            starts now (kept in the Archive: "home_arrival"); Begin starts
##            the tournament's first phase (tutorial.gd start_next). An
##            experienced player (tutorial.gd experienced) may Skip to the
##            final instead (the gym card's own Skip, which asks first)
##   next     a phase finished (arena.gd after_train brings them back here
##            with its stars on the card): the Entity names the next phase,
##            and Begin starts it. A phase left from the pause menu comes
##            back to the plain gym card instead, with Resume
##   grace    the final played, the Grace granted: the Noble's word from
##            the stands, then the Entity's tour of the station (tour.gd),
##            which ends on the train (and the train's own tour)
## The climber is in this flow from the court's "To the station" until the
## station's tour ends (tutorial.gd state "flow"); old saves never are, and
## land on the plain gym card as before.
##
## Every word is here (and in the Data editor).

const Tutorial := preload("res://scripts/tutorial/tutorial.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Stations := preload("res://scripts/train/stations.gd")
const Travel := preload("res://scripts/train/travel.gd")
const Guide := preload("res://scripts/story/guide.gd")

## The Entity's words on the bar ("next" by the phase coming next), the
## bar's tag, and its buttons. {station}, {noble} and {name} are filled in.
static var TEXT := {
	"arrival": "{station}: your home station. Your first tournament starts now, in the gym, and it's your training. I'll talk you through every step.",
	"next": ["", "The training floor's done. Next, the gauntlet: a floor of your home tower by the real rules.", "Next, the final: three bouts in the arena. Finish it, win or lose, and the Grace is yours."],
	"grace": "\"The Grace is yours, {name}. The towers are open to you.\" That was {noble}, from the stands. Before you board the train, let me show you round this station.",
	"tag_arrival": "Your home station",
	"tag_next": "The first tournament",
	"tag_grace": "The Noble's Grace",
	"go_phase": "Begin: %s",
	"go_tour": "Show me round",
	"skip": "Skip to the final",
	"cant": "Not now: %s",
	"no_name": "climber",
}


## The climber is in the first-station flow.
static func on(profile) -> bool:
	return profile != null and bool(Tutorial.state(profile).get("flow", false))


static func set_on(profile, yes: bool) -> void:
	if profile == null:
		return
	Tutorial.state(profile)["flow"] = yes


## Where the flow is: "arrival" (nothing played yet), "next" (a phase to
## play), "grace" (the final played), or "" (not in the flow).
static func stage(profile) -> String:
	if not on(profile):
		return ""
	if Tutorial.finished(profile):
		return "grace"
	if Tutorial.next_phase(profile) == 0 and Tutorial.resume_step(profile, 0) == 0 and not Tutorial.phase_done(profile, 0):
		return "arrival"
	return "next"


## The Entity's words for the stage, filled for this climber and station.
static func words(main, station: String) -> String:
	var prof = main.profile
	var st := Stations.station(station)
	var nm := String(prof.appearance.get("name", "")) if prof != null else ""
	var text := ""
	match stage(prof):
		"arrival":
			text = String(TEXT["arrival"])
		"next":
			var ph := Tutorial.next_phase(prof)
			text = String(TEXT["next"][clampi(ph, 0, TEXT["next"].size() - 1)])
			if text == "":
				text = String(TEXT["arrival"])
		"grace":
			text = String(TEXT["grace"])
	text = text.replace("{station}", String(st.get("name", ""))).replace("{noble}", String(st.get("noble", "")))
	return text.replace("{name}", nm if nm != "" else String(TEXT["no_name"]))


## The bar at the top of the gym (station_page.gd _top_words): the Entity's
## words, Begin (or Show me round) and, for an experienced player before the
## final, Skip to the final.
static func bar(sp, parent: Node, small: bool) -> Control:
	var m = sp.m
	var main = m.main
	var prof = main.profile
	var stg := stage(prof)
	var mode := "touch" if main.touch_active else ("pad" if main.pad_active else "keys")
	var row: HBoxContainer = Entity.says(Entity.fill_keys(words(main, sp.station), mode, main.pad_ps), 30.0 if small else 40.0, String(TEXT["tag_" + stg]), false)
	row.set_meta("flow_bar", stg)
	if stg == "arrival":
		Guide.also_told("home_arrival")  # (the Entity's word on arriving, kept in the Archive)
	row.set_meta("arrange", "note")
	var col: Node = row.get_child(1).get_child(0)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6 if small else 10)
	col.add_child(btns)
	var label := String(TEXT["go_tour"]) if stg == "grace" else String(TEXT["go_phase"]) % String(Tutorial.PHASES[Tutorial.next_phase(prof)]["short"])
	var gb: Button = m._button(label, go.bind(m), btns)
	gb.set_meta("flow", "go")
	gb.set_meta("help", "flow:tour" if stg == "grace" else "flow:go")
	gb.custom_minimum_size = Vector2(150.0 if small else 190.0, 34.0 if small else 38.0)
	m._primary(gb)
	if stg != "grace" and Tutorial.next_phase(prof) < 2 and Tutorial.can_skip(prof):
		var sk: Button = m._button(String(TEXT["skip"]), func(): sp._skip_basics(), btns)
		sk.set_meta("flow", "skip")
		sk.set_meta("help", "flow:skip")
		sk.custom_minimum_size = Vector2(120.0 if small else 150.0, 34.0 if small else 38.0)
	parent.add_child(row)
	return row


## Begin (the next phase) or Show me round (the station's tour, then the train).
static func go(m) -> void:
	var main = m.main
	var prof = main.profile
	var sp = m.station_page
	sp.flow_shown = false
	if stage(prof) == "grace":
		if m.get("tour") != null and not Travel.TOURS.get("station", []).is_empty():
			m.tour.start("station", "train")
		else:
			to_train(m)
		return
	var why := Tutorial.start_next(main, sp.station)
	if why != "":
		sp.flow_shown = true
		sp._again("basics:basics", [String(TEXT["cant"]) % why], "ui_back")


## The station's tour is over (its last step, or Skip): the flow ends, and
## on to the train, whose own tour starts the first time.
static func to_train(m) -> void:
	var prof = m.main.profile if m.main != null else null
	set_on(prof, false)
	if prof != null:
		prof.save()
	m.leave_station()
	var Tour = load("res://scripts/story/tour.gd")
	if m.get("tour") != null and not m.tour.active() and not Tour.seen("train"):
		m.tour.start("train")
