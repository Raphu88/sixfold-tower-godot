extends RefCounted
## Treasure (treasure.gd): eighteen kinds by sixes (six Common, six Fine,
## six Rare), finer and worth more higher up (floors 7 to 12 beat 1 to 6),
## found in chests, good rooms' caches, a pocket's hoard and very rarely on
## a slain monster (never a guardian); it goes into the pack and takes a
## space there, is never worn, sells to the outfitter for its worth in
## crystals and is never sold back; a survived climb brings it home, a fall
## loses it with the pack (never remembered for a lost cache); the Entity
## explains it (a first-time tip and a "How does it work?" topic); no
## banned words. The whole climb's crystals are held by essence_pace.gd.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const Treasure := preload("res://scripts/items/treasure.gd")
const G := preload("res://scripts/items/gear.gd")
const Train := preload("res://scripts/train/train.gd")
const Lost := preload("res://scripts/climb/lost.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const D := preload("res://scripts/draw/draw_util.gd")

const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("treasure")
	_data()
	_where_found()
	await t._fresh_main()
	await _in_play()
	_sold()
	await _fall_and_home()
	_words()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _main():
	return t.main


## Eighteen kinds, six of each rarity, worth climbing with the rarity, and
## drawn with the shading toolkit.
func _data() -> void:
	var by := {}
	var names := {}
	for id in Treasure.ORDER:
		var r: String = Treasure.rarity_of(id)
		by[r] = int(by.get(r, 0)) + 1
		names[String(Treasure.TREASURE[id]["name"])] = true
	_check(Treasure.ORDER.size() == 18 and Treasure.TREASURE.size() == 18 and names.size() == 18, "eighteen kinds of treasure, each its own name (%d)" % Treasure.ORDER.size())
	_check(int(by.get("common", 0)) == 6 and int(by.get("fine", 0)) == 6 and int(by.get("rare", 0)) == 6, "...six Common, six Fine, six Rare (%s)" % [by])
	var most := {"common": 0, "fine": 0, "rare": 0}
	var least := {"common": 999, "fine": 999, "rare": 999}
	for id in Treasure.ORDER:
		var r: String = Treasure.rarity_of(id)
		most[r] = maxi(int(most[r]), Treasure.worth(id))
		least[r] = mini(int(least[r]), Treasure.worth(id))
	_check(int(most["common"]) < int(least["fine"]) and int(most["fine"]) < int(least["rare"]), "...every Fine worth more than any Common, every Rare more than any Fine (%s to %s)" % [least, most])
	var g: Dictionary = G.make("star_ruby")
	_check(G.is_gear(g) and G.is_treasure(g) and not G.wearable(g) and G.slot_of(g) == "treasure" and String(g.get("rarity", "")) == "rare",
		"a treasure is a record like a piece's (slot treasure, its own rarity) but never worn")
	_check(not G.is_treasure(G.make("dagger")) and Treasure.worth("dagger") == 0, "...and a dagger is no treasure")
	# Every kind is drawn (a shaded icon, not blank).
	var blank: Array = []
	for id in Treasure.ORDER:
		var b := D.Batch.new()
		Treasure.icon_into(b, id, Vector2(20, 20), 18.0)
		if b.size() < 30:
			blank.append(id)
	_check(blank.is_empty(), "every kind has its own lit icon, drawn like the other items' (icon_art.gd) (%s)" % [blank])


## Where it's found: chests (likelier from floor 7 and in a dead end), caches,
## a hoard (two, a row finer), monsters (not on floor 1); finer higher up.
func _where_found() -> void:
	var low := 0.0
	var high := 0.0
	for f in range(1, 7):
		low += Treasure.expected_worth(f)
	for f in range(7, 13):
		high += Treasure.expected_worth(f)
	_check(high > low * 1.5, "floors 7 to 12 hold finer treasure than 1 to 6 (worth %.1f against %.1f on average a find)" % [high / 6.0, low / 6.0])
	var rising := true
	for f in range(2, 13):
		if Treasure.expected_worth(f) < Treasure.expected_worth(f - 1):
			rising = false
	_check(rising and Treasure.expected_worth(5, 1) > Treasure.expected_worth(5), "...never less worth a floor up, and a hoard's a row finer")
	_check(Treasure.chest_chance(8) > Treasure.chest_chance(3) and Treasure.chest_chance(3, true) > Treasure.chest_chance(3) and Treasure.chest_chance(12, true) <= 0.1,
		"a chest holds one now and then (%.0f%% low, %.0f%% from floor 7, more in a dead end; never often)" % [Treasure.chest_chance(3) * 100.0, Treasure.chest_chance(8) * 100.0])
	_check(Treasure.monster_chance(1) == 0.0 and Treasure.monster_chance(5) > 0.0 and Treasure.monster_chance(5) <= 0.005, "a slain monster very rarely leaves one, never on floor 1")
	_check(float(Treasure.FIND["cache"]) <= 0.2 and int(Treasure.FIND["hoard"]) == 2, "a good room's cache now and then (%.0f%%), a pocket's hoard always (two)" % (float(Treasure.FIND["cache"]) * 100.0))
	var rare_low := 0
	var rare_high := 0
	seed(6)
	for i in 600:
		if Treasure.rarity_of(Treasure.roll_id(2)) == "rare":
			rare_low += 1
		if Treasure.rarity_of(Treasure.roll_id(11)) == "rare":
			rare_high += 1
	_check(rare_low == 0 and rare_high > 120, "a Rare never low down, often near the top (%d and %d in 600)" % [rare_low, rare_high])


## In the tower: found on the floor, into the pack, a space taken; a full
## pack leaves it waiting; the hoard is treasure.
func _in_play() -> void:
	var main = _main()
	var p = main.player
	main.floor_num = 8
	main.climbing = false
	p.dead = false
	p.pack = []
	main.gear_drops = []
	var room0: int = p.pack_size()
	var r: Dictionary = main.loot.find_treasure(p.global_position + Vector2(400, 0))
	_check(not r.is_empty() and G.is_treasure(r) and main.gear_drops.size() == 1, "a treasure found lies on the floor (%s)" % G.display(r))
	main.gear_drops[0]["pos"] = p.global_position
	main.loot.update_gear_drops()
	_check(main.gear_drops.is_empty() and p.pack.size() == 1 and G.is_treasure(p.pack[0]), "walk over it and it goes into your pack")
	_check(p.pack_size() == room0 and not p.gear.values().any(func(g): return G.is_treasure(g)), "...taking a space there (%d of %d), never worn" % [p.pack.size(), p.pack_size()])
	while p.pack_room():
		p.pack.append(G.make("bone_dice"))
	var full: int = p.pack.size()
	main.loot.find_treasure(p.global_position)
	main.loot.update_gear_drops()
	_check(p.pack.size() == full and main.gear_drops.size() == 1, "a full pack leaves it waiting on the floor")
	main.gear_drops = []
	main.gear_here = {}
	p.pack = []
	var finds: Array = main.vaults.hoard_finds()
	_check(finds.size() >= 2 and finds.slice(0, 1).all(func(k): return String(k) == "treasure"), "a pocket's best hoard chest holds treasure (%s)" % [finds])
	# Not on the train, the arena or the practice room.
	main.on_train = true
	_check(main.loot.find_treasure(Vector2.ZERO).is_empty(), "...and none is found on the train")
	main.on_train = false
	await t._frames(1)


## Sold to the outfitter for its worth, in crystals; never on his rail.
func _sold() -> void:
	var main = _main()
	var prof = main.profile
	var g: Dictionary = G.make("golden_idol")
	prof.pack = [g]
	var before: float = _purse(prof)
	var sold0: int = int(prof.record.get("treasure_sold", 0))
	var said: String = Train.sell(prof, "pack", 0)
	var after: float = _purse(prof)
	_check(said != "" and prof.pack.is_empty() and is_equal_approx(after - before, float(Treasure.worth("golden_idol"))),
		"the outfitter buys a Golden Idol for its worth: %d crystals (%s)" % [int(after - before), said])
	_check(int(prof.record.get("treasure_sold", 0)) == sold0 + 1, "...noted on the record (the First Haul deed)")
	var stocked := false
	for i in 12:
		prof.store = {}
		Train.stock(prof)
		var all: Array = Train.outfit(prof) + [Train.today(prof)]
		if all.any(func(x): return G.is_treasure(x)):
			stocked = true
	_check(not stocked, "...and never stocks treasure (twelve visits)")


## A fall loses it with the pack (and no lost cache remembers it); a
## survived climb brings it home.
func _fall_and_home() -> void:
	var main = _main()
	var prof = main.profile
	var p = main.player
	prof.lost = []
	p.pack = [G.make("emerald_scarab"), G.make("chain")]
	var out: Dictionary = Lost.fall(prof, p, "kraken", 8)
	_check(int(out["treasure"]) == 1 and int(out["treasure_worth"]) == Treasure.worth("emerald_scarab") and prof.lost.size() == 1 and not G.is_treasure(prof.lost[0]["rec"]),
		"a fall loses the treasure with the pack, gone for good (only the chain is remembered for a lost cache)")
	_check(" ".join(out["lines"]).contains("treasure"), "...and the fall screen says so (%s)" % [out["lines"]])
	prof.pack = []
	p.pack = [G.make("silver_comb")]
	main.loot.bring_pack_home()
	_check(prof.pack.size() == 1 and G.is_treasure(prof.pack[0]) and p.pack.is_empty(), "get out alive and it comes home in your pack, to sell or keep")
	prof.pack = []
	await t._frames(1)


## The Entity explains it, in plain words with none of the banned ones.
func _words() -> void:
	_check(Entity.TIPS.has("treasure") and String(Entity.TIPS["treasure"]["tip"]).length() <= 170, "the Entity's first-time word on treasure")
	_check(Talk.DIALOGUE.has("how_treasure") and Array(Talk.DIALOGUE["how"]["choices"]).has("how_treasure"), "...and a \"How does it work?\" topic: Treasure?")
	var fall_words: String = " ".join(Talk.DIALOGUE["how_fall"]["lines"])
	_check(fall_words.contains("haul") and fall_words.contains("treasure") and fall_words.contains("wear"), "...the fall topic says the haul is what a fall takes, never what you wear")
	var text := ""
	for id in Treasure.TREASURE:
		text += " " + String(Treasure.TREASURE[id]["name"]) + " " + String(Treasure.TREASURE[id]["desc"])
	for k in Treasure.TEXT:
		text += " " + String(Treasure.TEXT[k])
	text += " " + String(Entity.TIPS["treasure"]["tip"]) + " " + String(Entity.TIPS["treasure"]["more"]) + " " + " ".join(Talk.DIALOGUE["how_treasure"]["lines"])
	var bad: Array = BANNED.filter(func(w): return _word_in(text.to_lower(), w))
	_check(bad.is_empty(), "no banned words in treasure's words (%s)" % [bad])


func _word_in(text: String, w: String) -> bool:
	var rx := RegEx.new()
	rx.compile("\\b" + w + "\\b")
	return rx.search(text) != null


func _purse(prof) -> float:
	var sum := 0.0
	for c in prof.crystals:
		sum += float(c["amount"])
	return sum
