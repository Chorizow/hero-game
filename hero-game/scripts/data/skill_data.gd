extends RefCounted

const SKILLS := {
	"circular_sweep": {
		"id": "circular_sweep",
		"name": "Circular Sweep",
		"short_name": "SWEEP",
		"vocation": "fighter",
		"stamina_cost": 24.0,
		"mana_cost": 0.0,
		"cooldown": 2.0,
		"damage": 34,
		"knockback": 185.0,
		"radius": 36.0,
		"stun_duration": 0.0,
		"color": Color(1.0, 0.88, 0.42, 1.0),
	},
	"dash_stab": {
		"id": "dash_stab",
		"name": "Dash Stab",
		"short_name": "STAB",
		"vocation": "fighter",
		"stamina_cost": 22.0,
		"mana_cost": 0.0,
		"cooldown": 2.2,
		"damage": 48,
		"knockback": 195.0,
		"dash_speed": 285.0,
		"dash_duration": 0.2,
		"stun_duration": 0.0,
		"color": Color(0.68, 0.94, 1.0, 1.0),
	},
	"shield_bash": {
		"id": "shield_bash",
		"name": "Shield Bash",
		"short_name": "BASH",
		"vocation": "fighter",
		"stamina_cost": 20.0,
		"mana_cost": 0.0,
		"cooldown": 3.0,
		"damage": 22,
		"knockback": 215.0,
		"length": 28.0,
		"width": 22.0,
		"stun_duration": 1.9,
		"color": Color(0.55, 0.88, 1.0, 1.0),
	},
	"divine_smite": {
		"id": "divine_smite",
		"name": "Divine Smite",
		"short_name": "SMITE",
		"vocation": "fighter",
		"stamina_cost": 12.0,
		"mana_cost": 30.0,
		"cooldown": 3.5,
		"damage": 76,
		"knockback": 235.0,
		"length": 50.0,
		"width": 28.0,
		"stun_duration": 0.4,
		"color": Color(1.0, 0.94, 0.45, 1.0),
	},
}

const DEFAULT_FIGHTER_LOADOUT: Array[String] = [
	"circular_sweep",
	"dash_stab",
	"shield_bash",
	"divine_smite",
]


static func get_skill(skill_id: String) -> Dictionary:
	if SKILLS.has(skill_id):
		return SKILLS[skill_id]
	return {}
