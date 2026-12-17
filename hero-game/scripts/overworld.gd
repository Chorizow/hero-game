extends Node2D

# Haven Hamlet — Compact, Safe, Monster-Free Fantasy Sanctuary Hub.
# All combat, mini-bosses, and Act 1 Boss (Bram) runs launch cleanly through
# the North Expedition Gate into elevated 3/4 roguelite rooms.

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")
const DestructibleScript = preload("res://scripts/world/destructible_prop.gd")
const InventoryManagerScript = preload("res://scripts/inventory_manager.gd")
const TomeMenuScript = preload("res://scripts/ui/tome_menu.gd")
const NpcDialogMenuScript = preload("res://scripts/ui/npc_dialog_menu.gd")
const HubNpcScript = preload("res://scripts/world/hub_npc.gd")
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
const HavenWallVisualScript = preload("res://scripts/world/haven_wall_visual.gd")
const GameOverMenuScript = preload("res://scripts/ui/game_over_menu.gd")
const HavenGuideScript = preload("res://scripts/world/haven_guide.gd")
const WeaponPedestalScript = preload("res://scripts/world/weapon_pedestal.gd")

const HUB_HALF_W: float = 200.0
const HUB_HALF_H: float = 152.0

var _current_biome: String = ""
var _ambient = null
var _music = null
var _wardrobe_layer: CanvasLayer = null
var _ambient_light: CanvasModulate = null

@onready var _hero = $Hero
@onready var _hud = $Hud
@onready var _prog: Node = $ProgressionManager
@onready var _quests: Node = $QuestManager


func _ready() -> void:
	y_sort_enabled = true
	get_tree().set_auto_accept_quit(false)

	# Keep only Haven's verdant ground; hide old sprawling overworld biomes & distant campfires
	var vg := get_node_or_null("VerdantGround") as CanvasItem
	if vg != null:
		vg.z_index = -12
	for hide_name in ["AshenGround", "CryptGround", "AshenCampfire"]:
		var n := get_node_or_null(hide_name) as CanvasItem
		if n != null:
			n.visible = false
			if hide_name == "AshenCampfire":
				n.set_process(false)
				n.set_physics_process(false)
				n.position = Vector2(9999.0, 9999.0)

	TextureLoader.ensure_texture($VerdantGround, "res://assets/textures/ground_tile.png")

	_upgrade_roads_to_textured()
	_build_haven_sanctuary_walls()
	_setup_gungeon_bloom()
	_setup_torch_lighting()
	_setup_inventory_systems()

	_music = MusicPlayerScript.new()
	_music.name = "MusicPlayer"
	add_child(_music)
	_music.play_track("haven")

	_ambient = AmbientPropsScript.new()
	_ambient.name = "AmbientProps"
	add_child(_ambient)

	_play_slow_enter_transition()
	call_deferred("_populate_world")


func _play_slow_enter_transition() -> void:
	var veil_layer := CanvasLayer.new()
	veil_layer.name = "EnterTransitionLayer"
	veil_layer.layer = 96
	veil_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(veil_layer)
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.0, 0.0, 0.0, 1.0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil_layer.add_child(veil)
	var tw := veil_layer.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(0.22)
	tw.tween_property(veil, "color:a", 0.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.finished.connect(veil_layer.queue_free)


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().set_auto_accept_quit(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		SaveManager.save_world_state(self)
		get_tree().quit()


func _upgrade_roads_to_textured() -> void:
	for rname in ["HavenPlaza", "EastRoad", "CryptRoad", "WestLinkRoad"]:
		var old_rect := get_node_or_null(rname) as CanvasItem
		if old_rect != null:
			old_rect.visible = false
	var organic_paths = Node2D.new()
	organic_paths.name = "OrganicPaths"
	organic_paths.set_script(OrganicPathsScript)
	add_child(organic_paths)


func _build_haven_sanctuary_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "HavenSanctuaryWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var thick: float = 36.0
	var rects: Array[Rect2] = [
		Rect2(Vector2(-HUB_HALF_W - thick, -HUB_HALF_H - thick), Vector2(HUB_HALF_W * 2.0 + thick * 2.0, thick)),
		Rect2(Vector2(-HUB_HALF_W - thick, HUB_HALF_H), Vector2(HUB_HALF_W * 2.0 + thick * 2.0, thick)),
		Rect2(Vector2(-HUB_HALF_W - thick, -HUB_HALF_H), Vector2(thick, HUB_HALF_H * 2.0)),
		Rect2(Vector2(HUB_HALF_W, -HUB_HALF_H), Vector2(thick, HUB_HALF_H * 2.0)),
	]
	for wr in rects:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = wr.size
		cs.shape = sh
		cs.position = wr.position + wr.size * 0.5
		body.add_child(cs)

	var wall_vis = HavenWallVisualScript.new()
	wall_vis.name = "HavenWallVisual"
	wall_vis.half_w = HUB_HALF_W
	wall_vis.half_h = HUB_HALF_H
	add_child(wall_vis)


func _process(_delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var run_mgr := get_node_or_null("DungeonRunManager")
	if run_mgr != null and "is_in_run" in run_mgr and bool(run_mgr.is_in_run):
		return
	if _current_biome != "Haven Hamlet":
		_current_biome = "Haven Hamlet"
		if _hud != null and _hud.has_method("show_biome_banner"):
			_hud.show_biome_banner("Haven Hamlet — Safe Sanctuary")
	if _music != null and _music.has_method("play_track"):
		_music.play_track("haven")


func _populate_world() -> void:
	_setup_bonfires_and_hub_npcs()
	_build_ambient_workers()
	_populate_scenery()
	_spawn_destructibles()

	# Haven Hamlet Wardrobe Mirror for re-customizing Hero & Partner anytime
	var mirror = Node2D.new()
	mirror.name = "WardrobeMirror"
	mirror.set_script(WardrobeMirrorScript)
	mirror.global_position = Vector2(-72, -46)
	add_child(mirror)

	# Act 1 Roguelite Expedition Manager + Haven North Gate + Training Yard Dummy
	var run_mgr = Node2D.new()
	run_mgr.name = "DungeonRunManager"
	run_mgr.set_script(DungeonRunManagerScript)
	add_child(run_mgr)

	var exp_gate = Node2D.new()
	exp_gate.name = "ExpeditionGate"
	exp_gate.set_script(ExpeditionGateScript)
	exp_gate.global_position = Vector2(0, -130)
	add_child(exp_gate)

	# Starter weapons are now sold by Merchant Maren (Sword & Shield, Bow, Staff)

	var dummy := StaticBody2D.new()
	dummy.name = "TrainingDummy"
	dummy.set_script(TrainingDummyScript)
	dummy.global_position = Vector2(128, 46)
	add_child(dummy)

	if SaveManager.has_loaded_state:
		SaveManager.apply_to_world(self)
		var ar_v: Variant = SaveManager.current_data.get("active_run", {})
		if typeof(ar_v) == TYPE_DICTIONARY and bool((ar_v as Dictionary).get("is_in_run", false)):
			run_mgr.call_deferred("resume_saved_run", _hero, (ar_v as Dictionary).duplicate(true))
		elif _hero != null and (absf(_hero.global_position.x) > HUB_HALF_W - 18.0 or absf(_hero.global_position.y) > HUB_HALF_H - 18.0):
			_hero.global_position = Vector2(0.0, 20.0)
	elif SaveManager.pending_new_game:
		SaveManager.apply_to_world(self)
		SaveManager.pending_new_game = false
		SaveManager.save_world_state(self)
	call_deferred("apply_saved_appearances")
	call_deferred("_maybe_play_opening_cutscene")


func respawn_overworld_enemies() -> void:
	# Haven Hamlet is a 100% safe, monster-free sanctuary hub.
	pass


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
	_wardrobe_layer.name = "WardrobeLayer"
	_wardrobe_layer.layer = 29
	_wardrobe_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var cust = CustomizerMenuScript.new()
	cust.standalone_mode = false
	cust.customization_applied.connect(func() -> void:
		apply_saved_appearances()
		auto_save("WARDROBE")
		if _wardrobe_layer != null and is_instance_valid(_wardrobe_layer):
			_wardrobe_layer.queue_free()
			_wardrobe_layer = null
		get_tree().paused = false
	)
	var vp_sz := get_viewport().get_visible_rect().size
	cust.position = Vector2.ZERO
	cust.size = vp_sz if vp_sz.x >= 100.0 else Vector2(640.0, 360.0)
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

	# Safe Sanctuary NPCs stationed right at their profession stalls & halls
	# Positioned beside HavenCampfire (-56, -24) with clear breathing room so Lyraen is never blocked
	_spawn_hub_npc("Lyraen", "firekeeper", "WAYKEEPER", "res://assets/textures/npc_firekeeper.png", Vector2(-26, -28))
	_spawn_hub_npc("Elder Aldric", "guide", "HAVEN GUIDE", "res://assets/textures/npc_elder.png", Vector2(36, -10))
	_spawn_hub_npc("Borrak", "blacksmith", "BLACKSMITH", "res://assets/textures/npc_blacksmith.png", Vector2(-148, 42))
	_spawn_hub_npc("Maren", "merchant", "MERCHANT", "res://assets/textures/npc_merchant.png", Vector2(146, 32))
	_spawn_hub_npc("Guildmaster Vex", "guildmaster", "GUILDMASTER", "res://assets/textures/npc_guildmaster.png", Vector2(138, -72))


func _spawn_hub_npc(p_name: String, p_role: String, p_title: String, p_tex: String, pos: Vector2) -> void:
	var npc = HubNpcScript.new()
	npc.npc_name = p_name
	npc.npc_role = p_role
	npc.role_title = p_title
	npc.texture_path = p_tex
	npc.global_position = pos
	add_child(npc)


func _spawn_weapon_pedestal(wpn_id: String, off_id: String, lbl: String, pos: Vector2) -> void:
	var ped = WeaponPedestalScript.new()
	ped.weapon_id = wpn_id
	ped.offhand_id = off_id
	ped.label_text = lbl
	ped.global_position = pos
	add_child(ped)


func _populate_scenery() -> void:
	if _ambient == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	# Profession stalls & town buildings cleanly inside Haven's sanctuary walls (no wall clipping!)
	_ambient.spawn_static_prop(self, Vector2(-132, -74), "res://assets/textures/house_cottage.png", 26.0, -28.0, 22.0)
	_ambient.spawn_static_prop(self, Vector2(118, -76), "res://assets/textures/guild_hall.png", 30.0, -30.0, 26.0)
	_ambient.spawn_static_prop(self, Vector2(-136, 28), "res://assets/textures/forge_smithy.png", 26.0, -24.0, 22.0)
	_ambient.spawn_static_prop(self, Vector2(134, 22), "res://assets/textures/market_stall.png", 22.0, -20.0, 18.0)

	# Warm forge hearth & plaza braziers
	_ambient.spawn_brazier(self, Vector2(-106, 26), 1.1)
	_ambient.spawn_brazier(self, Vector2(106, 18), 2.5)
	_ambient.spawn_brazier(self, Vector2(-42, -118), 0.4)
	_ambient.spawn_brazier(self, Vector2(42, -118), 2.1)

	# Interior perimeter fences & warm glowing lantern posts (generous clearance from ±200, ±152 wall)
	for fp in [Vector2(-148, 92), Vector2(-88, 112), Vector2(88, 112), Vector2(148, 92)]:
		_ambient.spawn_static_prop(self, fp, "res://assets/textures/wood_fence.png", 8.0, -3.0, 4.0)
	var lp_idx: int = 0
	for lp in [Vector2(-68, -18), Vector2(68, -18), Vector2(-58, -104), Vector2(58, -104)]:
		_ambient.spawn_lantern_post(self, lp, float(lp_idx) * 1.35)
		lp_idx += 1

	_ambient.spawn_static_prop(self, Vector2(86, -66), "res://assets/textures/signpost.png", 4.5, -5.0, 4.0)

	for p in [Vector2(-116, 94), Vector2(64, 108), Vector2(160, 66)]:
		_ambient.spawn_static_prop(self, p, "res://assets/textures/rock_moss.png", 6.0, -4.0, 5.5)

	# Gruesome corrupted wasteland strictly outside Haven's sanctuary walls
	# (broken fortresses, dilapidated ruins, shattered watchtowers, dead gnarled trees, cut-off stumps)
	var outer_buildings: Array[Array] = [
		[Vector2(-304, -196), "res://assets/textures/broken_fortress.png", 34.0, -32.0, 26.0],
		[Vector2(304, -196), "res://assets/textures/broken_fortress.png", 34.0, -32.0, 26.0],
		[Vector2(-308, -16), "res://assets/textures/dilapidated_ruin.png", 26.0, -24.0, 20.0],
		[Vector2(308, -14), "res://assets/textures/dilapidated_ruin.png", 26.0, -24.0, 20.0],
		[Vector2(-296, 178), "res://assets/textures/broken_fortress.png", 34.0, -32.0, 26.0],
		[Vector2(296, 178), "res://assets/textures/dilapidated_ruin.png", 26.0, -24.0, 20.0],
		[Vector2(-150, -226), "res://assets/textures/watchtower_ruin.png", 18.0, -32.0, 16.0],
		[Vector2(154, -226), "res://assets/textures/watchtower_ruin.png", 18.0, -32.0, 16.0],
		[Vector2(-252, -110), "res://assets/textures/crumbling_wall.png", 16.0, -10.0, 12.0],
		[Vector2(252, -110), "res://assets/textures/crumbling_wall.png", 16.0, -10.0, 12.0],
		[Vector2(-252, 92), "res://assets/textures/crumbling_wall.png", 16.0, -10.0, 12.0],
		[Vector2(252, 92), "res://assets/textures/crumbling_wall.png", 16.0, -10.0, 12.0],
	]
	for ob in outer_buildings:
		_ambient.spawn_static_prop(self, ob[0] as Vector2, String(ob[1]), float(ob[2]), float(ob[3]), float(ob[4]))

	# Scorched dead gnarled trees & splintered cut-off stumps ringing the outside wasteland
	var sanctuary_buffer := Rect2(Vector2(-244.0, -202.0), Vector2(488.0, 404.0))
	for ring_i in range(44):
		var ang: float = (float(ring_i) / 44.0) * TAU + rng.randf_range(-0.04, 0.04)
		var rx: float = 258.0 + rng.randf_range(0.0, 115.0)
		var ry: float = 212.0 + rng.randf_range(0.0, 96.0)
		var pos := Vector2(cos(ang) * rx, sin(ang) * ry)
		if sanctuary_buffer.has_point(pos):
			continue
		if absf(pos.x) < 56.0 and pos.y < -150.0:
			continue
		if ring_i % 3 == 0:
			_ambient.spawn_static_prop(self, pos, "res://assets/textures/tree_stump.png", 8.0, -8.0, 6.0)
		else:
			_ambient.spawn_static_prop(self, pos, "res://assets/textures/tree_dead.png", 10.0, -26.0, 9.0)

	# Outer boulders & distant watchfire braziers (outside sanctuary buffer)
	for bpos in [Vector2(-258, -94), Vector2(262, -90), Vector2(-254, 102), Vector2(258, 108), Vector2(-152, 214), Vector2(152, 214)]:
		_ambient.spawn_static_prop(self, bpos, "res://assets/textures/boulder.png", 10.0, -8.0, 8.0)
	_ambient.spawn_brazier(self, Vector2(-252, -162), 0.9)
	_ambient.spawn_brazier(self, Vector2(252, -162), 1.8)

	# Swaying grass tufts & wildflowers inside Haven's grassy corners (well inside walls)
	for i in range(18):
		var gx := rng.randf_range(-168.0, 168.0)
		var gy := rng.randf_range(-116.0, 118.0)
		if absf(gx) < 92.0 and absf(gy) < 62.0:
			continue
		if absf(gx) < 32.0 and gy < 0.0:
			continue
		_ambient.spawn_sway_foliage(self, Vector2(gx, gy), "res://assets/textures/grass_tuft.png", float(i) * 0.45, 0.14)

	var decals: Array[String] = [
		"res://assets/textures/decals/wildflowers.png",
		"res://assets/textures/decals/moss_patch.png",
		"res://assets/textures/decals/pebble_cluster.png",
	]
	for _j in range(18):
		var dx := rng.randf_range(-164.0, 164.0)
		var dy := rng.randf_range(-114.0, 114.0)
		var path: String = decals[rng.randi() % decals.size()]
		_spawn_ground_decal(Vector2(dx, dy), path, rng.randf_range(0.76, 0.94), rng.randf() < 0.5)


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


func _spawn_destructibles() -> void:
	var spots := [
		[Vector2(-94, 48), "crate", 4],
		[Vector2(-80, 56), "barrel", 3],
		[Vector2(92, 54), "barrel", 4],
		[Vector2(104, 46), "crate", 5],
	]
	for s in spots:
		var prop = DestructibleScript.new()
		prop.prop_kind = s[1]
		prop.gold_drop = s[2]
		prop.global_position = s[0]
		add_child(prop)



func _setup_torch_lighting() -> void:
	_ambient_light = CanvasModulate.new()
	_ambient_light.name = "WorldAmbientLight"
	# Dragon's Dogma 2 moody overcast medieval daylight/twilight (lower harsh contrast, warm shadows)
	_ambient_light.color = Color(0.76, 0.73, 0.72, 1.0)
	add_child(_ambient_light)


func set_lighting_mode(in_dungeon: bool) -> void:
	if _ambient_light != null:
		_ambient_light.color = Color(0.42, 0.40, 0.46, 1.0) if in_dungeon else Color(0.76, 0.73, 0.72, 1.0)
	if _hero != null and _hero.has_method("set_torch_intensity"):
		if in_dungeon:
			_hero.set_torch_intensity(1.65, 2.05)
		else:
			_hero.set_torch_intensity(1.15, 1.65)


func _setup_gungeon_bloom() -> void:
	var we := WorldEnvironment.new()
	we.name = "GungeonBloomEnv"
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_bloom = 0.10
	env.glow_intensity = 0.42
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	we.environment = env
	add_child(we)


func _setup_inventory_systems() -> void:
	if get_node_or_null("InventoryManager") == null:
		var im = Node.new()
		im.name = "InventoryManager"
		im.set_script(InventoryManagerScript)
		add_child(im)
	if get_node_or_null("TomeMenu") == null:
		var tome = CanvasLayer.new()
		tome.name = "TomeMenu"
		tome.set_script(TomeMenuScript)
		add_child(tome)
	if get_node_or_null("NpcDialogMenu") == null:
		var ndm = CanvasLayer.new()
		ndm.name = "NpcDialogMenu"
		ndm.set_script(NpcDialogMenuScript)
		add_child(ndm)
	if get_node_or_null("PortraitDialogBox") == null:
		var pbox = CanvasLayer.new()
		pbox.name = "PortraitDialogBox"
		pbox.set_script(PortraitDialogBoxScript)
		add_child(pbox)
	if get_node_or_null("CutscenePlayer") == null:
		var csp = CanvasLayer.new()
		csp.name = "CutscenePlayer"
		csp.set_script(CutscenePlayerScript)
		add_child(csp)
	if get_node_or_null("GameOverMenu") == null:
		var gom = GameOverMenuScript.new()
		gom.name = "GameOverMenu"
		add_child(gom)
	if get_node_or_null("HavenGuide") == null:
		var hg = HavenGuideScript.new()
		hg.name = "HavenGuide"
		add_child(hg)
	var legacy_rpg := get_node_or_null("RpgMenu")
	if legacy_rpg != null:
		legacy_rpg.visible = false
		legacy_rpg.set_process_input(false)



func _maybe_play_opening_cutscene() -> void:
	var cs: Node = get_node_or_null("CutscenePlayer")
	if cs != null and cs.has_method("play_cutscene"):
		cs.play_cutscene("opening_arrival")


func _build_ambient_workers() -> void:
	var worker_script := load("res://scripts/world/ambient_worker.gd")
	if worker_script == null:
		return
	var defs := [
		{"role": "cook", "pts": [Vector2(-118, -56), Vector2(-92, -52), Vector2(-106, -34)]},
		{"role": "smith", "pts": [Vector2(-168, 66), Vector2(-132, 74), Vector2(-156, 86)]},
		{"role": "carrier", "pts": [Vector2(-96, 118), Vector2(-24, 124), Vector2(54, 118)]},
		{"role": "carrier", "pts": [Vector2(166, 68), Vector2(168, 108), Vector2(118, 116)]},
		{"role": "planner", "pts": [Vector2(92, -98), Vector2(114, -108), Vector2(78, -86)]},
		{"role": "scout", "pts": [Vector2(-164, -112), Vector2(-94, -118), Vector2(-132, -98)]},
	]
	for d in defs:
		var w = worker_script.new()
		var pts: Array[Vector2] = []
		for pt in (d["pts"] as Array):
			pts.append(pt as Vector2)
		w.set("role_kind", String(d["role"]))
		w.set("home_pos", pts[0])
		w.set("patrol_points", pts)
		w.global_position = pts[0]
		add_child(w)
