extends RefCounted

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")

static var _cached_theme: Theme = null
static var _cached_font: Font = null
static var _cached_active_btn: StyleBoxFlat = null
static var _cached_slot_box: StyleBoxFlat = null


static func get_pixel_font() -> Font:
	if _cached_font != null:
		return _cached_font

	var built := _build_runtime_pixel_font()
	if built != null:
		_cached_font = built
		return _cached_font

	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Menlo", "Monaco", "Courier New", "monospace"])
	sys.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	sys.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_cached_font = sys
	return _cached_font


static func _build_runtime_pixel_font() -> FontFile:
	var png_path := ProjectSettings.globalize_path("res://assets/fonts/pixel_rpg.png")
	var fnt_path := ProjectSettings.globalize_path("res://assets/fonts/pixel_rpg.fnt")
	if not FileAccess.file_exists(png_path) or not FileAccess.file_exists(fnt_path):
		return null

	var img := Image.load_from_file(png_path)
	if img == null or img.is_empty():
		return null

	var font := FontFile.new()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.fixed_size = 8
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	font.set_cache_ascent(0, 8, 7.0)
	font.set_cache_descent(0, 8, 1.0)
	font.set_texture_image(0, Vector2i(8, 0), 0, img)

	var file := FileAccess.open(fnt_path, FileAccess.READ)
	if file == null:
		return null

	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if not line.begins_with("char "):
			continue
		var kv := {}
		for part in line.split(" ", false):
			var eq := part.find("=")
			if eq > 0:
				kv[part.substr(0, eq)] = int(part.substr(eq + 1))
		if not kv.has("id"):
			continue
		var code: int = kv["id"]
		var gx: float = float(kv.get("x", 0))
		var gy: float = float(kv.get("y", 0))
		var gw: float = float(kv.get("width", 5))
		var gh: float = float(kv.get("height", 7))
		var adv: float = float(kv.get("xadvance", 6))
		font.set_glyph_advance(0, 8, code, Vector2(adv, 0.0))
		font.set_glyph_offset(0, Vector2i(8, 0), code, Vector2(0.0, -7.0))
		font.set_glyph_size(0, Vector2i(8, 0), code, Vector2(gw, gh))
		font.set_glyph_uv_rect(0, Vector2i(8, 0), code, Rect2(gx, gy, gw, gh))
		font.set_glyph_texture_idx(0, Vector2i(8, 0), code, 0)

	return font


static func get_rpg_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var theme := Theme.new()
	var font := get_pixel_font()
	theme.default_font = font
	theme.default_font_size = 5

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.07, 0.10, 0.90)
	panel_sb.border_color = Color(0.68, 0.56, 0.34, 0.96)
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(1)
	panel_sb.content_margin_left = 4
	panel_sb.content_margin_right = 4
	panel_sb.content_margin_top = 3
	panel_sb.content_margin_bottom = 3
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.11, 0.13, 0.18, 0.96)
	btn_normal.border_color = Color(0.45, 0.39, 0.28, 0.95)
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(1)
	btn_normal.content_margin_left = 4
	btn_normal.content_margin_right = 4
	btn_normal.content_margin_top = 2
	btn_normal.content_margin_bottom = 2
	theme.set_stylebox("normal", "Button", btn_normal)

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.20, 0.22, 0.30, 0.98)
	btn_hover.border_color = Color(0.96, 0.84, 0.44, 1.0)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.30, 0.25, 0.15, 1.0)
	btn_pressed.border_color = Color(1.0, 0.92, 0.52, 1.0)
	theme.set_stylebox("pressed", "Button", btn_pressed)

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(0.08, 0.09, 0.11, 0.72)
	btn_disabled.border_color = Color(0.24, 0.24, 0.27, 0.72)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	theme.set_color("font_color", "Label", Color(0.93, 0.91, 0.84, 1.0))
	theme.set_color("font_color", "Button", Color(0.95, 0.92, 0.82, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.62, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.48, 0.49, 0.54, 0.85))
	theme.set_font("font", "Label", font)
	theme.set_font("font", "Button", font)

	_cached_theme = theme
	return _cached_theme


static func get_active_tab_style() -> StyleBoxFlat:
	if _cached_active_btn != null:
		return _cached_active_btn
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.25, 0.21, 0.14, 0.98)
	sb.border_color = Color(1.0, 0.86, 0.42, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	_cached_active_btn = sb
	return _cached_active_btn


static func get_slot_box_style() -> StyleBoxFlat:
	if _cached_slot_box != null:
		return _cached_slot_box
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.10, 0.14, 0.94)
	sb.border_color = Color(0.54, 0.45, 0.29, 0.95)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.set_content_margin_all(2)
	_cached_slot_box = sb
	return _cached_slot_box


static func apply_button_icon(btn: Button, icon_path: String) -> void:
	if btn == null:
		return
	var tex := TextureLoader.load_tex(icon_path)
	if tex != null:
		btn.icon = tex
		btn.expand_icon = false
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func apply_to_control(ctrl: Control) -> void:
	if ctrl != null:
		ctrl.theme = get_rpg_theme()
		ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
