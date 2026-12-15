extends Node2D

# Marvel's Spider-Man Remastered-inspired discrete overhead counter indicator.
# Shows subtle crimson Spider-Sense ripple waves + tiny crisp '!' glint above
# the Hero's head ONLY during the actionable active-counter window.

var _active: bool = false
var _pulse: float = 0.0
var _pop_scale: float = 0.0


func _ready() -> void:
	z_index = 48
	visible = false


func set_active(flag: bool) -> void:
	if flag and not _active:
		_pop_scale = 1.38
		_pulse = 0.0
	_active = flag
	visible = flag
	if flag:
		queue_redraw()


func is_active() -> bool:
	return _active


func _process(delta: float) -> void:
	if not _active:
		return
	_pulse += delta * 20.0
	_pop_scale = lerpf(_pop_scale, 1.0, minf(1.0, delta * 20.0))
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var s := _pop_scale * (1.0 + 0.07 * sin(_pulse))
	var wave_outer := Color(1.0, 0.24, 0.24, 0.65)
	var wave_inner := Color(1.0, 0.36, 0.32, 0.95)
	var core_col := Color(1.0, 0.94, 0.90, 1.0)

	# Discrete Spider-Sense ripple arcs above the head (2 sleek curved waves)
	var arc_start := -PI * 0.84
	var arc_end := -PI * 0.16
	draw_arc(Vector2(0.0, 3.0), 6.2 * s, arc_start, arc_end, 14, wave_outer, 1.2, true)
	draw_arc(Vector2(0.0, 3.0), 4.0 * s, arc_start + 0.08, arc_end - 0.08, 12, wave_inner, 1.35, true)

	# Subtle side tingle ticks (left & right)
	draw_line(Vector2(-5.4 * s, -0.5), Vector2(-7.0 * s, -1.8 * s), wave_inner, 1.1)
	draw_line(Vector2(5.4 * s, -0.5), Vector2(7.0 * s, -1.8 * s), wave_inner, 1.1)

	# Small crisp red/white '!' center glint
	draw_line(Vector2(0.0, -3.6 * s), Vector2(0.0, -0.8 * s), wave_inner, 1.7)
	draw_line(Vector2(0.0, -3.4 * s), Vector2(0.0, -1.0 * s), core_col, 0.8)
	draw_circle(Vector2(0.0, 0.8 * s), 0.9 * s, core_col)
