extends CanvasLayer

const GameSettings = preload("res://scripts/data/game_settings.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

signal settings_changed

var _panel: PanelContainer = null
var _zoom_label: Label = null
var _ui_scale_label: Label = null
var _scroll_btn: Button = null
var _look_btn: Button = null
var _shake_btn: Button = null
var _vol_label: Label = null
var _map_btn: Button = null
var _hints_btn: Button = null


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.03, 0.05, 0.55)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -124.0
	_panel.offset_top = -98.0
	_panel.offset_right = 124.0
	_panel.offset_bottom = 98.0
	UiTheme.apply_to_control(_panel)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_panel.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	vbox.add_child(header)

	var title_btn := Button.new()
	title_btn.text = "SETTINGS"
	title_btn.flat = true
	title_btn.disabled = true
	title_btn.add_theme_color_override("font_disabled_color", Color(1.0, 0.9, 0.48, 1.0))
	UiTheme.apply_button_icon(title_btn, "res://assets/textures/icons/icon_settings.png")
	header.add_child(title_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var close_x := Button.new()
	close_x.text = "X"
	close_x.pressed.connect(close_menu)
	header.add_child(close_x)

	# Row 1: Camera Zoom
	var zoom_row := HBoxContainer.new()
	zoom_row.add_theme_constant_override("separation", 4)
	vbox.add_child(zoom_row)
	var zl := Label.new()
	zl.text = "CAMERA ZOOM"
	zl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom_row.add_child(zl)
	var z_minus := Button.new()
	z_minus.text = "-"
	z_minus.pressed.connect(func() -> void:
		GameSettings.adjust_zoom(-GameSettings.ZOOM_STEP)
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	zoom_row.add_child(z_minus)
	_zoom_label = Label.new()
	_zoom_label.custom_minimum_size = Vector2(36, 0)
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_row.add_child(_zoom_label)
	var z_plus := Button.new()
	z_plus.text = "+"
	z_plus.pressed.connect(func() -> void:
		GameSettings.adjust_zoom(GameSettings.ZOOM_STEP)
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	zoom_row.add_child(z_plus)

	# Row 2: UI Scale
	var ui_row := HBoxContainer.new()
	ui_row.add_theme_constant_override("separation", 4)
	vbox.add_child(ui_row)
	var ul := Label.new()
	ul.text = "HUD UI SCALE"
	ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui_row.add_child(ul)
	var u_minus := Button.new()
	u_minus.text = "-"
	u_minus.pressed.connect(func() -> void:
		GameSettings.adjust_ui_scale(-GameSettings.UI_SCALE_STEP)
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	ui_row.add_child(u_minus)
	_ui_scale_label = Label.new()
	_ui_scale_label.custom_minimum_size = Vector2(36, 0)
	_ui_scale_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_row.add_child(_ui_scale_label)
	var u_plus := Button.new()
	u_plus.text = "+"
	u_plus.pressed.connect(func() -> void:
		GameSettings.adjust_ui_scale(GameSettings.UI_SCALE_STEP)
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	ui_row.add_child(u_plus)

	# Row 3: Master Volume
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 4)
	vbox.add_child(vol_row)
	var vl := Label.new()
	vl.text = "SFX VOLUME"
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_row.add_child(vl)
	var v_minus := Button.new()
	v_minus.text = "-"
	v_minus.pressed.connect(func() -> void:
		GameSettings.adjust_volume(-0.1)
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	vol_row.add_child(v_minus)
	_vol_label = Label.new()
	_vol_label.custom_minimum_size = Vector2(36, 0)
	_vol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vol_row.add_child(_vol_label)
	var v_plus := Button.new()
	v_plus.text = "+"
	v_plus.pressed.connect(func() -> void:
		GameSettings.adjust_volume(0.1)
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	vol_row.add_child(v_plus)

	# Toggles
	_scroll_btn = Button.new()
	_scroll_btn.pressed.connect(func() -> void:
		GameSettings.scroll_wheel_zoom = not GameSettings.scroll_wheel_zoom
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	vbox.add_child(_scroll_btn)

	_look_btn = Button.new()
	_look_btn.pressed.connect(func() -> void:
		GameSettings.camera_look_ahead = not GameSettings.camera_look_ahead
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	vbox.add_child(_look_btn)

	_shake_btn = Button.new()
	_shake_btn.pressed.connect(func() -> void:
		GameSettings.cycle_shake()
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	vbox.add_child(_shake_btn)

	_map_btn = Button.new()
	_map_btn.pressed.connect(func() -> void:
		GameSettings.cycle_minimap_size()
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	vbox.add_child(_map_btn)

	_hints_btn = Button.new()
	_hints_btn.pressed.connect(func() -> void:
		GameSettings.show_hints = not GameSettings.show_hints
		SfxPlayer.play(self, "click", 0.02)
		_refresh()
		settings_changed.emit()
	)
	vbox.add_child(_hints_btn)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME [ESC]"
	resume_btn.pressed.connect(close_menu)
	vbox.add_child(resume_btn)


func open_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	visible = true
	get_tree().paused = true
	_refresh()


func close_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	visible = false
	get_tree().paused = false


func _refresh() -> void:
	_zoom_label.text = "%.2fx" % GameSettings.camera_zoom
	_ui_scale_label.text = "%d%%" % int(roundf(GameSettings.ui_scale * 100.0))
	_vol_label.text = "%d%%" % int(roundf(GameSettings.master_volume * 100.0))
	_scroll_btn.text = "SCROLL ZOOM: %s" % ("ON" if GameSettings.scroll_wheel_zoom else "OFF")
	_look_btn.text = "LOOK-AHEAD: %s" % ("ON" if GameSettings.camera_look_ahead else "OFF")
	_shake_btn.text = "SCREEN SHAKE: %s" % GameSettings.get_shake_label()
	_map_btn.text = "MINIMAP SIZE: %s" % GameSettings.get_minimap_label()
	_hints_btn.text = "HUD HINTS: %s" % ("ON" if GameSettings.show_hints else "OFF")
