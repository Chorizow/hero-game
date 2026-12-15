extends RefCounted

# Complete catalog for Hero Game v0.6.1:
# 13 Classless Weapon Archetypes (2 active skills each), 3-Piece Armor Sets (9 pieces + set bonuses),
# Shields, Ammo, Coins, and Materials.

const ITEMS: Dictionary = {
	# ======================== 13 SAMPLE WEAPONS ========================
	"iron_longsword": {
		"name": "Iron Longsword",
		"type": "weapon",
		"slot": "weapon",
		"style": "melee_1h",
		"two_handed": false,
		"damage": 24,
		"reach": 26.0,
		"speed_mult": 1.0,
		"knockback": 130.0,
		"ammo_type": "",
		"skills": ["circular_sweep", "dash_stab"],
		"tint": Color(0.95, 0.97, 1.0, 1.0),
		"scale": Vector2(1.05, 1.05),
		"icon": "res://assets/textures/items/wpn_sword.png",
		"desc": "Balanced 1H knight blade. Pairs with a shield for steady combos and parries.",
		"value": 45,
	},
	"claymore_greatsword": {
		"name": "Claymore Greatsword",
		"type": "weapon",
		"slot": "weapon",
		"style": "melee_2h",
		"two_handed": true,
		"damage": 42,
		"reach": 38.0,
		"speed_mult": 0.68,
		"knockback": 215.0,
		"ammo_type": "",
		"skills": ["cleaving_arc", "lions_slam"],
		"tint": Color(0.90, 0.93, 1.0, 1.0),
		"scale": Vector2(1.45, 1.25),
		"icon": "res://assets/textures/items/wpn_greatsword.png",
		"desc": "Massive 2H steel blade. Slow, sweeping arcs with heavy poise break.",
		"value": 110,
	},
	"battle_axe": {
		"name": "Bearded Battle Axe",
		"type": "weapon",
		"slot": "weapon",
		"style": "melee_1h",
		"two_handed": false,
		"damage": 28,
		"reach": 24.0,
		"speed_mult": 0.90,
		"knockback": 160.0,
		"ammo_type": "",
		"skills": ["rending_chop", "war_cry"],
		"tint": Color(1.0, 0.88, 0.82, 1.0),
		"scale": Vector2(1.08, 1.18),
		"icon": "res://assets/textures/items/wpn_axe.png",
		"desc": "1H Nordic chopper. Slower than a sword, bites deeper into armored foes.",
		"value": 55,
	},
	"executioner_greataxe": {
		"name": "Executioner Greataxe",
		"type": "weapon",
		"slot": "weapon",
		"style": "melee_2h",
		"two_handed": true,
		"damage": 48,
		"reach": 35.0,
		"speed_mult": 0.62,
		"knockback": 235.0,
		"ammo_type": "",
		"skills": ["whirlwind", "sundering_overhead"],
		"tint": Color(1.05, 0.72, 0.72, 1.0),
		"scale": Vector2(1.42, 1.42),
		"icon": "res://assets/textures/items/wpn_greataxe.png",
		"desc": "Brutal 2H double-bit axe. Devastating overhead chops and spin cleaves.",
		"value": 125,
	},
	"crag_hammer": {
		"name": "Crag War Hammer",
		"type": "weapon",
		"slot": "weapon",
		"style": "melee_1h",
		"two_handed": false,
		"damage": 30,
		"reach": 23.0,
		"speed_mult": 0.85,
		"knockback": 195.0,
		"ammo_type": "",
		"skills": ["concussive_bash", "divine_smite"],
		"tint": Color(1.1, 0.94, 0.74, 1.0),
		"scale": Vector2(1.05, 1.25),
		"icon": "res://assets/textures/items/wpn_hammer.png",
		"desc": "1H blunt mace. Crushes guards and staggers enemies reliably.",
		"value": 65,
	},
	"earthbreaker_maul": {
		"name": "Earthbreaker Maul",
		"type": "weapon",
		"slot": "weapon",
		"style": "melee_2h",
		"two_handed": true,
		"damage": 54,
		"reach": 34.0,
		"speed_mult": 0.56,
		"knockback": 270.0,
		"ammo_type": "",
		"skills": ["seismic_slam", "quake_wave"],
		"tint": Color(1.25, 0.82, 0.56, 1.0),
		"scale": Vector2(1.48, 1.48),
		"icon": "res://assets/textures/items/wpn_warhammer.png",
		"desc": "Colossal 2H warhammer. Slow, deliberate swings that rattle the earth.",
		"value": 140,
	},
	"vanguard_spear": {
		"name": "Vanguard Spear",
		"type": "weapon",
		"slot": "weapon",
		"style": "spear",
		"two_handed": true,
		"damage": 29,
		"reach": 42.0,
		"speed_mult": 0.94,
		"knockback": 155.0,
		"ammo_type": "",
		"skills": ["impaling_lunge", "sweeping_pike"],
		"tint": Color(0.95, 0.96, 1.05, 1.0),
		"scale": Vector2(1.55, 0.82),
		"icon": "res://assets/textures/items/wpn_spear.png",
		"desc": "Long-reach 2H pike. Keeps foes at bay with crisp piercing thrusts.",
		"value": 80,
	},
	"twin_fang_blades": {
		"name": "Twin Fang Blades",
		"type": "weapon",
		"slot": "weapon",
		"style": "dual_blades",
		"two_handed": true,
		"damage": 17,
		"reach": 21.0,
		"speed_mult": 1.48,
		"knockback": 85.0,
		"ammo_type": "",
		"skills": ["blade_flurry", "shadow_step"],
		"tint": Color(0.76, 0.98, 1.15, 1.0),
		"scale": Vector2(0.88, 0.85),
		"icon": "res://assets/textures/items/wpn_dual_blades.png",
		"desc": "Paired curved daggers. Rapid combo cadence and agile evasive strikes.",
		"value": 90,
	},
	"berserker_axes": {
		"name": "Berserker Dual Axes",
		"type": "weapon",
		"slot": "weapon",
		"style": "dual_axes",
		"two_handed": true,
		"damage": 23,
		"reach": 23.0,
		"speed_mult": 1.24,
		"knockback": 125.0,
		"ammo_type": "",
		"skills": ["cross_rend", "leaping_cleave"],
		"tint": Color(1.15, 0.72, 0.68, 1.0),
		"scale": Vector2(0.98, 1.05),
		"icon": "res://assets/textures/items/wpn_dual_axes.png",
		"desc": "Matched throwing hatchets. Relentless cross-chops and leaping slams.",
		"value": 95,
	},
	"astral_staff": {
		"name": "Astral Greatstaff",
		"type": "weapon",
		"slot": "weapon",
		"style": "staff",
		"two_handed": true,
		"damage": 32,
		"reach": 150.0,
		"speed_mult": 0.78,
		"knockback": 120.0,
		"ammo_type": "",
		"skills": ["arcane_nova", "starfall_bolt"],
		"tint": Color(0.82, 0.68, 1.35, 1.0),
		"scale": Vector2(1.38, 0.92),
		"icon": "res://assets/textures/items/wpn_staff.png",
		"desc": "2H Arcane catalyst. Fires luminous bolts and unleashes wide spell bursts.",
		"value": 115,
	},
	"ember_wand": {
		"name": "Ember Spark Wand",
		"type": "weapon",
		"slot": "weapon",
		"style": "wand",
		"two_handed": false,
		"damage": 20,
		"reach": 130.0,
		"speed_mult": 1.22,
		"knockback": 75.0,
		"ammo_type": "",
		"skills": ["fireburst", "mana_pulse"],
		"tint": Color(1.4, 0.82, 0.45, 1.0),
		"scale": Vector2(0.85, 0.85),
		"icon": "res://assets/textures/items/wpn_wand.png",
		"desc": "1H fire wand usable with a shield. Fires snappy glowing ember sparks.",
		"value": 75,
	},
	"yew_longbow": {
		"name": "Yew Longbow",
		"type": "weapon",
		"slot": "weapon",
		"style": "bow",
		"two_handed": true,
		"damage": 30,
		"reach": 185.0,
		"speed_mult": 0.92,
		"knockback": 115.0,
		"ammo_type": "iron_arrow",
		"skills": ["volley_fan", "power_shot"],
		"tint": Color(0.95, 0.82, 0.58, 1.0),
		"scale": Vector2(1.0, 1.25),
		"icon": "res://assets/textures/items/wpn_bow.png",
		"desc": "Precision longbow. Consumes Arrows from your Ammo slots.",
		"value": 85,
	},
	"arbalest_crossbow": {
		"name": "Arbalest Crossbow",
		"type": "weapon",
		"slot": "weapon",
		"style": "crossbow",
		"two_handed": true,
		"damage": 40,
		"reach": 175.0,
		"speed_mult": 0.70,
		"knockback": 165.0,
		"ammo_type": "steel_bolt",
		"skills": ["triple_bolt", "explosive_quarrel"],
		"tint": Color(0.88, 0.92, 0.98, 1.0),
		"scale": Vector2(1.05, 1.05),
		"icon": "res://assets/textures/items/wpn_crossbow.png",
		"desc": "Heavy siege crossbow. Punchy, high-impact bolts; consumes Steel Bolts.",
		"value": 105,
	},

	# ======================== OFFHAND SHIELD ========================
	"iron_kite_shield": {
		"name": "Iron Kite Shield",
		"type": "offhand",
		"slot": "offhand",
		"armor": 6,
		"res_phys": 10,
		"res_fire": 5,
		"res_arcane": 5,
		"icon": "res://assets/textures/items/off_shield.png",
		"desc": "Sturdy heater shield for 1H weapons. Reduces guard stamina drain.",
		"value": 40,
	},

	# ======================== 3-PIECE ARMOR SETS ========================
	# Set 1: Ironclad Knight
	"ironclad_helm": {
		"name": "Ironclad Helm",
		"type": "armor",
		"slot": "head",
		"set_id": "ironclad",
		"armor": 8,
		"res_phys": 12,
		"res_fire": 6,
		"res_arcane": 4,
		"armor_skill": "bulwark_aura",
		"icon": "res://assets/textures/items/arm_knight_head.png",
		"desc": "Forged knight helm. Part of the Ironclad Set.",
		"value": 60,
	},
	"ironclad_cuirass": {
		"name": "Ironclad Cuirass",
		"type": "armor",
		"slot": "chest",
		"set_id": "ironclad",
		"armor": 14,
		"res_phys": 18,
		"res_fire": 8,
		"res_arcane": 6,
		"armor_skill": "bulwark_aura",
		"icon": "res://assets/textures/items/arm_knight_chest.png",
		"desc": "Heavy plate chestpiece. Grants [3] Bulwark Aura (damage reduction + shockwave).",
		"value": 95,
	},
	"ironclad_greaves": {
		"name": "Ironclad Greaves",
		"type": "armor",
		"slot": "legs",
		"set_id": "ironclad",
		"armor": 10,
		"res_phys": 14,
		"res_fire": 6,
		"res_arcane": 4,
		"armor_skill": "bulwark_aura",
		"icon": "res://assets/textures/items/arm_knight_legs.png",
		"desc": "Reinforced steel greaves. Part of the Ironclad Set.",
		"value": 70,
	},

	# Set 2: Shadowstep Scout
	"shadowstep_hood": {
		"name": "Shadowstep Hood",
		"type": "armor",
		"slot": "head",
		"set_id": "shadowstep",
		"armor": 5,
		"res_phys": 8,
		"res_fire": 8,
		"res_arcane": 8,
		"armor_skill": "phantom_surge",
		"icon": "res://assets/textures/items/arm_scout_head.png",
		"desc": "Supple green ranger hood. Part of the Shadowstep Set.",
		"value": 55,
	},
	"shadowstep_jerkin": {
		"name": "Shadowstep Jerkin",
		"type": "armor",
		"slot": "chest",
		"set_id": "shadowstep",
		"armor": 9,
		"res_phys": 10,
		"res_fire": 10,
		"res_arcane": 10,
		"armor_skill": "phantom_surge",
		"icon": "res://assets/textures/items/arm_scout_chest.png",
		"desc": "Agile leather jerkin. Grants [3] Phantom Surge (stamina refill + speed burst).",
		"value": 85,
	},
	"shadowstep_boots": {
		"name": "Shadowstep Boots",
		"type": "armor",
		"slot": "legs",
		"set_id": "shadowstep",
		"armor": 6,
		"res_phys": 8,
		"res_fire": 8,
		"res_arcane": 8,
		"armor_skill": "phantom_surge",
		"icon": "res://assets/textures/items/arm_scout_legs.png",
		"desc": "Silent stride boots. Part of the Shadowstep Set.",
		"value": 65,
	},

	# Set 3: Emberweave Battlemage
	"emberweave_crown": {
		"name": "Emberweave Crown",
		"type": "armor",
		"slot": "head",
		"set_id": "emberweave",
		"armor": 4,
		"res_phys": 4,
		"res_fire": 18,
		"res_arcane": 18,
		"armor_skill": "ember_ward",
		"icon": "res://assets/textures/items/arm_mage_head.png",
		"desc": "Runed battlemage circlet. Part of the Emberweave Set.",
		"value": 60,
	},
	"emberweave_mantle": {
		"name": "Emberweave Mantle",
		"type": "armor",
		"slot": "chest",
		"set_id": "emberweave",
		"armor": 7,
		"res_phys": 6,
		"res_fire": 24,
		"res_arcane": 24,
		"armor_skill": "ember_ward",
		"icon": "res://assets/textures/items/arm_mage_chest.png",
		"desc": "Arcane-woven mantle. Grants [3] Ember Ward (fiery nova + mana restore).",
		"value": 95,
	},
	"emberweave_leggings": {
		"name": "Emberweave Leggings",
		"type": "armor",
		"slot": "legs",
		"set_id": "emberweave",
		"armor": 5,
		"res_phys": 5,
		"res_fire": 16,
		"res_arcane": 16,
		"armor_skill": "ember_ward",
		"icon": "res://assets/textures/items/arm_mage_legs.png",
		"desc": "Enchanted silk leggings. Part of the Emberweave Set.",
		"value": 70,
	},

	# ======================== AMMO & COINS ========================
	"iron_arrow": {
		"name": "Iron Arrows",
		"type": "ammo",
		"slot": "ammo",
		"stackable": true,
		"max_stack": 999,
		"damage_bonus": 4,
		"icon": "res://assets/textures/items/ammo_arrow.png",
		"desc": "Fletched iron-tip arrows. Used automatically by Bows.",
		"value": 1,
	},
	"steel_bolt": {
		"name": "Steel Bolts",
		"type": "ammo",
		"slot": "ammo",
		"stackable": true,
		"max_stack": 999,
		"damage_bonus": 7,
		"icon": "res://assets/textures/items/ammo_bolt.png",
		"desc": "Heavy armor-piercing bolts. Used automatically by Crossbows.",
		"value": 2,
	},
	"copper_coin": {
		"name": "Copper Coin",
		"type": "money",
		"slot": "money",
		"stackable": true,
		"max_stack": 99,
		"coin_value": 1,
		"icon": "res://assets/textures/items/coin_copper.png",
		"desc": "100 Copper auto-converts to 1 Silver Coin.",
		"value": 1,
	},
	"silver_coin": {
		"name": "Silver Coin",
		"type": "money",
		"slot": "money",
		"stackable": true,
		"max_stack": 99,
		"coin_value": 100,
		"icon": "res://assets/textures/items/coin_silver.png",
		"desc": "100 Silver auto-converts to 1 Gold Coin.",
		"value": 100,
	},
	"gold_coin": {
		"name": "Gold Coin",
		"type": "money",
		"slot": "money",
		"stackable": true,
		"max_stack": 999,
		"coin_value": 10000,
		"icon": "res://assets/textures/items/coin_gold.png",
		"desc": "High-value royal gold currency.",
		"value": 10000,
	},
}

const SET_BONUSES: Dictionary = {
	"ironclad": {
		"name": "Ironclad Bastion (3/3)",
		"bonus_hp": 35,
		"bonus_mana": 0,
		"move_mult": 0.96,
		"skill_mult": 1.05,
		"block_mult": 0.65,
		"desc": "+35 Max HP & -35% Block Stamina Cost.",
	},
	"shadowstep": {
		"name": "Shadowstep Wind (3/3)",
		"bonus_hp": 10,
		"bonus_mana": 10,
		"move_mult": 1.15,
		"skill_mult": 1.12,
		"block_mult": 0.95,
		"desc": "+15% Move Speed & +12% Skill Damage.",
	},
	"emberweave": {
		"name": "Emberweave Conduit (3/3)",
		"bonus_hp": 0,
		"bonus_mana": 45,
		"move_mult": 1.0,
		"skill_mult": 1.32,
		"block_mult": 1.0,
		"desc": "+45 Max Mana & +32% Skill Damage.",
	},
}

const ACTIVE_SKILLS: Dictionary = {
	# Weapon skills
	"circular_sweep": {"name": "Circular Sweep", "kind": "aoe", "damage": 42, "radius": 44.0, "knockback": 180.0, "stun": 0.0, "stamina": 24.0, "mana": 0.0, "cooldown": 4.0, "color": Color(1.5, 1.35, 0.72, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"dash_stab": {"name": "Dash Stab", "kind": "dash", "damage": 48, "speed": 265.0, "duration": 0.22, "knockback": 190.0, "stun": 0.0, "stamina": 22.0, "mana": 8.0, "cooldown": 4.5, "color": Color(0.85, 1.45, 1.65, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"cleaving_arc": {"name": "Cleaving Arc", "kind": "aoe", "damage": 64, "radius": 52.0, "knockback": 240.0, "stun": 0.4, "stamina": 32.0, "mana": 0.0, "cooldown": 5.0, "color": Color(1.6, 1.2, 0.55, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"lions_slam": {"name": "Lion's Slam", "kind": "beam", "damage": 76, "length": 62.0, "width": 26.0, "knockback": 260.0, "stun": 0.9, "stamina": 36.0, "mana": 10.0, "cooldown": 6.5, "color": Color(1.7, 1.4, 0.65, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"rending_chop": {"name": "Rending Chop", "kind": "beam", "damage": 48, "length": 44.0, "width": 22.0, "knockback": 195.0, "stun": 0.5, "stamina": 24.0, "mana": 0.0, "cooldown": 4.0, "color": Color(1.6, 0.65, 0.55, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"war_cry": {"name": "War Cry", "kind": "aoe", "damage": 28, "radius": 60.0, "knockback": 240.0, "stun": 1.1, "stamina": 20.0, "mana": 10.0, "cooldown": 7.0, "color": Color(1.65, 1.1, 0.45, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},
	"whirlwind": {"name": "Whirlwind", "kind": "aoe", "damage": 68, "radius": 54.0, "knockback": 220.0, "stun": 0.3, "stamina": 35.0, "mana": 0.0, "cooldown": 5.5, "color": Color(1.65, 0.72, 0.55, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"sundering_overhead": {"name": "Sundering Cleave", "kind": "beam", "damage": 84, "length": 54.0, "width": 24.0, "knockback": 280.0, "stun": 1.0, "stamina": 38.0, "mana": 8.0, "cooldown": 7.0, "color": Color(1.75, 0.82, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"concussive_bash": {"name": "Concussive Bash", "kind": "beam", "damage": 44, "length": 36.0, "width": 22.0, "knockback": 245.0, "stun": 1.4, "stamina": 24.0, "mana": 0.0, "cooldown": 5.0, "color": Color(0.85, 1.35, 1.65, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},
	"divine_smite": {"name": "Divine Smite", "kind": "beam", "damage": 66, "length": 60.0, "width": 28.0, "knockback": 230.0, "stun": 0.7, "stamina": 18.0, "mana": 24.0, "cooldown": 6.5, "color": Color(1.75, 1.55, 0.65, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"seismic_slam": {"name": "Seismic Slam", "kind": "aoe", "damage": 78, "radius": 62.0, "knockback": 290.0, "stun": 1.2, "stamina": 38.0, "mana": 0.0, "cooldown": 6.5, "color": Color(1.7, 1.05, 0.45, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},
	"quake_wave": {"name": "Quake Wave", "kind": "beam", "damage": 72, "length": 76.0, "width": 30.0, "knockback": 265.0, "stun": 0.8, "stamina": 32.0, "mana": 14.0, "cooldown": 7.0, "color": Color(1.65, 0.92, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"impaling_lunge": {"name": "Impaling Lunge", "kind": "dash", "damage": 56, "speed": 295.0, "duration": 0.24, "knockback": 210.0, "stun": 0.3, "stamina": 24.0, "mana": 0.0, "cooldown": 4.2, "color": Color(1.1, 1.55, 1.75, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"sweeping_pike": {"name": "Sweeping Pike", "kind": "aoe", "damage": 48, "radius": 56.0, "knockback": 210.0, "stun": 0.3, "stamina": 26.0, "mana": 0.0, "cooldown": 4.8, "color": Color(1.45, 1.45, 0.85, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"blade_flurry": {"name": "Blade Flurry", "kind": "aoe", "damage": 52, "radius": 38.0, "knockback": 120.0, "stun": 0.2, "stamina": 20.0, "mana": 0.0, "cooldown": 3.2, "color": Color(0.85, 1.6, 1.75, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"shadow_step": {"name": "Shadow Step", "kind": "dash", "damage": 40, "speed": 310.0, "duration": 0.18, "knockback": 135.0, "stun": 0.0, "stamina": 16.0, "mana": 8.0, "cooldown": 3.5, "color": Color(0.75, 1.3, 1.75, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"cross_rend": {"name": "Cross Rend", "kind": "beam", "damage": 54, "length": 40.0, "width": 26.0, "knockback": 170.0, "stun": 0.4, "stamina": 22.0, "mana": 0.0, "cooldown": 3.6, "color": Color(1.65, 0.72, 0.58, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"leaping_cleave": {"name": "Leaping Cleave", "kind": "dash", "damage": 60, "speed": 260.0, "duration": 0.22, "knockback": 220.0, "stun": 0.5, "stamina": 26.0, "mana": 0.0, "cooldown": 4.8, "color": Color(1.7, 0.92, 0.48, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"arcane_nova": {"name": "Arcane Nova", "kind": "aoe", "damage": 58, "radius": 66.0, "knockback": 220.0, "stun": 0.6, "stamina": 8.0, "mana": 26.0, "cooldown": 5.5, "color": Color(1.25, 0.85, 1.85, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"starfall_bolt": {"name": "Starfall Volley", "kind": "proj_fan", "damage": 40, "count": 3, "spread": 0.28, "knockback": 125.0, "stun": 0.0, "stamina": 6.0, "mana": 20.0, "cooldown": 3.8, "color": Color(0.95, 1.35, 1.85, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"fireburst": {"name": "Fireburst", "kind": "proj_fan", "damage": 34, "count": 5, "spread": 0.52, "knockback": 110.0, "stun": 0.0, "stamina": 6.0, "mana": 18.0, "cooldown": 3.6, "color": Color(1.8, 0.95, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"mana_pulse": {"name": "Mana Pulse", "kind": "aoe", "damage": 36, "radius": 50.0, "knockback": 195.0, "stun": 0.5, "stamina": 6.0, "mana": 14.0, "cooldown": 4.2, "color": Color(0.85, 1.5, 1.85, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},
	"volley_fan": {"name": "Volley Fan", "kind": "proj_fan", "damage": 30, "count": 5, "spread": 0.46, "knockback": 100.0, "stun": 0.0, "stamina": 22.0, "mana": 0.0, "cooldown": 4.0, "color": Color(1.5, 1.4, 0.82, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"power_shot": {"name": "Power Shot", "kind": "beam", "damage": 66, "length": 165.0, "width": 14.0, "knockback": 220.0, "stun": 0.6, "stamina": 26.0, "mana": 8.0, "cooldown": 5.2, "color": Color(1.65, 1.48, 0.72, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"triple_bolt": {"name": "Triple Bolt", "kind": "proj_fan", "damage": 38, "count": 3, "spread": 0.24, "knockback": 145.0, "stun": 0.0, "stamina": 24.0, "mana": 0.0, "cooldown": 4.2, "color": Color(1.3, 1.5, 1.75, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"explosive_quarrel": {"name": "Explosive Quarrel", "kind": "beam", "damage": 78, "length": 145.0, "width": 22.0, "knockback": 260.0, "stun": 0.9, "stamina": 28.0, "mana": 10.0, "cooldown": 6.0, "color": Color(1.85, 0.92, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},

	# Armor Active Skills (Slot 3 / Top of DD2 Cross)
	"bulwark_aura": {"name": "Bulwark Aura", "kind": "armor_buff", "buff": "bulwark", "damage": 26, "radius": 52.0, "knockback": 210.0, "stun": 0.6, "stamina": 12.0, "mana": 14.0, "cooldown": 10.0, "color": Color(1.65, 1.45, 0.65, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},
	"phantom_surge": {"name": "Phantom Surge", "kind": "armor_buff", "buff": "phantom", "damage": 0, "radius": 38.0, "knockback": 0.0, "stun": 0.0, "stamina": 0.0, "mana": 16.0, "cooldown": 9.0, "color": Color(0.75, 1.65, 1.25, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"ember_ward": {"name": "Ember Ward", "kind": "armor_buff", "buff": "ember", "damage": 48, "radius": 60.0, "knockback": 200.0, "stun": 0.4, "stamina": 8.0, "mana": 10.0, "cooldown": 10.0, "color": Color(1.8, 0.92, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
}


const HELD_TEXTURES: Dictionary = {
	"iron_longsword": "res://assets/textures/held/held_longsword.png",
	"claymore_greatsword": "res://assets/textures/held/held_claymore.png",
	"battle_axe": "res://assets/textures/held/held_battle_axe.png",
	"executioner_greataxe": "res://assets/textures/held/held_greataxe.png",
	"crag_hammer": "res://assets/textures/held/held_hammer.png",
	"earthbreaker_maul": "res://assets/textures/held/held_maul.png",
	"vanguard_spear": "res://assets/textures/held/held_spear.png",
	"twin_fang_blades": "res://assets/textures/held/held_dual_blades.png",
	"berserker_axes": "res://assets/textures/held/held_dual_axes.png",
	"astral_staff": "res://assets/textures/held/held_staff.png",
	"ember_wand": "res://assets/textures/held/held_wand.png",
	"yew_longbow": "res://assets/textures/held/held_bow.png",
	"arbalest_crossbow": "res://assets/textures/held/held_crossbow.png",
	"iron_kite_shield": "res://assets/textures/held/held_kite_shield.png",
}


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})


static func get_held_texture(item_id: String) -> String:
	return String(HELD_TEXTURES.get(item_id, ""))


static func get_armor_body_sheet(set_id: String) -> String:
	if set_id == "":
		return ""
	return "res://assets/textures/armor/body_%s_sheet.png" % set_id


static func get_armor_head_sheet(set_id: String) -> String:
	if set_id == "":
		return ""
	return "res://assets/textures/armor/head_%s_sheet.png" % set_id


static func get_active_skill(skill_id: String) -> Dictionary:
	return ACTIVE_SKILLS.get(skill_id, {})


static func get_set_bonus(set_id: String) -> Dictionary:
	return SET_BONUSES.get(set_id, {})


static func is_stackable(item_id: String) -> bool:
	var cfg: Dictionary = ITEMS.get(item_id, {})
	return bool(cfg.get("stackable", false))


static func format_tooltip(item_id: String, qty: int = 1) -> String:
	var cfg: Dictionary = get_item(item_id)
	if cfg.is_empty():
		return ""
	var lines: Array[String] = []
	var title: String = cfg["name"]
	if qty > 1:
		title += " x%d" % qty
	lines.append(title.to_upper())
	var t: String = cfg.get("type", "item")
	if t == "weapon":
		var hand := "2H" if bool(cfg.get("two_handed", false)) else "1H"
		lines.append("%s %s | DMG %d | SPD %.1fx | RNG %d" % [hand, String(cfg.get("style", "")).to_upper(), int(cfg["damage"]), float(cfg["speed_mult"]), int(cfg["reach"])])
		var sks: Array = cfg.get("skills", [])
		if sks.size() >= 2:
			var s1: String = get_active_skill(sks[0]).get("name", sks[0])
			var s2: String = get_active_skill(sks[1]).get("name", sks[1])
			lines.append("SKILLS: [1]%s  [2]%s" % [s1, s2])
		if String(cfg.get("ammo_type", "")) != "":
			lines.append("USES AMMO: %s" % get_item(cfg["ammo_type"]).get("name", ""))
	elif t == "armor" or t == "offhand":
		lines.append("ARMOR +%d | PHYS %d%% FIRE %d%% ARC %d%%" % [int(cfg.get("armor", 0)), int(cfg.get("res_phys", 0)), int(cfg.get("res_fire", 0)), int(cfg.get("res_arcane", 0))])
		var sid: String = cfg.get("set_id", "")
		if sid != "":
			var sb: Dictionary = get_set_bonus(sid)
			lines.append("SET: %s" % sb.get("name", sid))
			lines.append("3PC: %s" % sb.get("desc", ""))
	elif t == "ammo":
		lines.append("AMMO BONUS: +%d DMG" % int(cfg.get("damage_bonus", 0)))
	lines.append(cfg.get("desc", ""))
	return "\n".join(lines)
