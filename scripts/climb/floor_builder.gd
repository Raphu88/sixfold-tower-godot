extends RefCounted
## Laying out a floor (main.builder): the last floor cleared away, the plan
## made (floors.gd; a camp's, the Proving's, the practice room's, the
## arena's or a painter's room's instead), then the walls, rooms, doors,
## caches, traps, pillars, pools, chasms, the floor's own systems and its
## monsters set up from it. main._start_floor(n) is the way in.

const EnemyScript := preload("res://scripts/combat/enemy.gd")
const Floors := preload("res://scripts/world/floors.gd")
const SpellFxScript := preload("res://scripts/draw/spell_fx.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Items := preload("res://scripts/items/items.gd")
const TowerNeeds := preload("res://scripts/items/tower_needs.gd")  # (what each tower asks of your belt)
const CampfireScript := preload("res://scripts/world/campfire.gd")
const Traps := preload("res://scripts/world/traps.gd")
const ParticlesScript := preload("res://scripts/draw/particles.gd")
const AnimScript := preload("res://scripts/draw/anim.gd")
const Themes := preload("res://scripts/world/themes.gd")
const Lost := preload("res://scripts/climb/lost.gd")
const Charms := preload("res://scripts/items/charms.gd")
const MirrorScript := preload("res://scripts/combat/mirror.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")
const PocketsScript := preload("res://scripts/world/pockets.gd")
const InscriptionsScript := preload("res://scripts/world/inscriptions.gd")
const ClimbShapeScript := preload("res://scripts/climb/climb_shape.gd")
const FirstHallScript := preload("res://scripts/world/first_hall.gd")  # (floor 1's hall)
const RivalsScript := preload("res://scripts/climb/rivals.gd")
const ClimbMemory := preload("res://scripts/climb/climb_memory.gd")  # (what the last climbs held: unseen things come up more)
const WildTowersScript := preload("res://scripts/climb/wild_towers.gd")  # (a beaten guardian's tower runs wild)

var main  # the game's root (main.gd)


func _init(m) -> void:
	main = m


func start_floor(n: int) -> void:
	main.floor_num = n
	Floors.wild_tough = WildTowersScript.tough(main)  # (a wild tower's monsters are empowered: wild_towers.gd)
	main.notices.new_floor()
	main.cleared = false
	main.stair_open = false
	main.room_view.stair_open = false
	# Clear out the last floor: monsters, arrows, pillars.
	for e in main.get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
		e.remove_from_group("enemies")
	main.foes_changed()
	for a in main.get_tree().get_nodes_in_group("allies"):  # calls end on every new floor
		a.queue_free()
		a.remove_from_group("allies")
	for c in main.get_children():
		if "reflected" in c:
			c.queue_free()
	main.turns.attackers.clear()
	main.rod = {}
	SpellFxScript.clear(main)  # (orbs, fields and timed casts from the library's spells)
	ParticlesScript.clear(main)  # (sparks, embers and the little lights of spells)
	main.beat_until = 0
	AnimScript.start_ambient(main)  # (the tower's own drips, wind, ash, sand, embers or leaves)
	main.walls.clear()
	main.cyclones.clear()
	main.waves.clear()
	main.maelstroms.clear()
	main.rains.clear()
	main.flames.clear()
	main.meteors.clear()
	main.graft_drops.clear()
	main.runes.clear()
	main.wards.clear()
	main.sigils.clear()
	for w in main.stone_walls:
		if is_instance_valid(w["body"]):
			w["body"].queue_free()
	main.stone_walls.clear()
	main.rubble.clear()
	main.pits.clear()
	main.clouds.clear()
	main.smokes.clear()
	main.decoys.clear()
	main.ashfall_t = 0.0
	if main.player != null:
		main.player.rune_gear = main.player.camp_rune  # runes on gear last one floor (a camp's, the rest of the climb)
		main.player.ember_used = false  # Last Ember: once per floor
		main.player.ember_t = 0.0  # (and a Last Ember never follows you up the stair)
	main.track_t = 0.0
	for b in main.pillar_bodies:
		main.grid.drop_body(b)
	main.pillar_bodies.clear()
	main.item_drops.clear()
	main.gear_drops.clear()
	main.gear_here = {}
	main.flasks.clear()
	main.loot.flare_t = 0.0
	if main.loot.flare_light >= 0 and main.lighting != null:
		main.lighting.remove_light(main.loot.flare_light)
	main.loot.flare_light = -1
	if not main.in_camp:
		if main.camp_choosing and main.player != null:
			main.player.set_physics_process(true)  # (cards left open by a vault or the reliquary: the new floor closes them)
			if main.wings != null:
				main.wings.unfreeze()
		main.camp_choosing = false
	if main.campfire != null:
		main.campfire.queue_free()
		main.campfire = null

	var open_start := Vector2(main.OPEN_ROOM.get_center().x, main.OPEN_ROOM.end.y - 60.0)
	var start: Vector2 = open_start
	if n == 1:
		start = main.player.position if main.room == main.OPEN_ROOM else Vector2(300, 365)
	var plan: Dictionary = _camp_plan() if main.in_camp else (main.proving.make_plan() if main.proving.due(n) else {})  # (floor 6: the Proving's own layout)
	if main.practice != null and main.practice.on:
		plan = main.practice.plan()  # (the practice room: practice.gd)
	if main.arena != null and main.arena.on:
		plan = main.arena.plan()  # (the station's arena: arena.gd)
	if not main.painter_try.is_empty():
		plan = Floors.try_plan(main.painter_try["room"], n, Towers.TOWERS[main.tower])  # (the room painter's Try it)
	if plan.is_empty():
		MirrorScript.climb_ok = not main.first_climb  # (no Hall of Glass or mirror doorway on the bondless first climb)
		if main.secret_tools != null:
			main.secret_tools.before_build(n)  # (the Designer's Reroll: the puzzle and rooms chosen for this floor)
		if n <= 1 or main.climb_fresh:
			Objectives.climb_used.clear()  # (a new climb: every kind of task is fresh)
			RivalsScript.new_climb(main.profile, main.first_climb)  # (and no other climber met yet; one is sure by floor 3 for a climber who never met one)
		main.climb_fresh = false
		RivalsScript.climb_ok = not main.first_climb  # (the bondless first climb: at most one rare, kind meeting)
		RivalsScript.climb_first = main.first_climb
		plan = Floors.build(n, main.OPEN_ROOM, start, Towers.TOWERS[main.tower])
		if not plan.has("hall"):
			ClimbMemory.note_plan(plan)  # (its task, puzzle, scenarios and hand-made rooms, remembered for the next climbs)
		if plan.has("inscription"):
			var stone_tower := String(plan["inscription"].get("tower", ""))
			plan["inscription"]["index"] = ClimbMemory.next_stone(main.profile, stone_tower, InscriptionsScript.INSCRIPTIONS.get(stone_tower, []).size())  # (the next stone in story order: climb_memory.gd)
		if not plan.get("objective", {}).is_empty():
			Objectives.climb_used.append(String(plan["objective"]["kind"]))
		if main.secret_tools != null:
			main.secret_tools.after_build(plan)
		if PocketsScript.force != "" and PocketsScript.of_plan(plan).get("scenario", "") == PocketsScript.force:
			PocketsScript.force = ""  # (the dev tool's forced pocket is here)
		if not plan.get("rivals", []).is_empty():
			RivalsScript.force = false  # (the dev tool's forced rival is here)
	main.floor_plan = plan
	main.grid.set_arena(plan.get("arena", main.OPEN_ROOM))
	main.layout_rooms = plan.get("rooms", [])
	main.layout_torches = plan.get("torches", [])
	start = plan.get("start", start)
	main.player_start = start if plan.has("start") else open_start
	main.stair_pos = plan.get("stair", Vector2(main.OPEN_ROOM.get_center().x, main.OPEN_ROOM.position.y + 34.0))
	main.room_view.stair_pos = main.stair_pos
	main.room_view.seal_new_floor()  # (the new stair shows its lock at once: stair_seal.gd)
	# A good room's essence cache, if this floor has one.
	main.side_room = plan.get("cache_room", Rect2())
	main.cache = {}
	if plan.has("cache"):
		main.cache = plan["cache"].duplicate()
		main.cache["kind"] = main.tower_data()["essence"]
		main.cache["taken"] = false
		# Sometimes the cache also holds a piece of gear.
		if randf() < main.gear_cache_chance:
			main.cache["gear"] = main.loot.find_gear("", 1)  # (a cache rolls one rarity row higher)
	main.room_view.cache = main.cache
	_place_lost_cache(plan, n)
	var targets: Array = Floors.cover_targets(plan)  # (the stair, monsters, keys, levers...: cover never walls them off)
	targets.append(main.stair_pos)
	if not main.lost_cache.is_empty():
		targets.append(main.lost_cache["pos"])
	if main.contracts != null:
		var cspot: Vector2 = main.contracts.plan_spot(plan, n, main.lost_cache.get("pos", Vector2.INF))  # (a contract's thing to retrieve: a safe patch, like the lost cache)
		if cspot != Vector2.INF:
			targets.append(cspot)
	main.grid.build_layout(plan.get("walk", []), plan.get("blocks", []), start, targets)
	# Door frames, only where the wall beside an opening is really there.
	main.room_view.set_doors(plan.get("posts", []).filter(func(r): return main.is_solid(r.get_center())))
	# The rooms' themes, and the doors (closed doors are solid: hung before
	# the traps, so no trap lands in a doorway).
	main.room_info = plan.get("room_info", [])
	main.room_themes = plan.get("themes", []).duplicate()
	main.room_entered = {}
	main.room_at = -1
	main.room_tile = Vector2i(-999, -999)
	main.room_pending = -1
	main.door_view.build(plan.get("doors", []), main.room_themes)
	# A pocket's doorway in the wall (secret_doorways.gd): after the doors, before the
	# fog and the first drawing (its closed tiles are solid).
	main.wings.setup(plan)
	main.cracks.setup(plan)  # (cracked walls: solid until broken, their alcoves rock)
	main.portals.setup(plan if not main.in_camp else {})  # (the floor's portals, asleep; pocket dimensions are the secrets')
	main.pockets.setup(plan if not main.in_camp else {})  # (the pockets' scenarios: a pocket portal's chambers shut until the portals wake)
	_setup_tower_floor(plan if not main.in_camp else {})  # (before the scenarios: a tower's scenario lives in it)
	main.scenarios.setup(plan if not main.in_camp else {})
	main.room_rewards.setup(plan if not main.in_camp else {})
	main.inscriptions.setup(plan if not main.in_camp else {})
	main.summit_blades.setup(plan if not main.in_camp else {})
	main.glimpses.setup(plan if not main.in_camp else {})
	main.rivals.setup(plan if not main.in_camp else {})  # (the one beside you parts at the stair; this floor's rivals)
	main.makers.setup_floor()  # (maybe a Maker's fragment in a secret room or a vault)
	# The traps (traps.gd): laid before the pillars and chasms are made, since
	# placing them may add shelter pillars, move monsters off trap tiles and
	# clear chasms from under what matters.
	main.traps = [] if plan.get("proving", false) or plan.has("try_room") else Traps.place(plan, main.tower_data(), n, main)  # (the Proving lays its gauntlet when a door is chosen)
	main.trap_view.floor_marks = plan.get("trap_floor", {})
	main.trap_view.reset()
	main.springs = plan.get("springs", [])
	# A fallen climber's camp: what they left behind.
	# Half the time their pack holds essence instead (a cache: items.gd DROPS).
	for cp in plan.get("camps", []):
		if randf() < float(Items.DROPS["fallen_item"]) or main.room_rewards == null:
			var fid := Items.random_item(main.player != null and not main.player.bonds.is_empty(), [], false, main.tower)
			main.item_drops.append({"pos": cp["item"], "id": fid, "t": 1e9})
		else:
			main.room_rewards.add_cache(cp["item"])
	# A dark floor (tower_needs.gd DARK): your light reaches less far.
	var dark: Dictionary = TowerNeeds.darkness(main.tower, n) if not main.in_camp else {}
	if main.lighting != null:
		main.lighting.set_floor_dark(float(dark.get("reach", 1.0)), float(dark.get("fog", 0.0)))
	main.floor_total = plan["monsters"].size()
	if plan.get("summit", false):
		main.banner = {"title": "%s AWAITS" % main.beast_name().to_upper(), "lines": [main.tower_data().get("beast_hint", "Watch for the glint.")], "t": 3.0}
		main.tip("beast")
		var by: Dictionary = main.profile.record.get("beasts_by", {}) if main.profile != null else {}
		if main.guardians_beaten() == Towers.ORDER.size() - 1 and int(by.get(main.tower, 0)) <= 0:
			main.story("final")  # (the last guardian standing: entity.gd STORY)
		main.sfx_kind("roar", str(main.tower_data().get("beast_kind", "")), "on_guard", 1.0, 0.0)  # (the beast takes notice: its roar, at full)
	# The first climb, the floor before the Regard: the Entity's word on it (entity.gd STORY).
	if main.first_climb and not main.in_camp and n == ClimbShapeScript.regard_floor() - 1 and not main._story_unbound():
		main.story("before_regard")
	# Two kinds on the belt (every climb starts with two staples): the Entity
	# explains the belt wheel, once (not on the very first floor of the first
	# climb, which has enough to say).
	if main.player != null and main.player.carried().size() >= 2 and not (main.first_climb and n <= 1):
		main.tip("belt_wheel")
	main.pillars = plan["pillars"]
	for p in main.pillars:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = p["pos"]
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = p["r"]
		shape.shape = circle
		body.add_child(shape)
		main.add_child(body)
		main.pillar_bodies.append(body)
	main.room_view.set_pillars(main.pillars)
	_setup_hall(plan)  # (floor 1's hall: first_hall.gd)
	main.puddles = []
	if main.tower_data().get("puddles", false) and not main.in_camp:
		if main.layout_rooms.is_empty():
			main.puddles = plan["pools"] if plan.has("pools") else Floors.puddles(main.room, main.pillars, start)  # (floor 1's hall brings its own pools)
		else:
			# Keep pools off the cover too (each block counted as a round pillar).
			var avoid: Array = main.pillars.duplicate()
			for b in main.layout_blocks:
				avoid.append({"pos": b.get_center(), "r": b.size.length() * 0.5})
			# Rooms with pools drawn in (rooms.gd) bring their own; others get a
			# few in the rooms where danger waits (not the good rooms or the puzzle).
			main.puddles.append_array(plan.get("pools", []))
			if main.puddles.is_empty():
				for r in plan.get("wet_rooms", []):
					main.puddles.append_array(Floors.puddles(r.grow(-40.0), avoid, start).slice(0, 2))
	main.room_view.set_puddles(main.puddles)
	main.grid.set_chasms(plan.get("chasms", []))
	# A trap room whose traps wouldn't fit is just a quiet hall.
	for i in plan.get("hazard_rooms", []):
		if not main.traps.any(func(tr): return int(tr.get("room", -1)) == i):
			main.room_themes[i] = "post"  # (its chest stays: floors.gd)
	main.door_view.restyle(main.room_themes)
	update_room_looks(plan.get("camps", []))
	if main.puzzle != null:
		main.puzzle.setup(plan.get("puzzle", {}) if not main.in_camp else {})
		# (a painter's Try it has a puzzle but no task: its puzzle wards the stair)
		main.ward = main.puzzle.active() and plan.get("objective", {}).is_empty() and not plan.get("puzzle", {}).get("optional", false)

	var tough := Floors.toughness(n)
	var spawned: Array = []
	for m in plan["monsters"]:
		var e = EnemyScript.make(m[0])
		e.setup(m[0], main)
		e.max_hp *= tough.x
		e.hp = e.max_hp
		e.dmg *= tough.y
		e.position = main.grid.clear_spot(m[1], e.radius, spawned.map(func(o): return o.position))
		e.aware = not main.layout_on  # in rooms, monsters wait until they see you
		main.add_child(e)
		spawned.append(e)
	# A locked door's key may be carried by one of them.
	main.door_view.tag_carriers(plan.get("doors", []), spawned)
	main.proving.setup(plan)
	# The floor's one task (after the monsters: a Keeper joins them).
	main.objective.setup(plan.get("objective", {}) if not main.in_camp else {})
	if main.objective.active():
		main.ward = true
	main.player.position = start
	main.player.last_safe = start
	main.player.reset_physics_interpolation()
	if main.contracts != null:
		main.contracts.on_floor(n)  # (a reach contract done, a thing carried up the stair safe, a thing to retrieve here: contracts.gd)
	if main.fog != null:
		main.fog.reset()
	main.screen.cam_prev = start
	main.screen.cam_curr = start
	if main.camera != null:
		main.camera.position = start
		main.camera.reset_smoothing()
	main.climb_shape.setup_floor(plan)  # (the stair's barrier starts forming: climb_shape.gd)
	if main.wild != null:
		main.wild.setup_floor(plan)  # (a wild tower's storms: wild_towers.gd)
	if not main.in_camp:
		Charms.on_floor(main)  # (the worn charm says what it knows of the floor: charms.gd USES)


## The rooms' tints and marks on the floor (themes.gd), springs and camps.
func update_room_looks(camps: Array) -> void:
	var looks: Array = []
	for i in main.room_info.size():
		var th: Dictionary = Themes.get_theme(main.room_themes[i])
		looks.append({"walk": main.room_info[i]["walk"], "rect": main.room_info[i]["rect"], "rows": main.room_info[i]["rows"], "tint": th["tint"], "decor": th.get("decor", ""), "shape": main.room_info[i].get("shape", "")})
	main.room_view.set_looks(looks, main.springs, camps)


## A lost cache (lost.gd): on a floor of rooms of a tower where you lost
## things in a fall, near the floor where they fell, sometimes your fallen
## pack lies in an ordinary room (traps keep clear of it).
func _place_lost_cache(plan: Dictionary, n: int) -> void:
	main.lost_cache = {}
	if not main.in_camp and not main.first_climb and main.profile != null and plan.has("room_info") and not plan.has("try_room"):
		var here := Lost.for_floor(main.profile, main.tower, n)
		if not here.is_empty() and randf() < main.lost_cache_chance:
			var at := Lost.spot(plan)
			if at != Vector2.INF:
				main.lost_cache = {"pos": at, "entries": here, "taken": false}
				var half := Vector2(Floors.CELL, Floors.CELL) * 1.5
				plan["safe_rooms"] = plan.get("safe_rooms", []) + [Rect2(at - half, half * 2.0)]
	main.room_view.lost_cache = main.lost_cache


## The camp's room: the open room with a campfire, no monsters.
func _camp_plan() -> Dictionary:
	var fire: Vector2 = main.OPEN_ROOM.get_center() + Vector2(0, 30)
	main.campfire = CampfireScript.new()
	main.campfire.position = fire
	main.add_child(main.campfire)
	return {"monsters": [], "pillars": [], "start": fire + Vector2(0, 80)}


## Floor 1's hall (first_hall.gd, plan["hall"]): its cut corners and piers,
## the tower's features and lights, made fresh on floor 1 and gone on any
## other floor. It draws under the stair and the torches (just over the
## room's floor and its puddles).
func _setup_hall(plan: Dictionary) -> void:
	if main.hall != null and is_instance_valid(main.hall):
		main.hall.clear()
		main.hall.queue_free()
	main.hall = null
	if not plan.has("hall") or main.room_view == null:
		return
	main.hall = FirstHallScript.new()
	main.hall.main = main
	main.room_view.add_child(main.hall)
	main.room_view.move_child(main.hall, mini(1, main.room_view.get_child_count() - 1))
	main.hall.setup(main.room, plan["hall"])


## The tower's own floor (floor_styles.gd "module"): a node of its script,
## made fresh for each floor that has one (plan["tower_floor"]).
func _setup_tower_floor(plan: Dictionary) -> void:
	if main.tower_floor != null and is_instance_valid(main.tower_floor):
		main.tower_floor.clear()
		main.tower_floor.queue_free()
	main.tower_floor = null
	if main.room_view != null and main.room_view.layout_painter != null:
		main.room_view.layout_painter = null
		main.room_view.queue_redraw()
	var spec: Dictionary = plan.get("tower_floor", {})
	if spec.is_empty() or not spec.has("module"):
		return
	main.tower_floor = load(String(spec["module"])).new()
	main.tower_floor.main = main
	main.add_child(main.tower_floor)
	main.tower_floor.setup(plan)
	main.room_view.layout_painter = main.tower_floor  # (its paint_layout hook: the floor is drawn again with it)
	main.room_view.queue_redraw()
