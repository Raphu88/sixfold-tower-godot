extends RefCounted
## Pocket dimensions as scenarios (pockets.gd; floors.gd _place_pocket,
## secret_doorways.gd's doorways in the wall, portals.gd, vaults.gd): every one of the
## six scenarios planned in every tower is reachable and completable step by
## step (pockets.gd reach), and laid under the floor dressed in that tower's
## stone; in play each is solved by a script the way a player would (the
## Sunken Vault's wheels in their carvings' order, a wrong one setting them
## back; the Riddle Library's riddles, a wrong answer resetting one; the
## Beast's Den's brood, then its champion; the Hall of Glass's cracked
## panes, the echo, then the reflection, the path choice and no crystal of
## its own; the Warden's Hall's rule kept, broken for a lesser hoard, broken
## for the champion, a staggered rule, a stalled wave; the Clockwork
## Gallery's spikes on the beat, always leaving a gap, and its levers by
## walking, a blow and a shot), locked until done, then its way back lights
## with a banner and a sound and the hoard opens; the failsafe; the hoard no
## richer than the old vault, and a climb's rewards no richer than before
## (sealed wings and mirror rooms gone: _accounting); the four doorways
## (hidden wall, gold pocket portal, sealed door, tall mirror): their
## floors and frequency, one pocket a floor, never floor 1, floor 6, a camp
## or the summit, the mirror from floor 4 and never on the first climb, a
## sealed door leaning to the Warden's Hall, each reached on foot, and in
## play each leading in and back out (a hidden wall broken, a sealed door
## leaned on or struck, a mirror open from the start, a portal waking with
## the floor's); the pocket portal's gold ring, its marker and help on the
## floor map (never a travel target), the floor bot's switch; and the
## Entity's words, with none of the forbidden ones. Far away
## (pocket_far.gd): the journey in and back out, the void beyond the walls,
## the echo on inside and off outside; and the portal home at the end (dark
## until the task is done, lit with it or by the failsafe once you're past
## the first chamber, and taking you home).
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const Pockets := preload("res://scripts/world/pockets.gd")
const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Portals := preload("res://scripts/world/portals.gd")
const Vaults := preload("res://scripts/world/vaults.gd")
const Treasure := preload("res://scripts/items/treasure.gd")
const Wings := preload("res://scripts/world/secret_doorways.gd")
const Mirror := preload("res://scripts/combat/mirror.gd")
const Traps := preload("res://scripts/world/traps.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const FloorMap := preload("res://scripts/ui/floor_map.gd")

const IDS := ["sunken", "library", "den", "glass", "warden", "clockwork"]
const WAYS := ["wall", "portal", "sealed", "mirror"]
const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
## The floors the in-play tests look on (the mirror and the Hall of Glass
## come from floor 4).
const PLAY_FLOORS := [4, 5, 7, 8, 9]
## What a thorough climb held BEFORE sealed wings and mirror rooms became
## pockets (git history: floors.gd PLAN "wings", mirror.gd ROOM and PRIZE,
## the pocket portal's third and the hidden walls' share): a sealed wing on
## every floor of rooms from floor 2 (two from floor 10), its vault worth a
## full vault's crystals; a mirror room on one floor in six from floor 4,
## its crystal half a vault's; a pocket on about one floor in two, its
## hoard the old vault's chests.
const BEFORE := {"wings": 1, "wings_more_from": 10, "mirror": 1.0 / 6.0, "mirror_from": 4, "mirror_crystal": 0.5, "pockets": 0.5, "small": 0.35}

var t
var main
var _weights := {}
var _doorways := {}


func run(smoke) -> void:
	t = smoke
	_weights = {}
	for id in IDS:
		_weights[id] = float(Pockets.SCENARIOS[id]["weight"])
	_doorways = Pockets.DOORWAYS.duplicate(true)
	Pockets.force = ""
	Mirror.climb_ok = true  # (as on any climb after the first: main.gd sets it as a floor is planned)
	_plans_everywhere()
	_doorway_floors()
	_hoard_value()
	_accounting()
	_words()
	await t._fresh_main()
	main = t.main
	main.dev.grant_test_bonds()
	main.player.iframes = 9999.0
	await _in_every_tower()
	await _solve_sunken()
	await _solve_library()
	await _solve_den()
	await _solve_glass()
	await _solve_warden()
	await _solve_clockwork()
	await _failsafe()
	await _portal_in_play()
	await _doorways_in_play()
	_restore()
	seed(Time.get_ticks_usec())
	await t._fresh_main()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _restore() -> void:
	for id in _weights:
		Pockets.SCENARIOS[id]["weight"] = _weights[id]
	for k in _doorways:
		Pockets.DOORWAYS[k] = _doorways[k].duplicate(true) if _doorways[k] is Dictionary else _doorways[k]
	Pockets.force = ""


## Only `id` is drawn from now on, and every floor of rooms has a pocket
## whose way in is `way`.
func _force(id: String, way := "portal") -> void:
	for k in IDS:
		Pockets.SCENARIOS[k]["weight"] = 1.0 if k == id else 0.0
	Pockets.force = ""
	Pockets.DOORWAYS["chance"] = 1.0
	for k in Pockets.DOORWAYS["ways"]:
		Pockets.DOORWAYS["ways"][k] = 1.0 if k == way else 0.0


## A planned floor's pocket, or {}.
func _of_plan(plan: Dictionary) -> Dictionary:
	return Pockets.of_plan(plan)


# --- planned ---------------------------------------------------------------------------------

## Every scenario, in every tower, on real floors of rooms: laid in a strip
## under the floor (inside the grown arena, clear of every room), three
## chambers, its arrival on open floor, and walked step by step (water a
## wall until its wheels are reached, bars until their chamber is, panes and
## levers until they're beside you) to every chamber and every chest.
func _plans_everywhere() -> void:
	print("pockets: all six scenarios in every tower, reachable and completable")
	var bad := {}
	var made := 0
	for tid in Towers.ORDER:
		for id in IDS:
			_force(id)
			var plan := {}
			for n in 16:
				seed(5100 + n * 11 + tid.length() * 3 + id.length())
				var fl: int = [4, 5, 7, 8, 9, 10, 2, 3][n % 8]
				var p: Dictionary = Floors.rooms_floor(fl, Towers.TOWERS[tid])
				if String(_of_plan(p).get("scenario", "")) == id:
					plan = p
					break
			if plan.is_empty():
				bad["a pocket planned (%s, %s)" % [tid, id]] = true
				continue
			made += 1
			var s: Dictionary = _of_plan(plan)
			if s["chambers"].size() != 3:
				bad["three chambers (%s)" % id] = true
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
			Pockets.lay_out(s, 5, false)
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
				bad["every gate opened by its own chamber (%s)" % id] = true
			if r["steps"].size() < 2:
				bad["(it takes steps: water, bars, panes and spikes' levers stop you first) %s" % id] = true
			if id == "glass" and s["chambers"][0]["cracked"].is_empty():
				bad["the first hall of glass has cracked panes"] = true
			if id == "clockwork" and not s["chambers"].all(func(ch): return not ch["spikes"].is_empty() and ch["levers"].size() == 1):
				bad["every clockwork hall has its spikes and one lever"] = true
			if id == "warden" and not s["chambers"].slice(0, 2).all(func(ch): return not ch["waves"].is_empty()):
				bad["the warden's halls have spots for its waves"] = true
			# Its tiles are rock on the plan's grid until it opens (reach.gd).
			var grid: Dictionary = Reach.plan_grid(plan)
			var pt: Vector2i = Pockets._tile_of(s["portal_in"])
			if grid["solid"][pt.y * grid["size"].x + pt.x] != 1:
				bad["(rock on the plan's grid until it opens)"] = true
	_restore()
	_check(made == 36 and bad.is_empty(), "all six scenarios in every tower: under the floor, three chambers, every chamber and chest reachable step by step (%d of 36)%s" % [made, "" if bad.is_empty() else ": FAILED " + str(bad.keys())])
	# The maps themselves: the joined edges are open, every row the same length.
	var maps_ok := true
	for id in IDS:
		var ch: Array = Pockets.SCENARIOS[id]["chambers"]
		maps_ok = maps_ok and ch.size() == 3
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
	_check(maps_ok and IDS.size() == Pockets.SCENARIOS.size() and Pockets.SCENARIOS.size() % 6 == 0, "six scenarios (by sixes), their chambers' maps: rows even, doorways open where chambers join")
	seed(Time.get_ticks_usec())


## The doorways: about one floor in two from floor 2 holds a pocket (never
## floor 1 or floor 6), its way in one of four by weight; the mirror from
## floor 4 and never on the first climb, always the Hall of Glass; a sealed
## door most often the Warden's Hall; and on planned floors, one pocket a
## floor, each doorway where it should be and reached on foot.
func _doorway_floors() -> void:
	print("pockets: the four doorways, their floors and frequency")
	seed(6200)
	var hits := 0
	var tries := 0
	var ways := {}
	for i in 4000:
		var fl := 2 + i % 10
		if fl == 6:
			continue
		tries += 1
		var way := Pockets.doorway_roll(fl, Floors.portals_on(fl), false)
		if way != "":
			hits += 1
			if fl >= int(Pockets.DOORWAYS["mirror_from"]):
				ways[way] = int(ways.get(way, 0)) + 1
	var rate := float(hits) / float(tries)
	var never := true
	for i in 400:
		never = never and Pockets.doorway_roll(1, Floors.portals_on(1)) == "" and Pockets.doorway_roll(6, Floors.portals_on(6)) == ""
	_check(absf(rate - float(Pockets.DOORWAYS["chance"])) < 0.04 and absf(float(Pockets.DOORWAYS["chance"]) - 0.5) < 0.01 and never,
		"a pocket on about one floor in two from floor 2 (%.2f), never floor 1 or floor 6" % rate)
	var total := 0.0
	var n_ways := 0
	for k in Pockets.DOORWAYS["ways"]:
		total += float(Pockets.DOORWAYS["ways"][k])
	for k in ways:
		n_ways += int(ways[k])
	var shares_ok := ways.size() == 4
	for k in WAYS:
		var want: float = float(Pockets.DOORWAYS["ways"][k]) / total
		shares_ok = shares_ok and absf(float(ways.get(k, 0)) / float(maxi(n_ways, 1)) - want) < 0.05
	_check(shares_ok, "four ways in, by their weights (%s)" % [ways])
	var no_mirror := true
	for i in 600:
		no_mirror = no_mirror and Pockets.doorway_roll(2 + i % 2, true, false) != "mirror" and Pockets.doorway_roll(8, true, true) != "mirror"
	_check(no_mirror, "never a mirror below floor %d or on the first climb" % int(Pockets.DOORWAYS["mirror_from"]))
	# Which scenario a doorway leads to.
	var warden := 0
	var glass_ok := true
	var first_ok := true
	for i in 3000:
		if Pockets.pick_scenario("sealed", false, 8) == "warden":
			warden += 1
		glass_ok = glass_ok and Pockets.pick_scenario("mirror", false, 8) == "glass"
		first_ok = first_ok and Pockets.pick_scenario("wall", true, 8) != "glass" and Pockets.pick_scenario("portal", false, 3) != "glass"
	var lean := float(Pockets.DOORWAYS["sealed_lean"])
	var want_w := lean + (1.0 - lean) / float(IDS.size())
	_check(absf(float(warden) / 3000.0 - want_w) < 0.06, "a sealed door leads to the Warden's Hall most often (%.2f, about %.2f)" % [float(warden) / 3000.0, want_w])
	_check(glass_ok and first_ok, "a mirror always to the Hall of Glass; never the Hall of Glass on the first climb or below floor %d" % int(Pockets.SCENARIOS["glass"]["from"]))
	# Planned floors.
	var floors := 0
	var pockets := 0
	var by_way := {}
	var bad := {}
	for tid in Towers.ORDER:
		for i in 18:
			seed(6300 + i * 17 + tid.length())
			var n: int = [2, 3, 4, 5, 7, 8, 9, 10, 11][i % 9]
			var plan: Dictionary = Floors.rooms_floor(n, Towers.TOWERS[tid])
			if not plan.has("room_info"):
				continue
			floors += 1
			if plan.has("wings"):
				bad["no sealed wings planned any more"] = true
			if plan.get("themes", []).has("mirror"):
				bad["no mirror rooms planned any more"] = true
			var pts: Array = plan.get("portals", [])
			var marked: Array = pts.filter(func(p): return p.get("pocket", false))
			if pts.size() > Floors.portal_count(n) or Floors.portal_count(n) % 3 != 0:
				bad["the floor's portals keep their count (3 or 6)"] = true
			var held: int = plan.get("secrets", []).filter(func(s): return s.has("chambers")).size() + (1 if plan.has("pocket_portal") else 0)
			if held > 1:
				bad["one pocket a floor at most"] = true
			if held == 0:
				if not marked.is_empty():
					bad["(no pocket: no pocket portal)"] = true
				continue
			pockets += 1
			var s: Dictionary = _of_plan(plan)
			var via := String(s.get("via", ""))
			by_way[via] = int(by_way.get(via, 0)) + 1
			var stair := -1
			for j in plan["room_info"].size():
				if String(plan["room_info"][j]["role"]) == "stair":
					stair = j
			match via:
				"wall", "sealed":
					if not plan.has("pocket_portal") and not marked.is_empty():
						bad["a door in the wall: no pocket portal too"] = true
					if s["corridor"].size != Vector2(Floors.CELL, Floors.CELL) or s["mouth"].size() != 1:
						bad["a door in the wall: its only carved tile is its spot"] = true
				"portal":
					if marked.size() != 1 or marked[0]["pos"] != s["portal_out"] or int(marked[0]["room"]) == 0 or int(marked[0]["room"]) == stair:
						bad["a pocket portal is one of the floor's, never the entrance's or the stair hall's"] = true
				"mirror":
					if not marked.is_empty() or pts.any(func(p): return p["pos"] == s["portal_out"]) or n < int(Pockets.DOORWAYS["mirror_from"]) or String(s["scenario"]) != "glass":
						bad["a mirror stands in a portal's place (from floor 4), leading to the Hall of Glass"] = true
					if int(s.get("room", 0)) == 0 or int(s.get("room", 0)) == stair:
						bad["a mirror never in the entrance or the stair hall"] = true
				_:
					bad["a doorway of the four (%s)" % via] = true
			if not Reach.plan_check(plan).get("doorways", []).is_empty():
				bad["every doorway reached on foot (%s)" % via] = true
	_check(bad.is_empty(), "planned floors: one pocket at most, its doorway where it should be and reached on foot, no wings or mirror rooms%s" % ("" if bad.is_empty() else ": FAILED " + str(bad.keys())))
	_check(by_way.size() == 4 and float(pockets) / float(floors) > 0.3 and float(pockets) / float(floors) < 0.7,
		"pockets stay a find, through every doorway (%d pockets over %d floors: %s)" % [pockets, floors, by_way])
	# Floor 1, the Proving and the summit have none.
	var t1: Dictionary = Towers.TOWERS[Towers.ORDER[0]]
	var summit: Dictionary = Floors.build(int(t1.get("summit", 12)), Floors.ARENA, Vector2(400, 400), t1)
	var first: Dictionary = Floors.build(1, Floors.ARENA, Vector2(400, 400), t1)
	_check(_of_plan(summit).is_empty() and _of_plan(first).is_empty() and not Floors.portals_on(int(Towers.PROVING["floor"])), "never on floor 1, the Proving's floor or the summit")
	seed(Time.get_ticks_usec())


## The hoard: the old vault's three chests (gear, treasure where the choice
## of crystals was, one treasure or a mimic where the smaller crystal was),
## the best two in the last chamber, no more, in every scenario.
func _hoard_value() -> void:
	print("pockets: the hoard, no richer than the old vault")
	var kinds: Array = Pockets.HOARD["best"] + Pockets.HOARD["lesser"] + Pockets.HOARD["extra"]
	kinds.sort()
	_check(kinds == ["gear", "small", "treasure"] and int(Treasure.FIND["hoard"]) <= 2 and int(Treasure.FIND["hoard_higher"]) <= 1 and float(Vaults.RULES["lead"]) <= 0.05,
		"three chests: gear a rarity up, treasure where the choice of crystals was (two, a row finer), one treasure where the small crystal was (%s)" % [kinds])
	var spread := true
	for id in IDS:
		var s := Pockets.plan(id, Floors.ARENA)
		Pockets.lay_out(s, 5, false)
		var last: int = s["chambers"].size() - 1
		spread = spread and s["chests"].size() == 3
		for c in s["chests"]:
			if c["kind"] in ["gear", "treasure"]:
				spread = spread and int(c["chamber"]) == last and c.has("locked") == (id != "library")
			else:
				spread = spread and int(c["chamber"]) < last
	_check(spread, "every scenario: the best two wait in the last chamber (held until its task is done), the lesser chest in a chamber on the way")


## A climb's rewards don't grow: a thorough climb's vault-sized prizes
## before (a sealed wing's vault on every floor of rooms, a mirror room now
## and then, a pocket on one floor in two) against now (only the pocket, as
## often as before, each its old hoard); the Hall of Glass's images leave no
## crystal of their own, the echo no core essence.
func _accounting() -> void:
	print("pockets: a climb's rewards, before and after")
	var hoard: float = 1.0 + float(BEFORE["small"])
	var before := 0.0
	var after := 0.0
	var gear_before := 0.0
	var gear_after := 0.0
	for f in range(2, 12):
		if not Floors.portals_on(f):
			continue
		var a: float = float(Wings.REWARD["crystal_base"]) + float(Wings.REWARD["crystal_per_floor"]) * f
		var wings: int = int(BEFORE["wings"]) * (2 if f >= int(BEFORE["wings_more_from"]) else 1)
		before += wings * a
		gear_before += wings * 1.0
		if f >= int(BEFORE["mirror_from"]):
			before += float(BEFORE["mirror"]) * float(BEFORE["mirror_crystal"]) * a
		before += float(BEFORE["pockets"]) * hoard * a
		gear_before += float(BEFORE["pockets"])
		# Now the hoard is treasure (crystals only once sold, and lost on a
		# fall): two a row finer, and one where the small crystal was.
		var worth: float = float(Treasure.FIND["hoard"]) * Treasure.expected_worth(f, int(Treasure.FIND["hoard_higher"])) \
			+ Treasure.expected_worth(f) * (1.0 - float(Vaults.RULES["mimic"]))
		after += float(Pockets.DOORWAYS["chance"]) * worth
		gear_after += float(Pockets.DOORWAYS["chance"])
	_check(after <= before * 0.5 and float(Pockets.DOORWAYS["chance"]) <= float(BEFORE["pockets"]),
		"a thorough climb's worth from set pieces: %d crystals before (wings, mirror rooms, pockets), %d now (the pockets' treasure, no more often than before)" % [int(before), int(after)])
	_check(gear_after <= gear_before * 0.5, "...and its gear prizes: about %.1f before, %.1f now" % [gear_before, gear_after])
	_check(float(Mirror.PRIZE["crystal"]) <= 0.5, "(a mirror image outside a pocket keeps its old prize: the arena and the dev tools)")


# --- in play ---------------------------------------------------------------------------------

## The pocket on this floor through `way`, or {}.
func _here_by(way: String) -> Dictionary:
	if way in ["wall", "sealed"]:
		for s in main.wings.secrets:
			if String(s.get("via", "")) == way and s.has("chambers"):
				return s
		return {}
	var pp: Dictionary = main.pockets.portal_pocket
	return pp if not pp.is_empty() and String(pp.get("via", "")) == way else {}


## A floor of the current tower with a pocket of scenario `id` through
## doorway `way`, opened and entered (unless not `enter`); the pocket's
## record or {}.
func _enter(id: String, enter := true, way := "portal") -> Dictionary:
	_force(id, way)
	var P = main.portals
	for n in 50:
		seed(8100 + n * 7 + id.length() + way.length())
		main._start_floor(PLAY_FLOORS[n % PLAY_FLOORS.size()])
		await t._frames(1)
		var s := _here_by(way)
		if s.is_empty() or String(s["scenario"]) != id:
			continue
		seed(Time.get_ticks_usec())
		main.floor_play.open_all_doors()
		main.banner = {}
		if not enter:
			return s  # (its monsters kept: a cleared floor wakes the portals)
		await t._clear_foes()
		main.banner = {}
		main.camp_choosing = false
		main.player.set_physics_process(true)
		if way in ["wall", "sealed"]:
			main.wings._open_secret(s, true)
		else:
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
## the portals wake, then open (bodies on its furniture, water, panes and
## bars, its light), and the room's drawing and fog know them.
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
			if id in ["den", "glass", "warden", "clockwork"] and not s["gates_live"].all(func(g): return g["body"] != null):
				bad["its bars are shut (%s)" % id] = true
			if id == "glass" and not s["panes_live"].all(func(q): return q["body"] != null):
				bad["its cracked panes block the way"] = true
			if id == "clockwork" and (s["spikes_live"].is_empty() or not s["spikes_live"].all(func(tr): return tr in main.traps)):
				bad["its spikes are the floor's traps"] = true
			if main.room_view.solid[arrive.y * main.grid_size.x + arrive.x] != 0:
				bad["the room's drawing shows it as floor (in the tower's stone)"] = true
			if not Pockets.reach(s)["ok"]:
				bad["reachable and completable (%s %s)" % [tid, id]] = true
	main.tower = "kraken"
	_check(made == 36 and bad.is_empty(), "all six scenarios in every tower in play: shut until the portals wake, then open, lit and dressed in the tower's stone (%d of 36)%s" % [made, "" if bad.is_empty() else ": FAILED " + str(bad.keys())])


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
	var best: Array = s["chests"].filter(func(c): return c["kind"] == "treasure")
	if not best.is_empty():
		var pack0: int = main.player.pack.filter(func(g): return Treasure.is_treasure(g)).size()
		var drops0: int = main.gear_drops.filter(func(d): return Treasure.is_treasure(d["rec"])).size()
		_stand(best[0]["pos"] + Vector2(0, 14))
		await t._frames(3)
		var found: int = main.player.pack.filter(func(g): return Treasure.is_treasure(g)).size() - pack0 + main.gear_drops.filter(func(d): return Treasure.is_treasure(d["rec"])).size() - drops0
		_check(best[0]["taken"] and not main.camp_choosing and found >= 1, "walk up to a chest on the drained floor and it opens: treasure (%d)" % found)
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


## The Hall of Glass, solved, entered through a tall mirror: the cracked
## panes broken (a blow, a burst, a shot), the bars lifting; your echo (half
## a mirror image's health, no spells, no core essence) in the second hall,
## its fall lifting the next bars; your reflection out of the great mirror
## in the last, its fall the path choice (mostly Unmaking) and the hoard,
## with no crystal of its own.
func _solve_glass() -> void:
	print("pockets: the Hall of Glass, solved")
	main.tower = "firebird"
	main.secrets.secret_on = true  # (great foes leave their core essence: off in tests unless asked for)
	var s := await _enter("glass", true, "mirror")
	var PK = main.pockets
	_check(not s.is_empty() and main.portals.in_pocket() and String(s.get("via", "")) == "mirror", "into the Hall of Glass through a tall mirror")
	if s.is_empty():
		return
	await t._clear_foes()
	var panes: Array = s["panes_live"].filter(func(q): return int(q["chamber"]) == 0)
	_check(panes.size() >= 3 and not s["gates_live"][0]["open"] and s["chests"].filter(func(c): return String(c.get("locked", "")) == "glass").size() == 2,
		"cracked panes in the first hall (%d), its bars shut, the hoard chained to the glass" % panes.size())
	main.audio.last_played.erase("glass_break")
	PK.strike(panes[0]["pos"] + Vector2(-30, 0), Vector2.RIGHT, 40.0, 60.0)
	_check(panes[0]["broken"] and panes[0]["body"] == null and main.audio.last_played.has("glass_break"), "a blow shatters a cracked pane (the sound of glass)")
	PK.blast(panes[1]["pos"] + Vector2(10, 0), 30.0)
	_check(panes[1]["broken"], "...a burst does too")
	_check(PK.shot(panes[2]["pos"]) and panes[2]["broken"], "...and a shot")
	for q in panes:
		PK.shatter(s, q)
	_check(s["gates_live"][0]["open"] and s["gates_live"][0]["body"] == null, "every cracked pane broken: the bars lift")
	var pend0: int = main.secrets.secret_pending.size()
	_stand(s["chambers"][1]["rect"].get_center() + Vector2(-60, 0))
	await t._frames(3)
	var e = s.get("echo")
	_check(e != null and is_instance_valid(e) and e.echo and e.spells.is_empty() and s["echo_state"] == "fighting", "stepping into the second hall, your echo steps out (no spells)")
	if e != null and is_instance_valid(e):
		e.set_physics_process(false)
		var full = Mirror.spawn(main, s["chambers"][1]["rect"].get_center())
		if full != null:
			_check(absf(e.max_hp - full.max_hp * float(Pockets.RULES["echo_hp"])) < 1.0, "...with half a mirror image's health (%d)" % int(e.max_hp))
			full.queue_free()
			main.turns.release_attack(full)
		t._slay(e)
	await t._frames(3)
	_check(s["gates_live"][1]["open"] and not main.camp_choosing and main.secrets.secret_pending.size() == pend0, "its fall lifts the bars, and it leaves no core essence")
	var tk: String = main.tower_data()["essence"]
	var crystals0: float = main.profile.crystal_total(tk)
	main.profile.path = ""
	_stand(s["chambers"][-1]["rect"].get_center() + Vector2(-80, 40))
	await t._frames(3)
	var r = s.get("reflection")
	_check(r != null and is_instance_valid(r) and not r.echo and r.spells.size() >= 1 and s["refl_state"] == "fighting" and String(main.banner.get("title", "")) == String(Pockets.TEXT["reflection"]).to_upper(),
		"in the last hall your reflection steps out of the great mirror, casting your marks' spells")
	_check(not s["exit_lit"] and not await _try_leave(s), "...and the way back stays dark while it stands")
	if r != null and is_instance_valid(r):
		r.set_physics_process(false)
		t._slay(r)
	await t._frames(3)
	var pend := {}
	for x in main.secrets.secret_pending:
		pend[x["kind"]] = float(pend.get(x["kind"], 0.0)) + float(x["amount"])
	_check(main.camp_choosing and main.camp.get("stage", "") == "path", "its fall opens the path choice (a great foe)")
	_check(pend.get("unmaking", 0.0) > pend.get("life", 0.0) and pend.get("life", 0.0) > 0.0, "...it leaves mostly Unmaking, some Life")
	_check(is_equal_approx(main.profile.crystal_total(tk), crystals0), "...and no crystal of its own: the hoard is its prize")
	if main.camp_choosing:
		main.camp["t"] = 5.0
		main.cards.choose_camp(1)
		main.cards.choose_camp(1)
	await t._frames(2)
	_check(s["exit_lit"] and s["why_lit"] == "reflection" and s["chests"].all(func(c): return not c.has("locked")), "the reflection beaten: the way back lights and the hoard is freed")
	await t._clear_foes()
	main.camp_choosing = false
	main.secrets.secret_on = false
	_check(await _try_end(s), "...and the portal home takes you out")


## Waits for the warden's waves to come (the rule told first).
func _warden_fight(s: Dictionary) -> void:
	await t._until(func(): return String(s["w_state"]) != "rule", 5.0)
	for e in main.pockets._alive(s["mobs"]):
		e.set_physics_process(false)


## Fells the warden's waves until the question ends or `stop` holds.
func _fell_waves(s: Dictionary, stop := Callable()) -> void:
	for i in 300:
		if String(s["w_state"]) in ["done", "between"] or (stop.is_valid() and stop.call()):
			return
		for e in main.pockets._alive(s["mobs"]):
			e.set_physics_process(false)
			e.stun = 1.0  # (a staggered rule wants them staggered)
			t._slay(e)
		await t._wait(0.1)


## The Warden's Hall, through a sealed door: the rule told as you arrive,
## waves of the tower's own in the first hall and the second, the bars
## lifting as each falls quiet; kept, the hoard opens; broken by a hit, the
## hoard's gear stays shut for good; broken by slowness, the champion comes
## and its fall opens the way with the last hall's chests shut for good; a
## staggered rule broken by an unstaggered kill; a wave that won't come to
## you giving way (never stranded).
func _solve_warden() -> void:
	print("pockets: the Warden's Hall, solved")
	main.tower = "manticore"
	var PK = main.pockets
	var p = main.player
	var s := await _enter("warden", true, "sealed")
	_check(not s.is_empty() and main.portals.in_pocket() and String(s.get("via", "")) == "sealed", "into the Warden's Hall through a sealed door")
	if s.is_empty():
		return
	_check(String(s["w_state"]) == "rule" and main.banner.get("lines", []).size() == 2 and String(main.banner["lines"][1]) == PK.rule_line(s) and PK.rule_line(s) != "",
		"the warden's rule is told as you arrive: %s" % PK.rule_line(s))
	s["condition"] = "untouched"
	s["fail"] = "lesser"
	await _warden_fight(s)
	var mobs: Array = PK._alive(s["mobs"])
	_check(String(s["w_state"]) == "fight" and not mobs.is_empty() and mobs.all(func(e): return s["chambers"][0]["rect"].grow(8.0).has_point(e.global_position) and e.aware),
		"then the first wave comes, in the first hall, awake (%d)" % mobs.size())
	_check(PK.challenge_live() and not PK.status().is_empty() and PK.status()["ok"] and String(PK.status()["title"]) == String(Pockets.CONDITIONS["untouched"]["name"]).to_upper(),
		"the HUD shows the rule, kept")
	_check(not s["exit_lit"] and not s["gates_live"][0]["open"], "the bars and the way back stay shut while it stands")
	await _fell_waves(s)
	_check(String(s["w_state"]) == "between" and s["gates_live"][0]["open"], "the first hall quiet: its bars lift")
	_stand(s["chambers"][1]["rect"].get_center() + Vector2(-90, 0))
	await t._frames(3)
	await t._until(func(): return not PK._alive(s["mobs"]).is_empty() and int(s["hall"]) == 1, 4.0)
	_check(int(s["hall"]) == 1 and PK._alive(s["mobs"]).all(func(e): return s["chambers"][1]["rect"].grow(8.0).has_point(e.global_position)), "stepping into the second hall, the rest of the waves come there")
	await _fell_waves(s)
	await t._frames(2)
	_check(String(s["answered"]) == "answered" and s["exit_lit"] and s["why_lit"] == "answered" and s["chests"].all(func(c): return not c.has("locked")),
		"every wave beaten keeping the rule: the question is answered, the way back lights and the whole hoard opens")
	_check(String(main.banner.get("title", "")) == String(Pockets.TEXT["answered_title"]) and not PK.challenge_live(), "...said in its banner, and the HUD's rule goes")
	await t._clear_foes()
	await _try_leave(s)
	# Broken by a hit: the lesser hoard.
	s = await _enter("warden", true, "sealed")
	if not s.is_empty():
		s["condition"] = "untouched"
		s["fail"] = "lesser"
		await _warden_fight(s)
		p.hits_taken += 1
		await t._frames(2)
		_check(s["broken"] and not PK.status()["ok"] and String(main.banner.get("title", "")) == String(Pockets.TEXT["broken_title"]), "taking a hit breaks a \"take no hit\" rule (the warden saw)")
		_check(not s["exit_lit"], "...but the way stays dark until the waves are beaten")
		await _fell_waves(s)
		_stand(s["chambers"][1]["rect"].get_center())
		await t._frames(3)
		await _fell_waves(s)
		await t._frames(2)
		var last: Array = s["chests"].filter(func(c): return int(c["chamber"]) == s["chambers"].size() - 1)
		_check(String(s["answered"]) == "lesser" and s["exit_lit"] and last.any(func(c): return c["kind"] == "gear" and String(c.get("locked", "")) == "dark") and last.any(func(c): return c["kind"] == "treasure" and not c.has("locked")),
			"then the way back lights with a lesser hoard: its gear stays shut for good, its treasure open")
		await t._clear_foes()
		await _try_leave(s)
	# Broken by slowness: the champion.
	s = await _enter("warden", true, "sealed")
	if not s.is_empty():
		s["condition"] = "swift"
		s["fail"] = "champion"
		await _warden_fight(s)
		s["clock"] = float(s["limit"]) + 1.0
		await t._frames(2)
		var champ = s.get("champ")
		_check(s["broken"] and String(s["w_state"]) == "champion" and champ != null and is_instance_valid(champ) and champ.champion, "breaking a \"be quick\" rule brings the tower's champion")
		_check(not s["exit_lit"], "...and the way stays dark while it stands")
		if champ != null and is_instance_valid(champ):
			champ.set_physics_process(false)
			var base: float = champ.TYPES[champ.kind]["hp"]
			_check(champ.max_hp > base * 3.0, "a champion is a tougher %s (%d health)" % [champ.kind, int(champ.max_hp)])
		for e in PK._alive(s["mobs"]):
			t._slay(e)
		if champ != null and is_instance_valid(champ):
			t._slay(champ)
		await t._frames(3)
		var last: Array = s["chests"].filter(func(c): return int(c["chamber"]) == s["chambers"].size() - 1)
		_check(String(s["answered"]) == "dark" and s["exit_lit"] and last.all(func(c): return String(c.get("locked", "")) == "dark") and s["gates_live"].all(func(g): return g["open"]),
			"its fall opens the bars and the way back; the last hall's chests stay shut for good")
		_check(s["chests"].filter(func(c): return int(c["chamber"]) < s["chambers"].size() - 1).all(func(c): return not c.has("locked")), "...the lesser chest on the way still yours")
		await t._clear_foes()
		await _try_leave(s)
	# A staggered rule: a foe felled unstaggered breaks it.
	s = await _enter("warden", true, "sealed")
	if not s.is_empty():
		s["condition"] = "staggered"
		s["fail"] = "lesser"
		await _warden_fight(s)
		var foe: Array = PK._alive(s["mobs"])
		if not foe.is_empty():
			foe[0].stun = 0.0
			t._slay(foe[0])
		await t._frames(2)
		_check(s["broken"], "a foe felled unstaggered breaks a \"staggered\" rule")
		# A wave that won't come to you: the bars give way.
		s["hall_t"] = float(Pockets.RULES["brood_failsafe"])
		await t._frames(3)
		_check(s["gates_live"][0]["open"] and String(s["w_state"]) == "between", "a wave that won't come to you: the bars give way after a while (never stranded)")
		await t._clear_foes()
		PK.light_exit(s, "test")
		await _try_leave(s)


## The Clockwork Gallery, solved: each hall's band of spike plates (the
## floor's own traps) fires on a beat that rolls across it, warned first,
## and always leaves a gap; a lever beyond each band (walked up to, struck,
## shot) stills its hall's spikes and lifts the bars; the last lights the
## way back and frees the hoard.
func _solve_clockwork() -> void:
	print("pockets: the Clockwork Gallery, solved")
	main.tower = "chimera"
	var s := await _enter("clockwork")
	var PK = main.pockets
	_check(not s.is_empty() and main.portals.in_pocket(), "into the Clockwork Gallery")
	if s.is_empty():
		return
	await t._clear_foes()
	var spikes: Array = s["spikes_live"]
	var by_hall := {}
	for tr in spikes:
		by_hall[int(tr["chamber"])] = int(by_hall.get(int(tr["chamber"]), 0)) + 1
	_check(by_hall.size() == 3 and spikes.all(func(tr): return tr in main.traps and String(tr["kind"]) == "spikes" and String(tr.get("trigger", "")) == "timed" and not tr["hidden"]),
		"every hall has its band of spike plates, the floor's own traps on a beat (%s)" % [by_hall])
	_check(Traps.hard_tiles(spikes).is_empty(), "...never a plate always firing: a gap always comes")
	# The beat rolls across a band: never every plate of it at once.
	var rolls := true
	for i in 3:
		var band: Array = spikes.filter(func(tr): return int(tr["chamber"]) == i)
		var cyc: float = Traps.val(band[0], "cycle")
		var tt := 0.0
		while tt < cyc * 2.0:
			rolls = rolls and not band.all(func(tr): return Traps.firing_at(tr, tt))
			tt += 0.05
	_check(rolls, "...the beat rolls across each band (never all of it at once)")
	var fired := false
	for k in 240:
		await t._frames(1)
		if spikes.any(func(tr): return String(tr["state"]) == "warn"):
			fired = true
			break
	_check(fired, "...each warned before it rises")
	_check(not s["gates_live"][0]["open"] and s["chests"].filter(func(c): return String(c.get("locked", "")) == "geared").size() == 2, "the bars and the hoard wait for the levers")
	# Walk up to the first lever.
	var lv: Array = s["levers_live"]
	lv.sort_custom(func(a, b): return int(a["chamber"]) < int(b["chamber"]))
	main.audio.last_played.erase("lever")
	_stand(lv[0]["pos"] + Vector2(-float(Pockets.RULES["lever_r"]) - main.player.radius - 4.0, 0))
	await t._frames(3)
	_check(lv[0]["pulled"] and main.audio.last_played.has("lever"), "walk up to the lever beyond the band and it's pulled")
	_check(spikes.filter(func(tr): return int(tr["chamber"]) == 0).all(func(tr): return tr.get("off", false)) and spikes.filter(func(tr): return int(tr["chamber"]) == 1).all(func(tr): return not tr.get("off", false)),
		"...its hall's spikes still (the next hall's keep their beat)")
	_check(s["gates_live"][0]["open"] and s["gates_live"][0]["body"] == null, "...and its bars lift")
	_check(String(PK.chips()[-1]["text"]).contains(Pockets.TEXT["bands"] % [1, 3]), "the lane counts the levers: %s" % PK.chips()[-1]["text"])
	# The second by a blow, the last by a shot.
	_stand(s["chambers"][1]["rect"].get_center())
	await t._frames(2)
	PK.strike(lv[1]["pos"] + Vector2(-34, 0), Vector2.RIGHT, 40.0, 60.0)
	_check(lv[1]["pulled"] and s["gates_live"][1]["open"], "a blow pulls a lever too")
	_check(not s["exit_lit"], "...the way back still dark")
	_check(PK.shot(lv[2]["pos"]) and lv[2]["pulled"], "...and a shot")
	await t._frames(2)
	_check(s["exit_lit"] and s["why_lit"] == "stilled" and s["end_lit"] and s["chests"].all(func(c): return not c.has("locked")), "the last lever: the way back and the portal home light, the hoard is freed")
	_check(spikes.all(func(tr): return tr.get("off", false)), "...and every band rests")
	_check(await _try_end(s), "...and the portal home takes you out")
	main._start_floor(main.floor_num)
	await t._frames(1)
	_check(not main.traps.any(func(tr): return tr.has("pocket") and not main.pockets.list.any(func(x): return String(x["id"]) == String(tr["pocket"]))), "a new floor leaves no spikes of an old pocket behind")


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
	# Every scenario's failsafe: the Hall of Glass, the Warden's Hall, the Clockwork Gallery.
	for id in ["glass", "warden", "clockwork"]:
		s = await _enter(id, true, "mirror" if id == "glass" else ("sealed" if id == "warden" else "portal"))
		if s.is_empty():
			_check(false, "a %s pocket for the failsafe" % id)
			continue
		await t._clear_foes()
		s["t_in"] = float(Pockets.RULES["failsafe"])
		await t._frames(3)
		_check(s["exit_lit"] and s["why_lit"] == "failsafe" and s["chests"].any(func(c): return c.has("locked")), "the %s's failsafe: the way back lights, its hoard stays shut" % Pockets.SCENARIOS[id]["name"])
		await t._clear_foes()
		_check(await _try_leave(s), "...and takes you out")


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


## The doors in the wall and the mirror in play: a hidden wall knocks hollow
## and a finishing blow breaks it; a sealed door shows itself (gold light,
## the Entity's word), opens to a lean (quicker than a hidden wall) or any
## blow, onto a portal into its pocket; a tall mirror stands open from the
## start (no waking), the Entity naming it at first sight, its marker and
## help on the floor map; each leads in, and back out once lit.
func _doorways_in_play() -> void:
	print("pockets: every doorway leads in and back out")
	var W = main.wings
	var P = main.portals
	var p = main.player
	main.tower = "gryphon"
	# A hidden wall.
	var s := await _enter("sunken", false, "wall")
	_check(not s.is_empty() and String(s["via"]) == "wall" and s in W.hidden_walls(), "a floor whose pocket is behind a hidden wall")
	if not s.is_empty():
		await t._clear_foes()
		var mc: Vector2 = W._tile_center(s["mouth"][0])
		var into: Vector2 = s["into"]
		_check(main.is_solid(mc) and main.is_solid(s["portal_in"]), "rock to sight and paths until it opens")
		var k0: int = W.knocks
		W.strike(mc - into * 30.0, into, 40.0, 60.0, false)
		_check(W.knocks == k0 + 1 and not s["open"], "a plain blow knocks hollow")
		W.strike(mc - into * 30.0, into, 40.0, 60.0, true)
		_check(s["open"] and not main.is_solid(mc) and not main.is_solid(s["portal_in"]) and String(main.banner.get("title", "")) == String(Wings.TEXT["secret_title"]), "a finishing blow breaks it open: a portal in the wall, the pocket beyond")
		P.armed = true
		_stand(s["portal_out"])
		await t._frames(3)
		_check(P.in_pocket() and is_same(P.pocket, s), "...and it leads in")
		main.pockets.light_exit(s, "test")
		await t._clear_foes()
		_check(await _try_leave(s) and p.global_position.distance_to(s["portal_out"]) < 70.0, "...and back out once lit")
	# A sealed door.
	s = await _enter("warden", false, "sealed")
	_check(not s.is_empty() and String(s["via"]) == "sealed" and not (s in W.hidden_walls()), "a floor whose pocket is behind a sealed door (no secret: not a hidden wall)")
	if not s.is_empty():
		await t._clear_foes()
		var mc: Vector2 = W._tile_center(s["mouth"][0])
		var into: Vector2 = s["into"]
		_check(main.is_solid(mc) and s.has("light") and main.lighting.lights.has(s["light"]) and not W.keen_outlined(s), "shut, a gold light at its foot, needing no outline")
		Engine.set_meta("sixfold_tips", true)
		main.GuideScript.forget()
		_stand(mc - into * 60.0)
		await t._frames(4)
		main.camera.reset_smoothing()
		await t._frames(2)
		W._hint_seen()
		_check(main.GuideScript.queue.any(func(q): return q.get("id", "") == "sealed_door") or main.GuideScript.told("sealed_door"), "seen, the Entity says what a sealed door is")
		main.GuideScript.queue.clear()
		Engine.remove_meta("sixfold_tips")
		main.GuideScript.forget()
		var key := "move_down" if into == Vector2.DOWN else ("move_up" if into == Vector2.UP else ("move_right" if into == Vector2.RIGHT else "move_left"))
		_stand(mc - into * 34.0)
		await t._frames(2)
		Input.action_press(key)
		await t._wait(0.1)
		var early: bool = s["open"]
		await t._until(func(): return s["open"], float(Wings.SECRET["sealed_lean"]) + 1.0)
		Input.action_release(key)  # (let go as it opens: pressing on would walk into its portal)
		p.velocity = Vector2.ZERO
		await t._frames(1)
		_check(not early and s["open"] and float(Wings.SECRET["sealed_lean"]) < float(Wings.SECRET["lean"]), "leaning on it a moment grinds it open (quicker than a hidden wall)")
		_check(String(main.banner.get("title", "")) == String(Wings.TEXT["sealed_title"]) and not s.has("light") and not main.is_solid(mc), "...said in its own banner, its glow gone, a portal where it stood")
		P.armed = true
		_stand(s["portal_out"])
		await t._frames(3)
		_check(P.in_pocket() and is_same(P.pocket, s), "...and it leads in")
		await t._wait(0.2)
		main.pockets._warden_end(s, "answered")
		await t._clear_foes()
		_check(await _try_leave(s), "...and back out once its question ends")
	s = await _enter("library", false, "sealed")
	if not s.is_empty():
		var mc: Vector2 = W._tile_center(s["mouth"][0])
		W.strike(mc - Vector2(s["into"]) * 30.0, s["into"], 40.0, 60.0, false)
		_check(s["open"], "a sealed door opens to any blow (and may lead to any scenario: %s)" % s["scenario"])
	# A tall mirror.
	main.tower = "wyvern"
	s = await _enter("glass", false, "mirror")
	_check(not s.is_empty() and String(s["via"]) == "mirror" and not P.awake, "a floor with a tall mirror (its portals asleep)")
	if not s.is_empty():
		_check(s["open"] and not P.list.any(func(q): return q["pos"] == s["portal_out"]), "the mirror stands open from the start, in a portal's place")
		Engine.set_meta("sixfold_tips", true)
		main.GuideScript.forget()
		s["told"] = false
		_stand(s["portal_out"] + Vector2(0, 110))
		await t._frames(6)
		main.camera.reset_smoothing()
		await t._until(func(): return s.get("told", false), 2.0)
		_check(s.get("told", false) and (main.GuideScript.queue.any(func(q): return q.get("id", "") == "mirror_door") or main.GuideScript.told("mirror_door")), "seen, the Entity says where it leads")
		main.GuideScript.queue.clear()
		Engine.remove_meta("sixfold_tips")
		main.GuideScript.forget()
		P.wake("dev")
		await t._frames(1)
		P.open_map(0)
		await t._frames(2)
		var m = P.map
		if m != null:
			m.hover = "mirror"
			_check(m._mirror_pos() == s["portal_out"] and m.help_text() == FloorMap.TEXT["help_mirror"], "on the floor map: its silver marker and its own help")
			P.close_map()
			await t._frames(2)
		await t._clear_foes()
		P.armed = true
		_stand(s["portal_out"] + Vector2(0, 90))
		await t._frames(2)
		P.armed = true
		_stand(s["portal_out"])
		await t._frames(3)
		_check(P.in_pocket() and is_same(P.pocket, s) and String(s["scenario"]) == "glass", "stepping into the glass leads into the Hall of Glass")
		main.pockets.light_exit(s, "test")
		await t._clear_foes()
		_check(await _try_leave(s), "...and back out once lit")
	main.tower = "kraken"


# --- the Entity's words ----------------------------------------------------------------------

func _words() -> void:
	print("pockets: the Entity explains them")
	var ids := ["pocket", "pocket_vault", "vault_guard", "pocket_sunken", "pocket_library", "pocket_den", "pocket_glass", "pocket_glass_echo", "pocket_warden", "pocket_warden_rule", "pocket_clockwork",
		"pocket_locked", "pocket_lit", "pocket_portal", "sealed_door", "mirror_door", "wing_watch", "mirror"]
	var ok := true
	var short := []
	for id in ids:
		var tp: Dictionary = Entity.TIPS.get(id, {})
		var good: bool = String(tp.get("tip", "")).length() > 20 and String(tp.get("tip", "")).length() <= 170 and String(tp.get("more", "")).length() >= 60
		if not good:
			short.append(id)
		ok = ok and good
	_check(ok, "a first-time word (short) and a fuller answer for each new thing%s" % ("" if ok else ": " + str(short)))
	var entity_ok := true
	for id in IDS:
		var sc: Dictionary = Pockets.SCENARIOS[id]
		entity_ok = entity_ok and String(sc["entity"]).length() > 10 and String(sc["entity"]).length() <= 110 and String(sc["goal"]) != "" and String(sc["name"]) != ""
	_check(entity_ok, "each scenario: one line from the Entity as you enter, a name and a goal")
	_check(Talk.DIALOGUE.has("how_pockets") and "how_pockets" in Talk.DIALOGUE["how"]["choices"] and "how_pockets" in Talk.DIALOGUE["how_portals"]["choices"],
		"\"How does it work?\" asks about pocket dimensions")
	var how := " ".join(Talk.DIALOGUE["how_pockets"]["lines"]).to_lower()
	var named := true
	for id in IDS:
		named = named and how.contains(String(Pockets.SCENARIOS[id]["name"]).to_lower().trim_prefix("the "))
	_check(named and how.contains("hidden wall") and how.contains("sealed door") and how.contains("pocket portal") and how.contains("mirror"), "...and its answer names all six scenarios and the four ways in")
	_check(" ".join(Talk.DIALOGUE["how_secret"]["lines"]).to_lower().contains("sealed door"), "...and the secrets' answer the sealed doors")
	_check(FloorMap.TEXT.has("help_pocket") and FloorMap.TEXT.has("help_pocket_asleep") and FloorMap.TEXT.has("help_mirror") and Portals.TEXT.has("pocket_asleep_line"), "the floor map's hover help (the pocket portal, the mirror) and the portal's own line say a pocket holds you")
	_check(not Entity.ROOM_TIPS.has("mirror") and not Entity.TIPS.has("wing"), "(no mirror room or sealed wing to explain any more)")
	# None of the forbidden words.
	var texts: Array = []
	for k in Pockets.TEXT:
		texts.append(String(Pockets.TEXT[k]))
	for k in Wings.TEXT:
		texts.append(String(Wings.TEXT[k]))
	for k in Pockets.CONDITIONS:
		var c: Dictionary = Pockets.CONDITIONS[k]
		texts.append_array([String(c["name"]), String(c["rule"]), String(c["broken"])])
	for id in IDS:
		var sc: Dictionary = Pockets.SCENARIOS[id]
		texts.append_array([String(sc["name"]), String(sc["entity"]), String(sc["goal"])])
		for ch in sc["chambers"]:
			texts.append(String(ch["name"]))
	for id in ids:
		texts.append(String(Entity.TIPS[id].get("tip", "")) + " " + String(Entity.TIPS[id].get("more", "")) + " " + String(Entity.TIPS[id].get("name", "")))
	for d in ["how_pockets", "how_portals", "how_secret"]:
		for l in Talk.DIALOGUE[d]["lines"]:
			texts.append(String(l))
		texts.append(String(Talk.DIALOGUE[d]["ask"]))
	for k in ["help_pocket", "help_pocket_asleep", "help_mirror"]:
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
