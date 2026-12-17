extends RefCounted

const CFG_PATH: String = "user://hero_settings.cfg"

static var camera_zoom: float = 1.65
static var ui_scale: float = 1.00
static var scroll_wheel_zoom: bool = true
static var camera_look_ahead: bool = true
static var screen_shake_scale: float = 1.0
static var master_volume: float = 0.7
static var minimap_size: int = 1 # 0=Small, 1=Medium, 2=Large
static var show_hints: bool = false
static var hide_headgear: bool = false
static var fullscreen: bool = true
static var _loaded: bool = false

const ZOOM_MIN: float = 1.40
const ZOOM_MAX: float = 2.40
const ZOOM_STEP: float = 0.10

const UI_SCALE_MIN: float = 0.75
const UI_SCALE_MAX: float = 1.30
const UI_SCALE_STEP: float = 0.10

# Each action supports 2 customizable bindings (Primary + Secondary) for Keyboard OR Mouse buttons.
# Skill 1 & Skill 2 default to [1, MB4] and [2, MB5].
const REBINDABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_up", "label": "UP", "p_type": "key", "p_code": KEY_W, "s_type": "key", "s_code": KEY_UP},
	{"action": "move_down", "label": "DOWN", "p_type": "key", "p_code": KEY_S, "s_type": "key", "s_code": KEY_DOWN},
	{"action": "move_left", "label": "LEFT", "p_type": "key", "p_code": KEY_A, "s_type": "key", "s_code": KEY_LEFT},
	{"action": "move_right", "label": "RIGHT", "p_type": "key", "p_code": KEY_D, "s_type": "key", "s_code": KEY_RIGHT},
	{"action": "attack", "label": "ATTACK", "p_type": "mb", "p_code": MOUSE_BUTTON_LEFT, "s_type": "", "s_code": 0},
	{"action": "guard", "label": "PARRY", "p_type": "mb", "p_code": MOUSE_BUTTON_RIGHT, "s_type": "key", "s_code": KEY_F},
	{"action": "dash", "label": "DODGE", "p_type": "key", "p_code": KEY_SPACE, "s_type": "", "s_code": 0},
	{"action": "sprint", "label": "SPRINT", "p_type": "key", "p_code": KEY_SHIFT, "s_type": "", "s_code": 0},
	{"action": "interact", "label": "INTERACT", "p_type": "key", "p_code": KEY_E, "s_type": "", "s_code": 0},
	{"action": "use_flask", "label": "TONIC", "p_type": "key", "p_code": KEY_R, "s_type": "", "s_code": 0},
	{"action": "skill_1", "label": "SKILL 1", "p_type": "key", "p_code": KEY_1, "s_type": "mb", "s_code": MOUSE_BUTTON_XBUTTON1},
	{"action": "skill_2", "label": "SKILL 2", "p_type": "key", "p_code": KEY_2, "s_type": "mb", "s_code": MOUSE_BUTTON_XBUTTON2},
	{"action": "skill_3", "label": "ARMOR SKL", "p_type": "key", "p_code": KEY_3, "s_type": "", "s_code": 0},
	{"action": "open_inventory", "label": "GEAR", "p_type": "key", "p_code": KEY_I, "s_type": "key", "s_code": KEY_TAB},
	{"action": "open_skill_tree", "label": "SKILLS", "p_type": "key", "p_code": KEY_K, "s_type": "", "s_code": 0},
	{"action": "open_map", "label": "MAP", "p_type": "key", "p_code": KEY_M, "s_type": "", "s_code": 0},
]

# Runtime map: action_name -> Array of 2 dicts: [{"type": "key"|"mb"|"", "code": int}, ...]
static var _action_binds: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_init_default_binds()
	load_settings()
	apply_fullscreen()
	_apply_all_binds_to_input_map()


static func _init_default_binds() -> void:
	_action_binds.clear()
	for entry in REBINDABLE_ACTIONS:
		var act := String(entry["action"])
		_action_binds[act] = [
			{"type": String(entry["p_type"]), "code": int(entry["p_code"])},
			{"type": String(entry["s_type"]), "code": int(entry["s_code"])},
		]


static func _make_input_event(btype: String, code: int) -> InputEvent:
	if btype == "key" and code > 0:
		var ke := InputEventKey.new()
		ke.physical_keycode = code as Key
		ke.keycode = code as Key
		return ke
	elif btype == "mb" and code > 0:
		var me := InputEventMouseButton.new()
		me.button_index = code as MouseButton
		return me
	return null


static func _apply_action_to_input_map(action_name: String) -> void:
	if not _action_binds.has(action_name):
		return
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	InputMap.action_erase_events(action_name)
	var slots: Array = _action_binds[action_name]
	for slot_v in slots:
		if typeof(slot_v) == TYPE_DICTIONARY:
			var sd: Dictionary = slot_v as Dictionary
			var ev := _make_input_event(String(sd.get("type", "")), int(sd.get("code", 0)))
			if ev != null:
				InputMap.action_add_event(action_name, ev)


static func _apply_all_binds_to_input_map() -> void:
	for act in _action_binds.keys():
		_apply_action_to_input_map(String(act))


static func format_bind(btype: String, code: int) -> String:
	if btype == "key" and code > 0:
		var s := OS.get_keycode_string(code as Key).to_upper()
		if s == "SPACE":
			return "SPC"
		if s == "SHIFT":
			return "SHFT"
		return s
	elif btype == "mb" and code > 0:
		match code:
			MOUSE_BUTTON_LEFT:
				return "LMB"
			MOUSE_BUTTON_RIGHT:
				return "RMB"
			MOUSE_BUTTON_MIDDLE:
				return "MMB"
			MOUSE_BUTTON_XBUTTON1:
				return "MB4"
			MOUSE_BUTTON_XBUTTON2:
				return "MB5"
			_:
				return "MB%d" % code
	return "---"


static func get_action_bind_label(action_name: String, slot: int = 0) -> String:
	ensure_loaded()
	if not _action_binds.has(action_name):
		return "---"
	var slots: Array = _action_binds[action_name]
	if slot < 0 or slot >= slots.size():
		return "---"
	var sd: Dictionary = slots[slot] as Dictionary
	return format_bind(String(sd.get("type", "")), int(sd.get("code", 0)))


static func get_action_key_label(action_name: String) -> String:
	return get_action_bind_label(action_name, 0)


static func rebind_action_slot(action_name: String, slot: int, btype: String, code: int) -> void:
	ensure_loaded()
	if not _action_binds.has(action_name):
		_action_binds[action_name] = [{"type": "", "code": 0}, {"type": "", "code": 0}]
	var slots: Array = _action_binds[action_name]
	if slot < 0 or slot >= slots.size():
		return
	slots[slot] = {"type": btype, "code": code}
	_action_binds[action_name] = slots
	_apply_action_to_input_map(action_name)
	save_settings()


static func clear_action_slot(action_name: String, slot: int) -> void:
	rebind_action_slot(action_name, slot, "", 0)


static func rebind_action_key(action_name: String, keycode: int) -> void:
	rebind_action_slot(action_name, 0, "key", keycode)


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
			return "S"
		2:
			return "L"
		_:
			return "M"


static func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	apply_fullscreen()
	save_settings()


static func apply_fullscreen() -> void:
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)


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
	fullscreen = true
	apply_fullscreen()
	_init_default_binds()
	_apply_all_binds_to_input_map()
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
	cfg.set_value("game", "fullscreen_v2", fullscreen)
	cfg.set_value("game", "fullscreen", fullscreen)
	for entry in REBINDABLE_ACTIONS:
		var act := String(entry["action"])
		if _action_binds.has(act):
			var slots: Array = _action_binds[act]
			for s in range(mini(2, slots.size())):
				var sd: Dictionary = slots[s] as Dictionary
				cfg.set_value("binds_v2", "%s_%d_type" % [act, s], String(sd.get("type", "")))
				cfg.set_value("binds_v2", "%s_%d_code" % [act, s], int(sd.get("code", 0)))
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
	if cfg.has_section_key("game", "fullscreen_v2"):
		fullscreen = bool(cfg.get_value("game", "fullscreen_v2", true))
	else:
		fullscreen = true
	apply_fullscreen()
	for entry in REBINDABLE_ACTIONS:
		var act := String(entry["action"])
		var slots: Array = _action_binds.get(act, [{"type": "", "code": 0}, {"type": "", "code": 0}])
		for s in range(2):
			var tk := "%s_%d_type" % [act, s]
			var ck := "%s_%d_code" % [act, s]
			if cfg.has_section_key("binds_v2", tk):
				slots[s] = {
					"type": String(cfg.get_value("binds_v2", tk, "")),
					"code": int(cfg.get_value("binds_v2", ck, 0)),
				}
		_action_binds[act] = slots
