extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

@export var interact_radius: float = 34.0
@export var bonfire_name: String = "Haven Hamlet"

var _flicker_time: float = 0.0
var _ember_timer: float = 0.0

@onready var _visual: Sprite2D = $Visual
@onready var _glow: ColorRect = $Glow
@onready var _prompt: Label = $PromptLabel


func _ready() -> void:
	TextureLoader.ensure_texture(_visual, "res://assets/textures/campfire.png")
	UiTheme.apply_to_control(_prompt)
	WorldShadow.attach(self, 7.5, 3.5, 5.5)
	_prompt.visible = false


func _process(delta: float) -> void:
	_flicker_time += delta * 7.8
	var pulse := 0.5 + 0.5 * sin(_flicker_time)
	if _glow != null:
		_glow.color.a = lerpf(0.16, 0.34, pulse)
	if _visual != null:
		var s := lerpf(0.96, 1.05, pulse)
		_visual.scale = Vector2(s, lerpf(0.95, 1.07, 1.0 - pulse))
		_visual.skew = sin(_flicker_time * 0.65) * 0.08

	_ember_timer += delta
	if _ember_timer >= 0.42:
		_ember_timer = 0.0
		if get_parent() != null:
			CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(randf_range(-3.0, 3.0), -4.0), Vector2.UP, Color(1.0, 0.62, 0.22, 0.85), 1, 0.5, 10.0, 20.0)

	var can_use := _is_hero_in_range() and not _has_nearby_downed_companion()
	if _prompt != null:
		_prompt.visible = can_use


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _is_hero_in_range() and not _has_nearby_downed_companion():
		var arena := get_parent()
		if arena != null:
			var menu := arena.get_node_or_null("CampfireMenu")
			if menu != null and menu.has_method("open_menu"):
				menu.open_menu(self)
				get_viewport().set_input_as_handled()


func _is_hero_in_range() -> bool:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return false
	var hero := players[0] as Node2D
	if hero == null:
		return false
	return global_position.distance_to(hero.global_position) <= interact_radius


func _has_nearby_downed_companion() -> bool:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return false
	var hero := players[0] as Node2D
	if hero == null:
		return false
	for comp in get_tree().get_nodes_in_group("companion"):
		if is_instance_valid(comp) and comp.has_method("is_down") and comp.is_down():
			if hero.global_position.distance_to((comp as Node2D).global_position) <= 28.0:
				return true
	return false
