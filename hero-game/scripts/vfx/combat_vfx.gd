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
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 32, glow_col, ring_width * 2.1, true)
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 32, ring_color, ring_width, true)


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
			Vector2(beam_length * 0.25, -half_t),
			Vector2(beam_length * 0.84, -half_t * 0.62),
			Vector2(beam_length + 8.0, 0.0),
			Vector2(beam_length * 0.84, half_t * 0.62),
			Vector2(beam_length * 0.25, half_t),
		])
		draw_colored_polygon(outer_pts, beam_color)

		var core_t := maxf(1.6, half_t * 0.48)
		var core_pts := PackedVector2Array([
			Vector2(6.0, 0.0),
			Vector2(beam_length * 0.28, -core_t),
			Vector2(beam_length * 0.80, -core_t * 0.50),
			Vector2(beam_length + 4.0, 0.0),
			Vector2(beam_length * 0.80, core_t * 0.50),
			Vector2(beam_length * 0.28, core_t),
		])
		draw_colored_polygon(core_pts, Color(1.0, 1.0, 1.0, 0.94))


class _SlashCrescentVfx extends Node2D:
	var radius: float = 32.0
	var arc_span: float = 2.4
	var thickness: float = 9.0
	var slash_color: Color = Color.WHITE

	func _draw() -> void:
		var segs: int = 16
		var half_a: float = arc_span * 0.5
		var outer_pts: Array[Vector2] = []
		var inner_pts: Array[Vector2] = []
		for i in range(segs + 1):
			var u: float = float(i) / float(segs)
			var ang: float = lerpf(-half_a, half_a, u)
			var taper: float = sin(u * PI)
			var r_out: float = radius + thickness * 0.45 * taper
			var r_in: float = maxf(2.0, radius - thickness * 0.55 * taper)
			outer_pts.append(Vector2.from_angle(ang) * r_out)
			inner_pts.append(Vector2.from_angle(ang) * r_in)
		var poly := PackedVector2Array()
		for p in outer_pts:
			poly.append(p)
		for i in range(inner_pts.size() - 1, -1, -1):
			poly.append(inner_pts[i])
		draw_colored_polygon(poly, slash_color)
		draw_arc(Vector2.ZERO, radius, -half_a * 0.85, half_a * 0.85, 16, Color(1.0, 1.0, 1.0, 0.92), maxf(1.5, thickness * 0.22), true)


class _GroundFissureVfx extends Node2D:
	var length: float = 72.0
	var width: float = 16.0
	var fissure_color: Color = Color(1.0, 0.78, 0.28, 1.0)

	func _draw() -> void:
		var pts := PackedVector2Array([
			Vector2(6.0, 0.0),
			Vector2(length * 0.22, -width * 0.35),
			Vector2(length * 0.46, width * 0.28),
			Vector2(length * 0.72, -width * 0.32),
			Vector2(length, 0.0),
		])
		draw_polyline(pts, Color(0.10, 0.08, 0.06, 0.92), width * 0.42, true)
		draw_polyline(pts, fissure_color, width * 0.22, true)
		draw_polyline(pts, Color(1.0, 0.98, 0.86, 0.95), maxf(1.5, width * 0.09), true)


class _ConeTelegraphVfx extends Node2D:
	var radius: float = 64.0
	var half_angle: float = 0.65
	var cone_color: Color = Color(1.0, 0.25, 0.22, 0.35)
	var fill_progress: float = 0.0

	func _draw() -> void:
		var segs: int = 18
		var poly := PackedVector2Array([Vector2.ZERO])
		for i in range(segs + 1):
			var a: float = lerpf(-half_angle, half_angle, float(i) / float(segs))
			poly.append(Vector2.from_angle(a) * radius)
		draw_colored_polygon(poly, Color(cone_color.r, cone_color.g, cone_color.b, cone_color.a * 0.55))

		if fill_progress > 0.02:
			var r_fill: float = radius * clampf(fill_progress, 0.0, 1.0)
			var fpoly := PackedVector2Array([Vector2.ZERO])
			for i in range(segs + 1):
				var a: float = lerpf(-half_angle, half_angle, float(i) / float(segs))
				fpoly.append(Vector2.from_angle(a) * r_fill)
			draw_colored_polygon(fpoly, Color(cone_color.r, cone_color.g, cone_color.b, cone_color.a * 0.95))

		var edge_col := Color(cone_color.r, cone_color.g, cone_color.b, 0.92)
		draw_line(Vector2.ZERO, Vector2.from_angle(-half_angle) * radius, edge_col, 1.4)
		draw_line(Vector2.ZERO, Vector2.from_angle(half_angle) * radius, edge_col, 1.4)
		draw_arc(Vector2.ZERO, radius, -half_angle, half_angle, segs, edge_col, 1.5, true)


class _SanctuaryZoneVfx extends Node2D:
	var zone_radius: float = 54.0
	var zone_color: Color = Color(0.45, 0.98, 0.78, 0.85)
	var anim_t: float = 0.0

	func _process(delta: float) -> void:
		anim_t += delta * 2.5
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.88 + 0.12 * sin(anim_t * 2.0)
		draw_circle(Vector2.ZERO, zone_radius, Color(zone_color.r, zone_color.g, zone_color.b, 0.14 * pulse))
		draw_arc(Vector2.ZERO, zone_radius, 0.0, TAU, 32, Color(zone_color.r, zone_color.g, zone_color.b, 0.85), 2.0, true)
		draw_arc(Vector2.ZERO, zone_radius * 0.68, anim_t, anim_t + TAU * 0.75, 24, Color(1.0, 0.98, 0.82, 0.72), 1.4, true)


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
		spark.dot_radius = 1.35 if i % 2 == 0 else 1.85
		spark.dot_color = color
		spark.z_index = 40
		spark.global_position = world_pos
		scene_root.add_child(spark)

		var angle := base_angle + randf_range(-spread, spread)
		var dist := randf_range(speed_min, speed_max) * 0.30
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
	ring.ring_width = 1.9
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


static func spawn_slash_crescent(scene_root: Node, origin: Vector2, angle: float, radius: float, arc_span: float, thickness: float, color: Color, duration: float = 0.20) -> void:
	if scene_root == null:
		return
	var cr := _SlashCrescentVfx.new()
	cr.global_position = origin
	cr.rotation = angle
	cr.radius = radius
	cr.arc_span = arc_span
	cr.thickness = thickness
	cr.slash_color = color
	cr.z_index = 43
	cr.scale = Vector2(0.78, 0.78)
	scene_root.add_child(cr)

	var tw := cr.create_tween()
	tw.set_parallel(true)
	tw.tween_property(cr, "scale", Vector2(1.22, 1.22), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(cr, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tw.finished.connect(cr.queue_free)


static func spawn_ground_fissure(scene_root: Node, origin: Vector2, dir: Vector2, length: float, width: float, color: Color, duration: float = 0.42) -> void:
	if scene_root == null:
		return
	var fis := _GroundFissureVfx.new()
	fis.global_position = origin
	fis.rotation = dir.angle()
	fis.length = length
	fis.width = width
	fis.fissure_color = color
	fis.z_index = 35
	fis.scale = Vector2(0.25, 1.0)
	scene_root.add_child(fis)

	var tw := fis.create_tween()
	tw.tween_property(fis, "scale:x", 1.0, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(fis, "modulate:a", 0.0, duration).set_delay(0.14)
	tw.finished.connect(fis.queue_free)


static func spawn_cone_telegraph(scene_root: Node, origin: Vector2, dir: Vector2, radius: float, half_angle: float, color: Color, duration: float) -> Node2D:
	if scene_root == null:
		return null
	var cone := _ConeTelegraphVfx.new()
	cone.global_position = origin
	cone.rotation = dir.angle()
	cone.radius = radius
	cone.half_angle = half_angle
	cone.cone_color = color
	cone.z_index = 22
	scene_root.add_child(cone)

	var tw := cone.create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(cone):
			cone.fill_progress = v
			cone.queue_redraw()
	, 0.0, 1.0, maxf(0.05, duration))
	tw.finished.connect(func() -> void:
		if is_instance_valid(cone):
			cone.queue_free()
	)
	return cone


static func spawn_sanctuary_zone(scene_root: Node, center: Vector2, radius: float, color: Color, duration: float = 3.2) -> void:
	if scene_root == null:
		return
	var z := _SanctuaryZoneVfx.new()
	z.global_position = center
	z.zone_radius = radius
	z.zone_color = color
	z.z_index = 20
	scene_root.add_child(z)
	var tw := z.create_tween()
	tw.tween_property(z, "modulate:a", 0.0, 0.45).set_delay(maxf(0.1, duration - 0.45))
	tw.finished.connect(z.queue_free)


static func spawn_arrow_rain(scene_root: Node, target_pos: Vector2, radius: float, color: Color, duration: float = 0.50) -> void:
	if scene_root == null:
		return
	spawn_ring(scene_root, target_pos, color, radius * 1.6, radius * 2.0, clampf(duration * 0.72, 0.24, 0.45))
	for i in range(8):
		var ang: float = randf_range(0.0, TAU)
		var r: float = randf_range(0.0, radius * 0.85)
		var hit_p: Vector2 = target_pos + Vector2.from_angle(ang) * r
		var start_p: Vector2 = hit_p + Vector2(-14.0, -56.0)
		var streak := _TaperedBeamVfx.new()
		streak.beam_length = 16.0
		streak.beam_thickness = 3.2
		streak.beam_color = color
		streak.global_position = start_p
		streak.rotation = (hit_p - start_p).angle()
		streak.z_index = 45
		scene_root.add_child(streak)
		var dly: float = float(i) * 0.03
		var tw := streak.create_tween()
		tw.tween_property(streak, "global_position", hit_p, 0.14).set_delay(dly).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			spawn_ring(scene_root, hit_p, color, 4.0, 16.0, 0.14)
		)
		tw.tween_property(streak, "modulate:a", 0.0, 0.06)
		tw.finished.connect(streak.queue_free)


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
