extends RefCounted
## The vessel (name to come; items.gd ITEMS["vessel"] holds its name): a
## sealed glass vessel bound in brass, the one way to carry CORE essence out
## of a tower. In the lore essence crystallizes as it leaves a tower and has
## to be broken down again; core essence (Making, Unmaking) never
## crystallizes at all, so without a vessel it can't be carried out.
##
## A vessel holds one core kind, up to CAPACITY. Once the climber has a path
## (secret.gd), the other core essence rises from great foes and passes
## through them; a vessel on the belt CAPTURES it instead (main.gd
## pass_through, capture below). Before a path is chosen nothing passes, and
## it waits, empty. It never takes the six kinds' essence: what a stair banks
## is all banked (vessels once kept tower essence "raw" at the stairs; that
## resource is gone, and an old save's raw vessel crystallizes: OLD_RAW).
##
## What it holds is unbanked: it sits on the belt like other items (one
## kind of item, never stacked), and a fall loses it with the belt. Survive
## the climb or read a recall scroll and it comes home, filled or not, into
## your chest on the train (profile.gd vessels); it is never broken into
## crystals like the rest of the belt (main.gd break_belt skips it). From the
## chest it can be packed onto your belt for the next climb, to keep filling.
##
## Where one comes from: crafted at the workshop's bench (by a Rune Artist,
## or the workshop's Rune Artist for anyone else: bench.gd) (BREW, a real
## cost), and very rarely a vault offers one (VAULT_CHANCE). It's a
## container: using what it holds empties it and the glass stays yours;
## only giving it away (a Noble's contract, a Maker, the bribe) parts with it.
##
## What a full one is for (vessel_page.gd and the bench put them on the train):
##   core work  at the bench's Vessel counter: a core rune on a piece
##              (gear.gd CORE_RUNES, Making's or Unmaking's, for CORE
##              "floors" floors), one rank past +3 (gear.gd RANK_CAP), or a
##              deep rune (LASTING_RUNES "deep_*")
##   contracts  now and then a Noble asks a climber with a path for a full
##              vessel of the other core essence (contracts.gd ASK): renown
##              and a Rare piece
##   offering   to a Maker when pleading for a change of path (makers.gd
##              PLEA_ODDS "vessel"), or as the Developer's bribe
##              (secret_bonds.gd BRIBE "vessel")
## Tinctures are crafted from crystals only (bench.gd, essence_flow.gd
## TINCTURE "craft"): a tincture is one of the six kinds, and core essence
## is none of them. The outfitter doesn't buy vessels (that would be a
## crystal faucet the slow growth couldn't hold); the cities pay instead.
##
## A vessel is {"kind": "" (empty) or a core kind, "amount": float}; in the
## chest it may also carry "packed": true (it goes up on your next climb).
## An old save's "catch" is ignored. Every word and number is here (or in
## items.gd's entry, gear.gd CORE_RUNES), so it's easy to rename or retune.

const Items := preload("res://scripts/items/items.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Gear := preload("res://scripts/items/gear.gd")
const Bench := preload("res://scripts/train/bench.gd")
const Draw := preload("res://scripts/draw/draw_util.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Art := preload("res://scripts/draw/icon_art.gd")
const OutfitterName := preload("res://scripts/train/outfitter_name.gd")

## Its item id on the belt (items.gd ITEMS).
const ID := "vessel"
## How much core essence one holds (30: a climb or two of great foes; kept
## from the first vessels so old saves' full ones stay full).
static var CAPACITY := 30.0
## A core rune (gear.gd CORE_RUNES) lasts this many floors worn (each stair
## counts one down), powered by one full vessel of core essence.
static var CORE := {"floors": 18}
## An old save's vessel holding the six kinds' "raw" essence (a resource
## that's gone): it crystallizes into crystals of its kind at this rate (a
## full one: 15, well under a light climb's; never a windfall) and the
## vessel waits empty, for core essence.
static var OLD_RAW := {"crystals": 0.5}
## The chance a full vault prize offers a vessel as its third card.
static var VAULT_CHANCE := 0.04
## Brewing one at the bench: its materials, in crystals of any kind (train.gd
## ANY: a vessel is a glass, not gear; the workshop's Rune Artist adds
## a premium for anyone without the mark: bench.gd price).
static var BREW := {"any": 150}
## Tests and dev: >= 0 replaces VAULT_CHANCE.
static var vault_force := -1.0

const BRASS := Color(0.86, 0.64, 0.3)
const GLASS := Color(0.62, 0.66, 0.74)

static var TEXT: Dictionary = OutfitterName.named({
	"captured": "+%d %s into the vessel  (%d / %d)",
	"full": "The vessel is full",
	"use_empty": "The vessel waits, empty, for core essence",
	"use_no_path": "The vessel waits, empty: choose a path first",
	"use": "The vessel holds %d / %d %s",
	"empty": "empty, for core essence",
	"part": "%d of %d %s",
	"full_of": "full of %s",
	"home": "Your vessel comes home to your stash: %s",
	"lost": "Lost with your belt: your vessel (%s)",
	"hud": "Vessel: %s",
	"hud_core": "It catches the core essence that isn't your path, from great foes, up to %d.",
	"hud_no_path": "It waits for your path: once you've chosen Making or Unmaking, it catches the other.",
	"hud_home": "Survive or recall and it comes home to your stash; fall and it's lost.",
	"desc_state": "It holds: %s",
	"catches": "It catches core essence: the one that isn't your path, from great foes. Core essence never crystallizes: only a vessel can carry it out of a tower.",
	# The train (vessel_page.gd)
	"shelf": "Vessels  ·  %d",
	"in_chest": "In your stash: safe between climbs.",
	"packed": "Packed for your next climb: it goes on your belt (one kind of item) and keeps filling. Fall, and it's lost with your belt.",
	"packed_tag": "packed",
	"going": "a vessel (%s)",
	"take": "Take it on your next climb",
	"leave": "Leave it in the stash",
	"took": "Packed for your next climb: the vessel",
	"left": "Back in the stash: the vessel",
	"belt_full": "your belt can't hold another kind",
	"lore": "Essence crystallizes as it leaves the tower. Core essence never does: a vessel is the only way to carry it out.",
	"uses_core": "Full, its core essence powers a core rune on a piece or work past the bench's limits (the Vessel counter), a Noble's contract, or an offering to a Maker or the Maker of Marks.",
	"no_trade": "{outfitter} doesn't buy vessels. The cities do: now and then a Noble asks for one (a contract).",
	# An old save's vessel of the six kinds' raw essence (OLD_RAW)
	"raw_back": "What your old vessels held of the towers' own essence has crystallized: %s, with your crystals now. A vessel carries core essence only, and yours wait empty for it.",
	"raw_back_kind": "%d %s",
	# The bench
	"brew_title": "Brew a vessel",
	"brew_desc": "A sealed glass vessel bound in brass. It goes in your stash, empty. Packed for a climb, it catches the core essence that isn't your path as it rises from great foes: the only way to carry core essence out of a tower.",
	"brew": "Brew a vessel",
	"brewed": "Brewed: a vessel, in your stash",
	"full_count": "Full vessels of core essence in your stash: %d",
	"no_full": "no full vessel of core essence in your stash",
	"deep_temper_head": "Past the limit: one rank more (uses a full vessel of core essence; the vessel stays, empty).",
	"deep_temper": "Temper to +%d",
	"deep_temper_ask": "Temper this piece to +%d? It uses the core essence in a full vessel (the vessel stays, empty).",
	"deep_only": "Only a piece tempered to +%d can go further",
	"deep_top": "Tempered past the limit already",
	"deep_rune_head": "A deep rune, twice a lasting rune's strength (uses a full vessel of core essence):",
	"deep_rune": "%s: %s",
	"deep_rune_ask": "Work %s into this piece? It uses the core essence in a full vessel (the vessel stays, empty).",
	"deep_has": "it already carries that deep rune",
	"deep_tempered": "Tempered past the limit: %s",
	"deep_inscribed": "Inscribed: %s on %s",
	"deep_note": "With a full vessel of core essence the bench can power a core rune on a piece, or go past its limits: one rank past +%d, or a deep rune at the Inscribe spell's full strength.",
	"core_head": "A core rune, powered by a full vessel of %s (lasts %d floors worn):",
	"core_rune": "%s: %s",
	"core_rune_ask": "Work the %s into this piece? It uses the full vessel of %s (the vessel stays, empty), and fades after %d floors worn.",
	"core_has": "it already carries that core rune",
	"core_none": "no full vessel of Making or Unmaking in your stash",
	"core_inscribed": "Core rune: %s on %s",
	"core_faded": "The %s fades from your %s",
	"core_left": "%s  ·  %d floors left",
	"core_replaces": "A new core rune replaces the one on it.",
	# Dev tools
	"dev": "Vessel",
	"dev_empty": "Give an empty vessel",
	"dev_full": "Give a full vessel",
	"dev_given": "A vessel: %s",
})


# --- records -------------------------------------------------------------------------

static func valid_kind(kind: String) -> bool:
	return Secret.is_kind(kind)


## A vessel record: empty, or `amount` of a core kind.
static func make(kind := "", amount := 0.0) -> Dictionary:
	if not valid_kind(kind) or amount <= 0.0:
		return {"kind": "", "amount": 0.0}
	return {"kind": kind, "amount": clampf(amount, 0.0, CAPACITY)}


## A vessel from a save (anything broken, or an old one of the six kinds'
## raw essence, reads as an empty vessel; load_list crystallizes the latter).
static func norm(v) -> Dictionary:
	if not (v is Dictionary):
		return make()
	var out := make(String(v.get("kind", "")), float(v.get("amount", 0.0)))
	if bool(v.get("packed", false)):
		out["packed"] = true
	return out


## The vessels from a save. With `profile`, an old vessel of the six kinds'
## raw essence crystallizes first (old_raw) and comes back empty.
static func load_list(raw, profile = null) -> Array:
	var out: Array = []
	if raw is Array:
		for v in raw:
			if v is Dictionary:
				old_raw(profile, v)
				out.append(norm(v))
	return out


## An old save's vessel holding the six kinds' raw essence: it crystallizes
## at OLD_RAW "crystals" into the profile's crystals of its kind, noted for
## the Entity's word on the train (take_line). Returns the crystals given.
static func old_raw(profile, v: Dictionary) -> float:
	var kind := String(v.get("kind", ""))
	var amount := float(v.get("amount", 0.0))
	if profile == null or not Essence.KINDS.has(kind) or amount <= 0.0:
		return 0.0
	var got := float(floor(minf(amount, CAPACITY) * clampf(float(OLD_RAW["crystals"]), 0.0, 1.0)))
	if got >= 1.0:
		profile.add_crystal(kind, got)
		var note: Dictionary = profile.get_meta("vessel_raw_back", {})
		note[kind] = float(note.get(kind, 0.0)) + got
		profile.set_meta("vessel_raw_back", note)
	return got


## The Entity's word on the train after an old save's raw vessels
## crystallized (main.gd open_train), once: "" if there's none.
static func take_line(profile) -> String:
	if profile == null or not profile.has_meta("vessel_raw_back"):
		return ""
	var note: Dictionary = profile.get_meta("vessel_raw_back", {})
	profile.remove_meta("vessel_raw_back")
	var parts: Array = []
	for k in note:
		parts.append(TEXT["raw_back_kind"] % [int(note[k]), Essence.display(String(k))])
	return TEXT["raw_back"] % ", ".join(parts) if not parts.is_empty() else ""


static func is_full(v) -> bool:
	return v is Dictionary and float(v.get("amount", 0.0)) >= CAPACITY - 0.001


## A full vessel of core essence (what the bench's core work and the offerings take).
static func full_core(v) -> bool:
	return is_full(v) and Secret.is_kind(String(v.get("kind", "")))


static func fill(v) -> float:
	return clampf(float(v.get("amount", 0.0)) / CAPACITY, 0.0, 1.0) if v is Dictionary else 0.0


## The colour of what it holds (the glass's own when empty).
static func color(v) -> Color:
	var k := String(v.get("kind", "")) if v is Dictionary else ""
	if fill(v) <= 0.0 or not Secret.is_kind(k):
		return GLASS
	return Secret.color(k)


## A kind's name as a vessel holds it: "Making", "Unmaking".
static func kind_name(kind: String) -> String:
	return Secret.display(kind)


static func title() -> String:
	return String(Items.ITEMS[ID]["name"])


## "empty, for core essence", "12 of 30 Unmaking", "full of Making".
static func state_text(v) -> String:
	if fill(v) <= 0.0:
		return TEXT["empty"]
	if is_full(v):
		return TEXT["full_of"] % kind_name(v["kind"])
	return TEXT["part"] % [int(floor(float(v["amount"]))), int(CAPACITY), kind_name(v["kind"])]


## Its card's line on what it catches (and, without a path yet, that it waits).
static func catch_line(profile = null) -> String:
	if profile != null and String(profile.get("path")) == "":
		return TEXT["catches"] + " " + TEXT["hud_no_path"]
	return TEXT["catches"]


## A vessel as a short text (for a slot's id): "kind:amount".
static func code(v) -> String:
	return "%s:%s" % [String(v.get("kind", "")), str(snappedf(float(v.get("amount", 0.0)), 0.01))]


## A slot's code read back (an old three-part code's last part is ignored).
static func decode(c: String) -> Dictionary:
	return make(c.get_slice(":", 0), float(c.get_slice(":", 1)) if c.get_slice_count(":") > 1 else 0.0)


# --- on the belt ---------------------------------------------------------------------

## The climber whose belt the item icon shows (set whenever one is touched).
static var _watched: WeakRef = null


static func watch(p) -> void:
	if p != null:
		_watched = weakref(p)


## The vessel on a climber's belt ({} if none). Edit it in place.
static func carried(p) -> Dictionary:
	if p == null or not ("vessel" in p) or p.item_count(ID) <= 0:
		return {}
	if not (p.vessel is Dictionary) or p.vessel.is_empty():
		p.vessel = make()
	return p.vessel


## A full vessel of core essence on the belt (what a Maker's offering takes).
static func full_on_belt(p) -> bool:
	return full_core(carried(p))


## Puts a vessel (`v`, empty if none) on the belt. False if the belt has no room.
static func give(main, v := {}) -> bool:
	var p = main.player
	if p == null or p.item_room(ID) != "":
		return false
	p.add_item(ID)
	p.vessel = norm(v)
	p.vessel.erase("packed")
	watch(p)
	main.tip("vessel")
	if is_full(p.vessel):
		main.tip("vessel_full")
	return true


## Takes the vessel off the belt; returns it ({} if there was none).
static func take(p) -> Dictionary:
	var v := carried(p)
	if v.is_empty():
		return {}
	p.items.erase(ID)
	p.vessel = {}
	if p.item_sel == ID:
		p.item_sel = p.selected_item()
	return v


## The other core essence passing through the climber (main.gd
## pass_through): a vessel on the belt holds what it can. Returns what's
## left to pass through (all of it without a vessel, without a path, for the
## path's own kind, a full one or one holding the other kind).
static func capture(main, kind: String, amount: float, from: Vector2) -> float:
	var p = main.player
	if p == null or p.dead or amount <= 0.0:
		return amount
	var path: String = main.profile.path
	if path == "" or kind == path or not Secret.is_kind(kind):
		return amount
	var v := carried(p)
	if v.is_empty() or (v["kind"] != "" and v["kind"] != kind):
		return amount
	var took := minf(CAPACITY - float(v["amount"]), amount)
	if took <= 0.001:
		return amount
	watch(p)
	v["kind"] = kind
	v["amount"] = minf(CAPACITY, float(v["amount"]) + took)
	var col := Secret.color(kind)
	var curl := Curl.new()
	curl.target = p
	curl.col = col
	curl.z_index = 10
	main.add_child(curl)
	curl.rise(from, clampi(int(ceil(took)), 5, 14))
	main.notices.feed(TEXT["captured"] % [int(round(took)), Secret.display(kind), int(floor(float(v["amount"]))), int(CAPACITY)], Color(col, 0.95), "essence")
	main.notices.note_essence("vessel:" + kind, took, Secret.display(kind), Color(col, 0.95))
	main.sfx("vessel_fill", 1.0, 0.0, 0.0)
	main.tip("vessel_capture")
	if is_full(v):
		curl.full = true
		main.tip("vessel_full")
	return amount - took


## Where the vessel hangs on the climber, from its centre: at the hip on
## its off-hand side, a little behind (the sword hand is player.gd's +side).
static func hip(p) -> Vector2:
	var a: Vector2 = p.aim if "aim" in p and p.aim != Vector2.ZERO else Vector2.RIGHT
	return -a * 2.5 - a.orthogonal() * 12.5 + Vector2(0, 2)


## The climber's drawing (player.gd _draw): the vessel at the hip, glowing
## with what it holds.
static func draw_on_climber(p, t: float) -> void:
	watch(p)
	var v := carried(p)
	if v.is_empty() or p.dead:
		return
	if not p.has_meta("vessel_told") and p.main != null:
		p.set_meta("vessel_told", true)  # (however it came: the Entity's first word on it)
		p.main.tip("vessel")
	var at := hip(p)
	var b := Draw.Batch.new()
	var k := fill(v)
	if k > 0.0:
		var col := color(v)
		var pulse := 0.85 + 0.15 * sin(t * (5.0 if is_full(v) else 2.5))
		UI.glow_into(b, at, 8.0 + 4.0 * k, col, (0.5 + 0.7 * k) * pulse)
	icon_into(b, at, 5.2, v)
	b.flush(p)


## The hover lines for a vessel: what it catches (or, with no path yet, that
## it waits for one), and that it comes home.
static func hud_lines(_v, profile = null) -> Array:
	var out: Array = [TEXT["hud_core"] % int(CAPACITY)]
	if profile != null and String(profile.get("path")) == "":
		out.append(TEXT["hud_no_path"])
	out.append(TEXT["hud_home"])
	return out


## The vessel by the health bar while you carry one (hud.gd): its icon and
## a thin gauge. Adds its tooltip to `tips`; returns the rect it covers.
static func hud_into(b, p, at: Vector2, tips: Array) -> Rect2:
	var v := carried(p)
	if v.is_empty():
		return Rect2()
	var col := color(v)
	if fill(v) > 0.0:
		UI.glow_into(b, at, 12.0, col, 0.5 + 0.6 * fill(v))
	icon_into(b, at + Vector2(0, -1), 8.5, v)
	# Its gauge: a slim gilt-framed bar under it.
	UI.gauge_into(b, Rect2(at + Vector2(-9, 13), Vector2(18, 3)), fill(v), col.lightened(0.2), -1.0, Color(), 0)
	var r := Rect2(at - Vector2(11, 11), Vector2(22, 27))
	tips.append([r, TEXT["hud"] % state_text(v), hud_lines(v, p.main.profile if "main" in p and p.main != null else null)])
	return r


## Using it from the belt only says what it holds (an empty one, that it
## waits for core essence, or for a path). It's never used up.
static func use(p) -> bool:
	var v := carried(p)
	var said: String
	if fill(v) <= 0.0:
		said = TEXT["use_empty"]
		if p.main != null and p.main.profile != null and String(p.main.profile.path) == "":
			said = TEXT["use_no_path"]
	else:
		said = TEXT["use"] % [int(floor(float(v["amount"]))), int(CAPACITY), kind_name(v["kind"])]
	p.main.fx_text(p.global_position + Vector2(0, -44), said, color(v).lightened(0.2))
	return false


## The end of a survived climb or a recall (main.gd): the vessel comes home
## to the chest. Returns the line to show ("" without one).
static func bring_home(main) -> String:
	var v := take(main.player)
	if v.is_empty():
		return ""
	main.profile.vessels.append(norm(v))
	main.profile.save()
	return TEXT["home"] % state_text(v)


## A fall (main.gd on_player_died): it's lost with the belt. Lines to show.
static func on_fall(main) -> Array:
	var v := take(main.player)
	if v.is_empty():
		return []
	return [TEXT["lost"] % state_text(v)]


## A vault's full prize (secret_doorways.gd vault_choices): very rarely its third card
## is a vessel (never on the first climb, nor if you carry one already).
static func vault_card(main, cards: Array) -> void:
	if main.first_climb or main.player == null or main.player.item_count(ID) > 0 or cards.size() < 3:
		return
	var chance: float = vault_force if vault_force >= 0.0 else VAULT_CHANCE
	if randf() < chance:
		cards[2] = ID


# --- in the chest ----------------------------------------------------------------------

## The index of the vessel packed for the next climb (-1 for none).
static func packed_index(profile) -> int:
	for i in profile.vessels.size():
		if bool(profile.vessels[i].get("packed", false)):
			return i
	return -1


## Packs vessel `i` for the next climb (only one goes up). "" if packed, else why not.
static func pack(profile, player, i: int) -> String:
	if i < 0 or i >= profile.vessels.size():
		return ""
	if packed_index(profile) < 0:
		var kinds := {}
		for k in player.carried():
			kinds[k] = true
		for k in profile.supplies:
			if int(profile.supplies[k]) > 0:
				kinds[k] = true
		if not kinds.has(ID) and kinds.size() >= player.belt_kinds():
			return TEXT["belt_full"]
	for v in profile.vessels:
		v.erase("packed")
	profile.vessels[i]["packed"] = true
	profile.save()
	return ""


static func unpack(profile, i: int) -> void:
	if i >= 0 and i < profile.vessels.size():
		profile.vessels[i].erase("packed")
		profile.save()


## Leaving the train (train.gd pack_up): the packed vessel goes on the belt.
static func pack_up(profile, player) -> void:
	watch(player)
	var i := packed_index(profile)
	if i < 0 or player.item_room(ID) != "":
		return
	var v: Dictionary = profile.vessels[i]
	profile.vessels.remove_at(i)
	player.add_item(ID)
	player.vessel = norm(v)
	player.vessel.erase("packed")


## The indices of the full vessels in the chest: of core essence (`want`
## "core", what the bench's core work and the offerings take), any (""), or
## of one core kind (a kind's id: a core rune, a Noble's contract).
static func full_list(profile, want := "core") -> Array:
	var out: Array = []
	var list = profile.get("vessels") if profile != null else null
	if list is Array:
		for i in list.size():
			var v = list[i]
			if not is_full(v):
				continue
			if want == "core" and not full_core(v):
				continue
			if want != "core" and want != "" and String(v.get("kind", "")) != want:
				continue
			out.append(i)
	return out


static func full_index(profile, want := "core") -> int:
	var l := full_list(profile, want)
	return l[0] if not l.is_empty() else -1


## Gives a full vessel away (the first of core essence, or `i`): an offering,
## the bribe, a Noble's contract. True if one was there.
static func use_full(profile, i := -1) -> bool:
	if i < 0:
		i = full_index(profile)
	if i < 0 or i >= profile.vessels.size() or not is_full(profile.vessels[i]):
		return false
	profile.vessels.remove_at(i)
	return true


## Uses what a full vessel holds (the first of core essence, or `i`): it's
## empty again and stays in the chest. True if one was there.
static func spend_full(profile, i := -1) -> bool:
	if i < 0:
		i = full_index(profile)
	if i < 0 or i >= profile.vessels.size() or not is_full(profile.vessels[i]):
		return false
	var v: Dictionary = profile.vessels[i]
	v["kind"] = ""
	v["amount"] = 0.0
	return true


# --- the bench (crafted: by a Rune Artist, or the workshop's for you) -------------------------

## What brewing one costs you: its materials, plus the Rune Artist's premium
## for anyone without the mark.
static func brew_cost(profile) -> Dictionary:
	return Bench.price(profile, BREW)


static func brew_why(profile) -> String:
	return Bench.short_of(profile, brew_cost(profile))


## Brews an empty vessel into the chest. "" if brewed, else why not.
static func brew(profile) -> String:
	var why := brew_why(profile)
	if why != "":
		return why
	Bench.pay(profile, brew_cost(profile))
	profile.vessels.append(make())
	profile.save()
	return ""


## The workshop's Rune Artist's fee for working a full vessel into a piece
## (a Rune Artist works it for nothing more than the vessel's essence).
static func work_fee(profile, ref: String) -> Dictionary:
	var g := Bench.piece(profile, ref)
	return Bench.work_fee(profile, Bench.Train.gear_kind(g)) if not g.is_empty() else {}


static func deep_temper_why(profile, ref: String) -> String:
	var g := Bench.piece(profile, ref)
	if g.is_empty() or not Bench.temperable(g):
		return Bench.TEXT["no_temper"]
	if int(g["rank"]) >= Gear.RANK_CAP:
		return TEXT["deep_top"]
	if int(g["rank"]) < Gear.MAX_RANK:
		return TEXT["deep_only"] % Gear.MAX_RANK
	if full_index(profile) < 0:
		return TEXT["no_full"]
	return Bench.short_of(profile, work_fee(profile, ref))


## Tempers a +3 piece one rank past the limit, using the core essence in a
## full vessel (the vessel stays, empty). "" if done.
static func deep_temper(profile, ref: String) -> String:
	var why := deep_temper_why(profile, ref)
	if why != "":
		return why
	Bench.pay(profile, work_fee(profile, ref))
	var g := Bench.piece(profile, ref)
	g["rank"] = Gear.RANK_CAP
	Bench.put(profile, ref, g)
	spend_full(profile)
	profile.save()
	return ""


## The deep rune for a lasting rune's id ("sharpness" -> "deep_sharpness").
static func deep_id(rune: String) -> String:
	return "deep_" + rune


## The lasting runes that have a deep form (in order).
static func deep_runes() -> Array:
	return Gear.LASTING_RUNES.keys().filter(func(r): return not Gear.LASTING_RUNES[r].get("deep", false) and Gear.LASTING_RUNES.has(deep_id(r)))


static func deep_rune_why(profile, ref: String, rune: String) -> String:
	var g := Bench.piece(profile, ref)
	if g.is_empty() or not Gear.LASTING_RUNES.has(deep_id(rune)):
		return Bench.TEXT["nothing"]
	if String(g.get("rune", "")) == deep_id(rune):
		return TEXT["deep_has"]
	if full_index(profile) < 0:
		return TEXT["no_full"]
	return Bench.short_of(profile, work_fee(profile, ref))


## Inscribes a deep rune (replacing any rune there), using the core essence
## in a full vessel (the vessel stays, empty). "" if done.
static func deep_rune(profile, ref: String, rune: String) -> String:
	var why := deep_rune_why(profile, ref, rune)
	if why != "":
		return why
	Bench.pay(profile, work_fee(profile, ref))
	var g := Bench.piece(profile, ref)
	g["rune"] = deep_id(rune)
	Bench.put(profile, ref, g)
	spend_full(profile)
	profile.save()
	return ""


# --- core runes (gear.gd CORE_RUNES): powered by a full vessel of core essence ----------------

## The core runes a core kind powers ("life": Making's, "unmaking": Unmaking's), in order.
static func core_runes(kind: String) -> Array:
	return Gear.CORE_RUNES.keys().filter(func(r): return String(Gear.CORE_RUNES[r]["core"]) == kind)


## The index of the first full vessel of a core kind in the chest (-1 for none).
static func full_of_kind(profile, kind: String) -> int:
	return full_index(profile, kind) if Secret.is_kind(kind) else -1


static func core_rune_why(profile, ref: String, rune: String) -> String:
	var g := Bench.piece(profile, ref)
	var d: Dictionary = Gear.CORE_RUNES.get(rune, {})
	if g.is_empty() or d.is_empty():
		return Bench.TEXT["nothing"]
	if String(g.get("core", {}).get("id", "")) == rune:
		return TEXT["core_has"]
	if full_of_kind(profile, String(d["core"])) < 0:
		return TEXT["core_none"]
	return Bench.short_of(profile, work_fee(profile, ref))


## Works a core rune into a piece (replacing any core rune there), using the
## full vessel of its core kind (the vessel stays, empty). It lasts CORE
## "floors" floors worn. "" if done.
static func core_rune(profile, ref: String, rune: String) -> String:
	var why := core_rune_why(profile, ref, rune)
	if why != "":
		return why
	Bench.pay(profile, work_fee(profile, ref))
	var g := Bench.piece(profile, ref)
	g["core"] = {"id": rune, "left": int(CORE["floors"])}
	Bench.put(profile, ref, g)
	spend_full(profile, full_of_kind(profile, String(Gear.CORE_RUNES[rune]["core"])))
	profile.save()
	return ""


## A stair (main.gd _arrive): every worn piece's core rune counts a floor
## down; one that reaches 0 fades. An heirloom's own record follows its worn
## copy (its count carries over to the next climb). Returns the lines to show.
static func wear_core_runes(main) -> Array:
	var p = main.player
	if p == null or not ("gear" in p):
		return []
	var lines: Array = []
	var changed := false
	for slot in p.gear.keys():
		var g = p.gear[slot]
		if not (g is Dictionary) or not (g.get("core") is Dictionary):
			continue
		var before: Dictionary = g.duplicate(true)
		var c: Dictionary = g["core"]
		c["left"] = int(c.get("left", 0)) - 1
		var rune := String(c.get("id", ""))
		if int(c["left"]) <= 0:
			g.erase("core")
			changed = true
			lines.append(TEXT["core_faded"] % [String(Gear.CORE_RUNES.get(rune, {}).get("name", rune)), Gear.display(g).to_lower()])
		_sync_heirloom(main.profile, String(slot), before, g)
	if changed:
		p.refresh_gear()
	return lines


## Writes a worn heirloom copy's core rune back to the heirloom it came from.
static func _sync_heirloom(profile, slot: String, before: Dictionary, now: Dictionary) -> void:
	if profile == null:
		return
	var hs: String = Gear.heirloom_slot_for_carry(slot)
	if hs == "" or not profile.heirlooms.has(hs):
		return
	var list := Gear.heirloom_pieces(profile.heirlooms, hs)
	for i in list.size():
		var h: Dictionary = list[i]
		if Gear.same(h, before) and String(h.get("core", {}).get("id", "")) == String(before.get("core", {}).get("id", "")) and int(h.get("core", {}).get("left", 0)) == int(before.get("core", {}).get("left", 0)):
			if now.has("core"):
				h["core"] = now["core"].duplicate()
			else:
				h.erase("core")
			if hs == "rings":
				profile.heirlooms[hs] = list
			else:
				profile.heirlooms[hs] = h
			return


# --- drawing -------------------------------------------------------------------------------

## The vessel's icon, drawn in code, centred on `c` (about 2*s across): a
## round glass belly bound in brass bands, a brass collar and a sealed domed
## cap. What it holds fills the belly in its colour (Making green, Unmaking
## violet); a full one glows and glints.
static func draw_icon(ci: CanvasItem, c: Vector2, s: float, v, alpha := 1.0) -> void:
	var b := Draw.Batch.new()
	icon_into(b, c, s, v)
	if alpha < 0.999:
		for i in b.cols.size():
			b.cols[i].a *= alpha
	b.flush(ci)


## The belt's vessel (items.gd icon_into hands "vessel" here): the watched
## climber's, else an empty one.
static func belt_into(b, c: Vector2, s: float) -> void:
	var p = _watched.get_ref() if _watched != null else null
	icon_into(b, c, s, carried(p) if p != null and is_instance_valid(p) else make())


static func icon_into(b, c: Vector2, s: float, v) -> void:
	s = Art.size_step(s)
	var k := snappedf(fill(v), 0.02)
	var key := "vessel|%s|%.2f|%.2f|%s" % [String(v.get("kind", "")) if v is Dictionary else "", k, s, is_full(v)]
	Art.cached(b, key, c, func(nb): _icon_art(nb, s, v, k))


## The vessel's icon around (0, 0) (icon_art.gd's style).
static func _icon_art(b, s: float, v, k: float) -> void:
	var u := Art.unit(s)
	var col := color(v)
	var full := is_full(v)
	var bc := Vector2(0, 2.6) * u
	var r := 6.4 * u
	if full:
		Art.soft(b, bc, r * 1.9, Color(col, 0.5))
	# The glass belly, filled to `k` (from the bottom).
	var belly := Art.oval(bc, Vector2(r, r), 0.0, 32)
	Art.glass(b, belly, s, col, bc.y + r - 2.0 * r * k if k > 0.0 else INF, 0.8 if full else 0.0)
	# Brass bands: two straps over the belly and one round it.
	for sx in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 13:
			var a := lerpf(-PI * 0.42, PI * 0.42, i / 12.0)
			pts.append(bc + Vector2(sx * r * 0.5 * cos(a), r * 0.98 * sin(a)))
		for i in 12:
			b.line(pts[i], pts[i + 1], Art.INK, maxf(1.4 * u, 1.1) + Art.ol(s))
		for i in 12:
			b.line(pts[i], pts[i + 1], BRASS.darkened(0.1), maxf(0.8 * u, 0.7))
	Art.rod(b, bc + Vector2(-r + 0.2 * u, 0.6 * u), bc + Vector2(r - 0.2 * u, 0.6 * u), 1.2 * u, BRASS, s, "gold")
	b.circle(bc + Vector2(0, 0.6) * u, 1.0 * u, BRASS.lightened(0.35), 12)
	Art.shine(b, bc + Vector2(-3.1, -2.7) * u, 0.9 * u, 1.9 * u, -0.6, 0.55)
	# The brass collar and the sealed, domed cap with its knob.
	Art.shape(b, Art.rrect(Rect2(Vector2(-2.4, -6.2) * u, Vector2(4.8, 2.8) * u), 0.6 * u, 3), BRASS, s, "gold", Art.NO_RIM)
	var dome := PackedVector2Array()
	for i in 13:
		dome.append(Vector2(0, -6.2) * u + Vector2.from_angle(lerpf(PI, TAU, i / 12.0)) * Vector2(3.3, 2.4) * u)
	Art.shape(b, dome, BRASS, s, "gold")
	Art.orb(b, Vector2(0, -9.0) * u, 1.15 * u, BRASS.lightened(0.1), s, "gold")
	if full:
		Art.spark(b, bc + Vector2(2.4, -1.6) * u, 2.4 * u, Color(1, 1, 1, 0.9))


# --- the capture: the passing streak curls into the vessel ----------------------------------

## The other essence rising from a great foe, streaking at the climber as it
## would to pass through, then curling round the vessel at the hip and
## sinking into it. Frees itself when done.
class Curl extends Node2D:
	const Draw := preload("res://scripts/draw/draw_util.gd")
	const RADIUS := 22.0  # where the streak starts to curl
	const TIME := 0.5  # seconds to spiral in
	var target  # the climber
	var col := Color.WHITE
	var full := false  # the vessel filled: a bright ring when it lands
	var motes: Array = []
	var flash := 0.0
	var landed := false

	func rise(from: Vector2, n: int) -> void:
		for i in n:
			var d := (Vector2.UP + Vector2.from_angle(randf() * TAU) * 0.6).normalized()
			motes.append({"pos": from + Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 6.0)), "vel": d * randf_range(90.0, 170.0),
				"age": 0.0, "delay": randf_range(0.35, 0.7), "curl": -1.0, "ang": 0.0, "trail": [], "spin": 1.0 if randf() < 0.5 else -1.0})

	func _hip() -> Vector2:
		if target == null or not is_instance_valid(target):
			return global_position
		return target.global_position + load("res://scripts/items/vessel.gd").hip(target)

	func _process(delta: float) -> void:
		var hip := _hip()
		var live := 0
		for m in motes:
			if m.get("done", false):
				continue
			live += 1
			m["age"] += delta
			if m["curl"] < 0.0:
				if m["age"] > m["delay"]:
					var to: Vector2 = hip - m["pos"]
					if to.length() < RADIUS:
						m["curl"] = 0.0
						m["ang"] = (m["pos"] - hip).angle()
					else:
						m["vel"] = m["vel"].lerp(to.normalized() * 520.0, minf(1.0, 6.5 * delta))
				else:
					m["vel"] *= 0.9
				m["pos"] += m["vel"] * delta
				if m["age"] > 3.0:
					m["done"] = true
			else:
				m["curl"] += delta
				var k: float = clampf(m["curl"] / TIME, 0.0, 1.0)
				m["ang"] += delta * (10.0 + 10.0 * k) * m["spin"]
				m["pos"] = hip + Vector2.from_angle(m["ang"]) * RADIUS * (1.0 - k) * (1.0 - 0.25 * k)
				if k >= 1.0:
					m["done"] = true
					flash = 0.35 if not full else 0.6
					landed = true
			var tr: Array = m["trail"]
			tr.append(m["pos"])
			if tr.size() > 7:
				tr.pop_front()
		flash = maxf(0.0, flash - delta)
		if live == 0 and flash <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var b := Draw.Batch.new()
		for m in motes:
			if m.get("done", false):
				continue
			var tr: Array = m["trail"]
			for i in range(1, tr.size()):
				var a := float(i) / tr.size()
				b.line(tr[i - 1], tr[i], Color(col, 0.4 * a), 3.5 * a + 0.5)
			b.circle(m["pos"], 6.5, Color(col, 0.18), 14)
			b.circle(m["pos"], 2.8, Color(col.lightened(0.5), 1.0), 10)
		if flash > 0.0:
			var hip := _hip()
			var k := flash / (0.6 if full else 0.35)
			b.circle(hip, 5.0 + (1.0 - k) * (16.0 if full else 8.0), Color(col.lightened(0.3), 0.35 * k), 18)
			b.circle(hip, 3.0, Color(1, 1, 1, 0.8 * k), 10)
		b.flush(self)
