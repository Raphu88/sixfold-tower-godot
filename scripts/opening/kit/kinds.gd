extends RefCounted
## THE OPENING'S BUILDING BLOCKS: what each kind of spot and band is, shared
## by the editor's drawings (opening_room.gd, opening_spot.gd,
## opening_band.gd) and the game (scene_rooms.gd turns a scene into rooms;
## opening_floor.gd plays them).
##
## A SPOT stands on one tile of its room (40 px, floors.gd CELL): drag it in
## the editor and it sits on the tile it's over. "char" is its letter in the
## room's map (training_rooms.gd reads the map; the new ones are in
## training_rooms.gd SPOT_CHARS too). "solid": walking into it is blocked.
## "use": you step up to it and press the use button (Y, Triangle, or the
## phone's Use) to open what it opens.
##
## A BAND crosses its room from wall to wall (its whole height), centred on
## the band's x; "w" is its width in px (the editor shows it).

const CELL := 40.0

static var SPOTS := {
	"start": {"char": "S", "name": "Start", "color": Color(0.4, 0.9, 0.5)},
	"pillar": {"char": "o", "name": "Pillar", "color": Color(0.62, 0.6, 0.66), "solid": true},
	"wall": {"char": "#", "name": "Wall", "color": Color(0.3, 0.28, 0.32), "solid": true},
	"stand": {"char": "g", "name": "Onlookers' stand", "color": Color(0.55, 0.42, 0.3), "solid": true},
	"lamp": {"char": "L", "name": "Lamp", "color": Color(1.0, 0.82, 0.45)},
	"mirror": {"char": "m", "name": "Mirror and wardrobe", "color": Color(0.7, 0.85, 1.0), "use": true},
	"armory": {"char": "c", "name": "Armory counter", "color": Color(0.85, 0.6, 0.35), "use": true},
	"statue": {"char": "s", "name": "Body statue", "color": Color(0.75, 0.7, 1.0), "use": true},
	"log": {"char": "l", "name": "Swinging log", "color": Color(0.6, 0.4, 0.22)},
	"antidote": {"char": "n", "name": "Antivenom shelf", "color": Color(0.62, 0.86, 0.36), "use": true},
	"fire": {"char": "f", "name": "Campfire", "color": Color(1.0, 0.55, 0.22)},
	"shrine": {"char": "h", "name": "Shrine", "color": Color(1.0, 0.86, 0.45), "use": true},
	"partner": {"char": "k", "name": "Sparring partner", "color": Color(0.7, 0.76, 0.88)},
	"archer": {"char": "a", "name": "Archer", "color": Color(0.62, 0.8, 0.5)},
	"foe": {"char": "M", "name": "Fighter's spot", "color": Color(0.9, 0.5, 0.45)},
	"post": {"char": "p", "name": "Target post", "color": Color(0.8, 0.62, 0.4), "solid": true},
	"crafter": {"char": "w", "name": "The crafter", "color": Color(0.5, 0.9, 0.85), "use": true},
	"bench": {"char": "e", "name": "Bench", "color": Color(0.58, 0.44, 0.3), "solid": true},
}
## The order the editor lists them in (the Kind menu).
const SPOT_ORDER := ["start", "pillar", "wall", "stand", "lamp", "mirror", "armory", "statue", "log", "antidote", "fire", "shrine",
	"partner", "archer", "foe", "post", "crafter", "bench"]

static var BANDS := {
	"pit": {"name": "Pit", "color": Color(0.05, 0.04, 0.06), "w": 40.0},
	"spikes": {"name": "Spikes", "color": Color(0.75, 0.72, 0.7), "w": 40.0},
	"volley": {"name": "Arrow volley", "color": Color(1.0, 0.55, 0.3), "w": 34.0},
	"mist": {"name": "Sapping mist", "color": Color(0.55, 0.78, 0.42), "w": 120.0},
	"chasm": {"name": "Chasm", "color": Color(0.02, 0.02, 0.04), "w": 120.0},
}
const BAND_ORDER := ["pit", "spikes", "volley", "mist", "chasm"]


## The kind's letter in a room map ("" for none).
static func spot_char(kind: String) -> String:
	return String(SPOTS.get(kind, {}).get("char", ""))


## The kind a letter stands for ("" for none).
static func spot_kind(ch: String) -> String:
	for k in SPOTS:
		if String(SPOTS[k]["char"]) == ch:
			return k
	return ""
