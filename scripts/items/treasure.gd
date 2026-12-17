extends RefCounted
## TREASURE: trinkets and finery found in the tower, with no use but their
## worth. A treasure is a record like a piece of gear's (gear.gd make, rec:
## {"base", "rarity"}; slot "treasure"), so it lies on the floor, rides in
## the pack and waits in the stash like any piece, but it is never worn:
## walk over it and it goes into your pack if there's room (floor_loot.gd
## update_gear_drops). It takes a pack space, so it competes with spare
## gear: a bag gives more room, and the haul becomes a choice.
##
## A fall takes the haul (the pack and the belt: lost.gd), treasure with it;
## it's simply gone, never in a lost cache. Get out alive (a summit, the
## guardian's exit, a recall scroll, leaving the Proving) and it comes home
## in your pack, to keep in the stash until you sell it to the outfitter on
## the train (train.gd sell: for crystals of the kind you hold most of, its
## worth; nobody sells treasure, so it can never loop).
##
## Where it's found (FIND): now and then in a chest or a good room's cache,
## in a pocket's hoard (vaults.gd: its two chests that held crystals hold
## treasure now, the best one "hoard" pieces a row finer), and very rarely
## from a slain monster. Rarer and finer the
## higher the floor (ODDS): floors 7 to 12 clearly beat floors 1 to 6.
##
## SLOW GROWTH: treasure never adds crystals. It replaced part of the
## crystals finds gave (a pocket hoard's crystals, at about the same
## worth), so a thorough climb that gets out alive ends with about as many
## crystals as before once its treasure is sold (tests/parts/essence_pace.gd
## counts it at its sale worth); a fall now costs more.
##
## Names, words and numbers live here so they're easy to change (the Data
## editor): TREASURE (18 kinds, six of each rarity), ODDS, FIND, TEXT.

const Art := preload("res://scripts/draw/icon_art.gd")

## The kinds, in the order the Library lists them: six Common, six Fine,
## six Rare. "worth" is what the outfitter pays, in crystals; "look" is how
## its icon is drawn (icon_into); "color" its main colour.
const ORDER := [
	"silver_comb", "tarnished_locket", "bone_dice", "pewter_cup", "copper_bangle", "brass_bell",
	"jade_figurine", "silver_mirror", "pearl_earrings", "enamel_snuffbox", "amber_brooch", "ivory_knight",
	"gilded_chalice", "sapphire_diadem", "golden_idol", "star_ruby", "jeweled_hourglass", "emerald_scarab",
]
static var TREASURE := {
	"silver_comb": {"name": "Silver Comb", "rarity": "common", "worth": 3, "look": "comb", "color": Color(0.8, 0.82, 0.88),
		"desc": "a fine-toothed silver comb, a few teeth bent"},
	"tarnished_locket": {"name": "Tarnished Locket", "rarity": "common", "worth": 3, "look": "locket", "color": Color(0.62, 0.6, 0.52),
		"desc": "a locket gone dark with age; the picture inside has faded away"},
	"bone_dice": {"name": "Bone Dice", "rarity": "common", "worth": 2, "look": "dice", "color": Color(0.9, 0.85, 0.72),
		"desc": "a pair of carved bone dice, worn smooth by some climber's luck"},
	"pewter_cup": {"name": "Pewter Cup", "rarity": "common", "worth": 3, "look": "cup", "color": Color(0.6, 0.63, 0.68),
		"desc": "a heavy pewter drinking cup, dented on one side"},
	"copper_bangle": {"name": "Copper Bangle", "rarity": "common", "worth": 2, "look": "bangle", "color": Color(0.82, 0.5, 0.3),
		"desc": "a plain copper bangle, green at the seam"},
	"brass_bell": {"name": "Brass Hand Bell", "rarity": "common", "worth": 4, "look": "bell", "color": Color(0.86, 0.66, 0.32),
		"desc": "a small brass bell with a wooden handle; it still rings true"},
	"jade_figurine": {"name": "Jade Figurine", "rarity": "fine", "worth": 7, "look": "figurine", "color": Color(0.42, 0.74, 0.52),
		"desc": "a little seated figure carved from green jade"},
	"silver_mirror": {"name": "Silver Hand Mirror", "rarity": "fine", "worth": 6, "look": "mirror", "color": Color(0.82, 0.84, 0.9),
		"desc": "a hand mirror in a chased silver frame"},
	"pearl_earrings": {"name": "Pearl Earrings", "rarity": "fine", "worth": 6, "look": "pearls", "color": Color(0.94, 0.92, 0.88),
		"desc": "two pearls on gold wires, a matched pair"},
	"enamel_snuffbox": {"name": "Enamel Snuffbox", "rarity": "fine", "worth": 5, "look": "box", "color": Color(0.32, 0.5, 0.86),
		"desc": "a tiny box of blue enamel with a gilt clasp"},
	"amber_brooch": {"name": "Amber Brooch", "rarity": "fine", "worth": 7, "look": "brooch", "color": Color(0.95, 0.62, 0.18),
		"desc": "a drop of amber in a gold setting, a moth caught inside"},
	"ivory_knight": {"name": "Ivory Chess Knight", "rarity": "fine", "worth": 8, "look": "knight", "color": Color(0.95, 0.9, 0.8),
		"desc": "a chess knight in old ivory, from a set long scattered"},
	"gilded_chalice": {"name": "Gilded Chalice", "rarity": "rare", "worth": 14, "look": "chalice", "color": Color(0.95, 0.76, 0.32),
		"desc": "a tall chalice, gilded and set with garnets"},
	"sapphire_diadem": {"name": "Sapphire Diadem", "rarity": "rare", "worth": 16, "look": "diadem", "color": Color(0.88, 0.84, 0.9),
		"desc": "a slim silver diadem crowned with a sapphire"},
	"golden_idol": {"name": "Golden Idol", "rarity": "rare", "worth": 15, "look": "figurine", "color": Color(0.96, 0.78, 0.3),
		"desc": "a squat golden idol, heavier than it looks"},
	"star_ruby": {"name": "Star Ruby", "rarity": "rare", "worth": 18, "look": "gem", "color": Color(0.88, 0.16, 0.26),
		"desc": "a ruby as big as a thumbnail, a pale star in its heart"},
	"jeweled_hourglass": {"name": "Jeweled Hourglass", "rarity": "rare", "worth": 13, "look": "hourglass", "color": Color(0.9, 0.72, 0.34),
		"desc": "an hourglass in a jeweled gold frame; the sand runs silver"},
	"emerald_scarab": {"name": "Emerald Scarab", "rarity": "rare", "worth": 12, "look": "scarab", "color": Color(0.2, 0.72, 0.42),
		"desc": "a beetle carved from a single emerald, its legs in gold"},
}

## How rare a find is by floor: from floor "from" on, the weights of each
## rarity. A pocket's hoard rolls a row higher (`higher`).
static var ODDS := [
	{"from": 1, "common": 85, "fine": 15, "rare": 0},
	{"from": 4, "common": 65, "fine": 30, "rare": 5},
	{"from": 7, "common": 35, "fine": 45, "rare": 20},
	{"from": 10, "common": 20, "fine": 45, "rare": 35},
]

## Where it's found: the chance a chest holds one (floors 1 to 6, and from
## "high_from" on), a rich chest's times, a good room's cache's chance, a
## slain monster's (not on floor 1: "monster_from"; a guardian never: it
## leaves its own piece), how many a pocket's best hoard chest holds and how
## many rows higher it rolls (its lesser chest holds one at the floor's).
static var FIND := {"chest": 0.015, "chest_high": 0.03, "high_from": 7, "rich": 2.0, "cache": 0.12, "monster": 0.0015, "monster_from": 2, "hoard": 2, "hoard_higher": 1}

static var TEXT := {
	"slot": "Treasure",
	"found": "Treasure: %s",
	"packed": "Into your pack: %s",
	"pack_full": "Your pack is full: make room to take it",
	"worth": "Worth %d crystals to the outfitter",
	"tag": "Treasure",
	"stat": "Worth",
	"stat_value": "%d crystals",
	"note": "No use but its worth: sell it to the outfitter on the train. It takes a space in your pack, and a fall loses it with the pack.",
	"sold": "Sold %s for %s",
}


## Is this (a record, a code or an id) a treasure?
static func is_treasure(g) -> bool:
	return TREASURE.has(base_id(g))


static func base_id(g) -> String:
	if g is Dictionary:
		return String(g.get("base", ""))
	if g is String or g is StringName:
		return String(g).get_slice(";", 0)
	return ""


## What the outfitter pays for it, in crystals (0 for anything else).
static func worth(g) -> int:
	return int(TREASURE.get(base_id(g), {}).get("worth", 0))


## Its rarity ("common", "fine" or "rare").
static func rarity_of(id: String) -> String:
	return String(TREASURE.get(id, {}).get("rarity", "common"))


## The kinds of a rarity, in ORDER.
static func of_rarity(r: String) -> Array:
	return ORDER.filter(func(id): return rarity_of(id) == r)


## The odds row for a floor, `higher` rows up: {rarity: weight}.
static func odds(floor_num: int, higher := 0) -> Dictionary:
	var i := 0
	for k in ODDS.size():
		if floor_num >= int(ODDS[k]["from"]):
			i = k
	var row: Dictionary = ODDS[mini(i + maxi(higher, 0), ODDS.size() - 1)]
	return {"common": float(row["common"]), "fine": float(row["fine"]), "rare": float(row["rare"])}


## A rarity drawn for this floor.
static func roll_rarity(floor_num: int, higher := 0) -> String:
	var o := odds(floor_num, higher)
	var total := 0.0
	for r in o:
		total += float(o[r])
	var roll := randf() * maxf(total, 0.001)
	for r in ["common", "fine", "rare"]:
		roll -= float(o[r])
		if roll < 0.0:
			return r
	return "common"


## A treasure's id drawn for this floor (its rarity by ODDS, then any of
## that rarity's six).
static func roll_id(floor_num: int, higher := 0) -> String:
	var list := of_rarity(roll_rarity(floor_num, higher))
	return String(list[randi() % list.size()]) if not list.is_empty() else String(ORDER[0])


## A treasure found on this floor, as a record (gear.gd make).
static func roll(floor_num: int, higher := 0) -> Dictionary:
	return load("res://scripts/items/gear.gd").make(roll_id(floor_num, higher))


## What a treasure found on this floor is worth on average (the pace test).
static func expected_worth(floor_num: int, higher := 0) -> float:
	var o := odds(floor_num, higher)
	var total := 0.0
	var sum := 0.0
	for r in o:
		var list := of_rarity(r)
		if list.is_empty():
			continue
		var avg := 0.0
		for id in list:
			avg += float(TREASURE[id]["worth"])
		avg /= list.size()
		sum += float(o[r]) * avg
		total += float(o[r])
	return sum / maxf(total, 0.001)


## The chance a chest on this floor holds one (`rich`: a dead end's chest).
static func chest_chance(floor_num: int, rich := false) -> float:
	var c := float(FIND["chest_high"] if floor_num >= int(FIND["high_from"]) else FIND["chest"])
	return c * (float(FIND["rich"]) if rich else 1.0)


## The chance a slain monster on this floor leaves one.
static func monster_chance(floor_num: int) -> float:
	return float(FIND["monster"]) if floor_num >= int(FIND["monster_from"]) else 0.0


## The kind of crystal selling treasure pays in: the kind you hold most of
## (the crystal kinds' held-most-first rule), or `fallback` if you hold none.
static func sell_kind(profile, fallback := "stone") -> String:
	var best := ""
	var most := 0.0
	if profile != null:
		for c in profile.crystals:
			if c is Dictionary and float(c.get("amount", 0.0)) > most:
				most = float(c["amount"])
				best = String(c.get("kind", ""))
	return best if best != "" else fallback


# --- drawing ---------------------------------------------------------------------
# Small icons in the gear icons' style (icon_art.gd: shaded from the top-left,
# an ink outline, gold warm and silver cool, a sharp shine on gems).

## A treasure's icon into a Batch, around `c`, half-size `s`.
static func icon_into(b, id: String, c: Vector2, s: float) -> void:
	var d: Dictionary = TREASURE.get(id, {})
	if d.is_empty():
		return
	var u := Art.unit(s)
	var col: Color = d["color"]
	var lod := Art.detail(s)
	var P := func(arr: Array) -> PackedVector2Array: return Art.pts(c, u, arr)
	var gold := Art.GOLD
	match String(d["look"]):
		"comb":
			Art.shape(b, Art.rrect(Rect2(c + Vector2(-8.0, -6.0) * u, Vector2(16.0, 5.0) * u), 2.0 * u), col, s, "metal")
			for k in 9:
				var x := -7.0 + k * 1.75
				Art.rod(b, c + Vector2(x, -1.6) * u, c + Vector2(x, 6.4 - (1.2 if k == 3 else 0.0)) * u, 0.9 * u, col.darkened(0.05), s, "metal", k % 3 == 0)
			if lod > 0:
				b.line(c + Vector2(-6.0, -3.6) * u, c + Vector2(6.0, -3.6) * u, Color(col.darkened(0.4), 0.7), maxf(0.5, 0.4 * u))
		"locket":
			Art.arc_rod(b, c + Vector2(0, -5.0) * u, 3.4 * u, PI, TAU, 0.8 * u, col.darkened(0.1), s, "metal")
			Art.orb(b, c + Vector2(0, 2.0) * u, 6.2 * u, col, s, "metal")
			Art.orb(b, c + Vector2(0, 2.0) * u, 3.0 * u, col.darkened(0.25), s, "metal", false)
			Art.orb(b, c + Vector2(0, -5.8) * u, 1.2 * u, col.lightened(0.1), s, "metal")
		"dice":
			for k in [[Vector2(-3.6, 1.6), 0.18], [Vector2(3.6, -1.4), -0.22]]:
				var at: Vector2 = c + k[0] * u
				var sq := Art.rrect(Rect2(at - Vector2(3.6, 3.6) * u, Vector2(7.2, 7.2) * u), 1.4 * u)
				for i in sq.size():
					sq[i] = at + (sq[i] - at).rotated(k[1])
				Art.shape(b, sq, col, s, "")
				for p in [Vector2(-1.6, -1.6), Vector2(1.6, 1.6), Vector2(0, 0)]:
					b.circle(at + (p * u).rotated(k[1]), maxf(0.6, 0.65 * u), Color(0.2, 0.14, 0.12), 10)
		"cup":
			var cup: PackedVector2Array = P.call([Vector2(-6.4, -6.4), Vector2(6.4, -6.4), Vector2(5.2, 5.6), Vector2(4.0, 7.2), Vector2(-4.0, 7.2), Vector2(-5.2, 5.6)])
			Art.arc_rod(b, c + Vector2(6.4, 0.0) * u, 3.4 * u, -PI / 2.0, PI / 2.0, 1.4 * u, col.darkened(0.12), s, "metal")
			Art.shape(b, cup, col, s, "metal")
			b.polygon(Art.oval(c + Vector2(0, -6.4) * u, Vector2(6.0, 1.4) * u, 0.0, 16), col.darkened(0.45))
			if lod > 0:
				b.line(c + Vector2(-5.6, -2.4) * u, c + Vector2(5.4, -2.4) * u, Color(col.darkened(0.3), 0.6), maxf(0.5, 0.4 * u))
		"bangle":
			Art.arc_rod(b, c + Vector2(0, 0.8) * u, 6.4 * u, 0.0, TAU, 2.4 * u, col, s, "metal")
			if lod > 0:
				for k in 6:
					var a := TAU * k / 6.0 + 0.3
					b.circle(c + Vector2(0, 0.8) * u + Vector2.from_angle(a) * 6.4 * u, maxf(0.5, 0.5 * u), Color(col.lightened(0.35), 0.8), 8)
		"bell":
			Art.rod(b, c + Vector2(0, -9.0) * u, c + Vector2(0, -4.8) * u, 2.2 * u, Art.WOOD, s, "wood")
			var bell := Art.smooth(P.call([Vector2(0, -5.6), Vector2(3.6, -4.4), Vector2(4.6, 0.6), Vector2(7.4, 5.4), Vector2(-7.4, 5.4), Vector2(-4.6, 0.6), Vector2(-3.6, -4.4)]), 3)
			Art.shape(b, bell, col, s, "gold")
			Art.orb(b, c + Vector2(0.6, 6.8) * u, 1.5 * u, col.darkened(0.3), s, "gold")
		"figurine":
			var kind := "gem" if id == "jade_figurine" else "gold"
			var body := Art.smooth(P.call([Vector2(-6.4, 8.0), Vector2(-5.8, 1.8), Vector2(-3.2, -1.6), Vector2(3.2, -1.6), Vector2(5.8, 1.8), Vector2(6.4, 8.0)]), 3)
			Art.shape(b, body, col, s, kind)
			Art.orb(b, c + Vector2(0, -5.2) * u, 3.6 * u, col, s, kind)
			Art.shape(b, Art.rrect(Rect2(c + Vector2(-7.4, 7.0) * u, Vector2(14.8, 2.4) * u), 0.8 * u), col.darkened(0.22), s, kind, Art.THIN)
			if lod > 0:
				b.line(c + Vector2(-2.6, 2.6) * u, c + Vector2(2.6, 2.6) * u, Color(col.darkened(0.4), 0.7), maxf(0.5, 0.45 * u))
				b.circle(c + Vector2(-1.2, -5.6) * u, maxf(0.4, 0.4 * u), Color(col.darkened(0.5), 0.8), 8)
				b.circle(c + Vector2(1.2, -5.6) * u, maxf(0.4, 0.4 * u), Color(col.darkened(0.5), 0.8), 8)
		"mirror":
			Art.rod(b, c + Vector2(2.4, 3.0) * u, c + Vector2(6.6, 9.0) * u, 2.0 * u, col.darkened(0.15), s, "metal")
			Art.orb(b, c + Vector2(-1.4, -2.4) * u, 6.8 * u, col, s, "metal")
			var glass := Art.oval(c + Vector2(-1.4, -2.4) * u, Vector2(5.0, 5.0) * u, 0.0, 22)
			Art.grad(b, glass, Color(0.82, 0.92, 1.0), Color(0.56, 0.7, 0.86), Color(0.34, 0.42, 0.6))
			Art.shine(b, c + Vector2(-3.2, -4.6) * u, 2.6 * u, 0.9 * u, -0.7, 0.7)
		"pearls":
			for x in [-3.8, 3.8]:
				Art.arc_rod(b, c + Vector2(x, -4.4) * u, 1.8 * u, PI, TAU, 0.6 * u, gold, s, "gold")
				b.line(c + Vector2(x + 1.8, -4.4) * u, c + Vector2(x, 0.4) * u, gold, maxf(0.6, 0.6 * u))
				Art.orb(b, c + Vector2(x, 3.4) * u, 3.4 * u, col, s, "gem")
		"box":
			Art.shape(b, Art.rrect(Rect2(c + Vector2(-7.4, -2.4) * u, Vector2(14.8, 8.8) * u), 1.4 * u), col, s, "gem")
			Art.shape(b, Art.rrect(Rect2(c + Vector2(-8.0, -5.4) * u, Vector2(16.0, 3.6) * u), 1.2 * u), col.lightened(0.08), s, "gem", Art.THIN)
			Art.shape(b, Art.rrect(Rect2(c + Vector2(-1.2, -2.6) * u, Vector2(2.4, 3.0) * u), 0.5 * u), gold, s, "gold", Art.THIN)
			if lod > 0:
				b.line(c + Vector2(-6.0, 3.4) * u, c + Vector2(6.0, 3.4) * u, Color(gold, 0.7), maxf(0.5, 0.45 * u))
		"brooch":
			Art.orb(b, c, 7.4 * u, gold, s, "gold")
			var drop := Art.oval(c, Vector2(4.6, 5.6) * u, 0.0, 20)
			Art.shape(b, drop, col, s, "gem", Art.THIN)
			if lod > 0:
				b.polygon(Art.oval(c + Vector2(0.6, 0.8) * u, Vector2(1.6, 0.8) * u, 0.4, 10), Color(0.3, 0.18, 0.08, 0.7))
			Art.shine(b, c + Vector2(-1.6, -2.4) * u, 1.6 * u, 0.7 * u, -0.6, 0.75)
		"knight":
			var horse := Art.smooth(P.call([Vector2(-4.6, 6.2), Vector2(-4.0, -1.0), Vector2(-2.4, -6.4), Vector2(1.6, -8.2), Vector2(5.6, -3.4),
				Vector2(4.4, -1.4), Vector2(1.2, -2.6), Vector2(3.4, 2.4), Vector2(4.2, 6.2)]), 3)
			Art.shape(b, horse, col, s, "")
			Art.shape(b, Art.rrect(Rect2(c + Vector2(-6.6, 5.6) * u, Vector2(13.2, 3.2) * u), 1.0 * u), col.darkened(0.12), s, "", Art.THIN)
			if lod > 0:
				b.circle(c + Vector2(1.4, -4.4) * u, maxf(0.5, 0.55 * u), Color(0.25, 0.18, 0.14), 8)
				b.line(c + Vector2(-2.6, -5.2) * u, c + Vector2(-3.4, 1.0) * u, Color(col.darkened(0.35), 0.7), maxf(0.5, 0.45 * u))
		"chalice":
			var bowl := Art.smooth(P.call([Vector2(-6.6, -7.4), Vector2(6.6, -7.4), Vector2(5.4, -2.0), Vector2(1.4, 0.6), Vector2(-1.4, 0.6), Vector2(-5.4, -2.0)]), 3)
			Art.rod(b, c + Vector2(0, 0.0) * u, c + Vector2(0, 6.0) * u, 1.8 * u, col.darkened(0.08), s, "gold")
			Art.shape(b, P.call([Vector2(-5.4, 8.8), Vector2(5.4, 8.8), Vector2(3.4, 5.6), Vector2(-3.4, 5.6)]), col.darkened(0.1), s, "gold", Art.THIN)
			Art.shape(b, bowl, col, s, "gold")
			Art.orb(b, c + Vector2(0, 3.0) * u, 1.6 * u, Color(0.78, 0.12, 0.2), s, "gem")
			if lod > 0:
				for x in [-3.4, 3.4]:
					Art.orb(b, c + Vector2(x, -4.4) * u, 1.0 * u, Color(0.78, 0.12, 0.2), s, "gem")
		"diadem":
			Art.arc_rod(b, c + Vector2(0, 9.0) * u, 9.6 * u, PI * 1.12, PI * 1.88, 1.8 * u, col, s, "metal")
			for k in [[-5.2, 3.0], [5.2, 3.0]]:
				Art.shape(b, P.call([Vector2(k[0] - 1.4, k[1]), Vector2(k[0], k[1] - 4.0), Vector2(k[0] + 1.4, k[1])]), col, s, "metal", Art.THIN)
			Art.shape(b, P.call([Vector2(-2.6, 0.2), Vector2(0, -8.4), Vector2(2.6, 0.2)]), col, s, "metal", Art.THIN)
			Art.orb(b, c + Vector2(0, -1.8) * u, 2.6 * u, Color(0.22, 0.38, 0.92), s, "gem")
		"gem":
			var gem: PackedVector2Array = P.call([Vector2(-4.4, -6.4), Vector2(4.4, -6.4), Vector2(7.6, -1.8), Vector2(0, 8.2), Vector2(-7.6, -1.8)])
			Art.shape(b, gem, col, s, "gem")
			b.line(c + Vector2(-7.6, -1.8) * u, c + Vector2(7.6, -1.8) * u, Color(col.lightened(0.35), 0.7), maxf(0.5, 0.45 * u))
			b.line(c + Vector2(-2.0, -1.8) * u, c + Vector2(0, 8.2) * u, Color(col.darkened(0.3), 0.6), maxf(0.5, 0.4 * u))
			b.line(c + Vector2(2.0, -1.8) * u, c + Vector2(0, 8.2) * u, Color(col.darkened(0.3), 0.6), maxf(0.5, 0.4 * u))
			Art.spark(b, c + Vector2(-0.4, -0.2) * u, maxf(1.2, 2.4 * u), Color(1.0, 0.92, 0.95, 0.9))
		"hourglass":
			for y in [-8.0, 6.6]:
				Art.shape(b, Art.rrect(Rect2(c + Vector2(-6.4, y) * u, Vector2(12.8, 1.6) * u), 0.6 * u), col, s, "gold", Art.THIN)
			var glass: PackedVector2Array = P.call([Vector2(-4.6, -6.4), Vector2(4.6, -6.4), Vector2(0.8, -0.2), Vector2(4.6, 6.6), Vector2(-4.6, 6.6), Vector2(-0.8, -0.2)])
			Art.glass(b, glass, s, Color(0.85, 0.88, 0.95), c.y + 3.0 * u)
			for x in [-5.6, 5.6]:
				Art.rod(b, c + Vector2(x, -6.6) * u, c + Vector2(x, 6.8) * u, 1.0 * u, col, s, "gold")
			Art.orb(b, c + Vector2(0, -8.6) * u, 1.0 * u, Color(0.3, 0.6, 0.95), s, "gem")
		"scarab":
			if lod > 0:
				for k in 3:
					var y := -2.0 + k * 3.0
					b.line(c + Vector2(-4.4, y) * u, c + Vector2(-7.6, y + 1.4) * u, gold, maxf(0.6, 0.6 * u))
					b.line(c + Vector2(4.4, y) * u, c + Vector2(7.6, y + 1.4) * u, gold, maxf(0.6, 0.6 * u))
			Art.orb(b, c + Vector2(0, -6.0) * u, 2.4 * u, col.darkened(0.2), s, "gem")
			var shell := Art.oval(c + Vector2(0, 1.4) * u, Vector2(5.2, 6.8) * u, 0.0, 22)
			Art.shape(b, shell, col, s, "gem")
			b.line(c + Vector2(0, -5.0) * u, c + Vector2(0, 8.0) * u, Color(col.darkened(0.4), 0.8), maxf(0.5, 0.5 * u))
			Art.shine(b, c + Vector2(-2.2, -1.2) * u, 1.2 * u, 2.4 * u, 0.3, 0.55)
