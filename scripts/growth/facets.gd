extends RefCounted
## FACETS (main.facets): the stair's pick works through the climber's marks.
##
## At every stair climbed the card screen (stage "facet", cards
## "fc:<part>:<facet>") offers three facets; each card names the mark it's
## for. A facet changes how that mark's spells behave for the rest of the
## climb. Three types (TYPES): a SHAPE (how its spell lands), an EDGE (what
## its spell adds) and a TRIGGER (when it casts by itself). A mark holds one
## facet of each type at a time: a new pick in a filled type replaces the
## old (the card says so).
##
## Temporary first: the facets taken at stairs (`temp`) last this climb only;
## they're cleared when a climb starts and when it ends, never saved.
##
## USE. Every cast notes the essence it spent (player.gd _release_cast, the
## same as mark_use.gd note_use) for each facet active on that mark; an Echo's
## free cast notes what it would have cost, for the Echo alone. The record
## keeps it per mark (profile.bonds part -> "facet_use": facet -> essence,
## since the mark's last step).
##
## KEPT. When a mark grows a step (mark_use.gd deepen_mark calls on_step_up),
## the facet it used most since its last step becomes its own for good in
## that facet's type (profile.bonds part -> "facets": type -> facet),
## replacing what it kept there before, and the stair says so (TEXT "kept").
## A kept facet is always on; a stair's pick of the same type covers it for
## this climb. Use starts again from nothing after each step.
##
## Who gets picks: a marked climber (no mark, no pick: the first climb's
## first pick comes at floor 3's stair, after the Regard). Not the Unbound
## for now, not at a summit, the arena, the practice room, a pocket or the
## painter's Try it; on a camp floor the pick comes before the camp's cards.
## Tests keep the pick off unless they turn it on (`in_tests`).
##
## HOW THEY WORK (the cast pipeline: player.gd _release_cast calls cast(),
## which calls synergies.gd cast for each copy, which calls bond.gd cast):
##   Split    the spell's way in SPLIT (by spell type): "fan" casts it three
##            times across a spread at half strength (an aimed spell finds a
##            different foe for each copy: bond.gd facet_skip); "pulse" casts
##            it three times from you in widening rings, a moment apart;
##            "more" casts it once with more of what it reaches (tethers,
##            creatures) at half strength each; "own": the spell's own code
##            reads bond.facet_split (a barrier's shards, a kindled blade's
##            darts, a veil's clouds, an aura's wisps, a rekindling's rings,
##            a call's small creatures). A spell not in SPLIT keeps its shape.
##   Gravity  where the spell lands (the foes it struck, or where its shot
##            first strikes or ends; GRAVITY_AT "self": in front of you; "own":
##            the spell knots by itself: a rune where it bursts, a kindled
##            blade's first blow), the foes nearby are dragged into a tight
##            knot, held a moment (staggered), then let go (knot()). Guardians
##            and other beasts are only nudged.
##   Echo     the mark's body part doing its own move (MOVES; player.gd calls
##            body_move) casts the spell by itself at half strength, free,
##            then waits RULES "echo_wait"; its mark flashes. A toggled or
##            lasting self-spell (ECHO_WAY "flare": the aura, a rekindling)
##            flares instead: one burst of fire around you.
## Words in TEXT, FACETS, TYPES, MOVES and SPLIT; numbers in RULES (the Data
## editor shows them). tests/parts/facets.gd checks it.

const Bonds := preload("res://scripts/growth/bonds.gd")
const FX := preload("res://scripts/draw/spell_fx.gd")
const DrawUtil := preload("res://scripts/draw/draw_util.gd")

## The three types, in the order the HUD and the climber screen show them.
const ORDER := ["shape", "edge", "trigger"]
static var TYPES := {
	"shape": {"name": "Shape", "says": "how its spell lands"},
	"edge": {"name": "Edge", "says": "what its spell adds"},
	"trigger": {"name": "Trigger", "says": "when it casts by itself"},
}

## The facets. "says": its words on a card (Echo's: %s the body part, %s its
## move, %d the wait in seconds).
static var FACETS := {
	"split": {"type": "shape", "name": "Split", "glyph": "SP",
		"says": "Its spell splits into three smaller copies, each about half as strong."},
	"gravity": {"type": "edge", "name": "Gravity", "glyph": "GR",
		"says": "Where its spell lands, the foes nearby are dragged into a tight knot for a moment, then let go. Beasts are only nudged."},
	"echo": {"type": "trigger", "name": "Echo of the Body", "glyph": "EC",
		"says": "When your %s does its own move (%s), its spell fires by itself at half strength, free, at most every %d seconds."},
}

## Each body part's own move, the one that sets off its Echo (from the moves
## each part soaks from: part_soak.gd SOAK).
static var MOVES := {
	"hand": "a finisher landing",
	"legs": "a roll",
	"brow": "a parry",
	"heart": "a hit you take and survive",
	"throat": "one swing catching several foes",
	"back": "a backstab",
}

## How Split shapes each mark's first spell (by spell type): "way" (fan,
## pulse, more, own), "scale" (its numbers on each copy: key -> times),
## "spread" (a fan's degrees between copies), and "says" (what it does, on
## the card and the climber screen).
static var SPLIT := {
	"call_lightning": {"way": "fan", "says": "Three bolts fall at once, each on a different foe in front of you."},
	"lift": {"way": "fan", "scale": {"arc": 0.5}, "says": "Three narrow gusts fan out, each lifting what it meets."},
	"shot": {"way": "fan", "spread": 14.0, "says": "Three arrows of essence fly out in a fan."},
	"surge": {"way": "pulse", "says": "The wave breaks out three times, each ring wider than the last."},
	"barrier": {"way": "own", "says": "Three shards circle you instead of a shell; each stops one blow (up to half the shell) and breaks."},
	"drain": {"way": "more", "scale": {"targets": 3.0, "reach": 1.3}, "says": "Thin tethers reach three times as many foes, each drinking half as deep."},
	"blades": {"way": "fan", "spread": 26.0, "says": "Three smaller fans of blades leave at once, wide across your front."},
	"kindle": {"way": "own", "says": "While it burns, every swing that lands throws three flame darts out in a fan."},
	"trap": {"way": "fan", "spread": 34.0, "scale": {"blast": 0.75}, "says": "Three smaller runes are laid in a fan in front of you."},
	"quake": {"way": "pulse", "says": "The ground shatters three times, each ring wider than the last."},
	"spit": {"way": "fan", "spread": 16.0, "scale": {"stacks": 0.5}, "says": "Three globs of venom spray out in a fan."},
	"veil": {"way": "own", "says": "Three smaller clouds: one on you, one out to either side ahead."},
	"fireball": {"way": "fan", "spread": 16.0, "scale": {"radius": 0.75}, "says": "Three smaller fireballs fly out in a fan."},
	"aura": {"way": "own", "says": "The ring breaks into three fire wisps circling you farther out, burning what they pass."},
	"rekindle": {"way": "own", "says": "The ring of fire around you breaks into three rings that roll out ahead, setting foes burning."},
	"call": {"way": "own", "says": "Each creature comes as three smaller ones, half as strong."},
	"graftburst": {"way": "pulse", "says": "The flesh lashes out three times, each ring wider than the last."},
	"sever": {"way": "fan", "says": "Three cuts at once, each on a different foe in reach."},
}

## Where Gravity's knot forms when the spell struck nothing: "self" in front
## of you, "own" the spell knots by itself (bond.gd facet_gravity). Any
## other spell knots where it struck, or where its shot strikes or ends.
static var GRAVITY_AT := {"barrier": "self", "veil": "self", "aura": "self", "rekindle": "self", "call": "self", "kindle": "own", "trap": "own"}

## How an Echo casts a spell that stays on you: "flare", one burst of fire around you.
static var ECHO_WAY := {"aura": "flare", "rekindle": "flare"}

## cards: a stair's cards. copies, split_power: Split's copies and their
## strength; split_spread: a fan's degrees between copies; pulse_sizes and
## pulse_gap: a pulse's rings (times the radius) and the seconds between.
## gravity_*: the knot's reach, its pull and hold (seconds), how tight it
## draws, how far it forms from you at least (knot_off), how far a beast is
## nudged. echo_*: an Echo's strength, its wait and its mark's flash
## (seconds). flare: a flare's damage before its power; flare_reach.
## shard_share: of the shell, what one shard stops. dart_*: a kindled
## blade's darts. wisp_*: an aura's wisps. veil_*: a veil's clouds.
## ring_*: a rekindling's rolling rings. ally_size: a small creature's share.
static var RULES := {
	"cards": 3, "copies": 3, "split_power": 0.5, "split_spread": 22.0, "pulse_sizes": [0.55, 0.8, 1.05], "pulse_gap": 0.22,
	"gravity_reach": 130.0, "gravity_pull": 0.3, "gravity_hold": 0.9, "gravity_tight": 18.0, "knot_off": 60.0, "boss_nudge": 24.0,
	"echo_power": 0.5, "echo_wait": 3.0, "echo_flash": 0.55, "flare": 8.0, "flare_reach": 90.0,
	"shard_share": 0.5, "dart_power": 2.0, "dart_speed": 560.0,
	"wisp_out": 1.35, "wisp_reach": 24.0, "wisp_power": 0.5, "wisp_spin": 2.6,
	"veil_size": 0.6, "veil_out": 1.1, "veil_turn": 55.0,
	"ring_width": 46.0, "ring_travel": 300.0, "ring_power": 3.0, "ally_size": 0.5,
}

static var TEXT := {
	"title": "The stair offers a facet",
	"sub": "A facet changes one of your marks for the rest of this climb. A mark holds one of each type.",
	"new": "%s  ·  for your %s mark",
	"replaces": "%s  ·  replaces %s on your %s mark",
	"covers": "%s  ·  covers %s (kept) this climb",
	"taken": "Facet: %s on your %s mark",
	"kept": "Your %s keeps %s.",
	"section": "Facets",
	"this_climb": "this climb",
	"kept_tag": "kept",
	"used": "used %d",
	"would_keep": "At its next step your %s would keep %s.",
	"keeps_nothing": "Cast it with a facet on, and at its next step your %s keeps the one it used most.",
	"none": "No facets yet: each stair you climb offers one.",
	"hud_kept": "Kept by your %s mark: always on.",
	"hud_temp": "On your %s mark for this climb.",
	"not_shaped": "Its other spells keep their shape for now.",
	"echo": "Echo",
}

static var just_kept: Array = []  # facets that became kept since the last stair looked (for the Entity's tip)

var main  # the game's root (main.gd)
var temp := {}  # part -> {type: facet}: taken at stairs this climb
var climb_use := {}  # part -> essence its casts spent this climb (which mark the cards favour)
var echo_cd := {}  # part -> seconds before its Echo can fire again
var pending := Callable()  # the rest of the stair, once a card is taken
var in_tests := false  # tests: offer the pick (off in tests unless they turn it on)
var picks := 0  # cards taken this climb


func _init(m) -> void:
	main = m


static func type_of(id: String) -> String:
	return String(FACETS.get(id, {}).get("type", ""))


static func name_of(id: String) -> String:
	return String(FACETS.get(id, {}).get("name", id))


## The facets a mark keeps for good (type -> facet) on the record.
static func kept(prof, part: String) -> Dictionary:
	if prof == null or not prof.bonds.has(part):
		return {}
	return prof.bonds[part].get("facets", {})


## Each facet's use on the record since the mark's last step.
static func use_of(prof, part: String) -> Dictionary:
	if prof == null or not prof.bonds.has(part):
		return {}
	return prof.bonds[part].get("facet_use", {})


## The facets on a mark now (type -> facet): what it keeps, covered by this climb's picks.
func active(part: String) -> Dictionary:
	var out: Dictionary = kept(main.profile, part).duplicate()
	out.merge(temp.get(part, {}), true)
	return out


func has(part: String, id: String) -> bool:
	return String(active(part).get(type_of(id), "")) == id


## A cast of the mark on `part` spent `amount` essence: each facet on it
## notes it (`only`: just that one, an Echo's free cast).
func note_use(part: String, amount: float, only := "") -> void:
	var prof = main.profile
	if amount <= 0.0 or prof == null or not prof.bonds.has(part):
		return
	climb_use[part] = float(climb_use.get(part, 0.0)) + amount
	var act := active(part)
	if act.is_empty():
		return
	var rec: Dictionary = prof.bonds[part]
	var use: Dictionary = rec.get("facet_use", {})
	for t in act:
		var id := String(act[t])
		if only != "" and id != only:
			continue
		use[id] = float(use.get(id, 0.0)) + amount
	rec["facet_use"] = use


## The facet a mark used most since its last step ("" if none).
static func most_used(prof, part: String) -> String:
	var use := use_of(prof, part)
	var best := ""
	for id in FACETS:
		if float(use.get(id, 0.0)) > 0.0 and (best == "" or float(use[id]) > float(use[best])):
			best = id
	return best


## A mark grew a step (mark_use.gd deepen_mark): the facet it used most since
## its last step becomes its own for good in that type. Returns the stair's line.
static func on_step_up(prof, part: String) -> Array:
	if prof == null or not prof.bonds.has(part):
		return []
	var rec: Dictionary = prof.bonds[part]
	var best := most_used(prof, part)
	rec["facet_use"] = {}
	if best == "":
		return []
	var k: Dictionary = rec.get("facets", {})
	k[type_of(best)] = best
	rec["facets"] = k
	just_kept.append(best)
	return [TEXT["kept"] % [String(Bonds.BONDS.get(String(rec.get("id", "")), {}).get("name", "mark")), name_of(best)]]


## After a stair's banking: the Entity's word the first time a facet was kept.
func after_stair() -> void:
	if not just_kept.is_empty():
		just_kept.clear()
		main.tip("facet_kept")


# --- the pick ------------------------------------------------------------------------

## The marks that can take a facet now (lit, not the Unbound's), the most cast this climb first.
func _marks() -> Array:
	var p = main.player
	if p == null or not is_instance_valid(p):
		return []
	var out: Array = []
	for part in Bonds.PARTS:
		var b = p.bonds.get(part)
		if b == null or b.has_method("tech_part") or not main.profile.bonds.has(part):
			continue
		if load("res://scripts/growth/mark_use.gd").dark(main.profile, part):
			continue
		out.append(part)
	out.sort_custom(func(a, b): return float(climb_use.get(a, 0.0)) > float(climb_use.get(b, 0.0)))
	return out


## The stair offers a pick now: a marked climber in a tower's climb (not a
## summit: the caller asks before), not the practice room, the arena, a
## pocket or the painter's Try it.
func due() -> bool:
	if Engine.has_meta("sixfold_test") and not in_tests:
		return false
	if main.on_train or main.practice_or_arena() or not main.painter_try.is_empty():
		return false
	if main.get("portals") != null and is_instance_valid(main.portals) and main.portals.in_pocket():
		return false
	if main.unbound != null and main.unbound.on:
		return false
	return not _marks().is_empty()


## The cards ("fc:<part>:<facet>"): each facet for the mark cast most this
## climb that doesn't hold it yet, spread across the marks.
func deal() -> Array:
	var marks := _marks()
	var ids: Array = FACETS.keys()
	ids.shuffle()
	var given := {}
	var out: Array = []
	for id in ids:
		var best := ""
		for part in marks:
			if has(part, id):
				continue
			if best == "":
				best = part
			if not given.has(part):
				best = part
				break
		if best == "":
			continue
		given[best] = true
		out.append("fc:%s:%s" % [best, id])
		if out.size() >= int(RULES["cards"]):
			break
	return out


## At a stair: shows the pick and holds the stair's way on (`go_on`) until a
## card is taken. False (nothing shown) when no pick is due.
func offer(go_on: Callable) -> bool:
	if not due():
		return false
	var choices := deal()
	if choices.is_empty():
		return false
	pending = go_on
	main.camp = {"stage": "facet", "choices": choices, "lines": [TEXT["sub"]], "title": TEXT["title"]}
	main.camp_choosing = true
	main.card_focus = 0
	main.banner = {}
	var p = main.player
	p.set_physics_process(false)
	p.iframes = maxf(p.iframes, 9999.0)  # (nothing reaches you while you choose)
	if main.wings != null:
		main.wings.freeze()
	main.stairs.hold_fade()  # (the screen stays dark: the next floor fades in once you've chosen)
	main.tip("facets")
	main.sfx("cards", 1.0, -2.0)
	return true


static func _split_pick(pick: String) -> Array:
	var bits := pick.split(":")
	return [bits[1] if bits.size() > 1 else "", bits[2] if bits.size() > 2 else ""]


## A facet's words for one mark (its spell's own Split, its part's Echo).
func describe(part: String, id: String) -> String:
	var f: Dictionary = FACETS.get(id, {})
	match id:
		"split":
			var b = main.player.bonds.get(part) if main.player != null else null
			var ty := String(b.spell().get("type", "")) if b != null else ""
			var first := String(Bonds.BONDS[b.id]["spells"][0]["type"]) if b != null and Bonds.BONDS.has(b.id) else ty
			var said: String = String(SPLIT.get(ty, SPLIT.get(first, {})).get("says", f["says"]))
			if ty != first and not SPLIT.has(ty):
				said += " " + String(TEXT["not_shaped"])
			return said
		"echo":
			return String(f["says"]) % [String(Bonds.PART_NAMES.get(part, part)).to_lower(), String(MOVES.get(part, "")), int(RULES["echo_wait"])]
	return String(f.get("says", ""))


## What a facet's card shows (card_screen.gd camp_card).
func card(pick: String) -> Dictionary:
	var pk := _split_pick(pick)
	var part: String = pk[0]
	var id: String = pk[1]
	var t := type_of(id)
	var mark: String = String(Bonds.PART_NAMES.get(part, part)).to_lower()
	var now := String(active(part).get(t, ""))
	var was_kept := String(kept(main.profile, part).get(t, ""))
	var tname := String(TYPES.get(t, {}).get("name", ""))
	var note: String = TEXT["new"] % [tname, mark]
	if now != "" and now == was_kept and not temp.get(part, {}).has(t):
		note = TEXT["covers"] % [tname, name_of(now)]
	elif now != "":
		note = TEXT["replaces"] % [tname, name_of(now), mark]
	var b = main.player.bonds.get(part) if main.player != null else null
	var col: Color = b.color() if b != null else Color(0.8, 0.8, 0.85)
	return {"name": name_of(id), "desc": describe(part, id), "color": col, "item": "", "glyph": String(FACETS[id]["glyph"]), "note": note, "facet": id, "part": part}


## Takes a facet on a mark for this climb (tests call it too). Returns the line to show.
func take(part: String, id: String) -> String:
	if not FACETS.has(id) or main.player == null or not main.player.bonds.has(part):
		return ""
	var mine: Dictionary = temp.get(part, {})
	mine[type_of(id)] = id
	temp[part] = mine
	picks += 1
	return TEXT["taken"] % [name_of(id), String(Bonds.PART_NAMES.get(part, part)).to_lower()]


## Takes card `i` of the pick, then the stair goes on.
func choose(i: int) -> void:
	var picks_now: Array = main.camp.get("choices", [])
	if i < 0 or i >= picks_now.size():
		return
	var pk := _split_pick(String(picks_now[i]))
	var said := take(pk[0], pk[1])
	main.camp_choosing = false
	main.camp = {}
	var p = main.player
	var col := Color(0.8, 0.8, 0.85)
	if is_instance_valid(p):
		p.iframes = 2.0
		p.set_physics_process(true)
		var b = p.bonds.get(pk[0])
		if b != null:
			col = b.color()
		main.fx_ring(p.global_position, col, 34.0, 0.4, 3.0)
	if main.wings != null:
		main.wings.unfreeze()
	if said != "":
		main.note_event("camp", said, col, true)  # (in the log, and the feed as the next floor fades in)
	main.sfx("pickup", 0.95, -2.0, 0.0)
	var go: Callable = pending
	pending = Callable()
	if go.is_valid():
		go.call()
	main.stairs.release_fade()


## A climb starts or ends: no facets but the kept ones.
func clear() -> void:
	temp = {}
	climb_use = {}
	echo_cd = {}
	picks = 0
	pending = Callable()
	var p = main.player
	if p != null and is_instance_valid(p):
		p.facet_shards = {}
		p.facet_flash = {}
		p.kindle_split = false
		p.kindle_knot = false
		p.aura_split = false


# --- what shows --------------------------------------------------------------------------

## The HUD's chips: [{part, id, glyph, color, kept, name, lines}], mark by mark.
func chips() -> Array:
	var out: Array = []
	var p = main.player
	if p == null or not is_instance_valid(p) or main.on_train:
		return out
	for part in Bonds.PARTS:
		var b = p.bonds.get(part)
		if b == null or b.has_method("tech_part"):
			continue
		var act := active(part)
		var k := kept(main.profile, part)
		var mark := String(Bonds.PART_NAMES.get(part, part)).to_lower()
		for t in ORDER:
			if not act.has(t):
				continue
			var id := String(act[t])
			var is_kept: bool = String(k.get(t, "")) == id and not temp.get(part, {}).has(t)
			out.append({"part": part, "id": id, "glyph": String(FACETS[id]["glyph"]), "color": b.color(), "kept": is_kept,
				"name": "%s: %s" % [String(Bonds.PART_NAMES.get(part, part)), name_of(id)],
				"lines": [describe(part, id), (TEXT["hud_kept"] if is_kept else TEXT["hud_temp"]) % mark]})
	return out


## The climber screen's lines for a mark: [{id, name, type, kept, use}], and what it would keep.
func sheet(part: String) -> Dictionary:
	var act := active(part)
	var k := kept(main.profile, part)
	var use := use_of(main.profile, part)
	var rows: Array = []
	for t in ORDER:
		if act.has(t):
			var id := String(act[t])
			rows.append({"id": id, "name": name_of(id), "type": String(TYPES[t]["name"]), "kept": String(k.get(t, "")) == id and not temp.get(part, {}).has(t), "use": float(use.get(id, 0.0))})
	return {"rows": rows, "would": most_used(main.profile, part)}


## The Entity's "How does it work?" topic: its numbers.
static func talk_facts(_main) -> Dictionary:
	return {"facet_cards": str(int(RULES["cards"])), "facet_count": str(FACETS.size()), "split_copies": str(int(RULES["copies"])),
		"split_power": str(int(round(float(RULES["split_power"]) * 100.0))), "echo_power": str(int(round(float(RULES["echo_power"]) * 100.0))),
		"echo_wait": str(int(RULES["echo_wait"]))}


# --- the cast ---------------------------------------------------------------------------

## Casts mark `b`'s spell through its facets (player.gd _release_cast; an
## Echo's free cast with `echo`).
func cast(p, b, echo := false) -> void:
	var act := active(String(b.part))
	var ty := String(b.spell().get("type", ""))
	var split: bool = String(act.get("shape", "")) == "split" and SPLIT.has(ty)
	var grav: bool = String(act.get("edge", "")) == "gravity"
	var base: float = float(RULES["echo_power"]) if echo else 1.0
	var echo_scale := {"duration": 0.5} if echo else {}
	b.facet_echo = echo
	b.facet_gravity = grav
	if echo and String(ECHO_WAY.get(ty, "")) == "flare":
		b.facet_power = base
		_flare(p, b, grav)
		_reset(b)
		return
	if not split:
		b.facet_power = base
		b.facet_scale = echo_scale
		_one(p, b, grav, ty)
		_reset(b)
		return
	var row: Dictionary = SPLIT[ty]
	var scale: Dictionary = echo_scale.duplicate()
	scale.merge(row.get("scale", {}), true)
	var half: float = base * float(RULES["split_power"])
	match String(row.get("way", "fan")):
		"fan":
			var aim: Vector2 = p.aim
			var n := int(RULES["copies"])
			var spread := deg_to_rad(float(row.get("spread", RULES["split_spread"])))
			b.facet_skip = []
			b.facet_scale = scale
			for i in n:
				p.aim = aim.rotated(spread * (float(i) - float(n - 1) * 0.5))
				b.facet_power = half
				_one(p, b, grav, ty)
			p.aim = aim
		"more":
			b.facet_scale = scale
			b.facet_power = half
			_one(p, b, grav, ty)
		"own":
			b.facet_split = true
			b.facet_scale = scale
			b.facet_power = base
			_one(p, b, grav, ty)
		"pulse":
			var sizes: Array = RULES["pulse_sizes"]
			var om: float = b.overdraw_mult
			var sel: int = b.selected
			for i in sizes.size():
				var sc: Dictionary = scale.duplicate()
				sc["radius"] = float(sizes[i]) * float(scale.get("radius", 1.0))
				if i == 0:
					b.facet_scale = sc
					b.facet_power = half
					_one(p, b, grav, ty)
				else:
					FX.later(main, float(RULES["pulse_gap"]) * i, func(): _pulse(p, b, sel, sc, half, grav, om, echo))
	_reset(b)


## A pulse after the first (Split's widening rings), as the cast began.
func _pulse(p, b, sel: int, sc: Dictionary, pw: float, grav: bool, om: float, echo: bool) -> void:
	if not is_instance_valid(p) or p.dead or not p.bonds.values().has(b):
		return
	var keep: int = b.selected
	b.selected = sel
	b.facet_scale = sc
	b.facet_power = pw
	b.facet_gravity = grav
	b.facet_echo = echo
	b.overdraw_mult = om
	var was: Dictionary = main.blow_ctx
	main.blow_ctx = load("res://scripts/climb/guardian_lessons.gd").cast_ctx(b, String(b.part))
	_one(p, b, grav, String(b.spell().get("type", "")))
	main.blow_ctx = was
	b.overdraw_mult = 1.0
	_reset(b)
	b.selected = keep


func _reset(b) -> void:
	b.facet_power = 1.0
	b.facet_scale = {}
	b.facet_skip = null
	b.facet_split = false
	b.facet_gravity = false
	b.facet_echo = false


## One copy of the cast (synergies.gd cast: the spell and what other marks
## lend it); with Gravity, the knot where it lands.
func _one(p, b, grav: bool, ty: String) -> void:
	var Syn = load("res://scripts/growth/synergies.gd")
	var at := String(GRAVITY_AT.get(ty, ""))
	if not grav or at == "own" or not main.has_signal("on_hit"):
		Syn.cast(main, p, b)
		return
	var struck: Array = []
	var listen := func(foe, _dmg: float, source: String) -> void:
		if source == "blow" and foe != null and is_instance_valid(foe) and not foe in struck:
			struck.append(foe)
	main.on_hit.connect(listen)
	var n0: int = main.get_child_count()
	Syn.cast(main, p, b)
	if main.on_hit.is_connected(listen):
		main.on_hit.disconnect(listen)
	var col: Color = b.color()
	var where := Vector2.ZERO
	var n := 0
	for e in struck:
		if is_instance_valid(e):
			where += e.global_position
			n += 1
	if n > 0:
		knot(main, _off(p, where / n), col)
		return
	# A shot: where it first strikes a foe, or where it ends.
	var kids: Array = main.get_children()
	var shots: Array = []
	for i in range(n0, kids.size()):
		var k = kids[i]
		if "on_strike" in k and "friendly" in k and k.friendly:
			shots.append(k)
	if not shots.is_empty():
		for s in shots:
			var done := [false]
			var land := func(pos: Vector2) -> void:
				if done[0]:
					return
				done[0] = true
				knot(main, pos, col)
			s.on_strike.append(func(shot, e): land.call(e.global_position if is_instance_valid(e) else shot.position))
			s.on_end.append(func(_shot, pos): land.call(pos))
		return
	if at == "self" and not (ty == "aura" and p.aura_part == ""):  # (not as an aura is put out)
		knot(main, _off(p, p.global_position), col)


## A knot never forms on top of you: at least RULES "knot_off" out, toward it (or where you aim).
func _off(p, at: Vector2) -> Vector2:
	var to: Vector2 = at - p.global_position
	var least := float(RULES["knot_off"])
	if to.length() >= least:
		return at
	var dir: Vector2 = to.normalized() if to.length() > 4.0 else p.aim
	return main.grid.walkable_point(p.global_position, p.global_position + dir * least, 12.0)


## Gravity: the foes within reach of `at` are dragged into a tight knot,
## held (staggered) a moment, then let go; a beast only nudged toward it.
static func knot(main, at: Vector2, col: Color) -> void:
	var reach := float(RULES["gravity_reach"])
	var pull := float(RULES["gravity_pull"])
	var hold := float(RULES["gravity_hold"])
	var now := Time.get_ticks_msec() * 0.001
	var foes: Array = []
	for e in main.targets():
		if e.dead or e.global_position.distance_to(at) > reach + e.radius:
			continue
		if e.has_meta("facet_knot") and float(e.get_meta("facet_knot")) > now:
			continue  # (already in a knot)
		if e.has_method("is_boss") and e.is_boss():
			var to: Vector2 = at - e.global_position
			_shift(e, to.limit_length(minf(float(RULES["boss_nudge"]), maxf(0.0, to.length() - e.radius))))
			continue
		foes.append(e)
	var slots: Array = []
	for i in foes.size():
		var e = foes[i]
		e.set_meta("facet_knot", now + pull + hold)
		slots.append(Vector2.from_angle(TAU * i / maxf(1.0, foes.size()) + 0.4) * (float(RULES["gravity_tight"]) if foes.size() > 1 else 0.0))
		if e.has_method("stagger"):
			e.stagger(pull + hold)
	var item := FX.item(main, pull + hold + 0.3, func(it, delta):
		var age: float = it["age"]
		if age > pull + hold:
			return
		for i in foes.size():
			var e = foes[i]
			if not is_instance_valid(e) or e.dead:
				continue
			var d: Vector2 = at + slots[i] - e.global_position
			var k := clampf(delta / maxf(pull - age, delta), 0.0, 1.0) if age < pull else 0.5
			_shift(e, d * k),
		func(bt, it): _paint_knot(bt, it, at, col, foes, pull, hold, reach), true)
	item["at"] = at
	main.fx_ring(at, col, reach, 0.35, 2.0)
	main.light_flash(at, col, 1.2, 1.0, pull + hold)
	main.sfx_at(at, "gust", 0.55, -3.0)


## Moves a foe by `step`, stopping at walls.
static func _shift(e, step: Vector2) -> void:
	if step.length() < 0.01:
		return
	if e.has_method("move_and_collide"):
		e.move_and_collide(step)
	else:
		e.global_position += step


## The knot's swirl, in the mark's colour: three arms winding in, a bright
## core, a thread to each foe held; it fades as the knot lets go.
static func _paint_knot(bt, it: Dictionary, at: Vector2, col: Color, foes: Array, pull: float, hold: float, reach: float) -> void:
	var age: float = it["age"]
	var a := clampf(1.0 - (age - pull - hold) / 0.3, 0.0, 1.0) if age > pull + hold else 1.0
	var r: float = lerpf(reach, float(RULES["gravity_tight"]) + 14.0, clampf(age / maxf(pull, 0.01), 0.0, 1.0))
	var spin := age * 7.0
	for arm in 3:
		var pts := PackedVector2Array()
		for s in 9:
			var f := float(s) / 8.0
			pts.append(at + Vector2.from_angle(spin + TAU * arm / 3.0 + f * 2.4) * r * (1.0 - f * 0.85))
		bt.polyline(pts, Color(col, 0.75 * a), 3.0)
	bt.arc(at, r, 0.0, TAU, 32, Color(col, 0.35 * a), 2.0)
	bt.dot(at, 16.0, Color(col, 0.22 * a))
	bt.ball(at, 6.0, Color(col.lightened(0.35), a))
	if age < pull + hold:
		for e in foes:
			if is_instance_valid(e) and not e.dead:
				bt.line(e.global_position, at, Color(col, 0.45 * a), 2.0)


## An Echo of a spell that stays on you: one burst of fire around you.
func _flare(p, b, grav: bool) -> void:
	var at: Vector2 = p.global_position
	var r := maxf(float(RULES["flare_reach"]), float(b.stat("radius") if b.stat("radius") != null else 0.0) * 1.3)
	var dmg: float = float(RULES["flare"]) * b.power() * b.flow_power
	var col: Color = b.color()
	var hit: Array = []
	for e in main.targets():
		if e.dead or e.global_position.distance_to(at) > r + e.radius:
			continue
		e.take_hit(dmg, (e.global_position - at).normalized(), 140.0)
		if is_instance_valid(e) and not e.dead:
			load("res://scripts/combat/reactions.gd").apply(main, e, "burning", 2.0, "flare", maxf(1.0, dmg * 0.25))
		hit.append(e)
	main.fx_ring(at, col, r, 0.35, 5.0)
	main.fx_burst(at, Vector2.ZERO, col, 16, 260.0)
	main.light_flash(at, col, 1.4, 1.2, 0.3)
	main.sfx("burn", 1.1, -2.0)
	if grav:
		var where := Vector2.ZERO
		for e in hit:
			if is_instance_valid(e):
				where += e.global_position
		knot(main, _off(p, where / hit.size() if not hit.is_empty() else at), col)


# --- Echo of the body --------------------------------------------------------------------

## The climber's `part` did its own move (player.gd: a finisher landing, a
## roll, a parry...): with Echo on that mark and its wait run down, its spell
## fires by itself at half strength, free, toward `toward` if given; the mark flashes.
func body_move(p, part: String, toward = null) -> void:
	if p == null or not is_instance_valid(p) or p.dead or main.on_train:
		return
	var b = p.bonds.get(part)
	if b == null or b.has_method("tech_part") or String(active(part).get("trigger", "")) != "echo":
		return
	if float(echo_cd.get(part, 0.0)) > 0.0 or b.paralyzed or bool(b.spell().get("passive", false)):
		return
	if load("res://scripts/growth/mark_use.gd").dark(main.profile, part):
		return
	echo_cd[part] = float(RULES["echo_wait"])
	p.facet_flash[part] = float(RULES["echo_flash"])
	var col: Color = b.color()
	var spot: Vector2 = p.global_position + p._mark_anchor(part, p.aim.orthogonal())
	main.fx_ring(spot, col, 22.0, 0.3, 3.0)
	main.fx_burst(spot, Vector2.ZERO, col, 10, 180.0)
	main.light_flash(spot, col, 1.0, 1.0, 0.25)
	main.sfx("ready", 1.45, -4.0)
	var aim: Vector2 = p.aim
	if toward is Node and is_instance_valid(toward) and "global_position" in toward:
		var d: Vector2 = toward.global_position - p.global_position
		if d.length() > 1.0:
			p.aim = d.normalized()
	var om: float = b.overdraw_mult
	b.overdraw_mult = 1.0
	var was: Dictionary = main.blow_ctx
	var wb: bool = main.weapon_blow
	main.weapon_blow = false
	main.blow_ctx = load("res://scripts/climb/guardian_lessons.gd").cast_ctx(b, part)
	cast(p, b, true)
	main.blow_ctx = was
	main.weapon_blow = wb
	b.overdraw_mult = om
	p.aim = aim
	note_use(part, b.cost() * float(RULES["echo_power"]), "echo")


## Each tick (player.gd): Echo's waits, a barrier's shards, a mark's flash.
func tick(p, delta: float) -> void:
	for part in echo_cd.keys():
		echo_cd[part] = float(echo_cd[part]) - delta
		if float(echo_cd[part]) <= 0.0:
			echo_cd.erase(part)
	for part in p.facet_flash.keys():
		p.facet_flash[part] = float(p.facet_flash[part]) - delta
		if float(p.facet_flash[part]) <= 0.0:
			p.facet_flash.erase(part)
	if not p.facet_shards.is_empty():
		p.facet_shards["t"] = float(p.facet_shards["t"]) - delta
		if float(p.facet_shards["t"]) <= 0.0:
			p.facet_shards = {}


# --- Split's own shapes -------------------------------------------------------------------

## A barrier split: three shards circle the climber, each stopping one blow
## (up to RULES "shard_share" of the shell) before it breaks.
func shards(p, b, shield: float, seconds: float) -> void:
	var n := int(RULES["copies"])
	p.facet_shards = {"n": n, "total": n, "t": seconds, "block": shield * float(RULES["shard_share"]), "color": b.color()}
	main.fx_ring(p.global_position, b.color(), 46.0, 0.35, 3.0)
	main.sfx("parry", 0.8, -6.0)


## Where shard `i` circles now (local to the climber).
static func shard_spot(i: int, total: int) -> Vector2:
	return Vector2.from_angle(Time.get_ticks_msec() * 0.003 + TAU * i / maxf(1.0, total)) * 30.0


## A blow meets the shards: one breaks and takes what it can. Returns what's left of the blow.
func shard_block(p, dmg: float) -> float:
	var sh: Dictionary = p.facet_shards
	var n := int(sh.get("n", 0))
	if n <= 0:
		return dmg
	var take := minf(float(sh["block"]), dmg)
	sh["n"] = n - 1
	var col: Color = sh["color"]
	var at: Vector2 = p.global_position + shard_spot(n - 1, int(sh["total"]))
	main.fx_burst(at, Vector2.ZERO, col, 12, 220.0)
	main.fx_text(p.global_position + Vector2(0, -30), "Shard", col)
	main.sfx("hit_armor", 1.4, -4.0)
	if int(sh["n"]) <= 0:
		p.facet_shards = {}
	return dmg - take


## A kindled blade split: a landed swing throws three flame darts in a fan.
func flame_darts(p) -> void:
	var n := int(RULES["copies"])
	var spread := deg_to_rad(float(RULES["split_spread"]))
	var dmg: float = p.kindle_dmg * float(RULES["dart_power"])
	for i in n:
		var dir: Vector2 = p.aim.rotated(spread * (float(i) - float(n - 1) * 0.5))
		var d = main.spawn_player_arrow(p.global_position + dir * (p.radius + 8.0), dir * float(RULES["dart_speed"]), dmg, 60.0, false)
		d.style = "essence"
		d.tint = p.kindle_color
		d.life = 0.45
		d.on_strike.append(func(_shot, e):
			if is_instance_valid(e) and not e.dead:
				load("res://scripts/combat/reactions.gd").apply(main, e, "burning", 2.0, "kindle", maxf(1.0, dmg * 0.3)))
	main.sfx("burn", 1.4, -6.0)


## A rekindling split: three rings of fire roll out ahead in a fan.
func fire_rings(p, b, burn: float, _r: float) -> void:
	var n := int(RULES["copies"])
	var spread := deg_to_rad(float(RULES["split_spread"]) * 1.4)
	for i in n:
		var dir: Vector2 = p.aim.rotated(spread * (float(i) - float(n - 1) * 0.5))
		main.fields.add_wave(p.global_position, dir, float(RULES["ring_width"]), float(RULES["ring_travel"]), burn * float(RULES["ring_power"]), 60.0, false, b.color(),
			{"states": {"burning": 3.0}, "amount": maxf(1.0, burn * 0.5), "source": b})


## A called creature split: a smaller one, a share of the strength.
func small_ally(a) -> void:
	var k := float(RULES["ally_size"])
	a.max_hp *= k
	a.hp = a.max_hp
	a.dmg *= k
	a.scale = Vector2.ONE * 0.75


## An aura split: its three wisps (in the world) now.
func wisps(p, r: float) -> Array:
	var out: Array = []
	var t := Time.get_ticks_msec() * 0.001 * float(RULES["wisp_spin"])
	for i in int(RULES["copies"]):
		out.append(p.global_position + Vector2.from_angle(t + TAU * i / float(RULES["copies"])) * r * float(RULES["wisp_out"]))
	return out


func wisp_power() -> float:
	return float(RULES["wisp_power"])


func wisp_reach() -> float:
	return float(RULES["wisp_reach"])


## Drawn on the climber (player.gd overlay, local): a barrier's shards, an
## aura's wisps, a mark's Echo flash, each in its mark's colour.
func draw_on(p, c: CanvasItem) -> void:
	var bt := DrawUtil.Batch.new()
	var sh: Dictionary = p.facet_shards
	if not sh.is_empty():
		var col: Color = sh["color"]
		for i in int(sh["n"]):
			var at := shard_spot(i, int(sh["total"]))
			var d := at.normalized().orthogonal()
			bt.dot(at, 9.0, Color(col, 0.18))
			bt.poly(PackedVector2Array([at + d * 8.0, at + at.normalized() * 4.0, at - d * 8.0, at - at.normalized() * 4.0]), col.lightened(0.15))
	if p.aura_part != "" and p.aura_split:
		var r: float = p.aura_r * (p.firebird_aura if p.firebird_t > 0.0 else 1.0)
		for w in wisps(p, r):
			var lw: Vector2 = w - p.global_position
			bt.dot(lw, float(RULES["wisp_reach"]), Color(p.aura_color, 0.14))
			bt.ball(lw, 6.0, p.aura_color.lightened(0.2))
	for part in p.facet_flash:
		var b = p.bonds.get(part)
		if b == null:
			continue
		var k: float = clampf(float(p.facet_flash[part]) / float(RULES["echo_flash"]), 0.0, 1.0)
		var at: Vector2 = p._mark_anchor(part, p.aim.orthogonal()) + Vector2(0, -p.jump_height())
		bt.dot(at, 6.0 + 16.0 * (1.0 - k), Color(b.color(), 0.45 * k))
		bt.dot(at, 5.0, Color(b.color().lightened(0.5), k))
	bt.flush(c)
