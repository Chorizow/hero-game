extends Node2D

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var rx: float = 6.0
var ry: float = 2.8
var shadow_color: Color = Color(0.04, 0.03, 0.06, 0.52)

var _cast_dir: Vector2 = Vector2(0.4, 0.25)
var _cast_len: float = 0.0
var _cast_alpha: float = 0.0
var _is_hero_shadow: bool = false


func _ready() -> void:
	var p := get_parent()
	_is_hero_shadow = (p != null and p.is_in_group("player"))


func _process(_delta: float) -> void:
	if _is_hero_shadow:
		_cast_len = 0.0
		_cast_alpha = 0.0
		return

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var hero := players[0] as Node2D
	if hero == null or not is_instance_valid(hero):
		return

	var rel: Vector2 = global_position - hero.global_position
	var dist: float = rel.length()
	if dist < 4.0 or dist > 210.0:
		if _cast_alpha > 0.01:
			_cast_alpha = 0.0
			queue_redraw()
		return

	_cast_dir = rel / dist
	# Closer to Hero's torch = crisper, longer directional cast shadow
	var prox: float = clampf(1.0 - (dist / 210.0), 0.0, 1.0)
	_cast_len = clampf(rx * (0.95 + prox * 1.45), 5.0, 22.0)
	_cast_alpha = clampf(0.18 + prox * 0.34, 0.14, 0.50)
	queue_redraw()


func _draw() -> void:
	# 1) Tight grounded contact shadow directly under entity's base so nothing floats
	PixelDraw.draw_pixel_ellipse(self, Vector2.ZERO, rx, ry, shadow_color, 1.0)

	# 2) Dynamic stepped-pixel directional shadow cast away from Hero's torchlight
	if not _is_hero_shadow and _cast_alpha > 0.05 and _cast_len > 2.0:
		var steps: int = 4
		for i in range(1, steps + 1):
			var frac: float = float(i) / float(steps)
			var offset: Vector2 = Vector2(floorf(_cast_dir.x * _cast_len * frac), floorf(_cast_dir.y * _cast_len * frac * 0.65))
			var step_rx: float = maxf(2.0, rx * (1.0 - frac * 0.36))
			var step_ry: float = maxf(1.0, ry * (1.0 - frac * 0.30))
			var col := Color(0.03, 0.02, 0.05, _cast_alpha * (1.0 - frac * 0.55))
			PixelDraw.draw_pixel_ellipse(self, offset, step_rx, step_ry, col, 1.0)


static func attach(parent: Node2D, p_rx: float = 6.0, p_ry: float = 2.8, y_offset: float = 6.5) -> Node2D:
	if parent == null:
		return null
	var existing := parent.get_node_or_null("GroundShadow")
	if existing != null:
		return existing
	var script_res := preload("res://scripts/vfx/world_shadow.gd")
	var shadow := Node2D.new()
	shadow.name = "GroundShadow"
	shadow.set_script(script_res)
	shadow.rx = p_rx
	shadow.ry = p_ry
	shadow.position = Vector2(0.0, y_offset)
	shadow.z_index = -1
	parent.add_child(shadow)
	return shadow
