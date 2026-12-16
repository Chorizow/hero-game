extends Node2D

# Draws a crisp 16-bit low stone-and-timber perimeter wall around Haven Hamlet
# at (±200, ±152) with an opening at the North Expedition Gate so the playable
# sanctuary boundary is visually grounded and never clipped by trees or props.

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var half_w: float = 200.0
var half_h: float = 152.0


func _ready() -> void:
	z_index = -4
	z_as_relative = false
	queue_redraw()


func _draw() -> void:
	var ink := Color(0.08, 0.06, 0.08, 1.0)
	var stone_top := Color(0.42, 0.41, 0.38, 1.0)
	var stone_face := Color(0.28, 0.27, 0.26, 1.0)
	var post_col := Color(0.46, 0.30, 0.18, 1.0)
	var wall_t: float = 10.0

	var segs: Array[Rect2] = [
		# North wall (left & right of the Expedition Gate opening at x in [-30, 30])
		Rect2(Vector2(-half_w - wall_t, -half_h - wall_t), Vector2(half_w - 20.0, wall_t)),
		Rect2(Vector2(30.0, -half_h - wall_t), Vector2(half_w - 20.0, wall_t)),
		# South wall
		Rect2(Vector2(-half_w - wall_t, half_h), Vector2(half_w * 2.0 + wall_t * 2.0, wall_t)),
		# West & East walls
		Rect2(Vector2(-half_w - wall_t, -half_h), Vector2(wall_t, half_h * 2.0)),
		Rect2(Vector2(half_w, -half_h), Vector2(wall_t, half_h * 2.0)),
	]
	for r in segs:
		draw_rect(r, stone_face)
		draw_rect(Rect2(r.position, Vector2(r.size.x, minf(5.0, r.size.y))), stone_top)
		PixelDraw.draw_pixel_box_outline(self, r, ink, 1.0)

	# Corner timber-capped stone pillars
	var corners: Array[Vector2] = [
		Vector2(-half_w - wall_t, -half_h - wall_t),
		Vector2(half_w, -half_h - wall_t),
		Vector2(-half_w - wall_t, half_h),
		Vector2(half_w, half_h),
		Vector2(-32.0, -half_h - wall_t),
		Vector2(22.0, -half_h - wall_t),
	]
	for cp in corners:
		var pr := Rect2(cp - Vector2(1.0, 2.0), Vector2(12.0, 12.0))
		draw_rect(pr, post_col)
		draw_rect(Rect2(pr.position + Vector2(1.0, 1.0), Vector2(10.0, 3.0)), Color(0.62, 0.44, 0.26, 1.0))
		PixelDraw.draw_pixel_box_outline(self, pr, ink, 1.0)
