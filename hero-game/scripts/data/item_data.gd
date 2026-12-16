extends RefCounted

# Hero Game v0.8.0 — Focused 6-Weapon Monster Hunter Arsenal + 3-Piece Armor Sets + Rarity Affixes.
# Hero and Partner can wield any of the 6 core weapons:
# Sword & Shield, Greatsword, Dual Swords, Daggers, Arcane Staff, and Longbow.

const CORE_WEAPON_IDS: Array[String] = [
	"iron_longsword",
	"claymore_greatsword",
	"twin_fang_blades",
	"shadow_daggers",
	"astral_staff",
	"yew_longbow",
]

const ITEMS: Dictionary = {
	# ======================== 6 CORE WEAPONS ========================
	"iron_longsword": {
		"name": "Haven Sword & Shield",
		"type": "weapon",
		"slot": "weapon",
		"style": "sword_shield",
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
		"desc": "Protector's knight blade. Hold LMB for blocking Guard-Thrust; shines with parries & party buffs.",
		"value": 50,
	},
	"claymore_greatsword": {
		"name": "Titan Claymore",
		"type": "weapon",
		"slot": "weapon",
		"style": "greatsword",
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
		"desc": "Colossal 2H greatsword. Slow sweeping arcs; Hold LMB for 3-tier True Overhead Charge slam!",
		"value": 120,
	},
	"twin_fang_blades": {
		"name": "Tempest Dual Swords",
		"type": "weapon",
		"slot": "weapon",
		"style": "dual_swords",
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
		"desc": "Matched twin sabers. Blistering combos; Hold LMB for a spinning Whirlwind Dash!",
		"value": 95,
	},
	"shadow_daggers": {
		"name": "Nightfall Daggers",
		"type": "weapon",
		"slot": "weapon",
		"style": "daggers",
		"two_handed": true,
		"damage": 16,
		"reach": 22.0,
		"speed_mult": 1.68,
		"knockback": 75.0,
		"ammo_type": "",
		"skills": ["viper_fang", "smoke_step"],
		"tint": Color(0.78, 0.72, 1.18, 1.0),
		"scale": Vector2(0.84, 0.84),
		"icon": "res://assets/textures/items/wpn_dual_blades.png",
		"desc": "Razor-fast twin daggers. Huge execution crits; Hold LMB for Shadow Blink-Strike!",
		"value": 90,
	},
	"astral_staff": {
		"name": "Astral Greatstaff",
		"type": "weapon",
		"slot": "weapon",
		"style": "staff",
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
		"desc": "Arcane catalyst. Hold LMB to channel an Arcane Nova at cursor; heals allies with Sanctuary Sigil.",
		"value": 115,
	},
	"yew_longbow": {
		"name": "Windrunner Longbow",
		"type": "weapon",
		"slot": "weapon",
		"style": "bow",
		"two_handed": true,
		"damage": 28,
		"reach": 205.0,
		"speed_mult": 0.96,
		"knockback": 120.0,
		"ammo_type": "iron_arrow",
		"skills": ["arrow_rain", "vault_shot"],
		"tint": Color(0.95, 0.84, 0.60, 1.0),
		"scale": Vector2(1.04, 1.28),
		"icon": "res://assets/textures/items/wpn_bow.png",
		"desc": "Precision longbow. Hold LMB for a piercing Sweet-Spot Power Shot; rains volleys on groups.",
		"value": 90,
	},

	# ======================== OFFHAND SHIELD ========================
	"iron_kite_shield": {
		"name": "Haven Kite Shield",
		"type": "offhand",
		"slot": "offhand",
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

	# ======================== AMMO & COINS ========================
	"iron_arrow": {
		"name": "Iron Arrows",
		"type": "ammo",
		"slot": "ammo",
		"stackable": true,
		"max_stack": 999,
		"damage_bonus": 5,
		"icon": "res://assets/textures/items/ammo_arrow.png",
		"desc": "Fletched iron-tip arrows. Used automatically by Bows.",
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
	"iron_longsword": "res://assets/textures/held/held_longsword.png",
	"claymore_greatsword": "res://assets/textures/held/held_claymore.png",
	"twin_fang_blades": "res://assets/textures/held/held_dual_blades.png",
	"shadow_daggers": "res://assets/textures/held/held_dual_blades.png",
	"astral_staff": "res://assets/textures/held/held_staff.png",
	"yew_longbow": "res://assets/textures/held/held_bow.png",
	"iron_kite_shield": "res://assets/textures/held/held_kite_shield.png",
}


static func get_item(item_id: String) -> Dictionary:
	if ITEMS.has(item_id):
		return ITEMS[item_id]
	return ITEMS["iron_longsword"] if item_id != "" else {}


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
	lines.append(title.to_upper())
	var t: String = String(cfg.get("type", "item"))
	if t == "weapon":
		var hand: String = "2H" if bool(cfg.get("two_handed", false)) else "1H"
		lines.append("%s %s | DMG %d | SPD %.2fx | RNG %d" % [hand, String(cfg.get("style", "")).to_upper(), int(cfg.get("damage", 20)), float(cfg.get("speed_mult", 1.0)), int(cfg.get("reach", 26))])
		var sks: Array = cfg.get("skills", [])
		if sks.size() >= 2:
			var s1: String = String(get_active_skill(String(sks[0])).get("name", String(sks[0])))
			var s2: String = String(get_active_skill(String(sks[1])).get("name", String(sks[1])))
			lines.append("SKILLS: [1]%s  [2]%s" % [s1, s2])
		if String(cfg.get("ammo_type", "")) != "":
			lines.append("USES AMMO: %s" % String(get_item(String(cfg["ammo_type"])).get("name", "")))
	elif t == "armor" or t == "offhand":
		lines.append("ARMOR +%d | PHYS %d%% FIRE %d%% ARC %d%%" % [int(cfg.get("armor", 0)), int(cfg.get("res_phys", 0)), int(cfg.get("res_fire", 0)), int(cfg.get("res_arcane", 0))])
		var sid: String = String(cfg.get("set_id", ""))
		if sid != "":
			var sb: Dictionary = get_set_bonus(sid)
			lines.append("SET: %s" % String(sb.get("name", sid)))
			lines.append("3PC: %s" % String(sb.get("desc", "")))
	elif t == "ammo":
		lines.append("AMMO BONUS: +%d DMG" % int(cfg.get("damage_bonus", 0)))
	lines.append(String(cfg.get("desc", "")))
	return "\n".join(lines)
