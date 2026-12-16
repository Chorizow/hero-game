extends Node2D

const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")

var interact_radius: float = 36.0
var _prompt: Control = null
var _sprite: Sprite2D = null
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	WorldShadow.attach(self, 8.5, 3.0, 5.0)

	_sprite = Sprite2D.new()
	_sprite.name = "MirrorSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, "res://assets/textures/wardrobe_mirror.png")
	_sprite.position = Vector2(0.0, -14.0)
	add_child(_sprite)

	UiTheme.create_world_tag(self, "WARDROBE", -36.0, Color(0.84, 0.94, 1.0, 1.0), false, 45)

	var prompt_tag: Dictionary = UiTheme.create_world_tag(self, "[E] CUSTOMIZE", -49.0, Color(1.0, 0.92, 0.45, 1.0), true, 48)
	_prompt = prompt_tag["root"] as Control
	_prompt.visible = false


func _process(delta: float) -> void:
	_anim_t += delta
	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	var world := get_parent()
	if world != null and world.has_method("open_wardrobe_customizer"):
		SfxPlayer.play(self, "click", 0.03)
		world.open_wardrobe_customizer()
