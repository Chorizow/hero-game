extends Node2D

# DungeonRunManager — Warframe x Isaac x Hades Act 1 Roguelite Expedition Loop.
# Assembles an 8-room Act 1 run through The Verdant Wilds at offset (0, -3200),
# keeping Haven Hamlet hub intact for instant transitions and zero-loss Hub returns.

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
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

const RUN_ORIGIN := Vector2(0.0, -3200.0)
const HAVEN_RETURN_POS := Vector2(0.0, -108.0)

var is_in_run: bool = false
var current_room_idx: int = -1
var rooms_cleared: int = 0
var run_seed: int = 0
var _room_plan: Array[Dictionary] = []
var _active_room_node: Node2D = null
var _active_enemies: Array[Node2D] = []
var _room_cleared_flag: bool = false


func _ready() -> void:
	name = "DungeonRunManager"


func start_expedition(hero: Node2D) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	is_in_run = true
	rooms_cleared = 0
	run_seed = int(Time.get_unix_time_from_system()) % 99999
	_build_act1_run_plan(run_seed)
	run_started.emit()
	_load_room(0, hero)


func _build_act1_run_plan(seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var npc_pick: String = "blacksmith" if (rng.randi() % 2 == 0) else "merchant"
	_room_plan = [
		{
			"title": "ROOM 1/8 — VERDANT GATE",
			"size": "small",
			"theme": "verdant",
			"kind": "combat",
			"pillars": 2,
			"exits": [{"side": "N", "next": 1, "preview": "treasure"}, {"side": "E", "next": 2, "preview": "hybrid"}],
		},
		{
			"title": "ROOM 2/8 — OVERGROWN SHRINE",
			"size": "medium",
			"theme": "verdant",
			"kind": "treasure",
			"pillars": 2,
			"exits": [{"side": "N", "next": 3, "preview": "combat"}],
		},
		{
			"title": "ROOM 2/8 — TRAVELER'S CLEARING",
			"size": "medium",
			"theme": "verdant",
			"kind": "hybrid",
			"npc_role": npc_pick,
			"pillars": 2,
			"exits": [{"side": "N", "next": 3, "preview": "combat"}],
		},
		{
			"title": "ROOM 3/8 — HOLLOW CROSSROADS",
			"size": "large",
			"theme": "ruin",
			"kind": "combat",
			"pillars": 4,
			"exits": [{"side": "N", "next": 4, "preview": "miniboss"}],
		},
		{
			"title": "ROOM 4/8 — IRONJAW'S BASTION",
			"size": "medium",
			"theme": "ruin",
			"kind": "miniboss",
			"pillars": 2,
			"exits": [{"side": "N", "next": 5, "preview": "respite"}],
		},
		{
			"title": "ROOM 5/8 — WAYSTONE SANCTUARY",
			"size": "small",
			"theme": "sanctum",
			"kind": "respite",
			"pillars": 0,
			"exits": [{"side": "N", "next": 6, "preview": "combat"}],
		},
		{
			"title": "ROOM 6/8 — MIASMA GAUNTLET",
			"size": "large",
			"theme": "ruin",
			"kind": "combat",
			"pillars": 4,
			"exits": [{"side": "N", "next": 7, "preview": "boss"}],
		},
		{
			"title": "ROOM 7/8 — MOSSBOUND SANCTUM",
			"size": "large",
			"theme": "sanctum",
			"kind": "boss",
			"pillars": 4,
			"exits": [{"side": "N", "next": -1, "preview": "haven"}],
		},
	]


func _clear_active_room() -> void:
	_active_enemies.clear()
	if _active_room_node != null and is_instance_valid(_active_room_node):
		_active_room_node.queue_free()
		_active_room_node = null


func _load_room(idx: int, hero: Node2D) -> void:
	if idx < 0 or idx >= _room_plan.size():
		return_to_haven(hero, "ACT 1 EXPEDITION COMPLETE — RETURNED TO HAVEN", true)
		return

	_clear_active_room()
	current_room_idx = idx
	_room_cleared_flag = false
	var cfg: Dictionary = _room_plan[idx]

	var room := Node2D.new()
	room.name = "ActiveDungeonRoom"
	room.set_script(DungeonRoomScript)
	room.global_position = RUN_ORIGIN
	add_child(room)
	room.configure(String(cfg["size"]), String(cfg["theme"]), int(cfg["pillars"]), run_seed + idx * 17)
	_active_room_node = room

	var exits: Array = cfg["exits"]
	for ex in exits:
		room.add_exit_door(String(ex["side"]), int(ex["next"]), String(ex["preview"]))

	room.door_entered.connect(func(next_idx: int) -> void:
		call_deferred("_load_room", next_idx, hero)
	)

	# Teleport Hero & active party cleanly into the room entrance
	var spawn_p: Vector2 = room.get_spawn_position()
	hero.global_position = spawn_p
	var c_i: int = 0
	for comp in get_tree().get_nodes_in_group("companion"):
		var c2 := comp as Node2D
		if c2 != null and is_instance_valid(c2):
			c2.global_position = spawn_p + Vector2(-24.0 + float(c_i) * 24.0, 14.0)
			c_i += 1

	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + idx * 91
	var kind: String = String(cfg["kind"])
	_populate_room_contents(room, cfg, kind, rng)

	if _active_enemies.size() > 0:
		room.set_doors_locked(true)
	else:
		_room_cleared_flag = true
		room.set_doors_locked(false)

	# Music switching by room type
	var world := get_parent()
	if world != null:
		var music := world.get_node_or_null("MusicPlayer")
		if music != null and music.has_method("play_track"):
			if kind == "boss":
				music.play_track("boss")
			elif kind == "miniboss":
				music.play_track("miniboss")
			elif kind == "respite":
				music.play_track("respite")
			else:
				music.play_track("wilds")
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_biome_banner"):
			hud.show_biome_banner(String(cfg["title"]))

	room_entered.emit(idx, String(cfg["title"]))
	if world != null:
		var cs: Node = world.get_node_or_null("CutscenePlayer")
		if cs != null and cs.has_method("play_cutscene"):
			if idx == 6:
				cs.play_cutscene("mid_act_miasma")
			elif idx == 7:
				cs.play_cutscene("bram_entrance")


func _populate_room_contents(room: Node2D, cfg: Dictionary, kind: String, rng: RandomNumberGenerator) -> void:
	match kind:
		"combat":
			var wave_size: int = 4 if current_room_idx == 0 else (6 if current_room_idx <= 3 else 7)
			for i in range(wave_size):
				var sp: Vector2 = room.get_random_combat_point(rng)
				if i % 4 == 0:
					_spawn_run_special(room, "pyromancer", sp, "raider", 55, 34)
				elif i % 4 == 1:
					_spawn_run_special(room, "shieldbearer", sp, "raider", 62, 38)
				elif i % 4 == 2 and current_room_idx >= 3:
					_spawn_run_scene_enemy(room, ChargerScene, sp, "charger", 68, 42)
				else:
					var sc: PackedScene = ArcherScene if (i % 2 == 0) else MarauderScene
					_spawn_run_scene_enemy(room, sc, sp, "raider", 42, 26)
		"treasure":
			for i in range(3):
				_spawn_run_scene_enemy(room, MarauderScene if i < 2 else ArcherScene, room.get_random_combat_point(rng), "raider", 42, 26)
			_spawn_run_chest(room, room.global_position + Vector2(0.0, -40.0), 95, 3, 2, "claymore_greatsword")
		"hybrid":
			for i in range(3):
				var sp2: Vector2 = room.get_random_combat_point(rng)
				if i == 0:
					_spawn_run_special(room, "pyromancer", sp2, "raider", 55, 34)
				else:
					_spawn_run_scene_enemy(room, MarauderScene, sp2, "raider", 42, 26)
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
			npc.global_position = room.global_position + Vector2(-110.0, -70.0)
			room.add_child(npc)
		"miniboss":
			_spawn_run_special(room, "miniboss", room.global_position + Vector2(0.0, -50.0), "miniboss", 180, 140)
			_spawn_run_scene_enemy(room, ArcherScene, room.global_position + Vector2(-120.0, -80.0), "raider", 42, 26)
			_spawn_run_scene_enemy(room, ArcherScene, room.global_position + Vector2(120.0, -80.0), "raider", 42, 26)
			_spawn_run_chest(room, room.global_position + Vector2(0.0, -145.0), 120, 4, 2, "twin_fang_blades")
		"respite":
			var cf := CampfireScene.instantiate()
			cf.global_position = room.global_position + Vector2(0.0, -20.0)
			if "bonfire_name" in cf:
				cf.bonfire_name = "Wilds Sanctuary Waystone"
			room.add_child(cf)
			var lyraen := Node2D.new()
			lyraen.set_script(HubNpcScript)
			lyraen.npc_name = "Lyraen"
			lyraen.npc_role = "firekeeper"
			lyraen.role_title = "WAYKEEPER"
			lyraen.texture_path = "res://assets/textures/npc_firekeeper.png"
			lyraen.global_position = room.global_position + Vector2(-64.0, -34.0)
			room.add_child(lyraen)
			_spawn_run_chest(room, room.global_position + Vector2(72.0, -32.0), 75, 2, 2, "")
		"boss":
			var giant := CharacterBody2D.new()
			giant.name = "MossboundGiant"
			giant.set_script(GiantBossScript)
			giant.global_position = room.global_position + Vector2(0.0, -85.0)
			room.add_child(giant)
			_track_run_enemy(giant, "boss_bram", 380, 260, true)


func _spawn_run_scene_enemy(room: Node2D, sc: PackedScene, pos: Vector2, tag: String, xp_v: int, gold_v: int) -> void:
	var e := sc.instantiate() as Node2D
	e.global_position = pos
	room.add_child(e)
	_track_run_enemy(e, tag, xp_v, gold_v, false)


func _spawn_run_special(room: Node2D, arch: String, pos: Vector2, tag: String, xp_v: int, gold_v: int) -> void:
	var e := CharacterBody2D.new()
	e.set_script(EnemySpecialScript)
	e.archetype = arch
	e.global_position = pos
	room.add_child(e)
	_track_run_enemy(e, tag, xp_v, gold_v, false)


func _spawn_run_chest(room: Node2D, pos: Vector2, gold_v: int, ore_v: int, ember_v: int, wpn_id: String) -> void:
	var chest := ChestScene.instantiate()
	chest.global_position = pos
	chest.gold_reward = gold_v
	chest.ore_reward = ore_v
	chest.ember_reward = ember_v
	chest.weapon_reward_id = wpn_id
	room.add_child(chest)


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
		if _active_room_node != null and is_instance_valid(_active_room_node) and not is_bram:
			var dx := Node2D.new()
			dx.set_script(WorldDropScript)
			dx.drop_kind = "xp"
			dx.amount = xp_v
			dx.global_position = enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN
			_active_room_node.add_child(dx)
			var dc := Node2D.new()
			dc.set_script(WorldDropScript)
			dc.drop_kind = "coin"
			dc.amount = gold_v
			dc.global_position = (enemy.global_position if is_instance_valid(enemy) else RUN_ORIGIN) + Vector2(6.0, 0.0)
			_active_room_node.add_child(dc)

	_active_enemies.erase(enemy)
	if is_bram:
		bram_defeated_in_run.emit()
		if world != null:
			var cs2: Node = world.get_node_or_null("CutscenePlayer")
			if cs2 != null and cs2.has_method("play_cutscene"):
				cs2.play_cutscene("act1_victory")
	_check_room_clear()


func _check_room_clear() -> void:
	if _room_cleared_flag:
		return
	var alive: int = 0
	for e in _active_enemies:
		if e != null and is_instance_valid(e):
			var hc := e.get_node_or_null("HealthComponent")
			if hc == null or (not hc.has_method("is_dead")) or (not hc.is_dead()):
				alive += 1
	if alive <= 0:
		_room_cleared_flag = true
		rooms_cleared += 1
		if _active_room_node != null and is_instance_valid(_active_room_node):
			_active_room_node.set_doors_locked(false)
		var world := get_parent()
		if world != null:
			var hud := world.get_node_or_null("Hud")
			if hud != null and hud.has_method("show_toast"):
				hud.show_toast("ROOM CLEARED — CHOOSE AN EXIT!", Color(0.55, 1.0, 0.72, 1.0))


func on_hero_run_death(hero: Node2D) -> void:
	# Hades/Roboquest style: preserve permanent Renown, materials, affinity & quests, return safely to Haven!
	return_to_haven(hero, "FALLEN IN THE WILDS — RENOWN & MATERIALS KEPT", false)


func return_to_haven(hero: Node2D, banner_text: String, victory: bool) -> void:
	is_in_run = false
	current_room_idx = -1
	_clear_active_room()

	if hero != null and is_instance_valid(hero):
		hero.global_position = HAVEN_RETURN_POS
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

	var c_i: int = 0
	for comp in get_tree().get_nodes_in_group("companion"):
		var c2 := comp as Node2D
		if c2 != null and is_instance_valid(c2):
			c2.global_position = HAVEN_RETURN_POS + Vector2(-24.0 + float(c_i) * 24.0, 18.0)
			var chc := c2.get_node_or_null("HealthComponent")
			if chc != null and chc.has_method("reset_health"):
				chc.reset_health()
			c_i += 1

	var world := get_parent()
	if world != null:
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
