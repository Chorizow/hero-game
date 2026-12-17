extends Node2D

# DungeonRunManager — Warframe x Isaac x Hades Act 1 Roguelite Expedition Loop.
# Places the elevated room floor at z_index = -10 and all room actors (enemies,
# Y-sorted pillars, destructibles, cover props, traps, chests, NPCs, drops) in a
# dedicated Y-sorted actor layer at z_index = 0. Tracks traversed rooms in a 2D
# grid for the Isaac/Gungeon-style floorplan outline minimap.

signal run_started()
signal room_entered(room_index: int, room_title: String)
signal bram_defeated_in_run()
signal run_ended(victory: bool)

const DungeonRoomScript = preload("res://scripts/world/dungeon_room.gd")
const MarauderScene = preload("res://scenes/entities/enemy.tscn")
const ArcherScene = preload("res://scenes/entities/enemy_archer.tscn")
const ChargerScene = preload("res://scenes/entities/enemy_charger.tscn")
const ChestScene = preload("res://scenes/world/loot_chest.tscn")
const CampfireScene = preload("res://scenes/world/campfire.tscn")
const EnemySpecialScript = preload("res://scripts/entities/enemy_special.gd")
const GiantBossScript = preload("res://scripts/entities/giant_boss.gd")
const HubNpcScript = preload("res://scripts/world/hub_npc.gd")
const DefenseWardNpcScript = preload("res://scripts/world/defense_ward_npc.gd")
const BloodShrineScript = preload("res://scripts/world/blood_shrine.gd")
const WorldDropScript = preload("res://scripts/world/world_drop.gd")
const DestructibleScript = preload("res://scripts/world/destructible_prop.gd")
const FloorTrapScript = preload("res://scripts/world/floor_trap.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const EnemySpawnBurrowScript = preload("res://scripts/vfx/enemy_spawn_burrow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const ItemData = preload("res://scripts/data/item_data.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

const RUN_ORIGIN := Vector2(0.0, -3200.0)
const HAVEN_RETURN_POS := Vector2(0.0, -94.0)

var is_in_run: bool = false
var current_room_idx: int = -1
var rooms_cleared: int = 0
var run_seed: int = 0

# Traversed-Room Floorplan Map Tracking (for Isaac/Gungeon-style minimap)
var visited_rooms: Dictionary = {} # Vector2i -> {"kind": String, "cleared": bool, "shape": String}
var room_edges: Array[Array] = [] # [[Vector2i, Vector2i], ...]
var current_grid_pos: Vector2i = Vector2i.ZERO

var _room_plan: Array[Dictionary] = []
var _active_room_node: Node2D = null
var _actor_layer: Node2D = null
var _active_enemies: Array[Node2D] = []
var _room_total_enemies: int = 0
var _room_kind: String = ""
var _room_title: String = ""
var _room_cleared_flag: bool = false
var _pending_cutscene_id: String = ""
var _entry_side: String = "S"

# Special multi-wave / Defense / Survival / Shrine room runtime state
var _wave_current: int = 0
var _wave_total: int = 0
var _wave_next_delay: float = 0.0
var _defense_npc: Node2D = null
var _defense_ward_alive: bool = false
var _survival_active: bool = false
var _survival_timer: float = 0.0
var _survival_spawn_timer: float = 0.0
var _survival_hud_sec: int = -1
var _shrine_node: Node2D = null
var _shrine_trial_active: bool = false
var _shrine_trial_done: bool = false

# Run Summary Statistics (shown on Game Over / Victory)
var run_start_unix: float = 0.0
var run_total_kills: int = 0
var run_kills_by_weapon: Dictionary = {}
var run_weapons_used: Array[String] = []
var run_items_gained: Array[String] = []
var run_levels_gained: int = 0
var run_stats_chosen: Dictionary = {}
var run_gold_earned: int = 0

var _obj_layer: CanvasLayer = null
var _obj_panel: PanelContainer = null
var _obj_title_lbl: Label = null
var _obj_status_lbl: Label = null
var _trans_layer: CanvasLayer = null
var _trans_bars: Array[ColorRect] = []
var _trans_veil: ColorRect = null
var _is_transitioning: bool = false
var room_entry_grace_timer: float = 0.0
# Drop pools are dynamically generated via ItemData.get_drop_pool_for_tier(1..3)


func _ready() -> void:
	name = "DungeonRunManager"
	y_sort_enabled = true
	z_index = 0
	_build_objective_banner()
	_build_room_transition_overlay()


func is_room_entry_grace_active() -> bool:
	return _is_transitioning or room_entry_grace_timer > 0.0


func end_room_entry_grace() -> void:
	room_entry_grace_timer = 0.0


func _process(delta: float) -> void:
	if room_entry_grace_timer > 0.0 and not _is_transitioning:
		room_entry_grace_timer = maxf(0.0, room_entry_grace_timer - delta)
	if not is_in_run or _room_cleared_flag:
		return
	if _wave_next_delay > 0.0:
		_wave_next_delay = maxf(0.0, _wave_next_delay - delta)
		if _wave_next_delay <= 0.0:
			_spawn_next_wave()
	if _survival_active:
		_survival_timer = maxf(0.0, _survival_timer - delta)
		_survival_spawn_timer -= delta
		if _survival_spawn_timer <= 0.0 and _survival_timer > 3.0:
			_survival_spawn_timer = 6.2
			if _count_alive_enemies() < 7:
				_spawn_survival_reinforcements()
		var cur_sec: int = int(ceilf(_survival_timer))
		if cur_sec != _survival_hud_sec:
			_survival_hud_sec = cur_sec
			_refresh_objective_banner()
		if _survival_timer <= 0.0:
			_complete_survival_room()


func get_traversed_map_data() -> Dictionary:
	return {
		"in_run": is_in_run,
		"visited": visited_rooms,
		"edges": room_edges,
		"current": current_grid_pos,
		"room_title": _room_title,
	}


func _build_objective_banner() -> void:
	_obj_layer = CanvasLayer.new()
	_obj_layer.name = "RoomObjectiveHud"
	_obj_layer.layer = 12
	add_child(_obj_layer)

	_obj_panel = PanelContainer.new()
	_obj_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_obj_panel.offset_left = 8.0
	_obj_panel.offset_top = 8.0
	_obj_panel.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	_obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_panel.visible = false
	_obj_layer.add_child(_obj_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_panel.add_child(vb)

	_obj_title_lbl = Label.new()
	_obj_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_obj_title_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_obj_title_lbl.add_theme_font_size_override("font_size", 5)
	_obj_title_lbl.add_theme_color_override("font_color", Color(0.22, 0.13, 0.08, 1.0))
	_obj_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_obj_title_lbl)

	_obj_status_lbl = Label.new()
	_obj_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_obj_status_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_obj_status_lbl.add_theme_font_size_override("font_size", 5)
	_obj_status_lbl.add_theme_color_override("font_color", Color(0.64, 0.14, 0.14, 1.0))
	_obj_status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_obj_status_lbl)


func _build_room_transition_overlay() -> void:
	_trans_layer = CanvasLayer.new()
	_trans_layer.name = "RoomTransitionShutter"
	_trans_layer.layer = 40
	_trans_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_trans_layer)
	_trans_bars.clear()
	var bands: int = 8
	var band_h: float = 360.0 / float(bands)
	for i in range(bands):
		var bar := ColorRect.new()
		bar.color = Color(0.03, 0.03, 0.05, 1.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.position = Vector2(0.0, float(i) * band_h)
		bar.size = Vector2(0.0, band_h + 1.0)
		bar.visible = false
		_trans_layer.add_child(bar)
		_trans_bars.append(bar)
	_trans_veil = ColorRect.new()
	_trans_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trans_veil.color = Color(0.02, 0.05, 0.05, 0.0)
	_trans_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trans_veil.visible = false
	_trans_layer.add_child(_trans_veil)


func _reset_transition_bars() -> void:
	for bar in _trans_bars:
		if bar != null and is_instance_valid(bar):
			bar.visible = false
			bar.size.x = 0.0
	if _trans_veil != null and is_instance_valid(_trans_veil):
		_trans_veil.visible = false
		_trans_veil.color.a = 0.0
	_is_transitioning = false


func _hide_boss_bar() -> void:
	var world := get_parent()
	if world == null:
		return
	var hud := world.get_node_or_null("Hud")
	if hud != null and hud.has_method("update_boss_bar"):
		hud.update_boss_bar("", 0, 1, false)


func record_weapon_used(weapon_id: String) -> void:
	if not is_in_run or weapon_id == "":
		return
	if not run_weapons_used.has(weapon_id):
		run_weapons_used.append(weapon_id)


func record_item_gained(item_id: String) -> void:
	if not is_in_run or item_id == "" or item_id == "bare_hands":
		return
	run_items_gained.append(item_id)


func record_level_up() -> void:
	if not is_in_run:
		return
	run_levels_gained += 1


func record_stat_chosen(stat_key: String) -> void:
	if not is_in_run or stat_key == "":
		return
	run_stats_chosen[stat_key] = int(run_stats_chosen.get(stat_key, 0)) + 1


func build_run_summary(victory: bool) -> Dictionary:
	var dur: int = maxi(1, int(Time.get_unix_time_from_system() - run_start_unix))
	return {
		"victory": victory,
		"room_title": _room_title if _room_title != "" else "VERDANT WILDS",
		"rooms_cleared": rooms_cleared,
		"duration_sec": dur,
		"total_kills": run_total_kills,
		"gold_earned": run_gold_earned,
		"kills_by_weapon": run_kills_by_weapon.duplicate(),
		"weapons_used": run_weapons_used.duplicate(),
		"items_gained": run_items_gained.duplicate(),
		"levels_gained": run_levels_gained,
		"stats_chosen": run_stats_chosen.duplicate(),
	}


func _play_room_transition(on_mid: Callable, is_portal: bool = false) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	room_entry_grace_timer = 2.6
	_pending_cutscene_id = ""
	SfxPlayer.play(self, "skill" if is_portal else "click", 0.04)
	if is_portal and _trans_veil != null:
		_trans_veil.visible = true
		_trans_veil.color = Color(0.02, 0.05, 0.05, 0.0)
		var p_in := _trans_layer.create_tween()
		p_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		p_in.tween_property(_trans_veil, "color:a", 1.0, 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		p_in.tween_interval(0.18)
		await p_in.finished
		if on_mid.is_valid():
			on_mid.call()
		room_entry_grace_timer = 2.6
		var p_out := _trans_layer.create_tween()
		p_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		p_out.tween_interval(0.12)
		p_out.tween_property(_trans_veil, "color:a", 0.0, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await p_out.finished
	else:
		var tw_in := _trans_layer.create_tween()
		tw_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw_in.set_parallel(true)
		for i in range(_trans_bars.size()):
			var bar: ColorRect = _trans_bars[i]
			bar.visible = true
			bar.position.x = 0.0 if (i % 2 == 0) else 640.0
			bar.size.x = 0.0
			if i % 2 == 0:
				tw_in.tween_property(bar, "size:x", 640.0, 0.24).set_delay(float(i) * 0.015)
			else:
				tw_in.tween_property(bar, "position:x", 0.0, 0.24).set_delay(float(i) * 0.015)
				tw_in.tween_property(bar, "size:x", 640.0, 0.24).set_delay(float(i) * 0.015)
		await tw_in.finished
		if on_mid.is_valid():
			on_mid.call()
		room_entry_grace_timer = 2.4
		var tw_out := _trans_layer.create_tween()
		tw_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw_out.set_parallel(true)
		for i in range(_trans_bars.size()):
			var bar: ColorRect = _trans_bars[i]
			if i % 2 == 0:
				tw_out.tween_property(bar, "position:x", 640.0, 0.30).set_delay(0.08 + float(i) * 0.015)
			else:
				tw_out.tween_property(bar, "size:x", 0.0, 0.30).set_delay(0.08 + float(i) * 0.015)
		await tw_out.finished
	_reset_transition_bars()
	room_entry_grace_timer = maxf(room_entry_grace_timer, 2.2)
	if _pending_cutscene_id != "":
		var cid: String = _pending_cutscene_id
		_pending_cutscene_id = ""
		var world := get_parent()
		var cs: Node = world.get_node_or_null("CutscenePlayer") if world != null else null
		if cs != null and cs.has_method("play_cutscene"):
			cs.play_cutscene(cid)


func _refresh_objective_banner() -> void:
	if _obj_panel != null:
		_obj_panel.visible = false
	var world := get_parent()
	var hud: Node = world.get_node_or_null("Hud") if world != null else null
	if not is_in_run:
		if hud != null and hud.has_method("set_room_status"):
			hud.set_room_status("HAVEN HAMLET", "", true)
		return
	var alive: int = _count_alive_enemies()
	var has_more_waves: bool = (_wave_total > 0 and _wave_current < _wave_total) or _wave_next_delay > 0.0
	var cleared: bool = _room_cleared_flag or (not _survival_active and not has_more_waves and not _shrine_trial_active and alive <= 0)
	var status_txt := ""
	if _room_kind == "shrine" and not _shrine_trial_active and not _shrine_trial_done:
		status_txt = "BLOOD SHRINE — [E] TRIAL OR EXIT"
		cleared = true
	elif cleared:
		if _room_kind == "respite":
			status_txt = "SAFE — PRESS [E] AT EXIT"
		elif _room_kind == "boss":
			status_txt = "VICTORY! PRESS [E] AT EXIT"
		elif _room_kind == "defense":
			status_txt = "WARD SAVED — PRESS [E] AT EXIT" if _defense_ward_alive else "CLEARED — PRESS [E] AT EXIT"
		else:
			status_txt = "CLEARED — PRESS [E] AT EXIT"
	elif _room_kind == "defense":
		var ward_pct: int = int(roundf(_defense_npc.get_hp_ratio() * 100.0)) if (_defense_npc != null and is_instance_valid(_defense_npc) and _defense_npc.has_method("get_hp_ratio")) else 0
		var ward_str: String = ("WARD %d%%" % ward_pct) if _defense_ward_alive else "WARD FALLEN"
		status_txt = "WAVE %d/%d · FOES: %d · %s" % [maxi(1, _wave_current), maxi(1, _wave_total), alive, ward_str]
	elif _room_kind == "ambush":
		status_txt = "WAVE %d/%d · FOES: %d" % [maxi(1, _wave_current), maxi(1, _wave_total), alive]
	elif _room_kind == "survival" and _survival_active:
		status_txt = "SURVIVE: %ds · FOES: %d" % [maxi(0, int(ceilf(_survival_timer))), alive]
	elif _room_kind == "shrine" and _shrine_trial_active:
		status_txt = "BLOOD TRIAL · FOES: %d" % alive
	else:
		status_txt = "FOES: %d/%d" % [alive, _room_total_enemies]
	if hud != null and hud.has_method("set_room_status"):
		hud.set_room_status(_room_title, status_txt, cleared)


func _count_alive_enemies() -> int:
	var alive: int = 0
	for e in _active_enemies:
		if e != null and is_instance_valid(e):
			var hc := e.get_node_or_null("HealthComponent")
			if hc == null or (not hc.has_method("is_dead")) or (not hc.is_dead()):
				alive += 1
	return alive


func start_expedition(hero: Node2D) -> void:
	if hero == null or not is_instance_valid(hero) or _is_transitioning:
		return
	is_in_run = true
	rooms_cleared = 0
	run_start_unix = Time.get_unix_time_from_system()
	run_total_kills = 0
	run_kills_by_weapon.clear()
	run_weapons_used.clear()
	run_items_gained.clear()
	run_levels_gained = 0
	run_stats_chosen.clear()
	run_gold_earned = 0
	if "equipped_weapon_id" in hero:
		record_weapon_used(String(hero.equipped_weapon_id))
	visited_rooms.clear()
	room_edges.clear()
	current_grid_pos = Vector2i.ZERO
	_entry_side = "S"
	run_seed = int(Time.get_unix_time_from_system()) % 99999
	_build_act1_run_plan(run_seed)
	run_started.emit()
	_play_room_transition(func() -> void:
		var world := get_parent()
		if world != null and world.has_method("set_lighting_mode"):
			world.set_lighting_mode(true)
		_load_room(0, hero)
	, true)


func _opposite_side(side: String) -> String:
	if side == "N":
		return "S"
	if side == "S":
		return "N"
	if side == "E":
		return "W"
	if side == "W":
		return "E"
	return "S"


func _pick_unlocked_drop(pool: Array[String], rng_opt: RandomNumberGenerator = null) -> String:
	var world := get_parent()
	var prog: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var eligible: Array[String] = []
	for item_id in pool:
		var cfg: Dictionary = ItemData.get_item(item_id)
		var is_wpn: bool = String(cfg.get("type", "")) == "weapon"
		if not is_wpn:
			eligible.append(item_id)
		elif ItemData.is_pre_unlocked(item_id) or prog == null or (not prog.has_method("is_blueprint_unlocked")) or prog.is_blueprint_unlocked(item_id):
			eligible.append(item_id)
	if eligible.is_empty():
		var pre_list: Array[String] = ItemData.get_pre_unlocked_weapons()
		if not pre_list.is_empty():
			var idx_p: int = rng_opt.randi() % pre_list.size() if rng_opt != null else randi() % pre_list.size()
			return pre_list[idx_p]
		return "iron_longsword"
	var idx_e: int = rng_opt.randi() % eligible.size() if rng_opt != null else randi() % eligible.size()
	return eligible[idx_e]


func _build_act1_run_plan(seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	const TOTAL_ROOMS: int = 15

	# Shuffled 12 middle rooms mixing Defense sieges, multi-wave Ambushes, Survival, Blood Shrines, and classics
	var mid_kinds: Array[String] = [
		"combat", "combat",
		"defense", "defense",
		"ambush",
		"survival",
		"shrine",
		"treasure",
		"hybrid",
		"respite", "respite",
		"miniboss",
	]
	for i in range(mid_kinds.size() - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var tmp: String = mid_kinds[i]
		mid_kinds[i] = mid_kinds[j]
		mid_kinds[j] = tmp

	# Never place respite (rest) rooms back-to-back; keep them spaced apart across the run
	var respite_indices: Array[int] = []
	for k in range(mid_kinds.size()):
		if mid_kinds[k] == "respite":
			respite_indices.append(k)
	if respite_indices.size() >= 2:
		var r0: int = respite_indices[0]
		var r1: int = respite_indices[1]
		if absi(r1 - r0) < 3:
			var valid_swaps: Array[int] = []
			for k in range(mid_kinds.size()):
				if mid_kinds[k] != "respite" and absi(k - r0) >= 3:
					valid_swaps.append(k)
			if not valid_swaps.is_empty():
				var swap_idx: int = valid_swaps[rng.randi() % valid_swaps.size()]
				var swap_tmp: String = mid_kinds[r1]
				mid_kinds[r1] = mid_kinds[swap_idx]
				mid_kinds[swap_idx] = swap_tmp

	var all_kinds: Array[String] = ["combat"]
	all_kinds.append_array(mid_kinds)
	all_kinds.append("ambush")
	all_kinds.append("boss")

	var shapes: Array[String] = ["rect", "square", "cavern", "l_shape", "u_shape", "cross"]
	var sizes: Array[String] = ["small", "medium", "large"]
	var offsets: Array[float] = [-0.42, -0.22, 0.0, 0.22, 0.42]
	var titles_by_kind: Dictionary = {
		"combat": ["VERDANT GATE", "BRAMBLE HOLLOW", "HOLLOW CROSSROADS", "SUNKEN CAUSEWAY", "ASHEN THICKET", "SHATTERED CLOISTER"],
		"defense": ["PILGRIM'S STAND", "WARDEN'S VIGIL", "SANCTUM SIEGE"],
		"ambush": ["BLOOD CRUCIBLE", "AMBUSH HOLLOW", "MIASMA GAUNTLET"],
		"survival": ["ENDLESS BREACH", "MIASMA SURGE", "DESPERATE STAND"],
		"shrine": ["ALTAR OF THORNS", "BLOOD SHRINE", "SHATTERED OBELISK"],
		"treasure": ["OVERGROWN SHRINE", "FORGOTTEN VAULT", "MOSS-SEALED RELIQUARY"],
		"hybrid": ["TRAVELER'S CLEARING", "WAYFARER'S CAMP", "RUINED OUTPOST"],
		"respite": ["WAYSTONE SANCTUARY", "QUIET HEARTH", "EMBER GLADE"],
		"miniboss": ["IRONJAW'S BASTION", "WARDEN'S KEEP"],
		"boss": ["MOSSBOUND SANCTUM"],
	}

	# Generate a winding non-overlapping 15-room grid path using N / E / W steps
	var grid_pts: Array[Vector2i] = [Vector2i(0, 0)]
	var step_sides: Array[String] = []
	var used_pts: Dictionary = {Vector2i(0, 0): true}
	var cur_p: Vector2i = Vector2i(0, 0)
	for _s in range(TOTAL_ROOMS - 1):
		var candidates: Array[Dictionary] = []
		var dirs: Array[Dictionary] = [
			{"side": "N", "delta": Vector2i(0, -1)},
			{"side": "E", "delta": Vector2i(1, 0)},
			{"side": "W", "delta": Vector2i(-1, 0)},
		]
		for d in dirs:
			var nxt: Vector2i = cur_p + (d["delta"] as Vector2i)
			if abs(nxt.x) <= 3 and not used_pts.has(nxt):
				candidates.append({"side": String(d["side"]), "pos": nxt})
		var chosen: Dictionary = candidates[rng.randi() % candidates.size()] if not candidates.is_empty() else {"side": "N", "pos": cur_p + Vector2i(0, -1)}
		step_sides.append(String(chosen["side"]))
		cur_p = chosen["pos"] as Vector2i
		used_pts[cur_p] = true
		grid_pts.append(cur_p)

	_room_plan.clear()
	for idx in range(TOTAL_ROOMS):
		var kind: String = all_kinds[idx]
		var shape_pick: String = "square" if kind in ["respite", "shrine"] else ("cavern" if kind in ["boss", "defense", "survival"] else shapes[rng.randi() % shapes.size()])
		var size_pick: String = "large" if kind in ["boss", "defense", "survival", "ambush"] else ("square" if shape_pick == "square" else sizes[rng.randi() % sizes.size()])
		var theme_pick: String = "sanctum" if (kind == "respite" or kind == "boss") else ("verdant" if idx < 5 else ("ruin" if idx < 11 else "sanctum"))
		var pillars_pick: int = 0 if kind == "respite" else (4 if size_pick == "large" else 2)
		var name_pool: Array = titles_by_kind.get(kind, ["VERDANT WILDS"])
		var rname: String = String(name_pool[rng.randi() % name_pool.size()])
		if idx == 0:
			rname = "VERDANT GATE"
		elif idx == TOTAL_ROOMS - 2:
			rname = "MIASMA GAUNTLET"
		elif idx == TOTAL_ROOMS - 1:
			rname = "MOSSBOUND SANCTUM"

		var exits_arr: Array[Dictionary] = []
		if idx < TOTAL_ROOMS - 1:
			var next_kind: String = all_kinds[idx + 1]
			var main_side: String = step_sides[idx]
			var off_val: float = offsets[rng.randi() % offsets.size()]
			exits_arr.append({"side": main_side, "next": idx + 1, "preview": next_kind, "offset": off_val})
		else:
			exits_arr.append({"side": "N", "next": -1, "preview": "haven", "offset": 0.0})

		var entry_cfg: Dictionary = {
			"title": "ROOM %d/%d — %s" % [idx + 1, TOTAL_ROOMS, rname],
			"size": size_pick,
			"shape": shape_pick,
			"theme": theme_pick,
			"kind": kind,
			"pillars": pillars_pick,
			"grid": grid_pts[idx],
			"exits": exits_arr,
		}
		if kind == "hybrid":
			entry_cfg["npc_role"] = "blacksmith" if (rng.randi() % 2 == 0) else "merchant"
		_room_plan.append(entry_cfg)


func _clear_active_room() -> void:
	_hide_boss_bar()
	_active_enemies.clear()
	_room_total_enemies = 0
	_wave_current = 0
	_wave_total = 0
	_wave_next_delay = 0.0
	_defense_npc = null
	_defense_ward_alive = false
	_survival_active = false
	_survival_timer = 0.0
	_survival_spawn_timer = 0.0
	_survival_hud_sec = -1
	_shrine_node = null
	_shrine_trial_active = false
	_shrine_trial_done = false
	# Purge any stray ground drops so items NEVER persist into the next room!
	for drop in get_tree().get_nodes_in_group("world_drop"):
		if drop != null and is_instance_valid(drop):
			drop.queue_free()
	if _actor_layer != null and is_instance_valid(_actor_layer):
		_actor_layer.queue_free()
		_actor_layer = null
	if _active_room_node != null and is_instance_valid(_active_room_node):
		_active_room_node.queue_free()
		_active_room_node = null


func _teleport_party_cleanly(hero: Node2D, dest: Vector2) -> void:
	hero.global_position = dest
	hero.visible = true
	if hero.has_method("reset_physics_interpolation"):
		hero.reset_physics_interpolation()
	var cam := hero.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.reset_smoothing()

	var offsets: Array[Vector2] = [Vector2(-24.0, 14.0), Vector2(24.0, 14.0), Vector2(0.0, 22.0)]
	var c_i: int = 0
	for comp in get_tree().get_nodes_in_group("companion"):
		var c2 := comp as Node2D
		if c2 != null and is_instance_valid(c2):
			var off: Vector2 = offsets[c_i % offsets.size()]
			c2.global_position = dest + off
			c2.visible = true
			if c2.has_method("reset_physics_interpolation"):
				c2.reset_physics_interpolation()
			c_i += 1


func _load_room(idx: int, hero: Node2D) -> void:
	if idx < 0 or idx >= _room_plan.size():
		var summary: Dictionary = build_run_summary(true)
		var world_v: Node = get_parent()
		if world_v != null:
			var gom_v: Node = world_v.get_node_or_null("GameOverMenu")
			if gom_v != null and gom_v.has_method("open_summary"):
				gom_v.call("open_summary", summary, func() -> void:
					return_to_haven(hero, "ACT 1 EXPEDITION COMPLETE — RETURNED TO HAVEN", true)
				)
				return
		return_to_haven(hero, "ACT 1 EXPEDITION COMPLETE — RETURNED TO HAVEN", true)
		return

	var prev_grid: Vector2i = current_grid_pos
	var had_prev: bool = (current_room_idx >= 0)

	_clear_active_room()
	current_room_idx = idx
	_room_cleared_flag = false
	var cfg: Dictionary = _room_plan[idx]
	_room_kind = String(cfg["kind"])
	_room_title = String(cfg["title"])
	var shape_key: String = String(cfg.get("shape", "rect"))
	var grid_p: Vector2i = cfg.get("grid", Vector2i(0, -idx)) as Vector2i
	current_grid_pos = grid_p
	if had_prev and prev_grid != grid_p:
		room_edges.append([prev_grid, grid_p])
	visited_rooms[grid_p] = {"kind": _room_kind, "cleared": false, "shape": shape_key}

	# 1) Floor & walls at z_index = -10 (never covers actors)
	var room = Node2D.new()
	room.name = "ActiveDungeonRoom"
	room.set_script(DungeonRoomScript)
	room.global_position = RUN_ORIGIN
	add_child(room)
	room.configure(String(cfg["size"]), String(cfg["theme"]), int(cfg["pillars"]), run_seed + idx * 17, shape_key)
	_active_room_node = room

	# 2) Dedicated Y-sorted actor layer at z_index = 0 (same layer as Hero & Companions)
	_actor_layer = Node2D.new()
	_actor_layer.name = "DungeonActors"
	_actor_layer.y_sort_enabled = true
	_actor_layer.z_index = 0
	_actor_layer.z_as_relative = false
	add_child(_actor_layer)

	var exits: Array[Dictionary] = _build_branching_exits(idx, _room_kind, _entry_side)
	for ex in exits:
		room.add_exit_door(String(ex["side"]), int(ex["next"]), String(ex["preview"]), float(ex.get("offset", 0.0)))

	room.door_entered.connect(func(next_idx: int, door_side: String, chosen_kind: String) -> void:
		if not _is_transitioning:
			_entry_side = _opposite_side(door_side)
			if next_idx >= 0 and next_idx < _room_plan.size():
				_apply_chosen_room_branch(next_idx, chosen_kind, door_side)
			_play_room_transition(func() -> void: _load_room(next_idx, hero))
	)

	# 3) Teleport Hero & Companions cleanly with physics interpolation & camera reset
	var spawn_p: Vector2 = room.get_spawn_position(_entry_side)
	_teleport_party_cleanly(hero, spawn_p)

	# 4) Spawn Y-sorted pillars, destructibles, cover rocks, spike traps, enemies, chests, NPCs
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + idx * 91
	_spawn_room_fixtures(room, _room_kind, rng)
	_populate_room_contents(room, cfg, _room_kind, rng)
	_room_total_enemies = _active_enemies.size()

	if _room_total_enemies > 0 or _survival_active or _wave_total > 0:
		room.set_doors_locked(true)
	else:
		_room_cleared_flag = true
		var vr: Dictionary = visited_rooms.get(current_grid_pos, {})
		vr["cleared"] = true
		visited_rooms[current_grid_pos] = vr
		room.set_doors_locked(false)

	_refresh_objective_banner()

	var world := get_parent()
	if world != null:
		if world.has_method("set_lighting_mode"):
			world.set_lighting_mode(true)
		var music := world.get_node_or_null("MusicPlayer")
		if music != null and music.has_method("play_track"):
			music.play_track(_get_music_track_for_room(_room_kind))
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_biome_banner"):
			hud.show_biome_banner(_room_title)

	room_entered.emit(idx, _room_title)
	if world != null:
		SaveManager.save_world_state(world)
	if idx == 13:
		_pending_cutscene_id = "mid_act_miasma"
	elif idx == 14:
		_pending_cutscene_id = "bram_entrance"


func _spawn_room_fixtures(room: Node2D, kind: String, rng: RandomNumberGenerator) -> void:
	if _actor_layer == null:
		return
	var ambient := AmbientPropsScript.new()

	# 1) Real Y-sorted 3/4 Ruin Pillars (base-only collision so Hero walks cleanly behind tops!)
	for ppos in room.get_pillar_positions():
		ambient.spawn_static_prop(_actor_layer, ppos, "res://assets/textures/ruin_pillar.png", 12.0, -24.0, 12.0)

	# 2) Destructible props: crates, barrels, urns, shrubs
	var destruct_pool: Array[String] = ["crate", "barrel", "urn", "shrub"]
	var d_count: int = 3 if kind == "respite" else rng.randi_range(5, 8)
	for _i in range(d_count):
		var pt: Vector2 = room.get_random_prop_point(rng, 68.0)
		if pt == Vector2.INF:
			continue
		var prop := StaticBody2D.new()
		prop.set_script(DestructibleScript)
		prop.prop_kind = destruct_pool[rng.randi() % destruct_pool.size()]
		prop.gold_drop = rng.randi_range(2, 5)
		prop.global_position = pt
		_actor_layer.add_child(prop)

	# 3) Indestructible cover: boulders & crumbling low stone walls
	if not (kind in ["respite", "shrine"]):
		var cover_count: int = rng.randi_range(2, 4)
		for c_i in range(cover_count):
			var cpt: Vector2 = room.get_random_prop_point(rng, 88.0 if kind == "defense" else 76.0)
			if cpt == Vector2.INF:
				continue
			if c_i % 2 == 0:
				ambient.spawn_static_prop(_actor_layer, cpt, "res://assets/textures/boulder.png", 10.0, -8.0, 8.0)
			else:
				ambient.spawn_static_prop(_actor_layer, cpt, "res://assets/textures/crumbling_wall.png", 16.0, -10.0, 12.0)

	# 4) Roll-through timed spike floor traps in combat / ambush / survival / miniboss / boss rooms
	if kind in ["combat", "ambush", "survival", "miniboss", "boss"]:
		var trap_count: int = 2 if kind == "combat" else 3
		for t_i in range(trap_count):
			var tpt: Vector2 = room.get_random_prop_point(rng, 44.0)
			if tpt == Vector2.INF:
				continue
			var trap = Area2D.new()
			trap.set_script(FloorTrapScript)
			trap.phase_offset = float(t_i) * 1.15
			trap.global_position = tpt
			_actor_layer.add_child(trap)

	ambient.free()


func _populate_room_contents(room: Node2D, cfg: Dictionary, kind: String, rng: RandomNumberGenerator) -> void:
	match kind:
		"combat":
			var wave_size: int = 4 if current_room_idx == 0 else (5 if current_room_idx <= 6 else 7)
			for i in range(wave_size):
				var sp: Vector2 = room.get_random_combat_point(rng)
				if i % 4 == 0:
					_spawn_run_special("pyromancer", sp, "raider", 24, 12)
				elif i % 4 == 1:
					_spawn_run_special("shieldbearer", sp, "raider", 28, 14)
				elif i % 4 == 2 and current_room_idx >= 4:
					_spawn_run_scene_enemy(ChargerScene, sp, "charger", 32, 16)
				else:
					var sc: PackedScene = ArcherScene if (i % 2 == 0) else MarauderScene
					_spawn_run_scene_enemy(sc, sp, "raider", 18, 9)
		"treasure":
			for i in range(3):
				_spawn_run_scene_enemy(MarauderScene if i < 2 else ArcherScene, room.get_random_combat_point(rng), "raider", 18, 9)
			var treas_pool: Array[String] = ItemData.get_drop_pool_for_tier(2 if current_room_idx >= 6 else 1)
			_spawn_run_chest(room.global_position + Vector2(0.0, -32.0), 38, 2, 1, _pick_unlocked_drop(treas_pool, rng))
		"hybrid":
			for i in range(3):
				var sp2: Vector2 = room.get_random_combat_point(rng)
				if i == 0:
					_spawn_run_special("pyromancer", sp2, "raider", 24, 12)
				else:
					_spawn_run_scene_enemy(MarauderScene, sp2, "raider", 18, 9)
			# Dungeon camps feature lost artisans/villagers (never the Haven hub NPCs)
			var role: String = String(cfg.get("npc_role", "blacksmith"))
			var nname: String = "Orin"
			var ntitle: String = "LOST TINKER"
			var ntex: String = "res://assets/textures/npc_blacksmith.png"
			if role != "blacksmith":
				if rng.randi() % 2 == 0:
					nname = "Tamsin"
					ntitle = "LOST GLASSBLOWER"
				else:
					nname = "Bramwell"
					ntitle = "LOST APOTHECARY"
				ntex = "res://assets/textures/npc_merchant.png"
			var npc = Node2D.new()
			npc.set_script(HubNpcScript)
			npc.npc_name = nname
			npc.npc_role = role
			npc.role_title = ntitle
			npc.texture_path = ntex
			npc.global_position = room.global_position + Vector2(96.0, -64.0)
			_actor_layer.add_child(npc)
		"miniboss":
			_spawn_run_special("miniboss", room.global_position + Vector2(0.0, -45.0), "miniboss", 85, 52)
			_spawn_run_scene_enemy(ArcherScene, room.global_position + Vector2(-96.0, -76.0), "raider", 18, 9)
			_spawn_run_scene_enemy(ArcherScene, room.global_position + Vector2(96.0, -76.0), "raider", 18, 9)
			_spawn_run_chest(room.global_position + Vector2(0.0, -135.0), 50, 2, 1, _pick_unlocked_drop(ItemData.get_drop_pool_for_tier(2), rng))
		"defense":
			var ward_names: Array[String] = ["TAMSIN THE GLASSBLOWER", "ORIN THE TINKER", "SERA THE WEAVER", "DORAN THE QUARRYMAN", "BRAMWELL THE APOTHECARY"]
			var ward_texs: Array[String] = [
				"res://assets/textures/npc_merchant.png",
				"res://assets/textures/npc_blacksmith.png",
				"res://assets/textures/npc_firekeeper.png",
				"res://assets/textures/npc_guildmaster.png",
				"res://assets/textures/npc_elder.png",
			]
			var widx: int = rng.randi() % ward_names.size()
			var ward = CharacterBody2D.new()
			ward.name = "DefenseWardNpc"
			ward.set_script(DefenseWardNpcScript)
			ward.ward_name = ward_names[widx]
			ward.texture_path = ward_texs[widx]
			ward.max_ward_hp = 180 + current_room_idx * 10
			ward.global_position = room.global_position + Vector2(0.0, -12.0)
			_actor_layer.add_child(ward)
			_defense_npc = ward
			_defense_ward_alive = true
			ward.ward_hp_changed.connect(func(c: int, m: int) -> void:
				_refresh_objective_banner()
				var w_h := get_parent()
				var hud_h := w_h.get_node_or_null("Hud") if w_h != null else null
				if hud_h != null and hud_h.has_method("update_objective_bar"):
					hud_h.call("update_objective_bar", "PROTECT: " + ward.ward_name, c, m, c > 0 and _defense_ward_alive, "protect")
			)
			ward.ward_died.connect(_on_defense_ward_died)
			var w_init := get_parent()
			var hud_init := w_init.get_node_or_null("Hud") if w_init != null else null
			if hud_init != null and hud_init.has_method("update_objective_bar"):
				hud_init.call("update_objective_bar", "PROTECT: " + ward.ward_name, ward.max_ward_hp, ward.max_ward_hp, true, "protect")
			_wave_current = 0
			_wave_total = 3
			_spawn_next_wave()
		"ambush":
			_wave_current = 0
			_wave_total = 3
			_spawn_next_wave()
		"survival":
			_survival_active = true
			_survival_timer = 28.0
			_survival_spawn_timer = 5.5
			_survival_hud_sec = 28
			_spawn_survival_reinforcements()
		"shrine":
			var shrine = Node2D.new()
			shrine.name = "BloodShrine"
			shrine.set_script(BloodShrineScript)
			shrine.global_position = room.global_position + Vector2(0.0, -18.0)
			_actor_layer.add_child(shrine)
			_shrine_node = shrine
			shrine.trial_activated.connect(_on_blood_shrine_activated)
		"respite":
			var cf := CampfireScene.instantiate()
			cf.global_position = room.global_position + Vector2(0.0, -18.0)
			if "bonfire_name" in cf:
				cf.bonfire_name = "Lost Campfire Hearth"
			_actor_layer.add_child(cf)
			var camp_npc = Node2D.new()
			camp_npc.set_script(HubNpcScript)
			if rng.randi() % 2 == 0:
				camp_npc.npc_name = "Sera"
				camp_npc.role_title = "LOST WEAVER"
				camp_npc.texture_path = "res://assets/textures/npc_firekeeper.png"
			else:
				camp_npc.npc_name = "Doran"
				camp_npc.role_title = "LOST QUARRYMAN"
				camp_npc.texture_path = "res://assets/textures/npc_elder.png"
			camp_npc.npc_role = "firekeeper"
			camp_npc.global_position = room.global_position + Vector2(-60.0, -30.0)
			_actor_layer.add_child(camp_npc)
			_spawn_run_chest(room.global_position + Vector2(68.0, -28.0), 28, 1, 1, "")
		"boss":
			var giant = CharacterBody2D.new()
			giant.name = "MossboundGiant"
			giant.set_script(GiantBossScript)
			giant.global_position = room.global_position + Vector2(0.0, -75.0)
			_actor_layer.add_child(giant)
			_apply_room_difficulty_scaling(giant, current_room_idx)
			_track_run_enemy(giant, "boss_bram", 185, 110, true)


func _apply_room_difficulty_scaling(enemy: Node2D, room_idx: int) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if enemy.has_method("apply_difficulty_scale"):
		var depth: float = float(maxi(0, room_idx))
		var hp_mult: float = 1.0 + depth * 0.12
		var dmg_mult: float = 1.0 + depth * 0.09
		var posture_mult: float = 1.0 + depth * 0.08
		enemy.apply_difficulty_scale(hp_mult, dmg_mult, posture_mult)


func _spawn_run_scene_enemy(sc: PackedScene, pos: Vector2, tag: String, xp_v: int, gold_v: int, use_burrow: bool = false) -> void:
	var e := sc.instantiate() as Node2D
	e.global_position = pos
	_actor_layer.add_child(e)
	_apply_room_difficulty_scaling(e, current_room_idx)
	_track_run_enemy(e, tag, xp_v, gold_v, false)
	if use_burrow:
		_attach_spawn_burrow(e, pos)


func _spawn_run_special(arch: String, pos: Vector2, tag: String, xp_v: int, gold_v: int, use_burrow: bool = false) -> void:
	var e = CharacterBody2D.new()
	e.set_script(EnemySpecialScript)
	e.archetype = arch
	e.global_position = pos
	_actor_layer.add_child(e)
	_apply_room_difficulty_scaling(e, current_room_idx)
	_track_run_enemy(e, tag, xp_v, gold_v, false)
	if use_burrow:
		_attach_spawn_burrow(e, pos)


func _attach_spawn_burrow(enemy: Node2D, pos: Vector2) -> void:
	if _actor_layer == null or not is_instance_valid(_actor_layer) or enemy == null or not is_instance_valid(enemy):
		return
	var burrow := Node2D.new()
	burrow.set_script(EnemySpawnBurrowScript)
	_actor_layer.add_child(burrow)
	burrow.call("setup", enemy, pos)


func _spawn_run_chest(pos: Vector2, gold_v: int, ore_v: int, ember_v: int, wpn_id: String) -> void:
	var chest := ChestScene.instantiate()
	chest.global_position = pos
	chest.gold_reward = gold_v
	chest.ore_reward = ore_v
	chest.ember_reward = ember_v
	chest.weapon_reward_id = wpn_id
	_actor_layer.add_child(chest)


func _track_run_enemy(enemy: Node2D, tag: String, xp_v: int, gold_v: int, is_bram: bool) -> void:
	_active_enemies.append(enemy)
	var hc := enemy.get_node_or_null("HealthComponent")
	if hc != null and hc.has_signal("died"):
		hc.died.connect(func() -> void:
			_on_run_enemy_died(enemy, tag, xp_v, gold_v, is_bram)
		)


func _on_run_enemy_died(enemy: Node2D, tag: String, xp_v: int, gold_v: int, is_bram: bool) -> void:
	run_total_kills += 1
	run_gold_earned += gold_v
	var world := get_parent()
	if world != null:
		var hero_ref := world.get_node_or_null("Hero")
		var cur_wpn: String = "bare_hands"
		var cur_style: String = "unarmed"
		if hero_ref != null:
			if "equipped_weapon_id" in hero_ref:
				cur_wpn = String(hero_ref.equipped_weapon_id)
			if "weapon_style" in hero_ref:
				cur_style = String(hero_ref.weapon_style)
		record_weapon_used(cur_wpn)
		run_kills_by_weapon[cur_wpn] = int(run_kills_by_weapon.get(cur_wpn, 0)) + 1
		var prog := world.get_node_or_null("ProgressionManager")
		if prog != null and prog.has_method("grant_rewards"):
			var ore: int = 2 if is_bram else (1 if randf() < 0.45 else 0)
			var sh: int = 2 if is_bram else (1 if randf() < 0.35 else 0)
			prog.grant_rewards(0, 0, ore, sh, enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN)
			if "renown" in prog:
				prog.renown = int(prog.renown) + (100 if is_bram else 12)
		var quests := world.get_node_or_null("QuestManager")
		if quests != null:
			if quests.has_method("record_kill"):
				quests.record_kill(tag)
			if quests.has_method("record_weapon_kill"):
				quests.record_weapon_kill(cur_style)
		if _actor_layer != null and is_instance_valid(_actor_layer) and not is_bram:
			var dx = Node2D.new()
			dx.set_script(WorldDropScript)
			dx.drop_kind = "xp"
			dx.amount = xp_v
			dx.global_position = enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN
			_actor_layer.add_child(dx)
			var dc = Node2D.new()
			dc.set_script(WorldDropScript)
			dc.drop_kind = "coin"
			dc.amount = gold_v
			dc.global_position = (enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN) + Vector2(6.0, 0.0)
			_actor_layer.add_child(dc)
			var gear_chance: float = 0.55 if tag == "miniboss" else 0.11
			if randf() <= gear_chance:
				var dg = Node2D.new()
				dg.set_script(WorldDropScript)
				dg.drop_kind = "item"
				var pool: Array[String] = ItemData.get_drop_pool_for_tier(1)
				if current_room_idx >= 10:
					pool = ItemData.get_drop_pool_for_tier(3 if (randf() < 0.48) else 2)
				elif current_room_idx >= 5 or tag == "miniboss":
					pool = ItemData.get_drop_pool_for_tier(2)
				dg.item_id = _pick_unlocked_drop(pool)
				dg.qty = 1
				dg.global_position = (enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN) + Vector2(-8.0, 6.0)
				_actor_layer.add_child(dg)
		elif _actor_layer != null and is_instance_valid(_actor_layer) and is_bram:
			# Bram guarantees an unlocked Mythic (or highest unlocked) weapon drop on defeat!
			var mythic_drop = Node2D.new()
			mythic_drop.set_script(WorldDropScript)
			mythic_drop.drop_kind = "item"
			mythic_drop.item_id = _pick_unlocked_drop(ItemData.get_drop_pool_for_tier(3))
			mythic_drop.qty = 1
			mythic_drop.global_position = (enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN) + Vector2(0.0, 12.0)
			_actor_layer.add_child(mythic_drop)

	_active_enemies.erase(enemy)
	if is_bram:
		bram_defeated_in_run.emit()
		if world != null:
			var cs2: Node = world.get_node_or_null("CutscenePlayer")
			if cs2 != null and cs2.has_method("play_cutscene"):
				cs2.play_cutscene("act1_victory")
	_check_room_clear()


func _get_perimeter_spawn_point(room: Node2D, rng: RandomNumberGenerator, angle_idx: int, total_pts: int) -> Vector2:
	if room == null:
		return RUN_ORIGIN
	var rs: Vector2 = room.room_size if "room_size" in room else Vector2(680.0, 440.0)
	var rx: float = rs.x * 0.38
	var ry: float = rs.y * 0.34
	var ang: float = (TAU * float(angle_idx) / float(maxi(1, total_pts))) + rng.randf_range(-0.28, 0.28)
	var candidate: Vector2 = room.global_position + Vector2(cos(ang) * rx, sin(ang) * ry)
	if room.has_method("_is_point_blocked") and room._is_point_blocked(candidate - room.global_position, 24.0):
		return room.get_random_combat_point(rng)
	return candidate


func _spawn_wave_enemy_with_vfx(pos: Vector2, kind_idx: int, wave_num: int) -> void:
	if _actor_layer == null or not is_instance_valid(_actor_layer):
		return
	if wave_num >= 3 and kind_idx == 0:
		_spawn_run_scene_enemy(ChargerScene, pos, "charger", 34, 16, true)
	elif kind_idx % 4 == 0:
		_spawn_run_special("pyromancer", pos, "raider", 24, 12, true)
	elif kind_idx % 4 == 1:
		_spawn_run_special("shieldbearer", pos, "raider", 28, 14, true)
	elif kind_idx % 2 == 0:
		_spawn_run_scene_enemy(ArcherScene, pos, "raider", 18, 9, true)
	else:
		_spawn_run_scene_enemy(MarauderScene, pos, "raider", 18, 9, true)


func _spawn_next_wave() -> void:
	if _active_room_node == null or not is_instance_valid(_active_room_node):
		return
	_wave_current += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + current_room_idx * 131 + _wave_current * 37
	var wave_count: int = 3 + _wave_current
	for i in range(wave_count):
		var sp: Vector2 = _get_perimeter_spawn_point(_active_room_node, rng, i, wave_count)
		_spawn_wave_enemy_with_vfx(sp, i, _wave_current)
	_room_total_enemies = _count_alive_enemies()
	SfxPlayer.play(self, "boss_slam" if _wave_current == _wave_total else "click", 0.06)
	var world := get_parent()
	if world != null:
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_toast"):
			var lbl: String = "FINAL WAVE %d/%d — HOLD THE LINE!" % [_wave_current, _wave_total] if _wave_current == _wave_total else "WAVE %d/%d INCOMING!" % [_wave_current, _wave_total]
			hud.show_toast(lbl, Color(1.0, 0.72, 0.34, 1.0))
	_refresh_objective_banner()


func _on_defense_ward_died() -> void:
	_defense_ward_alive = false
	_hide_boss_bar()
	var world := get_parent()
	if world != null:
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_toast"):
			hud.show_toast("WARD FALLEN — BONUS CHEST LOST! CLEAR REMAINING FOES", Color(1.0, 0.36, 0.34, 1.0))
	_refresh_objective_banner()


func _spawn_survival_reinforcements() -> void:
	if _active_room_node == null or not is_instance_valid(_active_room_node):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec()) % 99999
	var batch: int = 3
	for i in range(batch):
		var sp: Vector2 = _get_perimeter_spawn_point(_active_room_node, rng, i, batch)
		_spawn_wave_enemy_with_vfx(sp, i + int(_survival_timer), 2)
	_room_total_enemies = _count_alive_enemies()
	_refresh_objective_banner()


func _complete_survival_room() -> void:
	if not _survival_active:
		return
	_survival_active = false
	# Banish remaining surge foes with a shockwave when the countdown finishes
	var to_banish: Array[Node2D] = _active_enemies.duplicate()
	_active_enemies.clear()
	for e in to_banish:
		if e != null and is_instance_valid(e):
			if _actor_layer != null and is_instance_valid(_actor_layer):
				CombatVfx.spawn_ring(_actor_layer, e.global_position, Color(0.76, 0.56, 1.0, 0.92), 6.0, 26.0, 0.24)
			e.queue_free()
	if _active_room_node != null and is_instance_valid(_active_room_node):
		var pool: Array[String] = ItemData.get_drop_pool_for_tier(2 if current_room_idx >= 5 else 1)
		_spawn_run_chest(_active_room_node.global_position + Vector2(0.0, -24.0), 48, 2, 2, _pick_unlocked_drop(pool))
	_finalize_room_clear("SURVIVAL COMPLETE — REWARD CHEST SPAWNED!")


func _on_blood_shrine_activated() -> void:
	if _shrine_trial_active or _shrine_trial_done or _active_room_node == null:
		return
	_shrine_trial_active = true
	_room_cleared_flag = false
	_active_room_node.set_doors_locked(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + current_room_idx * 211
	var elite_pts: Array[Vector2] = [
		_get_perimeter_spawn_point(_active_room_node, rng, 0, 3),
		_get_perimeter_spawn_point(_active_room_node, rng, 1, 3),
		_get_perimeter_spawn_point(_active_room_node, rng, 2, 3),
	]
	_spawn_run_scene_enemy(ChargerScene, elite_pts[0], "charger", 40, 22, true)
	_spawn_run_special("pyromancer", elite_pts[1], "raider", 34, 18, true)
	_spawn_run_special("shieldbearer", elite_pts[2], "raider", 34, 18, true)
	_room_total_enemies = _count_alive_enemies()
	var world := get_parent()
	if world != null:
		var music := world.get_node_or_null("MusicPlayer")
		if music != null and music.has_method("play_track"):
			music.play_track("shrine_trial")
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_toast"):
			hud.show_toast("BLOOD TRIAL: DEFEAT THE ELITE PACK!", Color(1.0, 0.38, 0.42, 1.0))
	_refresh_objective_banner()


func _check_room_clear() -> void:
	var alive: int = _count_alive_enemies()
	if _survival_active:
		_refresh_objective_banner()
		return
	if not _room_cleared_flag and alive <= 0:
		if _wave_total > 0 and _wave_current < _wave_total:
			if _wave_next_delay <= 0.0:
				_wave_next_delay = 1.6
				var world_w := get_parent()
				if world_w != null:
					var hud_w := world_w.get_node_or_null("Hud")
					if hud_w != null and hud_w.has_method("show_toast"):
						hud_w.show_toast("WAVE %d CLEARED — NEXT WAVE INBOUND!" % _wave_current, Color(0.98, 0.86, 0.42, 1.0))
			_refresh_objective_banner()
			return
		var toast_msg: String = "ROOM CLEARED — PRESS [E] AT AN EXIT!"
		if _room_kind == "defense":
			_hide_boss_bar()
			var saved_ward_name: String = "Pilgrim"
			if _defense_npc != null and is_instance_valid(_defense_npc):
				if "ward_name" in _defense_npc:
					saved_ward_name = String(_defense_npc.ward_name)
				if _defense_npc.has_method("set_victory_safe"):
					_defense_npc.set_victory_safe()
			if _defense_ward_alive and _active_room_node != null and is_instance_valid(_active_room_node):
				var dpool: Array[String] = ItemData.get_drop_pool_for_tier(3 if current_room_idx >= 9 else 2)
				_spawn_run_chest(_active_room_node.global_position + Vector2(0.0, -44.0), 58, 2, 2, _pick_unlocked_drop(dpool))
				toast_msg = "WARD SAVED! BONUS TREASURE CHEST SPAWNED!"
				var world_d := get_parent()
				var pdb_d: Node = world_d.get_node_or_null("PortraitDialogBox") if world_d != null else null
				if pdb_d != null and pdb_d.has_method("open_rescue_exchange"):
					pdb_d.call_deferred("open_rescue_exchange", saved_ward_name)
			else:
				toast_msg = "SIEGE ENDED — PRESS [E] AT AN EXIT"
		elif _room_kind == "ambush" and _active_room_node != null and is_instance_valid(_active_room_node):
			var apool: Array[String] = ItemData.get_drop_pool_for_tier(2 if current_room_idx >= 5 else 1)
			_spawn_run_chest(_active_room_node.global_position + Vector2(0.0, -28.0), 46, 2, 1, _pick_unlocked_drop(apool))
			toast_msg = "CRUCIBLE CLEARED — REWARD CHEST SPAWNED!"
		elif _room_kind == "shrine" and _shrine_trial_active:
			_shrine_trial_active = false
			_shrine_trial_done = true
			if _shrine_node != null and is_instance_valid(_shrine_node) and _shrine_node.has_method("mark_completed"):
				_shrine_node.mark_completed()
			if _active_room_node != null and is_instance_valid(_active_room_node):
				var spool: Array[String] = ItemData.get_drop_pool_for_tier(3 if current_room_idx >= 8 else 2)
				_spawn_run_chest(_active_room_node.global_position + Vector2(0.0, -52.0), 65, 3, 2, _pick_unlocked_drop(spool))
			var world_s := get_parent()
			if world_s != null:
				var hero_s := world_s.get_node_or_null("Hero")
				if hero_s != null:
					var hc_s := hero_s.get_node_or_null("HealthComponent")
					if hc_s != null and hc_s.has_method("reset_health"):
						hc_s.reset_health()
			toast_msg = "BLOOD TRIAL WON — FULL HEAL & RARE CHEST!"
		_finalize_room_clear(toast_msg)
	_refresh_objective_banner()


func _finalize_room_clear(toast_msg: String) -> void:
	_room_cleared_flag = true
	rooms_cleared += 1
	var vr: Dictionary = visited_rooms.get(current_grid_pos, {})
	vr["cleared"] = true
	visited_rooms[current_grid_pos] = vr
	if _active_room_node != null and is_instance_valid(_active_room_node):
		_active_room_node.set_doors_locked(false)
	for comp in get_tree().get_nodes_in_group("companion"):
		if comp != null and is_instance_valid(comp) and comp.has_method("start_room_clear_regen"):
			comp.start_room_clear_regen()
	var world := get_parent()
	if world != null:
		var music := world.get_node_or_null("MusicPlayer")
		if music != null and music.has_method("play_track"):
			if _room_kind == "boss":
				music.play_track("respite")
			elif _room_kind in ["combat", "defense", "ambush", "survival", "miniboss", "shrine"]:
				music.play_track("cleared")
		var quests := world.get_node_or_null("QuestManager")
		if quests != null and quests.has_method("record_room_clear"):
			quests.record_room_clear()
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_toast"):
			hud.show_toast(toast_msg, Color(0.55, 1.0, 0.72, 1.0))
		SaveManager.save_world_state(world)
	_refresh_objective_banner()


func _get_music_track_for_room(kind: String) -> String:
	match kind:
		"boss":
			return "boss"
		"miniboss":
			return "miniboss"
		"respite":
			return "respite"
		"shrine":
			return "shrine"
		"treasure":
			return "treasure"
		"hybrid":
			return "hybrid"
		"defense":
			return "defense"
		"ambush":
			return "ambush"
		"survival":
			return "survival"
		_:
			return "wilds"


func on_hero_run_death(hero: Node2D) -> void:
	_hide_boss_bar()
	_reset_transition_bars()
	var world_d := get_parent()
	if world_d != null:
		var music_d := world_d.get_node_or_null("MusicPlayer")
		if music_d != null and music_d.has_method("play_track"):
			music_d.play_track("death")
	if hero != null and is_instance_valid(hero) and hero.has_method("play_drag_down_death"):
		await hero.play_drag_down_death()
	var summary: Dictionary = build_run_summary(false)
	var world := get_parent()
	if world != null:
		var inv := world.get_node_or_null("InventoryManager")
		if inv != null and inv.has_method("reset_gear_to_bare_handed"):
			inv.reset_gear_to_bare_handed(hero)
		var gom := world.get_node_or_null("GameOverMenu")
		if gom != null and gom.has_method("open_summary"):
			gom.open_summary(summary, func() -> void:
				return_to_haven(hero, "FALLEN IN THE WILDS — GEAR RESET TO BARE HANDS", false)
			)
			return
	return_to_haven(hero, "FALLEN IN THE WILDS — GEAR RESET TO BARE HANDS", false)


func return_to_haven(hero: Node2D, banner_text: String, victory: bool) -> void:
	is_in_run = false
	current_room_idx = -1
	visited_rooms.clear()
	room_edges.clear()
	_hide_boss_bar()
	_reset_transition_bars()
	_clear_active_room()
	_refresh_objective_banner()

	var w_end := get_parent()
	if w_end != null:
		var inv_f := w_end.get_node_or_null("InventoryManager")
		var prog_f := w_end.get_node_or_null("ProgressionManager")
		# Strict roguelite rule: ALL gear is wiped on return to Haven (Victory or Defeat)
		if inv_f != null and inv_f.has_method("reset_gear_to_bare_handed"):
			inv_f.reset_gear_to_bare_handed(hero)
		# Run-bound Gold rule: unspent Gold above Gold Vault retention cap is lost between runs!
		var keep_cap: int = int(prog_f.get_gold_retention_cap()) if (prog_f != null and prog_f.has_method("get_gold_retention_cap")) else 50
		if inv_f != null and inv_f.has_method("get_total_coins") and inv_f.has_method("set_total_coins"):
			var cur_coins: int = int(inv_f.get_total_coins())
			var kept_coins: int = mini(cur_coins, keep_cap)
			inv_f.set_total_coins(kept_coins)
			if prog_f != null and "gold" in prog_f:
				prog_f.gold = kept_coins
				prog_f.progression_changed.emit()
			if cur_coins > kept_coins:
				var hud_g := w_end.get_node_or_null("Hud")
				if hud_g != null and hud_g.has_method("show_toast"):
					hud_g.show_toast("RUN GOLD RESET — VAULT KEPT %dG (XP KEPT!)" % kept_coins, Color(1.0, 0.80, 0.42, 1.0))

	for comp in get_tree().get_nodes_in_group("companion"):
		var c2 := comp as Node2D
		if c2 != null and is_instance_valid(c2):
			if c2.has_method("force_full_restore"):
				c2.call("force_full_restore")
			else:
				var chc := c2.get_node_or_null("HealthComponent")
				if chc != null and chc.has_method("reset_health"):
					chc.reset_health()

	if hero != null and is_instance_valid(hero):
		if hero.has_method("reset_death_camera"):
			hero.reset_death_camera()
		_teleport_party_cleanly(hero, HAVEN_RETURN_POS)
		var hc := hero.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("reset_health"):
			hc.reset_health()
		var se := hero.get_node_or_null("StatusEffectComponent")
		if se != null and se.has_method("clear_all"):
			se.clear_all()
		if hero.has_method("refill_flasks"):
			hero.refill_flasks()
		if hero.has_method("refill_mana"):
			hero.refill_mana()
		if not victory:
			if hero.has_method("play_dig_out_revive"):
				hero.play_dig_out_revive()
			var comp_idx: int = 0
			for cnode in get_tree().get_nodes_in_group("companion"):
				if cnode != null and is_instance_valid(cnode) and cnode.has_method("play_curse_revive"):
					cnode.call("play_curse_revive", 0.08 + float(comp_idx) * 0.10)
					comp_idx += 1

	var world := get_parent()
	if world != null:
		if world.has_method("set_lighting_mode"):
			world.set_lighting_mode(false)
		var music := world.get_node_or_null("MusicPlayer")
		if music != null and music.has_method("play_track"):
			music.play_track("haven")
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_biome_banner"):
			hud.show_biome_banner(banner_text)
		var qm_end: Node = world.get_node_or_null("QuestManager")
		if qm_end != null and qm_end.has_method("clear_run_favors"):
			qm_end.clear_run_favors()
		if world.has_method("auto_save"):
			world.auto_save("RUN END")

	run_ended.emit(victory)


func export_run_state(hero: Node) -> Dictionary:
	if not is_in_run or current_room_idx < 0:
		return {"is_in_run": false}
	var hp_val: int = -1
	var mp_val: float = -1.0
	var flasks_val: int = -1
	if hero != null and is_instance_valid(hero):
		var hc := hero.get_node_or_null("HealthComponent")
		if hc != null and "current_hp" in hc:
			hp_val = int(hc.current_hp)
		if "mana" in hero:
			mp_val = float(hero.mana)
		if "flasks" in hero:
			flasks_val = int(hero.flasks)
	return {
		"is_in_run": true,
		"run_seed": run_seed,
		"current_room_idx": current_room_idx,
		"rooms_cleared": rooms_cleared,
		"entry_side": _entry_side,
		"run_total_kills": run_total_kills,
		"run_gold_earned": run_gold_earned,
		"run_levels_gained": run_levels_gained,
		"run_kills_by_weapon": run_kills_by_weapon.duplicate(),
		"run_weapons_used": run_weapons_used.duplicate(),
		"run_items_gained": run_items_gained.duplicate(),
		"run_stats_chosen": run_stats_chosen.duplicate(),
		"hero_hp": hp_val,
		"hero_mp": mp_val,
		"hero_flasks": flasks_val,
	}


func resume_saved_run(hero: Node2D, data: Dictionary) -> void:
	if hero == null or not is_instance_valid(hero) or not bool(data.get("is_in_run", false)):
		return
	is_in_run = true
	run_seed = int(data.get("run_seed", 12345))
	rooms_cleared = int(data.get("rooms_cleared", 0))
	_entry_side = String(data.get("entry_side", "S"))
	run_start_unix = Time.get_unix_time_from_system()
	run_total_kills = int(data.get("run_total_kills", 0))
	run_gold_earned = int(data.get("run_gold_earned", 0))
	run_levels_gained = int(data.get("run_levels_gained", 0))
	run_kills_by_weapon.clear()
	var kbw_v: Variant = data.get("run_kills_by_weapon", {})
	if typeof(kbw_v) == TYPE_DICTIONARY:
		for k in (kbw_v as Dictionary).keys():
			run_kills_by_weapon[String(k)] = int((kbw_v as Dictionary)[k])
	run_weapons_used.clear()
	var wu_v: Variant = data.get("run_weapons_used", [])
	if typeof(wu_v) == TYPE_ARRAY:
		for w_i in (wu_v as Array):
			run_weapons_used.append(String(w_i))
	run_items_gained.clear()
	var ig_v: Variant = data.get("run_items_gained", [])
	if typeof(ig_v) == TYPE_ARRAY:
		for it_i in (ig_v as Array):
			run_items_gained.append(String(it_i))
	run_stats_chosen.clear()
	var sc_v: Variant = data.get("run_stats_chosen", {})
	if typeof(sc_v) == TYPE_DICTIONARY:
		for k in (sc_v as Dictionary).keys():
			run_stats_chosen[String(k)] = int((sc_v as Dictionary)[k])

	_build_act1_run_plan(run_seed)
	var target_idx: int = clampi(int(data.get("current_room_idx", 0)), 0, maxi(0, _room_plan.size() - 1))
	visited_rooms.clear()
	room_edges.clear()
	var prev_g: Vector2i = Vector2i.ZERO
	for i in range(target_idx):
		var rcfg: Dictionary = _room_plan[i]
		var gp: Vector2i = rcfg.get("grid", Vector2i(0, -i)) as Vector2i
		visited_rooms[gp] = {"kind": String(rcfg["kind"]), "cleared": true, "shape": String(rcfg.get("shape", "rect"))}
		if i > 0 and prev_g != gp:
			room_edges.append([prev_g, gp])
		prev_g = gp
	current_grid_pos = prev_g
	current_room_idx = target_idx - 1
	run_started.emit()

	var world := get_parent()
	if world != null and world.has_method("set_lighting_mode"):
		world.set_lighting_mode(true)
	_load_room(target_idx, hero)

	var saved_hp: int = int(data.get("hero_hp", -1))
	if saved_hp > 0:
		var hc := hero.get_node_or_null("HealthComponent")
		if hc != null and "current_hp" in hc:
			hc.current_hp = mini(int(hc.max_hp), saved_hp)
			if hc.has_signal("health_changed"):
				hc.health_changed.emit(hc.current_hp, hc.max_hp)
	var saved_mp: float = float(data.get("hero_mp", -1.0))
	if saved_mp >= 0.0 and "mana" in hero:
		hero.mana = minf(float(hero.max_mana), saved_mp)
	var saved_fl: int = int(data.get("hero_flasks", -1))
	if saved_fl >= 0 and "flasks" in hero:
		hero.flasks = saved_fl
	if world != null:
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_toast"):
			hud.show_toast("RESUMED RUN — ROOM %d/15" % (target_idx + 1), Color(0.55, 0.96, 0.82, 1.0))


func get_active_exit_doors() -> Array[Dictionary]:
	if not is_in_run or not _room_cleared_flag or _active_room_node == null or not is_instance_valid(_active_room_node):
		return []
	if _active_room_node.has_method("get_unlocked_exit_doors"):
		return _active_room_node.call("get_unlocked_exit_doors")
	return []


func _side_to_grid_delta(side: String) -> Vector2i:
	if side == "N":
		return Vector2i(0, -1)
	if side == "S":
		return Vector2i(0, 1)
	if side == "E":
		return Vector2i(1, 0)
	if side == "W":
		return Vector2i(-1, 0)
	return Vector2i(0, -1)


func _build_branching_exits(idx: int, cur_kind: String, entry_side: String) -> Array[Dictionary]:
	var total_rooms: int = _room_plan.size()
	if idx >= total_rooms - 1:
		return [{"side": "N", "next": -1, "preview": "haven", "offset": 0.0}]
	if idx == total_rooms - 2:
		var boss_side: String = "N" if entry_side != "N" else "E"
		return [{"side": boss_side, "next": idx + 1, "preview": "boss", "offset": 0.0}]

	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + idx * 73 + rooms_cleared * 19
	var side_order: Array[String] = ["N", "E", "W", "S"]
	var avail_sides: Array[String] = []
	for s in side_order:
		if s != entry_side:
			avail_sides.append(s)
	# Offer 2 or 3 distinct branching room choices every floor
	var num_choices: int = 3 if (avail_sides.size() >= 3 and (idx % 2 == 0 or rng.randf() < 0.65)) else 2
	num_choices = mini(num_choices, avail_sides.size())
	var chosen_sides: Array[String] = []
	for i in range(num_choices):
		chosen_sides.append(avail_sides[i])

	var pool: Array[String] = ["combat", "treasure", "defense", "ambush", "survival", "shrine", "hybrid"]
	if cur_kind != "respite" and idx >= 2:
		pool.append("respite")
	if idx >= 4 and cur_kind != "miniboss":
		pool.append("miniboss")
	# Shuffle pool and pick distinct room kinds for each door
	for i in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var tmp: String = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var planned_next: String = String(_room_plan[idx + 1].get("kind", "combat"))
	var chosen_kinds: Array[String] = [planned_next]
	for pk in pool:
		if chosen_kinds.size() >= num_choices:
			break
		if not chosen_kinds.has(pk):
			chosen_kinds.append(pk)

	var offsets: Array[float] = [-0.28, 0.0, 0.28]
	var out: Array[Dictionary] = []
	for i in range(num_choices):
		out.append({
			"side": chosen_sides[i],
			"next": idx + 1,
			"preview": chosen_kinds[i],
			"offset": offsets[rng.randi() % offsets.size()],
		})
	return out


func _apply_chosen_room_branch(next_idx: int, chosen_kind: String, door_side: String) -> void:
	if next_idx < 0 or next_idx >= _room_plan.size():
		return
	var cfg: Dictionary = _room_plan[next_idx]
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + next_idx * 41 + chosen_kind.length() * 13
	var shapes: Array[String] = ["rect", "square", "cavern", "l_shape", "u_shape", "cross"]
	var sizes: Array[String] = ["small", "medium", "large"]
	var titles_by_kind: Dictionary = {
		"combat": ["VERDANT GATE", "BRAMBLE HOLLOW", "HOLLOW CROSSROADS", "SUNKEN CAUSEWAY", "ASHEN THICKET", "SHATTERED CLOISTER"],
		"defense": ["PILGRIM'S STAND", "WARDEN'S VIGIL", "SANCTUM SIEGE"],
		"ambush": ["BLOOD CRUCIBLE", "AMBUSH HOLLOW", "MIASMA GAUNTLET"],
		"survival": ["ENDLESS BREACH", "MIASMA SURGE", "DESPERATE STAND"],
		"shrine": ["ALTAR OF THORNS", "BLOOD SHRINE", "SHATTERED OBELISK"],
		"treasure": ["OVERGROWN SHRINE", "FORGOTTEN VAULT", "MOSS-SEALED RELIQUARY"],
		"hybrid": ["TRAVELER'S CLEARING", "WAYFARER'S CAMP", "RUINED OUTPOST"],
		"respite": ["WAYSTONE SANCTUARY", "QUIET HEARTH", "EMBER GLADE"],
		"miniboss": ["IRONJAW'S BASTION", "WARDEN'S KEEP"],
		"boss": ["MOSSBOUND SANCTUM"],
	}
	var shape_pick: String = "square" if chosen_kind in ["respite", "shrine"] else ("cavern" if chosen_kind in ["boss", "defense", "survival"] else shapes[rng.randi() % shapes.size()])
	var size_pick: String = "large" if chosen_kind in ["boss", "defense", "survival", "ambush"] else ("square" if shape_pick == "square" else sizes[rng.randi() % sizes.size()])
	var theme_pick: String = "sanctum" if (chosen_kind == "respite" or chosen_kind == "boss") else ("verdant" if next_idx < 5 else ("ruin" if next_idx < 11 else "sanctum"))
	var pillars_pick: int = 0 if chosen_kind == "respite" else (4 if size_pick == "large" else 2)
	var name_pool: Array = titles_by_kind.get(chosen_kind, ["VERDANT WILDS"])
	var rname: String = String(name_pool[rng.randi() % name_pool.size()])
	if chosen_kind == "boss":
		rname = "MOSSBOUND SANCTUM"
	cfg["kind"] = chosen_kind
	cfg["shape"] = shape_pick
	cfg["size"] = size_pick
	cfg["theme"] = theme_pick
	cfg["pillars"] = pillars_pick
	cfg["title"] = "ROOM %d/%d — %s" % [next_idx + 1, _room_plan.size(), rname]
	cfg["grid"] = current_grid_pos + _side_to_grid_delta(door_side)
	if chosen_kind == "hybrid":
		cfg["npc_role"] = "blacksmith" if (rng.randi() % 2 == 0) else "merchant"
	_room_plan[next_idx] = cfg


func is_room_cleared() -> bool:
	if not is_in_run:
		return true
	return _room_cleared_flag
