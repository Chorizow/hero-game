extends Node2D

var reach_radius: float = 24.0
var aim_direction: Vector2 = Vector2.RIGHT
var arc_color: Color = Color(1.0, 0.92, 0.42, 0.82)


func _ready() -> void:
	z_index = 15


func _process(_delta: float) -> void:
	var to_mouse := get_global_mouse_position() - global_position
	if to_mouse.length() > 2.0:
		aim_direction = to_mouse.normalized()
	queue_redraw()


func _draw() -> void:
	# Only the directional yellow aim arc & pip at the basic-attack reach boundary (no persistent full ring)
	var aim_angle := aim_direction.angle()
	for step_i in range(-3, 4):
		var a_i: float = aim_angle + float(step_i) * 0.16
		var pt_i := Vector2(floorf(cos(a_i) * reach_radius), floorf(sin(a_i) * reach_radius))
		draw_rect(Rect2(pt_i - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), arc_color)

	var tip := aim_direction * reach_radius
	draw_rect(Rect2(tip - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), arc_color, true)
