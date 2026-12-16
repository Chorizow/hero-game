extends RefCounted

# Enter the Gungeon–inspired 16-bit Fantasy Parchment & Aged Iron/Brass UI Theme.
# Uses crisp 9-slice pixel-art StyleBoxTexture frames (assets/textures/ui/*.png)
# with nearest-neighbor filtering, 1px dark ink outlines, hammered brass rivets,
# warm parchment scrolls, and aged mahogany tome covers.

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")

static var _cached_theme: Theme = null
static var _cached_font: Font = null
static var _cached_active_btn: StyleBox = null
static var _cached_slot_box: StyleBox = null
static var _cached_stat_pill: StyleBox = null
static var _cached_tome_cover: StyleBox = null
static var _cached_tome_page: StyleBox = null
static var _cached_slate_frame: StyleBox = null
static var _cached_parchment_tag: StyleBox = null
static var _cached_parchment_box: StyleBox = null
static var _cached_hud_frame: StyleBox = null
static var _cached_unshaded_mat: CanvasItemMaterial = null
static var _cached_world_tag_bg: StyleBox = null
static var _cached_world_prompt_bg: StyleBox = null


static func _make_9slice(tex_path: String, tex_margin: float, pad_x: float, pad_y: float, fallback_bg: Color, fallback_border: Color) -> StyleBox:
	var tex: Texture2D = TextureLoader.load_tex(tex_path)
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.draw_center = true
		sb.texture_margin_left = tex_margin
		sb.texture_margin_top = tex_margin
		sb.texture_margin_right = tex_margin
		sb.texture_margin_bottom = tex_margin
		sb.content_margin_left = pad_x
		sb.content_margin_right = pad_x
		sb.content_margin_top = pad_y
		sb.content_margin_bottom = pad_y
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		return sb

	var fb := StyleBoxFlat.new()
	fb.bg_color = fallback_bg
	fb.border_color = fallback_border
	fb.set_border_width_all(2)
	fb.set_corner_radius_all(0)
	fb.anti_aliasing = false
	fb.content_margin_left = pad_x
	fb.content_margin_right = pad_x
	fb.content_margin_top = pad_y
	fb.content_margin_bottom = pad_y
	return fb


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

	# 9-slice Fantasy Iron & Hammered Brass Panel (36x36, 10px ornate clasps)
	var panel_sb: StyleBox = _make_9slice(
		"res://assets/textures/ui/ui_frame_ornate.png", 10.0, 8.0, 7.0,
		Color(0.15, 0.13, 0.17, 0.97), Color(0.76, 0.62, 0.36, 1.0)
	)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	# 9-slice Sculpted Fantasy Wood & Brass Buttons (24x24, 6px corners)
	var btn_normal: StyleBox = _make_9slice(
		"res://assets/textures/ui/ui_btn_normal.png", 6.0, 7.0, 5.0,
		Color(0.22, 0.18, 0.20, 0.98), Color(0.64, 0.52, 0.34, 1.0)
	)
	var btn_hover: StyleBox = _make_9slice(
		"res://assets/textures/ui/ui_btn_hover.png", 6.0, 7.0, 5.0,
		Color(0.32, 0.25, 0.22, 1.0), Color(0.98, 0.84, 0.42, 1.0)
	)
	var btn_pressed: StyleBox = _make_9slice(
		"res://assets/textures/ui/ui_btn_pressed.png", 6.0, 7.0, 5.0,
		Color(0.40, 0.29, 0.17, 1.0), Color(1.0, 0.92, 0.52, 1.0)
	)
	var btn_disabled: StyleBox = _make_9slice(
		"res://assets/textures/ui/ui_btn_disabled.png", 6.0, 7.0, 5.0,
		Color(0.11, 0.10, 0.12, 0.82), Color(0.28, 0.26, 0.28, 0.78)
	)
	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	# LineEdit pixel parchment-ink box
	var le_sb: StyleBox = _make_9slice(
		"res://assets/textures/ui/ui_parchment_scroll.png", 10.0, 7.0, 5.0,
		Color(0.92, 0.86, 0.72, 1.0), Color(0.34, 0.24, 0.16, 1.0)
	)
	theme.set_stylebox("normal", "LineEdit", le_sb)
	theme.set_color("font_color", "LineEdit", Color(0.16, 0.10, 0.08, 1.0))
	theme.set_color("caret_color", "LineEdit", Color(0.55, 0.16, 0.12, 1.0))

	theme.set_color("font_color", "Label", Color(0.96, 0.92, 0.82, 1.0))
	theme.set_color("font_color", "Button", Color(0.96, 0.92, 0.82, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.94, 0.58, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.52, 0.50, 0.52, 0.85))
	theme.set_font("font", "Label", font)
	theme.set_font("font", "Button", font)
	theme.set_font("font", "LineEdit", font)

	# Pixelized VScrollBar & HScrollBar (0px corner radius, crisp brass grabber, dark slate track)
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.08, 0.07, 0.11, 0.96)
	sb_track.border_color = Color(0.32, 0.27, 0.20, 0.95)
	sb_track.set_border_width_all(1)
	sb_track.set_corner_radius_all(0)
	sb_track.anti_aliasing = false
	sb_track.content_margin_left = 2.0
	sb_track.content_margin_right = 2.0
	sb_track.content_margin_top = 2.0
	sb_track.content_margin_bottom = 2.0

	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.58, 0.46, 0.26, 1.0)
	sb_grab.border_color = Color(0.14, 0.10, 0.08, 1.0)
	sb_grab.set_border_width_all(1)
	sb_grab.set_corner_radius_all(0)
	sb_grab.anti_aliasing = false

	var sb_grab_hl := StyleBoxFlat.new()
	sb_grab_hl.bg_color = Color(0.86, 0.72, 0.36, 1.0)
	sb_grab_hl.border_color = Color(1.0, 0.94, 0.58, 1.0)
	sb_grab_hl.set_border_width_all(1)
	sb_grab_hl.set_corner_radius_all(0)
	sb_grab_hl.anti_aliasing = false

	var sb_grab_pr := StyleBoxFlat.new()
	sb_grab_pr.bg_color = Color(0.96, 0.82, 0.42, 1.0)
	sb_grab_pr.border_color = Color(1.0, 0.96, 0.70, 1.0)
	sb_grab_pr.set_border_width_all(1)
	sb_grab_pr.set_corner_radius_all(0)
	sb_grab_pr.anti_aliasing = false

	for sb_type in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", sb_type, sb_track)
		theme.set_stylebox("scroll_focus", sb_type, sb_track)
		theme.set_stylebox("grabber", sb_type, sb_grab)
		theme.set_stylebox("grabber_highlight", sb_type, sb_grab_hl)
		theme.set_stylebox("grabber_pressed", sb_type, sb_grab_pr)

	_cached_theme = theme
	return _cached_theme


static func get_tome_cover_style() -> StyleBox:
	if _cached_tome_cover != null:
		return _cached_tome_cover
	_cached_tome_cover = _make_9slice(
		"res://assets/textures/ui/ui_tome_cover.png", 10.0, 7.0, 7.0,
		Color(0.32, 0.15, 0.16, 1.0), Color(0.12, 0.06, 0.08, 1.0)
	)
	return _cached_tome_cover


static func get_tome_page_style() -> StyleBox:
	if _cached_tome_page != null:
		return _cached_tome_page
	_cached_tome_page = _make_9slice(
		"res://assets/textures/ui/ui_tome_page.png", 10.0, 9.0, 8.0,
		Color(0.22, 0.19, 0.18, 0.98), Color(0.84, 0.72, 0.48, 1.0)
	)
	return _cached_tome_page


static func get_parchment_dialog_style() -> StyleBox:
	if _cached_parchment_box != null:
		return _cached_parchment_box
	_cached_parchment_box = _make_9slice(
		"res://assets/textures/ui/ui_parchment_scroll.png", 10.0, 10.0, 8.0,
		Color(0.91, 0.85, 0.71, 0.99), Color(0.28, 0.18, 0.12, 1.0)
	)
	return _cached_parchment_box


static func get_slate_frame_style() -> StyleBox:
	if _cached_slate_frame != null:
		return _cached_slate_frame
	_cached_slate_frame = _make_9slice(
		"res://assets/textures/ui/ui_frame_ornate.png", 10.0, 12.0, 10.0,
		Color(0.14, 0.12, 0.15, 0.97), Color(0.68, 0.56, 0.36, 1.0)
	)
	return _cached_slate_frame


static func get_stat_pill_style() -> StyleBox:
	if _cached_stat_pill != null:
		return _cached_stat_pill
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.08, 0.12, 0.96)
	sb.border_color = Color(0.56, 0.46, 0.28, 0.95)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	_cached_stat_pill = sb
	return _cached_stat_pill


static func get_parchment_tag_style() -> StyleBox:
	if _cached_parchment_tag != null:
		return _cached_parchment_tag
	_cached_parchment_tag = _make_9slice(
		"res://assets/textures/ui/ui_parchment_scroll.png", 8.0, 6.0, 4.0,
		Color(0.90, 0.84, 0.68, 1.0), Color(0.42, 0.30, 0.18, 1.0)
	)
	return _cached_parchment_tag


static func get_bookmark_tab_style(active: bool, accent: Color) -> StyleBox:
	var path: String = "res://assets/textures/ui/ui_btn_hover.png" if active else "res://assets/textures/ui/ui_btn_normal.png"
	var sb: StyleBox = _make_9slice(path, 6.0, 6.0, 4.0, accent if active else accent.darkened(0.46), Color(0.98, 0.90, 0.58, 1.0))
	if sb is StyleBoxTexture:
		var sbt := sb as StyleBoxTexture
		sbt.modulate_color = accent.lightened(0.22) if active else accent.darkened(0.18)
	return sb


static func get_active_tab_style() -> StyleBox:
	if _cached_active_btn != null:
		return _cached_active_btn
	_cached_active_btn = _make_9slice(
		"res://assets/textures/ui/ui_btn_pressed.png", 6.0, 7.0, 5.0,
		Color(0.38, 0.27, 0.15, 1.0), Color(1.0, 0.88, 0.42, 1.0)
	)
	return _cached_active_btn


static func get_slot_box_style() -> StyleBox:
	if _cached_slot_box != null:
		return _cached_slot_box
	_cached_slot_box = _make_9slice(
		"res://assets/textures/ui/ui_slot_socket.png", 6.0, 4.0, 4.0,
		Color(0.13, 0.11, 0.14, 0.98), Color(0.68, 0.56, 0.34, 1.0)
	)
	return _cached_slot_box


static func get_ornate_hud_frame_style() -> StyleBox:
	if _cached_hud_frame != null:
		return _cached_hud_frame
	_cached_hud_frame = _make_9slice(
		"res://assets/textures/ui/ui_hud_bar_frame.png", 8.0, 7.0, 5.0,
		Color(0.11, 0.10, 0.13, 0.94), Color(0.82, 0.66, 0.34, 1.0)
	)
	return _cached_hud_frame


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


static func get_unshaded_material() -> CanvasItemMaterial:
	if _cached_unshaded_mat == null:
		_cached_unshaded_mat = CanvasItemMaterial.new()
		_cached_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _cached_unshaded_mat


static func get_world_tag_style(is_prompt: bool = false) -> StyleBox:
	if is_prompt:
		if _cached_world_prompt_bg == null:
			var psb := StyleBoxFlat.new()
			psb.bg_color = Color(0.06, 0.05, 0.09, 0.92)
			psb.border_color = Color(0.94, 0.78, 0.34, 0.96)
			psb.set_border_width_all(1)
			psb.set_corner_radius_all(0)
			psb.anti_aliasing = false
			psb.content_margin_left = 4.0
			psb.content_margin_right = 4.0
			psb.content_margin_top = 1.0
			psb.content_margin_bottom = 1.0
			_cached_world_prompt_bg = psb
		return _cached_world_prompt_bg
	if _cached_world_tag_bg == null:
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.05, 0.04, 0.08, 0.86)
		nsb.border_color = Color(0.28, 0.24, 0.34, 0.92)
		nsb.set_border_width_all(1)
		nsb.set_corner_radius_all(0)
		nsb.anti_aliasing = false
		nsb.content_margin_left = 3.0
		nsb.content_margin_right = 3.0
		nsb.content_margin_top = 1.0
		nsb.content_margin_bottom = 1.0
		_cached_world_tag_bg = nsb
	return _cached_world_tag_bg


static func create_world_tag(parent: Node, text: String, y_offset: float, text_color: Color, is_prompt: bool = false, z_ord: int = 45) -> Dictionary:
	var unshaded := get_unshaded_material()
	var center := CenterContainer.new()
	center.position = Vector2(-120.0, y_offset)
	center.size = Vector2(240.0, 12.0)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.z_index = z_ord
	center.material = unshaded

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.material = unshaded
	panel.add_theme_stylebox_override("panel", get_world_tag_style(is_prompt))
	center.add_child(panel)

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.material = unshaded
	apply_to_control(lbl)
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 1.0))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	panel.add_child(lbl)

	if parent != null:
		parent.add_child(center)
	return {"root": center, "label": lbl}
