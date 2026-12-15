extends Node2D

var base_radius: float = 28.0
var glow_color: Color = Color(1.0, 0.56, 0.18, 1.0)
var pulse_alpha: float = 0.22


func set_pulse(alpha_val: float) -> void:
	pulse_alpha = alpha_val
	queue_redraw()


func _draw() -> void:
	var outer_col := Color(glow_color.r, glow_color.g, glow_color.b, pulse_alpha * 0.35)
	var mid_col := Color(glow_color.r, minf(1.0, glow_color.g + 0.12), glow_color.b, pulse_alpha * 0.55)
	var inner_col := Color(1.0, 0.88, 0.52, pulse_alpha * 0.65)
	draw_circle(Vector2.ZERO, base_radius, outer_col)
	draw_circle(Vector2.ZERO, base_radius * 0.64, mid_col)
	draw_circle(Vector2.ZERO, base_radius * 0.34, inner_col)
