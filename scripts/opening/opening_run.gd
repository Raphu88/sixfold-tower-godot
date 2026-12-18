extends "res://scripts/tutorial/tutorial.gd"
## THE NEW OPENING'S RUN under the Noble's court: the dressing room, then the
## gauntlet (storyboard scenes 6 and 7). The rooms are the editor scenes in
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
## Every word and number is here (and in the Data editor).

const SceneRooms := preload("res://scripts/opening/scene_rooms.gd")
const OpeningFloor := preload("res://scripts/opening/opening_floor.gd")
const Items := preload("res://scripts/items/items.gd")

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
	"hud": "Under the court  ·  %s\n%s%s",
	"door_say": "Whatever essence you didn't spend is kept for later. And look: that's you, up there.",
	"boost_say": "Two boosts from the shrine, for the trial. Here's everything working on you: the boosts, and what your gear does.",
	"done_title": "The gauntlet is done",
	"done_line": "Next, the combat trial (still being built)",
	"tried": "That was a try of the new opening: nothing in it was kept.",
	"free": "Two Healing Vials and two Stamina Vials, for every new climber",
}

var purse := 0
var bought: Array = []  # {id, price, slot, was} (put back: a full refund)
var invested := {}  # part -> essence poured at the statue
var used := {}  # things used (kind -> true)
var given := false
var hud_i := -1
var hud_t := 0.0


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
	super(k)
	var d := step()
	match String(d.get("kind", "")):
		"hud":
			hud_i = -1
			hud_t = 0.0
		"belt":
			_base = arena._items_held(main.player)


## Each frame: the HUD hall's lights, then the part.
func tick(delta: float, p) -> void:
	if String(step().get("kind", "")) == "hud" and floor != null and floor.room_at == int(step().get("room", -1)):
		_hud_tour(delta)
	super(delta, p)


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
	var need := int(d.get("need", 0))
	var count := "  ·  " + String(TEXT["count"]) % [mini(n, need), need] if need > 1 else ""
	return Abilities.fill(main, String(O_TEXT["hud"]) % [name, words(d, "goal"), count])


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
	super()
