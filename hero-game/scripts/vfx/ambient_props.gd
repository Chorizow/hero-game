extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const RadialGlowScript = preload("res://scripts/vfx/radial_glow.gd")

static var _shared_smooth_light_tex: ImageTexture = null

var _time: float = 0.0
var _sway_items: Array[Dictionary] = [] # {sprite, phase, amp, speed}
var _braziers: Array[Dictionary] = [] # {sprite, glow, light, phase, base_energy, base_scale, sway_sprite}
var _particles: Array[Dictionary] = [] # {pos, vel, col, size, life, max_life, biome}
var _wind_streaks: Array[Dictionary] = [] # {pos, len, speed, alpha}


static func get_smooth_light_texture() -> ImageTexture:
	if _shared_smooth_light_tex != null:
		return _shared_smooth_light_tex
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c: float = float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var inten: float = pow(1.0 - d, 2.15)
				img.set_pixel(x, y, Color(1.0, 0.94, 0.82, inten))
	_shared_smooth_light_tex = ImageTexture.create_from_image(img)
	return _shared_smooth_light_tex


func _ready() -> void:
	z_index = 2
	_init_particles()


func spawn_sway_foliage(parent_y_sort: Node2D, pos: Vector2, tex_path: String, phase: float, amp: float = 0.14) -> void:
	var sp := Sprite2D.new()
	var tex := TextureLoader.load_tex(tex_path)
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = pos
	if tex != null:
		sp.offset = Vector2(0.0, -float(tex.get_height()) * 0.45)
	else:
		sp.offset = Vector2(0, -4)
	sp.z_index = 0
	parent_y_sort.add_child(sp)
	_sway_items.append({
		"sprite": sp,
		"phase": phase,
		"amp": amp,
		"speed": randf_range(2.2, 3.1),
	})


func spawn_static_prop(parent_y_sort: Node2D, pos: Vector2, tex_path: String, shadow_rx: float = 7.0, y_offset: float = -8.0, solid_radius: float = 0.0) -> Node2D:
	var holder: Node2D
	if solid_radius > 0.0:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionShape2D.new()
		# Flattened base-only footprint collision so Hero walks cleanly behind tall tops/roofs/canopies!
		var shape := RectangleShape2D.new()
		shape.size = Vector2(solid_radius * 2.0, maxf(7.0, solid_radius * 0.88))
		col.shape = shape
		col.position = Vector2(0.0, -maxf(2.0, shape.size.y * 0.46))
		body.add_child(col)
		holder = body
	else:
		holder = Node2D.new()
	holder.position = pos
	holder.z_index = 0
	var sp := Sprite2D.new()
	var tex := TextureLoader.load_tex(tex_path)
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Ground sprite bottom edge strictly at y = 0 for accurate Y-sorting (zero clipping!)
	if tex != null:
		sp.position = Vector2(0.0, -float(tex.get_height()) * 0.5 + 1.0)
	else:
		sp.position = Vector2(0.0, y_offset)
	holder.add_child(sp)
	if shadow_rx > 0.0:
		WorldShadow.attach(holder, shadow_rx, maxf(2.6, shadow_rx * 0.36), 0.0)
	parent_y_sort.add_child(holder)
	return holder


func spawn_brazier(parent_y_sort: Node2D, pos: Vector2, phase: float) -> void:
	var holder := spawn_static_prop(parent_y_sort, pos, "res://assets/textures/brazier.png", 5.5, -5.0, 5.0)
	var glow := RadialGlowScript.new()
	glow.base_radius = 9.0
	glow.glow_color = Color(1.0, 0.56, 0.20, 0.34)
	glow.position = Vector2(0.0, -11.0)
	glow.z_index = -1
	holder.add_child(glow)

	var pt_light := PointLight2D.new()
	pt_light.texture = get_smooth_light_texture()
	pt_light.color = Color(1.0, 0.68, 0.30, 1.0)
	pt_light.energy = 1.05
	pt_light.texture_scale = 1.45
	pt_light.blend_mode = Light2D.BLEND_MODE_ADD
	pt_light.position = Vector2(0.0, -11.0)
	holder.add_child(pt_light)

	var sp := holder.get_child(1) as Sprite2D
	_braziers.append({
		"sprite": sp,
		"glow": glow,
		"light": pt_light,
		"phase": phase,
		"base_energy": 1.05,
		"base_scale": 1.45,
		"sway_sprite": true,
	})


func spawn_lantern_post(parent_y_sort: Node2D, pos: Vector2, phase: float) -> void:
	var holder := spawn_static_prop(parent_y_sort, pos, "res://assets/textures/lantern_post.png", 4.0, -12.0, 3.5)
	var glow := RadialGlowScript.new()
	glow.base_radius = 7.0
	glow.glow_color = Color(1.0, 0.80, 0.38, 0.32)
	glow.position = Vector2(0.0, -19.0)
	glow.z_index = -1
	holder.add_child(glow)

	var pt_light := PointLight2D.new()
	pt_light.texture = get_smooth_light_texture()
	pt_light.color = Color(1.0, 0.82, 0.42, 1.0)
	pt_light.energy = 0.92
	pt_light.texture_scale = 1.32
	pt_light.blend_mode = Light2D.BLEND_MODE_ADD
	pt_light.position = Vector2(0.0, -19.0)
	holder.add_child(pt_light)

	_braziers.append({
		"sprite": null,
		"glow": glow,
		"light": pt_light,
		"phase": phase,
		"base_energy": 0.92,
		"base_scale": 1.32,
		"sway_sprite": false,
	})


func _init_particles() -> void:
	for i in range(42):
		var biome := i % 3
		_particles.append(_make_particle(biome))
	for _j in range(10):
		_wind_streaks.append({
			"pos": Vector2(randf_range(-740.0, 740.0), randf_range(-520.0, 520.0)),
			"len": randf_range(12.0, 24.0),
			"speed": randf_range(38.0, 62.0),
			"alpha": randf_range(0.08, 0.18),
		})


func _make_particle(biome: int) -> Dictionary:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var col := Color.WHITE
	var sz := 1.5
	if biome == 0:
		pos = Vector2(randf_range(-340.0, 270.0), randf_range(-160.0, 520.0))
		vel = Vector2(randf_range(8.0, 18.0), randf_range(-4.0, 6.0))
		col = Color(0.84, 0.94, 0.62, 0.55)
		sz = 1.6
	elif biome == 1:
		pos = Vector2(randf_range(290.0, 760.0), randf_range(-520.0, 520.0))
		vel = Vector2(randf_range(4.0, 14.0), randf_range(-18.0, -8.0))
		col = Color(1.0, 0.52, 0.2, 0.72)
		sz = 1.7
	else:
		pos = Vector2(randf_range(-740.0, -270.0), randf_range(-550.0, -210.0))
		vel = Vector2(randf_range(-5.0, 5.0), randf_range(-7.0, 4.0))
		col = Color(0.55, 0.85, 1.0, 0.42)
		sz = 1.4
	var max_l := randf_range(2.2, 4.8)
	return {
		"pos": pos,
		"vel": vel,
		"col": col,
		"size": sz,
		"life": randf_range(0.0, max_l),
		"max_life": max_l,
		"biome": biome,
	}


func _process(delta: float) -> void:
	_time += delta
	var wind_gust := 0.5 + 0.5 * sin(_time * 0.75)

	for item in _sway_items:
		var sp: Sprite2D = item["sprite"]
		if sp != null and is_instance_valid(sp):
			var w := sin(_time * float(item["speed"]) + float(item["phase"]))
			sp.skew = w * float(item["amp"]) * (0.75 + 0.5 * wind_gust)

	for b in _braziers:
		var pulse := 0.5 + 0.5 * sin(_time * 8.5 + float(b["phase"]))
		var sp: Sprite2D = b.get("sprite", null)
		var glow: Node2D = b.get("glow", null)
		var lt: PointLight2D = b.get("light", null)
		if bool(b.get("sway_sprite", false)) and sp != null and is_instance_valid(sp):
			sp.scale = Vector2(lerpf(0.96, 1.04, pulse), lerpf(0.96, 1.06, pulse))
			sp.skew = sin(_time * 5.2 + float(b["phase"])) * 0.06
		if glow != null and is_instance_valid(glow) and glow.has_method("set_pulse"):
			glow.set_pulse(lerpf(0.20, 0.36, pulse))
		if lt != null and is_instance_valid(lt):
			var base_e: float = float(b.get("base_energy", 1.0))
			var base_s: float = float(b.get("base_scale", 1.35))
			lt.energy = lerpf(base_e * 0.88, base_e * 1.14, pulse)
			lt.texture_scale = lerpf(base_s * 0.96, base_s * 1.05, pulse)

	for i in range(_particles.size()):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		if float(p["life"]) >= float(p["max_life"]):
			_particles[i] = _make_particle(int(p["biome"]))

	for w in _wind_streaks:
		var wp: Vector2 = w["pos"]
		wp.x += float(w["speed"]) * delta
		wp.y += sin(_time * 1.6 + wp.x * 0.02) * 5.0 * delta
		if wp.x > 780.0:
			wp.x = -780.0
			wp.y = randf_range(-520.0, 520.0)
		w["pos"] = wp

	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var ratio := float(p["life"]) / maxf(0.01, float(p["max_life"]))
		var fade := sin(ratio * PI)
		var col: Color = p["col"]
		col.a *= fade
		var pos: Vector2 = p["pos"]
		var sz: float = float(p["size"]) * 0.72
		var q := Vector2(floorf(pos.x), floorf(pos.y))
		var s_out: float = maxf(2.0, floorf(sz * 2.0))
		var s_in: float = maxf(1.0, floorf(sz))
		draw_rect(Rect2(q - Vector2(s_out * 0.5, s_out * 0.5), Vector2(s_out, s_out)), Color(col.r, col.g, col.b, col.a * 0.38))
		draw_rect(Rect2(q - Vector2(s_in * 0.5, s_in * 0.5), Vector2(s_in, s_in)), col)

	for w in _wind_streaks:
		var wp: Vector2 = w["pos"]
		var col := Color(0.88, 0.94, 0.96, float(w["alpha"]))
		draw_line(wp, wp + Vector2(float(w["len"]), 0.0), col, 1.0)
