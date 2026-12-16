extends RefCounted
## The Data editor's engine: which of the game's tables can be changed from
## inside the game (Dev tools -> Edit game data, data_page.gd), and how the
## changes are kept.
##
## The game's words, numbers and colours live in the scripts' tables
## (entity.gd TIPS, items.gd ITEMS, train.gd BASE_PRICE, ui.gd GOLD...).
## Those tables are `static var`s, so a change can be written straight into
## them while the game runs. Every change is named by its path: the script's
## file name, the table, then the keys down to the value, joined by "/":
##
##   items/ITEMS/draught/heal          the healing draught's heal (a number)
##   entity/TIPS/stair/tip             the Entity's tip about stairs (words)
##   ui/GOLD                           the menus' gold (a colour, "#rrggbbaa")
##   puzzles.lock/TEXT/quiet           (a script in a folder: "." for "/")
##
## The file names are the scripts' names from before they were sorted into
## folders (gear, not items/gear; towers.kraken_rooms, not
## world/towers/kraken_rooms; wings for world/secret_doorways.gd), so changes
## already saved keep working: script_for finds where each lives now.
##
## The changes are kept in a file, in this form (a list of paths and values;
## anything not listed stays as the scripts have it):
##
##   {"format": 1, "changes": {"items/ITEMS/draught/heal": 45, ...}}
##
## Two files, read at startup, the second on top of the first:
##   res://data/overrides.json  the project's file: run from the Godot editor,
##       Save writes here, so the change shows in GitHub Desktop to commit.
##       Committed, it's in every copy of the game, the web build included.
##   user://overrides.json  this device's own (the web build, a phone):
##       changes tried here; Copy changes hands them on (to Claude, or to
##       Paste changes on the computer) to make them part of the project.
##       It can also put a project change back to its default here ("reset").
##
## Never let an edit break the game: a value of the wrong kind is refused,
## numbers are kept within bounds, and words keep their %d / %s blanks.

const TestRun := preload("res://scripts/core/test_run.gd")
const RuneArtistName := preload("res://scripts/train/rune_artist_name.gd")  # (her name in the tables' names)
const Art := preload("res://scripts/draw/icon_art.gd")
const PROJECT_PATH := "res://data/overrides.json"
const LOCAL_PATH := "user://overrides.json"
const FORMAT := 1

## The editor's tabs: [id, name]. "changes" is the list of what you changed.
const GROUPS := [["words", "Words"], ["numbers", "Numbers"], ["colours", "Colours"], ["looks", "Appearance"], ["changes", "My changes"]]

## When a change shows, by section ("when"): at once; when a page or screen
## is next opened; on the next floor; or only after the game restarts.
const WHEN := {
	"live": "",
	"page": "shows when a page is next opened",
	"floor": "shows on the next floor",
	"restart": "applies after a restart",
}

## The sections: what each one lets you change. "tables" are "file/TABLE"
## (a table, or a single value). "kinds" are what can be edited there:
## "text", "number", "colour", "bool". "skip": keys never offered (ids the
## code looks up, layout numbers). "names": friendlier names for tables.
## "hook": what to refresh after a change ("ui": the menus' look, "icons":
## the cached item pictures).
const SECTIONS := [
	# --- words ---
	{"id": "entity", "group": "words", "name": "The Entity's words", "when": "live",
		"tables": ["entity/TEXT", "entity/LINES", "entity/STORY", "entity/TIPS", "entity/ROOM_TIPS", "entity_notes/TIDBITS", "entity_notes/LORE", "entity_notes/QUIPS", "entity_notes/HOVER", "entity_notes/TEXT",
			"notices/TEXT", "notices/KINDS", "entity_help/HELP", "entity_help/COMMENTS", "entity_help/TEXT", "entity_talk/DIALOGUE", "entity_talk/HINTS", "entity_talk/TEXT"],
		"kinds": ["text"], "skip": ["sign", "choices", "fact", "if"],
		"names": {"TEXT": "Its name and labels", "LINES": "Lines", "STORY": "The story's moments (marked / Unbound)", "TIPS": "Tips", "ROOM_TIPS": "Room tips", "TIDBITS": "Tidbits (a short true line when something happens)",
			"LORE": "Each tower's story lines (empty: yours to write)", "QUIPS": "Quips (as its panel opens)", "COMMENTS": "Its comment under an explanation, by kind of thing", "HOVER": "Its comment under a HUD card in play", "KINDS": "The log's kinds of event",
			"HELP": "Explaining the train's buttons", "DIALOGUE": "Talking: its questions and answers", "HINTS": "Talking: what to do next"}},
	{"id": "makers", "group": "words", "name": "The Makers", "when": "live",
		"tables": ["makers/MAKERS", "makers/TEXT", "makers/ANSWERS", "makers/PLEA", "makers/VESSEL_PLEA", "makers/SECRET_BONDS"], "kinds": ["text"],
		"names": {"MAKERS": "The Makers", "TEXT": "Words", "PLEA": "The plea", "VESSEL_PLEA": "The vessel plea"}},
	{"id": "story_words", "group": "words", "name": "The story's scenes: the Makers at the Regard, their plea, the final meeting, the ending", "when": "live",
		"tables": ["story_scenes/TEXT", "story_scenes/ENDINGS", "story_scenes/TITLES", "story_scenes/GREET"], "kinds": ["text"],
		"skip": ["who", "id", "if", "scene"],
		"names": {"TEXT": "Words: the Makers at the Regard, the plea, the final meeting ({they}, {them}... are your pronouns)", "ENDINGS": "The ending's pages, by choice (and the Entity's truth, marked / Unbound)",
			"TITLES": "The title the ending gives", "GREET": "How people greet you after the ending, by choice"}},
	{"id": "sworn_words", "group": "words", "name": "The Sworn: their errands and the rescue", "when": "live",
		"tables": ["sworn/TEXT", "sworn/RESCUE_LINES", "sworn/SEND_LINES"], "kinds": ["text"],
		"names": {"TEXT": "Words", "RESCUE_LINES": "What a rescuer says, by Maker", "SEND_LINES": "A Maker's words as it sends its Sworn"}},
	{"id": "flow_words", "group": "words", "name": "Essence flow: the split, crystals, tinctures, earned marks", "when": "live",
		"tables": ["essence_flow/TEXT"], "kinds": ["text"], "names": {"TEXT": "Words"}},
	{"id": "forcing_words", "group": "words", "name": "Forcing past full: the button, the pop-up", "when": "live",
		"tables": ["forcing/TEXT"], "kinds": ["text"], "names": {"TEXT": "Words"}},
	{"id": "strain_words", "group": "words", "name": "Strain: the one ladder's words (marks and Nodes)", "when": "live",
		"tables": ["strain/TEXT"], "kinds": ["text"], "names": {"TEXT": "Words"}},
	{"id": "items_words", "group": "words", "name": "Items and camps", "when": "live",
		"tables": ["items/ITEMS", "items/RECALL", "items/CRYSTAL", "items/BELT", "items/CAMP", "items/CAMP_RUNES", "items/CRAFT", "items/NET_TEXT"], "kinds": ["text"],
		"skip": ["cures", "ward", "cracks"], "names": {"NET_TEXT": "A net's words"}},
	{"id": "climber_words", "group": "words", "name": "Stamina and fatigue", "when": "live",
		"tables": ["combat/TEXT"], "kinds": ["text"], "names": {"TEXT": "Words"}},
	{"id": "wheel_words", "group": "words", "name": "The wheels (hold to choose, tap to use)", "when": "live",
		"tables": ["wheel/TEXT"], "kinds": ["text"], "names": {"TEXT": "Words under the wheel and over the climber"}},
	{"id": "gear_words", "group": "words", "name": "Gear", "when": "live",
		"tables": ["gear/RARITIES", "gear/TRAITS", "gear/NAMED", "gear/ARMOR", "gear/PIECES", "gear/SLOT_NAMES", "gear/TEXT", "gear/LASTING_RUNES", "gear/CORE_RUNES"], "kinds": ["text"],
		"names": {"NAMED": "Hand-made pieces (designs and relics)", "PIECES": "Worn pieces", "TEXT": "Words"}},
	{"id": "treasure_words", "group": "words", "name": "Treasure", "when": "live",
		"tables": ["treasure/TREASURE", "treasure/TEXT"], "kinds": ["text"], "skip": ["look"],
		"names": {"TREASURE": "Treasure (18 kinds: names and what they are)", "TEXT": "Words"}},
	{"id": "charms_words", "group": "words", "name": "Charms", "when": "live",
		"tables": ["charms/USES", "charms/READ_WORDS", "charms/CHARGES", "charms/TEXT"], "kinds": ["text"], "skip": ["foes", "tip"],
		"names": {"USES": "What each charm does (its use)", "READ_WORDS": "The mark reader: how near a mark's next step is",
			"CHARGES": "Charges (an off-hand piece's charged effect)", "TEXT": "Words"}},
	{"id": "item_pool_words", "group": "words", "name": "Items and their essence (own pools)", "when": "live",
		"tables": ["item_pool/TEXT", "item_pool/EDGE", "item_pool/WEAR_FX", "mark_use/WHY"], "kinds": ["text"],
		"names": {"TEXT": "Words", "EDGE": "An enchanted melee weapon's edge (a finisher's use of its pool)", "WEAR_FX": "A worn piece's power (by effect id)",
			"WHY": "The mark reader at the stair: why a mark grew little"}},
	{"id": "gear4_words", "group": "words", "name": "The off-hand, Summit Blades and deeds", "when": "live",
		"tables": ["offhand/TEXT", "summit_blades/BLADES", "summit_blades/TEXT", "deeds/DEEDS", "deeds/TEXT"], "kinds": ["text"], "skip": ["kind", "trigger", "rule", "key", "of", "with"],
		"names": {"TEXT": "Words", "BLADES": "The six Summit Blades (names and histories: the owner's)", "DEEDS": "The 36 deeds"}},
	{"id": "particles_words", "group": "words", "name": "Effects", "when": "live",
		"tables": ["particles/TEXT", "particles/EFFECTS"], "kinds": ["text"], "names": {"TEXT": "Words", "EFFECTS": "Settings -> Effects: the names"}},
	{"id": "weapons_words", "group": "words", "name": "Weapons", "when": "live",
		"tables": ["weapons/WEAPONS", "weapons/ESSENCE_SHOT", "weapons/GUN_TEXT"], "kinds": ["text"],
		"names": {"ESSENCE_SHOT": "Essence shot (enchanted pistols)", "GUN_TEXT": "Pistols' words"}},
	{"id": "bonds_words", "group": "words", "name": "Bonds and marks", "when": "live",
		"tables": ["bonds/BONDS", "bonds/PART_NAMES", "bonds/RANK_NAMES", "bonds/PASSIVE_NOTE", "bonds/PASSIVE_RANK", "bonds/PASSIVE_AHEAD"], "kinds": ["text"],
		"names": {"PART_NAMES": "Body parts", "RANK_NAMES": "Passive ranks", "PASSIVE_NOTE": "A passive growing (step note)", "PASSIVE_RANK": "A passive with its rank", "PASSIVE_AHEAD": "A passive rank still ahead"}},
	{"id": "ascent_words", "group": "words", "name": "Marks' steps 6 to 12", "when": "live",
		"tables": ["mark_ascent/ASCENT", "mark_ascent/TEXT", "mark_ascent/WORDS"], "kinds": ["text"],
		"names": {"ASCENT": "Each mark's upgrades and Zenith", "TEXT": "Their notes and the tree's names", "WORDS": "Words over the climber"}},
	{"id": "towers_words", "group": "words", "name": "Towers and rooms", "when": "live",
		"tables": ["towers/TOWERS", "towers/PROVING", "themes/THEMES", "tower_needs/NEEDS", "tower_needs/TEXT"], "kinds": ["text"], "skip": ["items"],
		"names": {"THEMES": "Rooms", "NEEDS": "What's handy in each tower (why)", "TEXT": "What's handy: words"}},
	{"id": "train_words", "group": "words", "name": "The train and store", "when": "page",
		"tables": ["train/TEXT", "train/OUTFITTER", "bench/TEXT", "bench/ARTIST", "vessel/TEXT", "loadout_page/TEXT", "stash_page/STASH_TEXT", "storage_view/TEXT", "basic_gift/TEXT"], "kinds": ["text"],
		"names": {"TEXT": "Words", "STASH_TEXT": "The stash screen", "ARTIST": RuneArtistName.NAME + ", the Rune Artist: her words"}},
	{"id": "climb_words", "group": "words", "name": "The climb: doorways and vaults, finds, mirror images", "when": "live",
		"tables": ["wings/TEXT", "lost/TEXT", "mirror/TEXT", "proving/TEXT", "doors/LOCK_TEXT", "puzzle/TEXT", "traps/KINDS", "traps/FIRE_FED", "main/FALL_TEXT"], "kinds": ["text"],
		"names": {"KINDS": "Traps"}},
	{"id": "floor_words", "group": "words", "name": "Floors: tasks, scenarios, cracked walls", "when": "live",
		"tables": ["objectives/KINDS", "objectives/TEXT", "scenarios/TEXT", "scenarios/GRADES", "cracks/TEXT", "room_rewards/TEXT", "portals/TEXT", "vaults/TEXT", "floor_map/TEXT"], "kinds": ["text"],
		"names": {"KINDS": "The floor's tasks", "GRADES": "Grades"}},
	{"id": "kraken_room_words", "group": "words", "name": "The Kraken's rooms: their names and what their banner says", "when": "floor",
		"tables": ["towers.kraken_rooms/ROOMS"], "kinds": ["text"], "skip": ["grid", "slot", "kind", "feature", "door", "set", "tide", "puzzle", "sigil", "decor", "kinds", "flip"],
		"names": {"ROOMS": "The Kraken's hand-built rooms"}},
	{"id": "firebird_room_words", "group": "words", "name": "The Firebird's rooms: their names and what their banner says", "when": "floor",
		"tables": ["towers.firebird_rooms/ROOMS"], "kinds": ["text"], "skip": ["grid", "slot", "kind", "feature", "door", "set", "storm", "puzzle", "sigil", "decor", "kinds", "flip"],
		"names": {"ROOMS": "The Firebird's hand-built rooms"}},
	{"id": "gryphon_room_words", "group": "words", "name": "The Gryphon's rooms: their names and what their banner says", "when": "floor",
		"tables": ["towers.gryphon_rooms/ROOMS"], "kinds": ["text"], "skip": ["grid", "slot", "kind", "feature", "door", "set", "puzzle", "sigil", "decor", "kinds", "flip"],
		"names": {"ROOMS": "The Gryphon's hand-built rooms"}},
	{"id": "wyvern_room_words", "group": "words", "name": "The Wyvern's rooms: their names and what their banner says", "when": "floor",
		"tables": ["towers.wyvern_rooms/ROOMS"], "kinds": ["text"], "skip": ["grid", "slot", "kind", "feature", "door", "set", "puzzle", "sigil", "decor", "kinds", "flip"],
		"names": {"ROOMS": "The Wyvern's hand-built rooms"}},
	{"id": "manticore_room_words", "group": "words", "name": "The Manticore's rooms: their names and what their banner says", "when": "floor",
		"tables": ["towers.manticore_rooms/ROOMS"], "kinds": ["text"], "skip": ["grid", "slot", "kind", "feature", "door", "set", "sun", "puzzle", "sigil", "decor", "kinds", "flip"],
		"names": {"ROOMS": "The Manticore's hand-built rooms"}},
	{"id": "chimera_room_words", "group": "words", "name": "The Chimera's rooms: their names and what their banner says", "when": "floor",
		"tables": ["towers.chimera_rooms/ROOMS"], "kinds": ["text"], "skip": ["grid", "slot", "kind", "feature", "door", "set", "puzzle", "sigil", "decor", "kinds", "flip"],
		"names": {"ROOMS": "The Chimera's hand-built rooms"}},
	{"id": "pocket_words", "group": "words", "name": "Pocket dimensions: the scenarios and the way back", "when": "live",
		"tables": ["pockets/TEXT", "pockets/SCENARIOS", "pockets/CONDITIONS"], "kinds": ["text"], "skip": ["map", "gate", "wave", "door", "emblem"],
		"names": {"SCENARIOS": "Pocket scenarios (names, the Entity's line, the goal)"}},
	{"id": "tower_wm_words", "group": "words", "name": "Towers: the Wyvern's forge and the Manticore's sands", "when": "live",
		"tables": ["towers.wyvern_floor/TEXT", "towers.forge_golem/GOLEM_TEXT", "towers.manticore_floor/TEXT", "towers.burrower/BURROWER_TEXT"], "kinds": ["text"],
		"names": {"GOLEM_TEXT": "The forge golem", "BURROWER_TEXT": "The burrower"}},
	{"id": "kraken_gryphon_words", "group": "words", "name": "The Kraken's water and the Gryphon's heights", "when": "live",
		"tables": ["towers.kraken_floor/TEXT", "towers.gryphon_floor/TEXT", "towers.deepfin/DEEPFIN_TEXT", "towers.harrier/HARRIER_TEXT"], "kinds": ["text"],
		"names": {"TEXT": "Words", "DEEPFIN_TEXT": "The deepfin", "HARRIER_TEXT": "The harrier"}},
	{"id": "new_foes_words", "group": "words", "name": "New monsters: husks, bellringers, squalls, rookeries, stormstones, inklings, the drowned, stokers, riveters", "when": "live",
		"tables": ["foes.husk/TEXT", "foes.bellringer/TEXT", "foes.squall/TEXT", "foes.rookery/TEXT", "foes.stormstone/TEXT", "foes.inkling/TEXT", "foes.drowned/TEXT", "foes.stoker/TEXT", "foes.riveter/TEXT"], "kinds": ["text"],
		"names": {"TEXT": "Words"}},
	{"id": "ways_down_words", "group": "words", "name": "Ways down, mimics, inscription stones, glimpses", "when": "live",
		"tables": ["ways_down/TEXT", "mimic/TEXT", "inscriptions/INSCRIPTIONS", "inscriptions/TEXT", "glimpses/TEXT"], "kinds": ["text"],
		"names": {"INSCRIPTIONS": "Inscription stones (six a tower; {they} / {them} become the climber's pronouns)", "TEXT": "Words"}},
	{"id": "new_foes_numbers", "group": "numbers", "name": "New monsters: husks, bellringers, squalls, rookeries, stormstones, inklings, the drowned, driftbells, stokers, slagworms, riveters", "when": "floor",
		"tables": ["foes.husk/RULES", "foes.bellringer/RULES", "foes.squall/RULES", "foes.rookery/RULES", "foes.stormstone/RULES", "foes.inkling/RULES", "foes.drowned/RULES", "foes.driftbell/RULES", "foes.stoker/RULES", "foes.slagworm/RULES", "foes.riveter/RULES"], "kinds": ["number"],
		"names": {"RULES": "Rules"}},
	{"id": "ways_down_numbers", "group": "numbers", "name": "Ways down, teetering, mimics, inscription stones, glimpses", "when": "floor",
		"tables": ["ways_down/WAYS", "ways_down/RULES", "holes/TEETER", "mimic/RULES", "inscriptions/RULES", "glimpses/RULES", "glimpses/LOOK"], "kinds": ["number"],
		"names": {"WAYS": "Each tower's way down", "RULES": "Rules", "TEETER": "Teetering at a hole's edge", "LOOK": "Each beast's glimpses"}},
	{"id": "strain_colours", "group": "colours", "name": "Strain: each step's colour (the bar under each medallion)", "when": "live",
		"tables": ["strain/COLORS"], "kinds": ["colour"], "names": {"COLORS": "Each step's colour"}},
	{"id": "ways_down_colours", "group": "colours", "name": "Ways down, inscription stones, glimpses", "when": "live",
		"tables": ["ways_down/LOOK", "inscriptions/LOOK", "glimpses/LOOK"], "kinds": ["colour"], "names": {"LOOK": "How it looks"}},
	{"id": "climb_words", "group": "words", "name": "The climb: the first Regard, the stair's barrier, hordes, the Maker's confrontation, the ending", "when": "live",
		"tables": ["climb_shape/TEXT", "climb_shape/CONFRONT", "climb_shape/ENDING", "climb_shape/BARRIER"], "kinds": ["text"],
		"names": {"TEXT": "Words", "CONFRONT": "The Maker's confrontation (placeholders)", "ENDING": "The ending (the owner's to write)", "BARRIER": "The barriers' names"}},
	{"id": "climb_numbers", "group": "numbers", "name": "The climb: the first Regard, death marks, the stair's barrier, hordes, slips", "when": "floor",
		"tables": ["climb_shape/REGARD", "climb_shape/DEATH_MARK", "climb_shape/BARRIER", "climb_shape/STRIKE", "climb_shape/SLIPS", "climb_shape/CONFRONT"], "kinds": ["number"],
		"names": {"REGARD": "The first Regard", "DEATH_MARK": "A first mark from a fall (strength by floor)", "BARRIER": "Gates and wards", "STRIKE": "Blows against a barrier", "SLIPS": "Slips that bring a Maker", "CONFRONT": "The Maker's toll"}},
	{"id": "climb_powers_words", "group": "words", "name": "Stair powers: their names and words (this climb only)", "when": "live",
		"tables": ["climb_powers/POWERS", "climb_powers/FAMILIES", "climb_powers/TEXT"], "kinds": ["text"], "skip": ["family", "say", "needs"],
		"names": {"POWERS": "The powers (the number in each: its effect at that many stacks)", "FAMILIES": "Their families", "TEXT": "Words"}},
	{"id": "climb_powers_numbers", "group": "numbers", "name": "Stair powers: what each does a stack, stacks, cards", "when": "live",
		"tables": ["climb_powers/POWERS", "climb_powers/RULES"], "kinds": ["number", "bool"], "skip": ["family", "say", "needs"],
		"names": {"POWERS": "The powers (fx: what one stack adds)", "RULES": "Stacks, cards, Roll Strike's wait, Far Shot's reach, Iron Skin's most"}},
	{"id": "climb_powers_colours", "group": "colours", "name": "Stair powers: each family's colour", "when": "live",
		"tables": ["climb_powers/FAMILIES"], "kinds": ["colour"], "names": {"FAMILIES": "Each family"}},
	{"id": "firebird_chimera_words", "group": "words", "name": "The Firebird's islands and the Thornwild", "when": "live",
		"tables": ["towers.firebird_floor/TEXT", "towers.chimera_floor/TEXT", "towers.creatures/TEXT"], "kinds": ["text"],
		"names": {"TEXT": "Words"}},
	{"id": "puzzle_words", "group": "words", "name": "Puzzles", "when": "live",
		"tables": ["puzzles.eyes/TEXT", "puzzles.plates/TEXT", "puzzles.statues/TEXT", "puzzles.statues/NAMES", "puzzles.mirrors/TEXT", "puzzles.mirrors/NAMES",
			"puzzles.crumble/TEXT", "puzzles.crumble/NAMES", "puzzles.ice/TEXT", "puzzles.ice/NAMES", "puzzles.lock/TEXT", "puzzles.lock/NAMES", "puzzles.lock/RIDDLES",
			"puzzles.memory/TEXT", "puzzles.memory/NAMES", "puzzles.lanterns/TEXT", "puzzles.lanterns/NAMES", "puzzles.bells/TEXT", "puzzles.bells/NAMES",
			"puzzles.crucible/TEXT", "puzzles.crucible/NAMES", "puzzles.pods/TEXT", "puzzles.pods/NAMES"], "kinds": ["text"]},
	{"id": "secret_words", "group": "words", "name": "Secret essences and bonds", "when": "live",
		"tables": ["secret/KINDS", "secret/TEXT", "secret/STEP_TEXT", "core/TEXT", "secret_bonds/BONDS", "secret_bonds/TOOLS", "secret_bonds/TEXT"], "kinds": ["text"]},
	{"id": "unbound_words", "group": "words", "name": "The Unbound", "when": "live",
		"tables": ["unbound/TEXT", "unbound/PART_NAMES", "unbound/SIGNATURES", "unbound/CORE_TECHS", "technique/FIRST_NAMES", "technique/TEXT", "technique_page/TEXT", "technique_tab/TEXT", "unbound_run/TEXT", "raw_burst/TEXT", "body_move/TEXT", "node_seal/TEXT", "menu/UNBOUND_ESSENCE"], "kinds": ["text"]},
	{"id": "guardian_words", "group": "words", "name": "The guardians: what they learn, and the rumours", "when": "live",
		"tables": ["guardian_lessons/TEXT", "guardian_lessons/RUMOURS"], "kinds": ["text"]},
	{"id": "wild_words", "group": "words", "name": "Wild towers: storms, and what the cities say", "when": "live",
		"tables": ["wild_towers/TEXT", "wild_towers/RUMOURS"], "kinds": ["text"],
		"names": {"TEXT": "Words", "RUMOURS": "What the cities, the Noble and climbers say ({tower}, {beast}, {city} filled in)"}},
	{"id": "library_words", "group": "words", "name": "The library, the tree and the book", "when": "page",
		"tables": ["library/FORMS", "library/EFFECTS", "library/VARIATIONS", "library/TEXT", "spells.gryphon/FORKS", "spells.kraken/FORKS", "spells.wyvern/FORKS",
			"spells.manticore/FORKS", "spells.firebird/FORKS", "spells.chimera/FORKS", "tree/TEXT", "tree_view/TEXT", "book/TEXT", "bonds/FORK_NOTE",
			"spells.unbound_forms/TREE", "spells.unbound_effects/ECHO_ACTS", "spells.gryphon/TEXT", "spells.kraken/TEXT", "spells.wyvern/TEXT",
			"spells.manticore/TEXT", "spells.firebird/TEXT", "spells.chimera/TEXT", "spells.unbound_forms/TEXT"], "kinds": ["text"],
		"skip": ["type", "variation", "class", "form", "fork", "bare_kind"],
		"names": {"FORMS": "Forms", "EFFECTS": "Effects", "VARIATIONS": "Variations", "FORKS": "Forks (a tower's marks)", "TEXT": "Words", "FORK_NOTE": "A fork's step note",
			"TREE": "The Unbound's capstones", "ECHO_ACTS": "Echoes: what each does"}},
	{"id": "reactions_words", "group": "words", "name": "States, reactions and synergies", "when": "live",
		"tables": ["reactions/STATES", "reactions/REACTIONS", "reactions/CLIMBER_TEXT", "reactions/SHARED", "synergies/SYNERGIES", "synergies/TRAITS", "synergies/GRAFT_POWER", "synergies/TEXT"], "kinds": ["text"],
		"skip": ["states", "consume", "bonds", "from", "event", "lands", "wards"],
		"names": {"STATES": "States (what a foe holds)", "REACTIONS": "Reactions (two states meet)", "SYNERGIES": "Named synergies (two marks)", "TRAITS": "Lent traits (what each mark lends its partner)",
			"GRAFT_POWER": "Menagerie: what each graft gives your creatures", "TEXT": "Words"}},
	{"id": "bestiary_words", "group": "words", "name": "The Bestiary", "when": "page",
		"tables": ["bestiary/BESTIARY", "bestiary/TEXT"], "kinds": ["text"],
		"names": {"BESTIARY": "Monsters' entries (name, how it fights, states, lore)", "TEXT": "Words"}},
	{"id": "menu_words", "group": "words", "name": "Title, climbers and appearance", "when": "page",
		"tables": ["title/TEXT", "climbers_page/TEXT", "appearance/TEXT", "appearance/NAMES", "essence/KINDS"], "kinds": ["text"],
		"names": {"NAMES": "Names the dice offers", "KINDS": "Essences"}},
	{"id": "start_words", "group": "words", "name": "The opening and a new climber's start: the questions, pronouns", "when": "page",
		"tables": ["city_walk/SAYS", "city_walk/TEXT", "new_start/INTRO", "new_start/QUESTIONS", "new_start/TEXT", "court/LINES", "court/TEXT", "court/LOOKS", "court/HERALD", "start_flow/TEXT", "pronouns/CHOICES", "pronouns/FORMS"], "kinds": ["text"],
		"names": {"SAYS": "The walk to court: the Entity's six lines", "INTRO": "The opening's six pictures (the story, when the walk is off)", "QUESTIONS": "The questionnaire", "TEXT": "Words", "LINES": "The Noble's court: what the herald and the Noble say", "LOOKS": "The Nobles' looks (by station)", "HERALD": "The herald's look", "CHOICES": "Pronoun choices", "FORMS": "Pronoun words (he / she)"}},
	{"id": "start_numbers", "group": "numbers", "name": "The opening and a new climber's start: timing, what each answer gives", "when": "page",
		"tables": ["new_start/WHY", "city_walk/WALK", "opening/OPENING"], "kinds": ["number", "bool"], "names": {"WHY": "How you came to climb: crystals, renown boost", "WALK": "The walk to court: on (off: the six pictures), pace, reading time, the train, the lamps, townsfolk", "OPENING": "The opening's pictures: fade, tap delay, redraws a second, drifting specks, camera push"}},
	{"id": "rivals_words", "group": "words", "name": "Rival climbers", "when": "live",
		"tables": ["rivals/TEXT", "rivals/NAMES", "rivals/LINES", "rival/RIVAL_TEXT"], "kinds": ["text"],
		"names": {"TEXT": "Words", "NAMES": "Their names", "LINES": "What they say", "RIVAL_TEXT": "Words over them in a fight"}},
	{"id": "dining_words", "group": "words", "name": "The Dining car", "when": "page",
		"tables": ["dining/TEXT", "dining/LINES", "dining/RHYME", "dining/RUMORS", "dining/BETS"], "kinds": ["text"], "skip": ["id", "fact"],
		"names": {"TEXT": "Words", "LINES": "What the climbers say", "RHYME": "The counting rhyme (children chant it in the cities)", "RUMORS": "Rumors (each read from the game: the {blanks} are filled in)", "BETS": "Wagers"}},
	{"id": "stations_words", "group": "words", "name": "Stations, renown and titles", "when": "page",
		"tables": ["stations/STATIONS", "stations/STOPS", "stations/LESSONS", "stations/DRILLS", "stations/BRACKETS", "stations/MASTER", "stations/MASTER_LINES", "stations/MEDALS", "stations/TEXT",
			"renown/RANKS", "renown/RANK_OPENS", "renown/TITLES", "renown/TEXT", "titles/GROUPS", "titles/SOCIAL", "titles/TEXT", "travel/TEXT", "travel/TOURS"], "kinds": ["text"],
		"skip": ["rule", "of", "tower", "stops", "foes", "kind", "give", "state", "tips", "id", "point", "car", "stop"],
		"names": {"STATIONS": "Stations", "STOPS": "A station's stops", "LESSONS": "Training: the lessons", "DRILLS": "Training: the medal drills", "BRACKETS": "The tournament's brackets",
			"MASTER": "The tournament master", "MASTER_LINES": "What the tournament master says", "MEDALS": "Medals", "RANKS": "Renown ranks", "RANK_OPENS": "What each rank opens (words)",
			"TITLES": "Titles", "GROUPS": "Titles' benefits: the groups", "SOCIAL": "Titles' benefits (what each card says)",
			"TOURS": "The Entity's tours of the station and the train"}},
	{"id": "city_words", "group": "words", "name": "The cities: lore in what people say", "when": "live",
		"tables": ["city_lore/AURA", "city_lore/PERSUADE", "city_lore/TEXT", "mark_seal/TEXT", "fracture/TEXT"], "kinds": ["text"],
		"names": {"AURA": "How people speak to you by your aura's path and step ({they}, {them}... are your pronouns)", "PERSUADE": "Your home Noble's persuasion to stop climbing",
			"TEXT": "Words: passing as marked, found out, rumours; the seal on a faint mark; the Regard's glimpse and the guardian's charge"}},
	{"id": "noble_words", "group": "words", "name": "The Noble and contracts", "when": "page",
		"tables": ["noble/NOBLE", "noble/LINES", "noble/TEXT", "contracts/KINDS", "contracts/ITEMS", "contracts/TEXT", "contracts/ASK_TEXT"], "kinds": ["text"],
		"names": {"NOBLE": "The Noble (a placeholder name)", "LINES": "What the Noble says", "TEXT": "Words", "KINDS": "Contracts: their kinds", "ITEMS": "Things to retrieve"}},
	{"id": "training_words", "group": "words", "name": "Training, the Grace and the Tournament Manager", "when": "page",
		"tables": ["training/GRACE", "training/TIERS", "training/ADVANCED", "training/MARK", "training/TEXT",
			"tutorial/PHASES", "tutorial/PARTS", "tutorial/BOUTS", "tutorial/ROSTER", "tutorial/SAY", "tutorial/FEATS", "tutorial/TEXT", "training_floor/TEXT", "training_prop/PROP_TEXT", "training_rooms/FLOOR1", "training_rooms/GAUNTLET", "tournaments/MANAGER", "tournaments/LINES", "tournaments/LOCATIONS", "tournaments/TEXT"], "kinds": ["text"],
		"skip": ["kind", "give", "state", "tips", "essence", "partner", "layout", "hazard", "creatures", "starter", "prize", "foes", "lend", "dummies", "id", "hold", "step", "tip", "must", "rule", "weapon", "armor", "when", "arena", "from", "map", "bands", "exit", "passage", "puzzle", "spot", "marks"],
		"names": {"GRACE": "The Noble's Grace", "TIERS": "Advanced training's tiers", "PHASES": "The first tournament's phases and their steps", "BOUTS": "The final's bouts: what the herald calls", "ROSTER": "The final's six rivals (what they are)", "SAY": "The Entity's one line in each room",
			"FLOOR1": "The training floor's six rooms (their names)", "GAUNTLET": "The gauntlet's rooms (their names)", "PROP_TEXT": "The training floor's shield and bell", "FEATS": "The first tournament's feats",
			"ADVANCED": "Advanced training", "MARK": "Mark training", "TEXT": "Words", "MANAGER": "The Tournament Manager (a placeholder name)",
			"LINES": "What the Tournament Manager says", "LOCATIONS": "The Manager's locations", "PARTS": "The first tournament's steps, part by part (the Entity's word, its hint, the line at the top)"}},
	{"id": "shop_words", "group": "words", "name": "The shop's variety", "when": "page",
		"tables": ["shop/TEXT", "shop/TITLE_STOCK"], "kinds": ["text"],
		"skip": ["tilt", "item", "kind", "pool", "rank", "count", "short"],
		"names": {"TEXT": "Words", "TITLE_STOCK": "Titles that flavour the stock (the line on the rail)"}},
	{"id": "outfitter_words", "group": "words", "name": "The outfitter's upgrade tree", "when": "page",
		"tables": ["outfitter/NODES", "outfitter/BRANCHES", "outfitter/TEXT"], "kinds": ["text"],
		"skip": ["branch", "needs", "title", "id"],
		"names": {"NODES": "The tree's nodes: name, what it does, what he says", "BRANCHES": "The branches", "TEXT": "Words"}},
	# --- numbers ---
	{"id": "prices", "group": "numbers", "name": "Store prices", "when": "live",
		"tables": ["train/BASE_PRICE", "train/RARITY_PRICE", "train/SUPPLY_PRICE", "train/ANY_PRICE", "train/ANY_GOODS", "train/DEFAULT_PRICE", "train/SELL_SHARE", "train/WORN_SELL", "train/TODAY_ODDS"], "kinds": ["number"],
		"names": {"BASE_PRICE": "Base prices", "RARITY_PRICE": "Times by rarity", "SUPPLY_PRICE": "Supplies", "ANY_PRICE": "Paid in any essence", "ANY_GOODS": "Any essence pays (1 on, 0 off): supplies on his shelf; wares, his gear and charms and a fellow climber's",
			"DEFAULT_PRICE": "Price of anything else", "SELL_SHARE": "Share paid when selling", "WORN_SELL": "Share paid for worn gear", "TODAY_ODDS": "Today's special: rarity odds"}},
	{"id": "climb_pay", "group": "numbers", "name": "Climb pay", "when": "live",
		"tables": ["train/CLIMB_PAY"], "kinds": ["number"], "names": {"CLIMB_PAY": "Crystals a climb pays"}},
	{"id": "stash_room", "group": "numbers", "name": "The stash", "when": "page",
		"tables": ["train/CHEST_SIZE"], "kinds": ["number"], "names": {"CHEST_SIZE": "Pieces the stash holds"}},
	{"id": "growth", "group": "numbers", "name": "Mark growth and essence", "when": "live",
		"tables": ["profile/STEP_XP", "profile/AFFINITY_WEIGHT", "profile/OTHER_WEIGHT", "profile/STEP_RATE", "profile/NEW_MARK_SOAK", "profile/SOAK_RATE", "profile/MARK_FULL", "profile/FORMING_OTHERS",
			"profile/BODY_DRAG", "profile/FAINT_DEBT", "profile/PROVING_GROWTH", "profile/ATTRIBUTE_CAP", "profile/ATTRIBUTE_HALF", "profile/ATTRIBUTES", "essence/DROPS", "essence/ADDS", "towers/ESSENCE_BONUS", "mark_use/USE", "mark_use/BURN", "part_soak/SOAK", "part_soak/FADE", "part_soak/LEGS_GAP"], "kinds": ["number"],
		"names": {"SOAK": "What each body part does toward a new mark (soak, fill for casting)", "FADE": "Fading: repeats on a floor for half the soak", "LEGS_GAP": "Seconds between two leg soaks", "USE": "Growth by use (deepen, cost, trickle, other kinds)", "BURN": "Burns (dark climbs, depth lost, seconds to force)", "STEP_XP": "Depth for each step", "AFFINITY_WEIGHT": "Own-kind essence counts", "OTHER_WEIGHT": "Other essence counts", "STEP_RATE": "Step growth rate",
			"NEW_MARK_SOAK": "Soaked to take a new mark", "SOAK_RATE": "Soak rate", "MARK_FULL": "A mark is full at", "FORMING_OTHERS": "Parts not forming the next mark fill up to", "BODY_DRAG": "Slower growth as marks spread",
			"FAINT_DEBT": "A faint mark's extra essence", "PROVING_GROWTH": "Winning the Proving grows a mark", "ATTRIBUTE_CAP": "Attribute bonus at most", "ATTRIBUTE_HALF": "Density for half the bonus", "DROPS": "Essence monsters drop", "ADDS": "Share of a kill's essence an add pays (summoned, punished, horde, the Proving's)", "ESSENCE_BONUS": "Tower's essence every kill adds"}},
	{"id": "flow_numbers", "group": "numbers", "name": "Essence flow: the split, tinctures, earned marks", "when": "live",
		"tables": ["essence_flow/SPLIT", "essence_flow/OVERFLOW", "essence_flow/TINCTURE", "essence_flow/EARNED", "essence_flow/FALL_MARK", "essence_flow/STAIR_MARK"], "kinds": ["number"],
		"names": {"SPLIT": "The split at a stair (percent: body, marks, crystals)", "OVERFLOW": "What marks or Nodes can't take: share that condenses (the rest goes back to the well)", "TINCTURE": "Tinctures: essence, soak, craft cost, store kinds, chances",
			"EARNED": "Earned marks: the last floor, and when the Entity hints", "FALL_MARK": "A fall with a full part: chance of a faint mark", "STAIR_MARK": "A full part at a stair (or leaving the Proving): 1 in this many take their mark"}},
	{"id": "forcing_numbers", "group": "numbers", "name": "Forcing past full: cost, and the strain ladder", "when": "live",
		"tables": ["forcing/FORCE", "strain/LADDER", "strain/ADD", "strain/FADE", "strain/EFFECT"], "kinds": ["number"],
		"names": {"FORCE": "Forcing (cost x use-growth)", "LADDER": "Strain for Burned, Paralyzed, and the break (burnt out / cracked)", "ADD": "Strain an essence forced past full adds",
			"FADE": "Strain fading (a Strained part at a stair / a climb; seconds of rest, then easing a second for a technique's strain)", "EFFECT": "Strain's effects (slower refill, a crack's size, strain kept after, where an eruption leaves a Node)"}},
	{"id": "climber_numbers", "group": "numbers", "name": "The climber's core numbers", "when": "live",
		"tables": ["combat/CLIMBER", "combat/FOES"], "kinds": ["number"],
		"names": {"CLIMBER": "The climber: health, stamina, parry, roll", "FOES": "Every monster's attack"}},
	{"id": "bonds_numbers", "group": "numbers", "name": "Marks' spells (costs, damage, reach...)", "when": "live",
		"tables": ["bonds/BONDS", "bonds/PASSIVE_RANK_AT"], "kinds": ["number"], "skip": ["learn"], "names": {"BONDS": "Each bond's spells, step by step", "PASSIVE_RANK_AT": "The step each passive rank comes at"}},
	{"id": "ascent_numbers", "group": "numbers", "name": "Marks' steps 6 to 12 (upgrades, Zeniths)", "when": "live",
		"tables": ["mark_ascent/ASCENT"], "kinds": ["number"], "names": {"ASCENT": "Each mark's steps 6 to 12"}},
	{"id": "monsters", "group": "numbers", "name": "Monsters", "when": "floor",
		"tables": ["enemy/TYPES", "enemy/CHAMPION", "floors/MONSTERS", "floors/CURVE"], "kinds": ["number"], "skip": ["radius", "size", "from"],
		"names": {"TYPES": "Health, speed, damage", "CHAMPION": "Champions (times)", "MONSTERS": "How often they come", "CURVE": "Harder with height (per floor)"}},
	{"id": "bestiary_numbers", "group": "numbers", "name": "The Bestiary", "when": "page",
		"tables": ["bestiary/TIERS"], "kinds": ["number"],
		"names": {"TIERS": "Slayings for each tier (monsters, beasts): health, weakness, states"}},
	{"id": "items_numbers", "group": "numbers", "name": "Items and camps", "when": "live",
		"tables": ["items/ITEMS", "items/BELT", "items/CAMP", "items/CRYSTAL", "items/RECALL", "items/DROPS", "items/BREAK_SHARE", "lost/CACHE_CHANCE", "vessel/CAPACITY", "vessel/VAULT_CHANCE"], "kinds": ["number"],
		"names": {"DROPS": "Drops: essence instead of items, how rare the non-staples are, a tower's handy items", "BREAK_SHARE": "The belt into crystals at a survived climb's end (share of worth)"}},
	{"id": "entity_numbers", "group": "numbers", "name": "The Entity: how long its words stay in a climb", "when": "live",
		"tables": ["entity/TIMING"], "kinds": ["number"],
		"names": {"TIMING": "Seconds: a tip (base, per letter, least, most), a one-line tidbit (base, per letter), and how long a tidbit may wait"}},
	{"id": "wheel_numbers", "group": "numbers", "name": "The wheels (hold to choose, tap to use)", "when": "live",
		"tables": ["wheel/RULES"], "kinds": ["number"], "names": {"RULES": "The game's speed while a wheel is open (slow), and how long to hold (hold)"}},
	{"id": "gear_numbers", "group": "numbers", "name": "Gear and drops", "when": "live",
		"tables": ["gear/RARITIES", "gear/RARITY_ODDS", "gear/TOWER_DESIGN_WEIGHT", "gear/SAME_BASE_WEIGHT", "gear/PLAIN_NATURAL", "gear/GIFT_TRAIT", "gear/TRAITS", "gear/CAPS", "gear/WEAR", "gear/WEAR_BY", "gear/EMBER_BURN",
			"gear/WEAPON_DROP_WEIGHT", "gear/ARMOR", "gear/PIECES", "gear/NAMED", "gear/REGARDED_DROP"], "kinds": ["number"],
		"names": {"REGARDED_DROP": "A beast leaves its Regarded piece (chance)", "RARITY_ODDS": "Rarity odds by floor", "CAPS": "Bonus caps", "WEAR": "Wear", "WEAPON_DROP_WEIGHT": "Weapon drop weights", "PIECES": "Worn pieces", "NAMED": "Hand-made pieces (designs and relics)"}},
	{"id": "treasure_numbers", "group": "numbers", "name": "Treasure: worth, odds and where it's found", "when": "live",
		"tables": ["treasure/TREASURE", "treasure/ODDS", "treasure/FIND"], "kinds": ["number"],
		"names": {"TREASURE": "What each is worth to the outfitter (crystals)", "ODDS": "How rare by floor (weights)", "FIND": "Where it's found (chances)"}},
	{"id": "charms_numbers", "group": "numbers", "name": "Charms and bags", "when": "live",
		"tables": ["charms/USES", "charms/READ_WORDS", "charms/CHARGES", "charms/CRAFT", "charms/SHOP", "charms/LOOT", "charms/OLD_ITEMS", "gear/BAG"], "kinds": ["number"],
		"names": {"USES": "Charms' uses (how near, how far)", "READ_WORDS": "The mark reader's word bands", "CHARGES": "Charges (an off-hand piece's: how many, refill cost, numbers)", "CRAFT": "Crafting a charm (Rune Artist)",
			"SHOP": "Charms on the outfitter's rail", "LOOT": "Charms found in towers (chances)", "OLD_ITEMS": "Old consumables' refund", "BAG": "Bags: no bag, and when a big bag is heavy"}},
	{"id": "item_pool_numbers", "group": "numbers", "name": "Items and their essence (own pools)", "when": "live",
		"tables": ["item_pool/WEAPON", "item_pool/WEAR", "item_pool/EDGE", "item_pool/WEAR_FX", "item_pool/POWER", "item_pool/REGEN", "mark_use/READ"], "kinds": ["number"],
		"names": {"WEAPON": "Enchanted weapons' pools (uses, essence a use)", "WEAR": "Enchanted wearables' pools (uses, essence a use)", "EDGE": "A finisher's edge, by essence",
			"WEAR_FX": "A worn piece's power (numbers, wait)", "POWER": "Powering an item (hold, essence, how much harder)", "REGEN": "The tower's refill (seconds an essence)",
			"READ": "The mark reader at the stair (when it gives a reason)"}},
	{"id": "gear4_numbers", "group": "numbers", "name": "The off-hand, Summit Blades and deeds", "when": "live",
		"tables": ["offhand/USES", "offhand/RULES", "summit_blades/BLADES", "summit_blades/AWAKEN", "summit_blades/RULES", "deeds/DEEDS", "deeds/RULES"], "kinds": ["number"],
		"names": {"USES": "Off-hand pieces: strikes, blocks, wands", "RULES": "Rules", "BLADES": "Summit Blades' powers", "AWAKEN": "Awakening a Summit Blade (crystals a step)", "DEEDS": "Deeds: renown and how many"}},
	{"id": "weapons_numbers", "group": "numbers", "name": "Weapons", "when": "live",
		"tables": ["weapons/WEAPONS", "weapons/MEMORY", "weapons/ESSENCE_SHOT"], "kinds": ["number"],
		"names": {"ESSENCE_SHOT": "Essence shot (enchanted pistols)"}},
	{"id": "particles_numbers", "group": "numbers", "name": "Effects: sparks, embers and the lights of weapons and spells", "when": "live",
		"tables": ["particles/PRESETS", "particles/EFFECTS", "particles/WEAPON_LIGHT", "particles/SPELL_LIGHT", "particles/CAST_FLASH", "particles/SCAN"], "kinds": ["number"],
		"names": {"PRESETS": "Each kind of speck (count, speed, life, size, gravity...)", "EFFECTS": "Settings -> Effects: Low, Medium, High (how many, the cap)",
			"WEAPON_LIGHT": "An enchanted weapon's light and glow", "SPELL_LIGHT": "A spell's light as it flies or lasts", "CAST_FLASH": "The flash at the caster", "SCAN": "How often foes' specks are looked for"}},
	{"id": "anim_numbers", "group": "numbers", "name": "Motion: the climber's and foes' animation, shake, slow beat, ambient life", "when": "live",
		"tables": ["anim/DATA"], "kinds": ["number", "bool"],
		"names": {"DATA": "Walk bob, swings, rolls, hurt, heal, foes' breath and dissolve, the beasts' entrance and slow beat, screen shake, numbers, menus, the world"}},
	{"id": "bench_numbers", "group": "numbers", "name": "Workshop and vessel", "when": "live",
		"tables": ["bench/BREW", "bench/TEMPER", "bench/TEMPER_RARITY", "bench/TEMPER_DENSITY", "bench/INSCRIBE", "bench/PREMIUM", "vessel/BREW", "vessel/CORE", "vessel/OLD_RAW", "gear/CORE_RUNES"], "kinds": ["number"],
		"names": {"BREW": "Brewing costs (\"any\": crystals of any kind)", "TEMPER": "Tempering costs", "OLD_RAW": "Vessel: an old save's raw tower essence, crystallized at this rate", "CORE": "Vessel: a core rune lasts (floors)", "CORE_RUNES": "Core runes", "PREMIUM": RuneArtistName.NAME + "'s premium, the Rune Artist's (share of the materials; a fee for vessel work)"}},
	{"id": "rewards", "group": "numbers", "name": "Vaults, pockets and the Proving", "when": "floor",
		"tables": ["wings/REWARD", "wings/SECRET", "vaults/RULES", "portals/RULES", "pockets/RULES", "pockets/DOORWAYS", "pockets/WARDEN", "pockets/SCENARIOS", "proving/PRIZE", "proving/CAST_DOWN", "mirror/PRIZE"], "kinds": ["number"],
		"names": {"PRIZE": "Prizes", "DOORWAYS": "Pockets: how often a floor holds one (from which floor) and its ways in (hidden wall, pocket portal, sealed door, mirror)", "WARDEN": "The Warden's question: what a broken rule brings, its waves", "SCENARIOS": "Pocket scenarios (how often each, from which floor)", "SECRET": "Hidden walls and sealed doors (lean times, dust, outlines)"}},
	{"id": "traps", "group": "numbers", "name": "Traps", "when": "floor",
		"tables": ["traps/RULES", "traps/KINDS"], "kinds": ["number"], "skip": ["len"]},
	{"id": "floor_numbers", "group": "numbers", "name": "Floors: tasks, scenarios, rooms, cracked walls", "when": "floor",
		"tables": ["objectives/KINDS", "objectives/REWARD", "objectives/PUZZLE_WEIGHT", "scenarios/SCENARIOS", "scenarios/GRADES", "cracks/RULES",
			"room_rewards/RULES", "floor_styles/STYLES", "floors/OPTIONAL_PUZZLE", "floors/BRIDGE", "floors/CACHE", "tower_needs/DARK"], "kinds": ["number"],
		"names": {"CACHE": "A good room's essence cache", "KINDS": "The floor's tasks", "REWARD": "Unsealing the stair pays", "PUZZLE_WEIGHT": "How often a puzzle is the task",
			"SCENARIOS": "Scenario rooms", "GRADES": "What a grade pays", "STYLES": "How each tower builds its floors", "OPTIONAL_PUZZLE": "A puzzle with a vault when it isn't the task", "BRIDGE": "A bridge across the Chasm",
			"DARK": "Dark floors (from which floor, how far your light reaches)"}},
	{"id": "tower_wm_numbers", "group": "numbers", "name": "Towers: the Wyvern's forge and the Manticore's sands", "when": "floor",
		"tables": ["towers.wyvern_floor/RULES", "towers.wyvern_floor/HEAT", "towers.wyvern_floor/BARREL", "towers.wyvern_floor/FURNACE", "towers.wyvern_floor/FORGE",
			"towers.forge_golem/GOLEM", "towers.manticore_floor/SUN", "towers.manticore_floor/SHADE", "towers.manticore_floor/SAND", "towers.manticore_floor/SEAL",
			"towers.manticore_floor/SINK", "towers.burrower/BURROWER"], "kinds": ["number"],
		"names": {"RULES": "The forge: channels, cranks, furnaces, barrels", "HEAT": "Heat", "BARREL": "Water barrels", "FURNACE": "Stoke the Furnaces",
			"FORGE": "Hold the Forge", "GOLEM": "The forge golem", "SUN": "Sun", "SHADE": "Shade", "SAND": "Sand, pits and crumbling floor",
			"SEAL": "Wake the Sun Seals", "SINK": "The Sinking Court", "BURROWER": "The burrower"}},
	{"id": "kraken_gryphon_numbers", "group": "numbers", "name": "The Kraken's water and the Gryphon's heights", "when": "floor",
		"tables": ["towers.kraken_floor/WATER", "towers.gryphon_floor/VOIDS", "towers.gryphon_floor/GUST", "towers.deepfin/DEEPFIN", "towers.harrier/HARRIER"], "kinds": ["number"],
		"names": {"WATER": "The water", "VOIDS": "The drops", "GUST": "The wind", "DEEPFIN": "The deepfin", "HARRIER": "The harrier"}},
	{"id": "firebird_chimera_numbers", "group": "numbers", "name": "The Firebird's islands and the Thornwild", "when": "floor",
		"tables": ["towers.firebird_floor/RULES", "towers.firebird_floor/BRAZIER", "towers.chimera_floor/RULES", "towers.organic/MOUTH", "towers.creatures/RULES"], "kinds": ["number"],
		"names": {"RULES": "Rules (the Firebird's updrafts, bridges and storms; the Thornwild's thorns, brambles and pods; the ashwing and the briar)", "BRAZIER": "The Firebird's braziers: their light", "MOUTH": "Grown rooms' mouths"}},
	{"id": "brood_mfc_numbers", "group": "numbers", "name": "The Manticore's, the Firebird's and the Chimera's newer monsters", "when": "floor",
		"tables": ["towers.carrion/CARRION", "towers.basilisk/BASILISK", "towers.cairn/CAIRN", "towers.kindler/KINDLER", "towers.flamemoth/FLAMEMOTH",
			"towers.salamander/SALAMANDER", "towers.graftling/GRAFTLING", "towers.hydra/HYDRA", "towers.leafmantis/LEAFMANTIS"], "kinds": ["number"],
		"names": {"CARRION": "The carrion", "BASILISK": "The basilisk", "CAIRN": "The cairn", "KINDLER": "The kindler", "FLAMEMOTH": "Flamemoths",
			"SALAMANDER": "The salamander", "GRAFTLING": "The graftling", "HYDRA": "The hydra whelp", "LEAFMANTIS": "The leafmantis"}},
	{"id": "brood_mfc_words", "group": "words", "name": "The Manticore's, the Firebird's and the Chimera's newer monsters", "when": "live",
		"tables": ["towers.carrion/CARRION_TEXT", "towers.basilisk/BASILISK_TEXT", "towers.cairn/CAIRN_TEXT", "towers.kindler/KINDLER_TEXT", "towers.flamemoth/FLAMEMOTH_TEXT",
			"towers.salamander/SALAMANDER_TEXT", "towers.graftling/GRAFTLING_TEXT", "towers.graftling/GRAFTS", "towers.hydra/HYDRA_TEXT", "towers.leafmantis/LEAFMANTIS_TEXT"], "kinds": ["text"],
		"names": {"CARRION_TEXT": "The carrion", "BASILISK_TEXT": "The basilisk", "CAIRN_TEXT": "The cairn", "KINDLER_TEXT": "The kindler", "FLAMEMOTH_TEXT": "Flamemoths",
			"SALAMANDER_TEXT": "The salamander", "GRAFTLING_TEXT": "The graftling", "GRAFTS": "The part each monster gives a graftling", "HYDRA_TEXT": "The hydra whelp", "LEAFMANTIS_TEXT": "The leafmantis"}},
	{"id": "makers_numbers", "group": "numbers", "name": "The Makers", "when": "live",
		"tables": ["makers/FRAGMENT", "makers/REVEAL", "makers/GLIMPSE", "makers/INTERRUPT", "makers/PLEA_ODDS", "secret_bonds/BRIBE"], "kinds": ["number", "bool"]},
	{"id": "music_numbers", "group": "numbers", "name": "Music: each place's level, crossfades, when a climb turns tense", "when": "live",
		"tables": ["music/MOODS", "music/RULES"], "kinds": ["number"],
		"names": {"MOODS": "Each mood's level in dB (menu, calm, intense, boss, story)", "RULES": "Crossfades and danger (seconds, reach in pixels, monsters awake)"}},
	{"id": "story_numbers", "group": "numbers", "name": "The story's scenes: timing, the plea's effect on the Makers", "when": "live",
		"tables": ["story_scenes/REGARD", "story_scenes/PLEA", "story_scenes/AFTER"], "kinds": ["number"],
		"names": {"REGARD": "The Makers at the Regard: seconds", "PLEA": "The plea: how each answer moves each Maker's interest", "AFTER": "After the ending: how often greetings follow your choice"}},
	{"id": "sworn_numbers", "group": "numbers", "name": "The Sworn: the rescue and the Makers' errands", "when": "live",
		"tables": ["sworn/RESCUE", "sworn/SENDS"], "kinds": ["number"],
		"names": {"RESCUE": "The rescue (chance, health, seconds untouchable, reach)", "SENDS": "Errands (chance after a climb, floors, crystals paid)"}},
	{"id": "library_numbers", "group": "numbers", "name": "The library: forms, effects, variations, forks", "when": "live",
		"tables": ["library/FORMS", "library/EFFECTS", "library/VARIATIONS", "spells.gryphon/FORKS", "spells.kraken/FORKS", "spells.wyvern/FORKS",
			"spells.manticore/FORKS", "spells.firebird/FORKS", "spells.chimera/FORKS", "tree/SKIP_COST",
			"spells.unbound_forms/TREE", "spells.unbound_effects/ECHO_ACTS", "main/GRAFT_DROP", "spells.firebird/CRATER", "spells.chimera/AWAKE"], "kinds": ["number"], "skip": ["learn", "fork"],
		"names": {"FORMS": "Forms", "EFFECTS": "Effects", "VARIATIONS": "Variations", "FORKS": "Forks (a tower's marks)", "SKIP_COST": "Learning a passed side (crystal essence: base, per level)",
			"GRAFT_DROP": "Grafts slain monsters leave (Grafter: chance by grafts carried; seconds on the floor)", "CRATER": "Meteor's crater (its Apex)", "AWAKE": "Chimera Form's grafts that fire by themselves (its Apex)",
			"TREE": "The Unbound's capstones", "ECHO_ACTS": "Echoes: what each does"}},
	{"id": "dining_numbers", "group": "numbers", "name": "The Dining car", "when": "page",
		"tables": ["dining/RULES", "arena_car/SIZE"], "kinds": ["number"],
		"names": {"RULES": "Seats, wagers and odds, trades, gifts and duels", "SIZE": "The Arena car: its ring, benches and lamps"}},
	{"id": "rivals_numbers", "group": "numbers", "name": "Rival climbers", "when": "floor",
		"tables": ["rivals/RULES", "rivals/MEETINGS", "rival/ALLY", "reactions/SHARED"], "kinds": ["number"],
		"names": {"RULES": "How often, how strong, what each meeting gives and costs", "MEETINGS": "The meetings: how likely, from which floor",
			"ALLY": "Teamed up: how they fight", "SHARED": "A reaction shared with them (its second line's size)"}},
	{"id": "reactions_numbers", "group": "numbers", "name": "States, reactions and synergies", "when": "live",
		"tables": ["reactions/STATES", "reactions/REACTIONS", "reactions/RULES", "reactions/CLIMBER", "synergies/SYNERGIES", "synergies/TRAITS"], "kinds": ["number", "bool"],
		"skip": ["states", "consume", "bonds", "from", "event", "wards"],
		"names": {"STATES": "States: how long, how much", "REACTIONS": "Reactions: reach, damage, how soon again", "RULES": "Reactions: growth and chains",
			"CLIMBER": "Monsters giving the climber states (off unless enabled)", "SYNERGIES": "Named synergies", "TRAITS": "Lent traits (about a quarter strength)"}},
	{"id": "secret_numbers", "group": "numbers", "name": "Core essences and the aura", "when": "live",
		"tables": ["secret/STEPS", "core/CAP", "core/RATE", "core/ABSORB", "secret/GROWTH", "secret/REFUSE_HEALTH", "secret/UNDO_CAP"], "kinds": ["number"]},
	{"id": "unbound_numbers", "group": "numbers", "name": "The Unbound: their Nodes (waking, growing by use, attributes)", "when": "live",
		"tables": ["unbound/GROW_COST", "unbound/USE", "unbound/SEAL", "unbound/ATTR", "unbound/CONDENSE", "unbound/MINOR", "unbound/DRAIN", "raw_burst/RAW"], "kinds": ["number"]},
	{"id": "city_numbers", "group": "numbers", "name": "The cities: passing as marked, the Noble's persuasion, the Regard's glimpse", "when": "live",
		"tables": ["city_lore/PASSING", "city_lore/PERSUADE", "city_lore/AURA_CHANCE", "fracture/GLIMPSE"], "kinds": ["number"],
		"names": {"PASSING": "Passing as marked: the chance of being found out each visit, and what it costs", "PERSUADE": "The Noble's persuasion: how often, and how strong you must be (guardians beaten or renown rank)",
			"AURA_CHANCE": "How often a greeting follows your aura", "GLIMPSE": "The Regard's glimpse: seconds"}},
	{"id": "guardian_numbers", "group": "numbers", "name": "The guardians: what each lesson teaches the others", "when": "live",
		"tables": ["guardian_lessons/LEARN"], "kinds": ["number"]},
	{"id": "wild_numbers", "group": "numbers", "name": "Wild towers: storms, empowered monsters, richer finds, wild essence", "when": "floor",
		"tables": ["wild_towers/POWER", "wild_towers/REWARD", "wild_towers/STORM", "wild_towers/FEED"], "kinds": ["number"],
		"names": {"POWER": "Empowered monsters (times, and the most)", "REWARD": "Richer finds (times, and the most)", "STORM": "Storms", "FEED": "Wild essence for the Unbound"}},
	{"id": "stations_numbers", "group": "numbers", "name": "Stations, renown and titles", "when": "page",
		"tables": ["stations/LESSONS", "stations/LESSON_REWARD", "stations/DRILLS", "stations/BRACKETS", "stations/RELIC_CHANCE", "stations/REPEAT",
			"renown/RANKS", "renown/RANK_OPENS", "renown/CLIMB", "renown/TITLES", "titles/SOCIAL", "travel/FARE"], "kinds": ["number"],
		"skip": ["foes", "stops", "tips", "give"],
		"names": {"LESSONS": "Training's lessons: time and how many", "LESSON_REWARD": "Renown for finishing the lessons", "DRILLS": "Medal drills: time, medals, fee, renown",
			"BRACKETS": "Brackets: rank, fee, toughness, rounds, prizes", "RELIC_CHANCE": "A repeat bracket win gives a relic (chance)", "REPEAT": "A repeat win pays (share)",
			"RANKS": "Renown for each rank", "RANK_OPENS": "What each rank opens (numbers)", "CLIMB": "Renown a climb earns", "TITLES": "Titles: rank and deeds' numbers",
			"SOCIAL": "Titles' benefits: numbers", "FARE": "Train fare: crystals of any kind a stop"}},
	{"id": "training_numbers", "group": "numbers", "name": "Training, the Grace and the Tournament Manager", "when": "page",
		"tables": ["training/RATES", "training/USUAL", "training/SOAK_SHARE", "training/FIRST_RENOWN", "training/TIERS", "training/ADVANCED", "training/MARK",
			"tutorial/STARS", "tutorial/ROSTER", "tutorial/CASTERS", "training_floor/RULES", "training_arena/RULES", "training_prop/PROP_RULES", "tutorial/FEATS", "tutorial/REWARDS", "tutorial/HINT_AFTER", "tutorial/HINT_AGAIN", "tutorial/STEP_ESSENCE", "tournaments/ROTATION", "tournaments/BRACKET_CREATURES", "tournaments/ADVANCED_FROM", "tournaments/HAZARD", "tournaments/LAYOUTS"], "kinds": ["number"],
		"skip": ["foes", "tips", "give"],
		"names": {"RATES": "Training's essence: share of the usual, body only or not", "USUAL": "The usual essence of a lesson, and of a round won",
			"SOAK_SHARE": "Of what each body part did in training, the share kept toward the first mark", "FIRST_RENOWN": "The first tournament: renown for each rival beaten in its final, past your best",
			"STARS": "The first tournament's stars: hits for two, hits and seconds for three", "ROSTER": "The final's rivals: health, blows, wind-up (times the usual)", "PROP_RULES": "The training floor's bell: how much a blow rings it, how fast it fades",
			"CASTERS": "The gauntlet's marked casters at the stair: health, blows, wind-up", "FEATS": "The first tournament's feats: how many", "REWARDS": "The first tournament's rewards: what earns each", "TIERS": "Advanced training's tiers: title rank, fee, renown", "ADVANCED": "Advanced training: time and how many",
			"MARK": "Mark training: time and how many", "ROTATION": "Where the Tournament Manager goes (every so many climbs)", "BRACKET_CREATURES": "Creatures in a bracket's first round",
			"HINT_AFTER": "The first tournament: seconds on a step before the Entity's hint", "HINT_AGAIN": "...and between hints after that",
			"STEP_ESSENCE": "The first tournament: the usual essence a step done gives (the first time)", "RULES": "The first tournament's rooms and arena: falls, volleys, mist, the wand, the bank, the gate, the crowd, the pillars, the jets", "ADVANCED_FROM": "A location's prize comes with this bracket and up", "HAZARD": "Hazards: how many, how far in", "LAYOUTS": "The arenas' pillars"}},
	{"id": "contracts_numbers", "group": "numbers", "name": "Contracts", "when": "page",
		"tables": ["contracts/KINDS", "contracts/RULES", "contracts/ASK"], "kinds": ["number"],
		"names": {"KINDS": "Contracts: renown and crystals each pays", "RULES": "Contracts: offers, floors, how many"}},
	{"id": "shop_numbers", "group": "numbers", "name": "The shop's variety", "when": "page",
		"tables": ["shop/RANK_STOCK", "shop/SHELF_RANK", "shop/WEAPON_RANK", "shop/TITLE_STOCK"], "kinds": ["number"],
		"skip": ["name", "short", "line", "kind", "pool", "slots", "groups", "ids", "item"],
		"names": {"RANK_STOCK": "Stock for each rank (rail spaces, charms, chances, kinds)", "SHELF_RANK": "The rank that opens each supply",
			"WEAPON_RANK": "The rank a weapon starts to hang on the rail", "TITLE_STOCK": "Titles that flavour the stock: how much likelier"}},
	{"id": "outfitter_numbers", "group": "numbers", "name": "The outfitter's upgrade tree", "when": "page",
		"tables": ["outfitter/NODES", "outfitter/FX", "outfitter/STOCK_ODDS"], "kinds": ["number"],
		"skip": ["name", "desc", "say", "branch", "needs", "title", "belt"],
		"names": {"NODES": "The tree's nodes: the rank that opens each, its cost in crystals", "FX": "What the nodes do: discounts, shares, spaces, gifts",
			"STOCK_ODDS": "Better stock: today's piece odds"}},
	# --- colours ---
	{"id": "essence_colours", "group": "colours", "name": "Essences", "when": "live", "hook": "icons",
		"tables": ["essence/KINDS", "secret/KINDS"], "kinds": ["colour"]},
	{"id": "rarity_colours", "group": "colours", "name": "Rarities and items", "when": "live", "hook": "icons",
		"tables": ["gear/RARITIES", "items/ITEMS"], "kinds": ["colour"]},
	{"id": "menu_colours", "group": "colours", "name": "Menus and HUD", "when": "page", "hook": "ui",
		"tables": ["ui/GOLD", "ui/TEXT", "ui/DIM", "ui/FAINT", "ui/GILT", "ui/GILT_HI", "ui/GILT_DEEP", "ui/PERIWINKLE", "ui/VIOLET", "ui/BLOOD",
			"ui/VOID", "ui/STONE", "ui/STONE_2", "ui/STONE_3", "ui/LINE", "ui/LINE_HI", "ui/PANEL", "ui/PANEL_EDGE", "ui/MENU_PANEL",
			"ui/SLOT", "ui/SLOT_EDGE", "ui/SLOT_ON", "ui/BUTTON", "ui/BUTTON_HOVER", "ui/BUTTON_DOWN", "ui/SHADE",
			"ui/GOOD", "ui/BAD", "ui/HEALTH", "ui/STAMINA", "ui/ENTITY_BG", "ui/ENTITY_EDGE"], "kinds": ["colour"],
		"names": {"TEXT": "Text (parchment ink)", "DIM": "Dim text", "FAINT": "Faint text", "GOLD": "Gold (lettering)", "GILT": "Gilt (ornament)",
			"VOID": "Void (behind everything)", "SHADE": "Shade behind menus", "PANEL": "HUD panels", "MENU_PANEL": "Menu panels"}},
	{"id": "book_colours", "group": "colours", "name": "The climber's book", "when": "page",
		"tables": ["book/RIBBONS", "book/LEATHER", "book/PAGE", "book/PAGE_EDGE"], "kinds": ["colour"],
		"names": {"RIBBONS": "Its ribbons", "LEATHER": "Leather", "PAGE": "Pages", "PAGE_EDGE": "Page edges"}},
	{"id": "world_colours", "group": "colours", "name": "The world", "when": "floor",
		"tables": ["palette/VOID", "palette/FLOOR", "palette/FLOOR_LIGHT", "palette/FLOOR_GAP", "palette/MOSS", "palette/WALL_TOP", "palette/WALL_EDGE", "palette/WALL_FACE",
			"palette/TORCH", "palette/DOOR_WOOD", "palette/DOOR_IRON", "palette/DOOR_STONE", "palette/FOG_UNSEEN", "palette/PLAYER_LIGHT", "palette/STAIR_LIGHT",
			"palette/WARD_LIGHT", "palette/EYE_LIGHT", "palette/FIRE_LIGHT", "palette/OUTLINE", "palette/STEEL", "palette/WOOD", "palette/DANGER", "palette/VIGNETTE",
			"palette/WILD", "palette/WILD_HOT", "palette/WILD_TINT", "palette/WILD_TINT_K",
			"palette/HOLE_FLOOR", "palette/HOLE_FLOOR_LIGHT", "palette/HOLE_GAP", "palette/HOLE_DEPTH", "palette/HOLE_SHAFT", "palette/HOLE_SHAFT_DEEP", "palette/HOLE_RIM"],
		"kinds": ["colour", "number"], "names": {"VIGNETTE": "Darkened corners", "WILD": "A wild tower: its storms and sign", "WILD_HOT": "A wild tower: a storm's bright core", "WILD_TINT": "A wild tower: the tint on its stone", "WILD_TINT_K": "A wild tower: how strong that tint is","HOLE_FLOOR": "Hole: the floor below", "HOLE_FLOOR_LIGHT": "Hole: the floor below (light stones)",
			"HOLE_GAP": "Hole: gaps between the floor below's stones", "HOLE_DEPTH": "Hole: the depth over the floor below (how faint it is)", "HOLE_SHAFT": "Hole: its walls going down (top)", "HOLE_SHAFT_DEEP": "Hole: its walls going down (foot)", "HOLE_RIM": "Hole: the lit rim of the cut"}},
	{"id": "tower_colours", "group": "colours", "name": "Tower tints", "when": "floor",
		"tables": ["palette/TOWER_FOG", "palette/TOWER_TINT", "palette/HOLE_HAZE", "towers/TOWERS", "themes/THEMES"], "kinds": ["colour"],
		"names": {"TOWER_FOG": "Darkness", "TOWER_TINT": "Stone tint", "HOLE_HAZE": "Haze over the floor seen through a hole", "TOWERS": "Stone, ambient and torch", "THEMES": "Room tints"}},
	{"id": "kraken_gryphon_colours", "group": "colours", "name": "The Kraken's water and the Gryphon's heights", "when": "live",
		"tables": ["towers.kraken_floor/LOOK", "towers.gryphon_floor/LOOK"], "kinds": ["colour"], "names": {"LOOK": "How it looks"}},
	{"id": "firebird_colours", "group": "colours", "name": "The Firebird's rooms: braziers, obsidian, ash and feathers", "when": "floor",
		"tables": ["towers.firebird_floor/LOOK"], "kinds": ["colour"], "names": {"LOOK": "How it looks"}},
	{"id": "wyvern_colours", "group": "colours", "name": "The Wyvern's rooms: anvils, iron, slag and water", "when": "floor",
		"tables": ["towers.wyvern_floor/LOOK"], "kinds": ["colour"], "names": {"LOOK": "How it looks"}},
	{"id": "manticore_colours", "group": "colours", "name": "The Manticore's rooms: sandstone, awnings, palms and urns", "when": "floor",
		"tables": ["towers.manticore_floor/LOOK"], "kinds": ["colour"], "names": {"LOOK": "How it looks"}},
	{"id": "chimera_colours", "group": "colours", "name": "The Chimera's rooms: bark, toadstools, moss and glowworms", "when": "floor",
		"tables": ["towers.chimera_floor/LOOK"], "kinds": ["colour"], "names": {"LOOK": "How it looks"}},
	{"id": "monster_colours", "group": "colours", "name": "Monsters and traps", "when": "live",
		"tables": ["enemy/TYPES", "enemy/CHAMPION", "enemy/SHADE", "traps/KINDS"], "kinds": ["colour"], "names": {"KINDS": "Traps"}},
	{"id": "reactions_colours", "group": "colours", "name": "States, reactions and synergies", "when": "live",
		"tables": ["reactions/STATES", "reactions/REACTIONS", "synergies/SYNERGIES"], "kinds": ["colour"],
		"names": {"STATES": "States (the badges over a foe)", "REACTIONS": "Reactions (their word and light)", "SYNERGIES": "Named synergies"}},
	{"id": "particles_colours", "group": "colours", "name": "Sparks, embers and glints", "when": "live",
		"tables": ["particles/PRESETS"], "kinds": ["colour"], "names": {"PRESETS": "Each kind of speck"}},
	{"id": "anim_colours", "group": "colours", "name": "Motion", "when": "live",
		"tables": ["anim/DATA"], "kinds": ["colour"], "names": {"DATA": "A critical blow's number"}},
	{"id": "dining_colours", "group": "colours", "name": "The Dining car", "when": "page",
		"tables": ["arena_car/LOOK"], "kinds": ["colour"], "names": {"LOOK": "The Arena car's colours"}},
	{"id": "rival_colours", "group": "colours", "name": "Rival climbers", "when": "live",
		"tables": ["rival/RIVAL_LOOK"], "kinds": ["colour"], "names": {"RIVAL_LOOK": "Their light and the ring at their feet"}},
	{"id": "station_colours", "group": "colours", "name": "Stations and medals", "when": "page",
		"tables": ["stations/STATIONS", "stations/MEDALS"], "kinds": ["colour"], "names": {"STATIONS": "Stations' lamps", "MEDALS": "Medals"}},
	# --- appearance ---
	{"id": "looks", "group": "looks", "name": "Appearance options", "when": "page",
		"tables": ["appearance/OPTIONS", "appearance/ROWS", "appearance/TABS", "appearance/ACCENTS"], "kinds": ["text", "colour"], "names": {"OPTIONS": "Options", "ROWS": "Row names", "TABS": "Tabs", "ACCENTS": "Small things (scarf, metal, feather, face, headband, fur, runes)"}},
]

## Keys never offered anywhere: ids and names the code looks things up by.
const SKIP_KEYS := ["id", "group", "kind", "key", "sound", "hit_sound", "equip", "step", "icon", "slot", "part", "theme", "beast_kind",
	"summit", "floor", "feature", "door", "emblem", "trigger", "shape", "base", "rarity", "role", "flip",
	"shot_sound", "crack", "reload_sound", "load_sound", "blade_sound"]

## Friendlier names for common keys (the rest are written out from the key).
const KEY_NAMES := {"desc": "description", "dmg": "damage", "hp": "health", "more": "Archive text", "tip": "tip",
	"short": "short name", "color": "colour", "blurb": "description", "sub": "subtitle", "drop_weight": "drop weight"}

## Number bounds where the ten-times rule doesn't fit: by key name (whole
## key or its end): [lowest, highest, step].
const NUMBER_HINTS := {
	"chance": [0.0, 1.0, 0.01], "odds": [0.0, 100.0, 1.0], "share": [0.0, 1.0, 0.01], "keep": [0.0, 1.0, 0.01],
	"SELL_SHARE": [0.0, 1.0, 0.01], "BREAK_SHARE": [0.0, 1.0, 0.01], "WORN_SELL": [0.0, 1.0, 0.01], "MARK_FULL": [0.1, 1.0, 0.01], "VIGNETTE": [0.0, 1.0, 0.01],
	"ATTRIBUTE_CAP": [0.0, 1.0, 0.01], "roll_iframes": [0.0, 1.0, 0.01], "CHEST_SIZE": [8.0, 200.0, 1.0],
}

## Words that must never be in the game (CLAUDE.md): a warning, not a block.
const BANNED := ["attunement", "attunements", "spire", "spires", "trial", "trials", "judgment", "judgments", "judgement", "judgements", "mana"]

## Where the files are (tests point these elsewhere).
static var project_path := PROJECT_PATH
static var local_path := LOCAL_PATH
## -1: write the project file when run from the Godot editor; 0 / 1 to force (tests).
static var project_write := -1

## The changes from each file, and what's applied now.
static var project := {}  # res://data/overrides.json: path -> value (as kept in the file)
static var local := {}  # user://overrides.json
static var local_reset := []  # project changes put back to their default on this device
static var applied := {}  # path -> the value applied now
static var defaults := {}  # path -> the scripts' own value (kept the first time a path changes)
static var problems := []  # entries the files had that couldn't be applied (and why)
static var dirty := false  # changed since the last save
static var started := false
static var _scripts := {}  # file id -> Script
static var _index := []  # every editable field (built once): see fields()
static var _sections := {}  # id -> section


# --- startup ---------------------------------------------------------------------

## Reads both files and applies them (main.gd calls this first thing). Safe
## to call again: it starts from the scripts' own values each time.
static func startup() -> bool:
	if Engine.has_meta("sixfold_test") and local_path == LOCAL_PATH:
		local_path = TestRun.path("user://test_overrides.json")  # (tests never touch the real one)
	load_files()
	apply_effective()
	started = true
	dirty = false
	return true


static func load_files() -> void:
	problems.clear()
	project = _read(project_path).get("changes", {})
	var mine := _read(local_path)
	local = mine.get("changes", {})
	local_reset = mine.get("reset", [])


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text) if text.strip_edges() != "" else {}
	if not data is Dictionary:
		problems.append("%s isn't a changes file" % path)
		return {}
	if data.has("changes") and not data["changes"] is Dictionary:
		problems.append("%s: its changes aren't a list of paths" % path)
		return {}
	if data.has("reset") and not data["reset"] is Array:
		data["reset"] = []
	return data


## The changes in force: the project's, less those reset here, plus this device's.
static func effective() -> Dictionary:
	var out := {}
	for p in project:
		if not p in local_reset:
			out[p] = project[p]
	for p in local:
		out[p] = local[p]
	return out


## Puts every table back as the scripts have it, then applies the changes in force.
static func apply_effective() -> void:
	var eff := effective()
	for p in applied.keys():
		if not eff.has(p):
			_write(p, defaults[p])
	applied.clear()
	for p in eff:
		var r := _check(p, eff[p])
		if r["error"] != "":
			problems.append("%s: %s" % [p, r["error"]])
			continue
		_remember_default(p)
		_write(p, r["value"])
		applied[p] = r["value"]


# --- finding values ----------------------------------------------------------------

static func script_for(file: String) -> Script:
	if not _scripts.has(file):
		var path := _path_for(file)
		_scripts[file] = load(path) if path != "" else null
	return _scripts[file]


## Where a path's file name lives now (see the top): a plain name is looked
## for in each of scripts/' folders, a "folder.name" in that folder's new place.
const _FOLDERS := ["core", "world", "climb", "combat", "items", "growth", "draw", "train", "story", "tutorial", "ui", "dev"]
const _SUBFOLDERS := {"towers": "world/towers", "puzzles": "world/puzzles", "foes": "combat/foes", "spells": "growth/spells", "pieces": "items/pieces"}
const _RENAMED := {"wings": "world/secret_doorways"}


static func _path_for(file: String) -> String:
	var tries: Array = []
	if _RENAMED.has(file):
		tries.append(_RENAMED[file])
	elif "." in file:
		var folder := file.get_slice(".", 0)
		tries.append("%s/%s" % [_SUBFOLDERS.get(folder, folder), file.substr(folder.length() + 1).replace(".", "/")])
	else:
		for f in _FOLDERS:
			tries.append("%s/%s" % [f, file])
	for t in tries:
		var path := "res://scripts/%s.gd" % t
		if ResourceLoader.exists(path):
			return path
	return ""


## [container, key] for a path, or [] if it leads nowhere. A single value
## (a path of two parts) gives [script, name].
static func _locate(path: String) -> Array:
	var segs := path.split("/")
	if segs.size() < 2:
		return []
	var s := script_for(segs[0])
	if s == null or not _has_static(s, segs[1]):
		return []
	if segs.size() == 2:
		return [s, segs[1]]
	var c = s.get(segs[1])
	for i in range(2, segs.size()):
		var k = _key_in(c, segs[i])
		if k == null:
			return []
		if i == segs.size() - 1:
			return [c, k]
		c = c[k]
	return []


## A static var (not a const, which can't be changed) of that name.
static func _has_static(s: Script, name: String) -> bool:
	var k := "%s:%s" % [s.resource_path, name]
	if not _static_ok.has(k):
		_static_ok[k] = name in s and not s.get_script_constant_map().has(name)
	return _static_ok[k]


static var _static_ok := {}


## The key a path's part names in a table, or null.
static func _key_in(c, seg: String):
	if c is Array:
		if seg.is_valid_int() and int(seg) >= 0 and int(seg) < c.size():
			return int(seg)
		return null
	if c is Dictionary:
		if c.has(seg):
			return seg
		if seg.is_valid_int() and c.has(int(seg)):
			return int(seg)
	return null


## The value at a path now (null if there's none).
static func value(path: String):
	var at := _locate(path)
	if at.is_empty():
		return null
	if at[0] is Script:
		return at[0].get(at[1])
	return at[0][at[1]]


static func _write(path: String, v) -> void:
	var at := _locate(path)
	if at.is_empty():
		return
	if at[0] is Script:
		at[0].set(at[1], v)
	else:
		at[0][at[1]] = v


static func _remember_default(path: String) -> void:
	if not defaults.has(path):
		defaults[path] = value(path)


## The scripts' own value for a path.
static func default_of(path: String):
	return defaults[path] if defaults.has(path) else value(path)


static func is_changed(path: String) -> bool:
	return applied.has(path)


# --- checking a value ------------------------------------------------------------------

## The kind of an editable value: "text", "number", "colour", "bool", or ""
## (not editable: ids, lists, positions...).
static func kind_of(v) -> String:
	match typeof(v):
		TYPE_STRING:
			return "text" if is_words(v) else ""
		TYPE_INT, TYPE_FLOAT:
			return "number"
		TYPE_COLOR:
			return "colour"
		TYPE_BOOL:
			return "bool"
	return ""


## Words a player reads, not an id the code looks up ("draught", "fire_flask").
static func is_words(s: String) -> bool:
	if s.begins_with("res://") or s.strip_edges() == "":
		return false
	if _id_re == null:
		_id_re = RegEx.create_from_string("^[a-z0-9_]+$")
	return _id_re.search(s) == null


static var _id_re: RegEx


## Checks a new value for a path: {"value": the value to use, "error": ""}
## or {"error": why it's refused}. Numbers come back as the default's type
## (whole numbers stay whole) and within bounds; colours may be "#rrggbbaa".
static func _check(path: String, v) -> Dictionary:
	var f := field(path)
	if f.is_empty():
		return {"error": "not a field the editor knows"}
	var d = default_of(path)
	match f["kind"]:
		"text":
			if not v is String:
				return {"error": "needs words"}
			var want := placeholders(String(d))
			if placeholders(v) != want:
				return {"error": "keep the blanks %s as they are" % " ".join(want)}
			return {"value": v, "error": ""}
		"number":
			if not (v is int or v is float):
				if v is String and v.strip_edges().is_valid_float():
					v = float(v)
				else:
					return {"error": "needs a number"}
			if is_nan(float(v)) or is_inf(float(v)):
				return {"error": "needs a number"}
			var b := bounds(path)
			var x := clampf(float(v), b[0], b[1])
			if d is int:
				return {"value": int(round(x)), "error": ""}
			return {"value": x, "error": ""}
		"colour":
			if v is Color:
				return {"value": v, "error": ""}
			if v is String and Color.html_is_valid(v):
				return {"value": Color.html(v), "error": ""}
			return {"error": "needs a colour (#rrggbb)"}
		"bool":
			if v is bool:
				return {"value": v, "error": ""}
			return {"error": "needs on or off"}
	return {"error": "can't be edited"}


## The blanks code fills in a line of words (%d, %s, %.1f, %%...), in order.
static func placeholders(s: String) -> Array:
	var out: Array = []
	var re := RegEx.new()
	re.compile("%[-+ 0#]*[0-9]*(\\.[0-9]+)?[a-zA-Z%]")
	for m in re.search_all(s):
		out.append(m.get_string())
	return out


## A number's [lowest, highest, step].
static func bounds(path: String) -> Array:
	var segs := path.split("/")
	var key: String = segs[segs.size() - 1]
	var d = default_of(path)
	var df := float(d) if (d is int or d is float) else 0.0
	for k in NUMBER_HINTS:
		if key == k or key.ends_with("_" + k) or (key.ends_with(k) and key.length() > k.length() and k.length() > 4):
			var h: Array = NUMBER_HINTS[k]
			if df >= h[0] and df <= h[1]:
				return [h[0], h[1], 1.0 if d is int else h[2]]
	var lo := 0.0
	var hi := 0.0
	if df > 0.0:
		hi = df * 10.0
	elif df < 0.0:
		lo = df * 10.0
	else:
		hi = 10.0 if d is int else 1.0
	if d is int:
		hi = maxf(hi, 10.0)
		return [lo, hi, 1.0]
	var mag := maxf(absf(df), 0.0001)
	var step := 0.001 if mag < 0.1 else (0.01 if mag < 2.0 else (0.1 if mag < 20.0 else 1.0))
	return [lo, hi, step]


## Banned words found in a line (CLAUDE.md): the editor warns.
static func banned_in(s: String) -> Array:
	var found: Array = []
	var re := RegEx.new()
	re.compile("[A-Za-z]+")
	for m in re.search_all(s):
		var w := m.get_string().to_lower()
		if w in BANNED and not w in found:
			found.append(w)
	return found


# --- changing values ---------------------------------------------------------------------

## Changes a value (the editor's rows call this). "" if it's done, else why
## it was refused. Runs the section's refresh.
static func set_value(path: String, v) -> String:
	var r := _check(path, v)
	if r["error"] != "":
		return r["error"]
	var f := field(path)
	_remember_default(path)
	var nv = r["value"]
	var same := _same(nv, defaults[path])
	if writes_project():
		if same:
			project.erase(path)
		else:
			project[path] = to_json(nv)
		local.erase(path)
		local_reset.erase(path)
	else:
		if same:
			local.erase(path)
			if project.has(path) and not path in local_reset:
				local_reset.append(path)
		else:
			local[path] = to_json(nv)
			local_reset.erase(path)
	_write(path, nv)
	if f["kind"] == "text":
		_labels.clear()  # (a name may be in other fields' labels)
	if same:
		applied.erase(path)
	else:
		applied[path] = nv
	dirty = true
	refresh(f.get("section", ""))
	return ""


static func revert(path: String) -> void:
	if is_changed(path):
		set_value(path, default_of(path))


static func revert_all() -> void:
	for p in applied.keys():
		set_value(p, default_of(p))


static func _same(a, b) -> bool:
	if a is Color and b is Color:
		return a.is_equal_approx(b)
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a), float(b))
	return typeof(a) == typeof(b) and a == b


## How a value is kept in the file.
static func to_json(v):
	if v is Color:
		return "#" + v.to_html(true)
	return v


## After a change: refresh what was drawn once from the old value.
static func refresh(section_id: String) -> void:
	var sec: Dictionary = _sections.get(section_id, {})
	match sec.get("hook", ""):
		"icons":
			Art.clear_cache()
		"ui":
			Art.clear_cache()
			script_for("ui").set("_key_style", null)


# --- saving ---------------------------------------------------------------------------------

## Saves go to the project's file when run from the Godot editor, else to this device's.
static func writes_project() -> bool:
	if project_write >= 0:
		return project_write == 1
	return OS.has_feature("editor")


## Writes the changes. Returns the file written ("" if it failed).
static func save() -> String:
	var ok := false
	var where := ""
	if writes_project():
		# Every change in force goes into the project's file (this device's
		# too: changes pasted or tried here become the project's).
		project = {}
		for p in applied:
			project[p] = to_json(applied[p])
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(project_path.get_base_dir()))
		ok = _write_file(project_path, {"format": FORMAT, "changes": _sorted(project)})
		where = project_path
		if ok:
			local.clear()
			local_reset.clear()
			if FileAccess.file_exists(local_path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(local_path))  # (all in the project's file now)
	else:
		var data := {"format": FORMAT, "changes": _sorted(local)}
		if not local_reset.is_empty():
			data["reset"] = local_reset.duplicate()
		ok = _write_file(local_path, data)
		where = local_path
	if ok:
		dirty = false
	return where if ok else ""


static func _write_file(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t", false) + "\n")
	f.close()
	return true


static func _sorted(d: Dictionary) -> Dictionary:
	var keys := d.keys()
	keys.sort()
	var out := {}
	for k in keys:
		out[k] = d[k]
	return out


## Every change in force, as a changes file (Copy changes).
static func export_text() -> String:
	var out := {}
	for p in applied:
		out[p] = to_json(applied[p])
	return JSON.stringify({"format": FORMAT, "changes": _sorted(out)}, "\t", false)


## Paste changes: applies a changes file (or a bare list of paths and values).
## Returns {"done": n, "refused": ["path: why", ...], "error": "" or why
## nothing could be read}.
static func import_text(text: String) -> Dictionary:
	var data = JSON.parse_string(text.strip_edges()) if text.strip_edges() != "" else null
	if not data is Dictionary:
		return {"done": 0, "refused": [], "error": "That isn't a changes file (it should start with { )."}
	var changes = data.get("changes", data)
	if not changes is Dictionary:
		return {"done": 0, "refused": [], "error": "Its changes aren't a list of paths."}
	var done := 0
	var refused: Array = []
	for p in changes:
		if not p is String or p == "format":
			continue
		var why := set_value(p, changes[p])
		if why == "":
			done += 1
		else:
			refused.append("%s: %s" % [p, why])
	return {"done": done, "refused": refused, "error": ""}


# --- the fields ---------------------------------------------------------------------------

static func section(id: String) -> Dictionary:
	_build()
	return _sections.get(id, {})


static func sections_in(group: String) -> Array:
	return SECTIONS.filter(func(s): return s["group"] == group)


## Every editable field: {"path", "section", "table", "kind", "label"}.
static func fields() -> Array:
	_build()
	return _index


static func fields_in(section_id: String) -> Array:
	return fields().filter(func(f): return f["section"] == section_id)


## One field by path ({} if the editor doesn't offer it). A path that's in
## several sections (an item's name and its heal) is in the one for its kind.
static func field(path: String) -> Dictionary:
	_build()
	return _by_path.get(path, {})


static var _by_path := {}


static func _build() -> void:
	if not _index.is_empty():
		return
	for sec in SECTIONS:
		_sections[sec["id"]] = sec
		for t in sec["tables"]:
			var parts: PackedStringArray = t.split("/")
			var s := script_for(parts[0])
			if s == null or not _has_static(s, parts[1]):
				push_warning("data_registry: %s isn't a static var" % t)
				continue
			_walk(sec, t, s.get(parts[1]), SKIP_KEYS + sec.get("skip", []))


static func _walk(sec: Dictionary, path: String, v, skip: Array) -> void:
	if v is Dictionary:
		for k in v:
			if (k is String and (k in skip or "/" in k)) or not (k is String or k is int):
				continue
			_walk(sec, path + "/" + str(k), v[k], skip)
		return
	if v is Array:
		for i in v.size():
			_walk(sec, path + "/" + str(i), v[i], skip)
		return
	var kind := kind_of(v)
	if v is String and (path.ends_with("/history") or path.ends_with("/lore") or (path.begins_with("bestiary/BESTIARY/") and path.ends_with("/states"))):
		kind = "text"  # (a relic's history and a monster's lore start blank, still to be written)
	if kind == "" or not kind in sec["kinds"] or _by_path.has(path):
		return
	var f := {"path": path, "section": sec["id"], "kind": kind}
	_index.append(f)
	_by_path[path] = f


## A field's name, made from its table and keys: "Tips · Stairs · tip".
## (Kept until a name changes: names are in the labels.)
static func label(path: String) -> String:
	if _labels.has(path):
		return _labels[path]
	var segs := path.split("/")
	var f := field(path)
	var sec: Dictionary = _sections.get(f.get("section", ""), {})
	var names: Dictionary = sec.get("names", {})
	var out: Array = [names.get(segs[1], TABLE_NAMES.get(segs[1], _words(segs[1])))]
	var s := script_for(segs[0])
	var c = s.get(segs[1]) if s != null else null
	for i in range(2, segs.size()):
		var k = _key_in(c, segs[i])
		if k == null:
			break
		var child = c[k]
		var last := i == segs.size() - 1
		if not last and child is Dictionary and child.get("name") is String and is_words(child["name"]):
			out.append(child["name"])
		elif not last and child is Array and _array_name(child) != "":
			out.append(_array_name(child))
		elif last and c is Array and _array_name(c) != "":
			out.append(_slot_word(child))
		elif k is int:
			out.append("line %d" % (k + 1) if child is String else "#%d" % (k + 1))
		elif last:
			out.append(KEY_NAMES.get(k, _words(str(k)).to_lower()))
		else:
			out.append(KEY_NAMES.get(k, _words(str(k))))
		c = child
	var l := " · ".join(out)
	_labels[path] = l
	return l


static var _labels := {}

## Default names for tables (a section's "names" go first).
const TABLE_NAMES := {"TEXT": "Words", "NAMES": "Names", "TYPES": "Monsters", "KINDS": "Kinds"}


## A short list read as one thing ([id, "Name", colour]): its name. A list
## of lines isn't one (only one of its parts may be words).
static func _array_name(a: Array) -> String:
	if a.size() < 2 or a.size() > 4:
		return ""
	var name := ""
	for x in a:
		if x is String and is_words(x):
			if name != "":
				return ""
			name = x
		elif x is Array or x is Dictionary:
			return ""
	return name


static func _slot_word(v) -> String:
	match typeof(v):
		TYPE_COLOR:
			return "colour"
		TYPE_INT, TYPE_FLOAT:
			return "amount"
	return "name"


static func _words(key: String) -> String:
	var w := key.replace("_", " ").to_lower()
	return w.substr(0, 1).to_upper() + w.substr(1)


## When a field's change shows ("" at once).
static func when(path: String) -> String:
	return WHEN.get(when_id(path), "")


## "live", "page", "floor" or "restart": the field's own (WHEN_FIELDS), else its section's.
static func when_id(path: String) -> String:
	if WHEN_FIELDS.has(path):
		return WHEN_FIELDS[path]
	var sec: Dictionary = _sections.get(field(path).get("section", ""), {})
	return sec.get("when", "live")


## Fields read only once, as the game starts (main.gd sets the colour
## behind everything when it starts).
const WHEN_FIELDS := {"palette/VOID": "restart"}


## Fields whose path, name or value has all of the words searched for.
static func search(q: String, limit := 60) -> Array:
	var words := q.to_lower().split(" ", false)
	if words.is_empty():
		return []
	var out: Array = []
	for f in fields():
		var v = value(f["path"])
		var hay := ("%s %s %s" % [f["path"], label(f["path"]), str(v) if not v is Color else "#" + v.to_html(false)]).to_lower()
		var all := true
		for w in words:
			if hay.find(w) < 0:
				all = false
				break
		if all:
			out.append(f)
			if out.size() >= limit:
				break
	return out


## Every change in force: [{"path", "value", "default"}], in path order.
static func changes() -> Array:
	var keys := applied.keys()
	keys.sort()
	return keys.map(func(p): return {"path": p, "value": applied[p], "default": default_of(p)})


## A value as words, for lists and defaults.
static func show(v, most := 90) -> String:
	var s := ""
	if v is Color:
		s = "#" + v.to_html(v.a < 1.0)
	elif v is float:
		s = str(snappedf(v, 0.001))
	elif v is bool:
		s = "on" if v else "off"
	else:
		s = str(v)
	s = s.replace("\n", " ")
	return s if s.length() <= most else s.substr(0, most - 1) + "…"
