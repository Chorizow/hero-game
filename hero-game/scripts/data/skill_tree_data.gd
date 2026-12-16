extends RefCounted

# Expanded 5-Tier, 27-Node Fantasy Constellation Passive Skill Tree
# 3 Distinct Branches (WARCRAFT, SKIRMISHER, ARCANIST) with branching paths,
# cross-branch synergy links, major nodes, and dramatic Tier 5 Keystones!

const CANVAS_SIZE := Vector2(520.0, 390.0)

const BRANCHES: Array[Dictionary] = [
	{"id": "warcraft", "name": "WARCRAFT", "subtitle": "BLADE & BULWARK", "color": Color(0.96, 0.42, 0.34, 1.0), "x": 88.0},
	{"id": "skirmisher", "name": "SKIRMISHER", "subtitle": "GALE & SHADOW", "color": Color(0.32, 0.94, 0.64, 1.0), "x": 260.0},
	{"id": "arcanist", "name": "ARCANIST", "subtitle": "AETHER & EMBER", "color": Color(0.62, 0.54, 1.00, 1.0), "x": 432.0},
]

const NODES: Dictionary = {
	# ======================== WARCRAFT (LEFT: x ~ 88) ========================
	"keen_edge": {
		"name": "Keen Edge",
		"branch": "warcraft",
		"tier": 1,
		"pos": Vector2(88, 42),
		"max_rank": 3,
		"reqs": [],
		"short": "ATK",
		"icon": "res://assets/textures/items/wpn_sword.png",
		"desc": "+8% Light & Heavy Attack Damage per rank.",
	},
	"heavy_momentum": {
		"name": "Heavy Momentum",
		"branch": "warcraft",
		"tier": 2,
		"pos": Vector2(46, 112),
		"max_rank": 3,
		"reqs": ["keen_edge"],
		"short": "HVY",
		"icon": "res://assets/textures/items/wpn_greatsword.png",
		"desc": "-14% Heavy Charge Time & +12% Charged Damage per rank.",
	},
	"iron_parry": {
		"name": "Iron Parry",
		"branch": "warcraft",
		"tier": 2,
		"pos": Vector2(130, 112),
		"max_rank": 3,
		"reqs": ["keen_edge"],
		"short": "PRY",
		"icon": "res://assets/textures/items/off_shield.png",
		"desc": "+0.04s Parry Window & -12% Block Stamina Cost per rank.",
	},
	"sunder_blow": {
		"name": "Sunder Blow",
		"branch": "warcraft",
		"tier": 3,
		"pos": Vector2(36, 186),
		"max_rank": 2,
		"reqs": ["heavy_momentum"],
		"short": "BRK",
		"icon": "res://assets/textures/icons/icon_skill_sweep.png",
		"desc": "+18% Knockback & +10% Attack Damage per rank.",
	},
	"warlord_grip": {
		"name": "Warlord's Grip",
		"branch": "warcraft",
		"tier": 3,
		"pos": Vector2(88, 186),
		"max_rank": 2,
		"reqs": ["heavy_momentum", "iron_parry"],
		"short": "STM",
		"major": true,
		"icon": "res://assets/textures/items/arm_knight_chest.png",
		"desc": "MAJOR: -12% Attack & Guard Stamina Cost & +15 Max HP per rank.",
	},
	"bastion_wall": {
		"name": "Bastion Wall",
		"branch": "warcraft",
		"tier": 3,
		"pos": Vector2(142, 186),
		"max_rank": 2,
		"reqs": ["iron_parry"],
		"short": "DEF",
		"icon": "res://assets/textures/items/arm_knight_head.png",
		"desc": "+22 Max HP & -10% Block Stamina Drain per rank.",
	},
	"executioner": {
		"name": "Executioner",
		"branch": "warcraft",
		"tier": 4,
		"pos": Vector2(56, 264),
		"max_rank": 2,
		"reqs": ["sunder_blow", "warlord_grip"],
		"short": "EXE",
		"icon": "res://assets/textures/icons/icon_skill_smite.png",
		"desc": "+16% Heavy Damage & +8% Attack Speed per rank.",
	},
	"vanguard_oath": {
		"name": "Vanguard Oath",
		"branch": "warcraft",
		"tier": 4,
		"pos": Vector2(122, 264),
		"max_rank": 2,
		"reqs": ["warlord_grip", "bastion_wall"],
		"short": "VGD",
		"icon": "res://assets/textures/icons/icon_skill_bash.png",
		"desc": "+28 Max HP & +12% Stamina Regen per rank.",
	},
	"titan_breaker": {
		"name": "Titan Breaker",
		"branch": "warcraft",
		"tier": 5,
		"pos": Vector2(88, 342),
		"max_rank": 1,
		"reqs": ["executioner", "vanguard_oath"],
		"short": "TITAN",
		"keystone": true,
		"icon": "res://assets/textures/items/wpn_greatsword_t3.png",
		"desc": "KEYSTONE: +25% Knockback, +15% Attack Damage & Heavy Attacks unleash a concussive shockwave!",
	},

	# ======================== SKIRMISHER (CENTER: x ~ 260) ========================
	"fleet_foot": {
		"name": "Fleet Foot",
		"branch": "skirmisher",
		"tier": 1,
		"pos": Vector2(260, 42),
		"max_rank": 3,
		"reqs": [],
		"short": "SPD",
		"icon": "res://assets/textures/items/arm_scout_legs.png",
		"desc": "+5% Move Speed & -14% Sprint Stamina Drain per rank.",
	},
	"feather_roll": {
		"name": "Feather Roll",
		"branch": "skirmisher",
		"tier": 2,
		"pos": Vector2(216, 112),
		"max_rank": 3,
		"reqs": ["fleet_foot"],
		"short": "ROL",
		"icon": "res://assets/textures/icons/icon_skill_stab.png",
		"desc": "-16% Roll Stamina Cost & -0.05s Roll Cooldown per rank.",
	},
	"phantom_frames": {
		"name": "Phantom Frames",
		"branch": "skirmisher",
		"tier": 2,
		"pos": Vector2(304, 112),
		"max_rank": 3,
		"reqs": ["fleet_foot"],
		"short": "IFR",
		"icon": "res://assets/textures/items/arm_scout_head.png",
		"desc": "+0.04s Roll i-frames & +12% Stamina Regen per rank.",
	},
	"blade_tempo": {
		"name": "Blade Tempo",
		"branch": "skirmisher",
		"tier": 3,
		"pos": Vector2(204, 186),
		"max_rank": 2,
		"reqs": ["feather_roll"],
		"short": "TMP",
		"icon": "res://assets/textures/items/wpn_dual_blades.png",
		"desc": "+8% Attack Speed & -8% Attack Stamina Cost per rank.",
	},
	"windwalker": {
		"name": "Windwalker",
		"branch": "skirmisher",
		"tier": 3,
		"pos": Vector2(260, 186),
		"max_rank": 2,
		"reqs": ["feather_roll", "phantom_frames"],
		"short": "WND",
		"major": true,
		"icon": "res://assets/textures/items/wpn_bow.png",
		"desc": "MAJOR: +7% Move Speed, +14% Stamina Regen & -10% Skill Cooldowns per rank.",
	},
	"shadow_stride": {
		"name": "Shadow Stride",
		"branch": "skirmisher",
		"tier": 3,
		"pos": Vector2(316, 186),
		"max_rank": 2,
		"reqs": ["phantom_frames"],
		"short": "SHD",
		"icon": "res://assets/textures/items/wpn_daggers.png",
		"desc": "+10% Skill Damage & +0.04s Parry Window per rank.",
	},
	"relentless_flurry": {
		"name": "Relentless Flurry",
		"branch": "skirmisher",
		"tier": 4,
		"pos": Vector2(226, 264),
		"max_rank": 2,
		"reqs": ["blade_tempo", "windwalker"],
		"short": "FLR",
		"icon": "res://assets/textures/items/wpn_dual_swords_t2.png",
		"desc": "+10% Attack Speed & +8% Attack Damage per rank.",
	},
	"zephyr_lungs": {
		"name": "Zephyr Lungs",
		"branch": "skirmisher",
		"tier": 4,
		"pos": Vector2(294, 264),
		"max_rank": 2,
		"reqs": ["windwalker", "shadow_stride"],
		"short": "ZPH",
		"icon": "res://assets/textures/items/arm_scout_chest.png",
		"desc": "+22% Stamina Regen & -12% Roll Stamina Cost per rank.",
	},
	"gale_dancer": {
		"name": "Gale Dancer",
		"branch": "skirmisher",
		"tier": 5,
		"pos": Vector2(260, 342),
		"max_rank": 1,
		"reqs": ["relentless_flurry", "zephyr_lungs"],
		"short": "GALE",
		"keystone": true,
		"icon": "res://assets/textures/items/wpn_dual_swords_t3.png",
		"desc": "KEYSTONE: +18% Attack Speed, +12% Move Speed & -15% All Stamina Costs!",
	},

	# ======================== ARCANIST (RIGHT: x ~ 432) ========================
	"battle_vitality": {
		"name": "Battle Vitality",
		"branch": "arcanist",
		"tier": 1,
		"pos": Vector2(432, 42),
		"max_rank": 3,
		"reqs": [],
		"short": "VIT",
		"icon": "res://assets/textures/icons/icon_flask.png",
		"desc": "+16 Max HP & +9 Flask Healing per rank.",
	},
	"arcane_conduit": {
		"name": "Arcane Conduit",
		"branch": "arcanist",
		"tier": 2,
		"pos": Vector2(390, 112),
		"max_rank": 3,
		"reqs": ["battle_vitality"],
		"short": "MNA",
		"icon": "res://assets/textures/items/wpn_staff.png",
		"desc": "+20 Max Mana & +22% Mana Regen per rank.",
	},
	"skill_mastery": {
		"name": "Skill Mastery",
		"branch": "arcanist",
		"tier": 2,
		"pos": Vector2(474, 112),
		"max_rank": 3,
		"reqs": ["battle_vitality"],
		"short": "SKL",
		"icon": "res://assets/textures/items/arm_mage_head.png",
		"desc": "+12% Weapon & Armor Active Skill Damage per rank.",
	},
	"aether_well": {
		"name": "Aether Well",
		"branch": "arcanist",
		"tier": 3,
		"pos": Vector2(378, 186),
		"max_rank": 2,
		"reqs": ["arcane_conduit"],
		"short": "WEL",
		"icon": "res://assets/textures/items/arm_mage_legs.png",
		"desc": "+30 Max Mana & +15% Mana Regen per rank.",
	},
	"spellweaver": {
		"name": "Spellweaver",
		"branch": "arcanist",
		"tier": 3,
		"pos": Vector2(432, 186),
		"max_rank": 2,
		"reqs": ["arcane_conduit", "skill_mastery"],
		"short": "SPL",
		"major": true,
		"icon": "res://assets/textures/items/arm_mage_chest.png",
		"desc": "MAJOR: -10% All Skill Cooldowns & +14% Skill Damage per rank.",
	},
	"elixir_alchemist": {
		"name": "Elixir Alchemist",
		"branch": "arcanist",
		"tier": 3,
		"pos": Vector2(484, 186),
		"max_rank": 2,
		"reqs": ["skill_mastery"],
		"short": "ELX",
		"icon": "res://assets/textures/icons/icon_flask.png",
		"desc": "+18 Flask Healing & +18 Max HP per rank.",
	},
	"starfire_surge": {
		"name": "Starfire Surge",
		"branch": "arcanist",
		"tier": 4,
		"pos": Vector2(398, 264),
		"max_rank": 2,
		"reqs": ["aether_well", "spellweaver"],
		"short": "STR",
		"icon": "res://assets/textures/items/wpn_staff_t2.png",
		"desc": "+18% Skill Damage & +25 Max Mana per rank.",
	},
	"phoenix_vessel": {
		"name": "Phoenix Vessel",
		"branch": "arcanist",
		"tier": 4,
		"pos": Vector2(466, 264),
		"max_rank": 2,
		"reqs": ["spellweaver", "elixir_alchemist"],
		"short": "PHX",
		"icon": "res://assets/textures/icons/icon_quest.png",
		"desc": "+1 Max Healing Flask (at Rank 2) & +25 Max HP per rank.",
	},
	"eternal_ember": {
		"name": "Eternal Ember",
		"branch": "arcanist",
		"tier": 5,
		"pos": Vector2(432, 342),
		"max_rank": 1,
		"reqs": ["starfire_surge", "phoenix_vessel"],
		"short": "EMBER",
		"keystone": true,
		"icon": "res://assets/textures/items/wpn_staff_t3.png",
		"desc": "KEYSTONE: +1 Max Healing Flask, +30% Skill Damage & -20% All Active Skill Cooldowns!",
	},
}


static func get_branch_color(branch_id: String) -> Color:
	for b in BRANCHES:
		if b["id"] == branch_id:
			return b["color"]
	return Color(0.95, 0.86, 0.52, 1.0)


static func compute_modifiers(ranks: Dictionary) -> Dictionary:
	# Warcraft
	var r_keen := int(ranks.get("keen_edge", 0))
	var r_hvy := int(ranks.get("heavy_momentum", 0))
	var r_pry := int(ranks.get("iron_parry", 0))
	var r_sunder := int(ranks.get("sunder_blow", 0))
	var r_grip := int(ranks.get("warlord_grip", 0))
	var r_bastion := int(ranks.get("bastion_wall", 0))
	var r_exec := int(ranks.get("executioner", 0))
	var r_vang := int(ranks.get("vanguard_oath", 0))
	var r_titan := int(ranks.get("titan_breaker", 0))

	# Skirmisher
	var r_fleet := int(ranks.get("fleet_foot", 0))
	var r_froll := int(ranks.get("feather_roll", 0))
	var r_ifr := int(ranks.get("phantom_frames", 0))
	var r_tempo := int(ranks.get("blade_tempo", 0))
	var r_wind := int(ranks.get("windwalker", 0))
	var r_shadow := int(ranks.get("shadow_stride", 0))
	var r_flurry := int(ranks.get("relentless_flurry", 0))
	var r_zephyr := int(ranks.get("zephyr_lungs", 0))
	var r_gale := int(ranks.get("gale_dancer", 0))

	# Arcanist
	var r_vit := int(ranks.get("battle_vitality", 0))
	var r_arc := int(ranks.get("arcane_conduit", 0))
	var r_skl := int(ranks.get("skill_mastery", 0))
	var r_well := int(ranks.get("aether_well", 0))
	var r_weave := int(ranks.get("spellweaver", 0))
	var r_elix := int(ranks.get("elixir_alchemist", 0))
	var r_star := int(ranks.get("starfire_surge", 0))
	var r_phx := int(ranks.get("phoenix_vessel", 0))
	var r_emb := int(ranks.get("eternal_ember", 0))

	var atk_mult: float = 1.0 + 0.08 * float(r_keen) + 0.10 * float(r_sunder) + 0.08 * float(r_flurry) + (0.15 if r_titan > 0 else 0.0)
	var atk_spd: float = 1.0 + 0.08 * float(r_exec) + 0.08 * float(r_tempo) + 0.10 * float(r_flurry) + (0.18 if r_gale > 0 else 0.0)
	var stam_cost_mult: float = maxf(0.45, 1.0 - 0.12 * float(r_grip) - 0.08 * float(r_tempo) - (0.15 if r_gale > 0 else 0.0))
	var cd_mult: float = maxf(0.45, 1.0 - 0.10 * float(r_wind) - 0.10 * float(r_weave) - (0.20 if r_emb > 0 else 0.0))
	var bonus_flasks: int = (1 if r_emb > 0 else 0) + (1 if r_phx >= 2 else 0)

	return {
		"atk_mult": atk_mult,
		"heavy_charge_mult": maxf(0.45, 1.0 - 0.14 * float(r_hvy)),
		"heavy_dmg_mult": 1.0 + 0.12 * float(r_hvy) + 0.16 * float(r_exec),
		"parry_bonus": 0.04 * float(r_pry) + 0.04 * float(r_shadow),
		"block_mult": maxf(0.35, 1.0 - 0.12 * float(r_pry) - 0.10 * float(r_bastion)),
		"kb_mult": 1.0 + 0.18 * float(r_sunder) + (0.25 if r_titan > 0 else 0.0),
		"heavy_shockwave": r_titan > 0,
		"stam_cost_mult": stam_cost_mult,

		"move_mult": 1.0 + 0.05 * float(r_fleet) + 0.07 * float(r_wind) + (0.12 if r_gale > 0 else 0.0),
		"sprint_cost_mult": maxf(0.40, 1.0 - 0.14 * float(r_fleet)),
		"roll_cost_mult": maxf(0.40, 1.0 - 0.16 * float(r_froll) - 0.12 * float(r_zephyr)),
		"roll_cd_sub": 0.05 * float(r_froll),
		"roll_dur_add": 0.04 * float(r_ifr),
		"stam_regen_mult": 1.0 + 0.12 * float(r_ifr) + 0.14 * float(r_wind) + 0.12 * float(r_vang) + 0.22 * float(r_zephyr),
		"atk_speed_mult": atk_spd,

		"bonus_hp": 16 * r_vit + 15 * r_grip + 22 * r_bastion + 28 * r_vang + 18 * r_elix + 25 * r_phx,
		"bonus_flask_heal": 9 * r_vit + 18 * r_elix,
		"bonus_mana": 20.0 * float(r_arc) + 30.0 * float(r_well) + 25.0 * float(r_star),
		"mana_regen_mult": 1.0 + 0.22 * float(r_arc) + 0.15 * float(r_well),
		"skill_dmg_mult": 1.0 + 0.12 * float(r_skl) + 0.10 * float(r_shadow) + 0.14 * float(r_weave) + 0.18 * float(r_star) + (0.30 if r_emb > 0 else 0.0),
		"bonus_flasks": bonus_flasks,
		"skill_cd_mult": cd_mult,
	}
