extends RefCounted

# Visual Node Passive Skill Tree (Borderlands 2 / Skyrim / Fallout 4 style)
# Modifies core attacks, heavy charges, rolls, blocks/parries, flasks, and skill cooldowns.

const BRANCHES: Array[Dictionary] = [
	{"id": "warcraft", "name": "WARCRAFT", "color": Color(0.96, 0.45, 0.36, 1.0), "x": 85.0},
	{"id": "skirmisher", "name": "SKIRMISHER", "color": Color(0.38, 0.92, 0.68, 1.0), "x": 260.0},
	{"id": "arcanist", "name": "ARCANIST", "color": Color(0.68, 0.56, 1.0, 1.0), "x": 435.0},
]

const NODES: Dictionary = {
	# === WARCRAFT (Attacks, Heavy Charge, Block/Parry) ===
	"keen_edge": {
		"name": "Keen Edge",
		"branch": "warcraft",
		"pos": Vector2(85, 34),
		"max_rank": 3,
		"reqs": [],
		"short": "ATK",
		"desc": "+8% Light & Heavy Attack Damage per rank.",
	},
	"heavy_momentum": {
		"name": "Heavy Momentum",
		"branch": "warcraft",
		"pos": Vector2(45, 96),
		"max_rank": 2,
		"reqs": ["keen_edge"],
		"short": "HVY",
		"desc": "-18% Heavy Charge Time & +15% Charged Damage per rank.",
	},
	"iron_parry": {
		"name": "Iron Parry",
		"branch": "warcraft",
		"pos": Vector2(125, 96),
		"max_rank": 2,
		"reqs": ["keen_edge"],
		"short": "PRY",
		"desc": "+0.05s Parry Window & -15% Block Stamina Cost per rank.",
	},
	"titan_breaker": {
		"name": "Titan Breaker",
		"branch": "warcraft",
		"pos": Vector2(85, 160),
		"max_rank": 1,
		"reqs": ["heavy_momentum", "iron_parry"],
		"short": "CAP",
		"desc": "CAPSTONE: +25% Knockback & Heavy attacks trigger a concussive shockwave.",
	},

	# === SKIRMISHER (Rolls, Sprint, Mobility) ===
	"fleet_foot": {
		"name": "Fleet Foot",
		"branch": "skirmisher",
		"pos": Vector2(260, 34),
		"max_rank": 3,
		"reqs": [],
		"short": "SPD",
		"desc": "+5% Move Speed & -15% Sprint Stamina Drain per rank.",
	},
	"feather_roll": {
		"name": "Feather Roll",
		"branch": "skirmisher",
		"pos": Vector2(220, 96),
		"max_rank": 2,
		"reqs": ["fleet_foot"],
		"short": "ROL",
		"desc": "-20% Roll Stamina Cost & -0.06s Roll Cooldown per rank.",
	},
	"phantom_frames": {
		"name": "Phantom Frames",
		"branch": "skirmisher",
		"pos": Vector2(300, 96),
		"max_rank": 2,
		"reqs": ["fleet_foot"],
		"short": "IFR",
		"desc": "+0.05s Roll i-frames & +14% Stamina Regen per rank.",
	},
	"gale_dancer": {
		"name": "Gale Dancer",
		"branch": "skirmisher",
		"pos": Vector2(260, 160),
		"max_rank": 1,
		"reqs": ["feather_roll", "phantom_frames"],
		"short": "CAP",
		"desc": "CAPSTONE: +14% Attack Speed with every weapon archetype.",
	},

	# === ARCANIST (Vitality, Mana, Flasks, Skills) ===
	"battle_vitality": {
		"name": "Battle Vitality",
		"branch": "arcanist",
		"pos": Vector2(435, 34),
		"max_rank": 3,
		"reqs": [],
		"short": "VIT",
		"desc": "+15 Max HP & +8 Flask Healing per rank.",
	},
	"arcane_conduit": {
		"name": "Arcane Conduit",
		"branch": "arcanist",
		"pos": Vector2(395, 96),
		"max_rank": 2,
		"reqs": ["battle_vitality"],
		"short": "MNA",
		"desc": "+20 Max Mana & +25% Mana Regen per rank.",
	},
	"skill_mastery": {
		"name": "Skill Mastery",
		"branch": "arcanist",
		"pos": Vector2(475, 96),
		"max_rank": 2,
		"reqs": ["battle_vitality"],
		"short": "SKL",
		"desc": "+12% Weapon & Armor Active Skill Damage per rank.",
	},
	"eternal_ember": {
		"name": "Eternal Ember",
		"branch": "arcanist",
		"pos": Vector2(435, 160),
		"max_rank": 1,
		"reqs": ["arcane_conduit", "skill_mastery"],
		"short": "CAP",
		"desc": "CAPSTONE: +1 Max Healing Flask & -18% All Active Skill Cooldowns.",
	},
}


static func get_branch_color(branch_id: String) -> Color:
	for b in BRANCHES:
		if b["id"] == branch_id:
			return b["color"]
	return Color(0.95, 0.86, 0.52, 1.0)


static func compute_modifiers(ranks: Dictionary) -> Dictionary:
	var r_keen := int(ranks.get("keen_edge", 0))
	var r_hvy := int(ranks.get("heavy_momentum", 0))
	var r_pry := int(ranks.get("iron_parry", 0))
	var r_titan := int(ranks.get("titan_breaker", 0))

	var r_fleet := int(ranks.get("fleet_foot", 0))
	var r_froll := int(ranks.get("feather_roll", 0))
	var r_ifr := int(ranks.get("phantom_frames", 0))
	var r_gale := int(ranks.get("gale_dancer", 0))

	var r_vit := int(ranks.get("battle_vitality", 0))
	var r_arc := int(ranks.get("arcane_conduit", 0))
	var r_skl := int(ranks.get("skill_mastery", 0))
	var r_emb := int(ranks.get("eternal_ember", 0))

	return {
		"atk_mult": 1.0 + 0.08 * float(r_keen),
		"heavy_charge_mult": maxf(0.55, 1.0 - 0.18 * float(r_hvy)),
		"heavy_dmg_mult": 1.0 + 0.15 * float(r_hvy),
		"parry_bonus": 0.05 * float(r_pry),
		"block_mult": maxf(0.5, 1.0 - 0.15 * float(r_pry)),
		"kb_mult": 1.25 if r_titan > 0 else 1.0,
		"heavy_shockwave": r_titan > 0,

		"move_mult": 1.0 + 0.05 * float(r_fleet),
		"sprint_cost_mult": maxf(0.45, 1.0 - 0.15 * float(r_fleet)),
		"roll_cost_mult": maxf(0.5, 1.0 - 0.20 * float(r_froll)),
		"roll_cd_sub": 0.06 * float(r_froll),
		"roll_dur_add": 0.05 * float(r_ifr),
		"stam_regen_mult": 1.0 + 0.14 * float(r_ifr),
		"atk_speed_mult": 1.14 if r_gale > 0 else 1.0,

		"bonus_hp": 15 * r_vit,
		"bonus_flask_heal": 8 * r_vit,
		"bonus_mana": 20.0 * float(r_arc),
		"mana_regen_mult": 1.0 + 0.25 * float(r_arc),
		"skill_dmg_mult": 1.0 + 0.12 * float(r_skl),
		"bonus_flasks": 1 if r_emb > 0 else 0,
		"skill_cd_mult": 0.82 if r_emb > 0 else 1.0,
	}
