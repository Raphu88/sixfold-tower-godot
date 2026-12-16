extends RefCounted
## A new climber's start: everything between pressing New Climber and the
## first step into a tower, as data that's easy to rewrite. In order:
##
##   1. The opening (start_pages.gd "home", "intro" and "walk"): the Entity
##      asks which city you grew up in (the home question: its Noble's
##      court, its tower your first, its station your home), then tells the
##      story in six pictures (INTRO, one idea a screen, drawn by opening.gd),
##      broken up by three short walks through that city (city_walk.gd
##      ORDER: the market, the parade, the last steps to the Noble's gates),
##      ending by urging you to ask for the Grace. New Climber (and Start
##      over) plays it, Skip at any time; it also plays once on a device's
##      first launch (no climber made yet: opening_due), and the title's "The
##      opening" button plays it again (ending on the title). With
##      city_walk.gd WALK "on" off, the opening is the six pictures alone and
##      the court asks the city at its gates.
##   2. The Noble's court (court.gd, drawn by court_view.gd): inside,
##      the herald announces you and the Noble asks the rest: the name and
##      pronouns (start_pages.gd "create_name"), the look (appearance_page.gd
##      "create"), then the questionnaire (start_pages.gd "quiz"): QUESTIONS
##      but the home, one at a time, and a summary. "Ask for the Grace", and
##      the Noble sends you to the station's gym: the first tournament is
##      your training, and the Grace comes after its final.
##   3. The home station (start_flow.gd): the first tournament begins, its
##      three phases one after another (tutorial.gd), then the Entity's tour
##      of the station, then the train.
## apply() gives the questionnaire's results: the starting weapon and armour
## (worn, and like everything worn never lost on a fall), the home tower
## (profile.home: the starting tower and, with the stations, the home
## station), crystals, a starting title, a contract, and how hard the start
## is. No question leans toward the Bonded or the Unbound.
##
## Also here: the one-time clearing of climbers made before this new start
## (clear_old_once), with a notice on the title screen explaining why.
##
## INTRO holds the story's words, the Entity's own (first drafts); any line
## is easy to rewrite here.

const Slots := preload("res://scripts/core/slots.gd")
const Gear := preload("res://scripts/items/gear.gd")
const BasicGift := preload("res://scripts/items/basic_gift.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Pronouns := preload("res://scripts/story/pronouns.gd")
const Contracts := preload("res://scripts/train/contracts.gd")
const Essence := preload("res://scripts/growth/essence.gd")

## The opening: the Entity tells the story itself, in order, one idea a
## screen (each screen's scene is drawn by opening.gd). [what it covers (a
## note for the writer), the line]. It speaks to "you" with no pronouns: they're
## chosen later, at the court. The last screen ends by urging you to become
## a climber and go to your Noble's court for the Grace (court.gd). Screen 5
## is the carriage (opening.gd): a picture of the ride every climber takes
## once they have the Grace, not a boarding.
static var INTRO := [
	["The world nearly unmade, and the six who held it",
		"Let me tell you how things are. Once, people drew every essence at once, raw and unmeasured, and the world began to tear. I remember it. Six of them held it together."],
	["The towers, the wells and the guardians",
		"What they built still stands: six towers over six wells of essence. In each lives a guardian beast that hands the essence out safely, as marks on those who climb."],
	["The dead land and the Turning",
		"Between the towers the land is dead, or deadly. Only the Turning crosses it: a train that runs on essence and circles the six cities."],
	["Why people climb",
		"Climbing is how the world goes on. Crystals from the towers light the cities, and marked climbers win fame, power and coin. Most climbers are young. Most come down marked."],
	["The ride every climber takes",
		"Picture it: the conductor's nod, the doors sliding shut, your first tower growing in the window. Every climber rides out like that. None rides without a Noble's Grace."],
	["The Entity, and the Grace",
		"And me? Nobody else can see me. Every climber has one of me, and nobody talks about it much. I have no name; people say the Entity. Go to your Noble's court, ask for the Grace, and become a climber. I'll be beside you."],
]

## The questions, in order. Each: "id", "ask" (the Entity's question), and
## "answers": [{"id", "name", "help" (what it gives, for the button's help
## and the summary)}]. The home question's answers are the six towers.
static var QUESTIONS := [
	{"id": "past", "ask": "What did you do before choosing to become a climber?",
		"answers": [
			{"id": "soldier", "name": "Soldier", "help": "You start with a sword and chain armour."},
			{"id": "hunter", "name": "Hunter", "help": "You start with a shortbow, a dagger and leather armour."},
			{"id": "labourer", "name": "Labourer", "help": "You start with a war hammer and padded armour."},
			{"id": "beggar", "name": "Beggar", "help": "You start with a dagger and no armour."},
			{"id": "scholar", "name": "Scholar", "help": "You start with a sword cane and padded armour."},
			{"id": "sailor", "name": "Sailor", "help": "You start with a flintlock pistol and leather armour (and the usual sword)."},
		]},
	{"id": "home", "ask": "Where did you grow up?",
		"answers": []},  # (filled from the towers: home_answers)
	{"id": "why", "ask": "What made you choose to become a climber?",
		"answers": [
			{"id": "born", "name": "Born into it", "help": "The easiest start: fine gear, 30 crystals and your family's title."},
			{"id": "hired", "name": "Hired by someone", "help": "A middle start: common gear, 15 crystals, a title from your employer and a contract from the Noble already in hand."},
			{"id": "self", "name": "Self made", "help": "The hardest start: worn gear, no crystals and no title, but renown comes a quarter faster until your first title."},
		]},
]

## What each answer gives. Weapons are weapons.gd ids, armour gear.gd ARMOR ids
## ("" for none). A new climber also starts with the basic shortbow
## (basic_gift.gd) unless a ranged weapon is given here, and the basic sword
## unless a melee weapon is (the Sailor keeps the sword beside the
## flintlock). Those two are gifts: fall with a weapon slot empty and
## the outfitter gives one back.
static var PAST := {
	"soldier": {"melee": "sword", "ranged": "", "armor": "chain"},
	"hunter": {"melee": "dagger", "ranged": "shortbow", "armor": "leather"},
	"labourer": {"melee": "war_hammer", "ranged": "", "armor": "padded"},
	"beggar": {"melee": "dagger", "ranged": "", "armor": ""},
	"scholar": {"melee": "sword_cane", "ranged": "", "armor": "padded"},
	"sailor": {"melee": "", "ranged": "flintlock", "armor": "leather"},
}

## How you came to climb: the gear's quality ("fine", "common", or "worn":
## common and worn down to `wear` until the Regard), crystals (of your home
## tower's kind), the title worn from the start (renown.gd TITLES; "" for
## none), a contract from the Noble in hand, and renown faster until your
## first title (0.25 = a quarter more).
static var WHY := {
	"born": {"quality": "fine", "crystals": 30, "title": "family", "contract": false, "renown_boost": 0.0},
	"hired": {"quality": "common", "crystals": 15, "title": "hired", "contract": true, "renown_boost": 0.0},
	"self": {"quality": "worn", "crystals": 0, "title": "", "contract": false, "renown_boost": 0.25},
}
## Worn gear's condition at the start (gear.gd: at 0.25 or less a piece is badly worn).
const WORN_START := 0.45

static var TEXT := {
	# The questionnaire page.
	"quiz_title": "Before the Noble",
	"quiz_sub": "The Noble's questions. Your answers decide how you begin.",
	"question": "Question %d of %d",
	"home_name": "Near %s",
	"home_help": "You grew up near %s. Your first climb is there, and its station is your home.",
	"back": "Back",
	"change": "Change answers",
	"begin": "Ask for the Grace",
	"summary": "How you begin",
	"sum_gear": "Gear: %s",
	"sum_home": "Home: near %s",
	"sum_crystals": "Crystals: %d of %s",
	"sum_none": "Crystals: none",
	"sum_title": "Title: %s",
	"sum_no_title": "Title: none yet",
	"sum_contract": "A contract from the Noble, in hand",
	"sum_boost": "Renown comes a quarter faster until your first title",
	"quality_fine": "fine",
	"quality_common": "common",
	"quality_worn": "worn",
	"no_armour": "no armour",
	"and": " and ",
	# The name step.
	"name_title": "Who climbs?",
	"name_sub": "A name, and how others speak of you.",
	"name": "Name",
	"name_hint": "optional",
	"dice": "Dice",
	"pronouns": "Pronouns",
	"pronoun_help": "Others will speak of you as {they} and {them}: \"{They} climb{s} well.\"",
	"pronoun_example":"Others will say: \"{They} {are} climbing. I saw {them} on the stair; the mark is {theirs}.\"",
	"next": "Next",
	# The opening (the illustrated introduction).
	"intro_next": "Next",
	"intro_skip": "Skip",
	"intro_go": "Continue",
	"intro_court": "To the Noble's court",
	"opening": "The opening",
	# The one-time clearing of old climbers.
	"cleared": "A new start has come to the towers. Climbers made before it can't follow, so they were cleared, once. Your settings are kept. Make a new climber: it begins with the new start.",
	"cleared_ok": "Understood",
	# The title screen.
	"continue": "Continue",
	"new_climber": "New Climber",
	"climbers": "Climbers",
	"full": "All six slots are full. Delete a climber in Climbers to make room.",
	"title_none": "No climber yet. Make one with New Climber.",
	"title_empty": "This slot is empty. New Climber begins one here.",
}


# --- the settings file: made climbers, the one-time clearing ------------------------

static func _settings() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(Slots.settings_path())
	return cfg


## How many climbers have been made on this device (the intro can be skipped after one).
static func made() -> int:
	return int(_settings().get_value("start", "made", 0))


static func note_made() -> void:
	var cfg := _settings()
	cfg.set_value("start", "made", int(cfg.get_value("start", "made", 0)) + 1)
	cfg.save(Slots.settings_path())


## A climber was made before on this device. (The opening always offers
## Skip now; this is kept for old callers.)
static func can_skip_intro() -> bool:
	return made() > 0


## The opening plays before the title: the first launch on this device (it
## was never seen, and no climber was ever made here or is kept here). A
## returning player is never sent through it; the title's button replays it.
static func opening_due() -> bool:
	var cfg := _settings()
	return not bool(cfg.get_value("start", "opening_seen", false)) and int(cfg.get_value("start", "made", 0)) == 0 and not Slots.any()


## The opening has been seen (watched to its end, skipped or left).
static func note_opening_seen() -> void:
	var cfg := _settings()
	if bool(cfg.get_value("start", "opening_seen", false)):
		return
	cfg.set_value("start", "opening_seen", true)
	cfg.save(Slots.settings_path())


## Clears every climber made before the new start, once (a marker in the
## settings file). A copy of each cleared file is kept beside it, in case.
## Returns true if any climber was cleared (the title then shows a notice).
static func clear_old_once() -> bool:
	Slots.migrate()  # (a save from before slots moves into slot 1 first)
	var cfg := _settings()
	if cfg.has_section_key("start", "cleared"):
		return false
	var any := false
	for i in range(1, Slots.MAX + 1):
		var p := Slots.path(i)
		if not FileAccess.file_exists(p):
			continue
		if Slots.exists(i):
			any = true
			var copy := p.get_basename() + "_before_new_start.cfg"
			if not FileAccess.file_exists(copy):
				DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(copy))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	cfg = _settings()
	cfg.set_value("start", "cleared", 1)
	cfg.set_value("start", "notice", any)
	cfg.set_value("slots", "current", 1)
	cfg.save(Slots.settings_path())
	Slots.forget()
	return any


## The title's notice that old climbers were cleared, until it's dismissed.
static func notice_pending() -> bool:
	return bool(_settings().get_value("start", "notice", false))


static func dismiss_notice() -> void:
	var cfg := _settings()
	cfg.set_value("start", "notice", false)
	cfg.save(Slots.settings_path())


# --- the questionnaire ----------------------------------------------------------------

## The home question's answers: one per tower.
static func home_answers() -> Array:
	var out: Array = []
	for id in Towers.ORDER:
		var nm := String(Towers.TOWERS[id]["name"])
		out.append({"id": id, "name": TEXT["home_name"] % _the(nm), "help": TEXT["home_help"] % _the(nm)})
	return out


static func _the(nm: String) -> String:
	return ("the " + nm.substr(4)) if nm.begins_with("The ") else nm


## A question's answers (the home question's from the towers).
static func answers(q: Dictionary) -> Array:
	return home_answers() if String(q["id"]) == "home" else q["answers"]


static func answer(qid: String, aid: String) -> Dictionary:
	for q in QUESTIONS:
		if String(q["id"]) == qid:
			for a in answers(q):
				if String(a["id"]) == aid:
					return a
	return {}


## True once every question has an answer.
static func complete(picks: Dictionary) -> bool:
	for q in QUESTIONS:
		if answer(String(q["id"]), String(picks.get(q["id"], ""))).is_empty():
			return false
	return true


## The starting pieces for a past and a quality: {carried slot: gear record}.
static func start_pieces(past: String, quality: String) -> Dictionary:
	var p: Dictionary = PAST.get(past, PAST["soldier"])
	var rarity := "fine" if quality == "fine" else "common"
	var out := {}
	for slot in ["melee", "ranged", "armor"]:
		var id := String(p.get(slot, ""))
		if id == "" or not Gear.is_gear(id):
			continue
		# Fine: the hand-made Fine design on that very piece (a Ferryman's
		# Knife for a dagger), else the piece with its hand-chosen trait
		# (gear.gd gift_on, GIFT_TRAIT).
		out[slot] = Gear.gift_on(id, "fine") if rarity == "fine" else Gear.make(id)
	return out


## Gives a new climber the answers' results (before the first climb).
## `picks`: {"past", "home", "why"} answer ids. Saves.
static func apply(profile, picks: Dictionary) -> void:
	var past := String(picks.get("past", "soldier"))
	var home := String(picks.get("home", Towers.ORDER[0]))
	var why := String(picks.get("why", "self"))
	if not PAST.has(past):
		past = "soldier"
	if not Towers.TOWERS.has(home):
		home = Towers.ORDER[0]
	if not WHY.has(why):
		why = "self"
	var w: Dictionary = WHY[why]
	profile.origin = {"past": past, "home": home, "why": why}
	profile.home = home
	profile.last_tower = home
	# The starting weapon and armour, worn (a fall never takes what you wear).
	# The basic sword and bow (basic_gift.gd) fill only the weapon slots the past leaves empty.
	var pieces := start_pieces(past, String(w["quality"]))
	for s in BasicGift.SLOTS:
		if not profile.wear.has(s) or BasicGift.is_basic(profile.wear[s]):
			profile.wear[s] = BasicGift.piece(s)
	for slot in pieces:
		profile.wear[slot] = pieces[slot]
	# Crystals of the home tower's kind.
	if int(w["crystals"]) > 0:
		profile.add_crystal(String(Towers.TOWERS[home]["essence"]), float(w["crystals"]))
	# A title from the start, worn.
	var r := Renown.state(profile)
	var tid := String(w["title"])
	if tid != "" and Renown.TITLES.has(tid) and not r["titles"].has(tid):
		r["titles"].append(tid)
		r["worn"] = tid
	# The Noble's first contract, already in hand.
	if bool(w["contract"]):
		give_contract(profile, home)
	profile.save()


## A reach contract for the home tower, held from the start.
static func give_contract(profile, home: String) -> void:
	var o: Dictionary = Contracts.roll(profile, "reach")
	if o.is_empty():
		return
	var k: Dictionary = Contracts.KINDS["reach"]
	o["tower"] = home
	o["floor"] = int(Contracts.RULES["reach_lowest"])
	o["essence"] = String(Towers.TOWERS[home].get("essence", "stone"))
	o["renown"] = int(k.get("renown", 4)) + int(k.get("per", 1)) * int(o["floor"])
	o["crystals"] = int(k.get("crystals", 6)) + int(k.get("crystals_per", 1)) * int(o["floor"])
	o["recipe"] = ""
	Contracts.data(profile)["active"].append(o)


## The climber's gear for this climb, from their start: worn pieces stay
## worn until the Regard (the self made; not the basic sword or bow, which
## aren't from their past). Called as a climb begins.
static func dress(profile, player) -> void:
	if player == null or profile.regarded:
		return
	var why := String(profile.origin.get("why", ""))
	if not WHY.has(why) or String(WHY[why]["quality"]) != "worn":
		return
	var past: Dictionary = PAST.get(String(profile.origin.get("past", "")), {})
	for slot in ["melee", "ranged", "armor"]:
		var g = player.gear.get(slot, {})
		var from_past := String(past.get(slot, "")) != ""
		if g is Dictionary and g.has("wear") and (from_past or not BasicGift.is_basic(g)):
			g["wear"] = minf(float(g["wear"]), WORN_START)
	player.refresh_gear()


## Renown earned is a quarter more for the self made, until their first
## title: the extra is kept in fractions, so small gains still add up slowly.
static func renown_bonus(profile, amount: int) -> int:
	if amount <= 0 or profile == null or not ("origin" in profile):
		return 0
	var why := String(profile.origin.get("why", ""))
	var boost := float(WHY.get(why, {}).get("renown_boost", 0.0))
	if boost <= 0.0:
		return 0
	var r := Renown.state(profile)
	if not (r["titles"] as Array).is_empty():
		return 0
	var carry := float(r.get("boost_carry", 0.0)) + amount * boost
	var whole := int(floor(carry))
	r["boost_carry"] = carry - whole
	return whole


## The summary lines after the last answer.
static func summary(picks: Dictionary) -> Array:
	var past := String(picks.get("past", ""))
	var why := String(picks.get("why", ""))
	var home := String(picks.get("home", ""))
	var lines: Array = []
	if PAST.has(past) and WHY.has(why):
		var w: Dictionary = WHY[why]
		var q := String(TEXT["quality_" + String(w["quality"])])
		var names: Array = []
		var p: Dictionary = PAST[past]
		for slot in ["melee", "ranged", "armor"]:
			var id := String(p.get(slot, ""))
			if id != "":
				names.append("%s %s" % [q, Gear.display(id).to_lower()])
		if String(p.get("armor", "")) == "":
			names.append(String(TEXT["no_armour"]))
		lines.append(TEXT["sum_gear"] % ", ".join(names))
	if Towers.TOWERS.has(home):
		lines.append(TEXT["sum_home"] % _the(String(Towers.TOWERS[home]["name"])))
	if WHY.has(why):
		var w2: Dictionary = WHY[why]
		if int(w2["crystals"]) > 0 and Towers.TOWERS.has(home):
			lines.append(TEXT["sum_crystals"] % [int(w2["crystals"]), Essence.display(String(Towers.TOWERS[home]["essence"]))])
		else:
			lines.append(TEXT["sum_none"])
		var tid := String(w2["title"])
		lines.append(TEXT["sum_title"] % Renown.title_name(tid) if tid != "" else TEXT["sum_no_title"])
		if bool(w2["contract"]):
			lines.append(TEXT["sum_contract"])
		if float(w2["renown_boost"]) > 0.0:
			lines.append(TEXT["sum_boost"])
	return lines
