extends RefCounted
## The Proving's hand-built floor (scripts/world/towers/proving_rooms.gd, laid by
## proving.gd build_plan): every tower has its six stage rooms, every map is
## sound (sizes, doorways where its corridors meet, the two doors in line,
## the pedestal, nothing a fall could take you out through) and can be
## walked from each of its doorways; over many plans every tower's floor is
## its own, dressed by its floor script with nothing random laid in it, and
## the stair, the prize and every room can be reached; in play the gauntlet
## can be crossed by timing, the plaques say what waits, the HUD's strip
## lights the room you're in and the Entity says each room's line once.
## Cast down: the choice (climb again or leave), leaving at either cost takes
## exactly that cost, brings the rest home and banks what's kept as at a
## stair; climbing again is the old cast-down. Run by smoke_test.gd
## (_part_tests); `t` is the smoke test.

const PR := preload("res://scripts/world/towers/proving_rooms.gd")
const Proving := preload("res://scripts/climb/proving.gd")
const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Rooms := preload("res://scripts/world/rooms.gd")
const Styles := preload("res://scripts/world/floor_styles.gd")
const Guide := preload("res://scripts/story/guide.gd")
const Gear := preload("res://scripts/items/gear.gd")
const TrainS := preload("res://scripts/train/train.gd")
const BasicGiftS := preload("res://scripts/items/basic_gift.gd")

const BANNED_WORDS := ["attunement", "spire", "trial", "judgment", "mana"]
## The walls each stage's corridors meet (0 north, 1 south, 2 west, 3 east):
## the antechamber's and the gauntlet's are their "1" and "2" doors.
const SIDES := {"ante": [], "gauntlet": [0], "sentinel": [1, 3], "shadow": [2, 1], "prize": [0, 1], "stair": [0]}

var t


func run(smoke) -> void:
	t = smoke
	print("the Proving's hand-built rooms, its signs, and leaving when cast down")
	_maps()
	_plans()
	await _in_play()
	await _cast_down()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _stages() -> Array:
	return Proving.LAYOUT.map(func(L): return String(L["stage"]))


## Every map: there, sized, its doorways, its marks, walkable.
func _maps() -> void:
	var missing: Array = []
	var bad: Array = []
	var words := ""
	for tid in Towers.ORDER:
		if not PR.has_tower(tid, _stages()):
			missing.append(tid)
			continue
		var set_ := PR.set_for(tid)
		for st in _stages():
			var def: Dictionary = PR.room(tid, st)
			words += " " + String(def.get("name", "")).to_lower()
			var tag := "%s/%s" % [tid, st]
			var raw: Array = def["grid"]
			if not raw.all(func(r): return String(r).length() == String(raw[0]).length()):
				bad.append(tag + ": rows of different lengths")
				continue
			var d: Dictionary = PR.design(tid, def)
			var size: Vector2i = d["size"]
			if size.x > Rooms.MAX_SIZE.x or size.y > Rooms.MAX_SIZE.y:
				bad.append("%s: too big %s" % [tag, size])
			var marks: Dictionary = d["marks"]
			for m in PR.BANNED.get(tid, []):
				if marks.has(m):
					bad.append("%s: holds %s" % [tag, m])
			if set_ != null:
				for line in raw:
					for ch in String(line):
						if not (set_.LEGEND.has(ch) or PR.OWN.has(ch) or load("res://scripts/world/tower_rooms.gd").SHARED.has(ch) or ".X#o".contains(ch)):
							bad.append("%s: unknown mark %s" % [tag, ch])
			var probe := {"rows": d["rows"], "size": size, "role": "stair" if st == "stair" else "room"}
			for side in SIDES[st]:
				if Floors._slots(probe, side).is_empty():
					bad.append("%s: no doorway on side %d" % [tag, side])
			if st in ["ante", "gauntlet"]:
				var row := 0 if st == "ante" else size.y - 1
				var ones: Array = marks.get("door_proving", []).filter(func(v): return v.y == row)
				var twos: Array = marks.get("door_lethal", []).filter(func(v): return v.y == row)
				if ones.size() != 2 or twos.size() != 2:
					bad.append("%s: the two doors (%s, %s)" % [tag, ones, twos])
			if st == "prize" and marks.get("pedestal", []).size() != 1:
				bad.append(tag + ": its pedestal")
			if st == "stair":
				var mid := size.x / 2
				for y in 3:
					for x in range(mid - 2, mid + 2):
						if String(d["rows"][y])[x] != ".":
							bad.append("%s: the stair's spot %d,%d" % [tag, x, y])
			var why := _walk(st, d)
			if why != "":
				bad.append(tag + ": " + why)
		# The two doors line up: as far apart in the gauntlet as in the antechamber.
		var a: Dictionary = PR.design(tid, PR.room(tid, "ante"))
		var g: Dictionary = PR.design(tid, PR.room(tid, "gauntlet"))
		var gap_a: int = Proving._mark_x(a, "door_lethal") - Proving._mark_x(a, "door_proving")
		var gap_g: int = Proving._mark_x(g, "door_lethal") - Proving._mark_x(g, "door_proving")
		if gap_a != gap_g:
			bad.append("%s: the doors aren't in line (%d, %d)" % [tid, gap_a, gap_g])
	_check(missing.is_empty(), "every tower has its six Proving rooms (missing: %s)" % [missing])
	_check(bad.is_empty(), "every Proving room is sound and can be walked from each doorway: %s" % [bad.slice(0, 6)])
	_check(Towers.ORDER.size() * _stages().size() == 36, "6 towers x 6 rooms")
	_check(not BANNED_WORDS.any(func(w): return words.contains(w)) and PR.SIGNS.values().all(func(s): return not BANNED_WORDS.any(func(w): return String(s).to_lower().contains(w))), "the rooms' names and signs keep clear of the old books' words")


## Walks a stage's map from each of its doorways (its "1" and "2" doors for
## the antechamber and the gauntlet): every open tile is reached, round its
## props and the Chimera's thorn walls (PR.BLOCKING).
func _walk(st: String, d: Dictionary) -> String:
	var rows: Array = d["rows"]
	var size: Vector2i = d["size"]
	var block := {}
	for m in PR.BLOCKING:
		for v in d["marks"].get(m, []):
			block[v] = true
	var open := func(v: Vector2i) -> bool:
		return Rooms.open_at(rows, v.x, v.y) and not block.has(v)
	var floor_tiles: Array = []
	for y in size.y:
		for x in size.x:
			if open.call(Vector2i(x, y)):
				floor_tiles.append(Vector2i(x, y))
	var starts: Array = []
	if st in ["ante", "gauntlet"]:
		starts = d["marks"].get("door_proving", []) + d["marks"].get("door_lethal", [])
	var probe := {"rows": rows, "size": size, "role": "stair" if st == "stair" else "room"}
	for side in SIDES[st]:
		for k in Floors._slots(probe, side):
			starts.append([Vector2i(k, 0), Vector2i(k, size.y - 1), Vector2i(0, k), Vector2i(size.x - 1, k)][side])
	if starts.is_empty():
		return "no doorway to walk from"
	var need: Array = floor_tiles + d["marks"].get("pedestal", [])
	for s in starts:
		var seen := {s: true}
		var stack: Array = [s]
		while not stack.is_empty():
			var v: Vector2i = stack.pop_back()
			for dd in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = v + dd
				if not seen.has(n) and open.call(n):
					seen[n] = true
					stack.append(n)
		for v in need:
			if not seen.has(v):
				return "tile %s isn't reached from the doorway at %s" % [v, s]
	return ""


## Many plans for every tower: hand-built and dressed by its own floor
## script, nothing random laid (no ways down, monsters or chests), and the
## stair, the prize, both doors and every room reached from the start.
func _plans() -> void:
	var bad: Array = []
	var t0 := Time.get_ticks_msec()
	for tid in Towers.ORDER:
		var mod := String(Styles.STYLES.get(tid, {}).get("module", ""))
		for k in 8:
			var plan: Dictionary = Proving.build_plan(Towers.TOWERS[tid])
			var tag := "%s #%d" % [tid, k]
			if plan.is_empty() or not plan.get("ok", false) or not plan.get("proving_hand", false):
				bad.append(tag + ": not laid by hand")
				continue
			if String(plan.get("tower_floor", {}).get("module", "")) != mod:
				bad.append(tag + ": not dressed by its floor script")
			if not plan["room_info"].all(func(r): return String(r["shape"]) == "hand"):
				bad.append(tag + ": a plain room")
			if not plan.get("ways_down", []).is_empty() or not plan["monsters"].is_empty() or not plan["chests"].is_empty():
				bad.append(tag + ": something random laid (ways down, monsters, chests)")
			var g := Reach.plan_grid(plan)
			var walked: PackedByteArray = load("res://scripts/world/towers/water_wind_grid.gd").walk(g, Reach.tile(plan["start"]), {})
			var goals: Array = [plan["stair"], plan["prize"]]
			for r in plan["room_info"]:
				goals.append(r["rect"].get_center())
			for gate in plan["gauntlet_gates"]:
				goals.append(Floors.ORIGIN + (Vector2(gate[0]) + Vector2(0.5, 0.5)) * Floors.CELL)
			for gp in goals:
				if not Reach.near_reached(walked, g["size"], gp):
					bad.append("%s: %s can't be reached" % [tag, gp])
					break
			if plan.get("signs", []).size() != 4 or plan.get("names", {}).size() != 6:
				bad.append(tag + ": its plaques")
	print("  (48 Proving plans in %d ms)" % (Time.get_ticks_msec() - t0))
	_check(bad.is_empty(), "every tower's floor 6 is its own six rooms, dressed by its floor script, nothing random laid, everything reached: %s" % [bad.slice(0, 6)])


## In play: every tower's floor 6 hand-built, the gauntlet crossable by
## timing; the plaques, the strip lighting the room you're in, the Entity's
## line on entering each room once.
func _in_play() -> void:
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.dev.grant_test_bonds()
	var pv = main.proving
	pv.enabled = true
	main.first_climb = false
	var bad: Array = []
	var cross := true
	for tid in Towers.ORDER:
		main.tower = tid
		main._start_floor(6)
		await t._frames(1)
		if not (pv.on and main.floor_plan.get("proving_hand", false) and main.room_info.size() == 6 and main.enemies().is_empty()):
			bad.append(tid)
			continue
		if main.get("tower_floor") == null:
			bad.append(tid + " (no tower floor)")
		pv.choose("ordinary")
		cross = cross and t._trap_free_route(main.Traps.hard_tiles(main.traps), [[main.stair_pos], [pv.prize["pos"]]])
	_check(bad.is_empty(), "in play, every tower's floor 6 is its hand-built rooms with its own floor (bad: %s)" % [bad])
	_check(cross, "...and every gauntlet can be crossed by timing")
	# The plaques, the strip and the Entity's lines.
	main.tower = "gryphon"
	main._start_floor(6)
	await t._frames(1)
	var signs: Array = main.floor_plan["signs"]
	_check(signs.map(func(s): return String(s["stage"])) == ["sentinel", "shadow", "prize", "stair"] and signs.all(func(s): return PR.SIGNS.has(s["stage"])),
		"a plaque by each stage's door says what waits: %s" % [signs.map(func(s): return PR.SIGNS[s["stage"]])])
	_check(String(PR.SIGNS["gauntlet"]) == "The tower's traps" and String(PR.SIGNS["sentinel"]) == "The champion" and String(PR.SIGNS["shadow"]) == "The guardian's shadow" and String(PR.SIGNS["prize"]) == "The prize",
		"...in the approved words")
	var strip := func() -> Dictionary:
		var chips: Array = main.hud.status_chips().filter(func(c): return c.get("id", "") == "proving")
		return chips[0] if not chips.is_empty() else {}
	var c0: Dictionary = strip.call()
	_check(not c0.is_empty() and c0["steps"].size() == 6 and int(c0["at"]) == 0, "the HUD's strip shows the six stages, the antechamber lit (%s)" % [c0.get("text", "")])
	Engine.set_meta("sixfold_tips", true)
	Guide.forget()
	pv.choose("ordinary")
	main.traps = []
	var p = main.player
	p.global_position = main.room_info[pv.rooms["gauntlet"]]["rect"].get_center()
	await t._frames(3)
	var c1: Dictionary = strip.call()
	_check(pv.here == "gauntlet" and int(c1.get("at", -1)) == 1, "walking into the gauntlet lights its step (%s)" % [pv.here])
	_check(Guide.queue.any(func(q): return q.get("id", "") == "proving_gauntlet") or Guide.told("proving_gauntlet"), "...and the Entity says its line")
	Guide.queue.clear()
	Guide.also_told("proving_gauntlet")
	pv.reached.erase("gauntlet")
	pv.here = "ante"
	await t._frames(2)
	_check(not Guide.queue.any(func(q): return q.get("id", "") == "proving_gauntlet"), "...once")
	for st in ["sentinel", "shadow", "prize", "stair"]:
		_check(load("res://scripts/story/entity.gd").TIPS.has("proving_" + st), "the Entity has a line for the %s" % st)
	_check(load("res://scripts/story/entity.gd").TIPS.has("proving_leave") and load("res://scripts/story/entity_talk.gd").DIALOGUE.has("how_proving"), "...and for leaving, and a \"How does it work?\" topic")
	Engine.remove_meta("sixfold_tips")
	Guide.forget()
	main.hud.queue_redraw()
	await t._frames(1)


## Floor 6 of the Kraken, the Proving taken, `essence` unbanked, a killing
## blow: the tower takes your measure and the choice comes up.
func _measured(essence: Dictionary) -> bool:
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.dev.grant_test_bonds()
	var pv = main.proving
	pv.enabled = true
	main.first_climb = false
	main.tower = "kraken"
	main._start_floor(6)
	await t._frames(1)
	pv.choose("ordinary")
	main.run_essence = essence.duplicate()
	var p = main.player
	p.hp = 20.0
	t._kill_blow(p)
	await t._until(func(): return main.camp_choosing, 4.0)
	return main.camp_choosing and String(main.camp.get("stage", "")) == "cast"


func _cast_down() -> void:
	# The choice.
	var ok := await _measured({"water": 30.0, "air": 10.0})
	var main = t.main
	var pv = main.proving
	var p = main.player
	_check(ok and not p.dead and main.camp["choices"] == ["cast:climb", "cast:leave"], "cast down: first a choice, climb again or leave the tower (%s)" % [main.camp.get("choices", [])])
	_check(String(main.cards.camp_card(0)["name"]) == String(pv.TEXT["climb_name"]) and String(main.cards.camp_card(1)["name"]) == String(pv.TEXT["leave_name"]), "...said plainly on its cards")
	# Climb again: the old cast-down.
	main.cards.choose_camp(0)
	await t._until(func(): return main.floor_num == 5 and not main.climbing and main.fade <= 0.0, 5.0)
	_check(main.floor_num == 5 and not pv.on and not main.camp_choosing and p.wound > 0.0, "climb again: cast down to a fresh floor 5, wounded, as before")
	_check(is_equal_approx(float(main.run_essence.get("water", 0.0)), 15.0) and is_equal_approx(float(main.run_essence.get("air", 0.0)), 5.0), "...keeping half your unbanked essence")
	# Leave, giving up half the essence.
	ok = await _measured({"water": 30.0, "air": 10.0})
	main = t.main
	pv = main.proving
	p = main.player
	var prof = main.profile
	main.cards.choose_camp(1)
	_check(main.camp_choosing and main.camp["stage"] == "cast_cost" and main.camp["choices"] == ["cost:essence", "cost:item", "cost:back"], "leave: then the cost, half your essence or one thing you carry")
	_check(String(main.cards.camp_card(0)["desc"]).contains("20 of 40"), "...the essence card says how much: %s" % main.cards.camp_card(0)["desc"])
	main.cards.choose_camp(2)
	_check(main.camp["stage"] == "cast", "Back goes back to the first choice")
	main.cards.choose_camp(1)
	var banked0: float = prof.record.get("essence", 0.0)
	var climbs0: int = prof.climbs
	var worn0: Array = p.gear.values().filter(func(g): return Gear.is_gear(g))
	main.cards.choose_camp(0)
	await t._frames(2)
	var banked: float = float(prof.record.get("essence", 0.0)) - banked0
	_check(not main.victory.is_empty() and main.victory.get("left", false) and main.victory.get("recall", false), "leaving ends the climb as a survival: the leaving screen")
	_check(main.run_essence.is_empty() and banked > 0.0 and _banked_line(main.victory["lines"], 20), "...half the essence given up, the other half banked as at a stair: 20 split as a stair splits it (%.1f into you)" % banked)
	_check(main.victory["lines"].any(func(l): return String(l) == String(pv.TEXT["left_essence"]) % 20), "...and it says what was left behind: %s" % [main.victory["lines"]])
	_check(prof.climbs == climbs0 + 1 and prof.wear.size() >= mini(worn0.size(), 1), "...the climb counted, what you wore comes home")
	# Leave, giving up one piece from the pack.
	ok = await _measured({"water": 30.0})
	main = t.main
	pv = main.proving
	p = main.player
	prof = main.profile
	var ring_base: String = Gear.PIECE_ORDER.filter(func(b): return Gear.slot_of(b) == "ring")[0]
	var piece: Dictionary = Gear.make(ring_base, "fine")
	p.pack.append(piece)
	var keep: Dictionary = Gear.make(ring_base, "common")
	p.pack.append(keep)
	main.cards.choose_camp(1)
	main.cards.choose_camp(1)
	_check(main.camp["stage"] == "cast_give" and main.camp["choices"].has("give:pack:0") and main.camp["choices"].has("give:back"), "one thing you carry: pick it (%s)" % [main.camp["choices"]])
	var i: int = main.camp["choices"].find("give:pack:0")
	banked0 = prof.record.get("essence", 0.0)
	var pack0: int = prof.pack.size()
	main.cards.choose_camp(i)
	await t._frames(2)
	banked = float(prof.record.get("essence", 0.0)) - banked0
	_check(not main.victory.is_empty() and prof.pack.size() == pack0 + 1 and prof.pack.any(func(g): return Gear.same(g, keep)) and not prof.pack.any(func(g): return Gear.same(g, piece)),
		"giving up a piece: exactly that piece stays behind, the rest of the pack comes home")
	_check(banked > 0.0 and main.run_essence.is_empty() and _banked_line(main.victory["lines"], 30), "...and all the unbanked essence is banked as at a stair: all 30 split (%.1f into you)" % banked)
	# A belt item, given up straight away: one of them, the rest stays on the belt.
	await t._fresh_main()
	main = t.main
	pv = main.proving
	p = main.player
	p.items["draught"] = 2
	pv.casting = true
	pv.leave("thing", "give:belt:draught")
	_check(main.victory.get("left", false) and main.victory["lines"].has(String(pv.TEXT["left_thing"]) % "healing vial"), "giving up a belt item: one Healing Vial stays behind (%s)" % [main.victory.get("lines", [])])
	# Too little essence to pay with (under LEAVE "min"): the essence card is
	# greyed out and one thing carried pays.
	ok = await _measured({"water": 6.0})
	main = t.main
	pv = main.proving
	p = main.player
	p.items["draught"] = 1
	main.cards.choose_camp(1)
	var low: Dictionary = main.cards.camp_card(0)
	_check(ok and float(pv.LEAVE["min"]) > 6.0 and pv.essence_cost() == "low" and String(low["desc"]) == String(pv.TEXT["cost_essence_low"]) and low.get("short", false),
		"under %d unbanked essence the essence card is greyed out, with the reason: %s" % [int(pv.LEAVE["min"]), low["desc"]])
	main.cards.choose_camp(0)
	await t._frames(2)
	_check(main.camp_choosing and main.camp["stage"] == "cast_cost" and main.victory.is_empty(), "...choosing it does nothing: one thing carried must pay")
	main.cards.choose_camp(1)
	_check(main.camp["stage"] == "cast_give" and main.camp["choices"].has("give:belt:draught"), "...and the things to give up are there (%s)" % [main.camp["choices"]])
	# Too little essence and nothing the tower would take: leaving is free.
	ok = await _measured({"water": 6.0})
	main = t.main
	pv = main.proving
	p = main.player
	p.items = {}
	p.pack = []
	for slot in TrainS.WEAR_SLOTS:
		if slot != "backpack" and Gear.is_gear(p.gear.get(slot, {})) and not BasicGiftS.is_basic(p.gear[slot]):
			p.gear[slot] = {}
	main.cards.choose_camp(1)
	var free: Dictionary = main.cards.camp_card(0)
	_check(ok and pv.give_list().is_empty() and pv.essence_cost() == "free" and String(free["name"]) == String(pv.TEXT["cost_free_name"]) and String(free["desc"]) == String(pv.TEXT["cost_free_desc"]),
		"too little essence and nothing to give: the card says plainly that leaving is free (%s, %s)" % [free["name"], pv.give_list()])
	main.cards.choose_camp(0)
	await t._frames(2)
	_check(main.victory.get("left", false) and main.victory["lines"].has(String(pv.TEXT["left_free"])) and main.run_essence.is_empty() and _banked_line(main.victory["lines"], 6),
		"...leaving then costs nothing, and the 6 carried is banked as at a stair (%s)" % [main.victory.get("lines", [])])
	# The doors' words: two short lines; on the first climb a loss is a fall.
	main.first_climb = false
	var ord: Array = pv.door_lines("proving")
	var leth: Array = pv.door_lines("lethal")
	main.first_climb = true
	var first: Array = pv.door_lines("proving")
	main.first_climb = false
	_check(ord.size() == 2 and String(ord[0]).contains("floor %d" % int(pv.CAST_DOWN["to"])) and leth.size() == 2, "the doors' plaques: two short lines, the ordinary door names the floor you're cast down to (%s / %s)" % [ord, leth])
	_check(first.size() == 2 and String(first[0]) == String(pv.TEXT["door_first_sub"][0]) and not String(first[0]).contains("floor"), "...on the first climb the door says a loss is a fall: %s" % [first])
	# The first climb never casts down.
	await t._fresh_main()
	main = t.main
	main.first_climb = true
	main.proving.on = true
	_check(not main.proving.spare(), "the first climb has no cast-down to choose from")
	main.proving.on = false
	main.first_climb = false


## A stair's split line for `total` among `lines` (essence_flow.gd TEXT "split").
func _banked_line(lines: Array, total: int) -> bool:
	var Flow = load("res://scripts/growth/essence_flow.gd")
	var head := String(Flow.TEXT["split"]).get_slice("%d", 0) + str(total)
	return lines.any(func(l): return String(l).begins_with(head + ":"))
