extends CanvasLayer

const RpgData = preload("res://scripts/data/rpg_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _active_tab: int = 0 # 0=STATS, 1=SKILLS, 2=GEAR, 3=SHOP/FORGE
var _status_msg: String = ""

@onready var _panel: PanelContainer = $CenterPanel
@onready var _tab_stats_btn: Button = $CenterPanel/VBox/TabRow/StatsTabBtn
@onready var _tab_skills_btn: Button = $CenterPanel/VBox/TabRow/SkillsTabBtn
@onready var _tab_gear_btn: Button = $CenterPanel/VBox/TabRow/GearTabBtn
@onready var _tab_shop_btn: Button = $CenterPanel/VBox/TabRow/ShopTabBtn
@onready var _close_btn: Button = $CenterPanel/VBox/TabRow/CloseBtn
@onready var _header_label: Label = $CenterPanel/VBox/HeaderLabel
@onready var _content_box: VBoxContainer = $CenterPanel/VBox/Scroll/ContentVBox
@onready var _status_label: Label = $CenterPanel/VBox/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiTheme.apply_to_control(_panel)
	UiTheme.apply_button_icon(_tab_stats_btn, "res://assets/textures/icons/icon_stats.png")
	UiTheme.apply_button_icon(_tab_skills_btn, "res://assets/textures/icons/icon_skills.png")
	UiTheme.apply_button_icon(_tab_gear_btn, "res://assets/textures/icons/icon_gear.png")
	UiTheme.apply_button_icon(_tab_shop_btn, "res://assets/textures/icons/icon_shop.png")
	_tab_stats_btn.text = "STATS"
	_tab_skills_btn.text = "SKILLS"
	_tab_gear_btn.text = "GEAR"
	_tab_shop_btn.text = "FORGE"
	_close_btn.text = "X"
	_content_box.add_theme_constant_override("separation", 3)
	visible = false

	_tab_stats_btn.pressed.connect(func() -> void: _switch_tab(0))
	_tab_skills_btn.pressed.connect(func() -> void: _switch_tab(1))
	_tab_gear_btn.pressed.connect(func() -> void: _switch_tab(2))
	_tab_shop_btn.pressed.connect(func() -> void: _switch_tab(3))
	_close_btn.pressed.connect(close_menu)


func _input(event: InputEvent) -> void:
	var is_tab: bool = event.is_action_pressed("toggle_menu")
	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_TAB or ke.physical_keycode == KEY_TAB:
				is_tab = true
			elif ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE:
				is_esc = true
	if is_tab:
		if visible:
			close_menu()
		elif not get_tree().paused:
			open_menu(0)
		get_viewport().set_input_as_handled()
	elif visible and is_esc:
		close_menu()
		get_viewport().set_input_as_handled()


func open_menu(tab_idx: int = 0) -> void:
	SfxPlayer.play(self, "click", 0.02)
	_active_tab = tab_idx
	_status_msg = ""
	visible = true
	get_tree().paused = true
	_rebuild_content()


func close_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	visible = false
	get_tree().paused = false


func _switch_tab(tab_idx: int) -> void:
	SfxPlayer.play(self, "click", 0.03)
	_active_tab = tab_idx
	_status_msg = ""
	_rebuild_content()


func _update_tab_highlights() -> void:
	var tabs := [_tab_stats_btn, _tab_skills_btn, _tab_gear_btn, _tab_shop_btn]
	for i in range(tabs.size()):
		var btn: Button = tabs[i]
		if i == _active_tab:
			btn.add_theme_stylebox_override("normal", UiTheme.get_active_tab_style())
		else:
			btn.remove_theme_stylebox_override("normal")


func _get_pm() -> Node:
	var arena := get_parent()
	if arena == null:
		return null
	return arena.get_node_or_null("ProgressionManager")


func _rebuild_content() -> void:
	_update_tab_highlights()
	for child in _content_box.get_children():
		child.queue_free()

	var pm := _get_pm()
	if pm == null:
		return

	var ore: int = int(pm.resources.get("iron_ore", 0))
	var ember: int = int(pm.resources.get("ember_shard", 0))
	_header_label.text = "LV %d | XP %d/%d | %dG | ORE:%d EMB:%d" % [pm.level, pm.xp, pm.xp_to_next, pm.gold, ore, ember]
	_status_label.text = _status_msg if _status_msg != "" else "ATK:%d  SP:%d  SKP:%d" % [pm.get_attack_power(), pm.stat_points, pm.skill_points]

	match _active_tab:
		0:
			_build_stats_tab(pm)
		1:
			_build_skills_tab(pm)
		2:
			_build_gear_tab(pm)
		3:
			_build_shop_tab(pm)


func _build_stats_tab(pm: Node) -> void:
	var cls_cfg: Dictionary = RpgData.STARTING_CLASSES.get(pm.current_class_id, RpgData.STARTING_CLASSES["vanguard"])
	var cls_btn := Button.new()
	cls_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	cls_btn.text = "ORIGIN: %s (%s) [CYCLE]" % [cls_cfg["name"], cls_cfg["desc"]]
	cls_btn.pressed.connect(func() -> void:
		SfxPlayer.play(self, "click", 0.03)
		var idx := RpgData.CLASS_ORDER.find(pm.current_class_id)
		var next_id := RpgData.CLASS_ORDER[(idx + 1) % RpgData.CLASS_ORDER.size()]
		pm.select_starting_class(next_id)
		_status_msg = "Origin switched to %s." % RpgData.STARTING_CLASSES[next_id]["name"]
		_rebuild_content()
	)
	_content_box.add_child(cls_btn)

	var stat_defs := [
		["str", "STR  Melee / Heavy"],
		["dex", "DEX  Swift / Reach"],
		["int", "INT  Mana / Magic"],
		["vit", "VIT  +4 Max HP"],
		["end", "END  +3 Stamina"],
	]
	for item in stat_defs:
		var key: String = item[0]
		var desc: String = item[1]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s : %d  %s" % [desc, int(pm.stats[key]), ("[+1]" if pm.stat_points > 0 else "")]
		btn.disabled = pm.stat_points <= 0
		btn.pressed.connect(func() -> void:
			if pm.spend_stat_point(key):
				SfxPlayer.play(self, "quest", 0.05)
				_status_msg = "Raised %s to %d!" % [key.to_upper(), int(pm.stats[key])]
				_rebuild_content()
		)
		_content_box.add_child(btn)


func _build_skills_tab(pm: Node) -> void:
	var tree_btn := Button.new()
	tree_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.apply_button_icon(tree_btn, "res://assets/textures/icons/icon_skills.png")
	tree_btn.text = "OPEN VISUAL PASSIVE SKILL TREE (%d PTS) [K]" % int(pm.skill_points)
	tree_btn.pressed.connect(func() -> void:
		close_menu()
		var world := get_parent()
		var stm: Node = world.get_node_or_null("SkillTreeMenu") if world != null else null
		if stm != null and stm.has_method("open_menu"):
			stm.open_menu()
	)
	_content_box.add_child(tree_btn)

	for node_id in RpgData.SKILL_TREE_ORDER:
		var cfg: Dictionary = RpgData.SKILL_TREE[node_id]
		var owned: bool = pm.unlocked_nodes.has(node_id)
		var can_buy: bool = pm.can_unlock_node(node_id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var tag := "[OWNED]" if owned else ("[UNLOCK 1 SKP]" if can_buy else "[LOCKED]")
		btn.text = "%s  -  %s  %s" % [cfg["name"], cfg["desc"], tag]
		btn.disabled = owned or not can_buy
		btn.pressed.connect(func() -> void:
			if pm.unlock_node(node_id):
				SfxPlayer.play(self, "skill", 0.04)
				_status_msg = "Unlocked %s!" % cfg["name"]
				_rebuild_content()
		)
		_content_box.add_child(btn)


func _build_gear_tab(pm: Node) -> void:
	for wid in RpgData.WEAPON_ORDER:
		var w: Dictionary = RpgData.WEAPONS[wid]
		var owned: bool = pm.owned_weapons.has(wid)
		var equipped: bool = (pm.equipped_weapon_id == wid)
		var req_ok: bool = pm.meets_weapon_reqs(wid)
		var req_str := "S%d/D%d/I%d" % [w["req_str"], w["req_dex"], w["req_int"]]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiTheme.apply_button_icon(btn, "res://assets/textures/icons/icon_gear.png")
		if equipped:
			btn.text = "%s [EQUIPPED] R:%d" % [pm.get_weapon_display_name(wid), int(w["reach"])]
			btn.disabled = true
		elif owned:
			btn.text = "%s (%s) [%s]" % [pm.get_weapon_display_name(wid), req_str, ("EQUIP" if req_ok else "LOW STATS")]
			btn.pressed.connect(func() -> void:
				SfxPlayer.play(self, "click", 0.03)
				_status_msg = pm.equip_weapon(wid)
				_rebuild_content()
			)
		else:
			btn.text = "%s (%s) [FORGE/SHOP]" % [w["name"], req_str]
			btn.disabled = true
		_content_box.add_child(btn)


func _build_shop_tab(pm: Node) -> void:
	var upg_lvl: int = int(pm.owned_weapons.get(pm.equipped_weapon_id, 0))
	var upg_btn := Button.new()
	upg_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.apply_button_icon(upg_btn, "res://assets/textures/icons/icon_gear.png")
	if upg_lvl >= 5:
		upg_btn.text = "FORGE: %s [MAX +5]" % pm.get_weapon_display_name(pm.equipped_weapon_id)
		upg_btn.disabled = true
	else:
		var ore_c := 1 + upg_lvl
		var emb_c := 1 if upg_lvl >= 2 else 0
		var g_c := 35 * (upg_lvl + 1)
		upg_btn.text = "UPGRADE %s -> +%d (%dG %dORE%s)" % [pm.get_weapon_display_name(pm.equipped_weapon_id), upg_lvl + 1, g_c, ore_c, (" %dEMB" % emb_c if emb_c > 0 else "")]
		upg_btn.pressed.connect(func() -> void:
			SfxPlayer.play(self, "parry", 0.05)
			_status_msg = pm.upgrade_equipped_weapon()
			_rebuild_content()
		)
	_content_box.add_child(upg_btn)

	var ore_btn := Button.new()
	ore_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.apply_button_icon(ore_btn, "res://assets/textures/icons/icon_shop.png")
	ore_btn.text = "BUY +1 IRON ORE (25G)"
	ore_btn.pressed.connect(func() -> void:
		SfxPlayer.play(self, "click", 0.03)
		_status_msg = pm.buy_resource("iron_ore", 25)
		_rebuild_content()
	)
	_content_box.add_child(ore_btn)

	var emb_btn := Button.new()
	emb_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.apply_button_icon(emb_btn, "res://assets/textures/icons/icon_shop.png")
	emb_btn.text = "BUY +1 EMBER SHARD (45G)"
	emb_btn.pressed.connect(func() -> void:
		SfxPlayer.play(self, "click", 0.03)
		_status_msg = pm.buy_resource("ember_shard", 45)
		_rebuild_content()
	)
	_content_box.add_child(emb_btn)

	for wid in RpgData.WEAPON_ORDER:
		if pm.owned_weapons.has(wid):
			continue
		var w: Dictionary = RpgData.WEAPONS[wid]
		var buy_btn := Button.new()
		buy_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiTheme.apply_button_icon(buy_btn, "res://assets/textures/icons/icon_shop.png")
		buy_btn.text = "BUY %s (%dG) | ATK:%d R:%d" % [w["name"], w["price"], w["base_damage"], int(w["reach"])]
		buy_btn.pressed.connect(func() -> void:
			SfxPlayer.play(self, "chest", 0.04)
			_status_msg = pm.buy_weapon(wid)
			_rebuild_content()
		)
		_content_box.add_child(buy_btn)

		if int(w["craft_ore"]) > 0:
			var craft_g := int(roundf(float(w["price"]) * 0.45))
			var craft_btn := Button.new()
			craft_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			UiTheme.apply_button_icon(craft_btn, "res://assets/textures/icons/icon_gear.png")
			craft_btn.text = "FORGE %s (%dG %dORE %dEMB)" % [w["name"], craft_g, w["craft_ore"], w["craft_ember"]]
			craft_btn.pressed.connect(func() -> void:
				SfxPlayer.play(self, "parry", 0.04)
				_status_msg = pm.craft_weapon(wid)
				_rebuild_content()
			)
			_content_box.add_child(craft_btn)
