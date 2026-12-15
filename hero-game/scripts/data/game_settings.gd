extends RefCounted

static var camera_zoom: float = 1.60
static var ui_scale: float = 1.00
static var scroll_wheel_zoom: bool = true
static var camera_look_ahead: bool = true
static var screen_shake_scale: float = 1.0
static var master_volume: float = 0.7
static var minimap_size: int = 1 # 0=Small, 1=Medium, 2=Large
static var show_hints: bool = false

const ZOOM_MIN: float = 1.00
const ZOOM_MAX: float = 2.40
const ZOOM_STEP: float = 0.10

const UI_SCALE_MIN: float = 0.75
const UI_SCALE_MAX: float = 1.30
const UI_SCALE_STEP: float = 0.10


static func adjust_zoom(delta_val: float) -> float:
	camera_zoom = snappedf(clampf(camera_zoom + delta_val, ZOOM_MIN, ZOOM_MAX), 0.05)
	return camera_zoom


static func adjust_ui_scale(delta_val: float) -> float:
	ui_scale = snappedf(clampf(ui_scale + delta_val, UI_SCALE_MIN, UI_SCALE_MAX), 0.05)
	return ui_scale


static func adjust_volume(delta_val: float) -> float:
	master_volume = snappedf(clampf(master_volume + delta_val, 0.0, 1.0), 0.1)
	return master_volume


static func cycle_shake() -> String:
	if screen_shake_scale >= 0.9:
		screen_shake_scale = 0.0
		return "OFF"
	elif screen_shake_scale <= 0.1:
		screen_shake_scale = 0.5
		return "LOW"
	else:
		screen_shake_scale = 1.0
		return "FULL"


static func get_shake_label() -> String:
	if screen_shake_scale <= 0.05:
		return "OFF"
	elif screen_shake_scale <= 0.6:
		return "LOW"
	return "FULL"


static func cycle_minimap_size() -> String:
	minimap_size = (minimap_size + 1) % 3
	return get_minimap_label()


static func get_minimap_label() -> String:
	match minimap_size:
		0:
			return "SMALL"
		2:
			return "LARGE"
		_:
			return "NORMAL"
