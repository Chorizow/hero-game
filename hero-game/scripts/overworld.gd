extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")
const MarauderScene = preload("res://scenes/entities/enemy.tscn")
const ArcherScene = preload("res://scenes/entities/enemy_archer.tscn")
const ChargerScene = preload("res://scenes/entities/enemy_charger.tscn")
const BossScene = preload("res://scenes/entities/boss_enemy.tscn")
const ChestScene = preload("res://scenes/world/loot_chest.tscn")
const DestructibleScript = preload("res://scripts/world/destructible_prop.gd")
const InventoryManagerScript = preload("res://scripts/inventory_manager.gd")
const InventoryMenuScript = preload("res://scripts/ui/inventory_menu.gd")
const StorageChestScript = preload("res://scripts/world/storage_chest.gd")
const WorldDropScript = preload("res://scripts/world/world_drop.gd")

var _current_biome: String = ""
var _ambient: Node2D = null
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

	_ambient = Node2D.new()
	_ambient.name = "AmbientProps"
	_ambient.set_script(AmbientPropsScript)
	add_child(_ambient)

	if _quests != null and _quests.has_signal("quests_changed"):
		_quests.quests_changed.connect(_refresh_enemy_quest_markers)

	call_deferred("_populate_world")


func _upgrade_roads_to_textured() -> void:
	var road_tex := TextureLoader.load_tex("res://assets/textures/road_tile.png")
	for rname in ["HavenPlaza", "EastRoad", "CryptRoad", "WestLinkRoad"]:
		var old_rect := get_node_or_null(rname) as ColorRect
		if old_rect == null:
			continue
		if road_tex != null:
			var tr := TextureRect.new()
			tr.name = rname + "Tex"
			tr.texture = road_tex
			tr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.stretch_mode = TextureRect.STRETCH_TILE
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.position = old_rect.position
			tr.size = old_rect.size
			tr.modulate = Color(0.95, 0.92, 0.86, 0.82)
			tr.z_index = -9
			add_child(tr)
			old_rect.visible = false
		else:
			old_rect.z_index = -9


func _process(_delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var biome := _get_biome_at(_hero.global_position)
	if biome != _current_biome:
		_current_biome = biome
		if _hud != null and _hud.has_method("show_biome_banner"):
			_hud.show_biome_banner(biome)


func _get_biome_at(pos: Vector2) -> String:
	if pos.x > 280.0:
		return "Ashen Wastes"
	if pos.x < -240.0 and pos.y < -180.0:
		return "Sunken Crypt"
	return "Verdant Crossing"


func _populate_world() -> void:
	_populate_scenery()
	_spawn_destructibles()

	# --- VERDANT CROSSING (Starter Biome) ---
	_spawn_enemy(MarauderScene, Vector2(-130, 175), "raider", 35, 20, 0.6, 0.15)
	_spawn_enemy(MarauderScene, Vector2(45, 210), "raider", 35, 20, 0.6, 0.15)
	_spawn_enemy(ArcherScene, Vector2(140, 145), "raider", 40, 24, 0.3, 0.45)
	_spawn_enemy(MarauderScene, Vector2(-210, 40), "raider", 35, 20, 0.6, 0.15)
	_spawn_chest(Vector2(-150, 110), 60, 2, 1, "")

	# --- ASHEN WASTES (East Biome + Field Boss) ---
	_spawn_enemy(ChargerScene, Vector2(440, -140), "charger", 65, 38, 0.85, 0.6)
	_spawn_enemy(ChargerScene, Vector2(470, 210), "charger", 65, 38, 0.85, 0.6)
	_spawn_enemy(ArcherScene, Vector2(540, -40), "raider", 45, 28, 0.3, 0.65)
	_spawn_chest(Vector2(660, -210), 85, 3, 1, "claymore")
	_spawn_boss(Vector2(590, 130), "Cinder Knight", "boss_cinder", "res://assets/textures/boss_cinder.png", Color(1.0, 0.48, 0.2, 1.0), 380, 240, 175)

	# --- SUNKEN CRYPT (North-West Side Dungeon + Dungeon Boss) ---
	_spawn_enemy(MarauderScene, Vector2(-430, -270), "raider", 45, 28, 0.7, 0.3)
	_spawn_enemy(ArcherScene, Vector2(-590, -270), "raider", 45, 28, 0.35, 0.6)
	_spawn_enemy(ChargerScene, Vector2(-470, -360), "charger", 70, 42, 0.85, 0.7)
	_spawn_chest(Vector2(-680, -280), 95, 2, 2, "runed_blade")
	_spawn_boss(Vector2(-520, -470), "Dread Warden", "boss_warden", "res://assets/textures/boss_warden.png", Color(0.35, 0.88, 1.0, 1.0), 440, 300, 220)

	_refresh_enemy_quest_markers()


func _populate_scenery() -> void:
	if _ambient == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	# Crossroads signpost at Haven edge
	_ambient.spawn_static_prop(self, Vector2(96, -26), "res://assets/textures/signpost.png", 4.5, -5.0, 4.0)
	_ambient.spawn_brazier(self, Vector2(-92, -48), 0.4)
	_ambient.spawn_brazier(self, Vector2(92, -48), 2.1)

	# Verdant Crossing oak trees & mossy boulders
	var oak_positions := [
		Vector2(-190, -110), Vector2(-120, -145), Vector2(40, -135), Vector2(185, -110),
		Vector2(215, 75), Vector2(-240, 145), Vector2(-40, 290), Vector2(165, 270),
		Vector2(-320, 80), Vector2(-420, 140), Vector2(120, -240), Vector2(-90, -260),
	]
	for p in oak_positions:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/tree_oak.png", 9.0, -11.0, 7.0)

	var moss_rocks := [
		Vector2(-80, 105), Vector2(125, 65), Vector2(-180, 220), Vector2(210, -45), Vector2(-360, -60),
	]
	for p in moss_rocks:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/rock_moss.png", 6.0, -4.0, 5.5)

	# Swaying grass tufts in Verdant Crossing
	for i in range(44):
		var gx := rng.randf_range(-340.0, 255.0)
		var gy := rng.randf_range(-160.0, 420.0)
		if absf(gx) < 105.0 and absf(gy) < 68.0:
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
	add_child(enemy)
	_attach_enemy_quest_marker(enemy, tag)
	var hc := enemy.get_node_or_null("HealthComponent")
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
	if get_node_or_null("InventoryMenu") == null:
		var menu := CanvasLayer.new()
		menu.name = "InventoryMenu"
		menu.set_script(InventoryMenuScript)
		add_child(menu)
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
