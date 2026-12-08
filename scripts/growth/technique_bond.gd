extends "res://scripts/growth/bond.gd"
## One of the Unbound's six carried techniques, standing in a mark's place
## on the climber (player.bonds, keyed by the button that casts it), so the
## same buttons, rings, HUD medallions and touch buttons cast it. Its
## "essence" is its fill: it fills from its body part's actions as a mark's
## bond does (unbound_run.gd part_action), and it's ready when full
## (capacity = technique.gd charge). It never burns or goes faint: casting
## before it's full adds strain (unbound_run.gd) instead.

const Tech := preload("res://scripts/growth/technique.gd")
const UnboundData := preload("res://scripts/growth/unbound.gd")
const Abilities := preload("res://scripts/ui/abilities.gd")

var tech: Dictionary
var slot := 0
var run  # unbound_run.gd
var _data := {}


func _init(t: Dictionary, slot_part: String, slot_index: int, the_run) -> void:
	super("technique", slot_part)
	tech = t
	slot = slot_index
	run = the_run
	var sp := {"id": "tech_%d" % slot_index, "name": Tech.title(t), "desc": Tech.describe(t), "type": "technique", "learn": 1,
		"steps": {1: {"cost": Tech.charge(t), "windup": Tech.windup(t), "damage": float(Tech.SHAPES[t["shape"]].get("damage", 0.0))}}}
	var lead := Tech.lead(t)
	_data = {"name": Tech.title(t), "color": Tech.color(lead), "affinity": lead if lead in UnboundData.NATURAL else "",
		"spells": [sp], "body": {"name": UnboundData.TEXT["name"]}, "passive": {"name": UnboundData.TEXT["name"]},
		"style": [], "technique": true}
	essence = 0.0


func data() -> Dictionary:
	return _data


## The body part it strains (not the button it's on).
func tech_part() -> String:
	return String(tech["part"])


## Full at its charge (the Clear Brow gift lowers it).
func capacity() -> float:
	return Tech.charge(tech, run.main.profile if run != null else null)


## Ready when full: a cast takes the whole fill.
func cost() -> float:
	return capacity()


func spells() -> Array:
	return _data["spells"]


func color() -> Color:
	var col: Color = _data["color"]
	if run != null and run.is_hot(tech_part()):
		col = col.lerp(Color(1.0, 0.3, 0.2), run.heat(tech_part()) * 0.7)  # (Burned: it runs hot, strain.gd)
	return col


## True while its Node is Paralyzed (dark: an eruption, or its lasting strain): it can't be cast.
func blocked() -> bool:
	return run != null and run.is_dark(tech_part())


## Its strain is its Node's (strain.gd: the one ladder; unbound_run.gd adds
## its casts'), so a Strained Node's technique refills slower (bond.gd strain_fill).
func strain_now() -> float:
	return run.strain_of(tech_part()) if run != null else 0.0


## It never burns: its Node runs hot or goes dark instead (unbound_run.gd).
func _burn_step() -> int:
	return 0


func pay(_free := false) -> String:
	overdraw_mult = 1.0
	missing = 0.0
	return "paid"


func cast(p) -> void:
	if run != null:
		run.cast(self, p)


## The HUD draws its part's strain under the medallion.
func hud_into(b, c: Vector2, r: float) -> void:
	if run != null:
		run.strain_hud_into(b, c, r, tech_part())


## The HUD's tooltip: what it does, its fill, its part's strain, its boost.
func tip_lines(key: String, touch: bool) -> Array:
	var part := tech_part()
	var prof = run.main.profile if run != null else null
	var said: String = Strain.words_now(run.main, part, false) if run != null else ""
	return [Tech.describe(tech),
		"Fill %d / %d (%s)  ·  %s  ·  +%d strain a cast" % [int(essence), int(capacity()), Bonds.PART_FILLS[part], said if said != "" else String(Strain.TEXT["line"]) % Strain.word(Strain.STEADY, true), int(Tech.strain(tech))],
		"Boost +%d%%: %s carried" % [int(Tech.BOOST * 100.0), Tech.cost_text(tech, prof)],
		"Its button is on the right" if touch else "Press %s to cast" % key,
		Abilities.fill(run.main if run != null else null, Abilities.TEXT["tip_all"])]
