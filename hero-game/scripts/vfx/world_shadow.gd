extends Node2D

# Dynamic directional cast shadow driven by the Hero's smooth-gradient torchlight.
# Grounds every entity/pillar/tree cleanly at y = 0 with zero floating circles.

var rx: float = 6.0
var ry: float = 2.6
var shadow_color: Color = Color(0.03, 0.02, 0.05, 0.56)

var _cast_dir: Vector2 = Vector2(0.35, 0.25)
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
	if dist < 4.0 or dist > 260.0:
		if _cast_alpha > 0.01:
			_cast_alpha = 0.0
			queue_redraw()
		return

	_cast_dir = rel / dist
	# Closer to Hero's torch = stronger, longer directional cast shadow stretching away from light
	var prox: float = clampf(1.0 - (dist / 260.0), 0.0, 1.0)
	_cast_len = clampf(rx * (1.25 + prox * 2.15), 8.0, 38.0)
	_cast_alpha = clampf(0.18 + prox * 0.40, 0.14, 0.56)
	queue_redraw()


func _draw() -> void:
	# 1) Grounded base contact shadow (flattened polygon right beneath object base)
	var base_pts := PackedVector2Array([
		Vector2(-rx, 0.0),
		Vector2(-rx * 0.65, -ry),
		Vector2(rx * 0.65, -ry),
		Vector2(rx, 0.0),
		Vector2(rx * 0.65, ry),
		Vector2(-rx * 0.65, ry),
	])
	draw_colored_polygon(base_pts, shadow_color)

	# 2) Directional cast shadow silhouette stretching away from the Hero's torchlight
	if not _is_hero_shadow and _cast_alpha > 0.05 and _cast_len > 2.0:
		var dir2 := Vector2(_cast_dir.x, _cast_dir.y * 0.72)
		if dir2.length() < 0.01:
			return
		var ndir := dir2.normalized()
		var perp := Vector2(-ndir.y, ndir.x)
		var base_half: float = rx * 0.85
		var tip_half: float = maxf(2.0, rx * 0.52)
		var tip_pos: Vector2 = ndir * _cast_len

		# Soft 2-layer directional shadow cone for natural light falloff
		var outer_poly := PackedVector2Array([
			perp * (base_half * 1.08),
			-perp * (base_half * 1.08),
			tip_pos - perp * (tip_half * 1.18),
			tip_pos + perp * (tip_half * 1.18),
		])
		draw_colored_polygon(outer_poly, Color(0.02, 0.02, 0.04, _cast_alpha * 0.42))

		var inner_poly := PackedVector2Array([
			perp * (base_half * 0.82),
			-perp * (base_half * 0.82),
			tip_pos * 0.78 - perp * (tip_half * 0.78),
			tip_pos * 0.78 + perp * (tip_half * 0.78),
		])
		draw_colored_polygon(inner_poly, Color(0.02, 0.02, 0.04, _cast_alpha * 0.72))


static func attach(parent: Node2D, p_rx: float = 6.0, p_ry: float = 2.6, y_offset: float = 6.5) -> Node2D:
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
