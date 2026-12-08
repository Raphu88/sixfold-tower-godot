extends RefCounted
## FORCING essence into a full mark or Node. Every word and number of it is
## here (the moments are in main.gd force_crystal / force_tincture, the
## buttons on the Crystals and tinctures page, pour_page.gd).
##
## Eating a crystal or drinking a tincture only fills what a mark or a Node
## can take (essence_flow.gd): a mark takes what refills its use, a Node
## what it has room for; what can't go in stays a crystal. FORCING pushes
## essence in anyway, past full: it STRETCHES the part (a mark deepens, a
## Node's size grows) at FORCE "cost" times the essence its use would take
## for the same growth (a mark: what a stair spends to deepen it by use,
## its use refilled and the deepening paid, mark_use.gd USE; a Node: what
## its refilled use costs, unbound.gd GROW_COST). Its own kind pays fully,
## any other kind half (mark_use.gd and unbound.gd USE "other"). Using your power stays the main
## way to grow: forcing helps a neglected part catch up, never beats playing.
##
## STRAIN. Every forced essence adds strain.gd ADD "force" strain to that
## part (any kind alike), on the ONE strain ladder marks and Nodes share
## (strain.gd: Strained, Burned, Paralyzed, then a mark BURNS OUT or a Node
## CRACKS). No cap a climb: the strain is the brake. Forcing is a source
## that can reach the last step (an overdraw, wild essence and a technique
## never do by themselves). Strain fades at stairs and as a climb starts
## (strain.gd rest). In a climb the push starts from where the part stands
## now (an overdraw's burn, an Unbound's casting strain), and applies at
## once, mid-fight.
##
## WARN FIRST: forcing is its own button ("Force it", beside Eat, shown only
## when the part is full), and it always asks first (menu.gd ask), saying
## where it would leave the part.

const Bonds := preload("res://scripts/growth/bonds.gd")
const MarkUse := preload("res://scripts/growth/mark_use.gd")
const Unbound := preload("res://scripts/growth/unbound.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Strain := preload("res://scripts/growth/strain.gd")  # (the one strain ladder forcing pushes a part up)

## "cost": forced growth costs this many times the essence use-growth would.
## (A crystal forced, 10 essence, strains 12 (strain.gd ADD "force"): three
## stay short of Burned. A climber who force-eats every crystal they get,
## short of Burned (tests/progression_model.gd run / run_unbound with
## `force`), stays in the pace bands: a typical first mark still reaches
## step 12 after 22 climbs (summiting every climb, 8 against 9), the main
## Node level 12 after 23 (unchanged), and all six Nodes no sooner. Held by
## tests/parts/progression.gd and unbound_cup.gd; the rest by forcing.gd.)
static var FORCE := {"cost": 4.0}

static var TEXT := {
	# The page's buttons (pour_page.gd).
	"force": "Force it",
	"force_mark": "Force it: %s",
	"force_state": "%s  ·  %s",
	"force_head": "Full: Force it pushes past full (%dx the essence, and strain)",
	"tincture_force": "Force",
	# The pop-up (menu.gd ask).
	"ask_title": "Force it?",
	"ask_confirm": "Force it",
	"ask_mark": "Force %d %s essence into your %s mark, past full? It deepens it a little, at %d times the essence its use would take.",
	"ask_node": "Force %d %s essence into your %s, past full? It stretches it from size %s to %s, at %d times the essence its use would take.",
	"ask_other": "It isn't its own kind: it does %s as much.",
	"half": "half", "third": "a third",
	"to_strained": "This leaves your %s Strained: it refills a little slower until the strain fades at the stairs.",
	"to_burned": "This pushes your %s to Burned: its body part is weaker, and overdrawing it seizes it.",
	"to_burned_node": "This pushes your %s to Burned: its strain stays high, so its casts erupt sooner.",
	"to_paralyzed": "This pushes your %s to Paralyzed: it can't be cast until the strain fades.",
	"to_paralyzed_node": "This pushes your %s to Paralyzed: it goes dark, and nothing from it can be cast until the strain fades.",
	"stays": "Your %s stays %s, and the strain grows.",
	"to_burnout": "This pushes your %s past Paralyzed: the mark BURNS OUT. Dark for this climb and the next %d, shallower, and it counts as a slip toward a Maker. The guardians frown on a damaged mark.",
	"to_crack": "This pushes your %s past Paralyzed: it CRACKS and loses %s of its size.",
	"fades": "Strain eases at each stair (a Burned or Paralyzed part heals a step), and more as a climb starts.",
	# What forcing did (the toast, the feed).
	"forced_mark": "Forced %d %s essence into your %s mark: it deepens, strained",
	"forced_node": "Forced %d %s essence into your %s: size %s",
	"now": "Your %s is %s",
	"cracked": "Your %s cracks: it loses %s of its size (size %s)",
	"crack_title": "NODE CRACKED",
}


# --- where a part stands ---------------------------------------------------------------------

## The strain a push starts from: in a climb, where the part stands now
## (strain.gd now: an Unbound's casting strain too), else its lasting strain.
static func start_strain(prof, part: String, main = null) -> float:
	if main != null and not bool(main.get("on_train")) and main.get("profile") == prof:
		return Strain.now(main, part)
	return Strain.of(prof, part)


## The step a part stands on now.
static func rung(prof, part: String, main = null) -> int:
	return Strain.step_for(start_strain(prof, part, main))


# --- full, and what forcing would do -------------------------------------------------------------

## True when `part` can be forced with `kind`: it's full (eating would
## leave it nothing to take) but not grown as far as it goes. A marked
## climber's lit mark with no use waiting to be refilled, below its last
## step; an Unbound's awake Node with no room for the kind and no use
## waiting, below its biggest size. Never on the bondless first climb.
static func can_force(prof, part: String, kind: String) -> bool:
	if prof == null or not part in Bonds.PARTS or not Essence.KINDS.has(kind):
		return false
	if Unbound.is_on(prof):
		if not Unbound.awake(prof, part) or Unbound.sealed(prof, part):
			return false
		if Unbound.size(prof, part) >= Unbound.Core.CAP - 0.0001:
			return false
		return Unbound.take_limit(prof, part, kind) <= 0.0001 and Unbound.used(prof, part) <= 0.0001
	if not prof.bonds.has(part) or MarkUse.dark(prof, part):
		return false
	var top := float(prof.STEP_XP[prof.STEP_XP.size() - 1])
	return float(prof.bonds[part]["xp"]) < top - 0.0001 and MarkUse.used(prof, part) <= 0.0001


## The parts a crystal of `kind` could be forced into: the Unbound, the
## Node it flows to; the marked, each full mark.
static func targets(prof, kind: String) -> Array:
	if prof == null:
		return []
	if Unbound.is_on(prof):
		var at := Unbound.part_for(prof, kind)
		return [at] if can_force(prof, at, kind) else []
	return Bonds.PARTS.filter(func(p): return can_force(prof, p, kind))


## Banked essence a mark's use spends for each 1 depth it grows (its use
## refilled, and the deepening paid: mark_use.gd USE).
static func mark_use_cost() -> float:
	var d := maxf(0.0001, float(MarkUse.USE["deepen"]))
	return (1.0 + d * float(MarkUse.USE["cost"])) / d


## How far `essence` of `kind` forced into a mark deepens it (before a
## faint mark's debt; not past its last step).
static func mark_growth(prof, part: String, kind: String, essence: float) -> float:
	if not prof.bonds.has(part):
		return 0.0
	var b: Dictionary = prof.bonds[part]
	var top := float(prof.STEP_XP[prof.STEP_XP.size() - 1])
	var debt := float(b.get("debt", 0.0)) if bool(b.get("faint", false)) else 0.0
	var g: float = essence * MarkUse.rate(prof, part, kind) * prof.body_drag() / maxf(0.0001, float(FORCE["cost"]) * mark_use_cost())
	return minf(g, maxf(0.0, top - float(b["xp"])) + debt)


## The size a Node would reach with `essence` of `kind` forced into it.
static func node_size_after(prof, part: String, kind: String, essence: float) -> float:
	var s := Unbound.size(prof, part)
	var left := essence * Unbound.pay_rate(prof, part, kind)
	var k := maxf(0.0001, float(FORCE["cost"]))
	for _i in 64:
		if left <= 0.0001 or s >= Unbound.Core.CAP - 0.0001:
			break
		var band := Unbound.cost_band(s)
		var cost := float(Unbound.GROW_COST[band]) * k
		var to_next := maxf(0.0001, float(band + 1) * Unbound.COST_BAND - s)
		var g := minf(left * Unbound.COST_BAND / cost, to_next)
		s += g
		left -= g * cost / Unbound.COST_BAND
	return minf(s, Unbound.Core.CAP)


## What forcing `essence` of `kind` into `part` would do, without doing it:
## {"before", "after" (steps: STEADY..BROKEN), "strain" (after), "growth"
## (a mark's depth, or a Node's size gained), "size" (a Node's after), "own"
## (its own kind), "node" (true for the Unbound)}.
static func preview(prof, part: String, kind: String, essence: float, main = null) -> Dictionary:
	var s0 := start_strain(prof, part, main)
	var before := Strain.step_for(s0)
	var s1 := s0 + maxf(0.0, essence) * float(Strain.ADD["force"])
	var node := Unbound.is_on(prof)
	var out := {"before": before, "after": maxi(before, Strain.step_for(s1)), "strain": s1, "node": node, "growth": 0.0, "size": 0.0, "own": true}
	if node:
		var after := node_size_after(prof, part, kind, essence)
		out["size"] = after
		out["growth"] = after - Unbound.size(prof, part)
		out["own"] = Unbound.pay_rate(prof, part, kind) >= 0.999
	else:
		out["growth"] = mark_growth(prof, part, kind, essence)
		out["own"] = MarkUse.rate(prof, part, kind) >= 0.999
	return out


## The pop-up's words: what forcing would grow, and where it leaves the part.
static func ask_text(prof, part: String, kind: String, essence: float, main = null) -> String:
	var pv := preview(prof, part, kind, essence, main)
	var name := Strain.part_name(prof, part)
	var lines: Array = []
	var k := int(round(float(FORCE["cost"])))
	if bool(pv["node"]):
		lines.append(String(TEXT["ask_node"]) % [int(essence), Essence.display(kind), name, Unbound._num(Unbound.size(prof, part)), Unbound._num(float(pv["size"])), k])
	else:
		var bond := String(Bonds.BONDS.get(String(prof.bonds[part]["id"]), {}).get("name", name))
		lines.append(String(TEXT["ask_mark"]) % [int(essence), Essence.display(kind), bond, k])
	if not bool(pv["own"]):
		var r: float = Unbound.pay_rate(prof, part, kind) if bool(pv["node"]) else MarkUse.rate(prof, part, kind)
		lines.append(String(TEXT["ask_other"]) % (TEXT["half"] if r >= 0.45 else TEXT["third"]))
	lines.append(outcome_text(prof, part, int(pv["before"]), int(pv["after"])))
	if int(pv["after"]) < Strain.BROKEN:
		lines.append(String(TEXT["fades"]))
	return " ".join(lines)


## Where a push leaves the part, in a line ("This pushes your Hand to Burned...").
static func outcome_text(prof, part: String, before: int, after: int) -> String:
	var name := Strain.part_name(prof, part)
	var node := Unbound.is_on(prof)
	if after >= Strain.BROKEN:
		if node:
			return String(TEXT["to_crack"]) % [name, Unbound._num(float(Strain.EFFECT["crack"]))]
		return String(TEXT["to_burnout"]) % [name, int(MarkUse.BURN["dark_climbs"])]
	if after == before:
		return String(TEXT["stays"]) % [name, Strain.word(after)]
	match after:
		Strain.PARALYZED:
			return String(TEXT["to_paralyzed_node" if node else "to_paralyzed"]) % name
		Strain.BURNED:
			return String(TEXT["to_burned_node" if node else "to_burned"]) % name
	return String(TEXT["to_strained"]) % name


# --- forcing ---------------------------------------------------------------------------------

## Forces `essence` of `kind` into `part` (the crystal or tincture already
## taken): it stretches the part at FORCE "cost" and adds strain; pushed past
## paralyzed, a mark burns out (mark_use.gd burn_out) or a Node cracks.
## Returns {"lines", "growth", "rung" (the step after), "broke" (true if it
## burned out or cracked), "maker" (a burnout that brings a Maker),
## "burnout" (burn_out's lines)}.
static func force(prof, part: String, kind: String, essence: float, main = null) -> Dictionary:
	var out := {"lines": [], "growth": 0.0, "rung": Strain.STEADY, "broke": false, "maker": false, "burnout": []}
	if prof == null or essence <= 0.0 or not part in Bonds.PARTS:
		return out
	var pv := preview(prof, part, kind, essence, main)
	var name := Strain.part_name(prof, part)
	var shown := Essence.display(kind)
	if Unbound.is_on(prof):
		var s0 := Unbound.size(prof, part)
		Unbound._grow(prof, part, essence * Unbound.pay_rate(prof, part, kind), Unbound.Core.CAP, 1.0 / maxf(0.0001, float(FORCE["cost"])))
		Unbound.Core.sync(prof)
		out["growth"] = Unbound.size(prof, part) - s0
		out["lines"].append(String(TEXT["forced_node"]) % [int(essence), shown, name, Unbound._num(Unbound.size(prof, part))])
	else:
		var g := mark_growth(prof, part, kind, essence)
		var xp0 := float(prof.bonds[part]["xp"])
		var said: Array = MarkUse.deepen_mark(prof, part, g)
		out["growth"] = float(prof.bonds[part]["xp"]) - xp0
		var bond := String(Bonds.BONDS.get(String(prof.bonds[part]["id"]), {}).get("name", name))
		out["lines"].append(String(TEXT["forced_mark"]) % [int(essence), shown, bond])
		out["lines"].append_array(said)
	# The strain, on the one ladder (strain.gd add): the push adds to its
	# lasting strain; reaching the break from where the part stands now (an
	# Unbound's casting strain counts) burns a mark out or cracks a Node.
	var res: Dictionary
	if int(pv["after"]) >= Strain.BROKEN:
		res = Strain.break_part(prof, part)
		res["broke"] = true
	else:
		res = Strain.add(prof, part, maxf(0.0, essence) * float(Strain.ADD["force"]), "force")
	if bool(res["broke"]):
		out["broke"] = true
		out["rung"] = Strain.BROKEN
		out["maker"] = bool(res["maker"])
		out["burnout"] = res["burnout"]
		out["lines"].append_array(res["lines"])
		return out
	out["rung"] = int(pv["after"])
	out["lines"].append(String(TEXT["now"]) % [name, Strain.word(int(pv["after"]))])
	return out
