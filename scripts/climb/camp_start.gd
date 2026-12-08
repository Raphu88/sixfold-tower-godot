extends RefCounted
## STARTING FROM A CAMP: once a climber has reached a camp in a tower (the
## camps come after floors 3, 6 and 9: items.gd CAMP_AFTER), a later climb in
## that tower may start there instead of on floor 1, chosen on the Engine's
## placard above the lever (engine_page.gd). Starting from the camp after
## floor N starts the climb on floor N + 1, with no camp card: the floors
## below are simply not climbed, so their essence, finds, renown and the
## outfitter's pay for them are given up (slow growth: nothing makes up for
## them; main.gd pay_climb counts only the floors climbed).
## The rules:
##   the very first climb always starts on floor 1 (the Regard on floor 6
##     has to come in a normal climb)
##   a camp past the Proving's floor (6) opens only once the Regard is done
##     (marked or Unbound) and the climber has won that tower's Proving, so
##     neither the Regard nor the Proving is ever skipped by someone who
##     hasn't done it
##   a camp counts as reached in a tower once the climber has stood at it
##     there (main.gd _enter_camp: note), or, for an old save, once its best
##     floor there is above it (the camp comes with that stair)
## Every word is here (TEXT); the Entity explains it (entity.gd "camp_start",
## the talk's "how_camp_start", the buttons' help: entity_help.gd).

const Items := preload("res://scripts/items/items.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Unbound := preload("res://scripts/growth/unbound.gd")

static var TEXT := {
	"tag": "Start from",
	"floor1": "Floor 1",
	"camp": "Camp %d",
	"floor1_sub": "the whole climb",
	"camp_sub": "floor %d",
	"note": "From a camp you begin higher, but the floors below give you nothing: no essence, finds or pay for them.",
	"banner": "FROM THE CAMP",
	"banner_line": "You set out from the camp after floor %d. Floor %d.",
	"log": "Set out from the camp after floor %d",
	"reached": "Camps you've reached: %s.",
	"reached_one": "%s after floor %d",
	"reached_none": "You haven't reached a camp yet.",
}


## The camps a tower has (items.gd CAMP_AFTER), if it is tall enough for them.
static func camps_of(tower: String) -> Array:
	var tw: Dictionary = Towers.TOWERS.get(tower, {})
	if int(tw.get("summit", 0)) < int(Items.CAMP_MIN_FLOORS):
		return []
	var summit := int(tw.get("summit", Towers.SUMMIT))
	return Items.CAMP_AFTER.filter(func(c): return int(c) < summit - 1)


## The highest camp reached in a tower: the one kept, or (an old save) the
## one its best floor there has passed. 0 for none.
static func reached(prof, tower: String) -> int:
	if prof == null:
		return 0
	var got := 0
	var camps = prof.memory.get("camps", {})
	if camps is Dictionary:
		got = int(camps.get(tower, 0))
	var best := int(prof.record.get("best", {}).get(tower, 0))
	for c in camps_of(tower):
		if best > int(c):
			got = maxi(got, int(c))
	return got


## A camp reached in a tower (main.gd _enter_camp): kept with the climber.
static func note(prof, tower: String, camp: int) -> void:
	if prof == null or not (camp in camps_of(tower)):
		return
	var camps = prof.memory.get("camps", {})
	if not (camps is Dictionary):
		camps = {}
	camps[tower] = maxi(int(camps.get(tower, 0)), camp)
	prof.memory["camps"] = camps


## True if a climb in `tower` may start from the camp after floor `camp`.
static func allowed(prof, tower: String, camp: int) -> bool:
	if prof == null or not (camp in camps_of(tower)):
		return false
	if not bool(prof.regarded) and not Unbound.is_on(prof):
		return false  # (the first climb starts on floor 1: the Regard comes in a normal climb)
	if camp > reached(prof, tower):
		return false
	if camp >= int(Towers.PROVING["floor"]) and int(prof.proving_wins(tower)) <= 0:
		return false  # (past the Proving only once it has been won here)
	return true


## The floors a climb in `tower` may start on: always 1, then the floor after
## each open camp.
static func starts(prof, tower: String) -> Array:
	var out: Array = [1]
	for c in camps_of(tower):
		if allowed(prof, tower, int(c)):
			out.append(int(c) + 1)
	return out


## The floor a climb asked to start on `from` really starts on (1 unless allowed).
static func start_floor(prof, tower: String, from: int) -> int:
	return from if from in starts(prof, tower) else 1


## True if any tower has a camp open to start from (the Entity explains it on the Engine).
static func any_open(prof) -> bool:
	for t in Towers.ORDER:
		if starts(prof, t).size() > 1:
			return true
	return false


## A start button's words: [name, under it].
static func label(from: int) -> Array:
	if from <= 1:
		return [String(TEXT["floor1"]), String(TEXT["floor1_sub"])]
	return [String(TEXT["camp"]) % (from - 1), String(TEXT["camp_sub"]) % from]


## The facts for the Entity's talk and the buttons' help.
static func talk_facts(prof) -> Dictionary:
	var camps: Array = Items.CAMP_AFTER.map(func(c): return str(c))
	var f := {"camps": ", ".join(camps.slice(0, camps.size() - 1)) + " and " + String(camps[-1]) if camps.size() > 1 else ", ".join(camps),
		"proving_floor": str(int(Towers.PROVING["floor"]))}
	var open: Array = []
	if prof != null:
		for t in Towers.ORDER:
			var r := reached(prof, t)
			if r > 0:
				open.append(String(TEXT["reached_one"]) % [String(Towers.TOWERS[t]["short"]), r])
	f["camps_reached"] = (String(TEXT["reached"]) % ", ".join(open)) if not open.is_empty() else String(TEXT["reached_none"])
	return f
