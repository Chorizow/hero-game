extends CanvasLayer

const GameSettings = preload("res://scripts/data/game_settings.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

signal settings_changed

var is_title_screen: bool = false

var _active_tab: int = 0 # 0=DISPLAY, 1=KEYS
var _rebinding_action: String = ""
var _rebinding_slot: int = 0

var _panel: PanelContainer = null
var _tab_gen_btn: Button = null
var _tab_ctrl_btn: Button = null
var _general_box: VBoxContainer = null
var _controls_box: VBoxContainer = null
var _rebind_status: Label = null
var _rebind_buttons: Dictionary = {} # action -> [btn0, btn1]

var _zoom_label: Label = null
var _ui_scale_label: Label = null
var _vol_label: Label = null
var _scroll_btn: Button = null
var _look_btn: Button = null
var _shake_btn: Button = null
var _map_btn: Button = null
var _headgear_btn: Button = null
var _fullscreen_btn: Button = null
var _exit_run_btn: Button = null
var _quit_keep_run_btn: Button = null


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
				_rebind_status.text = "CANCELLED"
				_refresh_controls()
			elif code == KEY_BACKSPACE:
				GameSettings.clear_action_slot(_rebinding_action, _rebinding_slot)
				_rebind_status.text = "CLEARED"
				_rebinding_action = ""
				SfxPlayer.play(self, "click", 0.04)
				_refresh_controls()
				settings_changed.emit()
			elif code > 0:
				GameSettings.rebind_action_slot(_rebinding_action, _rebinding_slot, "key", code)
				_rebind_status.text = "BOUND [%s]" % GameSettings.format_bind("key", code)
				_rebinding_action = ""
				SfxPlayer.play(self, "quest", 0.04)
				_refresh_controls()
				settings_changed.emit()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var me := event as InputEventMouseButton
		if me.pressed:
			var mcode: int = int(me.button_index)
			if mcode in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
				GameSettings.rebind_action_slot(_rebinding_action, _rebinding_slot, "mb", mcode)
				_rebind_status.text = "BOUND [%s]" % GameSettings.format_bind("mb", mcode)
				_rebinding_action = ""
				SfxPlayer.play(self, "quest", 0.04)
				_refresh_controls()
				settings_changed.emit()
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.02, 0.04, 0.68)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -188.0
	_panel.offset_top = -118.0
	_panel.offset_right = 188.0
	_panel.offset_bottom = 118.0
	UiTheme.apply_to_control(_panel)
	_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(_panel)

	var inner_page := PanelContainer.new()
	inner_page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	_panel.add_child(inner_page)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	inner_page.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 6)
	title.add_theme_color_override("font_color", Color(0.32, 0.13, 0.05, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_x := Button.new()
	close_x.text = "ESC"
	close_x.pressed.connect(close_menu)
	header.add_child(close_x)

	# Tab Row
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tab_row)
	_tab_gen_btn = Button.new()
	_tab_gen_btn.text = "DISPLAY"
	_tab_gen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_gen_btn.pressed.connect(func() -> void: _switch_tab(0))
	tab_row.add_child(_tab_gen_btn)

	_tab_ctrl_btn = Button.new()
	_tab_ctrl_btn.text = "KEYBINDS (x2)"
	_tab_ctrl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_ctrl_btn.pressed.connect(func() -> void: _switch_tab(1))
	tab_row.add_child(_tab_ctrl_btn)

	# Scroll Body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var scroll_pad := MarginContainer.new()
	scroll_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_pad.add_theme_constant_override("margin_left", 2)
	scroll_pad.add_theme_constant_override("margin_right", 8)
	scroll_pad.add_theme_constant_override("margin_top", 2)
	scroll_pad.add_theme_constant_override("margin_bottom", 2)
	scroll.add_child(scroll_pad)

	var body_holder := VBoxContainer.new()
	body_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_pad.add_child(body_holder)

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
		_exit_run_btn = Button.new()
		_exit_run_btn.text = "FORFEIT"
		_exit_run_btn.add_theme_color_override("font_color", Color(1.0, 0.52, 0.44, 1.0))
		_exit_run_btn.pressed.connect(_on_exit_run_pressed)
		_exit_run_btn.visible = false
		foot.add_child(_exit_run_btn)

		var title_btn := Button.new()
		title_btn.text = "TITLE"
		title_btn.pressed.connect(_on_save_and_title_pressed)
		foot.add_child(title_btn)

		_quit_keep_run_btn = Button.new()
		_quit_keep_run_btn.text = "SAVE & QUIT"
		_quit_keep_run_btn.add_theme_color_override("font_color", Color(0.62, 0.96, 0.78, 1.0))
		_quit_keep_run_btn.pressed.connect(_on_save_and_quit_pressed)
		foot.add_child(_quit_keep_run_btn)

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
	_zoom_label = _add_stepper_row(_general_box, "ZOOM",
		_step_zoom.bind(-GameSettings.ZOOM_STEP),
		_step_zoom.bind(GameSettings.ZOOM_STEP))

	_ui_scale_label = _add_stepper_row(_general_box, "UI SCALE",
		_step_ui_scale.bind(-GameSettings.UI_SCALE_STEP),
		_step_ui_scale.bind(GameSettings.UI_SCALE_STEP))

	_vol_label = _add_stepper_row(_general_box, "SFX VOL",
		_step_volume.bind(-0.1),
		_step_volume.bind(0.1))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_general_box.add_child(grid)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fullscreen_btn.pressed.connect(func() -> void:
		GameSettings.toggle_fullscreen()
		_on_setting_changed()
	)
	grid.add_child(_fullscreen_btn)

	_headgear_btn = Button.new()
	_headgear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_headgear_btn.pressed.connect(func() -> void:
		GameSettings.hide_headgear = not GameSettings.hide_headgear
		GameSettings.save_settings()
		_on_setting_changed()
	)
	grid.add_child(_headgear_btn)

	_shake_btn = Button.new()
	_shake_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shake_btn.pressed.connect(func() -> void:
		GameSettings.cycle_shake()
		_on_setting_changed()
	)
	grid.add_child(_shake_btn)

	_map_btn = Button.new()
	_map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_btn.pressed.connect(func() -> void:
		GameSettings.cycle_minimap_size()
		_on_setting_changed()
	)
	grid.add_child(_map_btn)

	_scroll_btn = Button.new()
	_scroll_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_btn.pressed.connect(func() -> void:
		GameSettings.scroll_wheel_zoom = not GameSettings.scroll_wheel_zoom
		GameSettings.save_settings()
		_on_setting_changed()
	)
	grid.add_child(_scroll_btn)

	_look_btn = Button.new()
	_look_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_look_btn.pressed.connect(func() -> void:
		GameSettings.camera_look_ahead = not GameSettings.camera_look_ahead
		GameSettings.save_settings()
		_on_setting_changed()
	)
	grid.add_child(_look_btn)


func _build_controls_tab() -> void:
	_rebind_status = Label.new()
	_rebind_status.text = "CLICK SLOT • KEY/MB • BKSP CLEAR"
	_rebind_status.add_theme_color_override("font_color", Color(0.42, 0.22, 0.06, 1.0))
	_controls_box.add_child(_rebind_status)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	_controls_box.add_child(hdr)
	var h0 := Label.new()
	h0.text = "ACTION"
	h0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h0.add_theme_color_override("font_color", Color(0.36, 0.22, 0.12, 1.0))
	hdr.add_child(h0)
	var h1 := Label.new()
	h1.text = "BIND 1"
	h1.custom_minimum_size = Vector2(60, 0)
	h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h1.add_theme_color_override("font_color", Color(0.36, 0.22, 0.12, 1.0))
	hdr.add_child(h1)
	var h2 := Label.new()
	h2.text = "BIND 2"
	h2.custom_minimum_size = Vector2(60, 0)
	h2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h2.add_theme_color_override("font_color", Color(0.36, 0.22, 0.12, 1.0))
	hdr.add_child(h2)

	_rebind_buttons.clear()
	for entry in GameSettings.REBINDABLE_ACTIONS:
		var act := String(entry["action"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_controls_box.add_child(row)

		var lbl := Label.new()
		lbl.text = String(entry["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.06, 1.0))
		row.add_child(lbl)

		var b0 := Button.new()
		b0.custom_minimum_size = Vector2(60, 0)
		b0.pressed.connect(_start_rebind.bind(act, 0))
		row.add_child(b0)

		var b1 := Button.new()
		b1.custom_minimum_size = Vector2(60, 0)
		b1.pressed.connect(_start_rebind.bind(act, 1))
		row.add_child(b1)

		_rebind_buttons[act] = [b0, b1]


func _start_rebind(action_name: String, slot: int) -> void:
	_rebinding_action = action_name
	_rebinding_slot = slot
	_rebind_status.text = "PRESS KEY / MOUSE FOR %s #%d (ESC)" % [action_name.to_upper(), slot + 1]
	SfxPlayer.play(self, "click", 0.03)
	_refresh_controls()


func _add_stepper_row(parent: VBoxContainer, title_txt: String, on_minus: Callable, on_plus: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_color_override("font_color", Color(0.20, 0.12, 0.07, 1.0))
	row.add_child(lbl)
	var minus_b := Button.new()
	minus_b.text = "-"
	minus_b.custom_minimum_size = Vector2(22, 0)
	minus_b.pressed.connect(on_minus)
	row.add_child(minus_b)
	var val_pill := PanelContainer.new()
	val_pill.custom_minimum_size = Vector2(46, 0)
	val_pill.add_theme_stylebox_override("panel", UiTheme.get_stat_pill_style())
	row.add_child(val_pill)
	var val_lbl := Label.new()
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.add_theme_color_override("font_color", Color(0.34, 0.15, 0.05, 1.0))
	val_pill.add_child(val_lbl)
	var plus_b := Button.new()
	plus_b.text = "+"
	plus_b.custom_minimum_size = Vector2(22, 0)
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
	var world = get_parent()
	if world != null and world.has_method("auto_save"):
		world.auto_save("MANUAL")
	else:
		SaveManager.save_world_state(world)
	SfxPlayer.play(self, "quest", 0.03)


func _on_exit_run_pressed() -> void:
	var world := get_parent()
	if world != null and world.get_parent() != null and world.name == "Hud":
		world = world.get_parent()
	if world == null:
		return
	var drm = world.get_node_or_null("DungeonRunManager")
	var players := get_tree().get_nodes_in_group("player")
	var hero: Node = players[0] if not players.is_empty() else null
	close_menu()
	if drm != null and bool(drm.is_in_run) and drm.has_method("return_to_haven"):
		drm.return_to_haven(hero, "FORFEITED RUN — GEAR LOST", false)


func _on_save_and_title_pressed() -> void:
	var world := get_parent()
	if world != null and world.get_parent() != null and world.name == "Hud":
		world = world.get_parent()
	SaveManager.save_world_state(world)
	SfxPlayer.play(self, "click", 0.03)
	visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")


func _on_save_and_quit_pressed() -> void:
	var world := get_parent()
	if world != null and world.get_parent() != null and world.name == "Hud":
		world = world.get_parent()
	SaveManager.save_world_state(world)
	SfxPlayer.play(self, "click", 0.03)
	get_tree().quit()


func open_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	_rebinding_action = ""
	visible = true
	if not is_title_screen:
		get_tree().paused = true
		if _exit_run_btn != null:
			var world := get_parent()
			if world != null and world.get_parent() != null and world.name == "Hud":
				world = world.get_parent()
			var drm = world.get_node_or_null("DungeonRunManager") if world != null else null
			_exit_run_btn.visible = (drm != null and bool(drm.is_in_run))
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
	_headgear_btn.text = "HELM: %s" % ("HIDE" if GameSettings.hide_headgear else "SHOW")
	_fullscreen_btn.text = "WIN: %s" % ("FULL" if GameSettings.fullscreen else "WIN")
	_scroll_btn.text = "WHEEL: %s" % ("ON" if GameSettings.scroll_wheel_zoom else "OFF")
	_look_btn.text = "LOOK: %s" % ("ON" if GameSettings.camera_look_ahead else "OFF")
	_shake_btn.text = "SHAKE: %s" % GameSettings.get_shake_label()
	_map_btn.text = "MAP: %s" % GameSettings.get_minimap_label()


func _refresh_controls() -> void:
	for act in _rebind_buttons.keys():
		var pair: Array = _rebind_buttons[act]
		for s in range(2):
			var btn: Button = pair[s]
			if _rebinding_action == act and _rebinding_slot == s:
				btn.text = "[...]"
			else:
				btn.text = "[%s]" % GameSettings.get_action_bind_label(act, s)
