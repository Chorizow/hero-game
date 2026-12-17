extends Node2D

# Crisp 32-Bit Pixel-Art Overhead Parry / Unblockable Indicator (Ashbound):
# Pre-baked 24x24 pixel-art ImageTextures drawn with TEXTURE_FILTER_NEAREST
# so the indicator matches the game's pixel art at every viewport scale.

var _pulse_t: float = 0.0
var _active: bool = false
var _unblockable: bool = false

static var _parry_tex: ImageTexture = null
static var _unblockable_tex: ImageTexture = null


func _ready() -> void:
	z_index = 48
	position = Vector2(0.0, -30.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_ensure_textures()


func show_parry_prompt() -> void:
	_active = true
	_unblockable = false
	visible = true
	queue_redraw()


func show_unblockable_prompt() -> void:
	_active = true
	_unblockable = true
	visible = true
	queue_redraw()


func hide_prompt() -> void:
	_active = false
	_unblockable = false
	visible = false


func set_active(active: bool, mode: String = "parry") -> void:
	if not active:
		hide_prompt()
	elif mode == "unblockable":
		show_unblockable_prompt()
	else:
		show_parry_prompt()


func _process(delta: float) -> void:
	if not _active:
		return
	_pulse_t += delta * 14.0
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	_ensure_textures()
	var tex: ImageTexture = _unblockable_tex if _unblockable else _parry_tex
	if tex == null:
		return
	# Pixel-snapped 3-step pulse (22px, 24px, 26px) so texels stay razor-crisp
	var step: int = int(roundf(sin(_pulse_t)))
	var sz: float = 24.0 + float(step) * 2.0
	var half: float = sz * 0.5
	draw_texture_rect(tex, Rect2(-half, -half, sz, sz), false)


static func _ensure_textures() -> void:
	if _parry_tex == null:
		_parry_tex = _build_parry_texture()
	if _unblockable_tex == null:
		_unblockable_tex = _build_unblockable_texture()


static func _build_parry_texture() -> ImageTexture:
	# 24x24 Sekiro-style white-gold 4-point pixel blade glint with 1px dark outline
	var sz: int = 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var cx: float = 11.5
	var cy: float = 11.5
	var ink := Color(0.06, 0.04, 0.08, 0.96)
	var warm := Color(0.96, 0.46, 0.14, 0.96)
	var gold := Color(1.0, 0.80, 0.24, 1.0)
	var core := Color(1.0, 0.99, 0.90, 1.0)

	# First pass: draw star body & diagonal sparks
	for y in range(sz):
		for x in range(sz):
			var dx: float = absf(float(x) - cx)
			var dy: float = absf(float(y) - cy)
			# 4-point concave diamond metric (sharp horizontal + vertical blades)
			var star_d: float = (dx / 10.5) + (dy / 9.2)
			var pinch: float = minf(dx, dy)
			var inside_star: bool = (dx <= 10.5 and dy <= 9.5 and (star_d <= 1.0 or (pinch <= 1.5 and (dx <= 10.5 and dy <= 9.5))))
			# Better crisp 4-point star equation: |x|^0.65 + |y|^0.65
			var s_val: float = pow(dx / 10.2, 0.62) + pow(dy / 9.2, 0.62)
			var c_val: float = pow(dx / 6.4, 0.62) + pow(dy / 5.8, 0.62)
			var is_diag: bool = absf(dx - dy) <= 0.6 and dx >= 2.5 and dx <= 5.5
			if c_val <= 1.0:
				img.set_pixel(x, y, core)
			elif s_val <= 1.0:
				img.set_pixel(x, y, gold)
			elif is_diag:
				img.set_pixel(x, y, warm)
			elif inside_star and false:
				pass

	# Second pass: 1px dark pixel outline around all filled pixels
	var out_img: Image = img.duplicate()
	for y in range(sz):
		for x in range(sz):
			if img.get_pixel(x, y).a > 0.1:
				continue
			var has_n: bool = false
			for ox in [-1, 0, 1]:
				for oy in [-1, 0, 1]:
					if ox == 0 and oy == 0:
						continue
					var nx: int = x + ox
					var ny: int = y + oy
					if nx >= 0 and ny >= 0 and nx < sz and ny < sz:
						if img.get_pixel(nx, ny).a > 0.1:
							has_n = true
							break
				if has_n:
					break
			if has_n:
				out_img.set_pixel(x, y, ink)
	return ImageTexture.create_from_image(out_img)


static func _build_unblockable_texture() -> ImageTexture:
	# 24x24 crimson-violet pixel danger flare + bold pixel 'X' cross-slash
	var sz: int = 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var cx: float = 11.5
	var cy: float = 11.5
	var ink := Color(0.06, 0.02, 0.06, 0.96)
	var rim := Color(0.96, 0.16, 0.26, 1.0)
	var deep := Color(0.62, 0.06, 0.18, 1.0)
	var core := Color(1.0, 0.92, 0.86, 1.0)

	for y in range(sz):
		for x in range(sz):
			var dx: float = absf(float(x) - cx)
			var dy: float = absf(float(y) - cy)
			var s_val: float = pow(dx / 9.8, 0.65) + pow(dy / 9.8, 0.65)
			var is_x: bool = absf(dx - dy) <= 1.1 and dx <= 5.5 and dy <= 5.5
			if is_x:
				img.set_pixel(x, y, core)
			elif s_val <= 0.72:
				img.set_pixel(x, y, deep)
			elif s_val <= 1.0:
				img.set_pixel(x, y, rim)

	var out_img: Image = img.duplicate()
	for y in range(sz):
		for x in range(sz):
			if img.get_pixel(x, y).a > 0.1:
				continue
			var has_n: bool = false
			for ox in [-1, 0, 1]:
				for oy in [-1, 0, 1]:
					if ox == 0 and oy == 0:
						continue
					var nx: int = x + ox
					var ny: int = y + oy
					if nx >= 0 and ny >= 0 and nx < sz and ny < sz:
						if img.get_pixel(nx, ny).a > 0.1:
							has_n = true
							break
				if has_n:
					break
			if has_n:
				out_img.set_pixel(x, y, ink)
	return ImageTexture.create_from_image(out_img)
