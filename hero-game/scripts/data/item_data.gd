extends RefCounted

# Hero Game v0.9.9 — Tiered 18-Weapon Arsenal (3 Tiers x 6 Weapon Archetypes) + 3-Piece Armor Sets.
# Tiers:
#   Tier 1 (IRON)   — Starter & Haven forged weapons
#   Tier 2 (RUNED)  — Runed Mithril-Sapphire weapons (Mid-Run Drops, Maren, Borrak Ascension)
#   Tier 3 (MYTHIC) — Solar-Forged Mythic masterworks (Deep/Boss Drops, Borrak Ascension)

const CORE_WEAPON_IDS: Array[String] = [
	"iron_longsword",
	"claymore_greatsword",
	"twin_fang_blades",
	"shadow_daggers",
	"astral_staff",
	"yew_longbow",
]

const TIER_1_WEAPONS: Array[String] = [
	"iron_longsword",
	"claymore_greatsword",
	"twin_fang_blades",
	"shadow_daggers",
	"astral_staff",
	"yew_longbow",
]

const TIER_2_WEAPONS: Array[String] = [
	"runed_longsword",
	"runed_greatsword",
	"runed_dual_swords",
	"runed_daggers",
	"runed_staff",
	"runed_longbow",
]

const TIER_3_WEAPONS: Array[String] = [
	"mythic_longsword",
	"mythic_greatsword",
	"mythic_dual_swords",
	"mythic_daggers",
	"mythic_staff",
	"mythic_longbow",
]

const ITEMS: Dictionary = {
	# ======================== TIER 1: IRON WEAPONS ========================
	"iron_longsword": {
		"name": "Haven Sword & Shield",
		"type": "weapon",
		"slot": "weapon",
		"style": "sword_shield",
		"tier": 1,
		"next_tier_id": "runed_longsword",
		"two_handed": false,
		"damage": 24,
		"reach": 30.0,
		"speed_mult": 1.05,
		"knockback": 140.0,
		"ammo_type": "",
		"skills": ["aegis_rush", "radiant_bastion"],
		"tint": Color(0.95, 0.97, 1.0, 1.0),
		"scale": Vector2(1.06, 1.06),
		"icon": "res://assets/textures/items/wpn_sword.png",
		"desc": "Tier I knight blade. Hold LMB for blocking Guard-Thrust; shines with parries & party buffs.",
		"value": 50,
	},
	"claymore_greatsword": {
		"name": "Titan Claymore",
		"type": "weapon",
		"slot": "weapon",
		"style": "greatsword",
		"tier": 1,
		"next_tier_id": "runed_greatsword",
		"two_handed": true,
		"damage": 52,
		"reach": 48.0,
		"speed_mult": 0.54,
		"knockback": 250.0,
		"ammo_type": "",
		"skills": ["cleaving_arc", "titans_sunder"],
		"tint": Color(0.92, 0.94, 1.0, 1.0),
		"scale": Vector2(1.52, 1.30),
		"icon": "res://assets/textures/items/wpn_greatsword.png",
		"desc": "Tier I 2H greatsword. Slow sweeping arcs; Hold LMB for 3-tier True Overhead Charge slam!",
		"value": 100,
	},
	"twin_fang_blades": {
		"name": "Tempest Dual Swords",
		"type": "weapon",
		"slot": "weapon",
		"style": "dual_swords",
		"tier": 1,
		"next_tier_id": "runed_dual_swords",
		"two_handed": true,
		"damage": 18,
		"reach": 26.0,
		"speed_mult": 1.48,
		"knockback": 95.0,
		"ammo_type": "",
		"skills": ["tempest_flurry", "blade_dance"],
		"tint": Color(0.76, 0.98, 1.15, 1.0),
		"scale": Vector2(0.96, 0.92),
		"icon": "res://assets/textures/items/wpn_dual_blades.png",
		"desc": "Tier I twin sabers. Blistering combos; Hold LMB for a spinning Whirlwind Dash!",
		"value": 85,
	},
	"shadow_daggers": {
		"name": "Nightfall Daggers",
		"type": "weapon",
		"slot": "weapon",
		"style": "daggers",
		"tier": 1,
		"next_tier_id": "runed_daggers",
		"two_handed": true,
		"damage": 16,
		"reach": 22.0,
		"speed_mult": 1.68,
		"knockback": 75.0,
		"ammo_type": "",
		"skills": ["viper_fang", "smoke_step"],
		"tint": Color(0.78, 0.72, 1.18, 1.0),
		"scale": Vector2(0.84, 0.84),
		"icon": "res://assets/textures/items/wpn_daggers.png",
		"desc": "Tier I twin daggers. Huge execution crits; Hold LMB for Shadow Blink-Strike!",
		"value": 80,
	},
	"astral_staff": {
		"name": "Astral Greatstaff",
		"type": "weapon",
		"slot": "weapon",
		"style": "staff",
		"tier": 1,
		"next_tier_id": "runed_staff",
		"two_handed": true,
		"damage": 30,
		"reach": 175.0,
		"speed_mult": 0.86,
		"knockback": 125.0,
		"ammo_type": "",
		"skills": ["spellfire_beam", "sanctuary_sigil"],
		"tint": Color(0.84, 0.72, 1.35, 1.0),
		"scale": Vector2(1.40, 0.94),
		"icon": "res://assets/textures/items/wpn_staff.png",
		"desc": "Tier I arcane catalyst. 0-mana light bolts; Hold LMB for Arcane Nova!",
		"value": 95,
	},
	"yew_longbow": {
		"name": "Windrunner Longbow",
		"type": "weapon",
		"slot": "weapon",
		"style": "bow",
		"tier": 1,
		"next_tier_id": "runed_longbow",
		"two_handed": true,
		"damage": 28,
		"reach": 205.0,
		"speed_mult": 0.96,
		"knockback": 120.0,
		"ammo_type": "",
		"skills": ["arrow_rain", "vault_shot"],
		"tint": Color(0.95, 0.84, 0.60, 1.0),
		"scale": Vector2(1.04, 1.28),
		"icon": "res://assets/textures/items/wpn_bow.png",
		"desc": "Tier I precision longbow. Unlimited arrows; Hold LMB for piercing Power Shot!",
		"value": 85,
	},

	# ======================== TIER 2: RUNED WEAPONS ========================
	"runed_longsword": {
		"name": "Runed Aegis Blade",
		"type": "weapon",
		"slot": "weapon",
		"style": "sword_shield",
		"tier": 2,
		"next_tier_id": "mythic_longsword",
		"two_handed": false,
		"damage": 35,
		"reach": 33.0,
		"speed_mult": 1.12,
		"knockback": 165.0,
		"ammo_type": "",
		"skills": ["aegis_rush", "radiant_bastion"],
		"tint": Color(0.82, 0.96, 1.15, 1.0),
		"scale": Vector2(1.10, 1.10),
		"icon": "res://assets/textures/items/wpn_sword_t2.png",
		"desc": "Tier II sapphire-runed broadsword. Faster guard recovery & sharper riposte power.",
		"value": 165,
	},
	"runed_greatsword": {
		"name": "Runed Stormcleaver",
		"type": "weapon",
		"slot": "weapon",
		"style": "greatsword",
		"tier": 2,
		"next_tier_id": "mythic_greatsword",
		"two_handed": true,
		"damage": 74,
		"reach": 52.0,
		"speed_mult": 0.59,
		"knockback": 285.0,
		"ammo_type": "",
		"skills": ["cleaving_arc", "titans_sunder"],
		"tint": Color(0.80, 0.94, 1.18, 1.0),
		"scale": Vector2(1.58, 1.34),
		"icon": "res://assets/textures/items/wpn_greatsword_t2.png",
		"desc": "Tier II runed greatsword. Massive posture shatter & extended cleave arc.",
		"value": 195,
	},
	"runed_dual_swords": {
		"name": "Runed Zephyr Sabers",
		"type": "weapon",
		"slot": "weapon",
		"style": "dual_swords",
		"tier": 2,
		"next_tier_id": "mythic_dual_swords",
		"two_handed": true,
		"damage": 27,
		"reach": 29.0,
		"speed_mult": 1.56,
		"knockback": 110.0,
		"ammo_type": "",
		"skills": ["tempest_flurry", "blade_dance"],
		"tint": Color(0.75, 0.98, 1.22, 1.0),
		"scale": Vector2(1.00, 0.96),
		"icon": "res://assets/textures/items/wpn_dual_swords_t2.png",
		"desc": "Tier II mithril twin sabers. Lightning-fast combo cadence & wider whirlwind.",
		"value": 180,
	},
	"runed_daggers": {
		"name": "Runed Venom Fangs",
		"type": "weapon",
		"slot": "weapon",
		"style": "daggers",
		"tier": 2,
		"next_tier_id": "mythic_daggers",
		"two_handed": true,
		"damage": 24,
		"reach": 25.0,
		"speed_mult": 1.78,
		"knockback": 88.0,
		"ammo_type": "",
		"skills": ["viper_fang", "smoke_step"],
		"tint": Color(0.76, 0.96, 1.20, 1.0),
		"scale": Vector2(0.88, 0.88),
		"icon": "res://assets/textures/items/wpn_daggers_t2.png",
		"desc": "Tier II etched assassin blades. Blistering attack speed & lethal critical strikes.",
		"value": 175,
	},
	"runed_staff": {
		"name": "Runed Starweaver Staff",
		"type": "weapon",
		"slot": "weapon",
		"style": "staff",
		"tier": 2,
		"next_tier_id": "mythic_staff",
		"two_handed": true,
		"damage": 44,
		"reach": 195.0,
		"speed_mult": 0.94,
		"knockback": 145.0,
		"ammo_type": "",
		"skills": ["spellfire_beam", "sanctuary_sigil"],
		"tint": Color(0.80, 0.94, 1.28, 1.0),
		"scale": Vector2(1.44, 0.98),
		"icon": "res://assets/textures/items/wpn_staff_t2.png",
		"desc": "Tier II runed starlight stave. High-velocity bolts & amplified Arcane Nova.",
		"value": 190,
	},
	"runed_longbow": {
		"name": "Runed Galehunter Bow",
		"type": "weapon",
		"slot": "weapon",
		"style": "bow",
		"tier": 2,
		"next_tier_id": "mythic_longbow",
		"two_handed": true,
		"damage": 41,
		"reach": 225.0,
		"speed_mult": 1.04,
		"knockback": 142.0,
		"ammo_type": "",
		"skills": ["arrow_rain", "vault_shot"],
		"tint": Color(0.82, 0.96, 1.18, 1.0),
		"scale": Vector2(1.08, 1.32),
		"icon": "res://assets/textures/items/wpn_bow_t2.png",
		"desc": "Tier II wind-etched warbow. Longer range, snappier draw & heavy piercing arrows.",
		"value": 180,
	},

	# ======================== TIER 3: MYTHIC WEAPONS ========================
	"mythic_longsword": {
		"name": "Sunforged Sovereign",
		"type": "weapon",
		"slot": "weapon",
		"style": "sword_shield",
		"tier": 3,
		"next_tier_id": "",
		"two_handed": false,
		"damage": 48,
		"reach": 36.0,
		"speed_mult": 1.18,
		"knockback": 195.0,
		"ammo_type": "",
		"skills": ["aegis_rush", "radiant_bastion"],
		"tint": Color(1.15, 0.96, 0.78, 1.0),
		"scale": Vector2(1.16, 1.16),
		"icon": "res://assets/textures/items/wpn_sword_t3.png",
		"desc": "Tier III Mythic solar blade. Peerless frontline damage, reach & stagger.",
		"value": 340,
	},
	"mythic_greatsword": {
		"name": "Cataclysm Greatsword",
		"type": "weapon",
		"slot": "weapon",
		"style": "greatsword",
		"tier": 3,
		"next_tier_id": "",
		"two_handed": true,
		"damage": 98,
		"reach": 56.0,
		"speed_mult": 0.64,
		"knockback": 325.0,
		"ammo_type": "",
		"skills": ["cleaving_arc", "titans_sunder"],
		"tint": Color(1.18, 0.92, 0.74, 1.0),
		"scale": Vector2(1.66, 1.40),
		"icon": "res://assets/textures/items/wpn_greatsword_t3.png",
		"desc": "Tier III Mythic colossus blade. Shatters bosses in a single True Overhead Charge.",
		"value": 380,
	},
	"mythic_dual_swords": {
		"name": "Valkyrie Twinblades",
		"type": "weapon",
		"slot": "weapon",
		"style": "dual_swords",
		"tier": 3,
		"next_tier_id": "",
		"two_handed": true,
		"damage": 38,
		"reach": 32.0,
		"speed_mult": 1.66,
		"knockback": 132.0,
		"ammo_type": "",
		"skills": ["tempest_flurry", "blade_dance"],
		"tint": Color(1.16, 0.94, 0.76, 1.0),
		"scale": Vector2(1.06, 1.02),
		"icon": "res://assets/textures/items/wpn_dual_swords_t3.png",
		"desc": "Tier III Mythic war-sabers. Blinding hurricane slashes that shred crowds.",
		"value": 360,
	},
	"mythic_daggers": {
		"name": "Eclipse Soulfangs",
		"type": "weapon",
		"slot": "weapon",
		"style": "daggers",
		"tier": 3,
		"next_tier_id": "",
		"two_handed": true,
		"damage": 34,
		"reach": 28.0,
		"speed_mult": 1.88,
		"knockback": 105.0,
		"ammo_type": "",
		"skills": ["viper_fang", "smoke_step"],
		"tint": Color(1.18, 0.90, 0.80, 1.0),
		"scale": Vector2(0.94, 0.94),
		"icon": "res://assets/textures/items/wpn_daggers_t3.png",
		"desc": "Tier III Mythic eclipse daggers. Unmatched execution burst & blink strikes.",
		"value": 355,
	},
	"mythic_staff": {
		"name": "Solstice Archstaff",
		"type": "weapon",
		"slot": "weapon",
		"style": "staff",
		"tier": 3,
		"next_tier_id": "",
		"two_handed": true,
		"damage": 62,
		"reach": 215.0,
		"speed_mult": 1.02,
		"knockback": 175.0,
		"ammo_type": "",
		"skills": ["spellfire_beam", "sanctuary_sigil"],
		"tint": Color(1.18, 0.95, 0.76, 1.0),
		"scale": Vector2(1.50, 1.04),
		"icon": "res://assets/textures/items/wpn_staff_t3.png",
		"desc": "Tier III Mythic archmage catalyst. Devastating radiant bolts & supreme spell power.",
		"value": 370,
	},
	"mythic_longbow": {
		"name": "Dawnbreaker Greatbow",
		"type": "weapon",
		"slot": "weapon",
		"style": "bow",
		"tier": 3,
		"next_tier_id": "",
		"two_handed": true,
		"damage": 58,
		"reach": 245.0,
		"speed_mult": 1.12,
		"knockback": 170.0,
		"ammo_type": "",
		"skills": ["arrow_rain", "vault_shot"],
		"tint": Color(1.18, 0.94, 0.72, 1.0),
		"scale": Vector2(1.14, 1.38),
		"icon": "res://assets/textures/items/wpn_bow_t3.png",
		"desc": "Tier III Mythic solar greatbow. Extreme range & devastating piercing volleys.",
		"value": 360,
	},

	# ======================== OFFHAND SHIELD ========================
	"iron_kite_shield": {
		"name": "Haven Kite Shield",
		"type": "offhand",
		"slot": "offhand",
		"tier": 1,
		"armor": 8,
		"res_phys": 12,
		"res_fire": 6,
		"res_arcane": 6,
		"icon": "res://assets/textures/items/off_shield.png",
		"desc": "Sturdy heater shield for 1H weapons. Cuts guard stamina drain.",
		"value": 45,
	},

	# ======================== 3-PIECE ARMOR SETS ========================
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
	"emberweave_crown": {
		"name": "Aetherweave Crown",
		"type": "armor",
		"slot": "head",
		"set_id": "emberweave",
		"armor": 4,
		"res_phys": 4,
		"res_fire": 18,
		"res_arcane": 18,
		"armor_skill": "aether_ward",
		"icon": "res://assets/textures/items/arm_mage_head.png",
		"desc": "Runed battlemage circlet. Part of the Aetherweave Set.",
		"value": 60,
	},
	"emberweave_mantle": {
		"name": "Aetherweave Mantle",
		"type": "armor",
		"slot": "chest",
		"set_id": "emberweave",
		"armor": 7,
		"res_phys": 6,
		"res_fire": 24,
		"res_arcane": 24,
		"armor_skill": "aether_ward",
		"icon": "res://assets/textures/items/arm_mage_chest.png",
		"desc": "Arcane-woven mantle. Grants [3] Aether Ward (arcane nova + mana restore).",
		"value": 95,
	},
	"emberweave_leggings": {
		"name": "Aetherweave Leggings",
		"type": "armor",
		"slot": "legs",
		"set_id": "emberweave",
		"armor": 5,
		"res_phys": 5,
		"res_fire": 16,
		"res_arcane": 16,
		"armor_skill": "aether_ward",
		"icon": "res://assets/textures/items/arm_mage_legs.png",
		"desc": "Enchanted silk leggings. Part of the Aetherweave Set.",
		"value": 70,
	},

	# ======================== COINS (INFINITE AMMO) ========================
	"iron_arrow": {
		"name": "Iron Arrows",
		"type": "ammo",
		"slot": "ammo",
		"stackable": true,
		"max_stack": 999,
		"damage_bonus": 5,
		"icon": "res://assets/textures/items/ammo_arrow.png",
		"desc": "Legacy arrow item (bows now have infinite ammo).",
		"value": 1,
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
		"bonus_hp": 40,
		"bonus_mana": 0,
		"move_mult": 0.97,
		"skill_mult": 1.08,
		"block_mult": 0.62,
		"desc": "+40 Max HP & -38% Block Stamina Cost.",
	},
	"shadowstep": {
		"name": "Shadowstep Wind (3/3)",
		"bonus_hp": 15,
		"bonus_mana": 10,
		"move_mult": 1.16,
		"skill_mult": 1.15,
		"block_mult": 0.95,
		"desc": "+16% Move Speed & +15% Skill Damage.",
	},
	"emberweave": {
		"name": "Aetherweave Conduit (3/3)",
		"bonus_hp": 0,
		"bonus_mana": 50,
		"move_mult": 1.02,
		"skill_mult": 1.35,
		"block_mult": 1.0,
		"desc": "+50 Max Mana & +35% Skill Damage.",
	},
}

const ACTIVE_SKILLS: Dictionary = {
	# 1. Sword & Shield — Frontline Protector
	"aegis_rush": {"name": "Aegis Rush", "kind": "aegis_rush", "damage": 48, "speed": 295.0, "duration": 0.24, "knockback": 230.0, "stun": 0.85, "stamina": 22.0, "mana": 6.0, "cooldown": 4.2, "color": Color(0.55, 0.92, 1.0, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},
	"radiant_bastion": {"name": "Radiant Bastion", "kind": "radiant_bastion", "damage": 38, "radius": 68.0, "knockback": 240.0, "stun": 0.65, "stamina": 18.0, "mana": 18.0, "cooldown": 7.0, "color": Color(1.0, 0.92, 0.45, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},

	# 2. Greatsword — Monster Hunter Heavyweight
	"cleaving_arc": {"name": "Cleaving Arc", "kind": "cleaving_arc", "damage": 74, "radius": 66.0, "knockback": 265.0, "stun": 0.55, "stamina": 30.0, "mana": 0.0, "cooldown": 4.8, "color": Color(1.0, 0.72, 0.28, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"titans_sunder": {"name": "Titan's Sunder", "kind": "titans_sunder", "damage": 98, "length": 96.0, "width": 32.0, "knockback": 290.0, "stun": 1.1, "stamina": 36.0, "mana": 12.0, "cooldown": 6.8, "color": Color(1.0, 0.52, 0.22, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},

	# 3. Dual Swords — Relentless Flurry
	"tempest_flurry": {"name": "Tempest Flurry", "kind": "tempest_flurry", "damage": 62, "radius": 48.0, "knockback": 135.0, "stun": 0.25, "stamina": 22.0, "mana": 0.0, "cooldown": 3.4, "color": Color(0.42, 0.96, 1.0, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"blade_dance": {"name": "Blade Dance", "kind": "blade_dance", "damage": 54, "speed": 320.0, "duration": 0.22, "knockback": 155.0, "stun": 0.2, "stamina": 18.0, "mana": 8.0, "cooldown": 4.0, "color": Color(0.68, 0.92, 1.0, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},

	# 4. Daggers — Precision & Execution
	"viper_fang": {"name": "Viper Fang", "kind": "viper_fang", "damage": 56, "length": 54.0, "width": 22.0, "knockback": 120.0, "stun": 0.3, "stamina": 18.0, "mana": 6.0, "cooldown": 3.6, "color": Color(0.55, 1.0, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"smoke_step": {"name": "Smoke Step", "kind": "smoke_step", "damage": 34, "radius": 58.0, "knockback": 175.0, "stun": 0.7, "stamina": 14.0, "mana": 12.0, "cooldown": 5.0, "color": Color(0.72, 0.58, 1.0, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},

	# 5. Arcane Staff — Magic & Support
	"spellfire_beam": {"name": "Spellfire Beam", "kind": "spellfire_beam", "damage": 82, "length": 185.0, "width": 26.0, "knockback": 210.0, "stun": 0.5, "stamina": 8.0, "mana": 26.0, "cooldown": 5.2, "color": Color(0.75, 0.48, 1.0, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"sanctuary_sigil": {"name": "Sanctuary Sigil", "kind": "sanctuary_sigil", "damage": 44, "radius": 72.0, "knockback": 160.0, "stun": 0.6, "stamina": 6.0, "mana": 24.0, "cooldown": 7.5, "color": Color(0.42, 1.0, 0.78, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},

	# 6. Longbow — Tactical Marksman
	"arrow_rain": {"name": "Arrow Rain", "kind": "arrow_rain", "damage": 66, "radius": 68.0, "knockback": 135.0, "stun": 0.35, "stamina": 22.0, "mana": 10.0, "cooldown": 5.0, "color": Color(1.0, 0.88, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_sweep.png"},
	"vault_shot": {"name": "Vault Shot", "kind": "vault_shot", "damage": 38, "count": 5, "spread": 0.52, "knockback": 140.0, "stun": 0.0, "stamina": 18.0, "mana": 0.0, "cooldown": 3.8, "color": Color(0.88, 0.96, 0.55, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},

	# Armor Active Skills (Slot 3)
	"bulwark_aura": {"name": "Bulwark Aura", "kind": "armor_buff", "buff": "bulwark", "damage": 30, "radius": 60.0, "knockback": 220.0, "stun": 0.6, "stamina": 12.0, "mana": 14.0, "cooldown": 10.0, "color": Color(1.0, 0.88, 0.42, 1.0), "icon": "res://assets/textures/icons/icon_skill_bash.png"},
	"phantom_surge": {"name": "Phantom Surge", "kind": "armor_buff", "buff": "phantom", "damage": 0, "radius": 44.0, "knockback": 0.0, "stun": 0.0, "stamina": 0.0, "mana": 16.0, "cooldown": 9.0, "color": Color(0.55, 1.0, 0.78, 1.0), "icon": "res://assets/textures/icons/icon_skill_stab.png"},
	"aether_ward": {"name": "Aether Ward", "kind": "armor_buff", "buff": "aether", "damage": 54, "radius": 68.0, "knockback": 210.0, "stun": 0.45, "stamina": 8.0, "mana": 10.0, "cooldown": 10.0, "color": Color(0.68, 0.55, 1.0, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
	"ember_ward": {"name": "Aether Ward", "kind": "armor_buff", "buff": "aether", "damage": 54, "radius": 68.0, "knockback": 210.0, "stun": 0.45, "stamina": 8.0, "mana": 10.0, "cooldown": 10.0, "color": Color(0.68, 0.55, 1.0, 1.0), "icon": "res://assets/textures/icons/icon_skill_smite.png"},
}

const HELD_TEXTURES: Dictionary = {
	# Tier 1
	"iron_longsword": "res://assets/textures/held/held_longsword.png",
	"claymore_greatsword": "res://assets/textures/held/held_claymore.png",
	"twin_fang_blades": "res://assets/textures/held/held_dual_blades.png",
	"shadow_daggers": "res://assets/textures/held/held_dual_blades.png",
	"astral_staff": "res://assets/textures/held/held_staff.png",
	"yew_longbow": "res://assets/textures/held/held_bow.png",
	"iron_kite_shield": "res://assets/textures/held/held_kite_shield.png",
	# Tier 2
	"runed_longsword": "res://assets/textures/held/held_longsword_t2.png",
	"runed_greatsword": "res://assets/textures/held/held_claymore_t2.png",
	"runed_dual_swords": "res://assets/textures/held/held_dual_blades_t2.png",
	"runed_daggers": "res://assets/textures/held/held_dual_blades_t2.png",
	"runed_staff": "res://assets/textures/held/held_staff_t2.png",
	"runed_longbow": "res://assets/textures/held/held_bow_t2.png",
	# Tier 3
	"mythic_longsword": "res://assets/textures/held/held_longsword_t3.png",
	"mythic_greatsword": "res://assets/textures/held/held_claymore_t3.png",
	"mythic_dual_swords": "res://assets/textures/held/held_dual_blades_t3.png",
	"mythic_daggers": "res://assets/textures/held/held_dual_blades_t3.png",
	"mythic_staff": "res://assets/textures/held/held_staff_t3.png",
	"mythic_longbow": "res://assets/textures/held/held_bow_t3.png",
}


# ======================== BORDERLANDS 2 RARITY RANKS ========================
# 1 = Common (White), 2 = Uncommon (Green), 3 = Rare (Blue),
# 4 = Epic (Purple), 5 = Legendary (Orange)

const RARITY_NAMES: Dictionary = {
	1: "COMMON",
	2: "UNCOMMON",
	3: "RARE",
	4: "EPIC",
	5: "LEGENDARY",
}

const RARITY_COLORS: Dictionary = {
	1: Color(0.95, 0.95, 0.98, 1.0), # White
	2: Color(0.26, 0.96, 0.42, 1.0), # Green
	3: Color(0.30, 0.72, 1.00, 1.0), # Blue
	4: Color(0.76, 0.38, 1.00, 1.0), # Purple
	5: Color(1.00, 0.56, 0.14, 1.0), # Orange
}

const ITEM_RARITY_OVERRIDES: Dictionary = {
	# Common (White)
	"iron_longsword": 1,
	"iron_kite_shield": 1,
	# Uncommon (Green)
	"claymore_greatsword": 2,
	"twin_fang_blades": 2,
	"shadow_daggers": 2,
	"astral_staff": 2,
	"yew_longbow": 2,
	"ironclad_helm": 2,
	"shadowstep_hood": 2,
	"emberweave_crown": 2,
	# Rare (Blue)
	"runed_longsword": 3,
	"runed_dual_swords": 3,
	"runed_daggers": 3,
	"ironclad_cuirass": 3,
	"ironclad_greaves": 3,
	"shadowstep_jerkin": 3,
	"shadowstep_boots": 3,
	"emberweave_mantle": 3,
	"emberweave_leggings": 3,
	# Epic (Purple)
	"runed_greatsword": 4,
	"runed_staff": 4,
	"runed_longbow": 4,
	# Legendary (Orange)
	"mythic_longsword": 5,
	"mythic_greatsword": 5,
	"mythic_dual_swords": 5,
	"mythic_daggers": 5,
	"mythic_staff": 5,
	"mythic_longbow": 5,
}


static func get_item_rarity(item_id: String) -> int:
	if ITEM_RARITY_OVERRIDES.has(item_id):
		return int(ITEM_RARITY_OVERRIDES[item_id])
	var cfg: Dictionary = get_item(item_id)
	if cfg.has("rarity"):
		return clampi(int(cfg["rarity"]), 1, 5)
	var tier: int = int(cfg.get("tier", 1))
	if tier >= 3:
		return 5
	if tier == 2:
		return 3
	return 1


static func get_rarity_name(rarity: int) -> String:
	return String(RARITY_NAMES.get(clampi(rarity, 1, 5), "COMMON"))


static func get_rarity_color(rarity: int) -> Color:
	return RARITY_COLORS.get(clampi(rarity, 1, 5), Color(0.95, 0.95, 0.98, 1.0)) as Color


static func get_item(item_id: String) -> Dictionary:
	if ITEMS.has(item_id):
		return ITEMS[item_id]
	return ITEMS["iron_longsword"] if item_id != "" else {}


static func get_item_tier(item_id: String) -> int:
	var cfg: Dictionary = get_item(item_id)
	return int(cfg.get("tier", 1))


static func get_next_tier_id(item_id: String) -> String:
	var cfg: Dictionary = get_item(item_id)
	return String(cfg.get("next_tier_id", ""))


static func get_tier_tag(tier: int) -> String:
	if tier >= 3:
		return "T3 MYTHIC"
	if tier == 2:
		return "T2 RUNED"
	return "T1 IRON"


static func get_tier_color(tier: int) -> Color:
	if tier >= 3:
		return get_rarity_color(5)
	if tier == 2:
		return get_rarity_color(3)
	return get_rarity_color(1)


static func get_weapons_by_tier(tier: int) -> Array[String]:
	if tier >= 3:
		return TIER_3_WEAPONS
	if tier == 2:
		return TIER_2_WEAPONS
	return TIER_1_WEAPONS


static func get_held_texture(item_id: String) -> String:
	return String(HELD_TEXTURES.get(item_id, "res://assets/textures/held/held_longsword.png"))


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
	var title: String = String(cfg.get("name", item_id))
	if qty > 1:
		title += " x%d" % qty
	var t: String = String(cfg.get("type", "item"))
	if t == "weapon":
		var tier: int = int(cfg.get("tier", 1))
		lines.append("[%s] %s" % [get_tier_tag(tier), title.to_upper()])
		var hand: String = "2H" if bool(cfg.get("two_handed", false)) else "1H"
		lines.append("%s %s | DMG %d | SPD %.2fx | RNG %d" % [hand, String(cfg.get("style", "")).to_upper(), int(cfg.get("damage", 20)), float(cfg.get("speed_mult", 1.0)), int(cfg.get("reach", 26))])
		var sks: Array = cfg.get("skills", [])
		if sks.size() >= 2:
			var s1: String = String(get_active_skill(String(sks[0])).get("name", String(sks[0])))
			var s2: String = String(get_active_skill(String(sks[1])).get("name", String(sks[1])))
			lines.append("SKILLS: [1]%s  [2]%s" % [s1, s2])
	elif t == "armor" or t == "offhand":
		lines.append(title.to_upper())
		lines.append("ARMOR +%d | PHYS %d%% FIRE %d%% ARC %d%%" % [int(cfg.get("armor", 0)), int(cfg.get("res_phys", 0)), int(cfg.get("res_fire", 0)), int(cfg.get("res_arcane", 0))])
		var sid: String = String(cfg.get("set_id", ""))
		if sid != "":
			var sb: Dictionary = get_set_bonus(sid)
			lines.append("SET: %s" % String(sb.get("name", sid)))
			lines.append("3PC: %s" % String(sb.get("desc", "")))
	else:
		lines.append(title.to_upper())
	lines.append(String(cfg.get("desc", "")))
	return "\n".join(lines)
