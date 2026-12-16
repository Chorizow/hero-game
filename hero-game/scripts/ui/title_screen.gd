extends Control

const SaveManager = preload("res://scripts/data/save_manager.gd")
const GameSettings = preload("res://scripts/data/game_settings.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const SettingsMenuScript = preload("res://scripts/ui/settings_menu.gd")
const CustomCursorScript = preload("res://scripts/ui/custom_cursor.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const MusicPlayerScript = preload("res://scripts/audio/music_player.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

const GAME_SCENE_PATH: String = "res://scenes/world/overworld.tscn"
const CUSTOMIZER_SCENE_PATH: String = "res://scenes/ui/customizer_screen.tscn"

var _anim_t: float = 0.0
var _fireflies: Array[Dictionary] = []
var _settings_menu = null

var _main_menu_box: VBoxContainer = null
var _slot_panel: PanelContainer = null
var _slot_title_lbl: Label = null
var _slot_list_box: VBoxContainer = null
var _slot_mode: String = "load" # "load" or "new"
var _continue_btn: Button = null
var _continue_sub_lbl: Label = null
var _hero_tex: Texture2D = null
var _partner_tex: Texture2D = null


func _ready() -> void:
	GameSettings.ensure_loaded()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_tex = TextureLoader.load_tex("res://assets/textures/hero_sheet.png")
	_partner_tex = TextureLoader.load_tex("res://assets/textures/companion_fighter_sheet.png")

	var rng := RandomNumberGenerator.new()
	rng.seed = 7742
	for _i in range(28):
		_fireflies.append({
			"x": rng.randf_range(24.0, 616.0),
			"y": rng.randf_range(26.0, 290.0),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.8, 2.2),
			"size": float(rng.randi_range(2, 3)),
		})

	var music = MusicPlayerScript.new()
	music.name = "MusicPlayer"
	add_child(music)
	music.play_track("title")

	var cursor = CustomCursorScript.new()
	cursor.name = "CustomCursor"
	add_child(cursor)

	_build_ui()
	_refresh_continue_button()


func _process(delta: float) -> void:
	_anim_t += delta
	queue_redraw()


func _draw() -> void:
	var w: float = size.x if size.x > 10.0 else 640.0
	var h: float = size.y if size.y > 10.0 else 360.0

	# 16-bit dusk-to-midnight banded sky over The Continent
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.06, 0.11, 1.0))
	draw_rect(Rect2(0, h * 0.24, w, h * 0.32), Color(0.08, 0.09, 0.16, 0.88))
	draw_rect(Rect2(0, h * 0.50, w, h * 0.22), Color(0.12, 0.12, 0.18, 0.92))

	# Distant mountain silhouettes
	var ridge_far := PackedVector2Array([
		Vector2(0, h * 0.62), Vector2(90, h * 0.44), Vector2(185, h * 0.54),
		Vector2(290, h * 0.38), Vector2(410, h * 0.50), Vector2(530, h * 0.41),
		Vector2(w, h * 0.56), Vector2(w, h), Vector2(0, h),
	])
	draw_colored_polygon(ridge_far, Color(0.06, 0.08, 0.13, 1.0))

	# Verdant hills foreground
	var ridge_near := PackedVector2Array([
		Vector2(0, h * 0.72), Vector2(140, h * 0.64), Vector2(320, h * 0.68),
		Vector2(490, h * 0.62), Vector2(w, h * 0.70), Vector2(w, h), Vector2(0, h),
	])
	draw_colored_polygon(ridge_near, Color(0.08, 0.13, 0.11, 1.0))

	# Stepped 16-bit stone sanctuary plateau + pixel Waystone aura (ZERO circles)
	var waystone_pos := Vector2(floorf(w * 0.72), floorf(h * 0.71))
	PixelDraw.draw_pixel_ellipse(self, waystone_pos + Vector2(0, 8), 58.0, 22.0, Color(0.14, 0.15, 0.16, 0.90), 4.0)
	PixelDraw.draw_pixel_ellipse(self, waystone_pos + Vector2(0, 6), 44.0, 16.0, Color(0.20, 0.21, 0.22, 0.95), 4.0)

	var pulse: float = 0.88 + sin(_anim_t * 3.4) * 0.12
	PixelDraw.draw_pixel_diamond(self, waystone_pos + Vector2(0, -10), 68.0 * pulse, Color(0.28, 0.72, 0.96, 0.08), 4.0)
	PixelDraw.draw_pixel_diamond(self, waystone_pos + Vector2(0, -10), 38.0 * pulse, Color(0.36, 0.84, 1.0, 0.14), 4.0)
	PixelDraw.draw_pixel_diamond(self, waystone_pos + Vector2(0, -10), 18.0 * pulse, Color(0.62, 0.94, 1.0, 0.24), 2.0)

	# Waystone obelisk monolith with crisp dark pixel outline
	var ob_rect := Rect2(waystone_pos + Vector2(-8, -28), Vector2(16, 38))
	draw_rect(ob_rect, Color(0.26, 0.30, 0.36, 1.0))
	draw_rect(Rect2(waystone_pos + Vector2(-5, -34), Vector2(10, 6)), Color(0.32, 0.36, 0.42, 1.0))
	PixelDraw.draw_pixel_box_outline(self, ob_rect, Color(0.06, 0.06, 0.08, 1.0), 2.0)
	draw_rect(Rect2(waystone_pos + Vector2(-2, -24), Vector2(4, 26)), Color(0.55, 0.94, 1.0, 0.92 * pulse))

	# Hero & Partner standing by the Waystone
	var bob: float = floorf(sin(_anim_t * 2.6) * 1.5)
	if _hero_tex != null:
		draw_texture_rect_region(_hero_tex, Rect2(waystone_pos + Vector2(-46, -18 + bob), Vector2(28, 28)), Rect2(0, 0, 28, 28))
	if _partner_tex != null:
		draw_texture_rect_region(_partner_tex, Rect2(waystone_pos + Vector2(20, -16 - bob), Vector2(28, 28)), Rect2(0, 0, 28, 28))

	# Drifting pixel fireflies (square 2x2 / 3x3 pixel sparks)
	for ff in _fireflies:
		var fx: float = floorf(float(ff["x"]) + sin(_anim_t * float(ff["speed"]) + float(ff["phase"])) * 10.0)
		var fy: float = floorf(float(ff["y"]) + cos(_anim_t * float(ff["speed"]) * 0.7 + float(ff["phase"])) * 6.0)
		var alpha: float = 0.25 + 0.55 * (0.5 + 0.5 * sin(_anim_t * 2.4 + float(ff["phase"])))
		var sz: float = float(ff["size"])
		draw_rect(Rect2(Vector2(fx, fy), Vector2(sz, sz)), Color(0.98, 0.92, 0.62, alpha))


func _build_ui() -> void:
	var left_margin := MarginContainer.new()
	left_margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_margin.offset_left = 34.0
	left_margin.offset_top = 34.0
	left_margin.offset_right = 310.0
	left_margin.offset_bottom = -28.0
	add_child(left_margin)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 8)
	left_margin.add_child(left_v)

	var title_lbl := Label.new()
	title_lbl.text = "HERO GAME"
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
	UiTheme.apply_to_control(title_lbl)
	left_v.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "CHRONICLES OF THE CONTINENT  —  ACT I"
	sub_lbl.add_theme_font_size_override("font_size", 5)
	sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.62, 0.95))
	UiTheme.apply_to_control(sub_lbl)
	left_v.add_child(sub_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	left_v.add_child(spacer)

	var menu_panel := PanelContainer.new()
	UiTheme.apply_to_control(menu_panel)
	menu_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	left_v.add_child(menu_panel)

	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	menu_panel.add_child(inner)

	_main_menu_box = VBoxContainer.new()
	_main_menu_box.add_theme_constant_override("separation", 5)
	inner.add_child(_main_menu_box)

	_continue_btn = Button.new()
	_continue_btn.text = "CONTINUE JOURNEY"
	_continue_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_continue_btn.pressed.connect(_on_continue_pressed)
	_main_menu_box.add_child(_continue_btn)

	_continue_sub_lbl = Label.new()
	_continue_sub_lbl.add_theme_font_size_override("font_size", 5)
	_continue_sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.64, 0.92))
	_main_menu_box.add_child(_continue_sub_lbl)

	var new_btn := Button.new()
	new_btn.text = "NEW JOURNEY"
	new_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	new_btn.pressed.connect(_on_new_journey_pressed)
	_main_menu_box.add_child(new_btn)

	var load_btn := Button.new()
	load_btn.text = "LOAD JOURNEY (SLOTS)"
	load_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	load_btn.pressed.connect(_on_load_journey_pressed)
	_main_menu_box.add_child(load_btn)

	var settings_btn := Button.new()
	settings_btn.text = "SETTINGS & CONTROLS"
	settings_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	settings_btn.pressed.connect(_on_settings_pressed)
	_main_menu_box.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.text = "QUIT GAME"
	quit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	quit_btn.pressed.connect(_on_quit_pressed)
	_main_menu_box.add_child(quit_btn)

	# Version footer
	var ver_lbl := Label.new()
	ver_lbl.text = "BETA v0.10.0  •  THE CONTINENT"
	ver_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver_lbl.offset_left = 14.0
	ver_lbl.offset_top = -18.0
	ver_lbl.offset_right = 240.0
	ver_lbl.offset_bottom = -4.0
	ver_lbl.add_theme_font_size_override("font_size", 5)
	ver_lbl.add_theme_color_override("font_color", Color(0.76, 0.70, 0.56, 0.82))
	UiTheme.apply_to_control(ver_lbl)
	add_child(ver_lbl)

	# Save Slot Modal Panel
	_slot_panel = PanelContainer.new()
	_slot_panel.set_anchors_preset(Control.PRESET_CENTER)
	_slot_panel.offset_left = -185.0
	_slot_panel.offset_top = -118.0
	_slot_panel.offset_right = 185.0
	_slot_panel.offset_bottom = 118.0
	UiTheme.apply_to_control(_slot_panel)
	_slot_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	_slot_panel.visible = false
	add_child(_slot_panel)

	var sp_inner := PanelContainer.new()
	sp_inner.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	_slot_panel.add_child(sp_inner)

	var sp_v := VBoxContainer.new()
	sp_v.add_theme_constant_override("separation", 6)
	sp_inner.add_child(sp_v)

	var sp_hdr := HBoxContainer.new()
	sp_v.add_child(sp_hdr)
	_slot_title_lbl = Label.new()
	_slot_title_lbl.text = "SELECT SAVE SLOT"
	_slot_title_lbl.add_theme_font_size_override("font_size", 6)
	_slot_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48, 1.0))
	_slot_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_hdr.add_child(_slot_title_lbl)

	var sp_close := Button.new()
	sp_close.text = "BACK"
	sp_close.pressed.connect(func() -> void:
		SfxPlayer.play(self, "click", 0.03)
		_slot_panel.visible = false
	)
	sp_hdr.add_child(sp_close)

	_slot_list_box = VBoxContainer.new()
	_slot_list_box.add_theme_constant_override("separation", 6)
	_slot_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp_v.add_child(_slot_list_box)

	_settings_menu = SettingsMenuScript.new()
	_settings_menu.name = "SettingsMenu"
	_settings_menu.is_title_screen = true
	add_child(_settings_menu)


func _refresh_continue_button() -> void:
	var recent := SaveManager.get_most_recent_slot()
	if recent > 0:
		var s := SaveManager.get_slot_summary(recent)
		_continue_btn.visible = true
		_continue_sub_lbl.visible = true
		_continue_sub_lbl.text = "  Slot %d: %s & %s (Lv.%d) — %s" % [
			recent,
			String(s.get("hero_name", "Hero")),
			String(s.get("partner_name", "Aegis")),
			int(s.get("level", 1)),
			String(s.get("updated_at", "")),
		]
	else:
		_continue_btn.visible = false
		_continue_sub_lbl.visible = false


func _on_continue_pressed() -> void:
	var recent := SaveManager.get_most_recent_slot()
	if recent <= 0:
		return
	SfxPlayer.play(self, "quest", 0.03)
	if SaveManager.load_slot(recent):
		get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_new_journey_pressed() -> void:
	SfxPlayer.play(self, "click", 0.03)
	_open_slot_panel("new")


func _on_load_journey_pressed() -> void:
	SfxPlayer.play(self, "click", 0.03)
	_open_slot_panel("load")


func _on_settings_pressed() -> void:
	SfxPlayer.play(self, "click", 0.03)
	if _settings_menu != null and _settings_menu.has_method("open_menu"):
		_settings_menu.open_menu()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _open_slot_panel(mode: String) -> void:
	_slot_mode = mode
	_slot_title_lbl.text = "CHOOSE SLOT FOR NEW JOURNEY" if mode == "new" else "LOAD SAVED JOURNEY"
	_slot_panel.visible = true
	_rebuild_slot_list()


func _rebuild_slot_list() -> void:
	for ch in _slot_list_box.get_children():
		ch.queue_free()

	for slot_idx in range(1, SaveManager.MAX_SLOTS + 1):
		var s := SaveManager.get_slot_summary(slot_idx)
		var exists := bool(s.get("exists", false))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_slot_list_box.add_child(row)

		var main_btn := Button.new()
		main_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if exists:
			var status_txt := "ACT I CLEARED" if bool(s.get("bram_defeated", false)) else ("RUNS: %d" % int(s.get("runs_attempted", 0)))
			var prefix := "OVERWRITE SLOT %d" % slot_idx if _slot_mode == "new" else "SLOT %d" % slot_idx
			main_btn.text = "%s — %s & %s (Lv.%d | %s)\n  Saved: %s" % [
				prefix,
				String(s.get("hero_name", "Hero")),
				String(s.get("partner_name", "Aegis")),
				int(s.get("level", 1)),
				status_txt,
				String(s.get("updated_at", "")),
			]
		else:
			main_btn.text = "SLOT %d — [ EMPTY ]" % slot_idx
			if _slot_mode == "load":
				main_btn.disabled = true

		main_btn.pressed.connect(_on_slot_selected.bind(slot_idx))
		row.add_child(main_btn)

		if exists:
			var del_btn := Button.new()
			del_btn.text = "DEL"
			del_btn.custom_minimum_size = Vector2(36, 0)
			del_btn.pressed.connect(_on_slot_deleted.bind(slot_idx))
			row.add_child(del_btn)


func _on_slot_selected(slot_idx: int) -> void:
	SfxPlayer.play(self, "quest", 0.03)
	if _slot_mode == "new":
		SaveManager.start_new_game(slot_idx)
		get_tree().change_scene_to_file(CUSTOMIZER_SCENE_PATH)
	else:
		if SaveManager.load_slot(slot_idx):
			get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_slot_deleted(slot_idx: int) -> void:
	SfxPlayer.play(self, "click", 0.04)
	SaveManager.delete_slot(slot_idx)
	_refresh_continue_button()
	_rebuild_slot_list()
