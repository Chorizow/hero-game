extends Node2D

# 32-Bit Weathered Stonework Perimeter Wall around Haven Hamlet
# tiled cleanly with dungeon_wall_tile.png and reinforced bastion corner posts.

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var half_w: float = 200.0
var half_h: float = 152.0
var _wall_tex: Texture2D = null


func _ready() -> void:
	z_index = -4
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_wall_tex = TextureLoader.load_tex("res://assets/textures/dungeon_wall_tile.png")
	queue_redraw()


func _draw_wall_seg(r: Rect2, tint: Color) -> void:
	var ink := Color(0.06, 0.05, 0.07, 1.0)
	if _wall_tex != null:
		draw_texture_rect(_wall_tex, r, true, tint)
	else:
		draw_rect(r, Color(0.28, 0.27, 0.26, 1.0))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(1.0, 0.98, 0.94, 0.10))
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - 2.0), Vector2(r.size.x, 2.0)), Color(0.0, 0.0, 0.0, 0.28))
	PixelDraw.draw_pixel_box_outline(self, r, ink, 1.0)


func _draw() -> void:
	var ink := Color(0.06, 0.05, 0.07, 1.0)
	var wall_t: float = 12.0

	var segs: Array[Array] = [
		[Rect2(Vector2(-half_w - wall_t, -half_h - wall_t), Vector2(half_w - 22.0, wall_t)), Color(0.92, 0.90, 0.86, 1.0)],
		[Rect2(Vector2(34.0, -half_h - wall_t), Vector2(half_w - 22.0, wall_t)), Color(0.92, 0.90, 0.86, 1.0)],
		[Rect2(Vector2(-half_w - wall_t, half_h), Vector2(half_w * 2.0 + wall_t * 2.0, wall_t)), Color(0.78, 0.76, 0.74, 1.0)],
		[Rect2(Vector2(-half_w - wall_t, -half_h), Vector2(wall_t, half_h * 2.0)), Color(0.84, 0.82, 0.80, 1.0)],
		[Rect2(Vector2(half_w, -half_h), Vector2(wall_t, half_h * 2.0)), Color(0.84, 0.82, 0.80, 1.0)],
	]
	for s in segs:
		_draw_wall_seg(s[0] as Rect2, s[1] as Color)

	var corners: Array[Vector2] = [
		Vector2(-half_w - wall_t, -half_h - wall_t),
		Vector2(half_w, -half_h - wall_t),
		Vector2(-half_w - wall_t, half_h),
		Vector2(half_w, half_h),
		Vector2(-34.0, -half_h - wall_t),
		Vector2(24.0, -half_h - wall_t),
	]
	for cp in corners:
		var pr := Rect2(cp - Vector2(2.0, 3.0), Vector2(15.0, 15.0))
		_draw_wall_seg(pr, Color(0.96, 0.94, 0.90, 1.0))
		draw_rect(Rect2(pr.position + Vector2(2.0, 2.0), Vector2(11.0, 3.0)), Color(0.42, 0.30, 0.20, 1.0))
		draw_rect(Rect2(pr.position + Vector2(2.0, 2.0), Vector2(11.0, 1.0)), Color(0.58, 0.44, 0.30, 1.0))
		PixelDraw.draw_pixel_box_outline(self, pr, ink, 1.0)
