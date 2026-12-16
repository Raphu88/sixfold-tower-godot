extends RefCounted
## Getting out alive: a recall scroll (or the top of the tower) brings home
## what you wear and your pack, treasure and all; a fall loses the haul (the
## pack and belt) but never what you wear; the basic bow comes home like any
## worn piece (basic_gift.gd).

const Gear := preload("res://scripts/items/gear.gd")
const Train := preload("res://scripts/train/train.gd")

var t


func run(smoke) -> void:
	t = smoke
	print("getting out alive: what comes home")
	await t._fresh_main()
	var main = t.main
	var p = main.player
	var prof = main.profile
	prof.regarded = true
	main.first_climb = false
	prof.pack = []
	prof.wear = {}
	# A helm, found pieces worn over nothing; a spare and a treasure in the pack.
	var helm: Dictionary = Gear.make("leather_cap", "fine")
	var chest: Dictionary = Gear.make("leather", "rare")
	var blade: Dictionary = Gear.make("axe", "fine")
	p.take_gear(helm)
	p.take_gear(chest)
	p.take_gear(blade, "melee")
	var idol: Dictionary = Gear.make("golden_idol")
	p.pack = [Gear.make("soft_boots"), idol]
	var bow_before: Dictionary = Gear.rec(p.gear.get("ranged", {}))
	main.ending.read_recall()
	t._check(main.victory.get("recall", false), "the scroll is read")
	t._check(prof.wear.has("armor") and Gear.same(prof.wear["armor"], chest) and prof.wear.has("melee") and Gear.same(prof.wear["melee"], blade) and Gear.same(prof.wear.get("helm", {}), helm),
		"what you found and wore comes home on you (%s)" % [prof.wear.keys()])
	t._check(prof.wear.has("ranged") and Gear.same(prof.wear["ranged"], bow_before), "...the basic bow you wore comes home on you too: nothing would put it back by itself (%s)" % [bow_before.get("base", "")])
	t._check(prof.pack.size() == 2 and Gear.same(prof.pack[0], Gear.make("soft_boots")) and Gear.is_treasure(prof.pack[1]) and Gear.same(prof.pack[1], idol), "...and your pack comes down too, its treasure with it")
	var lines: Array = main.victory.get("lines", [])
	t._check(lines.any(func(l): return String(l).contains("wearing what you found")), "...and the summary says so")
	# On the train it's what you'll wear; setting off again puts it on.
	var dressed: Dictionary = Train.dressed(prof)
	t._check(Gear.same(dressed.get("armor", {}), chest) and Gear.same(dressed.get("helm", {}), helm) and not dressed.values().any(func(g): return Gear.is_treasure(g)), "on the train you still wear it (treasure is never worn)")
	# A fall loses the haul, never what you wear.
	await t._fresh_main()
	main = t.main
	p = main.player
	prof = main.profile
	prof.regarded = true
	main.first_climb = false
	prof.wear = {}
	prof.pack = []
	var leather: Dictionary = Gear.make("leather", "rare")
	p.take_gear(leather)
	p.pack = [Gear.make("soft_boots"), Gear.make("star_ruby")]
	p.hurt_t = 0.0
	p.iframes = 0.0
	p.parry_t = 0.0
	p.receive_attack(99999.0, null)
	await t._frames(3)
	var kept: Array = prof.wear.keys()
	kept.sort()
	t._check(p.dead and kept == ["armor", "melee", "ranged"] and Gear.same(prof.wear["armor"], leather) and prof.pack.is_empty() and not prof.chest.any(func(g): return Gear.is_treasure(g)),
		"a fall keeps what you wore (%s) and loses your pack, its treasure gone with it" % [kept])
	main.menu.close()
	t.paused = false
