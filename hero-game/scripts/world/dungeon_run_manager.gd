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
const WorldDropScript = preload("res://scripts/world/world_drop.gd")
const DestructibleScript = preload("res://scripts/world/destructible_prop.gd")
const FloorTrapScript = preload("res://scripts/world/floor_trap.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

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

var _obj_layer: CanvasLayer = null
var _obj_panel: PanelContainer = null
var _obj_title_lbl: Label = null
var _obj_status_lbl: Label = null
var _trans_layer: CanvasLayer = null
var _trans_bars: Array[ColorRect] = []
var _is_transitioning: bool = false
const RARE_DROP_POOL_T1: Array[String] = [
	"claymore_greatsword", "twin_fang_blades", "shadow_daggers", "astral_staff", "yew_longbow",
	"ironclad_helm", "ironclad_cuirass", "shadowstep_hood", "emberweave_crown",
]
const RARE_DROP_POOL_T2: Array[String] = [
	"runed_longsword", "runed_greatsword", "runed_dual_swords", "runed_daggers", "runed_staff", "runed_longbow",
	"ironclad_greaves", "shadowstep_jerkin", "emberweave_mantle",
]
const RARE_DROP_POOL_T3: Array[String] = [
	"mythic_longsword", "mythic_greatsword", "mythic_dual_swords", "mythic_daggers", "mythic_staff", "mythic_longbow",
]


func _ready() -> void:
	name = "DungeonRunManager"
	y_sort_enabled = true
	z_index = 0
	_build_objective_banner()
	_build_room_transition_overlay()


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
	add_child(_trans_layer)
	_trans_bars.clear()
	var bands: int = 8
	var band_h: float = 360.0 / float(bands)
	for i in range(bands):
		var bar := ColorRect.new()
		bar.color = Color(0.04, 0.03, 0.05, 1.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.position = Vector2(0.0, float(i) * band_h)
		bar.size = Vector2(0.0, band_h + 1.0)
		bar.visible = false
		_trans_layer.add_child(bar)
		_trans_bars.append(bar)


func _play_room_transition(on_mid: Callable) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	SfxPlayer.play(self, "click", 0.04)
	var tw_in := create_tween()
	tw_in.set_parallel(true)
	for i in range(_trans_bars.size()):
		var bar: ColorRect = _trans_bars[i]
		bar.visible = true
		bar.position.x = 0.0 if (i % 2 == 0) else 640.0
		bar.size.x = 0.0
		if i % 2 == 0:
			tw_in.tween_property(bar, "size:x", 640.0, 0.16).set_delay(float(i) * 0.012)
		else:
			tw_in.tween_property(bar, "position:x", 0.0, 0.16).set_delay(float(i) * 0.012)
			tw_in.tween_property(bar, "size:x", 640.0, 0.16).set_delay(float(i) * 0.012)
	await tw_in.finished
	if on_mid.is_valid():
		on_mid.call()
	var tw_out := create_tween()
	tw_out.set_parallel(true)
	for i in range(_trans_bars.size()):
		var bar: ColorRect = _trans_bars[i]
		if i % 2 == 0:
			tw_out.tween_property(bar, "position:x", 640.0, 0.20).set_delay(float(i) * 0.012)
		else:
			tw_out.tween_property(bar, "size:x", 0.0, 0.20).set_delay(float(i) * 0.012)
	await tw_out.finished
	for bar in _trans_bars:
		bar.visible = false
	_is_transitioning = false


func _refresh_objective_banner() -> void:
	if _obj_panel == null:
		return
	if not is_in_run:
		_obj_panel.visible = false
		return
	_obj_panel.visible = true
	_obj_title_lbl.text = _room_title
	var alive: int = _count_alive_enemies()
	if _room_cleared_flag or alive <= 0:
		if _room_kind == "respite":
			_obj_status_lbl.text = "REST OR ENTER EXIT"
			_obj_status_lbl.add_theme_color_override("font_color", Color(0.14, 0.42, 0.22, 1.0))
		elif _room_kind == "boss":
			_obj_status_lbl.text = "VICTORY! ENTER NORTH EXIT"
			_obj_status_lbl.add_theme_color_override("font_color", Color(0.14, 0.44, 0.20, 1.0))
		else:
			_obj_status_lbl.text = "CLEARED — ENTER GLOWING EXIT"
			_obj_status_lbl.add_theme_color_override("font_color", Color(0.14, 0.44, 0.20, 1.0))
	else:
		if _room_kind == "boss":
			_obj_status_lbl.text = "DEFEAT BRAM, MOSSBOUND GIANT"
		elif _room_kind == "miniboss":
			_obj_status_lbl.text = "IRONJAW & GUARDS (%d/%d)" % [alive, _room_total_enemies]
		elif _room_kind == "treasure":
			_obj_status_lbl.text = "GUARDIANS (%d/%d) & CHEST" % [alive, _room_total_enemies]
		elif _room_kind == "hybrid":
			_obj_status_lbl.text = "FOES (%d/%d) & TRAVELER" % [alive, _room_total_enemies]
		else:
			_obj_status_lbl.text = "FOES REMAINING: %d/%d" % [alive, _room_total_enemies]
		_obj_status_lbl.add_theme_color_override("font_color", Color(0.68, 0.14, 0.12, 1.0))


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
	visited_rooms.clear()
	room_edges.clear()
	current_grid_pos = Vector2i.ZERO
	run_seed = int(Time.get_unix_time_from_system()) % 99999
	_build_act1_run_plan(run_seed)
	run_started.emit()
	_play_room_transition(func() -> void:
		var world := get_parent()
		if world != null and world.has_method("set_lighting_mode"):
			world.set_lighting_mode(true)
		_load_room(0, hero)
	)


func _build_act1_run_plan(seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var npc_pick: String = "blacksmith" if (rng.randi() % 2 == 0) else "merchant"
	var shape_pool_mid: Array[String] = ["cavern", "l_shape", "u_shape", "cross"]
	var s1: String = shape_pool_mid[rng.randi() % shape_pool_mid.size()]
	var s2: String = shape_pool_mid[(rng.randi() + 1) % shape_pool_mid.size()]
	_room_plan = [
		{
			"title": "ROOM 1/8 — VERDANT GATE",
			"size": "small",
			"shape": "cavern",
			"theme": "verdant",
			"kind": "combat",
			"pillars": 2,
			"grid": Vector2i(0, 0),
			"exits": [{"side": "N", "next": 1, "preview": "treasure"}, {"side": "E", "next": 2, "preview": "hybrid"}],
		},
		{
			"title": "ROOM 2/8 — OVERGROWN SHRINE",
			"size": "medium",
			"shape": s1,
			"theme": "verdant",
			"kind": "treasure",
			"pillars": 2,
			"grid": Vector2i(0, -1),
			"exits": [{"side": "N", "next": 3, "preview": "combat"}],
		},
		{
			"title": "ROOM 2/8 — TRAVELER'S CLEARING",
			"size": "medium",
			"shape": "l_shape",
			"theme": "verdant",
			"kind": "hybrid",
			"npc_role": npc_pick,
			"pillars": 2,
			"grid": Vector2i(1, 0),
			"exits": [{"side": "N", "next": 3, "preview": "combat"}],
		},
		{
			"title": "ROOM 3/8 — HOLLOW CROSSROADS",
			"size": "large",
			"shape": "cross",
			"theme": "ruin",
			"kind": "combat",
			"pillars": 4,
			"grid": Vector2i(0, -2),
			"exits": [{"side": "N", "next": 4, "preview": "miniboss"}],
		},
		{
			"title": "ROOM 4/8 — IRONJAW'S BASTION",
			"size": "medium",
			"shape": s2,
			"theme": "ruin",
			"kind": "miniboss",
			"pillars": 2,
			"grid": Vector2i(0, -3),
			"exits": [{"side": "N", "next": 5, "preview": "respite"}],
		},
		{
			"title": "ROOM 5/8 — WAYSTONE SANCTUARY",
			"size": "square",
			"shape": "square",
			"theme": "sanctum",
			"kind": "respite",
			"pillars": 0,
			"grid": Vector2i(0, -4),
			"exits": [{"side": "N", "next": 6, "preview": "combat"}],
		},
		{
			"title": "ROOM 6/8 — MIASMA GAUNTLET",
			"size": "large",
			"shape": "u_shape",
			"theme": "ruin",
			"kind": "combat",
			"pillars": 4,
			"grid": Vector2i(0, -5),
			"exits": [{"side": "N", "next": 7, "preview": "boss"}],
		},
		{
			"title": "ROOM 7/8 — MOSSBOUND SANCTUM",
			"size": "large",
			"shape": "cavern",
			"theme": "sanctum",
			"kind": "boss",
			"pillars": 4,
			"grid": Vector2i(0, -6),
			"exits": [{"side": "N", "next": -1, "preview": "haven"}],
		},
	]


func _clear_active_room() -> void:
	_active_enemies.clear()
	_room_total_enemies = 0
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
	var room := Node2D.new()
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

	var exits: Array = cfg["exits"]
	for ex in exits:
		room.add_exit_door(String(ex["side"]), int(ex["next"]), String(ex["preview"]))

	room.door_entered.connect(func(next_idx: int) -> void:
		if not _is_transitioning:
			_play_room_transition(func() -> void: _load_room(next_idx, hero))
	)

	# 3) Teleport Hero & Companions cleanly with physics interpolation & camera reset
	var spawn_p: Vector2 = room.get_spawn_position()
	_teleport_party_cleanly(hero, spawn_p)

	# 4) Spawn Y-sorted pillars, destructibles, cover rocks, spike traps, enemies, chests, NPCs
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + idx * 91
	_spawn_room_fixtures(room, _room_kind, rng)
	_populate_room_contents(room, cfg, _room_kind, rng)
	_room_total_enemies = _active_enemies.size()

	if _room_total_enemies > 0:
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
			if _room_kind == "boss":
				music.play_track("boss")
			elif _room_kind == "miniboss":
				music.play_track("miniboss")
			elif _room_kind == "respite":
				music.play_track("respite")
			else:
				music.play_track("wilds")
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_biome_banner"):
			hud.show_biome_banner(_room_title)

	room_entered.emit(idx, _room_title)
	if world != null:
		var cs: Node = world.get_node_or_null("CutscenePlayer")
		if cs != null and cs.has_method("play_cutscene"):
			if idx == 6:
				cs.play_cutscene("mid_act_miasma")
			elif idx == 7:
				cs.play_cutscene("bram_entrance")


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
	if kind != "respite":
		var cover_count: int = rng.randi_range(2, 4)
		for c_i in range(cover_count):
			var cpt: Vector2 = room.get_random_prop_point(rng, 76.0)
			if cpt == Vector2.INF:
				continue
			if c_i % 2 == 0:
				ambient.spawn_static_prop(_actor_layer, cpt, "res://assets/textures/boulder.png", 10.0, -8.0, 8.0)
			else:
				ambient.spawn_static_prop(_actor_layer, cpt, "res://assets/textures/crumbling_wall.png", 16.0, -10.0, 12.0)

	# 4) Roll-through timed spike floor traps in combat / miniboss / boss rooms
	if kind in ["combat", "miniboss", "boss"]:
		var trap_count: int = 2 if kind == "combat" else 3
		for t_i in range(trap_count):
			var tpt: Vector2 = room.get_random_prop_point(rng, 44.0)
			if tpt == Vector2.INF:
				continue
			var trap := Area2D.new()
			trap.set_script(FloorTrapScript)
			trap.phase_offset = float(t_i) * 1.15
			trap.global_position = tpt
			_actor_layer.add_child(trap)

	ambient.free()


func _populate_room_contents(room: Node2D, cfg: Dictionary, kind: String, rng: RandomNumberGenerator) -> void:
	match kind:
		"combat":
			var wave_size: int = 4 if current_room_idx == 0 else (6 if current_room_idx <= 3 else 7)
			for i in range(wave_size):
				var sp: Vector2 = room.get_random_combat_point(rng)
				if i % 4 == 0:
					_spawn_run_special("pyromancer", sp, "raider", 55, 34)
				elif i % 4 == 1:
					_spawn_run_special("shieldbearer", sp, "raider", 62, 38)
				elif i % 4 == 2 and current_room_idx >= 3:
					_spawn_run_scene_enemy(ChargerScene, sp, "charger", 68, 42)
				else:
					var sc: PackedScene = ArcherScene if (i % 2 == 0) else MarauderScene
					_spawn_run_scene_enemy(sc, sp, "raider", 42, 26)
		"treasure":
			for i in range(3):
				_spawn_run_scene_enemy(MarauderScene if i < 2 else ArcherScene, room.get_random_combat_point(rng), "raider", 42, 26)
			var treas_wpns: Array[String] = ["claymore_greatsword", "twin_fang_blades", "shadow_daggers", "astral_staff", "yew_longbow", "runed_longsword"]
			_spawn_run_chest(room.global_position + Vector2(0.0, -32.0), 95, 3, 2, treas_wpns[rng.randi() % treas_wpns.size()])
		"hybrid":
			for i in range(3):
				var sp2: Vector2 = room.get_random_combat_point(rng)
				if i == 0:
					_spawn_run_special("pyromancer", sp2, "raider", 55, 34)
				else:
					_spawn_run_scene_enemy(MarauderScene, sp2, "raider", 42, 26)
			var role: String = String(cfg.get("npc_role", "blacksmith"))
			var nname: String = "Borrak" if role == "blacksmith" else "Maren"
			var ntitle: String = "BLACKSMITH" if role == "blacksmith" else "MERCHANT"
			var ntex: String = "res://assets/textures/npc_blacksmith.png" if role == "blacksmith" else "res://assets/textures/npc_merchant.png"
			var npc := Node2D.new()
			npc.set_script(HubNpcScript)
			npc.npc_name = nname
			npc.npc_role = role
			npc.role_title = ntitle
			npc.texture_path = ntex
			npc.global_position = room.global_position + Vector2(96.0, -64.0)
			_actor_layer.add_child(npc)
		"miniboss":
			_spawn_run_special("miniboss", room.global_position + Vector2(0.0, -45.0), "miniboss", 180, 140)
			_spawn_run_scene_enemy(ArcherScene, room.global_position + Vector2(-96.0, -76.0), "raider", 42, 26)
			_spawn_run_scene_enemy(ArcherScene, room.global_position + Vector2(96.0, -76.0), "raider", 42, 26)
			var mini_wpns: Array[String] = ["runed_longsword", "runed_greatsword", "runed_dual_swords", "runed_daggers", "runed_staff", "runed_longbow"]
			_spawn_run_chest(room.global_position + Vector2(0.0, -135.0), 120, 4, 2, mini_wpns[rng.randi() % mini_wpns.size()])
		"respite":
			var cf := CampfireScene.instantiate()
			cf.global_position = room.global_position + Vector2(0.0, -18.0)
			if "bonfire_name" in cf:
				cf.bonfire_name = "Wilds Sanctuary Waystone"
			_actor_layer.add_child(cf)
			var lyraen := Node2D.new()
			lyraen.set_script(HubNpcScript)
			lyraen.npc_name = "Lyraen"
			lyraen.npc_role = "firekeeper"
			lyraen.role_title = "WAYKEEPER"
			lyraen.texture_path = "res://assets/textures/npc_firekeeper.png"
			lyraen.global_position = room.global_position + Vector2(-60.0, -30.0)
			_actor_layer.add_child(lyraen)
			_spawn_run_chest(room.global_position + Vector2(68.0, -28.0), 75, 2, 2, "")
		"boss":
			var giant := CharacterBody2D.new()
			giant.name = "MossboundGiant"
			giant.set_script(GiantBossScript)
			giant.global_position = room.global_position + Vector2(0.0, -75.0)
			_actor_layer.add_child(giant)
			_track_run_enemy(giant, "boss_bram", 380, 260, true)


func _spawn_run_scene_enemy(sc: PackedScene, pos: Vector2, tag: String, xp_v: int, gold_v: int) -> void:
	var e := sc.instantiate() as Node2D
	e.global_position = pos
	_actor_layer.add_child(e)
	_track_run_enemy(e, tag, xp_v, gold_v, false)


func _spawn_run_special(arch: String, pos: Vector2, tag: String, xp_v: int, gold_v: int) -> void:
	var e := CharacterBody2D.new()
	e.set_script(EnemySpecialScript)
	e.archetype = arch
	e.global_position = pos
	_actor_layer.add_child(e)
	_track_run_enemy(e, tag, xp_v, gold_v, false)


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
	var world := get_parent()
	if world != null:
		var prog := world.get_node_or_null("ProgressionManager")
		if prog != null and prog.has_method("grant_rewards"):
			var ore: int = 2 if is_bram else (1 if randf() < 0.45 else 0)
			var sh: int = 2 if is_bram else (1 if randf() < 0.35 else 0)
			prog.grant_rewards(0, 0, ore, sh, enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN)
			if "renown" in prog:
				prog.renown = int(prog.renown) + (100 if is_bram else 12)
		var quests := world.get_node_or_null("QuestManager")
		if quests != null and quests.has_method("record_kill"):
			quests.record_kill(tag)
		if _actor_layer != null and is_instance_valid(_actor_layer) and not is_bram:
			var dx := Node2D.new()
			dx.set_script(WorldDropScript)
			dx.drop_kind = "xp"
			dx.amount = xp_v
			dx.global_position = enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN
			_actor_layer.add_child(dx)
			var dc := Node2D.new()
			dc.set_script(WorldDropScript)
			dc.drop_kind = "coin"
			dc.amount = gold_v
			dc.global_position = (enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN) + Vector2(6.0, 0.0)
			_actor_layer.add_child(dc)
			var gear_chance: float = 0.50 if tag == "miniboss" else 0.07
			if randf() <= gear_chance:
				var dg := Node2D.new()
				dg.set_script(WorldDropScript)
				dg.drop_kind = "item"
				var pool: Array[String] = RARE_DROP_POOL_T1
				if current_room_idx >= 6:
					pool = RARE_DROP_POOL_T3 if (randf() < 0.45) else RARE_DROP_POOL_T2
				elif current_room_idx >= 3 or tag == "miniboss":
					pool = RARE_DROP_POOL_T2
				dg.item_id = pool[randi() % pool.size()]
				dg.qty = 1
				dg.global_position = (enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN) + Vector2(-8.0, 6.0)
				_actor_layer.add_child(dg)
		elif _actor_layer != null and is_instance_valid(_actor_layer) and is_bram:
			# Bram guarantees a Tier 3 Mythic weapon drop on defeat!
			var mythic_drop := Node2D.new()
			mythic_drop.set_script(WorldDropScript)
			mythic_drop.drop_kind = "item"
			mythic_drop.item_id = RARE_DROP_POOL_T3[randi() % RARE_DROP_POOL_T3.size()]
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


func _check_room_clear() -> void:
	var alive: int = _count_alive_enemies()
	if not _room_cleared_flag and alive <= 0:
		_room_cleared_flag = true
		rooms_cleared += 1
		var vr: Dictionary = visited_rooms.get(current_grid_pos, {})
		vr["cleared"] = true
		visited_rooms[current_grid_pos] = vr
		if _active_room_node != null and is_instance_valid(_active_room_node):
			_active_room_node.set_doors_locked(false)
		var world := get_parent()
		if world != null:
			var hud := world.get_node_or_null("Hud")
			if hud != null and hud.has_method("show_toast"):
				hud.show_toast("ROOM CLEARED — ENTER A GLOWING EXIT!", Color(0.55, 1.0, 0.72, 1.0))
	_refresh_objective_banner()


func on_hero_run_death(hero: Node2D) -> void:
	return_to_haven(hero, "FALLEN IN THE WILDS — RENOWN & MATERIALS KEPT", false)


func return_to_haven(hero: Node2D, banner_text: String, victory: bool) -> void:
	is_in_run = false
	current_room_idx = -1
	visited_rooms.clear()
	room_edges.clear()
	_clear_active_room()
	_refresh_objective_banner()

	if hero != null and is_instance_valid(hero):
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

	for comp in get_tree().get_nodes_in_group("companion"):
		var c2 := comp as Node2D
		if c2 != null and is_instance_valid(c2):
			var chc := c2.get_node_or_null("HealthComponent")
			if chc != null and chc.has_method("reset_health"):
				chc.reset_health()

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
