extends Node

const UiTheme = preload("res://scripts/ui/ui_theme.gd")


class _CircleRingVfx extends Node2D:
	var ring_radius: float = 8.0
	var ring_color: Color = Color.WHITE
	var ring_width: float = 2.0

	func _draw() -> void:
		var inner_col := Color(ring_color.r, ring_color.g, ring_color.b, ring_color.a * 0.16)
		var glow_col := Color(ring_color.r, ring_color.g, ring_color.b, ring_color.a * 0.42)
		draw_circle(Vector2.ZERO, ring_radius * 0.88, inner_col)
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 28, glow_col, ring_width * 2.1, true)
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 28, ring_color, ring_width, true)


class _SparkDotVfx extends Node2D:
	var dot_radius: float = 1.6
	var dot_color: Color = Color.WHITE

	func _draw() -> void:
		var halo := Color(dot_color.r, dot_color.g, dot_color.b, dot_color.a * 0.38)
		draw_circle(Vector2.ZERO, dot_radius * 1.8, halo)
		draw_circle(Vector2.ZERO, dot_radius, dot_color)


class _TaperedBeamVfx extends Node2D:
	var beam_length: float = 36.0
	var beam_thickness: float = 8.0
	var beam_color: Color = Color.WHITE

	func _draw() -> void:
		var half_t := beam_thickness * 0.5
		var outer_pts := PackedVector2Array([
			Vector2(4.0, 0.0),
			Vector2(beam_length * 0.28, -half_t),
			Vector2(beam_length * 0.82, -half_t * 0.55),
			Vector2(beam_length + 6.0, 0.0),
			Vector2(beam_length * 0.82, half_t * 0.55),
			Vector2(beam_length * 0.28, half_t),
		])
		draw_colored_polygon(outer_pts, beam_color)

		var core_t := maxf(1.4, half_t * 0.44)
		var core_pts := PackedVector2Array([
			Vector2(6.0, 0.0),
			Vector2(beam_length * 0.30, -core_t),
			Vector2(beam_length * 0.78, -core_t * 0.48),
			Vector2(beam_length + 3.0, 0.0),
			Vector2(beam_length * 0.78, core_t * 0.48),
			Vector2(beam_length * 0.30, core_t),
		])
		draw_colored_polygon(core_pts, Color(1.0, 1.0, 1.0, 0.94))


static func spawn_popup(scene_root: Node, world_pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	if scene_root == null:
		return
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 50
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.add_theme_font_override("font", UiTheme.get_pixel_font())
	label.add_theme_font_size_override("font_size", 6)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.9))
	label.add_theme_constant_override("outline_size", 2)
	label.global_position = world_pos + Vector2(randf_range(-5.0, 5.0), -14.0)
	scene_root.add_child(label)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 16.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(label, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tween.finished.connect(label.queue_free)


static func spawn_sparks(scene_root: Node, world_pos: Vector2, base_dir: Vector2, color: Color, count: int = 8, spread: float = 1.4, speed_min: float = 28.0, speed_max: float = 68.0) -> void:
	if scene_root == null:
		return
	var base_angle := base_dir.angle() if base_dir != Vector2.ZERO else 0.0
	for i in range(count):
		var spark := _SparkDotVfx.new()
		spark.dot_radius = 1.25 if i % 2 == 0 else 1.75
		spark.dot_color = color
		spark.z_index = 40
		spark.global_position = world_pos
		scene_root.add_child(spark)

		var angle := base_angle + randf_range(-spread, spread)
		var dist := randf_range(speed_min, speed_max) * 0.28
		var target := spark.global_position + Vector2.from_angle(angle) * dist
		var dur := randf_range(0.14, 0.28)
		var tween := spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "global_position", target, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(spark, "scale", Vector2(0.35, 0.35), dur).set_ease(Tween.EASE_IN)
		tween.tween_property(spark, "modulate:a", 0.0, dur)
		tween.finished.connect(spark.queue_free)


static func spawn_ring(scene_root: Node, world_pos: Vector2, color: Color, start_size: float = 8.0, end_size: float = 34.0, duration: float = 0.22) -> void:
	if scene_root == null:
		return
	var ring := _CircleRingVfx.new()
	ring.global_position = world_pos
	ring.z_index = 38
	ring.ring_radius = maxf(3.0, start_size * 0.5)
	ring.ring_color = color
	ring.ring_width = 1.8
	scene_root.add_child(ring)

	var end_scale := maxf(1.2, end_size / maxf(1.0, start_size))
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(end_scale, end_scale), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.finished.connect(ring.queue_free)


static func spawn_thrust_beam(scene_root: Node, origin: Vector2, dir: Vector2, length: float, thickness: float, color: Color, duration: float = 0.18) -> void:
	if scene_root == null:
		return
	var beam := _TaperedBeamVfx.new()
	beam.global_position = origin
	beam.rotation = dir.angle()
	beam.z_index = 42
	beam.beam_length = length
	beam.beam_thickness = thickness
	beam.beam_color = color
	scene_root.add_child(beam)

	var tween := beam.create_tween()
	tween.set_parallel(true)
	tween.tween_property(beam, "scale:y", 0.12, duration).set_ease(Tween.EASE_IN)
	tween.tween_property(beam, "modulate:a", 0.0, duration)
	tween.finished.connect(beam.queue_free)


static func spawn_impact_frame(tree: SceneTree, flash_color: Color = Color(1.0, 0.98, 0.88, 0.45), duration: float = 0.055) -> void:
	if tree == null or tree.current_scene == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = flash_color
	layer.add_child(flash)
	tree.current_scene.add_child(layer)

	var timer := tree.create_timer(duration, true, false, true)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
	)


static func shake_camera(tree: SceneTree, strength: float) -> void:
	if tree == null:
		return
	var players := tree.get_nodes_in_group("player")
	if not players.is_empty() and players[0].has_method("add_screen_shake"):
		players[0].add_screen_shake(strength)
