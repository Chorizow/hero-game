extends Control

# Isaac / Enter the Gungeon–Style Traversed-Room Floorplan Outline Map.
# During Dungeon Runs: renders only the rooms the player has traversed, their
# connecting corridors, room-type colors, and pulsing current-room outline.
# In Haven Hamlet: renders a clean minimalist Haven Sanctuary floorplan outline.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

@export var full_map_mode: bool = false

const ROOM_COLORS: Dictionary = {
	"combat": Color(0.76, 0.30, 0.28, 0.92),
	"treasure": Color(0.96, 0.78, 0.26, 0.95),
	"npc": Color(0.36, 0.80, 0.96, 0.95),
	"hybrid": Color(0.76, 0.50, 0.94, 0.95),
	"respite": Color(0.32, 0.86, 0.56, 0.95),
	"miniboss": Color(0.96, 0.48, 0.18, 0.95),
	"boss": Color(0.90, 0.18, 0.42, 0.96),
}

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


func _get_run_map_data() -> Dictionary:
	if _world != null and is_instance_valid(_world):
		var drm := _world.get_node_or_null("DungeonRunManager")
		if drm != null and drm.has_method("get_traversed_map_data"):
			return drm.get_traversed_map_data()
	return {"in_run": false}


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return
	var map_data: Dictionary = _get_run_map_data()
	var in_run: bool = bool(map_data.get("in_run", false))

	var ink := Color(0.06, 0.05, 0.07, 1.0)
	var brass := Color(0.78, 0.62, 0.32, 1.0)
	var rect := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))

	# Clean translucent dark parchment-iron frame
	draw_rect(rect, Color(0.08, 0.08, 0.11, 0.88) if not full_map_mode else Color(0.11, 0.10, 0.13, 0.96))

	if in_run:
		_draw_traversed_dungeon_outline(rect, map_data)
	else:
		_draw_haven_outline(rect)

	PixelDraw.draw_pixel_box_outline(self, rect.grow(1.0), ink, 1.0)
	PixelDraw.draw_pixel_box_outline(self, rect, brass, 1.0)


func _draw_traversed_dungeon_outline(rect: Rect2, map_data: Dictionary) -> void:
	var visited: Dictionary = map_data.get("visited", {})
	var edges: Array = map_data.get("edges", [])
	var cur: Vector2i = map_data.get("current", Vector2i.ZERO) as Vector2i
	if visited.is_empty():
		return

	var center := rect.position + rect.size * 0.5
	var cell_step: float = 28.0 if full_map_mode else 14.0
	var room_w: float = 18.0 if full_map_mode else 9.0
	var room_h: float = 14.0 if full_map_mode else 7.0

	# Draw connecting corridor lines between traversed rooms
	for edge_v in edges:
		var pair: Array = edge_v as Array
		if pair.size() < 2:
			continue
		var a: Vector2i = pair[0] as Vector2i
		var b: Vector2i = pair[1] as Vector2i
		var pa := center + Vector2(float(a.x - cur.x) * cell_step, float(a.y - cur.y) * cell_step)
		var pb := center + Vector2(float(b.x - cur.x) * cell_step, float(b.y - cur.y) * cell_step)
		if rect.grow(-4.0).has_point(pa) or rect.grow(-4.0).has_point(pb):
			draw_line(pa, pb, Color(0.76, 0.68, 0.48, 0.85), 2.0 if full_map_mode else 1.0)

	# Draw each traversed room outline box
	var pulse_v: float = 0.72 + 0.28 * sin(_pulse)
	for gpos_v in visited.keys():
		var gpos: Vector2i = gpos_v as Vector2i
		var info: Dictionary = visited[gpos] as Dictionary
		var kind: String = String(info.get("kind", "combat"))
		var cleared: bool = bool(info.get("cleared", false))
		var p := center + Vector2(float(gpos.x - cur.x) * cell_step, float(gpos.y - cur.y) * cell_step)
		var rbox := Rect2(p - Vector2(room_w * 0.5, room_h * 0.5), Vector2(room_w, room_h))
		if not rect.grow(-3.0).intersects(rbox):
			continue

		var base_col: Color = ROOM_COLORS.get(kind, Color(0.65, 0.65, 0.72, 0.9))
		var fill_c := Color(base_col.r * 0.45, base_col.g * 0.45, base_col.b * 0.45, 0.92) if cleared else Color(base_col.r * 0.72, base_col.g * 0.72, base_col.b * 0.72, 0.95)
		draw_rect(rbox, fill_c)

		if gpos == cur:
			PixelDraw.draw_pixel_box_outline(self, rbox.grow(1.0), Color(1.0, 0.96, 0.74, pulse_v), 1.0)
			draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(1.0, 0.98, 0.88, 1.0))
		else:
			PixelDraw.draw_pixel_box_outline(self, rbox, base_col, 1.0)

	if full_map_mode:
		var font := UiTheme.get_pixel_font()
		var rtitle: String = String(map_data.get("room_title", "EXPEDITION MAP"))
		draw_string(font, rect.position + Vector2(6.0, 12.0), rtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.92, 0.62, 1.0))
		draw_string(font, rect.position + Vector2(6.0, rect.size.y - 6.0), "ROOMS TRAVERSED: %d" % visited.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.75, 0.92, 0.82, 1.0))


func _draw_haven_outline(rect: Rect2) -> void:
	# Clean minimalist Haven Hamlet Sanctuary outline (rooms/stalls + Hero marker)
	var pad: float = 10.0 if full_map_mode else 6.0
	var inner := rect.grow(-pad)
	var line_c := Color(0.66, 0.58, 0.44, 0.82)
	PixelDraw.draw_pixel_box_outline(self, inner, line_c, 1.0)

	# North Expedition Gate notch
	var gate_r := Rect2(Vector2(inner.position.x + inner.size.x * 0.5 - (8.0 if full_map_mode else 4.0), inner.position.y - 2.0), Vector2(16.0 if full_map_mode else 8.0, 4.0))
	draw_rect(gate_r, Color(0.32, 0.92, 0.66, 1.0))

	# Stall outlines (Forge W, Market E, Guild NE)
	var sw: float = 14.0 if full_map_mode else 6.0
	var sh: float = 10.0 if full_map_mode else 5.0
	draw_rect(Rect2(Vector2(inner.position.x + 4.0, inner.position.y + inner.size.y * 0.54), Vector2(sw, sh)), Color(0.86, 0.48, 0.24, 0.85))
	draw_rect(Rect2(Vector2(inner.end.x - sw - 4.0, inner.position.y + inner.size.y * 0.50), Vector2(sw, sh)), Color(0.88, 0.72, 0.28, 0.85))
	draw_rect(Rect2(Vector2(inner.end.x - sw - 6.0, inner.position.y + 6.0), Vector2(sw, sh)), Color(0.42, 0.76, 0.96, 0.85))

	# Hero position dot mapped inside Haven bounds (-200..200, -152..152)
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
