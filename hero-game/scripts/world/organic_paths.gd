extends Node2D

# Haven Hamlet 32-Bit Cobblestone Courtyard, Weathered Bastion Perimeter,
# and Scorched Ashen Wasteland Exterior (Dragon's Dogma 2 gritty palette).

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

const HUB_HALF_W: float = 200.0
const HUB_HALF_H: float = 152.0

var _road_tex: Texture2D = null
var _wall_tex: Texture2D = null
var _ash_tex: Texture2D = null
var _wasteland_specks: Array[Dictionary] = []


func _ready() -> void:
	z_index = -9
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_road_tex = TextureLoader.load_tex("res://assets/textures/road_tile.png")
	_wall_tex = TextureLoader.load_tex("res://assets/textures/dungeon_wall_tile.png")
	_ash_tex = TextureLoader.load_tex("res://assets/textures/dungeon_floor_ruin.png")
	_generate_wasteland_details()
	queue_redraw()


func _generate_wasteland_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6501
	for _i in range(220):
		var px: float = floorf(rng.randf_range(-520.0, 520.0) / 2.0) * 2.0
		var py: float = floorf(rng.randf_range(-340.0, 340.0) / 2.0) * 2.0
		if absf(px) < HUB_HALF_W + 18.0 and absf(py) < HUB_HALF_H + 18.0:
			continue
		var r: float = rng.randf()
		var col := Color(0.14, 0.12, 0.13, 0.55)
		if r < 0.25:
			col = Color(0.05, 0.04, 0.06, 0.72)
		elif r < 0.42:
			col = Color(0.24, 0.21, 0.19, 0.48)
		elif r < 0.50:
			col = Color(0.26, 0.09, 0.10, 0.44)
		_wasteland_specks.append({
			"pos": Vector2(px, py),
			"w": float(rng.randi_range(2, 6)) * 2.0,
			"h": float(rng.randi_range(2, 4)) * 2.0,
			"col": col,
		})


func _draw_tiled_rect(rect: Rect2, tex: Texture2D, tint: Color = Color.WHITE) -> void:
	if tex != null:
		draw_texture_rect(tex, rect, true, tint)
	else:
		draw_rect(rect, tint)


func _draw_cobble_path(rect: Rect2) -> void:
	# Soft earthy dirt curb around 32-bit cobblestone road
	draw_rect(rect.grow(3.0), Color(0.16, 0.13, 0.10, 0.72))
	draw_rect(rect.grow(1.0), Color(0.24, 0.20, 0.15, 0.85))
	_draw_tiled_rect(rect, _road_tex, Color(0.95, 0.92, 0.88, 1.0))


func _draw() -> void:
	var ink := Color(0.06, 0.05, 0.07, 1.0)

	# 1) Scorched 32-bit Ashen Wasteland outside Haven's walls
	var ash_tint := Color(0.32, 0.29, 0.31, 1.0)
	_draw_tiled_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, -HUB_HALF_H - 420.0), Vector2(HUB_HALF_W * 2.0 + 1280.0, 420.0)), _ash_tex, ash_tint)
	_draw_tiled_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, HUB_HALF_H), Vector2(HUB_HALF_W * 2.0 + 1280.0, 420.0)), _ash_tex, ash_tint)
	_draw_tiled_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, -HUB_HALF_H), Vector2(640.0, HUB_HALF_H * 2.0)), _ash_tex, ash_tint)
	_draw_tiled_rect(Rect2(Vector2(HUB_HALF_W, -HUB_HALF_H), Vector2(640.0, HUB_HALF_H * 2.0)), _ash_tex, ash_tint)

	for ws in _wasteland_specks:
		draw_rect(Rect2(ws["pos"], Vector2(float(ws["w"]), float(ws["h"]))), ws["col"])

	# 2) 32-Bit Textured Stone Bastion Perimeter Backing
	var top_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H - 28.0), Vector2(HUB_HALF_W * 2.0 + 28.0, 28.0))
	_draw_tiled_rect(top_wall, _wall_tex, Color(0.88, 0.85, 0.82, 1.0))
	draw_rect(Rect2(Vector2(-HUB_HALF_W, -HUB_HALF_H), Vector2(HUB_HALF_W * 2.0, 10.0)), Color(0.04, 0.04, 0.06, 0.42))
	PixelDraw.draw_pixel_box_outline(self, top_wall, ink, 2.0)

	var left_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H), Vector2(14.0, HUB_HALF_H * 2.0 + 14.0))
	var right_wall := Rect2(Vector2(HUB_HALF_W, -HUB_HALF_H), Vector2(14.0, HUB_HALF_H * 2.0 + 14.0))
	var bot_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, HUB_HALF_H), Vector2(HUB_HALF_W * 2.0 + 28.0, 16.0))
	_draw_tiled_rect(left_wall, _wall_tex, Color(0.82, 0.80, 0.78, 1.0))
	_draw_tiled_rect(right_wall, _wall_tex, Color(0.82, 0.80, 0.78, 1.0))
	_draw_tiled_rect(bot_wall, _wall_tex, Color(0.74, 0.72, 0.70, 1.0))
	PixelDraw.draw_pixel_box_outline(self, left_wall, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, right_wall, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, bot_wall, ink, 2.0)

	# 3) 32-Bit Cobblestone Paths inside Haven
	_draw_cobble_path(Rect2(Vector2(-24.0, -134.0), Vector2(48.0, 86.0)))
	_draw_cobble_path(Rect2(Vector2(-146.0, -8.0), Vector2(72.0, 34.0)))
	_draw_cobble_path(Rect2(Vector2(76.0, -8.0), Vector2(74.0, 34.0)))
	_draw_cobble_path(Rect2(Vector2(102.0, 22.0), Vector2(52.0, 50.0)))

	# 4) 32-Bit Textured Central Courtyard (layered stepped cobblestone plaza)
	var plaza_bands: Array[Rect2] = [
		Rect2(Vector2(-88.0, -34.0), Vector2(176.0, 68.0)),
		Rect2(Vector2(-74.0, -46.0), Vector2(148.0, 92.0)),
		Rect2(Vector2(-54.0, -54.0), Vector2(108.0, 108.0)),
	]
	for b in plaza_bands:
		draw_rect(b.grow(3.0), Color(0.16, 0.13, 0.10, 0.68))
	for b in plaza_bands:
		_draw_tiled_rect(b, _road_tex, Color(0.98, 0.95, 0.90, 1.0))
