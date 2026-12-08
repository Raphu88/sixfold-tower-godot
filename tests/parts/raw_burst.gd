extends RefCounted
## The Raw Burst (raw_burst.gd, unbound_run.gd raw_cast): the very infancy
## of an Unbound's technique, the first raw shaping of essence without a mark.
##   1. every way of becoming Unbound gives it at once, on the button of the
##      biggest open Node; the marked never have it; it gives way when a Node
##      reaches level 3 (and comes back if every technique Node is sealed);
##   2. a newly Unbound climber casts it at once: keys, controller, touch;
##   3. it costs what it should (carried essence, then the Node's, else torn:
##      strain), has its cooldown, hits and shoves foes (never a guardian),
##      and what it spends counts as the Node's use;
##   4. at level 3 it blooms into the young technique on the same button;
##   5. the pace (tests/progression_model.gd UB_RAW): it never makes the Nodes
##      grow faster, and the bands hold;
##   6. the Entity's words (first time, "How does it work?", hover help),
##      the abilities page and the phone's card, no banned words.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const U := preload("res://scripts/growth/unbound.gd")
const RB := preload("res://scripts/growth/raw_burst.gd")
const Tech := preload("res://scripts/growth/technique.gd")
const Library := preload("res://scripts/growth/library.gd")
const Seal := preload("res://scripts/growth/mark_seal.gd")
const BANNED := ["attunement", "spire", "trial", "judgment", "mana"]

var t


func run(smoke) -> void:
	t = smoke
	print("the Raw Burst: a technique's infancy")
	_rules()
	_pace()
	_words()
	await _in_play()
	await _bloom_in_play()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _prof():
	var p = load("res://scripts/core/profile.gd").new()
	p.saving = false
	return p


# --- 1. who carries it ---------------------------------------------------------------------

func _rules() -> void:
	var p = _prof()
	_check(not RB.carried(p), "a marked (or unmarked) climber has no Raw Burst")
	U.become(p)
	_check(RB.carried(p) and RB.node_of(p) == "hand", "a new Unbound carries it at once, every Node asleep (on the first Node's button: %s)" % RB.node_of(p))
	U.set_nodes(p, {"legs": {"air": 40.0}, "hand": {"blade": 10.0}})
	_check(RB.node_of(p) == "legs" and RB.kind_of(p, "legs") == "air", "it sits on the biggest open Node's button, shaped from what leads it (%s, %s)" % [RB.node_of(p), RB.kind_of(p, "legs")])
	_check(RB.kind_of(p, "brow") == "fire", "a Node holding nothing shapes its own kind")
	U.set_nodes(p, {"legs": {"air": float(U.LEVELS[U.TECH_LEVEL - 1])}})
	U.sync_techs(p)
	_check(not RB.carried(p) and Tech.valid(U.tech_of(p, U.PARTS.find("legs"))), "at level %d a young technique arrives and the Raw Burst gives way to it" % U.TECH_LEVEL)
	U.seal(p, "legs")
	_check(RB.carried(p) and RB.node_of(p) != "legs", "sealed away, the last technique Node leaves only raw essence: the Raw Burst comes back")
	# The three ways of becoming Unbound.
	var refused = _prof()
	refused.add_bond("hand", "stormcaller", false)
	U.become(refused)  # (refusing at the Regard, or a barrier slipped with no mark: climb_shape.gd refuse_now)
	_check(RB.carried(refused), "refusing the mark: a Raw Burst at once")
	var sealed = _prof()
	sealed.add_bond("brow", "warden", true, 0.6)
	Seal.place(sealed, "brow")
	_check(bool(Seal.break_seal(sealed, true)["ok"]) and RB.carried(sealed), "a faint mark's seal broken: a Raw Burst at once")
	# Weaker than a young technique and than any mark's first spell.
	var young: float = float(Library.FORMS["strike"]["damage"]) * U.YOUNG_POWER
	_check(float(RB.RAW["damage"]) < young and float(RB.RAW["damage"]) < 12.0, "it hits softer (%s) than a young technique's strike (%s) and a mark's first spell (12+)" % [RB.RAW["damage"], young])
	# Its use is the Node's use.
	var q = _prof()
	U.become(q)
	U.set_nodes(q, {"hand": {"blade": 35.0}})
	U.note_use(q, "hand", 1.0, "raw")
	_check(is_equal_approx(U.used(q, "hand"), float(U.USE["raw"])), "what it spends counts as its Node's use (%s a essence)" % U.USE["raw"])


# --- 5. the pace -----------------------------------------------------------------------------

func _pace() -> void:
	var M = load("res://tests/progression_model.gd")
	var was: float = M.UB_RAW
	M.UB_RAW = 0.0
	var plain: int = int(M.run_unbound("typical", 45)["top"]["legs"])
	M.UB_RAW = was
	var typ: int = int(M.run_unbound("typical", 45)["top"]["legs"])
	var spam: int = int(M.run_unbound("typical", 45, "spam")["top"]["legs"])
	var fast: int = int(M.run_unbound("summits", 30)["top"]["legs"])
	_check(typ >= plain and spam >= plain - 1, "the Raw Burst never makes a Node grow faster: the main Node at level 12 after %d climbs (%d spamming, %d without it)" % [typ, spam, plain])
	_check(typ >= 19 and typ <= 26 and fast >= 6 and fast <= 10, "...and the bands hold (main Node %d, 19 to 26; summiting %d, 6 to 10)" % [typ, fast])  # (summiting 8 to 11 until 6 December: Nodes grow a little quicker, as marks do)


# --- 6. the words ----------------------------------------------------------------------------

func _words() -> void:
	var texts: Array = [str(RB.TEXT).to_lower()]
	var E = load("res://scripts/story/entity.gd")
	for id in ["raw_burst", "raw_bloom"]:
		var e: Dictionary = E.TIPS.get(id, {})
		_check(e.has("tip") and e.has("more") and String(e["tip"]).length() < 160 and String(e["group"]) == "unbound", "the Entity explains '%s' the first time (a short line and an Archive account)" % id)
		texts.append(str(e).to_lower())
	_check(String(E.TIPS["raw_burst"]["tip"]).begins_with("You draw raw") and (String(E.TIPS["raw_burst"]["more"]).contains("no mark") or String(E.TIPS["raw_burst"]["more"]).contains("without a mark")), "...it's the first raw shaping of essence, with no mark")
	var Talk = load("res://scripts/story/entity_talk.gd")
	_check(Talk.DIALOGUE.has("how_raw_burst") and "how_raw_burst" in Talk.DIALOGUE["how"]["choices"] and "how_raw_burst" in Talk.DIALOGUE["how_unbound"]["choices"], "'How does it work?' has 'What is the Raw Burst?'")
	var said: String = Talk.fill(String(Talk.DIALOGUE["how_raw_burst"]["lines"][0]), Talk.facts(null, {"fact": "rules"}))
	_check(not said.contains("{"), "...its blanks are filled: %s" % said.left(90))
	texts.append(said.to_lower())
	for w in BANNED:
		_check(not texts.any(func(s): return s.contains(w)), "no '%s' in the Raw Burst's words" % w)


# --- 2-3. in play ---------------------------------------------------------------------------

func _fresh_unbound() -> void:
	await t._fresh_main()
	var m = t.main
	var prof = m.profile
	prof.saving = false
	U.become(prof)
	prof.regarded = true
	m.first_climb = false
	m._give_bonds()
	for e in m.enemies():
		e.queue_free()
	await t._frames(2)


func _ready_again(b) -> void:
	b.essence = b.capacity()
	t.main.unbound.raw_fill = b.essence


func _in_play() -> void:
	print("the Raw Burst in play")
	Engine.set_meta("sixfold_tips", true)
	await _fresh_unbound()
	var m = t.main
	m.GuideScript.forget()
	m.GuideScript.queue.clear()
	m._give_bonds()
	var prof = m.profile
	var run = m.unbound
	var p = m.player
	var part := RB.node_of(prof)
	var b = p.bonds.get(part)
	_check(b != null and b is RB and not ("tech" in b), "a newly Unbound climber carries a Raw Burst at once, on the %s button" % part)
	var told: bool = m.GuideScript.queue.any(func(q): return q.get("id", "") == "raw_burst") or m.GuideScript.told("raw_burst")
	_check(told, "...and the Entity says what it is, the first time")
	Engine.remove_meta("sixfold_tips")
	m.GuideScript.queue.clear()
	if b == null or not (b is RB):
		return
	# Hover help and the phone's card.
	var lines: Array = b.tip_lines("Q", false)
	_check(lines.size() >= 4 and String(lines[4]).contains("Q") and String(lines[3]).contains("level %d" % U.TECH_LEVEL), "hovering its medallion says what it does, its cost, that it grows into a technique, and its key")
	var card: Array = load("res://scripts/ui/abilities.gd").card_lines(m, b)
	_check(card.size() == 4 and String(card[0]) == RB.TEXT["name"] and String(card[2]).contains("essence"), "holding its touch button shows its card (%s)" % str(card.slice(0, 3)))
	var ents: Array = load("res://scripts/ui/abilities.gd").entries(m)
	_check(ents.any(func(e): return e["kind"] == "raw" and e["part"] == part), "the Abilities page shows it on its button")
	# Keys.
	m.run_essence = {"blade": 5.0}
	var n0: int = run.raw_casts
	Input.action_press("cast_" + part)
	await t._frames(2)
	Input.action_release("cast_" + part)
	await t._wait(0.5)
	_check(run.raw_casts == n0 + 1, "its key casts it (%d)" % (run.raw_casts - n0))
	_check(absf(float(m.run_essence.get("blade", 0.0)) - (5.0 - float(RB.RAW["cost"]))) < 0.01, "...spending %s essence you carry" % RB.RAW["cost"])
	_check(b.cooling() and run.strain_of(part) > 0.0, "...then it gathers again, and its Node takes strain")
	# Cooling: a press does nothing.
	p.cast_t = 0.0
	_check(p._try_cast(part) and p.cast_t <= 0.0, "pressed again too soon, it says it's gathering and casts nothing")
	run._physics_process(float(RB.RAW["cd"]) + 0.1)
	_check(not b.cooling(), "after %s seconds it's ready again" % RB.RAW["cd"])
	# Controller: LB + the Node's face button (the hand's: X).
	if part == "hand":
		m.run_essence = {"blade": 5.0}
		_ready_again(b)
		n0 = run.raw_casts
		t._pad_button(JOY_BUTTON_LEFT_SHOULDER, true)
		t._pad_button(JOY_BUTTON_X, true)
		await t._frames(2)
		t._pad_button(JOY_BUTTON_X, false)
		t._pad_button(JOY_BUTTON_LEFT_SHOULDER, false)
		await t._wait(0.5)
		_check(run.raw_casts == n0 + 1, "LB + X casts it on a controller")
		m.pad._set_active(false)
		await t._frames(1)
	# Touch.
	_ready_again(b)
	m.run_essence = {"blade": 5.0}
	n0 = run.raw_casts
	m.touch._set_active(true)
	m.touch._layout()
	var btn := {}
	for bb in m.touch.buttons:
		if bb.get("id", "") == "cast_" + part:
			btn = bb
	_check(not btn.is_empty(), "it has a touch button")
	if not btn.is_empty():
		m.touch._touch_down(7, btn["c"])
		await t._frames(2)
		m.touch._touch_up(7)
		await t._wait(0.5)
		_check(run.raw_casts == n0 + 1, "a tap on its touch button casts it")
	m.touch._set_active(false)
	m.touch.release_all()
	await t._frames(1)
	# Torn from the body: nothing carried, the Node holds nothing.
	_ready_again(b)
	m.run_essence = {}
	run.cool_all()
	p.aim = Vector2.RIGHT
	run.raw_cast(b, p)
	var torn := float(RB.RAW["strain"]) + float(RB.RAW["torn"])
	_check(absf(run.strain_of(part) - torn) < 0.5, "with nothing to pay, it's torn out of you: +%d strain (%.0f)" % [int(torn), run.strain_of(part)])
	_check(U.used(prof, part) <= 0.0, "...and a torn cast counts no use")
	# Paid from the Node: what it holds, and its use.
	run.cool_all()
	U.set_nodes(prof, {part: {String(U.PART_KIND[part]): 35.0}})
	_ready_again(b)
	var held := U.own(prof, part)
	run.raw_cast(b, p)
	_check(absf(U.own(prof, part) - (held - float(RB.RAW["cost"]))) < 0.01 and absf(run.strain_of(part) - float(RB.RAW["strain"])) < 0.5, "with nothing carried, it draws on what its Node holds (strain +%d only)" % int(RB.RAW["strain"]))
	_check(absf(U.used(prof, part) - float(RB.RAW["cost"]) * float(U.USE["raw"])) < 0.01, "...and what it spends is the Node's use (%.1f)" % U.used(prof, part))
	# Hits and shoves.
	var foe = m.spawn_enemy("slime", p.global_position + Vector2.RIGHT * 50.0)
	foe.set_physics_process(false)
	var hp0: float = foe.hp
	_ready_again(b)
	m.run_essence = {"blade": 5.0}
	p.aim = Vector2.RIGHT
	run.raw_cast(b, p)
	_check(is_instance_valid(foe) and foe.hp < hp0 and foe.knock.x > 0.0, "it stings a foe in front of you and shoves it away (%.0f -> %.0f)" % [hp0, foe.hp if is_instance_valid(foe) else 0.0])
	if is_instance_valid(foe):
		foe.queue_free()
	var behind = m.spawn_enemy("slime", p.global_position + Vector2.LEFT * 50.0)
	behind.set_physics_process(false)
	var hb: float = behind.hp
	_ready_again(b)
	run.raw_cast(b, p)
	_check(is_instance_valid(behind) and is_equal_approx(behind.hp, hb), "...only where you aim")
	if is_instance_valid(behind):
		behind.queue_free()
	await t._frames(1)


# --- 4. the bloom ---------------------------------------------------------------------------

func _bloom_in_play() -> void:
	print("the Raw Burst blooms")
	Engine.set_meta("sixfold_tips", true)
	await _fresh_unbound()
	var m = t.main
	m.GuideScript.forget()
	m.GuideScript.queue.clear()
	var prof = m.profile
	var p = m.player
	var part := RB.node_of(prof)
	_check(p.bonds.get(part) is RB, "(the Raw Burst on the %s button)" % part)
	U.set_nodes(prof, {part: {String(U.PART_KIND[part]): float(U.LEVELS[U.TECH_LEVEL - 1])}})
	m._give_bonds()
	var b = p.bonds.get(part)
	_check(b != null and "tech" in b and not p.bonds.values().any(func(o): return o is RB), "at level %d the Node's young technique takes the same button, and the Raw Burst is gone (it bloomed)" % U.TECH_LEVEL)
	var told: bool = m.GuideScript.queue.any(func(q): return q.get("id", "") == "raw_bloom") or m.GuideScript.told("raw_bloom")
	_check(told and int(U.state(prof).get("raw", 0)) == 2, "...and the Entity says it has grown into it")
	Engine.remove_meta("sixfold_tips")
	m.GuideScript.forget()
	m.GuideScript.queue.clear()
