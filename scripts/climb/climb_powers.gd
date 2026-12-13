extends RefCounted
## Stair powers (main.climb_powers): at every stair you climb, the stair
## offers three powers for this climb only (the card screen, stage "power",
## cards "pw:<id>"). Taking one works at once; a power can be taken again
## up to RULES "most" times (I, II, III), its effect adding up. They're held
## on main (`held`), never saved, and cleared when a climb starts and when it
## ends (the train opens). They make the climber stronger within a climb
## only: never essence, crystals, renown or items.
##
## Not at a summit (the climb ends there), nor in the practice room, the
## arena (the training's floors too), a pocket or the painter's Try it. On a
## camp floor the pick comes first, then the camp's own cards.
##
## How each works: a power's "fx" adds to the climber's numbers
## (player.gd power_fx, read through gfx(), so each lands where gear's own
## numbers already do): strike (melee damage), melee_reach (its reach),
## finisher (a finisher's damage), ranged (shots' damage), draw (draw and
## reload speed), far_shot (a shot that lands far off), roll_cost (a roll's
## stamina), roll_strike (the first blow just after a roll), roll_dist and
## iframe (a roll's length and its untouchable time), riposte (blows on a
## stunned foe, and backstabs), parry (the parry's window), parry_stun (how
## long a parry stuns), health (max health; healed by as much when taken),
## skin (less damage from blows), stair_heal (health back at each stair),
## kill_heal (health back for a kill), spell (marks' spells and wands),
## opener (a blow on a foe at full health).
##
## Tests keep the pick off unless they turn it on (`in_tests`), so the many
## tests that climb a stair go straight on as before.

const Roman := ["", "I", "II", "III", "IV", "V", "VI"]

## The eighteen powers (three a family). desc: its words, the %d filled with
## the effect at that many stacks (`say`: which fx; `pct`: shown as a percent).
static var POWERS := {
	# --- melee ---
	"keen_edge": {"family": "melee", "name": "Keen Edge", "glyph": "KE", "desc": "Your melee strikes hit %d%% harder.", "fx": {"strike": 0.2}, "say": "strike", "pct": true},
	"long_reach": {"family": "melee", "name": "Long Reach", "glyph": "LR", "desc": "Your melee swings reach %d%% farther.", "fx": {"melee_reach": 0.15}, "say": "melee_reach", "pct": true},
	"crushing_finish": {"family": "melee", "name": "Crushing Finish", "glyph": "CF", "desc": "The last, heavy blow of a combo hits %d%% harder.", "fx": {"finisher": 0.35}, "say": "finisher", "pct": true},
	# --- ranged ---
	"steady_aim": {"family": "ranged", "name": "Steady Aim", "glyph": "SA", "desc": "Your bow, crossbow and pistol shots hit %d%% harder.", "fx": {"ranged": 0.2}, "say": "ranged", "pct": true},
	"quickdraw": {"family": "ranged", "name": "Quickdraw", "glyph": "QD", "desc": "You draw a bow and reload %d%% faster.", "fx": {"draw": 0.25}, "say": "draw", "pct": true},
	"far_shot": {"family": "ranged", "name": "Far Shot", "glyph": "FS", "desc": "A shot that lands on a foe far from you hits %d%% harder.", "fx": {"far_shot": 0.3}, "say": "far_shot", "pct": true},
	# --- the roll ---
	"light_feet": {"family": "roll", "name": "Light Feet", "glyph": "LF", "desc": "Rolls cost %d%% less stamina.", "fx": {"roll_cost": 0.25}, "say": "roll_cost", "pct": true},
	"roll_strike": {"family": "roll", "name": "Roll Strike", "glyph": "RS", "desc": "Your first blow just after a roll hits %d%% harder.", "fx": {"roll_strike": 0.4}, "say": "roll_strike", "pct": true},
	"tumble": {"family": "roll", "name": "Tumble", "glyph": "TU", "desc": "Rolls carry you %d%% farther, and you stay untouchable a little longer.", "fx": {"roll_dist": 0.2, "iframe": 0.04}, "say": "roll_dist", "pct": true},
	# --- the parry ---
	"riposte": {"family": "parry", "name": "Riposte", "glyph": "RI", "desc": "Blows on a foe your parry stunned (and backstabs) hit %d%% harder.", "fx": {"riposte": 0.5}, "say": "riposte", "pct": true},
	"wide_guard": {"family": "parry", "name": "Wide Guard", "glyph": "WG", "desc": "Your parry stays up %d%% longer.", "fx": {"parry": 0.25}, "say": "parry", "pct": true},
	"long_stagger": {"family": "parry", "name": "Long Stagger", "glyph": "LS", "desc": "A foe you parry stays stunned %d%% longer.", "fx": {"parry_stun": 0.35}, "say": "parry_stun", "pct": true},
	# --- the body ---
	"toughness": {"family": "body", "name": "Toughness", "glyph": "TO", "desc": "+%d max health, and healed by as much.", "fx": {"health": 20.0}, "say": "health", "pct": false},
	"iron_skin": {"family": "body", "name": "Iron Skin", "glyph": "IS", "desc": "You take %d%% less damage from blows.", "fx": {"skin": 0.1}, "say": "skin", "pct": true},
	"second_wind": {"family": "body", "name": "Second Wind", "glyph": "SW", "desc": "At each stair you climb, %d%% of your max health comes back.", "fx": {"stair_heal": 0.2}, "say": "stair_heal", "pct": true},
	# --- kills and marks ---
	"bloodletting": {"family": "kills", "name": "Bloodletting", "glyph": "BL", "desc": "Each foe your weapon slays heals you %d.", "fx": {"kill_heal": 4.0}, "say": "kill_heal", "pct": false},
	"spellcraft": {"family": "kills", "name": "Spellcraft", "glyph": "SC", "desc": "Your marks' spells and your wands hit %d%% harder.", "fx": {"spell": 0.2}, "say": "spell", "pct": true, "needs": "marks"},
	"first_strike": {"family": "kills", "name": "First Strike", "glyph": "FI", "desc": "A blow on a foe still at full health hits %d%% harder.", "fx": {"opener": 0.4}, "say": "opener", "pct": true},
}

## The families: their names and colours (the cards' rims, the HUD's chips).
static var FAMILIES := {
	"melee": {"name": "Melee", "color": Color(0.95, 0.52, 0.42)},
	"ranged": {"name": "Ranged", "color": Color(0.58, 0.86, 0.5)},
	"roll": {"name": "Roll", "color": Color(0.56, 0.8, 0.98)},
	"parry": {"name": "Parry", "color": Color(1.0, 0.84, 0.45)},
	"body": {"name": "Body", "color": Color(0.95, 0.5, 0.62)},
	"kills": {"name": "Kills and marks", "color": Color(0.74, 0.58, 0.98)},
}

## most: stacks a power can reach. cards: how many the stair offers.
## roll_window: seconds after a roll begins that Roll Strike waits for a blow.
## far_reach: how far a shot must land for Far Shot. skin_most: the most
## Iron Skin takes off a blow. roll_cost_least: a roll never costs less than
## this share of its stamina, whatever lightens it.
static var RULES := {"most": 3, "cards": 3, "roll_window": 1.0, "far_reach": 180.0, "skin_most": 0.6, "roll_cost_least": 0.15}

static var TEXT := {
	"title": "The stair offers a power",
	"sub": "For this climb only: it fades when the climb ends. Take one.",
	"new": "%s  ·  new",
	"again": "%s  ·  held %s, now %s",
	"taken": "Power: %s %s",
	"taken_line": "%s %s: %s",
	"section": "Stair powers (this climb only)",
	"second_wind": "Second Wind: +%d health",
	"roll_strike": "Roll Strike",
	"first_strike": "First Strike",
	"far_shot": "Far Shot",
	"hud_tip": "This climb only. Taken %s of %d.",
}

var main  # the game's root (main.gd)
var held := {}  # power id -> stacks taken this climb
var pending := Callable()  # the rest of the stair, once a card is taken
var in_tests := false  # tests: offer the pick (off in tests unless they turn it on)
var picks := 0  # cards taken this climb


func _init(m) -> void:
	main = m


static func roman(n: int) -> String:
	return Roman[clampi(n, 0, Roman.size() - 1)]


static func color(id: String) -> Color:
	return FAMILIES.get(String(POWERS.get(id, {}).get("family", "")), {}).get("color", Color(0.8, 0.8, 0.85))


## A power's words at `n` stacks.
static func desc(id: String, n: int) -> String:
	var pw: Dictionary = POWERS.get(id, {})
	if pw.is_empty():
		return ""
	var v := float(pw["fx"].get(String(pw["say"]), 0.0)) * maxi(n, 1)
	return String(pw["desc"]) % int(round(v * 100.0 if bool(pw.get("pct", true)) else v))


func stacks(id: String) -> int:
	return int(held.get(id, 0))


## What every power held adds up to: {fx key: amount}.
func totals() -> Dictionary:
	var out := {}
	for id in held:
		var pw: Dictionary = POWERS.get(id, {})
		for k in pw.get("fx", {}):
			out[k] = float(out.get(k, 0.0)) + float(pw["fx"][k]) * int(held[id])
	return out


## Puts the powers held onto the climber (player.gd power_fx), and its max
## health (Toughness) and spells (Spellcraft) with them.
func apply() -> void:
	var p = main.player
	if p == null or not is_instance_valid(p):
		return
	p.power_fx = totals()
	p.refresh_gear()


## A climb starts or ends: no powers.
func clear() -> void:
	var had := not held.is_empty()
	held = {}
	picks = 0
	pending = Callable()
	var p = main.player
	if had or (p != null and is_instance_valid(p) and not p.power_fx.is_empty()):
		apply()  # (only when there was something to take off: refresh_gear isn't needed otherwise)


## The stair offers a pick now: a tower's climb, not a summit (the caller
## asks before), the practice room, the arena, a pocket or the painter's Try it.
func due() -> bool:
	if Engine.has_meta("sixfold_test") and not in_tests:
		return false
	if main.on_train or main.practice_or_arena() or not main.painter_try.is_empty():
		return false
	if main.get("portals") != null and is_instance_valid(main.portals) and main.portals.in_pocket():
		return false
	return true


## A power can be offered: not at its last stack, and a mark's power only to a climber with marks.
func can_offer(id: String) -> bool:
	if stacks(id) >= int(RULES["most"]):
		return false
	if String(POWERS[id].get("needs", "")) == "marks" and (main.player == null or main.player.bonds.is_empty()):
		return false
	return true


## Three different powers ("pw:<id>"): one from the family of the weapon in
## hand (melee or ranged) when there's one to offer, the rest from them all.
func deal() -> Array:
	var open: Array = POWERS.keys().filter(func(id): return can_offer(id))
	open.shuffle()
	var out: Array = []
	var fam := "melee"
	if main.player != null and main.player.wkind() != "melee":
		fam = "ranged"
	for id in open:
		if String(POWERS[id]["family"]) == fam:
			out.append(id)
			break
	for id in open:
		if out.size() >= int(RULES["cards"]):
			break
		if not id in out:
			out.append(id)
	out.shuffle()
	return out.map(func(id): return "pw:" + id)


## At a stair: shows the pick and holds the stair's way on (`go_on`) until
## a card is taken. False (nothing shown) when no pick is due.
func offer(go_on: Callable) -> bool:
	if not due():
		return false
	var choices := deal()
	if choices.is_empty():
		return false
	pending = go_on
	main.camp = {"stage": "power", "choices": choices, "lines": [TEXT["sub"]], "title": TEXT["title"]}
	main.camp_choosing = true
	main.card_focus = 0
	main.banner = {}
	var p = main.player
	p.set_physics_process(false)
	p.iframes = maxf(p.iframes, 9999.0)  # (nothing reaches you while you choose)
	if main.wings != null:
		main.wings.freeze()
	main.stairs.hold_fade()  # (the screen stays dark: the next floor fades in once you've chosen)
	main.tip("powers")
	main.sfx("cards", 1.0, -2.0)
	return true


## What a power's card shows (card_screen.gd camp_card).
func card(pick: String) -> Dictionary:
	var id := pick.substr(3)
	var pw: Dictionary = POWERS.get(id, {})
	var n := stacks(id)
	var fam: String = FAMILIES.get(String(pw.get("family", "")), {}).get("name", "")
	var note: String = TEXT["new"] % fam if n == 0 else TEXT["again"] % [fam, roman(n), roman(n + 1)]
	return {"name": "%s %s" % [String(pw.get("name", id)), roman(n + 1)] if n > 0 else String(pw.get("name", id)), "desc": desc(id, n + 1),
		"color": color(id), "item": "", "glyph": String(pw.get("glyph", "")), "note": note, "power": id}


## Takes a stack of a power (tests call it too). Returns the line to show.
func take(id: String) -> String:
	if not POWERS.has(id) or stacks(id) >= int(RULES["most"]):
		return ""
	held[id] = stacks(id) + 1
	picks += 1
	apply()
	return TEXT["taken_line"] % [String(POWERS[id]["name"]), roman(stacks(id)), desc(id, stacks(id))]


## Takes card `i` of the pick, then the stair goes on.
func choose(i: int) -> void:
	var picks_now: Array = main.camp.get("choices", [])
	if i < 0 or i >= picks_now.size():
		return
	var id := String(picks_now[i]).substr(3)
	var said := take(id)
	main.camp_choosing = false
	main.camp = {}
	var p = main.player
	if is_instance_valid(p):
		p.iframes = 2.0
		p.set_physics_process(true)
		main.fx_ring(p.global_position, color(id), 34.0, 0.4, 3.0)
	if main.wings != null:
		main.wings.unfreeze()
	if said != "":
		main.note_event("camp", TEXT["taken"] % [String(POWERS[id]["name"]), roman(stacks(id))], color(id), true)  # (in the log, and the feed as the next floor fades in)
	main.sfx("pickup", 0.95, -2.0, 0.0)
	var go: Callable = pending
	pending = Callable()
	if go.is_valid():
		go.call()
	main.stairs.release_fade()


## At a stair: Second Wind gives health back. Returns the lines to show.
func on_stair() -> Array:
	var p = main.player
	if p == null or not is_instance_valid(p):
		return []
	var k: float = float(p.power_fx.get("stair_heal", 0.0))
	if k <= 0.0:
		return []
	var got: float = p.mend_by(p.max_health() * k)
	return [TEXT["second_wind"] % int(round(got))] if got >= 1.0 else []


## The HUD's chips: [{id, glyph, n, color, name, lines}], in the order taken.
func chips() -> Array:
	var out: Array = []
	for id in held:
		var n := stacks(id)
		out.append({"id": id, "glyph": String(POWERS[id]["glyph"]), "n": n, "color": color(id),
			"name": "%s %s" % [String(POWERS[id]["name"]), roman(n)], "lines": [desc(id, n), TEXT["hud_tip"] % [roman(n), int(RULES["most"])]]})
	return out


## The Entity's "How does it work?" topic: its numbers.
static func talk_facts(_main) -> Dictionary:
	return {"power_cards": str(int(RULES["cards"])), "power_most": roman(int(RULES["most"])),
		"keen": str(int(round(float(POWERS["keen_edge"]["fx"]["strike"]) * 100.0))),
		"tough": str(int(round(float(POWERS["toughness"]["fx"]["health"])))),
		"power_count": str(POWERS.size())}
