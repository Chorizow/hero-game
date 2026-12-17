extends Node2D

# Haven North Expedition Gate — 32-bit weathered ancient stonework ruin archway
# launching Act 1 Roguelite Expeditions into the corrupted Verdant Wilds.

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

var interact_radius: float = 58.0
var _prompt: Control = null
var _marker: Node2D = null
var _interacted_once: bool = false
var _hero: Node2D = null
var _sprite: Sprite2D = null
var _portal_light: PointLight2D = null
var _anim_t: float = 0.0
var _walk_cooldown: float = 0.8


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0
	WorldShadow.attach(self, 28.0, 8.0, 4.0)

	_sprite = Sprite2D.new()
	_sprite.name = "PortalSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, "res://assets/textures/expedition_gate.png")
	_sprite.position = Vector2(0.0, -22.0)
	add_child(_sprite)

	# Solid stone threshold collider so the player stands cleanly in front of the archway
	var body := StaticBody2D.new()
	body.name = "PortalCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(54.0, 14.0)
	cs.shape = sh
	cs.position = Vector2(0.0, -6.0)
	body.add_child(cs)
	add_child(body)

	_portal_light = PointLight2D.new()
	_portal_light.texture = CombatVfx.get_smooth_light_texture()
	_portal_light.color = Color(0.36, 0.78, 0.64, 1.0)
	_portal_light.energy = 0.95
	_portal_light.texture_scale = 1.35
	_portal_light.position = Vector2(0.0, -16.0)
	add_child(_portal_light)

	_interacted_once = SaveManager.is_hub_discovered("expedition_gate")
	_marker = Node2D.new()
	_marker.set_script(QuestMarkerScript)
	_marker.position = Vector2(0.0, -40.0)
	add_child(_marker)

	_prompt = UiTheme.create_keycap_prompt(self, -60.0, "E", 48)
	_prompt.visible = false


func can_interact() -> bool:
	var world := get_parent()
	var run_mgr: Node = world.get_node_or_null("DungeonRunManager") if world != null else null
	if run_mgr != null and "is_in_run" in run_mgr and bool(run_mgr.is_in_run):
		return false
	return true


func get_interact_radius() -> float:
	return interact_radius


func _process(delta: float) -> void:
	_anim_t += delta * 2.4
	if _walk_cooldown > 0.0:
		_walk_cooldown = maxf(0.0, _walk_cooldown - delta)
	if _portal_light != null:
		_portal_light.energy = 0.85 + 0.18 * sin(_anim_t * 2.0)

	if _hero == null or not is_instance_valid(_hero):
		var ps := get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			_hero = ps[0] as Node2D
	if _hero == null or not is_instance_valid(_hero):
		return

	if not can_interact():
		_prompt.visible = false
		_walk_cooldown = 1.1
		return

	var d_vec: Vector2 = _hero.global_position - global_position
	var best: Node = InteractFocus.get_best_interactable(get_tree(), _hero)
	_prompt.visible = (best == self or d_vec.length() <= interact_radius)
	if _marker != null:
		_marker.visible = (not _interacted_once) and not _prompt.visible


func interact() -> void:
	_interacted_once = true
	SaveManager.mark_hub_discovered("expedition_gate")
	if _marker != null:
		_marker.visible = false
	if can_interact():
		_enter_portal()


func _enter_portal() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var world := get_parent()
	if world == null:
		return
	var run_mgr := world.get_node_or_null("DungeonRunManager")
	if run_mgr != null and run_mgr.has_method("start_expedition"):
		_walk_cooldown = 1.5
		SfxPlayer.play(self, "skill", 0.02)
		run_mgr.start_expedition(_hero)
