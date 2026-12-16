extends RefCounted
## The stair (main.stairs): walking onto the open stair fades into the next
## floor (or a camp, or the summit's victory), a power's pick first
## (climb_powers.gd); the rest there; banking the
## essence gathered since the last stair (bank_stair: the split into body,
## marks and crystals, marks refilled and deepened by use, strain easing);
## and new marks: a stair's chance (stair_mark), a summit's, a fall's faint
## one, the Warden's question's Maker-granted one, and the Proving's gift.

const ProfileScript := preload("res://scripts/core/profile.gd")
const BondScript := preload("res://scripts/growth/bond.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Items := preload("res://scripts/items/items.gd")
const TowerNeeds := preload("res://scripts/items/tower_needs.gd")  # (what each tower asks of your belt)
const PuzzleScript := preload("res://scripts/world/puzzle.gd")
const GuideScript := preload("res://scripts/story/guide.gd")
const Train := preload("res://scripts/train/train.gd")
const Charms := preload("res://scripts/items/charms.gd")
const Vessel := preload("res://scripts/items/vessel.gd")
const ProvingScript := preload("res://scripts/climb/proving.gd")
const SwornScript := preload("res://scripts/story/sworn.gd")  # (the Sworn: their status, the Makers' errands, the rescue)
const SecretBonds := preload("res://scripts/growth/secret_bonds.gd")
const UnboundRun := preload("res://scripts/growth/unbound_run.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Objectives := preload("res://scripts/climb/objectives.gd")
const Flow := preload("res://scripts/growth/essence_flow.gd")
const Strain := preload("res://scripts/growth/strain.gd")  # (the one strain ladder for marks and Nodes: strained, burned, paralyzed, burnt out / cracked)

var main  # the game's root (main.gd)

var fall_mark_roll := -1.0  # tests: stands in for the chance a fall leaves a faint mark (fall_mark)
var stair_mark_roll := -1.0  # tests: stands in for a ready part's chance of its mark at a stair (stair_mark)
var marked_this_climb := false  # a new mark was taken this climb (at most one a climb)
var climb_tween: Tween  # the stair's fade (climb): a power's pick holds it dark (hold_fade)
var fade_held := false  # the screen is held dark while the stair's power is chosen


func _init(m) -> void:
	main = m


## Walking onto the open stair: fade out, rest, grow, fade into the next floor.
func climb() -> void:
	if not main.painter_try.is_empty():
		main.menu.open("painter")  # (trying a room: the stair leads back to the painter)
		return
	main.climbing = true
	main.player.set_physics_process(false)
	main.player.iframes = maxf(main.player.iframes, 2.0)  # nothing can hit you on the stair
	main.sfx("step", 0.8, 0.0, 0.0)
	var tw: Tween = main.create_tween()
	climb_tween = tw
	tw.tween_property(main, "fade", 1.0, 0.45)
	tw.tween_callback(arrive)
	tw.tween_interval(0.25)
	tw.tween_property(main, "fade", 0.0, 0.5)
	tw.tween_callback(func(): main.climbing = false)


func arrive() -> void:
	if main.player.dead:
		return  # (can't happen with the stair's grace, but never wake up dead)
	var lines: Array = []
	# Rest at the stair: some health and all stamina return (strain heals a
	# step as the stair banks: strain.gd stair, from bank_stair).
	main.player.poison_t = 0.0  # the rest at the stair cures poison too
	main.player.states.clear()  # (and every state on you: reactions.gd CLIMBER)
	var kinds := {}  # each line's kind of event (notices.gd KINDS)
	lines.append_array(main.proving.on_stair())  # (the Proving's wound heals a stair at a time)
	var healed := minf(main.player.max_health() - main.player.hp, main.player.max_hp * (0.45 if main.player.has_bond("surgeon") else 0.35))  # Steady Hands
	main.player.hp += healed
	main.player.sta = main.player.sta_cap()  # (all stamina, but not fatigue: a Stamina Vial or a camp's rest)
	if healed >= 1.0:
		lines.append("Rested: +%d health" % int(healed))
	lines.append_array(main.climb_powers.on_stair())  # (a stair power, Second Wind: climb_powers.gd)
	var grew_step := bank_stair(lines, kinds, main.floor_num != int(main.tower_data().get("summit", 0)))  # (a summit's own mark comes below: summit_mark)
	# Kept in the Entity's log now, whatever the stair leads to; the feed
	# shows them as the next floor's banner comes up.
	for l in lines:
		main.note_event(String(kinds[l]), String(l), null, false)
	# (A new mark: a stair's chance, in bank_stair; a summit's, summit_mark below.)
	main._give_bonds()
	main.profile.save()
	var leaving_camp: bool = main.in_camp
	main.in_camp = false
	# The summit: the beast has fallen and the climb is complete.
	if main.floor_num == int(main.tower_data().get("summit", 0)):
		main.profile.climbs += 1
		var choice: String = main.unbound.summit_choice() if main.unbound != null else ""  # (the Unbound condense; or the refusal offered)
		if choice == "":
			lines.append_array(summit_mark())
		var broke: String = main.loot.break_belt()
		if broke != "":
			lines.append(broke)
		var paid: String = main.ending.pay_climb()
		if paid != "":
			lines.append(paid)
		lines.append_array(main.loot.keep_beast_pieces())
		lines.append_array(main.summit_blades.on_summit())  # (a Summit Blade carried up is bonded for good)
		if main.wild != null:
			lines.append_array(main.wild.summit_lines())  # (its well runs wild now; the third stirs the Makers: wild_towers.gd)
		var home: String = main.loot.bring_pack_home()
		if home != "":
			lines.append(home)
		home = Vessel.bring_home(main)  # (into your chest, filled or not)
		if home != "":
			lines.append(home)
		main.profile.save()
		if choice != "":
			main.unbound.offer_summit(choice, lines)
			return
		main.ending.show_victory(lines)
		return
	# The stair offers a power for this climb (climb_powers.gd): the way on
	# (a camp, or the next floor) waits for the pick. Not leaving a camp:
	# its stair's pick came before the camp.
	if not leaving_camp and main.climb_powers.offer(go_on.bind(lines, kinds, grew_step, leaving_camp)):
		return
	go_on(lines, kinds, grew_step, leaving_camp)


## The stair's way on, after its rest and banking (arrive) and its power's
## pick: a camp first halfway up a long climb, else the next floor.
func go_on(lines: Array, kinds: Dictionary, grew_step: bool, leaving_camp: bool) -> void:
	# Halfway up a long climb, the stair leads to a camp first.
	if not leaving_camp and camp_due():
		if grew_step:
			main.sfx("mark_form", 1.35, -9.0, 0.0)  # (a mark grew a step, or a Node a level: its sound, light and high)
		main.cards.enter_camp(lines)
		return
	main._start_floor(main.floor_num + 1)
	main.profile.note_floor(main.tower, main.floor_num)
	if main.floor_num > main.best_floor:
		main.best_floor = main.floor_num
		main.profile.best_floor = main.best_floor
		main.profile.save()
	# The lane's banner says where you are and the floor's task; the stair's
	# own lines (rested, banked, a mark's step) go to the left feed.
	if main.banner.get("title", "").ends_with("AWAITS"):
		main.banner["line"] = String(main.banner["lines"][0]) if not main.banner["lines"].is_empty() else ""
		main.banner["lines"] = lines + main.banner["lines"]
	elif main.proving.on:
		main.banner = main.proving.arrival_banner(lines)  # halfway up: the Proving
		GuideScript.moment("proving", "proving")
	elif main.floor_num == int(Towers.PROVING["floor"]) and not main.first_climb and not main.proving.won_climb:
		# (the Proving switched off, as in most tests: a floor with its banner)
		main.banner = {"title": String(Towers.PROVING["name"]).to_upper(), "lines": ["Floor %d" % main.floor_num, Towers.PROVING["line"]] + lines, "t": 3.5, "show": 2}
		GuideScript.moment("proving", "proving")
	else:
		main.banner = {"title": main._floor_title(), "lines": lines, "t": 3.0, "line": main.hud.floor_sub() if main.hud != null else ""}
	var dark: Dictionary = TowerNeeds.darkness(main.tower, main.floor_num)
	if not dark.is_empty() and main.floor_num == int(dark.get("from", 0)) and not main.in_camp:
		main.banner["lines"] = Array(main.banner.get("lines", [])) + [TowerNeeds.TEXT["dark"]]  # (the first dark floor says so)
		main.tip("dark_floor")
	main.banner["kinds"] = kinds
	main.banner["logged"] = true
	main.note_event("floor", String(main.notices.TEXT["floor"]) % UI.title_case(main._floor_title()))
	if main.ward and not main.proving.on:
		# The floor's one task, announced: its name and how.
		var said: Array = main.objective.banner_lines() if main.objective != null and main.objective.kind != "" else [PuzzleScript.TEXT["warded"]]
		main.banner["lines"] = main.banner.get("lines", []) + said
		main.banner["line"] = Objectives.TEXT["announce"] % said if said.size() == 2 else String(said[0])
		main.banner["shown"] = said  # (said by that one line: not repeated in the feed)
		main.banner["long"] = true
		main.banner["t"] = maxf(float(main.banner.get("t", 0.0)), 4.5)
		main.tip("ward")
		if main.objective != null and main.objective.kind != "":
			main.note_event("task", String(main.notices.TEXT["task"]) % String(said[0]))
			main.remark("task:" + String(main.objective.kind))
	main.remark_arrival()
	if main.layout_on:
		main.tip("fog")
	var forming: String = main.climb_shape.arrival_line()
	if forming != "":
		main.banner["lines"] = Array(main.banner.get("lines", [])) + [forming]  # (the stair's barrier is forming: climb_shape.gd)
	main.player.set_physics_process(true)
	if grew_step:
		main.sfx("mark_form", 1.35, -9.0, 0.0)  # (a mark grew a step, or a Node a level: its sound, light and high)
	elif main.floor_num != int(main.tower_data().get("summit", 0)):
		main.sfx("clear", 0.8, -8.0, 0.0)  # (the summit's floor opens on the guardian's roar alone)
	main.makers.on_arrive()  # (in the quiet after the stair, a Maker may show itself)
	SwornScript.on_arrive(main)  # (a Maker's errand for its Sworn: done once its floor is reached)
	main.climb_shape.after_arrive()  # (floor 3 of the first climb: the Regard; floor 6 on it: the guardian's exit; floor 6 again: the Lethal Proving offered)


## A power's pick (climb_powers.gd offer) keeps the screen dark: the stair's
## fade stops at black, the climb's flag stays up.
func hold_fade() -> void:
	if climb_tween != null and climb_tween.is_valid() and climb_tween.is_running():
		climb_tween.kill()
		climb_tween = null
		fade_held = true
		main.fade = 1.0


## The power taken: the next floor (or the camp) fades in.
func release_fade() -> void:
	if not fade_held:
		return
	fade_held = false
	var tw: Tween = main.create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(main, "fade", 0.0, 0.5)
	tw.tween_callback(func(): main.climbing = false)


## A camp after each floor in Items.CAMP_AFTER (once each), on climbs long
## enough to have one. Camps aren't floors: the floor count goes on after.
func camp_due() -> bool:
	return main.floor_num in Items.CAMP_AFTER and not (main.floor_num in main.camps_done) \
		and int(main.tower_data().get("summit", 0)) >= Items.CAMP_MIN_FLOORS


## The stair's line: what was banked, and how it split (essence_flow.gd).
func split_line(poured: Dictionary) -> String:
	var total := int(round(float(poured["total"])))
	var c := int(round(float(poured["crystals"])))
	if UnboundRun.Unbound.is_on(main.profile):
		return Flow.TEXT["split_raw"] % [total, int(round(float(poured["body"]))), c]
	if main.profile.bonds.is_empty():
		return Flow.TEXT["split_body"] % [total, int(round(float(poured["body"]))), c]
	var m := int(round(float(poured["marks"])))
	return Flow.TEXT["split"] % [total, total - m - c, m, c]


## A summit: the tower's beast takes notice, and a full body part takes a
## new mark (at most one a climb). Returns the lines to show.
func summit_mark() -> Array:
	var part := mark_ready_part()
	if part == "":
		return []
	var id := form_mark(part, false)
	if id == "":
		return []
	return ["The beast takes notice. Essence takes hold in your %s: the %s mark" % [BondScript.PART_NAMES[part], BondScript.Bonds.BONDS[id]["name"]]]


## The fully soaked part that could take a new mark now ("" if none, on the
## first climb, for the Unbound, or once a mark has been taken this climb).
func mark_ready_part() -> String:
	if main.first_climb or marked_this_climb or UnboundRun.Unbound.is_on(main.profile):
		return ""
	return main.profile.ready_for_mark()


## A full part takes a new mark (faint if `faint`): its bond chosen by the
## essence banked since your last mark and how you fought. The usual new-mark
## sound and the Entity's moment. Returns the bond's id ("" if none could form).
func form_mark(part: String, faint: bool) -> String:
	var id: String = main.profile.choose_bond(main.profile.tally, main.climb_soak)
	if id == "":
		return ""
	main.profile.add_bond(part, id, faint)
	marked_this_climb = true  # (the Makers count new marks themselves: makers.gd sync_body)
	GuideScript.moment("new_mark", "new_mark", {"mark": BondScript.Bonds.BONDS[id]["name"]})
	main._mark_sound(faint)
	main._give_bonds()
	main.profile.save()
	return id


## Every mark's step and every Node's level added up: the stair compares it
## before and after banking, and a gain rings the mark's sound, light and high.
func growth_count() -> int:
	var n := 0
	if main.profile == null:
		return 0
	for part in main.profile.bonds:
		n += main.profile.step_for_xp(float(main.profile.bonds[part].get("xp", 0.0)))
	if UnboundRun.Unbound.is_on(main.profile):
		for part in UnboundRun.Unbound.PARTS:
			n += UnboundRun.Unbound.level(main.profile, part)
	return n


## The Warden's question (pockets.gd "warden") answered with its rule kept: on an early floor
## (Flow.EARNED "floor" or lower), with a fully soaked part and no mark taken
## yet this climb, a Maker grants the mark (makers.gd grant_mark). True if it did.
func try_earned_mark(_wing: Dictionary = {}) -> bool:
	if main.floor_num > int(Flow.EARNED["last_floor"]) or main.practice_or_arena():
		return false
	var part := mark_ready_part()
	if part == "":
		return false
	var id := form_mark(part, false)
	if id == "":
		return false
	if main.makers != null:
		main.makers.grant_mark(String(Flow.EARNED["maker"]), part, id)
	main.tip("maker_mark")
	return true


## A fall with a fully soaked part: a small chance (Flow.FALL_MARK) it takes
## a faint mark, like the first climb's. `roll` (0..1) stands in for chance
## (tests). Returns the line to show ("" if none formed).
func fall_mark(roll := -1.0) -> String:
	var part := mark_ready_part()
	if part == "":
		return ""
	if (randf() if roll < 0.0 else roll) >= float(Flow.FALL_MARK["chance"]):
		return ""
	var id := form_mark(part, true)
	if id == "":
		return ""
	main.tip("fall_mark")
	return Flow.TEXT["fall_mark"] % [String(BondScript.PART_NAMES[part]).to_lower(), BondScript.Bonds.BONDS[id]["name"]]


## A stair climbed, or the tower left from the Proving (proving.gd): a
## fully soaked part may take its new mark now, Flow.STAIR_MARK's chance
## (never sure). At most one new mark a climb (the Regard's counts); not on
## the first climb before the Regard, nor for the Unbound (mark_ready_part),
## nor in a camp, the practice room or the arena. The usual mark moment
## (form_mark). `stair_mark_roll` (0..1) stands in for chance (tests).
## Returns the line to show ("" if none formed).
func stair_mark() -> String:
	if main.practice_or_arena() or main.in_camp or String(main.ending.regard_mark.get("id", "")) != "":
		return ""
	var part := mark_ready_part()
	if part == "":
		return ""
	var roll := stair_mark_roll if stair_mark_roll >= 0.0 else (1.0 if Engine.has_meta("sixfold_test") else randf())  # (tests roll only when they say how: no stray marks in other tests)
	if roll >= Flow.stair_mark_chance():
		return ""
	var id := form_mark(part, false)
	if id == "":
		return ""
	main.tip("stair_mark")
	return Flow.TEXT["stair_mark"] % [String(BondScript.PART_NAMES[part]).to_lower(), BondScript.Bonds.BONDS[id]["name"]]


## Winning the Proving (proving.gd): one of your marks grows (profile.gd
## PROVING_GROWTH), the one whose body part you used most this climb (not
## past its last step). Returns a line.
func proving_raise() -> String:
	var best := ""
	var most := -1.0
	for part in main.profile.bonds:
		if ProfileScript.step_for_xp(float(main.profile.bonds[part]["xp"])) >= ProfileScript.STEP_XP.size():
			continue
		var used := float(main.climb_soak.get(part, 0.0))
		if used > most:
			most = used
			best = part
	if best == "":
		return ""
	var got: Dictionary = main.profile.proving_gift(best)
	if got.is_empty():
		return ""
	main._give_bonds()
	main.profile.save()
	var name: String = BondScript.Bonds.BONDS[main.profile.bonds[best]["id"]]["name"]
	if bool(got["up"]):
		return ProvingScript.TEXT["gift_step"] % [name, int(got["step"])]
	if float(got["grown"]) <= 0.0:
		return ProvingScript.TEXT["gift_faint"] % name
	return ProvingScript.TEXT["gift"] % [name, int(round(float(got["grown"])))]


## An unmarked part at least Flow.EARNED "near" of the way to a mark ("" if none).
func _near_full_part() -> String:
	var need: float = ProfileScript.NEW_MARK_SOAK * ProfileScript.MARK_FULL * float(Flow.EARNED["near"])
	for pt in BondScript.Bonds.PARTS:
		if not main.profile.bonds.has(pt) and float(main.profile.soak.get(pt, 0.0)) >= need:
			return pt
	return ""


## The Entity on a mark's high steps (mark_ascent.gd), the first time a mark
## reaches them: step 6 (rank IV and what follows), then step 12 (the Zenith).
func _high_step_tips() -> void:
	if UnboundRun.Unbound.is_on(main.profile):
		return
	var top := 0
	for part in main.profile.bonds:
		top = maxi(top, ProfileScript.step_for_xp(float(main.profile.bonds[part]["xp"])))
	if top >= 12:
		main.tip("mark_zenith")
	elif top >= 6:
		main.tip("mark_high")


## Banks the essence gathered since the last stair, as every stair does
## (arrive, and leaving the tower from the Proving: proving.gd): the
## split (essence_flow.gd) into body,
## marks (each refilled and deepened by its use: mark_use.gd) and crystals,
## a secret bond's growth, forcing's strain fading, and, if `roll_mark`, a
## fully soaked part's chance to take its new mark (stair_mark). Adds the
## lines to `lines` (their kinds of event to `kinds`). True if a mark grew
## a step (or a Node a level).
func bank_stair(lines: Array, kinds: Dictionary, roll_mark := true) -> bool:
	# Bank the essence gathered on this floor, split three ways
	# (essence_flow.gd): your body, your marks, and crystals (a fixed share:
	# essence_flow.gd SPLIT). The stair's line says how much went where.
	# (A vessel takes none of it: it carries only core essence, vessel.gd.)
	for l in Vessel.wear_core_runes(main):  # (a worn core rune counts a floor down: vessel.gd)
		lines.append(l)
	main.loot.keep_worn()  # (what you wear is noted at every stair, so a climb cut short still brings it home: floor_loot.gd)
	var grown_from := growth_count()  # (a mark's step or a Node's level gained here gets its sound below)
	var poured: Dictionary = main.profile.pour(main.run_essence, main.run_soak, Train.condense_share())
	var keep: Dictionary = poured["keep"]
	var banked := float(poured["body"]) + float(poured["marks"]) - float(poured.get("over", 0.0))  # (what went into you: not what your marks or Nodes couldn't take)
	for part in poured.get("refilled", {}):
		if main.player.bonds.has(part):  # (what each mark used comes back into its pool: mark_use.gd)
			var rb = main.player.bonds[part]
			rb.essence = minf(rb.capacity(), rb.essence + float(poured["refilled"][part]))
	if not Array(poured.get("deepened", [])).is_empty():
		main.tip("mark_deepen")  # (the first time a mark deepens by use: the Entity explains)
	if float(poured["total"]) > 0.0:
		var said := split_line(poured)
		lines.append(said)
		kinds[said] = "banked"
		main.profile.note("essence", banked)
		if not GuideScript.told("bank"):
			if main.tip("bank"):
				GuideScript.also_told("split")  # (the first stair's tip already says how it splits)
		else:
			main.tip("split")  # (a climber from before the split hears how it works now)
	for l in lines:
		if not kinds.has(l):
			kinds[l] = "rest"
	var grew: Array = SecretBonds.on_bank(main.profile, keep, main.run_flow, main.profile.path)  # (a secret bond grows from what's banked)
	grew.append_array(poured["lines"])
	if not Array(poured.get("why", [])).is_empty() and not Charms.reader(main).is_empty():
		grew.append_array(poured["why"])  # (a worn mark reader, the Well-Glass charm, says why a mark grew little: charms.gd USES "reader")
		main.tip("mark_reader")
	grew.append_array(Strain.stair(main.profile))  # (a Burned or Paralyzed part heals a step, a Strained one eases: strain.gd)
	Strain.apply(main)
	if _near_full_part() != "" and not main.first_climb and not UnboundRun.Unbound.is_on(main.profile):
		main.tip("earned_mark")  # (a part nearly full: the Entity hints at the sealed doors and the Warden's question)
	if roll_mark:
		var sm := stair_mark()  # (a fully soaked part may take its mark now: essence_flow.gd STAIR_MARK)
		if sm != "":
			grew.append(sm)
	for l in grew:
		kinds[l] = "mark"
	lines.append_array(grew)
	var grew_step := growth_count() > grown_from
	_high_step_tips()  # (a mark at step 6, or its Zenith: the Entity explains, the first time)
	main.run_essence = {}
	main.run_soak = {}
	main.soak_worn = {}  # (the stair starts each part's fading again: part_soak.gd)
	for l in main.secrets.bank_flow():
		kinds[l] = "banked"
		lines.append(l)
	return grew_step
