extends Control
## Menus: the title screen, the pause menu, the climber screen, the
## inventory, settings, the controls list and the dev tool. Built from
## Godot's own buttons, so mouse, keyboard, controller and touch all work.
## While a menu is open the game is paused.
##
## Esc or P (Start on a controller, Menu on a phone) opens and closes the
## pause menu. Tab (a short press of View, the Climber button on a phone)
## opens the climber screen, and I (d-pad up, the Bag button on a phone) the
## inventory; the same key closes them. Arrow keys, the d-pad or the left
## stick move between buttons; Enter, Space or A presses one; Esc or B goes
## back (and closes the menu from the pause page or a screen opened by key).

const Bonds := preload("res://scripts/growth/bonds.gd")
const Synergies := preload("res://scripts/growth/synergies.gd")
const ProfileScript := preload("res://scripts/core/profile.gd")
const MarkUse := preload("res://scripts/growth/mark_use.gd")  # (marks grow by use: how deep a mark feels)
const Strain := preload("res://scripts/growth/strain.gd")  # (the one strain ladder: a mark's or Node's strain in words)
const Towers := preload("res://scripts/climb/towers.gd")
const EnemyScript := preload("res://scripts/combat/enemy.gd")
const TitleScript := preload("res://scripts/ui/title.gd")
const OpeningScript := preload("res://scripts/story/opening.gd")  # (the opening's six illustrated screens, under the "intro" page)
const CityWalk := preload("res://scripts/story/city_walk.gd")  # (the walk to court: the "home" and "walk" pages)
const Gear := preload("res://scripts/items/gear.gd")
const Weapons := preload("res://scripts/items/weapons.gd")
const Items := preload("res://scripts/items/items.gd")
const Controls := preload("res://scripts/core/controls.gd")
const SecretPage := preload("res://scripts/ui/secret_page.gd")
const StorageView := preload("res://scripts/ui/storage_view.gd")
const UI := preload("res://scripts/ui/ui.gd")
const Essence := preload("res://scripts/growth/essence.gd")
const Entity := preload("res://scripts/story/entity.gd")
const Guide := preload("res://scripts/story/guide.gd")
const Train := preload("res://scripts/train/train.gd")
const TrainPage := preload("res://scripts/train/train_page.gd")
const TrainView := preload("res://scripts/train/train_view.gd")
const Secret := preload("res://scripts/growth/secret.gd")
const Appearance := preload("res://scripts/draw/appearance.gd")
const AppearancePage := preload("res://scripts/ui/appearance_page.gd")
const Makers := preload("res://scripts/story/makers.gd")
const Unbound := preload("res://scripts/growth/unbound.gd")
const TechniquePage := preload("res://scripts/ui/technique_page.gd")
const TechTab := preload("res://scripts/ui/technique_tab.gd")  # (the Unbound's Techniques tab on the climber screen)
const BodyMove := preload("res://scripts/growth/body_move.gd")  # (the Unbound: moving essence on the Body tab)
const ClimbersPage := preload("res://scripts/ui/climbers_page.gd")
const Slots := preload("res://scripts/core/slots.gd")
const StartPages := preload("res://scripts/story/start_pages.gd")  # (a new climber's start: the intro, the name, the questionnaire)
const Court := preload("res://scripts/story/court.gd")  # (the Noble's court: where a new climber asks for the Grace)
const CourtView := preload("res://scripts/story/court_view.gd")  # (the court drawn behind its pages)
## The pages of a new climber's start that stand in the Noble's court (court_view.gd behind them).
const COURT_PAGES := ["court", "create_name", "create", "quiz"]
const NewStart := preload("res://scripts/story/new_start.gd")
const Pronouns := preload("res://scripts/story/pronouns.gd")
const RailScript := preload("res://scripts/ui/rail.gd")
const Nav := preload("res://scripts/ui/nav.gd")
const Reflow := preload("res://scripts/ui/reflow.gd")
const Particles := preload("res://scripts/draw/particles.gd")
const CombatData := preload("res://scripts/combat/combat.gd")
const Abilities := preload("res://scripts/ui/abilities.gd")
const Book := preload("res://scripts/ui/book.gd")
const PourPage := preload("res://scripts/ui/pour_page.gd")
const ArrangeUI := preload("res://scripts/ui/arrange_ui.gd")
const TreeView := preload("res://scripts/ui/tree_view.gd")
const StationPage := preload("res://scripts/train/station_page.gd")
const StationView := preload("res://scripts/train/station_view.gd")
const Stations := preload("res://scripts/train/stations.gd")
const EntityHelper := preload("res://scripts/story/entity_helper.gd")
const EntityTalk := preload("res://scripts/story/entity_talk.gd")
const EntityHelp := preload("res://scripts/story/entity_help.gd")
const Bestiary := preload("res://scripts/combat/bestiary.gd")
const Charms := preload("res://scripts/items/charms.gd")
const Offhand := preload("res://scripts/items/offhand.gd")  # (the off-hand slot: offhand.gd)
const ItemPool := preload("res://scripts/items/item_pool.gd")  # (every essence item's own pool)
const Scroller := preload("res://scripts/ui/scroller.gd")  # (every page's scrolling: the wheel, a finger's drag and flick, page jumps, keeping the scroll)
const ConfirmPop := preload("res://scripts/ui/confirm_pop.gd")  # (the pop-up that asks before something big: ask)
const PressFlash := preload("res://scripts/ui/press_flash.gd")  # (the flash on a button when something is bought, sold or chosen: feedback)
const Arrange := preload("res://scripts/ui/arrange.gd")
const MarkPage := preload("res://scripts/ui/mark_page.gd")
const Slot := preload("res://scripts/ui/slot.gd")  # (an inventory slot, drawn in code)
const BodyView := preload("res://scripts/ui/body_view.gd")  # (the climber drawn with their marks)
const Catalog := preload("res://scripts/world/puzzles/catalog.gd")
const Core := preload("res://scripts/growth/core.gd")
const Renown := preload("res://scripts/train/renown.gd")
const StartFlow := preload("res://scripts/story/start_flow.gd")
const SwornScript := preload("res://scripts/story/sworn.gd")
const Tutorial := preload("res://scripts/tutorial/tutorial.gd")
const Vessel := preload("res://scripts/items/vessel.gd")
const VesselPage := preload("res://scripts/ui/vessel_page.gd")

static var GOLD: Color:  # (UI.GOLD, read each time: the Data editor can change it)
	get: return UI.GOLD
static var TEXT: Color:  # (UI.TEXT, read each time: the Data editor can change it)
	get: return UI.TEXT
static var DIM: Color:  # (UI.DIM, read each time: the Data editor can change it)
	get: return UI.DIM
static var FAINT: Color:  # (UI.FAINT, read each time: the Data editor can change it)
	get: return UI.FAINT
const SETTINGS_PATH := "user://sixfold.cfg"

## How wide each page's panel is (it shrinks to fit a small screen).
const WIDTHS := {"pause": 440.0, "settings": 660.0, "controls": 660.0, "library": 760.0,
	"dev": 660.0, "data": 860.0, "climber": 800.0, "inventory": 800.0, "mark": 800.0, "train": 860.0,
	"create": 960.0, "appearance": 960.0, "climbers": 860.0, "loadout": 980.0, "stash": 980.0, "station": 920.0,
	"talk": 620.0, "pour": 860.0}
## The climber screen is the book (book.gd): its sections, [id, name], each
## a ribbon. Abilities (abilities.gd) comes first: what you can cast and
## how; the Tree (tree_view.gd) is the body map, where you choose how you
## grow; Marks is the body and each mark's growth ("Body" for the Unbound,
## who carry no marks).
## (The Entity's Archive is the Library now: its own page, and a car on the train.)
const CLIMBER_TABS := [["abilities", "Abilities"], ["tree", "Tree"], ["marks", "Marks"], ["essence", "Essence"], ["record", "Record"], ["deeds", "Deeds"]]
const UNBOUND_MARKS_TAB := "Body"
## The Unbound's tabs: their Nodes (Body), their Techniques (with what the
## Abilities tab shows a marked climber), their Essence (aura, core essence,
## crystals); then the Tree, Record and Deeds as for everyone. (No Abilities
## and no Marks: they carry no marks.)
const UNBOUND_TABS := [["marks", "Body"], ["techniques", "Techniques"], ["essence", "Essence"], ["tree", "Tree"], ["record", "Record"], ["deeds", "Deeds"]]
## The words on the Unbound's Essence tab (_unbound_essence).
static var UNBOUND_ESSENCE := {
	"aura": "Your Aura",
	"no_path": "No aura yet: it comes with a path (Making or Unmaking), from the Makers.",
	"core": "Core Essence",
	"no_core": "No core essence: it comes with a path.",
	"core_note": "Banked at a stair, half of the %s you carry settles in your body as core essence, a little in every Node. It can't be moved, and it sets your aura.",
	"crystals": "Crystals",
	"crystal": "%d %s",
	"unbanked": "Unbanked This Climb",
	"unbanked_none": "None yet: slain monsters leave essence; bank it at the stair. Boosts spend it.",
	"note": "Your Nodes' sizes and what each holds are on the Body tab. Banked essence that a Node can't hold condenses into crystals, the train's money.",
}
## Settings & Controls: its two tabs (the train's car shows them too).
const SETTINGS_TABS := [["settings", "Settings"], ["controls", "Controls"]]
## Below this screen height (a phone, drawn 1.5x) the pages tighten up to fit.
const COMPACT_H := 600.0

## Settings, kept between sessions (in the settings file, shared by every climber: slots.gd).
## (The share of banked essence that condenses into crystals was once a
## setting, "condense": it's fixed now, essence_flow.gd SPLIT, and an old
## file's value is dropped as it loads.) "train_rail": the train's
## rail as a menu ("menu") or drawn as the train on end ("end"), a dev-tools
## mock-up (rail.gd). "abilities_tab": the climber screen has opened on its
## Abilities tab once (saves from before it start there). "ui_size": the
## Interface size (ui.gd UI_SIZES: a phone's Normal is bigger than it used
## to be; a save from before the setting has none, so it starts on Normal);
## "world_zoom": the camera (ui.gd WORLD_ZOOMS); "hud_scale": the HUD size,
## on top of the interface's. "entity_help": the Entity explains the train's
## buttons as you point at them, or hold them on a phone (entity_helper.gd).
## "store_upgrades": the Outfitter's Car shows his upgrade tree open beside
## the goods (on a wide screen; folded to its sign by default, so there's
## room for the outfitter himself: store_page.gd). "cues": Combat cues, how
## much the fight shows (combat.gd CUES: Full, Clear, Minimal).
static var settings := {"music": 0.8, "sounds": 1.0, "shake": true, "help": false, "ui_size": "normal", "world_zoom": "normal", "hud_scale": "normal", "climber_tab": "abilities", "lighting": "", "effects": "medium",
	"train_rail": "menu", "abilities_tab": false, "entity_help": true, "store_upgrades": false, "cues": "clear"}
static var settings_loaded := false

var main
var page := ""  # "" when closed
var box: VBoxContainer  # the current page's contents
var panel: PanelContainer
var scroll: ScrollContainer
## Below the scroll area: Close/Back on the tall pages, so it's always on screen.
var foot: VBoxContainer
const PINNED_FOOTER := ["climber", "inventory", "mark", "train"]
const FOOT_H := 54.0
var toast := ""
var toast_t := 0.0
## A toast the Entity said on a page (its answer to a choice there): it
## stays on that page until it's sent away (entity_helper.gd send_away), with
## no timer; another page lets it go.
var said_toast := ""
var _said_toast_on := ""
var backdrop: Control  # the title screen's drawing (title.gd), behind the title and its pages
var shade: ColorRect
var opening: Control  # the opening's scenes (opening.gd), behind the "intro" page's words
var walk: Control  # the walk to court (city_walk.gd): the "walk" page, and behind the "home" page's city question
var center: CenterContainer
var fade: Tween
var opened_from_title := false
var opened_direct := false  # the climber screen or inventory, opened by its own key: Back closes
var climber_tab := "abilities"  # the climber screen's tab (remembered between sessions)
var mark_part := ""  # the body part the mark detail page shows
var focus_part := ""  # back on the Marks tab: the card to focus
var inv_sel := ""  # the inventory slot whose details show ("gear:melee", "item:draught", ...)
var inv_view := "worn"  # the inventory's doll: what you wear ("worn") or your "heirlooms"
var details: VBoxContainer  # the inventory's details pane
var archive_open := ""  # the Archive entry shown open (a tip id)
var library_tab := "archive"  # the Library page's tab: the Archive or the Bestiary
var bestiary_open := ""  # the Bestiary entry shown open (a monster kind)
var library_shelf := ""  # the Library car: the shelf (an Archive group) on the lectern
var settings_tab := "settings"  # Settings & Controls: its tab
# The train (train_view.gd draws its cars; train_page.gd puts their things in them).
var train_view: Control
var train_page  # builds the train's cars (train_page.gd)
## The title's buttons, the pause menu and the ways out of a climb (title_page.gd).
var title_page = preload("res://scripts/ui/title_page.gd").new(self)
## Settings & Controls, the controls list and controller setup (settings_page.gd).
var settings_page = preload("res://scripts/ui/settings_page.gd").new(self)
## The Library: the Entity's Archive and the Bestiary (library_page.gd).
var library_page = preload("res://scripts/ui/library_page.gd").new(self)
## A mark's own page (mark_page.gd), from its card on the climber screen.
var mark_page = preload("res://scripts/ui/mark_page.gd").new(self)
## The climber screen, the book (climber_page.gd: its tabs; book.gd its look).
var climber_page = preload("res://scripts/ui/climber_page.gd").new(self)
## Your car's gear screens on the train: the Loadout and the stash
## (loadout_page.gd, stash_page.gd: pages of their own, built there).
var loadout_page = preload("res://scripts/ui/loadout_page.gd").new(self)
var stash_page = preload("res://scripts/ui/stash_page.gd").new(self)
## Crystals and tinctures: eating crystals, drinking tinctures (pour_page.gd, essence_flow.gd).
var pour_page = preload("res://scripts/ui/pour_page.gd").new(self)
var train_car := Train.HOME  # the car you're in
var train_sel := {}  # car -> the slot whose card shows there
var train_store := "shop"  # the store car: its shelves ("shop") or selling ("sell")
var train_bench := "brew"  # the workshop car's counter (bench.gd)
var train_tower := ""  # the engine: the tower chosen for the next climb
var train_say := ""  # the outfitter's (or the Entity's) answer to the last choice
var train_board := "towers"  # the engine's destination board: "towers" or "stations"
# A station between towers (station_page.gd builds its page, station_view.gd
# draws it behind): while you're at one, the rail lists its stops.
var station_page
var station_view: Control
var court_view: Control  # the Noble's court (court_view.gd), behind a new climber's start
var tour  # the Entity's tours of the station and the train (tour.gd)
# The appearance editor (appearance_page.gd): "create" for a new climber,
# "appearance" later; where Back from "appearance" goes ("climber", else the usual).
var look_page
var look_from := ""
# Dev tools -> Edit game data (data_page.gd): the Data editor, kept so its
# tab, section and search stay put while its page is rebuilt.
var data_page = preload("res://scripts/dev/data_page.gd").new(self)
## The Entity on the train (entity_helper.gd: its sphere, which explains the
## button you point at), and talking with it (entity_talk.gd, the "talk"
## page). `talk_from`: the page the talk was opened from ("" from play).
var helper
var talk = EntityTalk.new()
var talk_from := ""
# The left rail (rail.gd) the in-game pages share: who you are, the pages,
# Start over and Exit. RAIL_PAGES show it; RAIL_ROOTS are the pages it
# opens (the others are pages within them: a mark, controller setup, the
# Start over question).
var rail
const RAIL_PAGES := ["pause", "climber", "mark", "inventory", "library", "settings", "padsetup", "controls", "dev", "data", "train", "loadout", "stash", "station"]
const RAIL_ROOTS := ["pause", "climber", "inventory", "library", "settings", "controls", "dev", "loadout", "stash"]
var nav_keys := false  # the last thing pressed was a key or the controller (not a click or tap)
var _rail_focus := false  # after building the page, put the focus back on the rail
var _focus_now: Control = null  # what has the keys' focus (to tell a step onto the rail from the page)
var _rail_grab := false  # the menu itself is moving the focus onto the rail
var _rail_refused := false  # a step from the page onto the rail, other than Left, was turned back
# Navigation (nav.gd): the menu moves the focus itself, so keys, the d-pad
# and the stick step and repeat alike.
var rep := Nav.Repeat.new()
var _left_from := {}  # page -> what had the focus when you left it (back returns there)
var _returning := false  # the page opening is a step back (its focus is put back)
var _want_focus := {}  # the page being built: focus this (nav.gd describe), e.g. the new tab
var _back_frame := -1  # Esc or B was used up this frame (leaving a text box)
var _back_click := false  # a right-click (or the mouse's back button) is down: back on its release
var _hovering := false  # the mouse is moving the focus (no sound, no preview)
var _quiet := false  # rebuilding the page as it is (the prompts changed): no fade, sound or scroll
var _prompts_for := []  # the input the page's prompts were written for: [touch, controller, PlayStation]
var _prompts_stale := false  # another input took over: the page is rebuilt once nothing is held
var _stale_since := 0  # when (msec) it went stale
var _down := {}  # keys, buttons, sticks and fingers seen going down and not yet up (_track)
## A press held longer than this doesn't hold the new prompts back (a stick
## that drifts past its deadzone would otherwise keep them for ever).
const PROMPTS_WAIT_MS := 2000
var inv_armed := ""  # the slot pressed once (an item's second press uses it)
## Scrolling (scroller.gd): the wheel, a finger's drag and flick, page jumps,
## the right stick; and keeping each page's scroll when it's built again.
var scroller = Scroller.new()
## The pop-up that asks before something big (confirm_pop.gd, ask).
var pop: Control
## The flash on what was just bought, sold or chosen (press_flash.gd, feedback).
var flash: Control
var _built_view := ""  # the page (and tab) last built (_view_key): built again as it was, its scroll stays
var _press_ms := -100000
var _press_rect := Rect2()  # the button that click or tap pressed
var _fb_rect := Rect2()  # (Confirm in the pop-up: the button that opened it)
var _fb_frame := -1  # the frame feedback played its sound (the page built after it is quiet)
var _touch_stopped := false  # the finger down now stopped a glide (it presses nothing)
var _trig_down := {}  # LT / RT held (a page jump each press)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = _make_theme()
	backdrop = TitleScript.new()
	backdrop.hide()
	add_child(backdrop)
	train_view = TrainView.new()
	train_view.hide()
	add_child(train_view)
	train_page = TrainPage.new(self)
	station_view = StationView.new()
	station_view.hide()
	add_child(station_view)
	station_page = StationPage.new(self)
	court_view = CourtView.new()
	court_view.hide()
	add_child(court_view)
	opening = OpeningScript.new()
	opening.main = main
	opening.hide()
	opening.tapped.connect(func(): StartPages.tap_scene(self))  # (a click on the picture: the next screen)
	add_child(opening)
	walk = CityWalk.new()
	walk.main = main
	walk.hide()
	walk.finished.connect(func(): StartPages.walk_done(self))  # (a walk done: on with the story; through the gates: the court)
	walk.skipped.connect(func(): StartPages.end_walk(self))
	walk.went_back.connect(func(): StartPages.back(self))  # (the picture before)
	add_child(walk)
	tour = load("res://scripts/story/tour.gd").new(self)
	look_page = AppearancePage.new(self, func(b, lk): BodyView._figure(b, lk))
	shade = ColorRect.new()
	shade.color = UI.SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	rail = RailScript.new()
	rail.menu = self
	rail.hide()
	add_child(rail)
	center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_TOP_LEFT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	helper = EntityHelper.new()  # (over the page and the rail)
	helper.menu = self
	add_child(helper)
	flash = PressFlash.new()  # (over the page, the train and the rail)
	add_child(flash)
	pop = ConfirmPop.new()  # (over everything; in the tree only while it asks: ask)
	pop.menu = self
	panel = PanelContainer.new()
	center.add_child(panel)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true  # keys and controller: long pages scroll to the focused button
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(scroll)
	foot = VBoxContainer.new()
	col.add_child(foot)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	hide()
	get_viewport().gui_focus_changed.connect(func(_c): if page != "" and main != null and not _hovering and not _quiet: main.sfx("ui_move"))
	get_viewport().gui_focus_changed.connect(_focus_changed)
	load_settings()
	if CLIMBER_TABS.any(func(t): return t[0] == settings["climber_tab"]) or settings["climber_tab"] in [SecretPage.TAB[0], TechTab.TAB_ID]:
		climber_tab = settings["climber_tab"]
	apply_settings()


## A short screen (a phone): pages tighten up so they fit without scrolling.
func compact() -> bool:
	return is_inside_tree() and get_viewport_rect().size.y < COMPACT_H


func is_open() -> bool:
	return page != ""


# --- touch -----------------------------------------------------------------------
# The project doesn't turn touches into mouse clicks (the on-screen controls
# read touches directly), so Godot's buttons never see a tap. The menu reads
# touches itself: a tap presses the button under it, a drag scrolls the page,
# and touching a slider sets it.

var touch_from := Vector2.ZERO
var touch_moved := 0.0
var touch_slider: HSlider = null
var touch_rail := false  # the finger went down on the rail (a drag scrolls the rail)
var _touch_began := false  # the finger down now went down while the menu was open


func _input(event: InputEvent) -> void:
	_track(event)
	if event is InputEventKey or event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		nav_keys = true
	elif event is InputEventMouseButton or event is InputEventScreenTouch or Nav.mouse_moved(event):
		nav_keys = false
	if page == "" or page == "painter" or page == "walk":
		return  # (the room painter reads its own input: painter.gd; the walk to court its own: city_walk.gd)
	# The pop-up asking first (confirm_pop.gd) takes every press while it
	# shows: taps and right-clicks here, clicks on its buttons, the keys in
	# _process (Left / Right, Esc / B); Enter, Space or A press its button.
	if pop.visible:
		if pop.input(event) or Nav.is_dir_event(event):
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and (event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_note_press(event.position)  # (feedback's flash: the button the click let go on)
	if _typing():
		# A text box: Esc or B leave the box, and nothing more.
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			_leave_field()
			_back_frame = Engine.get_process_frames()
			get_viewport().set_input_as_handled()
		return
	# The wheel: the list or page under the pointer moves a good step, eased
	# (scroller.gd); Page Up / Page Down (LT / RT), Home and End jump.
	if _scroll_input(event):
		get_viewport().set_input_as_handled()
		return
	# The Entity on the train: a click or tap on its sphere, a finger held
	# on a button for its explanation (entity_helper.gd).
	if helper != null and helper.input(event):
		get_viewport().set_input_as_handled()
		return
	# The mouse moving over a button moves the focus there.
	if Nav.mouse_moved(event):
		_hover(event.position)
	# A right-click or the mouse's back button: back one level (on release,
	# so the press doesn't reach the game as a parry once the menu closes).
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_XBUTTON1):
		if event.pressed:
			_back_click = true
		elif _back_click:
			_back_click = false
			go_back()
		get_viewport().set_input_as_handled()
		return
	# The arrows, the d-pad and the stick: the menu moves the focus itself
	# (_process, nav.gd), so they step and repeat alike.
	if Nav.is_dir_event(event):
		if main != null and main.pad != null:
			main.pad._input(event)  # (it still notices which device is in use)
		get_viewport().set_input_as_handled()
		return
	# Q and E (LB and RB): the climber screen's tabs, or the next mark.
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E):
		if _cycle(1 if event.physical_keycode == KEY_E else -1):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and event.device == Controls.PAD_DEVICE and (event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		if _cycle(1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1):
			get_viewport().set_input_as_handled()
		return
	# The train: swipes, drags and the wheel move along it (train_page.gd; Left / Right: _nav).
	if page == "train":
		if train_page.input(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		if event.pressed:
			touch_from = event.position
			touch_moved = 0.0
			_touch_stopped = scroller.touch_down()  # (a touch while the page glides only stops it)
			_swipe = Vector2.ZERO
			touch_rail = rail.visible and rail.get_global_rect().has_point(event.position)
			_touch_began = true
			touch_slider = _control_at(event.position, "HSlider")
			if touch_slider != null:
				_slide_to(touch_slider, event.position)
		else:
			if touch_slider == null and touch_moved < Scroller.DRAG and _touch_began and not _touch_stopped:
				_tap(event.position)  # (not the lift of a press that opened the menu: the Climber button's, say)
			elif _is_swipe() and _touch_began:
				_cycle(-1 if _swipe.x > 0.0 else 1)  # (the book: a swipe turns the page)
			elif touch_moved >= Scroller.DRAG:
				scroller.release()  # (a flick carries on)
			touch_slider = null
			_touch_began = false
			# A phone: switch to the bigger phone layout (after the tap, so the
			# button doesn't move under the finger).
			if main != null and main.touch != null and not main.touch.active:
				main.touch._set_active(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index != 0:
			return
		touch_moved = maxf(touch_moved + event.relative.length(), (event.position - touch_from).length())
		_swipe = event.position - touch_from
		if touch_slider != null:
			_slide_to(touch_slider, event.position)
		elif touch_moved >= Scroller.DRAG and touch_rail and rail.pane != null:
			scroller.drag(rail.pane, event.relative.y)  # (a rail too tall for a short screen)
		elif touch_moved >= Scroller.DRAG and not (page == "climber" and absf(_swipe.x) > absf(_swipe.y)):
			scroller.drag(_drag_target(touch_from), event.relative.y)  # (the page follows the finger)
		get_viewport().set_input_as_handled()


## The book (the climber page): a finger gone far enough across, mostly
## sideways, off the rail, turns a page.
var _swipe := Vector2.ZERO


func _is_swipe() -> bool:
	return page == "climber" and not touch_rail and touch_slider == null and absf(_swipe.x) >= Book.SWIPE and absf(_swipe.x) > absf(_swipe.y) * 1.6


## The topmost visible control of a class under a point, or null.
func _control_at(pos: Vector2, cls: String) -> Control:
	var found: Control = null
	for c in box.find_children("*", cls, true, false):
		var ctl: Control = c
		if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos) and scroll.get_global_rect().has_point(pos):
			found = ctl
	for c in foot.find_children("*", cls, true, false):
		var ctl: Control = c
		if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos):
			found = ctl
	if rail.visible:
		for c in rail.find_children("*", cls, true, false):
			var ctl: Control = c
			if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(pos):
				found = ctl
	return found


func _tap(pos: Vector2) -> void:
	var b = _control_at(pos, "BaseButton")
	if b == null and _control_at(pos, "LineEdit") != null and page in ["create", "appearance"]:
		look_page.edit_name()  # (the appearance page's name)
		return
	if b == null and _control_at(pos, "LineEdit") != null and page == "create_name":
		StartPages.edit_name(self)  # (a new climber's name)
		return
	if b == null and page == "data":
		var field: Control = _control_at(pos, "LineEdit")
		if field == null:
			field = _control_at(pos, "TextEdit")
		if field != null:
			data_page.tap_field(field)  # (a text box in the Data editor)
			return
	if b == null and page == "intro":
		StartPages.tap_scene(self)  # (a tap on the opening's picture: the next screen)
		return
	if b == null or b.disabled:
		return
	_note_press(pos, b)
	if b.has_method("tap_at"):
		b.tap_at(pos)  # (an option row: its arrows and swatches)
	elif b.toggle_mode:
		b.button_pressed = not b.button_pressed  # (emits toggled)
	else:
		b.pressed.emit()


func _slide_to(sl: HSlider, pos: Vector2) -> void:
	var r := sl.get_global_rect()
	var k := clampf((pos.x - r.position.x) / maxf(r.size.x, 1.0), 0.0, 1.0)
	sl.value = sl.min_value + k * (sl.max_value - sl.min_value)


# --- keys ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	toast_t -= delta
	if toast_t <= 0.0 and toast != "":
		toast = ""
	_refresh_prompts()
	if page == "painter" or page == "walk":
		return  # (the room painter reads its own keys: painter.gd; the walk to court, city_walk.gd)
	scroller.update(delta)
	if pop.visible:
		# The pop-up asking first: Esc or B cancel; the arrows move between its two buttons.
		if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause"):
			pop.cancel()
		elif is_inside_tree():
			rep.update()
			for a in Nav.DIRS:
				if rep.pulse(a):
					pop.step()
		_layout()
		return
	if _typing():
		# Typing a name: the keys are letters, not shortcuts (Esc leaves the field: _input).
		_layout()
		return
	var used := Engine.get_process_frames() == _back_frame  # (Esc or B just left a text box)
	if page in ["create", "intro", "home", "create_name", "quiz", "court"]:
		# A new climber's start (start_pages.gd): Esc or B step back, no other shortcuts.
		if (Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_cancel")) and not used:
			go_back()
	elif Input.is_action_just_pressed("pause"):
		if page == "":
			# (once the Regard or the victory screen has played, Start moves on instead)
			if _can_open():
				open("pause")
		elif page != "title" and not used:
			go_back()
	elif page != "" and page != "title" and Input.is_action_just_pressed("ui_cancel"):
		if not used:
			go_back()  # Esc or B (Esc is also "pause", handled above)
	else:
		for which in ["climber", "inventory"]:
			if Input.is_action_just_pressed(which):
				toggle(which)
				break
	_update_peek()
	if page == "mark":
		# The detail page's text isn't focusable: up and down scroll it.
		var v := Input.get_axis("ui_up", "ui_down")
		if absf(v) > 0.2:
			scroller.nudge(scroll, v * Nav.SCROLL_SPEED * delta)
	# The right stick scrolls the page (on the train, what the focus is in,
	# in the car you're in), faster the longer it's held (scroller.gd).
	var rs := Nav.stick_scroll()
	if page != "" and absf(rs) > 0.2:
		scroller.stick(_scroll_target(), rs, delta)
	else:
		scroller.stick(null, 0.0, delta)
	# The arrows, the d-pad and the stick: a step per press, repeating while held.
	if page != "" and is_inside_tree():
		rep.update()
		for a in Nav.DIRS:
			if rep.pulse(a):
				_nav(a)
	_layout()


# --- peeking at the Abilities page --------------------------------------------------
# Tab (or the phone's Climber button) opens the climber screen as before;
# held a moment longer it shows the Abilities tab, and letting go returns to
# the game. (A controller's View is the climber screen on a short press and
# restart on a long one, so it doesn't peek.)

## How long Tab or the Climber button is held before it peeks.
const PEEK_MS := 400
var _peek_at := -1  # when the press that opened the climber screen began (msec), or -1
var _peek_down := ""  # what's held: the key (Tab) or the finger on the Climber button (a _down id)
var peeking := false  # held: showing Abilities until it's let go
var _peek_prev := ""  # the tab to go back to after a peek


func _arm_peek() -> void:
	_peek_at = -1
	peeking = false
	if main == null or main.pad_active:
		return
	# (What opened it is still down: the menu notes presses itself, _track,
	# since opening a page lets go of the game's actions.)
	_peek_down = ""
	if main.touch_active and main.touch != null:
		# The finger that pressed the Climber button (still down, or it was a tap).
		var cb: Dictionary = {}
		for b in main.touch.buttons:
			if b["id"] == "climber":
				cb = b
		for id in _down.keys():
			var w: Array = _down[id]
			if w.size() > 1 and w[0] == "touch" and not cb.is_empty() and w[1].distance_to(cb["c"]) <= float(cb["r"]) + 16.0:
				_peek_down = id
	else:
		for ev in InputMap.action_get_events("climber"):
			if ev is InputEventKey:
				var code: int = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
				if _down.has("k%d" % code):
					_peek_down = "k%d" % code
	if _peek_down == "":
		return
	_peek_at = Time.get_ticks_msec()


func _peek_held() -> bool:
	return _down.has(_peek_down)


func _update_peek() -> void:
	if _peek_at < 0:
		return
	if page != "climber":
		_peek_at = -1
		peeking = false
		return
	if not _peek_held():
		_peek_at = -1
		if peeking:
			peeking = false
			if _peek_prev != "":
				climber_tab = _peek_prev
			close()  # (let go: back to the game)
		return
	if not peeking and Time.get_ticks_msec() - _peek_at >= PEEK_MS:
		peeking = true
		_peek_prev = climber_tab
		if climber_tab != climber_page.abilities_tab():
			_quiet = true
			open("abilities", true)
			_quiet = false


## A name is being typed (the appearance page's name field has the keys).
func _typing() -> bool:
	return page != "" and is_inside_tree() and _is_text_box(get_viewport().gui_get_focus_owner())


## A box the keys type into (a name, or the Data editor's words).
static func _is_text_box(c: Control) -> bool:
	return c is LineEdit or c is TextEdit


## Q/E or LB/RB: the next climber tab, or the next mark on the detail page.
## True if it did something.
func _cycle(by: int) -> bool:
	if page == "train":
		return train_page.cycle(by)
	if page == "station":
		return station_page.cycle(by)
	if page == "data":
		data_page.cycle(by)  # (the Data editor's tabs)
		return true
	if page == "create" or page == "appearance":
		look_page.turn(by)  # the preview turns
		return true
	if page == "climber":
		var ids: Array = climber_page.tabs().map(func(t): return t[0])
		var id: String = ids[(ids.find(climber_tab) + by + ids.size()) % ids.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": id}  # (the focus follows onto the new tab)
		climber_page.set_tab(id)
		return true
	if page == "library":
		var lids: Array = library_page.tabs().map(func(t): return t[0])
		var lid: String = lids[(lids.find(library_tab) + by + lids.size()) % lids.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": lid}
		library_page.set_tab(lid)
		return true
	if page == "settings":
		var sids: Array = SETTINGS_TABS.map(func(t): return t[0])
		var sid: String = sids[(sids.find(settings_tab) + by + sids.size()) % sids.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": sid}
		settings_page.set_tab(sid)
		return true
	if page == "loadout" or page == "stash":
		if not rail.has_focus_inside():
			_want_focus = {"meta": "tab", "value": "stash" if page == "loadout" else "loadout"}
		loadout_page.cycle(by)
		return true
	if page == "inventory":
		var views := ["worn", "pack", "heirlooms"]
		var v: String = views[(views.find(inv_view) + by + views.size()) % views.size()]
		if not rail.has_focus_inside():
			_want_focus = {"meta": "view", "value": v}
		_inv_view(v)
		return true
	if page == "mark":
		var order: Array = climber_page.mark_order()
		mark_page.open(order[(order.find(mark_part) + by + order.size()) % order.size()])
		return true
	return false


## Tab and I: open the climber screen or the inventory, or close it again.
func toggle(which: String) -> void:
	if which == "inventory" and _on_train():
		# On the train, I (the Bag) opens your car: your heirlooms and chest.
		if page == "train" and train_car == Train.HOME:
			return
		if page == "train":
			train_page.go_to(train_page._index(Train.HOME))
		elif page == "" or page == "climber" or page == "inventory":
			train_car = Train.HOME
			open("train")
		return
	if page in ["create", "intro", "home", "walk", "create_name", "quiz", "court"]:
		return
	if page == which or (page == "mark" and which == "climber"):
		if opened_from_title:
			open("title")
		else:
			close()
	elif page == "":
		if _can_open() and not (main != null and main.overlay_showing()):
			open(which, true)
			if which == "climber":
				_arm_peek()
	elif page != "title":
		open(which, opened_direct)


func _can_open() -> bool:
	return main == null or not (main.overlay_done() or main.overlay_closed_frame == Engine.get_process_frames() or (main.portals != null and main.portals.map_open()))


## Esc, B or the Back button: back a page, or out of the menu.
func go_back() -> void:
	if pop.visible:
		pop.cancel()  # (the pop-up asking first: Cancel)
		return
	if page == "talk":
		leave_talk()
		return
	# In a slot's card: back to the slot (in a car on the train too).
	var on: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if on != null and details != null and is_instance_valid(details) and details.is_ancestor_of(on):
		var s := _slot_control(inv_sel)
		if s != null:
			if main != null: main.sfx("ui_back")
			s.grab_focus()
			return
	if page == "train":
		train_page.back()  # (from inside a car, back to the rail; on the rail, nothing)
		return
	if page == "station":
		station_page.back()  # (from the card to its tile, from the page to the rail, from the rail back to the train)
		return
	if main != null and page != "": main.sfx("ui_back")
	_returning = true  # (the page you go back to puts the focus back where it was)
	_go_back()
	_returning = false


func _go_back() -> void:
	if page in RAIL_ROOTS and rail_showing() and _on_train():
		# On the train: back to the car you were on, in one press, the focus
		# on the rail's light (a page opened from the car's own furniture:
		# back onto that furniture).
		var item := rail_item()
		var direct := opened_direct
		if opened_direct:
			_want_focus = _left_from.get("train", {})
		else:
			_rail_focus = true
		close()
		if not direct and item in ["climber", "dev"] and not (main != null and main.touch_active):
			_focus_rail.call_deferred(rail.button(item))  # (back onto who you are, or Dev Tools: the item that opened it)
		return
	if page in RAIL_ROOTS and rail_showing():
		# In a page: back to the rail. On the rail (or a page opened by its
		# own key, or on a phone): close.
		var f := get_viewport().gui_get_focus_owner()
		if opened_direct or f == null or rail.has_focus_inside() or (main != null and main.touch_active):
			close()
		else:
			rail.focus_current()
		return
	if page == "padsetup":
		if _on_train() and not opened_from_title:
			train_car = "settings"  # (back to the Settings & Controls car)
			_want_focus = {"meta": "setting", "value": "padsetup"}
			open("train")
		else:
			open("settings")
	elif page == "data":
		data_page.leave()  # (saves what isn't saved yet)
		open("dev")
	elif page == "mark":
		focus_part = mark_part
		open("climber", opened_direct)
	elif page == "create":
		open("create_name")  # (back a step: the name; Next is the way on)
	elif page in ["intro", "home", "walk", "create_name", "quiz", "court"]:
		StartPages.back(self)  # (a new climber's start: back a step)
	elif page == "pour":
		pour_page.back()
	elif page == "appearance" and look_from == "climber":
		open("climber", opened_direct)
	elif page == "pause" or page == "":
		close()
	elif page != "title":
		var to := _back_page()
		if to == "":
			close()
		else:
			open(to)


## Where Back goes from this page: the title, the pause menu, or out ("").
func _back_page() -> String:
	if opened_from_title:
		return "title"
	if at_station():
		return "station"
	if _on_train():
		return "train"
	if opened_direct:
		return ""
	return "pause"


## Keeps the panel inside the screen (phones draw everything bigger). On the
## title the buttons sit in the column under the name, left of the tower.
func _layout() -> void:
	var s := get_viewport_rect().size
	if page == "title":
		backdrop.menu_h = _wanted_height()
		var r: Rect2 = backdrop.menu_rect(s)
		center.position = r.position
		center.size = r.size
		scroll.custom_minimum_size = Vector2(minf(300.0, r.size.x - 40.0), minf(_wanted_height(), r.size.y))
	elif page == "intro" or page == "court" or page == "home" or page == "walk":
		# The opening, the city question and the court: the words along the
		# bottom, the scene above (opening.gd, city_walk.gd, court_view.gd).
		var edge := 6.0 if compact() else 22.0
		var w := minf(800.0, s.x - 16.0)
		if box.get_combined_minimum_size().x > w + 0.5:
			Reflow.fit(box, w, s.y * 0.7)
		var h := minf(_wanted_height(), s.y * 0.7)
		scroll.custom_minimum_size = Vector2(w, h)
		center.position = Vector2(0, s.y - h - edge)
		center.size = Vector2(s.x, h)
		if page == "intro":
			opening.text_top = center.position.y - (4.0 if compact() else 10.0)
		elif court_view.stage != center.position.y - (4.0 if compact() else 10.0):
			court_view.stage = center.position.y - (4.0 if compact() else 10.0)
			court_view.queue_redraw()
	elif page != "":
		# The rail down the left (in-game pages); the page sits in the rest.
		var rw := 0.0
		if rail.visible:
			rw = RailScript.width_for(compact())
			rail.position = Vector2.ZERO
			rail.size = Vector2(rw, s.y)
		center.position = Vector2(rw, 0)
		center.size = Vector2(s.x - rw, s.y)
		var edge := 12.0 if compact() else 32.0  # space kept around the panel
		var pad := 24.0 if compact() else 44.0  # the panel's own margins
		var w := minf(float(WIDTHS.get(page, 560.0)), s.x - rw - edge - pad)
		w = ArrangeUI.panel_width(self, w, s.x - rw - edge - pad)  # (Arrange mode: the panel made wider or narrower)
		# A narrow screen (a phone at a big Interface size): rows too wide
		# for it wrap, grids lose columns (reflow.gd); the page scrolls.
		if box.get_combined_minimum_size().x > w + 0.5:
			Reflow.fit(box, w, s.y - edge - pad)
		if foot.get_combined_minimum_size().x > w + 0.5:
			Reflow.fit(foot, w, s.y - edge - pad)
		var h := minf(_wanted_height(), s.y - edge - pad)
		if page in PINNED_FOOTER:
			# The same size on every tab (Close or Back below, if there is one).
			var fh := maxf(FOOT_H, foot.get_combined_minimum_size().y + 6.0) if foot.get_child_count() > 0 else 0.0
			h = minf(maxf(_wanted_height(), 520.0 - fh), s.y - edge - pad - fh)
		scroll.custom_minimum_size = Vector2(w, h)
		panel.pivot_offset = panel.size * 0.5
	if court_view.visible:
		# The court's throne stands beside the panel when there's room (court_view.gd).
		var pr: Rect2 = panel.get_global_rect() if page != "court" else Rect2()
		if not pr.is_equal_approx(court_view.beside):
			court_view.beside = pr
			court_view.queue_redraw()
	ArrangeUI.after_layout(self)  # (what Arrange mode moved, on top: arrange_ui.gd)


## How wide the page's panel is across (view px): its own width (WIDTHS), or
## what the screen has left beside the rail.
func _page_width() -> float:
	var s := get_viewport_rect().size
	var rw: float = RailScript.width_for(compact()) if rail_showing() else 0.0
	return minf(float(WIDTHS.get(page, 560.0)), s.x - rw - (12.0 if compact() else 32.0) - (24.0 if compact() else 44.0))


## Between climbs, on the train (main.gd on_train).
func _on_train() -> bool:
	return main != null and main.on_train


## The rail shows on the in-game pages (not on the title or pages opened from it).
func rail_showing() -> bool:
	return page in RAIL_PAGES and not opened_from_title and main != null and main.profile != null


## The rail's item lit for the page showing.
func rail_item() -> String:
	match page:
		"pause":
			return "resume"
		"climber", "mark":
			return "climber"
		"padsetup", "controls":
			return "settings"  # (controller setup and the controls list live in Settings & Controls)
		"data":
			return "dev"
		"train":
			return train_car  # (the car you're in)
		"station":
			return station_page.stop  # (the stop you're at)
		"loadout", "stash":
			if _on_train():
				return Train.HOME  # (your car's screens: your car lit on the rail)
	return page


## Keys and controller: from the page, only Left steps onto the rail (up
## and down stay in the page, even where the rail is the nearest thing).
func _focus_changed(c: Control) -> void:
	var before := _focus_now
	_focus_now = c
	_rail_refused = false
	if page == "" or not rail.visible or _rail_grab or not nav_keys or c == null or not rail.buttons.has(c):
		return
	if before == null or not is_instance_valid(before) or rail.buttons.has(before) or not before.is_visible_in_tree():
		return
	if Input.is_action_pressed("ui_left"):
		return
	# Up or down found the rail nearer than the page's next thing: go on
	# within the page instead (or stay put at its end).
	_rail_refused = true
	var dir := 1 if Input.is_action_pressed("ui_down") else (-1 if Input.is_action_pressed("ui_up") else 0)
	var to: Control = _next_in_page(before, dir) if dir != 0 else null
	if to == null:
		to = before
	(func(): if is_instance_valid(to) and to.is_visible_in_tree(): to.grab_focus()).call_deferred()


## The page's nearest focusable control above (dir -1) or below (dir 1) one, or null.
func _next_in_page(from: Control, dir: int) -> Control:
	var fr := from.get_global_rect()
	var best: Control = null
	var best_d := INF
	for c in focusables():
		if c == from or not c.is_visible_in_tree() or c.focus_mode == Control.FOCUS_NONE:
			continue
		var r: Rect2 = c.get_global_rect()
		var dy := (r.get_center().y - fr.get_center().y) * dir
		if dy <= 4.0:
			continue
		var d := dy + absf(r.get_center().x - fr.get_center().x) * 2.0
		if d < best_d:
			best_d = d
			best = c
	return best


## Keys and controller moved onto a rail item: show its page as you pass
## (the focus stays on the rail). Clicks and taps press instead.
func rail_focused(id: String) -> void:
	if _rail_refused or _rail_grab:
		return  # (refused, or the menu itself putting the focus back on the rail: no page to show)
	if not nav_keys or page == "" or id == rail_item() or id in ["exit", "quit", "leave_station"]:
		return
	if at_station() and station_page.stop_ids().has(id):
		station_page.stop = id  # (its page shows as you pass; the focus stays on the rail)
		_rail_focus = true
		open("station")
		return
	if RailScript.is_car(id) and _on_train():
		_go_car(id, true)  # (the train slides there; the focus stays on the rail)
		return
	_rail_focus = true
	_rail_go(id, true)


## A rail item pressed (Enter, A, a click or a tap): its page, and into it.
func rail_pressed(id: String) -> void:
	if id == "leave_station":
		leave_station()
		return
	if at_station() and station_page.stop_ids().has(id):
		if page == "station" and id == station_page.stop:
			_focus_page_start()
		else:
			station_page.stop = id
			_rail_focus = false
			open("station")
		return
	if id == rail_item() and id in ["climber", "inventory", "library", "settings", "dev"] and page != "train":
		_focus_page_start()
		return
	if RailScript.is_car(id) and _on_train():
		if page == "train" and id == train_car:
			if nav_keys:
				train_page.enter()  # (Enter or A on the car you're in: into it)
		else:
			_go_car(id, false)
		return
	_rail_focus = false
	_rail_go(id, false)


## On the train: to a car chosen on the rail. From the train the cars slide
## along to it; from a page beside the rail, back to the train, on that car.
## `stay`: the keys' focus stays on the rail (moving along it).
func _go_car(id: String, stay: bool) -> void:
	if page == "train":
		train_page.go_to(train_page._index(id))
		return
	train_car = id
	_rail_focus = stay or nav_keys
	opened_direct = false
	open("train")


func _rail_go(id: String, preview: bool) -> void:
	opened_direct = false
	match id:
		"resume":
			if preview:
				open("pause")
			else:
				close()
		"climber":
			open("abilities")  # (your name on the rail: what you can cast first; the other tabs beside it)
		"library":
			library_page.open_archive()
		"inventory":
			open("inventory")
		"settings", "controls", "dev":
			open(id)
		"exit":
			title_page.exit_to_title()
		"quit":
			title_page.quit_game()


## Keys and controller: onto the page's starting point (from the rail).
func _focus_page_start() -> void:
	var list := focusables()
	if list.is_empty():
		return
	var i := _first_focus(page, list)
	if i >= 0 and i < list.size():
		list[i].grab_focus()
		if main != null: main.sfx("ui_confirm")


## True while the title screen (or a page opened from it), or the Noble's
## court of a new climber's start, covers the game.
func backdrop_showing() -> bool:
	return is_open() and (backdrop.visible or court_view.visible)


func _wanted_height() -> float:
	return box.get_combined_minimum_size().y + 4.0


## Opens a page (pausing the game) or switches to another page. `direct`:
## opened by its own key (Tab, I), so Back closes it.
func open(which: String, direct := false) -> void:
	if which == "pause" and main != null and main.trying_room():
		which = "painter"  # (trying a room from the painter: the pause key goes back to it)
	if which == "abilities":
		# The Abilities page: the climber screen on its first tab (from play,
		# the train's pages, or a peek); for the Unbound, their Techniques tab.
		climber_tab = climber_page.abilities_tab()
		which = "climber"
		direct = direct or page == ""
	if which == "inventory" and _on_train():
		which = "loadout"  # (on the train your gear is the Loadout: the pack and stash are the train's)
	var was_closed := page == ""
	# The same page (and tab) built again after a press: every scroll on it
	# stays where it was (scroller.gd keep_from); another page starts at its top.
	var view := _view_key(which)
	var same_view: bool = not was_closed and view == _built_view and is_inside_tree()
	var snap: Dictionary = Scroller.snapshot(self) if same_view else {}
	if not same_view:
		scroller.cancel_keep()
	if pop.visible and which != page:
		pop.close()  # (another page: the question is dropped)
	var switching := (which != page or which == "climber" or which == "mark") and not _quiet  # (a new tab or mark too)
	# What had the focus here, so going back can put it there again (nav.gd).
	if page != "" and which != page and is_inside_tree():
		var lf: Array = focusables()
		_left_from[page] = Nav.describe(get_viewport().gui_get_focus_owner(), lf + rail.buttons)
	var back_to: Dictionary = _left_from.get(which, {}) if _returning and which != "train" and focus_part == "" else {}
	_returning = false
	var want: Dictionary = _want_focus
	_want_focus = {}
	if was_closed:
		Engine.time_scale = 1.0  # (a ring held as the menu opens: the menu's own fades still run)
		rep.reset()
	train_page.was_open = page == "train" and which == "train"  # (a new car slides into view)
	# Rebuilding the same page (a dev button, a toast): keep the focus where it was.
	var keep := -1
	var on_rail: bool = _rail_focus or (which == page and rail.visible and rail.has_focus_inside())
	_rail_focus = false
	if which == page and is_inside_tree():
		keep = focusables().find(get_viewport().gui_get_focus_owner())
	if was_closed:
		opened_from_title = which == "title"
		opened_direct = direct
	elif which == "title":
		opened_from_title = true
		opened_direct = false
	elif which == "pause" or which == "train":
		opened_from_title = false
		opened_direct = false
	page = which
	show()
	mouse_filter = Control.MOUSE_FILTER_STOP
	if fade != null:
		fade.kill()
	if was_closed:
		# A short fade in, the panel easing up to full size.
		modulate.a = 0.0
		panel.scale = Vector2(0.97, 0.97)
		fade = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		fade.tween_property(self, "modulate:a", 1.0, UI.FADE_IN)
		fade.tween_property(panel, "scale", Vector2.ONE, UI.FADE_IN * 1.5)
	elif switching:
		# Another page: a quick fade between them.
		modulate.a = 1.0
		panel.scale = Vector2.ONE
		panel.modulate.a = 0.55
		fade = create_tween()
		fade.tween_property(panel, "modulate:a", 1.0, UI.FADE_IN * 0.8)
	else:
		modulate.a = 1.0
		panel.scale = Vector2.ONE
		panel.modulate.a = 1.0
	# The title's drawing stays behind the pages opened from it.
	backdrop.visible = which == "title" or (opened_from_title and which != "pause" and which != "intro" and which != "home" and which != "walk" and not COURT_PAGES.has(which))
	court_view.visible = COURT_PAGES.has(which)  # (the Noble's court behind a new climber's start: court.gd)
	if court_view.visible:
		Court.sync_view(self, which)
	backdrop.show_name = which == "title"
	# The train is its own page (its cars fill the screen), and stands behind
	# the pages opened from it.
	if which == "train":
		station_page.station = ""  # (back on the train: the station is behind you)
	var stationed := at_station() and not backdrop.visible and not court_view.visible
	train_view.visible = _on_train() and not backdrop.visible and not court_view.visible and not stationed
	station_view.visible = stationed
	if stationed:
		var st := Stations.station(station_page.station)
		station_view.stop = station_page.stop if which == "station" else ""
		station_view.title = String(st.get("name", ""))
		station_view.lamp = st.get("lamp", station_view.lamp)
		station_view.look = st  # (each station's own colours and tower)
		station_view.set_inset(RailScript.width_for(compact()) if rail_showing() else 0.0)
	center.visible = which != "train" and which != "walk"  # (the walk draws its own words: city_walk.gd)
	shade.visible = which != "title" and which != "train" and which != "intro" and which != "court" and which != "home" and which != "walk"  # (the opening, the walk and the court draw their own dark band: opening.gd, city_walk.gd, court_view.gd)
	opening.visible = which == "intro"
	walk.visible = which == "home" or which == "walk"
	if not walk.visible:
		walk.stop()
	shade.color = Color.BLACK if which == "intro" else UI.SHADE  # (the introduction: a black screen, start_pages.gd)
	shade.color.a = 1.0 if which == "intro" else (0.6 if backdrop.visible else (0.4 if court_view.visible else (0.62 if train_view.visible else (0.38 if stationed and which == "station" else (0.62 if stationed else UI.SHADE.a)))))
	if (which == "pause" or which == "train") and was_closed:
		on_rail = true  # (the pause menu starts on the rail, on Resume; the train on its rail, on your car)
	if which == "title" or which == "intro" or which == "court" or which == "home" or which == "walk":
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	elif which == "climber":
		panel.add_theme_stylebox_override("panel", Book.panel_style(compact()))  # (the climber's book)
	elif which == "station":
		panel.add_theme_stylebox_override("panel", TrainPage.brass_box(12.0 if compact() else 22.0, 10.0))  # (walnut and brass, like the train)
	elif compact():
		var st := UI.menu_panel()
		st.set_content_margin_all(12.0)
		panel.add_theme_stylebox_override("panel", st)
	else:
		panel.remove_theme_stylebox_override("panel")
	get_tree().paused = true
	if main != null and main.player != null and is_instance_valid(main.player):
		main.player.cancel_wheels()  # (an open wheel closes, using and casting nothing)
	if main != null and main.touch != null:
		main.touch.release_all()
	if main != null and main.pad != null:
		main.pad.release_all()
	for c in box.get_children() + foot.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	details = null
	if not same_view:
		scroll.scroll_vertical = 0  # (another page, tab or mark starts at its top)
		scroller.stop()
	if main != null and which != "title" and keep < 0 and not _quiet and _fb_frame != Engine.get_process_frames(): main.sfx(("ui_bag" if which == "inventory" else "ui_open") if was_closed else "ui_confirm")
	# (how its lines on the page are sent away, for the device in use: entity.gd says)
	Entity.away_how = String(Entity.TEXT["away_touch"]) if main != null and main.touch_active else \
		((("R3" if main.pad_ps else "RS") if main != null and main.pad_active else String(Entity.TEXT["away_keys"])))
	_build_page(which)
	_built_view = view
	_prompts_for = _input_mode()  # (input_changed: written for the input in use)
	var list := focusables()
	var first := _first_focus(which, list) if not list.is_empty() else -1
	focus_part = ""  # (used once: back from a mark's page, on its card)
	rail.visible = rail_showing()
	if rail.visible:
		rail.refresh(rail_item(), _on_train(), compact(), main.touch_active, main.pad_active, main.pad_ps)
		_link_rail(list[first] if first >= 0 else null)
	_layout()
	if same_view:
		scroller.keep_from(self, snap)  # (the scrolls put back, as the new page takes its size)
	ArrangeUI.tag_page(self)  # (what Arrange mode can move on this page)
	# On a phone nothing has the focus (a tap is its own highlight).
	if main != null and main.touch_active:
		if which != "train":
			get_viewport().gui_release_focus()
		return
	# Going back: the focus returns to what opened the page you left.
	if not back_to.is_empty():
		var rb: Control = Nav.find(rail.buttons, back_to) if rail.visible and back_to.get("meta", "") == "rail" else null
		if rb != null:
			_focus_rail.call_deferred(rb)
			return
		var bt: Control = Nav.find(list, back_to) if back_to.get("meta", "") != "rail" else null
		if bt != null:
			keep = list.find(bt)
			on_rail = false
	var wanted: Control = Nav.find(list, want)
	if wanted != null:
		keep = list.find(wanted)
		on_rail = false
	# Keyboard and controller: start on the first button (or slider), or the
	# page's own starting point; or stay on the rail.
	if rail.visible and (on_rail or list.is_empty()):
		rail.focus_current.call_deferred()
		return
	if which == "intro" or which == "court" or which == "home":
		keep = -1  # (each screen of the opening, each step of the court, starts on its Next: _first_focus)
	if not list.is_empty():
		var at: int = keep if keep >= 0 and keep < list.size() else first
		if which == "train":
			# (never onto another slot than the one whose card shows; on a
			# phone, nothing: there's no focus to show)
			if list[at].get_meta("slot", inv_sel) != inv_sel:
				at = first
			if main != null and main.touch_active:
				at = -1
		if at >= 0:
			_focus_later.call_deferred(list[at])


## Builds a page's contents into `box` (and `foot`): each page is built by
## its own script (open calls this).
func _build_page(which: String) -> void:
	match which:
		"title":
			title_page.build_title()
		"pause":
			title_page.build_pause()
		"settings":
			settings_page.build()
		"controls":
			settings_page.build_controls()
		"padsetup":
			settings_page.build_padsetup()
		"library":
			library_page.build()
		"mark":
			mark_page.build()
		"climber":
			climber_page.build()
		_:
			call("_page_" + which)


## Right from the rail goes into the page (its starting point).
func _link_rail(target: Control) -> void:
	for b in rail.buttons:
		b.focus_neighbor_right = b.get_path_to(target) if target != null else b.get_path_to(b)


## Where the keys start on a page: the first button, or the page's own
## starting point.
func _first_focus(which: String, list: Array) -> int:
	var first := 0
	if true:
		if which == "climber":
			first = maxi(0, climber_page.tabs().map(func(t): return t[0]).find(climber_tab))
			if focus_part != "":
				# Back from a mark's page: on its card again.
				first = maxi(first, list.map(func(b): return b.get_meta("part", "")).find(focus_part))
		elif which == "mark":
			first = maxi(0, list.map(func(b): return b.get_meta("back", false)).find(true))
		elif which == "inventory" or which == "loadout" or which == "stash" or which == "pour":
			first = maxi(0, list.map(func(b): return b.get_meta("slot", "")).find(inv_sel))
		elif which == "settings" and settings_tab == "settings":
			first = maxi(0, list.map(func(b): return b is HSlider).find(true))  # (on the music slider)
		elif which == "train":
			first = train_page.first_focus(list)
		elif which == "station":
			first = station_page.first_focus(list)
		elif which == "create" or which == "appearance":
			first = maxi(0, list.find(look_page.first_focus))
		elif which == "intro":
			first = maxi(0, list.map(func(b): return b.has_meta("intro_next")).find(true))  # (Enter or A goes on)
		elif which == "court":
			first = maxi(0, list.map(func(b): return b.has_meta("court_next")).find(true))  # (Enter or A goes on: court.gd)
		elif which == "home":
			first = maxi(0, list.map(func(b): return b.has_meta("court_next")).find(true))  # (on the city chosen before, if any: start_pages.gd)
		elif which == "climbers":
			# (on the current climber's card)
			first = maxi(0, list.map(func(b): return b.get_meta("climber_slot", 0)).find(Slots.current()))
	return first


## Focus a control next frame, if the page it's on is still showing.
func _focus_later(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and not c.is_queued_for_deletion():
		c.grab_focus()


## Focus a rail item without showing its page (going back onto it).
func _focus_rail(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		_rail_grab = true
		b.grab_focus()
		_rail_grab = false


# --- navigation (nav.gd) ------------------------------------------------------

## One step of the arrows, the d-pad or the stick (each press, and each
## repeat while held). The menu moves the focus itself so every page plays
## by the same rules: a slider or an option row takes Left and Right; Left
## from a page lands on the rail's item for the page you're on (never
## another page); Up and Down stay in the page; on the train Left past the
## first thing in a car goes back to the rail, on that car; the title's
## list wraps round.
func _nav(action: String) -> void:
	var side: int = Nav.SIDES[action]
	var by := -1 if action == "ui_up" or action == "ui_left" else 1
	var across := side == SIDE_LEFT or side == SIDE_RIGHT
	var f: Control = get_viewport().gui_get_focus_owner()
	if f == null or not f.is_visible_in_tree() or not is_ancestor_of(f):
		if page == "train" and side == SIDE_RIGHT:
			train_page.enter()  # (nothing focused: Right goes into the car)
			return
		_nav_start()
		return
	if across:
		if f is HSlider and Nav.step_slider(f, by):
			return
		if f.has_method("change") and f.has_method("tap_at"):
			f.change(by)  # (an appearance row: its next choice)
			return
	var n: Control = f.find_valid_focus_neighbor(side)
	if n != null and (n == f or not n.is_visible_in_tree() or n.focus_mode == Control.FOCUS_NONE):
		n = null
	# Left out of a slot's card: back to its slot (not onto another slot).
	if side == SIDE_LEFT and details != null and is_instance_valid(details) and details.is_ancestor_of(f) and (n == null or not details.is_ancestor_of(n)):
		var sl := _slot_control(inv_sel)
		if sl != null:
			sl.grab_focus()
			return
	if page == "train" and not rail.buttons.has(f):
		# In a car: the focus stays in it; Left past its first thing goes back
		# to the rail, on the car you're in (the rail's own neighbours do the
		# rest: up and down along it, Right into the car).
		if n != null and not train_page._in_car(n):
			n = null
		if n == null and side == SIDE_LEFT:
			if main != null: main.sfx("ui_back")
			_focus_rail(rail.button(rail_item()))
			return
	elif rail.visible and page != "train":
		if not rail.buttons.has(f) and n != null and rail.buttons.has(n):
			if side == SIDE_LEFT:
				_focus_rail(rail.button(rail_item()))  # (the page you're on, never another)
				return
			n = _next_in_page(f, by) if not across else null
	if n == null and not across and page == "title":
		var list := focusables()
		if not list.is_empty():
			n = list[list.size() - 1] if by < 0 else list[0]
	if n != null and n != f:
		n.grab_focus()


## Keys or the controller with nothing focused (after a tap, say): start
## on the rail's item for this page, or the page's starting point.
func _nav_start() -> void:
	if rail.visible:
		rail.focus_current()
		return
	var list := focusables()
	if not list.is_empty():
		list[clampi(_first_focus(page, list), 0, list.size() - 1)].grab_focus()


## The controller setup page steps the focus for a controller it records from.
func nav_step(action: String) -> void:
	nav_keys = true
	_nav(action)


## The mouse moved over a button (or slider): it takes the focus, so there's
## one highlight and the keys go on from there. Not while a button is held
## (a drag), on a phone, or away from a text box being typed in.
func _hover(pos: Vector2) -> void:
	if main != null and main.touch_active:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return
	var list: Array = focusables()
	if rail.visible:
		list = rail.buttons + list
	var c := Nav.topmost_at(list, pos)
	var f: Control = get_viewport().gui_get_focus_owner()
	if c == null or c == f or _is_text_box(f):
		return
	_hovering = true
	c.grab_focus()
	_hovering = false


## Esc or B in a text box: out of the box, onto what follows it.
func _leave_field() -> void:
	var f: Control = get_viewport().gui_get_focus_owner()
	if page == "create" or page == "appearance":
		look_page._focus_rows()
		return
	if page == "create_name":
		StartPages.focus_after_name(self)
		return
	var n: Control = f.find_valid_focus_neighbor(SIDE_BOTTOM) if f != null else null
	if n == null or n is LineEdit or not n.is_visible_in_tree():
		var list := focusables()
		n = list[0] if not list.is_empty() else null
	if n != null:
		n.grab_focus()
	elif f != null:
		f.release_focus()


## The slot showing a key, in the inventory or the car you're in.
func _slot_control(key: String) -> Control:
	var root: Node = train_page.slot_root() if page == "train" else box
	for c in root.find_children("*", "BaseButton", true, false):
		if c.get_meta("slot", "") == key and c.is_visible_in_tree():
			return c
	return null


## Onto the first button of the card showing (a slot was pressed).
func _focus_card() -> void:
	if details == null or not is_instance_valid(details):
		return
	var first: Control = null
	for b in details.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.focus_mode == Control.FOCUS_NONE:
			continue
		if not b.disabled:
			b.grab_focus()
			return
		if first == null:
			first = b
	if first != null:
		first.grab_focus()


## What the right stick scrolls: the page, or on the train the car's card.
func _scroll_target() -> ScrollContainer:
	if page == "train":
		# What the focus is in (the store's list, a card, the car's pane), else the card, else the pane.
		var f: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		var p: Node = f.get_parent() if f != null and train_page._in_car(f) else null
		while p != null and p != train_view:
			if p is ScrollContainer and Scroller.can_scroll(p):
				return p
			p = p.get_parent()
		var sc = train_page.card_scrolls.get(train_car)
		if sc != null and is_instance_valid(sc) and Scroller.can_scroll(sc):
			return sc
		var pane = train_page.car_scrolls.get(train_car)
		if pane != null and is_instance_valid(pane) and Scroller.can_scroll(pane):
			return pane
		return sc if sc != null and is_instance_valid(sc) else null
	return scroll


## The page or list under a point that a finger drags (the deepest that can
## scroll), else the page.
func _drag_target(at: Vector2) -> ScrollContainer:
	var sc := Scroller.scroll_at(center, at)
	return sc if sc != null else scroll


## The wheel over a scroll (the deepest under the pointer that can move),
## Page Up / Page Down, Home / End, and LT / RT. True if it was used.
func _scroll_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var sc: ScrollContainer = null
		if rail.visible and rail.get_global_rect().has_point(event.position):
			sc = rail.pane if rail.pane != null and Scroller.can_scroll(rail.pane) else null
		elif page == "train":
			sc = train_page._scroll_at(event.position)
		else:
			sc = Scroller.scroll_at(center, event.position)
		if sc == null or not Scroller.can_scroll(sc):
			return false  # (on the train: the next car)
		var notches: float = event.factor if event.factor > 0.0 else 1.0
		scroller.wheel(sc, notches if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -notches)
		return true
	if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END]:
		var sc := _scroll_target()
		if sc == null or not Scroller.can_scroll(sc):
			return false
		match event.physical_keycode:
			KEY_PAGEUP:
				scroller.page(sc, -1.0)
			KEY_PAGEDOWN:
				scroller.page(sc, 1.0)
			KEY_HOME:
				scroller.edge(sc, false)
			KEY_END:
				scroller.edge(sc, true)
		return true
	if event is InputEventJoypadMotion and event.device == Controls.PAD_DEVICE and (event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT):
		var id: int = event.axis
		if not _trig_down.has(id) and event.axis_value >= Controls.TRIGGER_PRESS:
			_trig_down[id] = true
			var sc := _scroll_target()
			if sc != null and Scroller.can_scroll(sc):
				scroller.page(sc, 1.0 if id == JOY_AXIS_TRIGGER_RIGHT else -1.0)
		elif _trig_down.has(id) and event.axis_value <= Controls.TRIGGER_RELEASE:
			_trig_down.erase(id)
		return true
	return false


## What a page shows, to tell it built again as it was (its scroll kept)
## from another page or tab (from its top).
func _view_key(which: String) -> String:
	match which:
		"climber":
			return which + ":" + climber_tab
		"mark":
			return which + ":" + mark_part
		"library":
			return which + ":" + library_tab
		"settings":
			return which + ":" + settings_tab
		"inventory":
			return which + ":" + inv_view
		"train":
			return "%s:%s:%s:%s" % [which, train_store, train_bench, train_board]
		"station":
			return which + ":" + str(station_page.stop)
		"data":
			return "%s:%s:%s" % [which, data_page.tab, data_page.section]
		"talk", "intro", "create_name", "quiz", "title", "court":
			return which + ":%d" % Time.get_ticks_usec()  # (each step its own)
	return which


# --- asking first, and answering a choice ---------------------------------------

## Asks before something big (a pop-up, confirm_pop.gd): `text` says what
## will happen, `confirm` names the action (its button), `action` runs on
## Confirm. Cancel, Esc, B, a right-click or a tap outside does nothing.
## `danger`: it can't be undone (Confirm in red).
func ask(text: String, confirm: String, action: Callable, danger := false, title := "") -> void:
	pop.source_rect = pressed_rect()
	if not pop.is_inside_tree():
		add_child(pop)  # (last: over the page, the rail and the train)
	else:
		move_child(pop, get_child_count() - 1)
	text = Pronouns.fill(text)  # (a line that speaks of the climber: their pronouns)
	var then := func():
		_fb_rect = pop.source_rect  # (the flash lands on the button that asked)
		action.call()
		_fb_rect = Rect2()
	pop.open(text, confirm, then, danger, title)
	if main != null:
		main.sfx("ui_open", 1.15, -6.0, 0.0)


## True while the pop-up asks.
func asking() -> bool:
	return pop != null and pop.visible


## The pop-up closed: out of the tree (once its press is over), and on keys
## or a controller, back onto the button that opened it.
func pop_closed() -> void:
	(func():
		if not pop.visible and pop.is_inside_tree():
			remove_child(pop)).call_deferred()
	if main != null and main.touch_active:
		return
	var at: Rect2 = pop.source_rect
	if at.size.x <= 0.0:
		return
	(func():
		if pop.visible or not is_inside_tree():
			return
		var f := get_viewport().gui_get_focus_owner()
		if f != null and f.is_visible_in_tree() and not pop.is_ancestor_of(f):
			return
		for c in focusables():
			if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(at.get_center()):
				_quiet = true
				c.grab_focus()
				_quiet = false
				return).call_deferred()


## How each kind of choice answers (feedback): its sound (from the sound
## bank), pitch and volume, and the colour of its flash (a ui.gd colour).
static var FEEDBACK := {
	"buy": {"sound": "buy", "pitch": 1.0, "db": -2.0, "col": "gilt"},
	"sell": {"sound": "sell", "pitch": 1.0, "db": -2.0, "col": "gilt"},
	"choose": {"sound": "chime", "pitch": 1.1, "db": -4.0, "col": "good"},
	"make": {"sound": "craft", "pitch": 1.0, "db": -4.0, "col": "gilt"},
	"back": {"sound": "ui_back", "pitch": 1.0, "db": -4.0, "col": "dim"},
}
## The train's and the Loadout's answers (train_page.gd / loadout_page.gd
## _done) name a sound: the kind of feedback it is ("make" for the rest:
## the bench's work).
static var DONE_KINDS := {"buy": "buy", "sell": "sell", "ui_confirm": "choose", "armor_on": "choose", "clear": "choose", "ui_back": "back", "denied": "back", "chime": "choose"}
var feedback_log: Array = []  # the kinds answered (tests)


## Something was bought, sold, chosen, equipped or learned: its sound and a
## short flash on the button pressed. `sound` plays instead of the kind's own;
## `play` false: only the flash (the game already made its own sound).
func feedback(kind: String, sound := "", play := true) -> void:
	var fb: Dictionary = FEEDBACK.get(kind, FEEDBACK["choose"])
	var snd: String = sound if sound != "" else String(fb["sound"])
	if main != null and snd != "" and play:
		main.sfx(snd, float(fb["pitch"]) if sound == "" else 1.0, float(fb["db"]), 0.0)
	_fb_frame = Engine.get_process_frames()
	var col: Color = {"gilt": UI.GILT_HI, "good": UI.GOOD, "bad": UI.BAD, "dim": UI.DIM}.get(String(fb["col"]), UI.GILT_HI)
	var r: Rect2 = _fb_rect if _fb_rect.size.x > 0.0 else pressed_rect()
	if flash != null:
		flash.flash(r, col)
	feedback_log.append(kind)


## The button just pressed, on screen: the one a click or tap let go on
## (a moment ago), else the one the keys are on.
func pressed_rect() -> Rect2:
	if not nav_keys and Time.get_ticks_msec() - _press_ms < 600 and _press_rect.size.x > 0.0:
		return _press_rect
	var f: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f != null and is_ancestor_of(f) and f.is_visible_in_tree() and not pop.is_ancestor_of(f):
		return f.get_global_rect()
	return Rect2()


## A click or tap let go at `at` (on `b`, if known): feedback flashes it.
func _note_press(at: Vector2, b: Control = null) -> void:
	_press_ms = Time.get_ticks_msec()
	if b == null:
		for c in find_children("*", "BaseButton", true, false):
			var bb: Control = c
			if pop.is_ancestor_of(bb) or not bb.is_visible_in_tree() or not bb.get_global_rect().has_point(at):
				continue
			var sc := Nav.scroll_of(bb)
			if sc != null and not sc.get_global_rect().has_point(at):
				continue
			b = bb
	_press_rect = b.get_global_rect() if b != null else Rect2()


## The controller, keyboard or touch took over: the page's prompts change
## to match (rebuilt as it is, the focus kept).
##
## Not while the press that made the switch is still down: a button acts
## when it's let go, and Godot hands the release to the control that took
## the press, so rebuilding the page between the two would lose it (the
## first A, Enter or click after picking up another device did nothing).
## The page is rebuilt once nothing is held, after the press has done its
## work; if that press opened another page, that page was already written
## for the new input and nothing more is built.
func input_changed() -> void:
	if not _prompts_stale:
		_stale_since = Time.get_ticks_msec()
	_prompts_stale = true
	_refresh_prompts()


## The input the prompts follow now (see _prompts_for).
func _input_mode() -> Array:
	if main == null:
		return []
	return [main.touch_active, main.pad_active, main.pad_ps]


## Notes what goes down and comes up (input_changed waits for it all to
## be let go).
func _track(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.echo:
			return
		var code: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		_down_set("k%d" % code, event.pressed, ["key", code])
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return
		_down_set("m%d" % event.button_index, event.pressed, ["mouse", event.button_index])
	elif event is InputEventJoypadButton:
		_down_set("j%d:%d" % [event.device, event.button_index], event.pressed, ["joy", event.device, event.button_index])
	elif event is InputEventJoypadMotion:
		var id := "a%d:%d" % [event.device, event.axis]
		if absf(event.axis_value) >= 0.5:
			_down_set(id, true, ["axis", event.device, event.axis])
		elif absf(event.axis_value) < 0.35:
			_down_set(id, false, [])
	elif event is InputEventScreenTouch:
		_down_set("t%d" % event.index, event.pressed, ["touch", event.position])


func _down_set(id: String, on: bool, what: Array) -> void:
	if on:
		_down[id] = what
	else:
		_down.erase(id)


## Something seen going down is still held. (Godot is asked too, so one
## whose release never came, the window losing focus, doesn't count.)
func _input_held() -> bool:
	for id in _down.keys():
		var w: Array = _down[id]
		var still := true
		match w[0]:
			"key":
				still = Input.is_physical_key_pressed(w[1]) or Input.is_key_pressed(w[1])
			"mouse":
				still = Input.is_mouse_button_pressed(w[1])
			"joy":
				still = Input.is_joy_button_pressed(w[1], w[2])
			"axis":
				still = absf(Input.get_joy_axis(w[1], w[2])) >= 0.35
		if still:
			return true
		_down.erase(id)
	return false


## Rebuilds the page for the new prompts, if they changed and nothing is
## held (input_changed); called again each frame until it's done.
func _refresh_prompts() -> void:
	if not _prompts_stale:
		return
	if page == "" or page == "padsetup" or page == "walk" or not is_inside_tree() or _input_mode() == _prompts_for:
		_prompts_stale = false  # (closed, or the page is already written for it)
		return
	if _typing():
		return  # (a name being typed: once out of the box)
	if _input_held() and Time.get_ticks_msec() - _stale_since < PROMPTS_WAIT_MS:
		return
	_prompts_stale = false
	# What has the focus (on the page or the rail), to put it back after.
	var f: Control = get_viewport().gui_get_focus_owner()
	var was: Dictionary = Nav.describe(f, focusables() + rail.buttons) if f != null and is_ancestor_of(f) else {}
	var on_rail: bool = f != null and rail.buttons.has(f)
	_quiet = true
	open(page, opened_direct)
	_quiet = false
	if was.is_empty() or (main != null and main.touch_active):
		return
	var to: Control = Nav.find(rail.buttons, was) if on_rail else Nav.find(focusables(), was)
	if to != null:
		_refocus.call_deferred(to, on_rail)  # (after the focus open() puts back)


func _refocus(c: Control, on_rail: bool) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree() or c.is_queued_for_deletion() or not c.is_visible_in_tree():
		return
	if c == get_viewport().gui_get_focus_owner():
		return
	_quiet = true  # (no sound: the focus only goes back where it was)
	if on_rail:
		_focus_rail(c)
	else:
		c.grab_focus()
	_quiet = false


func close() -> void:
	if page == "":
		return
	if _on_train():
		# Between climbs, closing a page returns to the train (or the station
		# you're at); only departing for a tower (main.gd depart) leaves it.
		if at_station():
			if page != "station":
				open("station")
		elif page != "train":
			open("train")
		return
	if main != null: main.sfx("ui_close")
	if pop.visible:
		pop.close()
	page = ""
	_built_view = ""
	opened_direct = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	# A short fade out; nothing on it answers while it fades.
	get_viewport().gui_release_focus()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fade != null:
		fade.kill()
	fade = create_tween()
	fade.tween_property(self, "modulate:a", 0.0, UI.FADE_OUT)
	fade.parallel().tween_property(panel, "scale", Vector2(0.98, 0.98), UI.FADE_OUT)
	fade.tween_callback(func():
		if page == "":
			hide())


## The page's buttons and sliders, top to bottom (on the train: the car you're in).
func focusables() -> Array:
	if page == "train":
		return train_page.focusables()
	var list: Array = []
	_collect_focus(box, list)
	_collect_focus(foot, list)
	return list


func _collect_focus(n: Node, list: Array) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is BaseButton or c is HSlider:
			if not c.has_meta("close"):  # (a page's Close: Esc does the same, so the keys skip it)
				list.append(c)
		else:
			_collect_focus(c, list)


# --- pages -------------------------------------------------------------------


## A button's name with its key or controller button after it (none on a phone).
func _with_key(text: String, key: String, pad: String) -> String:
	if main == null or main.touch_active:
		return text
	if main.pad_active:
		return "%s   %s" % [text, Controls.pad_text(pad, main.pad_ps)]
	return "%s   %s" % [text, key]


## On a computer the game can be quit; in a browser or on a phone, Exit goes
## back to the title instead.
static func can_quit() -> bool:
	return not (OS.has_feature("web") or OS.has_feature("mobile"))


## A button that undoes something big: dark red, a red edge.
func _danger(b: Button) -> void:
	for state in ["normal", "hover", "pressed"]:
		var st := UI.box(Color(0.32, 0.06, 0.06, 0.9) if state == "normal" else Color(0.45, 0.09, 0.08, 0.95), Color(0.85, 0.35, 0.28, 0.75 if state == "normal" else 1.0), 6)
		_button_margins(st)
		b.add_theme_stylebox_override(state, st)
	b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.8))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.9))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.95, 0.9))


# --- controller setup (pad_setup.gd) ---


## Dev tools -> Paint rooms: the room painter (painter.gd), a page of its
## own that fills the screen and reads its own input. Made the first time.
var painter


func _page_painter() -> void:
	if painter == null:
		painter = load("res://scripts/dev/painter.gd").new()
		painter.menu = self
		add_child(painter)  # (last: over everything, and the first to see input)
	center.visible = false
	shade.visible = false
	painter.enter()


## Dev tools -> Edit game data (data_page.gd).
func _page_data() -> void:
	data_page.build()


# --- the climber screen ---------------------------------------------------------------


# --- the Entity: the Archive, the record, settings -----------------------------------

## The Entity's face and a line (entity.gd LINES) at the top of a page. The
## line stays the same while you're on this floor of this climb.
func _entity_says(key: String, heading := "") -> void:
	var seed: int = 0 if main == null else main.floor_num + main.profile.climbs * 7
	# (Just after a choice here, it answers that instead.)
	var answer := entity_toast()
	var said := Entity.says(answer if answer != "" else Entity.line(key, seed), 34.0 if compact() else 44.0, heading)
	said.set_meta("entity", key)
	box.add_child(said)
	_gap(0 if compact() else 2)


## The toast for the Entity to say on this page: a new one, or the last one
## it said here and hasn't been sent away ("" for none).
func entity_toast() -> String:
	var here := "%s|%s|%s" % [page, train_car, climber_tab]
	if toast != "":
		said_toast = toast
		_said_toast_on = here
	elif _said_toast_on != here:
		said_toast = ""
	return said_toast


# --- a mark's page --------------------------------------------------------------------


## A wrapped line of text with [color] tags.
func _rich(bb: String, size: int, col: Color, parent: Node = null) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = 200.0
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_color_override("default_color", col)
	r.text = bb
	(parent if parent != null else box).add_child(r)
	return r


# --- the inventory --------------------------------------------------------------------

## What you carry this climb as a grid of slots (gear, items, heirlooms and a
## camp's rune), with the focused slot's details on the right.
func _page_inventory() -> void:
	var p = main.player
	_header("Inventory", "Gear and items last one climb; heirlooms stay with you.", "Climber")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4 if compact() else 6)
	row.add_child(left)
	var keys: Array = []
	var cell := 52.0 if compact() else 58.0  # slot sizes (smaller on a phone)
	var heirs := inv_view == "heirlooms"
	var packed := inv_view == "pack" and p != null

	# The paper doll: what you wear (or your heirlooms), laid out like a body;
	# or your pack's spare pieces.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	left.add_child(head)
	var pack_name := "Pack" + (" %d" % p.pack.size() if p != null and not p.pack.is_empty() else "")
	for v in [["worn", "Worn"], ["pack", pack_name], ["heirlooms", "Heirlooms"]]:
		var t := _button(v[1], _inv_view.bind(v[0]), head)
		t.custom_minimum_size = Vector2(80.0 if v[0] != "pack" else 70.0, 28.0 if compact() else 30.0)
		t.add_theme_font_size_override("font_size", 15)
		t.set_meta("view", v[0])
		_tab_look(t, v[0] == inv_view)
	var doll := HBoxContainer.new()
	doll.add_theme_constant_override("separation", 14)
	left.add_child(doll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	doll.add_child(grid)
	var caption := not compact()
	if packed:
		# The pack: spare pieces (they come down to the train if you get out
		# alive), shown as the pack is everywhere (storage_view.gd), 3 across
		# like the doll it stands in for.
		grid.visible = false
		var pcol := VBoxContainer.new()
		pcol.add_theme_constant_override("separation", 4)
		doll.add_child(pcol)
		keys.append_array(StorageView.build(loadout_page, pcol, "pack", {"list": p.pack, "room": p.pack_size(), "columns": 3,
			"versus": _pack_versus.bind(p)})["keys"])
	else:
		for r in Gear.DOLL:
			if "charm" in r:
				continue  # (the charm goes beside the doll here, under the off-hand: room on a phone)
			for slot in r:
				if slot == "":
					loadout_page.gap(grid, cell)
					continue
				var s := _heir_cell(grid, slot, cell, caption) if heirs else _worn_cell(grid, p, slot, cell, caption)
				keys.append(s.get_meta("slot"))
	# Beside the doll: fists (weapon slot 1), the off-hand (offhand.gd),
	# the charm, gear at your feet and a camp's rune.
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	doll.add_child(side)
	if not heirs and not packed:
		var fs := _slot(side, "gear:fists", cell, "Fists" if caption else "")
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
	if not heirs and not main.gear_here.is_empty():
		# Gear at your feet: set against what you wear in its slot.
		var fl := _slot(side, "floor", cell, "At your feet" if caption else "")
		fl.kind = "floor"
		fl.id = main.gear_here["id"]
		fl.rec = main.gear_here.get("rec", null)
		fl.tint = Gear.color(fl.id)
		keys.append("floor")
	var rune: String = p.camp_rune if p != null else ""
	if not heirs and not packed and rune != "":
		var rs := _slot(side, "rune", cell, Items.CAMP_RUNES[rune]["name"].replace("Rune of ", "") if caption else "")
		rs.kind = "rune"
		rs.id = rune
		rs.tint = Items.CAMP_RUNES[rune]["color"]
		keys.append("rune")

	# The belt: a cell for each kind it holds (4, or 5 with a Belt Pouch or
	# Climber's Pack), the items you carry first.
	var have: Array = p.carried() if p != null else []
	var kinds: int = p.belt_kinds() if p != null else Items.BELT_KINDS
	_section("Belt  ·  %d of %d kinds" % [have.size(), kinds], left)
	var item_row := _slot_row(left)
	var sel: String = p.selected_item() if p != null else ""
	for i in maxi(kinds, have.size()):
		if i < have.size():
			var id: String = have[i]
			var s := _slot(item_row, "item:" + id, cell, Items.item_name(id, true) if caption else "")
			s.kind = "item"
			s.id = id
			s.count = p.item_count(id)
			s.on = id == sel
			keys.append(s.get_meta("slot"))
		else:
			var e := _slot(item_row, "belt:%d" % i, cell, "Empty" if caption else "")
			e.kind = "belt"
			e.empty = true
			keys.append(e.get_meta("slot"))

	# Essence crystals: kept between climbs (the profile), consumed to bank.
	# (On the right, over the details, so the screen fits a phone.)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_section("Essence crystals", right)
	var crystal_row := _slot_row(right)
	crystal_row.add_theme_constant_override("separation", 4)
	for kind in Essence.KINDS:
		var n: int = main.profile.crystal_count(kind)
		var s := _slot(crystal_row, "crystal:" + kind, (36.0 if compact() else 40.0), "" if compact() else Essence.display(kind))
		s.kind = "crystal"
		s.id = kind
		s.count = int(main.profile.crystal_total(kind))  # (one crystal of each kind: how much it holds)
		s.empty = n <= 0
		s.tint = Essence.color(kind)
		keys.append(s.get_meta("slot"))

	# The details of the focused slot.
	var dpanel := PanelContainer.new()
	dpanel.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.025), UI.SLOT_EDGE, 8, 1, 12.0 if compact() else 14.0))
	dpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dpanel.custom_minimum_size.x = 260.0
	row.add_child(right)
	right.add_child(dpanel)
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation", 4 if compact() else 6)
	dpanel.add_child(details)
	if not (inv_sel in keys):
		inv_sel = "heir:melee" if heirs else ("pack:0" if packed else "gear:" + _hand_slot(p))
	_show_details(inv_sel)
	_footer()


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
	var s := _slot(parent, "gear:" + slot, side, cap)
	s.kind = "gear"
	s.id = Gear.base_id(g)
	s.rec = g if has else null
	s.slot_name = name
	s.on = has and s.id == p.weapon
	s.empty = not has and slot != "armor"
	s.tint = Gear.color(g) if has else FAINT
	s.corner = {"melee": "2", "ranged": "3"}.get(slot, "")
	s.wear = Gear.condition(g) if Gear.wears(g) else -1.0
	s.kept = has and _is_heirloom(g)
	return s


## A cell of the doll showing your heirloom for a slot (Rings: one of two).
func _heir_cell(parent: Node, slot: String, side: float, caption: bool) -> Slot:
	var hs := Gear.heirloom_slot_for_carry(slot)
	var idx := 1 if slot == "ring2" else 0
	var pieces: Array = Gear.heirloom_pieces(main.profile.heirlooms, hs)
	var g = pieces[idx] if idx < pieces.size() else null
	var key := "heir:" + hs + (":%d" % idx if hs == "rings" else "")
	var name: String = Gear.SLOT_NAMES.get(slot, slot)
	var s := _slot(parent, key, side, (Gear.short(g) if g != null else name) if caption else "")
	s.kind = "heir"
	s.id = Gear.base_id(g) if g != null else ""
	s.rec = g
	s.slot_id = hs
	s.slot_name = name
	s.locked = Gear.heirloom_planned(hs)
	s.empty = g == null
	s.tint = Gear.color(g) if g != null else FAINT
	return s


## Is this worn piece one of your heirlooms (the same piece, any wear)?
func _is_heirloom(g) -> bool:
	for k in Gear.heirloom_pieces(main.profile.heirlooms, Gear.heirloom_slot(g)):
		if Gear.same(k, g):
			return true
	return false


func _inv_view(view: String) -> void:
	inv_view = view
	inv_sel = ""
	open("inventory", opened_direct)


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


## One slot: a square button with its icon drawn in code, and its name below.
func _slot(parent: Node, key: String, side: float, caption: String) -> Slot:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 2)
	parent.add_child(cell)
	var s := Slot.new()
	s.custom_minimum_size = Vector2(side, side)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.set_meta("slot", key)
	s.focus_entered.connect(_show_details.bind(key))  # (the mouse moves the focus too: nav.gd)
	s.pressed.connect(_slot_pressed.bind(key))
	cell.add_child(s)
	if caption == "":
		return s
	var l := Label.new()
	l.text = caption
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.keep_text(l)  # (its words whole: smaller, then wrapped, never cut)
	l.custom_minimum_size.x = side + 10.0
	UI.style_label(l, "display", 14, DIM)  # (what's in it, by name: a label)
	cell.add_child(l)
	return s


## A press on a slot (Enter, A, a click or a tap) shows its card, and with
## the keys or the controller puts the focus on the card's first button (B
## comes back to the slot); on an item, a second press uses it.
func _slot_pressed(key: String) -> void:
	if key == inv_sel and key == inv_armed and key.begins_with("item:"):
		inv_armed = ""  # (the next press shows it again first)
		_use_item(key.substr(5))
		return
	if key == inv_sel and key == inv_armed and (page == "loadout" or page == "stash" or page == "train"):
		inv_armed = ""
		if (stash_page if page == "stash" else loadout_page).quick(key):
			return  # (a second press on a pack or stash piece moves it across: the same wherever they show)
	_show_details(key)
	inv_armed = key
	if page == "train":
		train_page.reveal_card.call_deferred()  # (a car that wraps on a small screen)
	if nav_keys and not (main != null and main.touch_active):
		_focus_card()


## Where each carried slot is, in words.
const WHERE := {
	"fists": "Slot 1: always with you", "melee": "Slot 2: your melee weapon", "ranged": "Slot 3: your ranged weapon",
	"armor": "Chest", "ring1": "Ring (left hand)", "ring2": "Ring (right hand)", "offhand": "Off-hand: a second weapon, a shield or a wand",
}


func _show_details(key: String) -> void:
	if details == null or not is_instance_valid(details):
		return
	var changed := key != inv_sel or details.get_child_count() == 0
	if key != inv_sel:
		inv_armed = ""
	inv_sel = key
	for s in (train_page.slot_root() if page == "train" else box).find_children("*", "Button", true, false):
		if s is Slot:
			s.picked = s.get_meta("slot", "") == key
			s.queue_redraw()
	if not changed:
		return
	for c in details.get_children():
		details.remove_child(c)
		c.queue_free()
	var p = main.player
	var kind := key.get_slice(":", 0)
	var arg := key.get_slice(":", 1)
	if page == "train" and kind != "heir":
		train_page.details(key)
		return
	if page == "loadout" or page == "stash":
		(loadout_page if page == "loadout" else stash_page).details(key)
		return
	if page == "pour":
		pour_page.details(key)
		return
	match kind:
		"gear":
			var g = "fists" if arg == "fists" else p.gear.get(arg, {})
			var has: bool = arg == "fists" or Gear.is_gear(g)
			var none := "No armor" if arg == "armor" else "Empty"
			_detail_head("gear" if has or arg == "armor" else "empty", g if has else "", Gear.display(g) if has else none, Gear.color(g) if has else DIM)
			var weaponish: bool = arg in ["fists", "melee", "ranged"]
			if weaponish:
				var where: String = WHERE[arg]
				if has and Gear.base_id(g) == p.weapon:
					where += "  ·  in hand"
				_detail_text(where, DIM)
			elif not has:
				_detail_text(WHERE.get(arg, Gear.SLOT_NAMES.get(arg, arg)), DIM)
			if not has:
				if arg == "offhand":
					_detail_text(Offhand.TEXT["empty"], DIM)
					return
				if arg != "armor":
					_detail_text("Nothing here yet. Slain monsters, caches, camps and vaults may give you a piece for it.", DIM)
					return
			elif arg != "fists":
				_detail_lines(g, "" if weaponish else WHERE.get(arg, Gear.SLOT_NAMES.get(arg, arg)))
			if has and Charms.is_charm(g):
				Charms.on_worn(main, g)  # (a utility charm, the first time: the Entity explains it, charms.gd USES)
			if has and not _on_train():
				for al in Charms.assay_item(main, g):
					_detail_text(al, Color(1.0, 0.86, 0.6))  # (the Assayer's Scales: its pool's essence, exactly)
			if has and ItemPool.has_pool(g) and not _on_train():
				main.tip("item_pool")  # (an essence item's own pool, the first time: the Entity explains it)
			var other = _compare_with(p, arg, g)
			_detail_stats(g if has else "", other)
			if arg in ["armor", "helm", "legs"] and p.protection() > 0.0:
				_detail_text("All you wear takes %d%% off a blow (at most %d%%)." % [int(round(p.protection() * 100.0)), int(round(Gear.PROTECTION_CAP * 100.0))], DIM)
			if arg != "fists" and Gear.is_gear(other):
				var pl := Gear.plays_like(g, other)
				if pl != "":
					_detail_text(pl.replace("Compared with yours", "Against %s" % Gear.display(other).to_lower()), DIM)
		"belt":
			_detail_head("empty", "", "Empty belt slot", DIM)
			_detail_text("Your belt holds %d kinds of item, up to %d of each (the recall scroll is one). A Belt Pouch, a Climber's Pack or a Belt Hook charm holds one more kind; a Climber's Pack one more of each." % [p.belt_kinds(), p.max_stack("draught")], DIM)
			_detail_text("Hold %s to open the belt wheel: the world slows; point at an item and let go to make it your current item (choosing never uses it). A tap uses the current item." % _item_key(), DIM)
		"item":
			var n: int = p.item_count(arg)
			var data: Dictionary = Items.ITEMS[arg]
			_detail_head("item", arg, data["name"], Items.color(arg))
			_detail_text(String(data["desc"]).left(1).to_upper() + String(data["desc"]).substr(1) + ".", TEXT)
			if arg == "vessel":  # (what it holds, and that it comes home whole)
				_detail_text(Vessel.TEXT["desc_state"] % Vessel.state_text(Vessel.carried(p)), Vessel.color(Vessel.carried(p)).lightened(0.3))
				_detail_text(Vessel.catch_line(main.profile), DIM)
				_detail_text(Vessel.TEXT["hud_home"], DIM)
			_detail_text("Carrying %d of %d%s" % [n, p.max_stack(arg), "  ·  your current item" if arg == p.selected_item() and n > 0 else ""], DIM)
			if data.has("kind"):
				_detail_text("%s essence  ·  unused at the end of a survived climb, it breaks into a crystal" % Essence.display(data["kind"]), Color(Essence.color(data["kind"]), 0.9))
			if arg == "vessel":
				return  # (nothing to use up: it fills by itself)
			var use := _button("Read it" if arg == "scroll" else "Use", _use_item.bind(arg), details)
			use.disabled = n <= 0 or p.dead
			if n > 0 and arg != p.selected_item():
				_button("Make it your current item", _pick_item.bind(arg), details)
		"heir":
			var pieces: Array = Gear.heirloom_pieces(main.profile.heirlooms, arg)
			var idx := int(key.get_slice(":", 2)) if key.get_slice_count(":") > 2 else 0
			var g = pieces[idx] if idx < pieces.size() else null
			var title := Gear.heirloom_slot_name(arg) + " heirloom"
			if Gear.heirloom_planned(arg):
				_detail_head("lock", null, title, DIM)
				_detail_text("Kept for later.", DIM)
			elif g == null:
				_detail_head("heir", null, title, DIM)
				_detail_text("Empty. Survive a climb and you may keep the piece you wear here." if arg != "rings" else "Empty. Survive a climb and you may keep the rings you wear: both together.", DIM)
			else:
				_detail_head("gear", g, Gear.display(g), Gear.color(g))
				_detail_text("%s heirloom: every climb begins with it%s." % [Gear.heirloom_slot_name(arg), " (both rings are kept together)" if arg == "rings" else ""], DIM)
				_detail_lines(g)
				_detail_stats(g, null)
		"floor":
			if main.gear_here.is_empty():
				return
			var fg = main.gear_here.get("rec", main.gear_here["id"])
			var gslot := Gear.slot_of(fg)
			var into: String = p.slot_for(fg)
			var held = p.gear.get(into, {})
			var has_held: bool = Gear.is_gear(held)
			_detail_head("gear", fg, Gear.display(fg), Gear.color(fg))
			_detail_text("On the floor at your feet, for your %s slot." % Gear.SLOT_NAMES.get(gslot, gslot).to_lower(), DIM)
			_detail_lines(fg)
			_detail_stats(fg, held if has_held else ("" if gslot == "armor" else null))
			if has_held:
				var pl := Gear.plays_like(fg, held)
				if pl != "":
					_detail_text(pl, DIM)
			var rings: Array = Gear.carry_slots(gslot)
			if rings.size() > 1 and rings.all(func(s): return p.gear_id(s) != ""):
				# Two rings on: choose which one to take off.
				for s in rings:
					var b := _button("Swap for your %s" % Gear.display(p.gear[s]), _take_floor.bind(s), details)
					b.disabled = p.dead
			else:
				var old_goes := ("  (your %s goes in your pack)" if p.pack_room() else "  (drops your %s)") % Gear.display(held) if has_held else ""
				var take := _button("Take it" + old_goes, _take_floor.bind(""), details)
				take.disabled = p.dead
			var into_pack := _button("Into your pack" + ("" if p.pack_room() else "  (it's full)"), _pack_floor, details)
			into_pack.disabled = p.dead or not p.pack_room()
		"pack":
			var i := int(arg)
			if i >= p.pack.size():
				_detail_head("empty", "", "Empty pack space", DIM)
				_detail_text("Your pack holds %d spare pieces: your bag (the backpack slot) sets how many, 2 with none, and a big bag nearly full slows you. Swap gear and your old piece goes in here while there's room. Survive the climb, or read a recall scroll, and your pack and what you wear come down to the train with you; fall, and they're lost." % p.pack_size(), DIM)
				return
			var pg = p.pack[i]
			var pslot := Gear.slot_of(pg)
			var pinto: String = p.slot_for(pg)
			var pheld = p.gear.get(pinto, {})
			var pworn: bool = Gear.is_gear(pheld)
			_detail_head("gear", pg, Gear.display(pg), Gear.color(pg))
			_detail_text("In your pack, for your %s slot. It comes down to the train with you if you survive." % Gear.SLOT_NAMES.get(pslot, pslot).to_lower(), DIM)
			var prings: Array = Gear.carry_slots(pslot)
			if prings.size() > 1 and prings.all(func(sl): return p.gear_id(sl) != ""):
				for sl in prings:
					var sb := _button("Wear it for your %s" % Gear.display(p.gear[sl]), _wear_pack.bind(i, sl), details)
					sb.disabled = p.dead
			else:
				var wb := _button("Wear it" + ("  (your %s goes in your pack)" % Gear.display(pheld) if pworn else ""), _wear_pack.bind(i, ""), details)
				wb.disabled = p.dead
			var db := _button("Drop it here", _drop_pack.bind(i), details)
			db.disabled = p.dead
			_detail_lines(pg)
			_detail_stats(pg, pheld if pworn else ("" if pslot == "armor" else null))
			if pworn:
				var ppl := Gear.plays_like(pg, pheld)
				if ppl != "":
					_detail_text(ppl, DIM)
		"crystal":
			var n: int = main.profile.crystal_count(arg)
			var col: Color = Essence.color(arg)
			_detail_head("crystal", arg, Items.CRYSTAL["name"] % Essence.display(arg), col)
			var held := int(main.profile.crystal_total(arg))
			if n <= 0:
				_detail_text(Items.CRYSTAL["none"], DIM)
			else:
				_detail_text(MarkPage.sentence(Items.CRYSTAL["desc"] % [held, Essence.display(arg).to_lower()]), TEXT)
				_detail_text(Items.CRYSTAL["held"] % held, DIM)
			var step := int(Items.CRYSTAL["step"])
			var eat := _button(Items.CRYSTAL["consume"] % (step if n <= 0 else mini(step, held)), _consume_crystal.bind(arg), details)
			eat.disabled = n <= 0
		"rune":
			var r: Dictionary = Items.CAMP_RUNES.get(p.camp_rune, {})
			_detail_head("rune", p.camp_rune, r.get("name", "Rune"), r.get("color", GOLD))
			_detail_text(String(r.get("desc", "")).left(1).to_upper() + String(r.get("desc", "")).substr(1) + ".", TEXT)
			_detail_text("Inscribed at a camp; it lasts the rest of this climb.", DIM)
	if toast != "":
		_detail_text(toast, GOLD)


## What to set a worn piece against: gear lying at your feet for the same
## slot, else the basic sword or bow (basic_gift.gd; null for nothing).
func _compare_with(p, slot: String, g):
	if not main.gear_here.is_empty() and p.slot_for(main.gear_here["id"]) == slot and Gear.slot_of(main.gear_here["id"]) != "fists":
		return main.gear_here.get("rec", main.gear_here["id"])
	var start := {"melee": Weapons.START_MELEE, "ranged": Weapons.START_RANGED, "armor": ""}
	if start.has(slot) and start[slot] != Gear.base_id(g):
		return Gear.make(start[slot]) if start[slot] != "" else ""
	return null


func _detail_head(kind: String, id, title: String, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	details.add_child(row)
	var icon := Slot.SlotIcon.new()
	icon.kind = kind
	icon.id = Gear.base_id(id) if kind == "gear" else (String(id) if id != null else "")
	icon.rec = id if kind == "gear" else null
	icon.tint = col
	icon.custom_minimum_size = Vector2(44, 44) if compact() else Vector2(48, 48)
	row.add_child(icon)
	var l := Label.new()
	l.text = title
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.style_label(l, "display", 23 if compact() else 25, col.lightened(0.15))
	row.add_child(l)


func _detail_text(text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 220.0
	l.add_theme_font_size_override("font_size", 14 if compact() else 15)
	l.add_theme_color_override("font_color", col)
	details.add_child(l)


## A piece's plain lines: what it does, then its rarity, slot and condition
## (and a warning when it's badly worn).
func _detail_lines(g, slot_label := "") -> void:
	var lines: Array = Gear.describe(g)
	if slot_label != "" and lines.size() > 1:
		lines[1] = slot_label + "  ·  " + String(lines[1])
	for i in lines.size():
		var col := TEXT if i == 0 else (UI.BAD if i >= 2 else DIM)
		if i == 1 and not Gear.wears(Gear.rec(g)):
			col = Color(Gear.RARITIES[Gear.rarity(g)]["color"], 0.9)
		_detail_text(lines[i], col)
		if i == 0:
			# Its traits, each in its essence's colour.
			for t in Gear.trait_lines(g):
				_detail_text(t[0], Color(t[1], 0.95))


## A piece's numbers; against `other` (null for nothing to set it against),
## with arrows: up and green where it's better, down and red where worse.
func _detail_stats(g, other) -> void:
	var against: bool = other != null
	var rows: Array = Gear.compare(g, other, 6) if against else []
	if not against:
		for st in Gear.stats(g):
			rows.append([st[0], st[1], "", 0, st[4] if st.size() > 4 else ""])
	if rows.is_empty():
		return
	# Numbers your gear has pushed to their caps say so.
	var capped: Array = Gear.capped_keys(main.player.gear) if main.player != null else []
	for r in rows:
		if r.size() > 4 and String(r[4]) in capped:
			r[0] = Gear.TEXT["capped"] % r[0]
	var grid := GridContainer.new()
	grid.columns = 3 if against else 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 1 if compact() else 2)
	details.add_child(grid)
	if against:
		grid.add_child(_label("", 0.0, DIM))
		grid.add_child(_small_label("this", DIM))
		var oname := "no armor" if Gear.base_id(other) == "" and Gear.slot_of(g) == "armor" else Gear.display(other).to_lower()
		grid.add_child(_small_label(oname, DIM))
	for r in rows:
		grid.add_child(_small_label(r[0], TEXT))
		var sign: int = r[3]
		var col := UI.GOOD if sign > 0 else (UI.BAD if sign < 0 else TEXT)
		var cellbox := HBoxContainer.new()
		cellbox.add_theme_constant_override("separation", 3)
		cellbox.add_child(_small_label(r[1], col))
		if sign != 0:
			var ar := Slot.CompareArrow.new()
			ar.up = sign > 0
			ar.tint = col
			ar.custom_minimum_size = Vector2(9, 9)
			ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cellbox.add_child(ar)
		grid.add_child(cellbox)
		if against:
			grid.add_child(_small_label(r[2], DIM))


func _small_label(text: String, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", col)
	return l


## The item button for the device in use, in words.
func _item_key() -> String:
	if main.touch_active:
		return "the Item button"
	if main.pad_active:
		return "%s or the d-pad down" % Controls.pad_name("x", main.pad_ps)
	return "G"


func _use_item(id: String, sure := false) -> void:
	var p = main.player
	if p == null or p.item_count(id) <= 0:
		return
	if id == "scroll" and not main.first_climb:
		if not sure:
			# Reading the recall scroll ends the climb: it asks first (the pop-up).
			ask(Items.RECALL["ask_menu"], Items.RECALL["read"], _use_item.bind(id, true), true, Items.RECALL["ask_title"])
			return
		main.recall_ask_t = float(Items.RECALL["confirm"])  # (asked already: this use reads it)
	var before: String = p.item_sel
	p.item_sel = id
	var used_name := Items.item_name(id)
	if p.use_item():
		toast = "Used: %s" % used_name
	else:
		toast = "It would do nothing now."
		if id == "vessel":
			toast = Vessel.TEXT["desc_state"] % Vessel.state_text(Vessel.carried(p))  # (it only says what it holds)
		if id == "scroll" and main.first_climb:
			toast = Items.RECALL["first_climb"]
		p.item_sel = before
	toast_t = 2.0
	if not main.victory.is_empty():
		return  # (the scroll was read: the climb is over and the menu closed)
	open("inventory", opened_direct)


func _consume_crystal(kind: String) -> void:
	var lines: Array = main.consume_crystal(kind)
	toast = " ".join(lines) if not lines.is_empty() else ""
	toast_t = 3.0
	open("inventory", opened_direct)


func _take_floor(into := "") -> void:
	if main.take_gear_here(into):
		inv_sel = "gear:" + _hand_slot(main.player)
		feedback("choose", "", false)  # (a flash: the game made its own sound)
	open("inventory", opened_direct)


func _pack_floor() -> void:
	if main.pack_gear_here():
		feedback("choose", "", false)
		inv_view = "pack"
		inv_sel = "pack:%d" % (main.player.pack.size() - 1)
	open("inventory", opened_direct)


func _wear_pack(i: int, into: String) -> void:
	if main.wear_from_pack(i, into):
		inv_sel = "pack:%d" % i
		feedback("choose", "", false)
	open("inventory", opened_direct)


func _drop_pack(i: int) -> void:
	main.drop_from_pack(i)
	open("inventory", opened_direct)


func _pick_item(id: String) -> void:
	main.player.item_sel = id
	open("inventory", opened_direct)


## Your car's Loadout and stash (loadout_page.gd, stash_page.gd).
func _page_loadout() -> void:
	loadout_page.build()


func _page_stash() -> void:
	stash_page.build()


## Crystals and tinctures (pour_page.gd): opened from the book, the Loadout,
## the Workshop, the Inventory or a tincture used from the belt (`id`: that
## tincture's card first). Back returns where it was opened from.
func open_pour(id := "") -> void:
	pour_page.from = page if page in ["climber", "loadout", "train", "inventory"] else "play"
	pour_page.said = ""
	inv_sel = "tincture:" + id if id != "" else ""
	toast = ""
	open("pour", page == "" or opened_direct)


func _page_pour() -> void:
	pour_page.build()


# --- the train ---------------------------------------------------------------------

## Between climbs: the train's cars (train_page.gd builds them, in train_view.gd's rooms).
func _page_train() -> void:
	train_page.build()


func _page_station() -> void:
	station_page.build()


# --- talking with the Entity (entity_talk.gd) ---------------------------------------

## Opens a talk with the Entity: from the train (its sphere, L or the right
## stick) or a climb (its panel's Talk). Leaving goes back where it began.
func open_talk(at := "") -> void:
	if page == "talk" or page == "title" or (main != null and main.profile == null):
		return
	talk_from = page
	talk.begin(main)
	if at != "" and talk.DIALOGUE.has(at):
		talk.node = at  # (straight to one question: a button that asks the Entity, e.g. the Sworn's)
		talk.say(main)
	if main != null:
		main.sfx("tip_chime", 1.1, -3.0, 0.03)
	open("talk", page == "")


## Goodbye, Esc or B: back to the page the talk began on (or the climb).
func leave_talk() -> void:
	var back := talk_from
	talk_from = ""
	if main != null:
		main.sfx("ui_back")
	if back == "" or back == "talk":
		close()
		return
	_returning = true
	open(back)
	_returning = false


## The talk: the Entity's line, then the choices (3 to 5 at a time) as
## buttons; Goodbye (or Esc, B) leaves.
func _page_talk() -> void:
	var small := compact()
	var said := Entity.says(talk.line, 38.0 if small else 52.0, "", false)
	said.set_meta("talk_line", talk.line)
	box.add_child(said)
	_gap(2 if small else 6)
	var list: Array = talk.choices(main)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4 if small else 6)
	col.set_meta("arrange", "talk_choices")
	box.add_child(col)
	for i in list.size():
		var c: Dictionary = list[i]
		var b := _button(c["ask"], _talk_choose.bind(i), col)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 34 if small else 38
		UI.keep_text(b)  # (its words whole: smaller, then wrapped, never cut)
		b.set_meta("talk", String(c["id"]))
		if bool(EntityTalk.DIALOGUE.get(String(c["id"]), {}).get("leave", false)):
			b.add_theme_color_override("font_color", DIM)
	if main != null and not main.touch_active:
		var l := _label(String(EntityTalk.TEXT["leave_key"]) % (Controls.pad_text("{b}", main.pad_ps) if main.pad_active else "Esc"), 0.0, FAINT)
		UI.style_label(l, "mono", 11, FAINT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		box.add_child(l)


## A choice: the Entity answers it (the page is built again, the keys on
## the first new choice), or the talk ends.
func _talk_choose(i: int) -> void:
	if not talk.choose(main, i):
		leave_talk()
		if String(talk.act) != "":
			tour.act(String(talk.act))  # (Show me around again: the Entity's tour)
		return
	var list: Array = talk.choices(main)
	if not list.is_empty():
		_want_focus = {"meta": "talk", "value": String(list[0]["id"])}
	if main != null:
		main.sfx("tip_chime", 1.2, -8.0, 0.03)
	open("talk")


## True while you're at a station (between climbs, its page or one opened from it).
func at_station() -> bool:
	return station_page != null and station_page.station != "" and _on_train()


## To a station (the engine's lever, or back from its arena): its page, on
## stop `stop` (else its first), the card `pick` showing `said`. The whistle
## blows as the train pulls in (`whistle`: not when walking back in from the
## station's arena, which never left it).
func go_station(id: String, stop := "", pick := "", said: Array = [], whistle := true) -> void:
	if not _on_train():
		return
	var arriving: bool = station_page.station == ""
	station_page.arrive(id, stop, pick, said)
	if whistle and arriving and said.is_empty() and main != null:
		main.sfx("train_whistle", 1.1, -4.0, 0.0)
	opened_direct = false
	_rail_focus = true
	open("station")


## Leaves the station: back on the train, in the engine.
func leave_station() -> void:
	station_page.station = ""
	station_page.flow_shown = false
	if main != null and main.profile != null and Tutorial.finished(main.profile):
		StartFlow.set_on(main.profile, false)  # (a new climber's first station is behind them)
	train_car = "engine"
	if main != null:
		main.sfx("ui_back")
	_rail_focus = true
	open("train")


# --- the dev tool ------------------------------------------------------------------


func _page_dev() -> void:
	_header("Dev Tools", "For testing. Changes to marks are saved.", "Menu")
	Arrange.dev_section(self)  # Arrange layout (move the HUD and the buttons yourself)
	load("res://scripts/dev/painter.gd").dev_section(self)  # Paint rooms (the room painter)

	# A mock-up to compare: the train's rail as a menu, or drawn as the train on end (rail.gd).
	settings_page.choice("Train rail", "train_rail", [["menu", "Menu"], ["end", "Train on end"]])
	# The Data editor (data_page.gd): the game's words, numbers and colours.
	var drow := _row()
	var db := _button(data_page.TEXT["button"], open.bind("data"), drow)
	db.set_meta("setting", "data")
	db.custom_minimum_size.x = 200.0
	_primary(db)
	var dn := _label(data_page.TEXT["button_note"], 0.0, DIM)
	dn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drow.add_child(dn)

	_section("Marks")
	var p = main.player
	for part in Bonds.PARTS:
		var row := _row()
		row.add_child(_label(Bonds.PART_NAMES[part], 70.0))
		var info: Dictionary = main.profile.bonds.get(part, {})
		var id: String = info.get("id", "")
		row.add_child(_small("<", _cycle_bond.bind(part, -1)))
		row.add_child(_label(Bonds.BONDS[id]["name"] if id != "" else "none", 150.0, GOLD if id != "" else DIM))
		row.add_child(_small(">", _cycle_bond.bind(part, 1)))
		if id != "":
			var step: int = p.bonds[part].step if p.bonds.has(part) else 1
			row.add_child(_small("-", _set_step.bind(part, step - 1)))
			row.add_child(_label("step %d" % step, 64.0))
			row.add_child(_small("+", _set_step.bind(part, step + 1)))
	var mrow := _row()
	_button("Fill essence", _fill, mrow)
	_button("Clear all marks", _clear_marks, mrow)

	_section("Climb")
	var trow := _row()
	for id in Towers.ORDER:
		var b := _button(Towers.TOWERS[id]["short"], _dev_tower.bind(id), trow)
		b.disabled = id == main.tower and not main.choosing_tower
	var frow := _row()
	frow.add_child(_label("Floor", 70.0))
	frow.add_child(_small("-", _dev_floor.bind(main.floor_num - 1)))
	frow.add_child(_label("%d" % main.floor_num, 40.0, GOLD))
	frow.add_child(_small("+", _dev_floor.bind(main.floor_num + 1)))
	var summit := int(main.tower_data().get("summit", 0))
	if summit > 0:
		_button("Go to %s" % main.beast_name(), _dev_floor.bind(summit), frow)

	_section("Puzzles (every floor of rooms gets this kind)")
	var zrow := _grid(3, 6)
	var zb := _button("Usual mix", _dev_puzzle.bind(""), zrow)
	zb.disabled = Catalog.forced == ""
	for kind in Catalog.TYPES:
		var kb := _button(Catalog.display_name(kind, main.tower), _dev_puzzle.bind(kind), zrow)
		kb.disabled = Catalog.forced == kind

	_section("Practice a beast (full health)")
	var brow := _grid(3, 6)
	for id in Towers.ORDER:
		if Towers.TOWERS[id].has("beast_kind"):
			_button(Towers.TOWERS[id]["short"], _dev_beast.bind(id), brow)

	_section("Spawn a monster")
	var grid := _grid(4, 6)
	for kind in EnemyScript.TYPES.keys().filter(func(k): return k != "familiar"):
		_button(kind.capitalize(), _dev_spawn.bind(kind), grid)

	_section("Mirror images (mirror.gd)")
	var irow := _row()
	_button("Spawn a mirror image", _dev_spawn.bind(main.MirrorScript.THEME), irow)

	_section("Pocket dimensions (pockets.gd): one on the next floor of rooms")
	var kgrid := _grid(3, 6)
	for id in main.PocketsScript.SCENARIOS:
		var kb := _button(String(main.PocketsScript.SCENARIOS[id]["name"]).trim_prefix("The "), _dev_pocket.bind(String(id)), kgrid)
		kb.disabled = main.PocketsScript.force == String(id)

	_section("Rival climbers (rivals.gd): one beside you")
	var rrow := _grid(3, 6)
	for k in [["trade", "Trade"], ["duel", "Duel"], ["team", "Team up"], ["rescue", "Wounded"]]:
		_button(k[1], _dev_rival.bind(k[0]), rrow)
	var rb := _button("Next floor", _dev_rival_floor, rrow)
	rb.disabled = main.RivalsScript.force

	_section("Gear (give yourself any weapon, armor or piece)")
	var ggrid := _grid(4, 6)
	var worn: Array = p.carried_gear()
	for id in Weapons.ORDER:
		if id != "fists":
			var gb := _button(Weapons.WEAPONS[id]["name"], _dev_gear.bind(id), ggrid)
			gb.disabled = id in worn
	for id in Gear.ARMOR_ORDER:
		var ab := _button(Gear.ARMOR[id]["name"], _dev_gear.bind(id), ggrid)
		ab.disabled = id == p.gear_id("armor")
	for id in Gear.PIECE_ORDER:
		var pb := _button(Gear.PIECES[id]["name"], _dev_gear.bind(id), ggrid)
		pb.disabled = id in worn and Gear.slot_of(id) != "ring"
	_button("Take off the pieces", _dev_strip, ggrid)

	_section("Finds (dropped at your feet) and named pieces")
	var fgrid := _grid(4, 6)
	for r in ["fine", "rare", "masterwork", "storied"]:
		_button("A %s find" % Gear.RARITIES[r]["name"], _dev_find.bind(r), fgrid)
	for n in Gear.NAMED_ORDER:
		_button(Gear.NAMED[n]["name"], _dev_named.bind(n), fgrid)

	_section("Items (onto your belt)")
	var igrid := _grid(4, 6)
	for id in Items.ORDER:
		var ib := _button(Items.ITEMS[id]["name"], _dev_item.bind(id), igrid)
		ib.disabled = p.item_room(id) != ""
	_button("Empty the belt", _dev_empty_belt, igrid)

	_section("Secret essences (your path and its flow)")
	var srow := _row()
	var prof = main.profile
	srow.add_child(_label("%s  ·  %d banked  ·  step %d" % [Secret.display(prof.path) if prof.path != "" else "no path", int(prof.flow), prof.flow_step()], 230.0, GOLD if prof.path != "" else DIM))
	for k in Secret.ORDER:
		var pb := _button(Secret.display(k), _dev_path.bind(k), srow)
		pb.disabled = prof.path == k
	var frow2 := _row()
	for fb in [_button("+25 flow", _dev_flow.bind(25.0), frow2), _button("+100 flow", _dev_flow.bind(100.0), frow2), _button("Reset path", _dev_reset_path, frow2)]:
		fb.disabled = prof.path == ""
	_button("Show the choice", _dev_offer_path, frow2)
	VesselPage.dev_row(self)  # an empty or a full vessel
	_dev_makers()

	SecretPage.dev_section(self)  # the secret bonds: grant one at depth 1 or 2, or clear it
	TechniquePage.dev_section(self)  # the Unbound (technique_page.gd)
	TreeView.dev_section(self)  # the tree's choices (tree_view.gd)

	_section("Cheats")
	var crow := _row()
	_button("No dying: %s" % ("on" if main.dev_no_death else "off"), _toggle_no_death, crow)
	_button("Heal", _heal, crow)
	_button("Clear the room", _clear_room, crow)
	if main.trap_view != null:
		_button("Show traps: %s" % ("on" if main.trap_view.show_all else "off"), _toggle_traps, crow)
	var prow := _row()
	_button("Speed readout: %s" % ("on" if main.hud.show_perf else "off"), _toggle_perf, prow)
	if toast != "":
		_text(toast, GOLD, true)
	_footer()


# --- actions -----------------------------------------------------------------

## Dev tools for the Makers (makers.gd), to try them on the phone.
func _dev_makers() -> void:
	var mk = main.makers
	if mk == null:
		return
	_section("The Makers (fragments, interest, meetings)")
	var prof = main.profile
	var bits: Array = ["Fragments %d (%d needed)" % [Makers.fragment_count(prof), int(Makers.REVEAL["fragments"])]]
	for m in Makers.ORDER:
		bits.append("%s %d / %d" % [Makers.MAKERS[m]["short"], int(mk.interest(m)), int(mk.threshold(m))])
	var c: Dictionary = Makers.core(prof)
	if not c.is_empty():
		bits.append("core: " + Makers.SECRET_BONDS[c["bond"]]["Name"])
	_text("  ·  ".join(bits), DIM)
	var row := _grid(4, 6)
	_button("Add a fragment", _dev_fragment, row)
	for m in Makers.ORDER:
		_button("+100 %s" % Makers.MAKERS[m]["short"], _dev_interest.bind(m), row)
	var row2 := _grid(4, 6)
	_button("Meet a Maker now", _dev_meet, row2)
	_button("A glimpse now", _dev_glimpse, row2)
	_button("A fragment on this floor", _dev_place_fragment, row2)
	_button("Clear the Makers", _dev_clear_makers, row2)


func _dev_fragment() -> void:
	var m: String = main.makers.dev_fragment()
	_say("A fragment of %s (%d found)" % [Makers.MAKERS[m]["name"], Makers.fragment_count(main.profile)])


func _dev_interest(m: String) -> void:
	main.makers.dev_interest(m, 100.0)
	_say("%s: interest %d" % [Makers.MAKERS[m]["Name"], int(main.makers.interest(m))])


func _dev_meet() -> void:
	if main.makers.dev_meet() == "":
		_say("No Maker to meet")
		return
	close()  # (it shows itself once the menu has closed)


func _dev_glimpse() -> void:
	main.makers.start_glimpse(main.makers.dev_choice(), Makers.GLIMPSE["kinds"][randi() % Makers.GLIMPSE["kinds"].size()])
	close()


func _dev_place_fragment() -> void:
	var mk = main.makers
	mk.setup_floor(true)
	if mk.fragment.is_empty():
		_say("No secret room or vault on this floor")
	else:
		_say("A fragment waits in this floor's %s" % ("secret room" if mk.fragment["src"] == "secret" else "vault"))


func _dev_clear_makers() -> void:
	main.makers.dev_clear()
	_say("The Makers forget you")


## The climber picker (climbers_page.gd): six slots, from the title.
func _page_climbers() -> void:
	ClimbersPage.build(self)


## The title with the climber picker over it (after deleting the current climber).
func open_climbers() -> void:
	open("title")
	open("climbers")


## The opening (start_pages.gd, drawn by opening.gd), and a new climber's
## start: the name and pronouns, and (after the look) the questionnaire.
func _page_intro() -> void:
	StartPages.build_intro(self)


## The walk to court (city_walk.gd): the Entity asks where you grew up
## ("home"), then you walk that city to its Noble's gates ("walk").
func _page_home() -> void:
	StartPages.build_home(self)


func _page_walk() -> void:
	StartPages.build_walk(self)


func _page_create_name() -> void:
	StartPages.build_name(self)


## The Noble's court (court.gd): its gates, the Noble's greeting, the Noble
## sending you to the station.
func _page_court() -> void:
	Court.build(self)


func _page_quiz() -> void:
	StartPages.build_quiz(self)


## The appearance editor (appearance_page.gd): a new climber's, ending in Next (the questions)...
func _page_create() -> void:
	look_from = ""
	look_page.build("create")


## ...or later, from the climber screen or your car on the train.
func _page_appearance() -> void:
	look_page.build("edit")


## Opens the appearance editor; Back returns to `from` ("climber", or the
## usual place: the train, the pause menu or the title).
func open_appearance(from := "") -> void:
	look_from = from
	open("appearance", opened_direct if from == "climber" else true)


func _cycle_bond(part: String, by: int) -> void:
	var ids: Array = [""]
	ids.append_array(Bonds.BONDS.keys())
	var cur: String = main.profile.bonds.get(part, {}).get("id", "")
	var i := (ids.find(cur) + by + ids.size()) % ids.size()
	main.dev_set_mark(part, ids[i], 1)
	open("dev")


func _set_step(part: String, step: int) -> void:
	var id: String = main.profile.bonds.get(part, {}).get("id", "")
	if id != "":
		main.dev_set_mark(part, id, clampi(step, 1, 5))
	open("dev")


func _fill() -> void:
	for b in main.player.bonds.values():
		b.essence = b.capacity()
		b.burned = false
		b.paralyzed = false
	_say("Every mark is full")


func _clear_marks() -> void:
	for part in Bonds.PARTS:
		main.dev_set_mark(part, "", 1)
	_say("Marks cleared")


func _dev_tower(id: String) -> void:
	main.dev_tower(id)
	_say("Now in %s" % Towers.TOWERS[id]["name"])


func _dev_floor(n: int) -> void:
	main.dev_floor(maxi(n, 1))
	_say("Floor %d" % main.floor_num)


func _dev_beast(id: String) -> void:
	main.dev_beast(id)
	close()  # straight into the fight


func _dev_puzzle(kind: String) -> void:
	main.dev_puzzle(kind)
	_say("Puzzles: %s (floor %d)" % [kind.capitalize() if kind != "" else "the usual mix", main.floor_num])


func _dev_spawn(kind: String) -> void:
	main.dev_spawn(kind)
	_say("Spawned: %s" % kind.capitalize())


## A rival climber beside you, wanting `kind` (rivals.gd MEETINGS).
func _dev_rival(kind: String) -> void:
	var p = main.player
	if p == null or main.rivals == null:
		return
	var at: Vector2 = main.walkable_point(p.global_position, p.global_position + Vector2(90, 0), 20.0)
	var enc: Dictionary = main.rivals.add(at, -1, kind)
	_say("%s waits beside you" % enc["rival"]["name"])


func _dev_rival_floor() -> void:
	main.RivalsScript.force = true
	_say("The next floor of rooms will hold another climber")


func _dev_pocket(id: String) -> void:
	main.PocketsScript.force = id
	_say("The next floor of rooms will hold %s" % String(main.PocketsScript.SCENARIOS[id]["name"]))


func _dev_gear(id: String) -> void:
	main.dev_give_gear(id)
	_say("Now carrying: %s" % Gear.display(id))


func _dev_find(r: String) -> void:
	var g: Dictionary = main.find_gear("", 0, r)
	main.drop_gear(main.player.global_position + Vector2(0, 30), g, true)
	_say("At your feet: %s" % Gear.display(g))


func _dev_named(n: String) -> void:
	var g: Dictionary = Gear.make_named(n)
	main.drop_gear(main.player.global_position + Vector2(0, 30), g, true)
	_say("At your feet: %s" % Gear.display(g))


func _dev_item(id: String) -> void:
	main.player.add_item(id)
	_say("On your belt: %s (%d)" % [Items.ITEMS[id]["name"], main.player.item_count(id)])


func _dev_empty_belt() -> void:
	main.player.items = {}
	main.player.item_sel = ""
	_say("Your belt is empty")


func _dev_strip() -> void:
	for slot in Gear.PIECE_SLOTS:
		main.dev_give_gear("-" + slot)
	_say("Took off every piece but the weapons and the chest piece")


func _toggle_no_death() -> void:
	main.dev_no_death = not main.dev_no_death
	open("dev")


## The dev readout: frame rate, frame time, draw calls, nodes, monsters, traps and lights.
func _toggle_perf() -> void:
	main.hud.show_perf = not main.hud.show_perf
	Engine.set_meta("sixfold_perf", main.hud.show_perf)  # (kept across a restart)
	open("dev")


func _toggle_traps() -> void:
	main.trap_view.show_all = not main.trap_view.show_all
	open("dev")


func _dev_path(kind: String) -> void:
	main.dev_set_path(kind)
	_say("Path: %s" % Secret.display(kind))


func _dev_flow(amount: float) -> void:
	main.dev_add_flow(amount)
	_say("Flow %d (step %d)" % [int(main.profile.flow), main.profile.flow_step()])


func _dev_reset_path() -> void:
	main.reset_path()
	_say("Path reset")


func _dev_offer_path() -> void:
	main.reset_path()
	close()
	main.offer_path()


func _heal() -> void:
	var p = main.player
	p.hp = p.max_hp
	p.rest_fatigue()
	p.sta = p.max_sta
	if p.dead:
		p.dead = false
		p.set_physics_process(true)
	_say("Healed")


func _clear_room() -> void:
	for e in main.enemies():
		e.submerged = false
		e.take_hit(99999.0, Vector2.ZERO, 0.0)
	_say("Room cleared")


func _say(text: String) -> void:
	toast = text
	toast_t = 2.0
	open(page)


# --- settings ----------------------------------------------------------------

static func load_settings() -> void:
	if settings_loaded:
		return
	settings_loaded = true
	if Engine.has_meta("sixfold_test"):
		return
	load_settings_from(SETTINGS_PATH)


static func load_settings_from(path: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for k in settings:
		settings[k] = cfg.get_value("settings", k, settings[k])
	if not UI.UI_SIZES.has(str(settings["ui_size"])):
		settings["ui_size"] = "normal"
	settings["store_upgrades"] = settings["store_upgrades"] is bool and bool(settings["store_upgrades"])  # (anything odd in the file: folded)
	if not UI.WORLD_ZOOMS.has(str(settings["world_zoom"])):
		settings["world_zoom"] = "normal"
	if not str(settings["cues"]) in CombatData.CUES["order"]:
		settings["cues"] = String(CombatData.CUES["default"])
	settings.erase("condense")  # (the old "To crystals" setting: the share is fixed now, essence_flow.gd SPLIT)
	settings.erase("split")
	if not bool(settings["abilities_tab"]):
		# (Saved before the Abilities tab: the climber screen opens on it once.)
		settings["abilities_tab"] = true
		settings["climber_tab"] = "abilities"


static func save_settings() -> void:
	if Engine.has_meta("sixfold_test"):
		return
	save_settings_to(SETTINGS_PATH)


static func save_settings_to(path: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	for gone in ["condense", "split"]:  # (the old "To crystals" setting: no longer kept)
		if cfg.has_section_key("settings", gone):
			cfg.erase_section_key("settings", gone)
	cfg.save(path)


func apply_settings() -> void:
	if main == null:
		return
	if main.audio != null:
		main.audio.set_levels(float(settings["music"]), float(settings["sounds"]))
	if main.hud != null:
		main.hud.show_help = bool(settings["help"])
		main.hud.hud_scale = float(UI.HUD_SCALES.get(str(settings["hud_scale"]), 1.0))
	main.apply_view_scale()
	if main.lighting != null:
		# Lighting quality: unset, it starts on what suits the device (lighting.gd).
		if not main.lighting.QUALITY.has(str(settings["lighting"])):
			settings["lighting"] = main.lighting.default_quality()
		main.lighting.set_quality(str(settings["lighting"]))
	Particles.set_level(str(settings["effects"]))  # (sparks, embers and glints: Low, Medium or High)
	CombatData.cue_level = str(settings["cues"]) if str(settings["cues"]) in CombatData.CUES["order"] else String(CombatData.CUES["default"])  # (Combat cues: Full, Clear or Minimal)


func _set_setting(key: String, value) -> void:
	settings[key] = value
	save_settings()
	apply_settings()


# --- building blocks -----------------------------------------------------------

## A page's heading: an eyebrow (a small gothic label: where it belongs), the
## title in the display face, a line under it, and an ornamental rule. On a
## rail page, Close sits at its right (a phone: the title and its line share
## one row, to save height).
func _header(text: String, sub: String, eyebrow := "") -> void:
	text = UI.title_case(text)
	var small := compact() and page != "title"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.set_meta("arrange", "title")  # (its name in Arrange mode: arrange_ui.gd)
	box.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# (Grenze Gotisch's line is tall for its letters: the lines overlap a little)
	col.add_theme_constant_override("separation", -6 if small else -9)
	row.add_child(col)
	if eyebrow != "" and not small:
		var e := Label.new()
		e.text = eyebrow
		UI.style_label(e, "eyebrow", UI.SIZE_EYEBROW, Color(GOLD, 0.75))
		col.add_child(e)
	var l := Label.new()
	l.text = text
	UI.style_label(l, "display", 26 if small else UI.SIZE_HEADING, GOLD)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 2)
	if small:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		col.add_child(line)
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		line.add_child(l)
		if sub != "":
			var s := _label(sub, 0.0, DIM)
			UI.style_label(s, "body", 14, DIM)
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# Beside the title while it fits there on one line; on a narrower
			# screen under it, wrapped, so no words are lost.
			var closes: bool = rail_showing() and page in RAIL_ROOTS
			var room: float = _page_width() - l.get_minimum_size().x - 14.0 - (88.0 + 14.0 + 30.0 if closes else 0.0)
			if s.get_minimum_size().x <= room:
				s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				line.add_child(s)
			else:
				s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				s.custom_minimum_size.x = 120.0
				col.add_theme_constant_override("separation", -2)
				col.add_child(s)
	else:
		col.add_child(l)
		if sub != "":
			var s := Label.new()
			s.text = sub
			s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			s.custom_minimum_size.x = 360.0
			UI.style_label(s, "body", UI.SIZE_BODY, DIM)
			col.add_child(s)
	if rail_showing() and page in RAIL_ROOTS:
		# Close, and the key that does the same.
		var right := HBoxContainer.new()
		right.add_theme_constant_override("separation", 8)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER if small else Control.SIZE_SHRINK_BEGIN
		row.add_child(right)
		var hint := ""
		if main != null and not main.touch_active:
			var key := "Esc"
			if page == "climber" and opened_direct:
				key = "Tab"
			elif page == "inventory" and opened_direct:
				key = "I"
			hint = Controls.pad_text("{b}", main.pad_ps) if main.pad_active else key
		if hint != "":
			var hl := _key_hint(hint)
			hl.custom_minimum_size.x = 0.0
			right.add_child(hl)
		var b := _button("Close", close, right)
		b.custom_minimum_size = Vector2(88.0 if small else 96.0, 32.0 if small else 34.0)
		b.add_theme_font_size_override("font_size", 15)
		b.set_meta("back", true)
		b.set_meta("close", true)
		b.focus_mode = Control.FOCUS_NONE
	_rule()


func _rule() -> void:
	var r := Rule.new()
	r.custom_minimum_size.y = 8.0 if compact() else 12.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(r)


## A double rule with a gilt diamond in the middle (ui.gd draw_divider).
class Rule extends Control:
	const UI := preload("res://scripts/ui/ui.gd")

	func _draw() -> void:
		UI.draw_divider(self, Vector2(0, size.y * 0.5 - 1.5), Vector2(size.x, size.y * 0.5 - 1.5), Color(UI.GOLD, 0.7))


## Tabs: a row of buttons, the current one gilded.
func _tabs(list: Array, current: String, choose: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_meta("arrange", "tabs")
	box.add_child(row)
	# Q and E (LB and RB) switch tabs too: their keys either side.
	var keys := ["", ""]
	if main != null and not main.touch_active:
		keys = [Controls.pad_name("lb", main.pad_ps), Controls.pad_name("rb", main.pad_ps)] if main.pad_active else ["Q", "E"]
	if keys[0] != "":
		row.add_child(_key_hint(keys[0]))
	for t in list:
		var b := _button(t[1], choose.bind(t[0]), row)
		b.custom_minimum_size = Vector2(112.0, 32.0) if compact() else Vector2(124.0, 34.0)
		b.add_theme_font_size_override("font_size", 16 if compact() else 17)
		b.set_meta("tab", t[0])
		_tab_look(b, t[0] == current)
	if keys[1] != "":
		row.add_child(_key_hint(keys[1]))
	_gap(0 if compact() else 2)


func _key_hint(key: String) -> Label:
	var l := _label(key, 30.0, FAINT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_label(l, "mono", 11, FAINT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## A tab: a pill, the chosen one washed in gilt with a gilt edge.
func _tab_look(b: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed"]:
		var bg := Color(1, 1, 1, 0.035)
		var edge := Color(UI.LINE_HI, 0.55)
		if on:
			bg = Color(UI.GILT, 0.2 if state == "normal" else 0.28)
			edge = Color(UI.GILT, 0.75)
		elif state != "normal":
			bg = Color(1, 1, 1, 0.07)
			edge = Color(UI.GILT, 0.45)
		var st := UI.box(bg, edge, 16)
		_button_margins(st)
		b.add_theme_stylebox_override(state, st)
	var f := UI.focus_box()
	(f as StyleBoxFlat).set_corner_radius_all(18)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_color_override("font_color", GOLD if on else DIM)
	b.add_theme_color_override("font_hover_color", GOLD if on else TEXT)
	b.add_theme_color_override("font_focus_color", GOLD if on else TEXT)


## The gilded look of the main button on a page (or the current tab).
func _primary(b: Button) -> void:
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, UI.primary_box(state))
	b.add_theme_color_override("font_color", UI.GILT_HI)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.75))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.93, 0.75))


## The bottom of a page: Back (or Close, for a screen opened by its key) and
## which key does the same.
func _footer() -> void:
	if rail_showing() and page in RAIL_ROOTS:
		return  # (the rail and the header's Close do this)
	var pinned: bool = page in PINNED_FOOTER
	if not pinned:
		_gap(4)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.set_meta("arrange", "footer")
	(foot if pinned else box).add_child(row)
	var closing := _back_page() == "" and page != "mark"
	var prev: Button = null
	var next: Button = null
	if page == "mark":
		# A mark's page: the marks either side of it, and Back to the cards.
		var order: Array = climber_page.mark_order()
		var i := order.find(mark_part)
		prev = _button("<   " + _part_title(order[(i - 1 + order.size()) % order.size()]), _cycle.bind(-1), row)
	var b := _button("Close" if closing else "Back", go_back, row)
	b.custom_minimum_size.x = 150.0 if page == "mark" else 180.0
	b.set_meta("back", true)
	if page == "mark":
		var order: Array = climber_page.mark_order()
		var i := order.find(mark_part)
		next = _button(_part_title(order[(i + 1) % order.size()]) + "   >", _cycle.bind(1), row)
		for x in [prev, next]:
			x.custom_minimum_size.x = 150.0
			UI.keep_text(x)  # (its words whole: smaller, then wrapped, never cut)
			x.add_theme_color_override("font_color", DIM)
	var hint := ""
	if main != null and not main.touch_active:
		var key := "Esc"
		if page == "climber" and closing:
			key = "Tab / Esc"
		elif page == "inventory" and closing:
			key = "I / Esc"
		elif page == "mark":
			key = "Esc  ·  Q / E"
		hint = Controls.pad_text("{b}" + ("  ·  {lb} / {rb}" if page == "mark" else ""), main.pad_ps) if main.pad_active else key
	if hint != "":
		var l := _label(hint, 0.0, FAINT)
		UI.style_label(l, "mono", 11, FAINT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)


## A body part's mark by name (its bond), or the part itself if unmarked.
func _part_title(part: String) -> String:
	var info: Dictionary = main.profile.bonds.get(part, {})
	return Bonds.BONDS[info["id"]]["name"] if not info.is_empty() else Bonds.PART_NAMES[part]


func _section(text: String, parent: Node = null) -> void:
	var to: Node = parent if parent != null else box
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	to.add_child(gap)
	var l := Label.new()
	l.text = text
	UI.style_label(l, "eyebrow", UI.SIZE_EYEBROW + 1, Color(GOLD, 0.82))
	to.add_child(l)


func _text(text: String, color: Color, centered := false) -> void:
	var l := Label.new()
	l.text = Pronouns.fill(text)  # (a line that speaks of the climber: their pronouns)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 300.0
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	box.add_child(l)


## A smaller, dimmer paragraph.
func _note(text: String) -> void:
	_text(text, DIM)
	var l: Label = box.get_child(box.get_child_count() - 1)
	l.add_theme_font_size_override("font_size", UI.SIZE_BODY)


func _label(text: String, width: float, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = width
	l.add_theme_color_override("font_color", color)
	return l


## A name and a value, in a two-column grid.
func _pair(grid: GridContainer, name: String, value: String, col := TEXT) -> void:
	grid.add_child(UI.style_label(_label(name, 130.0, DIM), "display", 17, DIM))  # (a label: gothic)
	grid.add_child(_label(value, 0.0, col))


func _gap(h := 6) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	box.add_child(c)


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	box.add_child(r)
	return r


func _grid(columns: int, gap := 8, vgap := -1) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap if vgap < 0 else vgap)
	box.add_child(g)
	return g


func _button(text: String, action: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	if parent is GridContainer:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	(parent if parent != null else box).add_child(b)
	return b


func _small(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(38, 38)
	b.pressed.connect(action)
	return b


static func _button_margins(s: StyleBox) -> void:
	UI.button_margins(s)


func _make_theme() -> Theme:
	UI.setup_fonts()
	return UI.theme()  # (ui.gd: the fonts, buttons, toggles, sliders and scroll bars)


# --- drawn parts -----------------------------------------------------------------------


