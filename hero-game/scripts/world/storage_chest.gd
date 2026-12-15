extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")

var chest_title: String = "HAVEN STORAGE CHEST"
var use_hub_chest: bool = true
var custom_slots: Array[Dictionary] = []
var interact_range: float = 36.0

var _sprite: Sprite2D = null
var _prompt: Label = null


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("loot_chest")

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, "res://assets/textures/storage_chest.png")
	_sprite.position = Vector2(0, -4)
	add_child(_sprite)

	_prompt = Label.new()
	_prompt.text = "[E] " + chest_title
	_prompt.position = Vector2(-56, -24)
	_prompt.size = Vector2(112, 10)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	_prompt.add_theme_font_size_override("font_size", 5)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48, 1.0))
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_prompt)
	add_child(_prompt)

	if not use_hub_chest and custom_slots.is_empty():
		for _i in range(20):
			custom_slots.append({})

	WorldShadow.attach(self, 8.5, 3.4, 5.0)


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_range


func interact() -> void:
	var world := get_parent()
	if world == null:
		return
	var inv_mgr: Node = world.get_node_or_null("InventoryManager")
	if inv_mgr == null:
		return
	var arr: Array[Dictionary] = inv_mgr.hub_chest if use_hub_chest else custom_slots
	var tome: Node = world.get_node_or_null("TomeMenu")
	if tome != null and tome.has_method("open_with_chest"):
		SfxPlayer.play(self, "chest", 0.04)
		tome.open_with_chest(chest_title, arr)
		return
	var inv_menu: Node = world.get_node_or_null("InventoryMenu")
	if inv_menu != null and inv_menu.has_method("open_with_chest"):
		SfxPlayer.play(self, "chest", 0.04)
		inv_menu.open_with_chest(chest_title, arr)


func _process(_delta: float) -> void:
	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)
