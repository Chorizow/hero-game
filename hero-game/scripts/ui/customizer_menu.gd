extends Control

const SaveManager = preload("res://scripts/data/save_manager.gd")
const AppearanceData = preload("res://scripts/data/appearance_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

signal customization_applied

@export var standalone_mode: bool = true

var _preview_dir: int = 0 # 0=Front, 1=Side, 2=Back
var _preview_t: float = 0.0

var _hero_name: String = "Hero"
var _hero_app: Dictionary = {}

var _name_input: LineEdit = null
var _preview_sprite: TextureRect = null
var _preview_tex: ImageTexture = null
var _atlas_tex: AtlasTexture = null
var _dir_lbl: Label = null
var _val_labels: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size.x < 10.0 or size.y < 10.0:
		var vp_rect := get_viewport_rect()
		size = vp_rect.size if vp_rect.size.x >= 100.0 else Vector2(640.0, 360.0)
	position = Vector2.ZERO
	_load_from_save()
	_build_ui()
	_refresh_all()


func _load_from_save() -> void:
	if SaveManager.current_data.is_empty():
		SaveManager.current_data = SaveManager.create_default_data(SaveManager.active_slot)
	_hero_name = String(SaveManager.current_data.get("hero_name", "Hero"))
	var ha_v: Variant = SaveManager.current_data.get("hero_appearance", {})
	_hero_app = (ha_v as Dictionary).duplicate(true) if typeof(ha_v) == TYPE_DICTIONARY else {}
	_ensure_app_defaults(_hero_app)


func _ensure_app_defaults(d: Dictionary) -> void:
	if not d.has("gender"):
		d["gender"] = 0
	if not d.has("skin"):
		d["skin"] = 0
	if not d.has("hair_style"):
		d["hair_style"] = 0
	if not d.has("hair_color"):
		d["hair_color"] = 0
	if not d.has("tunic_color"):
		d["tunic_color"] = 0
	if not d.has("pants_color"):
		d["pants_color"] = 0
	if not d.has("starting_weapon"):
		d["starting_weapon"] = "iron_longsword"


func _process(delta: float) -> void:
	_preview_t += delta * 5.0
	if _atlas_tex != null:
		var frame_idx: int = int(floor(_preview_t)) % 4
		_atlas_tex.region = Rect2(frame_idx * 28, _preview_dir * 28, 28, 28)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.04, 0.04, 0.92 if not standalone_mode else 1.0)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -256.0
	panel.offset_top = -150.0
	panel.offset_right = 256.0
	panel.offset_bottom = 150.0
	UiTheme.apply_to_control(panel)
	panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(panel)

	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	panel.add_child(page)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	page.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := Label.new()
	title.text = "HERO FORGE"
	title.add_theme_font_size_override("font_size", 7)
	title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.44, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var sub := Label.new()
	sub.text = "THE CONTINENT"
	sub.add_theme_font_size_override("font_size", 5)
	sub.add_theme_color_override("font_color", Color(0.84, 0.76, 0.62, 0.92))
	hdr.add_child(sub)

	# Main Split: Left Preview | Right Controls
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	root_v.add_child(split)

	# Preview Card
	var prev_box := VBoxContainer.new()
	prev_box.custom_minimum_size = Vector2(140, 0)
	prev_box.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_box.add_theme_constant_override("separation", 5)
	split.add_child(prev_box)

	var frame_panel := PanelContainer.new()
	frame_panel.custom_minimum_size = Vector2(120, 120)
	frame_panel.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	prev_box.add_child(frame_panel)

	var center_c := CenterContainer.new()
	frame_panel.add_child(center_c)

	_atlas_tex = AtlasTexture.new()
	_preview_sprite = TextureRect.new()
	_preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_sprite.custom_minimum_size = Vector2(96, 96)
	_preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_sprite.texture = _atlas_tex
	center_c.add_child(_preview_sprite)

	var rot_btn := Button.new()
	rot_btn.text = "ROTATE"
	rot_btn.pressed.connect(func() -> void:
		_preview_dir = (_preview_dir + 1) % 3
		SfxPlayer.play(self, "click", 0.03)
		_refresh_dir_label()
	)
	prev_box.add_child(rot_btn)

	_dir_lbl = Label.new()
	_dir_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dir_lbl.add_theme_font_size_override("font_size", 5)
	_dir_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.64, 0.92))
	prev_box.add_child(_dir_lbl)

	# Right Options Column
	var opts := VBoxContainer.new()
	opts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts.add_theme_constant_override("separation", 4)
	split.add_child(opts)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	opts.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "NAME"
	name_lbl.custom_minimum_size = Vector2(78, 0)
	name_row.add_child(name_lbl)
	_name_input = LineEdit.new()
	_name_input.max_length = 14
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.text_changed.connect(_on_name_changed)
	name_row.add_child(_name_input)

	_add_cycle_row(opts, "gender", "GENDER")
	_add_cycle_row(opts, "skin", "SKIN")
	_add_cycle_row(opts, "hair_style", "HAIR")
	_add_cycle_row(opts, "hair_color", "COLOR")
	_add_cycle_row(opts, "tunic_color", "TUNIC")
	_add_cycle_row(opts, "pants_color", "PANTS")
	_add_cycle_row(opts, "starting_weapon", "WEAPON")

	# Footer
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	root_v.add_child(foot)

	var rand_btn := Button.new()
	rand_btn.text = "RANDOM"
	rand_btn.pressed.connect(_on_randomize_pressed)
	foot.add_child(rand_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)

	if standalone_mode:
		var back_btn := Button.new()
		back_btn.text = "BACK"
		back_btn.pressed.connect(func() -> void:
			SfxPlayer.play(self, "click", 0.03)
			get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")
		)
		foot.add_child(back_btn)

	var go_btn := Button.new()
	go_btn.text = "BEGIN ->" if standalone_mode else "SAVE"
	go_btn.pressed.connect(_on_confirm_pressed)
	foot.add_child(go_btn)


func _add_cycle_row(parent: VBoxContainer, key: String, title_txt: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = title_txt
	lbl.custom_minimum_size = Vector2(78, 0)
	row.add_child(lbl)

	var prev_b := Button.new()
	prev_b.text = "<"
	prev_b.custom_minimum_size = Vector2(22, 0)
	prev_b.pressed.connect(_step_option.bind(key, -1))
	row.add_child(prev_b)

	var val_lbl := Label.new()
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val_lbl)
	_val_labels[key] = val_lbl

	var next_b := Button.new()
	next_b.text = ">"
	next_b.custom_minimum_size = Vector2(22, 0)
	next_b.pressed.connect(_step_option.bind(key, 1))
	row.add_child(next_b)


func _on_name_changed(new_txt: String) -> void:
	var clean := new_txt.strip_edges()
	_hero_name = clean if clean != "" else "Hero"


func _step_option(key: String, delta: int) -> void:
	if key == "starting_weapon":
		var cur_id := String(_hero_app.get("starting_weapon", "iron_longsword"))
		var cur_idx: int = 0
		for i in range(AppearanceData.STARTER_WEAPONS.size()):
			if String(AppearanceData.STARTER_WEAPONS[i]["id"]) == cur_id:
				cur_idx = i
				break
		var next_idx: int = (cur_idx + delta + AppearanceData.STARTER_WEAPONS.size()) % AppearanceData.STARTER_WEAPONS.size()
		_hero_app["starting_weapon"] = String(AppearanceData.STARTER_WEAPONS[next_idx]["id"])
	else:
		var count: int = 6
		match key:
			"gender":
				count = AppearanceData.GENDER_STYLES.size()
			"skin":
				count = AppearanceData.SKIN_TONES.size()
			"hair_style":
				count = AppearanceData.HAIR_STYLES.size()
			"hair_color":
				count = AppearanceData.HAIR_COLORS.size()
			"tunic_color":
				count = AppearanceData.TUNIC_COLORS.size()
			"pants_color":
				count = AppearanceData.PANTS_COLORS.size()
		var cur: int = int(_hero_app.get(key, 0))
		_hero_app[key] = (cur + delta + count) % count

	SfxPlayer.play(self, "click", 0.02)
	_refresh_all()


func _on_randomize_pressed() -> void:
	_hero_app["gender"] = randi() % AppearanceData.GENDER_STYLES.size()
	_hero_app["skin"] = randi() % AppearanceData.SKIN_TONES.size()
	_hero_app["hair_style"] = randi() % AppearanceData.HAIR_STYLES.size()
	_hero_app["hair_color"] = randi() % AppearanceData.HAIR_COLORS.size()
	_hero_app["tunic_color"] = randi() % AppearanceData.TUNIC_COLORS.size()
	_hero_app["pants_color"] = randi() % AppearanceData.PANTS_COLORS.size()
	SfxPlayer.play(self, "quest", 0.03)
	_refresh_all()


func _refresh_all() -> void:
	_name_input.text = _hero_name
	(_val_labels["gender"] as Label).text = String(AppearanceData.GENDER_STYLES[clampi(int(_hero_app.get("gender", 0)), 0, AppearanceData.GENDER_STYLES.size() - 1)])
	(_val_labels["skin"] as Label).text = String(AppearanceData.SKIN_TONES[int(_hero_app["skin"])]["name"])
	(_val_labels["hair_style"] as Label).text = String(AppearanceData.HAIR_STYLES[int(_hero_app["hair_style"])])
	(_val_labels["hair_color"] as Label).text = String(AppearanceData.HAIR_COLORS[int(_hero_app["hair_color"])]["name"])
	(_val_labels["tunic_color"] as Label).text = String(AppearanceData.TUNIC_COLORS[int(_hero_app["tunic_color"])]["name"])
	(_val_labels["pants_color"] as Label).text = String(AppearanceData.PANTS_COLORS[int(_hero_app["pants_color"])]["name"])

	var wid := String(_hero_app.get("starting_weapon", "iron_longsword"))
	var wlabel := "SWORD & SHIELD"
	for sw in AppearanceData.STARTER_WEAPONS:
		if String(sw["id"]) == wid:
			wlabel = String(sw["name"])
			break
	(_val_labels["starting_weapon"] as Label).text = wlabel

	_preview_tex = AppearanceData.build_character_sheet(_hero_app)
	_atlas_tex.atlas = _preview_tex
	_atlas_tex.region = Rect2(0, _preview_dir * 28, 28, 28)
	_refresh_dir_label()


func _refresh_dir_label() -> void:
	var dirs: Array[String] = ["FRONT", "SIDE", "BACK"]
	_dir_lbl.text = dirs[_preview_dir]


func _on_confirm_pressed() -> void:
	SfxPlayer.play(self, "quest", 0.03)
	SaveManager.current_data["hero_name"] = _hero_name
	SaveManager.current_data["hero_appearance"] = _hero_app.duplicate(true)

	var h_wid := String(_hero_app.get("starting_weapon", "iron_longsword"))
	if typeof(SaveManager.current_data.get("progression", {})) == TYPE_DICTIONARY:
		var pr: Dictionary = SaveManager.current_data["progression"]
		pr["equipped_weapon_id"] = h_wid

	SaveManager.write_current_data()
	customization_applied.emit()

	if standalone_mode:
		get_tree().change_scene_to_file("res://scenes/world/overworld.tscn")
