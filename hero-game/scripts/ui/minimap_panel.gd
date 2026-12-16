extends Control

# Isaac / Enter the Gungeon–Style Traversed-Room Floorplan Outline Map.
# Mini HUD mode: borderless (no outer square box), showing ONLY the room square
# outlines & corridors (or minimalist Haven outline).
# Full map mode ([M]): framed parchment-iron expedition overview.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

@export var full_map_mode: bool = false

const ROOM_COLORS: Dictionary = {
	"combat": Color(0.86, 0.34, 0.32, 0.95),
	"treasure": Color(0.98, 0.80, 0.28, 0.98),
	"npc": Color(0.38, 0.84, 0.98, 0.98),
	"hybrid": Color(0.78, 0.54, 0.96, 0.98),
	"respite": Color(0.36, 0.90, 0.58, 0.98),
	"miniboss": Color(0.98, 0.50, 0.20, 0.98),
	"boss": Color(0.94, 0.22, 0.46, 0.98),
}

var _world: Node2D = null
var _hero: Node2D = null
var _qm: Node = null
var _pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func bind(world: Node2D, hero: Node2D, qm: Node) -> void:
	_world = world
	_hero = hero
	_qm = qm


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse += delta * 5.0
	queue_redraw()


func _get_run_map_data() -> Dictionary:
	if _world != null and is_instance_valid(_world):
		var drm = _world.get_node_or_null("DungeonRunManager")
		if drm != null and drm.has_method("get_traversed_map_data"):
			return drm.get_traversed_map_data()
	return {"in_run": false}


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return
	var map_data: Dictionary = _get_run_map_data()
	var in_run: bool = bool(map_data.get("in_run", false))

	var rect := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))

	# Only draw the outer frame box in full-screen [M] map mode; HUD minimap is borderless!
	if full_map_mode:
		var ink := Color(0.06, 0.05, 0.07, 1.0)
		var brass := Color(0.78, 0.62, 0.32, 1.0)
		draw_rect(rect, Color(0.11, 0.10, 0.13, 0.96))
		if in_run:
			_draw_traversed_dungeon_outline(rect, map_data)
		else:
			_draw_haven_outline(rect)
		PixelDraw.draw_pixel_box_outline(self, rect.grow(1.0), ink, 1.0)
		PixelDraw.draw_pixel_box_outline(self, rect, brass, 1.0)
	else:
		if in_run:
			_draw_traversed_dungeon_outline(rect, map_data)
		else:
			_draw_haven_outline(rect)


func _draw_traversed_dungeon_outline(rect: Rect2, map_data: Dictionary) -> void:
	var visited: Dictionary = map_data.get("visited", {})
	var edges: Array = map_data.get("edges", [])
	var cur: Vector2i = map_data.get("current", Vector2i.ZERO) as Vector2i
	if visited.is_empty():
		return

	var inner := rect.grow(-3.0)
	if inner.size.x <= 6.0 or inner.size.y <= 6.0:
		return

	var min_x: int = cur.x
	var max_x: int = cur.x
	var min_y: int = cur.y
	var max_y: int = cur.y
	for gpos_v in visited.keys():
		var gpos: Vector2i = gpos_v as Vector2i
		min_x = mini(min_x, gpos.x)
		max_x = maxi(max_x, gpos.x)
		min_y = mini(min_y, gpos.y)
		max_y = maxi(max_y, gpos.y)

	var span_x: float = float(maxi(1, max_x - min_x))
	var span_y: float = float(maxi(1, max_y - min_y))
	var max_step: float = 24.0 if full_map_mode else 12.0
	var room_w: float = 16.0 if full_map_mode else 8.0
	var room_h: float = 12.0 if full_map_mode else 6.0

	var avail_w: float = maxf(8.0, inner.size.x - room_w - 2.0)
	var avail_h: float = maxf(8.0, inner.size.y - room_h - (22.0 if full_map_mode else 2.0))
	var step_x: float = minf(max_step, avail_w / span_x) if max_x > min_x else max_step
	var step_y: float = minf(max_step, avail_h / span_y) if max_y > min_y else max_step
	var cell_step: float = clampf(minf(step_x, step_y), 5.0, max_step)
	if cell_step < 9.0 and not full_map_mode:
		room_w = maxf(5.0, cell_step * 0.78)
		room_h = maxf(4.0, cell_step * 0.62)

	var mid_grid := Vector2(float(min_x + max_x) * 0.5, float(min_y + max_y) * 0.5)
	var center := inner.position + inner.size * 0.5
	if full_map_mode:
		center.y += 4.0

	for edge_v in edges:
		var pair: Array = edge_v as Array
		if pair.size() < 2:
			continue
		var a: Vector2i = pair[0] as Vector2i
		var b: Vector2i = pair[1] as Vector2i
		var pa := center + Vector2((float(a.x) - mid_grid.x) * cell_step, (float(a.y) - mid_grid.y) * cell_step)
		var pb := center + Vector2((float(b.x) - mid_grid.x) * cell_step, (float(b.y) - mid_grid.y) * cell_step)
		pa = pa.clamp(inner.position + Vector2(2.0, 2.0), inner.end - Vector2(2.0, 2.0))
		pb = pb.clamp(inner.position + Vector2(2.0, 2.0), inner.end - Vector2(2.0, 2.0))
		draw_line(pa, pb, Color(0.84, 0.76, 0.54, 0.85), 2.0 if full_map_mode else 1.0)

	var pulse_v: float = 0.72 + 0.28 * sin(_pulse)
	for gpos_v in visited.keys():
		var gpos: Vector2i = gpos_v as Vector2i
		var info: Dictionary = visited[gpos] as Dictionary
		var kind: String = String(info.get("kind", "combat"))
		var cleared: bool = bool(info.get("cleared", false))
		var p := center + Vector2((float(gpos.x) - mid_grid.x) * cell_step, (float(gpos.y) - mid_grid.y) * cell_step)
		var rbox := Rect2(p - Vector2(room_w * 0.5, room_h * 0.5), Vector2(room_w, room_h))
		if not inner.encloses(rbox):
			rbox = rbox.intersection(inner)
			if rbox.size.x < 2.0 or rbox.size.y < 2.0:
				continue

		var base_col: Color = ROOM_COLORS.get(kind, Color(0.75, 0.75, 0.82, 0.95))
		var fill_c := Color(base_col.r * 0.35, base_col.g * 0.35, base_col.b * 0.35, 0.58) if cleared else Color(base_col.r * 0.55, base_col.g * 0.55, base_col.b * 0.55, 0.76)
		draw_rect(rbox, fill_c)

		if gpos == cur:
			PixelDraw.draw_pixel_box_outline(self, rbox.grow(1.0), Color(1.0, 0.96, 0.74, pulse_v), 1.0)
			var dot_p := rbox.position + rbox.size * 0.5
			draw_rect(Rect2(dot_p - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(1.0, 0.98, 0.88, 1.0))
		else:
			PixelDraw.draw_pixel_box_outline(self, rbox, base_col, 1.0)

	if full_map_mode:
		var font := UiTheme.get_pixel_font()
		var rtitle: String = String(map_data.get("room_title", "EXPEDITION MAP"))
		draw_string(font, rect.position + Vector2(6.0, 12.0), rtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.92, 0.62, 1.0))
		draw_string(font, rect.position + Vector2(6.0, rect.size.y - 6.0), "ROOMS TRAVERSED: %d" % visited.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.75, 0.92, 0.82, 1.0))


func _draw_haven_outline(rect: Rect2) -> void:
	var pad: float = 10.0 if full_map_mode else 4.0
	var inner := rect.grow(-pad)
	var line_c := Color(0.78, 0.70, 0.52, 0.82)
	PixelDraw.draw_pixel_box_outline(self, inner, line_c, 1.0)

	var gate_r := Rect2(Vector2(inner.position.x + inner.size.x * 0.5 - (8.0 if full_map_mode else 4.0), inner.position.y - 2.0), Vector2(16.0 if full_map_mode else 8.0, 4.0))
	draw_rect(gate_r, Color(0.32, 0.92, 0.66, 1.0))

	var sw: float = 14.0 if full_map_mode else 5.0
	var sh: float = 10.0 if full_map_mode else 4.0
	draw_rect(Rect2(Vector2(inner.position.x + 4.0, inner.position.y + inner.size.y * 0.54), Vector2(sw, sh)), Color(0.86, 0.48, 0.24, 0.85))
	draw_rect(Rect2(Vector2(inner.end.x - sw - 4.0, inner.position.y + inner.size.y * 0.50), Vector2(sw, sh)), Color(0.88, 0.72, 0.28, 0.85))
	draw_rect(Rect2(Vector2(inner.end.x - sw - 6.0, inner.position.y + 6.0), Vector2(sw, sh)), Color(0.42, 0.76, 0.96, 0.85))

	if _hero != null and is_instance_valid(_hero):
		var nx: float = clampf((_hero.global_position.x + 200.0) / 400.0, 0.05, 0.95)
		var ny: float = clampf((_hero.global_position.y + 152.0) / 304.0, 0.05, 0.95)
		var hp := Vector2(inner.position.x + nx * inner.size.x, inner.position.y + ny * inner.size.y)
		var ds: float = 4.0 if full_map_mode else 2.5
		draw_rect(Rect2(hp - Vector2(ds * 0.5, ds * 0.5), Vector2(ds, ds)), Color(1.0, 0.96, 0.82, 1.0))

	if full_map_mode:
		var font := UiTheme.get_pixel_font()
		draw_string(font, rect.position + Vector2(6.0, 12.0), "HAVEN HAMLET — SAFE SANCTUARY", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.92, 0.62, 1.0))
		draw_string(font, Vector2(inner.position.x + 6.0, inner.position.y + inner.size.y * 0.54 - 3.0), "FORGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.95, 0.66, 0.40, 1.0))
		draw_string(font, Vector2(inner.end.x - 36.0, inner.position.y + inner.size.y * 0.50 - 3.0), "MARKET", HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.98, 0.84, 0.42, 1.0))
		draw_string(font, Vector2(inner.end.x - 34.0, inner.position.y + 24.0), "GUILD", HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.56, 0.86, 1.0, 1.0))
