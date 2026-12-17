extends Node2D
class_name TelegraphOverlay

# Crisp 32-Bit Pixel-Art Combat Telegraph Overlay (Ashbound):
# Rasterizes cones, charge lanes, archer sightlines, and radial AoE circles
# onto a pixel-grid ImageTexture drawn with TEXTURE_FILTER_NEAREST so every
# enemy indicator matches the game's pixel art (zero smooth HD vector polygons).

var shape_kind: String = "cone" # "cone", "lane", "line", "circle"
var length: float = 40.0
var width: float = 18.0
var half_angle: float = 0.55
var progress: float = 0.0
var parry_ready: bool = false
var unblockable: bool = false
var base_color: Color = Color(1.0, 0.34, 0.22, 1.0)
var _pulse_t: float = 0.0

var _tex: ImageTexture = null
var _tex_origin: Vector2 = Vector2.ZERO
var _last_key: String = ""
const PX_SCALE: float = 1.0 # 1 texel = 1 world pixel (crisp at 640x360 base res)


func _ready() -> void:
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_t += delta * 9.0
	_rebuild_if_needed()


func show_cone(p_radius: float, p_half_angle: float, p_color: Color = Color(1.0, 0.34, 0.22, 1.0)) -> void:
	shape_kind = "cone"
	length = p_radius
	half_angle = p_half_angle
	base_color = p_color
	progress = 0.0
	parry_ready = false
	unblockable = false
	visible = true
	_last_key = ""
	_rebuild_if_needed()


func show_lane(p_length: float, p_width: float, p_color: Color = Color(1.0, 0.36, 0.18, 1.0)) -> void:
	shape_kind = "lane"
	length = p_length
	width = p_width
	base_color = p_color
	progress = 0.0
	parry_ready = false
	unblockable = false
	visible = true
	_last_key = ""
	_rebuild_if_needed()


func show_line(p_length: float, p_color: Color = Color(1.0, 0.44, 0.24, 1.0)) -> void:
	shape_kind = "line"
	length = p_length
	base_color = p_color
	progress = 0.0
	parry_ready = false
	unblockable = false
	visible = true
	_last_key = ""
	_rebuild_if_needed()


func show_circle(p_radius: float, p_color: Color = Color(1.0, 0.28, 0.22, 1.0), p_unblockable: bool = false) -> void:
	shape_kind = "circle"
	length = p_radius
	base_color = p_color
	progress = 0.0
	parry_ready = false
	unblockable = p_unblockable
	visible = true
	_last_key = ""
	_rebuild_if_needed()


func update_state(p_progress: float, p_parry_ready: bool = false, p_unblockable: bool = false) -> void:
	progress = clampf(p_progress, 0.0, 1.0)
	parry_ready = p_parry_ready
	unblockable = p_unblockable
	if visible:
		_rebuild_if_needed()


func hide_telegraph() -> void:
	visible = false
	progress = 0.0
	parry_ready = false


func _rebuild_if_needed() -> void:
	var q_prog: int = int(roundf(progress * 18.0))
	var q_pulse: int = int(floorf(_pulse_t * 0.8)) % 4
	var key: String = "%s|%d|%d|%d|%d|%d|%d|%d" % [
		shape_kind,
		int(roundf(length)),
		int(roundf(width)),
		int(roundf(half_angle * 100.0)),
		q_prog,
		1 if parry_ready else 0,
		1 if unblockable else 0,
		q_pulse,
	]
	if key == _last_key and _tex != null:
		return
	_last_key = key

	var col: Color = base_color
	if unblockable:
		col = Color(1.0, 0.18, 0.22, 1.0)
	elif parry_ready:
		col = Color(1.0, 0.86, 0.38, 1.0)
	var dark_outline := Color(0.07, 0.03, 0.06, 0.88)
	var edge_col := Color(1.0, 0.96, 0.78, 0.98) if parry_ready else Color(col.r, col.g, col.b, 0.96)
	var lead_col := Color(1.0, 0.96, 0.84, 0.96) if parry_ready else Color(1.0, 0.84, 0.48, 0.94)

	match shape_kind:
		"cone":
			_rasterize_cone(col, edge_col, lead_col, dark_outline)
		"lane":
			_rasterize_lane(col, edge_col, lead_col, dark_outline, q_pulse)
		"line":
			_rasterize_line(col, edge_col, dark_outline)
		"circle":
			_rasterize_circle(col, edge_col, lead_col, dark_outline)
	queue_redraw()


func _draw() -> void:
	if not visible or _tex == null:
		return
	var sz := Vector2(float(_tex.get_width()), float(_tex.get_height())) * PX_SCALE
	draw_texture_rect(_tex, Rect2(_tex_origin, sz), false)


func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _draw_px_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	var cx: int = x0
	var cy: int = y0
	while true:
		_set_px(img, cx, cy, col)
		if cx == x1 and cy == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			cx += sx
		if e2 <= dx:
			err += dx
			cy += sy


func _rasterize_cone(col: Color, edge_col: Color, lead_col: Color, dark_outline: Color) -> void:
	var r_max: float = maxf(8.0, length)
	var pad: int = 4
	var min_x: int = -pad
	var max_x: int = int(ceilf(r_max)) + pad
	var half_y: int = int(ceilf(r_max * sin(minf(half_angle, PI * 0.5)))) + pad
	if half_angle > PI * 0.5:
		min_x = -int(ceilf(r_max)) - pad
		half_y = int(ceilf(r_max)) + pad
	var w: int = maxi(8, max_x - min_x + 1)
	var h: int = maxi(8, half_y * 2 + 1)
	_tex_origin = Vector2(float(min_x), float(-half_y))

	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var r_fill: float = r_max * progress
	var fill_a: float = lerpf(0.24, 0.56, progress)
	var base_fill := Color(col.r, col.g, col.b, 0.24)
	var sweep_fill := Color(col.r, col.g, col.b, fill_a)
	var sin_ha: float = sin(half_angle)
	var cos_ha: float = cos(half_angle)

	for py in range(h):
		var wy: float = float(py - half_y)
		for px in range(w):
			var wx: float = float(px + min_x)
			var r: float = sqrt(wx * wx + wy * wy)
			if r > r_max + 2.2:
				continue
			var ang: float = atan2(wy, wx)
			var abs_ang: float = absf(ang)
			# Perpendicular distance from the two radial boundary rays
			var perp_d: float = absf(wx * sin_ha - absf(wy) * cos_ha)
			var in_ang: bool = abs_ang <= half_angle
			var on_ray: bool = r <= r_max + 1.0 and wx * cos_ha + absf(wy) * sin_ha >= -0.5

			if in_ang and r <= r_max:
				var near_arc: bool = (r_max - r) <= 1.2
				var near_ray: bool = perp_d <= 1.15
				if near_arc or near_ray:
					img.set_pixel(px, py, edge_col)
				elif progress > 0.03 and absf(r - r_fill) <= 1.0:
					img.set_pixel(px, py, lead_col)
				elif progress > 0.03 and r < r_fill:
					img.set_pixel(px, py, sweep_fill)
				elif ((px + py) % 2) == 0:
					img.set_pixel(px, py, base_fill)
			else:
				# Crisp 1px dark outline right outside the cone perimeter
				var out_arc: bool = in_ang and r > r_max and r <= r_max + 1.3
				var out_ray: bool = on_ray and (not in_ang) and perp_d <= 1.3
				if out_arc or out_ray:
					img.set_pixel(px, py, dark_outline)

	# Pixel-stepped warning chevrons along centerline
	var chev_n: int = maxi(1, int(r_max / 20.0))
	for c in range(1, chev_n + 1):
		var cr: float = (float(c) / float(chev_n + 1)) * r_max
		var span: float = minf(half_angle * 0.50, 0.30)
		var tip_x: int = int(roundf(cr + 4.0)) - min_x
		var tip_y: int = half_y
		var p_top := Vector2.from_angle(-span) * (cr - 2.0)
		var p_bot := Vector2.from_angle(span) * (cr - 2.0)
		var chev_col := Color(1.0, 0.96, 0.84, 0.86 if (cr / r_max) <= progress else 0.42)
		_draw_px_line(img, int(roundf(p_top.x)) - min_x, int(roundf(p_top.y)) + half_y, tip_x, tip_y, chev_col)
		_draw_px_line(img, int(roundf(p_bot.x)) - min_x, int(roundf(p_bot.y)) + half_y, tip_x, tip_y, chev_col)

	_tex = ImageTexture.create_from_image(img)


func _rasterize_lane(col: Color, edge_col: Color, lead_col: Color, dark_outline: Color, q_pulse: int) -> void:
	var pad: int = 3
	var start_x: int = 6
	var lane_w: int = maxi(8, int(roundf(length)))
	var lane_h: int = maxi(6, int(roundf(width)))
	var hw: int = lane_h / 2
	var w: int = lane_w + pad * 2 + 2
	var h: int = lane_h + pad * 2 + 2
	_tex_origin = Vector2(float(start_x - pad), float(-hw - pad))

	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var x0: int = pad
	var y0: int = pad
	var x1: int = pad + lane_w
	var y1: int = pad + lane_h
	var fill_x: int = x0 + int(roundf(float(lane_w) * progress))
	var base_fill := Color(col.r, col.g, col.b, 0.22)
	var sweep_fill := Color(col.r, col.g, col.b, lerpf(0.26, 0.56, progress))

	for py in range(y0 - 1, y1 + 2):
		for px in range(x0 - 1, x1 + 2):
			if px == x0 - 1 or px == x1 + 1 or py == y0 - 1 or py == y1 + 1:
				_set_px(img, px, py, dark_outline)
			elif px == x0 or px == x1 or py == y0 or py == y1:
				_set_px(img, px, py, edge_col)
			elif progress > 0.02 and px == fill_x:
				_set_px(img, px, py, lead_col)
			elif progress > 0.02 and px < fill_x:
				_set_px(img, px, py, sweep_fill)
			elif ((px + py) % 2) == 0:
				_set_px(img, px, py, base_fill)

	# Stepped pixel chevrons scrolling forward
	var spacing: int = 16
	var scroll: int = (q_pulse * 4) % spacing
	var cx: int = x0 + 6 + scroll
	var cy: int = pad + hw
	var arm_h: int = maxi(2, int(float(hw) * 0.55))
	while cx < x1 - 5:
		var ch_col := Color(1.0, 0.96, 0.84, 0.86 if cx <= fill_x else 0.45)
		_draw_px_line(img, cx - 3, cy - arm_h, cx + 2, cy, ch_col)
		_draw_px_line(img, cx - 3, cy + arm_h, cx + 2, cy, ch_col)
		cx += spacing

	_tex = ImageTexture.create_from_image(img)


func _rasterize_line(col: Color, edge_col: Color, dark_outline: Color) -> void:
	var start_x: int = 8
	var line_len: int = maxi(12, int(roundf(length)))
	var pad_y: int = 12
	var w: int = line_len + 10
	var h: int = pad_y * 2 + 1
	_tex_origin = Vector2(float(start_x - 2), float(-pad_y))

	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var cy: int = pad_y
	var x0: int = 2
	var x1: int = 2 + line_len
	var spread: int = int(roundf(lerpf(8.0, 1.0, progress)))
	var rail_col := Color(col.r, col.g, col.b, lerpf(0.35, 0.82, progress))
	_draw_px_line(img, x0, cy - spread, x1, cy - maxi(0, spread / 4), rail_col)
	_draw_px_line(img, x0, cy + spread, x1, cy + maxi(0, spread / 4), rail_col)

	# Dark-outlined dashed 1px center beam
	var beam_col := Color(1.0, 0.96, 0.76, 0.98) if (parry_ready or progress > 0.78) else edge_col
	for px in range(x0, x1):
		var dash_phase: int = (px - x0) % 10
		if dash_phase < 6:
			_set_px(img, px, cy - 1, dark_outline)
			_set_px(img, px, cy + 1, dark_outline)
			_set_px(img, px, cy, beam_col)

	# Pixel diamond reticle at the tip
	var tip_r: int = 2 if progress < 0.6 else 3
	for dy in range(-tip_r, tip_r + 1):
		for dx in range(-tip_r, tip_r + 1):
			var md: int = absi(dx) + absi(dy)
			if md <= tip_r:
				_set_px(img, x1 + dx, cy + dy, beam_col)
			elif md == tip_r + 1:
				_set_px(img, x1 + dx, cy + dy, dark_outline)

	_tex = ImageTexture.create_from_image(img)


func _rasterize_circle(col: Color, edge_col: Color, lead_col: Color, dark_outline: Color) -> void:
	var r_max: float = maxf(6.0, length)
	var pad: int = 4
	var half: int = int(ceilf(r_max)) + pad
	var sz: int = half * 2 + 1
	_tex_origin = Vector2(float(-half), float(-half))

	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var r_fill: float = r_max * progress
	var base_fill := Color(col.r, col.g, col.b, 0.22)
	var sweep_fill := Color(col.r, col.g, col.b, lerpf(0.24, 0.56, progress))

	for py in range(sz):
		var wy: float = float(py - half)
		for px in range(sz):
			var wx: float = float(px - half)
			var r: float = sqrt(wx * wx + wy * wy)
			if r > r_max + 1.5:
				continue
			if r > r_max:
				img.set_pixel(px, py, dark_outline)
			elif r >= r_max - 1.2:
				img.set_pixel(px, py, edge_col)
			elif progress > 0.03 and absf(r - r_fill) <= 1.0:
				img.set_pixel(px, py, lead_col)
			elif progress > 0.03 and r < r_fill:
				img.set_pixel(px, py, sweep_fill)
			elif ((px + py) % 2) == 0:
				img.set_pixel(px, py, base_fill)

	# 4 crisp cardinal danger ticks
	var tick_col := Color(1.0, 0.96, 0.84, 0.94)
	var ir: int = int(roundf(r_max))
	for t in range(-3, 3):
		_set_px(img, half + ir + t, half, tick_col)
		_set_px(img, half - ir - t, half, tick_col)
		_set_px(img, half, half + ir + t, tick_col)
		_set_px(img, half, half - ir - t, tick_col)

	_tex = ImageTexture.create_from_image(img)
