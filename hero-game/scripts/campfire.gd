extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const RadialGlowScript = preload("res://scripts/vfx/radial_glow.gd")

@export var interact_radius: float = 36.0
@export var bonfire_name: String = "Haven Hamlet"

var _flicker_time: float = 0.0
var _ember_timer: float = 0.0
var _radial_glow: Node2D = null

@onready var _visual: Sprite2D = $Visual
@onready var _glow: ColorRect = $Glow
@onready var _prompt: Label = $PromptLabel


func _ready() -> void:
	add_to_group("interactable")
	TextureLoader.ensure_texture(_visual, "res://assets/textures/campfire.png")
	UiTheme.apply_to_control(_prompt)
	WorldShadow.attach(self, 7.5, 3.5, 5.5)
	if _glow != null:
		_glow.visible = false
	_radial_glow = Node2D.new()
	_radial_glow.set_script(RadialGlowScript)
	_radial_glow.base_radius = 30.0
	_radial_glow.glow_color = Color(1.0, 0.56, 0.18, 1.0)
	_radial_glow.position = Vector2(0.0, -3.0)
	_radial_glow.z_index = -1
	add_child(_radial_glow)
	_prompt.visible = false


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	var arena := get_parent()
	if arena != null:
		var menu: Node = arena.get_node_or_null("CampfireMenu")
		if menu != null and menu.has_method("open_menu"):
			menu.open_menu(self)


func _process(delta: float) -> void:
	_flicker_time += delta * 7.8
	var pulse := 0.5 + 0.5 * sin(_flicker_time)
	if _radial_glow != null and _radial_glow.has_method("set_pulse"):
		_radial_glow.set_pulse(lerpf(0.18, 0.34, pulse))
	if _visual != null:
		var s := lerpf(0.96, 1.05, pulse)
		_visual.scale = Vector2(s, lerpf(0.95, 1.07, 1.0 - pulse))
		_visual.skew = sin(_flicker_time * 0.65) * 0.08

	_ember_timer += delta
	if _ember_timer >= 0.42:
		_ember_timer = 0.0
		if get_parent() != null:
			CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(randf_range(-3.0, 3.0), -4.0), Vector2.UP, Color(1.0, 0.62, 0.22, 0.85), 1, 0.5, 10.0, 20.0)

	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)
