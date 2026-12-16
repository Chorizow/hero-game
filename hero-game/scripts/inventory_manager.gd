extends Node

signal inventory_changed

const ItemData = preload("res://scripts/data/item_data.gd")

const BACKPACK_SIZE: int = 32
const MONEY_SIZE: int = 4
const AMMO_SIZE: int = 4
const CHEST_SIZE: int = 20

var backpack: Array[Dictionary] = []
var money_slots: Array[Dictionary] = []
var ammo_slots: Array[Dictionary] = []
var hub_chest: Array[Dictionary] = []

var hero_equip: Dictionary = {
	"weapon": {"id": "bare_hands", "qty": 1},
	"offhand": {},
	"head": {},
	"chest": {},
	"legs": {},
}

var main_comp_equip: Dictionary = {
	"weapon": {"id": "claymore_greatsword", "qty": 1},
	"offhand": {},
	"head": {},
	"chest": {},
	"legs": {},
}

# Quick-swap weapon bar (up to 4 weapons from bag/equipped; press Q to cycle!)
var quick_swap_index: int = 0

# Last rested campfire position for Souls-like respawn
var respawn_position: Vector2 = Vector2(0, 12)
var active_death_pile: Node2D = null


func _ready() -> void:
	_init_empty_arrays()
	_populate_starter_sandbox()


func _init_empty_arrays() -> void:
	backpack.clear()
	for _i in range(BACKPACK_SIZE):
		backpack.append({})
	money_slots.clear()
	for _i in range(MONEY_SIZE):
		money_slots.append({})
	ammo_slots.clear()
	for _i in range(AMMO_SIZE):
		ammo_slots.append({})
	hub_chest.clear()
	for _i in range(CHEST_SIZE):
		hub_chest.append({})


func _populate_starter_sandbox() -> void:
	# Player starts bare-handed with no armor, scarce coins, and picks a starter weapon by the North Gate.
	ammo_slots[0] = {"id": "iron_arrow", "qty": 120}
	add_coins(25)

	# Haven Storage Chest holds basic spare supplies
	var chest_samples := [
		["iron_arrow", 120],
	]
	for i in range(mini(chest_samples.size(), CHEST_SIZE)):
		hub_chest[i] = {"id": chest_samples[i][0], "qty": chest_samples[i][1]}


func add_item(item_id: String, qty: int = 1) -> bool:
	var cfg: Dictionary = ItemData.get_item(item_id)
	if cfg.is_empty() or qty <= 0:
		return false
	var t: String = cfg.get("type", "item")
	if t == "money":
		add_coins(int(cfg.get("coin_value", 1)) * qty)
		return true
	if t == "ammo":
		if _insert_into_array(ammo_slots, item_id, qty):
			inventory_changed.emit()
			return true
	var ok := _insert_into_array(backpack, item_id, qty)
	if ok:
		inventory_changed.emit()
	return ok


func _insert_into_array(arr: Array[Dictionary], item_id: String, qty: int) -> bool:
	var stackable := ItemData.is_stackable(item_id)
	var max_stack := int(ItemData.get_item(item_id).get("max_stack", 99))
	var rem := qty
	if stackable:
		for i in range(arr.size()):
			if not arr[i].is_empty() and arr[i]["id"] == item_id and int(arr[i]["qty"]) < max_stack:
				var add_n := mini(rem, max_stack - int(arr[i]["qty"]))
				arr[i]["qty"] = int(arr[i]["qty"]) + add_n
				rem -= add_n
				if rem <= 0:
					return true
	for i in range(arr.size()):
		if arr[i].is_empty():
			var put_n := mini(rem, max_stack) if stackable else 1
			arr[i] = {"id": item_id, "qty": put_n}
			rem -= put_n
			if rem <= 0:
				return true
	return rem < qty


func add_coins(copper_amount: int) -> void:
	if copper_amount <= 0:
		return
	var total := get_total_coins() + copper_amount
	set_total_coins(total)


func get_total_coins() -> int:
	var total := 0
	for slot in money_slots:
		if slot.is_empty():
			continue
		var v := int(ItemData.get_item(slot["id"]).get("coin_value", 1))
		total += v * int(slot["qty"])
	return total


func set_total_coins(total_copper: int) -> void:
	var rem := maxi(0, total_copper)
	var g := int(rem / 10000)
	rem %= 10000
	var s := int(rem / 100)
	var c := rem % 100
	money_slots[0] = {"id": "gold_coin", "qty": g} if g > 0 else {}
	money_slots[1] = {"id": "silver_coin", "qty": s} if s > 0 else {}
	money_slots[2] = {"id": "copper_coin", "qty": c} if c > 0 else {}
	money_slots[3] = {}
	inventory_changed.emit()


func format_coins(total_copper: int = -1) -> String:
	var val := get_total_coins() if total_copper < 0 else total_copper
	return "%dG" % maxi(0, val)


func consume_ammo(ammo_id: String, count: int = 1) -> bool:
	if ammo_id == "":
		return true
	for arr in [ammo_slots, backpack]:
		for i in range(arr.size()):
			if not arr[i].is_empty() and arr[i]["id"] == ammo_id and int(arr[i]["qty"]) >= count:
				arr[i]["qty"] = int(arr[i]["qty"]) - count
				if int(arr[i]["qty"]) <= 0:
					arr[i] = {}
				inventory_changed.emit()
				return true
	return false


func count_ammo(ammo_id: String) -> int:
	if ammo_id == "":
		return 0
	var total := 0
	for arr in [ammo_slots, backpack]:
		for s in arr:
			if not s.is_empty() and s["id"] == ammo_id:
				total += int(s["qty"])
	return total


func get_equipped_weapon_id(for_hero: bool = true) -> String:
	var eq := hero_equip if for_hero else main_comp_equip
	var w: Dictionary = eq.get("weapon", {})
	var fallback: String = "bare_hands" if for_hero else "iron_longsword"
	return String(w.get("id", fallback))


func reset_gear_to_bare_handed(hero: Node = null) -> void:
	hero_equip = {
		"weapon": {"id": "bare_hands", "qty": 1},
		"offhand": {},
		"head": {},
		"chest": {},
		"legs": {},
	}
	for i in range(backpack.size()):
		backpack[i] = {}
	for j in range(hub_chest.size()):
		var cslot: Dictionary = hub_chest[j]
		if not cslot.is_empty():
			var cid: String = String(cslot.get("id", ""))
			if String(ItemData.get_item(cid).get("type", "")) != "ammo":
				hub_chest[j] = {}
	inventory_changed.emit()
	if hero != null and hero.has_method("apply_equipment_from_inventory"):
		hero.apply_equipment_from_inventory(self)


func get_armor_totals(for_hero: bool = true) -> Dictionary:
	var eq := hero_equip if for_hero else main_comp_equip
	var armor_pts := 0
	var r_phys := 0
	var r_fire := 0
	var r_arc := 0
	var set_counts: Dictionary = {}
	var armor_skill := "bulwark_aura"
	var w_id: String = get_equipped_weapon_id(for_hero)
	var w_style: String = String(ItemData.get_item(w_id).get("style", "unarmed"))
	var w_dmg_bonus: int = 0
	var w_spd_bonus: float = 0.0
	var w_crit_bonus: float = 0.0
	var w_buff_descs: Array[String] = []

	for k in ["offhand", "head", "chest", "legs"]:
		var sl: Dictionary = eq.get(k, {})
		if sl.is_empty():
			continue
		var cfg: Dictionary = ItemData.get_item(sl["id"])
		armor_pts += int(cfg.get("armor", 0))
		r_phys += int(cfg.get("res_phys", 0))
		r_fire += int(cfg.get("res_fire", 0))
		r_arc += int(cfg.get("res_arcane", 0))
		var sid: String = String(cfg.get("set_id", ""))
		if sid != "":
			set_counts[sid] = int(set_counts.get(sid, 0)) + 1
		if k == "chest" and String(cfg.get("armor_skill", "")) != "":
			armor_skill = String(cfg["armor_skill"])
		var b_styles: Array = cfg.get("weapon_buff_styles", [])
		if not b_styles.is_empty() and (b_styles.has("all") or b_styles.has(w_style)):
			w_dmg_bonus += int(cfg.get("weapon_buff_dmg", 0))
			w_spd_bonus += float(cfg.get("weapon_buff_spd", 0.0))
			w_crit_bonus += float(cfg.get("weapon_buff_crit", 0.0))
			var b_desc: String = String(cfg.get("weapon_buff_desc", ""))
			if b_desc != "":
				w_buff_descs.append(b_desc)

	var active_set := ""
	for sid in set_counts.keys():
		if int(set_counts[sid]) >= 3:
			active_set = sid
			break

	return {
		"armor": armor_pts,
		"res_phys": mini(75, r_phys),
		"res_fire": mini(75, r_fire),
		"res_arcane": mini(75, r_arc),
		"active_set": active_set,
		"armor_skill": armor_skill,
		"weapon_dmg_bonus": w_dmg_bonus,
		"weapon_spd_bonus": w_spd_bonus,
		"weapon_crit_bonus": w_crit_bonus,
		"weapon_buff_descs": w_buff_descs,
	}


func enforce_two_handed_rule(for_hero: bool = true) -> void:
	var eq: Dictionary = hero_equip if for_hero else main_comp_equip
	var w_slot: Dictionary = eq.get("weapon", {})
	if w_slot.is_empty():
		return
	var wcfg: Dictionary = ItemData.get_item(String(w_slot["id"]))
	if bool(wcfg.get("two_handed", false)):
		var off: Dictionary = eq.get("offhand", {})
		if not off.is_empty():
			_insert_into_array(backpack, String(off["id"]), int(off.get("qty", 1)))
			eq["offhand"] = {}


func cycle_quick_weapon() -> String:
	# Swaps current equipped weapon with next weapon found in backpack!
	var weapon_indices: Array[int] = []
	for i in range(backpack.size()):
		if not backpack[i].is_empty() and ItemData.get_item(backpack[i]["id"]).get("type", "") == "weapon":
			weapon_indices.append(i)
	if weapon_indices.is_empty():
		return get_equipped_weapon_id(true)
	var pick_idx := weapon_indices[quick_swap_index % weapon_indices.size()]
	quick_swap_index = (quick_swap_index + 1) % weapon_indices.size()
	var old_w: Dictionary = hero_equip["weapon"].duplicate()
	hero_equip["weapon"] = backpack[pick_idx].duplicate()
	backpack[pick_idx] = old_w
	enforce_two_handed_rule(true)
	inventory_changed.emit()
	return get_equipped_weapon_id(true)


func equip_from_backpack(bag_idx: int, for_hero: bool = true) -> bool:
	if bag_idx < 0 or bag_idx >= backpack.size() or backpack[bag_idx].is_empty():
		return false
	var item: Dictionary = backpack[bag_idx]
	var cfg: Dictionary = ItemData.get_item(item["id"])
	var slot_key: String = cfg.get("slot", "")
	if not slot_key in ["weapon", "offhand", "head", "chest", "legs"]:
		return false
	var eq: Dictionary = hero_equip if for_hero else main_comp_equip
	# Equipping an offhand while holding a 2H weapon unequips the 2H weapon to backpack
	if slot_key == "offhand":
		var cur_w: Dictionary = eq.get("weapon", {})
		if not cur_w.is_empty() and bool(ItemData.get_item(String(cur_w["id"])).get("two_handed", false)):
			_insert_into_array(backpack, String(cur_w["id"]), int(cur_w.get("qty", 1)))
			eq["weapon"] = {}
	var prev: Dictionary = eq.get(slot_key, {}).duplicate()
	eq[slot_key] = item.duplicate()
	backpack[bag_idx] = prev
	enforce_two_handed_rule(for_hero)
	inventory_changed.emit()
	return true


func sort_container(arr: Array[Dictionary]) -> void:
	var filled: Array[Dictionary] = []
	for sl in arr:
		if not sl.is_empty():
			filled.append(sl)
	filled.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca := ItemData.get_item(a["id"])
		var cb := ItemData.get_item(b["id"])
		var ta := String(ca.get("type", "z"))
		var tb := String(cb.get("type", "z"))
		if ta != tb:
			return ta < tb
		return String(ca.get("name", "")) < String(cb.get("name", ""))
	)
	for i in range(arr.size()):
		arr[i] = filled[i] if i < filled.size() else {}
	inventory_changed.emit()


func loot_all_from(chest_arr: Array[Dictionary]) -> int:
	var moved := 0
	for i in range(chest_arr.size()):
		if chest_arr[i].is_empty():
			continue
		if add_item(chest_arr[i]["id"], int(chest_arr[i]["qty"])):
			chest_arr[i] = {}
			moved += 1
	if moved > 0:
		inventory_changed.emit()
	return moved


func deposit_all_to(chest_arr: Array[Dictionary]) -> int:
	var moved := 0
	for i in range(backpack.size()):
		if backpack[i].is_empty():
			continue
		if _insert_into_array(chest_arr, backpack[i]["id"], int(backpack[i]["qty"])):
			backpack[i] = {}
			moved += 1
	if moved > 0:
		inventory_changed.emit()
	return moved


func quick_stack_to(chest_arr: Array[Dictionary]) -> int:
	var chest_ids: Dictionary = {}
	for sl in chest_arr:
		if not sl.is_empty():
			chest_ids[sl["id"]] = true
	var moved := 0
	for i in range(backpack.size()):
		if backpack[i].is_empty():
			continue
		if chest_ids.has(backpack[i]["id"]):
			if _insert_into_array(chest_arr, backpack[i]["id"], int(backpack[i]["qty"])):
				backpack[i] = {}
				moved += 1
	if moved > 0:
		inventory_changed.emit()
	return moved
