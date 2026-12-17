extends RefCounted
## Facets (facets.gd, facet_shapes.gd, facet_edges.gd, facet_triggers.gd):
## a stair climbed by a marked climber offers three facets on the card
## screen (stage "facet"), each for one of the climber's marks; an unmarked
## climber gets none. Eighteen facets, six of each type; the stair deals a
## Shape, an Edge and a Trigger, only what works on that mark's first spell.
## Each facet's real effect measured on marks of different spell kinds:
## Split (three bolts on three foes, a shell broken into three shards, a
## quake's three widening rings), Gathered (lands later and harder), Chain
## (a bolt leaps on to a second and a third foe), Nova (bolts on foes all
## round you), Lingering (a pool strikes on after the bolt), Seeking (an
## arrow bends onto a foe off its line), Gravity (foes dragged toward where a
## fireball bursts, and toward a barrier's knot in front of you; a beast only
## nudged), Frost (a slime chilled, then frozen; a beast only chilled), Leech
## (health back), Bloom (a fallen foe's burst hurts its neighbour), Brand (a
## weapon blow hits harder on a branded foe), Repulse (blown away; slammed
## against a wall; a beast only nudged), Echo of the Body (a roll casts the
## legs' gust and a parry the brow's barrier, free, then waits), Reaping (a
## kill near you), Sentinel (a foe stepping close, after a rest), Encore (a
## free copy every third cast), Last Stand (a blow leaving you low),
## Heartbeat (in a fight, it beats out by itself); each Trigger free, then
## waiting. One facet a type on a mark (a new pick replaces); use counted on
## the record; at a step up the most-used becomes kept (saved, and replaced
## by a later step's most-used of the same type); a stair's pick covers a
## kept one for the climb only; cleared as a climb starts and ends. The
## HUD's chips and the climber screen show them; the Entity explains them.
## Facets never hand out essence, crystals, renown or items. Run by
## smoke_test.gd (_part_tests); `t` is the smoke test.

const F := preload("res://scripts/growth/facets.gd")
const B := preload("res://scripts/growth/bonds.gd")
const P := preload("res://scripts/core/profile.gd")
const MarkUse := preload("res://scripts/growth/mark_use.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Reg := preload("res://scripts/core/data_registry.gd")
const Layout := preload("res://scripts/ui/layout.gd")
const TestRun := preload("res://scripts/core/test_run.gd")

var t
var dir := Vector2.RIGHT


func run(smoke) -> void:
	t = smoke
	print("facets: the stair's pick works through the climber's marks")
	_data()
	await _pick_at_stair()
	await _split()
	await _gravity()
	await _echo()
	await _deal_fits()
	await _gathered()
	await _chain()
	await _nova()
	await _lingering()
	await _seeking()
	await _frost()
	await _leech()
	await _bloom()
	await _brand()
	await _repulse()
	await _reaping()
	await _sentinel()
	await _encore()
	await _last_stand()
	await _heartbeat()
	await _one_per_type()
	await _use_and_kept()
	await _cleared()
	await _shows()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## A fresh climber, the pick switched on, with `marks` (part -> bond id) at
## step 1, alone, aiming down open floor.
func _marked(marks: Dictionary) -> void:
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.touch._set_active(false)
	main.pad._set_active(false)
	main.facets.in_tests = true
	main.profile.regarded = true
	main.first_climb = false
	main.profile.bonds = {}
	for part in marks:
		main.profile.bonds[part] = {"id": marks[part], "xp": 0.0, "faint": false, "debt": 0.0}
	main._give_bonds()
	for e in main.enemies():
		e.queue_free()
	await t._frames(2)
	var p = main.player
	p.iframes = 999.0
	dir = Vector2.RIGHT
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var open := true
		for k in range(1, 14):
			var at: Vector2 = p.global_position + d * 20.0 * k
			if main.is_solid(at) or not main.room.grow(-24.0).has_point(at):
				open = false
		if open:
			dir = d
			break
	p.aim = dir


## A foe that stands still where the test puts it.
func _foe(at: Vector2, hp := 300.0, kind := "slime"):
	var e = t.main.spawn_enemy(kind, at)
	e.set_physics_process(false)
	e.global_position = at
	e.max_hp = hp
	e.hp = hp
	e.aware = false
	return e


## Casts the mark on `part` as a climber does, its windup skipped.
func _cast(part: String) -> void:
	var p = t.main.player
	var b = p.bonds[part]
	b.essence = b.capacity()
	p.aim = dir
	p.attack_cd = 0.0
	p.cast_part = part
	p._release_cast()


func _clear_foes() -> void:
	for e in t.main.enemies():
		e.queue_free()
	await t._frames(2)


## Three facets of three types, Split shaped for every mark's first spell,
## words and numbers in the Data editor, the Entity's tips and topic.
func _data() -> void:
	var types := {}
	for id in F.FACETS:
		types[F.type_of(id)] = id
	var per := {}
	for id in F.FACETS:
		per[F.type_of(id)] = int(per.get(F.type_of(id), 0)) + 1
	_check(F.FACETS.size() == 18 and types.size() == 3 and F.ORDER.all(func(ty): return int(per.get(ty, 0)) == 6), "eighteen facets, six of each type: Shape, Edge, Trigger (%s)" % [per])
	var glyphs := {}
	for id in F.FACETS:
		glyphs[String(F.FACETS[id]["glyph"])] = true
	_check(glyphs.size() == 18 and glyphs.keys().all(func(g): return String(g).length() == 2), "...each with its own two letters for its chip")
	var missing: Array = []
	for id in B.BONDS:
		var ty := String(B.BONDS[id]["spells"][0]["type"])
		if not F.SPLIT.has(ty) or String(F.SPLIT[ty].get("says", "")) == "":
			missing.append(ty)
	_check(B.BONDS.size() == 18 and missing.is_empty(), "Split has a shape, and words, for every mark's first spell (18; missing: %s)" % [missing])
	_check(B.PARTS.all(func(pt): return String(F.MOVES.get(pt, "")) != ""), "...and Echo of the Body names each body part's own move")
	var ids: Array = Reg.SECTIONS.map(func(s): return String(s["id"]))
	_check(ids.has("facets_words") and ids.has("facets_numbers") and not ids.has("climb_powers_words"), "the Data editor holds its words and numbers (and the old powers' tables are gone)")
	_check(Reg.field("facets/RULES/echo_wait").get("kind", "") == "number" and Reg.field("facets/FACETS/split/name").get("kind", "") == "text", "...Echo's wait and Split's name among them")
	_check(Entity.TIPS.has("facets") and Entity.TIPS.has("facet_kept") and not Entity.TIPS.has("powers"), "the Entity's first-time words: a facet's card, a facet kept")
	_check(Talk.DIALOGUE.has("how_facets") and Talk.DIALOGUE["how"]["choices"].has("how_facets") and not Talk.DIALOGUE.has("how_powers"), "...and a How does it work? topic")
	var said := " ".join(Array(Talk.DIALOGUE["how_facets"]["lines"]).map(func(l): return Talk.fill(String(l), Talk.facts(null, Talk.DIALOGUE["how_facets"]))))
	_check(said.contains("50%") and said.contains(F.secs(float(F.RULES["echo_wait"])) + " seconds") and not said.contains("{"), "...its numbers from the table: %s" % said.left(120))
	_check(said.contains("Gathered") and said.contains("Heartbeat") and said.contains("Repulse"), "...and names all eighteen, by type")
	var words := JSON.stringify(F.TEXT) + JSON.stringify(F.FACETS) + JSON.stringify(F.SPLIT) + str(Entity.TIPS["facets"]) + str(Entity.TIPS["facet_kept"]) + said
	_check(not ["attunement", "spire", "trial", "judgment", "mana"].any(func(w): return RegEx.create_from_string("\\b" + w + "\\b").search(words.to_lower()) != null), "its words never name the banned terms")
	_check(not ResourceLoader.exists("res://scripts/climb/climb_powers.gd"), "the stair powers are gone")


## A marked climber's stair offers three facets, each for a mark; an
## unmarked climber's offers none.
func _pick_at_stair() -> void:
	await _marked({"hand": "stormcaller", "legs": "windwalker"})
	var main = t.main
	main.floor_num = 1
	main.stairs.arrive()
	await t._frames(1)
	var ch: Array = main.camp.get("choices", [])
	_check(main.camp_choosing and main.camp.get("stage", "") == "facet", "a marked climber's stair: the stair offers a facet (the card screen)")
	_check(ch.size() == 3 and ch.all(func(c): return String(c).begins_with("fc:")), "...three cards (%s)" % [ch])
	var parts := {}
	for c in ch:
		parts[String(c).split(":")[1]] = true
	_check(parts.size() == 2, "...spread across the climber's two marks (%s)" % [parts.keys()])
	var card: Dictionary = main.cards.camp_card(0)
	var part := String(String(ch[0]).split(":")[1])
	_check(String(card.get("note", "")).contains(B.PART_NAMES[part].to_lower()) and String(card["desc"]) != "" and card.has("glyph"), "a card names its mark, says what it does, shows its sign (%s)" % card.get("note", ""))
	_check(main.floor_num == 1, "...and the next floor waits for the pick")
	var want: PackedStringArray = String(ch[1]).split(":")
	Input.action_press("weapon_2")
	await t._frames(2)
	Input.action_release("weapon_2")
	await t._frames(1)
	_check(not main.camp_choosing and main.facets.has(want[1], want[2]), "the 2 key takes the second card (%s on the %s)" % [want[2], want[1]])
	_check(main.floor_num == 2, "...and the stair goes on to the next floor")
	# An unmarked climber: no pick.
	await t._fresh_main()
	t.paused = false
	main = t.main
	main.facets.in_tests = true
	main.player.iframes = 9999.0
	main.floor_num = 1
	main.stairs.arrive()
	await t._frames(1)
	_check(main.camp.get("stage", "") != "facet" and main.floor_num == 2, "no mark, no pick: the first climb's first floors go straight on")
	main.facets.in_tests = false


## Split: three bolts each on a different foe (each about half a bolt); a
## barrier as three shards that each stop a blow; a quake's three rings.
func _split() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	var side: Vector2 = dir.orthogonal()
	var one = _foe(p.global_position + dir * 150.0)
	_cast("hand")
	var whole: float = 300.0 - one.hp
	one.queue_free()
	await t._frames(2)
	main.facets.take("hand", "split")
	var foes: Array = []
	for k in [-1.0, 0.0, 1.0]:
		foes.append(_foe(p.global_position + dir.rotated(deg_to_rad(24.0) * k) * 150.0))
	_cast("hand")
	var dealt: Array = foes.map(func(e): return 300.0 - e.hp)
	_check(whole > 0.0 and dealt.all(func(d): return d > 0.0), "Split on Call Lightning: three bolts, each on a different foe (%s)" % [dealt])
	_check(dealt.all(func(d): return absf(d / whole - 0.5) < 0.12), "...each about half a bolt (%.1f whole; %s)" % [whole, dealt])
	await _clear_foes()
	# A barrier: three shards.
	await _marked({"brow": "warden"})
	main = t.main
	p = main.player
	main.facets.take("brow", "split")
	_cast("brow")
	_check(int(p.facet_shards.get("n", 0)) == 3 and p.barrier_hp <= 0.0, "Split on the Barrier: three shards circle you instead of the shell")
	p.iframes = 0.0
	p.hurt_t = 0.0
	var hp0: float = p.hp
	p.receive_attack(10.0, null)
	_check(is_equal_approx(p.hp, hp0) and int(p.facet_shards.get("n", 0)) == 2, "...a blow breaks one and is stopped (health %.0f, %d shards left)" % [p.hp, int(p.facet_shards.get("n", 0))])
	p.hurt_t = 0.0
	p.receive_attack(10.0, null)
	p.hurt_t = 0.0
	p.receive_attack(10.0, null)
	_check(p.facet_shards.is_empty() and is_equal_approx(p.hp, hp0), "...three blows, three shards, then none")
	p.iframes = 999.0
	# A quake: three rings, widening.
	await _marked({"back": "sandshaper"})
	main = t.main
	p = main.player
	main.facets.take("back", "split")
	var near = _foe(p.global_position + dir * 40.0, 900.0)
	var far = _foe(p.global_position + dir * 92.0, 900.0)
	var hits := {}
	var listen := func(foe, _d, source):
		if source == "blow":
			hits[foe] = int(hits.get(foe, 0)) + 1
	main.on_hit.connect(listen)
	_cast("back")
	var first_near := int(hits.get(near, 0))
	var first_far := int(hits.get(far, 0))
	await t._game_wait(0.7)
	main.on_hit.disconnect(listen)
	_check(first_near == 1 and first_far == 0, "Split on Quake: the first ring is small (near foe struck, far one not yet)")
	_check(int(hits.get(near, 0)) == 3 and int(hits.get(far, 0)) >= 1, "...then two wider rings follow (near struck %d times, far %d)" % [int(hits.get(near, 0)), int(hits.get(far, 0))])
	await _clear_foes()


## Gravity: foes dragged toward where a thrown fireball bursts, and toward
## the knot a barrier makes in front of you; a beast only nudged.
func _gravity() -> void:
	await _marked({"hand": "flame_contractor"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "gravity")
	var side: Vector2 = dir.orthogonal()
	var at: Vector2 = p.global_position + dir * 170.0
	var target = _foe(at, 900.0)
	var flank: Array = [_foe(at + side * 95.0, 900.0), _foe(at - side * 95.0, 900.0)]
	_cast("hand")
	var landed := false
	for i in 60:
		await t._frames(1)
		if target.hp < 900.0:
			landed = true
			break
	await t._game_wait(0.5)
	var d: Array = flank.map(func(e): return e.global_position.distance_to(target.global_position))
	_check(landed and d.all(func(x): return x < 60.0), "Gravity on a Fireball: where it bursts, the foes nearby are dragged into a knot (%s from it, were 95)" % [d.map(func(x): return int(x))])
	_check(flank.all(func(e): return e.stun > 0.0 or e.has_meta("facet_knot")), "...and held there a moment")
	await _clear_foes()
	# A barrier: the knot forms in front of you.
	await _marked({"brow": "warden"})
	main = t.main
	p = main.player
	main.facets.take("brow", "gravity")
	side = dir.orthogonal()
	var spot: Vector2 = p.global_position + dir * float(F.RULES["knot_off"])
	var pair: Array = [_foe(spot + side * 100.0), _foe(spot - side * 100.0)]
	_cast("brow")
	await t._game_wait(0.5)
	var d2: Array = pair.map(func(e): return e.global_position.distance_to(spot))
	_check(p.barrier_hp > 0.0 and d2.all(func(x): return x < 50.0), "Gravity on the Barrier: the shell rises and the foes beside you are knotted in front of you (%s, were 100)" % [d2.map(func(x): return int(x))])
	await _clear_foes()
	# A beast is only nudged.
	var beast = _foe(spot + side * 110.0, 5000.0, "gryphon")
	var b0: Vector2 = beast.global_position
	F.knot(main, spot, Color.WHITE)
	await t._game_wait(0.5)
	var moved: float = beast.global_position.distance_to(b0)
	_check(beast.is_boss() and moved > 1.0 and moved <= float(F.RULES["boss_nudge"]) + 0.5, "...a beast is only nudged (%.1f)" % moved)
	await _clear_foes()


## Echo of the Body: a roll casts the legs' gust by itself, free; it waits
## before it can again. A parry casts the brow's barrier at half strength.
func _echo() -> void:
	await _marked({"legs": "windwalker"})
	var main = t.main
	var p = main.player
	main.facets.take("legs", "echo")
	var e = _foe(p.global_position + dir * 70.0, 900.0)
	var b = p.bonds["legs"]
	b.essence = b.capacity()
	var ess: float = b.essence
	p.roll_cd = 0.0
	p.sta = p.sta_cap()
	p._try_roll(dir)
	_check(e.hp < 900.0 and e.airborne > 0.0 and is_equal_approx(b.essence, ess), "Echo on Gale Lift: a roll casts it by itself, free (hp %.0f, in the air %.2f)" % [e.hp, e.airborne])
	_check(p.facet_flash.has("legs") and float(main.facets.echo_cd.get("legs", 0.0)) > float(F.RULES["echo_wait"]) - 0.5, "...its mark flashes, and it waits")
	var hp1: float = e.hp
	e.airborne = 0.0
	await t._game_wait(0.6)
	p.roll_cd = 0.0
	p.roll_t = 0.0
	p.sta = p.sta_cap()
	p.global_position = e.global_position - dir * 70.0
	p._try_roll(dir)
	_check(is_equal_approx(e.hp, hp1), "...a second roll within its wait casts nothing")
	main.facets.tick(p, float(F.RULES["echo_wait"]))
	await t._game_wait(0.6)
	p.roll_cd = 0.0
	p.roll_t = 0.0
	p.sta = p.sta_cap()
	p.global_position = e.global_position - dir * 70.0
	p._try_roll(dir)
	_check(e.hp < hp1, "...once it has waited, the next roll casts again")
	await _clear_foes()
	# The brow: a parry raises the barrier at half strength.
	await _marked({"brow": "warden"})
	main = t.main
	p = main.player
	main.facets.take("brow", "echo")
	var src = _foe(p.global_position + dir * 40.0)
	p._on_parry(src, false)
	var full: float = float(B.BONDS["warden"]["spells"][0]["steps"][1]["shield"])
	_check(p.barrier_hp > 0.0 and absf(p.barrier_hp - full * 0.5) < full * 0.15, "Echo on the Barrier: a parry raises it by itself, half strength (%.1f of %.0f)" % [p.barrier_hp, full])
	await _clear_foes()


## The stair deals only what works on each mark's first spell, one of each
## type, and every card's words are whole (no number left unfilled).
func _deal_fits() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var bad: Array = []
	var mixed := true
	var unfilled: Array = []
	for id in B.BONDS:
		main.profile.bonds = {"hand": {"id": id, "xp": 0.0, "faint": false, "debt": 0.0}}
		main._give_bonds()
		var b = main.player.bonds.get("hand")
		if b == null:
			bad.append(id + " (no mark)")
			continue
		var ty := F.first_type(b)
		for i in 8:
			var cards: Array = main.facets.deal()
			var seen := {}
			for c in cards:
				var fid := String(String(c).split(":")[2])
				seen[F.type_of(fid)] = true
				if not F.works(fid, ty):
					bad.append("%s on %s" % [fid, ty])
			if seen.size() != 3:
				mixed = false
		for fid in F.FACETS:
			var said: String = main.facets.describe("hand", fid)
			if said.contains("{") or said.contains("%s") or said.contains("%d") or said == "":
				unfilled.append(fid)
	_check(bad.is_empty(), "the stair offers a facet only for a mark whose first spell it works on (%s)" % [bad.slice(0, 6)])
	_check(mixed, "...and deals a Shape, an Edge and a Trigger every time, for every mark")
	_check(unfilled.is_empty(), "...each facet's words have their numbers filled in (%s)" % [unfilled])
	_check(not F.works("chain", "barrier") and not F.works("leech", "veil") and not F.works("nova", "barrier") and not F.works("seeking", "quake") and F.works("seeking", "fireball") and F.works("frost", "barrier"),
		"Chain and Leech need a spell that strikes, Nova an aimed one, Seeking one that throws; an Edge touches round you on a spell on you")


## Gathered: the bolt waits as a sigil, then lands harder.
func _gathered() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	var one = _foe(p.global_position + dir * 150.0, 900.0)
	_cast("hand")
	var whole: float = 900.0 - one.hp
	one.queue_free()
	await t._frames(2)
	main.facets.take("hand", "gathered")
	var e = _foe(p.global_position + dir * 150.0, 900.0)
	_cast("hand")
	var at_once: float = 900.0 - e.hp
	await t._game_wait(float(F.RULES["gather_wait"]) + 0.25)
	var dealt: float = 900.0 - e.hp
	var want: float = whole * float(F.RULES["gather_power"])
	_check(at_once == 0.0 and dealt > 0.0, "Gathered on Call Lightning: nothing lands at once; it gathers, then lands (%.1f)" % dealt)
	_check(absf(dealt / want - 1.0) < 0.2, "...harder: about %d%% of a bolt (%.1f, a bolt %.1f)" % [int(float(F.RULES["gather_power"]) * 100.0), dealt, whole])
	await _clear_foes()


## Chain: the bolt leaps on to a second foe, and from it to a third.
func _chain() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	var side: Vector2 = dir.orthogonal()
	main.facets.take("hand", "chain")
	var a = _foe(p.global_position + dir * 150.0)
	var b = _foe(a.global_position + side * 100.0)
	var c = _foe(b.global_position + side * 100.0 + dir * 30.0)
	_cast("hand")
	await t._game_wait(0.2)
	var da: float = 300.0 - a.hp
	var db: float = 300.0 - b.hp
	var dc: float = 300.0 - c.hp
	_check(da > 0.0 and db > 0.0 and dc > 0.0, "Chain on Call Lightning: the bolt leaps on to a second foe and from it to a third (%.1f, %.1f, %.1f)" % [da, db, dc])
	_check(absf(db / da - float(F.RULES["chain_share"])) < 0.15, "...each leap a share of the blow (%.2f of it)" % (db / da))
	await _clear_foes()


## Nova: bolts on foes all round you.
func _nova() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "nova")
	var foes: Array = []
	for d in [dir, -dir, dir.orthogonal(), -dir.orthogonal()]:
		foes.append(_foe(p.global_position + d * 140.0))
	_cast("hand")
	var dealt: Array = foes.map(func(e): return 300.0 - e.hp)
	_check(dealt.all(func(x): return x > 0.0), "Nova on Call Lightning: bolts fall on foes all round you, behind you too (%s)" % [dealt])
	await _clear_foes()


## Lingering: where the bolt struck, a pool strikes on.
func _lingering() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "lingering")
	var e = _foe(p.global_position + dir * 150.0, 900.0)
	_cast("hand")
	var h1: float = e.hp
	await t._game_wait(1.3)
	_check(e.hp < h1 and h1 < 900.0, "Lingering on Call Lightning: a pool where it struck strikes on (%.1f after the bolt, %.1f now)" % [h1, e.hp])
	await t._game_wait(float(F.RULES["pool_time"]))
	var h2: float = e.hp
	await t._game_wait(0.7)
	_check(is_equal_approx(e.hp, h2), "...until it fades")
	await _clear_foes()


## Seeking: an arrow bends onto a foe off its line.
func _seeking() -> void:
	await _marked({"hand": "hunter"})
	var main = t.main
	var p = main.player
	var side: Vector2 = dir.orthogonal()
	var spot: Vector2 = p.global_position + dir * 230.0 + side * 75.0
	var miss = _foe(spot)
	_cast("hand")
	await t._game_wait(0.8)
	var plain: float = 300.0 - miss.hp
	miss.queue_free()
	await t._frames(2)
	main.facets.take("hand", "seeking")
	var e = _foe(spot)
	_cast("hand")
	await t._game_wait(0.8)
	_check(plain == 0.0 and e.hp < 300.0, "Seeking on Essence Shot: a shot that flies past a foe off its line (%.1f) bends onto it (%.1f)" % [plain, 300.0 - e.hp])
	await _clear_foes()


## Frost: a slime chilled, then frozen; a beast only chilled.
func _frost() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "frost")
	var e = _foe(p.global_position + dir * 150.0, 900.0)
	_cast("hand")
	await t._game_wait(0.15)
	_check(e.frost_t > 0.0 and e.frost_k < 1.0 and load("res://scripts/combat/reactions.gd").has(e, "slowed") and e.stun <= 0.0, "Frost: a struck foe is chilled (slower: %.2f on top of slowed)" % e.frost_k)
	_cast("hand")
	await t._game_wait(0.15)
	_check(e.stun > 0.0 and e.has_meta("facet_frozen"), "...struck again while chilled, it freezes solid (%.2f s)" % e.stun)
	await _clear_foes()
	var beast = _foe(p.global_position + dir * 150.0, 5000.0, "gryphon")
	_cast("hand")
	await t._game_wait(0.15)
	_cast("hand")
	await t._game_wait(0.15)
	_check(beast.frost_t > 0.0 and not beast.has_meta("facet_frozen"), "...a beast is only chilled, never frozen")
	await _clear_foes()


## Leech: what it deals heals you a share.
func _leech() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "leech")
	p.hp = p.max_health() * 0.5
	var hp0: float = p.hp
	var e = _foe(p.global_position + dir * 150.0, 900.0)
	_cast("hand")
	var dealt: float = 900.0 - e.hp
	await t._game_wait(0.15)
	var want: float = dealt * float(F.RULES["leech_share"]) * p.heal_mult()
	_check(p.hp > hp0 and absf((p.hp - hp0) - want) < 0.6, "Leech: %d%% of the bolt comes back as health (+%.1f of %.1f)" % [int(float(F.RULES["leech_share"]) * 100.0), p.hp - hp0, dealt])
	await _clear_foes()


## Bloom: a foe the cut kills bursts, hurting its neighbour.
func _bloom() -> void:
	await _marked({"hand": "surgeon"})
	var main = t.main
	var p = main.player
	var side: Vector2 = dir.orthogonal()
	main.facets.take("hand", "bloom")
	var a = _foe(p.global_position + dir * 70.0)
	a.hp = 3.0
	var b = _foe(a.global_position + side * 70.0 + dir * 20.0)
	_cast("hand")
	await t._game_wait(0.2)
	_check(not is_instance_valid(a) or a.dead, "(the cut kills the first foe)")
	_check(b.hp < 300.0, "Bloom on Sever: the fallen foe bursts like a flower, striking its neighbour (%.1f)" % (300.0 - b.hp))
	await _clear_foes()


## Brand: a weapon blow on a branded foe hits harder.
func _brand() -> void:
	await _marked({"hand": "surgeon"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "brand")
	var x = _foe(p.global_position + dir * 70.0, 900.0)
	_cast("hand")
	await t._game_wait(0.15)
	var y = _foe(p.global_position + dir.orthogonal() * 260.0, 900.0)
	var hx: float = x.hp
	p._strike(x, 10.0, Vector2.ZERO, 0.0, false)
	var on_brand: float = hx - x.hp
	var hy: float = y.hp
	p._strike(y, 10.0, Vector2.ZERO, 0.0, false)
	var plain: float = hy - y.hp
	_check(x.has_meta("facet_brand") and plain > 0.0 and absf(on_brand / plain - float(F.RULES["brand_mult"])) < 0.05, "Brand on Sever: your weapon's blow on the branded foe hits %.2f times as hard (%.1f against %.1f)" % [on_brand / maxf(plain, 0.01), on_brand, plain])
	await _clear_foes()


## Repulse: blown away; slammed against a wall; a beast only nudged.
func _repulse() -> void:
	await _marked({"hand": "surgeon"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "repulse")
	var e = _foe(p.global_position + dir * 70.0, 900.0)
	var d0: float = e.global_position.distance_to(p.global_position)
	_cast("hand")
	await t._game_wait(0.5)
	var d1: float = e.global_position.distance_to(p.global_position)
	_check(d1 - d0 > 60.0, "Repulse on Sever: the struck foe is blown away from you (%.0f to %.0f)" % [d0, d1])
	await _clear_foes()
	var beast = _foe(p.global_position + dir * 70.0, 5000.0, "gryphon")
	var b0: Vector2 = beast.global_position
	_cast("hand")
	await t._game_wait(0.4)
	_check(beast.global_position.distance_to(b0) <= float(F.RULES["boss_nudge"]) + 0.5, "...a beast is only nudged (%.1f)" % beast.global_position.distance_to(b0))
	await _clear_foes()
	# Against a wall: staggered, a blow more.
	var wall_dir := Vector2.ZERO
	var wall_at := Vector2.ZERO
	for d in [dir, -dir, dir.orthogonal(), -dir.orthogonal()]:
		for k in range(4, 60):
			var at: Vector2 = p.global_position + d * 10.0 * k
			if main.wall_at(at):
				wall_dir = d
				wall_at = at
				break
		if wall_dir != Vector2.ZERO:
			break
	if wall_dir == Vector2.ZERO:
		_check(false, "(a wall near the climber to slam a foe into)")
		return
	var w = _foe(wall_at - wall_dir * 50.0, 900.0)
	p.global_position = w.global_position - wall_dir * 80.0
	main.facets.edges.repulse(p, w, {"col": Color(0.9, 0.8, 1.0), "power": 1.0})
	await t._game_wait(0.45)
	_check(w.stun > 0.0 and w.hp < 900.0, "...one blown into a wall is slammed: staggered (%.2f s) and struck (%.1f)" % [w.stun, 900.0 - w.hp])
	await _clear_foes()


## Each Trigger's cast is free: the mark's essence untouched.
func _free(b, ess: float) -> bool:
	return is_equal_approx(b.essence, ess)


## Reaping: a foe dying near you casts it at another, free; then it waits.
func _reaping() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "reaping")
	var b = p.bonds["hand"]
	b.essence = b.capacity()
	var ess: float = b.essence
	var dying = _foe(p.global_position + dir * 60.0)
	var next = _foe(p.global_position + dir * 200.0, 900.0)
	dying.take_hit(9999.0, Vector2.ZERO, 0.0)
	await t._game_wait(0.2)
	_check(next.hp < 900.0 and _free(b, ess), "Reaping: a foe dying near you casts it by itself at the next, free (%.1f)" % (900.0 - next.hp))
	_check(float(main.facets.echo_cd.get("hand", 0.0)) > float(F.RULES["reap_wait"]) - 0.5, "...then it waits")
	var h1: float = next.hp
	_foe(p.global_position + dir * 60.0).take_hit(9999.0, Vector2.ZERO, 0.0)
	await t._game_wait(0.2)
	_check(is_equal_approx(next.hp, h1), "...a second fall within its wait casts nothing")
	await _clear_foes()


## Sentinel: after a rest, a foe stepping close sets it off at that foe.
func _sentinel() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "sentinel")
	var b = p.bonds["hand"]
	_cast("hand")
	b.essence = b.capacity()
	var ess: float = b.essence
	var e = _foe(p.global_position + dir * 60.0, 900.0)
	await t._game_wait(0.3)
	_check(is_equal_approx(e.hp, 900.0), "Sentinel: just after you cast it, a foe close by sets nothing off")
	main.facets.tick(p, float(F.RULES["sentinel_rest"]))
	await t._game_wait(0.2)
	_check(e.hp < 900.0 and _free(b, ess), "...rested, the foe close by sets it off at that foe, free (%.1f)" % (900.0 - e.hp))
	_check(float(main.facets.echo_cd.get("hand", 0.0)) > float(F.RULES["sentinel_wait"]) - 0.6, "...then it waits")
	await _clear_foes()


## Encore: every third cast, a free copy follows.
func _encore() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "encore")
	var b = p.bonds["hand"]
	var e = _foe(p.global_position + dir * 150.0, 3000.0)
	var hits := [0]
	var listen := func(foe, _d, source):
		if foe == e and source == "blow":
			hits[0] += 1
	main.on_hit.connect(listen)
	var purse: float = t._purse(main.profile)
	var renown = main.profile.renown.duplicate(true)
	for i in 3:
		_cast("hand")
		await t._game_wait(0.1)
	var ess: float = b.essence
	await t._game_wait(float(F.RULES["encore_delay"]) + 0.2)
	main.on_hit.disconnect(listen)
	_check(hits[0] == 4 and _free(b, ess), "Encore: the third cast is followed by a free copy (%d bolts for 3 casts)" % hits[0])
	_check(int(main.facets.trig.encore_n.get("hand", 0)) == 0, "...and its count starts again")
	_check(is_equal_approx(t._purse(main.profile), purse) and main.profile.renown == renown, "facets hand out no crystals or renown")
	await _clear_foes()


## Last Stand: a blow that leaves you low casts it at full strength, free.
func _last_stand() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "last_stand")
	var b = p.bonds["hand"]
	b.essence = b.capacity()
	var ess: float = b.essence
	var e = _foe(p.global_position + dir * 150.0, 900.0)
	p.iframes = 0.0
	p.hurt_t = 0.0
	p.hp = p.max_health() * 0.6
	p.receive_attack(p.max_health() * 0.1, e)
	await t._frames(2)
	_check(is_equal_approx(e.hp, 900.0), "Last Stand: a blow that leaves you above a third sets nothing off")
	p.iframes = 0.0
	p.hurt_t = 0.0
	p.hp = p.max_health() * 0.4
	p.receive_attack(p.max_health() * 0.2, e)
	await t._frames(2)
	_check(p.hp < p.max_health() * float(F.RULES["stand_at"]) and e.hp < 900.0 and _free(b, ess), "...one that leaves you under a third casts it at whoever struck you, free (%.1f)" % (900.0 - e.hp))
	_check(float(main.facets.echo_cd.get("hand", 0.0)) > float(F.RULES["stand_wait"]) - 1.0, "...then it waits")
	p.iframes = 999.0
	await _clear_foes()


## Heartbeat: in a fight it casts by itself as its beat comes; out of one it doesn't.
func _heartbeat() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "heartbeat")
	var b = p.bonds["hand"]
	b.essence = b.capacity()
	var ess: float = b.essence
	var e = _foe(p.global_position + dir * 150.0, 900.0)
	await t._game_wait(0.3)
	_check(float(main.facets.trig.beat.get("hand", 0.0)) <= 0.0, "Heartbeat: no foe aware of you, no beat")
	e.aware = true
	main.facets.trig.beat["hand"] = float(F.RULES["heart_every"]) - 0.1
	await t._game_wait(0.3)
	_check(e.hp < 900.0 and _free(b, ess), "...in a fight its beat comes and it casts by itself at the nearest foe, free (%.1f)" % (900.0 - e.hp))
	_check(float(main.facets.trig.beat.get("hand", 0.0)) < 1.0, "...and the next beat starts again")
	await _clear_foes()


## One facet a type on a mark: a new pick replaces the old, and its card says so.
func _one_per_type() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	F.FACETS["test_shape"] = {"type": "shape", "name": "Test Shape", "glyph": "TS", "says": "a test"}
	main.facets.take("hand", "split")
	var card: Dictionary = main.facets.card("fc:hand:test_shape")
	_check(String(card["note"]).contains("replaces Split"), "a card for a filled type says what it replaces (%s)" % card["note"])
	main.facets.take("hand", "test_shape")
	main.facets.take("hand", "gravity")
	var act: Dictionary = main.facets.active("hand")
	_check(act.get("shape", "") == "test_shape" and act.get("edge", "") == "gravity" and act.size() == 2, "one facet of each type on a mark: the new shape replaced Split (%s)" % [act])
	main.facets.temp = {}
	F.FACETS.erase("test_shape")


## Use: each facet on a mark notes what its casts spend; an Echo notes its
## own. At a step up the most-used becomes kept (and saved); a later step's
## most-used of the same type replaces it; a stair's pick covers a kept one
## for the climb only.
func _use_and_kept() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var prof = main.profile
	main.facets.take("hand", "split")
	_foe(main.player.global_position + dir * 150.0)
	var cost: float = main.player.bonds["hand"].cost()
	_cast("hand")
	var use: Dictionary = F.use_of(prof, "hand")
	_check(absf(float(use.get("split", 0.0)) - cost) < 0.01 and not use.has("gravity"), "a cast notes its essence for each facet on the mark (Split %.1f of %.1f)" % [float(use.get("split", 0.0)), cost])
	await _clear_foes()
	# A step up: the most used is kept, and saved.
	prof.bonds["hand"]["facet_use"] = {"split": 30.0, "gravity": 12.0}
	prof.bonds["hand"]["xp"] = float(P.STEP_XP[1]) - 1.0
	var lines: Array = MarkUse.deepen_mark(prof, "hand", 5.0)
	_check(F.kept(prof, "hand").get("shape", "") == "split" and F.use_of(prof, "hand").is_empty(), "a step up: the facet used most since the last step is kept (%s), and use starts again" % [F.kept(prof, "hand")])
	_check(lines.has(F.TEXT["kept"] % ["Stormcaller", "Split"]), "...the stair says so (%s)" % [lines])
	var path := TestRun.path("user://smoke_facets.cfg")
	var out = P.new()
	out.save_path = path
	out.saving = true
	out.bonds = prof.bonds
	out.save()
	var again = P.new()
	again.save_path = path
	again.load_save()
	_check(F.kept(again, "hand").get("shape", "") == "split", "...and it's saved on the record")
	main.facets.after_stair()
	_check(F.just_kept.is_empty(), "...the Entity's word on it comes with the stair")
	# Kept is always on; a pick of its type covers it for this climb only.
	main.facets.temp = {}
	_check(main.facets.has("hand", "split"), "a kept facet is always on")
	F.FACETS["test_shape"] = {"type": "shape", "name": "Test Shape", "glyph": "TS", "says": "a test"}
	_check(String(main.facets.card("fc:hand:test_shape")["note"]).contains("covers Split"), "a card of its type says it covers the kept one this climb")
	main.facets.take("hand", "test_shape")
	_check(main.facets.active("hand").get("shape", "") == "test_shape", "...taken, it covers the kept facet")
	main.facets.clear()
	_check(main.facets.active("hand").get("shape", "") == "split", "...and the climb over, the kept facet is back")
	# A later step with another shape used most: it replaces the kept one.
	prof.bonds["hand"]["facet_use"] = {"split": 10.0, "test_shape": 25.0}
	prof.bonds["hand"]["xp"] = float(P.STEP_XP[2]) - 1.0
	MarkUse.deepen_mark(prof, "hand", 5.0)
	_check(F.kept(prof, "hand").get("shape", "") == "test_shape", "a later step: the shape used most since replaces the kept one (%s)" % [F.kept(prof, "hand")])
	F.FACETS.erase("test_shape")
	prof.bonds["hand"]["facets"] = {}
	# An Echo notes its own use only.
	main.facets.temp = {}
	main.facets.take("hand", "split")
	main.facets.take("hand", "echo")
	prof.bonds["hand"]["facet_use"] = {}
	main.facets.body_move(main.player, "hand")
	use = F.use_of(prof, "hand")
	_check(float(use.get("echo", 0.0)) > 0.0 and not use.has("split"), "an Echo's free cast notes its use for the Echo alone (%s)" % [use])


## Cleared when a climb ends (the train opens) and when a new one starts.
func _cleared() -> void:
	await _marked({"hand": "stormcaller"})
	var main = t.main
	var p = main.player
	main.facets.take("hand", "gravity")
	p.iframes = 0.0
	p.hurt_t = 0.0
	p.receive_attack(99999.0, null)
	_check(p.dead, "(a fall)")
	main.ending.back_to_train()
	await t._frames(2)
	_check(main.facets.temp.is_empty() and main.facets.chips().is_empty(), "after a fall this climb's facets are gone")
	main.facets.take("hand", "gravity")
	main.choosing_tower = true
	main.choose_tower("kraken")
	await t._frames(1)
	_check(main.facets.temp.is_empty(), "a new climb starts with none of the last one's")
	if main.menu != null and main.menu.is_open():
		main.menu.close()
	main.on_train = false
	t.paused = false


## The HUD's chips (kept or this climb) and the climber screen's Marks tab.
func _shows() -> void:
	await _marked({"hand": "stormcaller", "brow": "warden"})
	var main = t.main
	main.profile.bonds["brow"]["facets"] = {"shape": "split"}
	main.profile.bonds["brow"]["facet_use"] = {"split": 14.0}
	main.facets.take("hand", "gravity")
	var chips: Array = main.facets.chips()
	_check(chips.size() == 2 and chips.any(func(c): return c["kept"] and c["id"] == "split") and chips.any(func(c): return not c["kept"] and c["id"] == "gravity"), "the HUD's chips: each mark's facets, kept or this climb")
	_check(Layout.ELEMENTS.has("hud.facets") and not Layout.ELEMENTS.has("hud.powers"), "...a place for them in Arrange mode")
	main.hud.queue_redraw()
	await t._frames(3)
	var tips: Array = main.hud.tips.filter(func(tp): return String(tp[1]).contains("Gravity") or String(tp[1]).contains("Split"))
	_check(tips.size() == 2, "...drawn under the feed, each with its words on hover (%d)" % tips.size())
	var menu = main.menu
	menu.climber_tab = "marks"
	menu.open("climber", true)
	await t._frames(3)
	var lines: Array = menu.find_children("*", "", true, false).filter(func(n): return n.has_meta("facet_part"))
	var text := " ".join(lines.map(func(l): return String(l.text)))
	_check(lines.size() == 2 and text.contains("used 14") and text.contains("would keep Split") and text.contains("this climb"), "the climber screen lists each mark's facets, their use, and what it would keep: %s" % text.left(160))
	menu.close()
	await t._frames(2)
