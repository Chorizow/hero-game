extends CanvasLayer

# 32-bit dark-fantasy medieval pixel-art cursor (weathered iron & brass dagger / gauntlet pointers)

var _sprite: Sprite2D = null
var _tex_combat: Texture2D = null
var _tex_pointer: Texture2D = null
var _tex_interact: Texture2D = null
var _current_mode: String = ""
var _pulse: float = 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tex_combat = _build_medieval_dagger_cursor(false)
	_tex_pointer = _build_medieval_pointer_cursor()
	_tex_interact = _build_medieval_dagger_cursor(true)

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
		_sprite.position = vp.get_mouse_position().floor()

	var desired: String = "combat"
	if get_tree().paused:
		desired = "pointer"
	elif _is_mouse_near_interactable():
		desired = "interact"

	if desired != _current_mode:
		_apply_mode(desired)

	if _current_mode == "interact":
		var glow: float = 0.92 + 0.14 * sin(_pulse)
		_sprite.modulate = Color(glow + 0.08, glow + 0.04, glow * 0.85, 1.0)
	else:
		_sprite.modulate = Color.WHITE
	_sprite.scale = Vector2.ONE


func _apply_mode(mode: String) -> void:
	_current_mode = mode
	_sprite.centered = false
	_sprite.offset = Vector2.ZERO
	match mode:
		"pointer":
			_sprite.texture = _tex_pointer
		"interact":
			_sprite.texture = _tex_interact
		_:
			_sprite.texture = _tex_combat


func _build_pixel_texture(rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
	var h: int = rows.size()
	var w: int = rows[0].length()
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(h):
		var line: String = rows[y]
		for x in range(mini(w, line.length())):
			var ch: String = line.substr(x, 1)
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	return ImageTexture.create_from_image(img)


func _build_medieval_dagger_cursor(is_interact: bool) -> ImageTexture:
	# 16x16 angled medieval iron-and-brass dagger pointer (tip at 0,0)
	var rows := PackedStringArray([
		"O...............",
		"OWO.............",
		"OWSO............",
		".OSDIO..........",
		"..OSDIO.........",
		"...OSDIO........",
		"....OSDIO...OO..",
		".....OSDIO.OBGO.",
		"......OSDIOBGO..",
		".......OSDBGO...",
		"......OOBGGO....",
		".....OBGGRBO....",
		".....OGORLRO....",
		"......O..OLLO...",
		"..........OBGO..",
		"...........OO...",
	])
	var pal: Dictionary = {
		"O": Color(0.06, 0.04, 0.06, 1.0),
		"W": Color(0.95, 0.93, 0.88, 1.0) if not is_interact else Color(1.0, 0.96, 0.72, 1.0),
		"S": Color(0.76, 0.78, 0.82, 1.0) if not is_interact else Color(0.96, 0.84, 0.46, 1.0),
		"D": Color(0.45, 0.48, 0.54, 1.0) if not is_interact else Color(0.76, 0.58, 0.24, 1.0),
		"I": Color(0.28, 0.30, 0.36, 1.0) if not is_interact else Color(0.50, 0.36, 0.16, 1.0),
		"G": Color(0.86, 0.68, 0.30, 1.0),
		"B": Color(0.56, 0.40, 0.16, 1.0),
		"R": Color(0.78, 0.22, 0.18, 1.0) if not is_interact else Color(1.0, 0.88, 0.36, 1.0),
		"L": Color(0.36, 0.22, 0.14, 1.0),
	}
	return _build_pixel_texture(rows, pal)


func _build_medieval_pointer_cursor() -> ImageTexture:
	# 16x16 dark-fantasy gilded iron & parchment-gold menu pointer (tip at 0,0)
	var rows := PackedStringArray([
		"OO..............",
		"OGO.............",
		"OGWO............",
		"OGWBO...........",
		"OGWWBO..........",
		"OGWWWBO.........",
		"OGWWWWBO........",
		"OGWWWWWBO.......",
		"OGWWWWWWBO......",
		"OGWWBBBBBO......",
		"OGWBO.OOBO......",
		"OGBO...OGBO.....",
		"OBO.....OGBO....",
		"OO......OOBO....",
		".........OO.....",
		"................",
	])
	var pal: Dictionary = {
		"O": Color(0.06, 0.04, 0.06, 1.0),
		"W": Color(0.92, 0.86, 0.70, 1.0),
		"G": Color(0.84, 0.66, 0.28, 1.0),
		"B": Color(0.48, 0.36, 0.18, 1.0),
	}
	return _build_pixel_texture(rows, pal)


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
