extends RefCounted

const SAVE_DIR: String = "user://saves"
const MAX_SLOTS: int = 3
const SAVE_VERSION: String = "0.9.1"

static var active_slot: int = 1
static var has_loaded_state: bool = false
static var pending_new_game: bool = false
static var current_data: Dictionary = {}


static func get_slot_path(slot_idx: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, clampi(slot_idx, 1, MAX_SLOTS)]


static func _ensure_save_dir() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


static func slot_exists(slot_idx: int) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_idx))


static func create_default_data(slot_idx: int) -> Dictionary:
	return {
		"slot": slot_idx,
		"version": SAVE_VERSION,
		"updated_at": _now_string(),
		"updated_unix": int(Time.get_unix_time_from_system()),
		"hero_name": "Hero",
		"partner_name": "Aegis",
		"partner_bond": "friend",
		"hero_appearance": {
			"gender": 0,
			"skin": 0,
			"hair_style": 0,
			"hair_color": 0,
			"tunic_color": 0,
			"pants_color": 0,
			"starting_weapon": "iron_longsword",
		},
		"partner_appearance": {
			"gender": 1,
			"skin": 1,
			"hair_style": 2,
			"hair_color": 2,
			"tunic_color": 1,
			"pants_color": 1,
			"starting_weapon": "iron_longsword",
		},
		"progression": {
			"level": 1,
			"xp": 0,
			"xp_to_next": 100,
			"stat_points": 2,
			"skill_points": 3,
			"renown": 0,
			"gold": 50,
			"stats": {"str": 12, "dex": 9, "int": 6, "vit": 12, "end": 11},
			"unlocked_nodes": {},
			"tree_ranks": {},
			"equipped_weapon_id": "iron_longsword",
			"owned_weapons": {"iron_longsword": 0},
			"resources": {"iron_ore": 2, "ember_shard": 1},
			"blueprints": ["iron_longsword", "claymore_greatsword", "twin_fang_blades", "shadow_daggers", "astral_staff", "yew_longbow"],
		},
		"inventory": {},
		"party": {
			"permanent_name": "Aegis",
			"permanent_vocation": "fighter",
			"npc_slot_indices": [0, 1],
			"unlocked_companions": ["sera", "kael"],
		},
		"quests": {},
		"relationships": {
			"partner": {"hearts": 1, "points": 20, "bond": "friend", "talked": 0, "gifted": 0},
			"lyraen": {"hearts": 0, "points": 0, "talked": 0, "gifted": 0},
			"borrak": {"hearts": 0, "points": 0, "talked": 0, "gifted": 0},
			"maren": {"hearts": 0, "points": 0, "talked": 0, "gifted": 0},
			"vex": {"hearts": 0, "points": 0, "talked": 0, "gifted": 0},
			"sera": {"hearts": 0, "points": 0, "talked": 0, "gifted": 0},
			"kael": {"hearts": 0, "points": 0, "talked": 0, "gifted": 0},
		},
		"story_flags": {
			"intro_seen": false,
			"bram_defeated": false,
			"runs_attempted": 0,
			"runs_completed": 0,
			"permanent_quests_done": [],
		},
	}


static func get_slot_summary(slot_idx: int) -> Dictionary:
	var path := get_slot_path(slot_idx)
	if not FileAccess.file_exists(path):
		return {"exists": false, "slot": slot_idx}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"exists": false, "slot": slot_idx}
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"exists": false, "slot": slot_idx}
	var d: Dictionary = parsed
	var prog: Dictionary = d.get("progression", {}) if typeof(d.get("progression", {})) == TYPE_DICTIONARY else {}
	var flags: Dictionary = d.get("story_flags", {}) if typeof(d.get("story_flags", {})) == TYPE_DICTIONARY else {}
	return {
		"exists": true,
		"slot": slot_idx,
		"hero_name": String(d.get("hero_name", "Hero")),
		"partner_name": String(d.get("partner_name", "Aegis")),
		"level": int(prog.get("level", 1)),
		"renown": int(prog.get("renown", 0)),
		"runs_attempted": int(flags.get("runs_attempted", 0)),
		"bram_defeated": bool(flags.get("bram_defeated", false)),
		"updated_at": String(d.get("updated_at", "")),
		"updated_unix": int(d.get("updated_unix", 0)),
	}


static func get_most_recent_slot() -> int:
	var best_slot: int = -1
	var best_unix: int = -1
	for i in range(1, MAX_SLOTS + 1):
		var s := get_slot_summary(i)
		if bool(s.get("exists", false)):
			var ux := int(s.get("updated_unix", 0))
			if ux >= best_unix:
				best_unix = ux
				best_slot = i
	return best_slot


static func get_first_empty_slot() -> int:
	for i in range(1, MAX_SLOTS + 1):
		if not slot_exists(i):
			return i
	return 1


static func start_new_game(slot_idx: int) -> void:
	active_slot = clampi(slot_idx, 1, MAX_SLOTS)
	current_data = create_default_data(active_slot)
	has_loaded_state = false
	pending_new_game = true


static func load_slot(slot_idx: int) -> bool:
	var path := get_slot_path(slot_idx)
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	active_slot = clampi(slot_idx, 1, MAX_SLOTS)
	current_data = parsed
	has_loaded_state = true
	pending_new_game = false
	return true


static func delete_slot(slot_idx: int) -> void:
	var path := get_slot_path(slot_idx)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func write_current_data() -> bool:
	_ensure_save_dir()
	if current_data.is_empty():
		current_data = create_default_data(active_slot)
	current_data["slot"] = active_slot
	current_data["version"] = SAVE_VERSION
	current_data["updated_at"] = _now_string()
	current_data["updated_unix"] = int(Time.get_unix_time_from_system())
	var path := get_slot_path(active_slot)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(current_data, "\t"))
	f.close()
	return true


static func save_world_state(world: Node, slot_idx: int = -1) -> bool:
	if slot_idx > 0:
		active_slot = clampi(slot_idx, 1, MAX_SLOTS)
	if current_data.is_empty():
		current_data = create_default_data(active_slot)

	if world != null:
		var prog: Node = world.get_node_or_null("ProgressionManager")
		if prog != null:
			current_data["progression"] = {
				"level": int(prog.level),
				"xp": int(prog.xp),
				"xp_to_next": int(prog.xp_to_next),
				"stat_points": int(prog.stat_points),
				"skill_points": int(prog.skill_points),
				"renown": int(prog.renown) if "renown" in prog else 0,
				"gold": int(prog.gold),
				"stats": prog.stats.duplicate(true),
				"unlocked_nodes": prog.unlocked_nodes.duplicate(true),
				"tree_ranks": prog.tree_ranks.duplicate(true),
				"equipped_weapon_id": String(prog.equipped_weapon_id),
				"owned_weapons": prog.owned_weapons.duplicate(true),
				"resources": prog.resources.duplicate(true),
			}

		var inv: Node = world.get_node_or_null("InventoryManager")
		if inv != null:
			var rpos: Vector2 = inv.respawn_position if "respawn_position" in inv else Vector2(0, 12)
			current_data["inventory"] = {
				"backpack": _dup_slot_array(inv.backpack),
				"money_slots": _dup_slot_array(inv.money_slots),
				"ammo_slots": _dup_slot_array(inv.ammo_slots),
				"hub_chest": _dup_slot_array(inv.hub_chest),
				"hero_equip": inv.hero_equip.duplicate(true),
				"main_comp_equip": inv.main_comp_equip.duplicate(true),
				"respawn_x": rpos.x,
				"respawn_y": rpos.y,
			}

		var party: Node = world.get_node_or_null("PartyManager")
		if party != null:
			var slot_arr: Array = []
			for idx_v in party.npc_slot_indices:
				slot_arr.append(int(idx_v))
			current_data["party"] = {
				"permanent_name": String(party.permanent_name),
				"permanent_vocation": String(party.permanent_vocation),
				"npc_slot_indices": slot_arr,
			}
			current_data["partner_name"] = String(party.permanent_name)

		var qm: Node = world.get_node_or_null("QuestManager")
		if qm != null and "quests" in qm:
			var q_state: Dictionary = {}
			for q in qm.quests:
				var qid := String(q.get("id", ""))
				if qid != "":
					q_state[qid] = {
						"status": String(q.get("status", "available")),
						"progress": int(q.get("progress", 0)),
					}
			current_data["quests"] = q_state

	return write_current_data()


static func apply_to_world(world: Node) -> void:
	if world == null or current_data.is_empty():
		return

	var prog: Node = world.get_node_or_null("ProgressionManager")
	var pdata: Variant = current_data.get("progression", {})
	if prog != null and typeof(pdata) == TYPE_DICTIONARY and not (pdata as Dictionary).is_empty():
		var pd: Dictionary = pdata
		prog.level = int(pd.get("level", 1))
		prog.xp = int(pd.get("xp", 0))
		prog.xp_to_next = int(pd.get("xp_to_next", 100))
		prog.stat_points = int(pd.get("stat_points", 2))
		prog.skill_points = int(pd.get("skill_points", 3))
		if "renown" in prog:
			prog.renown = int(pd.get("renown", 0))
		prog.gold = int(pd.get("gold", 50))
		var st_v: Variant = pd.get("stats", {})
		if typeof(st_v) == TYPE_DICTIONARY and not (st_v as Dictionary).is_empty():
			for k in (st_v as Dictionary).keys():
				prog.stats[String(k)] = int((st_v as Dictionary)[k])
		var un_v: Variant = pd.get("unlocked_nodes", {})
		if typeof(un_v) == TYPE_DICTIONARY:
			prog.unlocked_nodes = (un_v as Dictionary).duplicate(true)
		var tr_v: Variant = pd.get("tree_ranks", {})
		if typeof(tr_v) == TYPE_DICTIONARY:
			prog.tree_ranks.clear()
			for k in (tr_v as Dictionary).keys():
				prog.tree_ranks[String(k)] = int((tr_v as Dictionary)[k])
		prog.equipped_weapon_id = String(pd.get("equipped_weapon_id", "iron_longsword"))
		var ow_v: Variant = pd.get("owned_weapons", {})
		if typeof(ow_v) == TYPE_DICTIONARY and not (ow_v as Dictionary).is_empty():
			prog.owned_weapons.clear()
			for k in (ow_v as Dictionary).keys():
				prog.owned_weapons[String(k)] = int((ow_v as Dictionary)[k])
		var res_v: Variant = pd.get("resources", {})
		if typeof(res_v) == TYPE_DICTIONARY and not (res_v as Dictionary).is_empty():
			for k in (res_v as Dictionary).keys():
				prog.resources[String(k)] = int((res_v as Dictionary)[k])
		prog.apply_to_hero()
		prog.progression_changed.emit()

	var inv: Node = world.get_node_or_null("InventoryManager")
	var idata: Variant = current_data.get("inventory", {})
	if inv != null and typeof(idata) == TYPE_DICTIONARY and not (idata as Dictionary).is_empty():
		var idict: Dictionary = idata
		_restore_slot_array(inv.backpack, idict.get("backpack", []))
		_restore_slot_array(inv.money_slots, idict.get("money_slots", []))
		_restore_slot_array(inv.ammo_slots, idict.get("ammo_slots", []))
		_restore_slot_array(inv.hub_chest, idict.get("hub_chest", []))
		var he_v: Variant = idict.get("hero_equip", {})
		if typeof(he_v) == TYPE_DICTIONARY and not (he_v as Dictionary).is_empty():
			inv.hero_equip = _sanitize_equip_dict(he_v as Dictionary)
		var ce_v: Variant = idict.get("main_comp_equip", {})
		if typeof(ce_v) == TYPE_DICTIONARY and not (ce_v as Dictionary).is_empty():
			inv.main_comp_equip = _sanitize_equip_dict(ce_v as Dictionary)
		if idict.has("respawn_x") and idict.has("respawn_y"):
			inv.respawn_position = Vector2(float(idict["respawn_x"]), float(idict["respawn_y"]))
		inv.inventory_changed.emit()

		var hero_node := world.get_node_or_null("Hero") as Node2D
		if hero_node != null and has_loaded_state:
			hero_node.global_position = inv.respawn_position

	var party: Node = world.get_node_or_null("PartyManager")
	var pt_v: Variant = current_data.get("party", {})
	if party != null and typeof(pt_v) == TYPE_DICTIONARY and not (pt_v as Dictionary).is_empty():
		var ptd: Dictionary = pt_v
		party.permanent_name = String(ptd.get("permanent_name", current_data.get("partner_name", "Aegis")))
		party.permanent_vocation = String(ptd.get("permanent_vocation", "fighter"))
		var slots_v: Variant = ptd.get("npc_slot_indices", [0, 1])
		if typeof(slots_v) == TYPE_ARRAY and (slots_v as Array).size() >= 2:
			party.npc_slot_indices[0] = int((slots_v as Array)[0])
			party.npc_slot_indices[1] = int((slots_v as Array)[1])
		party.call_deferred("rebuild_party")

	var qm: Node = world.get_node_or_null("QuestManager")
	var q_v: Variant = current_data.get("quests", {})
	if qm != null and typeof(q_v) == TYPE_DICTIONARY and not (q_v as Dictionary).is_empty():
		var qdict: Dictionary = q_v
		for q in qm.quests:
			var qid := String(q.get("id", ""))
			if qdict.has(qid) and typeof(qdict[qid]) == TYPE_DICTIONARY:
				var entry: Dictionary = qdict[qid]
				q["status"] = String(entry.get("status", "available"))
				q["progress"] = int(entry.get("progress", 0))
		qm.quests_changed.emit()


static func _dup_slot_array(arr: Array[Dictionary]) -> Array:
	var out: Array = []
	for sl in arr:
		if sl.is_empty():
			out.append({})
		else:
			out.append({"id": String(sl.get("id", "")), "qty": int(sl.get("qty", 1))})
	return out


static func _restore_slot_array(target: Array[Dictionary], raw: Variant) -> void:
	if typeof(raw) != TYPE_ARRAY:
		return
	var src: Array = raw
	for i in range(target.size()):
		if i < src.size() and typeof(src[i]) == TYPE_DICTIONARY and not (src[i] as Dictionary).is_empty():
			var d: Dictionary = src[i]
			target[i] = {"id": String(d.get("id", "")), "qty": int(d.get("qty", 1))}
		else:
			target[i] = {}


static func _sanitize_equip_dict(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in ["weapon", "offhand", "head", "chest", "legs"]:
		var sl_v: Variant = src.get(k, {})
		if typeof(sl_v) == TYPE_DICTIONARY and not (sl_v as Dictionary).is_empty():
			var d: Dictionary = sl_v
			out[k] = {"id": String(d.get("id", "")), "qty": int(d.get("qty", 1))}
		else:
			out[k] = {}
	return out


static func _now_string() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d %02d:%02d" % [
		int(dt.get("year", 2026)),
		int(dt.get("month", 1)),
		int(dt.get("day", 1)),
		int(dt.get("hour", 0)),
		int(dt.get("minute", 0)),
	]
