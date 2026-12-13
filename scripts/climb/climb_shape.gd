extends Node2D
## The climb's shape (main.gd owns one: `main.climb_shape`): what makes a
## climb a climb from floor 1 to the summit.
##
## THE FIRST CLIMB is a normal climb. Reaching floor REGARD "floor" (3) on it
##   opens with the Regard: the tower's guardian (its beast) takes notice and
##   the body part you used most takes its first mark, at full strength (the
##   fracture's glimpse, the Makers, the accept-or-refuse offer first). Then
##   the climb simply goes on, marked (go_on): the camp after floor 3, the
##   floors above. (It was floor 6; most climbers stopped at floors 3 or 4 and
##   never saw it.)
## THE GUARDIAN'S EXIT stays with the Proving: arriving on its floor (6) on
##   the climb that took the Regard, the guardian offers a way out before the
##   Proving: leave for the train with your mark, or climb on (EXIT cards).
##   Later climbs have the Proving alone.
## A DEATH BEFORE THE REGARD still brings it, but the mark is faint, its
##   strength scaled by the highest floor reached (DEATH_MARK: 50% on floor 1,
##   75% on floor 2, full from floor 3). A faint mark is weaker and dearer
##   until it has soaked up its debt (profile.gd add_bond), as before.
## FALLS BELOW FLOOR 6 are allowed (the ways down); once the Proving is won
##   on a climb, floor 6 is an ordinary floor again, unless you choose the
##   harder Lethal Proving (LETHAL cards, on arriving there).
## THE STAIR'S BARRIER: on arriving at a floor, a barrier forms across its
##   stair (BARRIER): on floors 1 to 6 an iron GATE that takes "window"
##   seconds to close ("first_window" on floor 1, much quicker; roll under
##   it before then and you slip past); on
##   floors 7 to 12 a WARD of light, fully up within its "window", that only
##   the essence of the tower's own marks can break (a spell of that essence,
##   a weapon or an item of it), and it's hard. A gate breaks to weapons, bare
##   fists and spells. Slipping past or breaking a barrier skips the floor's
##   task, and the tower answers with a HORDE ("horde" monsters); the stair
##   opens once it has fallen. A climber with no mark who does it becomes
##   Unbound on the spot (the guardian refuses them); a marked climber who has
##   done it SLIPS "maker_every" times in all (every climb counted) is
##   confronted by a Maker once the horde is beaten (makers.gd, CONFRONT).
##   The floor bot and the tests never roll into a barrier; tests turn
##   barriers on themselves (`barriers_on`, off in tests like the Proving).
## CAMPS: Items.CAMP_AFTER (after floors 3, 6 and 9), three cards each.
## THE STORY'S SCENES (story_scenes.gd): after the third guardian's summit
##   the Makers' plea, after the sixth the final meeting and its choice
##   (story_view.gd, start_story / end_story).
## THE ENDING: once all six guardians have been beaten, the final meeting
##   plays after the summit's victory, then the ending (its pages for the
##   choice: story_scenes.gd ENDINGS; ENDING here only when the scenes are
##   off), then the same climber plays on.
##
## Every word and number is here, in data, easy to rename or retune.

const UI := preload("res://scripts/ui/ui.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Floors := preload("res://scripts/world/floors.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Unbound := preload("res://scripts/growth/unbound.gd")
const Story := preload("res://scripts/story/story_scenes.gd")
const StairSeal := preload("res://scripts/climb/stair_seal.gd")
const Fracture := preload("res://scripts/story/fracture.gd")

## The first Regard opens this floor of the first climb (the one place that
## says which: everything else asks regard_floor()).
static var REGARD := {"floor": 3}
## A mark from a death before the Regard: "base" strength on floor 1, then
## "per_floor" more for each floor higher (the highest reached this climb),
## at most 1.0 (a full mark): 50% on floor 1, 75% on floor 2, full on 3.
static var DEATH_MARK := {"base": 0.5, "per_floor": 0.25}
## The stair's barrier on each range of floors (inclusive). "window": seconds
## until it's fully up (a gate can be rolled under until then; a ward
## slipped through); "first_window": the window on the range's first floor
## instead (floor 1's gate is quick: the first room of a climb shouldn't
## hang a long countdown over its stair). "hp": how much breaking it takes
## (STRIKE). "horde": monsters the tower sends when it's slipped past or broken.
static var BARRIER := {
	"gate": {"from": 1, "to": 6, "window": 30.0, "first_window": 10.0, "hp": 12.0, "horde": 6, "name": "The gate"},
	"ward": {"from": 7, "to": 12, "window": 15.0, "hp": 12.0, "horde": 12, "name": "The ward"},
}
## What each blow is worth against a barrier. A gate: a melee strike (bare
## fists too) "blow", a finisher "heavy", a spell "spell". A ward: only the
## tower's own essence: a spell of it "ward_spell", a weapon of it "ward_blow"
## ("ward_heavy" a finisher), an item of it "ward_item". A blow counts only
## when it struck no foe (a swing at the barrier itself). "reach": how close
## a strike must be (px past the climber's own reach); "spell_reach": a cast.
static var STRIKE := {"blow": 1.0, "heavy": 2.0, "spell": 2.0, "ward_spell": 3.0, "ward_blow": 1.0, "ward_heavy": 2.0, "ward_item": 4.0,
	"reach": 30.0, "spell_reach": 240.0}
## Slips (slipped past or broken) that bring a Maker to a climber (marked or Unbound),
## counted over every climb; which Maker comes.
static var SLIPS := {"maker_every": 3, "maker": "towers"}
## The Maker's confrontation (makers.gd start_meeting, maker_view.gd):
## PLACEHOLDER words. "toll": the share of your unbanked
## essence it takes if you defy it.
static var CONFRONT := {
	"speech": ["Three times now you have gone under my stairs instead of up them.", "I built the barriers to be earned, climber. Not avoided.", "Tell me why I should not close every stair to you."],
	"speech_unbound": ["Three times now you have broken my stairs, and no guardian holds your leash.", "You take the wells raw, as we once did. I came to see what you are becoming.", "Tell me why I should not close every stair to you."],
	"answers": [
		{"id": "keep", "text": "I will keep the tower's rules.", "placeholder": false},
		{"id": "defy", "text": "The stair is mine to take.", "placeholder": false},
	],
	"keep_reply": ["Then keep them. I will be watching the stairs."],
	"defy_reply": ["Then pay for each one, as you have paid today."],
	"keep_line": "It lets you go. It will remember.",
	"defy_line": "It takes %d of the essence you carry.",
	"defy_none": "It finds nothing to take, and lets you go.",
	"toll": 0.5,
}
## The ending's plain page, shown only when there is no choice to tell
## (the story's scenes off: story_scenes.gd has the real pages), and the
## words under the last page and its prompt.
static var ENDING := {
	"title": "The Six Guardians",
	"lines": [
		"All six guardians have been beaten.",
		"All six wells run wild.",
		"The climber's story goes on.",
	],
	"after": "You keep climbing. The towers still stand.",
	"go_on": "to keep climbing",
}
## Everything else the climb's shape says.
static var TEXT := {
	"first_title": "YOUR FIRST CLIMB",
	"first_lines": ["You bear no mark.", "Reach floor %d: %s is watching."],
	"regard_lines_top": ["You reached floor %d. %s has watched you climb.", "Essence takes hold in your %s.", "You bear the %s mark.", "%s: %s."],
	"regard_lines_fell": ["You fell on floor %d, but %s was watching.", "Essence takes hold in your %s, faintly: %d%% strength.", "You bear a faint %s mark.", "It grows to full strength once it has soaked up more essence."],
	"regard_lines_fell_full": ["You fell on floor %d, but %s was watching.", "Essence takes hold in your %s.", "You bear the %s mark.", "%s: %s."],
	"prompt_next": "to begin your next climb",
	"prompt_on": "to go on",
	"exit_title": "THE GUARDIAN WAITS",
	"exit_lines": ["%s offers you a way out. Leave now with your mark, or climb on.", "The Proving is next, on this floor."],
	"leave_name": "Leave with the mark",
	"leave_desc": "Down to the train with your %s. What you carry comes home with you.",
	"leave_desc_none": "Down to the train. What you carry comes home with you.",
	"leave_note": "the climb ends here",
	"climb_name": "Climb on",
	"climb_desc": "Face the Proving on this floor, then the floors above, to the summit.",
	"climb_note": "a fall from here on is a fall",
	"climbed_on_title": "CLIMB ON",
	"goes_on": "Marked, the climb goes on. The Proving waits on floor %d.",
	"goes_on_unbound": "Unbound, the climb goes on. The Proving waits on floor %d.",
	"lethal_title": "FLOOR 6 AGAIN",
	"lethal_lines": ["You have already won the Proving on this climb.", "Pass by, or take the Lethal Proving: harder, for a greater prize."],
	"pass_name": "Pass by",
	"pass_desc": "An ordinary floor. The Proving won't ask again this climb.",
	"lethal_name": "The Lethal Proving",
	"lethal_desc": "Only the Lethal door opens. Die beyond it and the climb ends.",
	"lethal_note": "for a greater prize",
	"gate_forming": "The stair's gate closes in %d seconds.",
	"ward_forming": "A ward rises over the stair: up in %d seconds.",
	"gate_label": "Closing: roll under",
	"ward_label": "Rising: roll through",
	"gate_up": "The gate is shut",
	"ward_up": "The ward holds",
	"caught": "The gate catches you. Roll again to slip past.",
	"caught_ward": "The ward throws you back. Roll again to slip through.",
	"holds": "It holds",
	"drinks": "It drinks the blow: only %s essence breaks this ward",
	"crack": "It cracks",
	"slipped_title": "YOU SLIPPED PAST",
	"broke_title": "THE BARRIER BREAKS",
	"horde_line": "The tower sends a horde: %d of its creatures.",
	"horde_stair": "The stair opens when the horde has fallen.",
	"horde_left": "Horde: %d left",
	"horde_done_title": "THE HORDE HAS FALLEN",
	"horde_done": "The stair opens. The floor's task is skipped.",
	"refused_lines": ["You slipped past the tower's barrier with no mark.", "%s will not mark you.", "You are Unbound.", "Banked essence fills your six body parts raw."],
}

var main
## The stair's barrier on this floor ({} if none): kind, t, window, hp, dmg,
## state (forming, up, open, slipped, broken), rect, shudder.
var bar := {}
var horde: Array = []
var horde_total := 0
var maker_due := false  # the horde of a third slip: a Maker once it falls
var refusing := false  # a slip with no mark: the refusal shows, the horde waits
var top_floor := 0  # the highest floor reached this climb (the death mark's scale)
var exit_due := false  # the Regard was reached this climb: the guardian's exit waits on the Proving's floor
var exit_part := ""  # the body part the Regard marked (the exit's leave card names its mark)
var left_at_exit := false  # left at the guardian's exit: the climb ends survived (climb_end.gd end_regard)
var _held_banner := {}  # the floor's own banner, put back once the Regard is over
var barriers_on := not Engine.has_meta("sixfold_test")  # (off in tests unless a test turns them on)
var ending_view: Control = null
var story_view: Control = null  # the Makers' plea or the final meeting (story_view.gd)
var final_deferred := false  # "Not yet" at the final meeting: it waits for another summit
var _ending_frame := -1
var _light := -1
var over: Node2D  # drawn over the darkness: the barrier's timer and words
var bar_node: Node2D  # drawn over the darkness, under `over`: the barrier itself, at the stair seal's weight (stair_seal.gd)
var drawn := Rect2()  # where the barrier was last drawn (empty: nothing on screen; tests check it sits on the stair)


func _ready() -> void:
	z_index = -2  # (the gate's shadow on the floor; the rest is drawn over the darkness)
	bar_node = Node2D.new()
	bar_node.z_as_relative = false
	bar_node.z_index = 44
	bar_node.draw.connect(_draw_bar)
	add_child(bar_node)
	over = Node2D.new()
	over.z_as_relative = false
	over.z_index = 44
	over.draw.connect(_draw_over)
	add_child(over)


# --- the first Regard and the death mark -------------------------------------------------

static func regard_floor() -> int:
	return int(REGARD["floor"])


## The strength of a first mark taken in a death on floor `n` (0.5 to 1.0).
static func death_strength(n: int) -> float:
	return clampf(float(DEATH_MARK["base"]) + float(DEATH_MARK["per_floor"]) * float(maxi(n, 1) - 1), 0.0, 1.0)


## The floor the death mark is scaled by: the highest reached this climb.
func reached() -> int:
	return maxi(top_floor, main.floor_num)


## The Regard's words (hud.gd draws them): reached, or fallen with its strength.
func regard_lines(rg: Dictionary, info: Dictionary, part_name: String) -> Array:
	var beast: String = main.beast_name()
	var on_floor := int(rg.get("floor", main.floor_num))
	if rg.get("fell", false):
		var s := float(rg.get("strength", 0.75))
		if s >= 1.0:
			var full: Array = TEXT["regard_lines_fell_full"]
			return [full[0] % [on_floor, beast], full[1] % part_name, full[2] % info["name"], full[3] % [info["spells"][0]["name"], main.BondScript.PART_FILLS[rg["part"]]]]
		var fell: Array = TEXT["regard_lines_fell"]
		return [fell[0] % [on_floor, beast], fell[1] % [part_name, int(round(s * 100.0))], fell[2] % info["name"], fell[3]]
	var top: Array = TEXT["regard_lines_top"]
	var said: Array = [top[0] % [on_floor, beast.capitalize()], top[1] % part_name, top[2] % info["name"], top[3] % [info["spells"][0]["name"], main.BondScript.PART_FILLS[rg["part"]]]]
	if rg.has("glimpse"):
		said.append_array(Fracture.charge(beast.capitalize()))  # (after the glimpse: the guardian's charge)
	return said


## Under the Regard: what dismissing it leads to.
func regard_prompt(rg: Dictionary) -> String:
	return String(TEXT["prompt_on"] if rg.get("goes_on", false) or rg.get("mid", false) else TEXT["prompt_next"])


## A stair has brought you to a new floor (main.gd _arrive, after its banner):
## floor 3 of the first climb opens with the Regard; the Proving's floor on
## that climb opens with the guardian's exit; the Proving's floor again after
## a won Proving offers the Lethal one.
func after_arrive() -> void:
	if main.first_climb and main.floor_num == regard_floor() and main.regard.is_empty() and not main.in_camp:
		_held_banner = main.banner.duplicate(true)  # (the floor's own banner: back once the Regard is over, go_on)
		main.ending.begin_regard(false)
		return
	if exit_due and main.floor_num == int(Towers.PROVING["floor"]) and main.regard.is_empty() and not main.in_camp:
		exit_due = false
		_offer_exit()  # (the climb that took the Regard: leave with the mark, or face the Proving)
		return
	if Story.enabled() and Story.plea_due(main.profile) and not main.first_climb and not main.in_camp and main.regard.is_empty():
		start_story("plea")  # (the third guardian's summit was missed: the plea comes at this stair)
		return
	if maker_owed():
		main.profile.record["maker_owed"] = 0.0
		main.profile.save()
		confront()  # (a burned-out mark brought the third slip: mark_use.gd burn_out)
		return
	_offer_lethal()


## True when a Maker is owed a visit at this stair: a burned-out mark counted
## as the third slip (mark_use.gd burn_out), and nothing else is under way.
func maker_owed() -> bool:
	var prof = main.profile
	return prof != null and prof.count("maker_owed") > 0 and not main.first_climb and not Unbound.is_on(prof) and not main.in_camp and main.regard.is_empty()


## main.gd end_regard asks first: true if this handled it (the guardian's
## exit, a slip's refusal ending, the ending), so the climb doesn't end yet.
func before_leaving() -> bool:
	if Engine.get_process_frames() == _ending_frame:
		return true  # (the press that closed the ending: once is enough)
	if ending_view != null or story_view != null:
		return true
	var rg: Dictionary = main.regard
	if not rg.is_empty() and rg.get("mid", false):
		_resume_after_refusal()
		return true
	if not rg.is_empty() and rg.get("goes_on", false) and not main.camp_choosing:
		go_on()  # (the Regard reached: the climb goes on, marked; the exit waits on the Proving's floor)
		return true
	if not main.victory.is_empty() and Story.enabled() and Story.plea_due(main.profile):
		start_story("plea")  # (the third guardian beaten: the Makers ask the climber to stop)
		return true
	if not main.victory.is_empty() and ending_due() and not final_deferred:
		if Story.enabled():
			start_story("final")  # (the final meeting and its choice, then the ending)
		else:
			show_ending()
		return true
	return false


## The guardian's exit, on the Proving's floor of the climb that took the
## Regard (after_arrive): leave for the train with the mark, or climb on.
func _offer_exit() -> void:
	var lines: Array = TEXT["exit_lines"].duplicate()
	lines[0] = lines[0] % main.beast_name().capitalize()
	main.camp = {"stage": "exit", "choices": ["exit:leave", "exit:climb"], "title": TEXT["exit_title"], "lines": lines, "t": 0.0}
	main.camp_choosing = true
	main.card_focus = 1
	main.player.set_physics_process(false)
	for e in main.enemies():
		e.set_physics_process(false)
	main.tip("regard_exit")
	main.sfx("cards", 1.0, -2.0)


func _offer_lethal() -> void:
	var pv = main.proving
	if pv == null or not pv.enabled or not pv.won_climb or main.floor_num != int(Towers.PROVING["floor"]) or pv.on or main.in_camp or not pv.lethal_open():
		return
	main.camp = {"stage": "lethal_again", "choices": ["lethal:pass", "lethal:take"], "title": TEXT["lethal_title"], "lines": TEXT["lethal_lines"], "t": 0.0}
	main.camp_choosing = true
	main.card_focus = 0
	main.player.set_physics_process(false)
	main.tip("lethal_again")
	main.sfx("cards", 1.0, -2.0)


## A card on the exit or Lethal choice (main.gd camp_card).
func card(pick: String) -> Dictionary:
	match pick:
		"exit:leave":
			var id := String(main.profile.bonds.get(exit_part, {}).get("id", "")) if main.profile != null else ""
			var bonds = main.BondScript.Bonds
			var desc: String = TEXT["leave_desc"] % (String(bonds.BONDS[id]["name"]) + " mark") if bonds.BONDS.has(id) else String(TEXT["leave_desc_none"])
			return {"name": TEXT["leave_name"], "desc": desc, "color": UI.GOLD, "item": "", "note": TEXT["leave_note"]}
		"exit:climb":
			return {"name": TEXT["climb_name"], "desc": TEXT["climb_desc"], "color": Color(0.62, 0.52, 0.95), "item": "", "note": TEXT["climb_note"]}
		"lethal:pass":
			return {"name": TEXT["pass_name"], "desc": TEXT["pass_desc"], "color": UI.GOLD, "item": ""}
		"lethal:take":
			return {"name": TEXT["lethal_name"], "desc": TEXT["lethal_desc"], "color": Color(0.95, 0.22, 0.18), "item": "", "note": TEXT["lethal_note"]}
	return {"name": "?", "desc": "", "color": Color.WHITE, "item": ""}


## A card taken (main.gd choose_camp).
func choose(i: int) -> void:
	var pick: String = main.camp["choices"][i]
	main.camp_choosing = false
	main.camp = {}
	match pick:
		"exit:leave":
			leave_at_exit()
		"exit:climb":
			climb_on()
		"lethal:pass":
			main.player.set_physics_process(true)
		"lethal:take":
			main.proving.lethal_only = true
			main._start_floor(main.floor_num)
			main.banner = main.proving.arrival_banner([])
			main.player.set_physics_process(true)
			main.sfx("on_guard", 0.8, 0.0, 0.0)


## Leaving at the guardian's exit (the Proving's floor of the climb that
## took the Regard): the climb ends as a survived one (paid, the belt into
## crystals, the pack and what you wear come home), then the heirloom and
## the train (climb_end.gd end_regard).
func leave_at_exit() -> void:
	left_at_exit = true
	main.ending.pay_climb()
	main.profile.climbs += 1
	main.loot.break_belt()
	main.loot.bring_pack_home()
	main.Vessel.bring_home(main)
	main.profile.save()
	main.ending.end_regard()


## The Regard reached and dismissed (before_leaving): the climb goes on as a
## marked one (or an Unbound one, refused), with the floor's own banner back
## and the guardian's exit waiting on the Proving's floor.
func go_on() -> void:
	exit_part = String(main.regard.get("part", ""))
	exit_due = true
	main.regard = {}
	main.first_climb = false
	main._give_bonds()  # (the new mark on its button, or the Unbound's techniques)
	main.player.set_physics_process(true)
	for e in main.enemies():
		e.set_physics_process(true)
	var line := String(TEXT["goes_on_unbound" if Unbound.is_on(main.profile) else "goes_on"]) % int(Towers.PROVING["floor"])
	var held := _held_banner
	_held_banner = {}
	if held.is_empty():
		main.banner = {"title": TEXT["climbed_on_title"], "lines": [line], "t": 4.0}
	else:
		held["lines"] = [line] + Array(held.get("lines", []))
		held["t"] = maxf(float(held.get("t", 0.0)), 4.5)
		main.banner = held
	main.tip("regard_climb_on")
	if Unbound.is_on(main.profile):
		main.tip("unbound_cast")
	else:
		main.tip("casting")  # (the first mark's button: how to cast, as a climb with marks begins)
		main.tip("abilities")
	main.sfx("equip_sword", 0.8, -2.0, 0.0)
	if main.floor_num == int(Towers.PROVING["floor"]) and not main.in_camp:
		exit_due = false
		_offer_exit()  # (REGARD "floor" set to the Proving's own floor in the Data editor: the exit at once)


## Climbing on at the guardian's exit: into the Proving.
func climb_on() -> void:
	main.banner = {}
	main.player.set_physics_process(true)
	for e in main.enemies():
		e.set_physics_process(true)
	if main.proving != null and main.proving.on:
		main.banner = main.proving.arrival_banner([])
		main.GuideScript.moment("proving", "proving")
	else:
		main.banner = {"title": TEXT["climbed_on_title"], "lines": [String(TEXT["climb_desc"])], "t": 3.0}
	main.sfx("equip_sword", 0.8, -2.0, 0.0)


# --- every floor: the barrier ------------------------------------------------------------

## The barrier's kind on floor `n` ("" for none).
static func kind_for(n: int) -> String:
	for k in BARRIER:
		if n >= int(BARRIER[k]["from"]) and n <= int(BARRIER[k]["to"]):
			return k
	return ""


## The barrier's window on floor `n` (seconds until it's fully up): its
## range's "first_window" on the range's first floor, if it has one (floor
## 1's quick gate), else its "window". 0 on a floor with no barrier.
static func window_for(n: int) -> float:
	var k := kind_for(n)
	if k == "":
		return 0.0
	var d: Dictionary = BARRIER[k]
	if n == int(d["from"]) and d.has("first_window"):
		return float(d["first_window"])
	return float(d["window"])


## A new floor has been built (main.gd _start_floor, at its end).
func setup_floor(plan: Dictionary) -> void:
	if not main.in_camp:
		top_floor = maxi(top_floor, main.floor_num)
	_clear()
	if not barriers_on or main.in_camp or plan.is_empty() or plan.get("proving", false) or plan.get("summit", false) or plan.has("try_room") \
			or main.practice_or_arena() or main.stair_open:
		return
	var k := kind_for(main.floor_num)
	if k == "":
		return
	var d: Dictionary = BARRIER[k]
	var sp: Vector2 = main.stair_pos
	bar = {"kind": k, "t": 0.0, "window": window_for(main.floor_num), "hp": float(d["hp"]), "dmg": 0.0, "state": "forming",
		"rect": Rect2(sp + Vector2(-40.0, -30.0), Vector2(80.0, 52.0)), "shudder": 0.0, "said": false}
	if main.lighting != null:
		_light = main.lighting.add_light(sp + Vector2(0, 10), 120.0, color(), 0.5, 0.12)  # (a soft glow: with the stair's own light a stronger one washed the gate out)
	if main.room_view != null:
		main.room_view.seal_tick(0.0)  # (the stair shows the barrier at once: stair_seal.gd)
	_redraw_bar()


## A new climb (main.gd _note_climb_start): the death mark's floor starts over.
func new_climb() -> void:
	top_floor = 0
	exit_due = false
	exit_part = ""
	left_at_exit = false
	_held_banner = {}
	maker_due = false
	refusing = false


func _clear() -> void:
	bar = {}
	horde.clear()
	horde_total = 0
	refusing = false
	if _light >= 0 and main.lighting != null:
		main.lighting.remove_light(_light)
	_light = -1
	if main != null and main.room_view != null:
		main.room_view.stair_barred = false
	# Wipe the last floor's gate or ward off the screen at once. (It's only
	# redrawn while a barrier stands, so on a floor with none, a camp, the
	# practice room, the arena, the Proving or the summit, the old picture
	# would linger where the last floor's stair had been.)
	_redraw_bar()


## Redraws the barrier and its words.
func _redraw_bar() -> void:
	queue_redraw()
	if over != null:
		over.queue_redraw()
	if bar_node != null:
		bar_node.modulate.a = _bar_weight()
		bar_node.queue_redraw()


## How much of the barrier shows: the stair seal's weight for it (it fades as
## the next lock comes in once it lifts or breaks: stair_seal.gd).
func _bar_weight() -> float:
	if main == null or main.room_view == null:
		return 1.0
	return float(main.room_view.seal_mix.get("barrier", 1.0))


## The barrier's colour: iron for a gate, the tower's essence for a ward.
func color() -> Color:
	if bar.get("kind", "gate") == "ward":
		return StairSeal.ward_color(String(main.tower_data().get("essence", "air")))  # (saturated: an Iron or Air ward washed out to white)
	return Color(0.62, 0.6, 0.66)


## The words to show as the floor's banner comes up (main.gd _arrive).
func arrival_line() -> String:
	if bar.is_empty():
		return ""
	return String(TEXT["gate_forming" if bar["kind"] == "gate" else "ward_forming"]) % int(ceil(float(bar["window"])))


## True while the horde stands: the stair waits for it (main.gd's stair check).
func horde_live() -> bool:
	for e in horde:
		if is_instance_valid(e) and not e.dead:
			return true
	return false


func lets_climb() -> bool:
	return not horde_live() and not refusing


func horde_left() -> int:
	return horde.filter(func(e): return is_instance_valid(e) and not e.dead).size()


func _physics_process(delta: float) -> void:
	if main == null or main.player == null:
		return
	if bar.is_empty():
		return
	var p = main.player
	var st: String = bar["state"]
	if bar["shudder"] > 0.0:
		bar["shudder"] = maxf(0.0, float(bar["shudder"]) - delta)
	_redraw_bar()
	if st in ["slipped", "broken"]:
		if not refusing and horde_total > 0 and not horde_live():
			_horde_fell()
		return
	if st == "open":
		return
	if main.stair_open:
		_open()
		return
	if main.climbing or main.camp_choosing or main.overlay_showing() or p.dead:
		return
	if st == "forming":
		bar["t"] = float(bar["t"]) + delta
		if not bar["said"]:
			bar["said"] = true
			main.tip("barrier_" + String(bar["kind"]))
		if float(bar["t"]) >= float(bar["window"]):
			bar["state"] = "up"
			_barrier_sound("up")
			main.shake(2.0)
			main.fx_text(main.stair_pos + Vector2(0, 54), String(TEXT["gate_up" if bar["kind"] == "gate" else "ward_up"]), color())
			return
	if _touching(p):
		if p.roll_t > 0.0 and bar["state"] == "forming":
			try_slip()
		else:
			_push_back(p)


func _touching(p) -> bool:
	return Rect2(bar["rect"]).grow(p.radius).has_point(p.global_position)


## Walking into the barrier: it holds you back (only a roll goes under).
func _push_back(p) -> void:
	var r: Rect2 = bar["rect"]
	p.global_position.y = maxf(p.global_position.y, r.end.y + p.radius + 1.0)
	p.reset_physics_interpolation()


## A roll into the forming barrier. The very first time ever, it only throws
## you back with a warning; after that you slip past. Returns true on a slip.
func try_slip() -> bool:
	if bar.is_empty() or bar["state"] != "forming" or main.stair_open:
		return false
	var prof = main.profile
	if prof.count("slip_warned") <= 0:
		prof.note("slip_warned")
		prof.save()
		_push_back(main.player)
		bar["shudder"] = 0.6
		main.fx_text(main.stair_pos + Vector2(0, 54), String(TEXT["caught" if bar["kind"] == "gate" else "caught_ward"]), color().lightened(0.3))
		main.sfx("hit_armor", 0.6, -2.0, 0.0)
		main.shake(3.0)
		main.tip("barrier_slip_warn")
		return false
	bar["state"] = "slipped"
	main.player.global_position = main.stair_pos
	main.player.reset_physics_interpolation()
	_barrier_sound("slip")
	main.shake(6.0)
	main.fx_burst(main.stair_pos + Vector2(0, 20), Vector2.UP, color(), 16, 160.0)
	_breached("slipped")
	return true


## A melee swing (player.gd _melee): against the barrier if it's in reach and
## the swing struck no foe.
func strike(from: Vector2, dir: Vector2, reach: float, arc_deg: float, heavy: bool, hits: int) -> void:
	if bar.is_empty() or hits > 0 or not bar["state"] in ["forming", "up"] or main.stair_open:
		return
	var kinds := weapon_kinds(main.player)
	var r: Rect2 = bar["rect"]
	var near := Vector2(clampf(from.x, r.position.x, r.end.x), clampf(from.y, r.position.y, r.end.y))
	var to := near - from
	if to.length() > reach + float(STRIKE["reach"]):
		return
	if to.length() > 4.0 and absf(dir.angle_to(to)) > deg_to_rad(maxf(arc_deg, 45.0)):
		return
	if bar["kind"] == "gate":
		_hurt(float(STRIKE["heavy" if heavy else "blow"]), near)
	elif String(main.tower_data().get("essence", "")) in kinds:
		_hurt(float(STRIKE["ward_heavy" if heavy else "ward_blow"]), near)
	else:
		_drinks(near)


## A spell cast or an item used (player.gd): `kind` its essence, from `pos`
## aimed along `aim` ("bond" or "item").
func offer(kind: String, pos: Vector2, aim: Vector2, how: String) -> void:
	if bar.is_empty() or not bar["state"] in ["forming", "up"] or main.stair_open:
		return
	var c: Vector2 = Rect2(bar["rect"]).get_center()
	var to := c - pos
	if to.length() > float(STRIKE["spell_reach"]):
		return
	if how == "bond" and to.length() > 40.0 and aim.dot(to.normalized()) < 0.6:
		return
	if bar["kind"] == "gate":
		if how == "bond":
			_hurt(float(STRIKE["spell"]), c)
		return
	if kind == String(main.tower_data().get("essence", "")):
		_hurt(float(STRIKE["ward_item" if how == "item" else "ward_spell"]), c)
	else:
		_drinks(c)


## The essences of the weapon in hand: a named piece's own, and its traits'.
static func weapon_kinds(p) -> Array:
	var out: Array = []
	if p == null:
		return out
	var g = p.weapon_rec()
	var n := Gear.named_id(g)
	if Gear.NAMED.has(n):
		out.append(String(Gear.NAMED[n].get("kind", "")))
	for tr in Gear.rec(g).get("traits", []):
		if Gear.TRAITS.has(tr):
			out.append(String(Gear.TRAITS[tr].get("kind", "")))
	return out


func _drinks(at: Vector2) -> void:
	bar["shudder"] = 0.25
	main.fx_text(at + Vector2(0, -30), String(TEXT["drinks"]) % Essence.display(String(main.tower_data().get("essence", "air"))), color())
	main.sfx("hit_armor", 1.3, -8.0, 0.0)
	main.tip("barrier_ward")


func _hurt(amount: float, at: Vector2) -> void:
	bar["dmg"] = float(bar["dmg"]) + amount
	bar["shudder"] = 0.35
	main.fx_burst(at, Vector2.UP, color(), 8, 160.0)
	main.shake(3.0)
	_barrier_sound("hit")
	if float(bar["dmg"]) >= float(bar["hp"]):
		bar["state"] = "broken"
		main.fx_burst(Rect2(bar["rect"]).get_center(), Vector2.ZERO, color(), 28, 260.0)
		main.light_flash(Rect2(bar["rect"]).get_center(), color(), 1.8, 1.6, 0.4)
		main.shake(7.0)
		_barrier_sound("broken")
		_breached("broken")
		return
	main.fx_text(at + Vector2(0, -30), String(TEXT["crack"]), color())
	main.tip("barrier_break")


## Slipped past or broken: the horde, and what it means for the climber.
func _breached(how: String) -> void:
	var prof = main.profile
	prof.note("slips")
	prof.save()
	var n := int(BARRIER[bar["kind"]]["horde"])
	var unmarked: bool = prof.bonds.is_empty() and not Unbound.is_on(prof)
	main.banner = {"title": String(TEXT["slipped_title" if how == "slipped" else "broke_title"]), "lines": [String(TEXT["horde_line"]) % n, String(TEXT["horde_stair"])], "t": 3.5, "pri": 2}
	main.note_event("task", String(TEXT["horde_line"]) % n)
	if unmarked:
		refuse_now()
		return
	if prof.count("slips") % int(SLIPS["maker_every"]) == 0:  # (marked and Unbound alike: the Makers watch rule-breakers)
		maker_due = true
		main.tip("barrier_maker_soon")
	spawn_horde(n)
	main.tip("barrier_horde")


## The tower's horde: `n` of the floor's creatures, awake, around the stair.
func spawn_horde(n: int) -> void:
	var weights: Dictionary = main.tower_data().get("weights", {})
	var centre: Vector2 = main.stair_pos + Vector2(0, 120)
	for i in n:
		var kind := Floors._pick(main.floor_num, 3.0, 99, weights)
		if kind == "":
			kind = "slime"
		var ring := 70.0 + 30.0 * float(i / 6)
		var at := centre + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / float(maxi(n, 1)) + 0.3 * float(i / 6)) * ring
		var e = main.spawn_enemy(kind, at)
		e.set_meta("add", "horde")  # (the tower's answer, not its spoils: a share of the essence, essence.gd ADDS)
		e.wake()
		horde.append(e)
		main.fx_burst(e.global_position, Vector2.UP, Color(0.75, 0.3, 0.3), 10, 140.0)
	horde_total += n
	main.foes_changed()
	main.sfx("on_guard", 0.9, 0.0, 0.0)
	main.shake(5.0)


## No mark yet, and the tower's barrier slipped: the guardian refuses you on
## the spot, and you are Unbound (unbound.gd become). The refusal shows
## first; the horde comes when it's dismissed.
func refuse_now() -> void:
	var prof = main.profile
	Unbound.become(prof)
	prof.regarded = true
	prof.save()
	main.first_climb = false
	main._give_bonds()
	refusing = true
	main.regard = {"fell": false, "part": "", "id": "", "refused": true, "mid": true, "t": 0.0, "dark": main.fade > 0.5, "lines": TEXT["refused_lines"]}
	Story.start_regard(main.regard, prof)  # (a climber's first Regard: the Makers watch the refusal)
	main.banner = {}
	main.player.set_physics_process(false)
	for e in main.enemies():
		e.set_physics_process(false)
	main.sfx("regard", 0.8, 0.0, 0.0)
	main.tip("barrier_unbound")


func _resume_after_refusal() -> void:
	main.regard = {}
	refusing = false
	main.player.set_physics_process(true)
	for e in main.enemies():
		e.set_physics_process(true)
	main.tip("unbound")
	spawn_horde(int(BARRIER[bar.get("kind", "gate")]["horde"]) if not bar.is_empty() else int(BARRIER["gate"]["horde"]))


## The horde is down: the stair opens (the floor's task skipped), and on a
## third slip a Maker comes.
func _horde_fell() -> void:
	horde_total = 0
	horde.clear()
	main.ward = false
	main.stair_open = true
	main.room_view.stair_open = true
	bar["state"] = "open"
	main.banner = {"title": TEXT["horde_done_title"], "lines": [TEXT["horde_done"]], "t": 3.0}
	main.sfx("clear", 0.9, -2.0, 0.0)
	main.fx_ring(main.stair_pos, color(), 80.0, 0.6, 4.0)
	if maker_due:
		maker_due = false
		confront()


## The Maker's confrontation (makers.gd start_meeting with `confront`).
func confront() -> void:
	if main.makers == null:
		return
	main.tip("barrier_maker")
	main.makers.start_meeting(String(SLIPS["maker"]), true)


## The confrontation's answer (makers.gd confront_answer): what happens.
func confront_answer(id: String) -> Dictionary:
	var out := {"good": id == "keep", "granted": "", "lines": [], "reply": "", "gains": {}}
	if id == "keep":
		out["reply"] = String(CONFRONT["keep_reply"][0])
		out["lines"].append(CONFRONT["keep_line"])
		return out
	out["reply"] = String(CONFRONT["defy_reply"][0])
	var carried := 0.0
	for k in main.run_essence:
		carried += float(main.run_essence[k])
	var take := floorf(carried * float(CONFRONT["toll"]))
	if take >= 1.0:
		main.SecretBonds.take_essence(main.run_essence, take)
		out["lines"].append(String(CONFRONT["defy_line"]) % int(take))
	else:
		out["lines"].append(CONFRONT["defy_none"])
	return out


## The stair opened the ordinary way (its task done): the barrier lifts.
func _open() -> void:
	bar["state"] = "open"
	main.sfx("chime", 1.0, -4.0, 0.0)


## The barrier's sounds (`what`: "up", "hit", "broken", "slip"), by kind: the
## iron gate thuds down in its stone frame with a clang, and its chains rattle
## (scenery: "slam" is only a beast's blow); the ward is the tower's essence,
## so it hums up, rings when struck and shatters like glass.
const BARRIER_SOUNDS := {
	"gate": {"up": [["stone_thud", 1.0, -2.0], ["hit_armor", 0.6, -8.0], ["step_chain", 0.55, -4.0]], "hit": [["hit_heavy", 0.7, -4.0]],
		"broken": [["stone_thud", 0.75, 0.0], ["hit_armor", 0.5, -4.0], ["step_chain", 0.45, -2.0]], "slip": [["stone_thud", 0.85, 0.0]]},
	"ward": {"up": [["use_ward", 0.8, 0.0]], "hit": [["form_shell", 1.2, -4.0]],
		"broken": [["glass_break", 0.6, 0.0], ["unmake", 0.8, -4.0]], "slip": [["use_ward", 1.2, -2.0], ["gust", 0.8, -6.0]]},
}


func _barrier_sound(what: String) -> void:
	var kind := "gate" if String(bar.get("kind", "gate")) == "gate" else "ward"
	for s in BARRIER_SOUNDS[kind].get(what, []):
		main.sfx(String(s[0]), float(s[1]), float(s[2]), 0.0)


# --- the ending --------------------------------------------------------------------------

## True when every tower's guardian has been beaten and the ending hasn't played.
func ending_due() -> bool:
	var prof = main.profile
	if prof == null or prof.count("ending") > 0:
		return false
	var by: Dictionary = prof.record.get("beasts_by", {})
	for tid in Towers.ORDER:
		if int(by.get(tid, 0)) <= 0:
			return false
	return true


## The Makers' council (story_view.gd): "plea" or "final". The game pauses.
func start_story(kind: String) -> void:
	if story_view != null or ending_view != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 9  # over the HUD and the touch buttons, under the menu (10)
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	main.add_child(layer)
	story_view = load("res://scripts/story/story_view.gd").new()
	story_view.main = main
	story_view.shape = self
	story_view.kind = kind
	layer.add_child(story_view)
	if main.player != null:
		main.player.velocity = Vector2.ZERO
	get_tree().paused = true
	main.sfx("maker_meeting", 1.0, 0.0, 0.0)


## The council over (story_view.gd finish): the Entity's word on the plea's
## answer; the final meeting's choice goes on to the ending ("Not yet":
## the summit's flow goes on, and the meeting waits for another summit).
func end_story(kind: String, id: String) -> void:
	if story_view == null:
		return
	var layer = story_view.get_parent()
	story_view.queue_free()
	if layer != null:
		layer.queue_free()
	story_view = null
	get_tree().paused = false
	main.tip("story_" + kind)  # (the Entity explains it, the first time)
	if kind == "plea" and id != "":
		main.story("plea_" + id)  # (its next line follows the answer: entity.gd STORY)
	if kind == "final" and id in ["ascend", "fight"]:
		show_ending()
		return
	if kind == "final":
		final_deferred = true
	if not main.victory.is_empty():
		main.ending.end_regard()  # (the summit's flow goes on: the heirloom, the train)
		_ending_frame = Engine.get_process_frames()


func show_ending() -> void:
	if ending_view != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 9
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	main.add_child(layer)
	ending_view = EndingView.new()
	ending_view.shape = self
	layer.add_child(ending_view)
	get_tree().paused = true
	main.tip("ending")
	main.sfx("summit_win", 0.7, 0.0, 0.0)


## The ending dismissed: kept as seen, and the summit's flow goes on (the heirloom, the train).
func end_ending() -> void:
	if ending_view == null:
		return
	main.profile.note("ending")
	main.profile.save()
	var chose := Story.choice(main.profile)
	if chose != "":
		main.story("after_" + chose)  # (the Entity's word on it, once: entity.gd STORY)
		main.tip("story_" + chose)
	var layer = ending_view.get_parent()
	ending_view.queue_free()
	if layer != null:
		layer.queue_free()
	ending_view = null
	get_tree().paused = false
	main.ending.end_regard()
	_ending_frame = Engine.get_process_frames()


class EndingView extends Control:
	## The ending, page by page (story_scenes.gd ending_pages: the choice, the
	## Entity's truth, what comes after), each a picture over its words; the
	## plain ENDING page when there's no choice. A page stays until Enter,
	## Space, A, a click or a tap turns it (never a timer): a fresh press,
	## after a moment (story_scenes.gd WAIT); one while its words still fade
	## in shows them all. Skip (the corner, or Esc) ends it.
	var shape
	var t := 0.0
	var clock := 0.0
	var page := 0
	var pages: Array = []
	var _us := 0
	var _touch_ok := false  # a touch came down on this page (only its lift turns it)

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_us = Time.get_ticks_usec()
		pages = shape.Story.ending_pages(shape.main.profile)
		if pages.is_empty():
			pages = [{"title": String(shape.ENDING["title"]), "lines": shape.ENDING["lines"], "scene": "ring", "key": "plain"}]

	func lines() -> Array:
		return pages[page]["lines"]

	func last() -> bool:
		return page >= pages.size() - 1

	func ready_to_go() -> bool:
		return t > words_in()

	## When every word of the page is in.
	func words_in() -> float:
		return 1.2 + float(lines().size()) * 0.6

	## Turns the page (or ends the ending on the last one); a press while its
	## words still fade in shows them all first.
	func next() -> void:
		if t < float(shape.Story.WAIT["press_after"]):
			return
		if not ready_to_go():
			t = words_in() + 0.01
			return
		if last():
			shape.end_ending()
			return
		page += 1
		t = 0.0
		_touch_ok = false
		if shape.main.audio != null:
			shape.main.audio.story_gong()  # (the gong rings only as the scene changes)

	func _process(_d: float) -> void:
		var now := Time.get_ticks_usec()
		var dt := minf((now - _us) / 1000000.0, 0.1)
		t += dt
		clock += dt
		_us = now
		queue_redraw()
		if shape.main.menu_open():
			return
		if Input.is_action_just_pressed("ui_cancel"):
			shape.end_ending()
		elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("attack"):
			next()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch and event.pressed:
			_touch_ok = true
			accept_event()
			return
		var tap: bool = (event is InputEventScreenTouch and not event.pressed and _touch_ok) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
		if not tap:
			return
		accept_event()
		if pages.size() > 1 and skip_rect().has_point(event.position):
			shape.end_ending()
		else:
			next()

	func skip_rect() -> Rect2:
		var vs := get_viewport_rect().size
		var sm := vs.y < 520.0
		var w := 74.0 if not sm else 60.0
		return Rect2(Vector2(vs.x - w - 12.0, 10.0), Vector2(w, 30.0 if not sm else 26.0))

	## Where the words of a page end (tests: it must fit above the prompt).
	func words_bottom(vs: Vector2, pg := -1) -> float:
		var p: Dictionary = pages[page if pg < 0 else pg]
		var font := ThemeDB.fallback_font
		var sm := vs.y < 520.0
		var rr := minf(vs.y * 0.15, 90.0)
		var y := vs.y * 0.3 + rr + (46.0 if not sm else 34.0)
		var fs := 17 if not sm else 15
		for l in p["lines"]:
			y += UI.text_height(font, String(l), vs.x - 48.0, fs) + (8.0 if not sm else 5.0)
		return y + (30.0 if not sm else 24.0)

	func _draw() -> void:
		var vs := get_viewport_rect().size
		var font := ThemeDB.fallback_font
		var sm := vs.y < 520.0
		var a := clampf(clock / 1.0, 0.0, 1.0)
		var pa := clampf(t / 0.6, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0.01, 0.008, 0.02, a))  # (opaque once in: nothing of the summit behind the words)
		var c := Vector2(vs.x * 0.5, vs.y * 0.3)
		var rr := minf(vs.y * 0.15, 90.0)
		var p: Dictionary = pages[page]
		var scene := String(p.get("scene", "ring"))
		if scene == "ring":
			# Six guardians' sigils in a ring: each tower's colour, lit one by one.
			var order: Array = shape.Towers.ORDER
			for i in order.size():
				var tw: Dictionary = shape.Towers.TOWERS[order[i]]
				var col: Color = shape.Essence.color(String(tw.get("essence", "air")))
				var lit := clampf((t - 0.3 - i * 0.15) / 0.4, 0.0, 1.0)
				var at := c + Vector2.from_angle(-PI * 0.5 + TAU * i / float(order.size())) * rr
				draw_circle(at, 13.0, Color(col, 0.18 * lit))
				draw_circle(at, 7.0, Color(col.lightened(0.2), 0.85 * lit))
				draw_arc(at, 13.0, 0.0, TAU, 24, Color(col, 0.6 * lit), 1.5, true)
				draw_line(c, at, Color(col, 0.25 * lit), 1.0, true)
			draw_circle(c, 5.0, Color(UI.GOLD, a))
		else:
			shape.Story.draw_scene(self, scene, c, rr, t, pa, shape.main.profile)
		var ty := c.y - rr - (40.0 if not sm else 30.0)
		UI.draw_label(self, Vector2(0, maxf(ty, 40.0 if not sm else 32.0)), String(p.get("title", "")), 34 if not sm else 26, Color(UI.GOLD, pa), HORIZONTAL_ALIGNMENT_CENTER, vs.x, 6)
		var ly := c.y + rr + (46.0 if not sm else 34.0)
		var fs := 17 if not sm else 15
		var ls: Array = p["lines"]
		for i in ls.size():
			var la := clampf((t - 1.0 - i * 0.6) / 0.5, 0.0, 1.0)
			var h := UI.text_height(font, String(ls[i]), vs.x - 48.0, fs)
			UI.draw_text_lines(self, font, Vector2(24, ly), String(ls[i]), HORIZONTAL_ALIGNMENT_CENTER, vs.x - 48.0, fs, -1, Color(UI.TEXT, la))
			ly += h + (8.0 if not sm else 5.0)
		if last():
			var after := String(shape.ENDING["after"])
			draw_string(font, Vector2(24, ly + 8.0), after, HORIZONTAL_ALIGNMENT_CENTER, vs.x - 48.0, 15 if not sm else 13, Color(UI.DIM, clampf((t - 1.0 - ls.size() * 0.6) / 0.5, 0.0, 1.0)))
		# Page dots, and Skip.
		if pages.size() > 1:
			for i in pages.size():
				draw_circle(Vector2(24.0 + i * 14.0, vs.y - (27.0 if not sm else 19.0)), 3.0, Color(UI.GOLD, 0.9 if i == page else 0.3))
			var sr := skip_rect()
			draw_style_box(UI.panel(), sr)
			var mm = shape.main
			var label: String = String(shape.Story.TEXT["ending_skip"]) + ("" if mm.touch_active or mm.pad_active else " (Esc)")
			UI.draw_text(self, font, Vector2(sr.position.x, sr.position.y + sr.size.y * 0.5 + 5.0), label, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 13 if not sm else 12, UI.DIM)
		if ready_to_go():
			# It waits for this press: never a timer (story_scenes.gd draw_continue).
			var what := String(shape.ENDING["go_on"]) if last() else String(shape.Story.TEXT["continue"])
			what = what.substr(0, 1).to_upper() + what.substr(1)
			UI.draw_continue(self, vs, what, shape.Story.continue_keys(shape.main), clock, vs.y - (20.0 if not sm else 12.0), 16 if not sm else 14)


# --- drawing -----------------------------------------------------------------------------

## On the floor: the gate's shadow, or the ward's glow on the ground.
func _draw() -> void:
	pass


## Over the darkness, under the barrier's words: the gate or the ward as it
## forms, and its cracks (stair_seal.gd draws them; this node's alpha is the
## seal's weight for the barrier, so it fades as the next lock comes in).
func _draw_bar() -> void:
	if bar.is_empty() or main == null or bar_node.modulate.a <= 0.01:
		return
	var t := Time.get_ticks_msec() * 0.001
	var r: Rect2 = bar["rect"]
	var st: String = bar["state"]
	var col := color()
	var b := Draw.Batch.new()
	var c := r.get_center()
	if float(bar["shudder"]) > 0.0:
		var s := float(bar["shudder"])
		r.position += Vector2(sin(t * 70.0), cos(t * 53.0)) * 2.5 * s
	var k := clampf(float(bar["t"]) / maxf(float(bar["window"]), 0.01), 0.0, 1.0)
	if st in ["up", "slipped"]:
		k = 1.0
	if st == "open":
		k = 0.0
	if bar["kind"] == "gate":
		StairSeal.gate_into(b, r, k, st, t)
	else:
		StairSeal.ward_into(b, r, k, st, t, col)
	# Cracks, by how much it has taken.
	var dmg := float(bar["dmg"])
	if dmg > 0.0 and st in ["forming", "up"]:
		var dk := clampf(dmg / float(bar["hp"]), 0.0, 1.0)
		var n := 3 + int(dk * 8.0)
		for i in n:
			var ang := float(i) * 2.399
			var p1 := c + Vector2.from_angle(ang) * (8.0 + 16.0 * dk) + Vector2.from_angle(ang + 1.6) * 3.0
			var p2 := c + Vector2.from_angle(ang + 0.2) * (14.0 + 26.0 * dk)
			b.line(c, p1, Color(0.04, 0.03, 0.05, 0.85), 2.4)
			b.line(p1, p2, Color(0.04, 0.03, 0.05, 0.85), 1.8)
			b.line(c, p1, Color(col.lightened(0.4), 0.5 + 0.4 * dk), 1.0)
	b.flush(bar_node)


## Over the barrier: its timer counting down and what to do about it, or the
## horde left to beat.
func _draw_over() -> void:
	drawn = Rect2()
	if bar.is_empty() or main == null:
		return
	var r: Rect2 = bar["rect"]
	drawn = r
	var st: String = bar["state"]
	if main.room_view != null:
		main.room_view.stair_barred = st in ["forming", "up"]  # (a standing gate or ward: the stair's seal shows only it, stair_seal.gd)
	var c := r.get_center()
	var k := clampf(float(bar["t"]) / maxf(float(bar["window"]), 0.01), 0.0, 1.0)
	# The timer: a ring over the barrier counting down, gold to red, and its seconds.
	var font := UI.font("display")
	if st == "forming":
		var left := maxf(0.0, float(bar["window"]) - float(bar["t"]))
		var at := Vector2(c.x, r.position.y - 26.0)
		# (near the top of the screen it would sit under the HUD's banner and
		# task line: then it goes just below the barrier instead)
		if (over.get_global_transform_with_canvas() * at).y < 110.0:
			at = Vector2(c.x, r.end.y + 24.0)
		var urgent := clampf(1.0 - left / 10.0, 0.0, 1.0)
		var rc := UI.GOLD.lerp(Color(1.0, 0.3, 0.25), urgent)
		over.draw_circle(at, 15.0, Color(0.03, 0.025, 0.05, 0.85))
		over.draw_arc(at, 15.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - k), 32, rc, 3.0, true)
		over.draw_string(font, at + Vector2(-20, 6), str(int(ceil(left))), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, rc.lightened(0.2))
		# What to do about it, beside the ring.
		var label := String(TEXT["gate_label" if bar["kind"] == "gate" else "ward_label"])
		UI.draw_label(over, at + Vector2(21.0, 5.0), label, 13, Color(rc, 0.95), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 4)
	elif st in ["slipped", "broken"] and horde_total > 0 and not refusing:
		var label2 := String(TEXT["horde_left"]) % horde_left()
		UI.draw_label(over, Vector2(c.x - 90.0, r.position.y - 20.0), label2, 14, Color(1.0, 0.5, 0.42), HORIZONTAL_ALIGNMENT_CENTER, 180.0, 4)
