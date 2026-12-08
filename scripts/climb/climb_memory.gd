extends RefCounted
## WHAT YOU'VE SEEN: the climber remembers the last few climbs (profile.gd
## `memory`), so a new climb doesn't keep dealing the same hand:
##   seen     the floor tasks, scenarios, puzzle kinds, hand-made rooms and
##            pocket scenarios (pockets.gd) of
##            each of the last HISTORY climbs, newest first ("seen"). When a
##            floor is planned, one seen lately weighs less (factor: AGE by
##            how many climbs ago, never banned); a tower's own scenario
##            (scenarios.gd "weight" 3) weighs as a shared one once it was seen
##            this climb or in the last OWN_RECENT climbs
##   stones   the inscription stones read in each tower ("stones": tower ->
##            how many), so each stone shows the next one in story order, not
##            the one tied to its floor (inscriptions.gd)
## main.gd starts a climb's entry as the climber departs (new_climb), notes
## each floor's plan (note_plan) and points `recent` at the profile's list
## (attach), which floors.gd, objectives.gd, scenarios.gd and the puzzles'
## catalog read through factor(). Every number is here.

## How many climbs are remembered.
static var HISTORY := 6
## A seen thing's weight, by how many climbs ago it was seen (0: this climb,
## 1: the last one...; past the end: 1, as if unseen).
static var AGE := [0.35, 0.35, 0.5, 0.6, 0.7, 0.85]
## A tower's own scenario weighs as a shared one once it was seen this climb
## or in the last this many.
static var OWN_RECENT := 2
## The kinds of things remembered.
const KINDS := ["tasks", "scenarios", "puzzles", "rooms", "pockets"]

## The climber's list (newest first), shared with the profile: [] for none.
static var recent: Array = []


## Points `recent` at a climber's memory (main.gd, as the room loads).
static func attach(prof) -> void:
	recent = seen_list(prof) if prof != null else []


## The climber's remembered climbs (made if missing).
static func seen_list(prof) -> Array:
	var mem: Dictionary = prof.memory
	if not (mem.get("seen") is Array):
		mem["seen"] = []
	return mem["seen"]


## A new climb (main.gd, as the climber departs): an empty entry in front,
## the oldest forgotten.
static func new_climb(prof) -> void:
	var list := seen_list(prof)
	var entry := {}
	for k in KINDS:
		entry[k] = []
	list.push_front(entry)
	while list.size() > HISTORY:
		list.pop_back()
	recent = list


## Notes one thing seen on this climb (nothing without a climb's entry).
static func note(kind: String, id: String) -> void:
	if recent.is_empty() or id == "" or not (recent[0] is Dictionary):
		return
	var got: Array = recent[0].get(kind, [])
	if not got.has(id):
		got.append(id)
	recent[0][kind] = got


## Notes what a planned floor holds (main.gd _start_floor): its task, its
## gallery's puzzle, its scenarios and its hand-made rooms.
static func note_plan(plan: Dictionary) -> void:
	var obj: Dictionary = plan.get("objective", {})
	if not obj.is_empty():
		note("tasks", String(obj.get("kind", "")))
	var pz: Dictionary = plan.get("puzzle", {})
	if not pz.is_empty():
		note("puzzles", String(pz.get("type", "")))
	for th in plan.get("themes", []):
		if String(th).begins_with("scn_"):
			note("scenarios", String(th).substr(4))
	for id in plan.get("room_ids", []):
		if not String(id).begins_with("carved_"):
			note("rooms", String(id))
	for s in plan.get("secrets", []) + ([plan["pocket_portal"]] if plan.has("pocket_portal") else []):
		note("pockets", String(s.get("scenario", "")))  # (a pocket's scenario: pockets.gd)


## How many climbs ago `id` was last seen (0 this climb), -1 if not lately.
static func age(kind: String, id: String) -> int:
	for i in recent.size():
		var e = recent[i]
		if e is Dictionary and Array(e.get(kind, [])).has(id):
			return i
	return -1


## A thing's weight when picking: 1 if not seen lately, less the more recently.
static func factor(kind: String, id: String) -> float:
	var a := age(kind, id)
	if a < 0 or a >= AGE.size():
		return 1.0
	return float(AGE[a])


## True if `id` was seen this climb or in the last `climbs`.
static func seen_within(kind: String, id: String, climbs: int) -> bool:
	var a := age(kind, id)
	return a >= 0 and a <= climbs


## Picks one of `ids` at random, each as likely as `base` (a weight, or a
## Dictionary of weights) times its factor. "" for none.
static func pick(kind: String, ids: Array, base = 1.0) -> String:
	if ids.is_empty():
		return ""
	var total := 0.0
	var w: Array = []
	for id in ids:
		var b := float(base.get(id, 1.0)) if base is Dictionary else float(base)
		var x := b * factor(kind, String(id))
		w.append(x)
		total += x
	var roll := randf() * total
	for i in ids.size():
		roll -= float(w[i])
		if roll <= 0.0:
			return String(ids[i])
	return String(ids[-1])


# --- inscription stones ----------------------------------------------------------------

## The stone a tower shows next: the first of its six the climber hasn't read,
## in story order (once all are read, round again).
static func next_stone(prof, tower: String, count := 6) -> int:
	if prof == null:
		return 0
	var st = prof.memory.get("stones", {})
	return posmod(int(st.get(tower, 0)) if st is Dictionary else 0, maxi(count, 1))


## A stone read (inscriptions.gd): the next one in order is now the one after.
static func read_stone(prof, tower: String, index: int, count := 6) -> void:
	if prof == null:
		return
	var st = prof.memory.get("stones", {})
	if not (st is Dictionary):
		st = {}
	var have := int(st.get(tower, 0))
	if posmod(have, maxi(count, 1)) == posmod(index, maxi(count, 1)):
		st[tower] = have + 1
	prof.memory["stones"] = st
