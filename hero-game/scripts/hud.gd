extends CanvasLayer

const SkillData = preload("res://scripts/data/skill_data.gd")
const ItemData = preload("res://scripts/data/item_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const GameSettings = preload("res://scripts/data/game_settings.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const MinimapScript = preload("res://scripts/ui/minimap_panel.gd")
const SettingsMenuScript = preload("res://scripts/ui/settings_menu.gd")
const CustomCursorScript = preload("res://scripts/ui/custom_cursor.gd")
const SkillMedallionScript = preload("res://scripts/ui/skill_medallion.gd")

const BOSS_BAR_MAX_WIDTH: float = 220.0

@onready var _party_panel: PanelContainer = $PartyPanel
@onready var _wave_panel: PanelContainer = $WavePanel
@onready var _skill_panel: PanelContainer = $SkillPanel
@onready var _legend_panel: PanelContainer = $LegendPanel
@onready var _hint_panel: PanelContainer = $HintPanel
@onready var _boss_panel: PanelContainer = $BossPanel
@onready var _biome_banner: Label = $BiomeBanner

@onready var _comp_labels: Array[Label] = [
	$PartyPanel/VBox/Comp0Label,
	$PartyPanel/VBox/Comp1Label,
	$PartyPanel/VBox/Comp2Label,
]
@onready var _ai_mode_label: Label = $PartyPanel/VBox/AiModeLabel
@onready var _wave_label: Label = $WavePanel/VBox/WaveLabel
@onready var _rpg_label: Label = $WavePanel/VBox/RpgLabel
@onready var _boss_name_label: Label = $BossPanel/VBox/BossNameLabel
@onready var _boss_hp_fill: ColorRect = $BossPanel/VBox/BossBarBg/BossBarFill

var _hero = null
var _party_manager = null
var _prog_manager = null
var _quest_manager = null
var _inv_manager = null
var _slot_companions: Array = [null, null, null]
var _biome_tween: Tween = null

# Custom-drawn 32-bit iron-and-brass bottom-center Hero status bars
var _bars_root: Control = null
var _bars_canvas: Control = null
var _hp_target_ratio: float = 1.0
var _hp_trail_ratio: float = 1.0
var _st_ratio: float = 1.0
var _mp_ratio: float = 1.0
var _weapon_title_text: String = "BARE HANDS"
var _weapon_title_col: Color = Color(0.92, 0.86, 0.72, 0.96)

# Low-HP pulsing crimson side vignette + branching veins overlay
var _low_hp_overlay: Control = null
var _low_hp_pulse_t: float = 0.0
var _low_hp_was_active: bool = false

# Bottom-right circular ornate Skill Medallions ([1] [2] [3] [R])
var _cross_root: Control = null
var _skill_medallions: Array = []
var _flask_medallion = null
var _flask_tex: Texture2D = null
var _current_flask_count: int = 3
var _skill_tooltip_panel: PanelContainer = null
var _skill_tooltip_title: Label = null
var _skill_tooltip_meta: Label = null
var _skill_tooltip_desc: Label = null
var _hovered_medallion = null

# Bottom-left Traversed-Room Floorplan Minimap
var _minimap_root: Control = null
var _minimap_ctrl = null
var _minimap_biome_lbl: Label = null
var _minimap_rpg_row: HBoxContainer = null
var _minimap_lv_lbl: Label = null
var _minimap_gold_lbl: Label = null
var _minimap_ore_lbl: Label = null
var _minimap_aeth_lbl: Label = null
var _minimap_status_lbl: Label = null
var _skill_bar_reveal_timer: float = 0.0
var _action_reveal_timer: float = 0.0
var _minimap_reveal_timer: float = 4.0
var _in_combat_hud_hidden: bool = false
var _last_hp_val: int = -1

var _tracker_panel: PanelContainer = null
var _tracker_label: Label = null
var _toast_box: VBoxContainer = null
var _crypt_vignette: ColorRect = null
var _settings_menu = null
var _custom_cursor = null

# Left-side slide-in Stacked Companion Dialogue Card Deck (portrait + typewriter + card-flip)
var _comp_dlg_deck: Control = null
var _comp_dlg_back_cards: Array[PanelContainer] = []
var _comp_dlg_panel: PanelContainer = null
var _comp_dlg_portrait: TextureRect = null
var _comp_dlg_name: Label = null
var _comp_dlg_text: Label = null
var _comp_dlg_full_text: String = ""
var _comp_dlg_char_f: float = 0.0
var _comp_dlg_last_char: int = 0
var _comp_dlg_hold_t: float = 0.0
var _comp_dlg_active: bool = false
var _comp_dlg_flipping: bool = false
var _comp_dlg_tween: Tween = null
var _comp_dlg_width: float = 118.0
var _comp_dlg_height: float = 42.0
var _comp_dlg_queue: Array[Dictionary] = []
var _comp_dlg_current_speaker: String = ""

# Top-center 32-bit iron-and-brass Objective / Boss Bar (PROTECT: / DEFEAT:)
var _obj_bar_root: Control = null
var _obj_bar_canvas: Control = null
var _obj_bar_title: String = ""
var _obj_bar_mode: String = "boss"
var _obj_bar_ratio: float = 1.0
var _obj_bar_trail: float = 1.0
var _obj_bar_visible: bool = false

# Right-side mirrored NPC Callout Card Deck (Defense Wards & field NPCs)
var _npc_dlg_deck: Control = null
var _npc_dlg_back_cards: Array[PanelContainer] = []
var _npc_dlg_panel: PanelContainer = null
var _npc_dlg_portrait: TextureRect = null
var _npc_dlg_name: Label = null
var _npc_dlg_text: Label = null
var _npc_dlg_full_text: String = ""
var _npc_dlg_char_f: float = 0.0
var _npc_dlg_last_char: int = 0
var _npc_dlg_hold_t: float = 0.0
var _npc_dlg_active: bool = false
var _npc_dlg_flipping: bool = false
var _npc_dlg_tween: Tween = null
var _npc_dlg_width: float = 118.0
var _npc_dlg_height: float = 42.0
var _npc_dlg_queue: Array[Dictionary] = []
var _npc_dlg_current_speaker: String = ""

# Off-screen unlocked Exit Door directional arrows + Downed Companion skull edge pointers
var _exit_arrows_overlay: Control = null
var _exit_arrows_t: float = 0.0
var _downed_skull_tex: ImageTexture = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.ensure_loaded()

	UiTheme.apply_to_control(_party_panel)
	UiTheme.apply_to_control(_wave_panel)
	UiTheme.apply_to_control(_skill_panel)
	UiTheme.apply_to_control(_legend_panel)
	UiTheme.apply_to_control(_hint_panel)
	UiTheme.apply_to_control(_boss_panel)
	UiTheme.apply_to_control(_biome_banner)

	_wave_panel.visible = false
	_skill_panel.visible = false
	_legend_panel.visible = false
	_boss_panel.visible = false
	_biome_banner.visible = false
	_party_panel.visible = false

	# Stylized Boss bar at top-center
	_boss_panel.add_theme_stylebox_override("panel", UiTheme.get_ornate_hud_frame_style())
	_boss_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -118.0
	_boss_panel.offset_right = 118.0
	_boss_panel.offset_top = 8.0
	_boss_panel.offset_bottom = 32.0
	var bbg := _boss_panel.get_node_or_null("VBox/BossBarBg") as ColorRect
	if bbg != null:
		bbg.custom_minimum_size = Vector2(BOSS_BAR_MAX_WIDTH, 5)
	_boss_hp_fill.size = Vector2(BOSS_BAR_MAX_WIDTH, 5)
	_boss_name_label.add_theme_font_size_override("font_size", 6)

	# Biome banner
	_biome_banner.offset_left = -140.0
	_biome_banner.offset_right = 140.0
	_biome_banner.offset_top = 42.0
	_biome_banner.offset_bottom = 58.0
	_biome_banner.add_theme_font_size_override("font_size", 9)

	# Hint pill (hidden by default)
	var hint_lbl := _hint_panel.get_node_or_null("HintLabel") as Label
	if hint_lbl != null:
		hint_lbl.text = "[I]GEAR  [K]SKILLS  [TAB]JOURNAL  [M]MAP  [ESC]SETTINGS"
	_hint_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hint_panel.offset_left = 8.0
	_hint_panel.offset_top = 8.0
	_hint_panel.offset_right = 248.0
	_hint_panel.offset_bottom = 22.0

	_build_crypt_vignette()
	_build_low_hp_overlay()
	_build_exit_arrows_overlay()
	_build_top_center_objective_bar()
	_build_compact_bottom_center_bars()
	_build_circular_skill_bar()
	_build_floorplan_minimap()
	_build_top_right_tracker()
	_build_toast_feed()
	_build_companion_dialog_toast()
	_build_npc_callout_toast()
	_build_settings_menu()
	_build_custom_cursor()
	_apply_settings()

	call_deferred("_bind_scene_nodes")


func _build_crypt_vignette() -> void:
	_crypt_vignette = ColorRect.new()
	_crypt_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crypt_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crypt_vignette.color = Color(0.03, 0.05, 0.10, 0.0)
	add_child(_crypt_vignette)
	move_child(_crypt_vignette, 0)


func _build_low_hp_overlay() -> void:
	_low_hp_overlay = Control.new()
	_low_hp_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_low_hp_overlay.draw.connect(_on_low_hp_overlay_draw)
	add_child(_low_hp_overlay)
	move_child(_low_hp_overlay, 1)


func _on_low_hp_overlay_draw() -> void:
	if _low_hp_overlay == null or _hp_target_ratio >= 0.50 or _hp_target_ratio <= 0.0:
		return
	var sz: Vector2 = _low_hp_overlay.size
	if sz.x <= 4.0 or sz.y <= 4.0:
		return
	var is_critical: bool = _hp_target_ratio <= 0.25
	var sev: float = clampf((0.50 - _hp_target_ratio) / 0.25, 0.0, 1.0)
	var crit: float = clampf((0.25 - _hp_target_ratio) / 0.25, 0.0, 1.0)
	var pulse: float = 0.0
	if is_critical:
		# Double-beat heartbeat pulse (lub-dub)
		var phase: float = fmod(_low_hp_pulse_t * 1.45, 1.0)
		var lub: float = exp(-pow((phase - 0.14) * 14.0, 2.0))
		var dub: float = 0.74 * exp(-pow((phase - 0.30) * 16.0, 2.0))
		pulse = 0.56 + 0.44 * maxf(lub, dub)
	else:
		pulse = 0.62 + 0.38 * (0.5 + 0.5 * sin(_low_hp_pulse_t * 3.4))

	var side_w: float = (44.0 + 22.0 * crit) if is_critical else (24.0 + 18.0 * sev)
	var base_alpha: float = ((0.36 + 0.20 * crit) if is_critical else (0.14 + 0.14 * sev)) * pulse
	var steps: int = 8
	var strip_w: float = ceilf(side_w / float(steps))
	for i in range(steps):
		var t: float = 1.0 - (float(i) / float(steps))
		var a: float = base_alpha * t * t
		var col: Color = Color(0.62, 0.03, 0.05, a) if is_critical else Color(0.72, 0.06, 0.07, a)
		var x_left: float = float(i) * strip_w
		_low_hp_overlay.draw_rect(Rect2(x_left, 0.0, strip_w + 1.0, sz.y), col)
		_low_hp_overlay.draw_rect(Rect2(sz.x - x_left - strip_w - 1.0, 0.0, strip_w + 1.0, sz.y), col)

	# Subtle top & bottom crimson edge bleed when critical
	if is_critical:
		var edge_h: float = 14.0 + 8.0 * crit
		var h_steps: int = 4
		var band_h: float = ceilf(edge_h / float(h_steps))
		for j in range(h_steps):
			var ht: float = 1.0 - (float(j) / float(h_steps))
			var ha: float = base_alpha * 0.48 * ht * ht
			var hcol: Color = Color(0.56, 0.02, 0.04, ha)
			var y_top: float = float(j) * band_h
			_low_hp_overlay.draw_rect(Rect2(0.0, y_top, sz.x, band_h + 1.0), hcol)
			_low_hp_overlay.draw_rect(Rect2(0.0, sz.y - y_top - band_h - 1.0, sz.x, band_h + 1.0), hcol)

		# Organic branching pixel-art crimson veins creeping inward from left & right edges
		var vein_alpha: float = clampf((0.46 + 0.36 * crit) * (0.72 + 0.28 * pulse), 0.0, 0.90)
		var reach: float = (30.0 + 28.0 * crit) * (0.88 + 0.12 * pulse)
		var y_fracs: Array[float] = [0.10, 0.24, 0.39, 0.54, 0.70, 0.86]
		for side in [-1.0, 1.0]:
			var start_x: float = 0.0 if side > 0.0 else sz.x
			for idx in range(y_fracs.size()):
				var seed_f: float = float(idx) * 1.73 + (0.0 if side > 0.0 else 3.17)
				var root_y: float = sz.y * y_fracs[idx]
				var v_reach: float = reach * (0.78 + 0.28 * sin(seed_f * 2.1))
				_draw_vein_branch(Vector2(start_x, root_y), side, v_reach, seed_f, vein_alpha, 2.0, 0)


func _draw_pixel_vein_seg(a: Vector2, b: Vector2, col: Color, px_size: float) -> void:
	var step: float = maxf(1.0, floorf(px_size))
	var x0: int = int(floorf(a.x / step))
	var y0: int = int(floorf(a.y / step))
	var x1: int = int(floorf(b.x / step))
	var y1: int = int(floorf(b.y / step))
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx - dy
	var guard: int = 0
	while guard < 128:
		_low_hp_overlay.draw_rect(Rect2(float(x0) * step, float(y0) * step, step, step), col)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = err * 2
		if e2 > -dy:
			err -= dy
			x0 += sx
		if e2 < dx:
			err += dx
			y0 += sy
		guard += 1


func _draw_vein_branch(origin: Vector2, dir_x: float, length: float, seed_val: float, alpha: float, width: float, depth: int) -> void:
	if depth > 2 or length < 5.0 or alpha < 0.06:
		return
	var segs: int = 4 if depth == 0 else 3
	var cur: Vector2 = Vector2(floorf(origin.x), floorf(origin.y))
	var step_x: float = (length / float(segs)) * dir_x
	var dark_col: Color = Color(0.32, 0.01, 0.03, alpha)
	var glow_col: Color = Color(0.84, 0.09, 0.11, alpha * 0.78)
	var px_w: float = 2.0 if width >= 1.5 else 1.0
	for s in range(segs):
		var jitter_y: float = sin(seed_val * 3.7 + float(s) * 2.3 + float(depth) * 1.9) * (6.5 if depth == 0 else 4.5)
		var nxt: Vector2 = Vector2(floorf(cur.x + step_x), floorf(cur.y + jitter_y))
		_draw_pixel_vein_seg(cur, nxt, dark_col, px_w)
		if px_w >= 2.0:
			_draw_pixel_vein_seg(cur, nxt, glow_col, 1.0)
		if depth < 2 and (s == 1 or s == 2):
			var fork_dir_y: float = 1.0 if ((s + depth + int(seed_val * 10.0)) % 2 == 0) else -1.0
			var fork_tip: Vector2 = Vector2(floorf(nxt.x + step_x * 0.65), floorf(nxt.y + fork_dir_y * (7.0 + 4.0 * float(2 - depth))))
			_draw_pixel_vein_seg(nxt, fork_tip, dark_col, 1.0)
			_draw_vein_branch(fork_tip, dir_x, length * 0.44, seed_val + float(s) * 1.3 + 0.9, alpha * 0.74, 1.0, depth + 1)
		cur = nxt


func _build_compact_bottom_center_bars() -> void:
	# Custom-drawn 32-bit iron-and-brass framed Hero status panel (142x29)
	_bars_root = Control.new()
	_bars_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bars_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bars_root.offset_left = -71.0
	_bars_root.offset_right = 71.0
	_bars_root.offset_top = -34.0
	_bars_root.offset_bottom = -5.0
	_bars_root.pivot_offset = Vector2(71.0, 29.0)
	_bars_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_bars_root)
	add_child(_bars_root)

	_bars_canvas = Control.new()
	_bars_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bars_canvas.draw.connect(_on_bars_canvas_draw)
	_bars_root.add_child(_bars_canvas)


func _on_bars_canvas_draw() -> void:
	if _bars_canvas == null:
		return
	var w: float = _bars_canvas.size.x
	var h: float = _bars_canvas.size.y
	if w <= 4.0 or h <= 4.0:
		return

	# Drop shadow + dark obsidian backing
	_bars_canvas.draw_rect(Rect2(1.0, 1.0, w, h), Color(0.02, 0.01, 0.03, 0.62))
	_bars_canvas.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.07, 0.06, 0.09, 0.92))

	# Layered iron outer frame + beveled weathered-brass inner rim
	var iron_dark: Color = Color(0.14, 0.11, 0.10, 0.98)
	var brass_hi: Color = Color(0.64, 0.52, 0.30, 0.94)
	var brass_lo: Color = Color(0.34, 0.26, 0.16, 0.96)
	var rivet_col: Color = Color(0.86, 0.72, 0.42, 0.96)
	_bars_canvas.draw_rect(Rect2(0.0, 0.0, w, h), iron_dark, false, 1.0)
	_bars_canvas.draw_line(Vector2(1.0, 1.5), Vector2(w - 1.0, 1.5), brass_hi, 1.0)
	_bars_canvas.draw_line(Vector2(1.5, 1.0), Vector2(1.5, h - 1.0), brass_hi, 1.0)
	_bars_canvas.draw_line(Vector2(1.0, h - 1.5), Vector2(w - 1.0, h - 1.5), brass_lo, 1.0)
	_bars_canvas.draw_line(Vector2(w - 1.5, 1.0), Vector2(w - 1.5, h - 1.0), brass_lo, 1.0)

	# 2x2 brass corner rivets
	_bars_canvas.draw_rect(Rect2(1.0, 1.0, 2.0, 2.0), rivet_col)
	_bars_canvas.draw_rect(Rect2(w - 3.0, 1.0, 2.0, 2.0), rivet_col)
	_bars_canvas.draw_rect(Rect2(1.0, h - 3.0, 2.0, 2.0), rivet_col)
	_bars_canvas.draw_rect(Rect2(w - 3.0, h - 3.0, 2.0, 2.0), rivet_col)

	# Pixel-exact centered weapon title inside the top header strip (y=3..11)
	var bar_x: float = 7.0
	var bar_w: float = w - 14.0
	var pfont: Font = UiTheme.get_pixel_font()
	if pfont != null and _weapon_title_text != "":
		_bars_canvas.draw_string(pfont, Vector2(bar_x, 10.0), _weapon_title_text, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 5, Color(0.03, 0.02, 0.04, 0.95))
		_bars_canvas.draw_string(pfont, Vector2(bar_x, 9.0), _weapon_title_text, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 5, _weapon_title_col)

	# Subtle engraved header hairline below weapon title
	_bars_canvas.draw_line(Vector2(6.0, 12.5), Vector2(w - 6.0, 12.5), Color(0.28, 0.22, 0.16, 0.75), 1.0)

	# 5px 3-band shaded HP bar (x=7..135, y=14..19)
	var hp_y: float = 14.0
	var hp_h: float = 5.0
	_bars_canvas.draw_rect(Rect2(bar_x - 1.0, hp_y - 1.0, bar_w + 2.0, hp_h + 2.0), Color(0.04, 0.03, 0.04, 0.96))
	_bars_canvas.draw_rect(Rect2(bar_x, hp_y, bar_w, hp_h), Color(0.14, 0.05, 0.06, 0.95))

	var trail_w: float = roundf(bar_w * clampf(_hp_trail_ratio, 0.0, 1.0))
	if trail_w > 0.0:
		_bars_canvas.draw_rect(Rect2(bar_x, hp_y, trail_w, hp_h), Color(0.84, 0.64, 0.26, 0.92))

	var hp_w: float = roundf(bar_w * clampf(_hp_target_ratio, 0.0, 1.0))
	if hp_w > 0.0:
		var low_boost: float = 0.0
		if _hp_target_ratio < 0.30 and _hp_target_ratio > 0.0:
			low_boost = 0.14 * (0.5 + 0.5 * sin(_low_hp_pulse_t * 7.0))
		_bars_canvas.draw_rect(Rect2(bar_x, hp_y, hp_w, 1.0), Color(minf(1.0, 0.92 + low_boost), 0.36 + low_boost * 0.5, 0.32, 1.0))
		_bars_canvas.draw_rect(Rect2(bar_x, hp_y + 1.0, hp_w, 3.0), Color(minf(1.0, 0.72 + low_boost), 0.15, 0.16, 1.0))
		_bars_canvas.draw_rect(Rect2(bar_x, hp_y + 4.0, hp_w, 1.0), Color(0.42, 0.07, 0.09, 1.0))
		if hp_w >= 2.0 and _hp_target_ratio < 0.99:
			_bars_canvas.draw_rect(Rect2(bar_x + hp_w - 1.0, hp_y, 1.0, hp_h), Color(1.0, 0.72, 0.62, 0.92))

	# Quarter notch ticks (25%, 50%, 75%) etched into the HP bar
	for q in [0.25, 0.50, 0.75]:
		var tx: float = roundf(bar_x + bar_w * float(q))
		_bars_canvas.draw_rect(Rect2(tx, hp_y, 1.0, hp_h), Color(0.05, 0.02, 0.03, 0.42))

	# 3px 2-band shaded Stamina & Mana split bars (y=22..25)
	var sub_y: float = 22.0
	var sub_h: float = 3.0
	var gap: float = 4.0
	var half_w: float = floorf((bar_w - gap) * 0.5)

	# Stamina (left)
	_bars_canvas.draw_rect(Rect2(bar_x - 1.0, sub_y - 1.0, half_w + 2.0, sub_h + 2.0), Color(0.04, 0.03, 0.04, 0.96))
	_bars_canvas.draw_rect(Rect2(bar_x, sub_y, half_w, sub_h), Color(0.13, 0.10, 0.05, 0.95))
	var st_w: float = roundf(half_w * clampf(_st_ratio, 0.0, 1.0))
	if st_w > 0.0:
		_bars_canvas.draw_rect(Rect2(bar_x, sub_y, st_w, 1.0), Color(0.90, 0.76, 0.36, 1.0))
		_bars_canvas.draw_rect(Rect2(bar_x, sub_y + 1.0, st_w, 2.0), Color(0.62, 0.48, 0.18, 1.0))

	# Mana (right)
	var mp_x: float = bar_x + half_w + gap
	_bars_canvas.draw_rect(Rect2(mp_x - 1.0, sub_y - 1.0, half_w + 2.0, sub_h + 2.0), Color(0.04, 0.03, 0.04, 0.96))
	_bars_canvas.draw_rect(Rect2(mp_x, sub_y, half_w, sub_h), Color(0.06, 0.09, 0.15, 0.95))
	var mp_w: float = roundf(half_w * clampf(_mp_ratio, 0.0, 1.0))
	if mp_w > 0.0:
		_bars_canvas.draw_rect(Rect2(mp_x, sub_y, mp_w, 1.0), Color(0.50, 0.78, 0.96, 1.0))
		_bars_canvas.draw_rect(Rect2(mp_x, sub_y + 1.0, mp_w, 2.0), Color(0.24, 0.46, 0.72, 1.0))



func _build_circular_skill_bar() -> void:
	# Compact, low-attention Dark-Fantasy Iron & Bronze Skill Sockets: (1) (2) (3) (R)
	_cross_root = Control.new()
	_cross_root.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_cross_root.offset_left = -82.0
	_cross_root.offset_top = -22.0
	_cross_root.offset_right = -5.0
	_cross_root.offset_bottom = -5.0
	_cross_root.pivot_offset = Vector2(77.0, 17.0)
	_cross_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_cross_root)
	add_child(_cross_root)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 2)
	hbox.alignment = BoxContainer.ALIGNMENT_END
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross_root.add_child(hbox)

	_skill_medallions.clear()
	var accents: Array[Color] = [
		Color(0.48, 0.41, 0.29, 0.88),
		Color(0.48, 0.41, 0.29, 0.88),
		Color(0.44, 0.42, 0.36, 0.88),
	]
	for i in range(3):
		var med = SkillMedallionScript.new()
		med.key_text = str(i + 1)
		med.accent_color = accents[i]
		med.hovered.connect(_on_medallion_hovered)
		med.unhovered.connect(_on_medallion_unhovered)
		hbox.add_child(med)
		_skill_medallions.append(med)

	_flask_tex = TextureLoader.load_tex("res://assets/textures/icons/icon_flask.png")
	_flask_medallion = SkillMedallionScript.new()
	_flask_medallion.key_text = "R"
	_flask_medallion.accent_color = Color(0.54, 0.30, 0.28, 0.88)
	_flask_medallion.is_flask = true
	_flask_medallion.hovered.connect(_on_medallion_hovered)
	_flask_medallion.unhovered.connect(_on_medallion_unhovered)
	_flask_medallion.set_state(_flask_tex, 0.0, "", true, str(_current_flask_count))
	hbox.add_child(_flask_medallion)

	# Compact hover tooltip panel snugly fitted above bottom-right skill medallions
	_skill_tooltip_panel = PanelContainer.new()
	_skill_tooltip_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skill_tooltip_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skill_tooltip_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_skill_tooltip_panel.custom_minimum_size = Vector2(128.0, 0.0)
	_skill_tooltip_panel.offset_left = -142.0
	_skill_tooltip_panel.offset_right = -6.0
	_skill_tooltip_panel.offset_top = -64.0
	_skill_tooltip_panel.offset_bottom = -34.0
	_skill_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tooltip_panel.visible = false
	UiTheme.apply_to_control(_skill_tooltip_panel)
	var tt_sb := StyleBoxFlat.new()
	tt_sb.bg_color = Color(0.08, 0.07, 0.11, 0.94)
	tt_sb.border_color = Color(0.74, 0.58, 0.28, 0.95)
	tt_sb.set_border_width_all(1)
	tt_sb.content_margin_left = 5.0
	tt_sb.content_margin_right = 5.0
	tt_sb.content_margin_top = 4.0
	tt_sb.content_margin_bottom = 4.0
	_skill_tooltip_panel.add_theme_stylebox_override("panel", tt_sb)
	add_child(_skill_tooltip_panel)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 2)
	tvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_tooltip_panel.add_child(tvb)

	_skill_tooltip_title = Label.new()
	_skill_tooltip_title.add_theme_font_size_override("font_size", 5)
	_skill_tooltip_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50, 1.0))
	_skill_tooltip_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvb.add_child(_skill_tooltip_title)

	_skill_tooltip_meta = Label.new()
	_skill_tooltip_meta.add_theme_font_size_override("font_size", 4)
	_skill_tooltip_meta.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0, 0.95))
	_skill_tooltip_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvb.add_child(_skill_tooltip_meta)

	_skill_tooltip_desc = Label.new()
	_skill_tooltip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_tooltip_desc.add_theme_font_size_override("font_size", 4)
	_skill_tooltip_desc.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 0.96))
	_skill_tooltip_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvb.add_child(_skill_tooltip_desc)


func _make_pixel_icon(rows: Array[String], palette: Dictionary) -> ImageTexture:
	var h: int = rows.size()
	var w: int = rows[0].length() if h > 0 else 8
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		var r: String = rows[y]
		for x in range(mini(w, r.length())):
			var ch: String = r.substr(x, 1)
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	return ImageTexture.create_from_image(img)


func _build_floorplan_minimap() -> void:
	_minimap_root = Control.new()
	_minimap_root.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_minimap_root.offset_left = 8.0
	_minimap_root.offset_right = 80.0
	_minimap_root.offset_top = -84.0
	_minimap_root.offset_bottom = -6.0
	_minimap_root.pivot_offset = Vector2(0.0, 78.0)
	_minimap_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_minimap_root)

	_minimap_ctrl = MinimapScript.new()
	_minimap_ctrl.full_map_mode = false
	_minimap_ctrl.position = Vector2(2, 2)
	_minimap_ctrl.size = Vector2(60, 56)
	_minimap_ctrl.custom_minimum_size = Vector2(60, 56)
	_minimap_root.add_child(_minimap_ctrl)

	_minimap_biome_lbl = Label.new()
	_minimap_biome_lbl.position = Vector2(0, 60)
	_minimap_biome_lbl.size = Vector2(188, 8)
	_minimap_biome_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_minimap_biome_lbl.text = "HAVEN"
	_minimap_biome_lbl.add_theme_font_size_override("font_size", 4)
	_minimap_biome_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 0.92))
	_minimap_biome_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_minimap_biome_lbl)
	_minimap_root.add_child(_minimap_biome_lbl)

	# Crisp pixel-art Level (emerald star-crest) & Gold (gold coin) icon row
	_minimap_rpg_row = HBoxContainer.new()
	_minimap_rpg_row.position = Vector2(0, 69)
	_minimap_rpg_row.size = Vector2(148, 10)
	_minimap_rpg_row.add_theme_constant_override("separation", 3)
	_minimap_rpg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_root.add_child(_minimap_rpg_row)

	var lv_tex := _make_pixel_icon([
		"...kk...",
		"..kggk..",
		"kkgllgkk",
		"kgllllgk",
		".kgglgk.",
		"..kggk..",
		".kggkggk",
		".kk..kk.",
	], {"k": Color(0.06, 0.05, 0.08, 1.0), "g": Color(0.32, 0.82, 0.56, 1.0), "l": Color(0.76, 1.0, 0.84, 1.0)})
	var lv_ico := TextureRect.new()
	lv_ico.texture = lv_tex
	lv_ico.custom_minimum_size = Vector2(8, 8)
	lv_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lv_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lv_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_rpg_row.add_child(lv_ico)

	_minimap_lv_lbl = Label.new()
	_minimap_lv_lbl.text = "1"
	_minimap_lv_lbl.add_theme_font_size_override("font_size", 5)
	_minimap_lv_lbl.add_theme_color_override("font_color", Color(0.68, 0.98, 0.80, 0.96))
	_minimap_lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_minimap_lv_lbl)
	_minimap_rpg_row.add_child(_minimap_lv_lbl)

	var sp_mid := Control.new()
	sp_mid.custom_minimum_size = Vector2(4, 1)
	sp_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_rpg_row.add_child(sp_mid)

	var gold_tex := _make_pixel_icon([
		"..kkkk..",
		".kYYYYk.",
		"kYYLLYYk",
		"kYLGGYDk",
		"kYGGYYDk",
		"kYYYYDDk",
		".kDDDDk.",
		"..kkkk..",
	], {"k": Color(0.06, 0.05, 0.08, 1.0), "Y": Color(0.84, 0.68, 0.26, 1.0), "L": Color(0.96, 0.88, 0.58, 1.0), "G": Color(0.72, 0.54, 0.18, 1.0), "D": Color(0.50, 0.36, 0.12, 1.0)})
	var gold_ico := TextureRect.new()
	gold_ico.texture = gold_tex
	gold_ico.custom_minimum_size = Vector2(7, 7)
	gold_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gold_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_rpg_row.add_child(gold_ico)

	_minimap_gold_lbl = Label.new()
	_minimap_gold_lbl.text = "25"
	_minimap_gold_lbl.add_theme_font_size_override("font_size", 4)
	_minimap_gold_lbl.add_theme_color_override("font_color", Color(0.90, 0.80, 0.46, 0.92))
	_minimap_gold_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_minimap_gold_lbl)
	_minimap_rpg_row.add_child(_minimap_gold_lbl)

	var sp_ore := Control.new()
	sp_ore.custom_minimum_size = Vector2(3, 1)
	sp_ore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_rpg_row.add_child(sp_ore)

	var ore_tex := _make_pixel_icon([
		"..kkkk..",
		".kLLLLk.",
		"kLLMMMDk",
		"kLMMMMDk",
		"kMMDDDDk",
		"kMDDDDDk",
		".kkkkkk.",
		"........",
	], {"k": Color(0.06, 0.05, 0.08, 1.0), "L": Color(0.78, 0.80, 0.84, 1.0), "M": Color(0.54, 0.58, 0.64, 1.0), "D": Color(0.34, 0.36, 0.42, 1.0)})
	var ore_ico := TextureRect.new()
	ore_ico.texture = ore_tex
	ore_ico.custom_minimum_size = Vector2(7, 7)
	ore_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ore_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ore_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_rpg_row.add_child(ore_ico)

	_minimap_ore_lbl = Label.new()
	_minimap_ore_lbl.text = "0"
	_minimap_ore_lbl.add_theme_font_size_override("font_size", 4)
	_minimap_ore_lbl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.84, 0.92))
	_minimap_ore_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_minimap_ore_lbl)
	_minimap_rpg_row.add_child(_minimap_ore_lbl)

	var sp_aeth := Control.new()
	sp_aeth.custom_minimum_size = Vector2(3, 1)
	sp_aeth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_rpg_row.add_child(sp_aeth)

	var aeth_tex := _make_pixel_icon([
		"...kk...",
		"..kLLk..",
		".kLAADk.",
		"kLAAAADk",
		"kAAADDDk",
		".kADDDk.",
		"..kDDk..",
		"...kk...",
	], {"k": Color(0.06, 0.05, 0.08, 1.0), "L": Color(0.78, 0.92, 0.98, 1.0), "A": Color(0.44, 0.74, 0.86, 1.0), "D": Color(0.24, 0.44, 0.62, 1.0)})
	var aeth_ico := TextureRect.new()
	aeth_ico.texture = aeth_tex
	aeth_ico.custom_minimum_size = Vector2(7, 7)
	aeth_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	aeth_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aeth_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_rpg_row.add_child(aeth_ico)

	_minimap_aeth_lbl = Label.new()
	_minimap_aeth_lbl.text = "0"
	_minimap_aeth_lbl.add_theme_font_size_override("font_size", 4)
	_minimap_aeth_lbl.add_theme_color_override("font_color", Color(0.64, 0.84, 0.92, 0.92))
	_minimap_aeth_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_minimap_aeth_lbl)
	_minimap_rpg_row.add_child(_minimap_aeth_lbl)

	_minimap_status_lbl = Label.new()
	_minimap_status_lbl.text = ""
	_minimap_status_lbl.position = Vector2(0, 79)
	_minimap_status_lbl.size = Vector2(180, 9)
	_minimap_status_lbl.add_theme_font_size_override("font_size", 4)
	_minimap_status_lbl.add_theme_color_override("font_color", Color(0.42, 0.98, 0.62, 0.96))
	_minimap_status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_status_lbl.visible = false
	UiTheme.apply_to_control(_minimap_status_lbl)
	_minimap_root.add_child(_minimap_status_lbl)


func _build_top_right_tracker() -> void:
	_tracker_panel = PanelContainer.new()
	_tracker_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tracker_panel.offset_left = -132.0
	_tracker_panel.offset_right = -6.0
	_tracker_panel.offset_top = 6.0
	_tracker_panel.offset_bottom = 22.0
	_tracker_panel.pivot_offset = Vector2(126.0, 0.0)
	_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_tracker_panel)
	_tracker_panel.add_theme_stylebox_override("panel", UiTheme.get_ornate_hud_frame_style())
	_tracker_panel.visible = false
	add_child(_tracker_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_panel.add_child(hbox)

	var q_icon := TextureRect.new()
	q_icon.custom_minimum_size = Vector2(8, 8)
	q_icon.texture = TextureLoader.load_tex("res://assets/textures/icons/icon_quest.png")
	q_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	q_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	q_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(q_icon)

	_tracker_label = Label.new()
	_tracker_label.text = "QUEST BOARD [E]"
	_tracker_label.add_theme_font_size_override("font_size", 5)
	_tracker_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
	_tracker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_tracker_label)


func _build_toast_feed() -> void:
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_box.offset_left = -180.0
	_toast_box.offset_top = 26.0
	_toast_box.offset_right = -6.0
	_toast_box.offset_bottom = 110.0
	_toast_box.add_theme_constant_override("separation", 2)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_box)


func _build_settings_menu() -> void:
	_settings_menu = SettingsMenuScript.new()
	add_child(_settings_menu)
	_settings_menu.settings_changed.connect(_apply_settings)


func _build_custom_cursor() -> void:
	_custom_cursor = CustomCursorScript.new()
	add_child(_custom_cursor)


func _apply_settings() -> void:
	_hint_panel.visible = GameSettings.show_hints
	var s := clampf(GameSettings.ui_scale, GameSettings.UI_SCALE_MIN, GameSettings.UI_SCALE_MAX)
	var sv := Vector2(s, s)

	_party_panel.pivot_offset = Vector2.ZERO
	_party_panel.scale = sv
	_bars_root.scale = sv
	_cross_root.scale = sv
	_tracker_panel.scale = sv

	var map_dim := 58.0
	if GameSettings.minimap_size == 0:
		map_dim = 46.0
	elif GameSettings.minimap_size == 2:
		map_dim = 74.0
	_minimap_ctrl.size = Vector2(map_dim + 4.0, map_dim)
	_minimap_ctrl.custom_minimum_size = Vector2(map_dim + 4.0, map_dim)
	_minimap_biome_lbl.position = Vector2(0, map_dim + 3.0)
	_minimap_biome_lbl.size.x = maxf(map_dim + 16.0, 188.0)
	if _minimap_rpg_row != null:
		_minimap_rpg_row.position = Vector2(0, map_dim + 11.0)
		_minimap_rpg_row.size.x = maxf(map_dim + 16.0, 148.0)
	if _minimap_status_lbl != null:
		_minimap_status_lbl.position = Vector2(0, map_dim + 21.0)
		_minimap_status_lbl.size.x = maxf(map_dim + 40.0, 180.0)
	_minimap_root.offset_top = -(map_dim + 31.0)
	_minimap_root.pivot_offset = Vector2(0.0, map_dim + 18.0)
	_minimap_root.scale = sv

	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_camera_settings"):
		_hero.apply_camera_settings()


func _close_topmost_modal() -> bool:
	var world := get_parent()
	if world == null:
		return false
	var wl := world.get_node_or_null("WardrobeLayer")
	if wl != null and is_instance_valid(wl):
		wl.queue_free()
		get_tree().paused = false
		return true
	for mname in ["TomeMenu", "CampfireMenu", "NpcDialogMenu", "QuestBoardMenu", "RpgMenu", "InventoryMenu", "SkillTreeMenu"]:
		var m = world.get_node_or_null(mname)
		if m != null and "visible" in m and m.visible:
			if m.has_method("close_menu"):
				m.close_menu()
			else:
				m.visible = false
				get_tree().paused = false
			return true
	return false


func _input(event: InputEvent) -> void:
	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if not is_esc and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE):
			is_esc = true
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		if is_esc:
			focus_owner.release_focus()
			get_viewport().set_input_as_handled()
		return
	if is_esc:
		var world_node := get_parent()
		if world_node != null:
			var gom := world_node.get_node_or_null("GameOverMenu")
			if gom != null and "visible" in gom and bool(gom.visible):
				return
		if _settings_menu != null and _settings_menu.has_method("is_rebinding") and _settings_menu.is_rebinding():
			return
		if _settings_menu != null and _settings_menu.visible:
			_settings_menu.close_menu()
			get_viewport().set_input_as_handled()
			return
		if _close_topmost_modal():
			get_viewport().set_input_as_handled()
			return
		if _settings_menu != null:
			_settings_menu.open_menu()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("toggle_legend"):
		_legend_panel.visible = not _legend_panel.visible
		SfxPlayer.play(self, "click", 0.03)
	if event.is_action_pressed("attack") or event.is_action_pressed("heavy_attack") or event.is_action_pressed("dodge") or event.is_action_pressed("block"):
		_action_reveal_timer = 4.0
	if event.is_action_pressed("skill_1") or event.is_action_pressed("skill_2") or event.is_action_pressed("skill_3") or event.is_action_pressed("use_flask"):
		_action_reveal_timer = 4.0
		_skill_bar_reveal_timer = 3.2


func _process(delta: float) -> void:
	_refresh_skill_bar()
	var redraw_bars: bool = false
	if _hp_trail_ratio > _hp_target_ratio + 0.001:
		_hp_trail_ratio = lerpf(_hp_trail_ratio, _hp_target_ratio, minf(1.0, delta * 5.0))
		redraw_bars = true
	elif _hp_trail_ratio != _hp_target_ratio:
		_hp_trail_ratio = _hp_target_ratio
		redraw_bars = true
	var low_hp_active: bool = _hp_target_ratio < 0.50 and _hp_target_ratio > 0.0
	if low_hp_active:
		_low_hp_pulse_t += delta
		_low_hp_was_active = true
		if _low_hp_overlay != null:
			_low_hp_overlay.queue_redraw()
		if _hp_target_ratio < 0.30:
			redraw_bars = true
	elif _low_hp_was_active:
		_low_hp_was_active = false
		if _low_hp_overlay != null:
			_low_hp_overlay.queue_redraw()
	if redraw_bars and _bars_canvas != null:
		_bars_canvas.queue_redraw()
	if _obj_bar_visible and _obj_bar_canvas != null:
		if _obj_bar_trail > _obj_bar_ratio + 0.001:
			_obj_bar_trail = lerpf(_obj_bar_trail, _obj_bar_ratio, minf(1.0, delta * 4.5))
			_obj_bar_canvas.queue_redraw()
		elif _obj_bar_trail != _obj_bar_ratio:
			_obj_bar_trail = _obj_bar_ratio
			_obj_bar_canvas.queue_redraw()
	_exit_arrows_t += delta
	if _exit_arrows_overlay != null:
		_exit_arrows_overlay.queue_redraw()
	_update_companion_dialog_toast(delta)
	_update_npc_callout_toast(delta)
	_update_combat_hud_visibility(delta)


func show_toast(msg: String, color: Color = Color(1.0, 0.94, 0.62, 1.0)) -> void:
	if _toast_box == null:
		return
	if _toast_box.get_child_count() >= 4:
		_toast_box.get_child(0).queue_free()
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(pill)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.10, 0.92)
	sb.border_color = Color(0.54, 0.44, 0.26, 0.94)
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 2
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	pill.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = msg
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	pill.modulate.a = 0.0
	_toast_box.add_child(pill)

	var tw := create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.14)
	tw.tween_interval(2.1)
	tw.tween_property(pill, "modulate:a", 0.0, 0.45)
	tw.finished.connect(pill.queue_free)


func show_biome_banner(region_name: String) -> void:
	_wave_label.text = region_name.to_upper()
	if _minimap_biome_lbl != null:
		var short_name := region_name.to_upper()
		if short_name.length() > 36:
			short_name = short_name.substr(0, 36)
		_minimap_biome_lbl.text = short_name
	_biome_banner.text = region_name.to_upper()
	_biome_banner.visible = true
	_biome_banner.modulate.a = 1.0
	if _biome_tween != null and _biome_tween.is_running():
		_biome_tween.kill()
	_biome_tween = create_tween()
	_biome_tween.tween_interval(1.6)
	_biome_tween.tween_property(_biome_banner, "modulate:a", 0.0, 0.7)
	_biome_tween.finished.connect(func() -> void: _biome_banner.visible = false)

	if _crypt_vignette != null:
		var target_a := 0.24 if region_name == "Sunken Crypt" else 0.0
		var vtw := create_tween()
		vtw.tween_property(_crypt_vignette, "color:a", target_a, 0.6)


func update_boss_bar(boss_name: String, current_hp: int, max_hp: int, visible_flag: bool) -> void:
	if _boss_panel != null:
		_boss_panel.visible = false
	var title_str: String = boss_name.to_upper()
	if visible_flag and title_str != "" and not title_str.begins_with("DEFEAT:") and not title_str.begins_with("PROTECT:"):
		title_str = "DEFEAT: " + title_str
	update_objective_bar(title_str, current_hp, max_hp, visible_flag, "boss")


func update_objective_bar(title: String, current_hp: int, max_hp: int, visible_flag: bool, mode: String = "boss") -> void:
	_obj_bar_visible = visible_flag
	if _obj_bar_root != null:
		_obj_bar_root.visible = visible_flag
	if not visible_flag:
		return
	var new_ratio: float = clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	if _obj_bar_title != title.to_upper() or _obj_bar_mode != mode or new_ratio > _obj_bar_trail:
		_obj_bar_trail = new_ratio
	_obj_bar_title = title.to_upper()
	_obj_bar_mode = mode
	_obj_bar_ratio = new_ratio
	if _obj_bar_canvas != null:
		_obj_bar_canvas.queue_redraw()


func _bind_scene_nodes() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_hero = players[0]
		var hc = _hero.get_node_or_null("HealthComponent")
		if hc != null:
			hc.health_changed.connect(_on_hero_hp_changed)
			_on_hero_hp_changed(hc.current_hp, hc.max_hp)
		if _hero.has_signal("stamina_changed"):
			_hero.stamina_changed.connect(_on_hero_stamina_changed)
		if "current_stamina" in _hero and "max_stamina" in _hero:
			_on_hero_stamina_changed(_hero.current_stamina, _hero.max_stamina)
		if _hero.has_signal("mana_changed"):
			_hero.mana_changed.connect(_on_hero_mana_changed)
		if "current_mana" in _hero and "max_mana" in _hero:
			_on_hero_mana_changed(_hero.current_mana, _hero.max_mana)
		if _hero.has_signal("flasks_changed"):
			_hero.flasks_changed.connect(_on_hero_flasks_changed)
		if _hero.has_signal("skill_used"):
			_hero.skill_used.connect(_on_hero_skill_used)
		if "current_flasks" in _hero and "max_flasks" in _hero:
			_on_hero_flasks_changed(_hero.current_flasks, _hero.max_flasks)

	var world := get_parent()
	if world != null:
		var wm = world.get_node_or_null("WaveManager")
		if wm != null and wm.has_signal("wave_changed"):
			wm.wave_changed.connect(_on_wave_changed)

		_party_manager = world.get_node_or_null("PartyManager")
		if _party_manager != null:
			if _party_manager.has_signal("party_updated"):
				_party_manager.party_updated.connect(_on_party_updated)
			if _party_manager.has_signal("command_mode_changed"):
				_party_manager.command_mode_changed.connect(_on_ai_mode_changed)
			if _party_manager.has_method("get_command_label"):
				_on_ai_mode_changed(_party_manager.get_command_label())
			_on_party_updated()

		_prog_manager = world.get_node_or_null("ProgressionManager")
		if _prog_manager != null and _prog_manager.has_signal("progression_changed"):
			_prog_manager.progression_changed.connect(_on_progression_changed)
			_on_progression_changed()

		_inv_manager = world.get_node_or_null("InventoryManager")
		if _inv_manager != null and _inv_manager.has_signal("inventory_changed"):
			_inv_manager.inventory_changed.connect(_on_progression_changed)
		_on_progression_changed()
		_quest_manager = world.get_node_or_null("QuestManager")
		if _quest_manager != null:
			if _quest_manager.has_signal("quests_changed"):
				_quest_manager.quests_changed.connect(_refresh_quest_tracker)
			if _quest_manager.has_signal("quest_notification"):
				_quest_manager.quest_notification.connect(show_toast)
			_refresh_quest_tracker()

		if _minimap_ctrl != null and _minimap_ctrl.has_method("bind"):
			_minimap_ctrl.bind(world as Node2D, _hero as Node2D, _quest_manager)

	_apply_settings()


func _refresh_quest_tracker() -> void:
	# Missions live in the Tome's Quests [J] tab instead of cluttering the top of the HUD
	if _tracker_panel != null:
		_tracker_panel.visible = false


func _refresh_skill_bar() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	if not ("equipped_skills" in _hero and "skill_cooldowns" in _hero):
		return
	if "equipped_weapon_id" in _hero:
		var wcfg: Dictionary = ItemData.get_item(_hero.equipped_weapon_id)
		var wname: String = String(wcfg.get("name", "WEAPON")).to_upper()
		var wrarity: int = ItemData.get_item_rarity(_hero.equipped_weapon_id)
		var wcol: Color = ItemData.get_rarity_color(wrarity)
		if wname != _weapon_title_text or wcol != _weapon_title_col:
			_weapon_title_text = wname
			_weapon_title_col = wcol
			if _bars_canvas != null:
				_bars_canvas.queue_redraw()

	for i in range(mini(_skill_medallions.size(), _hero.equipped_skills.size())):
		var skill_id: String = _hero.equipped_skills[i]
		var cfg: Dictionary = ItemData.get_active_skill(skill_id)
		var med = _skill_medallions[i]
		med.skill_id = skill_id
		if cfg.is_empty():
			continue
		var ipath: String = String(cfg.get("icon", ""))
		var tex: Texture2D = TextureLoader.load_tex(ipath) if ipath != "" else null
		var cd: float = _hero.skill_cooldowns[i]
		var max_cd: float = maxf(0.1, float(cfg.get("cooldown", 3.0)))
		if cd > 0.05:
			med.set_state(tex, clampf(cd / max_cd, 0.0, 1.0), "%.0f" % ceilf(cd), false)
		else:
			var has_mp: bool = _hero.current_mana >= float(cfg.get("mana", 0.0))
			var has_st: bool = _hero.current_stamina >= float(cfg.get("stamina", 0.0))
			med.set_state(tex, 0.0, "", has_mp and has_st)


func _on_medallion_hovered(med) -> void:
	_hovered_medallion = med
	if _skill_tooltip_panel == null:
		return
	if bool(med.is_flask):
		_skill_tooltip_title.text = "[R] CRIMSON FLASK (%d)" % _current_flask_count
		_skill_tooltip_meta.text = "RESTORES 55% MAX HP  •  REFILLS AT WAYSTONES"
		_skill_tooltip_desc.text = "Drink a restorative draught mid-fight to recover lost health."
		_skill_tooltip_panel.visible = true
		_fit_skill_tooltip()
		return
	var sid: String = String(med.skill_id)
	var cfg: Dictionary = ItemData.get_active_skill(sid)
	if cfg.is_empty():
		_skill_tooltip_panel.visible = false
		return
	var sname: String = String(cfg.get("name", "SKILL")).to_upper()
	var cd_s: float = float(cfg.get("cooldown", 3.0))
	var st_c: int = int(cfg.get("stamina", 0))
	var mp_c: int = int(cfg.get("mana", 0))
	var cost_parts: Array[String] = ["CD %.1fs" % cd_s]
	if st_c > 0:
		cost_parts.append("%d STAM" % st_c)
	if mp_c > 0:
		cost_parts.append("%d MANA" % mp_c)
	_skill_tooltip_title.text = "[%s] %s" % [String(med.key_text), sname]
	_skill_tooltip_meta.text = "  •  ".join(cost_parts)
	_skill_tooltip_desc.text = String(cfg.get("desc", "Channel your equipped combat art."))
	_skill_tooltip_panel.visible = true
	_fit_skill_tooltip()


func _on_medallion_unhovered(med) -> void:
	if _hovered_medallion == med:
		_hovered_medallion = null
		if _skill_tooltip_panel != null:
			_skill_tooltip_panel.visible = false


func _on_party_updated() -> void:
	_slot_companions = [null, null, null]
	for i in range(_comp_labels.size()):
		_comp_labels[i].visible = false

	if _party_manager == null or not ("active_companions" in _party_manager):
		return

	var comps: Array = _party_manager.active_companions
	for i in range(mini(comps.size(), _comp_labels.size())):
		var comp = comps[i]
		if not is_instance_valid(comp):
			continue
		_slot_companions[i] = comp
		_comp_labels[i].visible = true

		var chc = comp.get_node_or_null("HealthComponent")
		if chc != null:
			var cb_hp := _on_companion_hp_changed.bind(i)
			if not chc.health_changed.is_connected(cb_hp):
				chc.health_changed.connect(cb_hp)
		if comp.has_signal("downed_state_changed"):
			var cb_down := _on_companion_downed_changed.bind(i)
			if not comp.downed_state_changed.is_connected(cb_down):
				comp.downed_state_changed.connect(cb_down)
		_refresh_companion_row(i)


func _refresh_companion_row(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _comp_labels.size():
		return
	var comp = _slot_companions[slot_idx]
	var label := _comp_labels[slot_idx]
	if comp == null or not is_instance_valid(comp):
		label.visible = false
		return

	var m_name: String = comp.member_name if "member_name" in comp else "ALLY"
	var voc: String = comp.get_vocation_label() if comp.has_method("get_vocation_label") else "PWN"

	if comp.has_method("is_down") and comp.is_down():
		label.text = "%s DOWN![E]" % m_name
		label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35, 1.0))
		return

	var chc = comp.get_node_or_null("HealthComponent")
	if chc != null and chc.max_hp > 0:
		var pct := int(roundf(100.0 * float(chc.current_hp) / float(chc.max_hp)))
		label.text = "%s %s %d%%" % [m_name, voc.substr(0, 3), pct]
	else:
		label.text = "%s %s" % [m_name, voc.substr(0, 3)]
	label.remove_theme_color_override("font_color")


func _on_hero_hp_changed(current_hp: int, max_hp: int) -> void:
	if _last_hp_val >= 0 and current_hp != _last_hp_val:
		_action_reveal_timer = 4.0
	_last_hp_val = current_hp
	if max_hp > 0:
		_hp_target_ratio = clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		if _hp_target_ratio > _hp_trail_ratio:
			_hp_trail_ratio = _hp_target_ratio
		if _bars_canvas != null:
			_bars_canvas.queue_redraw()
		if _low_hp_overlay != null:
			_low_hp_overlay.queue_redraw()


func _on_hero_stamina_changed(current_stamina: float, max_stamina: float) -> void:
	if max_stamina > 0.0:
		var ratio: float = clampf(current_stamina / max_stamina, 0.0, 1.0)
		if ratio < 0.98:
			_action_reveal_timer = maxf(_action_reveal_timer, 3.0)
		_st_ratio = ratio
		if _bars_canvas != null:
			_bars_canvas.queue_redraw()


func _on_hero_mana_changed(current_mana: float, max_mana: float) -> void:
	if max_mana > 0.0:
		var ratio: float = clampf(current_mana / max_mana, 0.0, 1.0)
		if ratio < 0.98:
			_action_reveal_timer = maxf(_action_reveal_timer, 3.0)
		_mp_ratio = ratio
		if _bars_canvas != null:
			_bars_canvas.queue_redraw()


func _on_hero_flasks_changed(current_flasks: int, _max_flasks: int) -> void:
	_current_flask_count = current_flasks
	if _flask_medallion != null:
		_flask_medallion.set_state(_flask_tex, 0.0, "", current_flasks > 0, str(_current_flask_count))


func _on_companion_hp_changed(_current_hp: int, _max_hp: int, slot_idx: int) -> void:
	_refresh_companion_row(slot_idx)


func _on_companion_downed_changed(_is_down: bool, slot_idx: int) -> void:
	_refresh_companion_row(slot_idx)


func _on_ai_mode_changed(mode_label: String) -> void:
	_ai_mode_label.text = "AI:%s" % mode_label


func _on_wave_changed(wave_num: int, remaining_enemies: int) -> void:
	_wave_label.text = "W%d | FOES:%d" % [wave_num, remaining_enemies]


func _on_progression_changed() -> void:
	_minimap_reveal_timer = maxf(_minimap_reveal_timer, 3.2)
	if _prog_manager == null:
		return
	var gold_val: int = int(_inv_manager.get_total_coins()) if (_inv_manager != null and _inv_manager.has_method("get_total_coins")) else int(_prog_manager.gold)
	var pts: int = int(_prog_manager.stat_points) + int(_prog_manager.skill_points)
	var badge := " +%d" % pts if pts > 0 else ""
	var txt := "LV%d%s | %dG" % [_prog_manager.level, badge, gold_val]
	_rpg_label.text = txt
	if _minimap_lv_lbl != null:
		_minimap_lv_lbl.text = "%d%s" % [_prog_manager.level, badge]
	if _minimap_gold_lbl != null:
		_minimap_gold_lbl.text = "%d" % gold_val
	if _minimap_ore_lbl != null:
		_minimap_ore_lbl.text = str(int(_prog_manager.resources.get("iron_ore", 0)))
	if _minimap_aeth_lbl != null:
		_minimap_aeth_lbl.text = str(int(_prog_manager.resources.get("ember_shard", 0)))


func _on_hero_skill_used(_slot_idx: int) -> void:
	_skill_bar_reveal_timer = 3.2
	_action_reveal_timer = 4.0


func _fit_skill_tooltip() -> void:
	if _skill_tooltip_panel == null:
		return
	_skill_tooltip_panel.size = Vector2(136.0, 0.0)
	_skill_tooltip_panel.reset_size()
	var h: float = maxf(32.0, _skill_tooltip_panel.get_combined_minimum_size().y)
	_skill_tooltip_panel.offset_left = -142.0
	_skill_tooltip_panel.offset_right = -6.0
	_skill_tooltip_panel.offset_bottom = -34.0
	_skill_tooltip_panel.offset_top = -34.0 - h


func set_room_status(room_title: String, status_text: String, is_cleared: bool) -> void:
	_minimap_reveal_timer = maxf(_minimap_reveal_timer, 3.8)
	if _minimap_biome_lbl != null and room_title != "":
		var short_name := room_title.to_upper()
		if short_name.length() > 30:
			short_name = short_name.substr(0, 30)
		_minimap_biome_lbl.text = short_name
	if _minimap_status_lbl != null:
		if status_text == "":
			_minimap_status_lbl.visible = false
		else:
			_minimap_status_lbl.text = status_text.to_upper()
			_minimap_status_lbl.add_theme_color_override("font_color", Color(0.42, 0.98, 0.62, 0.98) if is_cleared else Color(1.0, 0.44, 0.36, 0.96))
			_minimap_status_lbl.visible = true


func _update_combat_hud_visibility(delta: float) -> void:
	if _skill_bar_reveal_timer > 0.0:
		_skill_bar_reveal_timer = maxf(0.0, _skill_bar_reveal_timer - delta)
	if _action_reveal_timer > 0.0:
		_action_reveal_timer = maxf(0.0, _action_reveal_timer - delta)
	if _minimap_reveal_timer > 0.0:
		_minimap_reveal_timer = maxf(0.0, _minimap_reveal_timer - delta)
	var in_run := false
	var in_active_combat := false
	var world := get_parent()
	if world != null:
		var drm = world.get_node_or_null("DungeonRunManager")
		if drm != null and bool(drm.is_in_run):
			in_run = true
			if drm.has_method("is_room_cleared"):
				in_active_combat = not bool(drm.is_room_cleared())
	if _minimap_ctrl != null:
		_minimap_ctrl.visible = in_run
	_in_combat_hud_hidden = in_active_combat
	var aux_target: float = 0.0 if in_active_combat else 0.86
	var fade_spd: float = minf(1.0, delta * 5.5)
	if _minimap_root != null:
		var hover_minimap: bool = false
		var vp: Viewport = get_viewport()
		if vp != null:
			var mpos: Vector2 = vp.get_mouse_position()
			var vsz: Vector2 = vp.get_visible_rect().size
			var ui_s: float = clampf(GameSettings.ui_scale, GameSettings.UI_SCALE_MIN, GameSettings.UI_SCALE_MAX)
			hover_minimap = Rect2(0.0, vsz.y - 102.0 * ui_s, 204.0 * ui_s, 102.0 * ui_s).has_point(mpos)
		var minimap_target: float = 0.92 if hover_minimap else (0.86 if (not in_active_combat and _minimap_reveal_timer > 0.0) else 0.0)
		_minimap_root.modulate.a = lerpf(_minimap_root.modulate.a, minimap_target, fade_spd)
	if _tracker_panel != null and _tracker_panel.visible:
		_tracker_panel.modulate.a = lerpf(_tracker_panel.modulate.a, aux_target, fade_spd)
	# Health/Stamina/Mana are persistent during active combat rooms; fade out once room is cleared until you act
	var show_bars: bool = in_active_combat or (_action_reveal_timer > 0.0)
	if _bars_root != null:
		var bar_target: float = 0.92 if show_bars else 0.0
		_bars_root.modulate.a = lerpf(_bars_root.modulate.a, bar_target, fade_spd)
	# Skills appear when you use a skill (or while cooling down / hovered) and fade away afterward
	var any_cd: bool = false
	if _hero != null and is_instance_valid(_hero) and "skill_cooldowns" in _hero:
		for cd_v in _hero.skill_cooldowns:
			if float(cd_v) > 0.05:
				any_cd = true
				break
	var show_skills: bool = (_skill_bar_reveal_timer > 0.0) or any_cd or (_hovered_medallion != null)
	var skill_target: float = 0.90 if show_skills else 0.0
	if _cross_root != null:
		_cross_root.modulate.a = lerpf(_cross_root.modulate.a, skill_target, fade_spd)


func _build_companion_dialog_toast() -> void:
	_comp_dlg_deck = Control.new()
	_comp_dlg_deck.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_comp_dlg_deck.offset_left = -160.0
	_comp_dlg_deck.offset_right = -10.0
	_comp_dlg_deck.offset_top = -24.0
	_comp_dlg_deck.offset_bottom = 24.0
	_comp_dlg_deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comp_dlg_deck.visible = false
	add_child(_comp_dlg_deck)

	var toast_sb: StyleBox = UiTheme.get_parchment_dialog_style().duplicate()
	toast_sb.content_margin_left = 6.0
	toast_sb.content_margin_right = 7.0
	toast_sb.content_margin_top = 4.0
	toast_sb.content_margin_bottom = 4.0

	# 2 peeking parchment back-cards behind the active card when multiple companions speak
	_comp_dlg_back_cards.clear()
	for b_idx in range(2):
		var back_card := PanelContainer.new()
		back_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back_card.visible = false
		UiTheme.apply_to_control(back_card)
		back_card.add_theme_stylebox_override("panel", toast_sb)
		back_card.modulate = Color(0.72, 0.68, 0.62, 0.82) if b_idx == 0 else Color(0.85, 0.82, 0.76, 0.88)
		_comp_dlg_deck.add_child(back_card)
		_comp_dlg_back_cards.append(back_card)

	_comp_dlg_panel = PanelContainer.new()
	_comp_dlg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_comp_dlg_panel)
	_comp_dlg_panel.add_theme_stylebox_override("panel", toast_sb)
	_comp_dlg_deck.add_child(_comp_dlg_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comp_dlg_panel.add_child(hb)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(18, 18)
	p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pf_sb: StyleBox = UiTheme.get_slate_frame_style().duplicate()
	pf_sb.content_margin_left = 1.0
	pf_sb.content_margin_right = 1.0
	pf_sb.content_margin_top = 1.0
	pf_sb.content_margin_bottom = 1.0
	p_frame.add_theme_stylebox_override("panel", pf_sb)
	hb.add_child(p_frame)

	_comp_dlg_portrait = TextureRect.new()
	_comp_dlg_portrait.custom_minimum_size = Vector2(14, 14)
	_comp_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_comp_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_comp_dlg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_comp_dlg_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_frame.add_child(_comp_dlg_portrait)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	_comp_dlg_name = Label.new()
	_comp_dlg_name.add_theme_font_size_override("font_size", 4)
	_comp_dlg_name.add_theme_color_override("font_color", Color(0.42, 0.14, 0.10, 1.0))
	_comp_dlg_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_comp_dlg_name)

	_comp_dlg_text = Label.new()
	_comp_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comp_dlg_text.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_comp_dlg_text.add_theme_font_override("font", UiTheme.get_readable_dialogue_font())
	_comp_dlg_text.add_theme_font_size_override("font_size", 5)
	_comp_dlg_text.add_theme_constant_override("line_spacing", 2)
	_comp_dlg_text.add_theme_color_override("font_color", Color(0.20, 0.13, 0.08, 0.93))
	_comp_dlg_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_comp_dlg_text)


func _layout_comp_dlg_cards(w: float, h: float) -> void:
	_comp_dlg_width = w
	_comp_dlg_height = h
	if _comp_dlg_deck != null:
		_comp_dlg_deck.offset_top = -h * 0.5 - 26.0
		_comp_dlg_deck.offset_bottom = h * 0.5 - 16.0
	if _comp_dlg_panel != null:
		_comp_dlg_panel.position = Vector2.ZERO
		_comp_dlg_panel.size = Vector2(w, h)
		_comp_dlg_panel.pivot_offset = Vector2(w * 0.5, h * 0.5)
	var q_count: int = _comp_dlg_queue.size()
	if _comp_dlg_back_cards.size() >= 2:
		var deep_card: PanelContainer = _comp_dlg_back_cards[0]
		var near_card: PanelContainer = _comp_dlg_back_cards[1]
		deep_card.visible = q_count >= 2
		deep_card.position = Vector2(5.0, 4.0)
		deep_card.size = Vector2(w, h)
		deep_card.pivot_offset = Vector2(w * 0.5, h * 0.5)
		deep_card.rotation = 0.04
		near_card.visible = q_count >= 1
		near_card.position = Vector2(2.5, 2.0)
		near_card.size = Vector2(w, h)
		near_card.pivot_offset = Vector2(w * 0.5, h * 0.5)
		near_card.rotation = 0.02


func _apply_comp_dlg_entry(entry: Dictionary) -> void:
	var comp_name: String = String(entry.get("name", "ALLY"))
	var portrait_tex: Texture2D = entry.get("portrait", null) as Texture2D
	var line: String = String(entry.get("line", ""))
	var tint_col: Color = entry.get("tint", Color(0.42, 0.14, 0.10, 1.0))
	_comp_dlg_current_speaker = comp_name
	_comp_dlg_name.text = comp_name.to_upper()
	var ink_col: Color = tint_col
	if ink_col.get_luminance() > 0.42:
		ink_col = Color(ink_col.r * 0.42, ink_col.g * 0.34, ink_col.b * 0.36, 1.0)
	_comp_dlg_name.add_theme_color_override("font_color", ink_col)
	_comp_dlg_portrait.texture = portrait_tex
	_comp_dlg_full_text = line
	_comp_dlg_text.text = line
	_comp_dlg_text.visible_characters = 0
	_comp_dlg_char_f = 0.0
	_comp_dlg_last_char = 0
	_comp_dlg_hold_t = 1.8 if not _comp_dlg_queue.is_empty() else 2.5
	var max_chars: int = maxi(comp_name.length(), line.length())
	var w: float = clampf(40.0 + float(max_chars) * 3.1, 86.0, 122.0)
	var h: float = 28.0 if line.length() <= 24 else 36.0
	_layout_comp_dlg_cards(w, h)


func show_companion_dialogue(comp_name: String, portrait_tex: Texture2D, line: String, tint_col: Color = Color(0.42, 0.14, 0.10, 1.0)) -> void:
	if _comp_dlg_panel == null or _comp_dlg_deck == null:
		return
	var entry := {
		"name": comp_name,
		"portrait": portrait_tex,
		"line": line,
		"tint": tint_col,
	}
	if _comp_dlg_active:
		if _comp_dlg_current_speaker == comp_name and _comp_dlg_full_text == line:
			return
		for q in _comp_dlg_queue:
			if String(q.get("name", "")) == comp_name and String(q.get("line", "")) == line:
				return
		if _comp_dlg_queue.size() < 4:
			_comp_dlg_queue.append(entry)
			_comp_dlg_hold_t = minf(_comp_dlg_hold_t, 1.8)
			_layout_comp_dlg_cards(_comp_dlg_width, _comp_dlg_height)
		return

	_comp_dlg_active = true
	_comp_dlg_flipping = false
	_apply_comp_dlg_entry(entry)
	if _comp_dlg_tween != null and _comp_dlg_tween.is_running():
		_comp_dlg_tween.kill()
	_comp_dlg_deck.visible = true
	_comp_dlg_deck.modulate.a = 0.0
	_comp_dlg_deck.offset_left = -_comp_dlg_width - 22.0
	_comp_dlg_deck.offset_right = -22.0
	_comp_dlg_panel.position = Vector2.ZERO
	_comp_dlg_panel.scale = Vector2.ONE
	_comp_dlg_panel.rotation = -0.08
	_comp_dlg_panel.modulate.a = 1.0
	_comp_dlg_tween = create_tween().set_parallel(true)
	_comp_dlg_tween.tween_property(_comp_dlg_deck, "offset_left", 4.0, 0.34).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_comp_dlg_tween.tween_property(_comp_dlg_deck, "offset_right", 4.0 + _comp_dlg_width + 8.0, 0.34).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_comp_dlg_tween.tween_property(_comp_dlg_panel, "rotation", 0.0, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_comp_dlg_tween.tween_property(_comp_dlg_deck, "modulate:a", 0.88, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _flip_to_next_comp_dlg_card() -> void:
	if _comp_dlg_queue.is_empty():
		return
	_comp_dlg_flipping = true
	var next_entry: Dictionary = _comp_dlg_queue.pop_front()
	if _comp_dlg_tween != null and _comp_dlg_tween.is_running():
		_comp_dlg_tween.kill()
	SfxPlayer.play(self, "click", 0.06, -12.0)
	_comp_dlg_tween = create_tween()
	_comp_dlg_tween.set_parallel(true)
	_comp_dlg_tween.tween_property(_comp_dlg_panel, "position", Vector2(-32.0, -8.0), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_comp_dlg_tween.tween_property(_comp_dlg_panel, "rotation", -0.11, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_comp_dlg_tween.tween_property(_comp_dlg_panel, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_comp_dlg_tween.chain().tween_callback(func() -> void:
		_apply_comp_dlg_entry(next_entry)
		_comp_dlg_deck.offset_right = 6.0 + _comp_dlg_width + 12.0
		_comp_dlg_panel.position = Vector2(16.0, 10.0)
		_comp_dlg_panel.scale = Vector2.ONE
		_comp_dlg_panel.rotation = 0.07
		_comp_dlg_panel.modulate.a = 0.0
	)
	_comp_dlg_tween.chain().set_parallel(true)
	_comp_dlg_tween.tween_property(_comp_dlg_panel, "position", Vector2.ZERO, 0.28).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_comp_dlg_tween.tween_property(_comp_dlg_panel, "rotation", 0.0, 0.30).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_comp_dlg_tween.tween_property(_comp_dlg_panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_comp_dlg_tween.chain().tween_callback(func() -> void:
		_comp_dlg_flipping = false
	)


func _update_companion_dialog_toast(delta: float) -> void:
	if not _comp_dlg_active or _comp_dlg_panel == null or _comp_dlg_deck == null or _comp_dlg_flipping:
		return
	var total_len: int = _comp_dlg_full_text.length()
	if _comp_dlg_last_char < total_len:
		_comp_dlg_char_f += delta * 42.0
		var next_c: int = mini(total_len, int(_comp_dlg_char_f))
		if next_c > _comp_dlg_last_char:
			_comp_dlg_text.visible_characters = next_c
			if next_c % 3 == 1 and _comp_dlg_full_text.substr(next_c - 1, 1) != " ":
				SfxPlayer.play(self, "talk_blip", 0.08, -10.0)
			_comp_dlg_last_char = next_c
	else:
		_comp_dlg_hold_t -= delta
		if _comp_dlg_hold_t <= 0.0:
			if not _comp_dlg_queue.is_empty():
				_flip_to_next_comp_dlg_card()
				return
			_comp_dlg_active = false
			if _comp_dlg_tween != null and _comp_dlg_tween.is_running():
				_comp_dlg_tween.kill()
			_comp_dlg_tween = create_tween().set_parallel(true)
			_comp_dlg_tween.tween_property(_comp_dlg_deck, "offset_left", -_comp_dlg_width - 24.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_comp_dlg_tween.tween_property(_comp_dlg_deck, "offset_right", -24.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_comp_dlg_tween.tween_property(_comp_dlg_panel, "rotation", -0.09, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_comp_dlg_tween.tween_property(_comp_dlg_deck, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_comp_dlg_tween.finished.connect(func() -> void:
				if not _comp_dlg_active and _comp_dlg_deck != null:
					_comp_dlg_deck.visible = false
					_comp_dlg_panel.rotation = 0.0
					_comp_dlg_panel.position = Vector2.ZERO
			)


func _build_top_center_objective_bar() -> void:
	_obj_bar_root = Control.new()
	_obj_bar_root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_obj_bar_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_obj_bar_root.offset_left = -96.0
	_obj_bar_root.offset_right = 96.0
	_obj_bar_root.offset_top = 6.0
	_obj_bar_root.offset_bottom = 30.0
	_obj_bar_root.pivot_offset = Vector2(96.0, 0.0)
	_obj_bar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_bar_root.visible = false
	UiTheme.apply_to_control(_obj_bar_root)
	add_child(_obj_bar_root)

	_obj_bar_canvas = Control.new()
	_obj_bar_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_obj_bar_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_bar_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_obj_bar_canvas.draw.connect(_on_obj_bar_canvas_draw)
	_obj_bar_root.add_child(_obj_bar_canvas)


func _on_obj_bar_canvas_draw() -> void:
	if _obj_bar_canvas == null or not _obj_bar_visible:
		return
	var w: float = _obj_bar_canvas.size.x
	var h: float = _obj_bar_canvas.size.y
	if w <= 4.0 or h <= 4.0:
		return

	# Matching 32-bit weathered iron-and-brass frame (identical aesthetic to Hero's HP bar)
	_obj_bar_canvas.draw_rect(Rect2(1.0, 1.0, w, h), Color(0.02, 0.01, 0.03, 0.62))
	_obj_bar_canvas.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.07, 0.06, 0.09, 0.94))

	var iron_dark: Color = Color(0.14, 0.11, 0.10, 0.98)
	var brass_hi: Color = Color(0.64, 0.52, 0.30, 0.94)
	var brass_lo: Color = Color(0.34, 0.26, 0.16, 0.96)
	var rivet_col: Color = Color(0.86, 0.72, 0.42, 0.96)
	_obj_bar_canvas.draw_rect(Rect2(0.0, 0.0, w, h), iron_dark, false, 1.0)
	_obj_bar_canvas.draw_rect(Rect2(1.0, 1.0, w - 2.0, 1.0), brass_hi)
	_obj_bar_canvas.draw_rect(Rect2(1.0, 1.0, 1.0, h - 2.0), brass_hi)
	_obj_bar_canvas.draw_rect(Rect2(1.0, h - 2.0, w - 2.0, 1.0), brass_lo)
	_obj_bar_canvas.draw_rect(Rect2(w - 2.0, 1.0, 1.0, h - 2.0), brass_lo)

	_obj_bar_canvas.draw_rect(Rect2(1.0, 1.0, 2.0, 2.0), rivet_col)
	_obj_bar_canvas.draw_rect(Rect2(w - 3.0, 1.0, 2.0, 2.0), rivet_col)
	_obj_bar_canvas.draw_rect(Rect2(1.0, h - 3.0, 2.0, 2.0), rivet_col)
	_obj_bar_canvas.draw_rect(Rect2(w - 3.0, h - 3.0, 2.0, 2.0), rivet_col)

	var bar_x: float = 8.0
	var bar_w: float = w - 16.0
	var is_protect: bool = (_obj_bar_mode == "protect")
	var title_col: Color = Color(0.62, 0.95, 0.86, 0.98) if is_protect else Color(0.98, 0.78, 0.56, 0.98)
	var pfont: Font = UiTheme.get_pixel_font()
	if pfont != null and _obj_bar_title != "":
		_obj_bar_canvas.draw_string(pfont, Vector2(bar_x, 10.0), _obj_bar_title, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 5, Color(0.03, 0.02, 0.04, 0.96))
		_obj_bar_canvas.draw_string(pfont, Vector2(bar_x, 9.0), _obj_bar_title, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 5, title_col)

	_obj_bar_canvas.draw_rect(Rect2(6.0, 12.0, w - 12.0, 1.0), Color(0.28, 0.22, 0.16, 0.75))

	var hp_y: float = 14.0
	var hp_h: float = 5.0
	_obj_bar_canvas.draw_rect(Rect2(bar_x - 1.0, hp_y - 1.0, bar_w + 2.0, hp_h + 2.0), Color(0.04, 0.03, 0.04, 0.96))
	_obj_bar_canvas.draw_rect(Rect2(bar_x, hp_y, bar_w, hp_h), Color(0.06, 0.12, 0.09, 0.95) if is_protect else Color(0.14, 0.05, 0.06, 0.95))

	var trail_w: float = roundf(bar_w * clampf(_obj_bar_trail, 0.0, 1.0))
	if trail_w > 0.0:
		_obj_bar_canvas.draw_rect(Rect2(bar_x, hp_y, trail_w, hp_h), Color(0.84, 0.64, 0.26, 0.92))

	var hp_w: float = roundf(bar_w * clampf(_obj_bar_ratio, 0.0, 1.0))
	if hp_w > 0.0:
		var hi_c: Color = Color(0.92, 0.36, 0.32, 1.0)
		var mid_c: Color = Color(0.72, 0.15, 0.16, 1.0)
		var lo_c: Color = Color(0.42, 0.07, 0.09, 1.0)
		if is_protect:
			if _obj_bar_ratio > 0.50:
				hi_c = Color(0.56, 0.96, 0.72, 1.0)
				mid_c = Color(0.24, 0.78, 0.48, 1.0)
				lo_c = Color(0.12, 0.44, 0.26, 1.0)
			elif _obj_bar_ratio > 0.25:
				hi_c = Color(1.0, 0.86, 0.44, 1.0)
				mid_c = Color(0.88, 0.60, 0.16, 1.0)
				lo_c = Color(0.52, 0.32, 0.08, 1.0)
		_obj_bar_canvas.draw_rect(Rect2(bar_x, hp_y, hp_w, 1.0), hi_c)
		_obj_bar_canvas.draw_rect(Rect2(bar_x, hp_y + 1.0, hp_w, 3.0), mid_c)
		_obj_bar_canvas.draw_rect(Rect2(bar_x, hp_y + 4.0, hp_w, 1.0), lo_c)
		if hp_w >= 2.0 and _obj_bar_ratio < 0.99:
			_obj_bar_canvas.draw_rect(Rect2(bar_x + hp_w - 1.0, hp_y, 1.0, hp_h), Color(1.0, 0.92, 0.74, 0.92))

	for q in [0.25, 0.50, 0.75]:
		var tx: float = roundf(bar_x + bar_w * float(q))
		_obj_bar_canvas.draw_rect(Rect2(tx, hp_y, 1.0, hp_h), Color(0.05, 0.02, 0.03, 0.42))


func _build_npc_callout_toast() -> void:
	_npc_dlg_deck = Control.new()
	_npc_dlg_deck.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_npc_dlg_deck.offset_left = 10.0
	_npc_dlg_deck.offset_right = 160.0
	_npc_dlg_deck.offset_top = -24.0
	_npc_dlg_deck.offset_bottom = 24.0
	_npc_dlg_deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_npc_dlg_deck.visible = false
	add_child(_npc_dlg_deck)

	var toast_sb: StyleBox = UiTheme.get_parchment_dialog_style().duplicate()
	toast_sb.content_margin_left = 7.0
	toast_sb.content_margin_right = 6.0
	toast_sb.content_margin_top = 4.0
	toast_sb.content_margin_bottom = 4.0

	_npc_dlg_back_cards.clear()
	for b_idx in range(2):
		var back_card := PanelContainer.new()
		back_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back_card.visible = false
		UiTheme.apply_to_control(back_card)
		back_card.add_theme_stylebox_override("panel", toast_sb)
		back_card.modulate = Color(0.72, 0.68, 0.62, 0.82) if b_idx == 0 else Color(0.85, 0.82, 0.76, 0.88)
		_npc_dlg_deck.add_child(back_card)
		_npc_dlg_back_cards.append(back_card)

	_npc_dlg_panel = PanelContainer.new()
	_npc_dlg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_npc_dlg_panel)
	_npc_dlg_panel.add_theme_stylebox_override("panel", toast_sb)
	_npc_dlg_deck.add_child(_npc_dlg_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_npc_dlg_panel.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	_npc_dlg_name = Label.new()
	_npc_dlg_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_npc_dlg_name.add_theme_font_size_override("font_size", 4)
	_npc_dlg_name.add_theme_color_override("font_color", Color(0.18, 0.36, 0.44, 1.0))
	_npc_dlg_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_npc_dlg_name)

	_npc_dlg_text = Label.new()
	_npc_dlg_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_npc_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_dlg_text.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_npc_dlg_text.add_theme_font_override("font", UiTheme.get_readable_dialogue_font())
	_npc_dlg_text.add_theme_font_size_override("font_size", 5)
	_npc_dlg_text.add_theme_constant_override("line_spacing", 2)
	_npc_dlg_text.add_theme_color_override("font_color", Color(0.20, 0.13, 0.08, 0.93))
	_npc_dlg_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_npc_dlg_text)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(18, 18)
	p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pf_sb: StyleBox = UiTheme.get_slate_frame_style().duplicate()
	pf_sb.content_margin_left = 1.0
	pf_sb.content_margin_right = 1.0
	pf_sb.content_margin_top = 1.0
	pf_sb.content_margin_bottom = 1.0
	p_frame.add_theme_stylebox_override("panel", pf_sb)
	hb.add_child(p_frame)

	_npc_dlg_portrait = TextureRect.new()
	_npc_dlg_portrait.custom_minimum_size = Vector2(14, 14)
	_npc_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_npc_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_npc_dlg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_npc_dlg_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_frame.add_child(_npc_dlg_portrait)


func _layout_npc_dlg_cards(w: float, h: float) -> void:
	_npc_dlg_width = w
	_npc_dlg_height = h
	if _npc_dlg_deck != null:
		_npc_dlg_deck.offset_top = -h * 0.5 - 26.0
		_npc_dlg_deck.offset_bottom = h * 0.5 - 16.0
	if _npc_dlg_panel != null:
		_npc_dlg_panel.position = Vector2(6.0, 0.0)
		_npc_dlg_panel.size = Vector2(w, h)
		_npc_dlg_panel.pivot_offset = Vector2(w * 0.5, h * 0.5)
	var q_count: int = _npc_dlg_queue.size()
	if _npc_dlg_back_cards.size() >= 2:
		var deep_card: PanelContainer = _npc_dlg_back_cards[0]
		var near_card: PanelContainer = _npc_dlg_back_cards[1]
		deep_card.visible = q_count >= 2
		deep_card.position = Vector2(1.0, 4.0)
		deep_card.size = Vector2(w, h)
		deep_card.pivot_offset = Vector2(w * 0.5, h * 0.5)
		deep_card.rotation = -0.04
		near_card.visible = q_count >= 1
		near_card.position = Vector2(3.5, 2.0)
		near_card.size = Vector2(w, h)
		near_card.pivot_offset = Vector2(w * 0.5, h * 0.5)
		near_card.rotation = -0.02


func _apply_npc_dlg_entry(entry: Dictionary) -> void:
	var npc_name: String = String(entry.get("name", "WARD"))
	var portrait_tex: Texture2D = entry.get("portrait", null) as Texture2D
	var line: String = String(entry.get("line", ""))
	var tint_col: Color = entry.get("tint", Color(0.24, 0.56, 0.68, 1.0))
	_npc_dlg_current_speaker = npc_name
	_npc_dlg_name.text = npc_name.to_upper()
	var ink_col: Color = tint_col
	if ink_col.get_luminance() > 0.42:
		ink_col = Color(ink_col.r * 0.42, ink_col.g * 0.34, ink_col.b * 0.36, 1.0)
	_npc_dlg_name.add_theme_color_override("font_color", ink_col)
	_npc_dlg_portrait.texture = portrait_tex
	_npc_dlg_full_text = line
	_npc_dlg_text.text = line
	_npc_dlg_text.visible_characters = 0
	_npc_dlg_char_f = 0.0
	_npc_dlg_last_char = 0
	_npc_dlg_hold_t = 1.8 if not _npc_dlg_queue.is_empty() else 2.5
	var max_chars: int = maxi(npc_name.length(), line.length())
	var w: float = clampf(40.0 + float(max_chars) * 3.1, 86.0, 122.0)
	var h: float = 28.0 if line.length() <= 24 else 36.0
	_layout_npc_dlg_cards(w, h)


func show_npc_callout(npc_name: String, portrait_tex: Texture2D, line: String, tint_col: Color = Color(0.24, 0.56, 0.68, 1.0)) -> void:
	if _npc_dlg_panel == null or _npc_dlg_deck == null:
		return
	var entry := {
		"name": npc_name,
		"portrait": portrait_tex,
		"line": line,
		"tint": tint_col,
	}
	if _npc_dlg_active:
		if _npc_dlg_current_speaker == npc_name and _npc_dlg_full_text == line:
			return
		for q in _npc_dlg_queue:
			if String(q.get("name", "")) == npc_name and String(q.get("line", "")) == line:
				return
		if _npc_dlg_queue.size() < 4:
			_npc_dlg_queue.append(entry)
			_npc_dlg_hold_t = minf(_npc_dlg_hold_t, 1.8)
			_layout_npc_dlg_cards(_npc_dlg_width, _npc_dlg_height)
		return

	_npc_dlg_active = true
	_npc_dlg_flipping = false
	_apply_npc_dlg_entry(entry)
	if _npc_dlg_tween != null and _npc_dlg_tween.is_running():
		_npc_dlg_tween.kill()
	_npc_dlg_deck.visible = true
	_npc_dlg_deck.modulate.a = 0.0
	_npc_dlg_deck.offset_left = 22.0
	_npc_dlg_deck.offset_right = _npc_dlg_width + 34.0
	_npc_dlg_panel.position = Vector2(8.0, 0.0)
	_npc_dlg_panel.scale = Vector2.ONE
	_npc_dlg_panel.rotation = 0.08
	_npc_dlg_panel.modulate.a = 1.0
	_npc_dlg_tween = create_tween().set_parallel(true)
	_npc_dlg_tween.tween_property(_npc_dlg_deck, "offset_left", -(_npc_dlg_width + 10.0), 0.34).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_npc_dlg_tween.tween_property(_npc_dlg_deck, "offset_right", -4.0, 0.34).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_npc_dlg_tween.tween_property(_npc_dlg_panel, "rotation", 0.0, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_npc_dlg_tween.tween_property(_npc_dlg_deck, "modulate:a", 0.88, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _flip_to_next_npc_dlg_card() -> void:
	if _npc_dlg_queue.is_empty():
		return
	_npc_dlg_flipping = true
	var next_entry: Dictionary = _npc_dlg_queue.pop_front()
	if _npc_dlg_tween != null and _npc_dlg_tween.is_running():
		_npc_dlg_tween.kill()
	SfxPlayer.play(self, "click", 0.06, -12.0)
	_npc_dlg_tween = create_tween()
	_npc_dlg_tween.set_parallel(true)
	_npc_dlg_tween.tween_property(_npc_dlg_panel, "position", Vector2(40.0, -8.0), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_npc_dlg_tween.tween_property(_npc_dlg_panel, "rotation", 0.11, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_npc_dlg_tween.tween_property(_npc_dlg_panel, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_npc_dlg_tween.chain().tween_callback(func() -> void:
		_apply_npc_dlg_entry(next_entry)
		_npc_dlg_deck.offset_left = -(_npc_dlg_width + 14.0)
		_npc_dlg_panel.position = Vector2(-8.0, 10.0)
		_npc_dlg_panel.scale = Vector2.ONE
		_npc_dlg_panel.rotation = -0.07
		_npc_dlg_panel.modulate.a = 0.0
	)
	_npc_dlg_tween.chain().set_parallel(true)
	_npc_dlg_tween.tween_property(_npc_dlg_panel, "position", Vector2(8.0, 0.0), 0.28).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_npc_dlg_tween.tween_property(_npc_dlg_panel, "rotation", 0.0, 0.30).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_npc_dlg_tween.tween_property(_npc_dlg_panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_npc_dlg_tween.chain().tween_callback(func() -> void:
		_npc_dlg_flipping = false
	)


func _update_npc_callout_toast(delta: float) -> void:
	if not _npc_dlg_active or _npc_dlg_panel == null or _npc_dlg_deck == null or _npc_dlg_flipping:
		return
	var total_len: int = _npc_dlg_full_text.length()
	if _npc_dlg_last_char < total_len:
		_npc_dlg_char_f += delta * 42.0
		var next_c: int = mini(total_len, int(_npc_dlg_char_f))
		if next_c > _npc_dlg_last_char:
			_npc_dlg_text.visible_characters = next_c
			if next_c % 3 == 1 and _npc_dlg_full_text.substr(next_c - 1, 1) != " ":
				SfxPlayer.play(self, "talk_blip", 0.08, -10.0)
			_npc_dlg_last_char = next_c
	else:
		_npc_dlg_hold_t -= delta
		if _npc_dlg_hold_t <= 0.0:
			if not _npc_dlg_queue.is_empty():
				_flip_to_next_npc_dlg_card()
				return
			_npc_dlg_active = false
			if _npc_dlg_tween != null and _npc_dlg_tween.is_running():
				_npc_dlg_tween.kill()
			_npc_dlg_tween = create_tween().set_parallel(true)
			_npc_dlg_tween.tween_property(_npc_dlg_deck, "offset_left", 24.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_npc_dlg_tween.tween_property(_npc_dlg_deck, "offset_right", _npc_dlg_width + 36.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_npc_dlg_tween.tween_property(_npc_dlg_panel, "rotation", 0.09, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_npc_dlg_tween.tween_property(_npc_dlg_deck, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_npc_dlg_tween.finished.connect(func() -> void:
				if not _npc_dlg_active and _npc_dlg_deck != null:
					_npc_dlg_deck.visible = false
					_npc_dlg_panel.rotation = 0.0
					_npc_dlg_panel.position = Vector2(8.0, 0.0)
			)


func _build_exit_arrows_overlay() -> void:
	_exit_arrows_overlay = Control.new()
	_exit_arrows_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_arrows_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit_arrows_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_exit_arrows_overlay.draw.connect(_on_exit_arrows_draw)
	add_child(_exit_arrows_overlay)
	move_child(_exit_arrows_overlay, 2)


func _get_downed_skull_tex() -> ImageTexture:
	if _downed_skull_tex != null:
		return _downed_skull_tex
	_downed_skull_tex = _make_pixel_icon([
		"..kkkkk..",
		".kBBBBBk.",
		"kBHHHHHBk",
		"kBkkkkkBk",
		"kBkBBBkBk",
		"kBBBBBBBk",
		".kBBkBBk.",
		".kBDDDdk.",
		"..kDkDk..",
		"..kkkkk..",
	], {
		"k": Color(0.06, 0.03, 0.05, 1.0),
		"H": Color(1.0, 0.98, 0.94, 1.0),
		"B": Color(0.92, 0.88, 0.80, 1.0),
		"D": Color(0.68, 0.62, 0.56, 1.0),
		"d": Color(0.48, 0.42, 0.38, 1.0),
	})
	return _downed_skull_tex


func _on_exit_arrows_draw() -> void:
	if _exit_arrows_overlay == null:
		return
	var world: Node = get_parent()
	if world == null:
		return
	var vp_rect: Rect2 = get_viewport().get_visible_rect()
	var vp_size: Vector2 = vp_rect.size
	var canvas_xform: Transform2D = get_viewport().get_canvas_transform()
	var center: Vector2 = vp_size * 0.5
	var margin: float = 16.0
	var bob: float = floorf(sin(_exit_arrows_t * 5.2) * 2.0)

	# 1) Off-screen unlocked Exit Door directional arrows
	var drm: Node = world.get_node_or_null("DungeonRunManager")
	if drm != null and drm.has_method("get_active_exit_doors"):
		var doors: Array = drm.call("get_active_exit_doors")
		for d in doors:
			var wpos: Vector2 = d.get("world_pos", Vector2.ZERO) as Vector2
			var spos: Vector2 = canvas_xform * wpos
			if spos.x >= 18.0 and spos.x <= vp_size.x - 18.0 and spos.y >= 18.0 and spos.y <= vp_size.y - 18.0:
				continue
			var dir: Vector2 = spos - center
			if dir.length() < 1.0:
				continue
			dir = dir.normalized()
			var half_w: float = vp_size.x * 0.5 - margin
			var half_h: float = vp_size.y * 0.5 - margin
			var tx: float = (half_w / absf(dir.x)) if absf(dir.x) > 0.001 else 99999.0
			var ty: float = (half_h / absf(dir.y)) if absf(dir.y) > 0.001 else 99999.0
			var t_edge: float = minf(tx, ty)
			var edge_pt: Vector2 = center + dir * (t_edge - 3.0 + bob)
			edge_pt.x = clampf(floorf(edge_pt.x), margin, vp_size.x - margin)
			edge_pt.y = clampf(floorf(edge_pt.y), margin, vp_size.y - margin)
			var col: Color = d.get("color", Color(0.95, 0.85, 0.45, 1.0)) as Color
			_draw_pixel_edge_arrow(edge_pt, dir, col)

	# 2) Downed Companion off-screen skull + directional pointer around screen edges
	var skull_tex: ImageTexture = _get_downed_skull_tex()
	var skull_margin: float = 22.0
	var skull_pulse: float = 0.70 + 0.30 * sin(_exit_arrows_t * 7.0)
	var skull_bob: float = floorf(sin(_exit_arrows_t * 6.5) * 1.6)
	for n in get_tree().get_nodes_in_group("companion"):
		var comp := n as Node2D
		if comp == null or not is_instance_valid(comp) or not comp.visible:
			continue
		if not (comp.has_method("is_down") and bool(comp.call("is_down"))):
			continue
		var spos: Vector2 = canvas_xform * comp.global_position
		if spos.x >= 18.0 and spos.x <= vp_size.x - 18.0 and spos.y >= 18.0 and spos.y <= vp_size.y - 18.0:
			continue
		var dir: Vector2 = spos - center
		if dir.length() < 1.0:
			continue
		dir = dir.normalized()
		var half_w: float = vp_size.x * 0.5 - skull_margin
		var half_h: float = vp_size.y * 0.5 - skull_margin
		var tx: float = (half_w / absf(dir.x)) if absf(dir.x) > 0.001 else 99999.0
		var ty: float = (half_h / absf(dir.y)) if absf(dir.y) > 0.001 else 99999.0
		var t_edge: float = minf(tx, ty)
		var skull_pt: Vector2 = center + dir * (t_edge - 4.0 + skull_bob)
		skull_pt.x = clampf(floorf(skull_pt.x), skull_margin, vp_size.x - skull_margin)
		skull_pt.y = clampf(floorf(skull_pt.y), skull_margin, vp_size.y - skull_margin)
		# Crimson danger backing pill behind skull
		_exit_arrows_overlay.draw_rect(Rect2(skull_pt.x - 6.0, skull_pt.y - 6.0, 13.0, 14.0), Color(0.10, 0.02, 0.04, 0.82 * skull_pulse))
		_exit_arrows_overlay.draw_rect(Rect2(skull_pt.x - 6.0, skull_pt.y - 6.0, 13.0, 14.0), Color(0.92, 0.24, 0.24, 0.90 * skull_pulse), false, 1.0)
		_exit_arrows_overlay.draw_texture(skull_tex, Vector2(floorf(skull_pt.x - 4.0), floorf(skull_pt.y - 4.0)), Color(1.0, 0.96, 0.94, 0.98))
		# Directional crimson arrow pointing outward toward the downed companion's body
		var arrow_pt: Vector2 = skull_pt + dir * 11.0
		arrow_pt.x = clampf(floorf(arrow_pt.x), 8.0, vp_size.x - 8.0)
		arrow_pt.y = clampf(floorf(arrow_pt.y), 8.0, vp_size.y - 8.0)
		_draw_pixel_edge_arrow(arrow_pt, dir, Color(0.96, 0.26, 0.26, 1.0))


func _draw_pixel_edge_arrow(pos: Vector2, dir: Vector2, col: Color) -> void:
	# Crisp 32-bit pixel-art directional arrow snapped to 8 cardinal/diagonal headings
	var c := Vector2(floorf(pos.x), floorf(pos.y))
	var ink := Color(0.05, 0.04, 0.07, 0.96)
	var hi := Color(minf(1.0, col.r + 0.34), minf(1.0, col.g + 0.34), minf(1.0, col.b + 0.34), 1.0)
	var dk := Color(col.r * 0.52, col.g * 0.52, col.b * 0.52, 1.0)
	var fwd: Vector2 = dir.normalized()
	var perp := Vector2(-fwd.y, fwd.x)
	# Build pixel-stepped arrowhead pointing along fwd
	var steps: Array[Array] = [
		[6.0, 0], [5.0, 1], [4.0, 2], [3.0, 3], [2.0, 4], [1.0, 5], [0.0, 5],
		[-1.0, 2], [-2.0, 2], [-3.0, 2], [-4.0, 2],
	]
	# 1px dark outline pass
	for st in steps:
		var f_off: float = float(st[0])
		var half_span: int = int(st[1]) + 1
		for s in range(-half_span, half_span + 1):
			var p: Vector2 = c + fwd * f_off + perp * float(s)
			_exit_arrows_overlay.draw_rect(Rect2(floorf(p.x), floorf(p.y), 2.0, 2.0), ink)
	# Shaded colored body + bright tip highlight
	for st in steps:
		var f_off: float = float(st[0])
		var half_span: int = int(st[1])
		for s in range(-half_span, half_span + 1):
			var p: Vector2 = c + fwd * f_off + perp * float(s)
			var px_c: Color = hi if (f_off >= 3.0 or s == -half_span) else (dk if (f_off <= -2.0 or s == half_span) else col)
			_exit_arrows_overlay.draw_rect(Rect2(floorf(p.x), floorf(p.y), 1.0, 1.0), px_c)
