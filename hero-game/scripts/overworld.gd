extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")
const MarauderScene = preload("res://scenes/entities/enemy.tscn")
const ArcherScene = preload("res://scenes/entities/enemy_archer.tscn")
const ChargerScene = preload("res://scenes/entities/enemy_charger.tscn")
const BossScene = preload("res://scenes/entities/boss_enemy.tscn")
const ChestScene = preload("res://scenes/world/loot_chest.tscn")
const CampfireScene = preload("res://scenes/world/campfire.tscn")
const DestructibleScript = preload("res://scripts/world/destructible_prop.gd")
const InventoryManagerScript = preload("res://scripts/inventory_manager.gd")
const TomeMenuScript = preload("res://scripts/ui/tome_menu.gd")
const NpcDialogMenuScript = preload("res://scripts/ui/npc_dialog_menu.gd")
const HubNpcScript = preload("res://scripts/world/hub_npc.gd")
const EnemySpecialScript = preload("res://scripts/entities/enemy_special.gd")
const GiantBossScript = preload("res://scripts/entities/giant_boss.gd")
const StorageChestScript = preload("res://scripts/world/storage_chest.gd")
const WorldDropScript = preload("res://scripts/world/world_drop.gd")
const OrganicPathsScript = preload("res://scripts/world/organic_paths.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")
const MusicPlayerScript = preload("res://scripts/audio/music_player.gd")
const WardrobeMirrorScript = preload("res://scripts/world/wardrobe_mirror.gd")
const CustomizerMenuScript = preload("res://scripts/ui/customizer_menu.gd")
const DungeonRunManagerScript = preload("res://scripts/world/dungeon_run_manager.gd")
const ExpeditionGateScript = preload("res://scripts/world/expedition_gate.gd")
const TrainingDummyScript = preload("res://scripts/world/training_dummy.gd")
const PortraitDialogBoxScript = preload("res://scripts/ui/portrait_dialog_box.gd")
const CutscenePlayerScript = preload("res://scripts/ui/cutscene_player.gd")

var _current_biome: String = ""
var _ambient: Node2D = null
var _music: Node = null
var _wardrobe_layer: CanvasLayer = null
var _tagged_markers: Array[Dictionary] = [] # {marker, tag}

@onready var _hero: Node2D = $Hero
@onready var _hud: Node = $Hud
@onready var _prog: Node = $ProgressionManager
@onready var _quests: Node = $QuestManager


func _ready() -> void:
	y_sort_enabled = true

	# Keep ground & road layers behind Y-sorted actors and props
	for gname in ["VerdantGround", "AshenGround", "CryptGround"]:
		var gnode := get_node_or_null(gname) as CanvasItem
		if gnode != null:
			gnode.z_index = -10

	TextureLoader.ensure_texture($VerdantGround, "res://assets/textures/ground_tile.png")
	TextureLoader.ensure_texture($AshenGround, "res://assets/textures/ashen_tile.png")
	TextureLoader.ensure_texture($CryptGround, "res://assets/textures/crypt_tile.png")

	_upgrade_roads_to_textured()
	_setup_gungeon_bloom()
	_setup_inventory_systems()

	_music = Node.new()
	_music.name = "MusicPlayer"
	_music.set_script(MusicPlayerScript)
	add_child(_music)
	_music.play_track("haven")

	_ambient = Node2D.new()
	_ambient.name = "AmbientProps"
	_ambient.set_script(AmbientPropsScript)
	add_child(_ambient)

	if _quests != null and _quests.has_signal("quests_changed"):
		_quests.quests_changed.connect(_refresh_enemy_quest_markers)

	call_deferred("_populate_world")


func _upgrade_roads_to_textured() -> void:
	for rname in ["HavenPlaza", "EastRoad", "CryptRoad", "WestLinkRoad"]:
		var old_rect := get_node_or_null(rname) as CanvasItem
		if old_rect != null:
			old_rect.visible = false
	var organic_paths := Node2D.new()
	organic_paths.name = "OrganicPaths"
	organic_paths.set_script(OrganicPathsScript)
	add_child(organic_paths)


func _process(_delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var biome := _get_biome_at(_hero.global_position)
	if biome != _current_biome:
		_current_biome = biome
		if _hud != null and _hud.has_method("show_biome_banner"):
			_hud.show_biome_banner(biome)
	_update_location_music()


func _get_biome_at(pos: Vector2) -> String:
	if pos.x > 280.0:
		return "Scorched Barrens"
	if pos.x < -240.0 and pos.y < -180.0:
		return "Sunken Crypt"
	if pos.y > 270.0 and absf(pos.x) < 220.0:
		return "Mossbound Glade"
	return "Verdant Wilds"


func _populate_world() -> void:
	_setup_bonfires_and_hub_npcs()
	_populate_scenery()
	_spawn_destructibles()

	# Spawn all 5 varied enemy types (respawnable at bonfires, Elden Ring style)
	respawn_overworld_enemies()

	# --- LOOT CHESTS ---
	_spawn_chest(Vector2(-150, 110), 60, 2, 1, "")
	_spawn_chest(Vector2(660, -210), 85, 3, 1, "claymore")
	_spawn_chest(Vector2(-680, -280), 95, 2, 2, "runed_blade")

	# --- MINI-BOSS (Eastern Crossroads Ruins) ---
	_spawn_special_enemy("miniboss", Vector2(215, 165), "miniboss", 145, 110, 1.0, 0.85, false)

	# --- BOSSES ---
	# 1) Custom Boss: Bram, the Mossbound Giant (Southern Glade Ruins)
	var giant := CharacterBody2D.new()
	giant.name = "MossboundGiant"
	giant.set_script(GiantBossScript)
	giant.global_position = Vector2(-60, 390)
	add_child(giant)

	# 2) Ashen Wastes Field Boss: Cinder Knight
	_spawn_boss(Vector2(590, 130), "Cinder Knight", "boss_cinder", "res://assets/textures/boss_cinder.png", Color(1.0, 0.48, 0.2, 1.0), 380, 240, 175)

	# 3) Sunken Crypt Dungeon Boss: Dread Warden
	_spawn_boss(Vector2(-520, -470), "Dread Warden", "boss_warden", "res://assets/textures/boss_warden.png", Color(0.35, 0.88, 1.0, 1.0), 440, 300, 220)

	# Haven Hamlet Wardrobe Mirror for re-customizing Hero & Partner anytime
	var mirror := Node2D.new()
	mirror.name = "WardrobeMirror"
	mirror.set_script(WardrobeMirrorScript)
	mirror.global_position = Vector2(-68, -42)
	add_child(mirror)

	# Act 1 Roguelite Expedition Manager + Haven North Gate + Training Yard Dummy
	var run_mgr := Node2D.new()
	run_mgr.name = "DungeonRunManager"
	run_mgr.set_script(DungeonRunManagerScript)
	add_child(run_mgr)

	var exp_gate := Node2D.new()
	exp_gate.name = "ExpeditionGate"
	exp_gate.set_script(ExpeditionGateScript)
	exp_gate.global_position = Vector2(0, -142)
	add_child(exp_gate)

	var dummy := StaticBody2D.new()
	dummy.name = "TrainingDummy"
	dummy.set_script(TrainingDummyScript)
	dummy.global_position = Vector2(118, 42)
	add_child(dummy)

	_refresh_enemy_quest_markers()
	if SaveManager.has_loaded_state:
		SaveManager.apply_to_world(self)
	elif SaveManager.pending_new_game:
		SaveManager.apply_to_world(self)
		SaveManager.pending_new_game = false
		SaveManager.save_world_state(self)
	call_deferred("apply_saved_appearances")
	call_deferred("_maybe_play_opening_cutscene")


func _update_location_music() -> void:
	if _music == null or _hero == null or not is_instance_valid(_hero):
		return
	var run_mgr := get_node_or_null("DungeonRunManager")
	if run_mgr != null and "is_in_run" in run_mgr and bool(run_mgr.is_in_run):
		return
	var near_boss := false
	for b in get_tree().get_nodes_in_group("boss"):
		var b2 := b as Node2D
		if b2 != null and is_instance_valid(b2) and b2.global_position.distance_to(_hero.global_position) < 220.0:
			near_boss = true
			break
	if near_boss:
		_music.play_track("boss")
	elif _hero.global_position.length() < 155.0:
		_music.play_track("haven")
	else:
		_music.play_track("wilds")


func apply_saved_appearances() -> void:
	if SaveManager.current_data.is_empty():
		return
	var ha_v: Variant = SaveManager.current_data.get("hero_appearance", {})
	if _hero != null and typeof(ha_v) == TYPE_DICTIONARY and _hero.has_method("apply_custom_appearance"):
		_hero.apply_custom_appearance(ha_v as Dictionary)
	var pa_v: Variant = SaveManager.current_data.get("partner_appearance", {})
	var pname := String(SaveManager.current_data.get("partner_name", "Aegis"))
	for comp in get_tree().get_nodes_in_group("companion"):
		if comp != null and is_instance_valid(comp) and "is_permanent" in comp and bool(comp.is_permanent):
			if typeof(pa_v) == TYPE_DICTIONARY and comp.has_method("apply_custom_appearance"):
				comp.apply_custom_appearance(pa_v as Dictionary)
			if "member_name" in comp:
				comp.member_name = pname


func open_wardrobe_customizer() -> void:
	if _wardrobe_layer != null and is_instance_valid(_wardrobe_layer):
		_wardrobe_layer.queue_free()
	_wardrobe_layer = CanvasLayer.new()
	_wardrobe_layer.layer = 29
	_wardrobe_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var cust := Control.new()
	cust.set_script(CustomizerMenuScript)
	cust.standalone_mode = false
	cust.customization_applied.connect(func() -> void:
		apply_saved_appearances()
		auto_save("WARDROBE")
		if _wardrobe_layer != null and is_instance_valid(_wardrobe_layer):
			_wardrobe_layer.queue_free()
			_wardrobe_layer = null
		get_tree().paused = false
	)
	_wardrobe_layer.add_child(cust)
	add_child(_wardrobe_layer)
	get_tree().paused = true


func auto_save(reason: String = "") -> void:
	var ok: bool = SaveManager.save_world_state(self)
	if ok and _hud != null and _hud.has_method("show_toast"):
		var label_txt: String = "SAVED (%s)" % reason if reason != "" else "GAME SAVED"
		_hud.show_toast(label_txt, Color(0.55, 0.96, 0.82, 1.0))


func _setup_bonfires_and_hub_npcs() -> void:
	var haven_cf: Node = get_node_or_null("HavenCampfire")
	if haven_cf != null and "bonfire_name" in haven_cf:
		haven_cf.bonfire_name = "Haven Hamlet Waystone"

	var ashen_cf: Node = get_node_or_null("AshenCampfire")
	if ashen_cf != null and "bonfire_name" in ashen_cf:
		ashen_cf.bonfire_name = "Scorched Outpost Waystone"

	# 3rd Waystone at Sunken Crypt Gate
	var crypt_cf := CampfireScene.instantiate()
	crypt_cf.name = "CryptCampfire"
	crypt_cf.global_position = Vector2(-430, -165)
	if "bonfire_name" in crypt_cf:
		crypt_cf.bonfire_name = "Sunken Crypt Waystone"
	add_child(crypt_cf)

	# Waykeeper (Leveling & Skill Tree NPC) stationed at EVERY Waystone
	_spawn_hub_npc("Lyraen", "firekeeper", "WAYKEEPER", "res://assets/textures/npc_firekeeper.png", Vector2(-32, -32))
	_spawn_hub_npc("Lyraen", "firekeeper", "WAYKEEPER", "res://assets/textures/npc_firekeeper.png", Vector2(384, -8))
	_spawn_hub_npc("Lyraen", "firekeeper", "WAYKEEPER", "res://assets/textures/npc_firekeeper.png", Vector2(-406, -172))

	# Haven Hamlet Hub NPCs (Blacksmith, Merchant, Guildmaster)
	_spawn_hub_npc("Borrak", "blacksmith", "BLACKSMITH", "res://assets/textures/npc_blacksmith.png", Vector2(-106, 20))
	_spawn_hub_npc("Maren", "merchant", "MERCHANT", "res://assets/textures/npc_merchant.png", Vector2(106, 20))
	_spawn_hub_npc("Guildmaster Vex", "guildmaster", "GUILDMASTER", "res://assets/textures/npc_guildmaster.png", Vector2(76, -24))
	var partner_nm: String = String(SaveManager.current_data.get("partner_name", "Aegis"))
	_spawn_hub_npc(partner_nm, "partner", "PARTNER", "res://assets/textures/hero.png", Vector2(-46, 12))


func _spawn_hub_npc(p_name: String, p_role: String, p_title: String, p_tex: String, pos: Vector2) -> void:
	var npc := Node2D.new()
	npc.set_script(HubNpcScript)
	npc.npc_name = p_name
	npc.npc_role = p_role
	npc.role_title = p_title
	npc.texture_path = p_tex
	npc.global_position = pos
	add_child(npc)


func respawn_overworld_enemies() -> void:
	# Elden Ring-style bonfire respawn: clear surviving non-boss foes and repopulate all 5 enemy archetypes
	for old_e in get_tree().get_nodes_in_group("respawnable_enemy"):
		if is_instance_valid(old_e):
			old_e.queue_free()

	# --- 1) VERDANT CROSSING (Starter Biome) ---
	_spawn_enemy(MarauderScene, Vector2(-130, 175), "raider", 35, 20, 0.6, 0.15)
	_spawn_enemy(MarauderScene, Vector2(45, 210), "raider", 35, 20, 0.6, 0.15)
	_spawn_enemy(ArcherScene, Vector2(140, 145), "raider", 40, 24, 0.3, 0.45)
	_spawn_enemy(MarauderScene, Vector2(-210, 40), "raider", 35, 20, 0.6, 0.15)
	_spawn_special_enemy("pyromancer", Vector2(-240, 195), "raider", 52, 32, 0.35, 0.65, true)
	_spawn_special_enemy("shieldbearer", Vector2(170, 55), "raider", 60, 36, 0.75, 0.3, true)

	# --- 2) ASHEN WASTES (East Biome) ---
	_spawn_enemy(ChargerScene, Vector2(440, -140), "charger", 65, 38, 0.85, 0.6)
	_spawn_enemy(ChargerScene, Vector2(470, 210), "charger", 65, 38, 0.85, 0.6)
	_spawn_enemy(ArcherScene, Vector2(540, -40), "raider", 45, 28, 0.3, 0.65)
	_spawn_special_enemy("pyromancer", Vector2(480, -20), "charger", 62, 40, 0.4, 0.8, true)
	_spawn_special_enemy("shieldbearer", Vector2(420, 80), "charger", 70, 42, 0.85, 0.45, true)

	# --- 3) SUNKEN CRYPT (North-West Side Dungeon) ---
	_spawn_enemy(MarauderScene, Vector2(-430, -270), "raider", 45, 28, 0.7, 0.3)
	_spawn_enemy(ArcherScene, Vector2(-590, -270), "raider", 45, 28, 0.35, 0.6)
	_spawn_enemy(ChargerScene, Vector2(-470, -360), "charger", 70, 42, 0.85, 0.7)
	_spawn_special_enemy("shieldbearer", Vector2(-525, -245), "raider", 75, 45, 0.85, 0.5, true)
	_spawn_special_enemy("pyromancer", Vector2(-565, -365), "raider", 68, 42, 0.4, 0.85, true)

	_refresh_enemy_quest_markers()


func _populate_scenery() -> void:
	if _ambient == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	# --- HAVEN HAMLET HUB STRUCTURES & PROPS ---
	_ambient.spawn_static_prop(self, Vector2(-132, -88), "res://assets/textures/house_cottage.png", 18.0, -16.0, 14.0)
	_ambient.spawn_static_prop(self, Vector2(138, -88), "res://assets/textures/house_cottage.png", 18.0, -16.0, 14.0)
	_ambient.spawn_static_prop(self, Vector2(-128, 12), "res://assets/textures/forge_smithy.png", 14.0, -10.0, 10.0)
	_ambient.spawn_static_prop(self, Vector2(128, 12), "res://assets/textures/market_stall.png", 14.0, -10.0, 10.0)

	# Wood fences framing Haven Hamlet
	for fp in [Vector2(-152, -35), Vector2(152, -35), Vector2(-96, 58), Vector2(96, 58)]:
		_ambient.spawn_static_prop(self, fp, "res://assets/textures/wood_fence.png", 8.0, -3.0, 4.0)

	# Lantern posts along Haven Plaza, roads & bonfire outposts
	for lp in [Vector2(-72, -16), Vector2(72, -16), Vector2(165, -24), Vector2(-395, -165), Vector2(335, -16)]:
		_ambient.spawn_static_prop(self, lp, "res://assets/textures/lantern_post.png", 4.0, -8.0, 3.5)

	# Ancient ruin arches framing Sunken Crypt & Southern Mossbound Glade
	_ambient.spawn_static_prop(self, Vector2(-510, -195), "res://assets/textures/ruin_arch.png", 14.0, -12.0, 10.0)
	_ambient.spawn_static_prop(self, Vector2(-60, 290), "res://assets/textures/ruin_arch.png", 14.0, -12.0, 10.0)

	# Crossroads signpost & braziers at Haven edge
	_ambient.spawn_static_prop(self, Vector2(96, -26), "res://assets/textures/signpost.png", 4.5, -5.0, 4.0)
	_ambient.spawn_brazier(self, Vector2(-92, -48), 0.4)
	_ambient.spawn_brazier(self, Vector2(92, -48), 2.1)

	# Verdant Crossing oak trees & mossy boulders
	var oak_positions := [
		Vector2(-190, -110), Vector2(-120, -145), Vector2(40, -135), Vector2(185, -110),
		Vector2(215, 75), Vector2(-240, 145), Vector2(-170, 310), Vector2(165, 270),
		Vector2(-320, 80), Vector2(-420, 140), Vector2(120, -240), Vector2(-90, -260),
		Vector2(70, 355), Vector2(-195, 420),
	]
	for p in oak_positions:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/tree_oak.png", 9.0, -11.0, 7.0)

	var moss_rocks := [
		Vector2(-80, 105), Vector2(125, 65), Vector2(-180, 220), Vector2(210, -45), Vector2(-360, -60),
		Vector2(-145, 365), Vector2(45, 425),
	]
	for p in moss_rocks:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/rock_moss.png", 6.0, -4.0, 5.5)

	# Swaying grass tufts in Verdant Crossing
	for i in range(44):
		var gx := rng.randf_range(-340.0, 255.0)
		var gy := rng.randf_range(-160.0, 420.0)
		if absf(gx) < 120.0 and absf(gy) < 76.0:
			continue
		if absf(gy) < 22.0:
			continue
		_ambient.spawn_sway_foliage(self, Vector2(gx, gy), "res://assets/textures/grass_tuft.png", float(i) * 0.45, 0.16)

	# Ashen Wastes dead trees, basalt rocks, braziers & swaying reeds
	var dead_trees := [
		Vector2(340, -170), Vector2(520, -220), Vector2(680, -80), Vector2(360, 190), Vector2(640, 280),
	]
	for p in dead_trees:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/tree_dead.png", 8.0, -10.0, 6.5)

	var ash_rocks := [
		Vector2(330, -80), Vector2(490, 70), Vector2(630, -150), Vector2(540, 240),
	]
	for p in ash_rocks:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/rock_ash.png", 6.5, -4.0, 5.5)

	_ambient.spawn_brazier(self, Vector2(342, -26), 1.0)
	_ambient.spawn_brazier(self, Vector2(540, 95), 2.7)

	for i in range(26):
		var ax := rng.randf_range(305.0, 740.0)
		var ay := rng.randf_range(-380.0, 380.0)
		if absf(ay) < 22.0 and ax < 440.0:
			continue
		_ambient.spawn_sway_foliage(self, Vector2(ax, ay), "res://assets/textures/ashen_reed.png", float(i) * 0.52, 0.14)

	# Sunken Crypt pillars & glowing gate braziers
	var crypt_pillars := [
		Vector2(-585, -240), Vector2(-435, -240),
		Vector2(-630, -390), Vector2(-410, -390),
		Vector2(-630, -510), Vector2(-410, -510),
	]
	for p in crypt_pillars:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/ruin_pillar.png", 6.5, -10.0, 6.0)

	_ambient.spawn_brazier(self, Vector2(-558, -175), 0.8)
	_ambient.spawn_brazier(self, Vector2(-462, -175), 2.4)
	_ambient.spawn_brazier(self, Vector2(-575, -465), 1.5)
	_ambient.spawn_brazier(self, Vector2(-465, -465), 3.1)

	# Organic ground decals (wildflowers, moss patches, pebbles, ash cracks, crypt moss)
	_scatter_ground_decals(rng)


func _scatter_ground_decals(rng: RandomNumberGenerator) -> void:
	var verdant_decals: Array[String] = [
		"res://assets/textures/decals/wildflowers.png",
		"res://assets/textures/decals/moss_patch.png",
		"res://assets/textures/decals/pebble_cluster.png",
	]
	for _i in range(42):
		var dx := rng.randf_range(-340.0, 260.0)
		var dy := rng.randf_range(-190.0, 440.0)
		var path: String = verdant_decals[rng.randi() % verdant_decals.size()]
		_spawn_ground_decal(Vector2(dx, dy), path, rng.randf_range(0.76, 0.96), rng.randf() < 0.5)

	for _j in range(26):
		var ax := rng.randf_range(295.0, 745.0)
		var ay := rng.randf_range(-380.0, 380.0)
		var path: String = "res://assets/textures/decals/ash_cracks.png" if rng.randf() < 0.72 else "res://assets/textures/decals/pebble_cluster.png"
		_spawn_ground_decal(Vector2(ax, ay), path, rng.randf_range(0.68, 0.90), rng.randf() < 0.5)

	for _k in range(22):
		var cx := rng.randf_range(-710.0, -300.0)
		var cy := rng.randf_range(-540.0, -210.0)
		var path: String = "res://assets/textures/decals/crypt_moss.png" if rng.randf() < 0.72 else "res://assets/textures/decals/pebble_cluster.png"
		_spawn_ground_decal(Vector2(cx, cy), path, rng.randf_range(0.72, 0.92), rng.randf() < 0.5)


func _spawn_ground_decal(pos: Vector2, tex_path: String, alpha: float, flip_h_val: bool) -> void:
	var tex: Texture2D = TextureLoader.load_tex(tex_path)
	if tex == null:
		return
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = pos
	sp.flip_h = flip_h_val
	sp.modulate = Color(1.0, 1.0, 1.0, alpha)
	sp.z_index = -8
	add_child(sp)


func _attach_enemy_quest_marker(enemy: Node2D, tag: String) -> void:
	var m := Node2D.new()
	m.set_script(QuestMarkerScript)
	m.marker_kind = "target"
	m.position = Vector2(0, -10)
	m.visible = false
	enemy.add_child(m)
	_tagged_markers.append({"marker": m, "tag": tag})


func _refresh_enemy_quest_markers() -> void:
	if _quests == null or not _quests.has_method("is_tag_active"):
		return
	var alive: Array[Dictionary] = []
	for item in _tagged_markers:
		var m: Node2D = item["marker"]
		if m != null and is_instance_valid(m):
			m.visible = _quests.is_tag_active(item["tag"])
			alive.append(item)
	_tagged_markers = alive


func _spawn_enemy(scene: PackedScene, pos: Vector2, tag: String, xp_val: int, gold_val: int, ore_ch: float, ember_ch: float) -> void:
	var enemy := scene.instantiate()
	enemy.global_position = pos
	enemy.add_to_group("respawnable_enemy")
	add_child(enemy)
	_attach_enemy_quest_marker(enemy, tag)
	_connect_enemy_drops(enemy, pos, tag, xp_val, gold_val, ore_ch, ember_ch)


func _spawn_special_enemy(arch: String, pos: Vector2, tag: String, xp_val: int, gold_val: int, ore_ch: float, ember_ch: float, respawnable: bool) -> void:
	var enemy := CharacterBody2D.new()
	enemy.set_script(EnemySpecialScript)
	enemy.archetype = arch
	enemy.global_position = pos
	if respawnable:
		enemy.add_to_group("respawnable_enemy")
	add_child(enemy)
	_attach_enemy_quest_marker(enemy, tag)
	_connect_enemy_drops(enemy, pos, tag, xp_val, gold_val, ore_ch, ember_ch)


func _connect_enemy_drops(enemy: Node2D, pos: Vector2, tag: String, xp_val: int, gold_val: int, ore_ch: float, ember_ch: float) -> void:
	var hc: Node = enemy.get_node_or_null("HealthComponent")
	if hc != null and hc.has_signal("died"):
		hc.died.connect(func() -> void:
			var ore := 1 if randf() <= ore_ch else 0
			var ember := 1 if randf() <= ember_ch else 0
			var drop_pos := enemy.global_position if is_instance_valid(enemy) else pos
			_spawn_world_drop(drop_pos, "xp", "", 1, xp_val)
			_spawn_world_drop(drop_pos, "coin", "", 1, gold_val)
			if randf() < 0.35:
				_spawn_world_drop(drop_pos, "item", "iron_arrow" if randf() < 0.5 else "steel_bolt", 6, 0)
			if _prog != null and (ore > 0 or ember > 0) and _prog.has_method("grant_rewards"):
				_prog.grant_rewards(0, 0, ore, ember, drop_pos)
			if _quests != null and _quests.has_method("record_kill"):
				_quests.record_kill(tag)
		)


func _spawn_boss(pos: Vector2, b_name: String, b_tag: String, tex_path: String, col: Color, max_hp: int, xp_val: int, gold_val: int) -> void:
	var boss := BossScene.instantiate()
	boss.global_position = pos
	boss.boss_name = b_name
	boss.boss_tag = b_tag
	boss.texture_path = tex_path
	boss.accent_color = col
	boss.boss_max_hp = max_hp
	boss.xp_reward = xp_val
	boss.gold_reward = gold_val
	add_child(boss)
	_attach_enemy_quest_marker(boss, b_tag)


func _spawn_chest(pos: Vector2, gold_val: int, ore_val: int, ember_val: int, weapon_id: String) -> void:
	var chest := ChestScene.instantiate()
	chest.global_position = pos
	chest.gold_reward = gold_val
	chest.ore_reward = ore_val
	chest.ember_reward = ember_val
	chest.weapon_reward_id = weapon_id
	add_child(chest)


func _spawn_destructibles() -> void:
	var spots := [
		[Vector2(-88, 34), "crate", 4],
		[Vector2(-74, 40), "barrel", 3],
		[Vector2(86, 36), "barrel", 4],
		[Vector2(98, 28), "crate", 5],
		[Vector2(180, -28), "crate", 4],
		[Vector2(290, 24), "barrel", 5],
		[Vector2(-468, -222), "crate", 6],
		[Vector2(-556, -222), "barrel", 6],
		[Vector2(-650, -310), "crate", 7],
		[Vector2(-385, -310), "barrel", 7],
	]
	for s in spots:
		var prop := StaticBody2D.new()
		prop.set_script(DestructibleScript)
		prop.prop_kind = s[1]
		prop.gold_drop = s[2]
		prop.global_position = s[0]
		add_child(prop)


func _setup_gungeon_bloom() -> void:
	var we := WorldEnvironment.new()
	we.name = "GungeonBloomEnv"
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_bloom = 0.22
	env.glow_intensity = 0.78
	env.glow_hdr_threshold = 0.96
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	we.environment = env
	add_child(we)


func _setup_inventory_systems() -> void:
	if get_node_or_null("InventoryManager") == null:
		var im := Node.new()
		im.name = "InventoryManager"
		im.set_script(InventoryManagerScript)
		add_child(im)
	if get_node_or_null("TomeMenu") == null:
		var tome := CanvasLayer.new()
		tome.name = "TomeMenu"
		tome.set_script(TomeMenuScript)
		add_child(tome)
	if get_node_or_null("NpcDialogMenu") == null:
		var ndm := CanvasLayer.new()
		ndm.name = "NpcDialogMenu"
		ndm.set_script(NpcDialogMenuScript)
		add_child(ndm)
	if get_node_or_null("PortraitDialogBox") == null:
		var pbox := CanvasLayer.new()
		pbox.name = "PortraitDialogBox"
		pbox.set_script(PortraitDialogBoxScript)
		add_child(pbox)
	if get_node_or_null("CutscenePlayer") == null:
		var csp := CanvasLayer.new()
		csp.name = "CutscenePlayer"
		csp.set_script(CutscenePlayerScript)
		add_child(csp)
	# Retire legacy RpgMenu node if present in scene
	var legacy_rpg := get_node_or_null("RpgMenu")
	if legacy_rpg != null:
		legacy_rpg.visible = false
		legacy_rpg.set_process_input(false)
	# Haven Storage Chest pre-stocked with sample weapons, armor sets, ammo & coins
	var hub_chest := Node2D.new()
	hub_chest.name = "HavenStorageChest"
	hub_chest.set_script(StorageChestScript)
	hub_chest.chest_title = "HAVEN STORAGE CHEST"
	hub_chest.use_hub_chest = true
	hub_chest.global_position = Vector2(-24, 30)
	add_child(hub_chest)


func _spawn_world_drop(pos: Vector2, kind: String, item_id: String, qty: int, amount: int) -> void:
	var d := Node2D.new()
	d.set_script(WorldDropScript)
	d.drop_kind = kind
	d.item_id = item_id
	d.qty = qty
	d.amount = amount
	d.global_position = pos
	add_child(d)


func _maybe_play_opening_cutscene() -> void:
	var cs: Node = get_node_or_null("CutscenePlayer")
	if cs != null and cs.has_method("play_cutscene"):
		cs.play_cutscene("opening_arrival")
