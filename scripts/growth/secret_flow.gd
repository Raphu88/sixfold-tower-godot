extends RefCounted
## The secret essences in a climb (main.secrets; the kinds are secret.gd): a
## great foe's secret essence rising as it falls, the path choice the first
## time (Life or Unmaking, for good), the path's essence soaking in as the
## flow (main.run_flow, unbanked until the stair, where bank_flow settles
## it) and the other kind passing through. The Makers ask it for
## rise_secret and reset_path (makers.gd hooks).

const Vessel := preload("res://scripts/items/vessel.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Core := preload("res://scripts/growth/core.gd")

var main  # the game's root (main.gd)

var secret_pending: Array = []
var secret_on := not Engine.has_meta("sixfold_test")  # (tests switch it on when they want great foes to leave it)
## Seconds the path choice ignores presses after it opens.
const PATH_GRACE := 0.8


func _init(m) -> void:
	main = m


## A great foe fell (on_enemy_killed): its secret essence rises. The first
## time, with no path chosen, the game stops on the choice (offer_path); the
## essence waits for it. Ordinary monsters leave none.
func secret_drop(e) -> void:
	if not secret_on or main.first_climb:
		return
	var drop: Dictionary = Secret.drop(Secret.great_foe(e), main.tower, main.floor_num)
	if drop.is_empty():
		return
	main.tip("secret")
	var at: Vector2 = e.global_position
	if main.profile.path == "":
		if main.player == null or main.player.dead:
			return  # (no choice over a fall)
		for k in drop:
			secret_pending.append({"kind": k, "amount": float(drop[k]), "pos": at})
		if not (main.camp_choosing and main.camp.get("stage", "") == "path"):
			offer_path()
		return
	for k in drop:
		rise_secret(k, float(drop[k]), at)


## Secret essence of `kind` rising at `from`: your path's soaks in (the
## flow, unbanked until the stair); the other passes through you.
func rise_secret(kind: String, amount: float, from: Vector2) -> void:
	if amount <= 0.0 or main.profile.path == "":
		return
	if kind == main.profile.path:
		main.run_flow += amount
		if main.fx != null:
			main.fx.secret_motes(from, Secret.color(kind), int(ceil(amount)), main.player, false)
		main.fx_text(from + Vector2(0, -64), Secret.TEXT["gather"] % [int(round(amount)), Secret.display(kind)], Secret.KINDS[kind]["light"])
		main.notices.note_essence(kind, amount, Secret.display(kind), Secret.KINDS[kind]["light"])
		main.light_flash(from, Secret.color(kind), 1.6, 1.6, 0.6)
		main.sfx("secret_life" if kind == "life" else "secret_unmaking", 1.0, -2.0, 0.0)
	else:
		pass_through(kind, amount, from)


## The other secret essence: it rises, streaks through you and out, unbanked
## (a vessel on the belt holds what it can: vessel.gd capture).
func pass_through(kind: String, amount: float, from: Vector2) -> void:
	amount = Vessel.capture(main, kind, amount, from)
	if amount <= 0.001:
		return
	if main.fx != null:
		main.fx.secret_motes(from, Secret.color(kind), int(ceil(amount)), main.player, true)
	if main.player != null:
		main.fx_text(main.player.global_position + Vector2(0, -58), Secret.TEXT["passes"] % Secret.display(kind), Color(Secret.color(kind), 0.9))
	main.sfx("secret_pass", 1.0, 0.0, 0.0)
	main.tip("secret_pass")


## The path's essence carried up a stair settles in the flow (profile.gd
## bank_flow); a step reached is said and the climber feels it at once.
## Returns lines for the stair's banner.
func bank_flow() -> Array:
	if main.run_flow <= 0.0 or main.profile.path == "":
		main.run_flow = 0.0
		return []
	var before: int = main.profile.flow_step()
	var lines: Array = main.profile.bank_flow(main.run_flow)
	main.run_flow = 0.0
	var after: int = main.profile.flow_step()
	if main.profile.flow > 0.0:
		main.tip("core_essence")  # (it settles in your body: core.gd)
	for st in range(before + 1, after + 1):
		main.tip("aura" if st == 1 else "flow_%d" % st)  # (the aura's steps: secret.gd)
	if Core.saturated(main.profile):
		main.tip("core_saturated")
	if after > before and main.player != null:
		var col := Secret.color(main.profile.path)
		main.fx_ring(main.player.global_position, col, 70.0, 0.6, 4.0)
		main.light_flash(main.player.global_position, col, 2.0, 1.8, 0.6)
	return lines


## True once your path's gem shows on the HUD: banked flow at its first step.
func flow_shown() -> bool:
	return main.profile != null and main.profile.flow_step() >= 1


## The path choice, on the card screen: Life or Unmaking. The monsters wait.
## It's for good, so a card is taken with a second press (and not in the
## first moment, so a press meant for the fight can't take it).
func offer_path() -> void:
	main.camp = {"stage": "path", "choices": Secret.ORDER.map(func(k): return "path:" + k), "lines": Secret.TEXT["choose_lines"],
		"title": Secret.TEXT["choose_title"], "t": 0.0, "armed": -1}
	main.camp_choosing = true
	main.card_focus = 0
	if main.player != null:
		main.player.set_physics_process(false)
		main.player.iframes = maxf(main.player.iframes, 9999.0)  # (nothing still in flight can hurt you while you choose)
	if main.wings != null:
		main.wings.freeze()
	main.sfx("cards", 1.0, -2.0)


func take_path_pick(i: int) -> void:
	if float(main.camp.get("t", 0.0)) < PATH_GRACE:
		return
	if int(main.camp.get("armed", -1)) != i:
		main.camp["armed"] = i
		main.card_focus = i
		main.sfx("ui_move")
		return
	choose_path(String(main.camp["choices"][i]).substr(5))


## The path is chosen (saved, for good): what waited rises at once.
func choose_path(kind: String) -> void:
	if not Secret.is_kind(kind):
		return
	main.profile.path = kind
	main.profile.flow = 0.0
	main.profile.save()
	if main.camp.get("stage", "") == "path":
		main.camp_choosing = false
		main.camp = {}
		if main.player != null and not main.player.dead:
			main.player.set_physics_process(true)
			main.player.iframes = 1.0
		if main.wings != null:
			main.wings.unfreeze()
	main._give_bonds()
	if main.banner.is_empty():
		main.banner = {"title": Secret.TEXT["chosen_title"] % Secret.display(kind).to_upper(), "lines": [Secret.TEXT["chosen"]], "t": 3.5}
	else:  # (a banner waiting, like the Proving's "PROVEN": the choice joins it)
		main.banner["lines"] = [Secret.TEXT["chosen_line"] % [Secret.display(kind), Secret.TEXT["chosen"]]] + main.banner.get("lines", [])
		main.banner["t"] = maxf(float(main.banner.get("t", 0.0)), 4.0)
	main.tip("secret_path")
	main.sfx("mark_form", 0.9, -2.0, 0.0)
	if main.player != null:
		main.light_flash(main.player.global_position, Secret.color(kind), 2.4, 2.0, 0.8)
		main.fx_ring(main.player.global_position, Secret.color(kind), 90.0, 0.7, 5.0)
	var waiting := secret_pending
	secret_pending = []
	for w in waiting:
		rise_secret(w["kind"], w["amount"], w["pos"])


## Clears the path and all its flow: the shadow is an ordinary shadow again
## and a path can be chosen anew. Hook for later (the Developer mark, or a
## Maker who grants a change of path); the dev tools use it now.
func reset_path() -> void:
	var was: String = main.profile.path
	main.profile.path = ""
	main.profile.flow = 0.0
	main.run_flow = 0.0
	secret_pending = []
	main.profile.save()
	main._give_bonds()
	if was != "" and main.player != null:
		main.fx_burst(main.player.global_position + Vector2(0, 10), Vector2.UP, Secret.color(was), 22, 120.0)
		main.fx_text(main.player.global_position + Vector2(0, -50), Secret.TEXT["reset"], Secret.color(was))


## Dev tools: take a path at once (keeping the flow), or bank flow.
func dev_set_path(kind: String) -> void:
	if not Secret.is_kind(kind):
		return
	main.profile.path = kind
	main.profile.save()
	main._give_bonds()


func dev_add_flow(amount: float) -> void:
	if main.profile.path == "":
		return
	Core.add(main.profile, amount)  # (this much core essence, spread evenly: core.gd)
	main.profile.save()
	main._give_bonds()
