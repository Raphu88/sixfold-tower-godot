extends RefCounted
## Pocket dimensions as scenarios (pockets.gd; floors.gd _place_pocket,
## portals.gd, vaults.gd): every scenario planned in every tower is
## reachable and completable step by step (pockets.gd reach), and laid
## under the floor dressed in that tower's stone; in play each is solved by
## a script the way a player would (the Sunken Vault's wheels in their
## carvings' order, a wrong one setting them back; the Riddle Library's
## riddles, a wrong answer resetting one; the Beast's Den's brood, then its
## champion), locked until done, then its way back lights with a banner and
## a sound and the hoard opens; the failsafe; the hoard no richer than the
## old vault; the pocket portal's floors and frequency, its gold ring, its
## marker and help on the floor map (never a travel target), the floor bot's
## switch; and the Entity's words, with none of the forbidden ones. Far
## away (pocket_far.gd): the journey in and back out, the void beyond the
## walls, the echo on inside and off outside; and the portal home at the
## end (dark until the task is done, lit with it or by the failsafe once
## you're past the first chamber, and taking you home).
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const Pockets := preload("res://scripts/pockets.gd")
const Floors := preload("res://scripts/floors.gd")
const Towers := preload("res://scripts/towers.gd")
const Portals := preload("res://scripts/portals.gd")
const Vaults := preload("res://scripts/vaults.gd")
const Entity := preload("res://scripts/entity.gd")
const Talk := preload("res://scripts/entity_talk.gd")
const FloorMap := preload("res://scripts/floor_map.gd")

const IDS := ["sunken", "library", "den"]
const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t
var main
var _weights := {}
var _chance := 0.0


func run(smoke) -> void:
	t = smoke
	_weights = {}
	for id in IDS:
		_weights[id] = float(Pockets.SCENARIOS[id]["weight"])
	_chance = float(Pockets.PORTAL["chance"])
	_plans_everywhere()
	_portal_floors()
	_hoard_value()
	_words()
	await t._fresh_main()
	main = t.main
	main.grant_test_bonds()
	main.player.iframes = 9999.0
	await _in_every_tower()
	await _solve_sunken()
	await _solve_library()
	await _solve_den()
	await _failsafe()
	await _portal_in_play()
	_restore()
	seed(Time.get_ticks_usec())
	await t._fresh_main()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _restore() -> void:
	for id in _weights:
		Pockets.SCENARIOS[id]["weight"] = _weights[id]
	Pockets.PORTAL["chance"] = _chance


## Only `id` is drawn from now on (and every floor of rooms has a pocket portal).
func _force(id: String) -> void:
	for k in IDS:
		Pockets.SCENARIOS[k]["weight"] = 1.0 if k == id else 0.0
	Pockets.PORTAL["chance"] = 1.0


# --- planned ---------------------------------------------------------------------------------

## Every scenario, in every tower, on real floors of rooms: laid in a strip
## under the floor (inside the grown arena, clear of every room), three
## chambers, its arrival on open floor, and walked step by step (water a
## wall until its wheels are reached, bars until their chamber is) to every
## chamber and every chest.
func _plans_everywhere() -> void:
	print("pockets: every scenario in every tower, reachable and completable")
	var bad := {}
	var made := 0
	for tid in Towers.ORDER:
		for id in IDS:
			for k in IDS:
				Pockets.SCENARIOS[k]["weight"] = 1.0 if k == id else 0.0
			Pockets.PORTAL["chance"] = 1.0
			var plan := {}
			for n in 12:
				seed(5100 + n * 11 + tid.length() * 3 + id.length())
				var fl := 2 + n % 4 if n % 2 == 0 else 7 + n % 3
				var p: Dictionary = Floors.rooms_floor(fl, Towers.TOWERS[tid])
				if p.has("pocket_portal") or not p.get("secrets", []).is_empty():
					plan = p
					break
			if plan.is_empty():
				bad["a pocket planned (%s, %s)" % [tid, id]] = true
				continue
			made += 1
			var s: Dictionary = plan["pocket_portal"] if plan.has("pocket_portal") else plan["secrets"][0]
			if String(s["scenario"]) != id or s["chambers"].size() != 3:
				bad["the scenario drawn, three chambers (%s)" % id] = true
			var fa: Rect2 = plan["floor_arena"]
			if s["rect"].position.y < fa.end.y + Floors.CELL or not plan["arena"].encloses(s["rect"]):
				bad["under the floor, inside the grown arena"] = true
			for r in plan["rooms"]:
				if r.intersects(s["rect"]):
					bad["clear of every room"] = true
			var walk := {}
			for k in Pockets.walk_tiles(s):
				walk[k] = true
			if not walk.has(Pockets._tile_of(s["portal_in"])) or not walk.has(Pockets._tile_of(s["portal_in"] + Vector2(0, -float(Portals.RULES["arrive"])))):
				bad["you arrive on open floor"] = true
			Pockets.lay_out(s, 4, false)
			var r: Dictionary = Pockets.reach(s)
			if not r["ok"]:
				bad["every chamber and chest reached (%s %s: %s)" % [tid, id, r]] = true
			# The portal home: in the last chamber, on open floor, reached in the end.
			if not s.has("portal_end") or not walk.has(Pockets._tile_of(s["portal_end"])) or not s["chambers"][-1]["rect"].has_point(s["portal_end"]) \
					or not r["steps"][-1].has(Pockets._tile_of(s["portal_end"])) or s["end_lit"]:
				bad["a portal home in the last chamber, dark, reached once the task is done (%s)" % id] = true
			if id == "sunken" and int(r["drained"]) != 3:
				bad["every flooded chamber drained by its own wheels"] = true
			if id != "sunken" and int(r["opened"]) != s["gates"].size():
				bad["every gate opened by its own chamber"] = true
			if r["steps"].size() < 2:
				bad["(it takes steps: water and bars stop you first) %s" % id] = true
			# Its tiles are rock on the plan's grid until it opens (reach.gd).
			var grid: Dictionary = load("res://scripts/reach.gd").plan_grid(plan)
			var pt: Vector2i = Pockets._tile_of(s["portal_in"])
			if grid["solid"][pt.y * grid["size"].x + pt.x] != 1:
				bad["(rock on the plan's grid until it opens)"] = true
	_restore()
	_check(made == 18 and bad.is_empty(), "every scenario in every tower: under the floor, three chambers, every chamber and chest reachable step by step (%d of 18)%s" % [made, "" if bad.is_empty() else ": FAILED " + str(bad.keys())])
	# The maps themselves: the joined edges are open, every row the same length.
	var maps_ok := true
	for id in IDS:
		var ch: Array = Pockets.SCENARIOS[id]["chambers"]
		for i in ch.size():
			var rows: Array = ch[i]["map"]
			var w := String(rows[0]).length()
			maps_ok = maps_ok and rows.all(func(x): return String(x).length() == w)
			var dr := int(Pockets.RULES["door_row"])
			for y in [dr, dr + 1]:
				if i > 0:
					maps_ok = maps_ok and String(rows[y])[0] != "#"
				if i < ch.size() - 1:
					maps_ok = maps_ok and String(rows[y])[w - 1] != "#"
	_check(maps_ok, "the chambers' maps: rows even, doorways open where chambers join")
	seed(Time.get_ticks_usec())


## The pocket portal: never on floor 1, floor 6, a camp or the summit; about
## one floor in three from floor 2; one portal of the floor (never the
## entrance's or the stair hall's), the count kept in sixes; one pocket a
## floor at most; and as many pockets a climb as hidden walls gave before.
func _portal_floors() -> void:
	print("pockets: the pocket portal's floors and frequency")
	seed(6200)
	var hits := 0
	var tries := 0
	for i in 3000:
		var fl := 2 + i % 10
		if fl == 6:
			continue
		tries += 1
		if Pockets.portal_roll(fl, Floors.portals_on(fl)):
			hits += 1
	var rate := float(hits) / float(tries)
	var never := true
	for i in 300:
		never = never and not Pockets.portal_roll(1, Floors.portals_on(1)) and not Pockets.portal_roll(6, Floors.portals_on(6))
	_check(absf(rate - 1.0 / 3.0) < 0.04 and never, "about one floor in three from floor 2 (%.2f), never floor 1 or floor 6" % rate)
	# Planned floors: where it stands, and how many pockets a floor holds.
	var floors := 0
	var portal_floors := 0
	var pockets := 0
	var bad := {}
	for tid in Towers.ORDER:
		for i in 10:
			seed(6300 + i * 17 + tid.length())
			var n := 2 + i % 10
			if n == 6:
				n = 7
			var plan: Dictionary = Floors.rooms_floor(n, Towers.TOWERS[tid])
			if not plan.has("room_info"):
				continue
			floors += 1
			var pts: Array = plan.get("portals", [])
			var marked: Array = pts.filter(func(p): return p.get("pocket", false))
			if pts.size() > Floors.portal_count(n) or Floors.portal_count(n) % 3 != 0:
				bad["the floor's portals keep their count (3 or 6)"] = true
			if plan.has("pocket_portal"):
				portal_floors += 1
				var pp: Dictionary = plan["pocket_portal"]
				if marked.size() != 1 or marked[0]["pos"] != pp["portal_out"] or int(marked[0]["room"]) == 0:
					bad["one portal is the pocket portal, never the entrance's"] = true
				var stair := -1
				for j in plan["room_info"].size():
					if String(plan["room_info"][j]["role"]) == "stair":
						stair = j
				if not marked.is_empty() and int(marked[0]["room"]) == stair:
					bad["never the stair hall's"] = true
				if not plan.get("secrets", []).is_empty():
					bad["one pocket a floor at most"] = true
			elif not marked.is_empty():
				bad["(no pocket: no pocket portal)"] = true
			pockets += plan.get("secrets", []).size() + (1 if plan.has("pocket_portal") else 0)
	_check(bad.is_empty(), "a pocket portal is one of the floor's portals, never the entrance's or stair hall's, one pocket a floor at most%s" % ("" if bad.is_empty() else ": FAILED " + str(bad.keys())))
	_check(portal_floors > 0 and float(pockets) / float(floors) < 0.7, "pockets stay a find, not every floor (%d pockets over %d floors, %d through a pocket portal)" % [pockets, floors, portal_floors])
	# Floor 1 and the summit are no floors of rooms; a camp has no plan of its own.
	var t1: Dictionary = Towers.TOWERS[Towers.ORDER[0]]
	var summit: Dictionary = Floors.build(int(t1.get("summit", 12)), Floors.ARENA, Vector2(400, 400), t1)
	var first: Dictionary = Floors.build(1, Floors.ARENA, Vector2(400, 400), t1)
	_check(not summit.has("pocket_portal") and summit.get("secrets", []).is_empty() and not first.has("pocket_portal"), "never on floor 1 or the summit")
	seed(Time.get_ticks_usec())


## The hoard: the old vault's three chests (gear, crystals, the smaller
## crystal or a mimic), the best two in the last chamber, no more.
func _hoard_value() -> void:
	print("pockets: the hoard, no richer than the old vault")
	var kinds: Array = Pockets.HOARD["best"] + Pockets.HOARD["lesser"] + Pockets.HOARD["extra"]
	kinds.sort()
	_check(kinds == ["crystals", "gear", "small"] and float(Vaults.RULES["small"]) <= 0.35 and float(Vaults.RULES["lead"]) <= 0.05,
		"three chests, the old vault's kinds (gear a rarity up, a choice of crystals, a small crystal), its shares unchanged (%s)" % [kinds])
	var spread := true
	for id in IDS:
		var s := Pockets.plan(id, Floors.ARENA)
		Pockets.lay_out(s, 5, false)
		var last: int = s["chambers"].size() - 1
		spread = spread and s["chests"].size() == 3
		for c in s["chests"]:
			if c["kind"] in ["gear", "crystals"]:
				spread = spread and int(c["chamber"]) == last
			else:
				spread = spread and int(c["chamber"]) < last
	_check(spread, "the best two wait in the last chamber, the lesser chest in a chamber on the way")


# --- in play ---------------------------------------------------------------------------------

## A floor of the current tower with a pocket of scenario `id` (through a
## pocket portal), woken and entered; the pocket's record or {}.
func _enter(id: String, enter := true) -> Dictionary:
	_force(id)
	var P = main.portals
	for n in 40:
		seed(8100 + n * 7 + id.length())
		var fl := 2 + n % 4 if n % 2 == 0 else 7 + n % 2
		main._start_floor(fl)
		await t._frames(1)
		var s: Dictionary = main.pockets.portal_pocket
		if s.is_empty() or String(s["scenario"]) != id:
			continue
		seed(Time.get_ticks_usec())
		main.open_all_doors()
		main.banner = {}
		if not enter:
			return s  # (its monsters kept: a cleared floor wakes the portals)
		await t._clear_foes()
		main.banner = {}
		main.camp_choosing = false
		main.player.set_physics_process(true)
		P.wake("dev")
		P.armed = true
		main.portals._move_player(s["portal_out"])
		await t._frames(3)
		return s
	return {}


func _stand(at: Vector2) -> void:
	main.portals._move_player(at)
	main.player.velocity = Vector2.ZERO


## Steps onto the way back: true if it took you out.
func _try_leave(s: Dictionary) -> bool:
	_stand(s["portal_in"] + Vector2(0, -90))
	await t._frames(2)
	main.portals.armed = true
	_stand(s["portal_in"])
	await t._frames(3)
	return not main.portals.in_pocket()


## Steps onto the portal home in the last chamber: true if it took you out.
func _try_end(s: Dictionary) -> bool:
	_stand(s["chambers"][-1]["rect"].get_center())
	await t._frames(2)
	main.portals.armed = true
	_stand(s["portal_end"])
	await t._frames(3)
	return not main.portals.in_pocket()


## Every scenario turns up in every tower in play: its chambers rock until
## the portals wake, then open (bodies on its furniture and water, its
## light), and the room's drawing and fog know them.
func _in_every_tower() -> void:
	print("pockets: in play, in every tower")
	var bad := {}
	var made := 0
	for tid in Towers.ORDER:
		main.tower = tid
		for id in IDS:
			var s := await _enter(id, false)
			if s.is_empty():
				bad["a pocket of each scenario (%s %s)" % [tid, id]] = true
				continue
			made += 1
			var arrive: Vector2i = main._tile_of(s["portal_in"])
			if not main._is_solid_tile(arrive.x, arrive.y) or not main.astar.is_point_solid(arrive):
				bad["shut (rock) until the floor's portals wake"] = true
			main.portals.wake("dev")
			await t._frames(1)
			if not s["open"] or main._is_solid_tile(arrive.x, arrive.y) or s["lights"].is_empty():
				bad["open and lit once they wake"] = true
			if id == "sunken" and s["water"].any(func(w): return w["bodies"].is_empty()):
				bad["deep water blocks the way (bodies)"] = true
			if id == "library" and s["bodies"].is_empty():
				bad["its shelves block the way"] = true
			if id == "den" and not s["gates_live"].all(func(g): return g["body"] != null):
				bad["its bars are shut"] = true
			if main.room_view.solid[arrive.y * main.grid_size.x + arrive.x] != 0:
				bad["the room's drawing shows it as floor (in the tower's stone)"] = true
			if not Pockets.reach(s)["ok"]:
				bad["reachable and completable (%s %s)" % [tid, id]] = true
	main.tower = "kraken"
	_check(made == 18 and bad.is_empty(), "every scenario in every tower in play: shut until the portals wake, then open, lit and dressed in the tower's stone (%d of 18)%s" % [made, "" if bad.is_empty() else ": FAILED " + str(bad.keys())])


## The Sunken Vault, solved: the wheels in their carvings' order (one by a
## blow, the rest as struck), a wrong one setting them back; each chamber
## drains in turn; the way back dark until the last is dry, then lit with a
## banner and a sound; the sunken hoard then opens to a walk.
func _solve_sunken() -> void:
	print("pockets: the Sunken Vault, solved")
	main.tower = "kraken"
	var s := await _enter("sunken")
	var PK = main.pockets
	_check(not s.is_empty() and main.portals.in_pocket(), "into the Sunken Vault through its pocket portal")
	if s.is_empty():
		return
	var F = PK.far
	_check(F.travelling() and F.trip_dir == 1 and F.trip_node.visible and F.zoom_k() > 1.0, "far away: stepping in plays the journey (streaks, the view stretching, %.1f s)" % float(F.RULES["trip"]))
	var drawn0: int = F.void_drawn
	await t._frames(3)
	_check(F.void_node.visible and F.void_drawn > drawn0 and F._mask_for == String(s["id"]), "...beyond the walls, the void draws (cut to it by the pocket's mask)")
	_check(F.echo_on and main.audio.far_heard() and main.audio.far_on, "...and the sounds ring with a hall echo inside")
	await t._until(func(): return not F.travelling(), 2.0)
	_check(not F.travelling() and not F.trip_node.visible and is_equal_approx(F.zoom_k(), 1.0), "...the journey is short and done (%.1f s)" % float(F.RULES["trip"]))
	_check(main.banner.get("title", "") == String(Pockets.SCENARIOS["sunken"]["name"]).to_upper(), "its name and its goal in a banner as you arrive")
	_check(not PK.chips().is_empty() and String(PK.chips()[-1]["text"]).contains(Pockets.TEXT["chip_dark"]), "the lane says how far along, and that the way back is dark")
	main.banner = {}
	main.portals.told_t = 0.0
	_check(not await _try_leave(s) and String(main.banner.get("title", "")) == String(Pockets.TEXT["locked"]).to_upper(), "the way back is dark: stepping on it says so, and you stay")
	main.portals.told_t = 0.0
	_check(s.has("portal_end") and not s["end_lit"] and not PK.end_open(s) and not await _try_end(s), "the portal home in the last chamber is dark too, and holds you")
	await t._clear_foes()
	# A wrong wheel: they all slam back (the Cistern's three).
	var mid: Array = s["valves"].filter(func(v): return int(v["chamber"]) == 1)
	mid.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	PK.turn_valve(s, mid[0])
	var wrong_ok: bool = PK.turned_in(s, 1) == 1
	PK.turn_valve(s, mid[2])
	_check(mid.size() == 3 and wrong_ok and PK.turned_in(s, 1) == 0 and PK._water_of(s, 1)["deep"], "a wheel struck out of order sets the chamber's wheels back")
	var first: Array = s["valves"].filter(func(v): return int(v["chamber"]) == 0)
	first.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	# The first wheel by a blow from beside it (player.gd routes blows here).
	var v0: Dictionary = first[0]
	var from: Vector2 = v0["pos"] + Vector2(-30, 0)
	PK.strike(from, Vector2.RIGHT, 40.0, 60.0)
	_check(v0["turned"], "a blow turns a wheel")
	for i in s["chambers"].size():
		var vs: Array = s["valves"].filter(func(v): return int(v["chamber"]) == i)
		vs.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
		for v in vs:
			PK.turn_valve(s, v)
	_check(s["water"].all(func(w): return w["draining"] or not w["deep"]), "every chamber's wheels in order: its water drains")
	main.audio.last_played.erase("chime")
	await t._until(func(): return s["exit_lit"], 6.0)
	var w0: Dictionary = s["water"][0]
	var wt: Vector2i = w0["tiles"][0]
	_check(not w0["deep"] and w0["bodies"].is_empty() and not main.astar.is_point_solid(wt), "drained: the water no longer stops you (bodies gone, paths open)")
	_check(s["exit_lit"] and s["why_lit"] == "drained" and String(main.banner.get("title", "")) == String(Pockets.TEXT["lit_title"]) and main.audio.last_played.has("chime"),
		"every chamber dry: the way back lights, with a banner and a sound")
	_check(s["end_lit"] and PK.end_open(s) and main.banner.get("lines", []).has(Pockets.TEXT["lit"]), "...and the portal home in the last chamber lights with it (the banner says so)")
	_check(s["chests"].all(func(c): return not c.has("locked")), "...and the hoard on the drowned floor opens to you")
	await t._clear_foes()
	var best: Array = s["chests"].filter(func(c): return c["kind"] == "crystals")
	if not best.is_empty():
		_stand(best[0]["pos"] + Vector2(0, 14))
		await t._frames(3)
		_check(best[0]["taken"] and main.camp_choosing, "walk up to a chest on the drained floor and it opens (a choice of crystals)")
		if main.camp_choosing:
			main.choose_camp(0)
		await t._frames(1)
	_check(await _try_leave(s), "lit, the way back takes you out")
	_check(main.player.global_position.distance_to(s["portal_out"]) < 70.0, "...to where you came in")
	_check(F.travelling() and F.trip_dir == -1, "...with the journey played back (reversed)")
	await t._frames(2)
	_check(not F.echo_on and not main.audio.far_heard() and not F.void_node.visible, "...and outside, no echo and no void")


## The Riddle Library, solved: two riddles run by hosts of their own (blows
## and shots reach them through the floor's), a wrong answer resetting one,
## each solve lifting its bars; the way back lights when both are up.
func _solve_library() -> void:
	print("pockets: the Riddle Library, solved")
	main.tower = "gryphon"
	var s := await _enter("library")
	var PK = main.pockets
	_check(not s.is_empty() and main.portals.in_pocket(), "into the Riddle Library")
	if s.is_empty():
		return
	var hosts: Array = s["hosts"]
	_check(hosts.size() == 2 and hosts.all(func(h): return is_instance_valid(h) and h.kind in Pockets.POOL and h in main.puzzle.subs),
		"two riddles of the floors' own kinds (%s), each run by a host the floor's puzzle passes blows and shots to" % [hosts.map(func(h): return h.kind)])
	_check(s["gates_live"].size() == 2 and s["gates_live"].all(func(g): return not g["open"] and g["body"] != null), "bars at each riddle room's far door")
	var ward0: bool = main.ward
	# A wrong answer: hunters, then the riddle resets.
	var h0 = hosts[0]
	h0.fail("test")
	_check(h0.locked and not h0.ambushers.is_empty(), "a wrong answer sends hunters (the riddle shut a moment)")
	for e in h0.ambushers:
		if is_instance_valid(e):
			t._slay(e)
	await t._until(func(): return not h0.locked, 3.0)
	_check(not h0.locked and not h0.solved, "...and once they fall the riddle resets for another try")
	await t._clear_foes()
	for i in hosts.size():
		var h = hosts[i]
		await _solve_riddle(h)
		await t._until(func(): return h.solved, 4.0)
		_check(h.solved and s["gates_live"][i]["open"] and s["gates_live"][i]["body"] == null, "riddle %d (%s) solved: its bars lift" % [i + 1, h.kind])
	await t._frames(2)
	_check(s["exit_lit"] and s["why_lit"] == "solved" and main.ward == ward0, "both solved: the way back lights (the stair's ward is the floor's own business)")
	_check(await _try_leave(s), "...and takes you out")


## Solves a riddle the way a player would (the answer from the puzzle's own solver).
func _solve_riddle(h) -> void:
	var c = h.cur
	match String(h.kind):
		"lanterns":
			for i in c.answer():
				c._strike_lantern(c.lanterns[i])
		"bells":
			c.playing = false
			c.played = true
			for k in 12:
				var b: int = c.next_bell()
				if b < 0:
					break
				c._answer(c.bells[b])
		"statues":
			for q in c.plates:
				if int(q["k"]) == int(c.answer):
					_stand(q["pos"])
			await t._wait(1.6)
		_:
			h.solve()


## The Beast's Den, solved: its brood (the tower beast's flock) in the
## hollow, its bars lifting when they fall; the champion rising as you step
## into its lair, crowned and scaled to the floor, its hoard chained; beaten,
## the chains fall and the way back lights.
func _solve_den() -> void:
	print("pockets: the Beast's Den, solved")
	main.tower = "wyvern"
	var s := await _enter("den")
	var PK = main.pockets
	_check(not s.is_empty() and main.portals.in_pocket(), "into the Beast's Den")
	if s.is_empty():
		return
	var flock: String = main.EnemyScript.FLOCK.get(String(main.tower_data().get("beast_kind", "")), "slime")
	_check(PK.brood_left(s) == mini(Pockets.brood_count(main.floor_num), 8) and s["brood"].all(func(e): return e.kind == flock), "its brood waits in the hollow: %d of the beast's flock (%s)" % [PK.brood_left(s), flock])
	_check(s["chests"].filter(func(c): return String(c.get("locked", "")) == "chained").size() == 2, "the hoard in the lair is chained")
	for e in s["brood"]:
		if is_instance_valid(e):
			t._slay(e)
	await t._frames(3)
	_check(s["gates_live"].all(func(g): return g["open"]), "the brood fallen: the bars lift")
	_stand(s["chambers"][-1]["rect"].get_center() + Vector2(-120, 0))
	await t._frames(3)
	var k = s.get("champ")
	_check(k != null and is_instance_valid(k) and k.champion and s["champ_state"] == "fighting" and s["chambers"][-1]["rect"].grow(40.0).has_point(k.global_position),
		"stepping into the lair raises its champion, crowned")
	_check(not s["exit_lit"] and not await _try_leave(s), "...and the way back stays dark while it stands")
	if k != null and is_instance_valid(k):
		t._slay(k)
	await t._frames(4)
	_check(s["exit_lit"] and s["why_lit"] == "champion" and s["chests"].all(func(c): return not c.has("locked")), "beaten: the chains fall and the way back lights")
	await t._clear_foes()
	_check(s["end_lit"] and await _try_end(s), "...and the portal home by the hoard takes you out, no walk back")
	_check(main.player.global_position.distance_to(s["portal_out"]) < 70.0 and PK.far.trip_dir == -1, "...home to where you came in, the journey reversed")
	# A brood that hides: its bars give way after a while.
	s = await _enter("den")
	if not s.is_empty():
		_stand(s["chambers"][1]["rect"].get_center())
		s["brood_t"] = float(Pockets.RULES["brood_failsafe"])
		await t._frames(3)
		_check(s["gates_live"].all(func(g): return g["open"]) and PK.brood_left(s) > 0, "a brood left standing: its bars still give way after a while (never stranded)")
		await t._clear_foes()
		main.pockets.light_exit(s, "test")
		await _try_leave(s)


## Never stranded: long enough inside and the way back lights anyway, its
## hoard left shut; falling in a pocket is a fall like any other.
func _failsafe() -> void:
	print("pockets: the failsafe")
	main.tower = "manticore"
	var s := await _enter("sunken")
	if s.is_empty():
		_check(false, "a pocket for the failsafe")
		return
	await t._clear_foes()
	s["t_in"] = float(Pockets.RULES["failsafe"])
	await t._frames(3)
	_check(s["exit_lit"] and s["why_lit"] == "failsafe" and s["chests"].any(func(c): return c.has("locked")), "inside long enough: the way back lights anyway, what it guards stays shut")
	_check(not s["end_lit"], "...the portal home stays dark while you haven't gone past the first chamber")
	var c1: Dictionary = s["chambers"][1]
	_stand(c1["rect"].position + Vector2(2.5, 4.5) * Pockets.CELL)
	await t._frames(3)
	_check(s["end_lit"], "...and lights once you're past it")
	_check(await _try_leave(s), "...and takes you out")
	# Past the first chamber already when it fires: both light at once.
	s = await _enter("library")
	if not s.is_empty():
		await t._clear_foes()
		_stand(s["chambers"][1]["rect"].get_center())
		await t._frames(3)
		s["t_in"] = float(Pockets.RULES["failsafe"])
		await t._frames(3)
		_check(s["exit_lit"] and s["end_lit"] and s["why_lit"] == "failsafe", "the failsafe past the first chamber lights the portal home too")
		_check(await _try_end(s), "...and it takes you home")


## The pocket portal in play: gold, asleep with the others, its hover help
## and marker on the floor map, never a travel target, the floor bot's
## switch, waking with the others into its pocket.
func _portal_in_play() -> void:
	print("pockets: the pocket portal in play")
	main.tower = "chimera"
	var s := await _enter("library", false)
	var P = main.portals
	_check(not s.is_empty(), "a floor with a pocket portal")
	if s.is_empty():
		return
	var pi := -1
	for i in P.list.size():
		if P.list[i]["pocket"]:
			pi = i
	_check(pi >= 0 and P.list[pi]["pos"] == s["portal_out"] and not P.awake and not s["open"], "one of the floor's portals is the pocket portal, asleep with the rest")
	# Stepping on it asleep says what it is.
	P.armed = true
	P.told_t = 0.0
	main.banner = {}
	_stand(s["portal_out"])
	await t._frames(3)
	_check(not P.in_pocket() and main.banner.get("lines", []).has(Portals.TEXT["pocket_asleep_line"]), "asleep, stepping on it says it leads to a pocket that holds you (awake %s)" % P.awake)
	# The floor map: a gold marker, its own help, never a target.
	P.wake("dev")
	await t._frames(1)
	_check(s["open"], "it wakes with the floor's portals, and its pocket opens")
	P.open_map(0 if pi != 0 else 1)
	await t._frames(2)
	var m = P.map
	if m != null:
		m.hover = "portal:%d" % pi
		_check(m.help_text() == FloorMap.TEXT["help_pocket"] and not (pi in m.targets()) and m.targets().size() == P.list.size() - 2, "on the floor map: its own help (a pocket that holds you), and never a place to travel to")
		_check(not P.travel(pi), "...and travel never sends you through it")
		P.close_map()
		await t._frames(2)
	# The floor bot never steps in.
	P.pockets_on = false
	_stand(s["portal_out"] + Vector2(0, 90))
	await t._frames(2)
	P.armed = true
	_stand(s["portal_out"])
	await t._frames(3)
	_check(not P.in_pocket(), "with pockets switched off (the floor bot), stepping on it does nothing")
	P.pockets_on = true
	_stand(s["portal_out"] + Vector2(0, 90))
	await t._frames(2)
	P.armed = true
	_stand(s["portal_out"])
	await t._frames(3)
	_check(P.in_pocket() and is_same(P.pocket, s), "awake, it takes you into its pocket")
	_check(Portals.LOOK.has("gold") and Portals.LOOK.has("gold_swirl"), "(its look: a gold rim and swirl, in data)")
	main.pockets.light_exit(s, "test")
	await t._clear_foes()
	_check(await _try_leave(s), "...and back out once lit")
	main.tower = "kraken"


# --- the Entity's words ----------------------------------------------------------------------

func _words() -> void:
	print("pockets: the Entity explains them")
	var ids := ["pocket", "pocket_vault", "vault_guard", "pocket_sunken", "pocket_library", "pocket_den", "pocket_locked", "pocket_lit", "pocket_portal"]
	var ok := true
	for id in ids:
		var tp: Dictionary = Entity.TIPS.get(id, {})
		ok = ok and String(tp.get("tip", "")).length() > 20 and String(tp.get("tip", "")).length() <= 170 and String(tp.get("more", "")).length() >= 60
	_check(ok, "a first-time word (short) and a fuller answer for each new thing (%s)" % [ids])
	var entity_ok := true
	for id in IDS:
		var sc: Dictionary = Pockets.SCENARIOS[id]
		entity_ok = entity_ok and String(sc["entity"]).length() > 10 and String(sc["entity"]).length() <= 110 and String(sc["goal"]) != "" and String(sc["name"]) != ""
	_check(entity_ok, "each scenario: one line from the Entity as you enter, a name and a goal")
	_check(Talk.DIALOGUE.has("how_pockets") and "how_pockets" in Talk.DIALOGUE["how"]["choices"] and "how_pockets" in Talk.DIALOGUE["how_portals"]["choices"],
		"\"How does it work?\" asks about pocket dimensions")
	_check(FloorMap.TEXT.has("help_pocket") and FloorMap.TEXT.has("help_pocket_asleep") and Portals.TEXT.has("pocket_asleep_line"), "the floor map's hover help and the portal's own line say a pocket holds you")
	# None of the forbidden words.
	var texts: Array = []
	for k in Pockets.TEXT:
		texts.append(String(Pockets.TEXT[k]))
	for id in IDS:
		var sc: Dictionary = Pockets.SCENARIOS[id]
		texts.append_array([String(sc["name"]), String(sc["entity"]), String(sc["goal"])])
		for ch in sc["chambers"]:
			texts.append(String(ch["name"]))
	for id in ids:
		texts.append(String(Entity.TIPS[id].get("tip", "")) + " " + String(Entity.TIPS[id].get("more", "")) + " " + String(Entity.TIPS[id].get("name", "")))
	for l in Talk.DIALOGUE["how_pockets"]["lines"]:
		texts.append(String(l))
	texts.append(String(Talk.DIALOGUE["how_pockets"]["ask"]))
	for k in ["help_pocket", "help_pocket_asleep"]:
		texts.append(String(FloorMap.TEXT[k]))
	for k in Vaults.TEXT:
		texts.append(String(Vaults.TEXT[k]))
	var bad: Array = []
	for txt in texts:
		var w := " " + String(txt).to_lower() + " "
		for word in BANNED:
			var re := RegEx.create_from_string("[^a-z]" + word)
			if re.search(w) != null and not (word == "mana" and w.contains("manag")):
				bad.append(txt.left(40))
	_check(bad.is_empty(), "none of the forbidden words (%s)" % [bad])
