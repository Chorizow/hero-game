extends Node

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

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
		var spark := ColorRect.new()
		var sz := 2.0 if i % 2 == 0 else 3.0
		spark.size = Vector2(sz, sz)
		spark.color = color
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.z_index = 40
		spark.global_position = world_pos - (spark.size * 0.5)
		scene_root.add_child(spark)

		var angle := base_angle + randf_range(-spread, spread)
		var dist := randf_range(speed_min, speed_max) * 0.28
		var target := spark.global_position + Vector2.from_angle(angle) * dist
		var dur := randf_range(0.14, 0.26)
		var tween := spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "global_position", target, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(spark, "modulate:a", 0.0, dur)
		tween.finished.connect(spark.queue_free)


static func spawn_ring(scene_root: Node, world_pos: Vector2, color: Color, start_size: float = 8.0, end_size: float = 34.0, duration: float = 0.22) -> void:
	if scene_root == null:
		return
	var holder := Node2D.new()
	holder.global_position = world_pos
	holder.z_index = 38
	scene_root.add_child(holder)

	var box := ColorRect.new()
	box.size = Vector2(start_size, start_size)
	box.position = -box.size * 0.5
	box.color = color
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)

	var end_scale := end_size / maxf(1.0, start_size)
	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "scale", Vector2(end_scale, end_scale), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(holder, "modulate:a", 0.0, duration)
	tween.finished.connect(holder.queue_free)


static func spawn_thrust_beam(scene_root: Node, origin: Vector2, dir: Vector2, length: float, thickness: float, color: Color, duration: float = 0.18) -> void:
	if scene_root == null:
		return
	var holder := Node2D.new()
	holder.global_position = origin
	holder.rotation = dir.angle()
	holder.z_index = 42
	scene_root.add_child(holder)

	var outer := ColorRect.new()
	outer.size = Vector2(length, thickness)
	outer.position = Vector2(6.0, -thickness * 0.5)
	outer.color = color
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(outer)

	var core := ColorRect.new()
	core.size = Vector2(length * 0.9, maxf(2.0, thickness * 0.4))
	core.position = Vector2(8.0, -core.size.y * 0.5)
	core.color = Color(1.0, 1.0, 1.0, 0.95)
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(core)

	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "scale:y", 0.1, duration).set_ease(Tween.EASE_IN)
	tween.tween_property(holder, "modulate:a", 0.0, duration)
	tween.finished.connect(holder.queue_free)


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
