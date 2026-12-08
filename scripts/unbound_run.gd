extends Node2D
## The Unbound in a climb (main.gd owns one: `main.unbound`): strain and
## eruptions, the techniques' bolts, landings and bleeds, punching through
## the tower's barriers, and the choices the beasts offer (the refusal at
## the Regard, condensing at a summit). Words and numbers are
## here and in unbound.gd / technique.gd.
##
## RAW BURST (raw_burst.gd): until a Node reaches level 3 an Unbound carries
##   the infancy of a technique, the first raw shaping of essence without a
##   mark, on the button of the Node it grows in (give, raw_cast); when the
##   first young technique arrives it blooms into it (_bloom).
## TECHNIQUES: a Node at level 3 (unbound.gd TECH_LEVEL) carries one, on its
##   mark button; give() brings each up to date with its Node's essence
##   (unbound.gd sync_techs) and says the first time a Node awakens, grows
##   with use, reaches level 3, 6 or 12, is pure or core-led (the Entity's moments).
## USE: what a Node's technique spends on a cast (and its boost), or before
##   it has one what its own action does, is noted as use (unbound.gd
##   note_use): refilled at the stair, it grows the Node.
## MINOR ABILITIES: from unbound.gd MINOR_LEVEL, now and then a part's own
##   action carries a touch of what leads it to the nearest foe (_minor).
## FILL: each technique fills from its body part's actions (part_action, from
##   player.gd _part_action), like a mark's bond; full, it casts without
##   spending anything (technique.gd CHARGE); cast early and the missing
##   share adds strain. BOOST: carried essence of its kinds is spent on a
##   cast for more power (automatic; the Techniques tab can switch it off).
## STRAIN (strain.gd: the one ladder marks and Nodes share): each cast
##   strains the technique's Node (`fresh`, on top of its lasting strain:
##   strain.gd now). Strained, its technique refills a little slower; Burned,
##   it runs hot: its techniques hit HOT_POWER harder but may waver (WAVER:
##   half strength, off aim); a cast that takes it to Paralyzed ERUPTS: you
##   lose ERUPT_HURT of your health (it can kill), raw essence shows there,
##   and the Node is dark (nothing from it can be cast) until it eases below
##   Paralyzed (strain.gd EFFECT "erupt_to"). A cast never takes it to the
##   last step. The strain of its casts eases while you don't cast from the
##   part (strain.gd FADE "rest", then "ease" a second), down to its lasting
##   strain (forcing past full, strain.gd), and the next floor's stair takes
##   what is left of it. A Node paralyzed by its lasting strain stays dark
##   until a stair heals it a step.
## BARRIERS: a vault's seal, a lock-in room's shut doorway and the Proving's
##   sealed reliquary. (The stair's own barrier, its gate or ward, is
##   climb_shape.gd's: anyone may slip past or break it, for a horde.) Hold a strike against one with bare
##   fists (FISTS hold): each blow drains unbanked essence, hurts your hands
##   and cracks it; BLOWS of them break it, skipping its challenge and
##   forfeiting its reward. The very first blow ever only makes it shudder
##   (the warning). Only on the bondless first climb do bare fists break a
##   barrier, and breaking one breaks the tower's rules: at the Regard the
##   beast refuses to mark you (broke_rules). After the first climb a
##   marked climber's fists only make a barrier shudder. Once Unbound: raw
##   essence from a step away (any melee weapon or fists), costing essence,
##   not health, and cracking it faster.

const Unbound := preload("res://scripts/unbound.gd")
const Tech := preload("res://scripts/technique.gd")
const TechBond := preload("res://scripts/technique_bond.gd")
const TreeRules := preload("res://scripts/tree.gd")
const Library := preload("res://scripts/library.gd")
const Secret := preload("res://scripts/secret.gd")
const Draw := preload("res://scripts/draw_util.gd")
const Palette := preload("res://scripts/palette.gd")
const UI := preload("res://scripts/ui.gd")
const Particles := preload("res://scripts/particles.gd")
const Lessons := preload("res://scripts/guardian_lessons.gd")
const Strain := preload("res://scripts/strain.gd")  # (the one strain ladder: a Node's lasting strain, and its casts' on top)
const RawBurst := preload("res://scripts/raw_burst.gd")  # (the infancy of a technique: before any Node reaches level 3)

const HOT_POWER := 1.25
const WAVER := 0.35
const WAVER_POWER := 0.5
const ERUPT_HURT := 0.45
const GLOW_TIME := 6.0  # seconds raw essence shows on a part after it erupts
## Fists: hold the strike this long for a blow; reach from your edge;
## each blow drains this much unbanked essence and costs this much health
## (twice that with almost nothing to drain; never the last of it). Raw
## essence (the Unbound): this reach, this much essence a blow, this many cracks a blow.
const FISTS := {"hold": 0.45, "reach": 26.0, "drain": 4.0, "hurt": 5.0, "raw_reach": 90.0, "raw_cost": 6.0, "raw_blows": 2}
const BLOWS := {"stair": 4, "vault": 4, "gate": 3, "proving": 5}
## Seconds a refusal ignores presses after it opens (it's for good).
const GRACE := 0.8
const RAW := Color(0.92, 0.9, 1.0)

static var TEXT := {
	"shudder": "It shudders",
	"holds": "It shudders, and holds",
	"crack": "Cracks",
	"short": "Needs %d unbanked essence",
	"hurt": "-%d",
	"stair_title": "THE WARD BREAKS",
	"stair": "The stair is open. Nothing is given for a ward broken.",
	"vault_title": "THE SEAL BREAKS",
	"vault": "The vault stands open, and empty. The way out opens.",
	"gate_title": "THE BARS GIVE",
	"gate": "The way out is open.",
	"proving_title": "THE RELIQUARY BREAKS",
	"proving": "The way up is open. Nothing waits for you inside.",
	"dark": "%s is dark",
	"wavers": "wavers",
}

var main
var on := false  # the climber is Unbound (set by give())
var fresh := {}  # body part -> the strain of its casts still easing (on top of its lasting strain: strain.gd now)
var idle := {}  # body part -> seconds since a cast from it
var glow := {}  # body part -> seconds raw essence still shows there (an eruption)
var bolts: Array = []
var landings: Array = []
var dots: Array = []
var hits := {}  # barrier id -> cracks this floor
var shudder := {}  # barrier id -> seconds it shakes
var hold_t := 0.0
var punches := 0  # blows landed (tests)
var broke_rules := false  # a barrier broken on the bondless first climb: the Regard refuses you
var waver_chance := WAVER  # (tests set it to 0 or 1)
var fills := {}  # slot -> each technique's fill (kept while the climber's bonds are rebuilt)
var boosts := 0  # boosted casts (tests)
var minor_t := {}  # body part -> seconds before its minor ability can answer again
var minors := 0  # minor abilities that answered (tests)
var minor_chance := -1.0  # (tests set it: 1 always answers, 0 never; -1 the data's chance)
var raw_fill := 99.0  # the Raw Burst's ring (its cooldown), kept while the climber's bonds are rebuilt
var raw_casts := 0  # Raw Bursts cast (tests)
var _floor_key := ""


func _ready() -> void:
	z_as_relative = false
	z_index = 46  # over the darkness (40): cracks and bolts read in the dark


# --- the climber's six -------------------------------------------------------------

## After main.gd rebuilds the climber's bonds: an Unbound carries their six
## techniques in the marks' places, and their parts' gifts.
func give() -> void:
	var prof = main.profile
	on = Unbound.is_on(prof)
	var p = main.player
	if not on or p == null:
		return
	p.bonds.clear()
	var learned: Array = Unbound.sync_techs(prof)
	_notice(prof, learned)
	for i in Unbound.PARTS.size():
		var t := Unbound.tech_of(prof, i)
		if Tech.valid(t):
			var b = TechBond.new(t, Unbound.PARTS[i], i, self)
			b.attr_fill = 1.0 + prof.attribute("water")
			b.essence = minf(float(fills.get(i, 0.0)), b.capacity())
			p.bonds[Unbound.PARTS[i]] = b
	_give_raw(prof, p)
	p.attr_strength *= 1.0 + Unbound.gift(prof, "strength")
	p.attr_speed *= 1.0 + Unbound.gift(prof, "speed")
	p.attr_will *= 1.0 + Unbound.gift(prof, "will")
	p.base_hp *= 1.0 + Unbound.gift(prof, "health")
	p.refresh_gear()
	_sync()


## The first time a Node awakens (its minor ability), grows with use,
## reaches level 3 (it learns a young technique), 6 (the full one) or 12, is pure or core-led: the
## Entity says what it means. (A sleeping Node's first moment is on the
## Body tab: node_asleep.)
func _notice(prof, learned: Array) -> void:
	var st: Dictionary = Unbound.state(prof)
	var seen: Dictionary = st["seen"]
	for part in Unbound.PARTS:
		var lv := Unbound.level(prof, part)
		var was := int(seen.get(part, 0))
		if lv > was:
			seen[part] = lv
			if was < Unbound.MINOR_LEVEL and lv >= Unbound.MINOR_LEVEL:
				main.tip("node_awake")
			if was < Unbound.TECH_LEVEL and lv >= Unbound.TECH_LEVEL:
				main.tip("unbound_half")
			if was < Unbound.FULL_TECH_LEVEL and lv >= Unbound.FULL_TECH_LEVEL:
				main.tip("unbound_full_tech")
			if was < Unbound.MAX_LEVEL and lv >= Unbound.MAX_LEVEL:
				main.tip("unbound_full")
		if not Unbound.awake(prof, part):
			continue
		if float(st["grown"].get(part, 0.0)) > 0.05:
			main.tip("node_grows")
		if Unbound.pure(prof, part):
			main.tip("unbound_pure")
		if Unbound.core_led(prof, part):
			main.tip("unbound_core_led")
	if not learned.is_empty():
		main.tip("unbound_learned")


## No technique yet: the Raw Burst sits on the button of the Node it grows
## in (raw_burst.gd), and the Entity says what it is the first time. Once a
## technique is carried, the first time: it has bloomed into it (_bloom).
func _give_raw(prof, p) -> void:
	var st: Dictionary = Unbound.state(prof)
	if RawBurst.carried(prof):
		var part := RawBurst.node_of(prof)
		var rb = RawBurst.new(part, self)
		rb.essence = clampf(raw_fill, 0.0, rb.capacity())
		p.bonds[part] = rb
		if int(st.get("raw", 0)) < 1:
			st["raw"] = 1
		main.tip("raw_burst")
	elif int(st.get("raw", 0)) == 1:
		st["raw"] = 2
		_bloom(prof, p)


## The first young technique arrives: the Raw Burst has grown into it.
func _bloom(prof, p) -> void:
	main.tip("raw_bloom")
	for i in Unbound.PARTS.size():
		var t := Unbound.tech_of(prof, i)
		if not Tech.valid(t):
			continue
		var col := Tech.color(Tech.lead(t))
		if p != null and is_instance_valid(p) and p.is_inside_tree():
			main.fx_text(p.global_position + Vector2(0, -70), RawBurst.TEXT["bloom"] % Tech.title(t), col.lightened(0.3))
			main.fx_ring(p.global_position, col, 60.0, 0.6, 4.0)
			main.fx_burst(p.global_position, Vector2.UP, RawBurst.RAW_COLOR, 10, 160.0)
		return


## A Raw Burst (raw_burst.gd): a short cone of raw essence where you aim.
## It pays its cost from carried essence, else from what its Node holds,
## else tears it out of the body (more strain); what it spent is the Node's use.
func raw_cast(b, p) -> void:
	var part: String = b.node
	if is_dark(part):
		main.fx_text(p.global_position + Vector2(0, -40), TEXT["dark"] % Unbound.PART_NAMES[part], Color(0.6, 0.6, 0.65))
		return
	var prof = main.profile
	var R: Dictionary = RawBurst.RAW
	var kind := RawBurst.kind_of(prof, part)
	var paid := raw_pay(prof, part, kind, float(R["cost"]))
	b.essence = 0.0
	raw_fill = 0.0
	raw_casts += 1
	if paid > 0.0:
		Unbound.note_use(prof, part, paid, "raw")  # (refilled at the stair, it stretches the Node)
	var col := RawBurst.color_of(prof, part)
	var origin: Vector2 = p.global_position
	var aim: Vector2 = p.aim
	var reach := float(R["reach"])
	var half := deg_to_rad(float(R["arc"]))
	var power: float = Unbound.seal_power(prof)
	var w := {kind: float(R["share"])}
	for e in main.targets():
		if not is_instance_valid(e) or e.dead:
			continue
		var to: Vector2 = e.global_position - origin
		if to.length() <= reach + e.radius and absf(aim.angle_to(to)) <= half:
			var dir := to.normalized() if to.length() > 0.1 else aim
			if not e.is_boss():
				e.tide_push(dir * float(R["force"]))
			Tech.hit(p, e, float(R["damage"]) * power, dir, w, power, self)
	main.fx_cone(origin, aim, reach, half, col)
	main.fx_burst(origin + aim * 22.0, aim, col, 10, 220.0)
	main.fx_burst(origin + aim * 22.0, aim, RAW, 5, 150.0)
	main.light_flash(origin + aim * 20.0, col, 0.9, 1.0, 0.2)
	main.sfx("spell_rune", 1.25, -5.0)
	main.sfx("gust", 1.3, -9.0)
	if paid <= 0.0:
		main.fx_text(p.global_position + Vector2(0, -52), RawBurst.TEXT["torn"], Color(1.0, 0.6, 0.45))
	add_strain(part, float(R["strain"]) + (float(R["torn"]) if paid <= 0.0 else 0.0))


## Pays a Raw Burst's essence: carried unbanked (its own kind first, then
## the kind carried most), else what its Node holds. Returns what was paid
## (0: nothing could pay, it was torn from the body).
func raw_pay(prof, part: String, kind: String, need: float) -> float:
	var paid := 0.0
	var re: Dictionary = main.run_essence
	var order: Array = re.keys().filter(func(k): return float(re[k]) > 0.001)
	order.sort_custom(func(a, c): return (String(a) == kind and String(c) != kind) or ((String(a) == kind) == (String(c) == kind) and float(re[a]) > float(re[c])))
	for k in order:
		if paid >= need - 0.0001:
			break
		var g := minf(need - paid, float(re[k]))
		re[k] = float(re[k]) - g
		if float(re[k]) <= 0.001:
			re.erase(k)
		paid += g
	if paid < need - 0.0001:
		for k in Unbound.mix(prof, part):
			if paid >= need - 0.0001:
				break
			paid += Unbound.take(prof, part, String(k), need - paid)
	return paid


## A Node's strain now: its lasting strain and its casts' (strain.gd now).
func strain_of(part: String) -> float:
	if main == null:
		return 0.0
	return Strain.now(main, part) if on else Strain.of(main.profile, part)


## Its step on the one ladder (strain.gd).
func step_of(part: String) -> int:
	return Strain.step_for(strain_of(part))


## Paralyzed: the Node is dark, nothing from it can be cast.
func is_dark(part: String) -> bool:
	return on and main != null and step_of(part) >= Strain.PARALYZED


## Burned: it runs hot (its techniques hit harder but may waver).
func is_hot(part: String) -> bool:
	return step_of(part) == Strain.BURNED


## How near Paralyzed it stands (0..1): the capstones' heat and the veins' flicker.
func heat(part: String) -> float:
	return clampf(strain_of(part) / float(Strain.LADDER["paralyzed"]), 0.0, 1.0)


## The part's lasting strain (what a stair heals; its casts' eases above it).
func base_strain(part: String) -> float:
	return Strain.of(main.profile, part) if main != null else 0.0


## Adds a cast's strain to a part (casting, or the dev tools): the one
## ladder's "cast" source, never to the last step; a cast that takes it to
## Paralyzed erupts.
func add_strain(part: String, amount: float) -> void:
	if main == null or amount <= 0.0:
		return
	var before := step_of(part)
	var room := maxf(0.0, Strain.cap_for("cast") - base_strain(part))
	fresh[part] = clampf(float(fresh.get(part, 0.0)) + amount, 0.0, room)
	idle[part] = 0.0
	var st := step_of(part)
	if st >= Strain.BURNED:
		main.tip("unbound_strain")
	if st >= Strain.PARALYZED and before < Strain.PARALYZED:
		erupt(part)


## Eases a part's casting strain by `amount` (never below its lasting strain).
func cool(part: String, amount: float) -> void:
	if fresh.has(part):
		fresh[part] = maxf(0.0, float(fresh[part]) - amount)
		if float(fresh[part]) <= 0.0001:
			fresh.erase(part)


## Every part's casting strain gone (its lasting strain waits for a stair).
func cool_all() -> void:
	fresh.clear()


## Sets a part's strain now (tests, the art check): its casts' share above its lasting strain.
func set_now(part: String, s: float) -> void:
	fresh[part] = maxf(0.0, minf(s, Strain.cap_for("cast")) - base_strain(part))


## A body part did its thing (player.gd _part_action): the techniques of
## that Node fill, as a mark's bond would; a Node awake without a technique
## yet is used by it (unbound.gd note_use "action": it grows the Node).
func part_action(part: String, amount: float) -> void:
	var p = main.player
	if p == null or amount <= 0.0:
		return
	var has_tech := false
	for b in p.bonds.values():
		if "tech" in b and b.tech_part() == part:
			b.fill(amount)
			has_tech = true
	if not has_tech:
		Unbound.note_use(main.profile, part, amount, "action")
	_sync()
	_minor(part)


## A part's minor ability: now and then its own action carries a touch of
## what leads it to the nearest foe (unbound.gd MINOR). True if it answered.
func _minor(part: String) -> bool:
	var prof = main.profile
	var p = main.player
	if p == null or not Unbound.has_minor(prof, part) or float(minor_t.get(part, 0.0)) > 0.0:
		return false
	var chance: float = float(Unbound.MINOR["chance"]) if minor_chance < 0.0 else minor_chance
	if randf() >= chance:
		return false
	var best = null
	var best_d: float = float(Unbound.MINOR["reach"])
	for e in main.targets():
		var d: float = p.global_position.distance_to(e.global_position) - float(e.radius)
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return false
	minor_t[part] = float(Unbound.MINOR["cd"])
	minors += 1
	var k := Unbound.lead(prof, part)
	var dir: Vector2 = (best.global_position - p.global_position).normalized()
	var col := Tech.color(k)
	main.fx_bolt([p.global_position, best.global_position], Color(col, 0.7))
	main.fx_burst(best.global_position, -dir, col, 6, 120.0)
	Tech.hit(p, best, float(Unbound.MINOR["damage"]), dir, {k: float(Unbound.MINOR["share"])}, Unbound.power(prof, part), self)
	return true


## Casts a carried technique (technique_bond.gd cast): it spends its fill
## (what's missing adds strain), and a boost if you carry its essences.
func cast(b, p) -> void:
	var t: Dictionary = b.tech
	var part: String = t["part"]
	if is_dark(part):
		main.fx_text(p.global_position + Vector2(0, -40), TEXT["dark"] % Unbound.PART_NAMES[part], Color(0.6, 0.6, 0.65))
		return
	var prof = main.profile
	var at: Vector2 = p.global_position
	var power: float = Unbound.power(prof, part) * Unbound.core_power(prof, part) * (1.0 + prof.attribute("fire"))
	var hot := is_hot(part)
	var need: float = b.capacity()
	var missing := clampf(need - b.essence, 0.0, need)
	b.essence = maxf(0.0, b.essence - need)
	Unbound.note_use(prof, part, need - missing, "cast")  # (what the cast spent: refilled at the stair, it grows the Node)
	if bool(Unbound.state(prof).get("boost", true)) and boost_pay(t):
		power *= 1.0 + Tech.BOOST
		boosts += 1
		var paid := 0.0
		for k in Tech.cost(t, prof):
			paid += float(Tech.cost(t, prof)[k])
		Unbound.note_use(prof, part, paid, "boost")
		main.fx_text(p.global_position + Vector2(0, -66), Tech.TEXT["boosted"], Tech.color(Tech.lead(t)).lightened(0.3))
		main.fx_ring(p.global_position, Tech.color(Tech.lead(t)), 34.0, 0.3, 2.5)
	if hot:
		power *= HOT_POWER
		if randf() < waver_chance:
			power *= WAVER_POWER
			p.aim = p.aim.rotated(randf_range(-0.5, 0.5))
			main.fx_text(p.global_position + Vector2(0, -52), TEXT["wavers"], Color(1.0, 0.55, 0.4))
	if missing > 0.5:
		main.fx_text(p.global_position + Vector2(0, -60), Tech.TEXT["not_full"], Color(0.85, 0.8, 0.95))
	if bool(t.get("core", false)):
		_core_burst(p, part)  # (a core technique: big, unmistakable, in the core's colours)
	Tech.cast(t, p, power, self)
	Particles.on_technique_cast(main, p, Tech.lead(t), String(t.get("shape", "")), Tech.color(Tech.lead(t)))  # (a flash and the lead essence's sparks)
	if TreeRules.note_echo(prof, t):
		# The first time a technique comes close to a bond's spell (library.gd ECHOES).
		main.fx_text(p.global_position + Vector2(0, -78), Library.TEXT["echoes"] % Library.echo_of(t)["name"], Color(0.79, 0.65, 1.0))
	add_strain(part, Tech.strain(t) + Tech.EMPTY_STRAIN * missing / maxf(need, 0.01))
	_sync()
	Library.on_cast(p, {"by": "technique", "bond": b, "part": part, "at": at, "tech": t})  # (the capstones answer: unbound_forms.gd)


## A core technique's cast: a burst of the core's own colours (Making green,
## Unmaking violet), bigger once the part is full.
func _core_burst(p, part: String) -> void:
	var prof = main.profile
	var col := Secret.color(prof.path)
	var light: Color = Secret.KINDS.get(prof.path, Secret.KINDS["life"])["light"]
	var full := Unbound.level(prof, part) >= Unbound.MAX_LEVEL
	var at: Vector2 = p.global_position
	main.fx_ring(at, col, 96.0 if full else 70.0, 0.55, 6.0)
	main.fx_ring(at, light, 60.0 if full else 44.0, 0.4, 3.0)
	main.fx_burst(at, Vector2.ZERO, col, 26 if full else 16, 260.0)
	main.fx_burst(at, Vector2.UP, light, 10 if full else 6, 160.0)
	main.light_flash(at, col, 2.4 if full else 1.8, 2.0, 0.5)
	main.shake(4.0 if full else 2.5)


## True if you carry all of a technique's boost unbanked (the path's essence
## from your unbanked flow).
func can_boost(t: Dictionary) -> bool:
	var c := Tech.cost(t, main.profile)
	for k in c:
		var have: float = (main.run_flow if k == main.profile.path else 0.0) if k in Secret.ORDER else float(main.run_essence.get(k, 0.0))
		if have + 0.001 < float(c[k]):
			return false
	return true


## Spends a technique's boost from what you carry unbanked, if you carry all
## of it (nothing is spent otherwise). True if it was spent.
func boost_pay(t: Dictionary) -> bool:
	if not can_boost(t):
		return false
	var c := Tech.cost(t, main.profile)
	for k in c:
		var need := float(c[k])
		if k in Secret.ORDER:
			main.run_flow = maxf(0.0, main.run_flow - need)
		else:
			main.run_essence[k] = float(main.run_essence.get(k, 0.0)) - need
			if float(main.run_essence[k]) <= 0.001:
				main.run_essence.erase(k)
	return true


## The part erupts (a cast took it to Paralyzed): you're hurt badly (it can
## kill), raw essence shows, and it is dark until it eases below Paralyzed.
func erupt(part: String) -> void:
	var p = main.player
	glow[part] = GLOW_TIME
	fresh[part] = maxf(float(fresh.get(part, 0.0)), float(Strain.EFFECT["erupt_to"]) - base_strain(part))
	idle[part] = 0.0
	main.tip("unbound_erupt")
	if p == null or p.dead:
		return
	var col := part_color(main.profile, part)
	var dmg: float = p.max_health() * ERUPT_HURT
	main.fx_text(p.global_position + Vector2(0, -46), String(Strain.TEXT["erupt"]) % [Unbound.PART_NAMES[part], int(dmg)], Color(1.0, 0.4, 0.3))
	main.fx_burst(p.global_position, Vector2.ZERO, col, 30, 320.0)
	main.fx_burst(p.global_position, Vector2.ZERO, RAW, 14, 200.0)
	main.fx_ring(p.global_position, col, 70.0, 0.5, 5.0)
	main.light_flash(p.global_position, col, 2.0, 2.0, 0.5)
	main.shake(9.0)
	main.sfx("burn", 0.7)
	main.sfx("hurt", 0.8, -2.0)
	main.hurt_flash = 0.35
	p.hp -= dmg
	if p.hp <= 0.0 and p._defy_death():
		p.hp = maxf(p.hp, 1.0)
	if p.hp <= 0.0:
		p.hp = 0.0
		p.dead = true
		main.sfx("death", 1.0, 0.0, 0.0)
		main.on_player_died()


## Keeps each carried technique's fill (so rebuilding the climber's bonds keeps it).
func _sync() -> void:
	var p = main.player
	if p == null:
		return
	for b in p.bonds.values():
		if "tech" in b:
			fills[b.slot] = b.essence


# --- each frame ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if main == null or main.player == null:
		return
	var key := "%s:%d" % [main.tower, main.floor_num]
	if key != _floor_key:
		_floor_key = key
		_new_floor()
	var p = main.player
	for part in minor_t.keys():
		minor_t[part] = float(minor_t[part]) - delta
		if float(minor_t[part]) <= 0.0:
			minor_t.erase(part)
	if on:
		# A part's casting strain eases while it rests (strain.gd FADE; Broad Back: faster).
		var fade := float(Strain.FADE["ease"]) * Strain.fade_mult(main.profile)
		for part in fresh.keys():
			idle[part] = float(idle.get(part, 0.0)) + delta
			if float(idle[part]) > float(Strain.FADE["rest"]):
				cool(part, fade * delta)
		for part in glow.keys():
			glow[part] = float(glow[part]) - delta
			if float(glow[part]) <= 0.0:
				glow.erase(part)
		for b in p.bonds.values():
			if b is RawBurst:
				b.essence = minf(b.capacity(), b.essence + delta)  # (its ring refills: ready again)
				raw_fill = b.essence
		_sync()
	_tick_bolts(delta)
	_tick_landings(delta, p)
	_tick_dots(delta)
	_tick_fists(delta, p)
	for id in shudder.keys():
		shudder[id] = float(shudder[id]) - delta
		if float(shudder[id]) <= 0.0:
			shudder.erase(id)
	if not bolts.is_empty() or not shudder.is_empty() or hold_t > 0.0 or not hits.is_empty() or Engine.get_physics_frames() % 6 == 0:
		queue_redraw()


## A new floor (the stair's rest, or a fresh start): the casts' strain is
## gone (the stair took it; the lasting strain is strain.gd's); the old
## floor's cracks are gone.
func _new_floor() -> void:
	fresh.clear()
	idle.clear()
	glow.clear()
	bolts.clear()
	landings.clear()
	dots.clear()
	hits.clear()
	shudder.clear()
	hold_t = 0.0
	_sync()


## `extra` (Volley): "seek" (how fast it turns toward the nearest foe ahead
## within "seek_range", in radians a second), "focus" and "struck" (a
## dictionary the volley's bolts share: each that strikes a foe the volley
## already struck hits `focus` harder for every earlier hit).
func add_bolt(pos: Vector2, vel: Vector2, reach: float, dmg: float, w: Dictionary, power: float, col: Color, extra := {}) -> void:
	var b := {"pos": pos, "vel": vel, "left": reach, "dmg": dmg, "w": w, "power": power, "col": col, "trail": [pos], "ctx": Lessons.as_shot(main.blow_ctx)}
	b.merge(extra)
	bolts.append(b)


func add_landing(after: float, r: float, dmg: float, w: Dictionary, power: float, col: Color) -> void:
	landings.append({"t": after, "r": r, "dmg": dmg, "w": w, "power": power, "col": col, "ctx": main.blow_ctx.duplicate(true)})


## `state`: the foe holds it while the dot lasts (a blade's cut: "bleeding",
## reactions.gd); the dot itself does the damage.
func add_dot(e, dps: float, seconds: float, col: Color, state := "") -> void:
	dots.append({"e": e, "dps": dps, "t": seconds, "tick": 0.5, "col": col})
	if state != "" and is_instance_valid(e) and not e.dead:
		load("res://scripts/reactions.gd").apply(main, e, state, seconds, "unbound", -1.0)


func _tick_bolts(delta: float) -> void:
	if bolts.is_empty():
		return
	var p = main.player
	var keep: Array = []
	for b in bolts:
		if float(b.get("seek", 0.0)) > 0.0:
			_seek(b, delta)
		var step: Vector2 = b["vel"] * delta
		b["pos"] += step
		b["left"] -= step.length()
		b["trail"].append(b["pos"])
		if b["trail"].size() > 6:
			b["trail"].pop_front()
		var gone: bool = b["left"] <= 0.0 or main.is_solid(b["pos"]) or not main.room.has_point(b["pos"])
		if not gone:
			for e in main.targets():
				if b["pos"].distance_to(e.global_position) < e.radius + 5.0:
					var dmg: float = b["dmg"]
					if b.has("struck"):
						var before: int = int(b["struck"].get(e.get_instance_id(), 0))
						dmg *= 1.0 + float(b.get("focus", 0.0)) * before
						b["struck"][e.get_instance_id()] = before + 1
					var was_ctx: Dictionary = main.blow_ctx
					main.blow_ctx = b.get("ctx", {})  # (a bolt is a shot, for a guardian's lessons)
					Tech.hit(p, e, dmg, b["vel"].normalized(), b["w"], b["power"], self)
					main.blow_ctx = was_ctx
					gone = true
					break
		if gone:
			main.fx_burst(b["pos"], -b["vel"].normalized(), b["col"], 8, 160.0)
		else:
			keep.append(b)
	bolts = keep


## A seeking bolt turns a little toward the nearest foe ahead of it.
func _seek(b: Dictionary, delta: float) -> void:
	var v: Vector2 = b["vel"]
	var best = null
	var best_d := float(b.get("seek_range", 150.0))
	for e in main.targets():
		var to: Vector2 = e.global_position - b["pos"]
		var d := to.length()
		if d < best_d and absf(v.angle_to(to)) < 1.2:
			best_d = d
			best = e
	if best == null:
		return
	var want: float = v.angle_to(best.global_position - b["pos"])
	var turn := float(b["seek"]) * delta
	b["vel"] = v.rotated(clampf(want, -turn, turn))


func _tick_landings(delta: float, p) -> void:
	for l in landings.duplicate():
		l["t"] -= delta
		if l["t"] > 0.0:
			continue
		landings.erase(l)
		if p == null or p.dead:
			continue
		var at: Vector2 = p.global_position
		for e in main.targets():
			var to: Vector2 = e.global_position - at
			if to.length() <= l["r"] + e.radius:
				var was_ctx: Dictionary = main.blow_ctx
				main.blow_ctx = l.get("ctx", {})  # (a landing is its cast's, for a guardian's lessons)
				Tech.hit(p, e, l["dmg"], to.normalized() if to.length() > 0.1 else Vector2.RIGHT, l["w"], l["power"], self)
				main.blow_ctx = was_ctx
		main.fx_ring(at, l["col"], l["r"], 0.4, 5.0)
		main.fx_burst(at, Vector2.ZERO, l["col"], 16, 220.0)
		main.shake(5.0)
		main.sfx("hit_heavy", 0.6, -2.0)


func _tick_dots(delta: float) -> void:
	for d in dots.duplicate():
		d["t"] -= delta
		d["tick"] -= delta
		if not is_instance_valid(d["e"]) or d["e"].dead or d["t"] <= 0.0:
			dots.erase(d)
			continue
		if d["tick"] <= 0.0:
			d["tick"] = 0.5
			d["e"].take_hit(d["dps"] * 0.5, Vector2.ZERO, 0.0, false, true)
			main.fx_burst(d["e"].global_position, Vector2.UP, d["col"], 3, 80.0)


# --- barriers --------------------------------------------------------------------------

## The barriers on this floor: [{id, kind, rect, ref}].
func barriers() -> Array:
	var out: Array = []
	# (The stair's barrier is climb_shape.gd's now: its gate or ward.)
	if main.wings != null:
		for w in main.wings.wings:
			if w["vault"] == "sealed":
				out.append({"id": "vault:%s" % w["id"], "kind": "vault", "rect": Rect2(w["seal_pos"] - Vector2(20, 20), Vector2(40, 40)), "ref": w})
	if main.door_view != null:
		var dv = main.door_view
		for i in dv.lock_rooms:
			var lr: Dictionary = dv.lock_rooms[i]
			if lr["state"] != "shut":
				continue
			for gi in lr["gates"].size():
				out.append({"id": "gate:%s:%d" % [str(i), gi], "kind": "gate", "rect": dv._tiles_rect(lr["gates"][gi]), "ref": lr})
		for d in dv.list:
			if String(d.get("lock", "")) == "proving_prize" and not d["open"]:
				out.append({"id": "proving", "kind": "proving", "rect": d["rect"], "ref": d})
	return out


## The barrier you could strike now ({} if none): within reach, in front of you.
func barrier_in_reach(p) -> Dictionary:
	var reach: float = float(FISTS["raw_reach"] if on else FISTS["reach"]) + p.radius
	var best := {}
	var best_d := reach
	for bar in barriers():
		var r: Rect2 = bar["rect"]
		var pos: Vector2 = p.global_position
		var near := Vector2(clampf(pos.x, r.position.x, r.end.x), clampf(pos.y, r.position.y, r.end.y))
		var d := pos.distance_to(near)
		if d > best_d:
			continue
		if d > 4.0 and p.aim.dot((near - pos).normalized()) < 0.2:
			continue
		best = bar
		best_d = d
	return best


## Your hands can strike it: bare fists, or (once Unbound) raw essence with any melee weapon.
func _can_punch(p) -> bool:
	return p.weapon == "fists" or (on and p.wkind() == "melee")


func _tick_fists(delta: float, p) -> void:
	if p == null or p.dead or main.menu_open() or main.camp_choosing or main.climbing or main.overlay_showing() or not _can_punch(p) \
			or not Input.is_action_pressed("attack"):
		hold_t = 0.0
		return
	var bar := barrier_in_reach(p)
	if bar.is_empty():
		hold_t = 0.0
		return
	hold_t += delta
	if hold_t >= float(FISTS["hold"]):
		hold_t = 0.0
		punch(bar)


## One blow against a barrier: "shudder" (the first ever: the warning),
## "holds" (a marked climber after the first climb: nothing gives), "crack",
## "broke", or "short" (the Unbound without the essence for it).
func punch(bar: Dictionary) -> String:
	var prof = main.profile
	var p = main.player
	var st := Unbound.state(prof)
	var id: String = bar["id"]
	var at: Vector2 = bar["rect"].get_center()
	if not on and not main.first_climb:
		shudder[id] = 0.5
		main.fx_text(at + Vector2(0, -30), TEXT["holds"], Color(0.85, 0.82, 0.9))
		main.shake(2.0)
		main.sfx("hit_armor", 0.5, -6.0)
		main.tip("unbound_fists_marked")
		queue_redraw()
		return "holds"
	if not st["found"]:
		st["found"] = true
		prof.save()
		shudder[id] = 0.8
		hits[id] = 0
		main.fx_text(at + Vector2(0, -30), TEXT["shudder"], Color(0.85, 0.82, 0.9))
		main.shake(3.0)
		main.sfx("hit_armor", 0.5, -4.0)
		main.tip("unbound_fists_found")
		queue_redraw()
		return "shudder"
	var cracks := 1
	if on:
		var need: float = float(FISTS["raw_cost"]) * (1.0 - Unbound.gift(prof, "cost"))
		var have := 0.0
		for k in main.run_essence:
			have += float(main.run_essence[k])
		if have < need:
			main.fx_text(at + Vector2(0, -30), TEXT["short"] % int(ceil(need)), Color(0.85, 0.8, 0.95))
			return "short"
		main.SecretBonds.take_essence(main.run_essence, need)
		cracks = int(FISTS["raw_blows"])
		main.fx_bolt([p.global_position + p.aim * p.radius, at], RAW)
	else:
		var drained: Dictionary = main.SecretBonds.take_essence(main.run_essence, float(FISTS["drain"]))
		var got := 0.0
		for k in drained:
			got += float(drained[k])
		var hurt: float = float(FISTS["hurt"]) * (2.0 if got < float(FISTS["drain"]) * 0.5 else 1.0)
		hurt = minf(hurt, p.hp - 1.0)
		if hurt > 0.0:
			p.hp -= hurt
			main.hurt_flash = 0.2
			main.fx_text(p.global_position + Vector2(0, -36), TEXT["hurt"] % int(ceil(hurt)), Color(1.0, 0.55, 0.45))
		main.tip("unbound_fists")
	punches += 1
	hits[id] = int(hits.get(id, 0)) + cracks
	shudder[id] = 0.35
	main.fx_burst(at, (p.global_position - at).normalized(), barrier_color(bar["kind"]), 10, 180.0)
	main.shake(4.0)
	main.sfx("hit_heavy", 0.7, -2.0)
	queue_redraw()
	if int(hits[id]) >= int(BLOWS[bar["kind"]]):
		_break(bar)
		prof.note("barriers")
		prof.save()
		if main.first_climb and not on:
			broke_rules = true
			main.tip("unbound_rules")
		return "broke"
	main.fx_text(at + Vector2(0, -30), TEXT["crack"], barrier_color(bar["kind"]))
	return "crack"


func barrier_color(kind: String) -> Color:
	match kind:
		"stair":
			return Color(0.75, 0.55, 1.0)
		"vault", "proving":
			return Color(0.95, 0.75, 0.35)
	return Color(0.85, 0.85, 0.9)


## The barrier gives: its challenge is skipped and its reward forfeit.
func _break(bar: Dictionary) -> void:
	var at: Vector2 = bar["rect"].get_center()
	var title := ""
	var line := ""
	match String(bar["kind"]):
		"stair":
			var pz = bar["ref"]
			pz.solved = true
			pz.locked = false
			pz._unseal()
			for g in pz.gates:
				g["open"] = true
				if is_instance_valid(g["body"]):
					g["body"].queue_free()
				pz.set_solid(g["rect"], false)
			pz.queue_redraw_all()
			main.ward = false
			main.stair_open = true
			main.room_view.stair_open = true
			main.door_view.unlock_puzzle()
			title = TEXT["stair_title"]
			line = TEXT["stair"]
		"vault":
			var W = main.wings
			var w: Dictionary = bar["ref"]
			if not w["state"] in ["idle", "done"]:
				w["state"] = "done"
				W._open(w["door"], w.get("gate_body"))
				w["gate_body"] = null
				if W.active == w:
					W.active = {}
			if w.has("light"):
				main.lighting.remove_light(w["light"])
				w.erase("light")
			W._open([w["vault_door"]], w.get("vault_body"))
			w["vault_body"] = null
			w["vault"] = "taken"  # (open, and empty)
			W.dirty = true
			main.room_view.queue_redraw()
			title = TEXT["vault_title"]
			line = TEXT["vault"]
		"gate":
			main.door_view._reopen(bar["ref"])
			title = TEXT["gate_title"]
			line = TEXT["gate"]
		"proving":
			var d: Dictionary = bar["ref"]
			d["lock"] = ""
			main.door_view.open_door(d)
			main.ward = false
			main.stair_open = true
			main.room_view.stair_open = true
			if main.proving != null:
				main.proving.prize["state"] = "empty"
			title = TEXT["proving_title"]
			line = TEXT["proving"]
	main.fx_burst(at, Vector2.ZERO, barrier_color(bar["kind"]), 26, 260.0)
	main.fx_burst(at, Vector2.ZERO, RAW, 12, 200.0)
	main.light_flash(at, barrier_color(bar["kind"]), 1.6, 1.6, 0.4)
	main.shake(7.0)
	main.sfx("stone_thud", 0.85, 0.0, 0.0)
	main.banner = {"title": title, "lines": [line], "t": 3.0}
	hits.erase(bar["id"])


# --- the beasts' offers -------------------------------------------------------------------

## The end of the Regard (main.gd end_regard): the first time, the choice to
## refuse the mark (offered only when no barrier was broken; with one broken
## the beast refused you as the Regard began: main.gd _grant_regard). True
## while it shows.
func ask_at_regard() -> bool:
	var rg: Dictionary = main.regard
	# (asked once per Regard: remembered on its granted mark too, so a Regard
	# shown again in the same session never offers it a second time)
	if rg.is_empty() or rg.has("asked") or main.regard_mark.get("asked", false) or Unbound.is_on(main.profile) or not main.profile.bonds.has(rg["part"]):
		return false
	rg["asked"] = true
	main.regard_mark["asked"] = true
	_offer_refusal(rg["part"], rg["id"], "regard", [])
	return true


## What a summit offers instead of a plain mark: "condense" (the Unbound),
## or "" (the usual).
func summit_choice() -> String:
	return "condense" if Unbound.is_on(main.profile) else ""


## Opens the summit's choice (summit_choice); the victory shows after it, with `lines`.
func offer_summit(kind: String, lines: Array) -> void:
	if kind != "condense":
		return
	var ess := String(main.tower_data().get("essence", "air"))
	main.camp = {"stage": "condense", "choices": Unbound.open_parts(main.profile).map(func(pt): return "condense:" + pt), "title": Unbound.TEXT["condense_title"],
		"lines": [Unbound.TEXT["condense_sub"] % Tech.display(ess)], "kind": ess, "victory_lines": lines, "t": 0.0}
	main.tip("unbound_condense")
	_open_cards()


func _offer_refusal(part: String, id: String, from: String, lines: Array) -> void:
	main.camp = {"stage": "unbind", "choices": ["unbind:accept", "unbind:refuse"], "title": Unbound.TEXT["refuse_title"],
		"lines": Unbound.TEXT["refuse_lines"], "part": part, "id": id, "from": from, "victory_lines": lines, "t": 0.0, "armed": -1}
	main.tip("unbound_offer")
	_open_cards()


func _open_cards() -> void:
	main.camp_choosing = true
	main.card_focus = 0
	if main.player != null:
		main.player.set_physics_process(false)
	main.sfx("cards", 1.0, -2.0)


## A card on the choice (main.gd camp_card).
func card(pick: String) -> Dictionary:
	var c: Dictionary = main.camp
	var Bonds = main.BondScript.Bonds
	if pick.begins_with("condense:"):
		var part := pick.substr(9)
		var kind := String(c.get("kind", "air"))
		var prof = main.profile
		var name: String = Unbound.node_name(part)
		var desc := ""
		var note := ""
		if not Unbound.awake(prof, part):
			desc = Unbound.TEXT["condense_sleep"] % [Tech.display(kind), name]
			note = Unbound.TEXT["asleep"]  # (a sleeping Node shows no numbers)
		else:
			var after: float = Unbound.condense_size(prof, part)
			if after > Unbound.size(prof, part) + 0.01:
				desc = Unbound.TEXT["condense_desc"] % [Tech.display(kind), name, Unbound._num(after), Unbound.level_for(after)]
			else:
				desc = Unbound.TEXT["condense_full"] % [name, Tech.display(kind)]
			note = Unbound.TEXT["level"] % Unbound.level(prof, part)
		return {"name": Unbound.TEXT["condense_card"] % name, "item": "",
			"desc": desc, "color": part_color(prof, part), "note": note}
	var part2 := String(c.get("part", "hand"))
	var id := String(c.get("id", ""))
	var bname: String = Bonds.BONDS[id]["name"] if Bonds.BONDS.has(id) else "?"
	if pick == "unbind:accept":
		return {"name": Unbound.TEXT["accept_name"], "item": "", "color": Bonds.BONDS[id]["color"] if Bonds.BONDS.has(id) else Color(0.9, 0.8, 0.5),
			"desc": Unbound.TEXT["accept_desc"] % [bname, Bonds.PART_NAMES.get(part2, part2).to_lower()]}
	var armed: bool = int(c.get("armed", -1)) == 1
	var again: String = Unbound.TEXT["refuse_again"] if main.touch_active else Unbound.TEXT["refuse_again_keys"]
	return {"name": again if armed else Unbound.TEXT["refuse_name"], "item": "", "color": RAW,
		"desc": Unbound.TEXT["refuse_desc"], "note": Unbound.TEXT["refuse_note"]}


## A card taken (main.gd choose_camp).
func choose(i: int) -> void:
	var c: Dictionary = main.camp
	var pick: String = c["choices"][i]
	var prof = main.profile
	var lines: Array = c.get("victory_lines", [])
	if pick.begins_with("condense:"):
		var part := pick.substr(9)
		var kind := String(c.get("kind", "air"))
		var before := {part: Unbound.level(prof, part)}
		Unbound.condense(prof, part, kind)
		prof.save()
		main._give_bonds()
		lines.append(Unbound.TEXT["condensed"] % [Tech.display(kind), Unbound.node_name(part)])
		lines.append_array(prof.unbound_levels(before))
		_close_cards()
		main.fx_ring(main.player.global_position, part_color(prof, part), 60.0, 0.6, 4.0)
		main.show_victory(lines)
		return
	if pick == "unbind:accept":
		_close_cards()
		if c.get("from", "") == "dev":
			if main.player != null:
				main.player.set_physics_process(true)
		elif c.get("from", "") == "regard":
			main.end_regard()
		return
	# Refusing is for good: a second press, and not in the first moment.
	if float(c.get("t", 0.0)) < GRACE:
		return
	if int(c.get("armed", -1)) != i:
		c["armed"] = i
		main.card_focus = i
		main.sfx("ui_move")
		return
	Unbound.become(prof)
	prof.save()
	_close_cards()
	main._give_bonds()
	main.tip("unbound")
	main.sfx("mark_form", 0.75, -2.0, 0.0)  # (the body turns: deeper, for the Unbound's road)
	if main.player != null:
		main.light_flash(main.player.global_position, RAW, 2.2, 2.0, 0.7)
		main.fx_ring(main.player.global_position, RAW, 90.0, 0.7, 5.0)
	if c.get("from", "") == "regard":
		main.end_regard()
	elif main.player != null:
		main.player.set_physics_process(true)


func _close_cards() -> void:
	main.camp_choosing = false
	main.camp = {}


# --- how it looks -----------------------------------------------------------------------

## A Node's main colour: what leads it (the core's colour when it's
## core-led; its natural kind's while it's empty or asleep).
static func part_color(prof, part: String) -> Color:
	var best := Unbound.lead(prof, part) if Unbound.awake(prof, part) else ""
	if best == "":
		best = Unbound.PART_KIND[part]
	return Tech.color(best)


## Veins of raw essence on the climber in the tower (player.gd draws them in
## place of marks): each part's main colour, more and brighter with its
## level; strain flickers them hot; an eruption leaves raw essence showing.
func draw_veins(c: CanvasItem, p, side: Vector2, t: float) -> void:
	var prof = main.profile
	var b := Draw.Batch.new()
	for part in Unbound.PARTS:
		if not Unbound.awake(prof, part):
			continue  # (a sleeping Node shows no veins yet)
		var lv := Unbound.level(prof, part)
		var at: Vector2 = p._mark_anchor(part, side)
		var col := vein_color(prof, part, t)
		if p.dead:
			col = col.lerp(Color(0.5, 0.5, 0.5), 0.6)
		var n := 2 + int(lv / 3.0)
		var length := 3.0 + 0.4 * float(lv)
		for i in n:
			var ang := float(i) * TAU / float(n) + float(hash(part) % 100) * 0.06
			var mid := at + Vector2.from_angle(ang) * length * 0.5 + Vector2.from_angle(ang + 1.4) * 1.0
			var tip := at + Vector2.from_angle(ang + 0.35) * length
			b.line(at, mid, Color(col, 0.5 + 0.035 * lv), 0.9)
			b.line(mid, tip, Color(col, 0.3 + 0.035 * lv), 0.7)
		b.dot(at, 1.1 + 0.08 * lv, col)
		if glow.has(part):
			for i in 5:
				var ma := t * 3.0 + float(i) * TAU / 5.0
				b.dot(at + Vector2.from_angle(ma) * (6.0 + 2.0 * sin(t * 7.0 + i)), 1.3, Color(RAW, 0.85))
	b.flush(c)


## A vein's colour now: the part's colour, brighter with level; hot as it strains; grey while dark.
func vein_color(prof, part: String, t: float) -> Color:
	var col := part_color(prof, part)
	var lv := Unbound.level(prof, part)
	col = col.lerp(Color.WHITE, 0.03 * lv)
	col.a = 0.45 + 0.055 * lv
	var s := strain_of(part)
	if is_dark(part):
		return Color(0.35, 0.33, 0.4, 0.7)
	if s > 0.0:
		var k := heat(part)
		var flick := 0.5 + 0.5 * sin(t * (6.0 + 12.0 * k))
		col = col.lerp(Color(1.0, 0.35, 0.2), k * (0.5 + 0.4 * flick) if is_hot(part) else k * 0.3)
	return col


## The veins' glow over the darkness (player.gd's overlay).
func glow_into(c: CanvasItem, p) -> void:
	var prof = main.profile
	var t := Time.get_ticks_msec() * 0.001
	var b := Draw.Batch.new()
	var lifted := Vector2(0, -p.jump_height())
	for part in Unbound.PARTS:
		if not Unbound.awake(prof, part):
			continue
		var lv := Unbound.level(prof, part)
		var col := vein_color(prof, part, t)
		var at: Vector2 = lifted + p._mark_anchor(part, p.aim.orthogonal())
		var pulse := 0.8 + 0.2 * sin(t * 2.5 + at.x)
		b.dot(at, 4.0 + 0.2 * lv, Color(col, (0.05 + 0.012 * lv) * pulse))
		b.dot(at, 2.0 + 0.1 * lv, Color(col, (0.1 + 0.02 * lv) * pulse))
		if glow.has(part):
			b.dot(at, 9.0, Color(RAW, 0.2 * pulse))
	b.flush(c)


## The strain bar under a technique's HUD medallion: the one ladder's bar
## (strain.gd hud_into), as a mark's.
func strain_hud_into(b, c: Vector2, r: float, part: String) -> void:
	Strain.hud_into(b, c, r, strain_of(part))


## Cracks in struck barriers, the fist's charge, bolts in flight: over the darkness.
func _draw() -> void:
	if main == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var b := Draw.Batch.new()
	var list := barriers() if (not hits.is_empty() or hold_t > 0.0) else []
	for bar in list:
		var id: String = bar["id"]
		if not hits.has(id):
			continue
		var r: Rect2 = bar["rect"]
		var k: float = clampf(float(hits[id]) / float(BLOWS[bar["kind"]]), 0.0, 1.0)
		if int(hits[id]) == 0:
			k = 0.12  # (the first shudder: a faint crack)
		var c := r.get_center()
		if shudder.has(id):
			c += Vector2(sin(t * 70.0), cos(t * 53.0)) * 2.0 * float(shudder[id])
		var col := barrier_color(bar["kind"])
		var n := 3 + int(k * 7.0)
		var reach := minf(r.size.x, r.size.y) * (0.25 + 0.4 * k)
		for i in n:
			var ang := float(i) * 2.399 + float(hash(id) % 50) * 0.1
			var p0 := c
			var p1 := c + Vector2.from_angle(ang) * reach * 0.5 + Vector2.from_angle(ang + 1.6) * 3.0
			var p2 := c + Vector2.from_angle(ang + 0.2) * reach
			b.line(p0, p1, Color(0.05, 0.04, 0.06, 0.8), 2.4)
			b.line(p1, p2, Color(0.05, 0.04, 0.06, 0.8), 1.8)
			b.line(p0, p1, Color(col.lightened(0.3), 0.55 + 0.4 * k), 1.0)
			b.line(p1, p2, Color(col.lightened(0.3), 0.4 + 0.4 * k), 0.8)
		b.dot(c, 2.0 + 4.0 * k, Color(col.lightened(0.4), 0.3 + 0.4 * k))
	var p = main.player
	if hold_t > 0.0 and p != null:
		var bar2 := barrier_in_reach(p)
		if not bar2.is_empty():
			var at: Vector2 = bar2["rect"].get_center()
			var kk := hold_t / float(FISTS["hold"])
			b.arc(at, 16.0, -PI / 2.0, -PI / 2.0 + TAU * kk, 24, Color(RAW if on else barrier_color(bar2["kind"]), 0.9), 2.5)
	for bo in bolts:
		var tr: Array = bo["trail"]
		for i in range(1, tr.size()):
			b.line(tr[i - 1], tr[i], Color(bo["col"], 0.15 + 0.12 * i), 1.0 + 0.6 * i)
		b.dot(bo["pos"], 6.0, Color(bo["col"], 0.35))
		b.dot(bo["pos"], 3.5, bo["col"].lightened(0.3))
		b.dot(bo["pos"], 1.6, Color.WHITE)
	b.flush(self)
