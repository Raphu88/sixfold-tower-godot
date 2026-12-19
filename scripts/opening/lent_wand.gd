extends RefCounted
## THE CRAFTER'S WAND (storyboard scene 9): lent at the arena's gate before
## the tournament, "as close to a mark's power as crafters can make". It sits
## on the body part you poured most into at the statue (or the part that did
## most), cast with that part's mark button like a mark: tap to cast, hold for
## the spell wheel. Three powers, each one of the marks' own spells under the
## wand's name (POWERS: "from" the mark and spell it borrows):
##   close   a burst round you (Quake)
##   ranged  an aimed bolt that pierces (Piercing Shot)
##   ward    a shell that stops blows, spells too (Barrier)
## While it's lent it's a bond like any other (bonds.gd BONDS gets its entry,
## taken out again when it's handed back), at step 1, its pool full; it
## refills slowly ("refill" essence a second) and overdrawing it strains it as
## a mark's would. Nothing of it is kept.

const Bonds := preload("res://scripts/growth/bonds.gd")
const BondScript := preload("res://scripts/growth/bond.gd")

const ID := "crafter_wand"

static var WAND := {
	"name": "Crafter's Wand",
	"color": Color(0.5, 0.95, 0.88),
	"refill": 1.2,
	"passive": "Borrowed",
	"passive_desc": "it's no mark: hand it back when the tournament's done",
	"body": "Lent",
	"body_desc": "a crafter's wand, glowing where your body worked hardest",
}
## Its three powers, in the wheel's order: the spell borrowed, the wand's
## name for it and its words.
static var POWERS := [
	{"from": "sandshaper", "spell": "quake", "name": "Burst", "desc": "the ground breaks round you, throwing back whoever's close"},
	{"from": "hunter", "spell": "piercing_shot", "name": "Bolt", "desc": "an aimed bolt that flies far and pierces a line of foes"},
	{"from": "warden", "spell": "barrier", "name": "Ward", "desc": "a shell round you that stops blows and spells for a few seconds"},
]


## The wand's entry for bonds.gd (its powers copied from the marks', each
## learned at step 1, no step-3 change).
static func entry(affinity: String) -> Dictionary:
	var spells: Array = []
	for pw in POWERS:
		var src: Dictionary = Bonds.BONDS.get(String(pw["from"]), {})
		for sp in src.get("spells", []):
			if String(sp["id"]) != String(pw["spell"]):
				continue
			var row: Dictionary = (sp as Dictionary).duplicate(true)
			row["name"] = String(pw["name"])
			row["desc"] = String(pw["desc"])
			row["learn"] = 1
			row.erase("changes")
			spells.append(row)
	return {
		"name": String(WAND["name"]), "color": WAND["color"], "affinity": affinity, "style": [], "tower": "", "lent": true,
		"body": {"name": String(WAND["body"]), "desc": String(WAND["body_desc"])},
		"passive": {"name": String(WAND["passive"]), "desc": String(WAND["passive_desc"]), "ranks": {}},
		"spells": spells,
	}


## Lends the wand to `p` on `part` (its pool full). The bond, or null if the
## part already has a mark (a marked climber casts their own).
static func lend(p, part: String, affinity: String):
	if p == null or p.bonds.has(part):
		return null
	Bonds.BONDS[ID] = entry(affinity)
	var b = BondScript.new(ID, part)
	b.step = 1
	b.essence = b.capacity()
	p.bonds[part] = b
	return b


## Takes it back (and its entry out of bonds.gd).
static func take_back(p) -> void:
	if p != null:
		for part in p.bonds.keys():
			if String(p.bonds[part].id) == ID:
				p.bonds.erase(part)
				if String(p.cast_part) == String(part):
					p.cast_part = ""
					p.cast_t = 0.0
	Bonds.BONDS.erase(ID)


## Its slow refill (each frame while it's lent).
static func refill(b, delta: float) -> void:
	if b == null:
		return
	b.essence = minf(b.capacity(), b.essence + float(WAND["refill"]) * delta)
