extends RefCounted
## Essence taken in (main.intake): gathered in a climb (gather_essence) and
## soaked up by the body parts that worked (add_soak), and what the climber
## screen reads of it (which part leads, how near a mark it is, the bond it
## would be); crystals eaten or forced into a full mark or Node, tinctures
## drunk or forced; and a mark burning out. The run's tallies
## (main.run_essence, main.run_soak, main.climb_soak...) stay on main.gd.

const ProfileScript := preload("res://scripts/core/profile.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const BondScript := preload("res://scripts/growth/bond.gd")
const Items := preload("res://scripts/items/items.gd")
const Train := preload("res://scripts/train/train.gd")
const UnboundRun := preload("res://scripts/growth/unbound_run.gd")
const MarkUse := preload("res://scripts/growth/mark_use.gd")  # (marks grow by use, and burns)
const Flow := preload("res://scripts/growth/essence_flow.gd")
const Forcing := preload("res://scripts/growth/forcing.gd")  # (essence forced past full)
const Strain := preload("res://scripts/growth/strain.gd")  # (the one strain ladder for marks and Nodes: strained, burned, paralyzed, burnt out / cracked)

var main  # the game's root (main.gd)


func _init(m) -> void:
	main = m


## Eats some of your essence crystal of a kind (up to Items.CRYSTAL "step"):
## its essence flows into you the natural way (essence_flow.gd), body and
## marks sharing it as at a stair, with no crystal share and no steering.
## Returns what changed (empty if you hold none).
func consume_crystal(kind: String) -> Array:
	var amount: float = main.profile.take_crystal(kind, float(Items.CRYSTAL["step"]))
	if amount <= 0.0:
		return []
	var poured: Dictionary = main.profile.pour({kind: amount}, {}, 0.0, false)  # (not a stair: what the marks leave goes to the body)
	var name := Essence.display(kind).to_lower()
	var lines: Array = []
	if UnboundRun.Unbound.is_on(main.profile):
		lines.append(Flow.TEXT["ate_raw"] % [int(amount), name, UnboundRun.Unbound.node_name(UnboundRun.Unbound.part_for(main.profile, kind))])
	elif float(poured["marks"]) >= 0.5:  # (what the marks took: what refills and deepens their use, else a trickle)
		lines.append(Flow.TEXT["ate"] % [int(amount), name, int(round(float(poured["body"]))), int(round(float(poured["marks"])))])
	else:
		lines.append(Flow.TEXT["ate_body"] % [int(amount), name])
	lines.append_array(poured["lines"])
	main._give_bonds()
	main.profile.save()
	if main.player != null and is_instance_valid(main.player) and main.player.is_inside_tree():
		var col: Color = Essence.color(kind)
		main.fx_ring(main.player.global_position, col, 40.0, 0.4, 3.0)
		main.light_flash(main.player.global_position, col, 1.2, 1.4, 0.3)
	main.sfx("crystal", 1.2, -4.0, 0.0)
	main.tip("crystal_eat")
	return lines


## Forces a crystal's essence (Items.CRYSTAL "step" of it) into a full mark
## or Node, past what it can take (forcing.gd): it stretches it at a higher
## cost and strains it, and pushed past paralyzed a mark burns out, a Node
## cracks. The page asks first (pour_page.gd). In a climb it applies at
## once. Returns the lines to show (empty if it can't be forced).
func force_crystal(kind: String, part: String) -> Array:
	if not Forcing.can_force(main.profile, part, kind):
		return []
	var amount: float = main.profile.take_crystal(kind, float(Items.CRYSTAL["step"]))
	if amount <= 0.0:
		return []
	return _forced(kind, part, amount)


## Forces a tincture (Flow.TINCTURE "essence" of its kind, not concentrated)
## into a full Node or mark, as force_crystal does. Taken from your belt in
## a climb, from what's packed on the train.
func force_tincture(id: String, part: String) -> Array:
	var kind := Flow.tincture_kind(id)
	if kind == "" or tincture_count(id) <= 0 or not Forcing.can_force(main.profile, part, kind):
		return []
	if main.on_train:
		Train.unpack_supply(main.profile, id)
	else:
		main.player.items[id] = main.player.item_count(id) - 1
		if main.player.item_count(id) <= 0:
			main.player.items.erase(id)
			main.player.item_sel = main.player.selected_item()
	return _forced(kind, part, float(Flow.TINCTURE["essence"]))


func _forced(kind: String, part: String, amount: float) -> Array:
	var res: Dictionary = Forcing.force(main.profile, part, kind, amount, main)
	var lines: Array = res["lines"]
	main.profile.save()
	if bool(res["broke"]) and not main.on_train:
		if not UnboundRun.Unbound.is_on(main.profile):
			_burnout_banner(res["burnout"])  # (it burns out: the banner, as a forced cast's)
		else:
			main.banner = {"title": String(Forcing.TEXT["crack_title"]), "lines": [lines[-1]], "t": 3.5, "pri": 2}
	main._give_bonds()  # (the strain applies at once: strain.gd)
	if main.player != null and is_instance_valid(main.player) and main.player.is_inside_tree():
		var col: Color = Essence.color(kind)
		main.fx_ring(main.player.global_position, col, 52.0, 0.5, 4.0)
		main.fx_burst(main.player.global_position, Vector2.UP, Color(1.0, 0.45, 0.3), 10, 140.0)
	main.sfx("burn", 1.1, -6.0, 0.0)
	main.sfx("crystal", 0.8, -6.0, 0.0)
	main.tip("forcing")
	return lines


## A tincture asks where it goes: the crystals page (pour_page.gd), on its
## card, from play or the train.
func open_pour(id := "") -> void:
	if main.menu == null:
		return
	main.menu.pour_page.open(id)


## Where your tinctures are: on your belt in a climb, packed for the next
## climb on the train. How many of one you hold there.
func tincture_count(id: String) -> int:
	if main.on_train:
		return int(main.profile.supplies.get(id, 0))
	return main.player.item_count(id) if main.player != null else 0


## Drinks one tincture into a body part (a mark's growth, or an unmarked
## part's soak: profile.gd drink). Taken from your belt in a climb, from
## what's packed on the train. Returns the lines to show (empty if you
## hold none).
func drink_tincture(id: String, part: String) -> Array:
	var kind := Flow.tincture_kind(id)
	if kind == "" or tincture_count(id) <= 0 or not part in BondScript.Bonds.PARTS:
		return []
	if main.on_train:
		Train.unpack_supply(main.profile, id)
	else:
		main.player.items[id] = main.player.item_count(id) - 1
		if main.player.item_count(id) <= 0:
			main.player.items.erase(id)
			main.player.item_sel = main.player.selected_item()
	var amount := float(Flow.TINCTURE["essence"])
	var res: Dictionary = main.profile.drink(kind, amount, part)
	var lines: Array = [Flow.TEXT["drank"] % [Items.ITEMS[id]["name"], res["said"]]]
	lines.append_array(res["lines"])
	main._give_bonds()
	main.profile.save()
	if main.player != null and is_instance_valid(main.player) and main.player.is_inside_tree():
		var col: Color = Essence.color(kind)
		main.fx_ring(main.player.global_position, col, 46.0, 0.45, 3.0)
		main.light_flash(main.player.global_position, col, 1.4, 1.6, 0.35)
	main.sfx("drink", 1.0, -4.0, 0.0)
	main.sfx("chime", 1.3, -8.0, 0.0)
	main.tip("tincture")
	return lines


## A forced cast burned a paralyzed mark out (player.gd): it goes dark
## (mark_use.gd burn_out: some depth lost, never erased; a slip toward a
## Maker), the banner says so, and the guardians frown.
func mark_burned_out(part: String) -> void:
	if not main.profile.bonds.has(part):
		return
	var out: Dictionary = Strain.break_part(main.profile, part)  # (the last step of the ladder: strain.gd)
	main.profile.save()
	_burnout_banner(out["lines"])
	main._give_bonds()


## The burnout's banner, feed, sound and the Entity (a forced cast, or
## essence forced past paralyzed: forcing.gd).
func _burnout_banner(lines: Array) -> void:
	main.banner = {"title": String(MarkUse.TEXT["burnout_title"]), "lines": lines, "t": 4.5, "pri": 2, "long": true}
	for l in lines:
		main.note_event("mark", String(l), null, false)
	if main.player != null and is_instance_valid(main.player):
		main.fx_burst(main.player.global_position, Vector2.UP, Color(0.35, 0.3, 0.38), 20, 160.0)
	main.sfx("regard", 0.6, -6.0, 0.0)
	main.tip("mark_burnout")


## A body part did its thing (called by the climber).
func add_soak(part: String, amount: float) -> void:
	main.run_soak[part] = float(main.run_soak.get(part, 0.0)) + amount
	main.climb_soak[part] = float(main.climb_soak.get(part, 0.0)) + amount


## How close an unmarked body part is to taking a mark, 0..1 (for drawing).
func soak_fraction(part: String) -> float:
	if main.first_climb:
		# Relative to the leading part: the brightest glow is where it will form.
		var most := 15.0
		for pt in main.climb_soak:
			most = maxf(most, float(main.climb_soak[pt]))
		return clampf(float(main.climb_soak.get(part, 0.0)) / most, 0.0, 1.0)
	var need: float = ProfileScript.NEW_MARK_SOAK * ProfileScript.MARK_FULL
	var have := float(main.profile.soak.get(part, 0.0))
	return clampf((have + soak_coming(part)) / need, 0.0, 1.0)


## What this floor's essence would add to an unmarked part's soak if it were
## banked now: the body's share (essence_flow.gd), spread by what each part did.
func soak_coming(part: String) -> float:
	if main.profile.bonds.has(part):
		return 0.0
	var carried := 0.0
	for k in main.run_essence:
		carried += float(main.run_essence[k])
	var sh: Dictionary = Flow.shares(Train.condense_share())
	var body: float = float(sh["body"]) + (0.0 if not main.profile.bonds.is_empty() else float(sh["marks"]))
	var style: Dictionary = main.profile.natural_style(main.run_soak)
	var total := 0.0
	for pt in style:
		total += maxf(0.0, float(style[pt]))
	if total <= 0.0:
		return 0.0
	var gain: float = main.profile.soak_gain(part, carried * body * maxf(0.0, float(style.get(part, 0.0))) / total)
	return minf(gain, maxf(0.0, main.profile.soak_cap(part) - float(main.profile.soak.get(part, 0.0))))  # (only the leading part fills past profile.gd FORMING_OTHERS)


## How much each unmarked body part has soaked: this climb on the first
## climb, else everything banked plus this floor's.
func part_soak(part: String) -> float:
	if main.first_climb:
		return float(main.climb_soak.get(part, 0.0))
	return float(main.profile.soak.get(part, 0.0)) + float(main.run_soak.get(part, 0.0))


## The unmarked body part that would take the next mark ("" if none has soaked).
func leading_part() -> String:
	var best := ""
	var most := 0.0
	for pt in BondScript.Bonds.PARTS:
		if main.profile.bonds.has(pt):
			continue
		var v := part_soak(pt)
		if v > most:
			most = v
			best = pt
	return best


## The bond the next mark would be, if it formed now.
func predicted_bond() -> String:
	var part := leading_part()
	if part == "":
		return ""
	var essence: Dictionary = main.climb_essence
	if not main.first_climb:
		essence = main.profile.tally.duplicate()
		for k in main.run_essence:
			essence[k] = float(essence.get(k, 0.0)) + float(main.run_essence[k])
	return main.profile.choose_bond(essence, main.climb_soak)


func gather_essence(kind: String, amount: float, from: Vector2, source := "other") -> void:
	if main.rivals != null:
		amount *= main.rivals.share()  # (teamed up with a rival: what you gather is shared)
	main.essence_sources[source] = float(main.essence_sources.get(source, 0.0)) + amount
	main.run_essence[kind] = float(main.run_essence.get(kind, 0.0)) + amount
	main.climb_essence[kind] = float(main.climb_essence.get(kind, 0.0)) + amount
	main.notices.note_essence(kind, amount)
	main.tip("essence")
	if main.fx != null:
		main.fx.motes(from, Essence.color(kind), int(ceil(amount)), main.player)
