extends Control

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

@export var full_map_mode: bool = false

const WORLD_RECT := Rect2(-800.0, -600.0, 1600.0, 1200.0)
const MINI_WORLD_RADIUS: float = 340.0

var _world: Node2D = null
var _hero: Node2D = null
var _qm: Node = null
var _pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(world: Node2D, hero: Node2D, qm: Node) -> void:
	_world = world
	_hero = hero
	_qm = qm


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse += delta * 5.0
	queue_redraw()


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return
	if full_map_mode:
		_draw_full_map()
	else:
		_draw_circular_minimap()


func _draw_circular_minimap() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 2.0
	if radius <= 4.0:
		return
	var hero_pos := _hero.global_position if (_hero != null and is_instance_valid(_hero)) else Vector2.ZERO
	var scale_px := radius / MINI_WORLD_RADIUS

	# Circular dark backdrop + biome tint
	draw_circle(center, radius, Color(0.08, 0.11, 0.12, 0.88))

	# Subtle biome quadrant tints strictly clipped inside the circle (zero spillover!)
	var sample_step := 3
	var half_s := 1.5
	var inner_r := radius - 2.0
	var r_sq := inner_r * inner_r
	for sy in range(-int(radius), int(radius) + 1, sample_step):
		for sx in range(-int(radius), int(radius) + 1, sample_step):
			var ex := absf(float(sx)) + half_s
			var ey := absf(float(sy)) + half_s
			if (ex * ex + ey * ey) > r_sq:
				continue
			var wp := hero_pos + Vector2(float(sx), float(sy)) / scale_px
			var col := Color(0.16, 0.28, 0.17, 0.88)
			if wp.x > 280.0:
				col = Color(0.26, 0.16, 0.16, 0.88)
			elif wp.x < -240.0 and wp.y < -180.0:
				col = Color(0.14, 0.17, 0.25, 0.90)
			elif wp.y > 270.0 and absf(wp.x) < 220.0:
				col = Color(0.14, 0.30, 0.22, 0.90)
			# Roads & Haven plaza highlight
			if (absf(wp.x) < 100.0 and absf(wp.y) < 64.0) or (wp.x >= 100.0 and wp.x <= 440.0 and absf(wp.y) < 18.0) or (wp.x >= -525.0 and wp.x <= -100.0 and absf(wp.y) < 16.0) or (wp.x >= -525.0 and wp.x <= -485.0 and wp.y >= -200.0 and wp.y <= 20.0):
				col = Color(0.42, 0.36, 0.27, 0.90)
			draw_rect(Rect2(center + Vector2(float(sx) - half_s, float(sy) - half_s), Vector2(sample_step, sample_step)), col)

	# Helper to map world pos strictly inside circle
	var max_r := radius - 4.0

	# Campfires (orange — all 3 bonfires)
	for cf_pos in [Vector2(-56, -24), Vector2(360, 0), Vector2(-430, -165)]:
		var rel: Vector2 = (cf_pos - hero_pos) * scale_px
		if rel.length() <= max_r:
			draw_circle(center + rel, 2.2, Color(1.0, 0.62, 0.2, 1.0))

	# Quest Board (gold square)
	var qb_rel := (Vector2(56, -24) - hero_pos) * scale_px
	if qb_rel.length() <= max_r:
		draw_rect(Rect2(center + qb_rel - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.9, 0.35, 1.0))

	# Unopened chests
	for node in get_tree().get_nodes_in_group("loot_chest"):
		var ch := node as Node2D
		if ch != null and is_instance_valid(ch) and not bool(ch.get("is_opened")):
			var rel := (ch.global_position - hero_pos) * scale_px
			if rel.length() <= max_r:
				draw_rect(Rect2(center + rel - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.95, 0.74, 0.28, 0.95))

	# Enemies & Bosses
	for node in get_tree().get_nodes_in_group("enemy"):
		var en := node as Node2D
		if en == null or not is_instance_valid(en):
			continue
		var rel := (en.global_position - hero_pos) * scale_px
		if rel.length() <= max_r:
			var is_boss := "boss_tag" in en
			if is_boss:
				var pr := 2.8 + 0.6 * sin(_pulse)
				draw_circle(center + rel, pr, Color(1.0, 0.24, 0.26, 0.98))
				draw_arc(center + rel, pr + 1.2, 0.0, TAU, 12, Color(1.0, 0.85, 0.35, 0.9), 1.0)
			else:
				draw_circle(center + rel, 1.4, Color(0.95, 0.32, 0.30, 0.9))

	# Souls Death Pile (pulsing cyan-gold beacon)
	for node in get_tree().get_nodes_in_group("death_pile"):
		var dp := node as Node2D
		if dp != null and is_instance_valid(dp):
			var drel := (dp.global_position - hero_pos) * scale_px
			var dpos := center + (drel if drel.length() <= max_r else drel.normalized() * (radius - 2.0))
			draw_circle(dpos, 2.6 + 0.6 * sin(_pulse), Color(0.55, 1.0, 0.78, 0.98))
			draw_arc(dpos, 4.0, 0.0, TAU, 10, Color(1.0, 0.88, 0.35, 0.95), 1.0)

	# Companions
	for node in get_tree().get_nodes_in_group("companion"):
		var comp := node as Node2D
		if comp != null and is_instance_valid(comp):
			var rel := (comp.global_position - hero_pos) * scale_px
			if rel.length() <= max_r:
				draw_circle(center + rel, 1.6, Color(0.38, 0.88, 1.0, 0.96))

	# Quest markers & perimeter compass pips
	if _qm != null and _qm.has_method("get_active_markers"):
		var markers: Array = _qm.get_active_markers()
		for m in markers:
			var mpos: Vector2 = m["pos"]
			var kind: String = m["kind"]
			var col := Color(0.42, 1.0, 0.62, 1.0) if kind == "turnin" else Color(1.0, 0.88, 0.28, 1.0)
			var rel := (mpos - hero_pos) * scale_px
			if rel.length() <= max_r:
				var rad := 3.0 + 0.7 * sin(_pulse)
				draw_arc(center + rel, rad, 0.0, TAU, 12, col, 1.1)
				draw_circle(center + rel, 1.5, col)
			else:
				var edge := center + rel.normalized() * (radius - 2.0)
				draw_circle(edge, 2.3, col)

	# Hero arrow at center
	if _hero != null and is_instance_valid(_hero):
		var fdir: Vector2 = _hero.facing_direction if "facing_direction" in _hero else Vector2.RIGHT
		var perp := Vector2(-fdir.y, fdir.x)
		var arrow := PackedVector2Array([
			center + fdir * 4.2,
			center - fdir * 2.5 + perp * 2.5,
			center - fdir * 2.5 - perp * 2.5,
		])
		draw_colored_polygon(arrow, Color(1.0, 0.98, 0.92, 1.0))

	# Crisp Dragon's Dogma-style double ring rim + North pip
	draw_arc(center, radius + 0.5, 0.0, TAU, 40, Color(0.06, 0.07, 0.10, 0.95), 2.5)
	draw_arc(center, radius, 0.0, TAU, 40, Color(0.72, 0.59, 0.35, 0.96), 1.3)
	draw_arc(center, radius - 1.5, 0.0, TAU, 40, Color(0.24, 0.20, 0.14, 0.7), 0.8)

	# North marker
	var n_pos := center + Vector2(0.0, -radius)
	draw_circle(n_pos, 4.2, Color(0.08, 0.09, 0.12, 0.95))
	draw_arc(n_pos, 4.2, 0.0, TAU, 12, Color(0.78, 0.66, 0.40, 0.95), 0.9)
	var font := UiTheme.get_pixel_font()
	draw_string(font, n_pos + Vector2(-2.2, 2.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(1.0, 0.92, 0.62, 1.0))


func _world_to_map(world_pos: Vector2, view_rect: Rect2) -> Vector2:
	var nx := (world_pos.x - view_rect.position.x) / maxf(1.0, view_rect.size.x)
	var ny := (world_pos.y - view_rect.position.y) / maxf(1.0, view_rect.size.y)
	return Vector2(nx * size.x, ny * size.y)


func _draw_clipped_rect(world_box: Rect2, view_rect: Rect2, col: Color) -> void:
	var inter := world_box.intersection(view_rect)
	if inter.size.x <= 0.0 or inter.size.y <= 0.0:
		return
	var tl := _world_to_map(inter.position, view_rect)
	var br := _world_to_map(inter.position + inter.size, view_rect)
	draw_rect(Rect2(tl, br - tl), col)


func _draw_full_map() -> void:
	var view_rect := WORLD_RECT
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.11, 0.94))
	_draw_clipped_rect(Rect2(-800, -600, 1600, 1200), view_rect, Color(0.18, 0.30, 0.18, 0.95))
	_draw_clipped_rect(Rect2(280, -600, 520, 1200), view_rect, Color(0.28, 0.17, 0.17, 0.95))
	_draw_clipped_rect(Rect2(-780, -580, 540, 400), view_rect, Color(0.16, 0.19, 0.26, 0.95))

	var road_col := Color(0.45, 0.38, 0.28, 0.88)
	_draw_clipped_rect(Rect2(-100, -64, 200, 128), view_rect, Color(0.42, 0.37, 0.30, 0.92))
	_draw_clipped_rect(Rect2(100, -18, 340, 36), view_rect, road_col)
	_draw_clipped_rect(Rect2(-525, -200, 40, 220), view_rect, road_col)
	_draw_clipped_rect(Rect2(-525, -16, 425, 32), view_rect, road_col)

	var wall_col := Color(0.55, 0.60, 0.68, 0.95)
	_draw_clipped_rect(Rect2(-770, -575, 520, 20), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-770, -575, 20, 380), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-270, -575, 20, 380), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-770, -205, 190, 20), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-440, -205, 190, 20), view_rect, wall_col)

	var r_scale := 1.5
	for cf_pos in [Vector2(-56, -24), Vector2(360, 0)]:
		var p := _world_to_map(cf_pos, view_rect)
		draw_circle(p, 2.4 * r_scale, Color(1.0, 0.62, 0.2, 1.0))

	var qbp := _world_to_map(Vector2(56, -24), view_rect)
	draw_rect(Rect2(qbp - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.9, 0.35, 1.0))

	for node in get_tree().get_nodes_in_group("loot_chest"):
		var ch := node as Node2D
		if ch != null and is_instance_valid(ch) and not bool(ch.get("is_opened")):
			var p := _world_to_map(ch.global_position, view_rect)
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.95, 0.72, 0.25, 0.95))

	for node in get_tree().get_nodes_in_group("enemy"):
		var en := node as Node2D
		if en == null or not is_instance_valid(en):
			continue
		var p := _world_to_map(en.global_position, view_rect)
		if "boss_tag" in en:
			var pr := (3.0 + 0.7 * sin(_pulse)) * r_scale
			draw_circle(p, pr, Color(1.0, 0.24, 0.26, 0.98))
			draw_arc(p, pr + 1.5, 0.0, TAU, 12, Color(1.0, 0.85, 0.35, 0.9), 1.2)
		else:
			draw_circle(p, 1.6 * r_scale, Color(0.95, 0.32, 0.30, 0.88))

	for node in get_tree().get_nodes_in_group("companion"):
		var comp := node as Node2D
		if comp != null and is_instance_valid(comp):
			draw_circle(_world_to_map(comp.global_position, view_rect), 2.0 * r_scale, Color(0.38, 0.88, 1.0, 0.95))

	if _qm != null and _qm.has_method("get_active_markers"):
		for m in _qm.get_active_markers():
			var mp := _world_to_map(m["pos"], view_rect)
			var col := Color(0.42, 1.0, 0.62, 1.0) if m["kind"] == "turnin" else Color(1.0, 0.88, 0.28, 1.0)
			draw_arc(mp, (3.4 + 0.8 * sin(_pulse)) * r_scale, 0.0, TAU, 14, col, 1.4)
			draw_circle(mp, 2.0 * r_scale, col)

	if _hero != null and is_instance_valid(_hero):
		var hp := _world_to_map(_hero.global_position, view_rect)
		var fdir: Vector2 = _hero.facing_direction if "facing_direction" in _hero else Vector2.RIGHT
		var perp := Vector2(-fdir.y, fdir.x)
		var arrow := PackedVector2Array([
			hp + fdir * 5.2,
			hp - fdir * 3.0 + perp * 3.0,
			hp - fdir * 3.0 - perp * 3.0,
		])
		draw_colored_polygon(arrow, Color(1.0, 0.98, 0.92, 1.0))

	var font := UiTheme.get_pixel_font()
	draw_string(font, _world_to_map(Vector2(-85, -88), view_rect), "HAVEN OUTPOST", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.94, 0.72, 0.95))
	draw_string(font, _world_to_map(Vector2(360, -320), view_rect), "SCORCHED BARRENS", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.65, 0.42, 0.95))
	draw_string(font, _world_to_map(Vector2(-690, -540), view_rect), "SUNKEN CRYPT", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.62, 0.86, 1.0, 0.95))

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.68, 0.56, 0.34, 0.96), false, 1.5)
