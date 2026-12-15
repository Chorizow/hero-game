extends Node2D

# Draws wavy, organic dirt/cobble paths and rounded Haven Hamlet courtyard
# with roughed pebble edges so the world has zero rigid straight road rectangles.

var _stones: Array[Dictionary] = []


func _ready() -> void:
	z_index = -9
	_generate_stepping_stones()
	queue_redraw()


func _generate_stepping_stones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6501
	# Scatter subtle organic cobblestones inside Haven Hamlet courtyard
	for _i in range(42):
		var ang := rng.randf_range(0.0, TAU)
		var rad := sqrt(rng.randf()) * 78.0
		var pos := Vector2(cos(ang) * rad * 1.18, sin(ang) * rad * 0.72)
		_stones.append({
			"pos": pos,
			"r": rng.randf_range(2.2, 4.4),
			"col": Color(0.46, 0.41, 0.33, rng.randf_range(0.32, 0.58)),
		})


func _draw_wavy_path(points: Array[Vector2], half_width: float, edge_col: Color, core_col: Color, seed_offset: float) -> void:
	if points.size() < 2:
		return
	var sampled: Array[Vector2] = []
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var seg_len := a.distance_to(b)
		var steps := maxi(4, int(ceilf(seg_len / 10.0)))
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x)
		for s in range(steps):
			var t := float(s) / float(steps)
			var base_p := a.lerp(b, t)
			var wave := sin((float(i) * 2.1 + t * PI) * 1.4 + seed_offset) * 9.5
			var micro := cos((base_p.x + base_p.y) * 0.045 + seed_offset) * 3.5
			sampled.append(base_p + perp * (wave + micro))
	sampled.append(points[points.size() - 1])

	# Roughed outer dirt shoulder
	for idx in range(sampled.size()):
		var p: Vector2 = sampled[idx]
		var wobble := 1.0 + 0.16 * sin(float(idx) * 1.7 + seed_offset)
		draw_circle(p, (half_width + 4.5) * wobble, edge_col)
	# Warm inner trodden path
	for idx in range(sampled.size()):
		var p: Vector2 = sampled[idx]
		var wobble := 1.0 + 0.12 * cos(float(idx) * 2.1 + seed_offset)
		draw_circle(p, half_width * wobble, core_col)
	# Subtle center pebbles
	for idx in range(0, sampled.size(), 3):
		var p: Vector2 = sampled[idx]
		var off := Vector2(sin(float(idx) * 3.1) * half_width * 0.4, cos(float(idx) * 2.7) * half_width * 0.4)
		draw_circle(p + off, 2.2, Color(0.56, 0.50, 0.40, 0.45))


func _draw() -> void:
	var dirt_edge := Color(0.32, 0.28, 0.21, 0.72)
	var dirt_core := Color(0.42, 0.36, 0.27, 0.88)
	var ash_edge := Color(0.30, 0.22, 0.21, 0.72)
	var ash_core := Color(0.39, 0.29, 0.26, 0.86)
	var crypt_edge := Color(0.24, 0.27, 0.34, 0.75)
	var crypt_core := Color(0.32, 0.36, 0.44, 0.88)

	# 1. East Winding Trail (Haven -> Ashen Wastes)
	_draw_wavy_path([Vector2(76, 2), Vector2(180, -8), Vector2(280, 6), Vector2(365, -2), Vector2(445, 8)], 15.0, dirt_edge, dirt_core, 0.6)
	_draw_wavy_path([Vector2(310, 2), Vector2(410, -4), Vector2(530, 48), Vector2(585, 118)], 13.0, ash_edge, ash_core, 1.9)

	# 2. West & North-West Winding Trail (Haven -> Sunken Crypt)
	_draw_wavy_path([Vector2(-78, 0), Vector2(-190, 12), Vector2(-325, -8), Vector2(-445, 4), Vector2(-505, -28)], 14.5, dirt_edge, dirt_core, 2.4)
	_draw_wavy_path([Vector2(-505, -28), Vector2(-496, -110), Vector2(-512, -195), Vector2(-510, -280)], 15.5, crypt_edge, crypt_core, 3.7)

	# 3. South Winding Forest Trail (Haven -> Mossbound Glade)
	_draw_wavy_path([Vector2(-4, 54), Vector2(-28, 135), Vector2(-12, 220), Vector2(-52, 295), Vector2(-58, 365)], 13.0, dirt_edge, dirt_core, 4.8)

	# 4. Rounded Organic Haven Hamlet Courtyard (replaces boxy plaza rectangle)
	var ring_pts := 24
	for layer_idx in range(2):
		var rx := 102.0 if layer_idx == 0 else 92.0
		var ry := 64.0 if layer_idx == 0 else 56.0
		var col := dirt_edge if layer_idx == 0 else Color(0.41, 0.36, 0.29, 0.92)
		var poly := PackedVector2Array()
		for i in range(ring_pts):
			var a := (TAU / float(ring_pts)) * float(i)
			var bump := 1.0 + 0.055 * sin(a * 5.0) + 0.035 * cos(a * 3.0)
			poly.append(Vector2(cos(a) * rx * bump, sin(a) * ry * bump))
		draw_colored_polygon(poly, col)

	# Subtle worn cobblestones inside Haven Courtyard
	for st in _stones:
		draw_circle(st["pos"], float(st["r"]), st["col"])
