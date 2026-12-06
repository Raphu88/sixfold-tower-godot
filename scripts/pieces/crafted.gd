extends RefCounted
## HAND-MADE PIECES (the owner, 6 December: "Items should be hand crafted
## just like rooms were."). Every enchanted piece of gear is a design from
## this catalogue: a name, a look, its essence, its traits and what it does,
## all chosen by hand. Commons stay plain (no traits). Nothing rolls traits
## any more: a Fine, Rare or Masterwork find is one of these designs
## (gear.gd roll_gear), and a piece from an old save keeps the traits it
## rolled back then.
##
## Pure data: no preloads (gear.gd builds NAMED and NAMED_ORDER from this,
## so it must not load gear.gd back). gear.gd reads every key below.
##
## SETS, by sixes (SETS): melee 18, ranged 12, armour 12, and the seven
## other worn slots (helm, gloves, legs, boots, cloak, amulet, ring) 6
## each: 84 in all. The 30 old named relics (the Rare tower pieces, the
## Storied pieces and the beasts' Regarded pieces) are in it, keeping their
## ids, names, rules and rarities, so every old save's relic still loads.
## Every slot has Fine, Rare and Masterwork designs found in any tower, so a
## find of any rarity can always be a design.
##
## A design's keys:
##   base     the piece it is made on (weapons.gd WEAPONS, gear.gd ARMOR or
##            PIECES): its look, its slot and how it fights
##   rarity   fine, rare, masterwork, storied or regarded
##   kind     its essence (its pool, its weapon's edge or shot, its power)
##   name, short  its name, and the short one under its slot
##   desc     one line: its story, then exactly what it does besides its
##            traits (the card lists the traits after it)
##   traits   its traits, chosen by hand (gear.gd TRAITS: each fits the
##            slot, none twice), in place of rolled ones. Strength by
##            rarity, as a rolled piece's: a Fine design about one trait
##            (or a small fx in its place), Rare about two, Masterwork about
##            three; a ring or an amulet one fewer, as its base counts for
##            one. Storied and Regarded keep their old strength.
##   fx       its own rules (gear.gd WEAPON_RULES, WORN_RULES; a worn piece may also add
##            plain numbers, gear.gd EFFECT_ROWS keys). A relic's worn fx
##            take the place of its base's numbers; a new design's add to
##            them.
##   armor    chest numbers that replace its base's (gear.gd ARMOR)
##   tower    only found in that tower (a little likelier there:
##            gear.gd TOWER_DESIGN_WEIGHT)
##   beast    a Regarded piece: that tower's beast leaves it
##   power, pool, pool_refill, reads  a wearable's own power (item_pool.gd
##            WEAR_FX id), its pool's uses and what a use is worth, and
##            whether it reads your marks (item_pool.gd READER)
##   color    its colour (the icon and, where the base's look allows, the
##            climber)
##   motif    the small emblem on its icon, in its essence's colour (MOTIFS)
##   relic    true for the 30 old relics (they keep their old card words,
##            looks and rules)
##   history  a relic's story, for the owner to write (blank: not shown)
##   enchanted  false for a relic that isn't enchanted (the Lastbell)

## The emblems a design's icon can carry (gear.gd motif_into draws them).
const MOTIFS := ["gem", "rune", "wrap", "flame", "feather", "scale", "thorn", "wave", "star", "eye", "fang", "leaf"]

## How many designs each slot's set holds (by sixes).
const SETS := {"melee": 18, "ranged": 12, "armor": 12, "helm": 6, "gloves": 6, "legs": 6, "boots": 6, "cloak": 6, "amulet": 6, "ring": 6}

## Every design, in order: the 30 relics first (their old order), then the
## hand-made sets slot by slot.
const ORDER := ["stormstring", "coral_trident", "cinder_axe", "stinger_dagger", "sunsteel_blade", "thornmaul", "barnacle_mail", "wyvern_scaleplate",
	"watchers_helm", "quickhand_gloves", "phantom_treads", "emberkin_mantle", "heartstone", "spellweave_ring", "reavers_greatsword", "bastion_plate",
	"hollowmoon_bow", "rootbound_greaves", "wayfinders_pendant", "duelists_ring", "ashgrove_cane", "quietsteel", "lastbell_revolver", "emberlock",
	"stormtalon", "deepcoil_coat", "wyrmspine_mace", "spinecaster", "sunplume_mantle", "triune_fang",
	# melee
	"ferrymans_knife", "forgehand_hammer", "lamplighters_sword", "galecutter", "gaolers_flail", "sleetbite_axe", "bellfounders_mace", "verdant_cleaver",
	# ranged
	"fowlers_sling", "reedmarsh_bow", "dune_viper", "hearthwood_longbow", "watchmans_revolver", "skyreach_bow",
	# armour
	"shepherds_gambeson", "smugglers_jerkin", "pilgrims_robe", "bramblecoat", "ringwardens_hauberk", "tidecallers_robe", "sentinel_plate", "pearldiver_scale",
	# helm
	"chandlers_hood", "falconers_cap", "wellspring_cap", "forgeward_helm", "glasswatch_helm",
	# gloves
	"pitfighters_wraps", "fletchers_bracers", "fencers_gloves", "kilnhand_gauntlets", "razorknuckle_gloves",
	# legs
	"ploughmans_trousers", "couriers_leggings", "rivermail_leggings", "dunestrider_breeches", "anvilfoot_greaves",
	# boots
	"steeplejacks_boots", "mudlarks_waders", "cinderstep_boots", "tidewalker_slippers", "hushfoot_boots",
	# cloak
	"drovers_oilskin", "nightjar_cloak", "cutpurses_cloak", "ironfeather_cape",
	# amulet
	"houndmasters_fang", "kestrel_pendant", "gravediggers_bone", "brinewell_locket",
	# ring
	"anvil_band", "mossjade_ring", "cinderglass_ring", "bloodgarnet_ring",
]

static var DESIGNS := {
	# Rare tower pieces: only in their own tower.
	"stormstring": {"relic": true, "traits": ["quickdraw"], "base": "shortbow", "history": "", "rarity": "rare", "tower": "gryphon", "kind": "air", "name": "Stormstring", "short": "Stormstring",
		"desc": "a shortbow strung with storm-gut: a full draw also arcs to one more foe for half damage", "fx": {"arc": 0.5}},
	"coral_trident": {"relic": true, "traits": ["mending"], "base": "spear", "history": "", "rarity": "rare", "tower": "kraken", "kind": "water", "name": "Coral Trident", "short": "Trident",
		"desc": "a three-pronged spear of living coral: its hits slow foes by 25% for 1.5 s", "fx": {"chill": 1.5}},
	"cinder_axe": {"relic": true, "traits": ["embers"], "base": "axe", "history": "", "rarity": "rare", "tower": "wyvern", "kind": "fire", "name": "Cinder Axe", "short": "Cinder Axe",
		"desc": "an axe that never cools: its finisher leaves the floor burning for 2 s (it burns foes, not you)", "fx": {"cinder": 2.0}},
	"stinger_dagger": {"relic": true, "traits": ["riposte"], "base": "dagger", "history": "", "rarity": "rare", "tower": "manticore", "kind": "stone", "name": "Stinger Dagger", "short": "Stinger",
		"desc": "a dagger ground from a stinger: every hit poisons the foe a little more", "fx": {"venom": 1.0}},
	"sunsteel_blade": {"relic": true, "traits": ["zeal"], "base": "sword", "history": "", "rarity": "rare", "tower": "firebird", "kind": "fire", "name": "Sunsteel Blade", "short": "Sunsteel",
		"desc": "a sword with a warm, bright edge: each kill heals you 4", "fx": {"kill_heal": 4.0}},
	"thornmaul": {"relic": true, "traits": ["finishing"], "base": "war_hammer", "history": "", "rarity": "rare", "tower": "chimera", "kind": "blade", "name": "Thornmaul", "short": "Thornmaul",
		"desc": "a hammer bound in briars: a staggering finisher throws thorns at foes nearby for 6 each", "fx": {"thorn_burst": 6.0}},
	"barnacle_mail": {"relic": true, "traits": ["cleansing"], "base": "chain", "history": "", "rarity": "rare", "tower": "kraken", "kind": "water", "name": "Barnacle Mail", "short": "Barnacle",
		"desc": "chain mail crusted with shells: foes that strike you up close take 5", "fx": {"thorns": 5.0}, "color": Color(0.5, 0.66, 0.66)},
	"wyvern_scaleplate": {"relic": true, "traits": ["breath"], "base": "plate", "history": "", "rarity": "rare", "tower": "wyvern", "kind": "iron", "name": "Wyvern Scaleplate", "short": "Scaleplate",
		"desc": "plate of overlapping scales: 32% off a blow, with only chain mail's weight",
		"armor": {"reduce": 0.32, "roll_cost": 1.3, "roll_dist": 0.88, "regen": 0.87, "walk": 0.95}, "color": Color(0.62, 0.42, 0.36)},
	# Storied pieces: rare finds from floor 7 up, each with its own story.
	"watchers_helm": {"relic": true, "traits": ["calm"], "base": "iron_helm", "history": "", "rarity": "storied", "kind": "iron", "name": "Watcher's Helm", "short": "Watcher's",
		"desc": "a helm with a narrow slit: foes you parry take 20% more damage from you for 3 s; +6 health", "fx": {"health": 6.0, "watch": 0.2},
		"color": Color(0.62, 0.66, 0.8)},
	"quickhand_gloves": {"relic": true, "traits": ["finishing"], "base": "leather_gloves", "history": "", "rarity": "storied", "kind": "blade", "name": "Quickhand Gloves", "short": "Quickhand",
		"desc": "thin gloves stained dark: each kill fills your hand's mark by 5% of its pool; strikes hit 3% harder", "fx": {"strike": 0.03, "kill_fill": 0.05},
		"color": Color(0.42, 0.2, 0.24)},
	"phantom_treads": {"relic": true, "traits": ["shadows"], "base": "soft_boots", "history": "", "rarity": "storied", "kind": "air", "name": "Phantom Treads", "short": "Phantom",
		"desc": "boots that leave no prints: a dodge quickens your walk by 20% for 2 s, and a roll keeps you untouchable a moment longer",
		"fx": {"dodge_haste": 0.2, "iframe": 0.05}, "color": Color(0.7, 0.78, 0.86)},
	"emberkin_mantle": {"relic": true, "traits": ["lantern"], "base": "travel_cloak", "history": "", "rarity": "storied", "kind": "fire", "name": "Emberkin Mantle", "short": "Emberkin",
		"desc": "a cloak that smoulders at the hem: once a floor, falling below a fifth of your health heals 25 over 2 s", "fx": {"ember_mend": 25.0},
		"color": Color(0.7, 0.3, 0.18)},
	"heartstone": {"relic": true, "traits": ["mending"], "base": "bone_charm", "history": "", "rarity": "storied", "kind": "stone", "name": "Heartstone", "short": "Heartstone",
		"desc": "a stone that beats: +16 health, and you regain 1 health every 3 s while no monster has noticed you", "fx": {"health": 16.0, "still_mend": 1.0},
		"color": Color(0.85, 0.35, 0.35)},
	"spellweave_ring": {"relic": true, "traits": ["kindling"], "base": "garnet_ring", "history": "", "rarity": "storied", "kind": "fire", "name": "Spellweave Ring", "short": "Spellweave",
		"desc": "a ring of three braided wires: every third spell you cast costs nothing", "fx": {"spellweave": 3.0}, "color": Color(0.85, 0.55, 0.95)},
	"reavers_greatsword": {"relic": true, "traits": ["edges"], "base": "greatsword", "history": "", "rarity": "storied", "kind": "blade", "name": "Reaver's Greatsword", "short": "Reaver's",
		"desc": "a notched greatsword: kills restore 4 health and 4 essence to your hand's mark", "fx": {"kill_heal": 4.0, "kill_mark": 4.0}},
	"bastion_plate": {"relic": true, "traits": ["vigor"], "base": "plate", "history": "", "rarity": "storied", "kind": "iron", "name": "Bastion Plate", "short": "Bastion",
		"desc": "old, dented plate: once a floor, falling below 30% health raises a 30-point barrier for 6 s", "fx": {"bastion": 30.0},
		"color": Color(0.74, 0.7, 0.6)},
	"hollowmoon_bow": {"relic": true, "traits": ["well"], "base": "longbow", "history": "", "rarity": "storied", "kind": "water", "name": "Hollowmoon Bow", "short": "Hollowmoon",
		"desc": "a pale bow bent like a new moon: a full draw that hits pours 4 essence into your hand's mark", "fx": {"draw_mark": 4.0},
		"color": Color(0.78, 0.84, 0.95)},
	"rootbound_greaves": {"relic": true, "traits": ["footing"], "base": "plated_greaves", "history": "", "rarity": "storied", "kind": "stone", "name": "Rootbound Greaves", "short": "Rootbound",
		"desc": "greaves grown through with living root: 5% damage taken off and +8 health; while you stand still, blows hurt 25% less",
		"fx": {"reduce": 0.05, "health": 8.0, "still_guard": 0.25}, "color": Color(0.52, 0.44, 0.32)},
	"wayfinders_pendant": {"relic": true, "traits": ["second_wind"], "base": "sunstone_pendant", "history": "", "rarity": "storied", "kind": "air", "name": "Wayfinder's Pendant", "short": "Wayfinder",
		"desc": "a compass whose needle points at what is hidden: secret walls and hidden traps near you glint; your light reaches 15% farther",
		"fx": {"seek": 220.0, "light": 0.15}, "color": Color(0.5, 0.78, 0.95)},
	"duelists_ring": {"relic": true, "traits": ["grace"], "base": "silver_ring", "history": "", "rarity": "storied", "kind": "blade", "name": "Duelist's Ring", "short": "Duelist's",
		"desc": "a ring worn smooth by a duelist's thumb: the parry window is 10% longer, and every parry gives back 15 more stamina",
		"fx": {"parry": 0.10, "parry_sta": 15.0}, "color": Color(0.88, 0.3, 0.32)},
	"ashgrove_cane": {"relic": true, "traits": ["mending"], "base": "cane", "history": "", "rarity": "storied", "kind": "stone", "name": "Ashgrove Cane", "short": "Ashgrove",
		"desc": "a cane of pale ash, its knob worn bright: a perfect parry with it staggers every foe near you for a moment", "fx": {"quell": 0.8},
		"color": Color(0.86, 0.8, 0.66)},
	"quietsteel": {"relic": true, "traits": ["riposte"], "base": "sword_cane", "history": "", "rarity": "storied", "kind": "blade", "name": "Quietsteel", "short": "Quietsteel",
		"desc": "a sword-cane whose blade comes out without a whisper: its drawn finisher poisons every foe it cuts", "fx": {"draw_venom": 3.0},
		"color": Color(0.32, 0.3, 0.36)},
	"lastbell_revolver": {"relic": true, "traits": [], "base": "revolver", "history": "", "rarity": "storied", "kind": "iron", "enchanted": false, "name": "Lastbell Revolver", "short": "Lastbell",
		"desc": "an old, plain revolver, not enchanted: it reloads like any other, but the last shot in the cylinder hits twice as hard", "fx": {"last_shot": 1.0},
		"color": Color(0.7, 0.56, 0.32)},
	"emberlock": {"relic": true, "traits": ["embers"], "base": "flintlock", "history": "", "rarity": "storied", "kind": "fire", "name": "Emberlock", "short": "Emberlock",
		"desc": "a flintlock whose pan never goes cold: it fires fire shot, and a kill with it fills its chamber at once", "fx": {"kill_load": 1.0},
		"color": Color(0.72, 0.34, 0.2)},
	# Regarded pieces: each tower's beast's own weapon or armour, left where it
	# falls (REGARDED_DROP). Four traits besides its rule; never wears.
	"stormtalon": {"relic": true, "traits": ["hunt", "quickdraw", "shadows", "second_wind"], "base": "longbow", "history": "", "rarity": "regarded", "beast": "gryphon", "kind": "air", "name": "Stormtalon", "short": "Stormtalon",
		"desc": "the Gryphon's own bow, strung with its storm: a full draw flies faster and hits harder, and arcs on to two more foes for 60%",
		"fx": {"gale": 1.6, "arc": 0.6, "arcs": 2.0}, "color": Color(0.62, 0.8, 1.0)},
	"deepcoil_coat": {"relic": true, "traits": ["vigor", "breath", "cleansing", "thorns"], "base": "leather", "history": "", "rarity": "regarded", "beast": "kraken", "kind": "water", "name": "Deepcoil Coat", "short": "Deepcoil",
		"desc": "the Kraken's own hide, cured dark: 24% off a blow with leather's lightness; foes that strike you up close are gripped and slowed; once a floor, falling below half health bursts a cloud of ink that hides you",
		"armor": {"reduce": 0.24, "roll_cost": 1.1, "roll_dist": 0.96, "regen": 0.96, "walk": 0.99}, "fx": {"grasp": 2.0, "ink": 5.0},
		"color": Color(0.24, 0.42, 0.5)},
	"wyrmspine_mace": {"relic": true, "traits": ["edges", "finishing", "mending", "zeal"], "base": "mace", "history": "", "rarity": "regarded", "beast": "wyvern", "kind": "iron", "name": "Wyrmspine Mace", "short": "Wyrmspine",
		"desc": "the Wyvern's own spine, set on a haft: a heavy blow cracks the floor, and the foes near the one you hit take 12 and stagger",
		"fx": {"quake": 12.0}, "color": Color(0.86, 0.8, 0.66)},
	"spinecaster": {"relic": true, "traits": ["venom", "hunt", "quickdraw", "mending"], "base": "crossbow", "history": "", "rarity": "regarded", "beast": "manticore", "kind": "stone", "name": "Spinecaster", "short": "Spinecaster",
		"desc": "the Manticore's own tail, strung as a crossbow: each bolt looses two barbs beside it (half damage), and every barb poisons",
		"fx": {"volley": 2.0, "venom_shot": 2.0}, "color": Color(0.78, 0.5, 0.3)},
	"sunplume_mantle": {"relic": true, "traits": ["vigor", "breath", "lantern", "striding"], "base": "travel_cloak", "history": "", "rarity": "regarded", "beast": "firebird", "kind": "fire", "name": "Sunplume Mantle", "short": "Sunplume",
		"desc": "a cloak of the Firebird's own plumes: once a climb, a blow that would fell you bursts you into flame and you rise with 40% of your health; poison and burning floor hurt 25% less",
		"fx": {"rebirth": 0.4, "ailment": 0.25}, "color": Color(0.95, 0.46, 0.2)},
	"triune_fang": {"relic": true, "traits": ["edges", "riposte", "finishing", "venom"], "base": "greatsword", "history": "", "rarity": "regarded", "beast": "chimera", "kind": "blade", "name": "Triune Fang", "short": "Triune",
		"desc": "the Chimera's own fang, three heads on one hilt: its strikes take turns between them; the lion's hits 30% harder, the goat's staggers, the serpent's poisons",
		"fx": {"triune": 0.3}, "color": Color(0.86, 0.68, 0.4)},
	# --- MELEE (18: ten relics, eight hand-made) ---
	"ferrymans_knife": {"base": "dagger", "rarity": "fine", "kind": "water", "name": "Ferryman's Knife", "short": "Ferryman's", "traits": [],
		"desc": "a ferryman's knife, salt-pitted and keen: its hits slow foes by 25% for 0.8 s", "fx": {"chill": 0.8},
		"color": Color(0.7, 0.84, 0.9), "motif": "wave"},
	"forgehand_hammer": {"base": "war_hammer", "rarity": "fine", "kind": "iron", "tower": "wyvern", "name": "Forgehand Hammer", "short": "Forgehand", "traits": ["finishing"],
		"desc": "a forge-hand's hammer, still warm from the anvil: its iron edge drives a finished foe back",
		"color": Color(0.62, 0.58, 0.56), "motif": "rune"},
	"lamplighters_sword": {"base": "sword", "rarity": "fine", "kind": "fire", "name": "Lamplighter's Sword", "short": "Lamplighter's", "traits": ["zeal"],
		"desc": "a lamplighter's sword, its grip wound with old wick: its fire edge sets a finished foe burning",
		"color": Color(0.92, 0.8, 0.62), "motif": "flame"},
	"galecutter": {"base": "rapier", "rarity": "rare", "kind": "air", "tower": "gryphon", "name": "Galecutter", "short": "Galecutter", "traits": ["riposte"],
		"desc": "a rapier as light as a gull's wing: a perfect parry with it staggers every foe near you for a moment", "fx": {"quell": 0.5},
		"color": Color(0.84, 0.9, 0.98), "motif": "feather"},
	"gaolers_flail": {"base": "flail", "rarity": "rare", "kind": "iron", "name": "Gaoler's Flail", "short": "Gaoler's", "traits": ["finishing"],
		"desc": "a gaoler's flail, its chain from a broken cell door: each kill puts 2 essence into your hand's mark", "fx": {"kill_mark": 2.0},
		"color": Color(0.54, 0.56, 0.62), "motif": "eye"},
	"sleetbite_axe": {"base": "axe", "rarity": "rare", "kind": "water", "name": "Sleetbite Axe", "short": "Sleetbite", "traits": ["edges"],
		"desc": "an axe quenched in a winter well: its hits slow foes by 25% for 1 s", "fx": {"chill": 1.0},
		"color": Color(0.74, 0.86, 0.96), "motif": "star"},
	"bellfounders_mace": {"base": "mace", "rarity": "masterwork", "kind": "iron", "name": "Bellfounder's Mace", "short": "Bellfounder's", "traits": ["edges", "finishing"],
		"desc": "a mace cast by a bellfounder that rings as it lands: a heavy blow shakes the foes near the one you hit, 5 each, and staggers them", "fx": {"quake": 5.0},
		"color": Color(0.84, 0.62, 0.34), "motif": "gem"},
	"verdant_cleaver": {"base": "greatsword", "rarity": "masterwork", "kind": "blade", "tower": "chimera", "name": "Verdant Cleaver", "short": "Verdant", "traits": ["edges", "venom"],
		"desc": "a greatsword grown, not forged, its edge a living thorn: each kill heals you 3", "fx": {"kill_heal": 3.0},
		"color": Color(0.64, 0.82, 0.52), "motif": "thorn"},
	# --- RANGED (12: six relics, six hand-made) ---
	"fowlers_sling": {"base": "sling", "rarity": "fine", "kind": "air", "name": "Fowler's Sling", "short": "Fowler's", "traits": ["shadows"],
		"desc": "a fowler's sling of plaited sinew, quiet to whirl: a full whirl looses an air shot that flies faster and farther",
		"color": Color(0.74, 0.64, 0.46), "motif": "feather"},
	"reedmarsh_bow": {"base": "shortbow", "rarity": "fine", "kind": "water", "name": "Reedmarsh Bow", "short": "Reedmarsh", "traits": [],
		"desc": "a shortbow of marsh reed bound in green cord: a full draw that hits pours 2 essence into your hand's mark", "fx": {"draw_mark": 2.0},
		"color": Color(0.62, 0.74, 0.5), "motif": "leaf"},
	"dune_viper": {"base": "crossbow", "rarity": "rare", "kind": "stone", "tower": "manticore", "name": "Dune Viper", "short": "Dune Viper", "traits": ["hunt"],
		"desc": "a crossbow with a stock of desert horn: every bolt that hits poisons the foe", "fx": {"venom_shot": 1.0},
		"color": Color(0.82, 0.66, 0.44), "motif": "fang"},
	"hearthwood_longbow": {"base": "longbow", "rarity": "rare", "kind": "fire", "name": "Hearthwood Longbow", "short": "Hearthwood", "traits": ["embers"],
		"desc": "a longbow of yew dried over a hearth for a winter: each kill heals you 3", "fx": {"kill_heal": 3.0},
		"color": Color(0.68, 0.38, 0.24), "motif": "flame"},
	"watchmans_revolver": {"base": "revolver", "rarity": "masterwork", "kind": "iron", "name": "Watchman's Revolver", "short": "Watchman's", "traits": ["quickdraw", "second_wind"],
		"desc": "a city watch's revolver, a gate engraved on its cylinder: the last shot in the cylinder hits 50% harder", "fx": {"last_shot": 0.5},
		"color": Color(0.58, 0.52, 0.48), "motif": "eye"},
	"skyreach_bow": {"base": "longbow", "rarity": "masterwork", "kind": "air", "tower": "gryphon", "name": "Skyreach Bow", "short": "Skyreach", "traits": ["quickdraw", "hunt"],
		"desc": "a longbow strung with a moulted gryphon pinion: a full draw also arcs to one more foe for 40%", "fx": {"arc": 0.4},
		"color": Color(0.86, 0.9, 0.96), "motif": "star"},
	# --- ARMOUR (12: four relics, eight hand-made) ---
	"shepherds_gambeson": {"base": "padded", "rarity": "fine", "kind": "stone", "name": "Shepherd's Gambeson", "short": "Shepherd's", "traits": ["vigor"],
		"desc": "a shepherd's quilted coat, stuffed with fleece and patience: its stone skin halves a hard blow",
		"color": Color(0.8, 0.74, 0.6), "motif": "wrap"},
	"smugglers_jerkin": {"base": "leather", "rarity": "fine", "kind": "air", "name": "Smuggler's Jerkin", "short": "Smuggler's", "traits": ["breath"],
		"desc": "a smuggler's jerkin cut for running, all hidden pockets: a roll throws off a gust",
		"color": Color(0.4, 0.33, 0.28), "motif": "feather"},
	"pilgrims_robe": {"base": "robe", "rarity": "fine", "kind": "fire", "name": "Pilgrim's Robe", "short": "Pilgrim's", "traits": ["lantern"],
		"desc": "a pilgrim's robe, its hem singed by shrine candles: a foe that strikes you up close catches fire",
		"color": Color(0.62, 0.36, 0.3), "motif": "flame"},
	"bramblecoat": {"base": "leather", "rarity": "rare", "kind": "blade", "tower": "chimera", "name": "Bramblecoat", "short": "Bramblecoat", "traits": ["thorns", "cleansing"],
		"desc": "a leather coat sewn through with living bramble: a parry sends a ring of blades into the foes round you",
		"color": Color(0.38, 0.44, 0.27), "motif": "thorn"},
	"ringwardens_hauberk": {"base": "chain", "rarity": "rare", "kind": "iron", "name": "Ringwarden's Hauberk", "short": "Ringwarden's", "traits": ["breath"],
		"desc": "a hauberk of riveted double rings: 29% off a blow, with only chain mail's weight",
		"armor": {"reduce": 0.29}, "color": Color(0.6, 0.64, 0.72), "motif": "rune"},
	"tidecallers_robe": {"base": "robe", "rarity": "rare", "kind": "water", "name": "Tidecaller's Robe", "short": "Tidecaller's", "traits": ["cleansing", "vigor"],
		"desc": "a robe embroidered with tide charts: it reads your marks (how near each is to its next step), and a ripple heals you when you're struck low",
		"reads": true, "color": Color(0.28, 0.44, 0.62), "motif": "eye"},
	"sentinel_plate": {"base": "plate", "rarity": "masterwork", "kind": "stone", "name": "Sentinel Plate", "short": "Sentinel", "traits": ["vigor", "second_wind"],
		"desc": "plate forged for a gate's last guard: while you stand still, blows hurt 15% less", "fx": {"still_guard": 0.15},
		"color": Color(0.72, 0.7, 0.64), "motif": "gem"},
	"pearldiver_scale": {"base": "scale", "rarity": "masterwork", "kind": "water", "tower": "kraken", "name": "Pearldiver's Scale", "short": "Pearldiver's", "traits": ["breath", "cleansing"],
		"desc": "scale mail of nacre plates, made for the drowned halls: water doesn't slow you", "fx": {"wade": true},
		"color": Color(0.76, 0.84, 0.86), "motif": "scale"},
	# --- HELM (6: one relic, five hand-made) ---
	"chandlers_hood": {"base": "cloth_hood", "rarity": "fine", "kind": "fire", "name": "Chandler's Hood", "short": "Chandler's", "traits": ["kindling"],
		"desc": "a hood a chandler wore over the wax vats, singed at the brow: a foe that strikes you up close catches fire",
		"color": Color(0.5, 0.34, 0.28), "motif": "flame"},
	"falconers_cap": {"base": "feathered_cap", "rarity": "fine", "kind": "air", "name": "Falconer's Cap", "short": "Falconer's", "traits": ["hunt"],
		"desc": "a falconer's cap with a jess still tied to it: a roll throws off a gust",
		"color": Color(0.52, 0.48, 0.36), "motif": "feather"},
	"wellspring_cap": {"base": "leather_cap", "rarity": "rare", "kind": "water", "name": "Wellspring Cap", "short": "Wellspring", "traits": ["well", "calm"],
		"desc": "a cap lined with river silk, cool as a well: it reads your marks (how near each is to its next step)",
		"color": Color(0.32, 0.48, 0.58), "motif": "wave"},
	"forgeward_helm": {"base": "miners_helm", "rarity": "rare", "kind": "iron", "tower": "wyvern", "name": "Forgeward Helm", "short": "Forgeward", "traits": ["vigor", "zeal"],
		"desc": "a forge-worker's brass helm with a sooted visor: it braces you against a blow that would knock you back",
		"color": Color(0.66, 0.52, 0.36), "motif": "rune"},
	"glasswatch_helm": {"base": "iron_helm", "rarity": "masterwork", "kind": "stone", "name": "Glasswatch Helm", "short": "Glasswatch", "traits": ["vigor", "lantern"],
		"desc": "a helm with a lantern-glass visor that catches what hides: secret walls and hidden traps near you glint", "fx": {"seek": 120.0},
		"color": Color(0.66, 0.7, 0.74), "motif": "eye"},
	# --- GLOVES (6: one relic, five hand-made) ---
	"pitfighters_wraps": {"base": "grip_wraps", "rarity": "fine", "kind": "iron", "name": "Pit-Fighter's Wraps", "short": "Pit-Fighter's", "traits": ["finishing"],
		"desc": "wraps from a pit-fighter's last bout, stiff with old resin: they brace you against a blow that would knock you back",
		"color": Color(0.74, 0.62, 0.48), "motif": "wrap"},
	"fletchers_bracers": {"base": "archers_bracers", "rarity": "fine", "kind": "air", "name": "Fletcher's Bracers", "short": "Fletcher's", "traits": ["quickdraw"],
		"desc": "a fletcher's bracers, spare feathers tucked in the laces: a roll throws off a gust",
		"color": Color(0.56, 0.5, 0.38), "motif": "feather"},
	"fencers_gloves": {"base": "leather_gloves", "rarity": "rare", "kind": "blade", "name": "Fencer's Gloves", "short": "Fencer's", "traits": ["riposte", "calm"],
		"desc": "a fencing master's gloves, worn soft at the palm: a parry sends a ring of blades into the foes round you",
		"color": Color(0.82, 0.8, 0.76), "motif": "fang"},
	"kilnhand_gauntlets": {"base": "gauntlets", "rarity": "rare", "kind": "fire", "tower": "firebird", "name": "Kilnhand Gauntlets", "short": "Kilnhand", "traits": ["embers", "edges"],
		"desc": "gauntlets that keep a kiln's heat: a foe that strikes you up close catches fire",
		"color": Color(0.72, 0.5, 0.42), "motif": "flame"},
	"razorknuckle_gloves": {"base": "studded_gloves", "rarity": "masterwork", "kind": "blade", "name": "Razorknuckle Gloves", "short": "Razorknuckle", "traits": ["edges", "riposte"],
		"desc": "gloves with a razor sewn over each knuckle: a foe you parry takes 10% more damage from you for 3 s", "fx": {"watch": 0.1},
		"color": Color(0.34, 0.3, 0.32), "motif": "fang"},
	# --- LEGS (6: one relic, five hand-made) ---
	"ploughmans_trousers": {"base": "padded_trousers", "rarity": "fine", "kind": "stone", "name": "Ploughman's Trousers", "short": "Ploughman's", "traits": ["footing"],
		"desc": "thick trousers for a stony field: their stone skin halves a hard blow",
		"color": Color(0.58, 0.5, 0.36), "motif": "leaf"},
	"couriers_leggings": {"base": "leather_leggings", "rarity": "fine", "kind": "air", "name": "Courier's Leggings", "short": "Courier's", "traits": ["wind"],
		"desc": "leggings worn thin by a city courier: a roll throws off a gust",
		"color": Color(0.44, 0.38, 0.32), "motif": "feather"},
	"rivermail_leggings": {"base": "chain_leggings", "rarity": "rare", "kind": "water", "name": "Rivermail Leggings", "short": "Rivermail", "traits": ["breath", "vigor"],
		"desc": "mail leggings that have never rusted: a ripple heals you when you're struck low",
		"color": Color(0.58, 0.68, 0.72), "motif": "scale"},
	"dunestrider_breeches": {"base": "ranger_breeches", "rarity": "rare", "kind": "stone", "tower": "manticore", "name": "Dunestrider Breeches", "short": "Dunestrider", "traits": ["striding", "footing"],
		"desc": "breeches of sand-coloured hide, made for crossing dunes: their stone skin halves a hard blow",
		"color": Color(0.76, 0.64, 0.44), "motif": "scale"},
	"anvilfoot_greaves": {"base": "plated_greaves", "rarity": "masterwork", "kind": "iron", "name": "Anvilfoot Greaves", "short": "Anvilfoot", "traits": ["vigor", "breath"],
		"desc": "greaves weighted at the heel like an anvil: light blows can't knock you back", "fx": {"steady": true},
		"color": Color(0.62, 0.62, 0.66), "motif": "rune"},
	# --- BOOTS (6: one relic, five hand-made) ---
	"steeplejacks_boots": {"base": "climbing_boots", "rarity": "fine", "kind": "air", "name": "Steeplejack's Boots", "short": "Steeplejack's", "traits": ["striding"],
		"desc": "boots a steeplejack wore up the city's towers: a roll throws off a gust",
		"color": Color(0.42, 0.36, 0.32), "motif": "star"},
	"mudlarks_waders": {"base": "wading_boots", "rarity": "fine", "kind": "water", "name": "Mudlark's Waders", "short": "Mudlark's", "traits": ["cleansing"],
		"desc": "waders from the river flats: a ripple heals you when you're struck low",
		"color": Color(0.36, 0.42, 0.38), "motif": "wave"},
	"cinderstep_boots": {"base": "hobnail_boots", "rarity": "rare", "kind": "fire", "tower": "firebird", "name": "Cinderstep Boots", "short": "Cinderstep", "traits": ["footing", "wind"],
		"desc": "boots shod with forge nails for walking on embers: a foe that strikes you up close catches fire",
		"color": Color(0.44, 0.3, 0.26), "motif": "flame"},
	"tidewalker_slippers": {"base": "dancers_slippers", "rarity": "rare", "kind": "water", "name": "Tidewalker Slippers", "short": "Tidewalker", "traits": ["rolling"],
		"desc": "slippers of sealskin: water doesn't slow you", "fx": {"wade": true},
		"color": Color(0.38, 0.54, 0.62), "motif": "wave"},
	"hushfoot_boots": {"base": "soft_boots", "rarity": "masterwork", "kind": "blade", "name": "Hushfoot Boots", "short": "Hushfoot", "traits": ["shadows", "rolling"],
		"desc": "boots that land without a sound: a roll keeps you untouchable a moment longer", "fx": {"iframe": 0.03},
		"color": Color(0.3, 0.28, 0.34), "motif": "eye"},
	# --- CLOAK (6: two relics, four hand-made) ---
	"drovers_oilskin": {"base": "travel_cloak", "rarity": "fine", "kind": "stone", "name": "Drover's Oilskin", "short": "Drover's", "traits": ["vigor"],
		"desc": "an oilskin cloak from the cattle roads: its stone skin halves a hard blow",
		"color": Color(0.48, 0.44, 0.3), "motif": "leaf"},
	"nightjar_cloak": {"base": "dusk_cloak", "rarity": "fine", "kind": "air", "name": "Nightjar Cloak", "short": "Nightjar", "traits": ["shadows"],
		"desc": "a cloak dyed with nightjar ink: a roll throws off a gust",
		"color": Color(0.3, 0.28, 0.4), "motif": "feather"},
	"cutpurses_cloak": {"base": "dusk_cloak", "rarity": "rare", "kind": "blade", "name": "Cutpurse's Cloak", "short": "Cutpurse's", "traits": ["shadows", "striding"],
		"desc": "a cutpurse's cloak, its lining full of hidden blades: a parry sends a ring of blades into the foes round you",
		"color": Color(0.36, 0.22, 0.26), "motif": "fang"},
	"ironfeather_cape": {"base": "feather_cape", "rarity": "masterwork", "kind": "iron", "name": "Ironfeather Cape", "short": "Ironfeather", "traits": ["breath", "striding"],
		"desc": "a cape of steel-shod feathers: light blows can't knock you back", "fx": {"steady": true},
		"color": Color(0.6, 0.62, 0.66), "motif": "scale"},
	# --- AMULET (6: two relics, four hand-made) ---
	"houndmasters_fang": {"base": "wolf_tooth", "rarity": "fine", "kind": "blade", "name": "Houndmaster's Fang", "short": "Houndmaster's", "traits": ["mending"],
		"desc": "an old hound's fang on a braided thong: a parry sends a ring of blades into the foes round you",
		"color": Color(0.94, 0.88, 0.74), "motif": "fang"},
	"kestrel_pendant": {"base": "falcon_pendant", "rarity": "fine", "kind": "air", "name": "Kestrel Pendant", "short": "Kestrel", "traits": ["second_wind"],
		"desc": "a kestrel carved in pale stone, wings spread: a roll throws off a gust",
		"color": Color(0.82, 0.76, 0.66), "motif": "feather"},
	"gravediggers_bone": {"base": "bone_charm", "rarity": "rare", "kind": "stone", "name": "Gravedigger's Bone", "short": "Gravedigger's", "traits": ["cleansing"],
		"desc": "a knucklebone a gravedigger carried against the grave's sickness: its stone skin halves a hard blow",
		"color": Color(0.86, 0.82, 0.7), "motif": "rune"},
	"brinewell_locket": {"base": "tide_locket", "rarity": "masterwork", "kind": "water", "name": "Brinewell Locket", "short": "Brinewell", "traits": ["grace"],
		"desc": "a locket holding a drop from a tower's well: it reads your marks (how near each is to its next step)",
		"color": Color(0.42, 0.72, 0.84), "motif": "eye"},
	# --- RING (6: two relics, four hand-made) ---
	"anvil_band": {"base": "iron_band", "rarity": "fine", "kind": "iron", "name": "Anvil Band", "short": "Anvil", "traits": ["finishing"],
		"desc": "an iron band hammered out on a smith's anvil: it braces you against a blow that would knock you back",
		"color": Color(0.64, 0.64, 0.68), "motif": "rune"},
	"mossjade_ring": {"base": "jade_ring", "rarity": "fine", "kind": "stone", "name": "Mossjade Ring", "short": "Mossjade", "traits": ["zeal"],
		"desc": "a jade ring grown over with moss: its stone skin halves a hard blow",
		"color": Color(0.44, 0.68, 0.46), "motif": "leaf"},
	"cinderglass_ring": {"base": "silver_ring", "rarity": "rare", "kind": "fire", "name": "Cinderglass Ring", "short": "Cinderglass", "traits": ["kindling"],
		"desc": "a silver ring set with a bead of glass that glows when you cast: a foe that strikes you up close catches fire",
		"color": Color(0.92, 0.5, 0.32), "motif": "flame"},
	"bloodgarnet_ring": {"base": "garnet_ring", "rarity": "masterwork", "kind": "blade", "name": "Bloodgarnet Ring", "short": "Bloodgarnet", "traits": ["edges", "finishing"],
		"desc": "a dark garnet that drinks the light: a parry sends a ring of blades into the foes round you",
		"color": Color(0.6, 0.12, 0.2), "motif": "gem"},
}
