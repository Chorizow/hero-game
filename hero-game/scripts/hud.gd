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

const BOSS_BAR_MAX_WIDTH: float = 240.0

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

var _hero: Node = null
var _party_manager: Node = null
var _prog_manager: Node = null
var _quest_manager: Node = null
var _inv_manager: Node = null
var _slot_companions: Array[Node] = [null, null, null]
var _biome_tween: Tween = null

# Minimalist bottom-center status bars (anchor-based 100% fills)
var _bars_root: Control = null
var _hp_fill_dd: ColorRect = null
var _hp_trail_dd: ColorRect = null
var _st_fill_dd: ColorRect = null
var _mp_fill_dd: ColorRect = null
var _hp_target_ratio: float = 1.0
var _weapon_strip_lbl: Label = null

# Horizontal bottom-right skill bar ([1] [2] [3] [R])
var _cross_root: PanelContainer = null
var _skill_slots: Array[Dictionary] = []
var _flask_slot_count: Label = null

# Bottom-left circular minimap
var _minimap_root: Control = null
var _minimap_ctrl: Control = null
var _minimap_biome_lbl: Label = null
var _minimap_rpg_lbl: Label = null

var _tracker_panel: PanelContainer = null
var _tracker_label: Label = null
var _toast_box: VBoxContainer = null
var _crypt_vignette: ColorRect = null
var _settings_menu: CanvasLayer = null
var _custom_cursor: CanvasLayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.load_settings()

	UiTheme.apply_to_control(_party_panel)
	UiTheme.apply_to_control(_wave_panel)
	UiTheme.apply_to_control(_skill_panel)
	UiTheme.apply_to_control(_legend_panel)
	UiTheme.apply_to_control(_hint_panel)
	UiTheme.apply_to_control(_boss_panel)
	UiTheme.apply_to_control(_biome_banner)

	# Hide legacy bulky panels; companions now display Name + HP directly overhead
	_wave_panel.visible = false
	_skill_panel.visible = false
	_legend_panel.visible = false
	_boss_panel.visible = false
	_biome_banner.visible = false
	_party_panel.visible = false

	# Boss bar at top-center
	_boss_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -128.0
	_boss_panel.offset_right = 128.0
	_boss_panel.offset_top = 10.0
	_boss_panel.offset_bottom = 36.0
	var bbg := _boss_panel.get_node_or_null("VBox/BossBarBg") as ColorRect
	if bbg != null:
		bbg.custom_minimum_size = Vector2(BOSS_BAR_MAX_WIDTH, 6)
	_boss_hp_fill.size = Vector2(BOSS_BAR_MAX_WIDTH, 6)
	_boss_name_label.add_theme_font_size_override("font_size", 7)

	# Biome banner
	_biome_banner.offset_left = -140.0
	_biome_banner.offset_right = 140.0
	_biome_banner.offset_top = 46.0
	_biome_banner.offset_bottom = 64.0
	_biome_banner.add_theme_font_size_override("font_size", 10)

	# Hint pill (hidden by default, toggleable in Settings)
	var hint_lbl := _hint_panel.get_node_or_null("HintLabel") as Label
	if hint_lbl != null:
		hint_lbl.text = "[I]BAG  [K]SKILLS  [TAB]JOURNAL  [M]MAP  [ESC]SETTINGS"
	_hint_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hint_panel.offset_left = 8.0
	_hint_panel.offset_top = 8.0
	_hint_panel.offset_right = 248.0
	_hint_panel.offset_bottom = 22.0

	_build_crypt_vignette()
	_build_dd2_bottom_center_bars()
	_build_horizontal_skill_bar()
	_build_dd2_circular_minimap()
	_build_top_right_tracker()
	_build_toast_feed()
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


func _build_dd2_bottom_center_bars() -> void:
	# Strictly centered bottom-center status bars with anchor-based 100% fills
	_bars_root = Control.new()
	_bars_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bars_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bars_root.offset_left = -96.0
	_bars_root.offset_right = 96.0
	_bars_root.offset_top = -42.0
	_bars_root.offset_bottom = -8.0
	_bars_root.pivot_offset = Vector2(96.0, 34.0)
	_bars_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bars_root)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	_bars_root.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(vbox)

	_weapon_strip_lbl = Label.new()
	_weapon_strip_lbl.text = "IRON LONGSWORD   [Q]SWAP"
	_weapon_strip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_strip_lbl.clip_text = true
	_weapon_strip_lbl.add_theme_font_size_override("font_size", 5)
	_weapon_strip_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.68, 0.98))
	_weapon_strip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_weapon_strip_lbl)
	vbox.add_child(_weapon_strip_lbl)

	# HP bar with smooth golden damage trail
	var hp_bg := ColorRect.new()
	hp_bg.custom_minimum_size = Vector2(0, 5)
	hp_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bg.color = Color(0.14, 0.05, 0.06, 0.96)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hp_bg)

	_hp_trail_dd = ColorRect.new()
	_hp_trail_dd.anchor_left = 0.0
	_hp_trail_dd.anchor_top = 0.0
	_hp_trail_dd.anchor_right = 1.0
	_hp_trail_dd.anchor_bottom = 1.0
	_hp_trail_dd.offset_left = 0.0
	_hp_trail_dd.offset_top = 0.0
	_hp_trail_dd.offset_right = 0.0
	_hp_trail_dd.offset_bottom = 0.0
	_hp_trail_dd.color = Color(0.95, 0.78, 0.34, 0.92)
	_hp_trail_dd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_hp_trail_dd)

	_hp_fill_dd = ColorRect.new()
	_hp_fill_dd.anchor_left = 0.0
	_hp_fill_dd.anchor_top = 0.0
	_hp_fill_dd.anchor_right = 1.0
	_hp_fill_dd.anchor_bottom = 1.0
	_hp_fill_dd.offset_left = 0.0
	_hp_fill_dd.offset_top = 0.0
	_hp_fill_dd.offset_right = 0.0
	_hp_fill_dd.offset_bottom = 0.0
	_hp_fill_dd.color = Color(0.84, 0.22, 0.24, 1.0)
	_hp_fill_dd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_hp_fill_dd)

	# Stamina bar
	var st_bg := ColorRect.new()
	st_bg.custom_minimum_size = Vector2(0, 3)
	st_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_bg.color = Color(0.14, 0.12, 0.06, 0.96)
	st_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(st_bg)

	_st_fill_dd = ColorRect.new()
	_st_fill_dd.anchor_left = 0.0
	_st_fill_dd.anchor_top = 0.0
	_st_fill_dd.anchor_right = 1.0
	_st_fill_dd.anchor_bottom = 1.0
	_st_fill_dd.offset_left = 0.0
	_st_fill_dd.offset_top = 0.0
	_st_fill_dd.offset_right = 0.0
	_st_fill_dd.offset_bottom = 0.0
	_st_fill_dd.color = Color(0.92, 0.76, 0.24, 1.0)
	_st_fill_dd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_bg.add_child(_st_fill_dd)

	# Mana bar
	var mp_bg := ColorRect.new()
	mp_bg.custom_minimum_size = Vector2(0, 3)
	mp_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_bg.color = Color(0.06, 0.10, 0.18, 0.96)
	mp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mp_bg)

	_mp_fill_dd = ColorRect.new()
	_mp_fill_dd.anchor_left = 0.0
	_mp_fill_dd.anchor_top = 0.0
	_mp_fill_dd.anchor_right = 1.0
	_mp_fill_dd.anchor_bottom = 1.0
	_mp_fill_dd.offset_left = 0.0
	_mp_fill_dd.offset_top = 0.0
	_mp_fill_dd.offset_right = 0.0
	_mp_fill_dd.offset_bottom = 0.0
	_mp_fill_dd.color = Color(0.28, 0.64, 0.98, 1.0)
	_mp_fill_dd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mp_bg.add_child(_mp_fill_dd)


func _build_horizontal_skill_bar() -> void:
	# Bottom-Right Horizontal Row side-by-side: [1] [2] [3] [R]
	_cross_root = PanelContainer.new()
	_cross_root.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_cross_root.offset_left = -104.0
	_cross_root.offset_top = -36.0
	_cross_root.offset_right = -8.0
	_cross_root.offset_bottom = -8.0
	_cross_root.pivot_offset = Vector2(96.0, 28.0)
	_cross_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross_root.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	add_child(_cross_root)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 3)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross_root.add_child(hbox)

	_skill_slots.clear()
	for i in range(3):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(20, 20)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
		hbox.add_child(slot)

		var inner := Control.new()
		inner.custom_minimum_size = Vector2(16, 16)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(inner)

		var icon := TextureRect.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(icon)

		var cd_rect := ColorRect.new()
		cd_rect.color = Color(0.03, 0.04, 0.06, 0.78)
		cd_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd_rect.visible = false
		cd_rect.size = Vector2(16, 16)
		inner.add_child(cd_rect)

		var cd_lbl := Label.new()
		cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_lbl.add_theme_font_size_override("font_size", 6)
		cd_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
		cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd_lbl.visible = false
		inner.add_child(cd_lbl)

		var key_lbl := Label.new()
		key_lbl.position = Vector2(1, -1)
		key_lbl.text = str(i + 1)
		key_lbl.add_theme_font_size_override("font_size", 5)
		key_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.52, 0.95))
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(key_lbl)

		_skill_slots.append({
			"panel": slot,
			"icon": icon,
			"cd_rect": cd_rect,
			"cd_lbl": cd_lbl,
		})

	# Flask [R] right beside skills in the horizontal row
	var f_slot := PanelContainer.new()
	f_slot.custom_minimum_size = Vector2(20, 20)
	f_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_slot.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
	hbox.add_child(f_slot)

	var f_inner := Control.new()
	f_inner.custom_minimum_size = Vector2(16, 16)
	f_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_slot.add_child(f_inner)

	var f_icon := TextureRect.new()
	f_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	f_icon.texture = TextureLoader.load_tex("res://assets/textures/icons/icon_flask.png")
	f_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	f_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_inner.add_child(f_icon)

	var f_key := Label.new()
	f_key.position = Vector2(1, -1)
	f_key.text = "R"
	f_key.add_theme_font_size_override("font_size", 5)
	f_key.add_theme_color_override("font_color", Color(0.5, 1.0, 0.68, 0.95))
	f_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_inner.add_child(f_key)

	_flask_slot_count = Label.new()
	_flask_slot_count.position = Vector2(9, 8)
	_flask_slot_count.text = "3"
	_flask_slot_count.add_theme_font_size_override("font_size", 6)
	_flask_slot_count.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_flask_slot_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_inner.add_child(_flask_slot_count)


func _build_dd2_circular_minimap() -> void:
	_minimap_root = Control.new()
	_minimap_root.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_minimap_root.offset_left = 10.0
	_minimap_root.offset_right = 98.0
	_minimap_root.offset_top = -104.0
	_minimap_root.offset_bottom = -6.0
	_minimap_root.pivot_offset = Vector2(0.0, 98.0)
	_minimap_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_minimap_root)

	_minimap_ctrl = Control.new()
	_minimap_ctrl.set_script(MinimapScript)
	_minimap_ctrl.full_map_mode = false
	_minimap_ctrl.position = Vector2(4, 2)
	_minimap_ctrl.size = Vector2(74, 74)
	_minimap_ctrl.custom_minimum_size = Vector2(74, 74)
	_minimap_root.add_child(_minimap_ctrl)

	_minimap_biome_lbl = Label.new()
	_minimap_biome_lbl.position = Vector2(0, 78)
	_minimap_biome_lbl.size = Vector2(86, 9)
	_minimap_biome_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_minimap_biome_lbl.text = "VERDANT CROSSING"
	_minimap_biome_lbl.add_theme_font_size_override("font_size", 5)
	_minimap_biome_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 0.92))
	_minimap_biome_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_minimap_biome_lbl)
	_minimap_root.add_child(_minimap_biome_lbl)

	_minimap_rpg_lbl = Label.new()
	_minimap_rpg_lbl.position = Vector2(0, 87)
	_minimap_rpg_lbl.size = Vector2(86, 9)
	_minimap_rpg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_minimap_rpg_lbl.text = "LV1 | 50G"
	_minimap_rpg_lbl.add_theme_font_size_override("font_size", 5)
	_minimap_rpg_lbl.add_theme_color_override("font_color", Color(0.75, 0.95, 0.82, 0.92))
	_minimap_rpg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_minimap_rpg_lbl)
	_minimap_root.add_child(_minimap_rpg_lbl)


func _build_top_right_tracker() -> void:
	_tracker_panel = PanelContainer.new()
	_tracker_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tracker_panel.offset_left = -152.0
	_tracker_panel.offset_right = -8.0
	_tracker_panel.offset_top = 8.0
	_tracker_panel.offset_bottom = 26.0
	_tracker_panel.pivot_offset = Vector2(144.0, 0.0)
	_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_tracker_panel)
	_tracker_panel.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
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
	_toast_box.offset_left = -190.0
	_toast_box.offset_top = 32.0
	_toast_box.offset_right = -8.0
	_toast_box.offset_bottom = 120.0
	_toast_box.add_theme_constant_override("separation", 2)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_box)


func _build_settings_menu() -> void:
	_settings_menu = CanvasLayer.new()
	_settings_menu.set_script(SettingsMenuScript)
	add_child(_settings_menu)
	_settings_menu.settings_changed.connect(_apply_settings)


func _build_custom_cursor() -> void:
	_custom_cursor = CanvasLayer.new()
	_custom_cursor.set_script(CustomCursorScript)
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

	var map_dim := 74.0
	if GameSettings.minimap_size == 0:
		map_dim = 58.0
	elif GameSettings.minimap_size == 2:
		map_dim = 92.0
	_minimap_ctrl.size = Vector2(map_dim, map_dim)
	_minimap_ctrl.custom_minimum_size = Vector2(map_dim, map_dim)
	_minimap_biome_lbl.position = Vector2(0, map_dim + 4.0)
	_minimap_biome_lbl.size.x = map_dim + 8.0
	_minimap_rpg_lbl.position = Vector2(0, map_dim + 13.0)
	_minimap_rpg_lbl.size.x = map_dim + 8.0
	_minimap_root.offset_top = -(map_dim + 28.0)
	_minimap_root.pivot_offset = Vector2(0.0, map_dim + 22.0)
	_minimap_root.scale = sv

	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_camera_settings"):
		_hero.apply_camera_settings()


func _close_topmost_modal() -> bool:
	var world := get_parent()
	if world == null:
		return false
	for mname in ["TomeMenu", "CampfireMenu", "NpcDialogMenu", "QuestBoardMenu", "RpgMenu", "InventoryMenu", "SkillTreeMenu"]:
		var m: Node = world.get_node_or_null(mname)
		if m != null and "visible" in m and m.visible:
			if m.has_method("close_menu"):
				m.close_menu()
			else:
				m.visible = false
				get_tree().paused = false
			return true
	return false


func _input(event: InputEvent) -> void:
	# Central authoritative Esc handler (respects Settings keybind capture first)
	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if not is_esc and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE):
			is_esc = true
	if is_esc:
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


func _process(delta: float) -> void:
	_refresh_skill_bar()
	if _hp_trail_dd != null:
		if _hp_trail_dd.anchor_right > _hp_target_ratio:
			_hp_trail_dd.anchor_right = lerpf(_hp_trail_dd.anchor_right, _hp_target_ratio, minf(1.0, delta * 5.0))
		else:
			_hp_trail_dd.anchor_right = _hp_target_ratio


func show_toast(msg: String, color: Color = Color(1.0, 0.94, 0.62, 1.0)) -> void:
	if _toast_box == null:
		return
	if _toast_box.get_child_count() >= 4:
		_toast_box.get_child(0).queue_free()
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(pill)
	pill.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	var lbl := Label.new()
	lbl.text = msg
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	_toast_box.add_child(pill)

	var tw := create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(pill, "modulate:a", 0.0, 0.5)
	tw.finished.connect(pill.queue_free)


func show_biome_banner(region_name: String) -> void:
	_wave_label.text = region_name.to_upper()
	if _minimap_biome_lbl != null:
		_minimap_biome_lbl.text = region_name.to_upper()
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
	_boss_panel.visible = visible_flag
	if not visible_flag:
		return
	_boss_name_label.text = boss_name.to_upper()
	if max_hp > 0:
		var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_boss_hp_fill.size.x = BOSS_BAR_MAX_WIDTH * ratio


func _bind_scene_nodes() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_hero = players[0]
		var hc := _hero.get_node_or_null("HealthComponent")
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
		if "current_flasks" in _hero and "max_flasks" in _hero:
			_on_hero_flasks_changed(_hero.current_flasks, _hero.max_flasks)

	var world := get_parent()
	if world != null:
		var wm := world.get_node_or_null("WaveManager")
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
	if _tracker_label == null or _quest_manager == null:
		return
	var q: Dictionary = _quest_manager.get_tracked_quest() if _quest_manager.has_method("get_tracked_quest") else {}
	if q.is_empty():
		if _quest_manager.has_method("has_available_quests") and _quest_manager.has_available_quests():
			_tracker_label.text = "QUEST BOARD [E]"
			_tracker_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45, 1.0))
		else:
			_tracker_label.text = "ALL BOUNTIES DONE"
			_tracker_label.add_theme_color_override("font_color", Color(0.55, 0.96, 0.65, 1.0))
		return
	if q["status"] == "ready":
		_tracker_label.text = "CLAIM: " + q["title"]
		_tracker_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62, 1.0))
	else:
		_tracker_label.text = "%s %d/%d" % [q["title"], q["progress"], q["goal"]]
		_tracker_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))


func _refresh_skill_bar() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	if not ("equipped_skills" in _hero and "skill_cooldowns" in _hero):
		return
	if _weapon_strip_lbl != null and "equipped_weapon_id" in _hero:
		var wcfg: Dictionary = ItemData.get_item(_hero.equipped_weapon_id)
		var wname: String = String(wcfg.get("name", "WEAPON")).to_upper()
		var ammo_str := ""
		var atype: String = String(wcfg.get("ammo_type", ""))
		if atype != "" and _inv_manager != null and _inv_manager.has_method("count_ammo"):
			ammo_str = " | %d" % _inv_manager.count_ammo(atype)
		_weapon_strip_lbl.text = "%s%s   [Q]SWAP" % [wname, ammo_str]

	for i in range(mini(_skill_slots.size(), _hero.equipped_skills.size())):
		var skill_id: String = _hero.equipped_skills[i]
		var cfg: Dictionary = ItemData.get_active_skill(skill_id)
		var slot: Dictionary = _skill_slots[i]
		var icon: TextureRect = slot["icon"]
		var cd_rect: ColorRect = slot["cd_rect"]
		var cd_lbl: Label = slot["cd_lbl"]
		if cfg.is_empty():
			continue
		var ipath: String = String(cfg.get("icon", ""))
		if ipath != "":
			icon.texture = TextureLoader.load_tex(ipath)
		var cd: float = _hero.skill_cooldowns[i]
		var max_cd: float = maxf(0.1, float(cfg.get("cooldown", 3.0)))
		if cd > 0.05:
			cd_rect.visible = true
			var ratio := clampf(cd / max_cd, 0.0, 1.0)
			cd_rect.size = Vector2(16.0, 16.0 * ratio)
			cd_rect.position = Vector2(0.0, 16.0 * (1.0 - ratio))
			cd_lbl.visible = true
			cd_lbl.text = "%.0f" % ceilf(cd)
			icon.modulate = Color(0.55, 0.55, 0.6, 1.0)
		else:
			cd_rect.visible = false
			cd_lbl.visible = false
			var has_mp: bool = _hero.current_mana >= float(cfg.get("mana", 0.0))
			var has_st: bool = _hero.current_stamina >= float(cfg.get("stamina", 0.0))
			if not has_mp or not has_st:
				icon.modulate = Color(0.55, 0.35, 0.35, 0.9)
			else:
				icon.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _on_party_updated() -> void:
	_slot_companions = [null, null, null]
	for i in range(_comp_labels.size()):
		_comp_labels[i].visible = false

	if _party_manager == null or not ("active_companions" in _party_manager):
		return

	var comps: Array = _party_manager.active_companions
	for i in range(mini(comps.size(), _comp_labels.size())):
		var comp: Node = comps[i]
		if not is_instance_valid(comp):
			continue
		_slot_companions[i] = comp
		_comp_labels[i].visible = true

		var chc := comp.get_node_or_null("HealthComponent")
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
	var comp: Node = _slot_companions[slot_idx]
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

	var chc := comp.get_node_or_null("HealthComponent")
	if chc != null and chc.max_hp > 0:
		var pct := int(roundf(100.0 * float(chc.current_hp) / float(chc.max_hp)))
		label.text = "%s %s %d%%" % [m_name, voc.substr(0, 3), pct]
	else:
		label.text = "%s %s" % [m_name, voc.substr(0, 3)]
	label.remove_theme_color_override("font_color")


func _on_hero_hp_changed(current_hp: int, max_hp: int) -> void:
	if max_hp > 0 and _hp_fill_dd != null:
		_hp_target_ratio = clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_hp_fill_dd.anchor_right = _hp_target_ratio


func _on_hero_stamina_changed(current_stamina: float, max_stamina: float) -> void:
	if max_stamina > 0.0 and _st_fill_dd != null:
		_st_fill_dd.anchor_right = clampf(current_stamina / max_stamina, 0.0, 1.0)


func _on_hero_mana_changed(current_mana: float, max_mana: float) -> void:
	if max_mana > 0.0 and _mp_fill_dd != null:
		_mp_fill_dd.anchor_right = clampf(current_mana / max_mana, 0.0, 1.0)


func _on_hero_flasks_changed(current_flasks: int, _max_flasks: int) -> void:
	if _flask_slot_count != null:
		_flask_slot_count.text = str(current_flasks)
		if current_flasks <= 0:
			_flask_slot_count.add_theme_color_override("font_color", Color(0.95, 0.42, 0.4, 1.0))
		else:
			_flask_slot_count.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68, 1.0))


func _on_companion_hp_changed(_current_hp: int, _max_hp: int, slot_idx: int) -> void:
	_refresh_companion_row(slot_idx)


func _on_companion_downed_changed(_is_down: bool, slot_idx: int) -> void:
	_refresh_companion_row(slot_idx)


func _on_ai_mode_changed(mode_label: String) -> void:
	_ai_mode_label.text = "AI:%s" % mode_label


func _on_wave_changed(wave_num: int, remaining_enemies: int) -> void:
	_wave_label.text = "W%d | FOES:%d" % [wave_num, remaining_enemies]


func _on_progression_changed() -> void:
	if _prog_manager == null:
		return
	var pts: int = int(_prog_manager.stat_points) + int(_prog_manager.skill_points)
	var badge := " +%d" % pts if pts > 0 else ""
	var txt := "LV%d%s | %dG" % [_prog_manager.level, badge, _prog_manager.gold]
	_rpg_label.text = txt
	if _minimap_rpg_lbl != null:
		_minimap_rpg_lbl.text = txt
