extends Node2D

# Crisp 32-Bit Pixel-Art Overhead Parry / Unblockable Indicator (Ashbound):
# Pre-baked 24x24 pixel-art ImageTextures drawn with TEXTURE_FILTER_NEAREST.
# Parryable attacks display a bold crimson '!' directly over the attacking enemy's head
# at the exact parry timing window.

var _pulse_t: float = 0.0
var _pop_t: float = 0.0
var _active: bool = false
var _unblockable: bool = false

static var _parry_tex: ImageTexture = null
static var _unblockable_tex: ImageTexture = null


func _ready() -> void:
	z_index = 48
	top_level = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_ensure_textures()


func show_parry_prompt() -> void:
	var was_inactive: bool = not _active or _unblockable
	_active = true
	_unblockable = false
	visible = true
	if was_inactive:
		_pop_t = 0.14
		_pulse_t = 0.0
	queue_redraw()


func show_unblockable_prompt() -> void:
	var was_inactive: bool = not _active or not _unblockable
	_active = true
	_unblockable = true
	visible = true
	if was_inactive:
		_pop_t = 0.14
		_pulse_t = 0.0
	queue_redraw()


func hide_prompt() -> void:
	_active = false
	_unblockable = false
	_pop_t = 0.0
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
	_pulse_t += delta * 16.0
	if _pop_t > 0.0:
		_pop_t = maxf(0.0, _pop_t - delta)
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	_ensure_textures()
	var tex: ImageTexture = _unblockable_tex if _unblockable else _parry_tex
	if tex == null:
		return
	# Crisp pop-in bounce + pixel-snapped pulse so texels stay razor-sharp
	var pop_boost: float = 4.0 * (_pop_t / 0.14) if _pop_t > 0.0 else 0.0
	var step: int = int(roundf(sin(_pulse_t)))
	var sz: float = roundf(24.0 + pop_boost + float(step) * 1.5)
	var half: float = sz * 0.5
	var y_hop: float = -roundf(pop_boost * 0.75)
	draw_texture_rect(tex, Rect2(-half, -half + y_hop, sz, sz), false)


static func _ensure_textures() -> void:
	if _parry_tex == null:
		_parry_tex = _build_parry_texture()
	if _unblockable_tex == null:
		_unblockable_tex = _build_unblockable_texture()


static func _build_parry_texture() -> ImageTexture:
	# 24x24 bold crimson pixel-art '!' exclamation mark with subtle highlight & 1px dark outline
	var sz: int = 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var ink := Color(0.07, 0.02, 0.04, 0.98)
	var red_dk := Color(0.72, 0.08, 0.12, 1.0)
	var red_mid := Color(0.96, 0.16, 0.20, 1.0)
	var red_hi := Color(1.0, 0.48, 0.44, 1.0)
	var core := Color(1.0, 0.88, 0.84, 1.0)

	# Upper tapered stem of '!' (y = 2..14, slightly wider at top x=9..14, narrower at bottom x=10..13)
	for y in range(2, 15):
		var x0: int = 9 if y <= 9 else 10
		var x1: int = 14 if y <= 9 else 13
		for x in range(x0, x1 + 1):
			var col: Color = red_mid
			if x == x0 and y <= 11:
				col = red_hi
			elif x == x0 + 1 and y >= 3 and y <= 7:
				col = core
			elif x == x1 or y == 14:
				col = red_dk
			img.set_pixel(x, y, col)

	# Lower dot of '!' (y = 17..21, x = 10..13)
	for y in range(17, 22):
		for x in range(10, 14):
			var col: Color = red_mid
			if x == 10 and y <= 19:
				col = red_hi
			elif x == 11 and y == 18:
				col = core
			elif x == 13 or y == 21:
				col = red_dk
			img.set_pixel(x, y, col)

	# 1px dark ink outline around all filled pixels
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
