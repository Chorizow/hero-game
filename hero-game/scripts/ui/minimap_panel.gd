extends Control

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

@export var full_map_mode: bool = false

const WORLD_RECT := Rect2(-800.0, -600.0, 1600.0, 1200.0)
const MINI_VIEW_HALF := Vector2(360.0, 270.0)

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


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return

	var view_rect := WORLD_RECT
	if not full_map_mode and _hero != null and is_instance_valid(_hero):
		var c := _hero.global_position
		var tl := c - MINI_VIEW_HALF
		tl.x = clampf(tl.x, WORLD_RECT.position.x, WORLD_RECT.end.x - MINI_VIEW_HALF.x * 2.0)
		tl.y = clampf(tl.y, WORLD_RECT.position.y, WORLD_RECT.end.y - MINI_VIEW_HALF.y * 2.0)
		view_rect = Rect2(tl, MINI_VIEW_HALF * 2.0)

	# Background & Biomes
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.11, 0.92))
	_draw_clipped_rect(Rect2(-800, -600, 1600, 1200), view_rect, Color(0.18, 0.30, 0.18, 0.95))
	_draw_clipped_rect(Rect2(280, -600, 520, 1200), view_rect, Color(0.28, 0.17, 0.17, 0.95))
	_draw_clipped_rect(Rect2(-780, -580, 540, 400), view_rect, Color(0.16, 0.19, 0.26, 0.95))

	# Roads & Haven Plaza
	var road_col := Color(0.45, 0.38, 0.28, 0.85)
	_draw_clipped_rect(Rect2(-100, -64, 200, 128), view_rect, Color(0.42, 0.37, 0.30, 0.9))
	_draw_clipped_rect(Rect2(100, -18, 340, 36), view_rect, road_col)
	_draw_clipped_rect(Rect2(-525, -200, 40, 220), view_rect, road_col)
	_draw_clipped_rect(Rect2(-525, -16, 425, 32), view_rect, road_col)

	# Crypt Walls
	var wall_col := Color(0.55, 0.60, 0.68, 0.95)
	_draw_clipped_rect(Rect2(-770, -575, 520, 20), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-770, -575, 20, 380), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-270, -575, 20, 380), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-770, -205, 190, 20), view_rect, wall_col)
	_draw_clipped_rect(Rect2(-440, -205, 190, 20), view_rect, wall_col)

	var r_scale := 1.4 if full_map_mode else 1.0

	# Campfires (orange diamond)
	for cf_pos in [Vector2(-56, -24), Vector2(360, 0)]:
		if view_rect.has_point(cf_pos):
			var p := _world_to_map(cf_pos, view_rect)
			draw_circle(p, 2.2 * r_scale, Color(1.0, 0.62, 0.2, 1.0))

	# Quest Board (gold square)
	var qb_pos := Vector2(56, -24)
	if view_rect.has_point(qb_pos):
		var p := _world_to_map(qb_pos, view_rect)
		draw_rect(Rect2(p - Vector2(2, 2) * r_scale, Vector2(4, 4) * r_scale), Color(1.0, 0.9, 0.35, 1.0))

	# Unopened chests
	for node in get_tree().get_nodes_in_group("loot_chest"):
		var ch := node as Node2D
		if ch != null and is_instance_valid(ch) and not bool(ch.get("is_opened")):
			if view_rect.has_point(ch.global_position):
				var p := _world_to_map(ch.global_position, view_rect)
				draw_rect(Rect2(p - Vector2(1.5, 1.5) * r_scale, Vector2(3, 3) * r_scale), Color(0.95, 0.72, 0.25, 0.95))

	# Enemies & Bosses
	for node in get_tree().get_nodes_in_group("enemy"):
		var en := node as Node2D
		if en == null or not is_instance_valid(en):
			continue
		var is_boss := "boss_tag" in en
		if view_rect.has_point(en.global_position):
			var p := _world_to_map(en.global_position, view_rect)
			if is_boss:
				var pulse_r := (2.8 + 0.7 * sin(_pulse)) * r_scale
				draw_circle(p, pulse_r, Color(1.0, 0.24, 0.26, 0.98))
				draw_arc(p, pulse_r + 1.2, 0.0, TAU, 10, Color(1.0, 0.85, 0.35, 0.9), 1.0)
			else:
				draw_circle(p, 1.3 * r_scale, Color(0.95, 0.32, 0.30, 0.88))

	# Companions (cyan dots)
	for node in get_tree().get_nodes_in_group("companion"):
		var comp := node as Node2D
		if comp != null and is_instance_valid(comp) and view_rect.has_point(comp.global_position):
			var p := _world_to_map(comp.global_position, view_rect)
			draw_circle(p, 1.5 * r_scale, Color(0.38, 0.88, 1.0, 0.95))

	# Quest Markers + Off-screen edge pips
	if _qm != null and _qm.has_method("get_active_markers"):
		var markers: Array = _qm.get_active_markers()
		for m in markers:
			var mpos: Vector2 = m["pos"]
			var kind: String = m["kind"]
			var col := Color(0.42, 1.0, 0.62, 1.0) if kind == "turnin" else Color(1.0, 0.88, 0.28, 1.0)
			if view_rect.has_point(mpos):
				var mp := _world_to_map(mpos, view_rect)
				var rad := (3.2 + 0.8 * sin(_pulse)) * r_scale
				draw_arc(mp, rad, 0.0, TAU, 12, col, 1.2)
				draw_circle(mp, 1.5 * r_scale, col)
			elif not full_map_mode:
				# Edge compass pip pointing to off-screen quest target
				var center := size * 0.5
				var raw := _world_to_map(mpos, view_rect)
				var dir := (raw - center).normalized()
				var edge := Vector2(
					clampf(center.x + dir.x * (size.x * 0.46), 3.0, size.x - 3.0),
					clampf(center.y + dir.y * (size.y * 0.46), 3.0, size.y - 3.0)
				)
				draw_circle(edge, 2.2, col)

	# Hero arrow
	if _hero != null and is_instance_valid(_hero):
		var hp := _world_to_map(_hero.global_position, view_rect)
		var fdir: Vector2 = _hero.facing_direction if "facing_direction" in _hero else Vector2.RIGHT
		var perp := Vector2(-fdir.y, fdir.x)
		var arrow := PackedVector2Array([
			hp + fdir * (3.6 * r_scale),
			hp - fdir * (2.2 * r_scale) + perp * (2.2 * r_scale),
			hp - fdir * (2.2 * r_scale) - perp * (2.2 * r_scale),
		])
		draw_colored_polygon(arrow, Color(1.0, 0.98, 0.92, 1.0))

	# Full map biome labels
	if full_map_mode:
		var font := UiTheme.get_pixel_font()
		draw_string(font, _world_to_map(Vector2(-70, -82), view_rect), "HAVEN OUTPOST", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.94, 0.72, 0.95))
		draw_string(font, _world_to_map(Vector2(380, -320), view_rect), "ASHEN WASTES", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.65, 0.42, 0.95))
		draw_string(font, _world_to_map(Vector2(-680, -540), view_rect), "SUNKEN CRYPT", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.62, 0.86, 1.0, 0.95))

	# Crisp gold border
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.68, 0.56, 0.34, 0.96), false, 1.0)
