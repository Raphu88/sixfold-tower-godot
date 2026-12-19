extends "res://scripts/tutorial/tutorial.gd"
## THE NEW OPENING'S RUN: the dressing room and the gauntlet under the Noble's
## court, the combat trial in its yard, then the crafter's yard at the city
## arena's gate and the tournament (storyboard scenes 6 to 9). The rooms are
## the editor scenes in
## scenes/opening (scene_rooms.gd reads them); this is what has to be done in
## each, in order (PARTS, by room id), the purse you spend at the armory and
## the body statue, the shrine's two boosts, and every word. It runs on the
## first tournament's machinery (tutorial.gd, arena.gd event "basics" with
## "opening": true) and plays on opening_floor.gd.
##
## Until the whole new opening is built it's tried from Dev tools ("Try the
## new opening"), and nothing done in it is kept: the arena puts the save
## back as it was when you leave (arena.gd leave).
##
## The dressing room: walk to the mirror (your look), the armory (a shop for
## your starting essence; it gives two Healing Vials and two Stamina Vials),
## the body statue (pour essence into a part), then the door: the HUD shows
## for the first time as you reach it. The gauntlet: the HUD hall (health,
## stamina and the belt lit one at a time, a swinging log), the pit run (miss
## a jump: back where you jumped), the arrow gallery (no stamina comes back
## in there: you leave it empty), the spike beat, the sapping mist (poison;
## the Antivenom on its shelf; a vial from the belt helps but won't fill you),
## the rest room (the fire makes you whole; the shrine's two boosts, then the
## climber screen shows them).
##
## The combat trial (the arms-master's ring): roll through a slow partner's
## glinting blows, parry, riposte the stunned partner, backstab it while it
## swings at a post, block or parry two archers' shots, fell three at once
## (one slams: a growing patch), then last against a marked guard whose
## spells can't be parried or blocked (GUARD). Falling there is no death:
## the arms-master stops it. Lasting it (or beating the guard) earns the
## recall scroll, handed over at the tower's door (storyboard scene 10).
##
## The tournament: the crafter at the gate lends the wand (lent_wand.gd: a
## burst, a bolt, a ward) on the part you poured most into; cast it at the
## yard's posts, then choose another power on the spell wheel and cast
## that. Then the yard gives way to the arena (training_arena.gd: sand,
## stands, the Noble's box, the crowd's meter and its vial) and three bouts
## (O_BOUTS): two rivals at once on open sand, a shooter among rising
## pillars (the wand runs dry and refills slowly), the marked guard again at
## half strength between fire jets (the ward stops their spells). Lose a
## bout and you try it again; win the third and the Noble grants the Grace.
##
## Every word and number is here (and in the Data editor).

const SceneRooms := preload("res://scripts/opening/scene_rooms.gd")
const OpeningFloor := preload("res://scripts/opening/opening_floor.gd")
const Items := preload("res://scripts/items/items.gd")
const LentWand := preload("res://scripts/opening/lent_wand.gd")

## What has to be done, in order: "room" (the room's id in the scenes),
## "kind" (what it waits for: station, door, hud, cross, lanes, antidote,
## belt, rest, boosts), its numbers, "goal" (the line at the top) and
## "hint" (the Entity's word if you're slow).
static var O_PARTS := [
	{"id": "o_look", "room": "dressing", "kind": "station", "thing": "mirror",
		"goal": "Walk to the mirror and press {use}", "hint": "Walk with {move}. Step up to the mirror and press {use}: that's how you use things."},
	{"id": "o_shop", "room": "dressing", "kind": "station", "thing": "armory",
		"goal": "The armory: press {use} at the counter", "hint": "The counter with the weapons rack. Step up to it and press {use}."},
	{"id": "o_statue", "room": "dressing", "kind": "station", "thing": "statue",
		"goal": "The body statue: press {use}", "hint": "The stone figure with six lights. Step up to it and press {use}."},
	{"id": "o_door", "room": "dressing", "kind": "door",
		"goal": "The door: walk through when you're ready", "hint": "The door in the east wall. Walk up to it."},
	{"id": "o_hud", "room": "hud_hall", "kind": "hud",
		"goal": "Watch the top of the screen, then get past the log", "hint": "The log swings across the hall. Wait for it to pass, then go."},
	{"id": "o_pit1", "room": "pit_run", "kind": "cross", "band": 0, "must": "jump",
		"goal": "Jump the gap: {jump} while moving", "hint": "Walk at the gap with {move} and press {jump} near its edge. Miss and you're back where you jumped."},
	{"id": "o_pit2", "room": "pit_run", "kind": "cross", "band": 1, "must": "jump",
		"goal": "Jump the next gap", "hint": "The same: walk at it and press {jump} at the edge."},
	{"id": "o_pit3", "room": "pit_run", "kind": "cross", "band": 2, "must": "jump",
		"goal": "The wide gap: run to the edge, then {jump}", "hint": "Walk right up to the lip (you'll teeter), keep pushing on with {move} and press {jump}."},
	{"id": "o_roll", "room": "gallery", "kind": "lanes", "bands": [0, 1, 2], "need": 3,
		"goal": "Roll through the volleys: {roll}", "hint": "Walk up to a volley and press {roll} as you reach it. Nothing touches you mid-roll. Watch the green bar: each roll costs stamina."},
	{"id": "o_roll2", "room": "gallery", "kind": "lanes", "bands": [3, 4], "need": 2,
		"goal": "Two volleys close together: roll, then roll again", "hint": "Roll through the first and roll again at once. If your stamina's gone, wait: a roll needs some."},
	{"id": "o_beat", "room": "spike_beat", "kind": "lanes", "bands": [0, 1, 2], "need": 3,
		"goal": "Cross the spikes: wait for them to drop", "hint": "The spikes rise and fall on a beat, each band its own. Walk over while they're down, or {jump} them."},
	{"id": "o_mist", "room": "mist", "kind": "cross", "band": 0,
		"goal": "Cross the mist", "hint": "It poisons you and saps your health, but it can't fell you. Keep walking."},
	{"id": "o_cure", "room": "mist", "kind": "antidote",
		"goal": "Take the Antivenom from the shelf ({use}), then drink it: hold {item}", "hint": "Press {use} at the shelf. Then hold {item} until the wheel opens, point at the Antivenom and let go, and tap {item} to drink it."},
	{"id": "o_vial", "room": "mist", "kind": "belt", "need": 1,
		"goal": "Drink a vial from your belt: hold {item} for the wheel", "hint": "Hold {item} until the wheel opens and time slows, point at a Healing Vial and let go. Then tap {item} to drink it."},
	{"id": "o_rest", "room": "rest", "kind": "rest",
		"goal": "Rest by the fire until you're whole", "hint": "Stand close to the fire. Health and stamina come back while you're by it."},
	{"id": "o_boost", "room": "rest", "kind": "station", "thing": "shrine",
		"goal": "The shrine: press {use}", "hint": "The stone with the gold light. Step up and press {use}."},
	# --- the combat trial: the arms-master's ring -------------------------------------------
	{"id": "o_glint", "room": "ring", "kind": "dodge", "need": 3, "foes": ["knight"], "spot": "k", "weak": 0.25, "slow": 1.8,
		"goal": "When a blow glints, roll through it: {roll}", "hint": "Watch your partner: a bold star flashes just before each blow. Press {roll} right then and the blow can't touch you."},
	{"id": "o_parry", "room": "ring", "kind": "parry", "need": 2, "foes": ["knight"], "spot": "k", "weak": 0.25, "slow": 1.3,
		"goal": "Now parry on the glint: {parry}", "hint": "The same star, but press {parry} as it flashes, not before. The partner reels, stunned."},
	{"id": "o_riposte", "room": "ring", "kind": "riposte", "need": 1, "foes": ["knight"], "spot": "k", "weak": 0.25, "slow": 1.3,
		"goal": "Parry, then strike while it's stunned: a riposte ({attack})", "hint": "Parry with {parry}; while it glows gold with stars over its head, strike with {attack}. That's a riposte: a critical blow."},
	{"id": "o_backstab", "room": "ring", "kind": "backstab", "need": 1, "foes": ["knight"], "spot": "k", "weak": 0.25, "busy": true,
		"goal": "It's swinging at the post: strike it from behind", "hint": "Walk round behind your partner while it faces the post and strike with {attack}. A blow to the back does half again (a dagger, more)."},
	{"id": "o_block", "room": "ring", "kind": "shots", "need": 3, "foes": ["archer", "archer"], "spot": "a", "weak": 0.25,
		"goal": "Two archers: block their shots, or parry them back", "hint": "With a shield, keep {parry} held as the shot comes: that's a block. Without one, press {parry} as the arrow glints and it flies back."},
	{"id": "o_crowd", "room": "ring", "kind": "fell", "foes": ["knight", "knight", "shellback"], "spot": "M", "weak": 0.3, "slow": 1.15,
		"goal": "Three at once: fell them", "hint": "Only two strike at a time. The shellback slams the ground: the patch grows where it'll land, so step out. Its shell blocks from the front: get behind it."},
	{"id": "o_marked", "room": "ring", "kind": "marked", "secs": 45.0,
		"goal": "The marked guard: last as long as you can (%d)", "hint": "Their spells mark the sand where you stand. You can't parry or block them: move, or roll, before they burst."},
	# --- the crafter's yard, then the tournament --------------------------------------------
	{"id": "o_wand", "room": "yard", "kind": "station", "thing": "crafter",
		"goal": "The crafter by the gate: press {use}", "hint": "The robed figure with the glowing wand. Step up and press {use}."},
	{"id": "o_cast", "room": "yard", "kind": "cast", "need": 2,
		"goal": "Cast the wand at a post: {mark_key}", "hint": "Face a post and tap {mark_key}. The bar at the top is the wand's essence: each cast spends some."},
	{"id": "o_wheel", "room": "yard", "kind": "wheel",
		"goal": "Hold {mark_key}: choose another power on the wheel, then cast it", "hint": "Hold {mark_key}: the wheel opens and the game slows. Point at another power and let go (choosing never casts). Then tap {mark_key} to cast it."},
	{"id": "o_bout1", "room": "yard", "kind": "o_bout", "bout": 0,
		"goal": "Two rush you at once: the Burst throws them off", "hint": "Let them close in, then cast the Burst: it breaks the ground round you. Hold {mark_key} for the wheel to choose it."},
	{"id": "o_bout2", "room": "yard", "kind": "o_bout", "bout": 1,
		"goal": "A shooter among the pillars: the Bolt reaches them", "hint": "Choose the Bolt on the wheel and cast it at them between the pillars. The wand runs dry: wait for it to fill, or push it and feel the strain."},
	{"id": "o_bout3", "room": "yard", "kind": "o_bout", "bout": 2,
		"goal": "The marked guard again: raise the Ward against their spells", "hint": "Their spells can't be parried, but the Ward stops them: choose it on the wheel and cast it as their mark lights the sand."},
]
## The combat trial's marked guard, from the Noble's household: their
## weapon, armour and marks ([bond, part, step]), health and blows (times a
## rival's), how slowly their spells wind up, and their name. In the
## tournament's last bout they're back at "rematch" times that strength.
static var GUARD := {"name": "Corin, the Noble's guard", "weapon": "sword", "armor": "chain", "marks": [["stormcaller", "hand", 6], ["sandshaper", "brow", 6]],
	"hp": 1.5, "dmg": 0.9, "wind": 0.95, "rematch": 0.5}
## The tournament's bouts (the arena changes as tutorial.gd BOUTS says: open
## sand, pillars, fire jets): who steps up (tutorial.gd ROSTER keys, or
## "guard") and what the herald calls.
static var O_BOUTS := [
	{"who": ["spear", "axe"], "herald": "First, two at once: %s! Open sand, nowhere to hide."},
	{"who": ["archer"], "herald": "The pillars rise! Next: %s, who never misses twice."},
	{"who": ["guard"], "herald": "Fire on the sand! And last, marked at step six: %s!"},
]
## The purse a try starts with (until the Noble's wealth question sets it:
## storyboard scene 5). Plain essence, the currency.
static var PURSE_TRY := 60
## The armory's stock: "id" (a piece's base, or a belt item), its price in
## essence. What every new climber is given there, free.
static var STOCK := [
	{"id": "dagger", "price": 10}, {"id": "spear", "price": 14}, {"id": "axe", "price": 14}, {"id": "mace", "price": 14},
	{"id": "rapier", "price": 16}, {"id": "crossbow", "price": 18},
	{"id": "leather", "price": 12}, {"id": "chain", "price": 22}, {"id": "buckler", "price": 10},
	{"id": "draught", "price": 6}, {"id": "stamina", "price": 6}, {"id": "antidote", "price": 8},
]
static var GIVEN := {"draught": 2, "stamina": 2}
## The body statue: essence a press pours into a part.
static var POUR := 10
## The shrine's two boosts: an id, its name, what it adds (player.gd gfx:
## "strike" blows, "regen" stamina refill) and for how long (seconds).
static var BOOSTS := [
	{"id": "shrine_might", "name": "Shrine's Might", "fx": {"strike": 0.2}, "secs": 600.0, "line": "Your blows land 20% harder", "color": Color(1.0, 0.6, 0.35)},
	{"id": "shrine_breath", "name": "Shrine's Breath", "fx": {"regen": 0.3}, "secs": 600.0, "line": "Your stamina refills 30% faster", "color": Color(0.95, 0.85, 0.4)},
]
## The HUD hall: what's lit, for how long, and the Entity's word on each.
static var HUD_TOUR := [
	{"spot": "health", "secs": 3.5, "say": "The red bar is your health. Blows, traps and poison take it. At nothing, you fall."},
	{"spot": "stamina", "secs": 3.5, "say": "The green bar is stamina. Rolls, strikes and parries spend it; it comes back when you rest a moment."},
	{"spot": "belt", "secs": 3.5, "say": "That's your belt: the vials you bought. You'll use them soon."},
]
static var O_TEXT := {
	"hud": "%s  ·  %s\n%s%s",
	"places": {"ring": "The court's yard", "yard": "The city arena", "arena": "The city arena"},
	"place": "Under the court",
	"tournament": "The tournament",
	"door_say": "Whatever essence you didn't spend is kept for later. And look: that's you, up there.",
	"boost_say": "Two boosts from the shrine, for the trial. Here's everything working on you: the boosts, and what your gear does.",
	"done_title": "The tournament is won",
	"done_line": "The Noble grants you the Grace",
	"tried": "That was a try of the new opening: nothing in it was kept.",
	"free": "Two Healing Vials and two Stamina Vials, for every new climber",
	"stopped": "Enough! The arms-master steps between you.",
	"lasted": "Time! The arms-master calls it: you lasted.",
	"fell_say": "That is what a mark does. You'll need something like it.",
	"lasted_say": "You lasted against a mark. The arms-master will remember that: there's a recall scroll waiting for you at the tower's door.",
	"wand_say": "It's no mark. It's the nearest thing my hands can make.",
	"wand_on": "The wand glows for your %s",
	"gate": "The arena's gate opens",
	"gate_line": "The tournament: three bouts, the crowd watching",
	"retry": "Again, from this bout",
	"and": " and ",
	"grace_title": "You have the Grace",
	"grace": "The Noble rises: \"You have my Grace. Climb.\"",
	"done_scroll": "The recall scroll waits for you at the tower's door",
	"done_next": "Next: to the tower (still being built)",
}

var purse := 0
var bought: Array = []  # {id, price, slot, was} (put back: a full refund)
var invested := {}  # part -> essence poured at the statue
var used := {}  # things used (kind -> true)
var given := false
var hud_i := -1
var hud_t := 0.0
var wand = null  # the lent wand's bond (lent_wand.gd), while it's lent
var scroll_won := false  # lasted against the marked guard (the scroll, at the tower's door)
var guard_fell := false  # this try at the marked guard ended in a fall
var guard_body = null
var bout_bodies: Array = []  # this bout's rivals
var bout_tries := 0
var _base2 := 0
var _sel0 := 0
var _sel_cast := -1
var _swing_t := 0.0


## Begins the opening's run (arena.gd, the event's "opening"): its rooms
## from the scenes, this run's parts in place of a phase's.
func begin(a, _ph := 0, from := 0) -> void:
	arena = a
	main = a.main
	phase = 0
	parts = resolve_parts(main.floor_plan.get("training_rooms", []) if main.get("floor_plan") is Dictionary else [])
	purse = PURSE_TRY
	var p = main.player
	_keep = {"offhand": p.gear.get("offhand", {}).duplicate(true), "items": p.items.duplicate(), "essence": main.run_essence.duplicate(), "item_sel": p.item_sel,
		"melee": p.gear.get("melee", {}).duplicate(true), "ranged": p.gear.get("ranged", {}).duplicate(true), "weapon": String(p.weapon)}
	main.run_essence = {}
	p.items = {}  # (you arrive with nothing on your belt: the armory gives the vials)
	_hp_last = p.hp
	parries0 = arena.parries
	perfects0 = arena.perfects
	var laid: Array = main.floor_plan.get("training_rooms", []) if main.get("floor_plan") is Dictionary else []
	if not laid.is_empty():
		floor = OpeningFloor.new()
		main.add_child(floor)
		floor.setup(main, self, laid, 0)
	show_hud(false)  # (the HUD shows for the first time at the dressing room's door)
	i = -1
	_enter(clampi(from, 0, parts.size() - 1))


## O_PARTS with each "room" id turned into the room's place in the chain
## (parts whose room isn't in the scenes are left out).
static func resolve_parts(laid: Array) -> Array:
	var at := {}
	for r in laid:
		at[String(r["id"])] = int(r["index"])
	var out: Array = []
	for d in O_PARTS:
		if not at.has(String(d["room"])):
			continue
		var row: Dictionary = (d as Dictionary).duplicate(true)
		row["room_id"] = String(d["room"])
		row["room"] = int(at[String(d["room"])])
		row["phase"] = 0
		out.append(row)
	return out


func _enter(k: int) -> void:
	var d0: Dictionary = parts[k] if k >= 0 and k < parts.size() else {}
	if String(d0.get("kind", "")) == "o_bout" and ring == null:
		_to_arena()
	super(k)
	var d := step()
	var p = main.player
	match String(d.get("kind", "")):
		"hud":
			hud_i = -1
			hud_t = 0.0
		"belt":
			_base = arena._items_held(p)
		"dodge":
			_base = int(p.close_dodges)
		"riposte":
			_base = int(p.ripostes)
		"backstab":
			_base = int(p.backstabs)
		"shots":
			_base = int(p.blocked)
			_base2 = int(arena.parries)
		"marked":
			guard_fell = false
			_send_guard(1.0)
		"cast":
			_base = int(p.spells_cast)
		"wheel":
			_sel0 = int(wand.selected) if wand != null else 0
			_sel_cast = -1
		"o_bout":
			bout_wait = 1.6 if int(d.get("bout", 0)) == 0 else 0.8
			bout_sent = false
			bout_bodies = []
			bout_body = null
			if ring != null:
				ring.set_bout(int(d.get("bout", 0)))


## Each frame: the HUD hall's lights, then the part.
func tick(delta: float, p) -> void:
	if String(step().get("kind", "")) == "hud" and floor != null and floor.room_at == int(step().get("room", -1)):
		_hud_tour(delta)
	if wand != null:
		LentWand.refill(wand, delta)
	_partners(delta)
	super(delta, p)


## The sparring partners: slow wind-ups (a part's "slow"), and in the
## backstab part the partner stands swinging at the post, its back to you.
func _partners(delta: float) -> void:
	var d := step()
	var foes_now := foes()
	for e in foes_now:
		if is_instance_valid(e):
			e.wind_k = float(d.get("slow", 1.0))
	if not bool(d.get("busy", false)) or floor == null or foes_now.is_empty():
		return
	var posts: Array = floor.things_of("post", int(d.get("room", 0)))
	if posts.is_empty():
		return
	var e = foes_now[0]
	if not is_instance_valid(e):
		return
	var at: Vector2 = posts[0]["pos"]
	if e.is_physics_processing():
		e.set_physics_process(false)  # (it isn't fighting you: it's at the post)
		e.global_position = at + Vector2(-44, 0)
		e.reset_physics_interpolation()
	e.face = (at - e.global_position).normalized()
	_swing_t -= delta
	if _swing_t <= 0.0:
		_swing_t = 1.3
		main.fx_cone(e.global_position, e.face, 50.0, deg_to_rad(40.0), Color(0.9, 0.9, 1.0, 0.6))
		main.sfx_at(e.global_position, "swing", 0.9, -8.0)
		floor.shake_post(posts[0])
	e.queue_redraw()


func _hud_tour(delta: float) -> void:
	hud_t += delta
	var acc := 0.0
	var want := HUD_TOUR.size()
	for k in HUD_TOUR.size():
		acc += float(HUD_TOUR[k]["secs"])
		if hud_t < acc:
			want = k
			break
	if want != hud_i:
		hud_i = want
		if main.hud != null:
			main.hud.spot = String(HUD_TOUR[want]["spot"]) if want < HUD_TOUR.size() else ""
			main.hud.queue_redraw()
		if want < HUD_TOUR.size():
			main.GuideScript.say_text(String(HUD_TOUR[want]["say"]), true)
			main.sfx("tip_chime", 1.0 + 0.1 * want, -6.0, 0.0)


func hud_tour_done() -> bool:
	return hud_i >= HUD_TOUR.size()


func _check(d: Dictionary, p, delta: float) -> bool:
	var room := int(d.get("room", 0))
	match String(d.get("kind", "")):
		"station":
			return used.has(String(d.get("thing", ""))) and not main.menu_open()
		"door":
			var r: Rect2 = floor.rooms[room]["rect"] if floor != null else Rect2()
			if floor == null or p.global_position.x > r.end.x - 70.0:
				_show_hud()
				return true
			return false
		"hud":
			if floor == null:
				return true
			var hr: Rect2 = floor.rooms[room]["rect"]
			return hud_tour_done() and p.global_position.x > hr.end.x - 60.0
		"antidote":
			n = 1 if used.has("antidote") else 0
			return used.has("antidote") and p.item_count("antidote") == 0 and float(p.poison_t) <= 0.0
		"rest":
			return p.hp >= p.max_health() - 0.5 and p.sta >= p.sta_cap() - 0.5 and floor != null and floor.room_at == room
		"dodge":
			n = int(p.close_dodges) - _base
			return n >= int(d.get("need", 1))
		"riposte":
			n = int(p.ripostes) - _base
			return n >= int(d.get("need", 1))
		"backstab":
			n = int(p.backstabs) - _base
			return n >= int(d.get("need", 1))
		"shots":
			n = int(p.blocked) - _base + int(arena.parries) - _base2
			return n >= int(d.get("need", 1))
		"fell":
			return not _foes_due and not _foes.is_empty() and foes().is_empty()
		"marked":
			if guard_fell:
				return true
			var down: bool = guard_body == null or not is_instance_valid(guard_body) or bool(guard_body.get("dead")) or bool(guard_body.get("standing"))
			if down or t >= float(d.get("secs", 45.0)):
				scroll_won = true
				_stop_guard(String(O_TEXT["lasted"]), String(O_TEXT["lasted_say"]))
				return true
			return false
		"cast":
			n = int(p.spells_cast) - _base
			return wand != null and n >= int(d.get("need", 1))
		"wheel":
			if wand == null:
				return true
			if int(wand.selected) != _sel0 and _sel_cast < 0:
				_sel_cast = int(p.spells_cast)
			return _sel_cast >= 0 and int(p.spells_cast) > _sel_cast
		"o_bout":
			return _bout(d, delta)
	return super(d, p, delta)


## The HUD shows for the first time (the dressing room's door).
func _show_hud() -> void:
	if main.hud != null and not main.hud.visible:
		show_hud(true)
		main.GuideScript.say_text(String(O_TEXT["door_say"]), true)
		main.sfx("ready", 1.1, -4.0, 0.0)


## Shows or hides the HUD (its always-there core is drawn beside it: hud.gd).
func show_hud(on: bool) -> void:
	if main == null or main.hud == null:
		return
	main.hud.visible = on
	if main.hud.core != null and is_instance_valid(main.hud.core):
		main.hud.core.visible = on


## Use at a thing (opening_floor.gd use): what it opens.
func use_thing(kind: String) -> void:
	used[kind] = true
	var m = main.menu
	match kind:
		"mirror":
			if m != null:
				m.open("appearance", true)
		"armory":
			if not given:
				given = true
				for id in GIVEN:
					for _k in int(GIVEN[id]):
						main.player.add_item(String(id))
				main.fx_text(main.player.global_position + Vector2(0, -50), String(O_TEXT["free"]), Color(1.0, 0.86, 0.45))
			if m != null:
				m.open("armory", true)
		"statue":
			if m != null:
				m.open("statue", true)
		"crafter":
			var p = main.player
			if wand == null:
				var part := lead_invested()
				if part == "" or p.bonds.has(part):
					part = lead_part()
				wand = LentWand.lend(p, part, String(Towers.TOWERS.get(main.tower, {}).get("essence", "air")))
				if wand != null:
					mark_part = part
					main.fx_ring(p.global_position, LentWand.WAND["color"], 60.0, 0.5, 4.0)
					main.fx_text(p.global_position + Vector2(0, -60), String(O_TEXT["wand_on"]) % String(Bonds.PART_NAMES.get(part, part)).to_lower(), LentWand.WAND["color"])
					main.sfx("mark_form", 1.2, -4.0, 0.0)
					if main.touch != null:
						main.touch.queue_redraw()
			main.GuideScript.say_text(String(O_TEXT["wand_say"]), true)
		"shrine":
			var p = main.player
			for bt in BOOSTS:
				p.add_buff(String(bt["id"]), float(bt["secs"]), bt["fx"])
			main.fx_ring(p.global_position, Color(1.0, 0.86, 0.45), 70.0, 0.6, 5.0)
			main.sfx("clear", 1.2, -2.0, 0.0)
			main.GuideScript.say_text(String(O_TEXT["boost_say"]), true)
			if m != null:
				m.open("abilities", true)


# --- the purse: the armory and the statue (opening_pages.gd) ----------------------------------------

## Buys a stock row (gear goes straight on; a belt item onto the belt).
## "" if bought, else why not.
func buy(row: Dictionary) -> String:
	var price := int(row.get("price", 0))
	if price > purse:
		return "short"
	var id := String(row["id"])
	var p = main.player
	var rec := {"id": id, "price": price, "slot": "", "was": {}}
	if Gear.is_piece(id) or Gear.wearable(id):
		var slot := Gear.slot_of(id)
		rec["slot"] = slot
		rec["was"] = p.gear.get(slot, {}).duplicate(true) if p.gear.get(slot, {}) is Dictionary else {}
		p.gear[slot] = Gear.make(id)
		p.refresh_gear()
		if Gear.Weapons.WEAPONS.has(id):
			p.pending_weapon = id
	else:
		if not p.add_item(id):
			return "full"
	purse -= price
	bought.append(rec)
	main.sfx("pickup", 1.0, -4.0, 0.0)
	return ""


## Puts back the last of `id` bought: the whole price back.
func put_back(id: String) -> void:
	var p = main.player
	for k in range(bought.size() - 1, -1, -1):
		var rec: Dictionary = bought[k]
		if String(rec["id"]) != id:
			continue
		if String(rec["slot"]) != "":
			var was: Dictionary = rec["was"]
			if was.is_empty():
				p.gear.erase(String(rec["slot"]))
			else:
				p.gear[String(rec["slot"])] = was
			p.refresh_gear()
			if not p.slots().has(p.weapon):
				p.weapon = "fists"
		else:
			if p.item_count(id) <= 0:
				continue
			p.items[id] = p.item_count(id) - 1
			if p.item_count(id) <= 0:
				p.items.erase(id)
		purse += int(rec["price"])
		bought.remove_at(k)
		main.sfx("ui_back", 1.0, -4.0, 0.0)
		return


func bought_count(id: String) -> int:
	return bought.filter(func(r): return String(r["id"]) == id).size()


## Pours essence into a part at the statue (`back`: takes a pour back).
func pour(part: String, back := false) -> void:
	if back:
		if int(invested.get(part, 0)) >= POUR:
			invested[part] = int(invested[part]) - POUR
			purse += POUR
	elif purse >= POUR:
		invested[part] = int(invested.get(part, 0)) + POUR
		purse -= POUR
		main.sfx("chime", 0.9 + 0.05 * float(invested[part]) / POUR, -6.0, 0.0)
	if floor != null:
		var most := 1.0
		for v in invested.values():
			most = maxf(most, float(v))
		floor.invested = {}
		for k in invested:
			floor.invested[k] = float(invested[k]) / most


## The part poured into most ("" none).
func lead_invested() -> String:
	var best := ""
	var most := 0
	for part in invested:
		if int(invested[part]) > most:
			most = int(invested[part])
			best = String(part)
	return best


# --- the HUD -----------------------------------------------------------------------------------

## The line at the top: where you are and what to do, in your own keys.
func hud_text() -> String:
	var d := step()
	if d.is_empty():
		return String(O_TEXT["done_title"])
	var name := ""
	if floor != null and int(d.get("room", -1)) >= 0 and int(d["room"]) < floor.rooms.size():
		name = String(floor.rooms[int(d["room"])].get("name", ""))
	elif ring != null:
		name = String(O_TEXT["tournament"])
	var places: Dictionary = O_TEXT["places"]
	var place := String(places.get("arena" if ring != null else String(d.get("room_id", "")), O_TEXT["place"]))
	var need := int(d.get("need", 0))
	var count := "  ·  " + String(TEXT["count"]) % [mini(n, need), need] if need > 1 else ""
	var goal := words(d, "goal")
	if String(d.get("kind", "")) == "marked":
		goal = goal % maxi(0, int(ceil(float(d.get("secs", 45.0)) - t)))
	return Abilities.fill(main, String(O_TEXT["hud"]) % [place, name, goal, count])


## The chips under the line: the purse in the dressing room, the shrine's boosts.
func chips() -> Array:
	var out: Array = []
	var p = main.player
	if p == null:
		return out
	for bt in BOOSTS:
		var left: float = p.buff_left(String(bt["id"]))
		if left > 0.0:
			var col: Color = bt["color"]
			out.append({"id": "boost:" + String(bt["id"]), "text": String(bt["name"]), "gauge": clampf(left / float(bt["secs"]), 0.0, 1.0),
				"gauge_color": col, "color": col.lightened(0.25), "edge": col})
	return out


## Walking into a room: its own line (the scene's "say").
func room_entered(_k: int, room: Dictionary) -> void:
	var key := String(room.get("id", ""))
	var line := String(room.get("say", ""))
	if line != "" and not said.has(key):
		said[key] = true
		main.GuideScript.say_text(line, true)


## Everything as it was (arena.gd leave): the HUD back too.
func restore() -> void:
	if main != null:
		show_hud(true)
		if main.hud != null:
			main.hud.spot = ""
		main.use_here = ""
		var p = main.player
		if p != null:
			for bt in BOOSTS:
				p.buffs.erase(String(bt["id"]))
		_clear_bouts()
		if guard_body != null and is_instance_valid(guard_body):
			guard_body.queue_free()
		guard_body = null
		LentWand.take_back(main.player)
		wand = null
		mark_part = ""
		arena.ev.erase("opening_at")
	super()


# --- the combat trial ---------------------------------------------------------------------------

## The practice foes of a part spread over its spots (all of a part's foes
## at once: the three in the crowd each at their own).
func _foe_spot(d: Dictionary) -> Vector2:
	if floor != null and d.has("spot"):
		var r: Dictionary = floor.rooms[clampi(int(d.get("room", 0)), 0, floor.rooms.size() - 1)]
		var list: Array = r["pos"].get(String(d["spot"]), [])
		if not list.is_empty():
			return list[foes().size() % list.size()]
	return super(d)


## Felled practice foes come back, but not the crowd's (felling them is the
## part) nor anything in the bouts.
func _refill_foes(delta: float, d: Dictionary) -> void:
	if String(d.get("kind", "")) in ["fell", "marked", "o_bout"]:
		return
	super(delta, d)


## A rival's bond: one named outright (the guard's), else tutorial.gd's way.
func _mark_bond(how: String, k: int) -> String:
	if Bonds.BONDS.has(how) and how != LentWand.ID:
		return how
	return super(how, k)


## The marked guard steps up (`k`: their strength, 1 in the trial, GUARD
## "rematch" in the last bout).
func _send_guard(k: float):
	_clear_foes()
	var g: Dictionary = GUARD.duplicate(true)
	g["hp"] = float(GUARD["hp"]) * k
	g["dmg"] = float(GUARD["dmg"]) * (1.0 if k >= 1.0 else 0.75)
	var at: Vector2 = arena._spot()
	if floor != null:
		var r: Dictionary = floor.rooms[clampi(int(step().get("room", 0)), 0, floor.rooms.size() - 1)]
		var list: Array = r["pos"].get("k", [])
		at = list[0] if not list.is_empty() else (r["rect"] as Rect2).get_center()
	elif ring != null:
		at = ring.gate_spot(main.player)
	var body = _rival_body(g, at, 7)
	if body == null:
		return null
	body.rival_name = String(GUARD["name"])
	main.fx_ring(body.global_position, Color(1.0, 0.8, 0.5), 44.0, 0.4, 3.0)
	main.sfx("gong", 1.0, -4.0, 0.0)
	main.sfx("on_guard", 1.0, -6.0, 0.0)
	if floor != null:
		guard_body = body
	return body


## The marked fight ends: the guard stands down, you're made whole.
func _stop_guard(title: String, say: String) -> void:
	if guard_body != null and is_instance_valid(guard_body):
		if guard_body.has_method("stand_down"):
			guard_body.stand_down()
		else:
			guard_body.queue_free()
	guard_body = null
	main.banner = {"title": title.to_upper(), "lines": [], "t": 2.5}
	main.GuideScript.say_text(say, true)
	if main.player != null:
		_whole(main.player)


## A blow that would fell you: in the marked fight the arms-master stops it
## (no scroll); in a bout you try that bout again; anywhere else you stand
## again whole.
func spare() -> void:
	var p = main.player
	match part_kind():
		"marked":
			if not guard_fell:
				guard_fell = true
				_stop_guard(String(O_TEXT["stopped"]), String(O_TEXT["fell_say"]))
			return
		"o_bout":
			bout_tries += 1
			_clear_bouts()
			if p != null:
				_whole(p)
			main.banner = {"title": String(O_TEXT["retry"]).to_upper(), "lines": [], "t": 2.0}
			_enter(i)
			return
	if p != null:
		p.hp = p.max_health()
		_hp_last = p.hp


# --- the tournament ------------------------------------------------------------------------------

## The yard gives way to the arena: the rooms under the court are cleared,
## the floor is laid again as the arena (tutorial.gd plan_for, "opening_at")
## and the ring set up on it. What you carry and the wand stay with you.
func _to_arena() -> void:
	_clear_foes()
	if floor != null and is_instance_valid(floor):
		floor.clear()
		floor.queue_free()
	floor = null
	main.use_here = ""
	arena.ev["opening_at"] = "arena"
	main._start_floor(1)
	main.cleared = true
	main.ward = true
	main.stair_open = false
	main.room_view.stair_open = false
	var p = main.player
	if p != null and main.get("floor_plan") is Dictionary and main.floor_plan.has("start"):
		p.global_position = main.floor_plan["start"]
		p.reset_physics_interpolation()
	ring = ArenaScript.new()
	main.add_child(ring)
	ring.setup(main, self)
	main.banner = {"title": String(O_TEXT["gate"]).to_upper(), "lines": [String(O_TEXT["gate_line"])], "t": 3.0}
	main.sfx("gong", 0.8, -2.0, 0.0)


## A bout: its rivals step up after a moment; it's won once every one of
## them has yielded.
func _bout(d: Dictionary, delta: float) -> bool:
	var k := int(d.get("bout", 0))
	if not bout_sent:
		bout_wait -= delta
		if bout_wait <= 0.0:
			bout_sent = true
			_send_bout_o(k)
		return false
	var left: Array = bout_bodies.filter(func(b): return b != null and is_instance_valid(b) and not bool(b.get("dead")) and not bool(b.get("standing")))
	bout_body = left[0] if not left.is_empty() else null  # (the crowd's vial waits on a rival still fighting: training_arena.gd)
	if not left.is_empty():
		return false
	beaten += 1
	bout_bodies = []
	if k >= O_BOUTS.size() - 1:
		main.banner = {"title": String(O_TEXT["grace_title"]).to_upper(), "lines": [String(O_TEXT["grace"])], "t": 4.0}
		if ring != null:
			ring.herald_t = 3.0
	return true


## The bout's rivals step out of the far gate; the herald calls them.
func _send_bout_o(k: int) -> void:
	var b: Dictionary = O_BOUTS[clampi(k, 0, O_BOUTS.size() - 1)]
	var names: Array = []
	var gate: Vector2 = ring.gate_spot(main.player) if ring != null else arena._spot()
	var who: Array = b["who"]
	for j in who.size():
		var key := String(who[j])
		var body = null
		if key == "guard":
			body = _send_guard(float(GUARD["rematch"]))
		else:
			body = _rival_body(ROSTER.get(key, ROSTER["spear"]), gate + Vector2(0, (float(j) - 0.5 * float(who.size() - 1)) * 70.0), k * 3 + j + 1)
		if body == null:
			continue
		bout_bodies.append(body)
		names.append(String(body.rival_name))
		main.fx_ring(body.global_position, Color(1.0, 0.8, 0.5), 44.0, 0.4, 3.0)
	bout_name = String(O_TEXT["and"]).join(names)
	main.banner = {"title": (String(TEXT["bout_banner"]) % [k + 1, O_BOUTS.size()]).to_upper(), "lines": [String(TEXT["herald"]) % (String(b["herald"]) % bout_name)], "t": 3.0}
	if ring != null:
		ring.herald_t = 2.6
	main.sfx("gong", 1.0, -4.0, 0.0)
	main.sfx("on_guard", 1.0, -6.0, 0.0)


func _clear_bouts() -> void:
	for body in bout_bodies:
		if body != null and is_instance_valid(body):
			body.queue_free()
	bout_bodies = []
	bout_body = null


## The finish card's line: the Grace, the scroll if it was won, what's next.
func done_line() -> String:
	var bits: Array = [String(O_TEXT["done_line"])]
	if scroll_won:
		bits.append(String(O_TEXT["done_scroll"]))
	bits.append(String(O_TEXT["done_next"]))
	return "  ·  ".join(bits)


## The run's end: the wand handed back.
func _part_done(p) -> void:
	if i + 1 >= parts.size():
		LentWand.take_back(p)
		wand = null
		mark_part = ""
	super(p)
