extends RefCounted

# PixelDraw — Pure 16-bit pixel-stepped geometry helpers (ZERO smooth anti-aliased circles or curves).
# All shapes snap cleanly to a pixel grid step (1px or 2px) using horizontal scanline draw_rect calls.


static func draw_pixel_disc(ci: CanvasItem, center: Vector2, radius: float, color: Color, step: float = 2.0) -> void:
	if radius <= 0.5 or color.a <= 0.001:
		return
	var r: float = maxf(step, roundf(radius / step) * step)
	var cx: float = roundf(center.x)
	var cy: float = roundf(center.y)
	var y: float = -r
	while y <= r:
		var inner: float = r * r - y * y
		if inner >= 0.0:
			var half_w: float = roundf(sqrt(inner) / step) * step
			if half_w >= step * 0.5:
				ci.draw_rect(Rect2(Vector2(cx - half_w, cy + y - step * 0.5), Vector2(half_w * 2.0, step)), color)
		y += step


static func draw_pixel_ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, step: float = 1.0, outline_col: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	if rx <= 0.5 or ry <= 0.5:
		return
	var cx: float = roundf(center.x)
	var cy: float = roundf(center.y)
	if color.a > 0.001:
		var y: float = -ry
		while y <= ry:
			var norm_y: float = y / ry
			var inside: float = 1.0 - norm_y * norm_y
			if inside >= 0.0:
				var half_w: float = roundf((rx * sqrt(inside)) / step) * step
				if half_w >= step * 0.5:
					ci.draw_rect(Rect2(Vector2(cx - half_w, cy + y - step * 0.5), Vector2(half_w * 2.0, step)), color)
			y += step
	if outline_col.a > 0.001:
		var rx_in: float = maxf(0.0, rx - step)
		var ry_in: float = maxf(0.0, ry - step)
		var yo: float = -ry
		while yo <= ry:
			var norm_yo: float = yo / ry
			var out_inside: float = 1.0 - norm_yo * norm_yo
			if out_inside >= 0.0:
				var hw_out: float = roundf((rx * sqrt(out_inside)) / step) * step
				if hw_out >= step * 0.5:
					var has_inner: bool = rx_in > 0.5 and ry_in > 0.5 and absf(yo) <= ry_in
					if not has_inner:
						ci.draw_rect(Rect2(Vector2(cx - hw_out, cy + yo - step * 0.5), Vector2(hw_out * 2.0, step)), outline_col)
					else:
						var norm_yi: float = yo / ry_in
						var in_inside: float = maxf(0.0, 1.0 - norm_yi * norm_yi)
						var hw_in: float = roundf((rx_in * sqrt(in_inside)) / step) * step
						var seg_w: float = maxf(step, hw_out - hw_in)
						ci.draw_rect(Rect2(Vector2(cx - hw_out, cy + yo - step * 0.5), Vector2(seg_w, step)), outline_col)
						ci.draw_rect(Rect2(Vector2(cx + hw_in, cy + yo - step * 0.5), Vector2(seg_w, step)), outline_col)
			yo += step


static func draw_pixel_ring(ci: CanvasItem, center: Vector2, radius: float, color: Color, thickness: float = 2.0, step: float = 2.0) -> void:
	if radius <= 1.0 or color.a <= 0.001:
		return
	var r_out: float = maxf(step, roundf(radius / step) * step)
	var r_in: float = maxf(0.0, r_out - maxf(step, thickness))
	var cx: float = roundf(center.x)
	var cy: float = roundf(center.y)
	var y: float = -r_out
	while y <= r_out:
		var out_sq: float = r_out * r_out - y * y
		if out_sq >= 0.0:
			var hw_out: float = roundf(sqrt(out_sq) / step) * step
			var in_sq: float = r_in * r_in - y * y
			if in_sq <= 0.0:
				if hw_out >= step * 0.5:
					ci.draw_rect(Rect2(Vector2(cx - hw_out, cy + y - step * 0.5), Vector2(hw_out * 2.0, step)), color)
			else:
				var hw_in: float = roundf(sqrt(in_sq) / step) * step
				var seg_w: float = maxf(step, hw_out - hw_in)
				ci.draw_rect(Rect2(Vector2(cx - hw_out, cy + y - step * 0.5), Vector2(seg_w, step)), color)
				ci.draw_rect(Rect2(Vector2(cx + hw_in, cy + y - step * 0.5), Vector2(seg_w, step)), color)
		y += step


static func draw_pixel_diamond(ci: CanvasItem, center: Vector2, radius: float, fill_col: Color, step: float = 1.0, outline_col: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var r: float = maxf(2.0, roundf(radius))
	var cx: float = roundf(center.x)
	var cy: float = roundf(center.y)
	if outline_col.a > 0.01:
		var ro: float = r + step
		var yo: float = -ro
		while yo <= ro:
			var hw: float = maxf(step, roundf(ro - absf(yo)))
			ci.draw_rect(Rect2(Vector2(cx - hw, cy + yo - step * 0.5), Vector2(hw * 2.0, step)), outline_col)
			yo += step
	var y: float = -r
	while y <= r:
		var hw2: float = maxf(step, roundf(r - absf(y)))
		ci.draw_rect(Rect2(Vector2(cx - hw2, cy + y - step * 0.5), Vector2(hw2 * 2.0, step)), fill_col)
		y += step


static func draw_pixel_box_outline(ci: CanvasItem, rect: Rect2, border_col: Color, border_px: float = 1.0) -> void:
	if border_col.a <= 0.001:
		return
	var r := Rect2(Vector2(roundf(rect.position.x), roundf(rect.position.y)), Vector2(roundf(rect.size.x), roundf(rect.size.y)))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, border_px)), border_col)
	ci.draw_rect(Rect2(Vector2(r.position.x, r.end.y - border_px), Vector2(r.size.x, border_px)), border_col)
	ci.draw_rect(Rect2(r.position, Vector2(border_px, r.size.y)), border_col)
	ci.draw_rect(Rect2(Vector2(r.end.x - border_px, r.position.y), Vector2(border_px, r.size.y)), border_col)
