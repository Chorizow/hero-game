extends Node2D

const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

var interact_radius: float = 36.0
var _prompt: Control = null
var _marker: Node2D = null
var _interacted_once: bool = false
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

	_interacted_once = SaveManager.is_hub_discovered("wardrobe_mirror")
	_marker = Node2D.new()
	_marker.set_script(QuestMarkerScript)
	_marker.position = Vector2(0.0, -24.0)
	add_child(_marker)

	_prompt = UiTheme.create_keycap_prompt(self, -44.0, "E", 48)
	_prompt.visible = false


func _process(delta: float) -> void:
	_anim_t += delta
	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)
	if _marker != null:
		_marker.visible = (not _interacted_once) and (_prompt == null or not _prompt.visible)


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	_interacted_once = true
	SaveManager.mark_hub_discovered("wardrobe_mirror")
	if _marker != null:
		_marker.visible = false
	var world := get_parent()
	if world != null and world.has_method("open_wardrobe_customizer"):
		SfxPlayer.play(self, "click", 0.03)
		world.open_wardrobe_customizer()
