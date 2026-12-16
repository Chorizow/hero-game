extends Node2D

# Haven Hamlet 16-bit Pixel Courtyard, Stone Perimeter Wall & Stepped Cobblestone Paths.
# Pure pixel-grid geometry (ZERO draw_circle or smooth vector curves).

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

const HUB_HALF_W: float = 200.0
const HUB_HALF_H: float = 152.0

var _stones: Array[Dictionary] = []


func _ready() -> void:
	z_index = -9
	z_as_relative = false
	_generate_stepping_stones()
	queue_redraw()


func _generate_stepping_stones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6501
	for _i in range(44):
		var px: float = floorf(rng.randf_range(-88.0, 88.0) / 2.0) * 2.0
		var py: float = floorf(rng.randf_range(-52.0, 52.0) / 2.0) * 2.0
		_stones.append({
			"pos": Vector2(px, py),
			"w": float(rng.randi_range(3, 6)) * 2.0,
			"h": float(rng.randi_range(2, 4)) * 2.0,
			"col": Color(0.50, 0.44, 0.34, rng.randf_range(0.45, 0.72)),
		})


func _draw_pixel_path_rect(rect: Rect2, edge_col: Color, core_col: Color) -> void:
	draw_rect(rect.grow(3.0), edge_col)
	draw_rect(rect, core_col)
	# Pixel mortar accents
	var x: float = rect.position.x + 6.0
	while x < rect.end.x - 6.0:
		draw_rect(Rect2(Vector2(x, rect.position.y + 4.0), Vector2(4.0, 2.0)), Color(0.56, 0.49, 0.38, 0.45))
		draw_rect(Rect2(Vector2(x + 4.0, rect.end.y - 6.0), Vector2(4.0, 2.0)), Color(0.28, 0.24, 0.18, 0.38))
		x += 16.0


func _draw() -> void:
	var ink := Color(0.08, 0.06, 0.05, 1.0)
	var dirt_edge := Color(0.30, 0.25, 0.18, 0.90)
	var dirt_core := Color(0.43, 0.37, 0.27, 0.96)

	# 1) Dark outer forest/shadow framing beyond Haven Hamlet's walls
	var void_col := Color(0.07, 0.10, 0.08, 1.0)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, -HUB_HALF_H - 420.0), Vector2(HUB_HALF_W * 2.0 + 1280.0, 420.0)), void_col)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, HUB_HALF_H), Vector2(HUB_HALF_W * 2.0 + 1280.0, 420.0)), void_col)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, -HUB_HALF_H), Vector2(640.0, HUB_HALF_H * 2.0)), void_col)
	draw_rect(Rect2(Vector2(HUB_HALF_W, -HUB_HALF_H), Vector2(640.0, HUB_HALF_H * 2.0)), void_col)

	# 2) Cozy Stone Sanctuary Perimeter Wall (3/4 elevated top wall + side parapets)
	var wall_top := Color(0.38, 0.36, 0.34, 1.0)
	var wall_face := Color(0.27, 0.25, 0.24, 1.0)
	var wall_brick := Color(0.33, 0.30, 0.28, 1.0)
	var top_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H - 22.0), Vector2(HUB_HALF_W * 2.0 + 28.0, 22.0))
	draw_rect(top_wall, wall_face)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H - 30.0), Vector2(HUB_HALF_W * 2.0 + 28.0, 8.0)), wall_top)
	var bx: float = -HUB_HALF_W - 10.0
	while bx < HUB_HALF_W + 6.0:
		draw_rect(Rect2(Vector2(bx, -HUB_HALF_H - 18.0), Vector2(20.0, 7.0)), wall_brick)
		draw_rect(Rect2(Vector2(bx + 10.0, -HUB_HALF_H - 9.0), Vector2(20.0, 7.0)), wall_brick)
		bx += 24.0
	PixelDraw.draw_pixel_box_outline(self, top_wall, ink, 2.0)

	var left_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H), Vector2(14.0, HUB_HALF_H * 2.0 + 14.0))
	var right_wall := Rect2(Vector2(HUB_HALF_W, -HUB_HALF_H), Vector2(14.0, HUB_HALF_H * 2.0 + 14.0))
	var bot_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, HUB_HALF_H), Vector2(HUB_HALF_W * 2.0 + 28.0, 16.0))
	draw_rect(left_wall, wall_top)
	draw_rect(right_wall, wall_top)
	draw_rect(bot_wall, wall_face)
	PixelDraw.draw_pixel_box_outline(self, left_wall, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, right_wall, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, bot_wall, ink, 2.0)

	# 3) Stepped Pixel Cobble Paths inside Haven Hamlet
	# North path to Expedition Gate
	_draw_pixel_path_rect(Rect2(Vector2(-22.0, -132.0), Vector2(44.0, 84.0)), dirt_edge, dirt_core)
	# West path to Borrak's Smithy
	_draw_pixel_path_rect(Rect2(Vector2(-126.0, -6.0), Vector2(48.0, 32.0)), dirt_edge, dirt_core)
	# East path to Maren's Stall & Training Dummy Yard
	_draw_pixel_path_rect(Rect2(Vector2(78.0, -6.0), Vector2(64.0, 32.0)), dirt_edge, dirt_core)
	_draw_pixel_path_rect(Rect2(Vector2(106.0, 22.0), Vector2(46.0, 44.0)), dirt_edge, Color(0.38, 0.32, 0.24, 0.92))

	# 4) Stepped Pixel Haven Central Courtyard (octagonal pixel-stepped plaza, zero smooth curves)
	PixelDraw.draw_pixel_ellipse(self, Vector2.ZERO, 96.0, 58.0, dirt_edge, 4.0)
	PixelDraw.draw_pixel_ellipse(self, Vector2.ZERO, 90.0, 52.0, dirt_core, 4.0)

	# 5) Crisp pixel cobblestones with 1px dark shadow
	for st in _stones:
		var sp: Vector2 = st["pos"]
		var sw: float = float(st["w"])
		var sh: float = float(st["h"])
		draw_rect(Rect2(sp + Vector2(0.0, 1.0), Vector2(sw, sh)), Color(0.18, 0.14, 0.10, 0.40))
		draw_rect(Rect2(sp, Vector2(sw, sh)), st["col"])
