extends RefCounted
## New marks before the summit (essence_flow.gd EARNED, FALL_MARK; main.gd
## try_earned_mark, fall_mark; makers.gd grant_mark; pockets.gd _warden_end):
## the Warden's Hall (behind a sealed door) answered keeping its rule on an
## early floor with a fully soaked part brings a mark
## from the Maker of Marks (its line, the mark, the sound), but not on a later
## floor, not with the rule broken, not without a full part, not twice a
## climb, not on the first climb or for the Unbound; a fall with a full part
## can leave a faint mark (the roll forced); the Entity hints at it (a sealed
## door seen, a part nearly full) and explains the grant once; a full part
## may take its mark at a stair or on leaving the Proving (1 in STAIR_MARK
## "one_in", the roll forced both ways), never twice a climb. Run by
## smoke_test.gd (_part_tests); `t` is the smoke test.

const Flow := preload("res://scripts/growth/essence_flow.gd")
const Guide := preload("res://scripts/story/guide.gd")
const PS := preload("res://scripts/core/profile.gd")

var t


func run(smoke) -> void:
	t = smoke
	print("new marks: a Maker's grant for the Warden's question answered early, a faint mark in a fall, a stair's chance")
	await _granted()
	await _not_granted()
	await _fall()
	await _hints()
	await _stair()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## A floor whose sealed door leads to the Warden's Hall, the climber marked
## (hand, legs) and the back fully soaked. Returns the pocket ({} if none
## could be made).
func _ready_warden(floor_num := 4) -> Dictionary:
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.touch._set_active(false)
	main.pad._set_active(false)
	main.dev.grant_test_bonds()
	var s: Dictionary = await t._pocket_floor("sealed", "warden")
	if s.is_empty():
		return {}
	main.floor_num = floor_num
	var prof = main.profile
	prof.soak = {"back": PS.NEW_MARK_SOAK}
	prof.tally = {"stone": 100.0}
	main.stairs.marked_this_climb = false
	main.player.iframes = 9999.0
	return s


## The warden's last wave beaten: its rule kept (answered) or broken (the
## lesser hoard), decided where the game decides it (pockets.gd _tick_warden).
func _win(s: Dictionary, broken := false) -> void:
	var PK = t.main.pockets
	var p = t.main.player
	s["condition"] = "untouched"
	s["broken"] = broken
	s["hits0"] = p.hits_taken
	s["w_state"] = "fight"
	s["hall"] = 1
	s["hall_wave"] = PK._hall_waves(s, 1)
	s["hall_t"] = 0.0
	s["mobs"] = []
	s.erase("gap_t")
	PK._tick_warden(s, 0.016, p)
	await t._frames(2)


func _granted() -> void:
	var w := await _ready_warden(4)
	_check(not w.is_empty(), "a floor with a sealed door to the Warden's Hall")
	if w.is_empty():
		return
	var main = t.main
	var prof = main.profile
	Engine.set_meta("sixfold_tips", true)
	Guide.forget()
	await _win(w)
	_check(prof.bonds.has("back") and not bool(prof.bonds["back"]["faint"]), "the Warden's question answered keeping its rule, on floor 4, with the back full: the back takes a mark (%s)" % [prof.bonds.keys()])
	_check(main.player.bonds.has("back"), "the climber carries it at once")
	_check(not main.makers.grant.is_empty() and String(main.makers.grant["maker"]) == String(Flow.EARNED["maker"]), "the Maker of Marks grants it: its sign over the climber")
	var title := String(main.banner.get("title", ""))
	var lines: Array = main.banner.get("lines", [])
	_check(title.contains("MAKER OF MARKS") and lines.size() == 2 and String(lines[0]) == String(main.makers.MAKERS["marks"]["grant"][0]),
		"the Maker's line shows: %s / %s" % [title, lines])
	_check(String(lines[1]).contains(String(main.BondScript.Bonds.BONDS[prof.bonds["back"]["id"]]["name"])), "...and the mark forming: %s" % [lines])
	_check(main.makers.quiet_t > 0.0 and main.makers.shift_t > 0.0, "the light shifts in its colour and the Entity goes quiet")
	_check(Guide.queue.any(func(q): return q.get("id", "") == "maker_mark"), "the Entity explains the grant (once)")
	Guide.queue.clear()
	main.tip("maker_mark")
	Guide.also_told("maker_mark")
	_check(not main.tip("maker_mark"), "...and only once")
	Engine.remove_meta("sixfold_tips")
	Guide.forget()
	# Not twice a climb.
	prof.soak["heart"] = PS.NEW_MARK_SOAK
	await _win(w)
	_check(String(w["answered"]) == "answered", "(the question answered)")
	_check(not prof.bonds.has("heart"), "at most one new mark a climb: a second question answered brings none")
	main.floor_num = int(main.tower_data().get("summit", 12))
	_check(main.stairs.summit_mark().is_empty() and not prof.bonds.has("heart"), "...and the summit brings none either")


func _not_granted() -> void:
	# A later floor.
	var w := await _ready_warden(int(Flow.EARNED["last_floor"]) + 1)
	if w.is_empty():
		return
	var prof = t.main.profile
	await _win(w)
	_check(not prof.bonds.has("back"), "on floor %d (past %d): no mark" % [int(Flow.EARNED["last_floor"]) + 1, int(Flow.EARNED["last_floor"])])
	# The rule broken.
	w = await _ready_warden(3)
	prof = t.main.profile
	await _win(w, true)
	_check(not prof.bonds.has("back") and String(w["answered"]) == "lesser", "the rule broken (a lesser hoard): no mark")
	await _win(w, true)
	_check(not prof.bonds.has("back") and not w["chests"].all(func(c): return not c.has("locked")), "...even after its last wave falls (its gear stays shut)")
	# No full part.
	w = await _ready_warden(3)
	prof = t.main.profile
	prof.soak = {"back": PS.NEW_MARK_SOAK * PS.MARK_FULL * 0.8}
	await _win(w)
	_check(not prof.bonds.has("back"), "a part not yet full: no mark")
	# The first climb, and the Unbound.
	w = await _ready_warden(3)
	prof = t.main.profile
	t.main.first_climb = true
	await _win(w)
	_check(not prof.bonds.has("back"), "not on the first climb (the Regard gives the first mark)")
	t.main.first_climb = false
	t.main.unbound.Unbound.become(prof)
	prof.soak = {"back": PS.NEW_MARK_SOAK}
	await _win(w)
	_check(not prof.bonds.has("back"), "not for the Unbound")


func _fall() -> void:
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.dev.grant_test_bonds()
	var prof = main.profile
	prof.soak = {"throat": PS.NEW_MARK_SOAK}
	prof.tally = {"water": 80.0}
	main.stairs.marked_this_climb = false
	main.stairs.fall_mark_roll = 0.0  # (the chance forced)
	var p = main.player
	p.hurt_t = 0.0
	p.iframes = 0.0
	p.parry_t = 0.0
	p.receive_attack(99999.0, null)
	await t._frames(3)
	_check(p.dead and prof.bonds.has("throat") and bool(prof.bonds["throat"]["faint"]) and float(prof.bonds["throat"]["debt"]) == PS.FAINT_DEBT,
		"a fall with a full part, the roll in its favour: a faint mark forms on it, owing %d (%s)" % [int(PS.FAINT_DEBT), prof.bonds.get("throat", {})])
	_check(main.fall_note.any(func(l): return String(l).contains("faint")), "the fall screen says so (%s)" % [main.fall_note])
	prof.soak["back"] = PS.NEW_MARK_SOAK
	_check(main.stairs.fall_mark(0.0) == "" and not prof.bonds.has("back"), "(never a second new mark that climb)")
	# The roll against it.
	await t._fresh_main()
	t.paused = false
	main = t.main
	main.dev.grant_test_bonds()
	prof = main.profile
	prof.soak = {"throat": PS.NEW_MARK_SOAK}
	main.stairs.fall_mark_roll = 0.99
	p = main.player
	p.hurt_t = 0.0
	p.iframes = 0.0
	p.parry_t = 0.0
	p.receive_attack(99999.0, null)
	await t._frames(3)
	_check(p.dead and not prof.bonds.has("throat"), "the roll against it: no mark (a %d%% chance)" % int(round(float(Flow.FALL_MARK["chance"]) * 100.0)))
	main.stairs.fall_mark_roll = -1.0


func _hints() -> void:
	var w := await _ready_warden(3)
	if w.is_empty():
		return
	var main = t.main
	Engine.set_meta("sixfold_tips", true)
	Guide.forget()
	main.player.global_position = main.wings._tile_center(w["mouth"][0]) - Vector2(w["into"]) * 60.0
	await t._frames(6)
	main.camera.reset_smoothing()
	await t._frames(2)
	main.wings._hint_seen()
	_check(Guide.queue.any(func(q): return q.get("id", "") == "wing_watch") or Guide.told("wing_watch"), "a sealed door seen on an early floor: the Entity hints that breaking in can bring rewards")
	var text := String(load("res://scripts/story/entity.gd").TIPS["wing_watch"]["tip"]).to_lower()
	_check(text.contains("prove yourself") and text.contains("those that watch"), "...in the approved words: %s" % text)
	Guide.forget()
	# A part nearly full, at a stair.
	var prof = main.profile
	prof.soak = {"back": PS.NEW_MARK_SOAK * PS.MARK_FULL * float(Flow.EARNED["near"]) + 1.0}
	main.floor_num = 2
	main.run_essence = {"stone": 10.0}
	main.stairs.arrive()
	await t._frames(2)
	_check(Guide.queue.any(func(q): return q.get("id", "") == "earned_mark"), "a part nearly full: the Entity hints at it at the stair")
	Engine.remove_meta("sixfold_tips")
	Guide.forget()


## A stair's chance (essence_flow.gd STAIR_MARK; main.gd stair_mark): a
## fully soaked part may take its mark at a stair, the roll forced both
## ways; never a second new mark that climb; not on the first climb before
## the Regard, nor for the Unbound. Then on leaving the tower when cast down
## at the Proving (proving.gd leave), the roll forced both ways.
func _stair() -> void:
	var p_ := Flow.stair_mark_chance()
	_check(p_ > 0.0 and p_ < 1.0 and is_equal_approx(p_, 1.0 / float(Flow.STAIR_MARK["one_in"])), "a ready part's chance at a stair is 1 in %d, never sure" % int(Flow.STAIR_MARK["one_in"]))
	var main = await _stair_ready()
	var prof = main.profile
	main.stairs.stair_mark_roll = 0.0  # (the chance forced in its favour)
	Engine.set_meta("sixfold_tips", true)
	Guide.forget()
	main.stairs.arrive()
	await t._frames(2)
	_check(prof.bonds.has("back") and not bool(prof.bonds["back"]["faint"]) and main.stairs.marked_this_climb, "a stair with the back full, the roll in its favour: the back takes its mark (%s)" % [prof.bonds.keys()])
	_check(main.player.bonds.has("back"), "...the climber carries it at once")
	_check(Guide.queue.any(func(q): return q.get("id", "") == "stair_mark") or Guide.told("stair_mark"), "...and the Entity explains it (once)")
	Engine.remove_meta("sixfold_tips")
	Guide.forget()
	prof.soak["heart"] = PS.NEW_MARK_SOAK
	main.stairs.stair_mark_roll = 0.0
	main.stairs.arrive()
	await t._frames(2)
	_check(not prof.bonds.has("heart"), "never two new marks a climb: the next stair brings none")
	# The roll against it.
	main = await _stair_ready()
	prof = main.profile
	main.stairs.stair_mark_roll = 0.99
	main.stairs.arrive()
	await t._frames(2)
	_check(not prof.bonds.has("back") and not main.stairs.marked_this_climb, "the roll against it: no mark, the part stays ready (%s)" % [prof.ready_for_mark()])
	# The first climb before the Regard.
	main = await _stair_ready()
	prof = main.profile
	main.first_climb = true
	main.floor_num = 1  # (floor 1's stair: still before the Regard, which opens floor 3)
	main.stairs.stair_mark_roll = 0.0
	main.stairs.arrive()
	await t._frames(2)
	_check(not prof.bonds.has("back") and main.regard.is_empty(), "not on the first climb before the Regard")
	main.first_climb = false
	# The Unbound.
	main = await _stair_ready()
	prof = main.profile
	main.unbound.Unbound.become(prof)
	prof.soak = {"back": PS.NEW_MARK_SOAK}
	main.stairs.stair_mark_roll = 0.0
	main.stairs.arrive()
	await t._frames(2)
	_check(not prof.bonds.has("back"), "never for the Unbound")
	# Leaving the tower when cast down at the Proving: what's kept is banked as at a stair.
	for won in [true, false]:
		main = await _stair_ready()
		prof = main.profile
		main.stairs.stair_mark_roll = 0.0 if won else 0.99
		main.proving.casting = true
		main.proving.leave("essence")
		await t._frames(2)
		if won:
			_check(prof.bonds.has("back") and not main.victory.is_empty(), "leaving the tower when cast down, the roll in its favour: the back takes its mark (%s)" % [prof.bonds.keys()])
		else:
			_check(not prof.bonds.has("back") and not main.victory.is_empty(), "...the roll against it: none")
	main.stairs.stair_mark_roll = -1.0


## A climb on floor 2, the climber marked (hand, legs), the back fully soaked.
func _stair_ready():
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.dev.grant_test_bonds()
	var prof = main.profile
	prof.soak = {"back": PS.NEW_MARK_SOAK}
	prof.tally = {"stone": 100.0}
	main.stairs.marked_this_climb = false
	main.first_climb = false
	main.floor_num = 2
	main.run_essence = {"stone": 10.0}
	main.player.iframes = 9999.0
	return main
