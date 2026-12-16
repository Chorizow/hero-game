extends Control

# Gungeon-Style Square Fantasy Parchment Minimap & Full Map (ZERO circles / ZERO arcs).
# Displays Haven Hamlet sanctuary layout in hub, and active room actors during Dungeon Runs.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

@export var full_map_mode: bool = false

const HUB_RECT := Rect2(-220.0, -172.0, 440.0, 344.0)
const MINI_WORLD_HALF: float = 220.0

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
		_draw_square_minimap()


func _draw_square_minimap() -> void:
	var ink := Color(0.08, 0.06, 0.05, 1.0)
	var brass := Color(0.76, 0.60, 0.30, 1.0)
	var rect := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
	var center := rect.position + rect.size * 0.5
	var half_px := minf(rect.size.x, rect.size.y) * 0.5 - 2.0
	if half_px <= 4.0:
		return

	var hero_pos := _hero.global_position if (_hero != null and is_instance_valid(_hero)) else Vector2.ZERO
	var in_run: bool = hero_pos.y < -1500.0
	var scale_px: float = half_px / (360.0 if in_run else MINI_WORLD_HALF)

	# Aged parchment-backed dark map canvas
	draw_rect(rect, Color(0.11, 0.14, 0.12, 0.94))
	if not in_run:
		# Haven Hamlet sanctuary courtyard & paths
		_draw_rel_rect(center, hero_pos, scale_px, Rect2(-200, -152, 400, 304), rect, Color(0.18, 0.28, 0.18, 0.92))
		_draw_rel_rect(center, hero_pos, scale_px, Rect2(-90, -52, 180, 104), rect, Color(0.42, 0.36, 0.26, 0.92))
		_draw_rel_rect(center, hero_pos, scale_px, Rect2(-22, -132, 44, 84), rect, Color(0.45, 0.39, 0.28, 0.92))
		# Expedition Gate marker (emerald square)
		var gp := center + (Vector2(0.0, -130.0) - hero_pos) * scale_px
		if rect.grow(-4.0).has_point(gp):
			draw_rect(Rect2(gp - Vector2(3, 2), Vector2(6, 4)), Color(0.36, 0.96, 0.72, 1.0))
		# Haven Waystone (amber pixel square)
		var wp := center + (Vector2(-56.0, -24.0) - hero_pos) * scale_px
		if rect.grow(-4.0).has_point(wp):
			draw_rect(Rect2(wp - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.72, 0.24, 1.0))
	else:
		# Active Dungeon Room bounds
		_draw_rel_rect(center, hero_pos, scale_px, Rect2(-380, -3440, 760, 480), rect, Color(0.20, 0.22, 0.24, 0.94))

	# Loot chests
	for node in get_tree().get_nodes_in_group("loot_chest"):
		var ch := node as Node2D
		if ch != null and is_instance_valid(ch) and not bool(ch.get("is_opened")):
			var p := center + (ch.global_position - hero_pos) * scale_px
			if rect.grow(-4.0).has_point(p):
				draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.98, 0.80, 0.26, 1.0))

	# Enemies & Bosses (crisp pixel squares / diamonds)
	for node in get_tree().get_nodes_in_group("enemy"):
		var en := node as Node2D
		if en == null or not is_instance_valid(en):
			continue
		var p := center + (en.global_position - hero_pos) * scale_px
		if rect.grow(-4.0).has_point(p):
			if "boss_tag" in en:
				PixelDraw.draw_pixel_diamond(self, p, 4.0, Color(1.0, 0.22, 0.26, 1.0), 1.0)
				PixelDraw.draw_pixel_diamond(self, p, 2.0, Color(1.0, 0.86, 0.34, 1.0), 1.0)
			else:
				draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.96, 0.30, 0.28, 1.0))

	# Companions (sky-blue pixel squares)
	for node in get_tree().get_nodes_in_group("companion"):
		var comp := node as Node2D
		if comp != null and is_instance_valid(comp):
			var p := center + (comp.global_position - hero_pos) * scale_px
			if rect.grow(-4.0).has_point(p):
				draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.40, 0.88, 1.0, 1.0))

	# Hero pixel marker at center
	draw_rect(Rect2(center - Vector2(2.5, 2.5), Vector2(5, 5)), ink)
	draw_rect(Rect2(center - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.96, 0.86, 1.0))

	# Gungeon-style double brass & dark ink square frame
	PixelDraw.draw_pixel_box_outline(self, rect.grow(2.0), ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, rect, brass, 2.0)
	PixelDraw.draw_pixel_box_outline(self, rect.grow(-2.0), Color(0.24, 0.16, 0.10, 0.90), 1.0)

	# Crisp square North brass badge
	var n_box := Rect2(Vector2(center.x - 6.0, 0.0), Vector2(12.0, 9.0))
	draw_rect(n_box, Color(0.14, 0.10, 0.08, 1.0))
	PixelDraw.draw_pixel_box_outline(self, n_box, brass, 1.0)
	var font := UiTheme.get_pixel_font()
	draw_string(font, Vector2(center.x - 2.5, 7.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(1.0, 0.92, 0.62, 1.0))


func _draw_rel_rect(center: Vector2, hero_pos: Vector2, scale_px: float, world_box: Rect2, clip_rect: Rect2, col: Color) -> void:
	var tl := center + (world_box.position - hero_pos) * scale_px
	var br := center + (world_box.position + world_box.size - hero_pos) * scale_px
	var mapped := Rect2(tl, br - tl).intersection(clip_rect.grow(-2.0))
	if mapped.size.x > 0.0 and mapped.size.y > 0.0:
		draw_rect(mapped, col)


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
	var view_rect := HUB_RECT
	# Warm parchment map backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.84, 0.76, 0.58, 1.0))
	_draw_clipped_rect(Rect2(-200, -152, 400, 304), view_rect, Color(0.56, 0.66, 0.46, 0.95))
	_draw_clipped_rect(Rect2(-90, -52, 180, 104), view_rect, Color(0.76, 0.68, 0.52, 0.96))
	_draw_clipped_rect(Rect2(-22, -132, 44, 84), view_rect, Color(0.74, 0.66, 0.50, 0.96))
	_draw_clipped_rect(Rect2(-126, -6, 48, 32), view_rect, Color(0.74, 0.66, 0.50, 0.96))
	_draw_clipped_rect(Rect2(78, -6, 64, 32), view_rect, Color(0.74, 0.66, 0.50, 0.96))

	# Landmarks
	var gate_p := _world_to_map(Vector2(0, -130), view_rect)
	draw_rect(Rect2(gate_p - Vector2(6, 4), Vector2(12, 8)), Color(0.20, 0.76, 0.52, 1.0))
	var way_p := _world_to_map(Vector2(-56, -24), view_rect)
	draw_rect(Rect2(way_p - Vector2(4, 4), Vector2(8, 8)), Color(0.95, 0.62, 0.18, 1.0))

	for node in get_tree().get_nodes_in_group("companion"):
		var comp := node as Node2D
		if comp != null and is_instance_valid(comp):
			var cp := _world_to_map(comp.global_position, view_rect)
			draw_rect(Rect2(cp - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.20, 0.54, 0.84, 1.0))

	if _hero != null and is_instance_valid(_hero):
		var hp := _world_to_map(_hero.global_position, view_rect)
		draw_rect(Rect2(hp - Vector2(4, 4), Vector2(8, 8)), Color(0.14, 0.10, 0.08, 1.0))
		draw_rect(Rect2(hp - Vector2(2.5, 2.5), Vector2(5, 5)), Color(1.0, 0.96, 0.84, 1.0))

	var font := UiTheme.get_pixel_font()
	var ink := Color(0.18, 0.11, 0.07, 1.0)
	draw_string(font, _world_to_map(Vector2(-68, -136), view_rect), "EXPEDITION GATE -> WILDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.10, 0.42, 0.28, 1.0))
	draw_string(font, _world_to_map(Vector2(-58, -8), view_rect), "HAVEN SANCTUARY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, ink)
	draw_string(font, _world_to_map(Vector2(-152, 34), view_rect), "SMITHY", HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
	draw_string(font, _world_to_map(Vector2(94, 34), view_rect), "MARKET & YARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)

	PixelDraw.draw_pixel_box_outline(self, Rect2(Vector2.ZERO, size), Color(0.28, 0.18, 0.12, 1.0), 2.0)
