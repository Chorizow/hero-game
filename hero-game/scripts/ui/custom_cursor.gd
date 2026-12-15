extends CanvasLayer

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")

var _sprite: Sprite2D = null
var _tex_combat: Texture2D = null
var _tex_pointer: Texture2D = null
var _tex_interact: Texture2D = null
var _current_mode: String = ""
var _pulse: float = 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tex_combat = TextureLoader.load_tex("res://assets/textures/icons/cursor_combat.png")
	_tex_pointer = TextureLoader.load_tex("res://assets/textures/icons/cursor_pointer.png")
	_tex_interact = TextureLoader.load_tex("res://assets/textures/icons/cursor_interact.png")

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.z_index = 100
	add_child(_sprite)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	_apply_mode("combat")


func _exit_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	_pulse += delta * 6.0
	var vp := get_viewport()
	if vp != null:
		_sprite.position = vp.get_mouse_position()

	var desired := "combat"
	if get_tree().paused:
		desired = "pointer"
	elif _is_mouse_near_interactable():
		desired = "interact"

	if desired != _current_mode:
		_apply_mode(desired)

	if _current_mode == "interact":
		var sc := 1.0 + 0.12 * sin(_pulse)
		_sprite.scale = Vector2(sc, sc)
	else:
		_sprite.scale = Vector2.ONE


func _apply_mode(mode: String) -> void:
	_current_mode = mode
	match mode:
		"pointer":
			_sprite.texture = _tex_pointer
			_sprite.centered = false
			_sprite.offset = Vector2(-1, -1)
		"interact":
			_sprite.texture = _tex_interact
			_sprite.centered = true
			_sprite.offset = Vector2.ZERO
		_:
			_sprite.texture = _tex_combat
			_sprite.centered = true
			_sprite.offset = Vector2.ZERO


func _is_mouse_near_interactable() -> bool:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return false
	var hero := players[0] as Node2D
	if hero == null or not is_instance_valid(hero):
		return false
	var mouse_world := hero.get_global_mouse_position()
	for grp in ["loot_chest", "interactable"]:
		for node in get_tree().get_nodes_in_group(grp):
			var n2 := node as Node2D
			if n2 != null and is_instance_valid(n2):
				if mouse_world.distance_to(n2.global_position) <= 22.0:
					return true
	# Also check Campfires and QuestBoard by name in world
	var world := hero.get_parent()
	if world != null:
		for ch in world.get_children():
			if ch is Node2D and (ch.name.begins_with("Campfire") or ch.name.begins_with("QuestBoard")):
				if mouse_world.distance_to(ch.global_position) <= 24.0:
					return true
	return false
