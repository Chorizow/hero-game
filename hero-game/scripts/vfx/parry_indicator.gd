extends Node2D

# Marvel's Spider-Man Remastered + Sekiro-inspired discrete overhead threat indicator.
# - mode == "parry": sleek electric-blue/white Spider-Sense ripple waves + tiny '!' (PRESS PARRY OR DODGE)
# - mode == "unblockable": deep crimson/gold danger waves + crisp 'X' (DODGE ONLY!)

var _active: bool = false
var _mode: String = "parry"
var _pulse: float = 0.0
var _pop_scale: float = 0.0


func _ready() -> void:
	z_index = 48
	visible = false


func set_active(flag: bool, mode: String = "parry") -> void:
	if (flag and not _active) or (flag and mode != _mode):
		_pop_scale = 1.42
		_pulse = 0.0
	_active = flag
	_mode = mode
	visible = flag
	if flag:
		queue_redraw()


func is_active() -> bool:
	return _active


func get_mode() -> String:
	return _mode


func _process(delta: float) -> void:
	if not _active:
		return
	_pulse += delta * 22.0
	_pop_scale = lerpf(_pop_scale, 1.0, minf(1.0, delta * 20.0))
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var s := _pop_scale * (1.0 + 0.08 * sin(_pulse))
	var arc_start := -PI * 0.84
	var arc_end := -PI * 0.16

	if _mode == "unblockable":
		var outer := Color(1.0, 0.16, 0.14, 0.72)
		var inner := Color(1.0, 0.36, 0.18, 0.98)
		var core := Color(1.0, 0.92, 0.55, 1.0)
		for step_i in range(-3, 4):
			var a_i: float = lerpf(arc_start, arc_end, float(step_i + 3) / 6.0)
			var p_out := Vector2(floorf(cos(a_i) * 6.8 * s), floorf(3.0 + sin(a_i) * 6.8 * s))
			var p_in := Vector2(floorf(cos(a_i) * 4.4 * s), floorf(3.0 + sin(a_i) * 4.4 * s))
			draw_rect(Rect2(p_out - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), outer)
			draw_rect(Rect2(p_in - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), inner)
		# Crisp tiny danger 'X' glint (signaling DODGE, not parry)
		var d := 2.1 * s
		draw_line(Vector2(-d, -2.8 * s - d * 0.7), Vector2(d, -2.8 * s + d * 0.7), inner, 1.7)
		draw_line(Vector2(d, -2.8 * s - d * 0.7), Vector2(-d, -2.8 * s + d * 0.7), inner, 1.7)
		draw_line(Vector2(-d * 0.8, -2.8 * s - d * 0.55), Vector2(d * 0.8, -2.8 * s + d * 0.55), core, 0.8)
		draw_line(Vector2(d * 0.8, -2.8 * s - d * 0.55), Vector2(-d * 0.8, -2.8 * s + d * 0.55), core, 0.8)
	else:
		var outer := Color(0.32, 0.82, 1.0, 0.65)
		var inner := Color(0.58, 0.94, 1.0, 0.96)
		var core := Color(1.0, 0.98, 0.92, 1.0)
		for step_i in range(-3, 4):
			var a_i: float = lerpf(arc_start, arc_end, float(step_i + 3) / 6.0)
			var p_out := Vector2(floorf(cos(a_i) * 6.2 * s), floorf(3.0 + sin(a_i) * 6.2 * s))
			var p_in := Vector2(floorf(cos(a_i) * 4.0 * s), floorf(3.0 + sin(a_i) * 4.0 * s))
			draw_rect(Rect2(p_out - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), outer)
			draw_rect(Rect2(p_in - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), inner)
		draw_line(Vector2(-5.4 * s, -0.5), Vector2(-7.0 * s, -1.8 * s), inner, 1.1)
		draw_line(Vector2(5.4 * s, -0.5), Vector2(7.0 * s, -1.8 * s), inner, 1.1)
		# Small crisp '!' glint
		draw_line(Vector2(0.0, -3.6 * s), Vector2(0.0, -0.8 * s), inner, 1.7)
		draw_line(Vector2(0.0, -3.4 * s), Vector2(0.0, -1.0 * s), core, 0.8)
		draw_rect(Rect2(Vector2(-1.0, floorf(0.8 * s) - 1.0), Vector2(2.0, 2.0)), core)
