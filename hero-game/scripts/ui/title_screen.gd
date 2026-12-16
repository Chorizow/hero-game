extends Control

# Epic Dark-Fantasy Title Screen — Shattered Citadel Horizon, Fractured Abyssal Rift,
# Rising Embers, Bastion Silhouettes, & Bold Crest Typography.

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
var _embers: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _settings_menu = null

var _main_menu_box: VBoxContainer = null
var _slot_panel: PanelContainer = null
var _slot_title_lbl: Label = null
var _slot_list_box: VBoxContainer = null
var _slot_mode: String = "load"
var _continue_btn: Button = null
var _continue_sub_lbl: Label = null
var _hero_tex: Texture2D = null
var _fortress_tex: Texture2D = null


func _ready() -> void:
	GameSettings.ensure_loaded()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_tex = TextureLoader.load_tex("res://assets/textures/hero_sheet.png")
	_fortress_tex = TextureLoader.load_tex("res://assets/textures/broken_fortress.png")

	var rng := RandomNumberGenerator.new()
	rng.seed = 9081
	for _i in range(44):
		_embers.append({
			"x": rng.randf_range(0.0, 640.0),
			"y": rng.randf_range(40.0, 360.0),
			"vy": rng.randf_range(10.0, 28.0),
			"vx": rng.randf_range(-8.0, 12.0),
			"phase": rng.randf_range(0.0, TAU),
			"size": 2.0 if rng.randf() < 0.72 else 3.0,
			"hot": rng.randf() < 0.55,
		})
	for _i in range(52):
		_stars.append({
			"x": floorf(rng.randf_range(4.0, 636.0)),
			"y": floorf(rng.randf_range(4.0, 145.0)),
			"phase": rng.randf_range(0.0, TAU),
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
	for e in _embers:
		e["y"] = float(e["y"]) - float(e["vy"]) * delta
		e["x"] = float(e["x"]) + (float(e["vx"]) + sin(_anim_t * 1.8 + float(e["phase"])) * 6.0) * delta
		if float(e["y"]) < -6.0:
			e["y"] = 364.0
			e["x"] = fposmod(float(e["x"]) + 113.0, 640.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x if size.x > 10.0 else 640.0
	var h: float = size.y if size.y > 10.0 else 360.0
	var pulse: float = 0.86 + 0.14 * sin(_anim_t * 2.6)

	# 1) Dramatic multi-band blood-moon & obsidian sky
	draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.03, 0.06, 1.0))
	draw_rect(Rect2(0, h * 0.16, w, h * 0.24), Color(0.09, 0.04, 0.09, 0.90))
	draw_rect(Rect2(0, h * 0.36, w, h * 0.22), Color(0.18, 0.06, 0.09, 0.85))
	draw_rect(Rect2(0, h * 0.52, w, h * 0.16), Color(0.28, 0.10, 0.08, 0.72))

	# Twinkling stars in upper obsidian sky
	for st in _stars:
		var a: float = 0.22 + 0.45 * (0.5 + 0.5 * sin(_anim_t * 2.1 + float(st["phase"])))
		draw_rect(Rect2(Vector2(float(st["x"]), float(st["y"])), Vector2(1.0, 1.0)), Color(0.95, 0.88, 0.78, a))

	# 2) Fractured Eclipse / Abyssal Rift towering over the Dark Lord's horizon (right-center)
	var rift_c := Vector2(floorf(w * 0.73), floorf(h * 0.35))
	PixelDraw.draw_pixel_diamond(self, rift_c, 92.0 * pulse, Color(0.68, 0.14, 0.18, 0.14), 4.0)
	PixelDraw.draw_pixel_diamond(self, rift_c, 62.0 * pulse, Color(0.92, 0.28, 0.18, 0.22), 4.0)
	PixelDraw.draw_pixel_diamond(self, rift_c, 34.0 * pulse, Color(1.0, 0.66, 0.28, 0.34), 2.0)
	# Vertical crimson-gold rift tear splitting the sky
	draw_rect(Rect2(rift_c + Vector2(-4, -56), Vector2(8, 112)), Color(0.96, 0.32, 0.20, 0.32 * pulse))
	draw_rect(Rect2(rift_c + Vector2(-2, -46), Vector2(4, 92)), Color(1.0, 0.86, 0.54, 0.82 * pulse))

	# 3) Jagged dark volcanic peaks & distant ruined fortress spires
	var ridge_far := PackedVector2Array([
		Vector2(0, h * 0.66), Vector2(72, h * 0.50), Vector2(148, h * 0.58),
		Vector2(236, h * 0.44), Vector2(332, h * 0.55), Vector2(418, h * 0.42),
		Vector2(490, h * 0.48), Vector2(560, h * 0.37), Vector2(w, h * 0.52),
		Vector2(w, h), Vector2(0, h),
	])
	draw_colored_polygon(ridge_far, Color(0.06, 0.04, 0.07, 1.0))

	# Distant shattered citadel keep on the right ridge
	if _fortress_tex != null:
		draw_texture_rect(_fortress_tex, Rect2(Vector2(w * 0.62, h * 0.44), Vector2(150.0, 136.0)), false, Color(0.55, 0.42, 0.46, 0.92))

	# 4) Foreground craggy cliff ledge where the Hero stands overlooking the blighted Continent
	var cliff := PackedVector2Array([
		Vector2(0, h * 0.78), Vector2(210, h * 0.74), Vector2(390, h * 0.76),
		Vector2(505, h * 0.68), Vector2(595, h * 0.72), Vector2(w, h * 0.70),
		Vector2(w, h), Vector2(0, h),
	])
	draw_colored_polygon(cliff, Color(0.05, 0.04, 0.05, 1.0))

	# Glowing Haven Beacon brazier & Hero silhouette on the cliff overlooking the citadel
	var hero_pos := Vector2(floorf(w * 0.60), floorf(h * 0.70))
	PixelDraw.draw_pixel_diamond(self, hero_pos + Vector2(22, -6), 24.0 * pulse, Color(1.0, 0.58, 0.18, 0.24), 2.0)
	var bob: float = floorf(sin(_anim_t * 2.4) * 1.0)
	if _hero_tex != null:
		draw_texture_rect_region(_hero_tex, Rect2(hero_pos + Vector2(-14, -22 + bob), Vector2(42, 42)), Rect2(0, 0, 28, 28))

	# 5) Rising ash & glowing cinder embers across the entire frame
	for e in _embers:
		var sz: float = float(e["size"])
		var col: Color = Color(1.0, 0.58, 0.22, 0.85) if bool(e["hot"]) else Color(0.86, 0.76, 0.68, 0.45)
		draw_rect(Rect2(Vector2(floorf(float(e["x"])), floorf(float(e["y"]))), Vector2(sz, sz)), col)

	# Dramatic bottom & left vignette bands for sharp text contrast
	draw_rect(Rect2(0, 0, 286, h), Color(0.03, 0.02, 0.04, 0.44))


func _build_ui() -> void:
	var left_margin := MarginContainer.new()
	left_margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_margin.offset_left = 32.0
	left_margin.offset_top = 28.0
	left_margin.offset_right = 296.0
	left_margin.offset_bottom = -24.0
	add_child(left_margin)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 6)
	left_margin.add_child(left_v)

	var kicker_lbl := Label.new()
	kicker_lbl.text = "ACT I  •  THE UNDYING CYCLE"
	kicker_lbl.add_theme_font_size_override("font_size", 5)
	kicker_lbl.add_theme_color_override("font_color", Color(0.96, 0.52, 0.34, 0.96))
	UiTheme.apply_to_control(kicker_lbl)
	left_v.add_child(kicker_lbl)

	var title_lbl := Label.new()
	title_lbl.text = "HERO GAME"
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50, 1.0))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.18, 0.04, 0.06, 0.96))
	title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	UiTheme.apply_to_control(title_lbl)
	left_v.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "CHRONICLES OF THE BLIGHTED CONTINENT"
	sub_lbl.add_theme_font_size_override("font_size", 5)
	sub_lbl.add_theme_color_override("font_color", Color(0.88, 0.80, 0.66, 0.95))
	UiTheme.apply_to_control(sub_lbl)
	left_v.add_child(sub_lbl)

	var rule_bar := ColorRect.new()
	rule_bar.custom_minimum_size = Vector2(210, 2)
	rule_bar.color = Color(0.86, 0.62, 0.28, 0.85)
	left_v.add_child(rule_bar)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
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

	var ver_lbl := Label.new()
	ver_lbl.text = "BETA v0.11.0  •  THE CONTINENT"
	ver_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver_lbl.offset_left = 14.0
	ver_lbl.offset_top = -18.0
	ver_lbl.offset_right = 240.0
	ver_lbl.offset_bottom = -4.0
	ver_lbl.add_theme_font_size_override("font_size", 5)
	ver_lbl.add_theme_color_override("font_color", Color(0.76, 0.70, 0.56, 0.82))
	UiTheme.apply_to_control(ver_lbl)
	add_child(ver_lbl)

	_slot_panel = PanelContainer.new()
	_slot_panel.set_anchors_preset(Control.PRESET_CENTER)
	_slot_panel.offset_left = -158.0
	_slot_panel.offset_top = -82.0
	_slot_panel.offset_right = 158.0
	_slot_panel.offset_bottom = 82.0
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
		var run_tag: String = " · IN RUN RM %d/15" % int(s.get("run_room", 1)) if bool(s.get("in_run", false)) else ""
		_continue_sub_lbl.text = "  Slot %d: %s (Lv.%d%s) — %s" % [
			recent,
			String(s.get("hero_name", "Hero")),
			int(s.get("level", 1)),
			run_tag,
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
			var status_txt := ("IN RUN RM %d/15" % int(s.get("run_room", 1))) if bool(s.get("in_run", false)) else ("ACT I CLEARED" if bool(s.get("bram_defeated", false)) else ("RUNS: %d" % int(s.get("runs_attempted", 0))))
			var prefix := "OVERWRITE SLOT %d" % slot_idx if _slot_mode == "new" else "SLOT %d" % slot_idx
			main_btn.text = "%s — %s (Lv.%d | %s)\n  Saved: %s" % [
				prefix,
				String(s.get("hero_name", "Hero")),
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
