extends RefCounted
## The climber being played (main.climbers): another slot played or a
## climber deleted (slots.gd), starting over as a new climber, and how the
## climber looks: the chosen appearance (main.climber_look) and that look
## dressed in what they wear.

const ProfileScript := preload("res://scripts/core/profile.gd")
const Gear := preload("res://scripts/items/gear.gd")
const GuideScript := preload("res://scripts/story/guide.gd")
const Slots := preload("res://scripts/core/slots.gd")
const NewStart := preload("res://scripts/story/new_start.gd")  # (a new climber's start: the questionnaire's results, the one-time clearing)
const StartPages := preload("res://scripts/story/start_pages.gd")
const Pronouns := preload("res://scripts/story/pronouns.gd")
const Train := preload("res://scripts/train/train.gd")
const GearLook := preload("res://scripts/draw/gear_look.gd")
const BasicGift := preload("res://scripts/items/basic_gift.gd")  # (the basic sword and bow: given after a fall, never restored by themselves)
const Appearance := preload("res://scripts/draw/appearance.gd")

var main  # the game's root (main.gd)

## The climber's look dressed in what they wear (gear_look.gd), for the
## front figure (the climber screen, the tree): on the train, the Loadout
## they'll set off in (train.gd setoff_gear). Worked out again only when the
## gear or the look changes.
var _dressed_key := ""
var _dressed := {}


func _init(m) -> void:
	main = m


## Plays another climber slot (slots.gd), from the climber picker: the
## climber played now never saves again, the slot becomes current, and the
## game starts again with its climber (on the train after the Regard, the
## first climb, or, in an empty slot, the appearance page for a new
## climber). False for a slot that doesn't exist (there's no seventh).
func switch_climber(slot: int) -> bool:
	if not Slots.valid(slot):
		return false
	main.profile.saving = false  # (nothing of this climber can land in another's file)
	Slots.clear(slot)  # (an empty slot starts clean)
	Slots.set_current(slot)
	GuideScript.unload()
	Engine.set_meta("sixfold_title_seen", true)  # (straight in, not via the title)
	if main.get_tree().current_scene == main:  # (tests run the room outside a scene)
		Engine.time_scale = 1.0
		main.get_tree().reload_current_scene()
	else:
		_load_climber()
		if main.menu != null:
			if not main.profile.created:
				StartPages.begin_start(main.menu)
			else:
				main.menu.close()
	return true


## Deletes a climber for good (the picker asks twice). If it was the climber
## being played, the game starts again on the picker with whoever is current now.
func delete_climber(slot: int) -> void:
	if not Slots.valid(slot):
		return
	var was_current := slot == Slots.current()
	if was_current:
		main.profile.saving = false  # (the deleted climber must never write itself back)
	Slots.delete(slot)
	if not was_current:
		return
	GuideScript.unload()
	if main.get_tree().current_scene == main:
		Engine.set_meta("sixfold_climbers", true)
		main.get_tree().reload_current_scene()
	else:
		_load_climber()
		if main.menu != null:
			main.menu.open_climbers()


## Tests: the current slot's climber, loaded in place of a scene restart.
func _load_climber() -> void:
	main.profile = ProfileScript.new()
	main.profile.save_path = Slots.current_path()
	main.profile.load_save()
	main.profile.saving = not Engine.has_meta("sixfold_test")
	main.best_floor = main.profile.best_floor
	main.first_climb = not main.profile.regarded
	main._give_bonds()
	BasicGift.on_arrival(main.profile)
	Train.dress(main.profile, main.player)
	NewStart.dress(main.profile, main.player)
	apply_appearance()


## Starts over as a new climber in this slot: no marks, back to the bondless
## first climb (the other slots are untouched).
func new_climber() -> void:
	main.profile.reset()
	Engine.time_scale = 1.0
	apply_appearance()
	# The new climber chooses a look before the first climb (straight away,
	# not via the title: _ready opens the creation page).
	if main.get_tree().current_scene == main:  # (tests run the room outside a scene)
		Engine.set_meta("sixfold_title_seen", true)
		main.get_tree().reload_current_scene()
	elif main.menu != null:
		StartPages.begin_start(main.menu)


## The climber wears profile.appearance: in the tower, and on the climber screen.
func apply_appearance() -> void:
	Pronouns.current = Pronouns.of_look(main.profile.appearance)  # (everyone who speaks of the climber: pronouns.gd)
	main.climber_look = Appearance.look(main.profile.appearance)
	if main.player != null:
		main.player.set_appearance(main.profile.appearance)


func dressed_look() -> Dictionary:
	if main.player == null or main.climber_look.is_empty():
		return main.climber_look
	var gear: Dictionary = Train.setoff_gear(main.profile, main.player) if main.on_train else main.player.gear
	var key: String = str(main.climber_look.hash()) + String(main.player.weapon)
	for s in Gear.SLOTS:
		key += "|" + Gear.code(gear.get(s, {}))
	if key != _dressed_key:
		_dressed_key = key
		_dressed = GearLook.dressed(main.climber_look, gear, "" if main.on_train else main.player.weapon)
	return _dressed


## A new look chosen (the creation page, or Appearance later): kept and shown.
func set_appearance(app: Dictionary) -> void:
	main.profile.appearance = Appearance.normalized(app)
	main.profile.save()
	apply_appearance()
