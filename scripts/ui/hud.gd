extends Node2D
## Screen overlay, kept small so the tower gets the screen.
##
## Always there (top left, the "core"): a slim health bar and stamina bar,
## the weapon in hand, the quick item, and a small medallion per mark that
## glows once it can cast. The core is drawn on its own canvas item and only
## redrawn when one of its values changes.
##
## Fading in and out when they matter (this node): the essence you've
## gathered since the last stair, a popup of your weapons when you swap, the
## keys for the menus, and the big overlays (the Regard, choosing a tower,
## camps). This layer is only redrawn while something on it is showing.
##
## What the game tells you in play (notices.gd keeps it, this node draws
## it; nothing waits in the middle of the screen):
##   top middle  the announcement lane: one compact banner at a time, and
##               under it the status chips (status_chips: a beast's health,
##               "doors shut", a scenario, the task, the open stair)
##   left        the feed, under the bars and slots: pickups and news
## The Entity keeps the right side (guide.gd).
##
## The rest lives in the Climber screen (Tab) and the Inventory (I): every
## weapon slot and the armor, attributes, and where your next mark is forming.

const BondScript := preload("res://scripts/growth/bond.gd")
const Palette := preload("res://scripts/draw/palette.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Treasure := preload("res://scripts/items/treasure.gd")
const Controls := preload("res://scripts/core/controls.gd")

const UI := preload("res://scripts/ui/ui.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const Entity := preload("res://scripts/story/entity.gd")
const EntityNotes := preload("res://scripts/story/entity_notes.gd")  # (its comment under a slot's card)
const Lost := preload("res://scripts/climb/lost.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Nav := preload("res://scripts/ui/nav.gd")
const Abilities := preload("res://scripts/ui/abilities.gd")
const Wheel := preload("res://scripts/ui/wheel.gd")
const MarkUse := preload("res://scripts/growth/mark_use.gd")  # (a mark's pool in words, its burns, the forced cast's warning)
const Strain := preload("res://scripts/growth/strain.gd")  # (the one strain ladder: the bar under each medallion, its words)
const Anim := preload("res://scripts/draw/anim.gd")
const Reactions := preload("res://scripts/combat/reactions.gd")
const Combat := preload("res://scripts/combat/combat.gd")  # (fatigue's words on the stamina bar)
const ItemPool := preload("res://scripts/items/item_pool.gd")  # (the weapon in hand's own essence pool: a small flat bar)
const Charms := preload("res://scripts/items/charms.gd")  # (a utility charm's line: the Hunter's Tally; the Assayer's Scales' exact pools)
const Offhand := preload("res://scripts/items/offhand.gd")  # (the off-hand piece: a coin at the weapon slot's corner, dimmed while both hands are busy)
## Where each part sits (Arrange mode moves them): every block below is drawn
## where it always was, under its element's transform (layout.gd).
const Layout := preload("res://scripts/ui/layout.gd")
## The rings (spells, items; secret_tools.gd's tools too) draw over the touch
## buttons; on a phone they keep clear of the thumb (this big a circle) and
## leave room under them for the chosen one's name and words.
const RING_Z := 60
const RING_THUMB := 46.0
const RING_TEXT := 90.0

static var GOLD: Color:  # (UI.GOLD, read each time: the Data editor can change it)
	get: return UI.GOLD
static var TEXT: Color:  # (UI.TEXT, read each time: the Data editor can change it)
	get: return UI.TEXT
static var DIM_TEXT: Color:  # (UI.DIM, read each time: the Data editor can change it)
	get: return UI.DIM

## The core's layout, in HUD units (times the HUD size setting).
const BAR_X := 16.0
const BAR_Y := 14.0
const BAR_W := 210.0
const SLOT := 34.0  # the weapon and item slots
const ROW_Y := 44.0  # their row, under the bars
const MARK_R := 13.0  # a mark's medallion
## How long the fading bits stay (seconds).
const ESSENCE_SHOW := 3.0
const SWAP_SHOW := 1.5
const FLOOR_SHOW := 5.0
const STAIR_SHOW := 5.0
const HINTS_SHOW := 8.0
## Poison tints the health bar this way.
const POISONED := Color(0.5, 0.78, 0.25)

var main
var vignette: GradientTexture2D  # (the hurt flash)
var panel: StyleBoxFlat
var slot: StyleBoxFlat
var hp_trail := 1.0  # the lagging "damage taken" chunk
var sta_trail := 1.0
var show_help := false  # the keyboard controls panel (a setting)
var hud_scale := 1.0  # the HUD size setting (ui.gd HUD_SCALES)
var tips: Array = []  # [rect, title, lines] of what the mouse can hover for a tooltip
var mark_spots := {}  # body part -> its medallion's centre, in the marks element's units (ability_hints.gd labels it)
var mark_xform := Transform2D.IDENTITY  # the marks element's transform to the screen (the HUD size and Arrange mode)
var tip_box: StyleBox
var card_box: StyleBox  # the big cards (towers, camps, the gear at your feet): ui.gd card
var card_box_on: StyleBox
var core: Node2D  # the always-there part, drawn under this node
var spot := ""  # a part of the HUD framed in gold while the Entity names it ("health", "stamina", "belt": the new opening's HUD hall, opening_run.gd)
var spot_rects := {}  # where those parts are on screen (from the core's last drawing)
var rings: Node2D  # the spell and item rings, drawn over the touch buttons
var core_redraws := 0  # times the core was drawn (tests, dev readout)
var top_redraws := 0  # times this layer was drawn
var show_perf := false  # the dev readout (menu.gd's dev tools)
# The fading bits: seconds left for each.
var essence_t := 0.0
var swap_t := 0.0
var floor_t := 0.0
var stair_t := 0.0
var hints_t := 0.0
var _core_state := []
var _top_state := []
var _was_live := false
var _last_weapon := ""
var _last_essence := 0.0
var _last_floor := []
var _last_stair := false
var _tip_over := -1
var redraw_t := 0.0
var perf_t := 0.0
var perf_text: Array = []


func _ready() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 1))
	g.add_point(0.55, Color(0, 0, 0, 0))
	vignette = GradientTexture2D.new()
	vignette.gradient = g
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(0.5, 0.5)
	vignette.fill_to = Vector2(1.0, 1.0)
	vignette.width = 128
	vignette.height = 128
	panel = UI.panel()
	slot = UI.slot()
	card_box = UI.card()
	card_box_on = UI.card(UI.GOLD)
	# The tooltip: a small ornate card, a gilt hairline inside its edge.
	var tb := UI.Ornate.new()
	tb.top = Color(0.13, 0.115, 0.17, 0.98)
	tb.bottom = Color(0.06, 0.052, 0.082, 0.98)
	tb.edge = Color(UI.GILT, 0.5)
	tb.inner = Color(UI.GILT, 0.14)
	tb.glow = Color(UI.GILT, 0.05)
	tb.radius = 6.0
	tb.shadow = 6.0
	tb.highlight = true
	tip_box = tb
	# The card screens' cards: gilt flourishes at their corners, a hairline inside.
	for cb in [card_box, card_box_on]:
		cb.inner = Color(UI.GILT, 0.1)
		cb.corners = Color(UI.GILT, 0.5)
	# The core goes just under this node, in the same layer.
	core = Node2D.new()
	core.name = "HudCore"
	core.draw.connect(_draw_core)
	add_sibling.call_deferred(core)
	(func(): if core.get_parent() != null: get_parent().move_child(core, get_index())).call_deferred()
	# The rings go over everything in this layer, the touch buttons included,
	# so no button hides a spoke.
	rings = Node2D.new()
	rings.name = "HudRings"
	rings.z_index = RING_Z
	rings.draw.connect(_draw_rings)
	add_child(rings)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_help"):
		show_help = not show_help
		if main.menu != null:  # (remembered, so it stays as you left it)
			main.menu.settings["help"] = show_help
			main.menu.save_settings()
	var p = main.player
	if p != null:
		# The trail holds for a moment, then drains down to the real value.
		hp_trail = move_toward(hp_trail, p.hp / p.max_hp, delta * (0.6 if hp_trail > p.hp / p.max_hp else 10.0))
		sta_trail = move_toward(sta_trail, p.sta / p.max_sta, delta * (0.8 if sta_trail > p.sta / p.max_sta else 10.0))
		_notice_changes(p)
	essence_t = maxf(0.0, essence_t - delta)
	swap_t = maxf(0.0, swap_t - delta)
	floor_t = maxf(0.0, floor_t - delta)
	stair_t = maxf(0.0, stair_t - delta)
	hints_t = maxf(0.0, hints_t - delta)
	if not main.loot_notice.is_empty():
		main.loot_notice["t"] -= delta
		if main.loot_notice["t"] <= 0.0:
			main.loot_notice = {}
	# The core: only when something on it changed.
	var cs := _core_signature()
	if cs != _core_state:
		_core_state = cs
		if core != null:
			core.queue_redraw()
	# This layer: 30 times a second while something moves on it, once more
	# when it all goes, and otherwise only when what it shows changes.
	_update_tip()
	var live := _top_live()
	var ts := _top_signature()
	redraw_t -= Nav.real_delta(delta) if Engine.time_scale == 0.0 else delta  # (a ring stops the game's time: real time then)
	if live and redraw_t <= 0.0:
		redraw_t = 1.0 / 30.0
		queue_redraw()
	elif (_was_live and not live) or ts != _top_state:
		queue_redraw()
	_top_state = ts
	_was_live = live
	if show_perf:
		perf_t -= delta
		if perf_t <= 0.0:
			perf_t = 0.25
			perf_text = main.screen.perf_lines()
			queue_redraw()


## Starts the fading bits when what they show changes.
func _notice_changes(p) -> void:
	if p.weapon != _last_weapon:
		if _last_weapon != "":
			swap_t = SWAP_SHOW
		_last_weapon = p.weapon
	var held := 0.0
	for k in main.run_essence:
		held += float(main.run_essence[k])
	if main.secrets.flow_shown():
		held += main.run_flow
	if held > _last_essence + 0.01:
		essence_t = ESSENCE_SHOW
	_last_essence = held
	var fk := [main.floor_num, main.tower, main.in_camp]
	if fk != _last_floor:
		_last_floor = fk
		floor_t = FLOOR_SHOW
		hints_t = HINTS_SHOW
		# Where you are, said in the lane, unless the arrival already says it
		# (a stair's banner, a tower's name).
		if not main.notices.busy() and lanes_on() and not main.title_showing():
			main.banner = {"title": main._floor_title(), "lines": [floor_sub()], "t": 2.2, "pri": 0}
	var st: bool = main.stair_open and not main.climbing
	if st and not _last_stair:
		stair_t = STAIR_SHOW
	_last_stair = st


## The line under a floor's title: the tower and your best floor there (or
## where else you are: the practice room, a station's arena).
func floor_sub() -> String:
	if main.practice != null and main.practice.on:
		return String(main.practice.TEXT["sub"])  # (the practice room: no tower, no floor)
	if main.get("arena") != null and main.arena.on:
		return String(main.arena.ev.get("name", ""))  # (the station's arena: arena.gd)
	return "%s  ·  best %d" % [main.tower_data()["short"], main.best_floor]


## The corner's bars, gem, weapon, item and marks, together (in view px).
func _corner_box(view: Vector2) -> Rect2:
	var r := Rect2()
	for id in ["hud.bars", "hud.gem", "hud.weapon", "hud.item", "hud.marks"]:
		var b := Layout.box(id, view / hud_scale)
		b = Rect2(b.position * hud_scale, b.size * hud_scale)
		r = b if r.size == Vector2.ZERO else r.merge(b)
	return r


## Everything the core shows; it's redrawn when this changes.
func _core_signature() -> Array:
	var p = main.player
	if p == null or main.title_showing():
		return [false]
	var wk: String = p.wkind()  # (asked once each: this runs every frame)
	var sel: String = p.selected_item()
	var s := [true, hud_scale, get_viewport_rect().size, Layout.version, main.touch_active, main.pad_active, main.pad_ps,
		int(ceil(p.hp)), int(round(p.max_health())), p.max_hp, int(p.sta), p.max_sta, int(p.fatigue), p.poison_t > 0.0,
		snappedf(hp_trail, 0.004), snappedf(sta_trail, 0.01), int(ceil(p.barrier_hp)),
		p.weapon, Gear.base_id(p.gear.get("offhand", {})), snappedf(p.reload_t, 0.05) if wk in ["crossbow", "gun"] else 0.0, p.ammo_left() if wk == "gun" else -1,
		ItemPool.left(p.weapon_rec()) if p.weapon != "fists" else -1, p.item_power.duplicate(), p.gun_magic() if wk == "gun" else "",
		sel, p.item_count(sel) if sel != "" else 0,
		main.profile.path, main.profile.flow_step(), int(main.profile.flow),
		int(p.vessel.get("amount", 0.0)) if p.item_count("vessel") > 0 else -1]  # (the vessel's gauge)
	for part in BondScript.Bonds.PARTS:
		var b = p.bonds.get(part)
		if b != null:
			s.append_array([part, b.id, int(b.essence), b.capacity(), b.essence >= b.cost(), b.burned, b.faint, b.paralyzed, int(b.strain_now())])
	if main.get("facets") != null:
		s.append(str(main.facets.temp))  # (the facets' chips: _draw_facets)
		for part in main.profile.bonds:
			s.append(str(main.profile.bonds[part].get("facets", {})))
	return s


## True while something on this layer moves (it's redrawn 30 times a second).
func _top_live() -> bool:
	var p = main.player
	if p == null:
		return false
	var N = main.notices
	return spot != "" or main.fade > 0.0 or main.hurt_flash > 0.0 or N.busy() or not N.feed_lines.is_empty() or (N._shift > 0.0 and N._shift < 1.0) \
		or essence_t > 0.0 or swap_t > 0.0 or floor_t > 0.0 or stair_t > 0.0 or (hints_t > 0.0 and not main.touch_active) \
		or not main.regard.is_empty() or not main.victory.is_empty() or main.choosing_tower or main.camp_choosing or (p.dead and not main.first_climb) \
		or p.pick_open or p.ring_open or p.force_part != "" or force_rect.size.x > 0.0 or (main.stair_open and not main.climbing) or _tip_over >= 0 or _boss_alive() \
		or (p.has_bond("hunter") and p.quarry != null) or (main.get("pockets") != null and main.pockets.challenge_live()) \
		or (main.door_view != null and not main.door_view.lock_status().is_empty()) \
		or (main.get("objective") != null and main.objective.active() and not main.climbing) \
		or (main.get("scenarios") != null and main.scenarios.running()) \
		or (main.get("pockets") != null and main.pockets.live()) \
		or not Reactions.climber_held(p).is_empty()


## What this layer shows that doesn't move: it's redrawn when this changes.
func _top_signature() -> Array:
	var p = main.player
	return [show_help, main.pad_active, main.pad_ps, main.touch_active, hud_scale, get_viewport_rect().size, Layout.version,
		main.gear_here.get("id", ""), p.gear_signature() if p != null else [], p != null and p.dead,
		main.title_showing(), main.menu_open(), main.overlay_showing(), show_perf, main.fall_note.size(), main.pay_line,
		status_chips().map(func(c): return String(c["text"]) + str(c.get("at", "")))]


func _boss_alive() -> bool:
	for e in main.enemies():
		if e.is_boss():
			return true
	return false


## Which tooltip the mouse is over (-1 for none).
func _update_tip() -> void:
	var over := -1
	if not (main.touch_active or main.pad_active or main.menu_open()):
		var m := get_local_mouse_position() / hud_scale
		for i in tips.size():
			if tips[i][0].has_point(m):
				over = i
				break
	_tip_over = over


## A fading bit's alpha: fades in over its first quarter second, out over its last half.
static func _fade(t: float, total: float) -> float:
	return clampf(minf(t / 0.5, (total - t) / 0.25), 0.0, 1.0)


# --- the core (always there) ---------------------------------------------------------

func _draw_core() -> void:
	core_redraws += 1
	tips.clear()
	mark_spots.clear()
	var p = main.player
	if p == null or main.title_showing():
		return
	var c := core
	var font := ThemeDB.fallback_font
	var hs := hud_scale
	var view := hud_view()
	var unit := Transform2D(0.0, Vector2(hs, hs), 0.0, Vector2.ZERO)
	var mono := UI.font("mono")  # (numbers that change in place: tabular figures)
	# Health and stamina: gilt-framed gauges, the health number on its bar
	# (poison turns its fill sickly green).
	var bx := Layout.xform("hud.bars", view)
	var b := Draw.Batch.new()
	var hp_k: float = p.hp / p.max_hp
	var hp_col := UI.HEALTH.lerp(POISONED, 0.6) if p.poison_t > 0.0 else UI.HEALTH
	UI.gauge_into(b, Rect2(BAR_X, BAR_Y, BAR_W, 12), hp_k, hp_col, hp_trail)
	UI.gauge_into(b, Rect2(BAR_X, BAR_Y + 18.0, BAR_W * p.max_sta / 100.0, 6), p.sta / p.max_sta, UI.STAMINA, sta_trail, Color(0.95, 0.95, 0.7, 0.7), 0)
	if p.sta_cap() < p.max_sta - 0.01:
		# Fatigue (acting past empty) shrinks the bar: the lost end shows
		# dark and hatched, as a burned heart's part of the health bar.
		var sw: float = BAR_W * p.max_sta / 100.0
		var sx: float = BAR_X + sw * p.sta_cap() / p.max_sta
		var lost := Rect2(Vector2(sx, BAR_Y + 18.0), Vector2(BAR_X + sw - sx, 6))
		b.rect(lost, Color(0.08, 0.06, 0.1, 0.75))
		UI.hatch_into(b, lost, Color(0.85, 0.72, 0.42, 0.5))
	if p.barrier_hp > 0.0:
		# The Warden's barrier: a band of gilded glass over the health bar.
		var bw: float = BAR_W * clampf(p.barrier_hp / p.max_hp, 0.0, 1.0)
		UI.vgrad_into(b, UI.chamfer(Rect2(BAR_X, BAR_Y - 1.0, bw, 6.0), 2.0), Color(1.0, 0.93, 0.62, 0.95), Color(0.85, 0.62, 0.25, 0.75))
		b.rect(Rect2(BAR_X + 2.0, BAR_Y + 4.0, maxf(bw - 4.0, 0.0), 1.0), Color(1.0, 0.97, 0.8, 0.8))
	if p.max_health() < p.max_hp:
		# A burned heart caps your health: the lost part shows scorched (the
		# Proving's wound: bruised violet), hatched like an engraving.
		var cap_x: float = BAR_X + BAR_W * p.max_health() / p.max_hp
		UI.hatch_into(b, Rect2(Vector2(cap_x, BAR_Y), Vector2(BAR_X + BAR_W - cap_x, 12)), Color(0.6, 0.45, 0.95, 0.6) if p.wound > 0.0 else Color(1.0, 0.4, 0.22, 0.55))
	if p.poison_t > 0.0:  # a drop of poison at the bar's start
		UI.diamond_into(b, Vector2(BAR_X + BAR_W - 9.0, BAR_Y + 6.0), 4.6, UI.OUTLINE, 0.8)
		UI.diamond_into(b, Vector2(BAR_X + BAR_W - 9.0, BAR_Y + 6.0), 3.4, POISONED.lightened(0.2), 0.75)
	var bars_rect := Rect2(BAR_X - 4, BAR_Y - 4, BAR_W + 8, 32)
	c.draw_set_transform_matrix(unit * bx)
	b.flush(c)
	var hp_text := "%d / %d" % [int(ceil(p.hp)), int(round(p.max_health()))]
	c.draw_string_outline(mono, Vector2(BAR_X + 6, BAR_Y + 10.5), hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.85))
	c.draw_string(mono, Vector2(BAR_X + 6, BAR_Y + 10.5), hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.95, 0.92))
	var wound_text: String = main.proving.wound_text() if main.proving != null else ""
	if wound_text != "":  # the Proving's lingering wound, small at the bar's end
		var tag: String = main.proving.TEXT["wound_tag"]
		c.draw_string_outline(font, Vector2(BAR_X + BAR_W - 56, BAR_Y + 10), tag, HORIZONTAL_ALIGNMENT_RIGHT, 52, 10, 3, Color(0, 0, 0, 0.85))
		c.draw_string(font, Vector2(BAR_X + BAR_W - 56, BAR_Y + 10), tag, HORIZONTAL_ALIGNMENT_RIGHT, 52, 10, Color(0.82, 0.74, 1.0))
	var sta_lines: Array = ["Stamina %d / %d: rolls, strikes and parries use it" % [int(p.sta), int(round(p.sta_cap()))]]
	if p.fatigue >= 0.5:
		sta_lines.append(String(Combat.TEXT["hud_fatigue"]) % int(round(p.max_sta - p.sta_cap())))
	tips.append([bx * bars_rect, "Health %s" % hp_text, sta_lines + ([wound_text] if wound_text != "" else [])])
	spot_rects["health"] = unit * bx * Rect2(BAR_X - 4, BAR_Y - 4, BAR_W + 8, 20)
	spot_rects["stamina"] = unit * bx * Rect2(BAR_X - 4, BAR_Y + 14, BAR_W * p.max_sta / 100.0 + 8, 14)
	# Your path's gem (secret.gd), once its banked flow reaches the first step,
	# and the vessel you carry, and how full (vessel.gd).
	var gx := Layout.xform("hud.gem", view)
	var flow_rect := Rect2()
	if main.secrets.flow_shown() or p.item_count("vessel") > 0:
		var gb := Draw.Batch.new()
		var t0 := tips.size()
		if main.secrets.flow_shown():
			flow_rect = _flow_gem_into(gb, Vector2(BAR_X + BAR_W + 22.0, BAR_Y + 8.0))
		if p.item_count("vessel") > 0:
			Vessel.hud_into(gb, p, Vector2(BAR_X + BAR_W + (52.0 if flow_rect.size.x > 0.0 else 22.0), BAR_Y + 8.0), tips)
		for i in range(t0, tips.size()):
			tips[i][0] = gx * Rect2(tips[i][0])
		c.draw_set_transform_matrix(unit * gx)
		gb.flush(c)
		if flow_rect.size.x > 0.0:
			tips.append([gx * flow_rect, Secret.TEXT["hud_tip"] % [Secret.display(main.profile.path), main.profile.flow_step(), Secret.STEPS.size()], _flow_tip_lines()])
	# The weapon in hand and the quick item: two small slots.
	var wx := Layout.xform("hud.weapon", view)
	var wb := Draw.Batch.new()
	var wr := Rect2(BAR_X, ROW_Y, SLOT, SLOT)
	var slot_i: int = p.slots().find(p.weapon)
	UI.slot_into(wb, wr, true, Gear.color(p.weapon))
	Gear.icon_into(wb, p.weapon_rec(), wr.get_center(), 10.5, Gear.color(p.weapon))  # (cracked when badly worn)
	if p.reload_t > 0.0 and p.wkind() == "crossbow":
		var rk: float = clampf(p.reload_t / float(p.wdata()["reload"]), 0.0, 1.0)
		wb.rect(Rect2(wr.position + Vector2(2, 2), Vector2(SLOT - 4, (SLOT - 4) * rk)), Color(0, 0, 0, 0.45))
	if p.wkind() == "gun":
		# A pistol: its reload shades the slot as the crossbow's does, and a
		# pip for each shot runs along the slot's foot, bright while loaded.
		if p.reload_t > 0.0:
			var gk: float = clampf(p.reload_t / maxf(p.gun_reload_time(), 0.01), 0.0, 1.0)
			wb.rect(Rect2(wr.position + Vector2(2, 2), Vector2(SLOT - 4, (SLOT - 4) * gk)), Color(0, 0, 0, 0.45))
		var shots: int = p.gun_shots()
		var loaded: int = p.ammo_left()
		var magic: String = p.gun_magic()
		var lit: Color = Essence.color(magic) if magic != "" else Color(1.0, 0.86, 0.5)
		var pw := (SLOT - (20.0 if not Offhand.piece(p).is_empty() else 8.0)) / maxf(float(shots), 1.0)  # (clear of the off-hand's coin)
		for i in shots:
			var pc := Vector2(wr.position.x + 4.0 + pw * (i + 0.5), wr.end.y - 3.5)
			wb.dot(pc, minf(2.6, pw * 0.42) + 0.8, UI.OUTLINE)
			wb.dot(pc, minf(2.6, pw * 0.42), lit if i < loaded else Color(0.3, 0.28, 0.32))
	# An enchanted weapon's own essence pool (item_pool.gd): a small flat bar
	# along the slot's top; a thin frame in its essence while it's powered.
	var wrec = p.weapon_rec() if p.weapon != "fists" else {}
	var pool_lines: Array = []
	if ItemPool.has_pool(wrec):
		var seeping: bool = ItemPool.regenerating(main, wrec)
		ItemPool.bar_into(wb, Rect2(wr.position + Vector2(12, 3), Vector2(SLOT - 16, 3)), wrec, seeping)  # (clear of the slot's key number; a faint pulse while the tower seeps a use back)
		pool_lines.append(ItemPool.TEXT["pool"] % [ItemPool.left(wrec), ItemPool.cap(wrec)])
		if seeping:
			pool_lines.append(ItemPool.TEXT["hud_regen"] % int(round(ItemPool.regen_share(wrec) * 100.0)))
		if ItemPool.primed_for(p, wrec):
			var pc := ItemPool.bar_color(wrec)
			for e in [[wr.position, Vector2(wr.end.x, wr.position.y)], [Vector2(wr.end.x, wr.position.y), wr.end], [wr.end, Vector2(wr.position.x, wr.end.y)], [Vector2(wr.position.x, wr.end.y), wr.position]]:
				wb.line(e[0], e[1], pc, 2.0)
			pool_lines.append(ItemPool.TEXT["hud_power"])
		else:
			pool_lines.append(ItemPool.TEXT["pool_dry"] if ItemPool.left(wrec) <= 0 else ItemPool.TEXT["hud_hold"] % "the off-hand button")
	# The off-hand piece worn: a small coin at the slot's corner, dimmed and
	# struck through while the weapon in hand needs both hands (offhand.gd
	# two_handed: it's put away). Its own card on hover says why.
	var oh := Offhand.piece(p)
	if not oh.is_empty():
		var oc := wr.end - Vector2(5, 4)  # (clear of the item slot beside it)
		var away := Offhand.two_handed(String(p.weapon))
		var oa := 0.42 if away else 1.0
		wb.dot(oc, 7.6, Color(UI.OUTLINE, 0.9))
		wb.dot(oc, 6.4, Color(UI.STONE, oa))
		UI.ring_into(wb, oc, 6.4, 1.0, Color(UI.GILT, 0.8 * oa))
		Gear.icon_into(wb, oh, oc, 4.8, Color(Gear.color(oh), oa))
		if away:
			wb.line(oc + Vector2(-4.5, 4.5), oc + Vector2(4.5, -4.5), Color(UI.BAD, 0.9), 1.6)
		var oh_lines: Array = Offhand.use_lines(oh).slice(0, 1)
		oh_lines.append(String(Offhand.TEXT["hud_away"]) % String(p.wdata()["name"]).to_lower() if away else String(Offhand.TEXT["hud_ready"]))
		tips.append([wx * Rect2(oc - Vector2(8, 8), Vector2(16, 16)), String(Offhand.TEXT["where"]) + ": " + Gear.display(oh), oh_lines])  # (before the weapon's card: the coin wins)
	tips.append([wx * wr, Gear.display(p.weapon), pool_lines + _gear_tip(p.weapon, maxi(slot_i, 0))])
	c.draw_set_transform_matrix(unit * wx)
	wb.flush(c)
	if slot_i >= 0 and not main.touch_active:
		c.draw_string_outline(mono, wr.position + Vector2(3, 11), str(slot_i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0, 0, 0, 0.8))
		c.draw_string(mono, wr.position + Vector2(3, 11), str(slot_i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD)
	var x := wr.end.x + 6.0
	var sel: String = p.selected_item()
	if sel != "":
		var ix := Layout.xform("hud.item", view)
		var ib := Draw.Batch.new()
		var ir := Rect2(x, ROW_Y, SLOT, SLOT)
		UI.slot_into(ib, ir, false, Color(Items.color(sel), 0.6))
		Items.icon_into(ib, sel, ir.get_center() + Vector2(0, -1), 10.5)
		# Its count on a small gilt-ringed coin at the corner.
		ib.dot(ir.end - Vector2(3, 3), 7.2, UI.OUTLINE)
		ib.dot(ir.end - Vector2(3, 3), 6.0, UI.STONE)
		UI.ring_into(ib, ir.end - Vector2(3, 3), 6.0, 1.0, Color(UI.GILT, 0.8))
		var item_lines: Array = [_sentence(Items.ITEMS[sel]["desc"])]
		item_lines.append(String(Wheel.TEXT["hud_tip"]) % [p.item_count(sel), _use_key()] + ("" if p.carried().size() < 2 else String(Wheel.TEXT["hud_tip_more"]) % [_use_key(), _next_key()]))
		tips.append([ix * ir, Items.item_name(sel), item_lines])
		spot_rects["belt"] = unit * ix * ir.grow(4.0)
		c.draw_set_transform_matrix(unit * ix)
		ib.flush(c)
		c.draw_string(mono, ir.end + Vector2(-9, 0.5), str(p.item_count(sel)), HORIZONTAL_ALIGNMENT_CENTER, 12, 10, UI.GILT_HI)
		if not main.touch_active:
			UI.draw_key(c, ir.position + Vector2(-3, -5), _use_key(), 8)
	# Marks: a medallion each, its ring filling with essence; bright once it
	# can cast. (They follow the weapon when there's no quick item, unless
	# arranged.)
	if sel != "" or Layout.moved("hud.marks"):
		x += SLOT + 6.0
	var mkx := Layout.xform("hud.marks", view)
	mark_xform = unit * mkx
	var mb := Draw.Batch.new()
	var marks: Array = []
	for part in BondScript.Bonds.PARTS:
		if p.bonds.has(part):
			marks.append(part)
	var mx := x + MARK_R + 4.0
	var my := ROW_Y + SLOT * 0.5
	for part in marks:
		var bd = p.bonds[part]
		var col: Color = bd.color()
		var ready: bool = bd.essence >= bd.cost()
		var mc := Vector2(mx, my)
		mark_spots[part] = mc  # (in the marks element's own units: mark_xform puts them on screen)
		UI.seal_into(mb, mc, MARK_R, col if ready and not bd.paralyzed else col.darkened(0.45 if not bd.paralyzed else 0.7), bd.data()["affinity"], bd.essence / bd.capacity(), ready and not bd.paralyzed, bd.faint, bd.burned or bd.paralyzed)
		if bd.paralyzed:
			# (paralyzed: a flat red cross over its seal, a warning)
			mb.line(mc + Vector2(-MARK_R, -MARK_R) * 0.62, mc + Vector2(MARK_R, MARK_R) * 0.62, Color(UI.BAD, 0.9), 2.5)
			mb.line(mc + Vector2(MARK_R, -MARK_R) * 0.62, mc + Vector2(-MARK_R, MARK_R) * 0.62, Color(UI.BAD, 0.9), 2.5)
		if bd.has_method("hud_into"):
			bd.hud_into(mb, mc, MARK_R)  # (an Unbound's technique: its Node's strain)
		else:
			Strain.hud_into(mb, mc, MARK_R, bd.strain_now())  # (a mark's strain: the same ladder's bar, strain.gd)
		var key := _cast_key(part)
		var mr := mkx * Rect2(mc - Vector2(MARK_R + 3, MARK_R + 3), Vector2(MARK_R * 2 + 6, MARK_R * 2 + 6))
		if bd.has_method("tip_lines"):  # (an Unbound's technique: technique_bond.gd)
			tips.append([mr, bd.display_name(), bd.tip_lines(_cast_key(part), main.touch_active)])
			mx += MARK_R * 2.0 + 8.0
			continue
		var state := ""
		if bd.paralyzed:
			state = String(MarkUse.TEXT["paralyzed_tap"]) % BondScript.PART_NAMES[part]
		else:
			state = ("Press %s to cast%s" % [key, String(Wheel.TEXT["mark_tip_more"]) if bd.spells().size() > 1 else ""] if not main.touch_active else "Its button is on the right")
		var strained: String = Strain.words(main.profile, part, bd.strain_now()) if bd.strain_now() > 0.0 else ""  # (its strain, the one ladder's words: strain.gd)
		var exact := Charms.assay_pool(main, bd)  # (the Assayer's Scales: the pool and its use, exactly)
		tips.append([mr, "%s  (%s)" % [bd.display_name(), BondScript.PART_NAMES[part]],
			["%s: %s" % [bd.spell_name(), bd.spell_desc()],
			exact if exact != "" else "Its pool: %s  ·  %s" % [MarkUse.fill_words(bd.essence / maxf(bd.capacity(), 0.01)), "a cast is ready" if bd.essence >= bd.cost() else "not enough for a cast"],
			Charms.assay_used(main, part) if exact != "" else MarkUse.depth_words(main.profile, part) + ". " + String(MarkUse.TEXT["use_hint"]),
			strained,
			state,
			Abilities.fill(main, Abilities.TEXT["tip_all"])].filter(func(l): return String(l) != "")])
		mx += MARK_R * 2.0 + 8.0
	c.draw_set_transform_matrix(unit * mkx)
	mb.flush(c)
	if not main.touch_active:
		mx = x + MARK_R + 4.0
		for part in marks:
			var bd = p.bonds[part]
			var ready: bool = bd.essence >= bd.cost()
			UI.draw_key(c, Vector2(mx + 3.0, my + 3.0), _cast_key(part), 8, bd.color().lightened(0.2) if ready else DIM_TEXT)
			mx += MARK_R * 2.0 + 8.0
	_draw_facets(c, unit, view)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The facets on the climber's marks (facets.gd): a small flat chip each,
## under the left feed and out of the way, mark by mark (two marks to a row,
## a column for each type: Shape, Edge, Trigger; facets.gd chips gives each
## its row and column): its letters in the mark's colour, a full bar under a
## kept one (always on), a short dashed one under one for this climb.
## Hovered, it says what it does.
const POW_X := 16.0
const POW_Y := 194.0
const POW_W := 26.0
const POW_H := 21.0
const POW_ROW := 6  # chips to a row


func _draw_facets(c: CanvasItem, unit: Transform2D, view: Vector2) -> void:
	var held: Array = main.facets.chips() if main.get("facets") != null else []
	if held.is_empty():
		return
	var px := Layout.xform("hud.facets", view)
	var b := Draw.Batch.new()
	var spots: Array = []
	for i in held.size():
		var ch: Dictionary = held[i]
		var col: Color = ch["color"]
		var col_i := int(ch.get("col", i % POW_ROW))
		var row_i := int(ch.get("row", i / POW_ROW))
		var r := Rect2(POW_X + col_i * (POW_W + 4.0), POW_Y + row_i * (POW_H + 4.0), POW_W, POW_H)
		spots.append(r)
		b.rect(r, Color(UI.VOID, 0.74))
		b.rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(col, 0.95))
		if bool(ch["kept"]):
			b.rect(Rect2(r.position.x + 3.0, r.end.y - 4.0, r.size.x - 6.0, 2.0), col)  # (kept: a full bar)
		else:
			for k in 3:
				b.rect(Rect2(r.position.x + 5.0 + k * 6.0, r.end.y - 4.0, 4.0, 2.0), Color(col, 0.7))  # (this climb: dashes)
		tips.append([px * r, ch["name"], ch["lines"]])
	c.draw_set_transform_matrix(unit * px)
	b.flush(c)
	var f := UI.font("mono")
	for i in held.size():
		var r: Rect2 = spots[i]
		c.draw_string(f, Vector2(r.position.x, r.position.y + 13.5), String(held[i]["glyph"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color(held[i]["color"]).lightened(0.2))


## A facet's sign on its card: a flat ring in its mark's colour, its
## letters inside.
func _draw_facet_glyph(c: CanvasItem, glyph: String, col: Color, at: Vector2, r: float) -> void:
	c.draw_circle(at, r, Color(UI.VOID, 0.85))
	c.draw_arc(at, r, 0.0, TAU, 40, col, maxf(1.5, r * 0.12), true)
	var fs := int(r * 0.85)
	c.draw_string(UI.font("display"), at + Vector2(-r, fs * 0.36), glyph, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, col.lightened(0.15))


## The screen in HUD units (the HUD size setting divides it): what the HUD's
## corner elements are laid out on.
func hud_view() -> Vector2:
	return get_viewport_rect().size / hud_scale


## Your path's gem by the health bar: a glowing gem in its colour, a pip
## under it for each of the aura's steps. Returns the rect it covers (for its tooltip).
func _flow_gem_into(b, c: Vector2) -> Rect2:
	var path: String = main.profile.path
	var st: int = main.profile.flow_step()
	var col := Secret.color(path)
	UI.glow_into(b, c, 16.0, col, 1.1 + 0.15 * st)
	# Set in a gilt hexagonal bezel, like a jewel in a mount.
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 6:
		var d := Vector2.from_angle(-PI / 2.0 + TAU * i / 6.0)
		outer.append(c + d * 10.6)
		inner.append(c + d * 8.8)
	var back := PackedVector2Array()
	for v in outer:
		back.append(c + (v - c) * 1.18)
	UI.vgrad_into(b, back, Color(UI.OUTLINE, 0.9), Color(UI.OUTLINE, 0.9))
	UI.frame_into(b, outer, inner, UI.GILT_HI, UI.GILT_DEEP.lerp(UI.GILT, 0.35))
	UI.vgrad_into(b, inner, UI.STONE_2, UI.VOID)
	UI.gem_into(b, c, 7.0, col)
	# Its steps (the aura's: secret.gd STEPS): small gems on a gilt bar under it, lit as they're reached.
	var n: int = Secret.STEPS.size()
	var gap := 4.6
	var half := gap * float(n - 1) * 0.5
	b.rect(Rect2(c + Vector2(-half - 3.2, 13.2), Vector2(half * 2.0 + 6.4, 3.6)), Color(UI.OUTLINE, 0.9))
	b.rect(Rect2(c + Vector2(-half - 2.2, 14.4), Vector2(half * 2.0 + 4.4, 1.2)), Color(UI.GILT, 0.55))
	for i in n:
		var at := c + Vector2(-half + gap * i, 15.0)
		UI.diamond_into(b, at, 2.7, UI.OUTLINE)
		UI.diamond_into(b, at, 1.9, Secret.KINDS[path]["light"] if i < st else Color(col.darkened(0.5), 0.9))
	return Rect2(c - Vector2(12, 12), Vector2(24, 30))


func _flow_tip_lines() -> Array:
	var prof = main.profile
	var st: int = prof.flow_step()
	var out: Array = []
	for i in st:
		out.append("%d  %s" % [i + 1, Secret.STEP_TEXT[prof.path][i]])
	var need: float = Secret.next_need(prof.flow)
	out.append(Secret.TEXT["next"] % [int(prof.flow), int(ceil(need - prof.flow)), st + 1] if need > 0.0 else Secret.TEXT["full"] % int(prof.flow))
	return out


## The key (or controller button) that casts a part's mark.
func _cast_key(part: String) -> String:
	if main.pad_active:
		return Controls.pad_name(Controls.PART_PAD[part], main.pad_ps, true)
	return BondScript.Bonds.PART_KEYS[part]


func _use_key() -> String:
	if main.touch_active:
		return "Item"
	return Controls.pad_name("x", main.pad_ps, true) if main.pad_active else "G"


func _next_key() -> String:
	if main.touch_active:
		return "the arrow by Item"
	return "D-pad down" if main.pad_active else "T"


# --- this layer (fading bits and overlays) ---------------------------------------------

func _draw() -> void:
	top_redraws += 1
	var p = main.player
	if p == null or main.title_showing():
		return  # (the title screen covers everything)
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size

	if spot != "" and spot_rects.has(spot):
		# (the new opening's HUD hall: the part being named, framed in gold)
		var sr: Rect2 = spot_rects[spot]
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_rect(sr.grow(3.0 + 3.0 * pulse), Color(1.0, 0.86, 0.45, 0.35 + 0.4 * pulse), false, 3.0)
		draw_rect(sr.grow(1.0), Color(1.0, 0.95, 0.75, 0.9), false, 1.5)
	# Getting hurt flashes the screen edges red. (The darkness layer draws the vignette.)
	if main.hurt_flash > 0.0:
		draw_texture_rect(vignette, Rect2(Vector2.ZERO, size), false, Color(0.9, 0.08, 0.05, main.hurt_flash / 0.35))

	# The small fading bits are drawn at the HUD size setting, under the core.
	var real_size := size
	var hs := hud_scale
	size = real_size / hs
	var unit := Transform2D(0.0, Vector2(hs, hs), 0.0, Vector2.ZERO)
	draw_set_transform_matrix(unit)
	# The weapon row pops up under the weapon; the essence counter goes under
	# it (unless either is arranged elsewhere).
	var y := ROW_Y + SLOT + 8.0
	var own_place := Layout.moved("hud.weapon") or Layout.moved("hud.essence")
	if swap_t > 0.0:
		draw_set_transform_matrix(unit * Layout.xform("hud.weapon", size))
		var sh := _draw_swap(p, Vector2(BAR_X, y), font, _fade(swap_t, SWAP_SHOW)) + 6.0
		if not own_place:
			y += sh
	if essence_t > 0.0:
		draw_set_transform_matrix(unit * Layout.xform("hud.essence", size))
		_draw_essence(Vector2(BAR_X, y), font, _fade(essence_t, ESSENCE_SHOW))
	# The feed starts under the essence counter's row (kept free for it).
	var feed_top := y + (0.0 if own_place else 28.0)

	# Controls, top right.
	draw_set_transform_matrix(unit * Layout.xform("hud.hints", size))
	if main.touch_active:
		pass  # the touch buttons are labelled; no keyboard help needed
	elif show_help:
		_draw_help(size, font)
	elif hints_t > 0.0:
		_draw_screen_hints(size, font, _fade(hints_t, HINTS_SHOW))
	draw_set_transform_matrix(unit)
	if not main.gear_here.is_empty() and not main.camp_choosing and main.fade <= 0.0 and not main.overlay_showing() and not main.menu_open():
		_draw_gear_prompt(p, main.gear_here["rec"], size, font)
	if show_perf:
		_draw_perf(size, font)
	_draw_tip(font)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	size = real_size

	# The top-middle lane (one banner at a time, the status chips under it)
	# and the left feed (notices.gd). Nothing waits in the middle of the screen.
	_draw_lanes(real_size, feed_top)

	# A fall: its words across the middle (the end of a climb is a full-screen moment).
	var msg := ""
	var sub := ""
	if p.dead and not main.first_climb:
		# Back to the train in a moment, or at once (main.gd FALL_WAIT).
		msg = Lost.TEXT["fell"] % main.floor_num
		var left := maxi(1, ceili(main.ending.FALL_WAIT - maxf(main.ending.fall_t, 0.0)))
		var now: Array = Lost.TEXT["now"]
		sub = (Lost.TEXT["back"] % [main.best_floor, left]) + "  ·  " + _say(now[0], now[1], now[2])
	# What the fall took (main.fall_note, lost.gd), under the banner's words.
	var note: Array = main.fall_note.duplicate() if p.dead and not main.first_climb else []
	var paid_at := -1  # (the outfitter's pay for the climb, in gold, last)
	if p.dead and not main.first_climb and main.pay_line != "":
		paid_at = note.size()
		note.append(main.pay_line)
	var note_w := minf(size.x - 32.0, 760.0)
	var note_h := 0.0
	for line in note:
		note_h += font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, note_w, 17).y + 4.0
	if msg != "":
		var band := Rect2(0, size.y / 2.0 - 70.0, size.x, 90.0 + (note_h + 8.0 if note_h > 0.0 else 0.0))
		var db := Draw.Batch.new()
		db.rect(band, Color(UI.VOID, 0.3))
		UI.band_into(db, band, 1.0, UI.BLOOD if p.dead else UI.GILT, 0.7)
		db.flush(self)
		var col := Color(0.9, 0.3, 0.25) if p.dead else GOLD
		draw_string_outline(UI.font("display"), Vector2(0, band.position.y + 48), UI.title_case(msg), HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, 6, Color(0, 0, 0, 0.8))
		draw_string(UI.font("display"), Vector2(0, band.position.y + 48), UI.title_case(msg), HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, col)
		draw_string(font, Vector2(0, band.position.y + 74), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, TEXT)
		var ny := band.position.y + 100.0
		for i in note.size():
			var col_n := GOLD if i == paid_at else (Color(0.95, 0.72, 0.62) if i == 0 else Color(TEXT, 0.75))
			draw_multiline_string(font, Vector2((size.x - note_w) / 2.0, ny), note[i], HORIZONTAL_ALIGNMENT_CENTER, note_w, 17, -1, col_n)
			ny += font.get_multiline_string_size(note[i], HORIZONTAL_ALIGNMENT_CENTER, note_w, 17).y + 4.0

	# Between floors the screen fades to black.
	if main.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, main.fade))

	if not main.regard.is_empty():
		_draw_regard(size, font)
	if not main.victory.is_empty():
		_draw_victory(size, font)
	if main.choosing_tower and not main.on_train:
		_draw_tower_choice(size, font)
	if main.camp_choosing:
		_draw_camp_choice(size, font)
	_draw_quarry(p, size, font)
	_draw_stair_arrow(size, font)
	_draw_force(p, size, font)
	rings.queue_redraw()  # (the rings: _draw_rings, over the touch buttons)


## A paralyzed mark's button held (player.gd force_part): a flat warning
## across the upper middle, filling as the forced cast comes (mark_use.gd
## BURN "force_hold"): let go before it fills and nothing happens.
var force_rect := Rect2()


func _draw_force(p, size: Vector2, font: Font) -> void:
	force_rect = Rect2()
	if p.force_part == "" or p.force_t <= 0.0:
		return
	var k := clampf(p.force_t / maxf(float(MarkUse.BURN["force_hold"]), 0.01), 0.0, 1.0)
	var w := minf(size.x - 32.0, 520.0)
	var box := Rect2((size.x - w) * 0.5, size.y * 0.24, w, 78.0)
	force_rect = box
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 90.0)
	draw_rect(box, Color(UI.VOID, 0.82))
	draw_rect(box, Color(UI.BAD, pulse), false, 2.0)
	var title := String(MarkUse.TEXT["forcing"]) % String(BondScript.PART_NAMES[p.force_part]).to_upper()
	draw_string_outline(UI.font("display"), Vector2(box.position.x, box.position.y + 28.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 22, 5, Color(0, 0, 0, 0.8))
	draw_string(UI.font("display"), Vector2(box.position.x, box.position.y + 28.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 22, UI.BAD)
	draw_string(font, Vector2(box.position.x, box.position.y + 50.0), String(MarkUse.TEXT["forcing_sub"]) % int(MarkUse.BURN["dark_climbs"]), HORIZONTAL_ALIGNMENT_CENTER, w, 15, TEXT)
	var bar := Rect2(box.position.x + 20.0, box.position.y + 60.0, w - 40.0, 8.0)
	draw_rect(bar, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), UI.BAD)


## Swapping weapons: the three slots for a moment, the one in hand lit and named.
## Returns its height.
func _draw_swap(p, pos: Vector2, _font: Font, a: float) -> float:
	var have: Array = p.slots()
	var r := Rect2(pos, Vector2(16.0 + 40.0 * have.size(), 62))
	var b := Draw.Batch.new()
	UI.plate_into(b, r, a)
	for i in have.size():
		var id: String = have[i]
		var c := r.position + Vector2(28.0 + 40.0 * i, 22)
		var on: bool = id == p.weapon and id != ""
		UI.slot_into(b, Rect2(c - Vector2(14, 14), Vector2(28, 28)), on, Gear.color(id) if on else Color(0, 0, 0, 0), a)
		if id != "":
			Gear.icon_into(b, id, c, 10.0, Color(Gear.color(id), (1.0 if on else 0.45) * a))
		else:
			b.arc(c, 9.0, 0.0, TAU, 20, Color(UI.FAINT, 0.6 * a), 1.2)
	b.flush(self)
	for i in have.size():
		var c := r.position + Vector2(28.0 + 40.0 * i, 22)
		var on: bool = have[i] == p.weapon and have[i] != ""
		if not main.touch_active:
			draw_string(UI.font("mono"), c + Vector2(-13, -3), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(UI.GILT_HI if on else DIM_TEXT, a))
	UI.draw_label(self, Vector2(r.position.x, r.end.y - 7.0), Gear.display(p.weapon), 16, Color(TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	return r.size.y


## Essence gathered since the last stair (lost if you fall before it): gems and counts.
func _draw_essence(pos: Vector2, _font: Font, a: float) -> void:
	var held: Array = Essence.KINDS.keys().filter(func(k): return main.run_essence.get(k, 0.0) > 0.0)
	# Your path's unbanked flow leads, once its gem shows (secret.gd).
	var flow: bool = main.secrets.flow_shown() and main.run_flow >= 0.5
	if flow:
		held.push_front(main.profile.path)
	if held.is_empty():
		return
	var pill := Rect2(pos, Vector2(16.0 + 44.0 * held.size() + 62.0, 22))
	var gems := Draw.Batch.new()
	UI.plate_into(gems, pill, a)
	for gi in held.size():
		var col := Secret.color(held[gi]) if Secret.is_kind(held[gi]) else Essence.color(held[gi])
		if Secret.is_kind(held[gi]):
			UI.glow_into(gems, pos + Vector2(14 + 44.0 * gi, 11), 10.0, col, a)
		UI.gem_into(gems, pos + Vector2(14 + 44.0 * gi, 11), 5.0, Color(col, a))
	gems.flush(self)
	var ex := pos.x + 8.0
	for kind in held:
		var amount: float = main.run_flow if Secret.is_kind(kind) else main.run_essence[kind]
		draw_string(UI.font("mono"), Vector2(ex + 14, pos.y + 16), str(int(amount)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Secret.KINDS[kind]["light"] if Secret.is_kind(kind) else TEXT, a))
		ex += 44.0
	UI.draw_eyebrow(self, Vector2(ex + 2, pos.y + 15), "unbanked", Color(DIM_TEXT, a), 12)


## The keyboard (or controller) controls, top right (H, or the Controls setting).
func _draw_help(size: Vector2, font: Font) -> void:
	var help: Array = []
	var key_w := 0.0
	for row in Controls.HELP:
		var k: String = Controls.pad_text(row[2], main.pad_ps) if main.pad_active else row[1]
		if k == "-":
			continue
		help.append([k, row[0]])
		key_w = maxf(key_w, font.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
	# Wide enough for the longest line (each description fits), never off the screen.
	var desc_w := 0.0
	for h in help:
		desc_w = maxf(desc_w, font.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
	var title := "Press H to hide this list"
	desc_w = maxf(desc_w, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x - key_w - 10.0)
	var box_w := minf(key_w + desc_w + 34.0, size.x - 32.0)
	var box := Rect2(size.x - box_w - 16.0, 14, box_w, 38 + help.size() * 17)
	var pb := Draw.Batch.new()
	UI.plate_into(pb, box)
	pb.flush(self)
	draw_string(font, Vector2(box.position.x + 12, box.position.y + 22), title, HORIZONTAL_ALIGNMENT_LEFT, box_w - 24.0, 14, TEXT.darkened(0.25))
	var room := box_w - key_w - 34.0  # (a line still too long is cut at the plate's edge, not past it)
	for i in help.size():
		var row_y := box.position.y + 42 + i * 17
		draw_string(font, Vector2(box.position.x + 12, row_y), help[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GOLD)
		draw_string(font, Vector2(box.position.x + key_w + 22, row_y), help[i][1], HORIZONTAL_ALIGNMENT_LEFT, room, 14, TEXT)


## The dev readout (dev tools): frame rate, draw calls and what's in the room.
func _draw_perf(size: Vector2, font: Font) -> void:
	if perf_text.is_empty():
		return
	var w := 230.0
	var r := Rect2(size.x - w - 16.0, size.y - 22.0 - 15.0 * perf_text.size(), w, 12.0 + 15.0 * perf_text.size())
	if main.touch_active:
		r.position = Vector2(BAR_X, ROW_Y + SLOT + 74.0)  # (the buttons have the bottom right)
	draw_rect(r, Color(0, 0, 0, 0.6))
	for i in perf_text.size():
		draw_string(font, r.position + Vector2(8, 16 + 15 * i), perf_text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 1.0, 0.75))


## Top right, for the first seconds of a floor: the keys (or buttons) for the
## menu, climber screen and inventory.
func _draw_screen_hints(size: Vector2, font: Font, a := 1.0) -> void:
	var hints: Array = [["Esc", "{start}", "menu"], ["Tab", "{back}", "climber"], ["I", "D-pad up", "inventory"], ["H", "-", "keys"]]
	var parts: Array = []
	var w := 0.0
	var mono := UI.font("mono")
	for h in hints:
		var k: String = Controls.pad_text(h[1], main.pad_ps) if main.pad_active else h[0]
		if k == "-":
			continue
		parts.append([k, h[2]])
		w += maxf(mono.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 8.0, 15.0) + font.get_string_size(h[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 20.0
	var r := Rect2(size.x - 16.0 - w - 10.0, 12, w + 10.0, 26)
	var b := Draw.Batch.new()
	UI.plate_into(b, r, a)
	b.flush(self)
	# Each key on its badge, then what it opens.
	var x := r.position.x + 10.0
	for pt in parts:
		var kw: float = UI.draw_key(self, Vector2(x, 17), pt[0], 10, Color(GOLD, a)).x
		x += kw + 5.0
		draw_string(font, Vector2(x, 30), pt[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(DIM_TEXT, a))
		x += font.get_string_size(pt[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 15.0


## A weapon's key numbers, for its tooltip.
func _gear_tip(id: String, slot_i: int) -> Array:
	var lines: Array = []
	if slot_i < 3:
		var key := str(slot_i + 1)
		lines.append("Slot %s%s" % [key, "  ·  in hand" if id == main.player.weapon else "  ·  press %s to hold it" % key])
	for row in Gear.stats(main.player.weapon_rec() if id == main.player.weapon else id):
		lines.append("%s  %s" % [row[0], row[1]])
	lines.append("I: the inventory has everything you wear")
	return lines


## Hovering the mouse over a HUD slot or mark: a small card with what it is.
func _draw_tip(font: Font) -> void:
	if main.touch_active or main.pad_active or main.menu_open():
		return
	var m := get_local_mouse_position() / hud_scale
	for t in tips:
		var r: Rect2 = t[0]
		if not r.has_point(m):
			continue
		var lines: Array = t[2]
		# The Entity's comment on it, under its lines (the same for the same thing).
		var say := ""
		if not EntityNotes.HOVER.is_empty():
			say = String(EntityNotes.HOVER[posmod(hash(String(t[1]).get_slice(" ", 0)), EntityNotes.HOVER.size())])
		var w := UI.font("display").get_string_size(UI.title_case(t[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		for l in lines:
			w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
		w = maxf(w, font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
		var size := get_viewport_rect().size / hud_scale
		var box := Rect2(m + Vector2(16, 14), Vector2(w + 40.0, 26.0 + 16.0 * lines.size() + (17.0 if say != "" else 0.0)))
		box.position.x = minf(box.position.x, size.x - box.size.x - 6.0)
		if box.end.y > size.y - 6.0:
			box.position.y = m.y - box.size.y - 10.0
		box.size.y += 8.0
		draw_style_box(tip_box, box)
		# The Entity tells you what it is (its small face in the corner).
		Entity.draw_face(self, box.position + Vector2(box.size.x - 14.0, 15.0), 7.0, 0.0)
		UI.draw_label(self, box.position + Vector2(12, 20), t[1], 17, GOLD)
		# A gilt rule under the title, fading to the right.
		draw_polyline_colors(PackedVector2Array([box.position + Vector2(12, 27), box.position + Vector2(box.size.x - 30.0, 27)]), PackedColorArray([Color(UI.GILT, 0.7), Color(UI.GILT, 0.0)]), 1.0)
		for i in lines.size():
			draw_string(font, box.position + Vector2(12, 42 + 16 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)
		if say != "":
			draw_string(font, box.position + Vector2(12, 44 + 16 * lines.size()), say, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Entity.GLOW, 0.85))
		return


## Standing on gear you'd have to swap for: a card naming its slot and
## comparing it with what you wear there, and how to take it.
## A treasure at your feet with no room in your pack (it goes in by itself
## while there's room: floor_loot.gd update_gear_drops): its name, worth and
## what to do, flat.
func _draw_treasure_prompt(id, size: Vector2, font: Font) -> void:
	var w := 330.0
	var h := 88.0
	var r := Rect2(Vector2(BAR_X, size.y - h - 24.0), Vector2(w, h))
	if main.touch_active:
		r.position = Vector2(clampf(size.x * 0.5 - w - 10.0, 110.0, size.x), size.y - h - 12.0)
	draw_style_box(card_box, r)
	var col: Color = Gear.color(id)
	var rim: Color = Gear.rarity_color(id) if Gear.rarity(id) != "common" else col
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 4)), Color(rim, 0.85))
	UI.draw_eyebrow(self, r.position + Vector2(12, 20), "%s  ·  %s  ·  %s" % [Gear.TEXT["on_floor"], Treasure.TEXT["tag"], Gear.rarity_name(id)], DIM_TEXT, 14)
	Gear.draw_icon(self, id, r.position + Vector2(w - 26, 24), 11.0, col)
	UI.draw_label(self, r.position + Vector2(12, 39), Gear.display(id), 20, rim.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 50)
	draw_string(font, r.position + Vector2(12, 62), Treasure.TEXT["worth"] % Treasure.worth(id), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 14, TEXT)
	draw_string(font, r.position + Vector2(12, 80), Treasure.TEXT["pack_full"], HORIZONTAL_ALIGNMENT_LEFT, w - 24, 14, UI.BAD)


func _draw_gear_prompt(p, id, size: Vector2, font: Font) -> void:
	if Gear.is_treasure(id):
		_draw_treasure_prompt(id, size, font)
		return
	var slot_id := Gear.slot_of(id)
	var held = p.gear.get(p.slot_for(id), {})
	var has_held: bool = Gear.is_gear(held)
	var rows: Array = Gear.compare(id, held if has_held else ({} if slot_id != "armor" else ""), 6)
	var traits: Array = Gear.trait_lines(id)
	var w := 330.0
	var h := 86.0 + 17.0 * rows.size() + 14.0 * traits.size()
	# Bottom left (the middle of the screen is the fight's); on a phone,
	# bottom left of centre, clear of the buttons.
	var r := Rect2(Vector2(BAR_X, size.y - h - 24.0), Vector2(w, h))
	if main.touch_active:
		r.position = Vector2(clampf(size.x * 0.5 - w - 10.0, 110.0, size.x), size.y - h - 12.0)
	draw_style_box(card_box, r)
	var col: Color = Gear.color(id)
	var rim: Color = Gear.rarity_color(id) if Gear.rarity(id) != "common" else col
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 4)), Color(rim, 0.85))
	var head: String = "%s  ·  %s" % [Gear.TEXT["on_floor"], String(Gear.SLOT_NAMES.get(slot_id, slot_id))]
	if Gear.rarity(id) != "common":
		head += "  ·  " + Gear.rarity_name(id)
	UI.draw_eyebrow(self, r.position + Vector2(12, 20), head, DIM_TEXT, 14)
	Gear.draw_icon(self, id, r.position + Vector2(w - 26, 24), 11.0, col)
	UI.draw_label(self, r.position + Vector2(12, 39), Gear.display(id), 20, rim.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 50)
	for i in traits.size():
		draw_string(font, r.position + Vector2(12, 53 + 14 * i), traits[i][0], HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13, Color(traits[i][1], 0.95))
	var held_name: String = Gear.display(held) if has_held else (Gear.TEXT["none"] if slot_id == "armor" else Gear.TEXT["empty"])
	var x1 := r.position.x + 12.0
	var x2 := r.position.x + 128.0
	var x3 := r.position.x + 232.0
	var y := r.position.y + 58.0 + 14.0 * traits.size()
	draw_string(font, Vector2(x2, y), "this", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM_TEXT)
	draw_string(font, Vector2(x3, y), held_name.to_lower(), HORIZONTAL_ALIGNMENT_LEFT, w - (x3 - r.position.x) - 6.0, 13, DIM_TEXT)
	var arrows := Draw.Batch.new()
	for row in rows:
		y += 17.0
		draw_string(font, Vector2(x1, y), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)
		var better: int = row[3]
		var vcol := UI.GOOD if better > 0 else (UI.BAD if better < 0 else TEXT)
		draw_string(font, Vector2(x2, y), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, vcol)
		draw_string(font, Vector2(x3, y), row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM_TEXT)
		if better != 0:
			UI.arrow_into(arrows, Vector2(x2 - 8.0, y - 4.0), 3.5, better > 0, vcol)
	arrows.flush(self)
	var how: String = _say(Gear.TEXT["take_key"], Gear.TEXT["take_pad"], Gear.TEXT["take_tap"])
	if has_held:
		how += "  " + (Gear.TEXT["to_pack"] if p.pack_room() else Gear.TEXT["drops"]) % Gear.display(held)
	draw_string(font, Vector2(r.position.x, r.end.y - 8.0), how, HORIZONTAL_ALIGNMENT_CENTER, w, 14, GOLD)


## The Regard: the beast's eye opens on you, and your first mark takes hold.
func _draw_regard(size: Vector2, font: Font) -> void:
	var rg: Dictionary = main.regard
	if main.Fracture.active(rg):
		# First, the guardian's glimpse of the last fracture (fracture.gd), skippable.
		var gt := float(rg.get("gt", 0.0))
		main.Fracture.draw(self, size, font, gt, "")
		if gt > float(main.Fracture.GLIMPSE["skip_after"]) and gt <= float(main.Fracture.GLIMPSE["hold_at"]):
			main.StoryScenes.draw_continue(self, size, main, Time.get_ticks_msec() * 0.001)  # (it waits for this press: never a timer)
		return
	if main.StoryScenes.regard_active(rg):
		# Then, the first time, the three Makers show themselves (story_scenes.gd), skippable.
		var mt := float(rg.get("mt", 0.0))
		main.StoryScenes.draw_regard(self, size, font, mt, bool(rg.get("refused", false)), "", main.profile)
		if mt > float(main.StoryScenes.REGARD["skip_after"]) and mt <= float(main.StoryScenes.REGARD["hold_at"]):
			main.StoryScenes.draw_continue(self, size, main, Time.get_ticks_msec() * 0.001, false, maxf(size.y * 0.2 - 64.0, 30.0))  # (over the eye: the Makers fill the bottom)
		return
	if rg.get("refused", false):
		_draw_refused(size, font)
		return
	var t: float = rg["t"]
	var info: Dictionary = BondScript.Bonds.BONDS[rg["id"]]
	var col: Color = info["color"]
	var fell: bool = rg["fell"]
	var part_name: String = BondScript.PART_NAMES[rg["part"]]
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.03, _overlay_shade(rg, 0.96)))
	var c := Vector2(size.x / 2.0, size.y * 0.3)
	# The eye opens.
	var open := clampf((t - 0.4) / 1.2, 0.0, 1.0)
	open = open * open * (3.0 - 2.0 * open)
	var w := minf(size.x * 0.36, 300.0)
	var sm := size.y < 520.0  # (a small screen: everything a little tighter, so the words fit over the hint)
	var h := (70.0 if not sm else 46.0) * open
	# (the guardian's eye in its own tower's essence; the mark below in the bond's colour)
	var eye_col: Color = Essence.color(String(main.tower_data().get("essence", "air"))).lerp(col, 0.25)
	_regard_eye(c, w, h, open, eye_col, Vector2.ZERO, Color(1.0, 0.85, 0.5))
	# The mark takes hold beneath it: its own medallion (the HUD's), its ring
	# filling as it forms, with rays of its light (fewer and dimmer when faint).
	var mk := clampf((t - 1.6) / 1.0, 0.0, 1.0)
	if mk > 0.0:
		var mc := c + Vector2(0, 130 if not sm else 100)
		var grow := mk * mk * (3.0 - 2.0 * mk)
		var mb := Draw.Batch.new()
		mb.soft(mc, Vector2.ONE * 70.0 * grow, Color(col, (0.18 if fell else 0.32) * grow))
		var lines := 3 if fell else 6
		for i in lines:
			var a := -PI / 2.0 + TAU * float(i) / float(lines)
			mb.line(mc + Vector2.from_angle(a) * 28.0, mc + Vector2.from_angle(a) * (28.0 + 22.0 * grow), Color(col.lightened(0.3), (0.35 if fell else 0.7) * grow), 2.0)
		UI.medallion_into(mb, mc, 22.0 * grow, col, String(info.get("affinity", "")), mk, 0, 0.0, fell)
		mb.flush(self)
	var texts: Array = main.climb_shape.regard_lines(rg, info, part_name)  # (its words: climb_shape.gd TEXT)
	rg["lines_n"] = texts.size()  # (the press waits until the last line is in: main.gd regard_done)
	var title_a := clampf((t - 0.2) / 0.6, 0.0, 1.0)
	draw_string_outline(UI.font("display"), Vector2(0, size.y * 0.3 - (110 if not sm else 76)), "The Regard", HORIZONTAL_ALIGNMENT_CENTER, size.x, 42 if not sm else 30, 7, Color(0, 0, 0, 0.8 * title_a))
	draw_string(UI.font("display"), Vector2(0, size.y * 0.3 - (110 if not sm else 76)), "The Regard", HORIZONTAL_ALIGNMENT_CENTER, size.x, 42 if not sm else 30, Color(GOLD, title_a))
	var ty := size.y * 0.3 + (190.0 if not sm else 138.0)
	for i in texts.size():
		var a := clampf((t - 1.4 - i * 0.45) / 0.5, 0.0, 1.0)
		var tc := col.lightened(0.2) if i == 2 else TEXT
		draw_string(font, Vector2(0, ty), texts[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, (20 if i == 2 else 17) if not sm else (17 if i == 2 else 15), Color(tc, a))
		ty += 26.0 if not sm else 20.0
	_draw_regard_pay(size, font, ty, t - 1.4 - texts.size() * 0.45)
	if main.ending.regard_done():
		_regard_continue(size)


## The Regard's words wait for a press: the continue hint, saying what it
## leads to (climb_shape.gd regard_prompt: "to go on", "to begin your next climb").
func _regard_continue(size: Vector2) -> void:
	var what: String = main.climb_shape.regard_prompt(main.regard)
	what = what.substr(0, 1).to_upper() + what.substr(1) if what != "" else String(main.StoryScenes.TEXT["continue"])
	UI.draw_continue(self, size, what, main.StoryScenes.continue_keys(main), Time.get_ticks_msec() * 0.001, size.y - (30.0 if size.y >= 520.0 else 12.0), 16 if size.y >= 520.0 else 14)


## The guardian's eye at the Regard (and a refused one): an almond of
## shadowed white under a heavy lid, a shaded iris of `col` with fine
## striations, a beast's slit pupil that narrows as it opens fully, and a
## glint from the top-left. `look` turns the iris aside; `rim` is the lid's
## line. `h` is how far it's open (0 shut). One batch, one draw call.
func _regard_eye(c: Vector2, w: float, h: float, open: float, col: Color, look: Vector2, rim: Color) -> void:
	var b := Draw.Batch.new()
	b.soft(c, Vector2(w * 1.05, 40.0 + h * 1.4), Color(col, 0.1 * open))
	var lid := PackedVector2Array()
	for i in 33:
		var k := float(i) / 32.0
		lid.append(c + Vector2(lerpf(-w, w, k), -sin(PI * k) * h))
	for i in 33:
		var k := float(i) / 32.0
		lid.append(c + Vector2(lerpf(w, -w, k), sin(PI * k) * h))
	if h > 1.0:
		# The white: dusky at the corners and under the lid, palest low in the middle.
		b.polygon(lid, Color(0.13, 0.11, 0.1, 0.92 * open))
		var inner := PackedVector2Array()
		for p in lid:
			inner.append(c + (p - c) * Vector2(0.86, 0.72) + Vector2(0, h * 0.1))
		b.polygon(inner, Color(0.62, 0.55, 0.42, 0.32 * open))
		var iris := minf(52.0 * minf(1.0, open * 1.2), h * 0.95)
		if open > 0.2 and iris > 3.0:
			var ic := c + look
			b.disc(ic, iris + 1.6, Color(0.03, 0.025, 0.04, 0.9))
			b.disc(ic, iris, col.darkened(0.35))
			b.soft(ic + Vector2(iris * 0.08, iris * 0.12), Vector2.ONE * iris * 0.9, Color(col.lightened(0.35), 0.45))
			for i in 18:
				var a := TAU * float(i) / 18.0 + 0.1
				b.line(ic + Vector2.from_angle(a) * iris * 0.34, ic + Vector2.from_angle(a + 0.05) * iris * 0.9, Color(col.lightened(0.5), 0.22), 1.2)
			b.arc(ic, iris - 1.5, 0.0, TAU, 40, Color(col.darkened(0.65), 0.9), 3.0)
			var slit := iris * lerpf(0.3, 0.14, clampf((open - 0.6) / 0.4, 0.0, 1.0))
			b.oval(ic, Vector2(slit, iris * 0.7), 0.0, Color(0.02, 0.015, 0.03, 0.97))
			b.circle(ic + Vector2(-iris * 0.36, -iris * 0.4), maxf(1.5, iris * 0.11), Color(1, 1, 1, 0.8), 16)
			b.circle(ic + Vector2(iris * 0.3, iris * 0.34), maxf(1.0, iris * 0.05), Color(1, 1, 1, 0.35), 12)
		# The upper lid's shadow on the eye.
		var top := PackedVector2Array()
		for i in 33:
			top.append(lid[i] + Vector2(0, 3.5))
		b.polyline(top, Color(0.02, 0.015, 0.03, 0.55 * open), 6.0)
	b.polyline(lid + PackedVector2Array([lid[0]]), Color(rim, 0.8 * open + 0.1), 2.5)
	b.flush(self)


## Under the Regard's words: what the outfitter paid for the first climb
## (in gold), when there's room above the prompt.
func _draw_regard_pay(size: Vector2, font: Font, y: float, since: float) -> void:
	if main.pay_line == "" or y > size.y - 62.0:
		return
	var a := clampf(since / 0.5, 0.0, 1.0)
	draw_string(font, Vector2(0, y + 4.0), main.pay_line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(GOLD, a))


const UnboundData := preload("res://scripts/growth/unbound.gd")
const RAW_ESSENCE := Color(0.92, 0.9, 1.0)


## The Regard refused (a barrier broken on the first climb): the eye opens,
## looks you over, and turns away; no mark forms. Then the words.
func _draw_refused(size: Vector2, font: Font) -> void:
	var rg: Dictionary = main.regard
	var t: float = rg["t"]
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.03, _overlay_shade(rg, 0.96)))
	var c := Vector2(size.x / 2.0, size.y * 0.3)
	# The eye opens, then narrows and looks aside.
	var open := clampf((t - 0.4) / 1.0, 0.0, 1.0)
	open = open * open * (3.0 - 2.0 * open)
	var shut := clampf((t - 1.5) / 0.7, 0.0, 1.0)
	var w := minf(size.x * 0.36, 300.0)
	var sm := size.y < 520.0  # (a small screen: everything a little tighter, so the words fit over the hint)
	var h := (70.0 if not sm else 46.0) * open * (1.0 - 0.75 * shut)
	_regard_eye(c, w, h, open, Color(0.55, 0.52, 0.6), Vector2(w * 0.55 * shut, 0), Color(0.85, 0.82, 0.9))
	# Where a mark would grow: nothing takes hold; raw essence instead.
	var mk := clampf((t - 1.8) / 1.0, 0.0, 1.0)
	if mk > 0.0:
		var mc := c + Vector2(0, 130 if not sm else 100)
		draw_arc(mc, 18.0, 0.0, TAU, 32, Color(0.6, 0.58, 0.65, 0.5 * mk), 2.0, true)
		for i in 6:
			var a := float(i) * TAU / 6.0 + t * 0.6
			draw_circle(mc + Vector2.from_angle(a) * (6.0 + 8.0 * mk), 2.0, Color(RAW_ESSENCE, 0.7 * mk))
	var lines: Array = Array(rg.get("lines", UnboundData.TEXT["refused_lines"])).duplicate()  # (a slip with no mark has its own: climb_shape.gd)
	rg["lines_n"] = lines.size()  # (the press waits until the last line is in: main.gd regard_done)
	lines[1] = lines[1] % main.beast_name().capitalize()
	var title: String = UnboundData.TEXT["refused_title"]
	var title_a := clampf((t - 0.2) / 0.6, 0.0, 1.0)
	draw_string_outline(UI.font("display"), Vector2(0, size.y * 0.3 - (110 if not sm else 76)), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 40 if not sm else 30, 7, Color(0, 0, 0, 0.8 * title_a))
	draw_string(UI.font("display"), Vector2(0, size.y * 0.3 - (110 if not sm else 76)), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 40 if not sm else 30, Color(RAW_ESSENCE, title_a))
	var ty := size.y * 0.3 + (190.0 if not sm else 138.0)
	for i in lines.size():
		var a2 := clampf((t - 1.4 - i * 0.45) / 0.5, 0.0, 1.0)
		var tc := RAW_ESSENCE if i == 2 else TEXT
		draw_string(font, Vector2(0, ty), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, (20 if i == 2 else 17) if not sm else (17 if i == 2 else 15), Color(tc, a2))
		ty += 26.0 if not sm else 20.0
	_draw_regard_pay(size, font, ty, t - 1.4 - lines.size() * 0.45)
	if main.ending.regard_done():
		_regard_continue(size)


# --- choosing a tower --------------------------------------------------------------

const TowersData := preload("res://scripts/climb/towers.gd")
const Vessel := preload("res://scripts/items/vessel.gd")


## Room kept above the tower cards for the title and its line.
const TOWER_HEAD := 78.0


func tower_card_rect(i: int, size: Vector2) -> Rect2:
	var total := TowersData.ORDER.size()
	var rows := 2 if total > 4 else 1
	var n := int(ceil(float(total) / rows))  # cards per row
	var w := minf(260.0, (size.x - 40.0 - 16.0 * (n - 1)) / n)
	var h := 230.0 if rows == 1 else minf(160.0, (size.y - 170.0) / 2.0)
	# (a short screen: the cards take the height there is under the title)
	if rows > 1:
		h = clampf((size.y - TOWER_HEAD - 8.0 - 12.0 * (rows - 1)) / rows, h, 160.0)
	var x0 := (size.x - (w * n + 16.0 * (n - 1))) / 2.0
	var row := i / n
	var col := i % n
	var top := maxf(size.y * 0.5 - (h * rows + 12.0 * (rows - 1)) * 0.5 + 30.0, TOWER_HEAD)
	return Rect2(Vector2(x0 + col * (w + 16.0), top + row * (h + 12.0)), Vector2(w, h))


## Which tower card is under a point on screen (-1 for none).
func tower_card_at(pos: Vector2) -> int:
	var size := get_viewport_rect().size
	for i in TowersData.ORDER.size():
		if tower_card_rect(i, size).has_point(pos):
			return i
	return -1


func _unhandled_input(event: InputEvent) -> void:
	# The mouse over a card highlights it, like the arrow keys do.
	if main != null and event is InputEventMouseMotion and (main.choosing_tower or main.camp_choosing):
		var at := get_local_mouse_position()
		var over := tower_card_at(at) if main.choosing_tower else camp_card_at(at)
		if over >= 0:
			main.card_focus = over
	if main != null and main.choosing_tower and not main.on_train and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := tower_card_at(get_local_mouse_position())
		if i >= 0:
			main.choose_tower(TowersData.ORDER[i])
	elif main != null and main.camp_choosing and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := camp_card_at(get_local_mouse_position())
		if i >= 0:
			main.cards.choose_camp(i)


func _draw_tower_choice(size: Vector2, font: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.03, 0.88))
	var title := "CHOOSE A TOWER"
	var top_y := tower_card_rect(0, size).position.y
	draw_string_outline(UI.font("display"), Vector2(0, top_y - 46.0), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, 6, Color(0, 0, 0, 0.8))
	draw_string(UI.font("display"), Vector2(0, top_y - 46.0), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, GOLD)
	var sub := "Each tower's monsters and essence shape the marks you'll form."
	draw_string(font, Vector2(0, top_y - 20.0), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, DIM_TEXT)
	for i in TowersData.ORDER.size():
		var id: String = TowersData.ORDER[i]
		var t: Dictionary = TowersData.TOWERS[id]
		var r := tower_card_rect(i, size)
		var ec := Essence.color(t["essence"])
		var last: bool = id == main.profile.last_tower
		var box := card_box_on if last else card_box
		draw_style_box(box, r)
		var focused := _card_focused(i)
		if focused:
			_draw_card_focus(r)
		draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 5)), Color(t["torch"], 0.7))
		var x := r.position.x + 14.0
		var y := r.position.y + 34.0
		var narrow := r.size.x < 200.0 or r.size.y < 200.0  # many cards, or a phone
		UI.draw_label(self, Vector2(x, y), t["short"] if narrow else t["name"], 22, TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28.0)
		y += 24.0
		draw_circle(Vector2(x + 6, y - 5), 6.0, ec)
		draw_string(font, Vector2(x + 18, y), "%s essence" % Essence.display(t["essence"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ec)
		y += 18.0
		var room := int((r.end.y - 30.0 - (y + 4.0)) / (15.0 if narrow else 17.0)) + 1  # (as many lines as fit above the hint)
		if room > 0:
			draw_multiline_string(font, Vector2(x, y + 4), t["blurb"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28.0, 13 if narrow else 15, mini(room, 4 if r.size.y < 200.0 else 7), DIM_TEXT)
		var hint := _card_hint(i)
		draw_string(font, Vector2(r.position.x, r.end.y - 14.0), hint, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, GOLD if last or focused else DIM_TEXT)


# --- the wheels: hold to choose, tap to use (wheel.gd) ------------------------------

## The wheel's size (view px at full size): its options sit on a circle this
## big, the disc's rim WHEEL_RIM further out; under it (WHEEL_CAPTION tall,
## WHEEL_CAPTION_W wide), the pointed option's name, what it does (up to
## three lines, its letters smaller for a long one) and the hint.
var _wheel_shown := false  # the wheel is open (its bloom counts from when it opened: anim.gd "ui")
var _wheel_ms := 0
const WHEEL_R := 78.0
const WHEEL_RIM := 36.0
const WHEEL_CAPTION := 96.0
const WHEEL_CAPTION_W := 400.0
const WHEEL_TEXT_SIZES := [14, 13, 12, 11]
const WHEEL_TEXT_LINES := 3

## The open wheel (if any), on its own node over the touch buttons. The
## node sits at the wheel's centre, scaled to fit the screen (so the layout
## audit sees its words where they are).
func _draw_rings() -> void:
	var p = main.player
	if p == null or main.title_showing():
		return
	if not (p.pick_open or p.ring_open):
		_wheel_shown = false
	if p.pick_open:
		_draw_spell_ring(p, rings)
	if p.ring_open:
		_draw_item_ring(p, rings)


## Where the open wheel sits and how big it's drawn: [centre (screen px),
## scale]. Arranged (Arrange mode's "Item and spell wheel", layout.gd
## "hud.wheel"), at its box and its size; else around the climber, or on a
## phone beside the thumb that holds its button (never under it). Always on
## screen with its words: on a short screen it's drawn smaller.
func wheel_spot() -> Array:
	var view := get_viewport_rect().size
	var outer := WHEEL_R + WHEEL_RIM
	var cap := WHEEL_CAPTION
	var fit := minf(1.0, minf((view.y - 16.0) / (2.0 * outer + cap), (view.x - 16.0) / maxf(2.0 * outer, WHEEL_CAPTION_W)))
	var k := fit
	var c: Vector2
	if Layout.moved("hud.wheel"):
		var box := Layout.box("hud.wheel", view)
		k = minf(box.size.x / (2.0 * outer), fit)
		c = box.get_center()
	elif main.touch_active:
		c = Nav.ring_center(main.pick_anchor, outer * k, view, RING_THUMB, cap * k)
	else:
		var p = main.player
		c = p.get_global_transform_with_canvas().origin if p != null else view * 0.5
	# (wholly on screen, the words under it included)
	var lo := Vector2(maxf(outer, WHEEL_CAPTION_W * 0.5) * k + 8.0, outer * k + 8.0)
	var hi := Vector2(view.x - lo.x, view.y - (outer + cap) * k - 8.0)
	c = Vector2(clampf(c.x, lo.x, maxf(lo.x, hi.x)), clampf(c.y, lo.y, maxf(lo.y, hi.y)))
	return [c, k]


## Where an option of the open wheel is on screen (`i` of `n`: the first at
## the top, clockwise): what a finger slides onto.
func wheel_option_pos(i: int, n: int) -> Vector2:
	var spot := wheel_spot()
	return Vector2(spot[0]) + Vector2.from_angle(-PI / 2.0 + TAU * i / maxf(1.0, n)) * WHEEL_R * float(spot[1])


## Puts the rings node at the wheel's centre and scale.
func _place_wheel() -> void:
	var spot := wheel_spot()
	rings.position = spot[0]
	# It blooms open: a quick swell from a little smaller (real time: the game slows while it's open).
	var now := Time.get_ticks_msec()
	if not _wheel_shown:
		_wheel_shown = true
		_wheel_ms = now
	var k := clampf(float(now - _wheel_ms) / 1000.0 / maxf(Anim.num("ui", "wheel_bloom"), 0.01), 0.0, 1.0)
	k = 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k)
	rings.scale = Vector2.ONE * float(spot[1]) * lerpf(Anim.num("ui", "wheel_from"), 1.0, k)


## The wheel of a mark's spells: each spell in a medallion with its bond's
## emblem and its name, its cost as a gem; the one on the button pinned;
## the pointed one named and described under the wheel, with the hint.
func _draw_spell_ring(p, ci: CanvasItem) -> void:
	var b = p.bonds.get(p.pick_part)
	if b == null:
		return
	var known: Array = b.spells()
	_place_wheel()
	var col: Color = b.color()
	var aff: String = b.data()["affinity"]
	var opts: Array = []
	for i in known.size():
		var sp: Dictionary = known[i]
		var cost := int(round(b.spell_cost(sp)))
		opts.append({"name": sp["name"], "col": col, "gems": [[col, cost]] if cost > 0 else [], "cur": i == b.selected,
			"icon": func(bt, at: Vector2, s: float, ic: Color): UI.emblem_into(bt, at, s, aff, ic, 1.0)})
	UI.draw_wheel(ci, Vector2.ZERO, WHEEL_R, opts, p.pick_index, col, get_viewport_rect().size)
	if p.pick_index >= 0 and p.pick_index < known.size():
		var sp: Dictionary = known[p.pick_index]
		var desc := String(sp["desc"])
		_wheel_caption(ci, sp["name"], desc.left(1).to_upper() + desc.substr(1), col, Wheel.hint("spell", p.pick_index == b.selected))


## The belt wheel: every item on the belt (whatever it holds) in a medallion
## with its icon, its name and how many you carry; the current one pinned;
## the pointed one named and described under the wheel, with the hint.
func _draw_item_ring(p, ci: CanvasItem) -> void:
	var have: Array = p.carried()
	if have.is_empty():
		return
	_place_wheel()
	var cur: String = p.selected_item()
	var opts: Array = []
	for id in have:
		opts.append({"name": Items.item_name(id), "col": Items.color(id), "badge": str(p.item_count(id)), "cur": id == cur,
			"icon": func(bt, at: Vector2, s: float, _ic: Color): Items.icon_into(bt, id, at, s * 1.05)})
	UI.draw_wheel(ci, Vector2.ZERO, WHEEL_R, opts, p.ring_index, UI.GILT, get_viewport_rect().size)
	if p.ring_index >= 0 and p.ring_index < have.size():
		var id: String = have[p.ring_index]
		var d: Dictionary = Items.info(id)
		var words := _sentence(String(d.get("desc", "")))
		_wheel_caption(ci, Items.item_name(id), words, Items.color(id), Wheel.hint("item", id == cur))


## Under the wheel: the pointed option's name and words, then the hint
## ("Let go to choose it...") with the keys in use.
func _wheel_caption(ci: CanvasItem, title: String, text: String, col: Color, hint: String) -> void:
	var top := WHEEL_R + WHEEL_RIM + 20.0
	var body := UI.font("body")
	# (the biggest letters that fit it in three lines)
	var size: int = WHEEL_TEXT_SIZES[-1]
	var lines := WHEEL_TEXT_LINES
	for fs in WHEEL_TEXT_SIZES:
		var n := int(round(body.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WHEEL_CAPTION_W, fs).y / maxf(body.get_height(fs), 1.0)))
		if n <= WHEEL_TEXT_LINES:
			size = fs
			lines = maxi(n, 1)
			break
	UI.draw_wheel_caption(ci, 0.0, top, WHEEL_CAPTION_W, title, text, col, size, WHEEL_TEXT_LINES)
	if hint == "":
		return
	var mode := "touch" if main.touch_active else ("pad" if main.pad_active else "keys")
	var words := Entity.fill_keys(hint, mode, main.pad_ps)
	var y := top + 20.0 + body.get_height(size) * (lines if text != "" else 0) + 2.0
	var f := UI.font("body")
	ci.draw_string_outline(f, Vector2(-WHEEL_CAPTION_W * 0.5, y), words, HORIZONTAL_ALIGNMENT_CENTER, WHEEL_CAPTION_W, 13, 4, Color(0, 0, 0, 0.85))
	UI.draw_text(ci, f, Vector2(-WHEEL_CAPTION_W * 0.5, y), words, HORIZONTAL_ALIGNMENT_CENTER, WHEEL_CAPTION_W, 13, Color(UI.GILT_HI, 0.92))


## Hunter's Quarry: the last foe you struck is always marked, and an arrow at
## the screen edge points to it when it's out of sight.
func _draw_quarry(p, size: Vector2, _font: Font) -> void:
	if not p.has_bond("hunter") or p.quarry == null or not is_instance_valid(p.quarry) or p.quarry.dead:
		return
	var at: Vector2 = p.quarry.get_global_transform_with_canvas().origin
	var col := Color(0.85, 0.63, 0.42)
	var inner := Rect2(Vector2(24, 24), size - Vector2(48, 48))
	if inner.has_point(at):
		var top := at + Vector2(0, -p.quarry.radius * 1.6 - 14.0)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-6, -8), top + Vector2(6, -8), top]), Color(col, 0.9))
	else:
		var center := size / 2.0
		var dir := (at - center).normalized()
		var edge := Vector2(clampf(at.x, inner.position.x, inner.end.x), clampf(at.y, inner.position.y, inner.end.y))
		var side := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([edge + dir * 10.0, edge - dir * 6.0 + side * 8.0, edge - dir * 6.0 - side * 8.0]), Color(col, 0.9))


# --- bosses ------------------------------------------------------------------------

## A beast's health, as a long bar under the floor counter.
## The floor's task on the HUD (objective.gd): a short line ("Braziers lit 2
## of 4"), "" for none.
func goal_line() -> String:
	if main.get("objective") == null or main.climbing or main.in_camp or _in_pocket():
		return ""
	return main.objective.status_line()


## True while a pocket dimension holds the climber (portals.gd): the floor's
## task line and its edge arrow wait outside with the floor.
func _in_pocket() -> bool:
	return main.get("portals") != null and is_instance_valid(main.portals) and main.portals.in_pocket()


var goal_rect := Rect2()  # the top lane's stack as last drawn (screen px): the stair arrow keeps off it
var arrow_rect := Rect2()  # the edge arrow and its label as last drawn (screen px): words in the world fade under it (fx.gd)


## Where the arrow at the screen's edge points: the floor's task's nearest
## piece while the stair is warded, then the stair once it opens. [pos, label] or [].
func arrow_goal() -> Array:
	if main.player == null or main.climbing or main.camp_choosing or _in_pocket():
		return []  # (in a pocket the floor waits: its task and stair aren't the way)
	if main.get("objective") != null and main.ward and main.objective.active():
		return main.objective.arrow_target()
	if main.stair_open:
		return [main.stair_pos, "Stair"]
	return []


## Rooms floors are bigger than the screen: an arrow at the screen edge
## points the way to the task's next piece, then to the open stair.
func _draw_stair_arrow(size: Vector2, _font: Font) -> void:
	arrow_rect = Rect2()
	var goal := arrow_goal()
	if goal.is_empty():
		return
	var sp: Vector2 = main.get_viewport().get_canvas_transform() * Vector2(goal[0])
	var margin := 40.0
	if Rect2(Vector2.ZERO, size).grow(-margin).has_point(sp):
		return
	var spot := stair_arrow_spot(size, sp)
	var at: Vector2 = spot[0]
	var d: Vector2 = spot[1]
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)
	var tip := at + d * 14.0
	# A gilt arrowhead, outlined and lit along one side, with a stud behind it.
	var side := d.orthogonal()
	var head := PackedVector2Array([tip, at - d * 8.0 + side * 10.0, at - d * 3.0, at - d * 8.0 - side * 10.0])
	var b := Draw.Batch.new()
	UI.glow_into(b, at, 22.0, UI.GILT, 0.6 * pulse)
	b.poly(head, Color(UI.GILT_DEEP.lerp(UI.GILT, 0.6), 0.6 + 0.4 * pulse), 1.4)
	b.polygon(PackedVector2Array([tip, at - d * 8.0 + side * 10.0, at - d * 3.0]), Color(UI.GILT_HI, 0.55 + 0.45 * pulse))
	UI.diamond_into(b, at - d * 13.0, 3.4, UI.OUTLINE)
	UI.diamond_into(b, at - d * 13.0, 2.2, Color(UI.GILT_HI, pulse))
	b.flush(self)
	var label: String = goal[1]
	var lw := UI.font("display").get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	# (beside the arrow, never under it: a long name steps farther in from a side edge)
	var lc := at - d * (28.0 + lw * 0.5 * absf(d.x))
	lc.x = clampf(lc.x, lw * 0.5 + 6.0, size.x - lw * 0.5 - 6.0)
	UI.draw_label(self, lc + Vector2(-lw * 0.5, 4), label, 16, Color(1.0, 0.85, 0.5, pulse), HORIZONTAL_ALIGNMENT_LEFT, -1, 3, Color(0, 0, 0, 0.7))
	arrow_rect = Rect2(at - Vector2(16, 16), Vector2(32, 32)).merge(Rect2(lc + Vector2(-lw * 0.5, -12.0), Vector2(lw, 20.0)))


## Where the stair arrow sits and which way it points ([at, dir]) for a
## stair at screen point `sp`. It rides the edge of its ring (layout.gd
## "hud.stair": by default the screen less a margin, and below the floor
## counter and stair line at the top), on the line from the screen's centre
## (or the ring's) to the stair. With touch controls it slides along the ring
## until it's clear of every touch button (a phone's Jump, Attack...).
func stair_arrow_spot(size: Vector2, sp: Vector2) -> Array:
	var ring := Layout.box("hud.stair", size)
	var center := size * 0.5
	if not ring.has_point(center):
		center = ring.get_center()
	var d := (sp - center).normalized()
	var reach_x: float = (ring.end.x - center.x) if d.x > 0.0 else (center.x - ring.position.x)
	var reach_y: float = (ring.end.y - center.y) if d.y > 0.0 else (center.y - ring.position.y)
	var at := center + d * minf(reach_x / maxf(absf(d.x), 0.001), reach_y / maxf(absf(d.y), 0.001))
	# Clear of the touch buttons, and of the floor task's line at the top.
	var keep: Array = touch_keep_out(size) if main.touch_active else []
	# (...and of the top lane's stack, and the Entity's sphere and bubble)
	var off: Array = [goal_rect]
	if main.get("entity") != null and main.entity != null:
		off.append_array([main.entity.rect, main.entity.orb_rect, main.entity.panel_rect])
	for r in off:
		if r.has_area():
			# (a row of circles along its longer side)
			var wide: bool = r.size.x >= r.size.y
			var thick := maxf(minf(r.size.x, r.size.y), 20.0)
			var n := maxi(1, ceili(maxf(r.size.x, r.size.y) / thick))
			for k in n:
				var c: Vector2 = r.position + (Vector2(r.size.x * (k + 0.5) / n, r.size.y * 0.5) if wide else Vector2(r.size.x * 0.5, r.size.y * (k + 0.5) / n))
				keep.append([c, thick * 0.5 + 6.0])
	if keep.is_empty():
		return [at, d]
	if _arrow_clear(at, d, keep):
		return [at, d]
	var per := 2.0 * (ring.size.x + ring.size.y)
	var s0 := _ring_param(ring, at)
	var step := 6.0
	for k in range(1, int(per / step / 2.0) + 1):
		for sgn in [1.0, -1.0]:
			var q := _ring_point(ring, s0 + sgn * k * step)
			var dq := (sp - q).normalized() if sp.distance_to(q) > 1.0 else d
			if _arrow_clear(q, dq, keep):
				return [q, dq]
	return [at, d]


## The touch buttons as circles [centre, radius] (those on screen now, else
## every button of the touch arrangement).
func touch_keep_out(size: Vector2) -> Array:
	var out: Array = []
	var t = main.get("touch")
	if t != null and not t.buttons.is_empty():
		for b in t.buttons:
			out.append([b["c"], float(b["r"])])
		return out
	for row in Layout.TOUCH:
		var r := Layout.box("touch." + String(row[0]), size)
		out.append([r.get_center(), r.size.x * 0.5])
	return out


## The arrow (its glow and head) and its "Stair" label stay this far from a button.
const STAIR_ARROW_CLEAR := 26.0
const STAIR_LABEL_CLEAR := 24.0


func _arrow_clear(at: Vector2, d: Vector2, keep: Array) -> bool:
	var label := at - d * 28.0 + Vector2(0, -2)
	for c in keep:
		var r := float(c[1])
		if at.distance_to(c[0]) < r + STAIR_ARROW_CLEAR or label.distance_to(c[0]) < r + STAIR_LABEL_CLEAR:
			return false
	return true


## A point on the ring's edge, `s` along it clockwise from its top-left corner.
func _ring_point(ring: Rect2, s: float) -> Vector2:
	var w := ring.size.x
	var h := ring.size.y
	s = fposmod(s, 2.0 * (w + h))
	if s < w:
		return ring.position + Vector2(s, 0)
	if s < w + h:
		return Vector2(ring.end.x, ring.position.y + s - w)
	if s < 2.0 * w + h:
		return Vector2(ring.end.x - (s - w - h), ring.end.y)
	return Vector2(ring.position.x, ring.end.y - (s - 2.0 * w - h))


## How far along the ring's edge (as _ring_point) a point on it is.
func _ring_param(ring: Rect2, at: Vector2) -> float:
	var w := ring.size.x
	var h := ring.size.y
	var edges := [absf(at.y - ring.position.y), absf(at.x - ring.end.x), absf(at.y - ring.end.y), absf(at.x - ring.position.x)]
	var e: int = edges.find(edges.min())
	match e:
		0:
			return at.x - ring.position.x
		1:
			return w + at.y - ring.position.y
		2:
			return w + h + ring.end.x - at.x
	return 2.0 * w + h + ring.end.y - at.y


# --- the top-middle lane and the left feed (notices.gd) ---------------------------------

var _boss_trail := 1.0  # the beast bar's lingering chunk
var _boss_seen = null
var _boss_t := 0


## True while the lane and the feed may show: in play, not under a card
## screen, the Regard or the black between floors.
func lanes_on() -> bool:
	return main.player != null and not main.overlay_showing() and not main.camp_choosing \
		and not (main.choosing_tower and not main.on_train) and not (main.player.dead and not main.first_climb)


## Where the top right begins (HUD units): the phone's Bag, Climber, Menu and
## fullscreen buttons, or a computer's key hints. The lane stays left of it.
## `band`: how far down the lane reaches there (HUD units). On a phone any
## button on the right whose top is above that counts too (Swap, a cast
## button), so nothing in the lane ever lies under one.
func top_right_edge(view: Vector2, band := LANE_BANNER_BAND) -> float:
	var hs := hud_scale
	if main.touch_active:
		var x := view.x
		var t = main.get("touch")
		if t != null:
			if t.buttons.is_empty():
				t._layout()
			for b in t.buttons:
				var c: Vector2 = b["c"]
				if b["id"] in t.TOP_BAR or (c.x > view.x * hs * 0.5 and c.y - float(b["r"]) < band * hs):
					x = minf(x, (c.x - float(b["r"])) / hs)
		return x
	return Layout.box("hud.hints", view).position.x


## How far down the lane's banner reaches (HUD units), and its status chips
## under it: what bounds each on the right (top_right_edge).
const LANE_BANNER_BAND := 64.0
const LANE_CHIPS_BAND := 136.0


## Where the lane may begin (HUD units): right of the corner's bars, slots
## and marks, and of the essence counter under them.
func lane_left(real_size: Vector2) -> float:
	var hs := hud_scale
	var e := Layout.box("hud.essence", real_size / hs)
	return maxf(_corner_box(real_size).end.x / hs, e.end.x)


## Where a beast is on the screen (HUD units): its body, wings and head
## (drawn well past its radius, more above it than below), for its bar and
## the banner to keep off it (notices.gd).
func beast_rect(e) -> Rect2:
	if not is_instance_valid(e) or main.get_viewport() == null:
		return Rect2()
	var r: float = e.radius
	var world := Rect2(e.global_position - Vector2(r * 1.7, r * 2.3), Vector2(r * 3.4, r * 3.4))
	var xf: Transform2D = main.get_viewport().get_canvas_transform()
	var s := Rect2(xf * world.position, xf.basis_xform(world.size))
	return Rect2(s.position / hud_scale, s.size / hud_scale)


## How far aside a beast's bar may slide to keep off the beast (HUD units,
## x from..to): the top's free span between the corner and the buttons on
## the right (on a phone, where the bar is first in the lane, the top row's).
func _beast_bar_room() -> Vector2:
	var real := get_viewport_rect().size
	var view := real / hud_scale
	var short: bool = view.y < main.notices.SHORT_VIEW
	return Vector2(lane_left(real) + 8.0, top_right_edge(view, LANE_BANNER_BAND if short else LANE_CHIPS_BAND) - 10.0)


## The status chips, most pressing first: single lines under the banner
## (notices.gd draws the first few). Each is {id, text, color, edge} and
## maybe {gauge, gauge_color, trail, tall, pulse, alpha}.
func status_chips() -> Array:
	var out: Array = []
	var p = main.player
	if p == null or main.fade > 0.0 or not lanes_on():
		return out
	var N: Dictionary = main.notices.TEXT
	# A beast: its name and its health.
	for e in main.enemies():
		if not e.is_boss():
			continue
		var name: String = UI.titled(main.beast_name())
		if e.shade:  # the Proving's shadow of the beast
			name = UI.titled(String(main.proving.TEXT["shadow_bar"]) % main.beast_name())
		var k := clampf(e.hp / e.max_hp, 0.0, 1.0)
		# The chunk just lost lingers, then drains down to it.
		var now := Time.get_ticks_msec()
		var dt := clampf((now - _boss_t) / 1000.0, 0.0, 0.1)
		_boss_t = now
		if e != _boss_seen:
			_boss_seen = e
			_boss_trail = k
		_boss_trail = k if _boss_trail < k else move_toward(_boss_trail, k, dt * 0.35)
		# (its bar keeps off the beast: first in the lane on a phone, aside of it when it's under: notices.gd)
		out.append({"id": "beast", "text": name, "tall": true, "gauge": k, "trail": _boss_trail, "top": true, "avoid": beast_rect(e), "room": _beast_bar_room(),
			"gauge_color": Color(0.62, 0.42, 0.9) if e.shade else Color(0.86, 0.26, 0.2),
			"color": Color(0.85, 0.78, 1.0) if e.shade else UI.GILT_HI, "edge": UI.GILT})
		break
	if main.get("proving") != null:
		var strip: Dictionary = main.proving.strip_chip()  # (floor 6: the Proving's stages, the one you're in lit)
		if not strip.is_empty():
			out.append(strip)
	out.append_array(state_chips())
	if main.rivals != null:
		out.append_array(main.rivals.chips())  # (a rival in a duel, or the one beside you: rivals.gd)
	if main.get("contracts") != null:
		out.append_array(main.contracts.chips())  # (the Noble's contracts held, how each is going: contracts.gd)
	# The Warden's question (pockets.gd "warden"): its champion's health, its
	# rule kept or broken, the wave and the clock.
	if main.get("pockets") != null:
		var st: Dictionary = main.pockets.status()
		if not st.is_empty():
			var champ = st.get("champ")
			if champ != null:
				out.append({"id": "champion", "text": UI.title_case(String(main.pockets.TEXT["champion"]).trim_prefix("The ")), "gauge": clampf(champ.hp / champ.max_hp, 0.0, 1.0),
					"gauge_color": Color(0.95, 0.72, 0.3), "color": GOLD, "edge": UI.GILT})
			if not (champ != null and st["line"] == ""):
				var head: String = UI.title_case(st["title"])
				if not st["ok"]:
					head = String(N["broken"]) % head
				if st["line"] != "":
					head = String(N["status"]) % [head, st["line"]]
				var wc := GOLD if st["ok"] else Color(0.95, 0.5, 0.42)
				out.append({"id": "warden", "text": head, "color": wc, "edge": wc})
	# In a pocket dimension (pockets.gd): its name, how far along, the way back.
	if main.get("pockets") != null:
		out.append_array(main.pockets.chips())
	# Shut in a lock-in room (doors.gd): how many foes are left.
	var ls: Dictionary = main.door_view.lock_status() if main.door_view != null else {}
	if not ls.is_empty():
		out.append({"id": "doors", "text": String(N["status"]) % [UI.title_case(String(main.door_view.LOCK_TEXT["status"])), main.door_view.LOCK_TEXT["left"] % int(ls["left"])],
			"color": Color(0.95, 0.62, 0.5), "edge": UI.BLOOD})
	# A scenario's own line (scenarios.gd).
	if main.get("scenarios") != null:
		var sc: Dictionary = main.scenarios.status()
		if not sc.is_empty():
			out.append({"id": "scenario", "text": String(N["status"]) % [UI.title_case(String(sc["title"])), sc["line"]], "color": Color(0.95, 0.9, 0.8), "edge": UI.GILT})
	# A puzzle whose wrong answer brought hunters (puzzle.gd).
	if main.puzzle != null and main.puzzle.get("locked") and main.puzzle._near():
		out.append({"id": "puzzle", "text": String(main.puzzle.TEXT["locked"]), "color": UI.BAD, "edge": UI.BLOOD})
	# A station's drill or bout (arena.gd), and the practice room's hint.
	if main.get("arena") != null and main.arena.on and not (main.arena.tut != null and main.arena.done):  # (a played phase's result stands alone: arena.gd ArenaLine)
		out.append({"id": "arena", "text": main.arena.hud_text(), "color": GOLD, "edge": UI.GILT, "wrap": main.arena.tut != null})  # (the first tournament's goal: whole, on more rows if need be)
		if main.arena.tut != null:
			out.append_array(main.arena.tut.chips())  # (the practice mark's pool, the crowd: tutorial.gd)
	# Wagers from the Dining car (dining.gd): a small, quiet line each.
	if main.get("profile") != null and not main.on_train and not (main.get("arena") != null and main.arena.on):
		for w in main.Dining.hud_lines(main.profile):
			out.append({"id": "wager", "text": String(w), "color": Color(1.0, 0.86, 0.6), "edge": UI.GILT, "alpha": 0.85})
	if main.practice != null and main.practice.on:
		out.append({"id": "practice", "text": Abilities.fill(main, main.practice.TEXT["hint"]), "color": GOLD, "edge": UI.GILT})
	# A big bag nearly full slows you (gear.gd BAG): a small, quiet line.
	if p.bag_slow() > 0.0:
		out.append({"id": "heavy", "text": String(N["heavy"]) % [p.pack.size(), p.pack_size()],
			"color": Color(0.95, 0.72, 0.55), "edge": Color(0.6, 0.42, 0.3), "alpha": 0.85})
	out.append_array(Charms.chips(main))  # (a Hunter's Tally: the creatures still standing, the chests still shut)
	# The floor's task (objective.gd).
	var line := goal_line()
	if line != "":
		out.append({"id": "task", "text": line, "color": Color(1.0, 0.88, 0.6), "edge": UI.GILT, "pulse": true})
	# The stair has just opened: said for a moment.
	if stair_t > 0.0 and main.stair_open and not main.climbing:
		var left: int = main.enemies().size()
		var said: String = String(N["stair"]) if left <= 0 else String(N["stair_left"]) % [left, N["foe"] if left == 1 else N["foes"]]
		out.append({"id": "stair", "text": said, "color": Color(1.0, 0.88, 0.6), "edge": UI.GILT, "alpha": _fade(stair_t, STAIR_SHOW)})
	return out


## The climber's states (reactions.gd CLIMBER), one chip each: its sign,
## its name and seconds left, and what cures it; its gauge runs down.
func state_chips() -> Array:
	var out: Array = []
	var p = main.player
	if p == null:
		return out
	var T: Dictionary = Reactions.CLIMBER_TEXT
	for row in Reactions.climber_held(p):
		var st: String = row[0]
		var left: float = row[1]
		var col: Color = Reactions.STATES[st]["color"]
		var name := String(Reactions.STATES[st]["name"])
		var cure := Reactions.cure_names(st)
		var text: String = String(T["chip_cure"]) % [name, int(ceil(left)), cure] if cure != "" else String(T["chip"]) % [name, int(ceil(left))]
		out.append({"id": "state:" + st, "text": text, "color": col.lightened(0.25), "edge": col, "glyph": st,
			"gauge": clampf(left / maxf(Reactions.climber_seconds(st), left), 0.0, 1.0), "gauge_color": col})
	return out


## Draws the lane (banner and chips) and the feed. `feed_top`: where the
## feed starts, in HUD units, under the corner.
func _draw_lanes(real_size: Vector2, feed_top: float) -> void:
	var N = main.notices
	var hs := hud_scale
	var view := real_size / hs
	var unit := Transform2D(0.0, Vector2(hs, hs), 0.0, Vector2.ZERO)
	goal_rect = Rect2()
	if not lanes_on():
		N.rects = {"banner": Rect2(), "chips": [], "feed": [], "column": Rect2()}
		return
	# (with no room at the top, the lane goes on the left, under the essence counter's row)
	var col: Rect2 = N.column(view, lane_left(real_size), top_right_edge(view), feed_top - 6.0)
	N.chip_right = top_right_edge(view, LANE_CHIPS_BAND) - 10.0  # (the chips, lower down, keep left of Swap and the cast buttons)
	var chips := status_chips()
	for c in chips:
		if c.has("avoid"):  # (a beast's bar, when the beast is under the top lane: under the corner, where the feed starts)
			c["alt"] = Rect2(BAR_X, feed_top, minf(N.FEED_W, view.x * 0.3 - BAR_X - 6.0), 0.0)
	var foot: float = N.draw_lane(self, unit, view, col, chips)
	goal_rect = N.rects["column"]
	# With the lane under the corner (no room at the top) the feed goes under it.
	var top := maxf(feed_top, foot + 4.0) if N.left_mode else feed_top
	if N.beast_aside >= 0.0:
		top = maxf(top, N.beast_aside + 6.0)  # (...and under a beast's bar stepped down there)
	N.draw_feed(self, unit, view, Vector2(BAR_X, top))


## Where the top lane sits on this screen (view px), `tall` HUD units of it:
## between the corner's bars and the top-right buttons (the layout audit
## checks it against both: tests/layout_audit_driver.gd).
func lane_box(tall := LANE_BANNER_BAND - 8.0) -> Rect2:
	var real := get_viewport_rect().size
	var hs := hud_scale
	var col: Rect2 = main.notices.column(real / hs, lane_left(real), top_right_edge(real / hs), ROW_Y + SLOT + 30.0)
	return Rect2(col.position * hs, Vector2(col.size.x, tall) * hs)


## Where the status chips under the banner go (view px): the lane's column,
## no farther right than the buttons that reach down beside them.
func chips_box() -> Rect2:
	var real := get_viewport_rect().size
	var hs := hud_scale
	var lane := lane_box()
	var right := minf(lane.end.x, (top_right_edge(real / hs, LANE_CHIPS_BAND) - 10.0) * hs)
	if main.notices.left_mode:
		right = lane.end.x
	return Rect2(lane.position.x, lane.end.y + 4.0 * hs, maxf(right - lane.position.x, 0.0), (LANE_CHIPS_BAND - LANE_BANNER_BAND) * hs)


## Where the left feed's lines go (view px): under the essence counter's row.
func feed_box() -> Rect2:
	var hs := hud_scale
	var view := get_viewport_rect().size / hs
	var b := Layout.box("hud.feed", view)
	var w: float = minf(main.notices.FEED_W, view.x * 0.3 - b.position.x - 6.0)
	return Rect2(b.position * hs, Vector2(w, main.notices.FEED_H * main.notices.FEED_MAX) * hs)


## Where the lanes' parts are on screen now (view px; tests): the banner,
## each chip and each feed line.
func lane_rects() -> Dictionary:
	return main.notices.rects


## How dark the Regard's or the victory's backdrop is. One that begins while
## the screen is black between floors starts fully dark, so the room doesn't
## flash into view as the black fades out and the backdrop fades in.
func _overlay_shade(o: Dictionary, most: float) -> float:
	if o.get("dark", false):
		return most
	return clampf(float(o["t"]) / 0.8, 0.0, most)


## The climb is complete: the beast has fallen.
func _draw_victory(size: Vector2, font: Font) -> void:
	var v: Dictionary = main.victory
	var t: float = v["t"]
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.03, _overlay_shade(v, 0.94)))
	var a := clampf((t - 0.3) / 0.6, 0.0, 1.0)
	var top := size.y * 0.32
	# (A recall scroll read: you left the tower, the climb not won.)
	var recall: bool = v.get("recall", false)
	var head: String = Items.RECALL["title"] if recall else "CLIMB COMPLETE"
	var sub: String = Items.RECALL["sub"] % String(v["beast"]).capitalize() if recall else "%s yields." % String(v["beast"]).capitalize()
	if v.get("left", false):  # (left the tower when cast down at the Proving: proving.gd leave)
		head = String(main.proving.TEXT["left_title"])
		sub = String(main.proving.TEXT["left_sub"]) % String(v["beast"]).capitalize()
	draw_string_outline(UI.font("display"), Vector2(0, top), UI.title_case(head), HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, 7, Color(0, 0, 0, 0.8 * a))
	draw_string(UI.font("display"), Vector2(0, top), UI.title_case(head), HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, Color(GOLD, a))
	draw_string(font, Vector2(0, top + 34), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color(TEXT, a))
	var ly := top + 70.0
	for line in v["lines"]:
		draw_string(font, Vector2(0, ly), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(DIM_TEXT, a))
		ly += 22.0
	if main.ending.overlay_done():
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		var prompt := _say("Press Space, Enter or click", "Press {a}", "Tap") + " to climb again"
		draw_string(font, Vector2(0, size.y - 40), prompt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(DIM_TEXT, 0.5 + 0.5 * pulse))


# --- items and camps ---------------------------------------------------------------

static func _sentence(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1) + "."


## Cards to a row on the card screens: one row of up to five, else two rows
## (a cost paid in one thing you carry can offer a card for each: proving.gd).
func camp_per_row() -> int:
	var n: int = main.camp.get("choices", []).size()
	return n if n <= 5 else int(ceil(n / 2.0))


## Room kept above the camp's cards for its title and words.
const CAMP_HEAD := 100.0


func camp_card_rect(i: int, size: Vector2) -> Rect2:
	if main.camp.get("stage", "") == "path":
		return path_card_rect(i, size)
	var n: int = main.camp["choices"].size()
	var per := maxi(camp_per_row(), 1)
	var rows := int(ceil(float(n) / per))
	var gap := 16.0 if rows == 1 else 10.0
	var w := minf(230.0, (size.x - 40.0 - gap * (per - 1)) / per)
	var h := minf(230.0, size.y * 0.5) if rows == 1 else minf(180.0, (size.y - 170.0 - gap) / 2.0)
	if rows == 1:
		h = minf(230.0, maxf(h, size.y - CAMP_HEAD - 8.0))  # (a short screen: the cards take the height there is)
	var row := i / per
	var in_row := mini(per, n - row * per)
	var x0 := (size.x - (w * in_row + gap * (in_row - 1))) / 2.0
	var top := size.y * 0.5 - (h * rows + gap * (rows - 1)) * 0.5 + 40.0
	if rows == 1:
		top = maxf(top, CAMP_HEAD)
		h = minf(h, size.y - 8.0 - top)
	return Rect2(Vector2(x0 + (i % per) * (w + gap), top + row * (h + gap)), Vector2(w, h))


## Which camp card is under a point on screen (-1 for none).
func camp_card_at(pos: Vector2) -> int:
	if not main.camp_choosing:
		return -1
	var size := get_viewport_rect().size
	for i in main.camp["choices"].size():
		if camp_card_rect(i, size).has_point(pos):
			return i
	return -1


## The path choice's two cards (Life, Unmaking): bigger than a camp's, side
## by side, under the Entity's words.
func path_card_rect(i: int, size: Vector2) -> Rect2:
	var gap := 26.0 if size.x > 700.0 else 12.0
	var w := minf(330.0, (size.x - 32.0 - gap) / 2.0)
	var head := 110.0 if size.y > 560.0 else 92.0  # the title and the Entity's words above
	var h := minf(380.0, size.y - head - 24.0)
	var top := maxf(head, (size.y - h) * 0.5 + head * 0.45)
	h = minf(h, size.y - top - 12.0)
	var x0 := (size.x - (w * 2.0 + gap)) / 2.0
	return Rect2(Vector2(x0 + i * (w + gap), top), Vector2(w, h))


## The path choice: the Entity says what's at stake, each card shows its
## shadow alive at the last step, what it does and what each step brings.
## A card is taken with a second press (main.gd _take_path_pick).
func _draw_path_choice(size: Vector2, font: Font) -> void:
	var t := Time.get_ticks_msec() * 0.001
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.008, 0.02, 0.86))
	var r0 := path_card_rect(0, size)
	var narrow := r0.size.x < 260.0
	# The two colours, faint behind their cards.
	var bg := Draw.Batch.new()
	for i in 2:
		var kind := String(main.camp["choices"][i]).substr(5)
		var r := path_card_rect(i, size)
		UI.glow_into(bg, r.get_center(), r.size.x * 0.75, Secret.color(kind), 0.5)
	bg.flush(self)
	# The title, and the Entity's words beside its face.
	var title: String = main.camp.get("title", "")
	var ty := maxf(28.0, r0.position.y - (92.0 if size.y > 560.0 else 74.0))
	draw_string_outline(UI.font("display"), Vector2(0, ty), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 34 if not narrow else 27, 6, Color(0, 0, 0, 0.8))
	draw_string(UI.font("display"), Vector2(0, ty), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 34 if not narrow else 27, GOLD)
	var lines: Array = main.camp.get("lines", [])
	var tw := minf(size.x - 80.0, 640.0)
	var tx := (size.x - tw) / 2.0 + 24.0
	var face_r := 13.0 if not narrow else 10.0
	Entity.draw_face(self, Vector2(tx - face_r - 10.0, ty + 14.0 + face_r), face_r, t)
	var ly := ty + 22.0
	for line in lines:
		var fs := 15 if not narrow else 13
		draw_multiline_string(font, Vector2(tx, ly), line, HORIZONTAL_ALIGNMENT_LEFT, tw - 24.0, fs, 2, Color(TEXT, 0.92))
		ly += font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, tw - 24.0, fs).y + 2.0
	var armed: int = int(main.camp.get("armed", -1))
	var ready: bool = float(main.camp.get("t", 0.0)) >= main.secrets.PATH_GRACE
	for i in 2:
		var card: Dictionary = main.cards.camp_card(i)
		var kind: String = card["secret"]
		var r := path_card_rect(i, size)
		var col: Color = card["color"]
		var light: Color = Secret.KINDS[kind]["light"]
		draw_style_box(card_box, r)
		draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 5)), Color(col, 0.9))
		if armed == i:
			var pulse := 0.6 + 0.4 * sin(t * 6.0)
			draw_rect(r.grow(4.0), Color(col.lightened(0.3), 0.95 * pulse), false, 3.0)
		elif _card_focused(i):
			_draw_card_focus(r)
		# A climber's silhouette, its shadow alive as at the last step.
		var tall := r.size.y >= 340.0
		var sh_h := clampf(r.size.y * (0.3 if tall else 0.24), 56.0, 112.0)
		var sc := Vector2(r.get_center().x, r.position.y + 14.0 + sh_h * 0.85)
		var sb := Draw.Batch.new()
		# Its essence drifting up through the card: spores of Life, shards of Unmaking.
		for m in 14:
			var ph := fposmod(t * (0.07 + 0.012 * float(m % 5)) + float(m) * 0.618, 1.0)
			var mx: float = r.position.x + 14.0 + fposmod(float(m) * 0.383 + 0.05 * sin(t * 0.7 + float(m)), 1.0) * (r.size.x - 28.0)
			var my: float = r.end.y - 30.0 - ph * (r.size.y - 50.0)
			var ma := sin(PI * ph) * 0.5
			if kind == "life":
				sb.dot(Vector2(mx, my), 1.6, Color(light, ma))
				sb.dot(Vector2(mx, my), 3.6, Color(col, ma * 0.25))
			else:
				var q := 1.4 + 0.6 * float(m % 3)
				sb.rect(Rect2(Vector2(mx, my) - Vector2(q, q) * 0.5, Vector2(q, q)), Color(light, ma))
		Secret.draw_shadow(sb, sc, sh_h * 0.3, kind, 4, t + i * 0.37, 1.0)
		Secret.draw_figure(sb, sc, sh_h * 0.66, col, t + i * 1.3)
		sb.flush(self)
		var y := sc.y + sh_h * 0.3 + (26.0 if tall else 18.0)
		UI.draw_label(self, Vector2(r.position.x, y), card["name"], 25 if not narrow else 21, light, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 4)
		y += 18.0 if not narrow else 15.0
		# (its motto: an inscription)
		UI.draw_inscription(self, Vector2(r.position.x, y), card["desc"], 17 if not narrow else 15, Color(col.lightened(0.15), 0.95), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		y += 18.0 if not narrow else 14.0
		var steps: Array = card["steps"]
		var fs := 14 if not narrow else 12
		var lw := r.size.x - 40.0
		var hint_y := r.end.y - 12.0
		for si in steps.size():
			if y > hint_y - 14.0:
				break
			var pc := Vector2(r.position.x + 18.0, y - 4.0)
			draw_circle(pc, 7.0 if not narrow else 6.0, Color(col, 0.25))
			draw_string(UI.font("mono"), pc + Vector2(-8, 4), str(si + 1), HORIZONTAL_ALIGNMENT_CENTER, 16, fs - 1, light)
			draw_multiline_string(font, Vector2(r.position.x + 30.0, y), steps[si], HORIZONTAL_ALIGNMENT_LEFT, lw, fs, 2, TEXT)
			y += font.get_multiline_string_size(steps[si], HORIZONTAL_ALIGNMENT_LEFT, lw, fs).y + (5.0 if not narrow else 2.0)
		if y < hint_y - 22.0:
			draw_string(font, Vector2(r.position.x, hint_y - 18.0), card["note"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, DIM_TEXT)
		var hint := _path_hint(i, armed == i)
		draw_string(font, Vector2(r.position.x, hint_y), hint, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(light if armed == i else GOLD, 1.0 if ready else 0.35))


## Under a path card: how to take it (twice: it's for good).
func _path_hint(i: int, armed: bool) -> String:
	if main.touch_active:
		return Secret.TEXT["tap_again"] if armed else Secret.TEXT["tap_choose"]
	if main.pad_active:
		return Controls.pad_text(Secret.TEXT["pad_again"] if armed else Secret.TEXT["pad_choose"], main.pad_ps) if armed or _card_focused(i) else ""
	return Secret.TEXT["press_again"] if armed else Secret.TEXT["press_choose"] % (i + 1)


## A camp: pick one of the cards (like choosing a tower).
func _draw_camp_choice(size: Vector2, font: Font) -> void:
	if main.camp.get("stage", "") == "path":
		_draw_path_choice(size, font)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.03, 0.9 if main.camp["stage"] in ["unbind", "exit", "cast", "cast_cost", "cast_give"] else 0.72))  # (the refusal and the guardian's exit hide the Regard behind them)
	var rune: bool = main.camp["stage"] == "rune"
	var top_y := camp_card_rect(0, size).position.y
	var title: String = Items.CAMP["rune_title"] if rune else Items.CAMP["choose"]
	if main.camp["stage"] in ["vault", "belt", "unbind", "condense", "secret", "rival", "exit", "lethal_again", "cast", "cast_cost", "cast_give", "facet"]:  # (cast down at the Proving: proving.gd; a stair's facet: facets.gd)
		title = main.camp.get("title", "")
	draw_string_outline(UI.font("display"), Vector2(0, top_y - 62.0), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, 6, Color(0, 0, 0, 0.8))
	draw_string(UI.font("display"), Vector2(0, top_y - 62.0), UI.title_case(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, GOLD)
	var sub: Array = main.camp.get("lines", [])
	var sy := top_y - 38.0
	for line in sub.slice(0, 2):
		draw_string(font, Vector2(0, sy), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, DIM_TEXT)
		sy += 17.0
	var p = main.player
	for i in main.camp["choices"].size():
		var card: Dictionary = main.cards.camp_card(i)
		var r := camp_card_rect(i, size)
		var col: Color = card["color"]
		var rim: Color = card.get("rim", col)  # gear: its rarity's colour
		draw_style_box(card_box, r)
		if _card_focused(i):
			_draw_card_focus(r)
		draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 5)), Color(rim, 0.85))
		if card.has("rim") and rim != Gear.RARITIES["common"]["color"]:
			draw_rect(r.grow(-1.0), Color(rim, 0.55), false, 1.5)
		var small := r.size.y < 200.0  # two rows of smaller cards
		var ir := 15.0 if small else 22.0
		var ic := Vector2(r.get_center().x, r.position.y + (28.0 if small else 48.0))
		draw_circle(ic, ir * 1.27, Color(col, 0.1))
		if card.has("gear"):
			Gear.draw_icon(self, card["gear"], ic, ir, col)
		elif card.has("crystal"):
			Items.draw_crystal_icon(self, col, ic, ir)
		elif card.has("glyph"):
			_draw_facet_glyph(self, card["glyph"], col, ic, ir)  # (a stair's facet: facets.gd)
		elif card["item"] != "":
			Items.draw_icon(self, card["item"], ic, ir)
		else:
			Items.draw_rune_icon(self, col, ic, ir)
		var y := r.position.y + (58.0 if small else 100.0)
		UI.draw_label(self, Vector2(r.position.x + 6, y), card["name"], 19 if r.size.x > 180 else 17, (rim if card.has("rim") else col).lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12.0)
		# As many lines of its text as fit above the note.
		var dy := y + (15.0 if small else 20.0)
		var lines := 4 if not small else clampi(int((r.end.y - 46.0 - dy) / 16.0) + 1, 1, 4)
		draw_multiline_string(font, Vector2(r.position.x + 8, dy), card["desc"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16.0, 13 if small else 14, lines, TEXT)
		if card.has("note"):
			draw_string(font, Vector2(r.position.x, r.end.y - 34.0), card["note"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, UI.fit_size(font, card["note"], 13, r.size.x - 8.0), Color(1.0, 0.5, 0.4) if card.get("short", false) else DIM_TEXT)
		if card["item"] != "" and p != null and not card.has("belt"):
			var n: int = p.item_count(card["item"])
			var have := "carrying %d of %d" % [n, p.max_stack(card["item"])]
			var full: bool = p.item_room(card["item"]) != ""
			if p.item_room(card["item"]) == "belt":
				have = "belt full: left at your feet"
			draw_string(font, Vector2(r.position.x, r.end.y - 34.0), have, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, UI.fit_size(font, have, 13, r.size.x - 8.0), Color(1.0, 0.5, 0.4) if full else DIM_TEXT)
		draw_string(font, Vector2(r.position.x, r.end.y - 14.0), _card_hint(i), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, GOLD)


# --- prompts for the device in use ---------------------------------------------------

## The words for a prompt: keys, a controller ({a}, {start}... become button
## names) or touch, whichever was used last.
func _say(keys: String, pad: String, tap: String) -> String:
	return Controls.for_input(main, keys, pad, tap)


## The highlighted card (keys and controller choose with left/right).
func _card_focused(i: int) -> bool:
	return not main.touch_active and i == main.card_focus


func _draw_card_focus(r: Rect2) -> void:
	# A gilt outline with a soft glow round it.
	var loop := UI.rounded(r.grow(3.0), 8.0)
	loop.append(loop[0])
	draw_polyline(loop, Color(UI.GILT, 0.22), 6.0, true)
	draw_polyline(loop, Color(UI.GILT_HI, 0.95), 2.0, true)


## Under a card: how to take it.
func _card_hint(i: int) -> String:
	if main.touch_active:
		return "Tap"
	if main.pad_active:
		return Controls.pad_text("Press {a}", main.pad_ps) if _card_focused(i) else ""
	if i >= main.cards.CARD_KEYS:
		return "Press Enter" if _card_focused(i) else ""
	return "Press %d%s" % [i + 1, " or Enter" if _card_focused(i) else ""]
