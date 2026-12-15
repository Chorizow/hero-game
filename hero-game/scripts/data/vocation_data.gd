extends Node

const VOCATIONS := {
	"fighter": {
		"id": "fighter",
		"label": "FGTR",
		"title": "Fighter",
		"texture": "res://assets/textures/companion_fighter.png",
		"max_hp": 120,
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
		"formation_offset": Vector2(22, -18),
	},
	"ranger": {
		"id": "ranger",
		"label": "RNGR",
		"title": "Ranger",
		"texture": "res://assets/textures/companion_ranger.png",
		"max_hp": 80,
		"move_speed": 90.0,
		"damage": 18,
		"knockback": 85.0,
		"attack_range": 135.0,
		"preferred_range": 96.0,
		"attack_cooldown": 0.72,
		"is_ranged": true,
		"can_heal": false,
		"dodge_cooldown": 1.4,
		"slash_color": Color(0.45, 0.96, 0.65, 0.9),
		"formation_offset": Vector2(-28, 18),
	},
	"mage": {
		"id": "mage",
		"label": "MAGE",
		"title": "Mage",
		"texture": "res://assets/textures/companion_mage.png",
		"max_hp": 75,
		"move_speed": 82.0,
		"damage": 16,
		"knockback": 75.0,
		"attack_range": 130.0,
		"preferred_range": 102.0,
		"attack_cooldown": 0.85,
		"is_ranged": true,
		"can_heal": true,
		"dodge_cooldown": 1.7,
		"slash_color": Color(0.55, 0.86, 1.0, 0.9),
		"formation_offset": Vector2(26, 22),
	},
	"rogue": {
		"id": "rogue",
		"label": "ROGE",
		"title": "Rogue",
		"texture": "res://assets/textures/companion_rogue.png",
		"max_hp": 85,
		"move_speed": 104.0,
		"damage": 15,
		"knockback": 80.0,
		"attack_range": 24.0,
		"preferred_range": 20.0,
		"attack_cooldown": 0.30,
		"is_ranged": false,
		"can_heal": false,
		"dodge_cooldown": 1.05,
		"slash_color": Color(0.45, 0.96, 0.92, 0.9),
		"formation_offset": Vector2(-24, -18),
	},
}

const VOCATION_ORDER: Array[String] = ["fighter", "ranger", "mage", "rogue"]

const NPC_ROSTER: Array[Dictionary] = [
	{"id": "lyra", "name": "Lyra", "vocation": "ranger"},
	{"id": "solis", "name": "Solis", "vocation": "mage"},
	{"id": "bram", "name": "Bram", "vocation": "fighter"},
	{"id": "vex", "name": "Vex", "vocation": "rogue"},
]


static func get_vocation(vocation_id: String) -> Dictionary:
	if VOCATIONS.has(vocation_id):
		return VOCATIONS[vocation_id]
	return VOCATIONS["fighter"]
