extends RefCounted
## The card screens (main.cards): the tower choice's and a camp's cards on the
## keyboard and controller, a camp (its rest, then an item, a crystal or a
## piece of gear), a vault's pedestal and the belt's take card when it's
## full. Each card screen is
## main.camp ({stage, choices, lines...}) while main.camp_choosing is on;
## other systems deal their own stages (proving.gd, climb_shape.gd,
## unbound_run.gd, secret_tools.gd, rivals.gd, room_rewards.gd, the path in
## secret_flow.gd, a stair's power in climb_powers.gd) and choose_camp hands
## each card back to its owner.

const Essence := preload("res://scripts/growth/essence.gd")
const BondScript := preload("res://scripts/growth/bond.gd")
const Items := preload("res://scripts/items/items.gd")
const Gear := preload("res://scripts/items/gear.gd")
const WingsScript := preload("res://scripts/world/secret_doorways.gd")
const Vessel := preload("res://scripts/items/vessel.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Strain := preload("res://scripts/growth/strain.gd")  # (the one strain ladder for marks and Nodes: strained, burned, paralyzed, burnt out / cracked)
const CampStart := preload("res://scripts/climb/camp_start.gd")  # (a later climb may start from a camp reached before)
const Towers := preload("res://scripts/climb/towers.gd")

var main  # the game's root (main.gd)

var card_rep = preload("res://scripts/ui/nav.gd").Repeat.new()  # the card screens' held directions
const CARD_KEYS := 6  # number keys 1 to 6 take a card directly (the rest: arrows and Enter)


func _init(m) -> void:
	main = m


## Each frame while the tower choice or a camp's cards show (main._process):
## the number keys take a card, the arrows and Enter (or the d-pad and A)
## move and take.
func update(delta: float) -> void:
	if main.choosing_tower:
		for i in Towers.ORDER.size():
			if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
				main.choose_tower(Towers.ORDER[i])
				return
		# (two rows of cards when there are more than four, as hud.gd lays them out)
		var per_row := int(ceil(Towers.ORDER.size() / (2.0 if Towers.ORDER.size() > 4 else 1.0)))
		if card_keys(Towers.ORDER.size(), per_row):
			main.choose_tower(Towers.ORDER[main.card_focus])
		return
	var camp: Dictionary = main.camp
	camp["t"] = float(camp.get("t", 0.0)) + delta / maxf(Engine.time_scale, 0.01)
	for i in mini(camp["choices"].size(), CARD_KEYS):
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			choose_camp(i)
			return
	# (two rows of cards when there are many, as hud.gd lays them out)
	if card_keys(camp["choices"].size(), main.hud.camp_per_row() if main.hud != null else camp["choices"].size()):
		choose_camp(main.card_focus)


## Keyboard and controller on the card screens: left and right (arrows,
## d-pad or stick; up and down between rows) move the highlight, Enter,
## Space or A takes the card. True when a card is taken.
func card_keys(count: int, per_row: int) -> bool:
	if count <= 0:
		return false
	main.card_focus = clampi(main.card_focus, 0, count - 1)
	var was: int = main.card_focus
	card_rep.update()  # (holding a direction repeats, the same for keys, the d-pad and the stick: nav.gd)
	if card_rep.pulse("ui_left"):
		main.card_focus = posmod(main.card_focus - 1, count)
	elif card_rep.pulse("ui_right"):
		main.card_focus = posmod(main.card_focus + 1, count)
	elif card_rep.pulse("ui_up") and main.card_focus - per_row >= 0:
		main.card_focus -= per_row
	elif card_rep.pulse("ui_down") and main.card_focus / per_row < (count - 1) / per_row:
		main.card_focus = mini(main.card_focus + per_row, count - 1)
	if main.card_focus != was:
		main.sfx("ui_move")
	return Input.is_action_just_pressed("ui_accept")


## The Regard and the victory screen: any of these moves on once they've played.
func dismiss_pressed() -> bool:
	for a in ["attack", "roll", "restart", "jump", "ui_accept", "pause"]:
		if Input.is_action_just_pressed(a):
			main.overlay_closed_frame = Engine.get_process_frames()
			return true
	return false


## Arrives at a camp: a full rest by the fire, then an item to choose.
func enter_camp(lines: Array) -> void:
	main.camps_done.append(main.floor_num)
	CampStart.note(main.profile, main.tower, main.floor_num)  # (a later climb here may start from this camp: camp_start.gd)
	if not main.first_climb:
		main.tip("camp_start")
	main.in_camp = true
	main._start_floor(main.floor_num)
	main.cleared = true  # (no gong: there was nothing to fight)
	main.player.hp = main.player.max_health()
	main.player.rest_fatigue()  # (a full rest: fatigue too)
	main.player.sta = main.player.max_sta
	main.player.poison_t = 0.0
	main.player.states.clear()
	lines.append_array(Strain.camp(main.profile))  # (the camp's rest heals a Burned or Paralyzed part a step more: strain.gd)
	Strain.apply(main)
	var said: Array = [Items.CAMP["sub"]]
	said.append_array(lines.filter(func(l): return not String(l).begins_with("Rested")))
	var choices: Array = Items.camp_choices(not main.player.bonds.is_empty(), main.tower)
	# Three cards (items.gd CAMP_CARDS): the item, a crystal of the tower's
	# essence (instead of more items: the rarer items are rare), and a piece
	# of gear, one rarity row higher (the floor 6 camp's is Fine at least,
	# the floor 9 camp's Rare).
	var camp_kind := String(main.tower_data().get("essence", "air"))
	var camp_amount: int = roundi(main.wings.crystal_amount() * float(WingsScript.REWARD.get("camp", 0.6))) if main.wings != null else 5
	choices.append("crystal:%s:%d" % [camp_kind, camp_amount])
	choices.append("gear:" + Gear.code(main.loot.find_gear("", 1, "rare" if main.floor_num >= 9 else ("fine" if main.floor_num >= 6 else "common"))))
	main.camp = {"stage": "item", "choices": choices, "lines": said}
	main.loot.note_new_slots(choices)
	main.camp_choosing = true
	main.tip("camp")
	main.card_focus = 0
	main.banner = {}
	main.player.set_physics_process(false)
	main.sfx("cards", 1.0, -2.0)


## What a camp card shows: {name, desc, color, item} (item is "" for a rune).
func camp_card(i: int) -> Dictionary:
	var pick: String = main.camp["choices"][i]
	if pick.begins_with("unbind:") or pick.begins_with("condense:"):
		return main.unbound.card(pick)
	if pick.begins_with("cast:") or pick.begins_with("cost:") or pick.begins_with("give:"):
		return main.proving.card(pick)  # cast down at the Proving: climb again, or leave at a cost (proving.gd)
	if pick.begins_with("exit:") or pick.begins_with("lethal:"):
		return main.climb_shape.card(pick)  # the guardian's exit, or the Lethal Proving again (climb_shape.gd)
	if pick.begins_with("sb:"):
		return main.secret_tools.card(pick)  # a secret bond tool's choice (secret_tools.gd)
	if pick.begins_with("trade:"):
		return main.room_rewards.card(pick)  # a wandering trader's wares (room_rewards.gd)
	if pick.begins_with("rv:"):
		return main.rivals.card(pick)  # another climber's exchange (rivals.gd)
	if pick.begins_with("pw:"):
		return main.climb_powers.card(pick)  # a stair's power for this climb (climb_powers.gd)
	if pick.begins_with("path:"):
		var k := pick.substr(5)
		return {"name": Secret.display(k), "desc": Secret.KINDS[k]["motto"], "color": Secret.color(k), "item": "", "secret": k,
			"steps": Secret.STEP_TEXT[k], "note": Secret.TEXT["card_sub"]}
	if pick.begins_with("gear:"):
		var g := Gear.rec(pick.substr(5))
		var gs := Gear.slot_of(g)
		var held = main.player.gear.get(main.player.slot_for(g), {})
		var desc: String = gear_card_desc(g)
		var none: String = Gear.TEXT["none"] if gs == "armor" else Gear.TEXT["empty"]
		return {"name": Gear.display(g), "desc": desc, "color": Gear.color(g), "item": "", "gear": g, "rim": Gear.rarity_color(g),
			"note": "%s  ·  %s" % [Gear.SLOT_NAMES.get(gs, gs), Gear.TEXT["carrying"] % (Gear.display(held) if Gear.is_gear(held) else none)]}
	if pick.begins_with("belt:"):
		var out := pick.substr(5)
		var newid: String = main.camp.get("drop", {}).get("id", "")
		var new_name: String = String(Items.ITEMS.get(newid, {}).get("name", "item")).to_lower()
		if out == "":
			return {"name": Items.BELT["leave_name"], "desc": Items.BELT["leave_desc"] % new_name, "color": Color(0.6, 0.58, 0.66), "item": newid, "belt": true}
		var od := Items.info(out)
		return {"name": Items.BELT["drop_name"] % od["short"], "desc": Items.BELT["drop_desc"] % [String(od["name"]).to_lower(), new_name],
			"color": od["color"], "item": out, "belt": true, "note": "you carry %d" % main.player.item_count(out)}
	if pick.begins_with("rune:"):
		var r: Dictionary = Items.CAMP_RUNES[pick.substr(5)]
		return {"name": r["name"], "desc": r["desc"], "color": r["color"], "item": ""}
	if pick.begins_with("crystal:"):
		var kind := pick.get_slice(":", 1)
		var amount := int(pick.get_slice(":", 2))
		var held := int(main.profile.crystal_total(kind))
		return {"name": Items.CRYSTAL["name"] % Essence.display(kind), "desc": Items.CRYSTAL["desc"] % [amount, Essence.display(kind).to_lower()],
			"color": Essence.color(kind), "item": "", "crystal": kind, "note": "you hold %d %s" % [held, Essence.display(kind)]}
	var crafted := pick.begins_with("craft:")
	var id := pick.substr(6) if crafted else pick
	var d := Items.info(id)
	if crafted:
		return {"name": Items.CRAFT["name"] % d["short"], "desc": Items.CRAFT["desc"] % String(d["name"]).to_lower(), "color": d["color"], "item": id}
	return {"name": d["name"], "desc": d["desc"], "color": d["color"], "item": id}


## A gear card's text: what it does, then its traits.
func gear_card_desc(g) -> String:
	var bits: Array = [Gear.desc(g)]
	for t in Gear.trait_lines(g):
		bits.append(String(t[0]))
	return ";  ".join(bits)


## Takes a camp card (keys 1 to 4, a click or a tap). A Rune Artist then
## also gets Runesmith's cards: a rune on gear, or a crafted item.
func choose_camp(i: int) -> void:
	if not main.camp_choosing or i < 0 or i >= main.camp["choices"].size():
		return
	var pick: String = main.camp["choices"][i]
	if main.camp["stage"] == "path":
		main.secrets.take_path_pick(i)
		return
	if main.camp["stage"] in ["unbind", "condense"]:
		main.unbound.choose(i)
		return
	if main.camp["stage"] in ["exit", "lethal_again"]:
		main.climb_shape.choose(i)
		return
	if main.camp["stage"] in ["cast", "cast_cost", "cast_give"]:
		main.proving.choose_card(i)
		return
	if main.camp["stage"] == "vault":
		take_vault_pick(pick)
		return
	if main.camp["stage"] == "belt":
		take_belt_pick(pick)
		return
	if main.camp["stage"] == "secret":
		main.secret_tools.take_card(i)
		return
	if main.camp["stage"] == "rival":
		main.rivals.choose(i)
		return
	if main.camp["stage"] == "power":
		main.climb_powers.choose(i)
		return
	var taken: Array = main.camp.get("taken", [])
	if main.camp["stage"] == "item":
		if pick.begins_with("gear:"):
			taken.append(main.loot.take_gear(pick.substr(5)))
		elif pick.begins_with("crystal:"):
			var ck := pick.get_slice(":", 1)
			main.profile.add_crystal(ck, float(pick.get_slice(":", 2)))
			main.profile.save()
			taken.append("+ " + Items.CRYSTAL["name"] % Essence.display(ck))
		else:
			taken.append(main.loot.take_item(pick, "Took"))
		if main.player.has_bond("rune_artist"):
			var choices: Array = Items.CAMP_RUNES.keys().map(func(r): return "rune:" + r)
			choices.append("craft:" + Items.random_item(true))
			main.camp = {"stage": "rune", "choices": choices, "lines": [Items.CAMP["rune_sub"]], "taken": taken}
			main.card_focus = 0
			main.sfx("equip_sword", 1.1, -4.0, 0.0)
			return
	elif pick.begins_with("rune:"):
		var r := pick.substr(5)
		if main.camp.get("second", false):
			main.player.camp_rune2 = r  # (Runesmith II: a second rune beside the first)
		else:
			main.player.camp_rune = r
			main.player.rune_gear = r
		taken.append("%s inscribed on your gear" % Items.CAMP_RUNES[r]["name"])
		main.fx_ring(main.player.global_position, Items.CAMP_RUNES[r]["color"], 30.0, 0.35, 3.0)
		if not main.camp.get("second", false) and BondScript.wyvern().second_rune(main.player):
			var others: Array = Items.CAMP_RUNES.keys().filter(func(x): return x != r).map(func(x): return "rune:" + x)
			main.camp = {"stage": "rune", "choices": others, "lines": [BondScript.wyvern().TEXT["second_rune"]], "taken": taken, "second": true}
			main.card_focus = 0
			return
	else:
		taken.append(main.loot.take_item(pick.substr(6), "Crafted"))
	main.camp_choosing = false
	main.player.set_physics_process(true)
	for l in taken:
		main.note_event("camp", String(main.notices.TEXT["camp"]) % String(l), null, false)
	taken.append(Items.CAMP["leave"])
	main.banner = {"title": Items.CAMP["title"], "lines": taken, "t": 3.0, "logged": true}
	main.sfx("pickup", 0.95, -2.0, 0.0)


## A vault's pedestal (secret_doorways.gd): its cards, on the camp's card screen. The
## monsters wait while you choose.
func offer_vault(choices: Array, title: String, lines: Array) -> void:
	main.camp = {"stage": "vault", "choices": choices, "lines": lines, "title": title}
	main.loot.note_new_slots(choices)
	main.camp_choosing = true
	main.card_focus = 0
	main.player.set_physics_process(false)
	if main.wings != null:
		main.wings.freeze()
	main.sfx("cards", 1.0, -2.0)


func take_vault_pick(pick: String) -> void:
	var said := ""
	var col := Color(0.95, 0.8, 0.5)
	if pick.begins_with("crystal:"):
		var kind := pick.get_slice(":", 1)
		main.profile.add_crystal(kind, float(pick.get_slice(":", 2)))
		main.profile.save()
		said = "+ " + Items.CRYSTAL["name"] % Essence.display(kind)
		col = Essence.color(kind)
	elif pick.begins_with("gear:"):
		said = main.loot.take_gear(Gear.rec(pick.substr(5)))
		col = Gear.color(pick.substr(5))
	elif pick.begins_with("trade:"):
		said = main.room_rewards.take(pick)
	else:
		said = main.loot.take_item(pick, "Took")
		col = Items.color(pick)
	main.camp_choosing = false
	main.camp = {}
	main.player.set_physics_process(true)
	if main.wings != null:
		main.wings.unfreeze()
	main.note_event("crystal" if pick.begins_with("crystal:") else ("item" if not pick.begins_with("gear:") and not pick.begins_with("trade:") else "gear"), said, col)
	main.sfx("pickup", 0.95, -2.0, 0.0)


## Dev tools: jumping to another floor from a camp leaves it.
func leave_camp_now() -> void:
	if main.camp_choosing:
		main.player.set_physics_process(true)
	main.in_camp = false
	main.camp_choosing = false


## Stepping on a new kind of item with a full belt: the take card. Swap one
## stack out (it's left where you stand) or leave the new item where it is.
## The monsters wait while you choose.
func offer_belt_swap(d: Dictionary) -> void:
	var name: String = Items.ITEMS[d["id"]]["name"]
	var choices: Array = main.player.carried().filter(func(id): return id != Vessel.ID).map(func(id): return "belt:" + id)  # (a vessel isn't swapped out: what it holds would spill)
	choices.append("belt:")
	main.camp = {"stage": "belt", "choices": choices, "lines": [Items.BELT["full_sub"] % name], "title": Items.BELT["full_title"], "drop": d}
	main.camp_choosing = true
	main.card_focus = 0
	main.tip("belt")
	main.player.set_physics_process(false)
	if main.wings != null:
		main.wings.freeze()
	main.sfx("cards", 1.0, -2.0)


## Takes a card of the belt's take card: "belt:" leaves it, "belt:<id>"
## drops that stack where you stand and takes the new item.
func take_belt_pick(pick: String) -> void:
	var d: Dictionary = main.camp.get("drop", {})
	var out := pick.substr(5)
	var said := ""
	var col := Color(0.8, 0.78, 0.85)
	if out == "" or d.is_empty():
		if not d.is_empty():
			d["hold"] = true
		said = Items.BELT["leave_name"]
	else:
		var n: int = main.player.item_count(out)
		main.player.items.erase(out)
		for i in n:
			main.item_drops.append({"pos": main.player.global_position + Vector2(-10 + 7 * i, 12), "id": out, "t": Items.DROP_LIFE, "hold": true})
		main.player.add_item(d["id"])
		d["t"] = 0.0
		said = "+ " + Items.item_name(d["id"])
		col = Items.color(d["id"])
		if main.player.item_sel == out or main.player.item_count(main.player.item_sel) <= 0:
			main.player.item_sel = d["id"]
		main.sfx("pickup")
		main.loot.note_belt()
	main.camp_choosing = false
	main.camp = {}
	main.player.set_physics_process(true)
	if main.wings != null:
		main.wings.unfreeze()
	if out == "" or d.is_empty():
		main.notices.feed(said, col, "item")
	else:
		main.note_event("item", said, col)
