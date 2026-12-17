extends Node

signal progression_changed

const RpgData = preload("res://scripts/data/rpg_data.gd")
const SkillTreeData = preload("res://scripts/data/skill_tree_data.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const ItemData = preload("res://scripts/data/item_data.gd")

var current_class_id: String = "vanguard"
var level: int = 1
var xp: int = 0
var xp_to_next: int = 260
var stat_points: int = 0
var skill_points: int = 0
var renown: int = 0

var stats: Dictionary = {"str": 12, "dex": 9, "int": 6, "vit": 12, "end": 11}
var unlocked_nodes: Dictionary = {}
var tree_ranks: Dictionary = {}

var equipped_weapon_id: String = "iron_longsword"
var owned_weapons: Dictionary = {"iron_longsword": 0}
# Weapon blueprints unlocked via Borrak (Blacksmith) with XP so they spawn in dungeon runs
var unlocked_blueprints: Array[String] = ["iron_longsword", "yew_longbow", "astral_staff"]
# Permanent Haven XP Soul Blessings (Dead Cells-style roguelite meta-perks)
var meta_perks: Dictionary = {
	"gold_vault": 0,
	"merchant_tier": 0,
	"drop_fortune": 0,
	"extra_flask": 0,
	"xp_scholar": 0,
}

const META_PERK_DEFS: Array[Dictionary] = [
	{"id": "gold_vault", "name": "GOLD VAULT", "desc": "KEEP +100G BETWEEN RUNS (50G BASE)", "max": 5, "base_xp": 120, "step_xp": 100},
	{"id": "merchant_tier", "name": "MERCHANT GUILD", "desc": "UNLOCK T2/T3 MAREN STOCK", "max": 2, "base_xp": 220, "step_xp": 280},
	{"id": "drop_fortune", "name": "FORTUNE FAVOR", "desc": "+15% GOLD & DROP RATE", "max": 4, "base_xp": 140, "step_xp": 110},
	{"id": "extra_flask", "name": "MENDING FLASK", "desc": "+1 MAX HEALING FLASK", "max": 3, "base_xp": 180, "step_xp": 160},
	{"id": "xp_scholar", "name": "SCHOLAR SOUL", "desc": "+15% XP GAINED PER RANK", "max": 4, "base_xp": 130, "step_xp": 105},
]

var gold: int = 25
var resources: Dictionary = {"iron_ore": 1, "ember_shard": 0}


func _ready() -> void:
	call_deferred("apply_to_hero")


func select_starting_class(class_id: String) -> void:
	if not RpgData.STARTING_CLASSES.has(class_id):
		return
	var cfg: Dictionary = RpgData.STARTING_CLASSES[class_id]
	current_class_id = class_id
	stats = cfg["stats"].duplicate()
	var starter: String = cfg["starter_weapon"]
	if not owned_weapons.has(starter):
		owned_weapons[starter] = 0
	equipped_weapon_id = starter
	apply_to_hero()
	progression_changed.emit()


func get_perk_rank(perk_id: String) -> int:
	return maxi(0, int(meta_perks.get(perk_id, 0)))


func get_meta_perk_defs() -> Array[Dictionary]:
	return META_PERK_DEFS


func get_gold_retention_cap() -> int:
	return 50 + get_perk_rank("gold_vault") * 100


func get_merchant_stock_tier() -> int:
	return get_perk_rank("merchant_tier")


func get_gold_bonus_mult() -> float:
	return 1.0 + float(get_perk_rank("drop_fortune")) * 0.15


func get_xp_bonus_mult() -> float:
	return 1.0 + float(get_perk_rank("xp_scholar")) * 0.15


func get_meta_perk_cost(perk_id: String) -> int:
	for d in META_PERK_DEFS:
		if String(d["id"]) == perk_id:
			var r: int = get_perk_rank(perk_id)
			return int(d["base_xp"]) + r * int(d["step_xp"])
	return 9999


func buy_meta_perk(perk_id: String) -> bool:
	for d in META_PERK_DEFS:
		if String(d["id"]) == perk_id:
			var r: int = get_perk_rank(perk_id)
			if r >= int(d["max"]):
				return false
			var cost: int = get_meta_perk_cost(perk_id)
			if xp < cost:
				return false
			xp -= cost
			meta_perks[perk_id] = r + 1
			apply_to_hero()
			progression_changed.emit()
			return true
	return false


func get_skill_node_xp_cost(tier_num: int) -> int:
	match clampi(tier_num, 1, 5):
		1: return 100
		2: return 180
		3: return 300
		4: return 460
		_: return 650


func grant_rewards(xp_amount: int, gold_amount: int, ore_drop: int = 0, ember_drop: int = 0, world_pos: Vector2 = Vector2.ZERO) -> void:
	var scaled_xp: int = int(roundf(float(xp_amount) * get_xp_bonus_mult())) if xp_amount > 0 else 0
	var scaled_gold: int = int(roundf(float(gold_amount) * get_gold_bonus_mult())) if gold_amount > 0 else 0
	xp += scaled_xp
	gold += scaled_gold
	var _w_inv: Node = get_parent().get_node_or_null("InventoryManager") if get_parent() != null else null
	if _w_inv != null and _w_inv.has_method("add_coins") and scaled_gold > 0:
		_w_inv.add_coins(scaled_gold)
		gold = int(_w_inv.get_total_coins())
	resources["iron_ore"] = int(resources.get("iron_ore", 0)) + ore_drop
	resources["ember_shard"] = int(resources.get("ember_shard", 0)) + ember_drop

	var arena := get_parent()
	var hud: Node = arena.get_node_or_null("Hud") if arena != null else null
	var parts: Array[String] = []
	if scaled_xp > 0:
		parts.append("+%d XP" % scaled_xp)
	if scaled_gold > 0:
		parts.append("+%dG" % scaled_gold)
	if ore_drop > 0:
		parts.append("+%d ORE" % ore_drop)
	if ember_drop > 0:
		parts.append("+%d AETH" % ember_drop)
	if not parts.is_empty():
		var msg: String = " ".join(parts)
		if arena != null and world_pos != Vector2.ZERO:
			CombatVfx.spawn_popup(arena, world_pos + Vector2(0, -8), msg, Color(0.58, 0.98, 0.80, 1.0) if scaled_xp > 0 else Color(1.0, 0.88, 0.42, 1.0))
		if hud != null and hud.has_method("show_toast"):
			hud.show_toast(msg, Color(0.58, 0.98, 0.80, 1.0) if scaled_xp > 0 else Color(1.0, 0.9, 0.48, 1.0))

	apply_to_hero()
	progression_changed.emit()


func spend_stat_point(stat_key: String) -> bool:
	if stat_points <= 0 or not stats.has(stat_key):
		return false
	stat_points -= 1
	stats[stat_key] = int(stats[stat_key]) + 1
	var arena := get_parent()
	var drm_st: Node = arena.get_node_or_null("DungeonRunManager") if arena != null else null
	if drm_st != null and drm_st.has_method("record_stat_chosen"):
		drm_st.record_stat_chosen(stat_key)
	apply_to_hero()
	progression_changed.emit()
	return true


func get_gold_cost_for_level(from_level: int) -> int:
	return int(roundf(45.0 * pow(1.22, float(maxi(0, from_level - 1)))))


func get_pending_gold_cost(total_pts: int) -> int:
	var paid_pts: int = maxi(0, total_pts - stat_points)
	var cost: int = 0
	for i in range(paid_pts):
		cost += get_gold_cost_for_level(level + i)
	return cost


func commit_level_up_allocations(pending: Dictionary, inv: Node) -> bool:
	var total_pts: int = 0
	for k in pending.keys():
		total_pts += maxi(0, int(pending[k]))
	if total_pts <= 0:
		return false
	var gold_cost: int = get_pending_gold_cost(total_pts)
	var cur_gold: int = int(inv.get_total_coins()) if (inv != null and inv.has_method("get_total_coins")) else gold
	if cur_gold < gold_cost:
		return false
	if gold_cost > 0:
		if inv != null and inv.has_method("set_total_coins"):
			inv.set_total_coins(cur_gold - gold_cost)
		gold = cur_gold - gold_cost
	var paid_pts: int = maxi(0, total_pts - stat_points)
	stat_points = maxi(0, stat_points - total_pts)
	level += paid_pts
	var arena := get_parent()
	var drm_st: Node = arena.get_node_or_null("DungeonRunManager") if arena != null else null
	for _i in range(paid_pts):
		if drm_st != null and drm_st.has_method("record_level_up"):
			drm_st.record_level_up()
	for k in pending.keys():
		var add_v: int = maxi(0, int(pending[k]))
		if add_v > 0 and stats.has(k):
			stats[k] = int(stats[k]) + add_v
			for _j in range(add_v):
				if drm_st != null and drm_st.has_method("record_stat_chosen"):
					drm_st.record_stat_chosen(String(k))
	apply_to_hero()
	progression_changed.emit()
	return true


func compute_derived_preview(test_stats: Dictionary) -> Dictionary:
	var hero := _find_hero()
	var wid: String = equipped_weapon_id
	var arm_bonus: int = 0
	var world_p := get_parent()
	if world_p != null:
		var inv_p := world_p.get_node_or_null("InventoryManager")
		if inv_p != null and inv_p.has_method("get_equipped_weapon_id"):
			wid = String(inv_p.get_equipped_weapon_id(true))
		if inv_p != null and inv_p.has_method("get_armor_totals"):
			var arm_d: Dictionary = inv_p.get_armor_totals(true)
			arm_bonus += int(arm_d.get("armor", 0))
			var aset: String = String(arm_d.get("active_set", ""))
			if aset != "":
				arm_bonus += int(ItemData.get_set_bonus(aset).get("bonus_hp", 0))
	var icfg: Dictionary = ItemData.get_item(wid)
	var style: String = String(icfg.get("style", "unarmed"))
	var base: float = float(icfg.get("damage", 3))
	var upg: int = int(owned_weapons.get(wid, 0))
	var s_str: int = int(test_stats.get("str", stats["str"]))
	var s_dex: int = int(test_stats.get("dex", stats["dex"]))
	var s_int: int = int(test_stats.get("int", stats["int"]))
	var s_vit: int = int(test_stats.get("vit", stats["vit"]))
	var s_end: int = int(test_stats.get("end", stats["end"]))
	var stat_bonus: float = 0.0
	if style == "unarmed":
		stat_bonus = maxf(0.0, float(s_str - 10)) * 0.25
	elif style in ["bow", "daggers", "dual_swords"]:
		stat_bonus = maxf(0.0, float(s_dex - 9)) * 0.65 + maxf(0.0, float(s_str - 12)) * 0.20
	elif style in ["staff", "book"]:
		stat_bonus = maxf(0.0, float(s_int - 6)) * 0.70
	else:
		stat_bonus = maxf(0.0, float(s_str - 12)) * 0.75 + maxf(0.0, float(s_dex - 9)) * 0.20
	var total_atk: float = base + float(upg) * 2.5 + stat_bonus
	if unlocked_nodes.has("blade_mastery") and style != "unarmed":
		total_atk *= 1.14
	var atk_val: int = maxi(2, int(roundf(total_atk)))
	var w_style: String = String(hero.weapon_style) if (hero != null and "weapon_style" in hero) else style
	var class_base: int = ItemData.get_class_base_hp(w_style)
	var tree_hp: int = int(hero._tree_bonus_hp) if (hero != null and "_tree_bonus_hp" in hero) else 0
	var max_hp: int = maxi(50, class_base + (s_vit - 10) * 3 + (25 if unlocked_nodes.has("iron_vitality") else 0) + arm_bonus + tree_hp)
	var max_stam: int = int(roundf(70.0 + float(s_end) * 3.0 + (25.0 if unlocked_nodes.has("relentless_endurance") else 0.0)))
	var max_mp: int = int(roundf(60.0 + float(s_int) * 5.0 + (30.0 if unlocked_nodes.has("arcane_flow") else 0.0)))
	var sk_mult: float = 1.0 + float(s_str + s_int - 16) * 0.015
	if unlocked_nodes.has("divine_conduit"):
		sk_mult *= 1.25
	var sk_pct: int = int(roundf(maxf(0.85, sk_mult) * 100.0))
	return {
		"max_hp": max_hp,
		"max_mp": max_mp,
		"max_stam": max_stam,
		"atk": atk_val,
		"def": arm_bonus,
		"skill_pct": sk_pct,
	}


func can_unlock_node(node_id: String) -> bool:
	if unlocked_nodes.has(node_id):
		return false
	if not RpgData.SKILL_TREE.has(node_id):
		return false
	var cfg: Dictionary = RpgData.SKILL_TREE[node_id]
	if skill_points < int(cfg["cost"]):
		return false
	var prereq: String = cfg["prereq"]
	if prereq != "" and not unlocked_nodes.has(prereq):
		return false
	return true


func unlock_node(node_id: String) -> bool:
	if not can_unlock_node(node_id):
		return false
	var cfg: Dictionary = RpgData.SKILL_TREE[node_id]
	skill_points -= int(cfg["cost"])
	unlocked_nodes[node_id] = true
	apply_to_hero()
	progression_changed.emit()
	return true


func meets_weapon_reqs(weapon_id: String) -> bool:
	var w: Dictionary = RpgData.get_weapon(weapon_id)
	return int(stats["str"]) >= int(w["req_str"]) and int(stats["dex"]) >= int(w["req_dex"]) and int(stats["int"]) >= int(w["req_int"])


func get_missing_reqs_text(weapon_id: String) -> String:
	var w: Dictionary = RpgData.get_weapon(weapon_id)
	var parts: Array[String] = []
	if int(stats["str"]) < int(w["req_str"]):
		parts.append("STR %d" % int(w["req_str"]))
	if int(stats["dex"]) < int(w["req_dex"]):
		parts.append("DEX %d" % int(w["req_dex"]))
	if int(stats["int"]) < int(w["req_int"]):
		parts.append("INT %d" % int(w["req_int"]))
	return ", ".join(parts)


func equip_weapon(weapon_id: String) -> String:
	if not owned_weapons.has(weapon_id):
		return "Not owned."
	if not meets_weapon_reqs(weapon_id):
		return "Need: " + get_missing_reqs_text(weapon_id)
	equipped_weapon_id = weapon_id
	apply_to_hero()
	progression_changed.emit()
	return "Equipped " + get_weapon_display_name(weapon_id)


func buy_weapon(weapon_id: String) -> String:
	if owned_weapons.has(weapon_id):
		return "Already owned."
	var w: Dictionary = RpgData.get_weapon(weapon_id)
	var price: int = w["price"]
	if gold < price:
		return "Need %dG." % price
	gold -= price
	owned_weapons[weapon_id] = 0
	progression_changed.emit()
	return "Bought %s!" % w["name"]


func buy_resource(res_id: String, price: int) -> String:
	if gold < price:
		return "Need %dG." % price
	gold -= price
	resources[res_id] = int(resources.get(res_id, 0)) + 1
	progression_changed.emit()
	return "Bought +1 %s." % res_id.replace("_", " ").to_upper()


func upgrade_equipped_weapon() -> String:
	var cur_lvl: int = int(owned_weapons.get(equipped_weapon_id, 0))
	if cur_lvl >= 5:
		return "Already at max +5!"
	var ore_cost := 1 + cur_lvl
	var ember_cost := 1 if cur_lvl >= 2 else 0
	var gold_cost := 35 * (cur_lvl + 1)
	if gold < gold_cost or int(resources.get("iron_ore", 0)) < ore_cost or int(resources.get("ember_shard", 0)) < ember_cost:
		return "Need %dG, %d Ore%s." % [gold_cost, ore_cost, (", %d Aether" % ember_cost if ember_cost > 0 else "")]
	gold -= gold_cost
	resources["iron_ore"] = int(resources.get("iron_ore", 0)) - ore_cost
	resources["ember_shard"] = int(resources.get("ember_shard", 0)) - ember_cost
	owned_weapons[equipped_weapon_id] = cur_lvl + 1
	apply_to_hero()
	progression_changed.emit()
	return "Forged %s!" % get_weapon_display_name(equipped_weapon_id)


func craft_weapon(weapon_id: String) -> String:
	if owned_weapons.has(weapon_id):
		return "Already owned."
	var w: Dictionary = RpgData.get_weapon(weapon_id)
	var ore_cost: int = w["craft_ore"]
	var ember_cost: int = w["craft_ember"]
	var gold_cost: int = int(roundf(float(w["price"]) * 0.45))
	if gold < gold_cost or int(resources.get("iron_ore", 0)) < ore_cost or int(resources.get("ember_shard", 0)) < ember_cost:
		return "Need %dG, %d Ore, %d Aether." % [gold_cost, ore_cost, ember_cost]
	gold -= gold_cost
	resources["iron_ore"] = int(resources.get("iron_ore", 0)) - ore_cost
	resources["ember_shard"] = int(resources.get("ember_shard", 0)) - ember_cost
	owned_weapons[weapon_id] = 0
	progression_changed.emit()
	return "Crafted %s!" % w["name"]


func is_blueprint_unlocked(weapon_id: String) -> bool:
	return ItemData.is_pre_unlocked(weapon_id) or unlocked_blueprints.has(weapon_id)


func unlock_blueprint(weapon_id: String) -> bool:
	if unlocked_blueprints.has(weapon_id):
		return false
	unlocked_blueprints.append(weapon_id)
	progression_changed.emit()
	return true


func get_weapon_display_name(weapon_id: String) -> String:
	var w: Dictionary = RpgData.get_weapon(weapon_id)
	var lvl: int = int(owned_weapons.get(weapon_id, 0))
	return "%s +%d" % [w["name"], lvl] if lvl > 0 else w["name"]


func get_attack_power() -> int:
	var wid: String = equipped_weapon_id
	var world_p := get_parent()
	if world_p != null:
		var inv_p := world_p.get_node_or_null("InventoryManager")
		if inv_p != null and inv_p.has_method("get_equipped_weapon_id"):
			wid = String(inv_p.get_equipped_weapon_id(true))
	var icfg: Dictionary = ItemData.get_item(wid)
	var style: String = String(icfg.get("style", "unarmed"))
	var base: float = float(icfg.get("damage", 3))
	var upg: int = int(owned_weapons.get(wid, 0))
	var stat_bonus: float = 0.0
	if style == "unarmed":
		stat_bonus = maxf(0.0, float(int(stats["str"]) - 10)) * 0.20
	elif style in ["bow", "daggers", "dual_swords", "crossbow"]:
		stat_bonus = maxf(0.0, float(int(stats["dex"]) - 9)) * 0.45 + maxf(0.0, float(int(stats["str"]) - 12)) * 0.14
	elif style in ["staff", "book", "wand"]:
		stat_bonus = maxf(0.0, float(int(stats["int"]) - 6)) * 0.48
	else:
		stat_bonus = maxf(0.0, float(int(stats["str"]) - 12)) * 0.50 + maxf(0.0, float(int(stats["dex"]) - 9)) * 0.14
	var total: float = (base * 0.86) + float(upg) * 1.6 + stat_bonus
	if unlocked_nodes.has("blade_mastery") and style != "unarmed":
		total *= 1.08
	return maxi(2, int(roundf(total)))


func get_skill_damage_multiplier() -> float:
	var mult := 0.90 + float(stats["str"] + stats["int"] - 16) * 0.010
	if unlocked_nodes.has("divine_conduit"):
		mult *= 1.14
	return maxf(0.80, mult)


func apply_to_hero() -> void:
	var hero := _find_hero()
	if hero == null:
		return

	var w: Dictionary = RpgData.get_weapon(equipped_weapon_id)
	var w_style: String = String(hero.weapon_style) if "weapon_style" in hero else "unarmed"
	var class_base: int = ItemData.get_class_base_hp(w_style)
	var arm_bonus: int = 0
	var world_p := get_parent()
	if world_p != null:
		var inv_p := world_p.get_node_or_null("InventoryManager")
		if inv_p != null and inv_p.has_method("get_armor_totals"):
			var arm_d: Dictionary = inv_p.get_armor_totals(true)
			arm_bonus += int(arm_d.get("armor", 0))
			var aset: String = String(arm_d.get("active_set", ""))
			if aset != "":
				arm_bonus += int(ItemData.get_set_bonus(aset).get("bonus_hp", 0))
	var tree_hp: int = int(hero._tree_bonus_hp) if "_tree_bonus_hp" in hero else 0
	var max_hp := maxi(50, class_base + (int(stats["vit"]) - 10) * 3 + (25 if unlocked_nodes.has("iron_vitality") else 0) + arm_bonus + tree_hp)
	var max_stam := 70.0 + float(stats["end"]) * 3.0 + (25.0 if unlocked_nodes.has("relentless_endurance") else 0.0)
	var max_mp := 60.0 + float(stats["int"]) * 5.0 + (30.0 if unlocked_nodes.has("arcane_flow") else 0.0)

	var hc := hero.get_node_or_null("HealthComponent")
	if hc != null:
		var prev_max: int = hc.max_hp
		hc.max_hp = max_hp
		if max_hp > prev_max:
			hc.current_hp = mini(max_hp, hc.current_hp + (max_hp - prev_max))
		else:
			hc.current_hp = mini(max_hp, hc.current_hp)
		hc.health_changed.emit(hc.current_hp, hc.max_hp)

	if hero.has_method("apply_rpg_stats"):
		hero.apply_rpg_stats(
			max_stam,
			58.0 + (10.0 if unlocked_nodes.has("relentless_endurance") else 0.0),
			max_mp,
			12.0 + (4.0 if unlocked_nodes.has("arcane_flow") else 0.0),
			0.58 if unlocked_nodes.has("aegis_guard") else 0.85,
			get_attack_power(),
			float(w["reach"]),
			get_skill_damage_multiplier()
		)
	if hero.has_method("set_weapon_appearance"):
		hero.set_weapon_appearance(equipped_weapon_id)
	if hero.has_method("apply_skill_tree_passives"):
		hero.apply_skill_tree_passives(SkillTreeData.compute_modifiers(tree_ranks))


func _find_hero() -> Node:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0]
