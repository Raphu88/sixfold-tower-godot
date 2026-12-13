extends RefCounted
## Stair powers (climb_powers.gd): a stair climbed offers three different
## powers on the card screen (stage "power") and the floor waits for the
## pick; the number keys, the arrows and Enter take one; on a camp floor the
## pick comes first, then the camp's cards; not at a summit, in the arena or
## practice room, or in a pocket. Taking one works at once: Keen Edge's
## melee damage, Light Feet's roll stamina, Iron Skin's damage taken and
## Toughness's max health are measured. A power stacks to III and is never
## offered a fourth time; Second Wind heals at the next stair. They're
## cleared after a fall (the train opens) and when a new climb starts. The
## Entity explains it (a tip and a How does it work? topic) and the Data
## editor holds its tables. Run by smoke_test.gd (_part_tests); `t` is the
## smoke test.

const CP := preload("res://scripts/climb/climb_powers.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Reg := preload("res://scripts/core/data_registry.gd")
const Items := preload("res://scripts/items/items.gd")

var t


func run(smoke) -> void:
	t = smoke
	print("stair powers: a pick at every stair, for this climb only")
	_data()
	await _pick_at_stair()
	await _through_fade()
	await _effects()
	await _stacking()
	await _not_offered()
	await _camp_floor()
	await _cleared()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## A fresh climb past the first floor, the pick switched on (tests keep it off).
func _climb():
	await t._fresh_main()
	t.paused = false
	var main = t.main
	main.touch._set_active(false)
	main.pad._set_active(false)
	main.climb_powers.in_tests = true
	main.player.iframes = 9999.0
	return main


func _press(action: String) -> void:
	Input.action_press(action)
	await t._frames(2)
	Input.action_release(action)
	await t._frames(1)


## Eighteen powers, three a family; their words and numbers in the Data editor.
func _data() -> void:
	var fams := {}
	for id in CP.POWERS:
		var pw: Dictionary = CP.POWERS[id]
		fams[pw["family"]] = int(fams.get(pw["family"], 0)) + 1
	_check(CP.POWERS.size() == 18 and fams.size() == 6 and fams.values().all(func(n): return n == 3), "eighteen powers, three in each of six families (%s)" % [fams])
	_check(CP.POWERS.keys().all(func(id): return CP.desc(id, 1) != "" and not CP.desc(id, 1).contains("%d")), "each says what it does, its number filled in")
	_check(CP.desc("keen_edge", 2).contains("40") and CP.desc("toughness", 3).contains("60"), "...and the number grows with its stacks (%s / %s)" % [CP.desc("keen_edge", 2), CP.desc("toughness", 3)])
	var ids: Array = Reg.SECTIONS.map(func(s): return String(s["id"]))
	_check(ids.has("climb_powers_words") and ids.has("climb_powers_numbers") and ids.has("climb_powers_colours"), "the Data editor holds its words, numbers and colours")
	_check(Reg.field("climb_powers/POWERS/keen_edge/fx/strike").get("kind", "") == "number" and Reg.field("climb_powers/POWERS/keen_edge/name").get("kind", "") == "text", "...a power's effect and name among them")
	_check(Entity.TIPS.has("powers") and Talk.DIALOGUE.has("how_powers") and Talk.DIALOGUE["how"]["choices"].has("how_powers"), "the Entity explains it: a first-time tip and a How does it work? topic")
	var said := Talk.fill(String(Talk.DIALOGUE["how_powers"]["lines"][0]), Talk.facts(null, Talk.DIALOGUE["how_powers"]))
	_check(said.contains("18") and said.contains("20%") and not said.contains("{"), "...its numbers from the table: %s" % said.left(90))
	var words := JSON.stringify(CP.TEXT) + JSON.stringify(CP.POWERS) + str(Entity.TIPS["powers"]) + JSON.stringify(Talk.DIALOGUE["how_powers"])
	_check(not ["attunement", "spire", "trial", "judgment", "mana", "essence", "crystal", "renown"].any(func(w): return RegEx.create_from_string("\\b" + w + "\\b").search(words.to_lower()) != null),
		"its words never name the banned terms, and no power hands out essence, crystals or renown")


## A stair: the pick shows three different powers and the floor waits; the
## number keys take one, then the arrows and Enter; the next floor follows.
func _pick_at_stair() -> void:
	var main = await _climb()
	main.floor_num = 1
	main.stairs.arrive()
	await t._frames(1)
	var ch: Array = main.camp.get("choices", [])
	_check(main.camp_choosing and main.camp.get("stage", "") == "power", "a stair climbed: the stair offers a power (the card screen)")
	_check(ch.size() == 3 and ch[0] != ch[1] and ch[1] != ch[2] and ch[0] != ch[2] and ch.all(func(c): return String(c).begins_with("pw:")), "...three different powers (%s)" % [ch])
	_check(main.floor_num == 1, "...and the next floor waits for the pick")
	var card: Dictionary = main.cards.camp_card(0)
	_check(String(card.get("name", "")) != "" and String(card.get("desc", "")) != "" and card.has("glyph"), "a card shows its name, what it does and its sign")
	var want := String(ch[1]).substr(3)
	await _press("weapon_2")
	_check(not main.camp_choosing and main.climb_powers.stacks(want) == 1, "the 2 key takes the second card (%s)" % want)
	_check(main.floor_num == 2 and not main.in_camp, "...and the stair goes on to the next floor")
	_check(not main.player.power_fx.is_empty(), "...the power on the climber at once")
	main.stairs.arrive()
	await t._frames(1)
	_check(main.camp_choosing and main.camp.get("stage", "") == "power", "the next stair offers another")
	ch = main.camp["choices"]
	main.card_focus = 0
	await _press("ui_right")
	_check(main.card_focus == 1, "the arrows move along the cards")
	want = String(ch[1]).substr(3)
	var had: int = main.climb_powers.stacks(want)
	await _press("ui_accept")
	_check(not main.camp_choosing and main.climb_powers.stacks(want) == had + 1 and main.floor_num == 3, "...and Enter takes the one highlighted")
	# A tap takes a card too (hud.gd camp_card_at, as every card screen).
	main.stairs.arrive()
	await t._frames(2)
	var r: Rect2 = main.hud.camp_card_rect(2, main.hud.get_viewport_rect().size)
	_check(main.hud.camp_card_at(r.get_center()) == 2, "a tap on a card finds it (touch)")
	main.cards.choose_camp(2)
	_check(main.climb_powers.picks == 3 and main.camp.get("stage", "") != "power", "...and takes it (floor 3: the camp's cards follow)")


## Walking onto the stair as in play (stairs.gd climb): the screen fades to
## black and stays dark while the cards show; once one is taken the next
## floor fades in and play goes on.
func _through_fade() -> void:
	var main = await _climb()
	main.floor_num = 1
	main.stairs.climb()
	await t._game_wait(1.4)
	_check(main.camp_choosing and main.camp.get("stage", "") == "power" and main.climbing and main.fade >= 0.99, "on the stair the screen stays dark behind the cards (fade %.2f)" % main.fade)
	_check(main.floor_num == 1, "...the next floor not yet laid")
	main.cards.choose_camp(0)
	await t._game_wait(1.2)
	_check(main.floor_num == 2 and not main.climbing and main.fade <= 0.01 and main.player.is_physics_processing(), "a card taken: the next floor fades in and play goes on (fade %.2f)" % main.fade)


## What a power does, measured: Keen Edge's melee damage, Light Feet's
## roll, Iron Skin's damage taken, Toughness's max health; Second Wind at
## the next stair.
func _effects() -> void:
	var main = await _climb()
	var p = main.player
	var e = main.spawn_enemy("slime", p.global_position + Vector2(30, 0))
	e.set_physics_process(false)
	var g: float = p.gfx("strike")  # (what the climber's gear already adds)
	var d0 := _swing(p, e)
	main.climb_powers.take("keen_edge")
	var d1 := _swing(p, e)
	_check(d0 > 0.0 and absf(d1 / d0 - (1.2 + g) / (1.0 + g)) < 0.02, "Keen Edge: a melee strike hits 20%% harder (%.1f, then %.1f)" % [d0, d1])
	g = p.gfx("roll_cost")
	var c0 := _roll(p)
	main.climb_powers.take("light_feet")
	var c1 := _roll(p)
	_check(c0 > 0.0 and absf(c1 / c0 - (0.75 - g) / (1.0 - g)) < 0.02, "Light Feet: a roll costs 25%% less stamina (%.1f, then %.1f)" % [c0, c1])
	var h0 := _hurt(p)
	main.climb_powers.take("iron_skin")
	var h1 := _hurt(p)
	_check(h0 > 0.0 and absf(h1 / h0 - 0.9) < 0.02, "Iron Skin: a blow takes 10%% less (%.1f, then %.1f)" % [h0, h1])
	p.hp = p.max_health()
	var m0: float = p.max_health()
	var hp0: float = p.hp
	main.climb_powers.take("toughness")
	_check(is_equal_approx(p.max_health(), m0 + 20.0) and is_equal_approx(p.hp, hp0 + 20.0), "Toughness: +20 max health, and healed by as much (%d -> %d)" % [m0, p.max_health()])
	main.climb_powers.take("second_wind")
	p.hp = 1.0
	var lines: Array = main.climb_powers.on_stair()
	_check(p.hp > p.max_health() * 0.19 and lines.size() == 1, "Second Wind: the stair gives a fifth of max health back (%s)" % [lines])
	p.parry_cd = 0.0
	p.attack_cd = 0.0
	p._try_parry()
	var w0: float = p.parry_window
	main.climb_powers.take("wide_guard")
	p.parry_cd = 0.0
	p.attack_cd = 0.0
	p._try_parry()
	_check(p.parry_window > w0 * 1.15, "Wide Guard: the parry stays up longer (%.3f, then %.3f)" % [w0, p.parry_window])
	p.parry_t = 0.0
	e.queue_free()


## One melee swing's damage on `e` (the first of a combo, no backstab).
func _swing(p, e) -> float:
	e.hp = 1000.0
	e.max_hp = 1000.0
	e.stun = 0.0
	e.face = Vector2.LEFT
	p.aim = Vector2.RIGHT
	p.combo = 0
	p.combo_t = 0.0
	p.attack_cd = 0.0
	p.sta = p.sta_cap()
	p._melee()
	return 1000.0 - e.hp


## One roll's stamina.
func _roll(p) -> float:
	p.roll_cd = 0.0
	p.attack_cd = 0.0
	p.fatigue = 0.0
	p.sta = p.sta_cap()
	var before: float = p.sta
	p._try_roll(Vector2.RIGHT)
	return before - p.sta


## One blow of 30 taken.
func _hurt(p) -> float:
	p.hp = p.max_health()
	p.iframes = 0.0
	p.hurt_t = 0.0
	p.parry_t = 0.0
	var before: float = p.hp
	p.receive_attack(30.0, null)
	p.iframes = 9999.0
	return before - p.hp


## A power stacks to III and is never offered a fourth time.
func _stacking() -> void:
	var main = await _climb()
	var cp = main.climb_powers
	for i in 3:
		cp.take("keen_edge")
	_check(cp.stacks("keen_edge") == 3 and is_equal_approx(main.player.gfx("strike"), 0.6), "three times taken: Keen Edge III, its effect added up (+60%)")
	_check(cp.take("keen_edge") == "" and cp.stacks("keen_edge") == 3, "...never a fourth")
	var seen := false
	for i in 60:
		seen = seen or cp.deal().has("pw:keen_edge")
	_check(not seen, "...and never offered again")
	cp.take("riposte")
	var card: Dictionary = cp.card("pw:riposte")
	_check(String(card["name"]).ends_with("II") and String(card["note"]).contains("I"), "a card for one already held shows the next stack (%s)" % card["name"])
	_check(not cp.deal().has("pw:spellcraft") or not main.player.bonds.is_empty(), "a mark's power isn't offered to a climber with no mark")
	var held: Array = cp.chips()
	_check(held.size() == 2 and held[0]["n"] == 3 and String(held[0]["name"]).ends_with("III"), "the HUD's chips: each held, with its stack")


## Not at a summit, in the arena or practice room, or in a pocket.
func _not_offered() -> void:
	var main = await _climb()
	var cp = main.climb_powers
	_check(cp.due(), "(in a tower's climb the pick is due)")
	main.portals.pocket = {"id": "test"}
	_check(not cp.due(), "not in a pocket")
	main.portals.pocket = {}
	var keep: Dictionary = main.painter_try
	main.painter_try = {"room": {}}
	_check(not cp.due(), "not in the painter's Try it")
	main.painter_try = keep
	if main.arena != null:
		var was: bool = main.arena.on
		main.arena.on = true
		_check(not cp.due(), "not in the arena (the training's floors too)")
		main.arena.on = was
	main.climb_powers.in_tests = false
	_check(not cp.due(), "tests keep it off unless they turn it on")
	main.climb_powers.in_tests = true
	main.first_climb = false
	main.floor_num = int(main.tower_data().get("summit", 12))
	main.stairs.arrive()
	await t._frames(1)
	_check(main.camp.get("stage", "") != "power", "not at a summit: the climb ends there")
	main.victory = {}
	main.camp_choosing = false


## A camp floor: the power first, then the camp's own cards.
func _camp_floor() -> void:
	var main = await _climb()
	main.floor_num = int(Items.CAMP_AFTER[0])
	main.camps_done = []
	main.stairs.arrive()
	await t._frames(1)
	_check(main.camp_choosing and main.camp.get("stage", "") == "power", "a camp's stair: the power's pick first")
	main.cards.choose_camp(0)
	_check(main.camp_choosing and main.camp.get("stage", "") == "item" and main.in_camp, "...then the camp's own cards")
	main.cards.choose_camp(0)
	main.stairs.arrive()
	await t._frames(1)
	_check(main.camp.get("stage", "") != "power" and not main.in_camp and main.floor_num == int(Items.CAMP_AFTER[0]) + 1, "leaving the camp offers no second pick")


## Cleared after a fall (the train opens) and when a new climb starts.
func _cleared() -> void:
	var main = await _climb()
	var p = main.player
	main.first_climb = false
	var m0: float = p.max_hp
	main.climb_powers.take("toughness")
	main.climb_powers.take("keen_edge")
	p.iframes = 0.0
	p.hurt_t = 0.0
	p.receive_attack(99999.0, null)
	_check(p.dead, "(a fall)")
	main.ending.back_to_train()
	await t._frames(2)
	_check(main.climb_powers.held.is_empty() and main.player.power_fx.is_empty() and is_equal_approx(main.player.max_hp, m0), "after a fall the powers are gone, max health back as it was")
	main.climb_powers.take("keen_edge")
	main.choosing_tower = true
	main.choose_tower("kraken")
	await t._frames(1)
	_check(main.climb_powers.held.is_empty() and main.player.power_fx.is_empty(), "a new climb starts with none")
	if main.menu != null and main.menu.is_open():
		main.menu.close()
	main.on_train = false
	t.paused = false
