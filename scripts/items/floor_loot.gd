extends RefCounted
## What lies on the floor and what you carry out (main.loot): items, gear
## and treasure dropped and picked up (walk over them, or Take), the pack, a
## fresh find for the floor, a beast's Regarded piece, thrown flasks and
## Flare Powder, and at a climb's end the belt broken into crystals and the
## pack and worn pieces brought home (what you wear always comes home: a
## fall takes only the haul, the pack and the belt: lost.gd). The lists (main.item_drops, main.gear_drops, main.gear_here,
## main.flasks) stay on main.gd, where they're drawn.

const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const Gear := preload("res://scripts/items/gear.gd")
const AnimScript := preload("res://scripts/draw/anim.gd")
const Train := preload("res://scripts/train/train.gd")
const Charms := preload("res://scripts/items/charms.gd")
const Vessel := preload("res://scripts/items/vessel.gd")
const Flow := preload("res://scripts/growth/essence_flow.gd")
const Treasure := preload("res://scripts/items/treasure.gd")  # (treasure: into the pack, never worn)

var main  # the game's root (main.gd)

var flare_t := 0.0  # Flare Powder: the room is lit and hidden things nearby glint
var flare_pos := Vector2.ZERO
var flare_light := -1


func _init(m) -> void:
	main = m


func take_item(id: String, verb: String) -> String:
	var name: String = Items.item_name(id)
	if main.player.item_room(id) == "belt":
		# A full belt: it waits at your feet (walk off and back on to swap).
		main.item_drops.append({"pos": main.player.global_position + Vector2(18, 10), "id": id, "t": 1e9, "hold": true})
		main.tip("belt")
		return Items.BELT["left"] % name
	if main.player.add_item(id):
		note_belt()
		return "%s: %s" % [verb, name]
	return "No room for another %s" % name


## The Entity explains the belt once it's full, and the belt wheel once
## there's more than one kind to choose from.
func note_belt() -> void:
	if main.player == null:
		return
	if main.player.carried().size() >= main.player.belt_kinds():
		main.tip("belt")
	if main.player.carried().size() >= 2:
		main.tip("belt_wheel")


## Takes a piece of gear (a record or an id) into its slot (`into` picks a
## ring slot); what you carried there is dropped where you stand.
func take_gear(g, into := "") -> String:
	var old: Dictionary = main.player.take_gear(g, into)
	if not old.is_empty():
		# Your old piece goes in your pack if there's room, else at your feet.
		if main.player.pack_room():
			main.player.pack.append(old)
			return (Gear.TEXT["took"] % Gear.display(g)) + "  ·  " + Gear.TEXT["packed"] % Gear.display(old)
		drop_gear(main.player.global_position, old)
	return Gear.TEXT["took"] % Gear.display(g)


## The gear you stand on goes straight into your pack (the inventory's
## "Into your pack"). False if there's no room or nothing there.
func pack_gear_here() -> bool:
	if main.gear_here.is_empty() or main.player == null or main.player.dead or not main.player.pack_room():
		return false
	var d: Dictionary = main.gear_here
	main.gear_drops.erase(d)
	main.gear_here = {}
	main.player.pack.append(d["rec"])
	if Gear.is_treasure(d["rec"]):
		note_treasure(d["rec"])
		return true
	main.note_event("gear", Gear.TEXT["packed"] % Gear.display(d["rec"]), Gear.color(d["rec"]))
	main.sfx("pickup", 1.1, -6.0)
	return true


## Wears the piece in pack space `i`; what you wore there takes its place in
## the pack (a ring swaps with ring slot `into`, or the first free one).
## Treasure is never worn.
func wear_from_pack(i: int, into := "") -> bool:
	if main.player == null or main.player.dead or i < 0 or i >= main.player.pack.size():
		return false
	var g: Dictionary = main.player.pack[i]
	if Gear.is_treasure(g):
		return false
	main.player.pack.remove_at(i)
	var old: Dictionary = main.player.take_gear(g, into)
	if not old.is_empty():
		main.player.pack.insert(i, old)
	return true


## Leaves the piece in pack space `i` on the floor where you stand.
func drop_from_pack(i: int) -> bool:
	if main.player == null or main.player.dead or i < 0 or i >= main.player.pack.size():
		return false
	var g: Dictionary = main.player.pack[i]
	main.player.pack.remove_at(i)
	drop_gear(main.player.global_position, g)
	return true


## The end of a survived climb (or a recall scroll): what you wear and your
## pack (treasure too) come down to the train with you (fall, and the pack
## is lost: lost.gd). Returns the lines for the summary.
func bring_pack_home() -> String:
	if main.player == null:
		return ""
	var lines: Array = []
	var worn := bring_worn_home()
	if worn != "":
		lines.append(worn)
	if not main.player.pack.is_empty():
		var n: int = main.player.pack.size()
		for g in main.player.pack:
			main.profile.pack.append(Gear.rec(g))
		main.player.pack = []
		lines.append(Train.TEXT["home"] % [n, "piece" if n == 1 else "pieces"])
	main.profile.save()
	return " · ".join(lines)


## Getting out alive: what you wear comes home on you (keep_worn), the
## same as on a fall. Returns the line for the summary.
func bring_worn_home() -> String:
	if main.player == null:
		return ""
	var n := keep_worn()
	if n == 0:
		return ""
	return Train.TEXT["home_worn"] % [n, "piece" if n == 1 else "pieces"]


## What you wear is never lost: every worn piece (the basic sword and bow
## too: they're yours, and nothing puts them back by itself, basic_gift.gd)
## becomes what you'll wear on the train (profile.wear, the Loadout's "Set":
## take it off there into your pack or stash, or set off in it again). The
## one path for every end of a climb: a fall, getting out alive, a restart,
## and every stair on the way (so a climb cut short by closing the game
## still brings home what you wore at the last stair). Not in the arena or
## the practice room (what you wear there is lent, or the train's). Returns
## how many pieces.
func keep_worn() -> int:
	if main.player == null or not is_instance_valid(main.player) or main.on_train \
			or (main.arena != null and main.arena.on) or (main.practice != null and main.practice.on):
		return 0
	main.profile.wear = Train.worn_set(main.player)
	return main.profile.wear.size()


## Leaves a piece of gear (a record or an id) on the floor. A `fresh` find
## (not your old piece) of Rare or better fades in a notice on the HUD.
func drop_gear(pos: Vector2, g, fresh := false) -> void:
	var r := Gear.rec(g)
	if r.is_empty():
		return
	main.gear_drops.append({"pos": pos, "id": r["base"], "rec": r})
	if Charms.is_charm(r):
		main.tip("charm")  # (the first charm: the Entity explains them)
	elif Gear.is_new_slot(r):
		main.tip("gear_slots")
	if fresh and Gear.rarity(r) != "common":
		main.tip("rarity")
	if fresh and Gear.rarity(r) == "masterwork":
		main.tip("masterwork")  # (the first Masterwork find: the Entity explains it)
	if Gear.is_treasure(r):
		if fresh:
			main.note_event("gear", Treasure.TEXT["found"] % Gear.display(r), Gear.color(r))
		return  # (treasure: no notice, no slot tips: treasure.gd)
	if fresh and Gear.noticed(r):
		var name := Gear.display(r).trim_prefix(Gear.rarity_name(r) + " ")  # ("RARE: Axe of the Riposte")
		main.loot_notice = {"text": Gear.TEXT["notice"] % [Gear.rarity_name(r).to_upper(), name], "color": Gear.rarity_color(r), "t": 3.5}
		main.sfx("chime", 1.4, -4.0, 0.0)


## A slain beast leaves its own Regarded piece where it falls (always the
## first time; gear.gd REGARDED_DROP), glinting gold.
func beast_piece(e) -> void:
	var n := Gear.beast_piece(main.tower)
	if n == "" or not Gear.beast_drops(int(main.profile.record.get("beasts_by", {}).get(main.tower, 0))):
		return
	drop_gear(e.global_position + Vector2(0, 14), Gear.make_named(n), true)
	main.light_flash(e.global_position, Gear.rarity_color(Gear.make_named(n)), 2.0, 2.2, 0.6)


## A beast's Regarded piece still on the floor when you take the summit's
## stair comes down with you, in your pack (it can't be left behind).
func keep_beast_pieces() -> Array:
	var lines: Array = []
	for d in main.gear_drops.duplicate():
		var r: Dictionary = d.get("rec", {})
		if Gear.rarity(r) == "regarded":
			main.player.pack.append(r)
			main.gear_drops.erase(d)
			lines.append(Gear.TEXT["beast_kept"] % Gear.display(r))
	return lines


## A fresh find for this floor and tower (gear.gd roll_gear): rarity by
## floor (`higher` rows up for caches, camps and vaults), never a piece you
## already carry, no rings or amulets on the bondless first climb.
func find_gear(kind := "", higher := 0, at_least := "common") -> Dictionary:
	return Gear.roll_gear(kind, main.player.carried_gear() if main.player != null else [], not main.first_climb, main.floor_num, main.tower, higher, at_least)


## A card screen offering gear for one of the newer slots (helm, gloves, a
## ring...): the Entity explains them, the first time.
func note_new_slots(choices: Array) -> void:
	for c in choices:
		if String(c).begins_with("gear:") and Charms.is_charm(String(c).substr(5)):
			main.tip("charm")
			return
		if String(c).begins_with("gear:") and Gear.is_new_slot(String(c).substr(5)):
			main.tip("gear_slots")
			return


## A treasure found on this floor (treasure.gd), dropped at `pos` (it goes
## into your pack as you walk over it). `higher`: a pocket's hoard rolls a
## row higher. Returns the record.
func find_treasure(pos: Vector2, higher := 0) -> Dictionary:
	if main.on_train or main.practice_or_arena():
		return {}  # (only a tower holds treasure)
	var r := Treasure.roll(main.floor_num, higher)
	drop_gear(pos, r, true)
	return r


## Gear on the floor: walk over it with an empty slot and you take it;
## otherwise it waits for Y (or the phone's Take button), comparing it with
## what you carry.
func update_gear_drops() -> void:
	main.gear_here = {}
	if main.player == null or main.player.dead or main.climbing:
		return
	var best_d := Gear.REACH
	for d in main.gear_drops:
		var dist: float = main.player.global_position.distance_to(d["pos"])
		if dist <= best_d:
			best_d = dist
			main.gear_here = d
	if main.gear_here.is_empty():
		return
	var g: Dictionary = main.gear_here["rec"]
	if Gear.is_treasure(g):
		# Treasure: straight into the pack while there's room (never worn).
		if main.player.pack_room():
			main.gear_drops.erase(main.gear_here)
			main.gear_here = {}
			main.player.pack.append(g)
			note_treasure(g)
		return
	main.tip("gear")
	if Gear.is_design(g) and not Gear.is_relic(g):
		main.tip("crafted_piece")  # (the first hand-made design stood on: the Entity explains them)
	if main.player.gear_id(main.player.slot_for(g)) == "":
		main.gear_drops.erase(main.gear_here)
		main.gear_here = {}
		main.player.take_gear(g)
		main.note_event("gear", "+ " + Gear.display(g), Gear.color(g))


## Treasure taken into the pack: a word, a chime, and the first time the
## Entity explains it.
func note_treasure(g: Dictionary) -> void:
	main.note_event("gear", Treasure.TEXT["packed"] % Gear.display(g), Gear.color(g))
	AnimScript.pickup(main, main.player.global_position, Gear.color(g))
	main.sfx("treasure", 1.1, -3.0)
	main.tip("treasure")


## Y or the Take button: swap what you carry for the gear you stand on (your
## old piece is dropped where you stand); treasure goes into your pack.
func take_gear_here(into := "") -> bool:
	if main.gear_here.is_empty() or main.player == null or main.player.dead:
		return false
	if Gear.is_treasure(main.gear_here["rec"]):
		return pack_gear_here()
	var d: Dictionary = main.gear_here
	main.gear_drops.erase(d)
	main.gear_here = {}
	var msg := take_gear(d["rec"], into)
	main.note_event("gear", msg, Gear.color(d["rec"]))
	return true


## Items on the floor: walk over one to pick it up.
func update_item_drops(delta: float) -> void:
	for d in main.item_drops:
		d["t"] -= delta
		if main.player == null or main.player.dead or main.camp_choosing or d["t"] <= 0.0:
			continue
		var dist: float = main.player.global_position.distance_to(d["pos"])
		if dist > 40.0:
			d.erase("hold")  # stepped off: it can be picked up again
		if dist > 26.0 or d.get("hold", false):
			continue
		var name: String = Items.item_name(d["id"])
		var room: String = main.player.item_room(d["id"])
		if room == "belt":
			main.cards.offer_belt_swap(d)
			return
		if main.player.add_item(d["id"]):
			d["t"] = 0.0
			AnimScript.pickup(main, d["pos"], Items.color(d["id"]))  # (a small arc of sparks)
			main.note_event("item", "+ " + name, Items.color(d["id"]))
			main.sfx("pickup")
			main.tip("items")
			main.tip("inventory")
			note_belt()
		elif not d.get("told", false):
			d["told"] = true
			main.notices.feed("No room for another " + name, Color(0.8, 0.78, 0.85), "item")
			main.remark("belt_full")
	main.item_drops = main.item_drops.filter(func(d): return d["t"] > 0.0)


## The end of a survived climb (or a recall scroll): unused belt items
## break into essence crystals at a share of their worth (items.gd
## BREAK_SHARE: a quarter), one crystal per kind (one bought on the
## train: a share of what it cost, train.gd belt_worth).
## Returns the line to show ("" if nothing was carried). `skip` leaves out
## items (the recall scroll being read).
func break_belt(skip: Array = []) -> String:
	if main.belt_broken or main.player == null:
		return ""
	main.belt_broken = true
	var carried := {}
	for id in main.player.items:
		if Flow.is_tincture(id) and not (id in skip) and int(main.player.items[id]) > 0:
			# (a tincture comes home whole: packed again for your next climb)
			for n in int(main.player.items[id]):
				Train.pack_supply(main.profile, id, {Flow.tincture_kind(id): 0})  # (found: putting it back gives nothing for it)
			continue
		if not (id in skip) and id != Vessel.ID and int(main.player.items[id]) > 0:  # (a vessel comes home whole: Vessel.bring_home)
			carried[id] = int(main.player.items[id])
	var worth: Dictionary = Train.belt_worth(main.profile, carried)  # (found ones at half their worth; bought ones at half what they cost, in what paid)
	main.profile.belt_paid = {}
	var made: Array = []
	for k in Essence.KINDS:
		var amount := float(worth.get(k, 0.0))
		if amount >= 1.0:
			main.profile.add_crystal(k, amount)
			made.append("%d %s" % [int(round(amount)), Essence.display(k).to_lower()])
	for id in carried:
		main.player.items.erase(id)
	for id in main.player.items.keys():
		if Flow.is_tincture(id) and not (id in skip):
			main.player.items.erase(id)
	if made.is_empty():
		return ""
	main.profile.save()
	return Items.BELT["broke"] % ", ".join(made)


## Throws a Fire Flask (or another thrown item: a net, a lodestone bomb)
## where you aim, short of a wall: it bursts a moment later.
func throw_flask(p, id := "fire_flask") -> void:
	var data: Dictionary = Items.info(id)
	var from: Vector2 = p.global_position
	var to := from
	var step := 8.0
	var dist := 0.0
	while dist < float(data["range"]):
		var next: Vector2 = from + p.aim * (dist + step)
		if main.is_solid(next):
			break
		to = next
		dist += step
	var r: float = float(data["radius"]) * (Items.CONTRACTOR_FLASK if p.has_bond("flame_contractor") and id == "fire_flask" else 1.0)
	var dmg: float = float(data.get("dmg", 0.0)) * (1.0 + float(data.get("per_floor", 0.0)) * maxf(0.0, main.floor_num - 1))
	main.flasks.append({"from": from, "to": to, "t": 0.0, "total": float(data["flight"]), "dmg": dmg, "r": r, "id": id})


func update_flasks(delta: float) -> void:
	for f in main.flasks:
		f["t"] += delta
		if f["t"] >= f["total"]:
			_burst_flask(f)
	main.flasks = main.flasks.filter(func(f): return f["t"] < f["total"])
	if flare_t > 0.0:
		flare_t -= delta
		if flare_t <= 0.0 and flare_light >= 0:
			main.lighting.remove_light(flare_light)
			flare_light = -1


func _burst_flask(f: Dictionary) -> void:
	if main.cracks != null and String(f.get("id", "fire_flask")) in ["fire_flask", "lodestone"]:
		main.cracks.blast(f["to"], float(f.get("r", 40.0)))  # (a bomb breaks a cracked wall)
	if String(f.get("id", "fire_flask")) != "fire_flask":
		Items.burst(main, f)  # (a net or a lodestone bomb: items.gd)
		return
	var col: Color = Items.color("fire_flask")
	var pos: Vector2 = f["to"]
	for e in main.targets():
		var to: Vector2 = e.global_position - pos
		if to.length() < f["r"] + e.radius:
			e.take_hit(f["dmg"], to.normalized() if to.length() > 0.1 else Vector2.ZERO, 180.0, true)
			main.fields.kindled(e)
	main.fields.add_flame(pos, f["r"] * 0.8, float(Items.ITEMS["fire_flask"]["burn"]), true)
	main.fx_ring(pos, col, f["r"], 0.35, 6.0)
	main.fx_burst(pos, Vector2.ZERO, col, 22, 300.0)
	main.fx_burst(pos, Vector2.ZERO, Color(1.0, 0.9, 0.5), 10, 180.0)
	main.light_flash(pos, col, 1.2 + f["r"] / 60.0, 2.0, 0.45)
	main.sfx("burn", 0.9, 0.0)
	main.sfx("glass_break", 1.0, -2.0)
	main.shake(4.0)


## Flare Powder: the room is lit for a while, and hidden traps and secret
## walls near where it burst glint (flare_reveals).
func light_flare(pos: Vector2, seconds: float) -> void:
	flare_t = seconds
	flare_pos = pos
	if flare_light >= 0:
		main.lighting.remove_light(flare_light)
	var data: Dictionary = Items.ITEMS["flare"]
	flare_light = main.lighting.add_light(pos, float(data["radius"]), Color(1.0, 0.88, 0.62), 0.9, 0.25) if main.lighting != null else -1
	main.light_flash(pos, Items.color("flare"), 2.4, 2.0, 0.6)
	main.sfx("flare", 1.0, 0.0)


## Is this spot lit by a Flare (hidden traps and secret walls there glint)?
func flare_reveals(pos: Vector2) -> bool:
	# (A Scroll of Seeing, or a Wayfinder's Pendant near you, shows them too.)
	if main.player != null and is_instance_valid(main.player) and pos.distance_to(main.player.global_position) < main.player.gfx("seek"):
		return true
	return flare_t > 0.0 and pos.distance_to(flare_pos) < float(Items.ITEMS["flare"]["reveal"])
