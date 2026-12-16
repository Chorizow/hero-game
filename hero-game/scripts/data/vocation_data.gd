extends Node

const VOCATIONS := {
	"fighter": {
		"id": "fighter",
		"label": "TANK",
		"title": "Knight",
		"texture": "res://assets/textures/companion_fighter.png",
		"max_hp": 125,
		"move_speed": 84.0,
		"damage": 20,
		"knockback": 135.0,
		"attack_range": 28.0,
		"preferred_range": 24.0,
		"attack_cooldown": 0.48,
		"is_ranged": false,
		"can_heal": false,
		"dodge_cooldown": 1.8,
		"slash_color": Color(0.95, 0.85, 0.45, 0.9),
		"formation_offset": Vector2(22, -16),
	},
	"ranger": {
		"id": "ranger",
		"label": "BOW",
		"title": "Ranger",
		"texture": "res://assets/textures/companion_ranger.png",
		"max_hp": 85,
		"move_speed": 90.0,
		"damage": 19,
		"knockback": 85.0,
		"attack_range": 135.0,
		"preferred_range": 96.0,
		"attack_cooldown": 0.72,
		"is_ranged": true,
		"can_heal": false,
		"dodge_cooldown": 1.4,
		"slash_color": Color(0.45, 0.96, 0.65, 0.9),
		"formation_offset": Vector2(-24, 16),
	},
	"mage": {
		"id": "mage",
		"label": "HEAL",
		"title": "Arcanist",
		"texture": "res://assets/textures/companion_mage.png",
		"max_hp": 80,
		"move_speed": 82.0,
		"damage": 17,
		"knockback": 75.0,
		"attack_range": 130.0,
		"preferred_range": 102.0,
		"attack_cooldown": 0.85,
		"is_ranged": true,
		"can_heal": true,
		"dodge_cooldown": 1.7,
		"slash_color": Color(0.55, 0.86, 1.0, 0.9),
		"formation_offset": Vector2(24, 18),
	},
	"rogue": {
		"id": "rogue",
		"label": "FAST",
		"title": "Blade",
		"texture": "res://assets/textures/companion_rogue.png",
		"max_hp": 90,
		"move_speed": 104.0,
		"damage": 16,
		"knockback": 80.0,
		"attack_range": 24.0,
		"preferred_range": 20.0,
		"attack_cooldown": 0.30,
		"is_ranged": false,
		"can_heal": false,
		"dodge_cooldown": 1.05,
		"slash_color": Color(0.45, 0.96, 0.92, 0.9),
		"formation_offset": Vector2(-22, -16),
	},
}

const VOCATION_ORDER: Array[String] = ["fighter", "ranger", "mage", "rogue"]

const NPC_ROSTER: Array[Dictionary] = [
	{"id": "rowan", "name": "Rowan", "vocation": "fighter", "role": "SHIELD TANK", "cost": 40},
	{"id": "lyra", "name": "Lyra", "vocation": "ranger", "role": "BOW SNIPER", "cost": 35},
	{"id": "solis", "name": "Solis", "vocation": "mage", "role": "HEAL MAGE", "cost": 45},
	{"id": "nyx", "name": "Nyx", "vocation": "rogue", "role": "FAST BLADE", "cost": 35},
]


static func get_vocation(vocation_id: String) -> Dictionary:
	if VOCATIONS.has(vocation_id):
		return VOCATIONS[vocation_id]
	return VOCATIONS["fighter"]
