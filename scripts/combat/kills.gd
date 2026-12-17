extends RefCounted
## A monster slain (main.kills, from enemy.gd): the record,
## the Bestiary and the marks hear it; a guardian teaches the others and its
## tower runs wild; then what it leaves (gear, a charm, an item, a
## tincture, essence, a graft, a great foe's secret essence) and how it
## goes (motes, debris, its death cry, a hit-pause).

const Essence := preload("res://scripts/growth/essence.gd")
const BondScript := preload("res://scripts/growth/bond.gd")
const Towers := preload("res://scripts/climb/towers.gd")
const Items := preload("res://scripts/items/items.gd")
const ParticlesScript := preload("res://scripts/draw/particles.gd")
const AnimScript := preload("res://scripts/draw/anim.gd")
const GuideScript := preload("res://scripts/story/guide.gd")
const Charms := preload("res://scripts/items/charms.gd")
const MakersScript := preload("res://scripts/story/makers.gd")
const Dining := preload("res://scripts/train/dining.gd")
const Renown := preload("res://scripts/train/renown.gd")
const Bestiary := preload("res://scripts/combat/bestiary.gd")
const StoryScenes := preload("res://scripts/story/story_scenes.gd")  # (the Makers at the Regard, their plea, the final meeting)
const Flow := preload("res://scripts/growth/essence_flow.gd")
const WildTowersScript := preload("res://scripts/climb/wild_towers.gd")  # (a beaten guardian's tower runs wild)
const Lessons := preload("res://scripts/climb/guardian_lessons.gd")
const Treasure := preload("res://scripts/items/treasure.gd")

var main  # the game's root (main.gd)


func _init(m) -> void:
	main = m


func on_enemy_killed(e) -> void:
	if main.get("facets") != null:
		main.facets.foe_fell(e)  # (Bloom and Reaping, facets: a foe falling: facets.gd)
	if main.arena != null and main.arena.on:
		main.arena.on_enemy_killed(e)  # (the station's arena: no drops, essence or record)
		return
	if load("res://scripts/world/towers/kindler.gd").fallen(main, e):
		return  # (an ash-risen copy crumbles: it leaves nothing; others may leave ash for a kindler)
	main.profile.note("slain")
	Bestiary.slain(main, e)
	Dining.on_kill(main, e)  # (a wager on slaying counts it: dining.gd)
	BondScript.on_kill(main, e)  # (marks' passive ranks: bond.gd)
	if main.contracts != null:
		main.contracts.on_kill(String(e.kind))  # (a slay contract counts it: contracts.gd)
	MakersScript.feed(main, "beast" if e.is_boss() and not e.shade else ("champion" if e.champion else "kill"))
	if e.is_boss() and not e.shade:  # (the Proving's shadow of a beast isn't the beast)
		Lessons.learn(main, e)  # (it teaches the other guardians how its killer fought)
		var was_wild := WildTowersScript.is_wild(main.profile, main.tower)
		main.profile.note_beast(main.tower)
		if main.wild != null:
			main.wild.on_guardian(main.tower, was_wild)  # (the first time, its well runs wild: wild_towers.gd)
		Renown.on_beast(main.profile, main.beast_name())
		GuideScript.say("beast_slain", {"beast": main.beast_name()})
		var beaten: int = main.guardians_beaten()  # (the story's turns, said once: entity.gd STORY)
		if beaten == 1:
			main.story("first_guardian")
		elif beaten == 3:
			main.story("three_guardians")
		StoryScenes.on_guardian(main, beaten)  # (the third brings the Makers' plea after the summit: story_scenes.gd)
		main.loot.beast_piece(e)
	# Overcharge: a charged foe's death throws lightning to everything near it.
	if e.overcharge_t > 0.0:
		var pts: Array = []
		for o in main.enemies():
			if o != e and o.global_position.distance_to(e.global_position) < e.overcharge_r:
				main.fx_bolt([e.global_position, o.global_position], Color(0.95, 0.89, 0.42))
				pts.append(o)
		for o in pts:
			o.take_hit(e.overcharge_dmg, Vector2.ZERO)
		main.light_flash(e.global_position, Color(0.95, 0.89, 0.42), 1.6, 1.8, 0.35)
		main.sfx_at(e.global_position, "zap", 0.9)
	# Grafter's Grafting: slain monsters sometimes leave a graft.
	if main.player != null and main.player.has_bond("grafter") and not e.is_boss() and randf() < main.graft_chance(main.grafts.size()):
		BondScript.graft_drop(main, e.global_position, e.kind)
	# Rarely a slain monster leaves a piece of gear, likelier one that suits it.
	var share: float = main.rivals.drop_mult() if main.rivals != null else 1.0  # (teamed up with a rival: finds are shared)
	var pay := Essence.add_pay(e)  # (an add pays a share, a summoned one nothing: essence.gd ADDS)
	share *= minf(pay, 1.0)  # (finds aren't doubled: only the essence)
	var wild_gear := WildTowersScript.reward(main, "gear")  # (a wild tower's finds are a little richer: wild_towers.gd REWARD)
	var wild_items := WildTowersScript.reward(main, "items")
	if not e.is_boss() and randf() < main.gear_drop_chance * share * wild_gear:
		main.loot.drop_gear(e.global_position + Vector2(0, 10), main.loot.find_gear(e.kind), true)
	# Very rarely a slain monster leaves a charm (charms.gd LOOT).
	if not e.is_boss() and not main.first_climb and randf() < main.charm_drop_chance:
		main.loot.drop_gear(e.global_position + Vector2(0, 10), Charms.roll(main.floor_num), true)
	# Very rarely a slain monster leaves a treasure (treasure.gd FIND; never a guardian or an add that pays nothing).
	var tc: float = main.treasure_drop_odds if main.treasure_drop_odds >= 0.0 else Treasure.monster_chance(main.floor_num)
	if not e.is_boss() and pay > 0.0 and randf() < tc * share:
		main.loot.find_treasure(e.global_position + Vector2(-12, 12))
	# Now and then a slain monster leaves an item, or
	# a little more essence instead, or rarely a tincture of its essence
	# (items.gd DROPS; tinctures only once you're marked or Unbound).
	if not e.is_boss() and pay > 0.0:
		var left: Dictionary = Items.kill_drop(main.floor_num, main.player != null and not main.player.bonds.is_empty(), main.tower, main.item_drop_chance * share * wild_items, 0.0 if main.first_climb else main.tincture_drop_chance * share)
		if left.has("item"):
			main.item_drops.append({"pos": e.global_position, "id": left["item"], "t": Items.DROP_LIFE})
		elif left.has("tincture"):
			main.item_drops.append({"pos": e.global_position, "id": Flow.tincture_id(String(Essence.drop_for(e.kind, main.floor_num)[0])), "t": Items.DROP_LIFE})
		elif left.has("essence") and main.tower_data().has("essence"):
			main.intake.gather_essence(main.tower_data()["essence"], float(left["essence"]) * pay, e.global_position + Vector2(0, 8), "kill_extra")
	if main.pockets != null:
		main.pockets.on_enemy_killed(e)  # (the Warden's rule: staggered kills)
	if main.proving != null:
		main.proving.on_enemy_killed(e)
	if main.door_view != null:
		main.door_view.on_enemy_killed(e)
	if main.objective != null:
		main.objective.on_enemy_killed(e)  # (the Keeper drops the stair's key)
	if pay > 0.0:
		var drop: Array = Essence.drop_for(e.kind, main.floor_num)
		main.intake.gather_essence(drop[0], drop[1] * pay * WildTowersScript.reward(main, "essence"), e.global_position, "kill" if pay >= 1.0 else "add")  # (a wild tower: a little more)
		# Every kill also yields a little of the tower's own essence.
		main.intake.gather_essence(main.tower_data()["essence"], Towers.ESSENCE_BONUS * pay, e.global_position, "kill_bonus" if pay >= 1.0 else "add")
	if main.player != null:
		main.player.on_flow_kill(e)  # Life mends; Unmaking's slain foe comes apart
	main.secrets.secret_drop(e)  # a great foe: its secret essence rises
	main.fx_text(e.global_position + Vector2(0, -30), "slain", Color(0.89, 0.71, 0.35))
	main.fx_ring(e.global_position, e.color, 46.0, 0.4, 4.0)
	main.fx_burst(e.global_position, Vector2.ZERO, e.color, 16, 300.0)
	if main.fx != null:
		main.fx.debris(e.global_position, e.color, int(e.radius * 0.8))
	ParticlesScript.kill(main, e.global_position, e.color, e.radius, e.is_boss())
	AnimScript.dissolve(main, e)  # (it comes apart into motes that drift to you)
	var kill_sound: String = "kill_" + e.kind
	var big: bool = e.is_boss() and not e.shade
	if big:
		main.sfx(kill_sound if main.audio != null and main.audio.has_sound(kill_sound) else "kill")  # (a guardian's death: at full)
	else:
		main.sfx_at(e.global_position, kill_sound if main.audio != null and main.audio.has_sound(kill_sound) else "kill")
	main.hitstop(0.09)
	main.shake(6.0)
	if big:
		AnimScript.slow_beat(main)  # (a beast falls: a beat of slow time)
		main.duck_music()  # (the music dips under its death cry)
		main.sfx_after(0.45, "stone_thud", 0.7, 0.0)  # (...and its body lands after its death cry, deep)
