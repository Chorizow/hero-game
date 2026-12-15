extends RefCounted

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")

static var _cached_theme: Theme = null
static var _cached_font: Font = null
static var _cached_active_btn: StyleBoxFlat = null
static var _cached_slot_box: StyleBoxFlat = null
static var _cached_tome_cover: StyleBoxFlat = null
static var _cached_tome_page: StyleBoxFlat = null
static var _cached_slate_frame: StyleBoxFlat = null
static var _cached_parchment_tag: StyleBoxFlat = null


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

	# 3D-Beveled Gungeon Slate/Bronze Panel
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.14, 0.14, 0.20, 0.96)
	panel_sb.border_color = Color(0.76, 0.66, 0.44, 0.98)
	panel_sb.border_width_left = 2
	panel_sb.border_width_top = 2
	panel_sb.border_width_right = 2
	panel_sb.border_width_bottom = 3
	panel_sb.border_blend = true
	panel_sb.shadow_color = Color(0.02, 0.02, 0.04, 0.62)
	panel_sb.shadow_size = 3
	panel_sb.shadow_offset = Vector2(0, 2)
	panel_sb.set_corner_radius_all(2)
	panel_sb.content_margin_left = 5
	panel_sb.content_margin_right = 5
	panel_sb.content_margin_top = 4
	panel_sb.content_margin_bottom = 4
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	# 3D-Beveled Slate Button (inspired by Gungeon's framed buttons)
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.18, 0.18, 0.25, 0.98)
	btn_normal.border_color = Color(0.56, 0.50, 0.38, 0.96)
	btn_normal.border_width_left = 1
	btn_normal.border_width_top = 1
	btn_normal.border_width_right = 1
	btn_normal.border_width_bottom = 2
	btn_normal.set_corner_radius_all(2)
	btn_normal.content_margin_left = 5
	btn_normal.content_margin_right = 5
	btn_normal.content_margin_top = 3
	btn_normal.content_margin_bottom = 3
	theme.set_stylebox("normal", "Button", btn_normal)

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.26, 0.25, 0.36, 1.0)
	btn_hover.border_color = Color(0.98, 0.86, 0.48, 1.0)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.32, 0.26, 0.17, 1.0)
	btn_pressed.border_color = Color(1.0, 0.92, 0.56, 1.0)
	btn_pressed.border_width_top = 2
	btn_pressed.border_width_bottom = 1
	theme.set_stylebox("pressed", "Button", btn_pressed)

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(0.11, 0.11, 0.15, 0.78)
	btn_disabled.border_color = Color(0.28, 0.27, 0.30, 0.75)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	theme.set_color("font_color", "Label", Color(0.95, 0.92, 0.84, 1.0))
	theme.set_color("font_color", "Button", Color(0.96, 0.93, 0.84, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.62, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.52, 0.52, 0.56, 0.85))
	theme.set_font("font", "Label", font)
	theme.set_font("font", "Button", font)

	_cached_theme = theme
	return _cached_theme


static func get_tome_cover_style() -> StyleBoxFlat:
	if _cached_tome_cover != null:
		return _cached_tome_cover
	# Burgundy leather book cover border (like Gungeon Ammonomicon)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.30, 0.15, 0.18, 0.98)
	sb.border_color = Color(0.16, 0.08, 0.10, 1.0)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 4
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(5)
	_cached_tome_cover = sb
	return _cached_tome_cover


static func get_tome_page_style() -> StyleBoxFlat:
	if _cached_tome_page != null:
		return _cached_tome_page
	# Warm slate-parchment page surface with crisp inner 3D bevel
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.19, 0.24, 0.98)
	sb.border_color = Color(0.78, 0.71, 0.54, 0.95)
	sb.border_width_left = 1
	sb.border_width_top = 2
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_cached_tome_page = sb
	return _cached_tome_page


static func get_slate_frame_style() -> StyleBoxFlat:
	if _cached_slate_frame != null:
		return _cached_slate_frame
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.13, 0.19, 0.96)
	sb.border_color = Color(0.64, 0.58, 0.44, 0.95)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(4)
	_cached_slate_frame = sb
	return _cached_slate_frame


static func get_parchment_tag_style() -> StyleBoxFlat:
	if _cached_parchment_tag != null:
		return _cached_parchment_tag
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.88, 0.83, 0.69, 0.98)
	sb.border_color = Color(0.46, 0.38, 0.25, 0.98)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	_cached_parchment_tag = sb
	return _cached_parchment_tag


static func get_bookmark_tab_style(active: bool, accent: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = accent if active else accent.darkened(0.48)
	sb.border_color = Color(0.98, 0.92, 0.65, 1.0) if active else Color(0.24, 0.20, 0.22, 0.95)
	sb.border_width_left = 2
	sb.border_width_top = 1
	sb.border_width_right = 0 if active else 1
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 2
	sb.corner_radius_bottom_left = 2
	sb.content_margin_left = 5
	sb.content_margin_right = 4
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


static func get_active_tab_style() -> StyleBoxFlat:
	if _cached_active_btn != null:
		return _cached_active_btn
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.32, 0.26, 0.16, 0.98)
	sb.border_color = Color(1.0, 0.88, 0.44, 1.0)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_cached_active_btn = sb
	return _cached_active_btn


static func get_slot_box_style() -> StyleBoxFlat:
	if _cached_slot_box != null:
		return _cached_slot_box
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.12, 0.17, 0.96)
	sb.border_color = Color(0.66, 0.56, 0.36, 0.96)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(2)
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
