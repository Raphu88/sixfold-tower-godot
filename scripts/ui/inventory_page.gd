extends RefCounted
## The inventory in a climb (menu.gd's "inventory" page; on the train your
## gear is the Loadout, loadout_page.gd): the doll of what you wear, or your
## pack, or your heirlooms (Q and E, LB and RB switch), the belt, crystals
## and the camp's rune, and gear at your feet. Choose a slot for its card
## (details): take, wear, pack, drop or use. The slots and the card's
## lines are menu.gd's shared ones (_slot, _detail_*).

const Gear := preload("res://scripts/items/gear.gd")
const Weapons := preload("res://scripts/items/weapons.gd")
const Items := preload("res://scripts/items/items.gd")
const Controls := preload("res://scripts/core/controls.gd")
const StorageView := preload("res://scripts/ui/storage_view.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Charms := preload("res://scripts/items/charms.gd")
const Offhand := preload("res://scripts/items/offhand.gd")  # (the off-hand slot: offhand.gd)
const ItemPool := preload("res://scripts/items/item_pool.gd")  # (every essence item's own pool)
const MarkPage := preload("res://scripts/ui/mark_page.gd")
const Slot := preload("res://scripts/ui/slot.gd")  # (an inventory slot, drawn in code)
const Vessel := preload("res://scripts/items/vessel.gd")

var m  # the menu (menu.gd)


func _init(menu) -> void:
	m = menu


## What you carry this climb as a grid of slots (gear, items, heirlooms and a
## camp's rune), with the focused slot's details on the right.
func build() -> void:
	var p = m.main.player
	m._header("Inventory", "Gear and items last one climb; heirlooms stay with you.", "Climber")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	m.box.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4 if m.compact() else 6)
	row.add_child(left)
	var keys: Array = []
	var cell := 52.0 if m.compact() else 58.0  # slot sizes (smaller on a phone)
	var heirs: bool = m.inv_view == "heirlooms"
	var packed: bool = m.inv_view == "pack" and p != null

	# The paper doll: what you wear (or your heirlooms), laid out like a body;
	# or your pack's spare pieces.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	left.add_child(head)
	var pack_name := "Pack" + (" %d" % p.pack.size() if p != null and not p.pack.is_empty() else "")
	for v in [["worn", "Worn"], ["pack", pack_name], ["heirlooms", "Heirlooms"]]:
		var t: Button = m._button(v[1], set_view.bind(v[0]), head)
		t.custom_minimum_size = Vector2(80.0 if v[0] != "pack" else 70.0, 28.0 if m.compact() else 30.0)
		t.add_theme_font_size_override("font_size", 15)
		t.set_meta("view", v[0])
		m._tab_look(t, v[0] == m.inv_view)
	var doll := HBoxContainer.new()
	doll.add_theme_constant_override("separation", 14)
	left.add_child(doll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	doll.add_child(grid)
	var caption: bool = not m.compact()
	if packed:
		# The pack: spare pieces (they come down to the train if you get out
		# alive), shown as the pack is everywhere (storage_view.gd), 3 across
		# like the doll it stands in for.
		grid.visible = false
		var pcol := VBoxContainer.new()
		pcol.add_theme_constant_override("separation", 4)
		doll.add_child(pcol)
		keys.append_array(StorageView.build(m.loadout_page, pcol, "pack", {"list": p.pack, "room": p.pack_size(), "columns": 3,
			"versus": _pack_versus.bind(p)})["keys"])
	else:
		for r in Gear.DOLL:
			if "charm" in r:
				continue  # (the charm goes beside the doll here, under the off-hand: room on a phone)
			for slot in r:
				if slot == "":
					m.loadout_page.gap(grid, cell)
					continue
				var s := _heir_cell(grid, slot, cell, caption) if heirs else _worn_cell(grid, p, slot, cell, caption)
				keys.append(s.get_meta("slot"))
	# Beside the doll: fists (weapon slot 1), the off-hand (offhand.gd),
	# the charm, gear at your feet and a camp's rune.
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	doll.add_child(side)
	if not heirs and not packed:
		var fs: Slot = m._slot(side, "gear:fists", cell, "Fists" if caption else "")
		fs.kind = "gear"
		fs.id = "fists"
		fs.on = p.weapon == "fists"
		fs.tint = Gear.color("fists")
		fs.corner = "1"
		keys.append("gear:fists")
	if not packed:
		var off := _heir_cell(side, "offhand", cell, caption) if heirs else _worn_cell(side, p, "offhand", cell, caption)
		keys.append(off.get_meta("slot"))
		var ch := _heir_cell(side, "charm", cell, caption) if heirs else _worn_cell(side, p, "charm", cell, caption)
		keys.append(ch.get_meta("slot"))
	if not heirs and not m.main.gear_here.is_empty():
		# Gear at your feet: set against what you wear in its slot.
		var fl: Slot = m._slot(side, "floor", cell, "At your feet" if caption else "")
		fl.kind = "floor"
		fl.id = m.main.gear_here["id"]
		fl.rec = m.main.gear_here.get("rec", null)
		fl.tint = Gear.color(fl.id)
		keys.append("floor")
	var rune: String = p.camp_rune if p != null else ""
	if not heirs and not packed and rune != "":
		var rs: Slot = m._slot(side, "rune", cell, Items.CAMP_RUNES[rune]["name"].replace("Rune of ", "") if caption else "")
		rs.kind = "rune"
		rs.id = rune
		rs.tint = Items.CAMP_RUNES[rune]["color"]
		keys.append("rune")

	# The belt: a cell for each kind it holds (4, or 5 with a Belt Pouch or
	# Climber's Pack), the items you carry first.
	var have: Array = p.carried() if p != null else []
	var kinds: int = p.belt_kinds() if p != null else Items.BELT_KINDS
	m._section("Belt  ·  %d of %d kinds" % [have.size(), kinds], left)
	var item_row := _slot_row(left)
	var sel: String = p.selected_item() if p != null else ""
	for i in maxi(kinds, have.size()):
		if i < have.size():
			var id: String = have[i]
			var s: Slot = m._slot(item_row, "item:" + id, cell, Items.item_name(id, true) if caption else "")
			s.kind = "item"
			s.id = id
			s.count = p.item_count(id)
			s.on = id == sel
			keys.append(s.get_meta("slot"))
		else:
			var e: Slot = m._slot(item_row, "belt:%d" % i, cell, "Empty" if caption else "")
			e.kind = "belt"
			e.empty = true
			keys.append(e.get_meta("slot"))

	# Essence crystals: kept between climbs (the profile), consumed to bank.
	# (On the right, over the details, so the screen fits a phone.)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m._section("Essence crystals", right)
	var crystal_row := _slot_row(right)
	crystal_row.add_theme_constant_override("separation", 4)
	for kind in Essence.KINDS:
		var n: int = m.main.profile.crystal_count(kind)
		var s: Slot = m._slot(crystal_row, "crystal:" + kind, (36.0 if m.compact() else 40.0), "" if m.compact() else Essence.display(kind))
		s.kind = "crystal"
		s.id = kind
		s.count = int(m.main.profile.crystal_total(kind))  # (one crystal of each kind: how much it holds)
		s.empty = n <= 0
		s.tint = Essence.color(kind)
		keys.append(s.get_meta("slot"))

	# The details of the focused slot.
	var dpanel := PanelContainer.new()
	dpanel.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.025), UI.SLOT_EDGE, 8, 1, 12.0 if m.compact() else 14.0))
	dpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dpanel.custom_minimum_size.x = 260.0
	row.add_child(right)
	right.add_child(dpanel)
	m.details = VBoxContainer.new()
	m.details.add_theme_constant_override("separation", 4 if m.compact() else 6)
	dpanel.add_child(m.details)
	if not (m.inv_sel in keys):
		m.inv_sel = "heir:melee" if heirs else ("pack:0" if packed else "gear:" + _hand_slot(p))
	m._show_details(m.inv_sel)
	m._footer()


## A pack piece in the tower set against what you wear in its slot: above 0
## better on the whole, below 0 worse (the arrow on its slot).
func _pack_versus(g, p) -> int:
	var slots: Array = Gear.carry_slots(Gear.slot_of(g))
	for sl in slots:
		if not Gear.is_gear(p.gear.get(sl, {})):
			return 1  # (anything beats an empty slot)
	var other = p.gear.get(slots[0], null)
	if Gear.same(other, g):
		return 0
	var n := 0
	for row in Gear.compare(g, other, 12):
		n += int(row[3])
	return n


## A cell of the doll showing what you wear in a carried slot.
func _worn_cell(parent: Node, p, slot: String, side: float, caption: bool) -> Slot:
	var g = p.gear.get(slot, {})
	var has: bool = Gear.is_gear(g)
	var name: String = Gear.SLOT_NAMES.get(slot, slot)
	var cap := ""
	if caption:
		cap = (String(Gear.info(g).get("name", "")) if slot in ["melee", "ranged"] and Gear.named_id(g) == "" else Gear.short(g)) if has else ("No armor" if slot == "armor" else name)
	var s: Slot = m._slot(parent, "gear:" + slot, side, cap)
	s.kind = "gear"
	s.id = Gear.base_id(g)
	s.rec = g if has else null
	s.slot_name = name
	s.on = has and s.id == p.weapon
	s.empty = not has and slot != "armor"
	s.tint = Gear.color(g) if has else UI.FAINT
	s.corner = {"melee": "2", "ranged": "3"}.get(slot, "")
	s.wear = Gear.condition(g) if Gear.wears(g) else -1.0
	s.kept = has and _is_heirloom(g)
	return s


## A cell of the doll showing your heirloom for a slot (Rings: one of two).
func _heir_cell(parent: Node, slot: String, side: float, caption: bool) -> Slot:
	var hs := Gear.heirloom_slot_for_carry(slot)
	var idx := 1 if slot == "ring2" else 0
	var pieces: Array = Gear.heirloom_pieces(m.main.profile.heirlooms, hs)
	var g = pieces[idx] if idx < pieces.size() else null
	var key := "heir:" + hs + (":%d" % idx if hs == "rings" else "")
	var name: String = Gear.SLOT_NAMES.get(slot, slot)
	var s: Slot = m._slot(parent, key, side, (Gear.short(g) if g != null else name) if caption else "")
	s.kind = "heir"
	s.id = Gear.base_id(g) if g != null else ""
	s.rec = g
	s.slot_id = hs
	s.slot_name = name
	s.locked = Gear.heirloom_planned(hs)
	s.empty = g == null
	s.tint = Gear.color(g) if g != null else UI.FAINT
	return s


## Is this worn piece one of your heirlooms (the same piece, any wear)?
func _is_heirloom(g) -> bool:
	for k in Gear.heirloom_pieces(m.main.profile.heirlooms, Gear.heirloom_slot(g)):
		if Gear.same(k, g):
			return true
	return false


func set_view(view: String) -> void:
	m.inv_view = view
	m.inv_sel = ""
	m.open("inventory", m.opened_direct)


func _hand_slot(p) -> String:
	if p == null:
		return "melee"
	for k in ["melee", "ranged"]:
		if p.gear_id(k) == p.weapon:
			return k
	return "fists"


func _slot_row(parent: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	return r


## Where each carried slot is, in words.
const WHERE := {
	"fists": "Slot 1: always with you", "melee": "Slot 2: your melee weapon", "ranged": "Slot 3: your ranged weapon",
	"armor": "Chest", "ring1": "Ring (left hand)", "ring2": "Ring (right hand)", "offhand": "Off-hand: a second weapon, a shield or a wand",
}


## The card for an inventory slot: what's in it, what it does, and its buttons.
func details(key: String) -> void:
	var p = m.main.player
	var kind := key.get_slice(":", 0)
	var arg := key.get_slice(":", 1)
	match kind:
		"gear":
			var g = "fists" if arg == "fists" else p.gear.get(arg, {})
			var has: bool = arg == "fists" or Gear.is_gear(g)
			var none := "No armor" if arg == "armor" else "Empty"
			m._detail_head("gear" if has or arg == "armor" else "empty", g if has else "", Gear.display(g) if has else none, Gear.color(g) if has else UI.DIM)
			var weaponish: bool = arg in ["fists", "melee", "ranged"]
			if weaponish:
				var where: String = WHERE[arg]
				if has and Gear.base_id(g) == p.weapon:
					where += "  ·  in hand"
				m._detail_text(where, UI.DIM)
			elif not has:
				m._detail_text(WHERE.get(arg, Gear.SLOT_NAMES.get(arg, arg)), UI.DIM)
			if not has:
				if arg == "offhand":
					m._detail_text(Offhand.TEXT["empty"], UI.DIM)
					return
				if arg != "armor":
					m._detail_text("Nothing here yet. Slain monsters, caches, camps and vaults may give you a piece for it.", UI.DIM)
					return
			elif arg != "fists":
				m._detail_lines(g, "" if weaponish else WHERE.get(arg, Gear.SLOT_NAMES.get(arg, arg)))
			if has and Charms.is_charm(g):
				Charms.on_worn(m.main, g)  # (a utility charm, the first time: the Entity explains it, charms.gd USES)
			if has and not m._on_train():
				for al in Charms.assay_item(m.main, g):
					m._detail_text(al, Color(1.0, 0.86, 0.6))  # (the Assayer's Scales: its pool's essence, exactly)
			if has and ItemPool.has_pool(g) and not m._on_train():
				m.main.tip("item_pool")  # (an essence item's own pool, the first time: the Entity explains it)
			var other = _compare_with(p, arg, g)
			m._detail_stats(g if has else "", other)
			if arg in ["armor", "helm", "legs"] and p.protection() > 0.0:
				m._detail_text("All you wear takes %d%% off a blow (at most %d%%)." % [int(round(p.protection() * 100.0)), int(round(Gear.PROTECTION_CAP * 100.0))], UI.DIM)
			if arg != "fists" and Gear.is_gear(other):
				var pl := Gear.plays_like(g, other)
				if pl != "":
					m._detail_text(pl.replace("Compared with yours", "Against %s" % Gear.display(other).to_lower()), UI.DIM)
		"belt":
			m._detail_head("empty", "", "Empty belt slot", UI.DIM)
			m._detail_text("Your belt holds %d kinds of item, up to %d of each (the recall scroll is one). A Belt Pouch, a Climber's Pack or a Belt Hook charm holds one more kind; a Climber's Pack one more of each." % [p.belt_kinds(), p.max_stack("draught")], UI.DIM)
			m._detail_text("Hold %s to open the belt wheel: the world slows; point at an item and let go to make it your current item (choosing never uses it). A tap uses the current item." % _item_key(), UI.DIM)
		"item":
			var n: int = p.item_count(arg)
			var data: Dictionary = Items.ITEMS[arg]
			m._detail_head("item", arg, data["name"], Items.color(arg))
			m._detail_text(String(data["desc"]).left(1).to_upper() + String(data["desc"]).substr(1) + ".", UI.TEXT)
			if arg == "vessel":  # (what it holds, and that it comes home whole)
				m._detail_text(Vessel.TEXT["desc_state"] % Vessel.state_text(Vessel.carried(p)), Vessel.color(Vessel.carried(p)).lightened(0.3))
				m._detail_text(Vessel.catch_line(m.main.profile), UI.DIM)
				m._detail_text(Vessel.TEXT["hud_home"], UI.DIM)
			m._detail_text("Carrying %d of %d%s" % [n, p.max_stack(arg), "  ·  your current item" if arg == p.selected_item() and n > 0 else ""], UI.DIM)
			if data.has("kind"):
				m._detail_text("%s essence  ·  unused at the end of a survived climb, it breaks into a crystal" % Essence.display(data["kind"]), Color(Essence.color(data["kind"]), 0.9))
			if arg == "vessel":
				return  # (nothing to use up: it fills by itself)
			var use: Button = m._button("Read it" if arg == "scroll" else "Use", use_item.bind(arg), m.details)
			use.disabled = n <= 0 or p.dead
			if n > 0 and arg != p.selected_item():
				m._button("Make it your current item", _pick_item.bind(arg), m.details)
		"heir":
			var pieces: Array = Gear.heirloom_pieces(m.main.profile.heirlooms, arg)
			var idx := int(key.get_slice(":", 2)) if key.get_slice_count(":") > 2 else 0
			var g = pieces[idx] if idx < pieces.size() else null
			var title := Gear.heirloom_slot_name(arg) + " heirloom"
			if Gear.heirloom_planned(arg):
				m._detail_head("lock", null, title, UI.DIM)
				m._detail_text("Kept for later.", UI.DIM)
			elif g == null:
				m._detail_head("heir", null, title, UI.DIM)
				m._detail_text("Empty. Survive a climb and you may keep the piece you wear here." if arg != "rings" else "Empty. Survive a climb and you may keep the rings you wear: both together.", UI.DIM)
			else:
				m._detail_head("gear", g, Gear.display(g), Gear.color(g))
				m._detail_text("%s heirloom: every climb begins with it%s." % [Gear.heirloom_slot_name(arg), " (both rings are kept together)" if arg == "rings" else ""], UI.DIM)
				m._detail_lines(g)
				m._detail_stats(g, null)
		"floor":
			if m.main.gear_here.is_empty():
				return
			var fg = m.main.gear_here.get("rec", m.main.gear_here["id"])
			var gslot := Gear.slot_of(fg)
			var into: String = p.slot_for(fg)
			var held = p.gear.get(into, {})
			var has_held: bool = Gear.is_gear(held)
			m._detail_head("gear", fg, Gear.display(fg), Gear.color(fg))
			m._detail_text("On the floor at your feet, for your %s slot." % Gear.SLOT_NAMES.get(gslot, gslot).to_lower(), UI.DIM)
			m._detail_lines(fg)
			m._detail_stats(fg, held if has_held else ("" if gslot == "armor" else null))
			if has_held:
				var pl := Gear.plays_like(fg, held)
				if pl != "":
					m._detail_text(pl, UI.DIM)
			var rings: Array = Gear.carry_slots(gslot)
			if rings.size() > 1 and rings.all(func(s): return p.gear_id(s) != ""):
				# Two rings on: choose which one to take off.
				for s in rings:
					var b: Button = m._button("Swap for your %s" % Gear.display(p.gear[s]), _take_floor.bind(s), m.details)
					b.disabled = p.dead
			else:
				var old_goes := ("  (your %s goes in your pack)" if p.pack_room() else "  (drops your %s)") % Gear.display(held) if has_held else ""
				var take: Button = m._button("Take it" + old_goes, _take_floor.bind(""), m.details)
				take.disabled = p.dead
			var into_pack: Button = m._button("Into your pack" + ("" if p.pack_room() else "  (it's full)"), _pack_floor, m.details)
			into_pack.disabled = p.dead or not p.pack_room()
		"pack":
			var i := int(arg)
			if i >= p.pack.size():
				m._detail_head("empty", "", "Empty pack space", UI.DIM)
				m._detail_text("Your pack holds %d spare pieces: your bag (the backpack slot) sets how many, 2 with none, and a big bag nearly full slows you. Swap gear and your old piece goes in here while there's room. Survive the climb, or read a recall scroll, and your pack and what you wear come down to the train with you; fall, and they're lost." % p.pack_size(), UI.DIM)
				return
			var pg = p.pack[i]
			var pslot := Gear.slot_of(pg)
			var pinto: String = p.slot_for(pg)
			var pheld = p.gear.get(pinto, {})
			var pworn: bool = Gear.is_gear(pheld)
			m._detail_head("gear", pg, Gear.display(pg), Gear.color(pg))
			m._detail_text("In your pack, for your %s slot. It comes down to the train with you if you survive." % Gear.SLOT_NAMES.get(pslot, pslot).to_lower(), UI.DIM)
			var prings: Array = Gear.carry_slots(pslot)
			if prings.size() > 1 and prings.all(func(sl): return p.gear_id(sl) != ""):
				for sl in prings:
					var sb: Button = m._button("Wear it for your %s" % Gear.display(p.gear[sl]), wear_pack.bind(i, sl), m.details)
					sb.disabled = p.dead
			else:
				var wb: Button = m._button("Wear it" + ("  (your %s goes in your pack)" % Gear.display(pheld) if pworn else ""), wear_pack.bind(i, ""), m.details)
				wb.disabled = p.dead
			var db: Button = m._button("Drop it here", _drop_pack.bind(i), m.details)
			db.disabled = p.dead
			m._detail_lines(pg)
			m._detail_stats(pg, pheld if pworn else ("" if pslot == "armor" else null))
			if pworn:
				var ppl := Gear.plays_like(pg, pheld)
				if ppl != "":
					m._detail_text(ppl, UI.DIM)
		"crystal":
			var n: int = m.main.profile.crystal_count(arg)
			var col: Color = Essence.color(arg)
			m._detail_head("crystal", arg, Items.CRYSTAL["name"] % Essence.display(arg), col)
			var held := int(m.main.profile.crystal_total(arg))
			if n <= 0:
				m._detail_text(Items.CRYSTAL["none"], UI.DIM)
			else:
				m._detail_text(MarkPage.sentence(Items.CRYSTAL["desc"] % [held, Essence.display(arg).to_lower()]), UI.TEXT)
				m._detail_text(Items.CRYSTAL["held"] % held, UI.DIM)
			var step := int(Items.CRYSTAL["step"])
			var eat: Button = m._button(Items.CRYSTAL["consume"] % (step if n <= 0 else mini(step, held)), _consume_crystal.bind(arg), m.details)
			eat.disabled = n <= 0
		"rune":
			var r: Dictionary = Items.CAMP_RUNES.get(p.camp_rune, {})
			m._detail_head("rune", p.camp_rune, r.get("name", "Rune"), r.get("color", UI.GOLD))
			m._detail_text(String(r.get("desc", "")).left(1).to_upper() + String(r.get("desc", "")).substr(1) + ".", UI.TEXT)
			m._detail_text("Inscribed at a camp; it lasts the rest of this climb.", UI.DIM)
	if m.toast != "":
		m._detail_text(m.toast, UI.GOLD)


## What to set a worn piece against: gear lying at your feet for the same
## slot, else the basic sword or bow (basic_gift.gd; null for nothing).
func _compare_with(p, slot: String, g):
	if not m.main.gear_here.is_empty() and p.slot_for(m.main.gear_here["id"]) == slot and Gear.slot_of(m.main.gear_here["id"]) != "fists":
		return m.main.gear_here.get("rec", m.main.gear_here["id"])
	var start := {"melee": Weapons.START_MELEE, "ranged": Weapons.START_RANGED, "armor": ""}
	if start.has(slot) and start[slot] != Gear.base_id(g):
		return Gear.make(start[slot]) if start[slot] != "" else ""
	return null


## The item button for the device in use, in words.
func _item_key() -> String:
	if m.main.touch_active:
		return "the Item button"
	if m.main.pad_active:
		return "%s or the d-pad down" % Controls.pad_name("x", m.main.pad_ps)
	return "G"


func use_item(id: String, sure := false) -> void:
	var p = m.main.player
	if p == null or p.item_count(id) <= 0:
		return
	if id == "scroll" and not m.main.first_climb:
		if not sure:
			# Reading the recall scroll ends the climb: it asks first (the pop-up).
			m.ask(Items.RECALL["ask_menu"], Items.RECALL["read"], use_item.bind(id, true), true, Items.RECALL["ask_title"])
			return
		m.main.ending.recall_ask_t = float(Items.RECALL["confirm"])  # (asked already: this use reads it)
	var before: String = p.item_sel
	p.item_sel = id
	var used_name := Items.item_name(id)
	if p.use_item():
		m.toast = "Used: %s" % used_name
	else:
		m.toast = "It would do nothing now."
		if id == "vessel":
			m.toast = Vessel.TEXT["desc_state"] % Vessel.state_text(Vessel.carried(p))  # (it only says what it holds)
		if id == "scroll" and m.main.first_climb:
			m.toast = Items.RECALL["first_climb"]
		p.item_sel = before
	m.toast_t = 2.0
	if not m.main.victory.is_empty():
		return  # (the scroll was read: the climb is over and the menu closed)
	m.open("inventory", m.opened_direct)


func _consume_crystal(kind: String) -> void:
	var lines: Array = m.main.intake.consume_crystal(kind)
	m.toast = " ".join(lines) if not lines.is_empty() else ""
	m.toast_t = 3.0
	m.open("inventory", m.opened_direct)


func _take_floor(into := "") -> void:
	if m.main.loot.take_gear_here(into):
		m.inv_sel = "gear:" + _hand_slot(m.main.player)
		m.feedback("choose", "", false)  # (a flash: the game made its own sound)
	m.open("inventory", m.opened_direct)


func _pack_floor() -> void:
	if m.main.loot.pack_gear_here():
		m.feedback("choose", "", false)
		m.inv_view = "pack"
		m.inv_sel = "pack:%d" % (m.main.player.pack.size() - 1)
	m.open("inventory", m.opened_direct)


func wear_pack(i: int, into: String) -> void:
	if m.main.loot.wear_from_pack(i, into):
		m.inv_sel = "pack:%d" % i
		m.feedback("choose", "", false)
	m.open("inventory", m.opened_direct)


func _drop_pack(i: int) -> void:
	m.main.loot.drop_from_pack(i)
	m.open("inventory", m.opened_direct)


func _pick_item(id: String) -> void:
	m.main.player.item_sel = id
	m.open("inventory", m.opened_direct)
