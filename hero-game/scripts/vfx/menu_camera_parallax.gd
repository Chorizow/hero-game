extends Node

# Subtle mouse-driven camera parallax while any menu OR unpaused dialogue is open,
# so the background world feels alive and dynamic rather than frozen.

const MAX_OFFSET: Vector2 = Vector2(26.0, 16.0)
const LERP_SPEED: float = 5.5

var _bound_camera: Camera2D = null
var _saved_offset: Vector2 = Vector2.ZERO
var _was_active: bool = false


func _ready() -> void:
	name = "MenuCameraParallax"
	process_mode = Node.PROCESS_MODE_ALWAYS


func bind_camera(cam: Camera2D) -> void:
	_bound_camera = cam


func _get_world_node() -> Node:
	var p := get_parent()
	if p == null:
		return null
	if p.is_in_group("player"):
		return p.get_parent()
	return p


func _is_dialogue_open() -> bool:
	var world := _get_world_node()
	if world == null:
		return false
	for n in ["PortraitDialogBox", "NpcDialogMenu"]:
		var node := world.get_node_or_null(n)
		if node != null and "visible" in node and bool(node.visible):
			return true
	return false


func _process(delta: float) -> void:
	var cam: Camera2D = _bound_camera
	if cam == null or not is_instance_valid(cam):
		var world := _get_world_node()
		if world == null:
			return
		var hero := world.get_node_or_null("Hero")
		if hero == null or not is_instance_valid(hero):
			return
		cam = hero.get_node_or_null("Camera2D") as Camera2D
	if cam == null or not is_instance_valid(cam):
		return

	var active: bool = get_tree().paused or _is_dialogue_open()
	if not active:
		if _was_active:
			cam.offset = _saved_offset
			_was_active = false
		return

	if not _was_active:
		_saved_offset = cam.offset
		_was_active = true

	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var mpos := vp.get_mouse_position()
	var norm := Vector2(
		clampf((mpos.x / vp_size.x) * 2.0 - 1.0, -1.0, 1.0),
		clampf((mpos.y / vp_size.y) * 2.0 - 1.0, -1.0, 1.0)
	)
	var target := _saved_offset + Vector2(norm.x * MAX_OFFSET.x, norm.y * MAX_OFFSET.y)
	cam.offset = cam.offset.lerp(target, minf(1.0, delta * LERP_SPEED))
