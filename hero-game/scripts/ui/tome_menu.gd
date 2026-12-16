extends CanvasLayer

const ItemData = preload("res://scripts/data/item_data.gd")
const SkillTreeData = preload("res://scripts/data/skill_tree_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const MinimapScript = preload("res://scripts/ui/minimap_panel.gd")

# Unified Gungeon-style Ammonomicon Tome:
# 0 = BAG & GEAR [I]
# 1 = PASSIVE SKILL TREE [K]
# 2 = JOURNAL & HERO STATS [TAB]
# 3 = WORLD MAP [M]
var _active_tab: int = 0

var _inv: Node = null
var _prog: Node = null
var _quests: Node = null
var _hero: Node = null
var _party: Node = null

var _showing_hero: bool = true
var _active_chest_title: String = ""
var _active_chest_slots: Array[Dictionary] = []
var _has_chest_open: bool = false

# Drag / held cursor item
var _held_item: Dictionary = {}

# UI Containers
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _header_title: Label = null
var _header_sub: Label = null

# Tab 0: Bag & Gear
var _hero_tab_btn: Button = null
var _comp_tab_btn: Button = null
var _equip_grid: VBoxContainer = null
var _stats_label: Label = null
var _bag_grid: GridContainer = null
var _money_grid: HBoxContainer = null
var _ammo_grid: HBoxContainer = null
var _coins_label: Label = null
var _chest_box: VBoxContainer = null
var _chest_title_lbl: Label = null
var _chest_grid: GridContainer = null

# Tab 1: Passive Skill Tree
var _tree_header_lbl: Label = null
var _tree_canvas: Control = null
var _tree_tooltip_lbl: Label = null
var _tree_node_buttons: Dictionary = {}

# Tab 2: Journal & Hero Stats
var _journal_stats_box: VBoxContainer = null
var _journal_quests_box: VBoxContainer = null

# Tab 3: World Map
var _full_map_ctrl: Control = null

# Floating Tooltip & Drag Ghost
var _tooltip_panel: PanelContainer = null
var _tooltip_label: Label = null
var _held_sprite: TextureRect = null
var _held_qty_lbl: Label = null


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
		_sync_hero_and_companion_gear()
	if _full_map_ctrl != null and _full_map_ctrl.has_method("bind"):
		_full_map_ctrl.bind(world as Node2D, _hero as Node2D, _quests)
	_apply_passives_to_hero()


func _on_inventory_changed() -> void:
	_sync_hero_and_companion_gear()
	if visible and _active_tab == 0:
		_refresh_bag_tab()


func _sync_hero_and_companion_gear() -> void:
	if _inv == null:
		return
	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_equipment_from_inventory"):
		_hero.apply_equipment_from_inventory(_inv)
	if _party != null and "active_companions" in _party and not _party.active_companions.is_empty():
		var main_comp: Node = _party.active_companions[0]
		if main_comp != null and is_instance_valid(main_comp) and main_comp.has_method("apply_custom_equipment"):
			main_comp.apply_custom_equipment(_inv)


func open_tab(tab_idx: int) -> void:
	if _inv == null or _prog == null:
		_bind_refs()
	if tab_idx != 0:
		_has_chest_open = false
		_active_chest_title = ""
		_active_chest_slots = []
	_active_tab = clampi(tab_idx, 0, 3)
	visible = true
	get_tree().paused = true
	_refresh_active_tab()
	SfxPlayer.play(self, "click", 0.03)


func open_with_chest(title: String, slots_arr: Array[Dictionary]) -> void:
	if _inv == null or _prog == null:
		_bind_refs()
	_has_chest_open = true
	_active_chest_title = title
	_active_chest_slots = slots_arr
	_active_tab = 0
	visible = true
	get_tree().paused = true
	_refresh_active_tab()
	SfxPlayer.play(self, "chest", 0.04)


func close_menu() -> void:
	if not _held_item.is_empty() and _inv != null:
		_inv.add_item(_held_item["id"], int(_held_item["qty"]))
		_held_item = {}
		_update_held_visual()
	visible = false
	_has_chest_open = false
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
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
	if event.is_action_pressed("open_inventory"):
		target_tab = 0
	elif event.is_action_pressed("open_skill_tree"):
		target_tab = 1
	elif event.is_action_pressed("toggle_menu"):
		target_tab = 2
	elif event.is_action_pressed("open_map"):
		target_tab = 3

	if target_tab == -1 and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_I or ke.physical_keycode == KEY_I:
				target_tab = 0
			elif ke.keycode == KEY_K or ke.physical_keycode == KEY_K:
				target_tab = 1
			elif ke.keycode == KEY_TAB or ke.physical_keycode == KEY_TAB:
				target_tab = 2
			elif ke.keycode == KEY_M or ke.physical_keycode == KEY_M:
				target_tab = 3

	if target_tab != -1:
		if visible:
			if _active_tab == target_tab:
				close_menu()
			else:
				open_tab(target_tab)
		elif not get_tree().paused:
			open_tab(target_tab)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	var mp := get_viewport().get_mouse_position()
	if _held_sprite != null and _held_sprite.visible:
		_held_sprite.position = mp + Vector2(6, 6)
	if _tooltip_panel != null and _tooltip_panel.visible:
		var vp_sz := get_viewport().get_visible_rect().size
		var tx := clampf(mp.x + 10.0, 4.0, vp_sz.x - _tooltip_panel.size.x - 4.0)
		var ty := clampf(mp.y + 10.0, 4.0, vp_sz.y - _tooltip_panel.size.y - 4.0)
		_tooltip_panel.position = Vector2(tx, ty)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.04, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	# Centered book wrapper: left bookmark tabs + burgundy leather tome cover
	var book_wrap := HBoxContainer.new()
	book_wrap.set_anchors_preset(Control.PRESET_CENTER)
	book_wrap.offset_left = -308.0
	book_wrap.offset_top = -164.0
	book_wrap.offset_right = 308.0
	book_wrap.offset_bottom = 164.0
	book_wrap.add_theme_constant_override("separation", 0)
	add_child(book_wrap)

	# Side-mounted Bookmark Tabs (Gungeon Ammonomicon style)
	var tab_col := VBoxContainer.new()
	tab_col.custom_minimum_size = Vector2(58, 0)
	tab_col.add_theme_constant_override("separation", 4)
	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 14)
	tab_col.add_child(spacer_top)
	book_wrap.add_child(tab_col)

	var tab_defs := [
		["BAG\n[I]", Color(0.68, 0.36, 0.24, 1.0)],
		["SKILLS\n[K]", Color(0.32, 0.56, 0.72, 1.0)],
		["JOURNAL\n[TAB]", Color(0.56, 0.36, 0.68, 1.0)],
		["MAP\n[M]", Color(0.36, 0.62, 0.42, 1.0)],
	]
	_tab_buttons.clear()
	for i in range(tab_defs.size()):
		var tbtn := Button.new()
		tbtn.text = tab_defs[i][0]
		tbtn.custom_minimum_size = Vector2(56, 36)
		tbtn.add_theme_font_size_override("font_size", 5)
		UiTheme.apply_to_control(tbtn)
		var idx: int = i
		tbtn.pressed.connect(func() -> void: open_tab(idx))
		tab_col.add_child(tbtn)
		_tab_buttons.append(tbtn)

	# Outer Leather Tome Cover
	var cover := PanelContainer.new()
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.apply_to_control(cover)
	cover.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	book_wrap.add_child(cover)

	# Inner Parchment/Slate Page
	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	cover.add_child(page)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 4)
	page.add_child(main_vbox)

	# Header Bar inside Tome
	var hdr_bar := PanelContainer.new()
	hdr_bar.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	main_vbox.add_child(hdr_bar)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	hdr_bar.add_child(hdr_row)

	_header_title = Label.new()
	_header_title.text = "ADVENTURER'S TOME"
	_header_title.add_theme_font_size_override("font_size", 6)
	_header_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
	hdr_row.add_child(_header_title)

	_header_sub = Label.new()
	_header_sub.text = ""
	_header_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_sub.add_theme_font_size_override("font_size", 5)
	_header_sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94, 0.95))
	hdr_row.add_child(_header_sub)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [ESC]"
	close_btn.pressed.connect(close_menu)
	hdr_row.add_child(close_btn)

	# Page Stack
	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(stack)

	_tab_pages.clear()
	_tab_pages.append(_build_bag_page(stack))
	_tab_pages.append(_build_skills_page(stack))
	_tab_pages.append(_build_journal_page(stack))
	_tab_pages.append(_build_map_page(stack))

	# Floating Tooltip Panel
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.visible = false
	_tooltip_panel.z_index = 60
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_tooltip_panel)
	_tooltip_panel.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	_tooltip_label = Label.new()
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("font_size", 5)
	_tooltip_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86, 1.0))
	_tooltip_panel.add_child(_tooltip_label)
	add_child(_tooltip_panel)

	# Floating Held-Item Ghost Icon (for drag-and-drop)
	_held_sprite = TextureRect.new()
	_held_sprite.visible = false
	_held_sprite.custom_minimum_size = Vector2(20, 20)
	_held_sprite.size = Vector2(20, 20)
	_held_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_held_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held_sprite.z_index = 70
	_held_qty_lbl = Label.new()
	_held_qty_lbl.position = Vector2(10, 10)
	_held_qty_lbl.add_theme_font_size_override("font_size", 5)
	_held_qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held_sprite.add_child(_held_qty_lbl)
	add_child(_held_sprite)


func _build_bag_page(parent: Control) -> Control:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cols)

	# LEFT: Equipment (Hero / Aegis)
	var left_frame := PanelContainer.new()
	left_frame.custom_minimum_size = Vector2(146, 0)
	left_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	cols.add_child(left_frame)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 3)
	left_frame.add_child(left_col)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 3)
	left_col.add_child(tab_row)
	_hero_tab_btn = Button.new()
	_hero_tab_btn.text = "HERO"
	_hero_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_tab_btn.pressed.connect(func() -> void:
		_showing_hero = true
		_refresh_bag_tab()
		SfxPlayer.play(self, "click", 0.02)
	)
	tab_row.add_child(_hero_tab_btn)

	_comp_tab_btn = Button.new()
	_comp_tab_btn.text = "AEGIS"
	_comp_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comp_tab_btn.pressed.connect(func() -> void:
		_showing_hero = false
		_refresh_bag_tab()
		SfxPlayer.play(self, "click", 0.02)
	)
	tab_row.add_child(_comp_tab_btn)

	_equip_grid = VBoxContainer.new()
	_equip_grid.add_theme_constant_override("separation", 2)
	left_col.add_child(_equip_grid)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 5)
	_stats_label.add_theme_color_override("font_color", Color(0.84, 0.94, 0.98, 1.0))
	left_col.add_child(_stats_label)

	# CENTER: Backpack + Money & Ammo
	var mid_frame := PanelContainer.new()
	mid_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	cols.add_child(mid_frame)

	var mid_col := VBoxContainer.new()
	mid_col.add_theme_constant_override("separation", 4)
	mid_frame.add_child(mid_col)

	var bag_hdr := HBoxContainer.new()
	mid_col.add_child(bag_hdr)
	var bag_lbl := Label.new()
	bag_lbl.text = "BACKPACK (32)  LMB:DRAG  RMB:EQUIP"
	bag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_lbl.add_theme_font_size_override("font_size", 5)
	bag_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.64, 1.0))
	bag_hdr.add_child(bag_lbl)

	var sort_bag_btn := Button.new()
	sort_bag_btn.text = "SORT"
	sort_bag_btn.pressed.connect(func() -> void:
		if _inv != null:
			_inv.sort_container(_inv.backpack)
			SfxPlayer.play(self, "click", 0.05)
	)
	bag_hdr.add_child(sort_bag_btn)

	_bag_grid = GridContainer.new()
	_bag_grid.columns = 8
	_bag_grid.add_theme_constant_override("h_separation", 2)
	_bag_grid.add_theme_constant_override("v_separation", 2)
	mid_col.add_child(_bag_grid)

	var ma_row := HBoxContainer.new()
	ma_row.add_theme_constant_override("separation", 8)
	mid_col.add_child(ma_row)

	var money_col := VBoxContainer.new()
	money_col.add_theme_constant_override("separation", 2)
	ma_row.add_child(money_col)
	_coins_label = Label.new()
	_coins_label.text = "COINS"
	_coins_label.add_theme_font_size_override("font_size", 5)
	_coins_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	money_col.add_child(_coins_label)
	_money_grid = HBoxContainer.new()
	_money_grid.add_theme_constant_override("separation", 2)
	money_col.add_child(_money_grid)

	var ammo_col := VBoxContainer.new()
	ammo_col.add_theme_constant_override("separation", 2)
	ma_row.add_child(ammo_col)
	var ammo_lbl := Label.new()
	ammo_lbl.text = "AMMO"
	ammo_lbl.add_theme_font_size_override("font_size", 5)
	ammo_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0, 1.0))
	ammo_col.add_child(ammo_lbl)
	_ammo_grid = HBoxContainer.new()
	_ammo_grid.add_theme_constant_override("separation", 2)
	ammo_col.add_child(_ammo_grid)

	# RIGHT: Storage / Dungeon Chest (only visible when opened via chest)
	_chest_box = VBoxContainer.new()
	_chest_box.custom_minimum_size = Vector2(142, 0)
	_chest_box.add_theme_constant_override("separation", 3)
	cols.add_child(_chest_box)

	var ch_frame := PanelContainer.new()
	ch_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	_chest_box.add_child(ch_frame)

	var ch_inner := VBoxContainer.new()
	ch_inner.add_theme_constant_override("separation", 3)
	ch_frame.add_child(ch_inner)

	_chest_title_lbl = Label.new()
	_chest_title_lbl.text = "CHEST"
	_chest_title_lbl.add_theme_font_size_override("font_size", 5)
	_chest_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
	ch_inner.add_child(_chest_title_lbl)

	_chest_grid = GridContainer.new()
	_chest_grid.columns = 5
	_chest_grid.add_theme_constant_override("h_separation", 2)
	_chest_grid.add_theme_constant_override("v_separation", 2)
	ch_inner.add_child(_chest_grid)

	var btn_row1 := HBoxContainer.new()
	btn_row1.add_theme_constant_override("separation", 2)
	ch_inner.add_child(btn_row1)
	var loot_all_btn := Button.new()
	loot_all_btn.text = "LOOT ALL"
	loot_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loot_all_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.loot_all_from(_active_chest_slots)
			SfxPlayer.play(self, "coin", 0.06)
	)
	btn_row1.add_child(loot_all_btn)

	var dep_all_btn := Button.new()
	dep_all_btn.text = "DEPOSIT"
	dep_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dep_all_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.deposit_all_to(_active_chest_slots)
			SfxPlayer.play(self, "click", 0.04)
	)
	btn_row1.add_child(dep_all_btn)

	var btn_row2 := HBoxContainer.new()
	btn_row2.add_theme_constant_override("separation", 2)
	ch_inner.add_child(btn_row2)
	var qstack_btn := Button.new()
	qstack_btn.text = "Q-STACK"
	qstack_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qstack_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.quick_stack_to(_active_chest_slots)
			SfxPlayer.play(self, "click", 0.05)
	)
	btn_row2.add_child(qstack_btn)

	var sort_ch_btn := Button.new()
	sort_ch_btn.text = "SORT"
	sort_ch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sort_ch_btn.pressed.connect(func() -> void:
		if _inv != null and _has_chest_open:
			_inv.sort_container(_active_chest_slots)
			SfxPlayer.play(self, "click", 0.05)
	)
	btn_row2.add_child(sort_ch_btn)

	return page


func _build_skills_page(parent: Control) -> Control:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)

	_tree_header_lbl = Label.new()
	_tree_header_lbl.text = "AVAILABLE SKILL POINTS: 0"
	_tree_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tree_header_lbl.add_theme_font_size_override("font_size", 5)
	_tree_header_lbl.add_theme_color_override("font_color", Color(0.18, 0.14, 0.10, 1.0))
	page.add_child(_tree_header_lbl)

	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(canvas_frame)

	_tree_canvas = Control.new()
	_tree_canvas.custom_minimum_size = Vector2(510, 196)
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
	_tree_tooltip_lbl.text = "Hover any passive node to inspect bonuses. Click an available node to invest 1 Skill Point."
	_tree_tooltip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tree_tooltip_lbl.add_theme_font_size_override("font_size", 5)
	_tree_tooltip_lbl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88, 1.0))
	tip_frame.add_child(_tree_tooltip_lbl)

	return page


func _build_journal_page(parent: Control) -> Control:
	var page := HBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 8)
	parent.add_child(page)

	# Left Page: Hero Stats (Gungeon Ammonomicon parchment tag pills)
	var left_frame := PanelContainer.new()
	left_frame.custom_minimum_size = Vector2(210, 0)
	left_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(left_frame)

	_journal_stats_box = VBoxContainer.new()
	_journal_stats_box.add_theme_constant_override("separation", 4)
	left_frame.add_child(_journal_stats_box)

	# Right Page: Active & Completed Quests / Contracts
	var right_frame := PanelContainer.new()
	right_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(right_frame)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_frame.add_child(scroll)

	_journal_quests_box = VBoxContainer.new()
	_journal_quests_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_quests_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_journal_quests_box)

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
	_full_map_ctrl.custom_minimum_size = Vector2(460, 220)
	_full_map_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_full_map_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(_full_map_ctrl)

	var legend := Label.new()
	legend.text = "WHITE:HERO   CYAN:PARTY   ORANGE:WAYSTONE   GOLD:QUEST   RED:BOSS"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 5)
	legend.add_theme_color_override("font_color", Color(0.18, 0.14, 0.10, 1.0))
	page.add_child(legend)

	return page


func _refresh_active_tab() -> void:
	var tab_colors := [
		Color(0.68, 0.36, 0.24, 1.0),
		Color(0.32, 0.56, 0.72, 1.0),
		Color(0.56, 0.36, 0.68, 1.0),
		Color(0.36, 0.62, 0.42, 1.0),
	]
	var titles := [
		"BAG & EQUIPMENT",
		"PASSIVE SKILL TREE",
		"HERO JOURNAL & CONTRACTS",
		"WORLD MAP",
	]
	_header_title.text = titles[_active_tab]
	var coins_str: String = String(_inv.format_coins()) if (_inv != null and _inv.has_method("format_coins")) else "0C"
	var lv: int = int(_prog.level) if (_prog != null and "level" in _prog) else 1
	_header_sub.text = "LV %d   |   COINS: %s   |   [Q] SWAP WEAPON" % [lv, coins_str]

	for i in range(_tab_buttons.size()):
		var is_act: bool = (i == _active_tab)
		_tab_buttons[i].add_theme_stylebox_override("normal", UiTheme.get_bookmark_tab_style(is_act, tab_colors[i]))
		_tab_buttons[i].add_theme_stylebox_override("hover", UiTheme.get_bookmark_tab_style(is_act, tab_colors[i].lightened(0.12)))
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)

	match _active_tab:
		0:
			_refresh_bag_tab()
		1:
			_refresh_skills_tab()
		2:
			_refresh_journal_tab()
		3:
			if _full_map_ctrl != null:
				_full_map_ctrl.queue_redraw()


# ==================== TAB 0: BAG & EQUIPMENT ====================

func _refresh_bag_tab() -> void:
	if _inv == null:
		return
	_hero_tab_btn.add_theme_stylebox_override("normal", UiTheme.get_active_tab_style() if _showing_hero else UiTheme.get_rpg_theme().get_stylebox("normal", "Button"))
	_comp_tab_btn.add_theme_stylebox_override("normal", UiTheme.get_active_tab_style() if not _showing_hero else UiTheme.get_rpg_theme().get_stylebox("normal", "Button"))

	for ch in _equip_grid.get_children():
		ch.queue_free()
	var eq_dict: Dictionary = _inv.hero_equip if _showing_hero else _inv.main_comp_equip
	var slot_labels := [
		["weapon", "WPN"],
		["offhand", "OFF"],
		["head", "HD"],
		["chest", "CH"],
		["legs", "LG"],
	]
	for pair in slot_labels:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_equip_grid.add_child(row)
		var btn := _make_slot_button(eq_dict.get(pair[0], {}), "equip", pair[0])
		row.add_child(btn)
		var nm_lbl := Label.new()
		var item_d: Dictionary = eq_dict.get(pair[0], {})
		nm_lbl.text = "%s: %s" % [pair[1], ItemData.get_item(item_d["id"]).get("name", "-") if not item_d.is_empty() else "-"]
		nm_lbl.add_theme_font_size_override("font_size", 5)
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm_lbl)

	var tot: Dictionary = _inv.get_armor_totals(_showing_hero)
	var set_str := "NONE"
	if String(tot["active_set"]) != "":
		set_str = ItemData.get_set_bonus(tot["active_set"]).get("name", tot["active_set"])
	var arm_sk_name := String(ItemData.get_active_skill(tot["armor_skill"]).get("name", "-"))
	_stats_label.text = "ARMOR:%d  P:%d%% F:%d%% A:%d%%\nSET: %s\nSKILL [3]: %s" % [
		int(tot["armor"]), int(tot["res_phys"]), int(tot["res_fire"]), int(tot["res_arcane"]), set_str, arm_sk_name
	]

	for ch in _bag_grid.get_children():
		ch.queue_free()
	for i in range(_inv.backpack.size()):
		_bag_grid.add_child(_make_slot_button(_inv.backpack[i], "bag", i))

	_coins_label.text = "COINS (%s)" % _inv.format_coins()
	for ch in _money_grid.get_children():
		ch.queue_free()
	for i in range(_inv.money_slots.size()):
		_money_grid.add_child(_make_slot_button(_inv.money_slots[i], "money", i))

	for ch in _ammo_grid.get_children():
		ch.queue_free()
	for i in range(_inv.ammo_slots.size()):
		_ammo_grid.add_child(_make_slot_button(_inv.ammo_slots[i], "ammo", i))

	_chest_box.visible = _has_chest_open
	if _has_chest_open:
		_chest_title_lbl.text = _active_chest_title
		for ch in _chest_grid.get_children():
			ch.queue_free()
		for i in range(_active_chest_slots.size()):
			_chest_grid.add_child(_make_slot_button(_active_chest_slots[i], "chest", i))


func _make_slot_button(slot_data: Dictionary, container_kind: String, slot_key) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(22, 22)
	btn.add_theme_stylebox_override("normal", UiTheme.get_slot_box_style())
	if not slot_data.is_empty():
		var cfg: Dictionary = ItemData.get_item(slot_data["id"])
		var tex := TextureLoader.load_tex(String(cfg.get("icon", "")))
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 2.0
			tr.offset_top = 2.0
			tr.offset_right = -2.0
			tr.offset_bottom = -2.0
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(tr)
		if int(slot_data.get("qty", 1)) > 1:
			var ql := Label.new()
			ql.text = str(int(slot_data["qty"]))
			ql.position = Vector2(2, 11)
			ql.add_theme_font_size_override("font_size", 5)
			ql.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72, 1.0))
			ql.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(ql)

	btn.mouse_entered.connect(func() -> void:
		if not slot_data.is_empty():
			_tooltip_label.text = ItemData.format_tooltip(slot_data["id"], int(slot_data.get("qty", 1)))
			_tooltip_panel.visible = true
			_tooltip_panel.reset_size()
	)
	btn.mouse_exited.connect(func() -> void:
		_tooltip_panel.visible = false
	)
	btn.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed:
				if mb.button_index == MOUSE_BUTTON_LEFT:
					_handle_slot_left_click(container_kind, slot_key)
				elif mb.button_index == MOUSE_BUTTON_RIGHT:
					_handle_slot_right_click(container_kind, slot_key)
	)
	return btn


func _get_slot(container_kind: String, slot_key) -> Dictionary:
	match container_kind:
		"bag":
			return _inv.backpack[int(slot_key)]
		"money":
			return _inv.money_slots[int(slot_key)]
		"ammo":
			return _inv.ammo_slots[int(slot_key)]
		"chest":
			return _active_chest_slots[int(slot_key)]
		"equip":
			var eq: Dictionary = _inv.hero_equip if _showing_hero else _inv.main_comp_equip
			return eq.get(String(slot_key), {})
	return {}


func _set_slot(container_kind: String, slot_key, val: Dictionary) -> void:
	match container_kind:
		"bag":
			_inv.backpack[int(slot_key)] = val
		"money":
			_inv.money_slots[int(slot_key)] = val
		"ammo":
			_inv.ammo_slots[int(slot_key)] = val
		"chest":
			_active_chest_slots[int(slot_key)] = val
		"equip":
			var eq: Dictionary = _inv.hero_equip if _showing_hero else _inv.main_comp_equip
			eq[String(slot_key)] = val


func _can_place_in(container_kind: String, slot_key, item: Dictionary) -> bool:
	if item.is_empty():
		return true
	var cfg: Dictionary = ItemData.get_item(item["id"])
	if container_kind == "equip":
		return String(cfg.get("slot", "")) == String(slot_key)
	if container_kind == "money":
		return String(cfg.get("type", "")) == "money"
	if container_kind == "ammo":
		return String(cfg.get("type", "")) == "ammo"
	return true


func _handle_slot_left_click(container_kind: String, slot_key) -> void:
	var cur := _get_slot(container_kind, slot_key)
	if _held_item.is_empty():
		if cur.is_empty():
			return
		_held_item = cur.duplicate()
		_set_slot(container_kind, slot_key, {})
		SfxPlayer.play(self, "hover", 0.06)
	else:
		if not _can_place_in(container_kind, slot_key, _held_item):
			SfxPlayer.play(self, "block", 0.04, -4.0)
			return
		if not cur.is_empty() and cur["id"] == _held_item["id"] and ItemData.is_stackable(cur["id"]):
			var max_s := int(ItemData.get_item(cur["id"]).get("max_stack", 99))
			var total := int(cur["qty"]) + int(_held_item["qty"])
			if total <= max_s:
				cur["qty"] = total
				_set_slot(container_kind, slot_key, cur)
				_held_item = {}
			else:
				cur["qty"] = max_s
				_set_slot(container_kind, slot_key, cur)
				_held_item["qty"] = total - max_s
		else:
			var prev := cur.duplicate()
			_set_slot(container_kind, slot_key, _held_item.duplicate())
			_held_item = prev
		if container_kind == "equip" and _inv.has_method("enforce_two_handed_rule"):
			_inv.enforce_two_handed_rule(_showing_hero)
		SfxPlayer.play(self, "click", 0.04)
	_update_held_visual()
	_inv.inventory_changed.emit()


func _handle_slot_right_click(container_kind: String, slot_key) -> void:
	var cur := _get_slot(container_kind, slot_key)
	if cur.is_empty():
		return
	if container_kind == "bag":
		if _inv.equip_from_backpack(int(slot_key), _showing_hero):
			SfxPlayer.play(self, "click", 0.04)
		elif _has_chest_open:
			if _inv._insert_into_array(_active_chest_slots, cur["id"], int(cur["qty"])):
				_inv.backpack[int(slot_key)] = {}
				_inv.inventory_changed.emit()
				SfxPlayer.play(self, "click", 0.04)
	elif container_kind == "chest":
		if _inv.add_item(cur["id"], int(cur["qty"])):
			_active_chest_slots[int(slot_key)] = {}
			_inv.inventory_changed.emit()
			SfxPlayer.play(self, "coin", 0.06)
	elif container_kind == "equip":
		if _inv.add_item(cur["id"], int(cur["qty"])):
			_set_slot("equip", slot_key, {})
			_inv.inventory_changed.emit()
			SfxPlayer.play(self, "click", 0.04)


func _update_held_visual() -> void:
	if _held_item.is_empty():
		_held_sprite.visible = false
		return
	var cfg: Dictionary = ItemData.get_item(_held_item["id"])
	_held_sprite.texture = TextureLoader.load_tex(String(cfg.get("icon", "")))
	_held_qty_lbl.text = str(int(_held_item["qty"])) if int(_held_item.get("qty", 1)) > 1 else ""
	_held_sprite.visible = true


# ==================== TAB 1: PASSIVE SKILL TREE ====================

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
	var status := "MAXED" if cur >= mx else ("AVAILABLE" if _is_node_available(nid) else "LOCKED")
	_tree_tooltip_lbl.text = "%s (%d/%d) [%s] — %s" % [String(cfg["name"]).to_upper(), cur, mx, status, cfg["desc"]]


func _on_tree_node_clicked(nid: String) -> void:
	if _prog == null:
		return
	if _get_skill_points() <= 0:
		SfxPlayer.play(self, "block", 0.04, -4.0)
		_tree_tooltip_lbl.text = "NO SKILL POINTS! Visit the Waykeeper or defeat foes to level up."
		return
	if not _is_node_available(nid):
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
	_tree_header_lbl.text = "AVAILABLE SKILL POINTS: %d   (VISIT THE WAYKEEPER AT ANY WAYSTONE TO LEVEL STATS)" % pts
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
		sb.set_corner_radius_all(2)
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


# ==================== TAB 2: JOURNAL & HERO STATS ====================

func _add_stat_pill(parent: VBoxContainer, label_txt: String, val_txt: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var k_lbl := Label.new()
	k_lbl.text = label_txt
	k_lbl.custom_minimum_size = Vector2(76, 0)
	k_lbl.add_theme_font_size_override("font_size", 5)
	k_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.72, 1.0))
	row.add_child(k_lbl)

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.add_theme_stylebox_override("panel", UiTheme.get_parchment_tag_style())
	row.add_child(pill)

	var v_lbl := Label.new()
	v_lbl.text = val_txt
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_lbl.add_theme_font_size_override("font_size", 5)
	v_lbl.add_theme_color_override("font_color", Color(0.55, 0.14, 0.14, 1.0))
	pill.add_child(v_lbl)


func _refresh_journal_tab() -> void:
	for ch in _journal_stats_box.get_children():
		ch.queue_free()
	for ch in _journal_quests_box.get_children():
		ch.queue_free()

	var s_hdr := Label.new()
	s_hdr.text = "HERO ATTRIBUTES"
	s_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_hdr.add_theme_font_size_override("font_size", 6)
	s_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52, 1.0))
	_journal_stats_box.add_child(s_hdr)

	if _prog != null:
		_add_stat_pill(_journal_stats_box, "LEVEL", "%d (XP %d/%d)" % [int(_prog.level), int(_prog.xp), int(_prog.xp_to_next)])
		_add_stat_pill(_journal_stats_box, "ATTACK", str(int(_hero.attack_power) if (_hero != null and "attack_power" in _hero) else int(_prog.get_attack_power())))
		_add_stat_pill(_journal_stats_box, "STR / DEX", "%d  /  %d" % [int(_prog.stats["str"]), int(_prog.stats["dex"])])
		_add_stat_pill(_journal_stats_box, "INT / VIT", "%d  /  %d" % [int(_prog.stats["int"]), int(_prog.stats["vit"])])
		_add_stat_pill(_journal_stats_box, "ENDURANCE", str(int(_prog.stats["end"])))
		_add_stat_pill(_journal_stats_box, "ORE / AETHER", "%d  /  %d" % [int(_prog.resources.get("iron_ore", 0)), int(_prog.resources.get("ember_shard", 0))])
		_add_stat_pill(_journal_stats_box, "UNSPENT PTS", "STAT:%d  SKL:%d" % [int(_prog.stat_points), int(_prog.skill_points)])

	var note := Label.new()
	note.text = "COMBAT CODEX: Tap [LMB] 3-Hit Combo | Hold [LMB >0.2s] 3-Stage Heavy Charge | [RMB/F] Guard & Cyan [!] Counter-Parry | [SPACE] Dodge & Crimson [X] Perfect Dodge | [1][2] Weapon Skills | [3] Armor Skill | [Q] Quick-Swap | [R] Sunleaf Tonic."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 5)
	note.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86, 0.90))
	_journal_stats_box.add_child(note)

	var q_hdr := Label.new()
	q_hdr.text = "ACTIVE & COMPLETED CONTRACTS"
	q_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_hdr.add_theme_font_size_override("font_size", 6)
	q_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52, 1.0))
	_journal_quests_box.add_child(q_hdr)

	if _quests != null and "quests" in _quests:
		var any_shown := false
		for qid in _quests.quests.keys():
			var q: Dictionary = _quests.quests[qid]
			var st: String = String(q.get("status", "available"))
			if st == "available":
				continue
			any_shown = true
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
			_journal_quests_box.add_child(card)
			var ql := Label.new()
			var badge := "[CLAIM AT BOARD]" if st == "ready" else ("[DONE]" if st == "claimed" else "[%d/%d]" % [int(q.get("progress", 0)), int(q.get("goal", 1))])
			ql.text = "%s  %s\n%s" % [String(q.get("title", qid)).to_upper(), badge, String(q.get("desc", ""))]
			ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ql.add_theme_font_size_override("font_size", 5)
			ql.add_theme_color_override("font_color", Color(0.48, 1.0, 0.65, 1.0) if st == "ready" else (Color(0.68, 0.72, 0.76, 0.85) if st == "claimed" else Color(0.96, 0.92, 0.78, 1.0)))
			card.add_child(ql)
		if not any_shown:
			var empty_l := Label.new()
			empty_l.text = "No active contracts yet.\nInspect the Haven Notice Board [E] in Haven Hamlet to accept monster hunts and boss bounties!"
			empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_l.add_theme_font_size_override("font_size", 5)
			empty_l.add_theme_color_override("font_color", Color(0.80, 0.84, 0.88, 0.92))
			_journal_quests_box.add_child(empty_l)
