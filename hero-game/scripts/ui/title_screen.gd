extends Control

# High-Impact 16-Bit Dark-Fantasy Title Screen:
# Full-bleed panoramic Continent overview & Hero key art with subtle parallax,
# drifting ember/ash atmosphere, bold centered crest, and centered menu buttons.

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
const KEY_ART_PATH: String = "res://assets/textures/title_key_art.png"

var _anim_t: float = 0.0
var _embers: Array[Dictionary] = []
var _parallax_offset: Vector2 = Vector2.ZERO
var _settings_menu = null

var _key_art_tex: Texture2D = null
var _main_menu_box: VBoxContainer = null
var _slot_panel: PanelContainer = null
var _slot_title_lbl: Label = null
var _slot_list_box: VBoxContainer = null
var _slot_mode: String = "load"
var _continue_btn: Button = null
var _continue_sub_lbl: Label = null
var _fade_veil: ColorRect = null
var _is_transitioning: bool = false


func _ready() -> void:
	GameSettings.ensure_loaded()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_key_art_tex = TextureLoader.load_tex(KEY_ART_PATH)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9081
	for _i in range(42):
		_embers.append({
			"x": rng.randf_range(0.0, 640.0),
			"y": rng.randf_range(20.0, 360.0),
			"vy": rng.randf_range(9.0, 24.0),
			"vx": rng.randf_range(-10.0, 8.0),
			"phase": rng.randf_range(0.0, TAU),
			"size": 1.0 if rng.randf() < 0.65 else 2.0,
			"hot": rng.randf() < 0.62,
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
	_play_opening_transition()


func _process(delta: float) -> void:
	_anim_t += delta
	var vp_sz: Vector2 = size if size.x > 10.0 else Vector2(640.0, 360.0)
	var mp: Vector2 = get_local_mouse_position()
	var norm := Vector2(
		clampf((mp.x / maxf(1.0, vp_sz.x)) * 2.0 - 1.0, -1.0, 1.0),
		clampf((mp.y / maxf(1.0, vp_sz.y)) * 2.0 - 1.0, -1.0, 1.0)
	)
	var target_off := Vector2(-norm.x * 6.0, -norm.y * 3.5)
	_parallax_offset = _parallax_offset.lerp(target_off, minf(1.0, delta * 3.5))

	for e in _embers:
		e["y"] = float(e["y"]) - float(e["vy"]) * delta
		e["x"] = float(e["x"]) + (float(e["vx"]) + sin(_anim_t * 1.9 + float(e["phase"])) * 5.0) * delta
		if float(e["y"]) < -6.0:
			e["y"] = 364.0
			e["x"] = fposmod(float(e["x"]) + 113.0, 640.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x if size.x > 10.0 else 640.0
	var h: float = size.y if size.y > 10.0 else 360.0

	# Pure pitch-black Dark Souls style opening void
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.0, 1.0))

	# Subtle rising bonfire cinders drifting through the darkness
	for e in _embers:
		var sz: float = float(e["size"])
		var col: Color = Color(0.95, 0.52, 0.18, 0.48) if bool(e["hot"]) else Color(0.76, 0.70, 0.62, 0.22)
		draw_rect(Rect2(Vector2(floorf(float(e["x"])), floorf(float(e["y"]))), Vector2(sz, sz)), col)


func _build_ui() -> void:
	# Centered vertical stack: Bold Crest at upper-center + Compact Menu Panel dead-center
	var center_box := VBoxContainer.new()
	center_box.set_anchors_preset(Control.PRESET_CENTER)
	center_box.offset_left = -126.0
	center_box.offset_right = 126.0
	center_box.offset_top = -142.0
	center_box.offset_bottom = 136.0
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_box.add_theme_constant_override("separation", 4)
	add_child(center_box)

	var kicker_lbl := Label.new()
	kicker_lbl.text = "ACT I  ·  THE UNDYING CYCLE"
	kicker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker_lbl.add_theme_font_size_override("font_size", 5)
	kicker_lbl.add_theme_color_override("font_color", Color(1.0, 0.76, 0.42, 0.98))
	kicker_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.04, 0.98))
	kicker_lbl.add_theme_constant_override("shadow_offset_x", 1)
	kicker_lbl.add_theme_constant_override("shadow_offset_y", 1)
	UiTheme.apply_to_control(kicker_lbl)
	center_box.add_child(kicker_lbl)

	var title_lbl := Label.new()
	title_lbl.text = "ASHBOUND"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.10, 0.03, 0.05, 0.98))
	title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	UiTheme.apply_to_control(title_lbl)
	center_box.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "CHRONICLES OF THE BLIGHTED CONTINENT"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 5)
	sub_lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74, 0.98))
	sub_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.05, 0.98))
	sub_lbl.add_theme_constant_override("shadow_offset_x", 1)
	sub_lbl.add_theme_constant_override("shadow_offset_y", 1)
	UiTheme.apply_to_control(sub_lbl)
	center_box.add_child(sub_lbl)

	var rule_wrap := CenterContainer.new()
	center_box.add_child(rule_wrap)
	var rule_bar := ColorRect.new()
	rule_bar.custom_minimum_size = Vector2(168, 2)
	rule_bar.color = Color(0.92, 0.68, 0.30, 0.92)
	rule_wrap.add_child(rule_bar)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	center_box.add_child(spacer)

	# Sleek centered semi-transparent dark-tome menu frame
	var menu_wrap := CenterContainer.new()
	center_box.add_child(menu_wrap)

	var menu_panel := PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(174.0, 0.0)
	UiTheme.apply_to_control(menu_panel)
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.06, 0.05, 0.09, 0.82)
	frame_sb.border_color = Color(0.84, 0.66, 0.32, 0.96)
	frame_sb.set_border_width_all(1)
	frame_sb.content_margin_left = 8.0
	frame_sb.content_margin_right = 8.0
	frame_sb.content_margin_top = 8.0
	frame_sb.content_margin_bottom = 8.0
	menu_panel.add_theme_stylebox_override("panel", frame_sb)
	menu_wrap.add_child(menu_panel)

	_main_menu_box = VBoxContainer.new()
	_main_menu_box.add_theme_constant_override("separation", 5)
	menu_panel.add_child(_main_menu_box)

	_continue_btn = Button.new()
	_continue_btn.text = "CONTINUE JOURNEY"
	_continue_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_btn.pressed.connect(_on_continue_pressed)
	_main_menu_box.add_child(_continue_btn)

	_continue_sub_lbl = Label.new()
	_continue_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_sub_lbl.add_theme_font_size_override("font_size", 4)
	_continue_sub_lbl.add_theme_color_override("font_color", Color(0.88, 0.84, 0.68, 0.96))
	_main_menu_box.add_child(_continue_sub_lbl)

	var new_btn := Button.new()
	new_btn.text = "NEW JOURNEY"
	new_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	new_btn.pressed.connect(_on_new_journey_pressed)
	_main_menu_box.add_child(new_btn)

	var load_btn := Button.new()
	load_btn.text = "LOAD JOURNEY"
	load_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	load_btn.pressed.connect(_on_load_journey_pressed)
	_main_menu_box.add_child(load_btn)

	var settings_btn := Button.new()
	settings_btn.text = "SETTINGS & CONTROLS"
	settings_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_btn.pressed.connect(_on_settings_pressed)
	_main_menu_box.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.text = "QUIT GAME"
	quit_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	quit_btn.pressed.connect(_on_quit_pressed)
	_main_menu_box.add_child(quit_btn)

	var ver_lbl := Label.new()
	ver_lbl.text = "ACT I BUILD v0.12.0  ·  THE CONTINENT"
	ver_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver_lbl.offset_left = 10.0
	ver_lbl.offset_top = -16.0
	ver_lbl.offset_right = 240.0
	ver_lbl.offset_bottom = -3.0
	ver_lbl.add_theme_font_size_override("font_size", 4)
	ver_lbl.add_theme_color_override("font_color", Color(0.86, 0.80, 0.66, 0.90))
	ver_lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.95))
	ver_lbl.add_theme_constant_override("shadow_offset_x", 1)
	ver_lbl.add_theme_constant_override("shadow_offset_y", 1)
	UiTheme.apply_to_control(ver_lbl)
	add_child(ver_lbl)

	_slot_panel = PanelContainer.new()
	_slot_panel.set_anchors_preset(Control.PRESET_CENTER)
	_slot_panel.offset_left = -184.0
	_slot_panel.offset_top = -103.0
	_slot_panel.offset_right = 184.0
	_slot_panel.offset_bottom = 103.0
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
	_slot_title_lbl.add_theme_color_override("font_color", Color(0.22, 0.13, 0.08, 1.0))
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
		var run_tag: String = " · RUN RM %d/15" % int(s.get("run_room", 1)) if bool(s.get("in_run", false)) else ""
		_continue_sub_lbl.text = "Slot %d: %s (Lv.%d%s)" % [
			recent,
			String(s.get("hero_name", "Hero")),
			int(s.get("level", 1)),
			run_tag,
		]
	else:
		_continue_btn.visible = false
		_continue_sub_lbl.visible = false


func _play_opening_transition() -> void:
	_fade_veil = ColorRect.new()
	_fade_veil.name = "TransitionVeil"
	_fade_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_veil.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_veil.z_index = 200
	add_child(_fade_veil)
	var tw := create_tween()
	tw.tween_interval(0.28)
	tw.tween_property(_fade_veil, "color:a", 0.0, 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _transition_to_scene(target_path: String, fade_dur: float = 1.05) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	if _fade_veil == null or not is_instance_valid(_fade_veil):
		_fade_veil = ColorRect.new()
		_fade_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade_veil.color = Color(0.0, 0.0, 0.0, 0.0)
		_fade_veil.z_index = 200
		add_child(_fade_veil)
	_fade_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade_veil, "color:a", 1.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.18)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(target_path)
	)


func _on_continue_pressed() -> void:
	if _is_transitioning:
		return
	var recent := SaveManager.get_most_recent_slot()
	if recent <= 0:
		return
	SfxPlayer.play(self, "quest", 0.03)
	if SaveManager.load_slot(recent):
		_transition_to_scene(GAME_SCENE_PATH, 1.10)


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
	if _is_transitioning:
		return
	SfxPlayer.play(self, "quest", 0.03)
	if _slot_mode == "new":
		SaveManager.start_new_game(slot_idx)
		_transition_to_scene(CUSTOMIZER_SCENE_PATH, 0.90)
	else:
		if SaveManager.load_slot(slot_idx):
			_transition_to_scene(GAME_SCENE_PATH, 1.10)


func _on_slot_deleted(slot_idx: int) -> void:
	SfxPlayer.play(self, "click", 0.04)
	SaveManager.delete_slot(slot_idx)
	_refresh_continue_button()
	_rebuild_slot_list()
