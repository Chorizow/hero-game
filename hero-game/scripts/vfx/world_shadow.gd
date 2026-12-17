extends Node2D

# 32-bit pixel-stepped directional cast shadow driven by the Hero's torchlight.
# Grounds every entity/pillar/tree cleanly at y = 0 with crisp integer-snapped pixels (zero smooth circles).

var rx: float = 6.0
var ry: float = 2.6
var shadow_color: Color = Color(0.03, 0.02, 0.05, 0.56)

var _cast_dir: Vector2 = Vector2(0.35, 0.25)
var _cast_len: float = 0.0
var _cast_alpha: float = 0.0
var _is_hero_shadow: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var p := get_parent()
	_is_hero_shadow = (p != null and p.is_in_group("player"))


func _process(_delta: float) -> void:
	# Wide static structures (houses, market stalls, statues) only need a grounded contact shadow
	if _is_hero_shadow or rx >= 14.0:
		_cast_len = 0.0
		_cast_alpha = 0.0
		return

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var hero := players[0] as Node2D
	if hero == null or not is_instance_valid(hero):
		return

	var rel: Vector2 = global_position - hero.global_position
	var dist: float = rel.length()
	if dist < 4.0 or dist > 220.0:
		if _cast_alpha > 0.01:
			_cast_alpha = 0.0
			queue_redraw()
		return

	_cast_dir = rel / dist
	# Closer to Hero's torch = subtle, natural directional cast shadow for small props/actors
	var prox: float = clampf(1.0 - (dist / 220.0), 0.0, 1.0)
	_cast_len = clampf(rx * (0.95 + prox * 1.15), 5.0, 16.0)
	_cast_alpha = clampf(0.12 + prox * 0.24, 0.10, 0.36)
	queue_redraw()


func _draw() -> void:
	# 100% pixel-stepped 32-bit shadows (integer-snapped draw_rect scanlines, zero smooth vector circles)
	var irx: int = maxi(2, int(round(rx)))
	var iry: int = maxi(1, int(round(ry)))

	# 1) Grounded base contact shadow
	if rx >= 14.0:
		var bh: int = clampi(iry, 2, 3)
		var col_outer := Color(0.03, 0.02, 0.05, 0.36)
		var col_core := Color(0.02, 0.015, 0.04, 0.54)
		draw_rect(Rect2(float(-irx + 2), -1.0, float((irx - 2) * 2), 1.0), col_outer)
		draw_rect(Rect2(float(-irx), 0.0, float(irx * 2), float(bh)), col_core)
		draw_rect(Rect2(float(-irx + 2), float(bh), float((irx - 2) * 2), 1.0), col_outer)
		return

	# Crisp stepped pixel-art contact shadow for actors and props
	var core_col := Color(shadow_color.r, shadow_color.g, shadow_color.b, shadow_color.a)
	var rim_col := Color(shadow_color.r, shadow_color.g, shadow_color.b, shadow_color.a * 0.62)
	for dy in range(-iry, iry + 1):
		var step_in: int = 0
		if abs(dy) == iry and iry >= 2:
			step_in = maxi(2, int(floor(float(irx) * 0.35)))
		elif abs(dy) >= iry - 1 and iry >= 3:
			step_in = 1
		var half_w: int = maxi(1, irx - step_in)
		var row_col: Color = rim_col if abs(dy) == iry else core_col
		draw_rect(Rect2(float(-half_w), float(dy), float(half_w * 2), 1.0), row_col)

	# 2) Stepped pixel-art directional cast shadow for small props/actors near torchlight
	if not _is_hero_shadow and _cast_alpha > 0.05 and _cast_len > 2.0:
		var dir2 := Vector2(_cast_dir.x, _cast_dir.y * 0.68)
		if dir2.length() < 0.01:
			return
		var ndir: Vector2 = dir2.normalized()
		var steps: int = maxi(3, int(round(_cast_len * 0.65)))
		var outer_col := Color(0.02, 0.02, 0.04, _cast_alpha * 0.42)
		var inner_col := Color(0.02, 0.02, 0.04, _cast_alpha * 0.66)
		for i in range(1, steps + 1):
			var t: float = float(i) / float(steps)
			var cx: float = floorf(ndir.x * _cast_len * t)
			var cy: float = floorf(ndir.y * _cast_len * t)
			var hw: int = maxi(1, int(round(lerpf(float(irx) * 0.72, 1.5, t))))
			var hh: int = maxi(1, int(round(lerpf(float(iry) * 0.75, 1.0, t))))
			draw_rect(Rect2(cx - float(hw), cy - float(hh), float(hw * 2), float(hh * 2)), outer_col)
			if t <= 0.72 and hw >= 2:
				var ihh: int = maxi(1, hh - 1)
				draw_rect(Rect2(cx - float(hw - 1), cy - float(ihh), float((hw - 1) * 2), float(ihh * 2)), inner_col)


static func attach(parent: Node2D, p_rx: float = 6.0, p_ry: float = 2.6, y_offset: float = 6.5) -> Node2D:
	if parent == null:
		return null
	var existing := parent.get_node_or_null("GroundShadow")
	if existing != null:
		return existing
	var script_res := preload("res://scripts/vfx/world_shadow.gd")
	var shadow = Node2D.new()
	shadow.name = "GroundShadow"
	shadow.set_script(script_res)
	shadow.rx = p_rx
	shadow.ry = p_ry
	shadow.position = Vector2(0.0, y_offset)
	shadow.z_index = -1
	parent.add_child(shadow)
	return shadow
