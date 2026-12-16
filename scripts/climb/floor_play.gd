extends RefCounted
## A floor in play (main.floor_play): the stair opening once most of the
## floor is down, the gong when it's clear, walking onto the stair, caches
## and a lost cache; rooms entered (their names, an ambush) and healing
## springs; the floor's task done (lift_ward); falling into a chasm; and the
## safety net that opens a lock nobody can reach (check_stuck).

const Floors := preload("res://scripts/world/floors.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Gear := preload("res://scripts/items/gear.gd")
const AnimScript := preload("res://scripts/draw/anim.gd")
const DoorsScript := preload("res://scripts/world/doors.gd")
const Themes := preload("res://scripts/world/themes.gd")
const GuideScript := preload("res://scripts/story/guide.gd")
const Lost := preload("res://scripts/climb/lost.gd")
const Treasure := preload("res://scripts/items/treasure.gd")
const MakersScript := preload("res://scripts/story/makers.gd")
const Reach := preload("res://scripts/world/reach.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")
const WildTowersScript := preload("res://scripts/climb/wild_towers.gd")  # (a beaten guardian's tower runs wild)

var main  # the game's root (main.gd)

## The safety net: a climber is never shut away from the stair for good.
## Every few seconds (only while a door is locked), reach.gd walks the floor
## from where the climber stands; if the stair (or what lifts its ward)
## can't be reached and a locked door in reach is in the way whose key,
## lever or carrier can't be reached either, that lock gives way. The floor
## planner never makes such a floor (tests/parts/reachability.gd), so this
## is only for what nobody foresaw. Returns the lock ids it opened.
const STUCK_EVERY := 2.0
var stuck_t := STUCK_EVERY


func _init(m) -> void:
	main = m


## A frame of the floor in play (main._process): the stair opens once most
## of the floor is down, clearing it all rings the gong, the stuck check,
## the stair and the caches reached.
func update(delta: float) -> void:
	# The stair opens once most of the floor is down; clearing it all rings the gong.
	var alive: int = main.enemies().size()
	# (On floors with a puzzle, only solving it opens the stair: see lift_ward.)
	if not main.ward and not main.stair_open and not main.climbing and float(main.floor_total - alive) >= ceilf(main.STAIR_OPENS_AT * main.floor_total):
		main.stair_open = true
		main.room_view.stair_open = true
		main.tip("stair")
		if alive > 0:
			main.sfx("chime", 0.7, -2.0, 0.0)
	if not main.cleared and not main.climbing and alive == 0:
		main.cleared = true
		main.sfx("clear", 1.0, 0.0, 0.0)
	stuck_t -= delta
	if stuck_t <= 0.0:
		stuck_t = STUCK_EVERY
		check_stuck()
	if main.stair_open and not main.climbing and not main.player.dead and main.player.global_position.distance_to(main.stair_pos) < main.STAIR_REACH + main.player.radius \
			and main.climb_shape.lets_climb():  # (a horde after a slip: the stair waits for it, climb_shape.gd)
		main.stairs.climb()
	if not main.cache.is_empty() and not main.cache["taken"] and not main.climbing and not main.player.dead \
			and main.player.global_position.distance_to(main.cache["pos"]) < float(Floors.CACHE["reach"]) + main.player.radius:
		_open_cache()
	if not main.lost_cache.is_empty() and not main.lost_cache["taken"] and not main.climbing and not main.player.dead \
			and main.player.global_position.distance_to(main.lost_cache["pos"]) < Lost.REACH + main.player.radius:
		_open_lost_cache()


## The room the climber stands in, worked out when they reach a new tile.
## The first time they walk into a themed room, its name and rule show.
func check_rooms() -> void:
	if main.room_info.is_empty() or main.player == null:
		return
	var t: Vector2i = main._tile_of(main.player.global_position)
	if t != main.room_tile:
		main.room_tile = t
		main.room_at = -1
		for i in main.room_info.size():
			if main.room_info[i]["rect"].has_point(main.player.global_position):
				main.room_at = i
				break
		if main.room_at >= 0 and not main.room_entered.has(main.room_at):
			main.room_entered[main.room_at] = true
			_enter_room(main.room_at)
	# A name that waited for another banner to clear shows once it has, if
	# the climber is still in that room.
	if main.room_pending >= 0 and main.banner.is_empty():
		if main.room_pending == main.room_at:
			_room_banner(main.room_pending)
		main.room_pending = -1


func _enter_room(i: int) -> void:
	var id: String = main.room_themes[i]
	var th: Dictionary = Themes.get_theme(id)
	main.tip(GuideScript.Entity.ROOM_TIPS.get(th["feature"], ""))
	var pk = main.puzzle.get("kind") if main.puzzle != null else null
	if main.room_info[i].get("role", "") == "gallery" and pk is String and pk != "":
		main.tip("puzzle_" + pk)  # (a kind with no tip of its own gets the general one)
	if th["feature"] == "ambush":
		_ambush(i)
	main.door_view.room_entered(i)  # (a lock-in room shuts once you're well inside)
	if th["sub"] == "" or id == "quiet":
		return  # (the arrival hall and quiet halls say nothing)
	if main.banner.is_empty() or main.banner.get("room", false):
		_room_banner(i)
	else:
		main.room_pending = i


func _room_banner(i: int) -> void:
	var th: Dictionary = Themes.get_theme(main.room_themes[i])
	main.tip("rooms")
	main.banner = {"title": String(th["name"]).to_upper(), "lines": [th["sub"]], "t": 2.8, "room": true, "inscribed": true}
	main.note_event("room", String(main.notices.TEXT["room"]) % th["name"])
	main.remark("theme:" + String(main.room_themes[i]))
	main.sfx("glint" if th["kind"] == "bad" else "chime", 0.6 if th["kind"] == "bad" else 1.1, -12.0, 0.0)  # (a bad room glints like a blow coming; a good one chimes)


## A restless crypt: its dead rise as you walk in.
func _ambush(i: int) -> void:
	var spots: Array = main.room_info[i].get("ambush", [])
	var n := mini(spots.size(), 2 if main.floor_num < 6 else 3)
	for k in n:
		var kind := Floors._pick(main.floor_num, 3.0, 99, main.tower_data().get("weights", {}))
		if kind == "":
			kind = "slime"
		var e = main.spawn_enemy(kind, spots[k])
		e.wake()
		main.floor_total += 1
		main.fx_burst(spots[k], Vector2.UP, Color(0.6, 0.5, 0.85), 14, 140.0)
		main.fx_ring(spots[k], Color(0.6, 0.5, 0.85), 50.0, 0.4, 3.0)
	if n > 0:
		main.shake(6.0)
		main.sfx("stone_thud", 0.8, -4.0, 0.0)


## Standing in a healing spring heals you until it runs dry.
func update_springs(delta: float) -> void:
	if main.springs.is_empty() or main.player == null or main.player.dead:
		return
	for sp in main.springs:
		if sp["left"] <= 0.0 or main.player.global_position.distance_to(sp["pos"]) > sp["r"]:
			continue
		# (Life's flow heals you more from the same water.)
		var heal := minf(minf(float(Floors.SPRING["rate"]) * delta, sp["left"]) * main.player.heal_mult(), main.player.max_health() - main.player.hp)
		# (it gives back lost max stamina too: fatigue)
		var cost := float(Floors.SPRING["fatigue_cost"])
		var breath := minf(minf(float(Floors.SPRING["fatigue_rate"]) * delta, main.player.fatigue), maxf(0.0, sp["left"] - maxf(heal, 0.0)) / maxf(cost, 0.001))
		if heal <= 0.0 and breath <= 0.0:
			continue
		if breath > 0.0:
			main.player.fatigue = maxf(0.0, main.player.fatigue - breath)
			sp["left"] -= breath * cost
		heal = maxf(heal, 0.0)
		main.player.hp += heal
		sp["left"] -= heal / main.player.heal_mult()
		if sp["left"] <= 0.01:
			sp["left"] = 0.0
			main.room_view.refresh_features()
			main.fx_text(sp["pos"] + Vector2(0, -40), "The spring runs dry", Color(0.6, 0.85, 0.8))
		elif randf() < 4.0 * delta:
			main.fx_burst(main.player.global_position, Vector2.UP, Color(0.5, 0.95, 0.85), 2, 60.0)


## Opens every door on the floor (the dev tool, and tests).
func open_all_doors() -> void:
	main.door_view.open_all()
	if main.tower_floor != null:
		main.tower_floor.open_gates()  # (a tower's own locks: the Kraken's held water, the Gryphon's gap)


## Walking onto a good room's essence cache: a burst of the tower's essence.
func _open_cache() -> void:
	main.cache["taken"] = true
	var pos: Vector2 = main.cache["pos"]
	var amount: float = float(main.cache["amount"]) * WildTowersScript.reward(main, "cache")  # (a wild tower's cache holds a little more)
	main.intake.gather_essence(main.cache["kind"], amount, pos, "cache")
	var col: Color = Essence.color(main.cache["kind"])
	main.notices.feed("%s: +%d essence" % [Floors.CACHE["name"], int(amount)], col, "essence")  # (the log has it with the essence)
	if main.cache.has("gear"):
		main.loot.drop_gear(pos, main.cache["gear"], true)
		main.notices.feed(Gear.TEXT["cache"] % Gear.display(main.cache["gear"]), Gear.color(main.cache["gear"]), "gear")
	if randf() < float(Treasure.FIND["cache"]):
		main.loot.find_treasure(pos + Vector2(22, 12))  # (now and then a treasure too: treasure.gd FIND)
	main.fx_ring(pos, col, 70.0, 0.5, 4.0)
	main.fx_burst(pos, Vector2.ZERO, col, 18, 220.0)
	main.light_flash(pos, col, 1.8, 1.8, 0.4)
	AnimScript.chest(main, pos, col)  # (it pops open)
	main.sfx("chime", 1.3, -2.0, 0.0)


## Walking onto a lost cache: your lost pieces come back, into your pack
## while there's room, else at your feet; they're no longer lost.
func _open_lost_cache() -> void:
	main.lost_cache["taken"] = true
	var pos: Vector2 = main.lost_cache["pos"]
	var names: Array = []
	var left: Array = []
	for e in main.lost_cache["entries"]:
		var r := Gear.rec(e["rec"])
		if r.is_empty():
			continue
		names.append(Gear.display(r))
		if main.player.pack_room():
			main.player.pack.append(r)
		else:
			main.loot.drop_gear(pos, r)
			left.append(Gear.display(r))
	Lost.forget(main.profile, main.lost_cache["entries"])
	main.profile.save()
	main.tip("lost_cache")
	main.note_event("gear", Lost.TEXT["found"] % ", ".join(names), Lost.LIGHT_COLOR)
	if not left.is_empty():
		main.notices.feed(Lost.TEXT["at_feet"] % ", ".join(left), Color(0.85, 0.82, 0.9), "gear")
	main.fx_ring(pos, Lost.LIGHT_COLOR, 60.0, 0.5, 3.0)
	main.light_flash(pos, Lost.LIGHT_COLOR, 1.4, 1.2, 0.4)
	main.sfx("treasure", 0.9, -4.0, 0.0)


func fall_through() -> void:
	if main.climbing or main.player.dead:
		return
	if main.arena != null and main.arena.on and main.arena.catch_fall():
		return  # (the first tournament's pits: back on the lip, a little hurt: training_floor.gd)
	main.climbing = true
	main.player.set_physics_process(false)
	main.player.iframes = maxf(main.player.iframes, 2.0)
	var to := maxi(1, main.floor_num - 1)
	main.profile.note("falls")
	main.tip("chasm_fall")
	main.fx_text(main.player.global_position + Vector2(0, -40), "Falling!", Color(0.85, 0.7, 0.6))
	main.sfx("roll", 0.5, -2.0, 0.0)
	main.shake(5.0)
	var tw: Tween = main.create_tween()
	tw.tween_property(main, "fade", 1.0, 0.4)
	tw.tween_callback(_land_below.bind(to))
	tw.tween_interval(0.2)
	tw.tween_property(main, "fade", 0.0, 0.5)
	tw.tween_callback(func(): main.climbing = false)


func _land_below(to: int) -> void:
	if not main.painter_try.is_empty():
		to = main.floor_num  # (trying a room: back into it)
	main.builder.start_floor(to)
	main.banner = {"title": main.FALL_TEXT["title"], "lines": [main.FALL_TEXT["line"] % to], "t": 3.0}
	main.note_event("fall", String(main.notices.TEXT["fall"]) % to)
	main.player.set_physics_process(true)
	main.sfx("hurt", 0.7, -6.0, 0.0)


func check_stuck() -> Array:
	if not main.layout_on or main.climbing or main.in_camp or main.player == null or main.player.dead or main.door_view == null or main.door_view.locked_count() == 0 or main.practice_or_arena():
		return []  # (the first tournament's rooms open their own doors: training_floor.gd)
	if main.portals != null and main.portals.in_pocket():
		return []  # (in a pocket dimension: the floor is out of reach on foot, and that's as it should be)
	var c := Reach.live_check(main)
	if not c["checked"] or c["stair"] or c["blocked"].is_empty():
		return []
	var opened: Array = c["blocked"].duplicate()
	for lid in opened:
		for d in main.door_view.list:
			if String(d["lock"]) != "" and int(d["lock_id"]) == int(lid):
				main.fx_burst(d["rect"].get_center(), d["out"], DoorsScript.KEY_GOLD, 14, 120.0)
		main.door_view.unlock(int(lid))
	var LT: Dictionary = main.door_view.LOCK_TEXT
	main.banner = {"title": LT["relent_title"], "lines": [LT["relent"]], "t": 3.0}
	main.sfx("stone_thud", 1.0, -4.0, 0.0)
	main.shake(3.0)
	return opened


## The floor's task is done (objective.gd; a puzzle kind through puzzle.gd):
## the ward lifts and the stair opens, with gold light, essence and the
## reliquary beside it.
func lift_ward() -> void:
	main.ward = false
	main.stair_open = true
	main.room_view.stair_open = true
	var was_puzzle: bool = main.objective == null or main.objective.kind == "" or main.objective.spec.get("puzzle", false)
	if was_puzzle:
		main.profile.note("puzzles")
		MakersScript.feed(main, "puzzle")
	else:
		main.profile.note("tasks")
		MakersScript.feed(main, "objective")
	main.tip("stair")
	main.banner = {"title": Objectives.TEXT["done_title"], "lines": [Objectives.TEXT["done"]], "t": 2.8}
	if not was_puzzle:  # (a puzzle says so itself: puzzle.gd solve)
		main.note_event("task_done", String(main.notices.TEXT["task_done"]) % String(main.objective.spec.get("name", "")))
	if main.objective != null and main.objective.kind != "":
		main.objective.done = true
		main.objective.reward()
	if main.portals != null:
		main.portals.wake("puzzle" if was_puzzle else "task")  # (a challenge done: the floor's portals wake)
	if main.door_view.unlock_puzzle():  # (warded doors open with it)
		main.banner["lines"].append(main.door_view.LOCK_TEXT["puzzle_line"])
	main.sfx("clear", 0.9, -2.0, 0.0)
	main.shake(5.0)
	main.fx_ring(main.stair_pos, Color(1.0, 0.84, 0.45), 80.0, 0.6, 4.0)
	AnimScript.ward_lift(main)  # (the stair bursts open in gold)


## A scenario's grade, noticed by the beast (scenarios.gd).
func note_noticed(kind: String, grade: String) -> void:
	main.noticed.append({"floor": main.floor_num, "kind": kind, "grade": grade, "tower": main.tower})
