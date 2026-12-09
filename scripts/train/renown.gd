extends RefCounted
## RENOWN: how widely the climbers' world has heard of you. It is kept with
## each climber (profile.gd `renown`, the save's "renown" section; an old
## save loads with none) and only ever grows.
##
## Earned from climbs (every floor reached, every floor past your best in a
## tower, a beast felled: main.gd calls on_climb_end and on_beast), from the
## station's training, tournaments and the Noble's contracts (stations.gd,
## contracts.gd), and from deeds with other climbers. Anything later can add
## to it through one hook:
##
##   Renown.earn(profile, amount, reason)
##
## (`reason` is the words the renown board lists among your recent deeds,
## and the line said in play: "+6 renown: won a duel with Bryn"). Every gain
## is SAID: main.gd sets `heard`, a Callable told of each gain, which puts
## the line in the feed and the Entity's log, and makes a rank-up a moment
## (a banner, and the Entity's remark).
##
## Ranks come at thresholds (RANKS), and each rank OPENS THINGS TO DO
## (RANK_OPENS): a higher tournament bracket, more of the Noble's contracts,
## a new tier of titles, a charm recipe. The Renown
## Board shows what the next rank opens. The outfitter's stock grows with
## rank too, and his upgrade tree is opened by rank and titles (shop.gd,
## outfitter.gd), but that comes second.
##
## TITLES: each has a rank (its tier: the Noble grants it no sooner) and a
## deed. Once both are done, the Noble at a station offers it (noble.gd);
## granted, it can be worn, one at a time: it shows under your name on the
## rail and in the book, and its SOCIAL BENEFITS apply (titles.gd: rival
## climbers, training, tournaments, the outfitter). The titles that came
## from meeting other climbers (the Duelist, Shieldmate, the Helping Hand)
## are REWARDS OF DEEDS (one list to chase): their deed in
## deeds.gd DEEDS names them ("title"), and doing it gives the title at
## once, wherever you are; the Noble doesn't grant them (rule "deed").
##
## Every name, number and word is here (and in the Data editor), easy to
## change. The names are placeholders.

const Essence := preload("res://scripts/growth/essence.gd")
const Gear := preload("res://scripts/items/gear.gd")

## The ranks: [id, name, renown needed]. The first is where everyone starts.
## Twelve (by sixes), the steps between them widening as you rise, so each
## comes a little slower than the last. (The seven older ranks kept their
## thresholds; Recognised, Esteemed, Acclaimed, Lauded and Legendary came in
## between them and on top: OLD_RANKS below moves an old save across.)
static var RANKS := [
	["unknown", "Unknown", 0],
	["noticed", "Noticed", 25],
	["known", "Known", 60],
	["recognised", "Recognised", 90],
	["respected", "Respected", 120],
	["esteemed", "Esteemed", 160],
	["famed", "Famed", 200],
	["acclaimed", "Acclaimed", 260],
	["renowned", "Renowned", 320],
	["lauded", "Lauded", 400],
	["celebrated", "Celebrated", 480],
	["legendary", "Legendary", 600],
]
## The ladder before it had twelve ranks: where each old rank stands now
## (an old save's "rank_seen" and brackets won are moved across once: state).
const OLD_RANKS := [0, 1, 2, 4, 6, 8, 10]
const OLD_BRACKETS := ["novice", "open", "masters", "champions"]
## The ladder's version, kept in the save ("ladder"): an older one is moved across.
const LADDER := 2

## What each rank opens, one list per rank (RANKS order). Each entry:
##   kind  lessons   the Training basics (stations.gd LESSONS)
##         bracket   a tournament bracket (stations.gd BRACKETS, by "id")
##         drill     a medal drill (stations.gd DRILLS, by "id"; its own
##                   "rank" says the same)
##         titles    a new tier of titles from the Noble
##         contracts the Noble's contracts: "n" at once, "kinds" offered
##         recipe    a charm recipe for a Rune Artist's bench (charms.gd, "id")
## The words are made from the kind (TEXT "open_*") unless "text" says them.
static var RANK_OPENS := [
	[{"kind": "lessons"}, {"kind": "bracket", "id": "novice"}, {"kind": "contracts", "n": 1, "kinds": ["reach", "retrieve"]}, {"kind": "titles"}],
	[{"kind": "titles"}, {"kind": "contracts", "n": 1, "kinds": ["slay"]}, {"kind": "recipe", "id": "watchers_eye"}],
	[{"kind": "bracket", "id": "open"}, {"kind": "titles"}],
	[{"kind": "drill", "id": "bullseye"}],
	[{"kind": "contracts", "n": 2, "kinds": []}, {"kind": "recipe", "id": "keepers_purse"}, {"kind": "titles"}],
	[{"kind": "bracket", "id": "veterans"}, {"kind": "drill", "id": "shell"}],
	[{"kind": "bracket", "id": "masters"}, {"kind": "titles"}, {"kind": "recipe", "id": "dowsing_pendulum"}],
	[{"kind": "drill", "id": "perfect"}],
	[{"kind": "recipe", "id": "cartographers_slate"}, {"kind": "titles"}],
	[{"kind": "bracket", "id": "grand"}, {"kind": "drill", "id": "hunted"}],
	[{"kind": "bracket", "id": "champions"}, {"kind": "recipe", "id": "seekers_thread"}, {"kind": "titles"}],
	[{"kind": "drill", "id": "dance"}],
]

## What a climb earns: for every floor reached, for every floor past your
## best in that tower, and for a beast felled.
static var CLIMB := {"floor": 1, "best": 2, "beast": 20}

## Titles. Each has its name, its rank (the tier: the Noble grants it no
## sooner than this rank, an index into RANKS), the deed that earns it
## (words for the Noble's card) and a rule with a number:
##   none        no deed: the rank is enough
##   renown      renown earned, at least n
##   visits      stops at a station, at least n
##   floors      floors climbed in all, at least n
##   beasts      beasts felled, at least n
##   lessons     the Training basics all done (stations.gd LESSONS)
##   drills      medal drills cleared (any medal), at least n
##   golds       medal drills with a gold: n of them, or every one (n = 0)
##   tier        the tournament bracket n won (stations.gd BRACKETS, 1 first)
##   unfallen    climbs in a row without falling, at least n
##   contracts   the Noble's contracts finished, at least n (contracts.gd)
##   mirror      your own reflection beaten in a tournament, at least n times
##   deed        a deed's reward (deeds.gd DEEDS "title"): "of" is the deed;
##               given when it's done, never by the Noble (its "rank" is only
##               its tier, for the training's tiers: training.gd title_rank)
##   origin      how the climber came to climb (new_start.gd WHY): "of" says
##               which; given from the start, never earned later
## What a worn title does is in titles.gd SOCIAL.
static var TITLES := {
	"newcomer": {"name": "the Newcomer", "rank": 0, "deed": "Stop at a station.", "rule": "visits", "n": 1},
	"trainee": {"name": "the Trainee", "rank": 0, "deed": "Finish the Training basics at a station (skipping them forfeits this title).", "rule": "lessons_played", "n": 0},
	"contender": {"name": "the Contender", "rank": 1, "deed": "Win the Novice Bracket of a tournament.", "rule": "tier", "n": 1},
	"beastfeller": {"name": "Beastfeller", "rank": 1, "deed": "Fell a tower's beast.", "rule": "beasts", "n": 1},
	"shieldmate": {"name": "Shieldmate", "rank": 1, "deed": "The deed Shieldmate: team up with another climber.", "rule": "deed", "of": "shieldmate", "n": 0},
	"helping_hand": {"name": "the Helping Hand", "rank": 1, "deed": "The deed Helping Hand: help a wounded climber back to their feet.", "rule": "deed", "of": "helping_hand", "n": 0},
	"stairworn": {"name": "the Stairworn", "rank": 2, "deed": "Climb 50 floors in all.", "rule": "floors", "n": 50},
	"surefoot": {"name": "Surefoot", "rank": 2, "deed": "Finish 3 climbs in a row without falling.", "rule": "unfallen", "n": 3},
	"duelist": {"name": "the Duelist", "rank": 2, "deed": "The deed Duelist: win 3 duels with other climbers.", "rule": "deed", "of": "duelist", "n": 0},
	"trusted": {"name": "the Trusted", "rank": 2, "deed": "Finish 3 of the Noble's contracts.", "rule": "contracts", "n": 3},
	"ironclad": {"name": "Ironclad", "rank": 4, "deed": "Win the Open Bracket of a tournament.", "rule": "tier", "n": 2},
	"goldhand": {"name": "Goldhand", "rank": 4, "deed": "Win a gold medal in every medal drill.", "rule": "golds", "n": 0},
	"glassbreaker": {"name": "Glassbreaker", "rank": 4, "deed": "Beat your own reflection in a tournament.", "rule": "mirror", "n": 1},
	"champion": {"name": "the Champion", "rank": 6, "deed": "Win the Masters' Bracket of a tournament.", "rule": "tier", "n": 4},
	"talked_of": {"name": "the Talked-of", "rank": 8, "deed": "Reach the rank of Renowned.", "rule": "none", "n": 0},
	"paragon": {"name": "the Paragon", "rank": 10, "deed": "Win the Champions' Bracket of a tournament.", "rule": "tier", "n": 6},
	# From a new climber's start (new_start.gd WHY): worn from the first climb.
	# PLACEHOLDER names.
	"family": {"name": "[Family title]", "rank": 0, "deed": "Be born into a family of climbers (chosen when the climber was made).", "rule": "origin", "of": "born", "n": 0},
	"hired": {"name": "[Hired title]", "rank": 0, "deed": "Be hired to climb (chosen when the climber was made).", "rule": "origin", "of": "hired", "n": 0},
}
## The order titles are listed in (by tier).
static var TITLE_ORDER := ["family", "hired", "newcomer", "trainee", "contender", "beastfeller", "shieldmate", "helping_hand", "stairworn", "surefoot", "duelist", "trusted",
	"ironclad", "goldhand", "glassbreaker", "champion", "talked_of", "paragon"]

## How many recent deeds the board remembers.
const DEEDS_KEPT := 10

static var TEXT := {
	"renown": "Renown",
	"rank": "Rank",
	"points": "%d renown",
	"next": "%d more for %s",
	"top": "The highest rank",
	"earned": "+%d renown",
	"gain": "+%d renown: %s",
	"rank_up": "Rose to the rank of %s",
	"rank_title": "RENOWN: %s",
	"rank_opens": "Opens: %s",
	"title_up": "A title awaits you at the Noble: %s",
	"granted": "Granted the title %s",
	"earned_title": "Earned the title %s, by a deed",
	"floors": "Climbed to floor %d of %s",
	"best": "A new best in %s: floor %d",
	"beast": "Felled %s",
	"no_title": "No title",
	"refund": "The Boon Shrine has closed. What you paid for your boons came back as crystals: %s",
	# What a rank opens (RANK_OPENS), in words.
	"open_lessons": "Training at the stations: the basics, hands on",
	"open_bracket": "the %s at the tournament",
	"open_titles": "new titles from the Noble",
	"open_drill": "a new medal drill: %s",
	"open_contracts": "the Noble's contracts",
	"open_contracts_n": "%d of the Noble's contracts at once",
	"open_contracts_kind": "%s contracts",
	"open_recipe": "a charm recipe: %s",
	"open_nothing": "nothing new",
	"and": ", ",
}


# --- the climber's renown ------------------------------------------------------------

## The climber's renown, every key filled in (an old save: none of it).
##   points      renown earned in all
##   deeds       the recent deeds: [{"text", "amount"}], the newest last
##   titles      title ids granted (by the Noble, or earned before the Noble)
##   ready       title ids whose deed and rank are done, announced once
##   worn        the title worn ("" for none)
##   rank_seen   the highest rank whose moment was shown (a banner, the Entity)
##   lessons     lesson id -> 1 done, 2 skipped (stations.gd LESSONS)
##   drills      drill id -> best medal (0 none, 1 bronze, 2 silver, 3 gold)
##   best        drill id -> best score
##   tiers       bracket number -> won (stations.gd BRACKETS, 1 first)
##   rounds      bracket id -> the most rounds won in one go
##   recipes     charm recipes learned from contracts (charms.gd LOCKED)
##   contracts   the Noble's contracts taken (contracts.gd), offers and done
##   order       the outfitter's special order: a gear code ("" for none)
##   outfitter   his upgrade tree: the nodes bought (outfitter.gd state)
##   streak      climbs in a row without falling; best_streak the most
##   mirrors     your reflection beaten in a tournament
##   visits      stops made at a station
## (An old save's "bouts" and "challenges", from the old ladders, are left
## as they are and read by nothing.)
static func state(profile) -> Dictionary:
	if not (profile.renown is Dictionary):
		profile.renown = {}
	var r: Dictionary = profile.renown
	var defaults := {"points": 0, "deeds": [], "titles": [], "ready": [], "worn": "", "rank_seen": -1, "lessons": {}, "drills": {}, "best": {},
		"tiers": {}, "rounds": {}, "recipes": [], "contracts": {}, "order": "", "streak": 0, "best_streak": 0, "mirrors": 0, "visits": 0, "outfitter": {}}
	for k in defaults:
		if not r.has(k) or typeof(r[k]) != typeof(defaults[k]):
			r[k] = defaults[k].duplicate() if defaults[k] is Dictionary or defaults[k] is Array else defaults[k]
	if not r.has("ladder"):
		_new_ladder(r)
	_old_recipes(r)
	if int(r["rank_seen"]) < 0:
		r["rank_seen"] = rank_for(int(r["points"]))  # (an old save: its rank was already reached)
	return r


## Charm recipes learned before charms became utility items: each mapped to
## the charm that took its place (gear.gd OLD_CHARMS), kept only if that one
## is still a recipe to learn (charms.gd LOCKED), never twice.
static func _old_recipes(r: Dictionary) -> void:
	var old: Dictionary = Gear.OLD_CHARMS
	var locked: Array = load("res://scripts/items/charms.gd").LOCKED
	var had: Array = r["recipes"]
	var any := false
	for id in had:
		if old.has(String(id)) or not locked.has(String(id)):
			any = true
			break
	if not any:
		return
	var out: Array = []
	for id in had:
		var n := String(old.get(String(id), String(id)))
		if locked.has(n) and not out.has(n):
			out.append(n)
	r["recipes"] = out


## A save from the seven-rank ladder (and the four-bracket tournament): the
## rank whose moment was shown, and the brackets won (by number), moved to
## where they stand now. Once (a new save has nothing to move).
static func _new_ladder(r: Dictionary) -> void:
	var seen := int(r["rank_seen"])
	if seen >= 0 and seen < OLD_RANKS.size():
		r["rank_seen"] = int(OLD_RANKS[seen])
	var S = load("res://scripts/train/stations.gd")
	var moved := {}
	for key in r["tiers"]:
		var k := String(key)
		var num := k.trim_suffix("_n")
		if not num.is_valid_int() or int(num) < 1 or int(num) > OLD_BRACKETS.size():
			continue
		moved[str(S.bracket_number(OLD_BRACKETS[int(num) - 1])) + k.substr(num.length())] = r["tiers"][key]
	r["tiers"] = moved
	r["ladder"] = LADDER


static func points(profile) -> int:
	return int(state(profile)["points"])


## Told of every gain (main.gd sets it): func(profile, out) where out is
## what earn returns, with "reason".
static var heard := Callable()


## THE HOOK: adds `amount` renown for `reason` (the words the board lists).
## A new rank and any titles the deed makes ready are noted too. Saves.
## Returns what it did: {"amount", "reason", "line" ("+6 renown: ..."),
## "rank_up" (a rank name or ""), "rank" (the new rank's index, or -1),
## "titles" (ids now ready at the Noble)}.
static func earn(profile, amount: int, reason: String) -> Dictionary:
	var r := state(profile)
	var before := rank(profile)
	amount = maxi(amount, 0)
	amount += load("res://scripts/story/new_start.gd").renown_bonus(profile, amount)  # (the self made: a quarter more until their first title)
	r["points"] = int(r["points"]) + amount
	if amount > 0 or reason != "":
		_deed(r, reason, amount)
	var out := {"amount": amount, "reason": reason, "line": gain_line(amount, reason), "rank_up": "", "rank": -1, "titles": []}
	var after := rank(profile)
	if after > before:
		out["rank_up"] = String(RANKS[after][1])
		out["rank"] = after
		_deed(r, TEXT["rank_up"] % RANKS[after][1], 0)
	out["titles"] = check_titles(profile)
	profile.save()
	if heard.is_valid() and (amount > 0 or out["rank_up"] != "" or not out["titles"].is_empty()):
		heard.call(profile, out)
	return out


## "+6 renown: won a duel with Bryn" ("" for nothing earned).
static func gain_line(amount: int, reason: String) -> String:
	if amount <= 0:
		return ""
	if reason == "":
		return TEXT["earned"] % amount
	return TEXT["gain"] % [amount, reason.left(1).to_lower() + reason.substr(1)]


static func _deed(r: Dictionary, text: String, amount: int) -> void:
	if text == "":
		return
	var list: Array = r["deeds"]
	list.append({"text": text, "amount": amount})
	while list.size() > DEEDS_KEPT:
		list.pop_front()


## The rank reached (an index into RANKS).
static func rank(profile) -> int:
	return rank_for(points(profile))


static func rank_for(pts: int) -> int:
	var at := 0
	for i in RANKS.size():
		if pts >= int(RANKS[i][2]):
			at = i
	return at


static func rank_name(i: int) -> String:
	return String(RANKS[clampi(i, 0, RANKS.size() - 1)][1])


## Renown needed for a rank (by index).
static func needed(i: int) -> int:
	return int(RANKS[clampi(i, 0, RANKS.size() - 1)][2])


## How far into the current rank: 0 to 1 (1 at the top).
static func progress(profile) -> float:
	var i := rank(profile)
	if i >= RANKS.size() - 1:
		return 1.0
	var lo := needed(i)
	var hi := needed(i + 1)
	return clampf(float(points(profile) - lo) / maxf(1.0, float(hi - lo)), 0.0, 1.0)


## "12 more for Known", or "The highest rank".
static func next_text(profile) -> String:
	var i := rank(profile)
	if i >= RANKS.size() - 1:
		return TEXT["top"]
	return TEXT["next"] % [needed(i + 1) - points(profile), rank_name(i + 1)]


# --- what ranks open ----------------------------------------------------------------------

## What rank `i` opens (RANK_OPENS), one line each: "the Open Bracket at
## the tournament", "a charm recipe: Keeper's Purse"...
static func opens(i: int) -> Array:
	var out: Array = []
	if i < 0 or i >= RANK_OPENS.size():
		return out
	for e in RANK_OPENS[i]:
		out.append(open_text(e))
	return out.filter(func(s): return String(s) != "")


## One RANK_OPENS entry in words.
static func open_text(e: Dictionary) -> String:
	if e.has("text"):
		return String(e["text"])
	match String(e.get("kind", "")):
		"lessons":
			return TEXT["open_lessons"]
		"bracket":
			var b: Dictionary = load("res://scripts/train/stations.gd").bracket(String(e.get("id", "")))
			return TEXT["open_bracket"] % String(b.get("name", e.get("id", "")))
		"titles":
			return TEXT["open_titles"]
		"drill":
			var d: Dictionary = load("res://scripts/train/stations.gd").DRILLS.get(String(e.get("id", "")), {})
			return TEXT["open_drill"] % String(d.get("name", e.get("id", "")))
		"contracts":
			var C = load("res://scripts/train/contracts.gd")
			var bits: Array = []
			for k in e.get("kinds", []):
				bits.append(TEXT["open_contracts_kind"] % String(C.KINDS.get(String(k), {}).get("label", k)))
			if int(e.get("n", 1)) > 1:
				bits.append(TEXT["open_contracts_n"] % int(e["n"]))
			return TEXT["and"].join(bits) if not bits.is_empty() else TEXT["open_contracts"]
		"recipe":
			return TEXT["open_recipe"] % String(Gear.PIECES.get(String(e.get("id", "")), {}).get("name", e.get("id", "")))
	return ""


## Every RANK_OPENS entry the climber's rank has reached, of one kind.
static func opened(profile, kind: String) -> Array:
	var out: Array = []
	var at := rank(profile) if profile != null else 0
	for i in mini(at + 1, RANK_OPENS.size()):
		for e in RANK_OPENS[i]:
			if String(e.get("kind", "")) == kind:
				out.append(e)
	return out


## The rank that opens an entry of `kind` (with `id`, if given), or -1.
static func rank_opening(kind: String, id := "") -> int:
	for i in RANK_OPENS.size():
		for e in RANK_OPENS[i]:
			if String(e.get("kind", "")) == kind and (id == "" or String(e.get("id", "")) == id):
				return i
	return -1


## A rank reached that hasn't had its moment yet (a banner, the Entity's
## word): its index, or -1. `seen` marks it shown.
static func unseen_rank(profile, seen := false) -> int:
	var r := state(profile)
	var at := rank(profile)
	if at <= int(r["rank_seen"]):
		return -1
	if seen:
		r["rank_seen"] = at
		profile.save()
	return at


## The rank-up moment's words: [title, line] ("RENOWN: KNOWN", "Opens: ...").
static func rank_words(i: int) -> Array:
	var bits := opens(i)
	return [TEXT["rank_title"] % rank_name(i).to_upper(), TEXT["rank_opens"] % (", ".join(bits) if not bits.is_empty() else TEXT["open_nothing"])]


# --- climbs ------------------------------------------------------------------------------

## A climb ended (main.gd pay_climb, once a climb, however it ended): renown
## for the floors climbed (from `from`, a camp's floor: camp_start.gd) and for
## each floor past your best there; a fall
## breaks the run of climbs without one.
static func on_climb_end(profile, tower_name: String, reached: int, best_before: int, fell: bool, from := 1) -> Dictionary:
	var r := state(profile)
	if fell:
		r["streak"] = 0
	else:
		r["streak"] = int(r["streak"]) + 1
		r["best_streak"] = maxi(int(r["best_streak"]), int(r["streak"]))
	reached = maxi(reached, 0)
	var past := maxi(0, reached - maxi(best_before, 0))
	var climbed := maxi(0, reached - maxi(from, 1) + 1) if reached > 0 else 0  # (a climb from a camp: only the floors climbed, camp_start.gd)
	var amount := int(CLIMB["floor"]) * climbed + int(CLIMB["best"]) * past
	var why: String = TEXT["best"] % [tower_name, reached] if past > 0 else TEXT["floors"] % [reached, tower_name]
	return earn(profile, amount, why)


## A tower's beast fell (kills.gd on_enemy_killed).
static func on_beast(profile, beast: String) -> Dictionary:
	return earn(profile, int(CLIMB["beast"]), TEXT["beast"] % beast)


# --- titles ------------------------------------------------------------------------------

## The titles granted (ids, in TITLE_ORDER).
static func titles(profile) -> Array:
	var have: Array = state(profile)["titles"]
	return TITLE_ORDER.filter(func(id): return have.has(id))


## Is a title granted?
static func has_title(profile, id: String) -> bool:
	return state(profile)["titles"].has(id)


## Can the Noble grant it now: not yet granted, its rank reached and its deed
## done. (A deed's title never: the deed gives it, deeds.gd.)
static func grantable(profile, id: String) -> bool:
	if not TITLES.has(id) or has_title(profile, id) or from_deed(id) != "":
		return false
	return rank(profile) >= int(TITLES[id].get("rank", 0)) and deed_done(profile, TITLES[id])


## Titles the Noble can grant now (ids, in TITLE_ORDER).
static func on_offer(profile) -> Array:
	return TITLE_ORDER.filter(func(id): return grantable(profile, id))


## Notes titles newly ready at the Noble (their deed and rank done): each
## said once (a deed, and the returned ids for the line in play).
static func check_titles(profile) -> Array:
	var r := state(profile)
	var ready: Array = r["ready"]
	var fresh: Array = []
	for id in TITLE_ORDER:
		if ready.has(id) or not grantable(profile, id):
			continue
		ready.append(id)
		fresh.append(id)
		_deed(r, TEXT["title_up"] % title_name(id), 0)
	return fresh


## The Noble grants a title (noble.gd): it's yours, and worn at once if
## `and_wear`. True if granted.
static func grant(profile, id: String, and_wear := true) -> bool:
	if not grantable(profile, id):
		return false
	var r := state(profile)
	r["titles"].append(id)
	_deed(r, TEXT["granted"] % title_name(id), 0)
	if and_wear:
		r["worn"] = id
	profile.save()
	return true


## The deed whose reward this title is ("" for a title the Noble grants).
static func from_deed(id: String) -> String:
	var t: Dictionary = TITLES.get(id, {})
	return String(t.get("of", "")) if String(t.get("rule", "")) == "deed" else ""


## A deed gives its title (deeds.gd check): it's yours at once, and worn if
## you wear none. True if it was new.
static func give_title(profile, id: String) -> bool:
	if not TITLES.has(id) or has_title(profile, id):
		return false
	var r := state(profile)
	r["titles"].append(id)
	_deed(r, TEXT["earned_title"] % title_name(id), 0)
	if String(r["worn"]) == "":
		r["worn"] = id
	profile.save()
	return true


## True once a title's deed is done.
static func deed_done(profile, t: Dictionary) -> bool:
	var r := state(profile)
	var n := int(t.get("n", 0))
	match String(t.get("rule", "")):
		"none", "":
			return true
		"renown":
			return int(r["points"]) >= n
		"visits":
			return int(r["visits"]) >= n
		"floors":
			return profile.count("floors") >= n
		"beasts":
			return profile.count("beasts") >= n
		"lessons":
			return load("res://scripts/train/stations.gd").lessons_done(profile)
		"lessons_played":  # (the Trainee: finished, not skipped: tutorial.gd earned_title)
			return load("res://scripts/tutorial/tutorial.gd").earned_title(profile)
		"drills":
			return r["drills"].values().filter(func(v): return int(v) > 0).size() >= n
		"golds":
			var golds: int = r["drills"].values().filter(func(v): return int(v) >= 3).size()
			if n > 0:
				return golds >= n
			var all: int = load("res://scripts/train/stations.gd").DRILL_ORDER.size()
			return all > 0 and golds >= all
		"tier":
			return bool(r["tiers"].get(str(n), false))
		"unfallen":
			return int(r["best_streak"]) >= n
		"contracts":
			return int(r["contracts"].get("done", 0)) >= n
		"mirror":
			return int(r["mirrors"]) >= n
		"deed":
			return load("res://scripts/train/deeds.gd").is_done(profile, String(t.get("of", "")))
		"origin":
			return "origin" in profile and String(profile.origin.get("why", "")) == String(t.get("of", ""))
	return false


static func title_name(id: String) -> String:
	return String(TITLES.get(id, {}).get("name", ""))


## The title worn, by name ("" for none). With none worn, the title the
## story's ending gave, if any (story_scenes.gd TITLES: the Seventh Maker,
## the Breaker...).
static func worn_title(profile) -> String:
	var id := worn_id(profile)
	if id == "" and profile != null:
		return load("res://scripts/story/story_scenes.gd").title_of(profile)
	return title_name(id) if id != "" else ""


## The title worn, by id ("" for none, or one no longer in TITLES).
static func worn_id(profile) -> String:
	if profile == null:
		return ""
	var r := state(profile)
	var id := String(r["worn"])
	if id == "" or not r["titles"].has(id) or not TITLES.has(id):
		return ""
	return id


# --- old saves --------------------------------------------------------------------------

## The Boon Shrine's old prices: [crystal kind, price of the first level]
## (each level cost that times its number). The shrine is gone (its lasting
## upgrades became charm rewards for your rank: RANK_OPENS); an old save's
## boons give back every crystal paid for them.
static var OLD_BOONS := {
	"vigor": ["stone", 40], "deep_breath": ["iron", 45], "satchel": ["water", 60], "fleetfoot": ["air", 50],
	"whetstone": ["blade", 55], "haggler": ["fire", 70], "wide_belt": ["iron", 90], "keen_eye": ["air", 80],
}


## An old save's boons (renown "boons": id -> level): the crystals paid for
## them come back, a deed says so, and "refund" keeps the words for the
## Renown Board and the Entity to say once. Called as the save loads
## (profile.gd); nothing to do for a save without boons.
static func retire_boons(profile) -> void:
	if not (profile.renown is Dictionary):
		return
	profile.renown.erase("market")  # (the Pedlar's stall is gone too)
	if not profile.renown.has("boons"):
		return
	var boons = profile.renown["boons"]
	profile.renown.erase("boons")
	if not (boons is Dictionary):
		return
	var back := {}
	for id in boons:
		var lv := int(boons[id])
		if lv <= 0 or not OLD_BOONS.has(String(id)):
			continue
		var kind := String(OLD_BOONS[id][0])
		back[kind] = int(back.get(kind, 0)) + int(OLD_BOONS[id][1]) * lv * (lv + 1) / 2
	if back.is_empty():
		return
	var parts: Array = []
	for kind in back:
		profile.add_crystal(String(kind), float(back[kind]))
		parts.append("%d %s" % [int(back[kind]), Essence.display(String(kind))])
	var r := state(profile)
	var words: String = TEXT["refund"] % ", ".join(parts)
	_deed(r, words, 0)
	r["refund"] = words


## A stop at a station (station_page.gd): counted, and any title it readies.
static func on_visit(profile) -> Array:
	var r := state(profile)
	r["visits"] = int(r["visits"]) + 1
	var fresh := check_titles(profile)
	profile.save()
	return fresh


## Wears a title you've been granted ("" takes it off). True if done.
static func wear(profile, id: String) -> bool:
	var r := state(profile)
	if id != "" and not r["titles"].has(id):
		return false
	r["worn"] = id
	profile.save()
	return true
