extends Node2D

# Ambient non-interactable Haven Bastion worker/hero NPCs
# (cooks, supply carriers, war planners, smith apprentices, scouts)
# who stroll calmly around Haven's side areas to make the bastion feel lived-in
# without blocking main paths or cluttering interaction prompts.

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var role_kind: String = "carrier" # "cook", "carrier", "planner", "smith", "scout"
var home_pos: Vector2 = Vector2.ZERO
var patrol_points: Array[Vector2] = []
var walk_speed: float = 24.0

var _target_idx: int = 0
var _wait_t: float = 1.2
var _anim_t: float = 0.0
var _facing_left: bool = false
var _tunic_col: Color = Color(0.45, 0.38, 0.30, 1.0)
var _hair_col: Color = Color(0.24, 0.16, 0.12, 1.0)
var _skin_col: Color = Color(0.86, 0.68, 0.54, 1.0)
var _accent_col: Color = Color(0.76, 0.62, 0.34, 1.0)


func _ready() -> void:
	z_index = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(home_pos.x * 31.0 + home_pos.y * 17.0) + role_kind.hash()
	_wait_t = rng.randf_range(0.5, 2.8)
	_anim_t = rng.randf_range(0.0, TAU)
	var skins: Array[Color] = [
		Color(0.88, 0.72, 0.58, 1.0),
		Color(0.76, 0.56, 0.42, 1.0),
		Color(0.62, 0.44, 0.32, 1.0),
	]
	var hairs: Array[Color] = [
		Color(0.18, 0.14, 0.12, 1.0),
		Color(0.42, 0.24, 0.14, 1.0),
		Color(0.58, 0.48, 0.36, 1.0),
		Color(0.32, 0.28, 0.26, 1.0),
	]
	_skin_col = skins[rng.randi() % skins.size()]
	_hair_col = hairs[rng.randi() % hairs.size()]
	match role_kind:
		"cook":
			_tunic_col = Color(0.66, 0.60, 0.52, 1.0)
			_accent_col = Color(0.78, 0.32, 0.24, 1.0)
		"carrier":
			_tunic_col = Color(0.42, 0.34, 0.26, 1.0)
			_accent_col = Color(0.58, 0.42, 0.24, 1.0)
		"planner":
			_tunic_col = Color(0.28, 0.36, 0.48, 1.0)
			_accent_col = Color(0.88, 0.78, 0.46, 1.0)
		"smith":
			_tunic_col = Color(0.32, 0.24, 0.22, 1.0)
			_accent_col = Color(0.88, 0.46, 0.18, 1.0)
		_:
			_tunic_col = Color(0.26, 0.42, 0.30, 1.0)
			_accent_col = Color(0.56, 0.44, 0.28, 1.0)


func _process(delta: float) -> void:
	var moving: bool = false
	if patrol_points.size() >= 2:
		if _wait_t > 0.0:
			_wait_t -= delta
		else:
			var tgt: Vector2 = patrol_points[_target_idx]
			var diff: Vector2 = tgt - global_position
			if diff.length() <= 3.0:
				_target_idx = (_target_idx + 1) % patrol_points.size()
				_wait_t = randf_range(1.6, 4.2)
			else:
				var dir: Vector2 = diff.normalized()
				global_position += dir * walk_speed * delta
				if absf(dir.x) > 0.15:
					_facing_left = dir.x < 0.0
				moving = true
	_anim_t += delta * (7.5 if moving else 2.2)
	queue_redraw()


func _draw() -> void:
	var ink := Color(0.07, 0.06, 0.08, 1.0)
	var bob: float = floorf(absf(sin(_anim_t)) * 1.5) if _wait_t <= 0.0 and patrol_points.size() >= 2 else floorf(sin(_anim_t) * 0.5)
	var dir_x: float = -1.0 if _facing_left else 1.0

	# Contact shadow
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 2.0), 6.0, 2.5, Color(0.04, 0.04, 0.06, 0.40), 2.0)

	# Boots / legs
	var step_l: float = floorf(sin(_anim_t) * 1.5) if (_wait_t <= 0.0 and patrol_points.size() >= 2) else 0.0
	draw_rect(Rect2(Vector2(-4.0, -4.0 + step_l), Vector2(3.0, 4.0)), Color(0.20, 0.16, 0.14, 1.0))
	draw_rect(Rect2(Vector2(1.0, -4.0 - step_l), Vector2(3.0, 4.0)), Color(0.20, 0.16, 0.14, 1.0))

	# Gritty tunic body
	var body_r := Rect2(Vector2(-5.0, -12.0 - bob), Vector2(10.0, 9.0))
	draw_rect(body_r, _tunic_col)
	draw_rect(Rect2(Vector2(-4.0, -11.0 - bob), Vector2(3.0, 7.0)), _tunic_col.lightened(0.12))
	draw_rect(Rect2(Vector2(-5.0, -7.0 - bob), Vector2(10.0, 2.0)), Color(0.22, 0.16, 0.12, 1.0)) # belt
	PixelDraw.draw_pixel_box_outline(self, body_r, ink, 1.0)

	# Head + hair
	var head_r := Rect2(Vector2(-4.0, -19.0 - bob), Vector2(8.0, 7.0))
	draw_rect(head_r, _skin_col)
	draw_rect(Rect2(Vector2(-4.0, -20.0 - bob), Vector2(8.0, 3.0)), _hair_col)
	# Eyes
	var ex: float = -2.0 if _facing_left else 0.0
	draw_rect(Rect2(Vector2(ex, -15.0 - bob), Vector2(1.0, 1.0)), ink)
	draw_rect(Rect2(Vector2(ex + 3.0, -15.0 - bob), Vector2(1.0, 1.0)), ink)
	PixelDraw.draw_pixel_box_outline(self, head_r, ink, 1.0)

	# Role-specific carried prop (crate, scroll, ladle, hammer)
	match role_kind:
		"carrier":
			var crate_r := Rect2(Vector2(dir_x * 4.0 - 3.0, -13.0 - bob), Vector2(6.0, 6.0))
			draw_rect(crate_r, _accent_col)
			PixelDraw.draw_pixel_box_outline(self, crate_r, ink, 1.0)
		"planner":
			var scroll_r := Rect2(Vector2(dir_x * 4.0 - 2.0, -12.0 - bob), Vector2(5.0, 6.0))
			draw_rect(scroll_r, _accent_col)
			PixelDraw.draw_pixel_box_outline(self, scroll_r, ink, 1.0)
		"cook":
			draw_rect(Rect2(Vector2(-4.0, -11.0 - bob), Vector2(8.0, 6.0)), Color(0.86, 0.82, 0.74, 0.92)) # apron
			draw_rect(Rect2(Vector2(dir_x * 5.0 - 1.0, -14.0 - bob), Vector2(2.0, 7.0)), _accent_col)
		"smith":
			draw_rect(Rect2(Vector2(dir_x * 5.0 - 1.0, -14.0 - bob), Vector2(2.0, 6.0)), Color(0.45, 0.30, 0.18, 1.0))
			draw_rect(Rect2(Vector2(dir_x * 5.0 - 2.0, -15.0 - bob), Vector2(4.0, 2.0)), Color(0.54, 0.56, 0.60, 1.0))
