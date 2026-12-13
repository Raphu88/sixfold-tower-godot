extends RefCounted
## How a climb ends (main.ending): a fall (what it takes, the fall screen,
## back to the train), restart held, a recall scroll read, the outfitter's
## pay, the first climb's Regard (its mark granted and shown) and the
## summit's victory screen, then the heirloom and the next climb. The
## overlays' own state (main.regard, main.victory) stays on main.gd.

const Controls := preload("res://scripts/core/controls.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Items := preload("res://scripts/items/items.gd")
const GuideScript := preload("res://scripts/story/guide.gd")
const Train := preload("res://scripts/train/train.gd")
const Lost := preload("res://scripts/climb/lost.gd")
const BasicGift := preload("res://scripts/items/basic_gift.gd")  # (the basic sword and bow: given after a fall, never restored by themselves)
const Charms := preload("res://scripts/items/charms.gd")
const Vessel := preload("res://scripts/items/vessel.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const SwornScript := preload("res://scripts/story/sworn.gd")  # (the Sworn: their status, the Makers' errands, the rescue)
const UnboundRun := preload("res://scripts/growth/unbound_run.gd")
const Dining := preload("res://scripts/train/dining.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Bestiary := preload("res://scripts/combat/bestiary.gd")
const ClimbShapeScript := preload("res://scripts/climb/climb_shape.gd")
const Fracture := preload("res://scripts/story/fracture.gd")  # (the Regard's glimpse of the last fracture)
const StoryScenes := preload("res://scripts/story/story_scenes.gd")  # (the Makers at the Regard, their plea, the final meeting)

var main  # the game's root (main.gd)

var recall_ask_t := 0.0  # a recall scroll asked to be read: use it again before this runs out
## Restart is held (R, or View on a controller) so a stray press doesn't end
## the climb; once fallen, a press is enough.
const RESTART_HOLD := 0.8
const RESTART_ASK := 0.25  # held this long, a banner asks you to keep holding
var restart_t := 0.0
var restart_armed := false  # the press began on this floor (not before a reload)
## After the Regard, a fall shows what it took for a moment, then you're back
## on the train: on your own after FALL_WAIT seconds, or at once on a tap, a
## confirm key, R or the controller's View (not in the first FALL_GRACE
## seconds, so a press meant for the fight doesn't skip it).
const FALL_WAIT := 3.0
const FALL_GRACE := 0.6
var fall_t := -1.0  # seconds since falling (after the Regard); -1 while standing
var _fall_us := 0  # (real time: a hit-pause slows the game's own clock at the moment of a fall)
## The beast takes notice and your most-used body part takes its first mark.
## Reaching the top earns a full mark; falling earns a faint one. A barrier
## broken on the first climb, and the beast refuses: no mark, Unbound.
var regard_mark := {}  # the Regard's mark once granted: {fell, part, id}


func _init(m) -> void:
	main = m


## A frame of the climb's end (main._process, before the floor's own work):
## the victory or the Regard showing, the fall screen counting down, a
## restart held. True when it took the frame.
func update(delta: float) -> bool:
	if not main.victory.is_empty():
		main.victory["t"] += delta / maxf(Engine.time_scale, 0.01)
		if overlay_done() and main.cards.dismiss_pressed():
			end_regard()
		return true
	if not main.regard.is_empty():
		if Fracture.active(main.regard):
			# The glimpse of the last fracture plays first (fracture.gd): a press skips it.
			if Fracture.tick(main.regard, delta / maxf(Engine.time_scale, 0.01), main.cards.dismiss_pressed()):
				main.tip("regard_glimpse")
			return true
		if StoryScenes.regard_active(main.regard):
			# Then the Makers show themselves, the first time (story_scenes.gd): a press skips it.
			if StoryScenes.regard_tick(main.regard, delta / maxf(Engine.time_scale, 0.01), main.cards.dismiss_pressed()):
				main.tip("story_regard")
			return true
		main.regard["t"] += delta / maxf(Engine.time_scale, 0.01)
		if regard_done() and main.cards.dismiss_pressed():
			end_regard()
		return true
	if fallen():
		var now := Time.get_ticks_usec()
		fall_t += minf((now - _fall_us) / 1000000.0, 0.1)  # (not the time a menu was open)
		_fall_us = now
		if fall_t >= FALL_WAIT or _fall_skip_pressed():
			back_to_train()
			return true
	elif _restart_held(delta):
		Engine.time_scale = 1.0
		if main.get_tree().current_scene == main:  # (tests run the room outside a scene)
			main.get_tree().reload_current_scene()
		return true
	recall_ask_t -= delta / maxf(Engine.time_scale, 0.01)
	return false


## Fallen after the Regard (the first climb's fall goes to the Regard instead).
func fallen() -> bool:
	if main.player == null or not main.player.dead or main.first_climb or not main.regard.is_empty() or not main.victory.is_empty():
		fall_t = -1.0
		return false
	if fall_t < 0.0:
		fall_t = 0.0
		_fall_us = Time.get_ticks_usec()
	return true


## A tap, a confirm key, R or View: back to the train now (once the fall
## screen has shown for a moment).
func _fall_skip_pressed() -> bool:
	if fall_t < FALL_GRACE:
		return false
	for a in ["ui_accept", "restart", "attack", "roll", "jump"]:
		if Input.is_action_just_pressed(a):
			return true
	return false


## A tap on the fall screen (touch.gd).
func fall_tapped() -> void:
	if fallen() and fall_t >= FALL_GRACE:
		back_to_train()


## After a fall: a new climb's scene, which opens on the train (on your
## own car), as a restart does. The fall has already taken the pack and
## the belt (on_player_died).
func back_to_train() -> void:
	fall_t = -1.0
	Engine.time_scale = 1.0
	if main.get_tree().current_scene == main:
		main.get_tree().reload_current_scene()
		return
	# (Tests run the room outside a scene: stand up, and open the train here.)
	main.player.dead = false
	main.player.hp = main.player.max_hp
	main.await_tower()
	main.open_train()


## True once restart has been held long enough (or pressed, once fallen).
## While it's held, a banner says to keep holding.
func _restart_held(delta: float) -> bool:
	if Input.is_action_just_pressed("restart"):
		restart_armed = true
		restart_t = 0.0
		if main.player.dead:
			return true
	if not restart_armed or not Input.is_action_pressed("restart"):
		restart_armed = false
		return false
	restart_t += delta / maxf(Engine.time_scale, 0.01)
	if restart_t >= RESTART_HOLD:
		restart_armed = false
		return true
	# (Only once it's clearly held: a short press of View opens the climber screen.)
	if restart_t >= RESTART_ASK:
		var key := "Keep holding %s" % (Controls.pad_name("back", main.pad_ps) if main.pad_active else "R")
		main.banner = {"title": "RESTART?", "lines": ["%s to start this climb again." % key], "t": 0.6, "pri": 2}
	return false


## The recall scroll's item use (items.gd): the first use asks, a second
## within a moment reads it. True once it's read (and used up).
func recall_pressed() -> bool:
	if main.first_climb:
		main.fx_text(main.player.global_position + Vector2(0, -44), Items.RECALL["first_climb"], Color(0.8, 0.78, 0.85))
		main.sfx("denied")
		return false
	if recall_ask_t > 0.0:
		recall_ask_t = 0.0
		read_recall()
		return true
	recall_ask_t = float(Items.RECALL["confirm"])
	main.banner = {"title": Items.RECALL["ask_title"], "lines": [Items.RECALL["ask"]], "t": float(Items.RECALL["confirm"]), "pri": 2, "hold": true}
	main.sfx("ui_open", 1.15, -4.0, 0.0)  # (it asks first, like the confirmation pop-up)
	return false


## Reads a recall scroll: you leave the tower safely, keeping what you wear and your pack.
## Unbanked essence settles into essence crystals (one per kind; none of it
## flows into you, so this floor's soak goes with it); there's no heirloom
## choice (the climb wasn't won).
## Then on to the next climb's tower choice.
func read_recall() -> void:
	var made: Array = []
	for k in main.run_essence:
		var amount := float(main.run_essence[k])
		if amount >= 1.0:
			main.profile.add_crystal(k, amount)
			made.append("%d %s" % [int(round(amount)), Essence.display(k).to_lower()])
	main.run_essence = {}
	main.run_soak = {}
	main.soak_worn = {}
	# The flow you carried is lost: a scroll keeps crystals, not the flow.
	var flow_lines: Array = []
	if main.run_flow >= 1.0 and main.profile.path != "":
		flow_lines.append(Secret.TEXT["lost"] % Secret.display(main.profile.path))
	main.run_flow = 0.0
	main.profile.save()
	var lines: Array = [Items.RECALL["crystals"] % ", ".join(made) if not made.is_empty() else Items.RECALL["none"]]
	lines.append_array(flow_lines)
	var broke: String = main.loot.break_belt(["scroll"])  # (the scroll itself is being read)
	if broke != "":
		lines.append(broke)
	var paid := pay_climb()
	if paid != "":
		lines.append(paid)
	var home: String = main.loot.bring_pack_home()
	if home != "":
		lines.append(home)
	home = Vessel.bring_home(main)  # (into your chest, filled or not)
	if home != "":
		lines.append(home)
	if main.menu != null and main.menu.is_open():
		main.menu.close()
	main.banner = {}
	main.victory = {"t": 0.0, "beast": main.beast_name(), "lines": lines, "dark": main.fade > 0.5, "recall": true}
	main.player.set_physics_process(false)
	for e in main.enemies():
		e.set_physics_process(false)
	main.sfx("clear", 1.1, -2.0, 0.0)
	main.light_flash(main.player.global_position, Color(0.95, 0.82, 0.5), 2.0, 1.8, 0.6)


## The end of a climb, however it ends (a fall, the summit, a recall scroll,
## the first climb's Regard): the outfitter pays crystals of the tower's kind
## for the floors reached (train.gd CLIMB_PAY), once. Returns the line to show.
func pay_climb() -> String:
	if main.climb_paid:
		return main.pay_line
	main.climb_paid = true
	Renown.on_climb_end(main.profile, main.tower_data()["name"], main.floor_num, main.climb_best0, main.player != null and main.player.dead, main.climb_from)  # (renown for the floors climbed: renown.gd)
	Dining.settle(main)  # (wagers made in the Dining car are paid or lost: dining.gd)
	if main.contracts != null:
		main.contracts.on_climb_end(main.player != null and main.player.dead)  # (a thing carried out is safe; a fall drops it: contracts.gd)
	SwornScript.on_climb_end(main)  # (now and then a Maker sends its Sworn somewhere: sworn.gd)
	var kind: String = main.tower_data()["essence"]
	var amount: int = Train.climb_pay(main.floor_num, main.climb_best0, main.climb_from)  # (only the floors climbed: a climb from a camp gives up those below)
	if amount < 1:
		return ""
	main.profile.add_crystal(kind, float(amount))
	main.profile.last_pay = {"kind": kind, "amount": float(amount)}
	main.profile.save()
	main.pay_line = Train.TEXT["pay"] % Train.price_text(kind, amount)
	return main.pay_line


## The summit's victory screen, with the stair's lines.
func show_victory(lines: Array) -> void:
	main.victory = {"t": 0.0, "beast": main.beast_name(), "lines": lines, "dark": main.fade > 0.5}
	main.player.set_physics_process(false)
	main.sfx("summit_win", 1.0, 0.0, 0.0)
	main.duck_music()  # (the music dips under the bells)


func on_player_died() -> void:
	if main.arena != null and main.arena.on:
		main.player.dead = false
		main.player.hp = 1.0
		main.arena.spare()
		return
	main.profile.note("deaths")
	Bestiary.fell(main)  # (the monster that last hurt you felled you)
	if main.run_flow > 0.0 and main.profile.path != "":
		main.run_flow = 0.0  # the flow you carried is lost (what's banked stays)
	if not main.first_climb:
		# Your pack, belt and what you wear are lost, never your weapons
		# (lost.gd); the pack's pieces are remembered, and may turn up again.
		var kept: Array = Charms.keep_on_fall(main.profile, main.player)  # (a Keeper's Purse: its safe pocket comes home)
		var loss := Lost.fall(main.profile, main.player, main.tower, main.floor_num)
		main.fall_note = kept + loss["lines"]
		var weapons: Array = main.loot.keep_weapons()
		if not weapons.is_empty():
			main.fall_note.append(Lost.TEXT["kept"] % String(Lost.TEXT["and"]).join(weapons))
		main.fall_note.append_array(Vessel.on_fall(main))  # (a vessel and what it held go with the belt)
		if not main.fall_note.is_empty():
			main.tip("fall_loss")
		var faint: String = main.stairs.fall_mark(main.stairs.fall_mark_roll)  # (a full part may take a faint mark as you fall)
		if faint != "":
			main.fall_note.append(faint)
		if UnboundRun.Unbound.is_on(main.profile):
			# Caught: what the Nodes hold drains back into the well (sizes kept: unbound.gd drain).
			main.drained = UnboundRun.Unbound.drain(main.profile)
			if float(main.drained.get("total", 0.0)) >= 0.5:
				main.fall_note.push_front(String(UnboundRun.Unbound.TEXT["fall_drained"]) % int(round(float(main.drained["total"]))))
				main.tip("unbound_drained")
				if UnboundRun.Unbound.drained_count(main.profile) >= int(UnboundRun.Unbound.DRAIN.get("husk_talk", 3)):
					main.tip("unbound_husks")  # (drained again and again: the Entity speaks of the Husks)
		pay_climb()  # (the outfitter pays for the floors all the same: shown on the fall screen)
	# Back on the train with no melee or no ranged weapon, the outfitter gives
	# the basic sword or bow (a copy in your stash is put on instead): basic_gift.gd.
	var gift := BasicGift.on_fall(main.profile)
	if gift != "":
		main.fall_note.append(gift)
	main.profile.save()
	GuideScript.moment("death", "death", {"floor": main.floor_num, "beast": main.beast_name()})
	if main.first_climb and main.regard.is_empty() and not main.regard_pending:
		# Even fallen, you are regarded: the faint mark is granted (and saved)
		# now, and shown after a moment (a restart before then keeps it).
		main.regard_pending = true
		grant_regard(true)
		main.get_tree().create_timer(1.6, true, false, true).timeout.connect(begin_regard.bind(true))


## Grants (and saves) the Regard's mark, once.
func grant_regard(fell: bool) -> void:
	if not regard_mark.is_empty():
		return
	if fell:
		pay_climb()  # (the first climb is paid for too: money for the first train; reached, it's paid when you leave: climb_shape.gd)
		main.profile.climbs += 1
	if main.unbound != null and main.unbound.broke_rules:
		# A barrier broken on this climb: the beast refuses to mark you (unbound_run.gd).
		UnboundRun.Unbound.become(main.profile)
		main.profile.regarded = true
		main.profile.save()
		regard_mark = {"fell": fell, "part": "", "id": "", "refused": true}
		main._give_bonds()
		main.tip("unbound")
		return
	var part: String = main.intake.leading_part()
	if part == "":
		part = "hand"
	var id: String = main.profile.choose_bond(main.climb_essence, main.climb_soak)
	# Fallen, the mark's strength follows the floor reached (climb_shape.gd
	# DEATH_MARK: 50% on floor 1, 75% on floor 2, full from the Regard's floor 3); reached, it's full.
	var strength: float = ClimbShapeScript.death_strength(main.climb_shape.reached()) if fell else 1.0
	main.profile.add_bond(part, id, strength < 1.0, strength)
	if strength < 1.0:
		load("res://scripts/growth/mark_seal.gd").place(main.profile, part)  # (a faint first mark carries a seal: broken on the train, it makes you Unbound)
	main.profile.regarded = true
	main.profile.save()
	regard_mark = {"fell": fell, "part": part, "id": id, "strength": strength}


func begin_regard(fell: bool) -> void:
	if not main.regard.is_empty():
		return
	grant_regard(fell)
	# (Reached: the climb then goes on, marked, and the guardian's exit waits
	# on the Proving's floor: climb_shape.gd go_on, leave_at_exit.)
	main.regard = {"fell": regard_mark["fell"], "part": regard_mark["part"], "id": regard_mark["id"], "refused": regard_mark.get("refused", false), "t": 0.0, "dark": main.fade > 0.5,
		"goes_on": not fell, "floor": main.climb_shape.reached(), "strength": float(regard_mark.get("strength", 1.0))}
	if not fell and not main.regard["refused"]:
		Fracture.start(main.regard)  # (reached: first a glimpse of the last fracture, then the guardian's eye and its charge)
	StoryScenes.start_regard(main.regard, main.profile)  # (a climber's first Regard: the three Makers show themselves, after the glimpse)
	GuideScript.moment("regard", "regard")
	if fell and float(main.regard["strength"]) < 1.0:
		main.tip("death_mark")  # (its strength by the floor reached: climb_shape.gd DEATH_MARK)
	main.banner = {}
	main.regard_pending = false
	main.player.set_physics_process(false)
	for e in main.enemies():
		e.set_physics_process(false)
	for c in main.get_children():
		if "reflected" in c:
			c.queue_free()
	main.sfx("regard", 1.0, 0.0, 0.0)
	main.duck_music()  # (the music dips under the Regard)


## True once the Regard has played long enough to be dismissed.
## True once the Regard or the victory screen can be dismissed.
func overlay_done() -> bool:
	return regard_done() or (not main.victory.is_empty() and main.victory["t"] > 2.5)


## The Regard's words are all in and can be dismissed (they wait for a
## press: hud.gd notes how many lines it shows, each fading in 0.45 s after
## the last from 1.4 s, over half a second).
func regard_done() -> bool:
	if main.regard.is_empty():
		return false
	var ready_at := maxf(3.0, 1.4 + 0.45 * float(int(main.regard.get("lines_n", 0)) - 1) + 0.45)
	return main.regard["t"] > ready_at and not Fracture.active(main.regard) and not StoryScenes.regard_active(main.regard)


func end_regard() -> void:
	Fracture.finish(main.regard)  # (the glimpse, if it still played, is over)
	StoryScenes.regard_finish(main.regard)  # (and the Makers with it)
	if main.unbound != null and main.unbound.ask_at_regard():
		return  # (first: accept the mark, or refuse it)
	if not main.regard.is_empty():
		main.story("after_regard")  # (marked or refused, the Entity's word on it, once: entity.gd STORY)
	if main.climb_shape != null and main.climb_shape.before_leaving():
		return  # (the floor-3 Regard: the climb goes on; a slip's refusal: the climb goes on; the ending: climb_shape.gd)
	# Survived (the beast fell, or left at the guardian's exit): first keep an heirloom.
	var survived: bool = not main.victory.is_empty() or (not main.regard.is_empty() and not main.regard.get("fell", false)) \
		or (main.climb_shape != null and main.climb_shape.left_at_exit)
	if survived and not main.victory.get("recall", false) and not main.heirloom_offered and main.cards.offer_heirloom():
		return
	Engine.time_scale = 1.0
	if main.get_tree().current_scene == main:  # (tests run the room outside a scene)
		main.get_tree().reload_current_scene()
