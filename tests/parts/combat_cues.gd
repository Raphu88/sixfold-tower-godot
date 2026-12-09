extends RefCounted
## Combat cues (combat.gd CUES, Settings -> Combat cues): a melee or ranged
## wind-up shows only its glint (no ground shape on Clear or Minimal); an
## area attack's patch grows from small to its full size by the strike;
## Full adds the old lanes, Minimal drops the gold glows; the setting is
## saved and explained; glints of foes on the climber come one after another
## (strike spacing, main.gd spaced_strike); a roll any way on the glint
## dodges. Run by smoke_test.gd (_part_tests).

const Combat := preload("res://scripts/combat/combat.gd")
const M := preload("res://scripts/ui/menu.gd")
const Help := preload("res://scripts/story/entity_help.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Talk := preload("res://scripts/story/entity_talk.gd")
const Enemy := preload("res://scripts/combat/enemy.gd")

var t
var keep := "clear"


func run(smoke) -> void:
	t = smoke
	print("combat cues: the glint, growing areas, gold glows, spacing")
	keep = String(M.settings["cues"])
	await _fresh()
	await _setting()
	await _what_draws()
	await _areas()
	await _spacing()
	await _roll()
	M.settings["cues"] = keep
	t.main.menu.apply_settings()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


func _fresh() -> void:
	await t._fresh_main()
	t.paused = false
	t.main.touch._set_active(false)
	t.main.pad._set_active(false)
	for e in t.main.enemies():
		e.queue_free()
	await t._frames(3)


func _level(l: String) -> void:
	M.settings["cues"] = l
	t.main.menu.apply_settings()


# --- the setting ----------------------------------------------------------------------

func _setting() -> void:
	var main = t.main
	_check(String(M.settings["cues"]) == "clear" or keep != "clear", "Clear is the default")
	_check(String(Combat.CUES["default"]) == "clear" and Array(Combat.CUES["order"]).size() == 3, "three levels: Full, Clear, Minimal")
	for l in ["full", "minimal", "clear"]:
		_level(l)
		_check(Combat.cue_level == l, "Settings -> Combat cues %s sets the level" % l)
	# Saved like the other settings.
	var path := "user://test_cues.cfg"
	_level("minimal")
	M.save_settings_to(path)
	M.settings["cues"] = "clear"
	M.load_settings_from(path)
	_check(String(M.settings["cues"]) == "minimal", "the level is saved and read back")
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("settings", "cues", "loud")
	cfg.save(path)
	M.load_settings_from(path)
	_check(String(M.settings["cues"]) == "clear", "...anything odd in the file falls back to Clear")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_level("clear")
	# Reachable and explained.
	main.menu.open("settings")
	await t._frames(2)
	var rows: Array = t._all_buttons(main.menu).filter(func(b): return b.get_meta("choice_key", "") == "cues")
	_check(rows.size() == 3, "the Combat cues setting shows Full, Clear and Minimal (%d)" % rows.size())
	var help := Help.HELP.has("setting:cues")
	for b in rows:
		help = help and Help.key_for(b) == "setting:cues" and b.focus_mode != Control.FOCUS_NONE
	_check(help, "the Entity explains its buttons, and a controller can reach them")
	main.menu.close()
	await t._frames(2)
	var tip: String = String(Entity.TIPS["glint"]["tip"]) + String(Entity.TIPS["glint"]["more"])
	_check("roll any way" in tip and "Combat cues" in tip, "the glint's tip says to roll any way on it, and names the setting")
	_check("roll any way" in String(Talk.DIALOGUE["how_dodge"]["lines"][0]), "...and so does the Entity's answer on dodging")


# --- what each level draws -------------------------------------------------------------

## How much its overlay draws now (points in its flat pen), after a redraw.
func _drawn(e) -> int:
	e.overlay.queue_redraw()
	await t._frames(2)
	return e._ov.pts.size()


func _what_draws() -> void:
	var main = t.main
	var p = main.player
	p.iframes = 999.0
	var at: Vector2 = p.global_position
	var k = main.spawn_enemy("knight", at + Vector2(60, 0))
	var a = main.spawn_enemy("archer", at + Vector2(-200, 0))
	var sl = main.spawn_enemy("slime", at + Vector2(0, 120))
	await t._frames(2)
	for e in [k, a, sl]:
		e.set_physics_process(false)
		e.aware = true
	var idle := {}
	var wind := {}
	for l in ["clear", "minimal", "full"]:
		_level(l)
		k.state = "chase"
		k.glint = 0.0
		a.state = "approach"
		a.aim_dir = Vector2.ZERO
		a.glint = 0.0
		idle[l] = [await _drawn(k), await _drawn(a)]
		k.lunge_dir = Vector2.LEFT
		k.state = "wind_slash"
		k.state_t = 0.5
		k.wind_len = 0.6
		a.aim_dir = Vector2.RIGHT
		a.state = "aim"
		a.state_t = 0.4
		a.wind_len = 0.5
		wind[l] = [await _drawn(k), await _drawn(a)]
	_check(wind["clear"][0] == idle["clear"][0] and wind["clear"][1] == idle["clear"][1], "on Clear a melee or ranged wind-up draws no ground shape (%s, %s)" % [wind["clear"], idle["clear"]])
	_check(wind["minimal"][0] == idle["minimal"][0] and wind["minimal"][1] == idle["minimal"][1], "...nor on Minimal")
	_check(wind["full"][0] > idle["full"][0] and wind["full"][1] > idle["full"][1], "Full adds the old red lane and aim line (%s, %s)" % [wind["full"], idle["full"]])
	# The glint shows at every level: the blow's only cue.
	for l in ["clear", "minimal"]:
		_level(l)
		k.glint = 0.2
		var with_glint: int = await _drawn(k)
		_check(with_glint > wind[l][0], "the glint shows on %s" % l)
	k.glint = 0.0
	# Stunned or open: a soft gold glow (and the stun's stars) on Clear and Full, not on Minimal.
	var glow := {}
	for l in ["clear", "minimal", "full"]:
		_level(l)
		sl.stun = 0.0
		sl.open_t = 0.0
		var plain: int = await _drawn(sl)
		sl.stun = 2.0
		var stunned: int = await _drawn(sl)
		sl.stun = 0.0
		sl.open_t = 0.8
		var open: int = await _drawn(sl)
		glow[l] = [stunned - plain, open - plain]
		sl.open_t = 0.0
	_check(glow["clear"][0] > 0 and glow["clear"][1] > 0, "on Clear a stunned or open foe glows gold (%s)" % [glow["clear"]])
	_check(glow["minimal"][0] == 0 and glow["minimal"][1] == 0, "...Minimal leaves only the glint and the areas (%s)" % [glow["minimal"]])
	# The glow is soft (a few blurred patches), not a ring of many segments.
	_check(glow["clear"][1] <= 12, "...the opening's glow is soft patches, not a ring (%d points)" % glow["clear"][1])
	_level("clear")
	for e in [k, a, sl]:
		if is_instance_valid(e):
			e.queue_free()
	await t._frames(2)


# --- areas grow ------------------------------------------------------------------------

## How far the patch reaches (its farthest point from `c`).
func _reach(pen, c: Vector2) -> float:
	var far := 0.0
	for q in pen.pts:
		far = maxf(far, (q - c).length())
	return far


func _areas() -> void:
	var main = t.main
	var p = main.player
	var sh = main.spawn_enemy("shellback", p.global_position + Vector2(0, 90))
	await t._frames(2)
	sh.set_physics_process(false)
	var r := 100.0
	var seen := []
	for l in ["minimal", "clear"]:
		_level(l)
		var row := []
		for kk in [0.0, 0.5, 1.0]:
			var pen = Enemy.Pen.new(false)
			sh._aoe(pen, Vector2.ZERO, r, kk)
			row.append(_reach(pen, Vector2.ZERO))
		seen.append(row)
	for row in seen:
		_check(row[0] < r * 0.45 and row[0] < row[1] and row[1] < row[2] and row[2] >= r * 0.9, "an area's patch starts small and grows to its full size by the strike (%s)" % [row])
	# The wind-up runs 0 .. 1 as the real slam winds up.
	_level("clear")
	sh._begin_wind("wind_slam", 0.9)
	var k0: float = sh._wind_k()
	sh.state_t = 0.01
	var k1: float = sh._wind_k()
	_check(k0 < 0.05 and k1 > 0.95, "...over the wind-up of the slam (%.2f, then %.2f)" % [k0, k1])
	sh.state_t = sh.wind_len * 0.9
	var small: int = await _drawn(sh)
	_check(small > 0, "the slam's patch draws on Clear")
	_level("minimal")
	_check(await _drawn(sh) > 0, "...and on Minimal")
	_level("clear")
	if is_instance_valid(sh):
		sh.queue_free()
	await t._frames(2)


# --- spacing ---------------------------------------------------------------------------

func _spacing() -> void:
	var main = t.main
	var p = main.player
	var at: Vector2 = p.global_position
	var gap := float(Combat.FOES["strike_gap"])
	_check(gap >= 0.25 and gap <= 0.4, "two blows on the climber land about 0.3 s apart (%.2f)" % gap)
	# A lone foe keeps its timing.
	var lone = main.spawn_enemy("knight", at + Vector2(60, 0))
	await t._frames(2)
	lone.set_physics_process(false)
	lone._begin_wind("wind_slash", 0.6)
	_check(absf(lone.strike_eta() - 0.6) < 0.001, "a lone foe's wind-up keeps its length")
	# Three at once: their blows (and so their glints) one after another.
	var foes := [lone]
	for off in [Vector2(-60, 0), Vector2(0, 60)]:
		var e = main.spawn_enemy("knight", at + off)
		foes.append(e)
	await t._frames(2)
	for e in foes:
		e.set_physics_process(false)
	for e in foes.slice(1):
		e._begin_wind("wind_slash", 0.6)
	var etas: Array = foes.map(func(e): return float(e.strike_eta()))
	etas.sort()
	var ok := true
	for i in range(1, etas.size()):
		ok = ok and etas[i] - etas[i - 1] >= gap - 0.001
	_check(ok, "three foes on the climber glint one after another, %.1f s apart (%s)" % [gap, etas])
	_check(etas[0] >= 0.6 - 0.001, "...never sooner than their own wind-up (fights don't get easier)")
	# A foe far from the climber isn't held back.
	var far = main.spawn_enemy("knight", at + Vector2(600, 0))
	await t._frames(2)
	far.set_physics_process(false)
	far._begin_wind("wind_slash", 0.6)
	_check(absf(far.strike_eta() - 0.6) < 0.001, "...a foe far off keeps its own timing")
	# At most two still take turns attacking.
	_check(int(main.turns.MAX_ATTACKERS) == 2, "at most two foes take turns on the climber")
	for e in foes + [far]:
		if is_instance_valid(e):
			e.queue_free()
	await t._frames(2)


# --- a roll any way dodges --------------------------------------------------------------

func _roll() -> void:
	var main = t.main
	var p = main.player
	var k = main.spawn_enemy("knight", p.global_position + Vector2(-50, 0))
	await t._frames(2)
	k.set_physics_process(false)
	_check(main.turns.glint_cover() == 0.0, "with no blow glinting, a roll keeps its own i-frames (no longer cover)")
	var res := {}
	for dir in [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		if not is_instance_valid(k):
			break
		await t._settle()
		p.hp = p.MAX_HP
		p.hurt_t = 0.0
		p.iframes = 0.0
		p.parry_t = 0.0
		p.parry_cd = 0.0
		p.roll_cd = 0.0
		p.roll_t = 0.0
		p.attack_cd = 0.0
		p.sta = p.max_sta
		p.knock = Vector2.ZERO
		p.velocity = Vector2.ZERO
		k.stun = 0.0
		k.flinch = 0.0
		main.turns.attackers.clear()
		p.global_position = k.global_position + Vector2(50, 0)
		k.lunge_dir = Vector2.RIGHT
		k.face = Vector2.RIGHT
		k.aware = true
		k._begin_wind("wind_slash", 0.6)
		k.set_physics_process(true)
		var give_up := Time.get_ticks_msec() + 2000
		while Time.get_ticks_msec() < give_up and not k.glinted:
			await t.physics_frame
		var glinted: bool = k.glinted
		if dir != Vector2.ZERO:
			p._try_roll(dir)
		var until := Time.get_ticks_msec() + 1200
		while Time.get_ticks_msec() < until and k.state == "wind_slash":
			await t.physics_frame
		await t._ticks(2)
		k.set_physics_process(false)
		res[str(dir)] = [glinted, p.hp < p.MAX_HP]
		k.state = "chase"
		k.glinted = false
		k.glint = 0.0
	_check(res.get(str(Vector2.ZERO), [false, false])[1], "standing still, the knight's slash lands (%s)" % [res.get(str(Vector2.ZERO))])
	var all_dodged := true
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var r: Array = res.get(str(dir), [false, true])
		all_dodged = all_dodged and r[0] and not r[1]
	_check(all_dodged, "a roll any way on the glint dodges it, even toward the knight (%s)" % [res])
	p.iframes = 999.0
	if is_instance_valid(k):
		k.queue_free()
	await t._frames(2)
