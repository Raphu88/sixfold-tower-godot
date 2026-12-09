extends RefCounted
## What the dev tools and tests do to a climb (main.dev): marks set, another
## tower, its beast or a floor jumped to, a puzzle forced, a monster or a
## piece of gear given, test marks, and the room painter's Try it
## (main.painter_try holds the room being tried).

const Floors := preload("res://scripts/world/floors.gd")
const ProfileScript := preload("res://scripts/core/profile.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Gear := preload("res://scripts/items/gear.gd")
const PuzzleScript := preload("res://scripts/world/puzzle.gd")
const MirrorScript := preload("res://scripts/combat/mirror.gd")

var main  # the game's root (main.gd)


func _init(m) -> void:
	main = m


## Dev tools: give yourself a piece of gear ("" takes armor off, "-helm"
## and the like empties a slot).
func dev_give_gear(id: String) -> void:
	if id == "" or id.begins_with("-"):
		var slot := "armor" if id == "" else id.substr(1)
		for s in Gear.carry_slots(slot):
			main.player.gear[s] = {}
		main.player.refresh_gear()
		return
	main.player.take_gear(id)


func grant_test_bonds() -> void:
	main.profile.add_bond("hand", "stormcaller", false)
	main.profile.add_bond("legs", "windwalker", false)
	main.profile.regarded = true
	main.first_climb = false
	main._give_bonds()


## Puts a bond on a body part at a step ("" removes the mark). Saved.
func dev_set_mark(part: String, id: String, step: int) -> void:
	if id == "":
		main.profile.bonds.erase(part)
	else:
		main.profile.bonds[part] = {"id": id, "xp": ProfileScript.STEP_XP[clampi(step, 1, ProfileScript.STEP_XP.size()) - 1], "faint": false, "debt": 0.0}
		main.profile.soak.erase(part)
		main.profile.regarded = true
		main.first_climb = false
	main.profile.save()
	main._give_bonds()
	if main.player.bonds.has(part):
		main.player.bonds[part].essence = main.player.bonds[part].capacity()


## Moves the climb to another tower's floor 1.
func dev_tower(id: String) -> void:
	if main.choosing_tower:
		main.choose_tower(id)
		return
	main.cards.leave_camp_now()
	main.tower = id
	main.profile.last_tower = id
	main.profile.save()
	main._note_climb_start()
	main._apply_tower_look()
	main.builder.start_floor(1)
	main._greet()


## Straight to a tower's beast, at full health with full marks.
func dev_beast(id: String) -> void:
	dev_tower(id)
	main.profile.regarded = true
	main.first_climb = false
	main.builder.start_floor(int(main.tower_data().get("summit", Towers.SUMMIT)))
	main.player.dead = false
	main.player.set_physics_process(true)
	main.player.hp = main.player.max_hp
	main.player.rest_fatigue()
	main.player.sta = main.player.max_sta
	main.player.poison_t = 0.0
	for b in main.player.bonds.values():
		b.essence = b.capacity()
		b.burned = false
		b.paralyzed = false


func dev_floor(n: int) -> void:
	if main.choosing_tower:
		main.choose_tower(main.tower)
	main.cards.leave_camp_now()
	if n == int(Towers.PROVING["floor"]) and main.first_climb and main.proving.enabled:
		main.profile.regarded = true  # (the Proving is never on the bondless first climb)
		main.first_climb = false
	main.builder.start_floor(n)


## The room painter's Try it (painter.gd): walks into a room at once, in
## this tower, on a floor of two rooms (floors.gd try_plan) with monsters
## on the room's spots. You can't fall while trying. The pause key or the
## stair goes back to the painter (menu.gd opens it, which calls end_try).
## False if the room can't be joined to anything (no side has a doorway).
func try_room(def: Dictionary) -> bool:
	var summit := int(main.tower_data().get("summit", Towers.SUMMIT))
	var n := clampi(maxi(main.floor_num, int(def.get("from", 2))), 2, maxi(2, summit - 1))
	if Floors.try_plan(def, n, Towers.TOWERS[main.tower]).is_empty():
		return false
	if main.painter_try.is_empty():
		main.painter_try = {"floor": main.floor_num, "in_camp": main.in_camp, "on_train": main.on_train, "choosing": main.choosing_tower,
			"no_death": main.dev_no_death, "hp": main.player.hp, "sta": main.player.sta}
	main.painter_try["room"] = def.duplicate(true)
	main.on_train = false
	main.choosing_tower = false
	main.in_camp = false
	main.camp_choosing = false
	main.dev_no_death = true
	main.builder.start_floor(n)
	main.player.dead = false
	main.player.set_physics_process(true)
	if main.menu != null and main.menu.is_open():
		main.menu.close()
	return true


## Trying a room from the painter.
func trying_room() -> bool:
	return not main.painter_try.is_empty()


## Back from trying a room: the floor you were on is laid out again (or the
## train or the tower choice stands again), with your health as it was.
func end_try() -> void:
	if main.painter_try.is_empty():
		return
	var was: Dictionary = main.painter_try
	main.painter_try = {}
	main.dev_no_death = was["no_death"]
	main.in_camp = was["in_camp"]
	main.builder.start_floor(int(was["floor"]))
	main.player.dead = false
	main.player.hp = minf(float(was["hp"]), main.player.max_health())
	main.player.sta = float(was["sta"])
	main.banner = {}
	if was["on_train"] or was["choosing"]:
		main.on_train = was["on_train"]
		main.choosing_tower = was["choosing"]
		main.player.set_physics_process(false)
		for e in main.enemies():
			e.set_physics_process(false)


## Every floor of rooms gets this kind of puzzle ("" for the usual mix);
## goes to a floor of rooms at once to try it.
func dev_puzzle(kind: String) -> void:
	PuzzleScript.Catalog.forced = kind
	var n: int = main.floor_num
	if n < 2 or n >= int(main.tower_data().get("summit", Towers.SUMMIT)):
		n = 2
	if kind != "":
		dev_floor(n)


## A monster near the climber, inside the room.
func dev_spawn(kind: String):
	var pos: Vector2 = main.player.global_position + Vector2.from_angle(randf() * TAU) * 200.0
	pos = main.grid.walkable_point(main.player.global_position, pos, 20.0)
	if kind == MirrorScript.THEME:
		return MirrorScript.spawn(main, pos)  # a mirror image of you (mirror.gd)
	return main.spawn_enemy(kind, pos)
