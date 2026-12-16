extends Node2D

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

# Sekiro / Elden Ring-inspired Posture / Poise meter for enemies & bosses.
# Draws a sleek amber/gold bar beneath the enemy's HP bar when posture damage is present.
# When filled, the enemy drops into a vulnerable "BROKEN" stagger window (2.4s)
# where the Hero's next melee hit deals a 2.2x Critical Execution!

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

var max_posture: float = 70.0
var current_posture: float = 0.0
var bar_width: float = 18.0
var bar_y_offset: float = -10.0

var _broken_timer: float = 0.0
var _decay_delay: float = 0.0
var _pulse: float = 0.0


func _ready() -> void:
	z_index = 22


func is_broken() -> bool:
	return _broken_timer > 0.0


func add_posture(amount: float) -> bool:
	if amount <= 0.0 or _broken_timer > 0.0:
		return false
	current_posture = minf(max_posture, current_posture + amount)
	_decay_delay = 3.2
	queue_redraw()
	if current_posture >= max_posture:
		_broken_timer = 2.4
		_pulse = 0.0
		var parent_node := get_parent()
		if parent_node != null and parent_node.get_parent() != null:
			CombatVfx.spawn_ring(parent_node.get_parent(), global_position, Color(1.0, 0.86, 0.25, 0.95), 8.0, 38.0, 0.28)
			CombatVfx.spawn_popup(parent_node.get_parent(), global_position + Vector2(0, -14), "GUARD BROKEN!", Color(1.0, 0.88, 0.28, 1.0))
		return true
	return false


func consume_execution() -> void:
	_broken_timer = 0.0
	current_posture = 0.0
	_decay_delay = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	if _broken_timer > 0.0:
		_broken_timer = maxf(0.0, _broken_timer - delta)
		_pulse += delta * 14.0
		dirty = true
		if _broken_timer <= 0.0:
			current_posture = max_posture * 0.35
	elif current_posture > 0.0:
		if _decay_delay > 0.0:
			_decay_delay = maxf(0.0, _decay_delay - delta)
		else:
			current_posture = maxf(0.0, current_posture - max_posture * 0.14 * delta)
			dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if current_posture <= 0.5 and _broken_timer <= 0.0:
		return
	var ratio := clampf(current_posture / maxf(1.0, max_posture), 0.0, 1.0)
	var x0 := -bar_width * 0.5
	var y0 := bar_y_offset
	draw_rect(Rect2(Vector2(x0 - 0.5, y0 - 0.5), Vector2(bar_width + 1.0, 3.0)), Color(0.06, 0.05, 0.08, 0.88))
	if _broken_timer > 0.0:
		var glow_a := 0.72 + 0.28 * sin(_pulse)
		draw_rect(Rect2(Vector2(x0, y0), Vector2(bar_width, 2.0)), Color(1.0, 0.92, 0.35, glow_a))
		# Pulsing golden execution ring at feet
		var r := 9.0 + 2.0 * sin(_pulse)
		PixelDraw.draw_pixel_ring(self, Vector2(0.0, 4.0), r, Color(1.0, 0.88, 0.28, 0.90), 2.0)
	else:
		var col := Color(1.0, lerpf(0.76, 0.38, ratio), 0.16, 0.95)
		draw_rect(Rect2(Vector2(x0, y0), Vector2(bar_width * ratio, 2.0)), col)
