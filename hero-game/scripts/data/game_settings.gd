extends RefCounted

const CFG_PATH: String = "user://hero_settings.cfg"

static var camera_zoom: float = 1.60
static var ui_scale: float = 1.00
static var scroll_wheel_zoom: bool = true
static var camera_look_ahead: bool = true
static var screen_shake_scale: float = 1.0
static var master_volume: float = 0.7
static var minimap_size: int = 1 # 0=Small, 1=Medium, 2=Large
static var show_hints: bool = false
static var hide_headgear: bool = false
static var fullscreen: bool = false
static var _loaded: bool = false

const ZOOM_MIN: float = 1.00
const ZOOM_MAX: float = 2.40
const ZOOM_STEP: float = 0.10

const UI_SCALE_MIN: float = 0.75
const UI_SCALE_MAX: float = 1.30
const UI_SCALE_STEP: float = 0.10

const REBINDABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_up", "label": "MOVE UP", "default": KEY_W},
	{"action": "move_down", "label": "MOVE DOWN", "default": KEY_S},
	{"action": "move_left", "label": "MOVE LEFT", "default": KEY_A},
	{"action": "move_right", "label": "MOVE RIGHT", "default": KEY_D},
	{"action": "dash", "label": "DODGE ROLL", "default": KEY_SPACE},
	{"action": "sprint", "label": "SPRINT", "default": KEY_SHIFT},
	{"action": "interact", "label": "INTERACT", "default": KEY_E},
	{"action": "use_flask", "label": "SUNLEAF TONIC", "default": KEY_R},
	{"action": "skill_1", "label": "SKILL 1", "default": KEY_1},
	{"action": "skill_2", "label": "SKILL 2", "default": KEY_2},
	{"action": "skill_3", "label": "ARMOR SKILL", "default": KEY_3},
	{"action": "command_toggle", "label": "SWAP WEAPON", "default": KEY_Q},
	{"action": "open_inventory", "label": "BAG / GEAR", "default": KEY_I},
	{"action": "open_skill_tree", "label": "SKILL TREE", "default": KEY_K},
	{"action": "toggle_menu", "label": "JOURNAL", "default": KEY_TAB},
	{"action": "open_map", "label": "WORLD MAP", "default": KEY_M},
]


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	load_settings()


static func adjust_zoom(delta_val: float) -> float:
	camera_zoom = snappedf(clampf(camera_zoom + delta_val, ZOOM_MIN, ZOOM_MAX), 0.05)
	save_settings()
	return camera_zoom


static func adjust_ui_scale(delta_val: float) -> float:
	ui_scale = snappedf(clampf(ui_scale + delta_val, UI_SCALE_MIN, UI_SCALE_MAX), 0.05)
	save_settings()
	return ui_scale


static func adjust_volume(delta_val: float) -> float:
	master_volume = snappedf(clampf(master_volume + delta_val, 0.0, 1.0), 0.1)
	save_settings()
	return master_volume


static func cycle_shake() -> String:
	if screen_shake_scale >= 0.9:
		screen_shake_scale = 0.0
	elif screen_shake_scale <= 0.1:
		screen_shake_scale = 0.5
	else:
		screen_shake_scale = 1.0
	save_settings()
	return get_shake_label()


static func get_shake_label() -> String:
	if screen_shake_scale <= 0.05:
		return "OFF"
	elif screen_shake_scale <= 0.6:
		return "LOW"
	return "FULL"


static func cycle_minimap_size() -> String:
	minimap_size = (minimap_size + 1) % 3
	save_settings()
	return get_minimap_label()


static func get_minimap_label() -> String:
	match minimap_size:
		0:
			return "SMALL"
		2:
			return "LARGE"
		_:
			return "NORMAL"


static func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	apply_fullscreen()
	save_settings()


static func apply_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


static func get_action_key_label(action_name: String) -> String:
	if not InputMap.has_action(action_name):
		return "-"
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			var ke := ev as InputEventKey
			var code: int = int(ke.physical_keycode) if ke.physical_keycode != KEY_NONE else int(ke.keycode)
			if code != 0:
				return OS.get_keycode_string(code as Key).to_upper()
	return "-"


static func rebind_action_key(action_name: String, keycode: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	# Preserve non-key events (e.g. mouse buttons) while replacing key bindings
	var kept: Array[InputEvent] = []
	for ev in InputMap.action_get_events(action_name):
		if not (ev is InputEventKey):
			kept.append(ev)
	InputMap.action_erase_events(action_name)
	for ev in kept:
		InputMap.action_add_event(action_name, ev)
	var new_ev := InputEventKey.new()
	new_ev.physical_keycode = keycode as Key
	new_ev.keycode = keycode as Key
	InputMap.action_add_event(action_name, new_ev)
	save_settings()


static func reset_defaults() -> void:
	camera_zoom = 1.60
	ui_scale = 1.00
	scroll_wheel_zoom = true
	camera_look_ahead = true
	screen_shake_scale = 1.0
	master_volume = 0.7
	minimap_size = 1
	show_hints = false
	hide_headgear = false
	fullscreen = false
	apply_fullscreen()
	for entry in REBINDABLE_ACTIONS:
		rebind_action_key(String(entry["action"]), int(entry["default"]))
	save_settings()


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "camera_zoom", camera_zoom)
	cfg.set_value("game", "ui_scale", ui_scale)
	cfg.set_value("game", "scroll_wheel_zoom", scroll_wheel_zoom)
	cfg.set_value("game", "camera_look_ahead", camera_look_ahead)
	cfg.set_value("game", "screen_shake_scale", screen_shake_scale)
	cfg.set_value("game", "master_volume", master_volume)
	cfg.set_value("game", "minimap_size", minimap_size)
	cfg.set_value("game", "show_hints", show_hints)
	cfg.set_value("game", "hide_headgear", hide_headgear)
	cfg.set_value("game", "fullscreen", fullscreen)
	for entry in REBINDABLE_ACTIONS:
		var act := String(entry["action"])
		if InputMap.has_action(act):
			for ev in InputMap.action_get_events(act):
				if ev is InputEventKey:
					var ke := ev as InputEventKey
					var code: int = int(ke.physical_keycode) if ke.physical_keycode != KEY_NONE else int(ke.keycode)
					if code != 0:
						cfg.set_value("keys", act, code)
						break
	cfg.save(CFG_PATH)


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return
	camera_zoom = float(cfg.get_value("game", "camera_zoom", camera_zoom))
	ui_scale = float(cfg.get_value("game", "ui_scale", ui_scale))
	scroll_wheel_zoom = bool(cfg.get_value("game", "scroll_wheel_zoom", scroll_wheel_zoom))
	camera_look_ahead = bool(cfg.get_value("game", "camera_look_ahead", camera_look_ahead))
	screen_shake_scale = float(cfg.get_value("game", "screen_shake_scale", screen_shake_scale))
	master_volume = float(cfg.get_value("game", "master_volume", master_volume))
	minimap_size = int(cfg.get_value("game", "minimap_size", minimap_size))
	show_hints = bool(cfg.get_value("game", "show_hints", show_hints))
	hide_headgear = bool(cfg.get_value("game", "hide_headgear", hide_headgear))
	fullscreen = bool(cfg.get_value("game", "fullscreen", fullscreen))
	apply_fullscreen()
	for entry in REBINDABLE_ACTIONS:
		var act := String(entry["action"])
		if cfg.has_section_key("keys", act):
			var code := int(cfg.get_value("keys", act, int(entry["default"])))
			if code > 0:
				rebind_action_key(act, code)
