extends "res://scripts/growth/bond.gd"
## Raw Burst: the very infancy of an Unbound's technique, the first raw
## shaping of essence anyone can do without a mark. Every word and number
## about it is here (RAW, TEXT).
##
## WHEN: from the moment a climber becomes Unbound (refusing at the Regard,
## slipping a barrier with no mark, breaking a faint mark's seal) until
## their first Node reaches level 3 (unbound.gd TECH_LEVEL). While no Node
## carries a technique, unbound_run.gd give() puts it on the mark button of
## the Node it grows in (node_of: the biggest open Node, the one closest to
## its first technique), so the same button (key, controller, touch)
## casts it the way a mark casts.
## WHAT: a short cone of raw essence where you aim: a small blow ("damage",
## a touch of the Node's essence at "share" of its strength) and a shove
## ("force"; never a guardian), in the Node's essence colour washed pale
## (raw). Weaker than a marked climber's first spell and than a young
## technique, and it doesn't grow with the Node's level.
## COST: "cost" essence a cast, from what you carry unbanked (the Node's
## own kind first, then the kind you carry most), else from what the Node
## holds; with neither, it is torn out of the body: "torn" more strain.
## Each cast strains the Node ("strain"; the bar under its medallion, as a
## technique's), so torn casts in a row lead to an eruption. Ready again
## after "cd" seconds (its medallion's ring refills).
## USE: what a cast spends is the Node's use (unbound.gd note_use "raw"):
## refilled at the stair, it stretches the Node, so the infancy grows the
## very Node its technique will come from. A torn cast spends nothing, so it
## counts nothing. Spending carried essence means less reaches the stair:
## it is its own brake (tests/progression_model.gd UB_RAW, held to the
## pace bands by tests/parts/raw_burst.gd).
## BLOOM: when a Node first reaches level 3 its young technique takes the
## button: the raw burst has grown into it (unbound_run.gd _bloom, the
## Entity's "raw_bloom" moment). It doesn't come back while a technique is
## carried (sealing away every Node that had one brings it back).

const Tech := preload("res://scripts/growth/technique.gd")
const UnboundData := preload("res://scripts/growth/unbound.gd")
const Abilities := preload("res://scripts/ui/abilities.gd")

## cd: seconds between casts. cost: essence a cast spends. damage, reach,
## arc (half-angle in degrees), force (the shove): the cone. share: the
## essence's touch on what it hits (1 = a technique's lead). strain: added
## to the Node a cast; torn: more when nothing could pay. windup: seconds.
## pale: how far its colour is washed toward raw white.
static var RAW := {"cd": 4.0, "cost": 1.0, "damage": 6.0, "reach": 85.0, "arc": 50.0, "force": 240.0,
	"share": 0.35, "strain": 7.0, "torn": 21.0, "windup": 0.15, "pale": 0.35}
static var TEXT := {
	"name": "Raw Burst",
	"desc": "A short burst of raw essence where you aim: it shoves foes back and stings them",
	"torn": "torn from you: strain",
	"tip_fill": "Ready %s  ·  %s strain %d / 100, +%d a cast",
	"tip_ready": "now",
	"tip_wait": "in %.1f s",
	"wait": "Gathering... %.1f s",
	"tip_cost": "Spends %d essence you carry (else what your %s holds; else it tears it out of you: +%d strain)",
	"tip_grow": "The first raw shaping of essence, with no mark: it grows your %s, and at level %d it blooms into its technique",
	"tip_press": "Press %s to cast",
	"tip_touch": "Its button is on the right",
	"card": "Every %d s  ·  %d essence  ·  +%d strain",
	"bloom": "Your Raw Burst blooms: %s",
	"sub": "%s button  ·  raw, no mark yet",
	"shaped": "Shaped from your %s's %s essence.",
	"more_grow": "[color=#%s]Grows[/color]  The first raw shaping of essence an Unbound can do, with no mark. What it spends is your %s's use: refilled at the stair, it stretches the Node. At level %d the Node's young technique blooms from it, on this button.",
	"more_cost": "[color=#%s]Costs[/color]  %d essence you carry unbanked (else what the Node holds); with neither, it tears it out of you: +%d strain. Ready every %d seconds. +%d strain a cast.",
}

var run  # unbound_run.gd
var node := ""  # the Node it grows in (and strains)
var _data := {}


func _init(slot_part: String, the_run) -> void:
	super("raw_burst", slot_part)
	run = the_run
	node = slot_part
	var sp := {"id": "raw_burst", "name": TEXT["name"], "desc": TEXT["desc"], "type": "raw", "learn": 1,
		"steps": {1: {"cost": float(RAW["cd"]), "windup": float(RAW["windup"]), "damage": float(RAW["damage"])}}}
	_data = {"name": TEXT["name"], "color": RAW_COLOR, "affinity": "", "spells": [sp],
		"body": {"name": UnboundData.TEXT["name"]}, "passive": {"name": UnboundData.TEXT["name"]}, "style": [], "technique": true, "raw": true}
	essence = float(RAW["cd"])


const RAW_COLOR := Color(0.92, 0.9, 1.0)


## The Node a raw burst grows in: the biggest open Node (unbound.gd open_default).
static func node_of(prof) -> String:
	return UnboundData.open_default(prof)


## The essence it is shaped from: what leads its Node, else the Node's own kind.
static func kind_of(prof, part: String) -> String:
	var k := UnboundData.lead(prof, part) if prof != null else ""
	return k if k != "" else String(UnboundData.PART_KIND.get(part, "air"))


## True while the climber carries it: Unbound, and no Node carries a technique.
static func carried(prof) -> bool:
	if not UnboundData.is_on(prof):
		return false
	for i in UnboundData.PARTS.size():
		if Tech.valid(UnboundData.tech_of(prof, i)):
			return false
	return true


static func color_of(prof, part: String) -> Color:
	return Tech.color(kind_of(prof, part)).lerp(RAW_COLOR, float(RAW["pale"]))


func data() -> Dictionary:
	return _data


## The Node it strains (as a technique's tech_part: the button is `part`).
func tech_part() -> String:
	return node


## Its ring is its cooldown: full when it can cast again.
func capacity() -> float:
	return maxf(0.1, float(RAW["cd"]))


func cost() -> float:
	return capacity()


func spells() -> Array:
	return _data["spells"]


func color() -> Color:
	var prof = run.main.profile if run != null and run.main != null else null
	var col := color_of(prof, node)
	if run != null and run.is_hot(node):
		col = col.lerp(Color(1.0, 0.3, 0.2), run.heat(node) * 0.7)  # (Burned: it runs hot, strain.gd)
	return col


## True while its Node is Paralyzed (dark): it can't be cast.
func blocked() -> bool:
	return run != null and run.is_dark(node)


## Still gathering after a cast: it can't be cast until its ring is full.
func cooling() -> bool:
	return essence < capacity() - 0.001


func wait_text() -> String:
	return TEXT["wait"] % maxf(0.0, capacity() - essence)


## Its strain is its Node's (strain.gd: the one ladder; unbound_run.gd adds
## its casts'), so a Strained Node's technique refills slower (bond.gd strain_fill).
func strain_now() -> float:
	return run.strain_of(node) if run != null else 0.0


## It never burns: its Node runs hot or goes dark instead (unbound_run.gd).
func _burn_step() -> int:
	return 0


func pay(_free := false) -> String:
	overdraw_mult = 1.0
	missing = 0.0
	return "paid"


func cast(p) -> void:
	if run != null:
		run.raw_cast(self, p)


func hud_into(b, c: Vector2, r: float) -> void:
	if run != null:
		run.strain_hud_into(b, c, r, node)


## The HUD's hover help.
func tip_lines(key: String, touch: bool) -> Array:
	var s: float = run.strain_of(node) if run != null else 0.0
	var left := maxf(0.0, capacity() - essence)
	var nn := UnboundData.node_name(node)
	return [TEXT["desc"] + ".",
		TEXT["tip_fill"] % [TEXT["tip_ready"] if left <= 0.0 else TEXT["tip_wait"] % left, nn, int(s), int(RAW["strain"])],
		TEXT["tip_cost"] % [int(RAW["cost"]), nn, int(RAW["torn"])],
		TEXT["tip_grow"] % [nn, UnboundData.TECH_LEVEL],
		TEXT["tip_touch"] if touch else TEXT["tip_press"] % key,
		Abilities.fill(run.main if run != null else null, Abilities.TEXT["tip_all"])]


## The phone's long-press card's numbers (abilities.gd card_lines).
func card_numbers() -> String:
	return TEXT["card"] % [int(RAW["cd"]), int(RAW["cost"]), int(RAW["strain"])]
