extends Node2D

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var base_radius: float = 42.0
var glow_color: Color = Color(1.0, 0.56, 0.22, 0.24)
var pulse_speed: float = 4.2
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta * pulse_speed
	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + sin(_t) * 0.07
	var r: float = base_radius * pulse
	var outer_col := Color(glow_color.r, glow_color.g, glow_color.b, glow_color.a * 0.32)
	var mid_col := Color(glow_color.r, glow_color.g, glow_color.b, glow_color.a * 0.58)
	var inner_col := Color(glow_color.r, glow_color.g, glow_color.b, glow_color.a * 0.92)
	PixelDraw.draw_pixel_disc(self, Vector2.ZERO, r, outer_col, 4.0)
	PixelDraw.draw_pixel_disc(self, Vector2.ZERO, r * 0.62, mid_col, 3.0)
	PixelDraw.draw_pixel_disc(self, Vector2.ZERO, r * 0.32, inner_col, 2.0)
