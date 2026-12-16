extends CanvasLayer

const ItemData = preload("res://scripts/data/item_data.gd")
const SkillTreeData = preload("res://scripts/data/skill_tree_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const MinimapScript = preload("res://scripts/ui/minimap_panel.gd")

# Simplified 3-Tab Icon & Keyword Tome (v0.9.5 — No Grid Backpack):
# 0 = GEAR & STATS [I / TAB]
# 1 = PASSIVE SKILLS [K]
# 2 = MAP [M]
var _active_tab: int = 0

var _inv: Node = null
var _prog: Node = null
var _quests: Node = null
var _hero: Node = null
var _party: Node = null

var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _header_title: Label = null
var _header_sub: Label = null

# Tab 0: Gear & Stats
var _equip_list: VBoxContainer = null
var _stats_grid: GridContainer = null
var _ally_lbl: Label = null
var _skills_lbl: Label = null

# Tab 1: Passive Skill Tree
var _tree_header_lbl: Label = null
var _tree_canvas: Control = null
var _tree_tooltip_lbl: Label = null
var _tree_node_buttons: Dictionary = {}

# Tab 2: Map
var _full_map_ctrl: Control = null


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	call_deferred("_bind_refs")


func _bind_refs() -> void:
	var world := get_parent()
	if world == null:
		return
	_inv = world.get_node_or_null("InventoryManager")
	_prog = world.get_node_or_null("ProgressionManager")
	_quests = world.get_node_or_null("QuestManager")
	_party = world.get_node_or_null("PartyManager")
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_hero = players[0]

	if _inv != null and _inv.has_signal("inventory_changed"):
		if not _inv.inventory_changed.is_connected(_on_inventory_changed):
			_inv.inventory_changed.connect(_on_inventory_changed)
		_sync_hero_gear()
	if _full_map_ctrl != null and _full_map_ctrl.has_method("bind"):
		_full_map_ctrl.bind(world as Node2D, _hero as Node2D, _quests)
	_apply_passives_to_hero()


func _on_inventory_changed() -> void:
	_sync_hero_gear()
	if visible and _active_tab == 0:
		_refresh_gear_tab()


func _sync_hero_gear() -> void:
	if _inv == null:
		return
	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_equipment_from_inventory"):
		_hero.apply_equipment_from_inventory(_inv)


func open_tab(tab_idx: int) -> void:
	if _inv == null or _prog == null:
		_bind_refs()
	_active_tab = clampi(tab_idx, 0, 2)
	visible = true
	get_tree().paused = true
	_refresh_active_tab()
	SfxPlayer.play(self, "click", 0.03)


func close_menu() -> void:
	visible = false
	get_tree().paused = false
	SfxPlayer.play(self, "click", 0.03)


func _is_settings_blocking() -> bool:
	var world := get_parent()
	if world == null:
		return false
	var hud: Node = world.get_node_or_null("Hud")
	if hud != null and "_settings_menu" in hud:
		var sm: Node = hud._settings_menu
		if sm != null and "visible" in sm and sm.visible:
			return true
	return false


func _input(event: InputEvent) -> void:
	if _is_settings_blocking():
		return
	var target_tab: int = -1
	if event.is_action_pressed("open_inventory") or event.is_action_pressed("toggle_menu"):
		target_tab = 0
	elif event.is_action_pressed("open_skill_tree"):
		target_tab = 1
	elif event.is_action_pressed("open_map"):
		target_tab = 2

	if target_tab == -1 and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_I or ke.physical_keycode == KEY_I or ke.keycode == KEY_TAB or ke.physical_keycode == KEY_TAB:
				target_tab = 0
			elif ke.keycode == KEY_K or ke.physical_keycode == KEY_K:
				target_tab = 1
			elif ke.keycode == KEY_M or ke.physical_keycode == KEY_M:
				target_tab = 2

	if target_tab != -1:
		if visible:
			if _active_tab == target_tab:
				close_menu()
			else:
				open_tab(target_tab)
		elif not get_tree().paused:
			open_tab(target_tab)
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.04, 0.74)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var book_wrap := HBoxContainer.new()
	book_wrap.set_anchors_preset(Control.PRESET_CENTER)
	book_wrap.offset_left = -286.0
	book_wrap.offset_top = -152.0
	book_wrap.offset_right = 286.0
	book_wrap.offset_bottom = 152.0
	book_wrap.add_theme_constant_override("separation", 0)
	add_child(book_wrap)

	# 3 Clean Side Bookmark Tabs
	var tab_col := VBoxContainer.new()
	tab_col.custom_minimum_size = Vector2(54, 0)
	tab_col.add_theme_constant_override("separation", 5)
	var sp_top := Control.new()
	sp_top.custom_minimum_size = Vector2(0, 14)
	tab_col.add_child(sp_top)
	book_wrap.add_child(tab_col)

	var tab_defs := [
		["GEAR\n[I]", Color(0.68, 0.36, 0.24, 1.0)],
		["SKILLS\n[K]", Color(0.32, 0.56, 0.72, 1.0)],
		["MAP\n[M]", Color(0.36, 0.62, 0.42, 1.0)],
	]
	_tab_buttons.clear()
	for i in range(tab_defs.size()):
		var tbtn := Button.new()
		tbtn.text = tab_defs[i][0]
		tbtn.custom_minimum_size = Vector2(52, 36)
		tbtn.add_theme_font_size_override("font_size", 5)
		UiTheme.apply_to_control(tbtn)
		var idx: int = i
		tbtn.pressed.connect(func() -> void: open_tab(idx))
		tab_col.add_child(tbtn)
		_tab_buttons.append(tbtn)

	var cover := PanelContainer.new()
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.apply_to_control(cover)
	cover.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	book_wrap.add_child(cover)

	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	cover.add_child(page)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 5)
	page.add_child(main_vbox)

	var hdr_bar := PanelContainer.new()
	hdr_bar.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	main_vbox.add_child(hdr_bar)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	hdr_bar.add_child(hdr_row)

	_header_title = Label.new()
	_header_title.text = "GEAR"
	_header_title.add_theme_font_size_override("font_size", 6)
	_header_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50, 1.0))
	hdr_row.add_child(_header_title)

	_header_sub = Label.new()
	_header_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_sub.add_theme_font_size_override("font_size", 5)
	_header_sub.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94, 0.95))
	hdr_row.add_child(_header_sub)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(22, 0)
	close_btn.pressed.connect(close_menu)
	hdr_row.add_child(close_btn)

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(stack)

	_tab_pages.clear()
	_tab_pages.append(_build_gear_page(stack))
	_tab_pages.append(_build_skills_page(stack))
	_tab_pages.append(_build_map_page(stack))


func _build_gear_page(parent: Control) -> Control:
	var page := HBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 8)
	parent.add_child(page)

	# Left: Equipped Gear (5 Slots with Icons)
	var left_frame := PanelContainer.new()
	left_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(left_frame)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 5)
	left_frame.add_child(left_v)

	var eq_hdr := Label.new()
	eq_hdr.text = "EQUIPPED  (GROUND SWAP [E])"
	eq_hdr.add_theme_font_size_override("font_size", 5)
	eq_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	left_v.add_child(eq_hdr)

	_equip_list = VBoxContainer.new()
	_equip_list.add_theme_constant_override("separation", 4)
	left_v.add_child(_equip_list)

	_skills_lbl = Label.new()
	_skills_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skills_lbl.add_theme_font_size_override("font_size", 5)
	_skills_lbl.add_theme_color_override("font_color", Color(0.70, 0.92, 1.0, 1.0))
	left_v.add_child(_skills_lbl)

	# Right: Compact Hero Stat Grid + Duo Ally
	var right_frame := PanelContainer.new()
	right_frame.custom_minimum_size = Vector2(214, 0)
	right_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(right_frame)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 6)
	right_frame.add_child(right_v)

	var st_hdr := Label.new()
	st_hdr.text = "STATS"
	st_hdr.add_theme_font_size_override("font_size", 5)
	st_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	right_v.add_child(st_hdr)

	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.add_theme_constant_override("h_separation", 6)
	_stats_grid.add_theme_constant_override("v_separation", 4)
	right_v.add_child(_stats_grid)

	_ally_lbl = Label.new()
	_ally_lbl.add_theme_font_size_override("font_size", 5)
	_ally_lbl.add_theme_color_override("font_color", Color(0.58, 0.96, 0.82, 1.0))
	right_v.add_child(_ally_lbl)

	return page


func _build_skills_page(parent: Control) -> Control:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)

	_tree_header_lbl = Label.new()
	_tree_header_lbl.text = "SKILL PTS: 0"
	_tree_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tree_header_lbl.add_theme_font_size_override("font_size", 5)
	_tree_header_lbl.add_theme_color_override("font_color", Color(0.18, 0.14, 0.10, 1.0))
	page.add_child(_tree_header_lbl)

	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(canvas_frame)

	_tree_canvas = Control.new()
	_tree_canvas.custom_minimum_size = Vector2(480, 184)
	_tree_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree_canvas.draw.connect(_on_tree_canvas_draw)
	canvas_frame.add_child(_tree_canvas)

	for b in SkillTreeData.BRANCHES:
		var bl := Label.new()
		bl.text = b["name"]
		bl.position = Vector2(float(b["x"]) - 42.0, 2.0)
		bl.size = Vector2(84.0, 10.0)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.add_theme_font_size_override("font_size", 5)
		bl.add_theme_color_override("font_color", b["color"])
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tree_canvas.add_child(bl)

	_tree_node_buttons.clear()
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var pos: Vector2 = cfg["pos"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(44, 28)
		btn.size = Vector2(44, 28)
		btn.position = pos - Vector2(22.0, 14.0)
		btn.add_theme_font_size_override("font_size", 5)
		btn.mouse_entered.connect(_on_tree_node_hover.bind(nid))
		btn.pressed.connect(_on_tree_node_clicked.bind(nid))
		_tree_canvas.add_child(btn)
		_tree_node_buttons[nid] = btn

	var tip_frame := PanelContainer.new()
	tip_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(tip_frame)
	_tree_tooltip_lbl = Label.new()
	_tree_tooltip_lbl.text = "HOVER NODE TO INSPECT  ·  CLICK TO INVEST"
	_tree_tooltip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tree_tooltip_lbl.add_theme_font_size_override("font_size", 5)
	_tree_tooltip_lbl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88, 1.0))
	tip_frame.add_child(_tree_tooltip_lbl)

	return page


func _build_map_page(parent: Control) -> Control:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)

	var map_frame := PanelContainer.new()
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(map_frame)

	_full_map_ctrl = Control.new()
	_full_map_ctrl.set_script(MinimapScript)
	_full_map_ctrl.full_map_mode = true
	_full_map_ctrl.custom_minimum_size = Vector2(440, 200)
	_full_map_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_full_map_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(_full_map_ctrl)

	var legend := Label.new()
	legend.text = "WHITE:HERO   CYAN:ALLY   ORANGE:WAYSTONE   RED:BOSS"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 5)
	legend.add_theme_color_override("font_color", Color(0.18, 0.14, 0.10, 1.0))
	page.add_child(legend)

	return page


func _refresh_active_tab() -> void:
	var tab_colors := [
		Color(0.68, 0.36, 0.24, 1.0),
		Color(0.32, 0.56, 0.72, 1.0),
		Color(0.36, 0.62, 0.42, 1.0),
	]
	var titles := ["GEAR & STATS", "PASSIVE SKILLS", "WORLD MAP"]
	_header_title.text = titles[_active_tab]
	var coins_str: String = String(_inv.format_coins()) if (_inv != null and _inv.has_method("format_coins")) else "0C"
	var lv: int = int(_prog.level) if (_prog != null and "level" in _prog) else 1
	_header_sub.text = "LV %d   |   %s" % [lv, coins_str]

	for i in range(_tab_buttons.size()):
		var is_act: bool = (i == _active_tab)
		_tab_buttons[i].add_theme_stylebox_override("normal", UiTheme.get_bookmark_tab_style(is_act, tab_colors[i]))
		_tab_buttons[i].add_theme_stylebox_override("hover", UiTheme.get_bookmark_tab_style(is_act, tab_colors[i].lightened(0.12)))
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)

	match _active_tab:
		0:
			_refresh_gear_tab()
		1:
			_refresh_skills_tab()
		2:
			if _full_map_ctrl != null:
				_full_map_ctrl.queue_redraw()


func _refresh_gear_tab() -> void:
	for ch in _equip_list.get_children():
		ch.queue_free()
	for ch in _stats_grid.get_children():
		ch.queue_free()

	if _inv != null:
		var slot_defs := [
			["weapon", "WPN"],
			["offhand", "OFF"],
			["head", "HEAD"],
			["chest", "CHEST"],
			["legs", "LEGS"],
		]
		for sd in slot_defs:
			var skey: String = sd[0]
			var slbl: String = sd[1]
			var item_d: Dictionary = _inv.hero_equip.get(skey, {})
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			_equip_list.add_child(row)

			var box := PanelContainer.new()
			box.custom_minimum_size = Vector2(22, 22)
			box.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
			row.add_child(box)

			var nm_txt: String = "--"
			var stat_txt: String = ""
			if not item_d.is_empty():
				var cfg: Dictionary = ItemData.get_item(String(item_d.get("id", "")))
				nm_txt = String(cfg.get("name", "--")).to_upper()
				if int(cfg.get("damage", 0)) > 0:
					stat_txt = "%d ATK" % int(cfg.get("damage", 0))
				elif int(cfg.get("armor", 0)) > 0:
					stat_txt = "%d DEF" % int(cfg.get("armor", 0))
				var tex := TextureLoader.load_tex(String(cfg.get("icon", "")))
				if tex != null:
					var tr := TextureRect.new()
					tr.texture = tex
					tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					box.add_child(tr)

			var kl := Label.new()
			kl.text = slbl
			kl.custom_minimum_size = Vector2(36, 0)
			kl.add_theme_font_size_override("font_size", 5)
			kl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64, 0.92))
			row.add_child(kl)

			var nl := Label.new()
			nl.text = nm_txt
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.add_theme_font_size_override("font_size", 5)
			nl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
			row.add_child(nl)

			var stl := Label.new()
			stl.text = stat_txt
			stl.add_theme_font_size_override("font_size", 5)
			stl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.72, 1.0))
			row.add_child(stl)

		var wid: String = _inv.get_equipped_weapon_id(true)
		var wcfg: Dictionary = ItemData.get_item(wid)
		var wsks: Array = wcfg.get("skills", [])
		var s1: String = String(ItemData.get_active_skill(String(wsks[0])).get("name", "-")).to_upper() if wsks.size() > 0 else "-"
		var s2: String = String(ItemData.get_active_skill(String(wsks[1])).get("name", "-")).to_upper() if wsks.size() > 1 else "-"
		var tot: Dictionary = _inv.get_armor_totals(true)
		var s3: String = String(ItemData.get_active_skill(String(tot.get("armor_skill", ""))).get("name", "-")).to_upper()
		_skills_lbl.text = "[1] %s   [2] %s\n[3] %s" % [s1, s2, s3]

		var atk_v: int = int(_hero.attack_power) if (_hero != null and "attack_power" in _hero) else 24
		_add_stat_chip("ATK", str(atk_v))
		_add_stat_chip("DEF", str(int(tot.get("armor", 0))))

	if _prog != null:
		_add_stat_chip("STR", str(int(_prog.stats["str"])))
		_add_stat_chip("DEX", str(int(_prog.stats["dex"])))
		_add_stat_chip("INT", str(int(_prog.stats["int"])))
		_add_stat_chip("VIT", str(int(_prog.stats["vit"])))
		_add_stat_chip("END", str(int(_prog.stats["end"])))
		_add_stat_chip("PTS", "%dS / %dK" % [int(_prog.stat_points), int(_prog.skill_points)])
		_add_stat_chip("ORE", str(int(_prog.resources.get("iron_ore", 0))))
		_add_stat_chip("AETH", str(int(_prog.resources.get("ember_shard", 0))))

	var ally_txt: String = _party.get_hired_label() if (_party != null and _party.has_method("get_hired_label")) else "SOLO"
	_ally_lbl.text = "PARTY: %s" % ally_txt


func _add_stat_chip(k_txt: String, v_txt: String) -> void:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
	_stats_grid.add_child(pill)

	var hb := HBoxContainer.new()
	pill.add_child(hb)

	var kl := Label.new()
	kl.text = k_txt
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kl.add_theme_font_size_override("font_size", 5)
	kl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.68, 1.0))
	hb.add_child(kl)

	var vl := Label.new()
	vl.text = v_txt
	vl.add_theme_font_size_override("font_size", 5)
	vl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
	hb.add_child(vl)


func _get_ranks() -> Dictionary:
	if _prog == null or not ("tree_ranks" in _prog):
		return {}
	return _prog.tree_ranks


func _get_skill_points() -> int:
	if _prog == null or not ("skill_points" in _prog):
		return 0
	return int(_prog.skill_points)


func _is_node_available(nid: String) -> bool:
	var cfg: Dictionary = SkillTreeData.NODES.get(nid, {})
	if cfg.is_empty():
		return false
	var ranks := _get_ranks()
	if int(ranks.get(nid, 0)) >= int(cfg["max_rank"]):
		return false
	for req_id in cfg["reqs"]:
		if int(ranks.get(req_id, 0)) <= 0:
			return false
	return true


func _on_tree_node_hover(nid: String) -> void:
	var cfg: Dictionary = SkillTreeData.NODES.get(nid, {})
	if cfg.is_empty():
		return
	var ranks := _get_ranks()
	var cur := int(ranks.get(nid, 0))
	var mx := int(cfg["max_rank"])
	_tree_tooltip_lbl.text = "%s (%d/%d) — %s" % [String(cfg["name"]).to_upper(), cur, mx, cfg["desc"]]


func _on_tree_node_clicked(nid: String) -> void:
	if _prog == null:
		return
	if _get_skill_points() <= 0 or not _is_node_available(nid):
		SfxPlayer.play(self, "block", 0.04, -4.0)
		return
	var ranks := _get_ranks()
	ranks[nid] = int(ranks.get(nid, 0)) + 1
	_prog.skill_points = int(_prog.skill_points) - 1
	if _prog.has_signal("progression_changed"):
		_prog.progression_changed.emit()
	_apply_passives_to_hero()
	SfxPlayer.play(self, "skill", 0.04)
	_refresh_skills_tab()
	_on_tree_node_hover(nid)


func _apply_passives_to_hero() -> void:
	if _hero == null or not is_instance_valid(_hero):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_hero = players[0]
	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_skill_tree_passives"):
		_hero.apply_skill_tree_passives(SkillTreeData.compute_modifiers(_get_ranks()))


func _refresh_skills_tab() -> void:
	var pts := _get_skill_points()
	_tree_header_lbl.text = "SKILL PTS: %d" % pts
	var ranks := _get_ranks()
	for nid in _tree_node_buttons.keys():
		var btn: Button = _tree_node_buttons[nid]
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var cur := int(ranks.get(nid, 0))
		var mx := int(cfg["max_rank"])
		btn.text = "%s\n%d/%d" % [cfg["short"], cur, mx]
		var bcol: Color = SkillTreeData.get_branch_color(cfg["branch"])
		var sb := StyleBoxFlat.new()
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(0)
		if cur >= mx:
			sb.bg_color = bcol.darkened(0.42)
			sb.border_color = Color(1.0, 0.94, 0.56, 1.0)
		elif cur > 0:
			sb.bg_color = bcol.darkened(0.62)
			sb.border_color = bcol
		elif _is_node_available(nid):
			sb.bg_color = Color(0.12, 0.14, 0.20, 0.96)
			sb.border_color = bcol.lightened(0.15) if pts > 0 else Color(0.55, 0.52, 0.44, 0.9)
		else:
			sb.bg_color = Color(0.06, 0.07, 0.09, 0.85)
			sb.border_color = Color(0.24, 0.25, 0.30, 0.8)
		btn.add_theme_stylebox_override("normal", sb)
	_tree_canvas.queue_redraw()


func _on_tree_canvas_draw() -> void:
	var ranks := _get_ranks()
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var to_pos: Vector2 = cfg["pos"]
		var bcol: Color = SkillTreeData.get_branch_color(cfg["branch"])
		for req_id in cfg["reqs"]:
			var req_cfg: Dictionary = SkillTreeData.NODES.get(req_id, {})
			if req_cfg.is_empty():
				continue
			var from_pos: Vector2 = req_cfg["pos"]
			var both_unlocked := int(ranks.get(nid, 0)) > 0 and int(ranks.get(req_id, 0)) > 0
			var parent_unlocked := int(ranks.get(req_id, 0)) > 0
			var line_col := bcol if both_unlocked else (bcol.darkened(0.4) if parent_unlocked else Color(0.26, 0.28, 0.34, 0.75))
			_tree_canvas.draw_line(from_pos, to_pos, line_col, 2.0 if both_unlocked else 1.2)
