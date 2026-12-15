extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var chest_title: String = "HAVEN STORAGE CHEST"
var use_hub_chest: bool = true
var custom_slots: Array[Dictionary] = []
var interact_range: float = 34.0

var _sprite: Sprite2D = null
var _prompt: Label = null
var _hero_in_range: bool = false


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
	_prompt.position = Vector2(-54, -22)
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


func _process(_delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		_hero_in_range = false
		_prompt.visible = false
		return
	var hero := players[0] as Node2D
	_hero_in_range = (hero != null and is_instance_valid(hero) and global_position.distance_to(hero.global_position) <= interact_range)
	_prompt.visible = _hero_in_range


func _unhandled_input(event: InputEvent) -> void:
	if not _hero_in_range:
		return
	if event.is_action_pressed("interact"):
		var world := get_parent()
		if world == null:
			return
		var inv_menu := world.get_node_or_null("InventoryMenu")
		var inv_mgr := world.get_node_or_null("InventoryManager")
		if inv_menu != null and inv_mgr != null and inv_menu.has_method("open_with_chest"):
			SfxPlayer.play(self, "chest", 0.04)
			var arr: Array[Dictionary] = inv_mgr.hub_chest if use_hub_chest else custom_slots
			inv_menu.open_with_chest(chest_title, arr)
			get_viewport().set_input_as_handled()
