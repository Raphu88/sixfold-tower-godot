extends RefCounted
## Bond definitions. Each bond is data; bond.gd reads it and runs its spells.
##
## A bond has:
##   affinity  the essence that forms it (and grows it fastest)
##   style     the body parts whose actions suit it: when two bonds share
##             an essence, the way you fought this climb decides between them.
##             A bond has no home part: it settles on whichever part you used most.
##   body      how it enhances a basic action (handled in player.gd)
##   passive   an always-on rule (handled where it applies)
##   spells    learned as the bond grows: each spell lists the step it is
##             learned at ("learn"), and its own "steps" table of values.
##             A step only lists what changes; anything left out carries
##             over from the step below. "changes" describes, in words, what
##             a later step does to an existing spell.
##
## Bonds grow across climbs from essence banked at stairs (see profile.gd),
## up to step 12 (steps 6 to 12: mark_ascent.gd). Designs follow the Magic Redesign pages.
##
## Spell types (the code that runs them lives in bond.gd):
##   call_lightning, chain, rod, thunderhead  (Stormcaller)
##   lift, crosswind, downdraft, cyclone      (Windwalker)
##   shot, track, hawkeye, rain               (Hunter)
##   surge, riptide, carry, maelstrom          (Tidecaller)
##   barrier, absorb, challenge, unbreakable   (Warden)
##   drain, anchor, siphon, drink              (Deepcaller)
##   blades, recall, bladeward, edges          (Blade Forger)
##   kindle, lash, searing, overheat           (Flameblade)
##   trap, inscribe, ward, sigil               (Rune Artist)
##   quake, sandwall, sinkhole, fault          (Sandshaper)
##   spit, cloud, neuro, virulence             (Venomist)
##   veil, decoy, vanish, ashfall              (Ashwalker)
##   fireball, firewall, cluster, meteor       (Flame Contractor)
##   aura, wingburst, warmth, firebirdform     (Flamewing)
##   rekindle, desperation, pyre, phoenix      (Rekindler; Phoenix Heart is never cast)
##   call, command, exchange, grandcall        (Covenant)
##   graftburst, mimic, shed, chimeraform      (Grafter)
##   sever, mend, transfer, amputate           (Surgeon)

const Ascent := preload("res://scripts/growth/mark_ascent.gd")

## Six body parts, one for each of the six towers; each holds one bond.
const PARTS := ["hand", "legs", "heart", "brow", "throat", "back"]
static var PART_NAMES := {"hand": "Hand", "legs": "Legs", "heart": "Heart", "brow": "Brow", "throat": "Throat", "back": "Back"}
const PART_FILLS := {
	"hand": "fills when your weapon strikes and shots land",
	"legs": "fills when you roll or jump clear of an attack, or leap a gap or hazard",
	"heart": "fills when you take a hit and survive",
	"brow": "fills when you parry",
	"throat": "fills when one action hits several foes",
	"back": "fills when you land backstabs and finishing blows",
}
const PART_BURN := {
	"hand": "burned: your strikes deal less damage",
	"legs": "burned: rolls cost more and travel less",
	"heart": "burned: your health is capped lower",
	"brow": "burned: your parry window is shorter",
	"throat": "burned: your stamina recovers more slowly",
	"back": "burned: backstabs lose their bonus damage",
}
## The cast key for each body part.
const PART_KEYS := {"hand": "Q", "legs": "E", "heart": "F", "brow": "C", "throat": "X", "back": "V"}

static var BONDS := {
	# --- the Gryphon's tower (Air) -------------------------------------------
	"stormcaller": {
		"name": "Stormcaller",
		"color": Color(0.95, 0.89, 0.42),
		"affinity": "air",
		"style": ["hand", "throat"],
		"tower": "gryphon",
		"body": {"name": "Quick Nerves", "desc": "your strikes and rolls recover faster"},
		"passive": {"name": "Static", "desc": "foes your lightning hits stay charged; striking a charged foe arcs to another",
			"ranks": {2: {"says": "charged foes take 20% more from everything", "more": 0.2},
				3: {"says": "a charged foe's death refunds your next Call Lightning"}}},
		"spells": [
			{"id": "call_lightning", "name": "Call Lightning", "type": "call_lightning", "learn": 1,
				"desc": "call a bolt down on one foe, striking and charging it; when it dies, lightning leaps from it to every foe nearby",
				"changes": {3: "the bolt lands, then every leap splits in two, up to 6 foes, all left charged"},
				"steps": {
					1: {"cost": 10.0, "windup": 0.35, "strike": 7.0, "duration": 8.0, "damage": 12.0, "radius": 170.0, "reach": 320.0},
					2: {"strike": 8.0, "damage": 13.0},
					3: {"most": 6, "branch": 2, "boost": 1.0, "hop": 170.0},
					4: {"strike": 10.0, "damage": 16.0},
					5: {"strike": 11.0, "damage": 18.0},
				}},
			{"id": "chain_lightning", "name": "Chain Lightning", "type": "chain", "learn": 2,
				"desc": "lightning leaps between up to 5 foes, leaving each one charged",
				"steps": {
					2: {"cost": 12.0, "windup": 0.45, "leaps": 5, "damage": 9.0, "stun": 0.0, "reach": 280.0, "hop": 170.0},
					4: {"damage": 11.0},
					5: {"damage": 12.0},
				}},
			{"id": "lightning_rod", "name": "Lightning Rod", "type": "rod", "learn": 4,
				"desc": "plant a rod where you aim for 6 seconds: it strikes and charges foes near it every second, your chains leap through it (even around corners), and at its end it draws out their charge in a burst",
				"steps": {
					4: {"cost": 10.0, "windup": 0.3, "duration": 6.0, "range": 110.0, "reach": 220.0, "link": 420.0, "radius": 150.0, "beat": 1.0, "targets": 2,
						"damage": 3.0, "burst": 4.0, "burst_radius": 170.0},
					5: {"damage": 4.0, "burst": 5.0},
				}},
			{"id": "thunderhead", "name": "Thunderhead", "type": "thunderhead", "learn": 5,
				"desc": "for 8 seconds every chain leaps twice as many times, and every strike you land calls a bolt from above",
				"steps": {5: {"cost": 16.0, "windup": 0.4, "duration": 8.0, "bolt": 8.0}}},
		],
	},
	"windwalker": {
		"name": "Windwalker",
		"color": Color(0.75, 0.9, 1.0),
		"affinity": "air",
		"style": ["legs", "throat"],
		"tower": "gryphon",
		"body": {"name": "Wind Dash", "desc": "your roll becomes a long wind dash that carries you through foes"},
		"passive": {"name": "Featherweight", "desc": "airborne foes take extra damage from you",
			"ranks": {2: {"says": "your strikes keep airborne foes aloft", "juggle": 0.45, "most": 2.0},
				3: {"says": "your rolls leave a gust that lifts light foes", "lift": 1.0, "radius": 60.0, "weight": 1.5}}},
		"spells": [
			{"id": "gale_lift", "name": "Gale Lift", "type": "lift", "learn": 1,
				"desc": "a gust strikes the foes in front of you and launches them into the air, helpless",
				"changes": {3: "foes fly twice as high and slam down, hurting foes where they land"},
				"steps": {
					1: {"cost": 10.0, "windup": 0.3, "arc": 45.0, "reach": 140.0, "lift": 1.5, "damage": 6.0},
					2: {"lift": 1.7, "damage": 7.0},
					3: {"arc": 55.0, "reach": 165.0, "high": 2.0, "slam": 10.0, "splash": 6.0, "splash_radius": 70.0},
					5: {"lift": 2.1},
				}},
			{"id": "crosswind", "name": "Crosswind", "type": "crosswind", "learn": 2,
				"desc": "a wall of wind that turns enemy arrows back at their shooter",
				"steps": {2: {"cost": 8.0, "windup": 0.25, "duration": 4.0, "length": 130.0}, 4: {"duration": 6.0, "length": 160.0}}},
			{"id": "downdraft", "name": "Downdraft", "type": "downdraft", "learn": 4,
				"desc": "slam every airborne foe into the ground, hurting foes where they land",
				"steps": {4: {"cost": 10.0, "windup": 0.3, "damage": 14.0, "splash": 5.0, "radius": 48.0}}},
			{"id": "eye_of_the_storm", "name": "Eye of the Storm", "type": "cyclone", "learn": 5,
				"desc": "a cyclone holds every foe in an area aloft for 5 seconds; you steer it with your aim",
				"steps": {5: {"cost": 18.0, "windup": 0.5, "duration": 5.0, "radius": 110.0, "range": 150.0, "steer": 170.0}}},
		],
	},
	"hunter": {
		"name": "Hunter",
		"color": Color(0.85, 0.63, 0.42),
		"affinity": "air",
		"style": ["brow", "back"],
		"tower": "gryphon",
		"body": {"name": "Keen Eyes", "desc": "you see farther in the dark and spot hidden traps"},
		"passive": {"name": "Quarry", "desc": "you always know where the last foe you struck is",
			"ranks": {2: {"says": "your Quarry takes 25% more from you", "more": 0.25},
				3: {"says": "felling your Quarry marks the nearest foe and refills a shot", "reach": 400.0}}},
		"spells": [
			{"id": "piercing_shot", "name": "Piercing Shot", "type": "shot", "learn": 1,
				"desc": "a long-range arrow of essence that pierces a whole line of foes",
				"changes": {3: "the arrow curves to your Quarry and strikes it twice"},
				"steps": {
					1: {"cost": 9.0, "windup": 0.3, "damage": 12.0, "speed": 900.0, "charged": false},
					2: {"damage": 14.0},
					3: {"windup": 0.45, "seek": 520.0, "strikes": 2, "boost": 2.0, "turn": 7.0},
					4: {"damage": 16.0},
				}},
			{"id": "track", "name": "Track", "type": "track", "learn": 2,
				"desc": "reveal every foe, and where it is heading, for 10 seconds",
				"steps": {2: {"cost": 6.0, "windup": 0.2, "duration": 10.0}}},
			{"id": "hawks_eye", "name": "Hawk's Eye", "type": "hawkeye", "learn": 4,
				"desc": "for 5 seconds every arrow strikes a weak point for double damage",
				"steps": {4: {"cost": 12.0, "windup": 0.25, "duration": 5.0}}},
			{"id": "rain_of_arrows", "name": "Rain of Arrows", "type": "rain", "learn": 5,
				"desc": "arrows fall on a marked area for 4 seconds; the rain follows your Quarry",
				"steps": {5: {"cost": 16.0, "windup": 0.45, "duration": 4.0, "radius": 85.0, "range": 190.0, "damage": 3.0, "follow": 150.0}}},
		],
	},
	# --- the Kraken's tower (Water) -------------------------------------------
	"tidecaller": {
		"name": "Tidecaller",
		"color": Color(0.37, 0.72, 0.79),
		"affinity": "water",
		"style": ["legs", "throat"],
		"tower": "kraken",
		"body": {"name": "Waterborn", "desc": "you move at full speed through water"},
		"passive": {"name": "Undercurrent", "desc": "foes you drive into a wall are stunned",
			"ranks": {2: {"says": "foes knocked into each other are stunned too", "stun": 0.7},
				3: {"says": "your knockbacks leave foes soaked"}}},
		"spells": [
			{"id": "tidal_surge", "name": "Tidal Surge", "type": "surge", "learn": 1,
				"desc": "a wave bursts outward, hurling foes away from you",
				"changes": {3: "the surge rolls out twice; the second wave hits where the foes landed"},
				"steps": {
					1: {"cost": 12.0, "windup": 0.4, "radius": 115.0, "damage": 9.0, "push": 300.0, "aimed": false},
					2: {"damage": 10.0},
					3: {"aimed": true, "width": 150.0, "travel": 360.0, "again": 0.45, "second": 1.0},
					4: {"damage": 12.0},
					5: {"damage": 14.0, "width": 190.0},
				}},
			{"id": "riptide", "name": "Riptide", "type": "riptide", "learn": 2,
				"desc": "pull every foe in a line toward you",
				"steps": {2: {"cost": 9.0, "windup": 0.3, "length": 320.0, "width": 60.0, "damage": 4.0}}},
			{"id": "carry", "name": "Carry", "type": "carry", "learn": 4,
				"desc": "a wave sweeps up the foes in front of you, striking each and crashing them into each other, and harder into a wall if it meets one",
				"steps": {
					4: {"cost": 14.0, "windup": 0.45, "width": 160.0, "travel": 340.0, "damage": 10.0, "collide": 4.0, "crash": 12.0, "gather": 3.0, "max_collide": 3},
					5: {"damage": 12.0, "collide": 5.0, "crash": 14.0},
				}},
			{"id": "maelstrom", "name": "Maelstrom", "type": "maelstrom", "learn": 5,
				"desc": "a whirlpool drags every foe in a wide area to its centre for 5 seconds; foes it drags are soaked and take double from lightning and frost",
				"steps": {5: {"cost": 18.0, "windup": 0.5, "duration": 5.0, "radius": 150.0, "range": 160.0, "damage": 3.0, "drench": 2.0, "linger": 2.0}}},
		],
	},
	"warden": {
		"name": "Warden",
		"color": Color(0.85, 0.71, 0.42),
		"affinity": "water",
		"style": ["heart", "brow"],
		"tower": "kraken",
		"body": {"name": "Heavy Frame", "desc": "keep holding parry to block: blocked hits deal far less and cost stamina"},
		"passive": {"name": "Steadfast", "desc": "while your barrier holds, you cannot be knocked back or interrupted",
			"ranks": {2: {"says": "a parry while shielded restores the barrier", "restore": 0.35},
				3: {"says": "a broken barrier refunds half its cost", "refund": 0.5}}},
		"spells": [
			{"id": "barrier", "name": "Barrier", "type": "barrier", "learn": 1,
				"desc": "a shell that absorbs damage for 6 seconds",
				"changes": {3: "grows with every blow it blocks and bursts outward when it breaks"},
				"steps": {
					1: {"cost": 12.0, "windup": 0.25, "duration": 6.0, "shield": 32.0, "burst": false},
					2: {"shield": 38.0},
					3: {"burst": true, "grow": 0.5, "cap": 2.0, "burst_radius": 140.0},
					4: {"shield": 46.0},
					5: {"shield": 56.0},
				}},
			{"id": "absorb", "name": "Absorb", "type": "absorb", "learn": 2,
				"desc": "for 2 seconds every hit you take is stored in your barrier instead",
				"steps": {2: {"cost": 8.0, "windup": 0.1, "duration": 2.0}}},
			{"id": "challenge", "name": "Challenge", "type": "challenge", "learn": 4,
				"desc": "every foe nearby must attack you for 4 seconds, and takes more damage from you",
				"steps": {4: {"cost": 10.0, "windup": 0.3, "duration": 4.0, "radius": 230.0}}},
			{"id": "unbreakable", "name": "Unbreakable", "type": "unbreakable", "learn": 5,
				"desc": "for 4 seconds you take no damage; you may strike at half damage, and what you absorbed bursts out at the end",
				"steps": {5: {"cost": 16.0, "windup": 0.2, "duration": 4.0, "strike": 0.5, "radius": 130.0, "least": 10.0}}},
		],
	},
	"deepcaller": {
		"name": "Deepcaller",
		"color": Color(0.31, 0.5, 0.84),
		"affinity": "water",
		"style": ["heart"],
		"tower": "kraken",
		"body": {"name": "Deep Lungs", "desc": "your stamina refills faster"},
		"passive": {"name": "Pressure", "desc": "foes below half health move slower near you",
			"ranks": {2: {"says": "foes below half health also hit softer near you", "softer": 0.25},
				3: {"says": "a kill near you heals you", "heal": 6.0}}},
		"spells": [
			{"id": "undertow", "name": "Undertow", "type": "drain", "learn": 1,
				"desc": "drag life from up to 3 foes and drink some of it back",
				"changes": {3: "drains 5 foes and pulls them toward you"},
				"steps": {
					1: {"cost": 12.0, "windup": 0.35, "targets": 3, "damage": 7.0, "reach": 210.0, "heal": 0.5},
					2: {"damage": 8.0},
					3: {"targets": 5, "reach": 250.0, "pull": 300.0, "hold": 0.5, "boost": 1.35},
					4: {"damage": 10.0},
					5: {"damage": 12.0},
				}},
			{"id": "anchor", "name": "Anchor", "type": "anchor", "learn": 2,
				"desc": "tether a foe so it cannot move away from you",
				"steps": {2: {"cost": 8.0, "windup": 0.25, "duration": 6.0, "length": 110.0, "reach": 300.0}}},
			{"id": "siphon", "name": "Siphon", "type": "siphon", "learn": 4,
				"desc": "drain essence instead of health, refilling your bonds",
				"steps": {4: {"cost": 4.0, "windup": 0.35, "targets": 3, "damage": 5.0, "reach": 200.0, "refill": 8.0}}},
			{"id": "drink_deep", "name": "Drink Deep", "type": "drink", "learn": 5,
				"desc": "channel a drain on one foe; it grows stronger every second it holds, and jumps to a new foe on a kill without breaking",
				"steps": {5: {"cost": 14.0, "windup": 0.3, "duration": 4.0, "reach": 260.0, "damage": 3.0, "jump": 260.0}}},
		],
	},
	# --- the Wyvern's tower (Iron) ---------------------------------------------
	"blade_forger": {
		"name": "Blade Forger",
		"color": Color(0.65, 0.89, 0.71),
		"affinity": "iron",
		"style": ["hand", "back"],
		"tower": "wyvern",
		"body": {"name": "Long Edge", "desc": "your melee strikes reach farther"},
		"passive": {"name": "Weapon Memory", "desc": "your conjured blades copy the weapon you hold: more, quicker little knives with fists or a dagger, fewer and harder blades with a greatsword or hammer, swift piercing darts with a bow or crossbow",
			"ranks": {2: {"says": "your blades also carry your weapon's traits and its quality"},
				3: {"says": "every 5th strike that lands throws a free blade", "every": 5}}},
		"spells": [
			{"id": "conjured_blades", "name": "Conjured Blades", "type": "blades", "learn": 1,
				"desc": "a fan of conjured blades that pierce through foes",
				"changes": {3: "Embedded Steel: blades that hit stay in the foe and burst again a moment later"},
				"steps": {
					1: {"cost": 10.0, "windup": 0.35, "count": 3, "damage": 7.0, "spread": 18.0, "embed": 0.0},
					2: {"damage": 9.0},
					3: {"embed": 0.6, "embed_power": 1.0, "embed_splash": 0.25, "embed_radius": 36.0},
					4: {"damage": 11.0, "cost": 8.0},
					5: {"damage": 13.0},
				}},
			{"id": "recall", "name": "Recall", "type": "recall", "learn": 2,
				"desc": "blades that fly out, then return to you, striking again on the way back",
				"steps": {2: {"cost": 10.0, "windup": 0.3, "count": 3, "damage": 8.0, "spread": 22.0}, 4: {"damage": 10.0}, 5: {"damage": 12.0}}},
			{"id": "bladeward", "name": "Bladeward", "type": "bladeward", "learn": 4,
				"desc": "blades orbit you for 6 seconds, cutting foes that come close",
				"steps": {4: {"cost": 14.0, "windup": 0.3, "duration": 6.0, "damage": 3.0, "radius": 48.0}, 5: {"damage": 4.0}}},
			{"id": "thousand_edges", "name": "Thousand Edges", "type": "edges", "learn": 5,
				"desc": "a storm of conjured blades fans out toward your aim; the blades leave edges on the floor that cut foes crossing them",
				"steps": {5: {"cost": 20.0, "windup": 0.45, "count": 14, "damage": 9.0, "spread": 70.0, "edges": 3, "edge_reach": 0.5, "edge_damage": 2.0, "edge_time": 4.0, "edge_radius": 16.0}}},
		],
	},
	"flameblade": {
		"name": "Flameblade",
		"color": Color(1.0, 0.5, 0.24),
		"affinity": "iron",
		"style": ["hand", "heart"],
		"tower": "wyvern",
		"body": {"name": "Hot Blood", "desc": "your strike chains never slow down: even the finisher recovers fast"},
		"passive": {"name": "Heat", "desc": "each strike in a row heats your weapon and hits harder; heat fades if you stop striking",
			"ranks": {2: {"says": "at full heat your swings throw fire", "fire_damage": 6.0, "fire_travel": 130.0, "fire_width": 46.0},
				3: {"says": "parries add heat", "parry_heat": 25.0, "perfect_heat": 45.0}}},
		"spells": [
			{"id": "kindle_blade", "name": "Kindle Blade", "type": "kindle", "learn": 1,
				"desc": "your weapon is wreathed in fire for 6 seconds: strikes burn and build heat much faster",
				"changes": {3: "Forge Heart: while kindled, your heat never fades and climbs past full, to 150"},
				"steps": {
					1: {"cost": 10.0, "windup": 0.25, "duration": 6.0, "damage": 3.0, "sustain": false, "heat_cap": 100.0},
					2: {"damage": 4.0},
					3: {"heat_cap": 150.0, "duration": 8.0},
					4: {"damage": 5.0},
					5: {"damage": 6.0},
				}},
			{"id": "flame_lash", "name": "Flame Lash", "type": "lash", "learn": 2,
				"desc": "a swing that throws a wave of fire forward",
				"steps": {2: {"cost": 9.0, "windup": 0.3, "damage": 12.0, "travel": 230.0, "width": 70.0}, 4: {"damage": 15.0}, 5: {"damage": 18.0}}},
			{"id": "searing_parry", "name": "Searing Parry", "type": "searing", "learn": 4,
				"desc": "kindles your weapon; while it burns, a parry explodes against the attacker",
				"steps": {4: {"cost": 10.0, "windup": 0.2, "duration": 6.0, "damage": 18.0}, 5: {"damage": 22.0}}},
			{"id": "overheat", "name": "Overheat", "type": "overheat", "learn": 5,
				"desc": "release all your heat in one strike: the more heat, the bigger the blow; a release at full heat also erupts in a ring of fire around you and lights Kindle Blade again",
				"steps": {5: {"cost": 12.0, "windup": 0.3, "damage": 16.0, "reach": 90.0, "full": 100.0, "ring": 110.0, "ring_damage": 16.0}}},
		],
	},
	"rune_artist": {
		"name": "Rune Artist",
		"color": Color(0.62, 0.66, 1.0),
		"affinity": "iron",
		"style": ["brow", "legs"],
		"tower": "wyvern",
		"body": {"name": "Steady Mind", "desc": "every spell you cast, from any bond, has a shorter wind-up"},
		"passive": {"name": "Runesmith", "desc": "at a camp, also inscribe a rune on your gear that lasts the rest of the climb (sharpness, warding or swiftness), or craft one more item",
			"ranks": {2: {"says": "a camp's rune comes with a second rune of your choice"},
				3: {"says": "spells you cast inside your circles cost 40% less", "thrift": 0.4}}},
		"spells": [
			{"id": "rune_trap", "name": "Rune Trap", "type": "trap", "learn": 1,
				"desc": "inscribe a rune on the floor that detonates when a foe steps on it (up to 3)",
				"changes": {3: "Linked Runes: setting off one rune sets off every rune you have laid, and fire runs between them"},
				"steps": {
					1: {"cost": 8.0, "windup": 0.35, "damage": 20.0, "blast": 60.0, "linked": false},
					2: {"damage": 23.0},
					3: {"linked": true, "link_damage": 30.0, "link_width": 22.0, "link_fire": 5.0},
					4: {"damage": 27.0},
					5: {"damage": 32.0},
				}},
			{"id": "inscribe", "name": "Inscribe", "type": "inscribe", "learn": 2,
				"desc": "write a rune on your gear for the rest of the floor; each cast changes it: sharpness, warding, swiftness",
				"steps": {2: {"cost": 8.0, "windup": 0.4}}},
			{"id": "ward_circle", "name": "Ward Circle", "type": "ward", "learn": 4,
				"desc": "a rune circle around you that foes cannot enter for 5 seconds",
				"steps": {4: {"cost": 14.0, "windup": 0.35, "duration": 5.0, "radius": 75.0}}},
			{"id": "grand_sigil", "name": "Grand Sigil", "type": "sigil", "learn": 5,
				"desc": "a great rune circle for 6 seconds: every second it sears the foes inside it for 6, and inside it your spells cost nothing; the circle moves with you for the first half of its time",
				"steps": {5: {"cost": 18.0, "windup": 0.5, "duration": 6.0, "radius": 120.0, "follow": 0.5, "pulse": 6.0, "pulse_every": 1.0}}},
		],
	},
	# --- the Manticore's tower (Stone) -----------------------------------------
	"sandshaper": {
		"name": "Sandshaper",
		"color": Color(0.85, 0.7, 0.42),
		"affinity": "stone",
		"style": ["heart", "throat"],
		"tower": "manticore",
		"body": {"name": "Rooted Stance", "desc": "you cannot be knocked back or slowed"},
		"passive": {"name": "Shifting Sands", "desc": "foes walking up to you slow in their last few steps",
			"ranks": {2: {"says": "slowed foes can't dodge or block your blows"},
				3: {"says": "standing still for a second hardens your skin: you take 30% less damage", "still": 1.0, "harden": 0.3}}},
		"spells": [
			{"id": "quake", "name": "Quake", "type": "quake", "learn": 1,
				"desc": "shatter the ground around you, leaving rubble that slows foes",
				"changes": {3: "Shatter: the quake leaves sharp shards that cut foes walking over them"},
				"steps": {
					1: {"cost": 11.0, "windup": 0.35, "damage": 12.0, "radius": 95.0, "ring": false, "shards": 0.0},
					2: {"damage": 14.0},
					3: {"shards": 5.0, "shard_damage": 0.25, "shard_every": 1.0},
					4: {"damage": 17.0},
					5: {"damage": 20.0},
				}},
			{"id": "sand_wall", "name": "Sand Wall", "type": "sandwall", "learn": 2,
				"desc": "raise a wall across your aim that blocks foes and their shots for 5 seconds",
				"steps": {2: {"cost": 9.0, "windup": 0.3, "duration": 5.0, "length": 150.0}}},
			{"id": "sinkhole", "name": "Sinkhole", "type": "sinkhole", "learn": 4,
				"desc": "a pit at your aim swallows a small foe, or traps a large one",
				"steps": {4: {"cost": 14.0, "windup": 0.4, "trap": 2.5}}},
			{"id": "fault_line", "name": "Fault Line", "type": "fault", "learn": 5,
				"desc": "split the floor in a line across your aim; foes cannot cross it for 8 seconds; foes caught on the line are buried (stunned) and crushed",
				"steps": {5: {"cost": 16.0, "windup": 0.45, "duration": 8.0, "length": 320.0, "damage": 28.0, "bury": 2.0, "bury_width": 28.0}}},
		],
	},
	"venomist": {
		"name": "Venomist",
		"color": Color(0.55, 0.85, 0.35),
		"affinity": "stone",
		"style": ["hand", "back"],
		"tower": "manticore",
		"body": {"name": "Venom Glands", "desc": "your weapon strikes add a weak poison"},
		"passive": {"name": "Toxin Build", "desc": "poison stacks, and each new stack makes it last longer",
			"ranks": {2: {"says": "a poisoned foe that dies passes half its stacks to each foe beside it", "pass": 0.5, "pass_radius": 90.0},
				3: {"says": "a foe at 8 stacks or more is staggered", "stagger_at": 8, "stagger": 0.8, "again": 4.0}}},
		"spells": [
			{"id": "venom_spit", "name": "Venom Spit", "type": "spit", "learn": 1,
				"desc": "spit venom that poisons a foe (3 stacks)",
				"changes": {3: "Corrosive: the spit still pierces, your poison strips shells and guards, and poisoned foes take 25% more from blows"},
				"steps": {
					1: {"cost": 7.0, "windup": 0.25, "damage": 4.0, "stacks": 3, "pierce": false, "corrode": 0.0},
					2: {"stacks": 4},
					3: {"corrode": 0.25, "pierce": true},
					4: {"stacks": 5},
					5: {"stacks": 6},
				}},
			{"id": "toxic_cloud", "name": "Toxic Cloud", "type": "cloud", "learn": 2,
				"desc": "a lingering cloud at your aim that poisons foes inside it",
				"steps": {2: {"cost": 10.0, "windup": 0.35, "duration": 6.0, "radius": 75.0}}},
			{"id": "neurotoxin", "name": "Neurotoxin", "type": "neuro", "learn": 4,
				"desc": "your next hit on a poisoned foe paralyzes it for 2 seconds",
				"steps": {4: {"cost": 8.0, "windup": 0.15, "duration": 8.0, "paralyze": 2.0}}},
			{"id": "virulence", "name": "Virulence", "type": "virulence", "learn": 5,
				"desc": "every poisoned foe near you takes all its poison at once and bursts harder for each stack; the venom leaps to foes beside it, and heavily poisoned foes are staggered; each foe it bursts refills your mark with half a Venom Spit's essence",
				"steps": {5: {"cost": 14.0, "windup": 0.4, "radius": 240.0, "damage": 4.0, "spread": 0.5, "spread_radius": 90.0, "stagger_at": 6, "stagger": 1.0, "refill": 0.5}}},
		],
	},
	"ashwalker": {
		"name": "Ashwalker",
		"color": Color(0.78, 0.5, 0.42),
		"affinity": "stone",
		"style": ["back", "legs"],
		"tower": "manticore",
		"body": {"name": "Smokeborn", "desc": "you see through smoke and darkness: your light reaches farther"},
		"passive": {"name": "Unseen Strike", "desc": "striking a foe that hasn't noticed you, or has lost you, deals triple damage",
			"ranks": {2: {"says": "unseen strikes also stagger, breaking off the foe's attack", "stagger": 0.6},
				3: {"says": "a kill while unseen hides you again for a moment", "hide": 1.5}}},
		"spells": [
			{"id": "smoke_veil", "name": "Smoke Veil", "type": "veil", "learn": 1,
				"desc": "a cloud of smoke around you; foes inside it lose track of you",
				"changes": {3: "Ember Smoke: the smoke burns the foes inside it"},
				"steps": {
					1: {"cost": 9.0, "windup": 0.25, "duration": 6.0, "radius": 85.0, "embers": false, "damage": 0.0},
					3: {"embers": true, "damage": 2.0},
					4: {"damage": 2.5},
					5: {"damage": 3.0},
				}},
			{"id": "afterimage", "name": "Afterimage", "type": "decoy", "learn": 2,
				"desc": "leave an ash copy of yourself; nearby foes go after it instead",
				"steps": {2: {"cost": 9.0, "windup": 0.2, "duration": 5.0}}},
			{"id": "vanish", "name": "Vanish", "type": "vanish", "learn": 4,
				"desc": "become unseen until you strike or 4 seconds pass",
				"steps": {4: {"cost": 12.0, "windup": 0.2, "duration": 4.0}}},
			{"id": "ashfall", "name": "Ashfall", "type": "ashfall", "learn": 5,
				"desc": "ash blankets the room for 10 seconds; foes lose track of you once you're out of reach; an unseen strike while it falls leaps to a second foe",
				"steps": {5: {"cost": 16.0, "windup": 0.5, "duration": 10.0, "leap": 160.0, "leap_share": 0.75}}},
		],
	},
	# --- the Firebird's tower (Fire) ---------------------------------------------
	"flame_contractor": {
		"name": "Flame Contractor",
		"color": Color(1.0, 0.42, 0.18),
		"affinity": "fire",
		"style": ["throat", "back"],
		"tower": "firebird",
		"body": {"name": "Casting Stride", "desc": "you can walk while a spell winds up"},
		"passive": {"name": "Kindled", "desc": "foes your fire kills leave burning ground behind (it burns foes, not you)",
			"ranks": {2: {"says": "your burning ground slowly spreads", "spread": 4.0, "spread_most": 1.6},
				3: {"says": "each foe your fire kills gives this mark back 2 essence", "refund": 2.0}}},
		"spells": [
			{"id": "fireball", "name": "Fireball", "type": "fireball", "learn": 1,
				"desc": "a fireball that explodes on impact",
				"changes": {3: "a slower, larger fireball that leaves burning ground along its whole path"},
				"steps": {
					1: {"cost": 10.0, "windup": 0.35, "damage": 14.0, "radius": 55.0},
					2: {"damage": 16.0},
					3: {"windup": 0.5, "radius": 95.0, "damage": 20.0, "speed": 250.0, "trail": 3.0, "blast": 1.5},
					4: {"damage": 23.0},
					5: {"damage": 26.0},
				}},
			{"id": "fire_wall", "name": "Fire Wall", "type": "firewall", "learn": 2,
				"desc": "a line of burning ground across your aim that burns foes crossing it",
				"steps": {2: {"cost": 10.0, "windup": 0.3, "duration": 5.0, "length": 170.0}}},
			{"id": "cluster_blast", "name": "Cluster Blast", "type": "cluster", "learn": 4,
				"desc": "a fireball that splits into three explosions on impact",
				"steps": {4: {"cost": 14.0, "windup": 0.4, "damage": 14.0, "radius": 50.0}, 5: {"damage": 17.0}}},
			{"id": "meteor", "name": "Meteor", "type": "meteor", "learn": 5,
				"desc": "a short wind-up, then a great explosion over an area at your aim that leaves a burning crater",
				"apex": "half the wind-up, and it leaves a burning crater",
				"steps": {5: {"cost": 20.0, "windup": 0.5, "damage": 45.0, "radius": 130.0, "crater": 4.0}}},
		],
	},
	"flamewing": {
		"name": "Flamewing",
		"color": Color(1.0, 0.68, 0.28),
		"affinity": "fire",
		"style": ["heart", "throat"],
		"tower": "firebird",
		"body": {"name": "Phoenix Glide", "desc": "hold jump to glide over gaps"},
		"passive": {"name": "Fireproof", "desc": "burning ground and fire hazards don't harm you",
			"ranks": {2: {"says": "standing in fire heals you a little", "fire_heal": 1.5},
				3: {"says": "fire that would hurt you feeds the aura instead", "feed_heat": 8.0, "feed_essence": 1.5}}},
		"spells": [
			{"id": "heat_aura", "name": "Heat Aura", "type": "aura", "learn": 1,
				"desc": "turn on an aura that burns foes near you; it drains this mark's essence while on (cast again to turn it off)",
				"changes": {3: "the aura's heat builds faster, and foes in it are slowed"},
				"steps": {
					1: {"cost": 6.0, "windup": 0.2, "damage": 3.0, "radius": 62.0, "drain": 2.5, "grows": false},
					2: {"damage": 3.5},
					3: {"grows": true, "ramp": 4.0, "peak": 1.5, "heat": 2.0, "slow": true},
					4: {"damage": 4.0},
					5: {"damage": 5.0},
				}},
			{"id": "wingburst", "name": "Wingburst", "type": "wingburst", "learn": 2, "free_in_form": true,
				"desc": "release the aura's built-up heat as burning wings around you",
				"steps": {2: {"cost": 10.0, "windup": 0.25, "damage": 12.0, "radius": 115.0}, 4: {"damage": 15.0}, 5: {"damage": 18.0}}},
			{"id": "warmth", "name": "Warmth", "type": "warmth", "learn": 4,
				"desc": "for 10 seconds your aura warms you too, restoring health (it will strengthen your creatures and allies once those exist)",
				"steps": {4: {"cost": 10.0, "windup": 0.2, "duration": 10.0, "heal": 2.5}}},
			{"id": "firebird_form", "name": "Firebird Form", "type": "firebirdform", "learn": 5,
				"desc": "for 8 seconds you fly over chasms and hazards, your aura reaches half again as far and Wingburst costs nothing (once every second and a half)",
				"apex": "you fly over chasms and hazards while it lasts",
				"steps": {5: {"cost": 16.0, "windup": 0.4, "duration": 8.0, "flight": true, "free_every": 1.5, "aura": 1.5}}},
		],
	},
	"rekindler": {
		"name": "Rekindler",
		"color": Color(1.0, 0.36, 0.3),
		"affinity": "fire",
		"style": ["heart", "back"],
		"tower": "firebird",
		"body": {"name": "Stubborn Heart", "desc": "below a third of your health, you move and recover faster"},
		"passive": {"name": "Last Ember", "desc": "once per floor, a killing blow leaves you burning at 1 health for 3 seconds; land a hit in that time to rise again with a fifth of your health",
			"rise": 0.2,
			"ranks": {2: {"says": "Last Ember works twice a floor", "uses": 2},
				3: {"says": "surviving Last Ember erupts in flame around you", "erupt": 30.0, "erupt_radius": 110.0}}},
		"spells": [
			{"id": "rekindle", "name": "Rekindle", "type": "rekindle", "learn": 1,
				"desc": "burst into flame for 5 seconds: a ring of fire around you sets every foe it touches burning, and they keep burning after it ends. You lose a little health while you burn, and when the flames go out you regain twice what you lost, whatever you did meanwhile",
				"changes": {3: "foes you strike while you burn catch fire, and the payback grows with each one"},
				"steps": {
					1: {"cost": 10.0, "windup": 0.2, "duration": 5.0, "loss": 0.12, "spread": true, "burn": 2.5, "radius": 65.0},
					2: {"burn": 3.0},
					3: {"per_burning": 0.5, "most": 5, "burn": 3.5},
					4: {"loss": 0.14, "burn": 4.0},
					5: {"loss": 0.15, "burn": 4.5, "radius": 75.0},
				}},
			{"id": "desperation", "name": "Desperation", "type": "desperation", "learn": 2,
				"desc": "for 8 seconds you strike harder and faster: a quarter harder and a tenth faster at full health, up to two and a half times as hard and 40% faster as your health runs out",
				"steps": {2: {"cost": 9.0, "windup": 0.15, "duration": 8.0, "power": 0.25, "power_low": 1.5, "speed": 0.1, "speed_low": 0.4}}},
			{"id": "pyre_oath", "name": "Pyre Oath", "type": "pyre", "learn": 4,
				"desc": "for 10 seconds every foe you slay bursts into flame around it, and a killing blow makes you explode instead, leaving you standing at 1 health",
				"steps": {
					4: {"cost": 12.0, "windup": 0.2, "duration": 10.0, "damage": 30.0, "burst": 14.0, "burst_radius": 80.0},
					5: {"burst": 18.0},
				}},
			# Phoenix Heart is never cast: it waits in the mark (player.gd
			# phoenix_ready / _phoenix_rise). Its "cost" is shown only; rising
			# needs the mark's whole charge and spends it.
			{"id": "phoenix_heart", "name": "Phoenix Heart", "type": "phoenix", "learn": 5, "passive": true,
				"desc": "on death you rise in a burst of flame with full health, and for 6 seconds you cannot take damage; the burst throws back and burns every foe near you. Once a floor, from a full mark (rising spends it all); Last Ember goes first",
				"apex": "the burst throws back and burns every foe near you",
				"steps": {5: {"cost": 0.0, "windup": 0.0, "duration": 6.0, "damage": 24.0, "radius": 120.0, "push": 320.0, "burn": 3.0}}},
		],
	},
	# --- the Chimera's tower (Blade) -------------------------------------------------
	"covenant": {
		"name": "Covenant",
		"color": Color(0.9, 0.5, 0.55),
		"affinity": "blade",
		"style": ["hand", "throat"],
		"tower": "chimera",
		"body": {"name": "Pack Stride", "desc": "you move faster with one of your creatures nearby"},
		"passive": {"name": "Kinship", "desc": "monsters of a kind in your kin book are slower to notice you",
			"ranks": {2: {"says": "your creatures stay a third longer", "stay": 1.33},
				3: {"says": "a creature of yours that falls heals you", "fall_heal": 0.25}}},
		"spells": [
			{"id": "bind_and_call", "name": "Bind and Call", "type": "call", "learn": 1,
				"desc": "aimed at a monster below a quarter of its health: binds its kind into your kin book. Otherwise: calls the next creature of your retinue to fight beside you for 30 seconds",
				"changes": {3: "each Call brings two creatures, each a little weaker, that hunt as a pack (never more than three out at once)"},
				"steps": {
					1: {"cost": 14.0, "windup": 0.6, "duration": 30.0, "count": 1},
					3: {"count": 2, "power": 0.85, "pack": 0.5},
				}},
			{"id": "command", "name": "Command", "type": "command", "learn": 2,
				"desc": "aimed at a foe: every creature attacks it. Aimed at no one: they fall back and guard you",
				"steps": {2: {"cost": 3.0, "windup": 0.05}}},
			{"id": "exchange", "name": "Exchange", "type": "exchange", "learn": 4,
				"desc": "swap places with your nearest creature",
				"steps": {4: {"cost": 8.0, "windup": 0.05}}},
			{"id": "grand_call", "name": "Grand Call", "type": "grandcall", "learn": 5,
				"desc": "every creature in your kin book appears at once for 12 seconds, empowered",
				"apex": "the creatures arrive empowered, and it no longer drains the whole mark",
				"steps": {5: {"cost": 30.0, "windup": 1.0, "duration": 12.0, "might": 1.5, "drains": false}}},
		],
	},
	"grafter": {
		"name": "Grafter",
		"color": Color(0.75, 0.55, 0.7),
		"affinity": "blade",
		"style": ["hand", "heart"],
		"tower": "chimera",
		"body": {"name": "Adaptive Flesh", "desc": "each graft strengthens its body part's basic action: hand strikes, legs rolls, heart toughness, brow parries, throat stamina, back backstabs"},
		"passive": {"name": "Grafting", "desc": "slain monsters often leave a graft (likeliest while you have few); walk over it to bind it to its body part (one per part) for the rest of the climb",
			"ranks": {2: {"says": "each graft you carry also gives you 5 more health", "graft_health": 5.0},
				3: {"says": "a new graft heals its body part's burn"}}},
		"spells": [
			{"id": "graft_burst", "name": "Graft Burst", "type": "graftburst", "learn": 1,
				"desc": "flesh lashes out around you, striking and shoving every foe near you, harder and wider for each graft you carry; a foe it slays leaves a graft",
				"changes": {3: "each graft adds its own effect, and the burst tears a graft from a foe below half health"},
				"steps": {
					1: {"cost": 10.0, "windup": 0.3, "damage": 11.0, "radius": 120.0, "per_graft": 4.0, "per_graft_radius": 6.0, "shove": 220.0, "effects": false},
					2: {"damage": 12.0},
					3: {"effects": true, "tear": 0.5},
					4: {"damage": 14.0},
					5: {"damage": 16.0},
				}},
			{"id": "mimic", "name": "Mimic", "type": "mimic", "learn": 2,
				"desc": "use the power of your newest graft once; with no graft, copy the trick of the foe you aim at",
				"steps": {2: {"cost": 9.0, "windup": 0.2, "damage": 16.0, "reach": 260.0}, 4: {"damage": 20.0}}},
			{"id": "shed", "name": "Shed", "type": "shed", "learn": 4,
				"desc": "cast off your newest graft in a burst that heals its body part's burn; with no graft, shed a layer of skin in a lesser burst",
				"steps": {4: {"cost": 6.0, "windup": 0.2, "damage": 20.0, "radius": 120.0, "per_graft": 4.0, "per_graft_radius": 6.0, "shove": 220.0, "bare": 0.8}, 5: {"damage": 22.0}}},
			{"id": "chimera_form", "name": "Chimera Form", "type": "chimeraform", "learn": 5,
				"desc": "for 10 seconds every graft's power is doubled, and your grafts' powers fire on their own",
				"apex": "your grafts' powers fire on their own",
				"steps": {5: {"cost": 16.0, "windup": 0.4, "duration": 10.0, "damage": 14.0, "every": 1.0}}},
		],
	},
	"surgeon": {
		"name": "Surgeon",
		"color": Color(0.85, 0.9, 0.95),
		"affinity": "blade",
		"style": ["brow", "back"],
		"tower": "chimera",
		"body": {"name": "Steady Hands", "desc": "healing works faster and heals more: Mend, the stair's rest, and healing items (30% more, in less time)"},
		"passive": {"name": "Diagnosis", "desc": "you see every foe's health, and what it is weak to",
			"ranks": {2: {"says": "striking a foe where it's weak (from behind, or in the opening after its attack) staggers it", "weak_stagger": 0.5, "weak_every": 3.0},
				3: {"says": "Mend and Bloodletting heal more for every bleeding foe near you", "mend_per": 0.2, "mend_reach": 220.0}}},
		"spells": [
			{"id": "sever", "name": "Sever", "type": "sever", "learn": 1,
				"desc": "a precise cut that cripples a foe: it can't run or charge for 6 seconds",
				"changes": {3: "the cut finds a weak point, and your next 3 hits on that foe are critical"},
				"steps": {
					1: {"cost": 7.0, "windup": 0.2, "damage": 12.0, "duration": 6.0, "disarm": false},
					2: {"damage": 14.0},
					3: {"crits": 3, "crit": 2.5, "weak_time": 8.0},
					4: {"damage": 16.0},
					5: {"damage": 18.0},
				}},
			{"id": "mend", "name": "Mend", "type": "mend", "learn": 2,
				"desc": "heal yourself and your creatures nearby, and cure poison",
				"steps": {2: {"cost": 12.0, "windup": 0.35, "heal": 30.0}, 4: {"heal": 38.0}, 5: {"heal": 48.0}}},
			{"id": "transfer", "name": "Transfer", "type": "transfer", "learn": 4,
				"desc": "move your wounds onto the foe you aim at: it takes 10 and a fifth of the health you're missing (at most 30 more), you heal half of that, and your poison and burned body parts go with it",
				"steps": {4: {"cost": 10.0, "windup": 0.25, "damage": 10.0, "share": 0.2, "most": 30.0, "heal": 0.5}, 5: {"damage": 12.0}}},
			{"id": "amputate", "name": "Amputate", "type": "amputate", "learn": 5,
				"desc": "a deep cut for 26; a foe it leaves below three quarters of its health is crippled and disarmed for the rest of the fight",
				"apex": "works on foes up to three quarters health",
				"steps": {5: {"cost": 16.0, "windup": 0.3, "below": 0.75, "damage": 26.0}}},
		],
	},
}


## A spell's numbers at a step (the latest step at or below it that sets each wins).
static func spell_values(sp: Dictionary, at: int) -> Dictionary:
	var vals := {}
	var steps: Dictionary = sp["steps"]
	for s in range(1, at + 1):
		if steps.has(s):
			for k in steps[s]:
				vals[k] = steps[s][k]
	return vals


## What reaching `step` brings a bond, in a few words: new spells learned and
## spells that change. Empty if nothing.
static func step_note(id: String, step: int) -> String:
	var bits: Array = []
	for sp in BONDS[id]["spells"]:
		if int(sp["learn"]) == step:
			bits.append("learns %s" % sp["name"])
		elif sp.get("changes", {}).has(step):
			bits.append("%s: %s" % [sp["name"], sp["changes"][step]])
	# A fork whose other side is written (tree.gd): the choice waits in the book.
	var alt: Dictionary = load("res://scripts/growth/tree.gd").fork_alt(id, step)
	if step in [2, 3, 4] and not alt.is_empty() and not bool(alt.get("placeholder", false)):
		bits.append(FORK_NOTE % String(alt.get("name", "")))
	# The passive grows a rank (passive_rank): its new line.
	var pr := passive_rank(step)
	if pr > passive_rank(step - 1) and passive_line(id, pr) != "":
		bits.append(PASSIVE_NOTE % [String(BONDS[id]["passive"]["name"]), RANK_NAMES[pr], passive_line(id, pr)])
	# Steps 7 to 12: a choice of two, the Apex+ or the Zenith (mark_ascent.gd).
	if step >= 7:
		var hi: String = _ascent().step_note(id, step)
		if hi != "":
			bits.append(hi)
	return ", ".join(bits)


## A step-note's words for a fork that's ready (the other side's name).
static var FORK_NOTE := "or %s: choose in your book"


# --- passive ranks ----------------------------------------------------------------------------

## A bond's passive grows with the mark: rank I from the start, rank II at
## step 3, rank III at step 5 and rank IV at step 6 (PASSIVE_RANK_AT: rank -> the step it
## comes at). Each rank's line and numbers are the passive's "ranks"
## ({rank: {"says", numbers...}}); a passive without them stays as it is.
static var PASSIVE_RANK_AT := {2: 3, 3: 5, 4: 6}
static var RANK_NAMES := {1: "I", 2: "II", 3: "III", 4: "IV"}
## Rank IV (step 6) raises numbers of ranks II and III instead of adding a
## rule (mark_ascent.gd "rank4": its line and its "boost"). The game reads
## a passive's numbers wherever it applies (passive_num) without knowing
## the climber, so HELD says which marks are at rank IV: bond id -> rank,
## set as the climber's marks are given (main.gd _give_bonds: set_held).
static var HELD := {}


## The climber's marks, as their passive ranks (from their bonds: id, step).
static func set_held(bonds: Array) -> void:
	HELD = {}
	for b in bonds:
		if b != null and "id" in b and "step" in b:
			HELD[String(b.id)] = maxi(int(HELD.get(String(b.id), 0)), passive_rank(int(b.step)))


static func _ascent() -> Script:
	return Ascent
## A step-note's words when the passive grows (its name, the rank, its new line).
static var PASSIVE_NOTE := "%s grows to rank %s: %s"
## The passive's name with its rank, and its line for a rank still ahead.
static var PASSIVE_RANK := "%s %s"
static var PASSIVE_AHEAD := "rank %s at step %d: %s"


## The climber `p`'s bond with this id (null if none). For the marks'
## passives in scripts/growth/spells/.
static func held(p, bond_id: String):
	if p == null or not is_instance_valid(p) or not ("bonds" in p):
		return null
	for b in p.bonds.values():
		if String(b.id) == bond_id and b.has_method("spell_stat"):
			return b
	return null


## The mark's passive rank on the climber (player.gd passive_rank), 0 without it.
static func held_rank(p, bond_id: String) -> int:
	return int(p.passive_rank(bond_id)) if held(p, bond_id) != null else 0


## A bond's passive rank at its step.
static func bond_rank(b) -> int:
	return passive_rank(int(b.step))


## A number of the bond's first spell at its step (its step-3 Transformation's, if chosen).
static func first_stat(bond, key: String, fallback = 0.0):
	var v = bond.spell_stat(bond.data()["spells"][0], key)
	return v if v != null else fallback


## The passive's rank at a step (1 to 3).
static func passive_rank(step: int) -> int:
	var r := 1
	for k in PASSIVE_RANK_AT:
		if step >= int(PASSIVE_RANK_AT[k]):
			r = maxi(r, int(k))
	return r


## A passive rank's line ("" if the passive has none for that rank).
static func passive_line(id: String, rank: int) -> String:
	if not BONDS.has(id):
		return ""
	if rank == 4:
		return String(_ascent().rank4(id).get("says", ""))
	var r =BONDS[id]["passive"].get("ranks", {}).get(rank, {})
	return String(r.get("says", "")) if r is Dictionary else ""


## A number of a passive's rank (`fallback` if it has none).
static func passive_num(id: String, rank: int, key: String, fallback := 0.0) -> float:
	if not BONDS.has(id):
		return fallback
	if int(HELD.get(id, 0)) >= 4:  # (rank IV raises this number: mark_ascent.gd "boost")
		var up = _ascent().rank4(id).get("boost", {}).get(rank, {})
		if up is Dictionary and up.has(key):
			return float(up[key])
	var r = BONDS[id]["passive"].get("ranks", {}).get(rank, {})
	return float(r.get(key, fallback)) if r is Dictionary else fallback


## The passive as a mark's cards show it at a step: {"name": with its rank
## (once it has ranks), "desc": its line and each rank's line reached,
## "ahead": the ranks still to come, "rank"}.
static func passive_at(id: String, step: int) -> Dictionary:
	var pd: Dictionary = BONDS[id]["passive"]
	var rank := passive_rank(step)
	var ranked: bool = pd.has("ranks") and not (pd["ranks"] as Dictionary).is_empty()
	var desc := String(pd["desc"])
	var ahead: Array = []
	for k in [2, 3, 4]:
		var line := passive_line(id, k)
		if line == "":
			continue
		if rank >= k:
			desc += "; " + line
		else:
			ahead.append(PASSIVE_AHEAD % [RANK_NAMES[k], int(PASSIVE_RANK_AT[k]), line])
	return {"name": PASSIVE_RANK % [pd["name"], RANK_NAMES[rank]] if ranked else String(pd["name"]), "desc": desc, "ahead": ahead, "rank": rank}
