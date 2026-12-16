extends Node2D

# Gritty 16-bit uneven weathered stonework perimeter wall around Haven Hamlet
# with rough-hewn irregular bricks, mortar gaps, cracks, and mossy timber posts.

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var half_w: float = 200.0
var half_h: float = 152.0


func _ready() -> void:
	z_index = -4
	z_as_relative = false
	queue_redraw()


func _draw_rough_wall_segment(r: Rect2, rng: RandomNumberGenerator, vertical: bool) -> void:
	var ink := Color(0.07, 0.06, 0.08, 1.0)
	var mortar := Color(0.14, 0.13, 0.14, 1.0)
	draw_rect(r, mortar)

	if not vertical:
		var y: float = r.position.y + 1.0
		var row: int = 0
		while y < r.end.y - 1.0:
			var rh: float = minf(r.end.y - 1.0 - y, float(rng.randi_range(3, 5)))
			var x: float = r.position.x + 1.0 + (float(rng.randi_range(2, 5)) if row % 2 == 1 else 0.0)
			if x > r.position.x + 2.0:
				_draw_stone_block(Rect2(Vector2(r.position.x + 1.0, y), Vector2(x - r.position.x - 2.0, rh)), rng, row == 0)
			while x < r.end.x - 1.0:
				var bw: float = minf(r.end.x - 1.0 - x, float(rng.randi_range(7, 13)))
				var y_jit: float = float(rng.randi_range(-1, 0)) if row > 0 else 0.0
				_draw_stone_block(Rect2(Vector2(x, maxf(r.position.y + 1.0, y + y_jit)), Vector2(bw, rh)), rng, row == 0)
				x += bw + 1.0
			y += rh + 1.0
			row += 1
	else:
		var y: float = r.position.y + 1.0
		while y < r.end.y - 1.0:
			var bh: float = minf(r.end.y - 1.0 - y, float(rng.randi_range(7, 12)))
			var x_jit: float = float(rng.randi_range(0, 1))
			_draw_stone_block(Rect2(Vector2(r.position.x + 1.0 + x_jit, y), Vector2(r.size.x - 2.0 - x_jit, bh)), rng, true)
			y += bh + 1.0

	PixelDraw.draw_pixel_box_outline(self, r, ink, 1.0)


func _draw_stone_block(br: Rect2, rng: RandomNumberGenerator, is_top: bool) -> void:
	if br.size.x < 2.0 or br.size.y < 2.0:
		return
	var v: float = rng.randf_range(-0.05, 0.05)
	var base: Color = Color(0.36 + v, 0.34 + v, 0.32 + v, 1.0) if is_top else Color(0.26 + v, 0.25 + v, 0.24 + v, 1.0)
	draw_rect(br, base)
	# Chipped top highlight & bottom shade
	draw_rect(Rect2(br.position, Vector2(br.size.x, 1.0)), base.lightened(0.18))
	draw_rect(Rect2(Vector2(br.position.x, br.end.y - 1.0), Vector2(br.size.x, 1.0)), base.darkened(0.26))
	# Occasional grit fleck or moss patch
	if rng.randf() < 0.24:
		var fx: float = br.position.x + float(rng.randi_range(1, maxi(1, int(br.size.x) - 2)))
		var fy: float = br.position.y + float(rng.randi_range(1, maxi(1, int(br.size.y) - 2)))
		var fcol: Color = Color(0.20, 0.34, 0.18, 0.85) if rng.randf() < 0.4 else base.darkened(0.38)
		draw_rect(Rect2(Vector2(fx, fy), Vector2(2.0, 1.0)), fcol)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4099
	var ink := Color(0.07, 0.06, 0.08, 1.0)
	var wall_t: float = 11.0

	var segs := [
		[Rect2(Vector2(-half_w - wall_t, -half_h - wall_t), Vector2(half_w - 20.0, wall_t)), false],
		[Rect2(Vector2(30.0, -half_h - wall_t), Vector2(half_w - 20.0, wall_t)), false],
		[Rect2(Vector2(-half_w - wall_t, half_h), Vector2(half_w * 2.0 + wall_t * 2.0, wall_t)), false],
		[Rect2(Vector2(-half_w - wall_t, -half_h), Vector2(wall_t, half_h * 2.0)), true],
		[Rect2(Vector2(half_w, -half_h), Vector2(wall_t, half_h * 2.0)), true],
	]
	for s in segs:
		_draw_rough_wall_segment(s[0] as Rect2, rng, bool(s[1]))

	# Rough-hewn weathered bastion corner towers/posts
	var corners: Array[Vector2] = [
		Vector2(-half_w - wall_t, -half_h - wall_t),
		Vector2(half_w, -half_h - wall_t),
		Vector2(-half_w - wall_t, half_h),
		Vector2(half_w, half_h),
		Vector2(-32.0, -half_h - wall_t),
		Vector2(22.0, -half_h - wall_t),
	]
	for cp in corners:
		var pr := Rect2(cp - Vector2(2.0, 3.0), Vector2(14.0, 14.0))
		draw_rect(pr, Color(0.24, 0.22, 0.22, 1.0))
		_draw_stone_block(Rect2(pr.position + Vector2(1.0, 1.0), Vector2(12.0, 5.0)), rng, true)
		_draw_stone_block(Rect2(pr.position + Vector2(1.0, 7.0), Vector2(6.0, 5.0)), rng, false)
		_draw_stone_block(Rect2(pr.position + Vector2(8.0, 7.0), Vector2(5.0, 5.0)), rng, false)
		# Iron-banded timber cap
		draw_rect(Rect2(pr.position + Vector2(2.0, 2.0), Vector2(10.0, 3.0)), Color(0.46, 0.30, 0.18, 1.0))
		draw_rect(Rect2(pr.position + Vector2(2.0, 2.0), Vector2(10.0, 1.0)), Color(0.62, 0.44, 0.26, 1.0))
		PixelDraw.draw_pixel_box_outline(self, pr, ink, 1.0)
