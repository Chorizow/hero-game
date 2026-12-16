extends Node

# Companions start noticeably modest/weak at hire so the player is the primary
# carry early on, while companions scale up as they are geared and upgraded.
const VOCATIONS := {
	"fighter": {
		"id": "fighter",
		"label": "TANK",
		"title": "Knight",
		"texture": "res://assets/textures/companion_fighter.png",
		"max_hp": 110,
		"move_speed": 82.0,
		"damage": 9,
		"knockback": 110.0,
		"attack_range": 28.0,
		"preferred_range": 24.0,
		"attack_cooldown": 0.62,
		"is_ranged": false,
		"can_heal": false,
		"dodge_cooldown": 2.0,
		"slash_color": Color(0.95, 0.85, 0.45, 0.9),
		"formation_offset": Vector2(22, -16),
	},
	"ranger": {
		"id": "ranger",
		"label": "BOW",
		"title": "Ranger",
		"texture": "res://assets/textures/companion_ranger.png",
		"max_hp": 78,
		"move_speed": 88.0,
		"damage": 9,
		"knockback": 75.0,
		"attack_range": 130.0,
		"preferred_range": 96.0,
		"attack_cooldown": 0.90,
		"is_ranged": true,
		"can_heal": false,
		"dodge_cooldown": 1.6,
		"slash_color": Color(0.45, 0.96, 0.65, 0.9),
		"formation_offset": Vector2(-24, 16),
	},
	"mage": {
		"id": "mage",
		"label": "HEAL",
		"title": "Arcanist",
		"texture": "res://assets/textures/companion_mage.png",
		"max_hp": 72,
		"move_speed": 80.0,
		"damage": 8,
		"knockback": 65.0,
		"attack_range": 125.0,
		"preferred_range": 102.0,
		"attack_cooldown": 1.02,
		"is_ranged": true,
		"can_heal": true,
		"dodge_cooldown": 1.9,
		"slash_color": Color(0.55, 0.86, 1.0, 0.9),
		"formation_offset": Vector2(24, 18),
	},
	"rogue": {
		"id": "rogue",
		"label": "FAST",
		"title": "Blade",
		"texture": "res://assets/textures/companion_rogue.png",
		"max_hp": 84,
		"move_speed": 100.0,
		"damage": 8,
		"knockback": 70.0,
		"attack_range": 24.0,
		"preferred_range": 20.0,
		"attack_cooldown": 0.42,
		"is_ranged": false,
		"can_heal": false,
		"dodge_cooldown": 1.25,
		"slash_color": Color(0.45, 0.96, 0.92, 0.9),
		"formation_offset": Vector2(-22, -16),
	},
}

const VOCATION_ORDER: Array[String] = ["fighter", "ranger", "mage", "rogue"]

const NPC_ROSTER: Array[Dictionary] = [
	{"id": "rowan", "name": "Rowan", "vocation": "fighter", "role": "SHIELD TANK", "cost": 20},
	{"id": "lyra", "name": "Lyra", "vocation": "ranger", "role": "BOW SNIPER", "cost": 20},
	{"id": "solis", "name": "Solis", "vocation": "mage", "role": "HEAL MAGE", "cost": 25},
	{"id": "nyx", "name": "Nyx", "vocation": "rogue", "role": "FAST BLADE", "cost": 20},
]


static func get_vocation(vocation_id: String) -> Dictionary:
	if VOCATIONS.has(vocation_id):
		return VOCATIONS[vocation_id]
	return VOCATIONS["fighter"]
