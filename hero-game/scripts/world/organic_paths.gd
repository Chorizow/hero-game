extends Node2D

# Haven Hamlet Gritty 16-bit Pixel Courtyard, Uneven Weathered Bastion Wall,
# Rough Cobblestone Paths, and Gruesome Scorched Wasteland Exterior.

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

const HUB_HALF_W: float = 200.0
const HUB_HALF_H: float = 152.0

var _stones: Array[Dictionary] = []
var _dirt_specks: Array[Dictionary] = []
var _wasteland_specks: Array[Dictionary] = []


func _ready() -> void:
	z_index = -9
	z_as_relative = false
	_generate_gritty_details()
	queue_redraw()


func _generate_gritty_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6501
	# Irregular cobblestones across plaza and paths
	for _i in range(68):
		var px: float = floorf(rng.randf_range(-108.0, 108.0) / 2.0) * 2.0
		var py: float = floorf(rng.randf_range(-64.0, 64.0) / 2.0) * 2.0
		var v: float = rng.randf_range(-0.07, 0.06)
		_stones.append({
			"pos": Vector2(px, py),
			"w": float(rng.randi_range(2, 5)) * 2.0,
			"h": float(rng.randi_range(2, 4)) * 2.0,
			"col": Color(0.44 + v, 0.38 + v, 0.30 + v, rng.randf_range(0.55, 0.85)),
		})
	# Tactile pixel grit speckles on dirt courtyard & paths (matching ground_tile.png grain)
	for _i in range(260):
		var px: float = floorf(rng.randf_range(-132.0, 148.0) / 2.0) * 2.0
		var py: float = floorf(rng.randf_range(-132.0, 68.0) / 2.0) * 2.0
		var dark: bool = rng.randf() < 0.55
		_dirt_specks.append({
			"pos": Vector2(px, py),
			"sz": 2.0 if rng.randf() < 0.72 else 3.0,
			"col": Color(0.24, 0.19, 0.14, 0.52) if dark else Color(0.54, 0.46, 0.34, 0.44),
		})
	# Scorched cracks, ash heaps, and crimson blight veins outside Haven's walls
	for _i in range(320):
		var px: float = floorf(rng.randf_range(-520.0, 520.0) / 2.0) * 2.0
		var py: float = floorf(rng.randf_range(-340.0, 340.0) / 2.0) * 2.0
		if absf(px) < HUB_HALF_W + 18.0 and absf(py) < HUB_HALF_H + 18.0:
			continue
		var r: float = rng.randf()
		var col := Color(0.16, 0.13, 0.14, 0.85)
		if r < 0.25:
			col = Color(0.06, 0.05, 0.07, 0.90) # charred fissure
		elif r < 0.42:
			col = Color(0.28, 0.24, 0.22, 0.72) # ash/bone rubble
		elif r < 0.52:
			col = Color(0.32, 0.10, 0.11, 0.65) # blight stain
		_wasteland_specks.append({
			"pos": Vector2(px, py),
			"w": float(rng.randi_range(2, 7)) * 2.0,
			"h": float(rng.randi_range(2, 4)) * 2.0,
			"col": col,
		})


func _draw_gritty_path(rect: Rect2, edge_col: Color, core_col: Color, rng: RandomNumberGenerator) -> void:
	# Irregular ragged edges (no laser-straight digital rectangles)
	draw_rect(rect.grow(3.0), edge_col)
	draw_rect(rect, core_col)
	var x: float = rect.position.x
	while x < rect.end.x - 4.0:
		var notch: float = float(rng.randi_range(-2, 2))
		draw_rect(Rect2(Vector2(x, rect.position.y - 2.0 + notch), Vector2(6.0, 3.0)), edge_col)
		draw_rect(Rect2(Vector2(x, rect.end.y - 1.0 - notch), Vector2(6.0, 3.0)), edge_col)
		if rng.randf() < 0.55:
			draw_rect(Rect2(Vector2(x + 2.0, rect.position.y + float(rng.randi_range(3, maxi(4, int(rect.size.y) - 6)))), Vector2(float(rng.randi_range(3, 6)), 2.0)), Color(0.52, 0.45, 0.34, 0.52))
		if rng.randf() < 0.45:
			draw_rect(Rect2(Vector2(x + 4.0, rect.position.y + float(rng.randi_range(3, maxi(4, int(rect.size.y) - 6)))), Vector2(4.0, 2.0)), Color(0.26, 0.21, 0.16, 0.48))
		x += 8.0


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	var ink := Color(0.07, 0.05, 0.06, 1.0)
	var dirt_edge := Color(0.28, 0.22, 0.16, 0.92)
	var dirt_core := Color(0.40, 0.33, 0.24, 0.96)

	# 1) Gruesome Scorched Ashen Wasteland outside Haven's walls (no peaceful green outside)
	var ash_col := Color(0.11, 0.09, 0.10, 1.0)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, -HUB_HALF_H - 420.0), Vector2(HUB_HALF_W * 2.0 + 1280.0, 420.0)), ash_col)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, HUB_HALF_H), Vector2(HUB_HALF_W * 2.0 + 1280.0, 420.0)), ash_col)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 640.0, -HUB_HALF_H), Vector2(640.0, HUB_HALF_H * 2.0)), ash_col)
	draw_rect(Rect2(Vector2(HUB_HALF_W, -HUB_HALF_H), Vector2(640.0, HUB_HALF_H * 2.0)), ash_col)

	for ws in _wasteland_specks:
		draw_rect(Rect2(ws["pos"], Vector2(float(ws["w"]), float(ws["h"]))), ws["col"])

	# 2) Heavy Uneven Stone Bastion Perimeter Wall (3/4 elevated top wall + rough bricks)
	var wall_mortar := Color(0.15, 0.14, 0.15, 1.0)
	var wall_top := Color(0.35, 0.33, 0.31, 1.0)
	var top_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H - 22.0), Vector2(HUB_HALF_W * 2.0 + 28.0, 22.0))
	draw_rect(top_wall, wall_mortar)
	draw_rect(Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H - 30.0), Vector2(HUB_HALF_W * 2.0 + 28.0, 8.0)), wall_top)
	# Uneven chipped bricks along north bastion face
	for row_i in range(3):
		var by: float = -HUB_HALF_H - 20.0 + float(row_i) * 7.0
		var bx: float = -HUB_HALF_W - 12.0 + (float(rng.randi_range(4, 9)) if row_i % 2 == 1 else 0.0)
		while bx < HUB_HALF_W + 10.0:
			var bw: float = minf(HUB_HALF_W + 12.0 - bx, float(rng.randi_range(12, 21)))
			var bh: float = float(rng.randi_range(5, 6))
			var j: float = rng.randf_range(-0.06, 0.06)
			var bc := Color(0.31 + j, 0.28 + j, 0.26 + j, 1.0)
			draw_rect(Rect2(Vector2(bx, by), Vector2(bw, bh)), bc)
			draw_rect(Rect2(Vector2(bx, by), Vector2(bw, 1.0)), bc.lightened(0.16))
			if rng.randf() < 0.22:
				draw_rect(Rect2(Vector2(bx + 3.0, by + 2.0), Vector2(3.0, 2.0)), Color(0.18, 0.28, 0.16, 0.75))
			bx += bw + 2.0
	PixelDraw.draw_pixel_box_outline(self, top_wall, ink, 2.0)

	var left_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, -HUB_HALF_H), Vector2(14.0, HUB_HALF_H * 2.0 + 14.0))
	var right_wall := Rect2(Vector2(HUB_HALF_W, -HUB_HALF_H), Vector2(14.0, HUB_HALF_H * 2.0 + 14.0))
	var bot_wall := Rect2(Vector2(-HUB_HALF_W - 14.0, HUB_HALF_H), Vector2(HUB_HALF_W * 2.0 + 28.0, 16.0))
	draw_rect(left_wall, wall_top)
	draw_rect(right_wall, wall_top)
	draw_rect(bot_wall, wall_mortar)
	PixelDraw.draw_pixel_box_outline(self, left_wall, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, right_wall, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, bot_wall, ink, 2.0)

	# 3) Gritty Stepped Cobble Paths inside Haven
	_draw_gritty_path(Rect2(Vector2(-22.0, -134.0), Vector2(44.0, 86.0)), dirt_edge, dirt_core, rng)
	_draw_gritty_path(Rect2(Vector2(-146.0, -6.0), Vector2(72.0, 32.0)), dirt_edge, dirt_core, rng)
	_draw_gritty_path(Rect2(Vector2(76.0, -6.0), Vector2(74.0, 32.0)), dirt_edge, dirt_core, rng)
	_draw_gritty_path(Rect2(Vector2(104.0, 22.0), Vector2(48.0, 48.0)), dirt_edge, Color(0.35, 0.29, 0.21, 0.94), rng)

	# 4) Stepped Pixel Central Courtyard
	PixelDraw.draw_pixel_ellipse(self, Vector2.ZERO, 96.0, 58.0, dirt_edge, 4.0)
	PixelDraw.draw_pixel_ellipse(self, Vector2.ZERO, 90.0, 52.0, dirt_core, 4.0)

	# 5) Gritty soil speckles inside plaza/paths
	for sp in _dirt_specks:
		var p: Vector2 = sp["pos"]
		var in_plaza: bool = (p.x * p.x) / (88.0 * 88.0) + (p.y * p.y) / (50.0 * 50.0) <= 1.0
		var in_north: bool = absf(p.x) <= 21.0 and p.y >= -132.0 and p.y <= -44.0
		var in_side: bool = p.y >= -6.0 and p.y <= 26.0 and absf(p.x) <= 144.0
		if in_plaza or in_north or in_side:
			var sz: float = float(sp["sz"])
			draw_rect(Rect2(p, Vector2(sz, sz)), sp["col"])

	# 6) Uneven weathered cobblestones with dark shadow
	for st in _stones:
		var sp: Vector2 = st["pos"]
		var sw: float = float(st["w"])
		var sh: float = float(st["h"])
		if (sp.x * sp.x) / (86.0 * 86.0) + (sp.y * sp.y) / (48.0 * 48.0) > 1.0:
			continue
		draw_rect(Rect2(sp + Vector2(0.0, 1.0), Vector2(sw, sh)), Color(0.14, 0.11, 0.08, 0.52))
		draw_rect(Rect2(sp, Vector2(sw, sh)), st["col"])
		draw_rect(Rect2(sp, Vector2(sw, 1.0)), (st["col"] as Color).lightened(0.16))
