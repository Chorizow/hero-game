extends Node2D

# Batman: Arkham Knight-inspired overhead parry counter indicator.
# Pops above the Hero's head with an electric-blue/gold jagged bolt flash
# whenever an enemy is about to strike.

var _active: bool = false
var _pulse: float = 0.0
var _pop_scale: float = 0.0


func _ready() -> void:
	z_index = 48
	visible = false


func set_active(flag: bool) -> void:
	if flag and not _active:
		_pop_scale = 1.45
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
	_pulse += delta * 22.0
	_pop_scale = lerpf(_pop_scale, 1.0, minf(1.0, delta * 18.0))
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var s := _pop_scale * (1.0 + 0.09 * sin(_pulse))
	var glow_col := Color(0.28, 0.78, 1.45, 0.55)
	var bolt_col := Color(0.55, 0.94, 1.65, 1.0)
	var core_col := Color(1.0, 0.98, 0.85, 1.0)

	# Soft electric halo
	draw_circle(Vector2.ZERO, 6.2 * s, glow_col)

	# 3 iconic Arkham-style radiating counter chevrons/bolts (top, top-left, top-right)
	var angles := [-PI * 0.5, -PI * 0.5 - 0.58, -PI * 0.5 + 0.58]
	for ang in angles:
		var dir := Vector2.from_angle(ang)
		var perp := Vector2(-dir.y, dir.x)
		var p0 := dir * (1.5 * s)
		var p1 := dir * (5.2 * s) + perp * (1.4 * s)
		var p2 := dir * (4.4 * s) - perp * (1.0 * s)
		var p3 := dir * (8.6 * s)
		draw_line(p0, p1, bolt_col, 1.8)
		draw_line(p1, p2, bolt_col, 1.8)
		draw_line(p2, p3, bolt_col, 1.5)
		draw_line(p0, p3, core_col, 0.8)

	# Bright center diamond
	var d := 2.2 * s
	var diamond := PackedVector2Array([
		Vector2(0, -d), Vector2(d, 0), Vector2(0, d), Vector2(-d, 0)
	])
	draw_colored_polygon(diamond, core_col)
