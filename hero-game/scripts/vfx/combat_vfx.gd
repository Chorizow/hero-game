extends Node

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const TelegraphOverlayScript = preload("res://scripts/vfx/telegraph_overlay.gd")


class _PixelRingVfx extends Node2D:
	var ring_radius: float = 8.0
	var ring_color: Color = Color.WHITE
	var ring_width: float = 2.0

	func _draw() -> void:
		var inner_col := Color(ring_color.r, ring_color.g, ring_color.b, ring_color.a * 0.16)
		PixelDraw.draw_pixel_disc(self, Vector2.ZERO, ring_radius * 0.82, inner_col, 2.0)
		PixelDraw.draw_pixel_ring(self, Vector2.ZERO, ring_radius, ring_color, maxf(2.0, ring_width), 2.0)


class _PixelSparkVfx extends Node2D:
	var dot_radius: float = 2.0
	var dot_color: Color = Color.WHITE

	func _draw() -> void:
		PixelDraw.draw_pixel_diamond(self, Vector2.ZERO, dot_radius, dot_color, 1.0, Color(0.08, 0.06, 0.08, 0.85))


class _TaperedBeamVfx extends Node2D:
	var beam_length: float = 36.0
	var beam_thickness: float = 8.0
	var beam_color: Color = Color.WHITE

	func _draw() -> void:
		# Stepped pixel-art energy beam that smoothly tapers and fades out toward the tip
		var seg_count: int = clampi(int(ceilf(beam_length / 10.0)), 6, 22)
		var seg_len: float = beam_length / float(seg_count)
		for i in range(seg_count):
			var t0: float = float(i) / float(seg_count)
			var t_mid: float = (float(i) + 0.5) / float(seg_count)
			# Smooth natural falloff: full intensity near muzzle, tapering width & alpha to 0 at tip
			var falloff: float = pow(1.0 - t_mid, 1.35)
			var alpha: float = clampf(falloff * 1.15, 0.0, 1.0)
			if alpha <= 0.04:
				continue
			var seg_h: float = maxf(2.0, roundf(beam_thickness * lerpf(0.28, 1.0, pow(1.0 - t_mid, 0.85))))
			var half_h: float = floorf(seg_h * 0.5)
			var x0: float = roundf(4.0 + t0 * beam_length)
			var sw: float = ceilf(seg_len) + 1.0

			# Subtle dark outline that fades cleanly with the beam
			var out_a: float = 0.58 * alpha * alpha
			if out_a > 0.05:
				draw_rect(Rect2(Vector2(x0, -half_h - 1.0), Vector2(sw, seg_h + 2.0)), Color(0.06, 0.05, 0.08, out_a))
			# Main beam body fading out along length
			draw_rect(Rect2(Vector2(x0, -half_h), Vector2(sw, seg_h)), Color(beam_color.r, beam_color.g, beam_color.b, beam_color.a * alpha))
			# Bright hot core concentrated in the first ~72% of the beam
			var core_a: float = clampf((1.0 - t_mid * 1.32), 0.0, 1.0)
			if core_a > 0.08 and seg_h >= 3.0:
				var core_h: float = maxf(1.0, roundf(seg_h * 0.42))
				draw_rect(Rect2(Vector2(x0, -floorf(core_h * 0.5)), Vector2(sw, core_h)), Color(1.0, 0.98, 0.90, 0.94 * core_a))


class _SlashCrescentVfx extends Node2D:
	var radius: float = 32.0
	var arc_span: float = 2.4
	var thickness: float = 9.0
	var slash_color: Color = Color.WHITE

	func _draw() -> void:
		# Chunky stepped pixel blocks sweeping along the slash arc (Gungeon style!)
		var steps: int = 12
		var half_a: float = arc_span * 0.5
		for i in range(steps):
			var u: float = (float(i) + 0.5) / float(steps)
			var ang: float = lerpf(-half_a, half_a, u)
			var taper: float = sin(u * PI)
			var sz: float = maxf(2.0, roundf(thickness * (0.45 + 0.55 * taper)))
			var pt: Vector2 = Vector2.from_angle(ang) * radius
			var px := Vector2(roundf(pt.x - sz * 0.5), roundf(pt.y - sz * 0.5))
			draw_rect(Rect2(px - Vector2(1.0, 1.0), Vector2(sz + 2.0, sz + 2.0)), Color(0.08, 0.06, 0.08, 0.65))
			draw_rect(Rect2(px, Vector2(sz, sz)), slash_color)
			if taper > 0.55:
				draw_rect(Rect2(px + Vector2(1.0, 1.0), Vector2(maxf(1.0, sz - 2.0), maxf(1.0, sz - 2.0))), Color(1.0, 0.98, 0.90, 0.92))


class _GroundFissureVfx extends Node2D:
	var length: float = 72.0
	var width: float = 16.0
	var fissure_color: Color = Color(1.0, 0.78, 0.28, 1.0)

	func _draw() -> void:
		var segs: int = 8
		var seg_l: float = length / float(segs)
		for i in range(segs):
			var x0: float = roundf(6.0 + float(i) * seg_l)
			var y_off: float = roundf((-width * 0.22) if (i % 2 == 0) else (width * 0.18))
			var h: float = maxf(4.0, roundf(width * 0.45))
			draw_rect(Rect2(Vector2(x0, y_off - h * 0.5 - 1.0), Vector2(seg_l + 2.0, h + 2.0)), Color(0.08, 0.06, 0.06, 0.94))
			draw_rect(Rect2(Vector2(x0, y_off - h * 0.35), Vector2(seg_l + 1.0, h * 0.70)), fissure_color)
			draw_rect(Rect2(Vector2(x0 + 1.0, y_off - 1.0), Vector2(seg_l - 1.0, 2.0)), Color(1.0, 0.98, 0.84, 0.95))


class _ConeTelegraphVfx extends Node2D:
	var radius: float = 64.0
	var half_angle: float = 0.65
	var cone_color: Color = Color(1.0, 0.25, 0.22, 0.38)
	var fill_progress: float = 0.0

	func _draw() -> void:
		# Stylized crisp-outlined danger fan with charge sweep & warning chevrons
		var segs: int = 10
		var poly := PackedVector2Array([Vector2.ZERO])
		for i in range(segs + 1):
			var a: float = lerpf(-half_angle, half_angle, float(i) / float(segs))
			var pt := Vector2.from_angle(a) * radius
			poly.append(Vector2(roundf(pt.x), roundf(pt.y)))
		draw_colored_polygon(poly, Color(cone_color.r, cone_color.g, cone_color.b, 0.18))

		if fill_progress > 0.03:
			var r_fill: float = roundf(radius * clampf(fill_progress, 0.0, 1.0))
			var fpoly := PackedVector2Array([Vector2.ZERO])
			for i in range(segs + 1):
				var a: float = lerpf(-half_angle, half_angle, float(i) / float(segs))
				var pt2 := Vector2.from_angle(a) * r_fill
				fpoly.append(Vector2(roundf(pt2.x), roundf(pt2.y)))
			draw_colored_polygon(fpoly, Color(cone_color.r, cone_color.g, cone_color.b, lerpf(0.24, 0.54, fill_progress)))
			var lead_col := Color(1.0, 0.96, 0.84, 0.94) if fill_progress >= 0.72 else Color(cone_color.r, cone_color.g, cone_color.b, 0.92)
			for i in range(1, fpoly.size() - 1):
				draw_line(fpoly[i], fpoly[i + 1], lead_col, 1.8, false)

		# Centerline directional chevrons
		var chev_n: int = maxi(1, int(radius / 20.0))
		for c in range(1, chev_n + 1):
			var cr: float = (float(c) / float(chev_n + 1)) * radius
			var span: float = minf(half_angle * 0.52, 0.32)
			var tip := Vector2(cr + 4.0, 0.0)
			var p_top := Vector2.from_angle(-span) * (cr - 2.0)
			var p_bot := Vector2.from_angle(span) * (cr - 2.0)
			var chev_col := Color(1.0, 0.96, 0.84, 0.78 if (cr / radius) <= fill_progress else 0.34)
			draw_line(p_top, tip, chev_col, 1.3, false)
			draw_line(p_bot, tip, chev_col, 1.3, false)

		var dark_out := Color(0.08, 0.04, 0.06, 0.86)
		var edge_col := Color(1.0, 0.94, 0.74, 0.98) if fill_progress >= 0.78 else Color(cone_color.r, cone_color.g, cone_color.b, 0.96)
		for i in range(poly.size() - 1):
			draw_line(poly[i], poly[i + 1], dark_out, 3.0, false)
			draw_line(poly[i], poly[i + 1], edge_col, 1.5, false)
		draw_line(poly[poly.size() - 1], poly[0], dark_out, 3.0, false)
		draw_line(poly[poly.size() - 1], poly[0], edge_col, 1.5, false)


class _SanctuaryZoneVfx extends Node2D:
	var zone_radius: float = 54.0
	var zone_color: Color = Color(0.45, 0.98, 0.78, 0.85)
	var anim_t: float = 0.0

	func _process(delta: float) -> void:
		anim_t += delta * 2.5
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.88 + 0.12 * sin(anim_t * 2.0)
		PixelDraw.draw_pixel_disc(self, Vector2.ZERO, zone_radius, Color(zone_color.r, zone_color.g, zone_color.b, 0.14 * pulse), 4.0)
		PixelDraw.draw_pixel_ring(self, Vector2.ZERO, zone_radius, Color(zone_color.r, zone_color.g, zone_color.b, 0.88), 2.0, 2.0)
		PixelDraw.draw_pixel_ring(self, Vector2.ZERO, zone_radius * 0.65, Color(1.0, 0.96, 0.76, 0.72), 2.0, 2.0)


static func spawn_popup(scene_root: Node, world_pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	if scene_root == null:
		return
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 50
	label.material = UiTheme.get_unshaded_material()
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.add_theme_font_override("font", UiTheme.get_pixel_font())
	label.add_theme_font_size_override("font_size", 6)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 1.0))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.global_position = world_pos + Vector2(randf_range(-5.0, 5.0), -14.0)
	scene_root.add_child(label)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 16.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(label, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tween.finished.connect(label.queue_free)


static func spawn_icon_popup(scene_root: Node, world_pos: Vector2, icon_tex: Texture2D, text: String, color: Color = Color.WHITE) -> void:
	if scene_root == null:
		return
	var holder := Node2D.new()
	holder.z_index = 50
	holder.global_position = world_pos + Vector2(randf_range(-5.0, 5.0), -14.0)
	scene_root.add_child(holder)

	var x_off: float = 0.0
	if icon_tex != null:
		var spr := Sprite2D.new()
		spr.texture = icon_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.material = UiTheme.get_unshaded_material()
		spr.position = Vector2(3.0, 3.5)
		holder.add_child(spr)
		x_off = 9.0

	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.material = UiTheme.get_unshaded_material()
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.add_theme_font_override("font", UiTheme.get_pixel_font())
	label.add_theme_font_size_override("font_size", 6)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 1.0))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.position = Vector2(x_off, 0.0)
	holder.add_child(label)

	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "global_position:y", holder.global_position.y - 16.0, 0.58).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(holder, "modulate:a", 0.0, 0.55).set_delay(0.18)
	tween.finished.connect(holder.queue_free)


static func spawn_sparks(scene_root: Node, world_pos: Vector2, base_dir: Vector2, color: Color, count: int = 8, spread: float = 1.4, speed_min: float = 28.0, speed_max: float = 68.0) -> void:
	if scene_root == null:
		return
	var base_angle := base_dir.angle() if base_dir != Vector2.ZERO else 0.0
	for i in range(count):
		var spark := _PixelSparkVfx.new()
		spark.dot_radius = 1.5 if i % 2 == 0 else 2.2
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
		tween.tween_property(spark, "modulate:a", 0.0, dur)
		tween.finished.connect(spark.queue_free)


static func spawn_ring(scene_root: Node, world_pos: Vector2, color: Color, start_size: float = 8.0, end_size: float = 34.0, duration: float = 0.22) -> void:
	if scene_root == null:
		return
	var ring := _PixelRingVfx.new()
	ring.global_position = world_pos
	ring.z_index = -1
	ring.ring_radius = maxf(4.0, start_size * 0.5)
	ring.ring_color = color
	ring.ring_width = 2.0
	scene_root.add_child(ring)

	var end_r := maxf(6.0, end_size * 0.5)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_method(func(r: float) -> void:
		if is_instance_valid(ring):
			ring.ring_radius = r
			ring.queue_redraw()
	, ring.ring_radius, end_r, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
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
	tween.tween_property(beam, "scale:y", 0.15, duration).set_ease(Tween.EASE_IN)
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
	scene_root.add_child(cr)

	var tw := cr.create_tween()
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
	fis.z_index = -1
	scene_root.add_child(fis)

	var tw := fis.create_tween()
	tw.tween_property(fis, "modulate:a", 0.0, duration).set_delay(0.14)
	tw.finished.connect(fis.queue_free)


static func spawn_cone_telegraph(scene_root: Node, origin: Vector2, dir: Vector2, radius: float, half_angle: float, color: Color, duration: float, caster: Node = null) -> Node2D:
	if scene_root == null:
		return null
	var cone: Node2D = TelegraphOverlayScript.new()
	cone.global_position = origin
	cone.rotation = dir.angle()
	cone.z_index = -1
	scene_root.add_child(cone)
	cone.call("show_cone", radius, half_angle, color)

	if caster != null and is_instance_valid(caster):
		var cleanup := func() -> void:
			if is_instance_valid(cone):
				cone.queue_free()
		caster.tree_exiting.connect(cleanup, CONNECT_ONE_SHOT)
		var hc := caster.get_node_or_null("HealthComponent")
		if hc != null and hc.has_signal("died"):
			hc.died.connect(cleanup, CONNECT_ONE_SHOT)

	var tw: Tween = cone.create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(cone):
			if caster != null and not is_instance_valid(caster):
				cone.queue_free()
				return
			cone.call("update_state", v, v >= 0.72, false)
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
	z.z_index = -1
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
		streak.beam_length = 14.0
		streak.beam_thickness = 3.0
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


static var _smooth_light_tex: ImageTexture = null


static func get_smooth_light_texture(_sz: int = 128) -> ImageTexture:
	if _smooth_light_tex != null:
		return _smooth_light_tex
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c: float = float(sz - 1) * 0.5
	var max_r: float = c
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - c) / max_r
			var dy: float = (float(y) - c) / max_r
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var falloff: float = pow(1.0 - d, 2.2)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, falloff))
	_smooth_light_tex = ImageTexture.create_from_image(img)
	return _smooth_light_tex


static func spawn_attack_light(scene_root: Node, world_pos: Vector2, color: Color, radius_scale: float = 1.25, duration: float = 0.28, energy_val: float = 1.55) -> void:
	if scene_root == null:
		return
	var lt := PointLight2D.new()
	lt.texture = get_smooth_light_texture()
	lt.color = color
	lt.energy = energy_val
	lt.texture_scale = radius_scale
	lt.blend_mode = Light2D.BLEND_MODE_ADD
	lt.global_position = world_pos
	scene_root.add_child(lt)
	var tw := lt.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lt, "energy", 0.0, maxf(0.08, duration)).set_ease(Tween.EASE_OUT)
	tw.tween_property(lt, "texture_scale", radius_scale * 1.25, maxf(0.08, duration)).set_ease(Tween.EASE_OUT)
	tw.finished.connect(lt.queue_free)


static func shake_camera(tree: SceneTree, strength: float) -> void:
	if tree == null:
		return
	var players := tree.get_nodes_in_group("player")
	if not players.is_empty() and players[0].has_method("add_screen_shake"):
		players[0].add_screen_shake(strength)
