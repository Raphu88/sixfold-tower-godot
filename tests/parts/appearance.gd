extends RefCounted
## More character customisation (appearance.gd, appearance_page.gd): every
## option changes the drawing everywhere the climber is drawn (the tower in
## every pose and direction, the mirror image, the front figure that the
## book, the body map, the climber picker and the preview share), Randomise
## covers them, old saves load with defaults, and the page's tabs work by
## keys, controller and touch and fit 800x400 at every Interface size.
## Run by smoke_test.gd (_part_tests); `t` is the smoke test.

const TestRun := preload("res://scripts/core/test_run.gd")
const A := preload("res://scripts/draw/appearance.gd")
const Mirror := preload("res://scripts/combat/mirror.gd")
const M := preload("res://scripts/ui/menu.gd")
const Pronouns := preload("res://scripts/story/pronouns.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")

var t


func run(smoke) -> void:
	t = smoke
	await _every_option_draws()
	_neck_joined()
	_randomise_covers()
	_old_saves()
	await _page_by_hand()
	await _page_fits()


func _check(cond: bool, what: String) -> void:
	t._check(cond, what)


## A look dressed as player.gd dresses it (no gear worn).
func _dressed(p, app: Dictionary) -> Dictionary:
	var lk: Dictionary = A.look(app)
	p._piece_look(lk, true)
	p._armor_look(lk)
	p._piece_look(lk, false)
	return lk


## What a batch drew, as one comparable value.
func _sig(b) -> Array:
	return [b.pts, b.cols]


## The tower: standing mid-stride, facing four ways.
func _tower(p, lk: Dictionary) -> Array:
	var out: Array = []
	p._walk_amp = 1.0
	p._walk_phase = PI * 0.5
	p._cloak_drift = Vector2.ZERO
	p.hurt_t = 0.0
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		p._f = Vector2.from_angle(a)
		p._sd = p._f.orthogonal()
		var b = Draw.Batch.new()
		p._draw_standing(b, lk, 1.0)
		out.append(_sig(b))
	return out


func _rolling(p, lk: Dictionary) -> Array:
	p.roll_t = 0.1
	var b = Draw.Batch.new()
	p._draw_rolling(b, lk)
	p.roll_t = 0.0
	return _sig(b)


func _fallen(p, lk: Dictionary) -> Array:
	p._f = Vector2.RIGHT
	p._sd = Vector2.DOWN
	var b = Draw.Batch.new()
	p._draw_fallen(b, lk)
	return _sig(b)


func _mirror(lk: Dictionary) -> Array:
	var out: Array = []
	for a in [0.0, PI]:
		var f := Vector2.from_angle(a)
		var b = Draw.Batch.new()
		Mirror.draw_climber(b, lk, {"f": f, "sd": -f.orthogonal(), "s": 1.0, "t": 1.0, "weapon": "sword", "w": {}, "armor": ""})
		out.append(_sig(b))
	return out


func _front(lk: Dictionary) -> Array:
	var b = Draw.Batch.new()
	load("res://scripts/ui/body_view.gd")._figure(b, lk)  # (the climber screen, the book, the body map, the picker and the preview)
	return _sig(b)


func _every_option_draws() -> void:
	print("appearance: every option shows everywhere the climber is drawn")
	await t._fresh_main()
	var p = t.main.player
	var missing: Array = []
	# What shows while rolling (the cloak and the top of the head) and fallen
	# (the cloak, the legs and boots, the chest, the top of the head).
	var rolls := ["cloak", "cloak_style", "trim", "pattern", "build"]
	var falls := ["cloak", "cloak_style", "trim", "pattern", "trousers", "boots", "build", "tunic"]
	for hood in ["up", "down"]:
		var base := A.DEFAULTS.duplicate()
		base["hood"] = hood
		var lk0 := _dressed(p, base)
		var tower0 := _tower(p, lk0)
		var mirror0 := _mirror(lk0)
		var front0 := _front(A.look(base))
		var roll0 := _rolling(p, lk0)
		var fall0 := _fallen(p, lk0)
		if hood == "up":
			_check(_tower(p, lk0) == tower0 and _mirror(lk0) == mirror0 and _front(A.look(base)) == front0 and _rolling(p, lk0) == roll0, "the climber's drawing is repeatable (so a change is the option's)")
		for key in A.OPTIONS:
			if key == "hood":
				continue
			for opt in A.OPTIONS[key]:
				var id: String = opt[0]
				if id == base[key]:
					continue
				var app := base.duplicate()
				app[key] = id
				# (a beard's colour shows on a beard: compared with the same beard as the hair)
				var t0: Array = tower0
				var m0: Array = mirror0
				var f0: Array = front0
				if key == "beard_color":
					var bb := base.duplicate()
					bb["beard"] = "full"
					app["beard"] = "full"
					t0 = _tower(p, _dressed(p, bb))
					m0 = _mirror(_dressed(p, bb))
					f0 = _front(A.look(bb))
				var lk := _dressed(p, app)
				var tw := _tower(p, lk)
				var same_dir := 0
				for i in tw.size():
					if tw[i] == t0[i]:
						same_dir += 1
				if same_dir > 0:
					missing.append("tower %s=%s hood %s (same in %d of 4 directions)" % [key, id, hood, same_dir])
				if _mirror(lk) == m0:
					missing.append("mirror %s=%s hood %s" % [key, id, hood])
				if _front(A.look(app)) == f0:
					missing.append("front %s=%s hood %s" % [key, id, hood])
				if key in rolls and _rolling(p, lk) == roll0:
					missing.append("rolling %s=%s" % [key, id])
				if key in falls and _fallen(p, lk) == fall0:
					missing.append("fallen %s=%s" % [key, id])
		# With the hood down the hair is on top while rolling and fallen.
		if hood == "down":
			for opt in A.OPTIONS["hair_color"]:
				if opt[0] == base["hair_color"]:
					continue
				var app2 := base.duplicate()
				app2["hair_color"] = opt[0]
				var lk2 := _dressed(p, app2)
				if _rolling(p, lk2) == roll0 or _fallen(p, lk2) == fall0:
					missing.append("rolling/fallen hair colour %s" % opt[0])
	_check(missing.is_empty(), "every option changes the climber in the tower (4 directions, hood up and down), the mirror image and the front figure, and the cloak, legs and build when rolling or fallen (%d missing): %s" % [missing.size(), missing.slice(0, 8)])
	# With a helm, a cap or armour on, the new options still draw (and a helm hides the face).
	var app3 := A.DEFAULTS.duplicate()
	app3.merge({"beard": "full", "accessory": "scarf", "cloak_style": "tattered", "trim": "gold", "pattern": "striped", "build": "broad"}, true)
	var lk3 := _dressed(p, app3)
	var ok := true
	for head in ["helm", "cap", "coif"]:
		var lh := lk3.duplicate()
		lh["head"] = head
		lh["cap"] = Color(0.4, 0.3, 0.2)
		var b = Draw.Batch.new()
		p._f = Vector2.RIGHT
		p._sd = Vector2.DOWN
		p._draw_standing(b, lh, 1.0)
		ok = ok and b.pts.size() > 100
	_check(ok, "the new options draw under a helm, a cap and a mail coif")
	# The places that draw the front figure all draw it through BodyView._figure.
	var uses := 0
	for f in ["res://scripts/ui/tree_view.gd", "res://scripts/ui/body_view.gd", "res://scripts/ui/climbers_page.gd"]:
		var src := FileAccess.get_file_as_string(f)
		if "_figure(" in src or "figure_into" in src:
			uses += 1
	_check(uses == 3, "the book, its body map and the climber picker draw the same figure")
	# The mirror image copies the climber's look.
	p.set_appearance(app3)
	var lk4: Dictionary = Mirror.climber_look(p)
	_check(lk4["cloak_style"] == "tattered" and lk4["beard"] == "full" and lk4["trim_on"] and lk4["build"] == "broad", "the mirror image wears the climber's whole look")
	p.set_appearance(t.main.profile.appearance)


## The front figure's head joins its body: with every clothes and every
## cloak (No cloak too), the hood up, down or pulled low, every build and
## body, something solid is drawn all the way from the chin down the neck to
## the shoulders (no gap where the background shows through).
func _neck_joined() -> void:
	print("appearance: the front figure's neck and collar leave no gap")
	var looks: Array = []
	for cl in A.options_of("clothes"):
		for ck in A.options_of("cloak_style"):
			looks.append({"clothes": cl[0], "cloak_style": ck[0], "hood": "down"})
	for ck in A.options_of("cloak_style"):
		for hood in ["up", "low"]:
			looks.append({"cloak_style": ck[0], "hood": hood, "hair": "long"})
	for bd in A.options_of("body"):
		for bu in A.options_of("build"):
			looks.append({"body": bd[0], "build": bu[0], "cloak_style": "none", "hood": "down", "hair": "mane"})
	var gaps: Array = []
	for over in looks:
		var app: Dictionary = A.DEFAULTS.duplicate()
		app.merge(over, true)
		var lk := A.look(app)
		var b = Draw.Batch.new()
		A.draw_front(b, lk)
		var nw := A.neck_w(lk) - 1.0
		var wx := Vector2(float(lk["wx"]), 1.0)  # (the shoulders, by the build)
		var spots := [Vector2(0, -84), Vector2(0, -80), Vector2(0, -76), Vector2(0, -72), Vector2(0, -68), Vector2(-nw, -82), Vector2(nw, -82),
			Vector2(-nw, -76), Vector2(nw, -76), Vector2(-15, -72) * wx, Vector2(15, -72) * wx, Vector2(-22, -67) * wx, Vector2(22, -67) * wx]
		# (only the solid triangles near the neck)
		var near: Array = []
		for i in range(0, b.pts.size(), 3):
			if b.cols[i].a < 0.9:
				continue
			var lo: Vector2 = b.pts[i].min(b.pts[i + 1]).min(b.pts[i + 2])
			var hi: Vector2 = b.pts[i].max(b.pts[i + 1]).max(b.pts[i + 2])
			if hi.y < -90.0 or lo.y > -62.0 or lo.x > 30.0 or hi.x < -30.0:
				continue
			near.append(i)
		for at in spots:
			var hit := false
			for i in near:
				if Geometry2D.point_is_inside_triangle(at, b.pts[i], b.pts[i + 1], b.pts[i + 2]):
					hit = true
					break
			if not hit:
				gaps.append("%s at %s" % [over, at])
				break
	_check(gaps.is_empty(), "the neck, collar and shoulders are drawn solid from the chin down, for every clothes, cloak (No cloak too), hood, build and body (%d looks): %s" % [looks.size(), gaps.slice(0, 4)])


func _randomise_covers() -> void:
	print("appearance: Randomise")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := {}
	for i in 600:
		var r: Dictionary = A.random({"name": "Fen"}, rng)
		for key in A.OPTIONS:
			seen[key + "=" + str(r[key])] = true
		if r["name"] != "Fen":
			seen["lost_name"] = true
	var never: Array = []
	for key in A.OPTIONS:
		for opt in A.OPTIONS[key]:
			if not seen.has(key + "=" + opt[0]):
				never.append(key + "=" + opt[0])
	_check(never.is_empty() and not seen.has("lost_name"), "Randomise reaches every choice of every option and keeps the name (never: %s)" % [never])


func _old_saves() -> void:
	print("appearance: old saves")
	var Prof = load("res://scripts/core/profile.gd")
	var path := TestRun.path("user://smoke_look_old.cfg")
	var old := ConfigFile.new()
	old.set_value("profile", "regarded", true)
	old.set_value("look", "appearance", {"name": "Wren", "skin": "deep", "hair": "braid", "hair_color": "copper", "eyes": "green", "cloak": "plum", "tunic": "navy", "hood": "down"})
	old.save(path)
	var again = Prof.new()
	again.save_path = path
	again.load_save()
	var app: Dictionary = again.appearance
	var ok: bool = app["name"] == "Wren" and app["hair"] == "braid" and app["cloak"] == "plum"
	for key in ["eye_shape", "face", "beard", "build", "trousers", "boots", "cloak_style", "trim", "pattern", "belt", "accessory", "body", "beard_color", "clothes", "belt_color"]:
		ok = ok and app.get(key, "") == A.DEFAULTS[key]
	_check(ok, "a save from before the new options loads with them at today's look, the old choices kept")
	var lk: Dictionary = A.look(app)
	var avg := float(A.BUILDS["average"]["torso_r"]) + float(A.BODIES["masculine"]["torso_add"])
	_check(lk["trousers"] == lk["tunic"] and lk["boot"] == A.BOOT and not lk["trim_on"] and lk["cloak_style"] == "long" and is_equal_approx(lk["torso_r"], avg), "...so the climber looks as before (trousers as the tunic, today's boots, a long cloak, no trim, an average build)")
	_check(lk["belt"] == A.color_of("belt", app["belt"]), "...and the belt in its style's own colour (belt colour: match)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Only two bodies and two pronouns: an old androgynous body or they/them takes a real one.
	_check(A.options_of("body").map(func(o): return o[0]) == ["masculine", "feminine"] and not A.BODIES.has("androgynous") and A.DEFAULTS["body"] == "masculine" and A.DEFAULTS["pronouns"] == "he", "only masculine and feminine bodies; a new climber starts masculine, he/him")
	var cases := [
		[{"body": "androgynous", "pronouns": "she"}, "feminine", "she"],
		[{"body": "androgynous", "pronouns": "he"}, "masculine", "he"],
		[{"body": "androgynous", "pronouns": "they"}, "masculine", "he"],
		[{"body": "feminine", "pronouns": "they"}, "feminine", "she"],
		[{"body": "masculine", "pronouns": "they"}, "masculine", "he"],
		[{"body": "feminine"}, "feminine", "she"],
		[{"pronouns": "she"}, "feminine", "she"],
		[{}, "masculine", "he"],
		[{"body": "feminine", "pronouns": "he"}, "feminine", "he"],
	]
	var wrong: Array = []
	for cs in cases:
		var n: Dictionary = A.normalized(cs[0])
		if n["body"] != cs[1] or n["pronouns"] != cs[2] or Pronouns.of_look(n) != cs[2]:
			wrong.append("%s -> %s %s" % [cs[0], n["body"], n["pronouns"]])
	_check(wrong.is_empty(), "old looks: androgynous takes its pronouns' body (else masculine), they takes the body's pronouns (%s)" % [wrong])
	# Randomise keeps who you are; a look rolled from nothing matches its body.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var kept := true
	var matched := true
	for i in 60:
		var mine: Dictionary = A.random({"name": "Fen", "body": "feminine", "pronouns": "she"}, rng)
		kept = kept and mine["body"] == "feminine" and mine["pronouns"] == "she"
		var any: Dictionary = A.random({}, rng)
		matched = matched and any["pronouns"] == A.PRONOUNS_OF[any["body"]] and (any["body"] == "masculine" or any["beard"] == "none")
	_check(kept and matched, "Randomise keeps the climber's body and pronouns; a rival's rolled look takes its body's pronouns")
	# Belt colours: the style's own, or a preset, or the wheel's.
	var red := A.look({"belt": "rope", "belt_color": "crimson"})
	var own := A.look({"belt": "rope", "belt_color": "#3366cc"})
	_check(red["belt"] == A.color_of("belt_color", "crimson") and red["belt_kind"] == "rope" and own["belt"] == Color.html("#3366cc") and A.is_blank("belt_color", "match") and A.has_wheel("belt_color"), "a belt colour recolours any belt style (presets and the wheel); match is the style's own")


func _page_by_hand() -> void:
	print("appearance: the page's tabs by keys, controller and touch")
	await t._fresh_main()
	var main = t.main
	var menu = main.menu
	var prof = main.profile
	main.touch._set_active(false)
	main.pad._set_active(false)
	menu.open_appearance("climber")
	await t._frames(3)
	var page = menu.look_page
	page.show_tab("face", false)
	await t._frames(1)
	# Keys: Down from the name runs through the tabs and every row, round to the start.
	page.name_edit.release_focus()
	page.dice.grab_focus()
	await t._frames(1)
	var visited: Array = []
	for i in 12:
		await t._key_tap(KEY_DOWN)
		visited.append(t._focus_now())
	var want: Array = [page.tabs] + page.rows.values()
	var all_in := true
	for c in want:
		all_in = all_in and visited.has(c)
	_check(all_in and visited.has(page.finish), "Down runs through the tabs, every row of the tab, Randomise and Done")
	# Every tab by the keys.
	page.tabs.grab_focus()
	await t._frames(1)
	var tabs_seen: Array = [page.tab]
	for i in A.TABS.size():
		await t._key_tap(KEY_RIGHT)
		tabs_seen.append(page.tab)
	_check(tabs_seen.size() == A.TABS.size() + 1 and tabs_seen[0] == tabs_seen[-1] and A.TABS.all(func(tb): return tabs_seen.has(tb[0])), "Right on the tabs turns through every tab and round again (%s)" % [tabs_seen])
	# Each tab's rows can be reached and changed.
	var changed_all := true
	for tb in A.TABS:
		page.show_tab(tb[0], false)
		await t._frames(1)
		for key in tb[2]:
			var before: String = prof.appearance[key]
			page.rows[key].grab_focus()
			await t._key_tap(KEY_RIGHT)
			changed_all = changed_all and prof.appearance[key] == A.step({key: before}, key, 1) and main.climber_look == A.look(prof.appearance)
	_check(changed_all, "every option on every tab changes by the keys, kept and worn at once")
	# The controller: Extras, the accessory.
	main.pad._set_active(true)
	await t._frames(2)
	page.show_tab("extras", false)
	await t._frames(1)
	page.rows["accessory"].grab_focus()
	var acc0: String = prof.appearance["accessory"]
	await t._pad_tap(JOY_BUTTON_DPAD_LEFT)
	_check(prof.appearance["accessory"] == A.step({"accessory": acc0}, "accessory", -1), "the d-pad changes a row on the Extras tab")
	await t._pad_tap(JOY_BUTTON_DPAD_UP)
	_check(t._focus_now() == page.tabs, "...and Up climbs back to the tabs")
	await t._pad_tap(JOY_BUTTON_A)
	_check(t._focus_now() == page.first_focus and page.first_focus == page.rows["accessory"], "A on the tabs goes into the tab's first row")
	main.pad._set_active(false)
	# Touch: a tab, then a swatch.
	main.touch._set_active(true)
	await t._frames(3)
	page = menu.look_page
	menu.scroll.ensure_control_visible(page.tabs)
	await t._frames(2)
	var bi: int = A.TABS.map(func(tb): return tb[0]).find("clothes")
	await t._tap_at(page.tabs.get_global_transform() * Vector2(page.tabs.size.x / A.TABS.size() * (bi + 0.5), page.tabs.size.y * 0.5))
	_check(page.tab == "clothes" and page.rows.has("boots"), "a tap on a tab shows its rows (Clothes)")
	var boots = page.rows["boots"]
	menu.scroll.ensure_control_visible(boots)
	await t._frames(2)
	var mid: Rect2 = boots._middle()
	var n: int = A.OPTIONS["boots"].size() + (1 if A.has_wheel("boots") else 0)  # (the colour wheel after the swatches)
	var oi: int = A.index_of("boots", "tan")
	await t._tap_at(boots.get_global_transform() * Vector2(mid.position.x + mid.size.x / n * (oi + 0.5), boots.size.y * 0.5))
	_check(prof.appearance["boots"] == "tan" and main.climber_look["boot"] == A.color_of("boots", "tan") and main.player.appearance_look["boot"] == A.color_of("boots", "tan"), "a tap on a swatch picks it (tan boots), in the tower and on the climber screen")
	# Randomise: the rows on show follow, the name stays.
	page.set_name("Quill")
	page.randomise()
	var follow := true
	for key in page.rows:
		follow = follow and page.rows[key].value == prof.appearance[key]
	_check(follow and prof.appearance["name"] == "Quill", "Randomise rolls the new options too; the rows on show follow and the name stays")
	main.touch._set_active(false)
	menu.close()
	await t._frames(2)


func _page_fits() -> void:
	print("appearance: the page fits a phone")
	var main = t.main
	var menu = main.menu
	var U = load("res://scripts/ui/ui.gd")
	var keep: String = M.settings["ui_size"]
	var was_size: Vector2i = t.root.size
	t.root.size = Vector2i(800, 400)
	main.touch._set_active(true)
	var problems: Array = []
	for ui in U.UI_SIZE_ORDER:
		menu._set_setting("ui_size", ui)
		menu.open_appearance("climber")
		await t._frames(3)
		var page = menu.look_page
		for tb in A.TABS:
			page.show_tab(tb[0], false)
			await t._frames(2)
			problems.append_array(t._fit_problems("appearance %s %s" % [ui, tb[0]], menu.panel, t.root.get_visible_rect()))
			var font: Font = U.font("display")
			var w: float = page.tabs.size.x / A.TABS.size()
			for tt in A.TABS:
				if U.fit_size(font, String(tt[1]), 16, w - 10.0) < 12:
					problems.append("appearance %s: the tab %s squeezed" % [ui, tt[1]])
	_check(problems.is_empty(), "the appearance page fits 800x400 at every Interface size, on every tab (%d problems): %s" % [problems.size(), problems.slice(0, 6)])
	menu.close()
	menu._set_setting("ui_size", keep)
	main.touch._set_active(false)
	t.root.size = was_size
	await t._frames(2)
