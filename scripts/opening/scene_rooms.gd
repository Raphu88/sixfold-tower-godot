extends RefCounted
## TURNS THE OPENING'S EDITOR SCENES INTO ROOMS the training floor can play.
## Each scene (scenes/opening/*.tscn) is a chain of rooms (opening_chain.gd)
## whose children are rooms (opening_room.gd) holding spots (opening_spot.gd)
## and bands (opening_band.gd). This reads them, in scene-tree order, into
## the same room records training_rooms.gd's text maps make ({"id", "name",
## "map", "bands", "exit", "say"}), so training_rooms.gd build lays them
## out and opening_floor.gd plays them. Nothing in a scene is drawn in the
## game: the scene is only the plan.

const Kinds := preload("res://scripts/opening/kit/kinds.gd")

const CELL := 40.0
## The scenes, in the order they're played (the dressing room, then the
## gauntlet under the court).
static var SCENES := ["res://scenes/opening/dressing_room.tscn", "res://scenes/opening/gauntlet.tscn", "res://scenes/opening/combat_trial.tscn",
	"res://scenes/opening/arena_yard.tscn"]


## Every room of `paths` (default: SCENES), in play order.
static func chain(paths: Array = []) -> Array:
	var out: Array = []
	for path in (paths if not paths.is_empty() else SCENES):
		out.append_array(rooms_of(String(path)))
	return out


## The rooms of one scene ([] if it can't be read).
static func rooms_of(path: String) -> Array:
	if not ResourceLoader.exists(path):
		push_warning("opening scene missing: " + path)
		return []
	var packed := load(path) as PackedScene
	if packed == null:
		return []
	var root := packed.instantiate()
	var out: Array = []
	for c in root.get_children():
		if c.has_method("is_opening_room"):
			out.append(room_of(c))
	root.free()
	return out


## One room node as a room record.
static func room_of(node: Node) -> Dictionary:
	var sz: Vector2i = node.size_tiles
	var rows: Array = []
	for y in sz.y:
		rows.append(".".repeat(sz.x))
	var bands: Array = []
	var where := {}  # kind -> [tile, ...] (also kept apart: opening_floor.gd)
	for c in node.get_children():
		if c.has_method("is_opening_spot"):
			var t: Vector2i = c.tile()
			if t.x < 0 or t.y < 0 or t.x >= sz.x or t.y >= sz.y:
				push_warning("opening room %s: a %s outside the room" % [node.id, c.kind])
				continue
			var ch := Kinds.spot_char(String(c.kind))
			if ch == "":
				continue
			var row := String(rows[t.y])
			rows[t.y] = row.substr(0, t.x) + ch + row.substr(t.x + 1)
			if not where.has(c.kind):
				where[c.kind] = []
			where[c.kind].append(t)
		elif c.has_method("is_opening_band"):
			var b := {"kind": String(c.kind), "x": float(c.position.x) / CELL, "w": float(c.width)}
			match String(c.kind):
				"spikes":
					b["beat"] = float(c.beat)
				"volley":
					b["lane"] = int(c.lane)
					if int(c.pair) >= 0:
						b["pair"] = int(c.pair)
				"chasm":
					var dr: Vector2i = node.door_rows()
					b["bridge"] = [dr.x, dr.y]
			bands.append(b)
	bands.sort_custom(func(a, b): return float(a["x"]) < float(b["x"]))  # (left to right: the parts count them so)
	return {"id": String(node.id), "name": String(node.title), "map": rows, "bands": bands,
		"exit": "door" if String(node.exit) == "door" else "", "say": String(node.say), "spots": where}
