extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const RadialGlowScript = preload("res://scripts/vfx/radial_glow.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

@export var interact_radius: float = 36.0
@export var bonfire_name: String = "Haven Hamlet"

var _flicker_time: float = 0.0
var _ember_timer: float = 0.0
var _radial_glow: Node2D = null
var _point_light: PointLight2D = null
var _prompt_key: Control = null
var _quest_marker: Node2D = null
var _has_interacted: bool = false

@onready var _visual: Sprite2D = $Visual
@onready var _glow: ColorRect = $Glow
@onready var _prompt: Label = $PromptLabel


func _ready() -> void:
	add_to_group("interactable")
	TextureLoader.ensure_texture(_visual, "res://assets/textures/campfire.png")
	WorldShadow.attach(self, 7.5, 3.5, 5.5)
	if _glow != null:
		_glow.visible = false

	# Subtle pulsing pixelized flame core
	_radial_glow = RadialGlowScript.new()
	_radial_glow.base_radius = 11.0
	_radial_glow.glow_color = Color(1.0, 0.58, 0.20, 0.36)
	_radial_glow.position = Vector2(0.0, -3.0)
	_radial_glow.z_index = -1
	add_child(_radial_glow)

	# Smooth radial gradient PointLight2D for warm atmospheric illumination
	_point_light = PointLight2D.new()
	_point_light.texture = AmbientPropsScript.get_smooth_light_texture()
	_point_light.color = Color(1.0, 0.68, 0.30, 1.0)
	_point_light.energy = 1.25
	_point_light.texture_scale = 1.85
	_point_light.blend_mode = Light2D.BLEND_MODE_ADD
	_point_light.position = Vector2(0.0, -5.0)
	add_child(_point_light)

	if _prompt != null:
		_prompt.visible = false
	_prompt_key = UiTheme.create_keycap_prompt(self, -24.0, "E", 48)
	_prompt_key.visible = false
	if not _is_in_dungeon_room():
		_has_interacted = SaveManager.is_hub_discovered("campfire_haven")
	_quest_marker = QuestMarkerScript.new()
	_quest_marker.position = Vector2(0.0, -28.0)
	add_child(_quest_marker)


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func _is_in_dungeon_room() -> bool:
	var p: Node = get_parent()
	return p != null and p.name == "DungeonActors"


func interact() -> void:
	_has_interacted = true
	if not _is_in_dungeon_room():
		SaveManager.mark_hub_discovered("campfire_haven")
	if _quest_marker != null:
		_quest_marker.visible = false
	var cur: Node = get_parent()
	while cur != null:
		var menu: Node = cur.get_node_or_null("CampfireMenu")
		if menu != null and menu.has_method("open_menu"):
			menu.open_menu(self)
			return
		cur = cur.get_parent()
	var cs: Node = get_tree().current_scene
	if cs != null:
		var menu2: Node = cs.get_node_or_null("CampfireMenu")
		if menu2 != null and menu2.has_method("open_menu"):
			menu2.open_menu(self)


func _process(delta: float) -> void:
	_flicker_time += delta * 7.8
	var pulse := 0.5 + 0.5 * sin(_flicker_time)
	var micro := sin(_flicker_time * 2.7) * 0.08
	if _radial_glow != null and _radial_glow.has_method("set_pulse"):
		_radial_glow.set_pulse(lerpf(0.24, 0.42, pulse))
	if _point_light != null and is_instance_valid(_point_light):
		_point_light.energy = lerpf(1.12, 1.42, pulse) + micro
		_point_light.texture_scale = lerpf(1.78, 1.94, pulse)
	if _visual != null:
		var s := lerpf(0.96, 1.05, pulse)
		_visual.scale = Vector2(s, lerpf(0.95, 1.07, 1.0 - pulse))
		_visual.skew = sin(_flicker_time * 0.65) * 0.08

	_ember_timer += delta
	if _ember_timer >= 0.42:
		_ember_timer = 0.0
		if get_parent() != null:
			CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(randf_range(-3.0, 3.0), -4.0), Vector2.UP, Color(1.0, 0.62, 0.22, 0.85), 1, 0.5, 10.0, 20.0)

	var focused: bool = InteractFocus.is_focused_target(self)
	if _prompt != null:
		_prompt.visible = false
	if _prompt_key != null:
		_prompt_key.visible = focused
	if _quest_marker != null:
		_quest_marker.visible = (not _has_interacted) and (not focused)
