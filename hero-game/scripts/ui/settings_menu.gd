extends CanvasLayer

const GameSettings = preload("res://scripts/data/game_settings.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

signal settings_changed

var is_title_screen: bool = false

var _active_tab: int = 0 # 0=GENERAL, 1=CONTROLS
var _rebinding_action: String = ""

var _panel: PanelContainer = null
var _tab_gen_btn: Button = null
var _tab_ctrl_btn: Button = null
var _general_box: VBoxContainer = null
var _controls_box: VBoxContainer = null
var _rebind_status: Label = null
var _rebind_buttons: Dictionary = {}

var _zoom_label: Label = null
var _ui_scale_label: Label = null
var _vol_label: Label = null
var _scroll_btn: Button = null
var _look_btn: Button = null
var _shake_btn: Button = null
var _map_btn: Button = null
var _hints_btn: Button = null
var _headgear_btn: Button = null
var _fullscreen_btn: Button = null


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.ensure_loaded()
	_build_ui()
	visible = false


func is_rebinding() -> bool:
	return _rebinding_action != ""


func _input(event: InputEvent) -> void:
	if not visible or _rebinding_action == "":
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			var code: int = int(ke.physical_keycode) if ke.physical_keycode != KEY_NONE else int(ke.keycode)
			if code == KEY_ESCAPE:
				_rebinding_action = ""
				_rebind_status.text = "Rebind cancelled."
				_refresh_controls()
			elif code > 0:
				GameSettings.rebind_action_key(_rebinding_action, code)
				_rebind_status.text = "Bound %s to [%s]." % [_rebinding_action.to_upper(), OS.get_keycode_string(code as Key).to_upper()]
				_rebinding_action = ""
				SfxPlayer.play(self, "quest", 0.04)
				_refresh_controls()
				settings_changed.emit()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.02, 0.04, 0.65)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -168.0
	_panel.offset_top = -132.0
	_panel.offset_right = 168.0
	_panel.offset_bottom = 132.0
	UiTheme.apply_to_control(_panel)
	_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(_panel)

	var inner_page := PanelContainer.new()
	inner_page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	_panel.add_child(inner_page)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	inner_page.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "PAUSE & SETTINGS"
	title.add_theme_font_size_override("font_size", 6)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_x := Button.new()
	close_x.text = "RESUME [ESC]"
	close_x.pressed.connect(close_menu)
	header.add_child(close_x)

	# Tab Row
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	vbox.add_child(tab_row)
	_tab_gen_btn = Button.new()
	_tab_gen_btn.text = "GAMEPLAY & DISPLAY"
	_tab_gen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_gen_btn.pressed.connect(func() -> void: _switch_tab(0))
	tab_row.add_child(_tab_gen_btn)

	_tab_ctrl_btn = Button.new()
	_tab_ctrl_btn.text = "HOTKEYS / REBIND"
	_tab_ctrl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_ctrl_btn.pressed.connect(func() -> void: _switch_tab(1))
	tab_row.add_child(_tab_ctrl_btn)

	# Scroll Body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var body_holder := VBoxContainer.new()
	body_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body_holder)

	_general_box = VBoxContainer.new()
	_general_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_general_box.add_theme_constant_override("separation", 4)
	body_holder.add_child(_general_box)
	_build_general_tab()

	_controls_box = VBoxContainer.new()
	_controls_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_box.add_theme_constant_override("separation", 3)
	_controls_box.visible = false
	body_holder.add_child(_controls_box)
	_build_controls_tab()

	# Footer
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	vbox.add_child(foot)

	var reset_btn := Button.new()
	reset_btn.text = "RESET"
	reset_btn.pressed.connect(func() -> void:
		GameSettings.reset_defaults()
		SfxPlayer.play(self, "click", 0.03)
		_refresh()
		_refresh_controls()
		settings_changed.emit()
	)
	foot.add_child(reset_btn)

	if not is_title_screen:
		var save_btn := Button.new()
		save_btn.text = "SAVE"
		save_btn.pressed.connect(_on_manual_save_pressed)
		foot.add_child(save_btn)

		var title_btn := Button.new()
		title_btn.text = "SAVE & TITLE"
		title_btn.pressed.connect(_on_save_and_title_pressed)
		foot.add_child(title_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)

	var resume_btn := Button.new()
	resume_btn.text = "CLOSE" if is_title_screen else "RESUME"
	resume_btn.pressed.connect(close_menu)
	foot.add_child(resume_btn)


func _step_zoom(delta_val: float) -> void:
	GameSettings.adjust_zoom(delta_val)
	_on_setting_changed()


func _step_ui_scale(delta_val: float) -> void:
	GameSettings.adjust_ui_scale(delta_val)
	_on_setting_changed()


func _step_volume(delta_val: float) -> void:
	GameSettings.adjust_volume(delta_val)
	_on_setting_changed()


func _build_general_tab() -> void:
	_zoom_label = _add_stepper_row(_general_box, "CAMERA ZOOM",
		_step_zoom.bind(-GameSettings.ZOOM_STEP),
		_step_zoom.bind(GameSettings.ZOOM_STEP))

	_ui_scale_label = _add_stepper_row(_general_box, "HUD UI SCALE",
		_step_ui_scale.bind(-GameSettings.UI_SCALE_STEP),
		_step_ui_scale.bind(GameSettings.UI_SCALE_STEP))

	_vol_label = _add_stepper_row(_general_box, "MASTER SFX VOLUME",
		_step_volume.bind(-0.1),
		_step_volume.bind(0.1))

	_headgear_btn = Button.new()
	_headgear_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_headgear_btn.pressed.connect(func() -> void:
		GameSettings.hide_headgear = not GameSettings.hide_headgear
		GameSettings.save_settings()
		_on_setting_changed()
	)
	_general_box.add_child(_headgear_btn)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_fullscreen_btn.pressed.connect(func() -> void:
		GameSettings.toggle_fullscreen()
		_on_setting_changed()
	)
	_general_box.add_child(_fullscreen_btn)

	_scroll_btn = Button.new()
	_scroll_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_scroll_btn.pressed.connect(func() -> void:
		GameSettings.scroll_wheel_zoom = not GameSettings.scroll_wheel_zoom
		GameSettings.save_settings()
		_on_setting_changed()
	)
	_general_box.add_child(_scroll_btn)

	_look_btn = Button.new()
	_look_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_look_btn.pressed.connect(func() -> void:
		GameSettings.camera_look_ahead = not GameSettings.camera_look_ahead
		GameSettings.save_settings()
		_on_setting_changed()
	)
	_general_box.add_child(_look_btn)

	_shake_btn = Button.new()
	_shake_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_shake_btn.pressed.connect(func() -> void:
		GameSettings.cycle_shake()
		_on_setting_changed()
	)
	_general_box.add_child(_shake_btn)

	_map_btn = Button.new()
	_map_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_map_btn.pressed.connect(func() -> void:
		GameSettings.cycle_minimap_size()
		_on_setting_changed()
	)
	_general_box.add_child(_map_btn)

	_hints_btn = Button.new()
	_hints_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hints_btn.pressed.connect(func() -> void:
		GameSettings.show_hints = not GameSettings.show_hints
		GameSettings.save_settings()
		_on_setting_changed()
	)
	_general_box.add_child(_hints_btn)


func _build_controls_tab() -> void:
	_rebind_status = Label.new()
	_rebind_status.text = "Click any action to rebind its key (ESC cancels)."
	_rebind_status.add_theme_color_override("font_color", Color(0.95, 0.88, 0.56, 1.0))
	_controls_box.add_child(_rebind_status)

	_rebind_buttons.clear()
	for entry in GameSettings.REBINDABLE_ACTIONS:
		var act := String(entry["action"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_controls_box.add_child(row)

		var lbl := Label.new()
		lbl.text = String(entry["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(72, 0)
		btn.pressed.connect(_start_rebind.bind(act))
		row.add_child(btn)
		_rebind_buttons[act] = btn


func _start_rebind(action_name: String) -> void:
	_rebinding_action = action_name
	_rebind_status.text = "PRESS A NEW KEY FOR %s... (ESC TO CANCEL)" % action_name.to_upper()
	SfxPlayer.play(self, "click", 0.03)
	_refresh_controls()


func _add_stepper_row(parent: VBoxContainer, title_txt: String, on_minus: Callable, on_plus: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	var minus_b := Button.new()
	minus_b.text = "-"
	minus_b.custom_minimum_size = Vector2(20, 0)
	minus_b.pressed.connect(on_minus)
	row.add_child(minus_b)
	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(38, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val_lbl)
	var plus_b := Button.new()
	plus_b.text = "+"
	plus_b.custom_minimum_size = Vector2(20, 0)
	plus_b.pressed.connect(on_plus)
	row.add_child(plus_b)
	return val_lbl


func _on_setting_changed() -> void:
	SfxPlayer.play(self, "click", 0.02)
	_refresh()
	settings_changed.emit()


func _switch_tab(idx: int) -> void:
	_active_tab = idx
	_rebinding_action = ""
	_general_box.visible = (idx == 0)
	_controls_box.visible = (idx == 1)
	SfxPlayer.play(self, "click", 0.02)
	_refresh()
	_refresh_controls()


func _on_manual_save_pressed() -> void:
	var world := get_parent()
	if world != null and world.has_method("auto_save"):
		world.auto_save("MANUAL")
	else:
		SaveManager.save_world_state(world)
	SfxPlayer.play(self, "quest", 0.03)


func _on_save_and_title_pressed() -> void:
	var world := get_parent()
	SaveManager.save_world_state(world)
	SfxPlayer.play(self, "click", 0.03)
	visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")


func open_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	_rebinding_action = ""
	visible = true
	if not is_title_screen:
		get_tree().paused = true
	_refresh()
	_refresh_controls()


func close_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	_rebinding_action = ""
	visible = false
	if not is_title_screen:
		get_tree().paused = false


func _refresh() -> void:
	_tab_gen_btn.add_theme_stylebox_override("normal", UiTheme.get_active_tab_style() if _active_tab == 0 else UiTheme.get_rpg_theme().get_stylebox("normal", "Button"))
	_tab_ctrl_btn.add_theme_stylebox_override("normal", UiTheme.get_active_tab_style() if _active_tab == 1 else UiTheme.get_rpg_theme().get_stylebox("normal", "Button"))
	_zoom_label.text = "%.2fx" % GameSettings.camera_zoom
	_ui_scale_label.text = "%d%%" % int(roundf(GameSettings.ui_scale * 100.0))
	_vol_label.text = "%d%%" % int(roundf(GameSettings.master_volume * 100.0))
	_headgear_btn.text = "HIDE HEADGEAR: %s" % ("ON" if GameSettings.hide_headgear else "OFF")
	_fullscreen_btn.text = "DISPLAY MODE: %s" % ("FULLSCREEN" if GameSettings.fullscreen else "WINDOWED")
	_scroll_btn.text = "SCROLL WHEEL ZOOM: %s" % ("ON" if GameSettings.scroll_wheel_zoom else "OFF")
	_look_btn.text = "CAMERA LOOK-AHEAD: %s" % ("ON" if GameSettings.camera_look_ahead else "OFF")
	_shake_btn.text = "SCREEN SHAKE: %s" % GameSettings.get_shake_label()
	_map_btn.text = "MINIMAP SIZE: %s" % GameSettings.get_minimap_label()
	_hints_btn.text = "HUD HINTS: %s" % ("ON" if GameSettings.show_hints else "OFF")


func _refresh_controls() -> void:
	for act in _rebind_buttons.keys():
		var btn: Button = _rebind_buttons[act]
		if _rebinding_action == act:
			btn.text = "[PRESS KEY]"
		else:
			btn.text = "[%s]" % GameSettings.get_action_key_label(act)
