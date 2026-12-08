extends RefCounted
## ONE STRAIN LADDER, for marks and Nodes alike. Every word, colour and
## number of it is here (the moments are in main.gd, player.gd, bond.gd,
## unbound_run.gd, forcing.gd and wild_towers.gd; the climber screen, the
## HUD and the Body tab all draw it with hud_into and say it with words).
##
## ONE VALUE A PART (0 to LADDER "break"): a marked climber's in
## profile.bonds part -> "strain", an Unbound's in unbound.gd state
## "strain" (part -> value), saved with the climber. Its STEPS, the same
## words everywhere:
##   Steady      no strain
##   Strained    above 0: it refills a little slower (EFFECT "slow": a
##               mark's pool, a Node's technique)
##   Burned      from LADDER "burned": a mark's body part is weaker
##               (bonds.gd PART_BURN); a Node runs hot (its techniques hit
##               harder but may waver: unbound_run.gd)
##   Paralyzed   from LADDER "paralyzed": a mark can't be cast (holding its
##               button forces a cast, which burns it out); a Node is dark
##   Burnt out / at LADDER "break": a mark BURNS OUT (mark_use.gd burn_out:
##   Cracked     dark for climbs, shallower, counted as a slip toward a
##               Maker, the guardians frown); a Node CRACKS (it loses
##               EFFECT "crack" of its size, never falling asleep, and keeps
##               EFFECT "crack_strain")
##
## SOURCES (one place adds each: add / step_up), and how much:
##   overdraw     a cast with too little essence: a step up (to the next
##                step's floor: Burned, then Paralyzed, where the cast also
##                tears health from you); never the last step by itself
##   forced cast  holding a paralyzed mark's button: the last step (burnt out)
##   force        essence forced past full (forcing.gd): ADD "force" an
##                essence (a crystal, 12); it can reach the last step
##   wild         a wild tower's storm catching a marked climber
##                (wild_towers.gd): a step up, never the last step by itself
##   cast         an Unbound's technique or Raw Burst (technique.gd STRAIN,
##                raw_burst.gd RAW): its strain in the moment. A cast that
##                takes a Node to Paralyzed ERUPTS (unbound_run.gd: it hurts
##                badly, and the Node is dark until it eases); never the last
##                step by itself
## (The Unbound are fed by wild essence instead: wild_towers.gd FEED.)
##
## FADING (one place: rest / ease):
##   a stair      a Burned or Paralyzed part comes down a step (as far into
##                the step below as it was into its own: an overdraw's burn
##                is healed, a paralysis is a burn again); a Strained one
##                eases FADE "stair"
##   a camp       its rest heals a step too (after its stair)
##   a new climb  every part starts below Burned, then eases FADE "climb"
##   in a fight   the strain of an Unbound's casts eases while the part
##                rests (FADE "rest" seconds without a cast, then FADE
##                "ease" a second), down to the part's lasting strain; the
##                next floor's stair takes what is left of it (unbound_run.gd
##                fresh). The rest waits for a stair.
##   (An Unbound's Broad Back makes the easing twice as fast.) Healing a
##   burn (a Cleansing Tonic, Shed, Mend's transfer, a graft) brings a part
##   below Burned the same way a stair does.
##
## WHAT PUSHED IT: the last source is kept beside the value ("strain_by"),
## for the words. OLD SAVES: forcing's saved strain was this value already
## (marks and Nodes alike); burns and the Unbound's strain meter were never
## saved; migrate() keeps every value in bounds.

const Bonds := preload("res://scripts/bonds.gd")
const Unbound := preload("res://scripts/unbound.gd")
const MarkUse := preload("res://scripts/mark_use.gd")

## The steps, in strain: Burned from "burned", Paralyzed from "paralyzed";
## reaching "break" burns a mark out or cracks a Node.
static var LADDER := {"burned": 40.0, "paralyzed": 70.0, "break": 100.0}
## "force": strain each essence forced past full adds (a crystal forced, 10
## essence, strains 12: three stay short of Burned). The overdraw and wild
## essence add a step; a technique its own strain (technique.gd STRAIN).
static var ADD := {"force": 1.2}
## "stair" / "climb": what a Strained part eases at a stair / as a climb
## starts; "rest": seconds without a cast before an Unbound's casting strain
## eases, "ease" a second after that.
static var FADE := {"stair": 4.0, "climb": 20.0, "rest": 1.5, "ease": 6.3}
## "slow": how much slower a Strained part refills (a share); "crack": size a
## cracked Node loses; "crack_strain": the strain it keeps; "erupt_to": where
## an eruption leaves a Node's strain (just short of the break: dark until it eases).
static var EFFECT := {"slow": 0.25, "crack": 8.0, "crack_strain": 40.0, "erupt_to": 99.5}
## Each step's colour (the HUD's bar, the cards' words), flat as warnings are.
static var COLORS := {
	"steady": Color(0.62, 0.6, 0.66),
	"strained": Color(0.95, 0.75, 0.35),
	"burned": Color(1.0, 0.45, 0.2),
	"paralyzed": Color(0.9, 0.16, 0.14),
	"broken": Color(0.45, 0.42, 0.5),
}

const STEADY := 0
const STRAINED := 1
const BURNED := 2
const PARALYZED := 3
const BROKEN := 4
const KEYS := ["steady", "strained", "burned", "paralyzed", "broken"]
## Strain that eases in a fight while the part rests (the rest waits for a stair).
const SHALLOW := ["cast"]
## Sources that never take a part to the last step by themselves.
const CAPPED := ["overdraw", "wild", "cast"]

static var TEXT := {
	"steps": ["steady", "strained", "burned", "paralyzed", "burnt out"],
	"Steps": ["Steady", "Strained", "Burned", "Paralyzed", "Burnt out"],
	"broken_node": "cracked", "Broken_node": "Cracked",
	# What each step does (a mark / a Node).
	"does_mark": ["", "refills a little slower", "its body part is weaker; overdraw it again and it seizes", "it can't be cast (hold its button to force it: it burns out)", "dark for climbs"],
	"does_node": ["", "its technique refills a little slower", "runs hot: hits harder, may waver", "dark: nothing from it can be cast", "it loses size"],
	# How it fades, by step.
	"fades": ["", "eases a little at each stair", "heals a step at the next stair", "heals a step at the next stair", ""],
	"eases_rest": "eases while you rest it",
	# What pushed it last.
	"by": {"overdraw": "overdrawn", "forced_cast": "a forced cast", "force": "forced past full", "wild": "wild essence", "cast": "your techniques", "": ""},
	# The words a part carries (HUD hover help, the climber screen's cards, the Body tab).
	"line": "Strain: %s",
	"line_by": "Strain: %s (%s)",
	"line_full": "Strain: %s (%s). %s; %s.",
	"line_does": "Strain: %s. %s; %s.",
	"card": "%s  ·  %s",
	"help": "Strain, the one ladder for marks and Nodes: Strained, Burned, Paralyzed, then a mark burns out and a Node cracks. Overdrawing, forcing past full, wild essence and the Unbound's techniques all push it. A stair heals a Burned or Paralyzed part a step and eases the rest; a new climb starts every part below Burned.",
	# The stairs and a new climb.
	"eased": "The strain in your %s fades",
	"eased_to": "The strain in your %s eases: %s now",
	"still": "Your %s is still %s",
	"healed": "Your %s heals a step: %s now",
	# A cast that erupts (an Unbound's Node pushed to Paralyzed).
	"erupt": "%s erupts! -%d",
}


# --- the value ---------------------------------------------------------------------------------

## A part's lasting strain (0 when none): what it carries from stair to stair.
static func of(prof, part: String) -> float:
	if prof == null:
		return 0.0
	if Unbound.is_on(prof):
		var d = Unbound.state(prof).get("strain", {})
		return float(d.get(part, 0.0)) if d is Dictionary else 0.0
	return float(prof.bonds.get(part, {}).get("strain", 0.0))


## Sets a part's lasting strain (0 clears it), and what pushed it (`by`,
## kept when ""). A marked climber's part with no mark has nowhere to keep it.
static func set_strain(prof, part: String, s: float, by := "") -> void:
	if prof == null:
		return
	s = clampf(s, 0.0, float(LADDER["break"]))
	var vals: Dictionary
	var bys: Dictionary
	var key := part
	if Unbound.is_on(prof):
		var st: Dictionary = Unbound.state(prof)
		if not (st.get("strain") is Dictionary):
			st["strain"] = {}
		if not (st.get("strain_by") is Dictionary):
			st["strain_by"] = {}
		vals = st["strain"]
		bys = st["strain_by"]
	elif prof.bonds.has(part):
		vals = prof.bonds[part]  # (a mark keeps it on its own record: "strain", "strain_by")
		bys = vals
		key = ""
	else:
		return
	var vk := key if key != "" else "strain"
	var bk := key if key != "" else "strain_by"
	if s <= 0.0001:
		vals.erase(vk)
		bys.erase(bk)
	else:
		vals[vk] = s
		if by != "":
			bys[bk] = by


## What pushed a part last ("" when nothing has).
static func by(prof, part: String) -> String:
	if prof == null:
		return ""
	if Unbound.is_on(prof):
		var d = Unbound.state(prof).get("strain_by", {})
		return String(d.get(part, "")) if d is Dictionary else ""
	return String(prof.bonds.get(part, {}).get("strain_by", ""))


## A part's strain now, in a climb: its lasting strain, and (an Unbound's)
## the strain of its casts still easing (unbound_run.gd fresh).
static func now(main, part: String) -> float:
	if main == null:
		return 0.0
	var s := of(main.profile, part)
	var ub = main.get("unbound")
	if ub != null and is_instance_valid(ub) and bool(ub.on):
		s += float(ub.fresh.get(part, 0.0))
	return minf(s, float(LADDER["break"]))


# --- the steps --------------------------------------------------------------------------------

## The step a strain stands on (STEADY to PARALYZED; BROKEN at the break).
static func step_for(s: float) -> int:
	if s >= float(LADDER["break"]) - 0.0001:
		return BROKEN
	if s >= float(LADDER["paralyzed"]) - 0.0001:
		return PARALYZED
	if s >= float(LADDER["burned"]) - 0.0001:
		return BURNED
	if s > 0.0001:
		return STRAINED
	return STEADY


## The step a part's lasting strain stands on.
static func step_of(prof, part: String) -> int:
	return step_for(of(prof, part))


## The least strain on a step.
static func floor_of(st: int) -> float:
	match st:
		BROKEN:
			return float(LADDER["break"])
		PARALYZED:
			return float(LADDER["paralyzed"])
		BURNED:
			return float(LADDER["burned"])
		STRAINED:
			return 0.0001
	return 0.0


## The most a source can push a part to (just short of the break for the
## sources that never break a part by themselves).
static func cap_for(source: String) -> float:
	return float(LADDER["break"]) - (0.5 if source in CAPPED else 0.0)


## A step's word ("burned"); `cap` for "Burned"; a Node's last step is "cracked".
static func word(st: int, cap := false, node := false) -> String:
	if st >= BROKEN and node:
		return String(TEXT["Broken_node" if cap else "broken_node"])
	var words: Array = TEXT["Steps" if cap else "steps"]
	return String(words[clampi(st, 0, words.size() - 1)])


## A step's colour.
static func color(st: int) -> Color:
	return COLORS.get(KEYS[clampi(st, 0, KEYS.size() - 1)], Color.WHITE)


## A part's name for the words: "Hand" (a marked part), "Hand Node" (the Unbound).
static func part_name(prof, part: String) -> String:
	if Unbound.is_on(prof):
		return Unbound.node_name(part)
	return String(Bonds.PART_NAMES.get(part, part))


## How much slower a part on this step refills (1: not at all).
static func fill_mult(st: int) -> float:
	return 1.0 - clampf(float(EFFECT["slow"]), 0.0, 0.95) if st >= STRAINED else 1.0


# --- adding strain (every source comes here) ---------------------------------------------------

## Adds `amount` of strain to a part's lasting strain from `source` (see the
## top). A source that can break the part and reaches the break burns a mark
## out or cracks a Node (break_part). Returns {"before", "after" (steps),
## "broke", "lines", "maker", "burnout"}.
static func add(prof, part: String, amount: float, source: String) -> Dictionary:
	var s0 := of(prof, part)
	var out := {"before": step_for(s0), "after": step_for(s0), "broke": false, "lines": [], "maker": false, "burnout": []}
	if prof == null or amount <= 0.0:
		return out
	var s1 := minf(s0 + amount, cap_for(source))
	if step_for(s1) >= BROKEN:
		out.merge(break_part(prof, part), true)
		out["after"] = BROKEN
		out["broke"] = true
		return out
	set_strain(prof, part, s1, source)
	out["after"] = step_for(s1)
	return out


## Pushes a part a step up (an overdraw, wild essence): to the next step's
## floor, never to the last step. Returns the step it stands on now.
static func step_up(prof, part: String, source: String) -> int:
	var st := step_of(prof, part)
	if st >= PARALYZED:
		return st
	set_strain(prof, part, maxf(of(prof, part), floor_of(st + 1)), source)
	return step_of(prof, part)


## The last step: a mark burns out (mark_use.gd burn_out), a Node cracks.
## Returns {"lines", "maker" (a burnout that brings a Maker), "burnout"
## (burn_out's lines), "cracked" (true for a Node)}.
static func break_part(prof, part: String) -> Dictionary:
	var out := {"lines": [], "maker": false, "burnout": [], "cracked": false}
	if prof == null:
		return out
	if Unbound.is_on(prof):
		var s := Unbound.size(prof, part)
		var now_size := maxf(Unbound.WAKE_SIZE, s - float(EFFECT["crack"]))
		Unbound.set_size(prof, part, now_size)
		Unbound.Core.sync(prof)
		set_strain(prof, part, float(EFFECT["crack_strain"]), by(prof, part))
		out["cracked"] = true
		out["lines"].append(String(load("res://scripts/forcing.gd").TEXT["cracked"]) % [part_name(prof, part), Unbound._num(s - now_size), Unbound._num(now_size)])
		return out
	set_strain(prof, part, 0.0)
	var burnt: Dictionary = MarkUse.burn_out(prof, part)
	out["maker"] = bool(burnt["maker"])
	out["burnout"] = burnt["lines"]
	out["lines"].append_array(burnt["lines"])
	return out


# --- fading (every rest comes here) ------------------------------------------------------------

## A value one step down: a Burned or Paralyzed strain comes down a step,
## as far into the step below as it was into its own. A Strained (or
## Steady) one is unchanged.
static func step_down(s: float) -> float:
	var st := step_for(s)
	if st < BURNED:
		return s
	st = mini(st, PARALYZED)
	var lo := floor_of(st)
	var hi := floor_of(st + 1)
	var k := clampf((s - lo) / maxf(hi - lo, 0.0001), 0.0, 0.9999)
	var lo2 := 0.0 if st - 1 <= STRAINED else floor_of(st - 1)
	return lo2 + k * (lo - lo2)


## Brings a part below `st` a step at a time (healing a burn: below Burned).
static func heal_below(prof, part: String, st := BURNED) -> void:
	var s := of(prof, part)
	for _i in 4:
		if step_for(s) < st:
			break
		s = step_down(s)
	set_strain(prof, part, s, by(prof, part))


## How much faster strain fades for this climber (an Unbound's Broad Back).
static func fade_mult(prof) -> float:
	return maxf(1.0, Unbound.gift(prof, "fade")) if prof != null and Unbound.is_on(prof) else 1.0


## Every strained part rests: `steps` steps down (each only from Burned or
## higher: 99 to bring it below Burned), then eases `amount` (Broad Back:
## faster). Returns the lines (healed, eased, still).
static func rest(prof, steps: int, amount: float) -> Array:
	var lines: Array = []
	if prof == null:
		return lines
	var node := Unbound.is_on(prof)
	for part in Bonds.PARTS:
		var s := of(prof, part)
		if s <= 0.0:
			continue
		var r0 := step_for(s)
		var s1 := s
		for _i in mini(steps, 4):
			if step_for(s1) < BURNED:
				break
			s1 = step_down(s1)
		if step_for(s1) <= STRAINED:
			s1 = maxf(0.0, s1 - amount * fade_mult(prof))
		set_strain(prof, part, s1, by(prof, part))
		var r1 := step_for(s1)
		var name := part_name(prof, part)
		if r1 == STEADY:
			lines.append(String(TEXT["eased"]) % name)
		elif r1 < r0 and r0 >= BURNED:
			lines.append(String(TEXT["healed"]) % [name, word(r1, false, node)])
		elif r1 < r0:
			lines.append(String(TEXT["eased_to"]) % [name, word(r1, false, node)])
		elif r1 >= BURNED:
			lines.append(String(TEXT["still"]) % [name, word(r1, false, node)])
	return lines


## A stair: a Burned or Paralyzed part heals a step; a Strained one eases FADE "stair".
static func stair(prof) -> Array:
	return rest(prof, 1, float(FADE["stair"]))


## A camp's rest (after its stair): a Burned or Paralyzed part heals a step more.
static func camp(prof) -> Array:
	return rest(prof, 1, 0.0)


## A new climb: every part starts below Burned, then eases FADE "climb".
static func new_climb(prof) -> Array:
	return rest(prof, 99, float(FADE["climb"]))


# --- in a climb --------------------------------------------------------------------------------

## True where strain counts: in a tower (not the arena or the practice
## room, where marks always start whole).
static func counts(main) -> bool:
	return main != null and not (main.has_method("practice_or_arena") and main.practice_or_arena())


## Ties the climber's carried marks to their strain on the record (main.gd
## calls it after bonds are rebuilt, at a stair, a camp and a new climb):
## a mark's burned and paralyzed are its strain's steps (bond.gd). In the
## arena and the practice room they keep their own, apart (free_bond).
static func apply(main) -> void:
	if main == null or main.get("profile") == null:
		return
	var p = main.get("player")
	if p == null or not is_instance_valid(p):
		return
	var tied := counts(main)
	for b in p.bonds.values():
		if b.has_method("tech_part"):
			continue  # (an Unbound's technique or Raw Burst reads its Node's strain: unbound_run.gd)
		if tied:
			b.strain_home = main.profile
		elif b.strain_home != null:
			free_bond(b)


## A mark carried where strain doesn't count (the arena, the practice room):
## it keeps its own strain apart from the record, starting whole.
static func free_bond(b) -> void:
	if b == null or b.has_method("tech_part"):
		return
	b.strain_home = null
	b.own_strain = 0.0


## Migrates an old save's strain (profile.gd load_save): every value a
## number within bounds (never at the break: it would have broken), what
## pushed it a word.
static func migrate(prof) -> void:
	if prof == null:
		return
	var top := float(LADDER["break"]) - 0.5
	for part in prof.bonds:
		var b = prof.bonds[part]
		if not (b is Dictionary) or not b.has("strain"):
			continue
		var s = b["strain"]
		if not (s is float or s is int) or float(s) <= 0.0:
			b.erase("strain")
			b.erase("strain_by")
		else:
			b["strain"] = minf(float(s), top)
	var st = prof.unbound
	if st is Dictionary and st.get("strain") is Dictionary:
		var d: Dictionary = st["strain"]
		for part in d.keys():
			var s = d[part]
			if not (s is float or s is int) or float(s) <= 0.0 or not part in Bonds.PARTS:
				d.erase(part)
			else:
				d[part] = minf(float(s), top)
	elif st is Dictionary and st.has("strain"):
		st["strain"] = {}


# --- the words and the bar (the one display) -------------------------------------------------

## A part's strain in words: "Strain: Burned (wild essence). Its body part
## is weaker...; heals a step at the next stair." ("" while Steady). `s` the
## strain to tell (now, in a climb), `fresh` part of it still easing.
static func words(prof, part: String, s: float, fresh := 0.0, full := true) -> String:
	var st := step_for(s)
	if st == STEADY:
		return ""
	var node := Unbound.is_on(prof)
	var w := word(st, true, node)
	var src := String(TEXT["by"].get("cast" if fresh > 0.0 and fresh >= s - fresh else by(prof, part), ""))
	if not full:
		return String(TEXT["line_by"]) % [w, src] if src != "" else String(TEXT["line"]) % w
	var does := String((TEXT["does_node"] if node else TEXT["does_mark"])[mini(st, BROKEN)])
	var fades := String(TEXT["eases_rest"]) if fresh > 0.0 and of(prof, part) < floor_of(maxi(st, STRAINED)) else String(TEXT["fades"][mini(st, BROKEN)])
	does = does[0].to_upper() + does.substr(1) if does != "" else does
	if src != "":
		return String(TEXT["line_full"]) % [w, src, does, fades]
	return String(TEXT["line_does"]) % [w, does, fades]


## The words for a part in a climb (its strain now) or on the train.
static func words_now(main, part: String, full := true) -> String:
	if main == null or main.profile == null:
		return ""
	var ub = main.get("unbound")
	var fresh := float(ub.fresh.get(part, 0.0)) if ub != null and is_instance_valid(ub) and bool(ub.on) else 0.0
	return words(main.profile, part, now(main, part), fresh, full)


## The slim bar under a medallion (the HUD, for marks and techniques alike):
## filled to the strain in its step's colour, a stud where Burned and
## Paralyzed begin, grey while a Node is dark or a mark paralyzed.
static func hud_into(b, c: Vector2, r: float, s: float) -> void:
	var UI = load("res://scripts/ui.gd")
	var w := r * 2.0
	var at := c + Vector2(-r, r + 6.0)
	var top := float(LADDER["break"])
	var st := step_for(s)
	UI.gauge_into(b, Rect2(at, Vector2(w, 3.0)), clampf(s / top, 0.0, 1.0), color(st), -1.0, Color(), 0)
	for key in ["burned", "paralyzed"]:
		var x := w * float(LADDER[key]) / top
		var past := s >= float(LADDER[key]) - 0.0001
		UI.diamond_into(b, at + Vector2(x, 1.5), 2.6, UI.OUTLINE)
		UI.diamond_into(b, at + Vector2(x, 1.5), 1.6, color(BURNED if key == "burned" else PARALYZED) if past else UI.GILT_HI)
