extends Node2D

# Compact pulsing pixelized core circle layered on top of smooth gradient PointLight2D.
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var base_radius: float = 11.0
var glow_color: Color = Color(1.0, 0.62, 0.24, 0.34)
var pulse_speed: float = 4.6
var _t: float = 0.0
var _pulse_alpha_override: float = -1.0


func set_pulse(alpha_val: float) -> void:
	_pulse_alpha_override = clampf(alpha_val, 0.05, 0.65)


func _process(delta: float) -> void:
	_t += delta * pulse_speed
	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + sin(_t) * 0.12
	var r: float = base_radius * pulse
	var a: float = _pulse_alpha_override if _pulse_alpha_override >= 0.0 else glow_color.a
	var outer_col := Color(glow_color.r, glow_color.g, glow_color.b, a * 0.36)
	var mid_col := Color(glow_color.r, glow_color.g, glow_color.b, a * 0.66)
	var inner_col := Color(1.0, 0.94, 0.72, a * 0.92)
	PixelDraw.draw_pixel_disc(self, Vector2.ZERO, r, outer_col, 2.0)
	PixelDraw.draw_pixel_disc(self, Vector2.ZERO, r * 0.58, mid_col, 2.0)
	PixelDraw.draw_pixel_disc(self, Vector2.ZERO, maxf(2.0, r * 0.28), inner_col, 1.0)
