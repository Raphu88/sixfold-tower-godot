extends RefCounted
## Hand-made pieces (scripts/items/pieces/crafted.gd; items are hand-crafted,
## like the rooms): every enchanted piece is a design
## chosen by hand, in sets per slot by sixes (melee 18, ranged 12, armour
## 12, the seven other worn slots 6 each); Commons stay plain; nothing rolls
## traits; every slot has Fine, Rare and Masterwork designs found anywhere;
## a piece from an old save keeps the traits it rolled, and the old relics'
## ids still load. The bench no longer swaps or joins traits. The Entity
## explains a design the first time. Run by smoke_test.gd (_part_tests).

const G := preload("res://scripts/items/gear.gd")
const Crafted := preload("res://scripts/items/pieces/crafted.gd")
const W := preload("res://scripts/items/weapons.gd")
const Pool := preload("res://scripts/items/item_pool.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Bench := preload("res://scripts/train/bench.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const D := preload("res://scripts/draw/draw_util.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]
const FINDS := ["fine", "rare", "masterwork"]

var t


func run(smoke) -> void:
	t = smoke
	print("crafted_pieces: hand-made designs, by sixes; nothing rolled")
	_valid()
	_names_and_counts()
	_every_slot()
	_finds()
	_old_pieces()
	_drawn()
	_bench_and_words()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## Every design is whole: its base, slot, essence, rarity, traits, power, rules and look.
func _valid() -> void:
	var known: Array = G.WEAPON_RULES + G.WORN_RULES + G.EFFECT_ROWS.map(func(e): return e[0])
	var bad: Array = []
	for n in Crafted.ORDER:
		var d: Dictionary = G.NAMED.get(n, {})
		var why := ""
		if d.is_empty():
			why = "missing"
		elif not G.is_gear(String(d["base"])):
			why = "base " + String(d["base"])
		elif not Crafted.SETS.has(G.slot_of(String(d["base"]))):
			why = "slot " + G.slot_of(String(d["base"]))
		elif not Essence.KINDS.has(String(d["kind"])):
			why = "kind " + String(d["kind"])
		elif not (String(d["rarity"]) in ["fine", "rare", "masterwork", "storied", "regarded"]):
			why = "rarity " + String(d["rarity"])
		else:
			var slot := G.slot_of(String(d["base"]))
			var tr: Array = d.get("traits", [])
			var seen := {}
			for x in tr:
				if not G.TRAITS.has(String(x)) or not (slot in G.TRAITS[x]["slots"]) or seen.has(x):
					why = "trait " + String(x)
				seen[x] = true
			if d.has("power") and not Pool.WEAR_FX.has(String(d["power"])):
				why = "power " + String(d["power"])
			for k in d.get("fx", {}):
				if not (String(k) in known):
					why = "fx " + String(k)
			if not d.has("relic") and not (String(d.get("motif", "")) in Crafted.MOTIFS):
				why = "motif"
			if not (d.has("relic") or d.get("color") is Color) or String(d["name"]) == "" or String(d["short"]) == "" or String(d["desc"]).length() < 20:
				why = "words or colour"
			var g := G.make_named(n)
			if g.is_empty() or Array(g["traits"]) != tr or G.named_id(g) != n:
				why = "make_named"
		if why != "":
			bad.append("%s: %s" % [n, why])
	_check(bad.is_empty(), "every design is whole: its base, slot, essence, traits that fit (none twice), a real power and known rules (%s)" % [bad])
	var weak: Array = []
	for n in Crafted.ORDER:
		var d: Dictionary = G.NAMED[n]
		if d.has("relic"):
			continue
		var slot := G.slot_of(String(d["base"]))
		var most: int = {"fine": 1, "rare": 2, "masterwork": 3}[String(d["rarity"])] - (1 if slot in ["ring", "amulet"] and String(d["rarity"]) != "fine" else 0)
		if d["traits"].size() > most:
			weak.append(n)
	_check(weak.is_empty(), "strength as before: a Fine design one trait at most, Rare two, Masterwork three (a ring or amulet one fewer above Fine) (%s)" % [weak])


## Names unique, no banned words; the sets' counts by sixes.
func _names_and_counts() -> void:
	var names := {}
	var dup: Array = []
	var words := ""
	for n in Crafted.ORDER:
		var d: Dictionary = G.NAMED[n]
		if names.has(String(d["name"])):
			dup.append(d["name"])
		names[String(d["name"])] = true
		words += " " + String(d["name"]) + " " + String(d["short"]) + " " + String(d["desc"])
	_check(dup.is_empty(), "every design's name is its own (%s)" % [dup])
	var re := RegEx.create_from_string("\\b(" + "|".join(BANNED) + ")s?\\b")
	_check(re.search(words.to_lower()) == null, "no banned words in the designs")
	var by := {}
	for n in Crafted.ORDER:
		var sl := G.slot_of(String(G.NAMED[n]["base"]))
		by[sl] = int(by.get(sl, 0)) + 1
	_check(by == Crafted.SETS, "each slot's set holds what SETS says (%s)" % [by])
	_check(Crafted.SETS == {"melee": 18, "ranged": 12, "armor": 12, "helm": 6, "gloves": 6, "legs": 6, "boots": 6, "cloak": 6, "amulet": 6, "ring": 6}
		and Crafted.SETS.values().all(func(v): return v % 6 == 0) and Crafted.MOTIFS.size() == 12,
		"by sixes: melee 18, ranged 12, armour 12, the seven other worn slots 6 each; 12 motifs")
	_check(Crafted.ORDER.size() == 84 and G.NAMED.size() == 84 and G.NAMED_ORDER == Crafted.ORDER, "84 designs in all, in NAMED and NAMED_ORDER")
	_check(G.relic_ids().size() == 30 and G.relic_ids().all(func(n): return G.is_relic(n)), "the 30 old relics are in the catalogue")


## Every slot has Fine (two at least), Rare and Masterwork designs found in any tower.
func _every_slot() -> void:
	var short: Array = []
	for sl in Crafted.SETS:
		for r in FINDS:
			var any: Array = G.designs_for(sl, r, "")
			if any.size() < (2 if r == "fine" else 1) or any.any(func(n): return G.NAMED[n].has("tower")):
				short.append("%s %s" % [sl, r])
	_check(short.is_empty(), "every slot has tower-free Fine (2+), Rare and Masterwork designs (%s)" % [short])
	_check(G.designs_for("ranged", "rare", "gryphon").has("stormstring") and not G.designs_for("ranged", "rare", "kraken").has("stormstring"),
		"a tower's own designs only in that tower")


## A find is a design (its maker's traits) or a plain piece: never rolled traits.
func _finds() -> void:
	var bases := {}
	for id in W.WEAPONS.keys() + G.ARMOR.keys() + G.PIECES.keys():
		if String(id) == "" or String(id) == "fists" or not G.is_gear(String(id)):
			continue
		var sl := G.slot_of(String(id))
		if Crafted.SETS.has(sl):
			if not bases.has(sl):
				bases[sl] = []
			bases[sl].append(String(id))
	var rolled: Array = []
	var common_ok := true
	var finer := true
	for sl in bases:
		for b in bases[sl]:
			common_ok = common_ok and (G.rarity_rank(G.natural_rarity(b)) > 0 or (G.crafted(b, "common")["traits"].is_empty() and not G.is_design(G.crafted(b, "common"))))
			for r in FINDS:
				var g := G.crafted(b, r)
				if not _honest(g):
					rolled.append(G.code(g))
				if not G.is_design(g) and not (G.rarity_rank(G.natural_rarity(b)) >= G.rarity_rank(r)):
					finer = false
	_check(common_ok, "a Common find is the plain piece, no traits")
	_check(rolled.is_empty() and finer, "a Fine, Rare or Masterwork find on any base is a design for its slot (or a plain ring at its own rarity), never rolled traits (%s)" % [rolled.slice(0, 4)])
	var bad: Array = []
	var seen := {}
	for i in 600:
		var g := G.roll_gear("", [], true, 1 + i % 14, ["gryphon", "kraken", "wyvern", "manticore", "firebird", "chimera"][i % 6], i % 3)
		if not _honest(g):
			bad.append(G.code(g))
		if G.is_design(g) and not G.is_relic(g):
			seen[G.named_id(g)] = true
			var tw := String(G.NAMED[G.named_id(g)].get("tower", ""))
			if tw != "" and tw != ["gryphon", "kraken", "wyvern", "manticore", "firebird", "chimera"][i % 6]:
				bad.append("wrong tower " + G.named_id(g))
	_check(bad.is_empty() and seen.size() >= 12, "drops, caches, camps and vaults give designs (%d seen) or plain pieces, never rolled traits (%s)" % [seen.size(), bad.slice(0, 4)])
	var held := [G.make_named("lamplighters_sword"), G.make_named("ferrymans_knife")]
	var again := true
	for i in 60:
		var g := G.crafted("sword", "fine", "", held)
		again = again and not (G.named_id(g) in ["lamplighters_sword", "ferrymans_knife"])
	_check(again, "a design you carry isn't found again while another fits")
	var gifts: Array = []
	for b in W.WEAPONS.keys() + G.ARMOR.keys():
		if String(b) == "" or String(b) == "fists" or not G.is_gear(String(b)) or not Crafted.SETS.has(G.slot_of(String(b))):
			continue
		var g := G.gift_on(String(b), "fine")
		if G.base_id(g) != String(b) or g["rarity"] != "fine" or not (G.is_design(g) or (not g["traits"].is_empty() and Array(g["traits"]) == Array(G.GIFT_TRAIT.get(String(b), [])))):
			gifts.append(String(b))
	_check(gifts.is_empty(), "a gift on a named base (the first tournament's piece, a Born-into-it start) is its Fine design, else its hand-chosen trait (%s)" % [gifts])


func _honest(g: Dictionary) -> bool:
	if g.is_empty():
		return false
	if G.is_design(g):
		return Array(g["traits"]) == Array(G.NAMED[G.named_id(g)]["traits"])
	return g["traits"].is_empty()


## An old rolled piece still makes, describes, shows and saves; an old relic id loads.
func _old_pieces() -> void:
	var old := G.rec({"base": "iron_helm", "rarity": "fine", "traits": ["vigor"], "rank": 0})
	var lines: Array = G.trait_lines(old)
	_check(not old.is_empty() and old["traits"] == ["vigor"] and not G.is_design(old) and G.enchanted(old), "an old rolled Fine helm keeps its trait")
	_check(G.display(old) == "Fine Iron Helm of Vigor" and G.describe(old).size() > 0 and String(lines[0][0]) == G.TEXT["enchanted"] % Essence.display("stone"),
		"...its name, its card and its \"Enchanted\" line as before (%s)" % G.display(old))
	_check(G.effects(old).get("health", 0.0) > G.effects(G.make("iron_helm")).get("health", 0.0), "...and its trait still counts")
	_check(G.same(G.rec(G.code(old)), old) and G.rec("iron_helm;fine;0;vigor")["traits"] == ["vigor"], "...and its card code round-trips (old codes too)")
	var b := D.Batch.new()
	G.icon_into(b, old, Vector2.ZERO, 18.0, G.color(old))
	_check(not b.pts.is_empty() and b.pts.size() == b.cols.size(), "...and its icon draws")
	var relic := G.rec({"base": "spear", "rarity": "rare", "traits": ["mending"], "rank": 1, "named": "coral_trident"})
	_check(G.display(relic).begins_with("Coral Trident") and G.is_relic(relic) and int(relic["rank"]) == 1, "an old save's relic loads by its id (%s)" % G.display(relic))
	var beast := G.rec("longbow;regarded;0;hunt,quickdraw,shadows,second_wind;stormtalon")
	_check(G.named_id(beast) == "stormtalon" and beast["rarity"] == "regarded" and beast["traits"].size() == 4, "...and an old Regarded piece's code")
	_check(String(G.trait_lines(relic)[0][0]) == G.TEXT["relic"] % Essence.display("water"), "a relic keeps its relic line")


## Every design's name, card and icon (with its motif) work at every size.
func _drawn() -> void:
	var bad: Array = []
	for n in Crafted.ORDER:
		var g := G.make_named(n)
		if G.display(g) == "nothing" or G.describe(g).is_empty() or G.trait_lines(g).is_empty() and G.enchanted(g):
			bad.append(n + ": words")
		if not G.is_relic(g):
			var first := String(G.trait_lines(g)[0][0])
			if first != G.TEXT["design"] % Essence.display(String(G.NAMED[n]["kind"])):
				bad.append(n + ": card")
		for s in [10.5, 18.0, 40.0]:
			var b := D.Batch.new()
			G.icon_into(b, g, Vector2.ZERO, s, G.color(g))
			if b.pts.is_empty() or b.pts.size() != b.cols.size():
				bad.append("%s@%s" % [n, s])
	for m in Crafted.MOTIFS:
		var b := D.Batch.new()
		G.motif_into(b, m, Vector2.ZERO, 6.0, Color(0.8, 0.6, 0.3), 24.0)
		if b.pts.is_empty() or b.pts.size() != b.cols.size():
			bad.append("motif " + m)
	_check(bad.is_empty(), "every design's name, card (\"Hand-made, enchanted\") and icon work, and every motif draws (%s)" % [bad.slice(0, 6)])
	var plain := D.Batch.new()
	var made := D.Batch.new()
	G.icon_into(plain, G.make("sword"), Vector2.ZERO, 40.0, G.color("sword"))
	G.icon_into(made, G.make_named("lamplighters_sword"), Vector2.ZERO, 40.0, G.color(G.make_named("lamplighters_sword")))
	_check(made.pts.size() > plain.pts.size(), "a design's icon carries its motif over the plain piece")


## The bench keeps temper and runes, not trait swaps or joins; the Entity explains designs.
func _bench_and_words() -> void:
	var counters: Array = Bench.COUNTERS.map(func(c): return c[0])
	_check(not ("retrait" in counters) and not ("join" in counters) and "temper" in counters and "inscribe" in counters, "the bench tempers and inscribes; no Retrait or Join (%s)" % [counters])
	_check(Bench.temperable(G.make_named("fencers_gloves")) and Bench.temper_cost(G.make_named("fencers_gloves")) == {"blade": 30}, "a design tempers in its own essence")
	var help := JSON.stringify(Help.HELP) + JSON.stringify(Help.COMMENTS) + JSON.stringify(Bench.TEXT) + JSON.stringify(Talk.DIALOGUE) + JSON.stringify(Entity.TIPS)
	var re := RegEx.create_from_string("(retrait|swapping traits|swaps one trait|joining pieces|join two|joins two|reroll(s|ing)? (a |its )?traits?)")
	_check(re.search(help.to_lower()) == null, "no help, tip or topic still speaks of swapping, joining or rerolling traits")
	_check(Entity.TIPS.has("crafted_piece") and String(Entity.TIPS["crafted_piece"]["tip"]).contains("one thing well") and String(Entity.TIPS["crafted_piece"]["tip"]).length() <= 170,
		"the Entity explains a hand-made design the first time: it does one thing well")
	_check(JSON.stringify(Talk.DIALOGUE["how_gear"]["lines"]).to_lower().contains("by hand"),"\"How does gear work?\" tells of hand-made pieces")
