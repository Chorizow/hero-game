extends CanvasLayer

const ItemData = preload("res://scripts/data/item_data.gd")
const SkillTreeData = preload("res://scripts/data/skill_tree_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
# 3-Tab Leather-Bound Adventurer's Tome with Silk Bookmark Ribbons:
# 0 = GEAR & STATS [I / TAB]
# 1 = PASSIVE SKILLS [K]
# 2 = QUESTS [J]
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
var _header_res_row: HBoxContainer = null

# Tab 0: Gear & Stats
var _equip_list: VBoxContainer = null
var _stats_grid: GridContainer = null
var _ally_lbl: Label = null
var _skills_lbl: Label = null
var _gear_inspect_lbl: Label = null

# Tab 1: Passive Skill Tree (5-Tier 27-Node Scrollable Constellation)
var _tree_header_lbl: Label = null
var _tree_scroll: ScrollContainer = null
var _tree_canvas: Control = null
var _tree_tooltip_title: Label = null
var _tree_tooltip_desc: Label = null
var _tree_hovered_nid: String = ""
var _tree_node_icons: Dictionary = {}
var _tree_anim_t: float = 0.0

# Tab 2: Quests & Missions Flyer Board
var _quests_grid: GridContainer = null


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_preload_tree_icons()
	_build_ui()
	visible = false
	call_deferred("_bind_refs")


func _preload_tree_icons() -> void:
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var ip: String = String(cfg.get("icon", ""))
		if ip != "":
			var tex := TextureLoader.load_tex(ip)
			if tex != null:
				_tree_node_icons[nid] = tex


func _process(delta: float) -> void:
	if not visible or _active_tab != 1:
		return
	_tree_anim_t += delta * 3.5
	if _tree_canvas != null:
		_tree_canvas.queue_redraw()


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
		var sm = hud._settings_menu
		if sm != null and "visible" in sm and sm.visible:
			return true
	return false


func _input(event: InputEvent) -> void:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	var world: Node = get_parent()
	if world != null and world.get_node_or_null("WardrobeLayer") != null:
		return
	if _is_settings_blocking():
		return
	var target_tab: int = -1
	if event.is_action_pressed("open_inventory") or event.is_action_pressed("toggle_menu"):
		target_tab = 0
	elif event.is_action_pressed("open_skill_tree"):
		target_tab = 1

	if target_tab == -1 and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_I or ke.physical_keycode == KEY_I or ke.keycode == KEY_TAB or ke.physical_keycode == KEY_TAB:
				target_tab = 0
			elif ke.keycode == KEY_K or ke.physical_keycode == KEY_K:
				target_tab = 1
			elif ke.keycode == KEY_J or ke.physical_keycode == KEY_J:
				target_tab = 2

	if target_tab != -1:
		if visible:
			if _active_tab == target_tab:
				close_menu()
			else:
				open_tab(target_tab)
			get_viewport().set_input_as_handled()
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
	book_wrap.offset_left = -266.0
	book_wrap.offset_top = -152.0
	book_wrap.offset_right = 266.0
	book_wrap.offset_bottom = 152.0
	book_wrap.add_theme_constant_override("separation", 0)
	add_child(book_wrap)

	# 4 Woven Silk Ribbon Bookmarks tucked flush against the left leather spine
	var tab_col := VBoxContainer.new()
	tab_col.custom_minimum_size = Vector2(48, 0)
	tab_col.add_theme_constant_override("separation", 4)
	var sp_top := Control.new()
	sp_top.custom_minimum_size = Vector2(0, 16)
	tab_col.add_child(sp_top)
	book_wrap.add_child(tab_col)

	var tab_defs: Array = [
		{"kind": "gear", "key": "I", "tip": "GEAR & STATS [I]", "col": Color(0.62, 0.22, 0.18, 1.0)},
		{"kind": "skills", "key": "K", "tip": "PASSIVE SKILLS [K]", "col": Color(0.24, 0.42, 0.56, 1.0)},
		{"kind": "quests", "key": "J", "tip": "QUEST BOARD [J]", "col": Color(0.68, 0.48, 0.18, 1.0)},
	]
	_tab_buttons.clear()
	for i in range(tab_defs.size()):
		var td: Dictionary = tab_defs[i]
		var tbtn := Button.new()
		tbtn.text = ""
		tbtn.tooltip_text = String(td["tip"])
		tbtn.custom_minimum_size = Vector2(46, 28)
		tbtn.size_flags_horizontal = Control.SIZE_SHRINK_END
		UiTheme.apply_to_control(tbtn)

		var pad := MarginContainer.new()
		pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 9)
		pad.add_theme_constant_override("margin_right", 2)
		tbtn.add_child(pad)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_child(row)

		var ico := TextureRect.new()
		ico.texture = UiTheme.get_tome_tab_icon(String(td["kind"]))
		ico.custom_minimum_size = Vector2(12, 12)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ico)

		var kcap := TextureRect.new()
		kcap.texture = UiTheme.get_keycap_texture(String(td["key"]))
		kcap.custom_minimum_size = Vector2(9, 10)
		kcap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kcap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		kcap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		kcap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		kcap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(kcap)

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
	main_vbox.add_theme_constant_override("separation", 6)
	page.add_child(main_vbox)

	var hdr_bar := PanelContainer.new()
	hdr_bar.add_theme_stylebox_override("panel", UiTheme.get_stat_pill_style())
	main_vbox.add_child(hdr_bar)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	hdr_bar.add_child(hdr_row)

	_header_title = Label.new()
	_header_title.text = "GEAR"
	_header_title.add_theme_font_size_override("font_size", 6)
	_header_title.add_theme_color_override("font_color", Color(0.32, 0.14, 0.06, 1.0))
	hdr_row.add_child(_header_title)

	_header_res_row = HBoxContainer.new()
	_header_res_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_res_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_header_res_row.add_theme_constant_override("separation", 8)
	hdr_row.add_child(_header_res_row)
	_header_sub = Label.new()
	_header_sub.visible = false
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
	_tab_pages.append(_build_quests_page(stack))


func _build_gear_page(parent: Control) -> Control:
	var page := HBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 6)
	parent.add_child(page)

	# Left: Equipped Gear (5 Slots with Icons) + Scroll-safe Tattered Parchment Inspect Box
	var left_frame := PanelContainer.new()
	left_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.clip_contents = true
	left_frame.add_theme_stylebox_override("panel", UiTheme.get_parchment_card_style())
	page.add_child(left_frame)

	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 3)
	left_frame.add_child(left_v)

	var eq_hdr := Label.new()
	eq_hdr.text = "EQUIPPED  (GROUND SWAP [E])"
	eq_hdr.add_theme_font_size_override("font_size", 5)
	eq_hdr.add_theme_color_override("font_color", Color(0.36, 0.16, 0.07, 1.0))
	left_v.add_child(eq_hdr)

	_equip_list = VBoxContainer.new()
	_equip_list.add_theme_constant_override("separation", 2)
	left_v.add_child(_equip_list)

	_skills_lbl = Label.new()
	_skills_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skills_lbl.add_theme_font_size_override("font_size", 4)
	_skills_lbl.add_theme_color_override("font_color", Color(0.14, 0.28, 0.48, 1.0))
	left_v.add_child(_skills_lbl)

	var insp_frame := PanelContainer.new()
	insp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_frame.clip_contents = true
	insp_frame.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	left_v.add_child(insp_frame)

	var insp_scroll := ScrollContainer.new()
	insp_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	insp_frame.add_child(insp_scroll)

	var insp_pad := MarginContainer.new()
	insp_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_pad.add_theme_constant_override("margin_right", 6)
	insp_scroll.add_child(insp_pad)

	_gear_inspect_lbl = Label.new()
	_gear_inspect_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_inspect_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gear_inspect_lbl.add_theme_font_size_override("font_size", 4)
	_gear_inspect_lbl.add_theme_color_override("font_color", Color(0.18, 0.12, 0.07, 1.0))
	_gear_inspect_lbl.text = "HOVER ANY EQUIPPED SLOT FOR FULL STATS"
	insp_pad.add_child(_gear_inspect_lbl)

	# Right: Compact Hero Stat Grid + Party
	var right_frame := PanelContainer.new()
	right_frame.custom_minimum_size = Vector2(192, 0)
	right_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_frame.clip_contents = true
	right_frame.add_theme_stylebox_override("panel", UiTheme.get_parchment_card_style())
	page.add_child(right_frame)

	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 4)
	right_frame.add_child(right_v)

	var st_hdr := Label.new()
	st_hdr.text = "STATS & RESOURCES"
	st_hdr.add_theme_font_size_override("font_size", 5)
	st_hdr.add_theme_color_override("font_color", Color(0.36, 0.16, 0.07, 1.0))
	right_v.add_child(st_hdr)

	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.add_theme_constant_override("h_separation", 4)
	_stats_grid.add_theme_constant_override("v_separation", 3)
	right_v.add_child(_stats_grid)

	_ally_lbl = Label.new()
	_ally_lbl.add_theme_font_size_override("font_size", 4)
	_ally_lbl.add_theme_color_override("font_color", Color(0.12, 0.36, 0.24, 1.0))
	right_v.add_child(_ally_lbl)

	return page


func _build_skills_page(parent: Control) -> Control:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)

	_tree_header_lbl = Label.new()
	_tree_header_lbl.text = "PERMANENT XP: 0   |   INVESTED: 0   |   SCROLL FOR TIERS I-V"
	_tree_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tree_header_lbl.add_theme_font_size_override("font_size", 5)
	_tree_header_lbl.add_theme_color_override("font_color", Color(0.26, 0.14, 0.07, 1.0))
	page.add_child(_tree_header_lbl)

	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(canvas_frame)

	_tree_scroll = ScrollContainer.new()
	_tree_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	canvas_frame.add_child(_tree_scroll)

	_tree_canvas = Control.new()
	_tree_canvas.custom_minimum_size = Vector2(376.0, SkillTreeData.CANVAS_SIZE.y)
	_tree_canvas.size = Vector2(376.0, SkillTreeData.CANVAS_SIZE.y)
	_tree_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_tree_canvas.draw.connect(_on_tree_canvas_draw)
	_tree_canvas.gui_input.connect(_on_tree_canvas_gui_input)
	_tree_scroll.add_child(_tree_canvas)

	var tip_frame := PanelContainer.new()
	UiTheme.apply_to_control(tip_frame)
	tip_frame.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	page.add_child(tip_frame)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 1)
	tip_frame.add_child(tvb)

	_tree_tooltip_title = Label.new()
	_tree_tooltip_title.text = "HOVER OR CLICK ANY CONSTELLATION NODE  (SCROLL FOR TIERS I-V)"
	_tree_tooltip_title.add_theme_font_size_override("font_size", 5)
	_tree_tooltip_title.add_theme_color_override("font_color", Color(0.28, 0.14, 0.08, 1.0))
	tvb.add_child(_tree_tooltip_title)

	_tree_tooltip_desc = Label.new()
	_tree_tooltip_desc.text = "Unlock parent nodes to ascend toward Tier V Keystones. Invest Skill Points earned from leveling."
	_tree_tooltip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tree_tooltip_desc.add_theme_font_size_override("font_size", 5)
	_tree_tooltip_desc.add_theme_color_override("font_color", Color(0.20, 0.13, 0.09, 1.0))
	tvb.add_child(_tree_tooltip_desc)

	return page


func _build_quests_page(parent: Control) -> Control:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 5)
	parent.add_child(page)

	# Dark aged-wood notice board backing so pinned parchment flyers pop cleanly on a grid
	var board_frame := PanelContainer.new()
	board_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_frame.clip_contents = true
	board_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	page.add_child(board_frame)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board_frame.add_child(scroll)

	var grid_pad := MarginContainer.new()
	grid_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_pad.add_theme_constant_override("margin_left", 4)
	grid_pad.add_theme_constant_override("margin_right", 6)
	grid_pad.add_theme_constant_override("margin_top", 4)
	grid_pad.add_theme_constant_override("margin_bottom", 4)
	scroll.add_child(grid_pad)

	_quests_grid = GridContainer.new()
	_quests_grid.columns = 2
	_quests_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_grid.add_theme_constant_override("h_separation", 8)
	_quests_grid.add_theme_constant_override("v_separation", 8)
	grid_pad.add_child(_quests_grid)

	var tip_lbl := Label.new()
	tip_lbl.text = "ACCEPT MORE CONTRACTS AT THE HAVEN QUEST BOARD OR BY TALKING TO VILLAGERS."
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.add_theme_font_size_override("font_size", 4)
	tip_lbl.add_theme_color_override("font_color", Color(0.32, 0.20, 0.11, 1.0))
	page.add_child(tip_lbl)

	return page


func _refresh_quests_tab() -> void:
	if _quests_grid == null:
		return
	for ch in _quests_grid.get_children():
		ch.queue_free()

	var ink_muted := Color(0.46, 0.34, 0.22, 1.0)

	# 1) Current Haven Preparation / Guide Objective
	var world := get_parent()
	var guide := world.get_node_or_null("HavenGuide") if world != null else null
	if guide != null and guide.has_method("get_current_objective"):
		var obj: Dictionary = guide.call("get_current_objective")
		if not obj.is_empty():
			_add_quest_flyer(String(obj.get("title", "HAVEN GUIDE")), String(obj.get("step", "")), String(obj.get("hint", "")), "GUIDE", Color(0.56, 0.32, 0.06, 1.0), "")

	# 2) Ready, Active, and Claimed Quests pinned as parchment flyers on the 2-column grid
	var any_quests: bool = false
	if _quests != null and "quests" in _quests:
		var q_arr: Array = _quests.quests
		for status_pass in ["ready", "active", "claimed"]:
			for q_v in q_arr:
				var q: Dictionary = q_v as Dictionary
				if String(q.get("status", "")) != status_pass:
					continue
				any_quests = true
				var qid: String = String(q.get("id", ""))
				var title_s: String = String(q.get("title", "CONTRACT"))
				var prog_s: String = "%d/%d  ·  %s" % [int(q.get("progress", 0)), int(q.get("goal", 1)), String(q.get("region", "Wilds")).to_upper()]
				var rew_s: String = "%dG  %dXP" % [int(q.get("gold", 0)), int(q.get("xp", 0))]
				if int(q.get("ore", 0)) > 0:
					rew_s += "  %dO" % int(q.get("ore", 0))
				if int(q.get("ember", 0)) > 0:
					rew_s += "  %dA" % int(q.get("ember", 0))
				var badge: String = "READY" if status_pass == "ready" else ("ACTIVE" if status_pass == "active" else "DONE")
				var bcol: Color = Color(0.14, 0.44, 0.18, 1.0) if status_pass == "ready" else (Color(0.54, 0.22, 0.10, 1.0) if status_pass == "active" else ink_muted)
				_add_quest_flyer(title_s, prog_s, rew_s, badge, bcol, qid if status_pass == "ready" else "")

	if not any_quests and _quests_grid.get_child_count() == 0:
		_add_quest_flyer("NO ACTIVE CONTRACTS", "HAVEN BOARD", "Visit the Haven Quest Board or speak with villagers for bounties.", "EMPTY", ink_muted, "")


func _add_quest_flyer(title_s: String, sub_s: String, rew_s: String, badge_s: String, badge_col: Color, claim_id: String) -> void:
	var flyer := PanelContainer.new()
	flyer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flyer.custom_minimum_size = Vector2(0, 62)
	flyer.add_theme_stylebox_override("panel", UiTheme.get_parchment_card_style())
	_quests_grid.add_child(flyer)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	flyer.add_child(vb)

	# Top Pin + Status Tag Row
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 4)
	vb.add_child(top_row)

	var pin := ColorRect.new()
	pin.custom_minimum_size = Vector2(4, 4)
	pin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pin.color = badge_col
	top_row.add_child(pin)

	var badge_lbl := Label.new()
	badge_lbl.text = badge_s
	badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_lbl.add_theme_font_size_override("font_size", 4)
	badge_lbl.add_theme_color_override("font_color", badge_col)
	top_row.add_child(badge_lbl)

	var tl := Label.new()
	tl.text = title_s.to_upper()
	tl.clip_text = true
	tl.add_theme_font_size_override("font_size", 5)
	tl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.05, 1.0))
	vb.add_child(tl)

	var sl := Label.new()
	sl.text = sub_s
	sl.clip_text = true
	sl.add_theme_font_size_override("font_size", 4)
	sl.add_theme_color_override("font_color", Color(0.32, 0.21, 0.12, 0.96))
	vb.add_child(sl)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 4)
	vb.add_child(foot)

	if rew_s != "":
		var hl := Label.new()
		hl.text = rew_s
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hl.clip_text = true
		hl.add_theme_font_size_override("font_size", 4)
		hl.add_theme_color_override("font_color", Color(0.44, 0.24, 0.06, 1.0))
		foot.add_child(hl)

	if claim_id != "" and _quests != null and _quests.has_method("claim_quest"):
		var cbtn := Button.new()
		cbtn.text = "CLAIM"
		cbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cbtn.add_theme_font_size_override("font_size", 4)
		UiTheme.apply_to_control(cbtn)
		var cid := claim_id
		cbtn.pressed.connect(func() -> void:
			_quests.claim_quest(cid)
			_refresh_active_tab()
		)
		foot.add_child(cbtn)


func _refresh_active_tab() -> void:
	var tab_colors := [
		Color(0.62, 0.22, 0.18, 1.0),
		Color(0.24, 0.42, 0.56, 1.0),
		Color(0.68, 0.48, 0.18, 1.0),
	]
	var titles := ["GEAR & STATS", "PASSIVE SKILLS", "QUEST BOARD"]
	_header_title.text = titles[_active_tab]
	var gold_v: int = int(_inv.get_total_coins()) if (_inv != null and _inv.has_method("get_total_coins")) else (int(_prog.gold) if (_prog != null and "gold" in _prog) else 0)
	var lv: int = int(_prog.level) if (_prog != null and "level" in _prog) else 1
	var xp_v: int = int(_prog.xp) if (_prog != null and "xp" in _prog) else 0
	var ore_v: int = int(_prog.resources.get("iron_ore", 0)) if (_prog != null and "resources" in _prog) else 0
	var emb_v: int = int(_prog.resources.get("ember_shard", 0)) if (_prog != null and "resources" in _prog) else 0
	if _header_res_row != null:
		for ch in _header_res_row.get_children():
			ch.queue_free()
		var lv_lbl := Label.new()
		lv_lbl.text = "LV %d" % lv
		lv_lbl.add_theme_font_size_override("font_size", 5)
		lv_lbl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.09, 1.0))
		UiTheme.apply_to_control(lv_lbl)
		_header_res_row.add_child(lv_lbl)
		_header_res_row.add_child(UiTheme.make_resource_badge("gold", str(gold_v), 5, Color(0.48, 0.28, 0.04, 1.0), 8.0))
		_header_res_row.add_child(UiTheme.make_resource_badge("xp", str(xp_v), 5, Color(0.14, 0.40, 0.22, 1.0), 8.0))
		_header_res_row.add_child(UiTheme.make_resource_badge("ore", str(ore_v), 5, Color(0.28, 0.30, 0.36, 1.0), 8.0))
		_header_res_row.add_child(UiTheme.make_resource_badge("ember", str(emb_v), 5, Color(0.16, 0.38, 0.56, 1.0), 8.0))

	for i in range(_tab_buttons.size()):
		var is_act: bool = (i == _active_tab)
		_tab_buttons[i].custom_minimum_size = Vector2(46, 28) if is_act else Vector2(40, 26)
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
			_refresh_quests_tab()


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
			box.custom_minimum_size = Vector2(18, 18)
			box.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
			row.add_child(box)

			var nm_txt: String = "--"
			var nm_col := Color(0.38, 0.28, 0.18, 0.90)
			var stat_txt: String = ""
			if not item_d.is_empty():
				var iid: String = String(item_d.get("id", ""))
				var cfg: Dictionary = ItemData.get_item(iid)
				var rar: int = ItemData.get_item_rarity(iid)
				nm_txt = String(cfg.get("name", "--")).to_upper()
				nm_col = UiTheme.get_ink_rarity_color(rar)
				if int(cfg.get("damage", 0)) > 0:
					stat_txt = "%d ATK" % int(cfg.get("damage", 0))
				elif int(cfg.get("armor", 0)) > 0:
					stat_txt = "%d DEF" % int(cfg.get("armor", 0))
				var tex := TextureLoader.load_tex(String(cfg.get("icon", "")))
				if tex != null:
					var tr := TextureRect.new()
					tr.texture = tex
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tr.custom_minimum_size = Vector2(14, 14)
					tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					box.add_child(tr)

			var kl := Label.new()
			kl.text = slbl
			kl.custom_minimum_size = Vector2(28, 0)
			kl.add_theme_font_size_override("font_size", 5)
			kl.add_theme_color_override("font_color", Color(0.36, 0.24, 0.14, 1.0))
			row.add_child(kl)

			var nl := Label.new()
			nl.text = nm_txt
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.clip_text = true
			nl.add_theme_font_size_override("font_size", 5)
			nl.add_theme_color_override("font_color", nm_col)
			row.add_child(nl)

			var stl := Label.new()
			stl.text = stat_txt
			stl.add_theme_font_size_override("font_size", 5)
			stl.add_theme_color_override("font_color", Color(0.12, 0.42, 0.20, 1.0))
			row.add_child(stl)

			if not item_d.is_empty():
				var hover_id: String = String(item_d.get("id", ""))
				var hover_tip: String = ItemData.format_tooltip(hover_id)
				row.mouse_filter = Control.MOUSE_FILTER_STOP
				row.tooltip_text = hover_tip
				row.mouse_entered.connect(func() -> void:
					if _gear_inspect_lbl != null:
						_gear_inspect_lbl.text = hover_tip
				)

		var wid: String = _inv.get_equipped_weapon_id(true)
		if _gear_inspect_lbl != null:
			_gear_inspect_lbl.text = ItemData.format_tooltip(wid)
		var wcfg: Dictionary = ItemData.get_item(wid)
		var wsks: Array = wcfg.get("skills", [])
		var s1: String = String(ItemData.get_active_skill(String(wsks[0])).get("name", "-")).to_upper() if wsks.size() > 0 else "-"
		var s2: String = String(ItemData.get_active_skill(String(wsks[1])).get("name", "-")).to_upper() if wsks.size() > 1 else "-"
		var tot: Dictionary = _inv.get_armor_totals(true)
		var s3: String = String(ItemData.get_active_skill(String(tot.get("armor_skill", ""))).get("name", "-")).to_upper()
		_skills_lbl.text = "[1] %s   [2] %s\n[3] %s" % [s1, s2, s3]

		var atk_v: int = int(_hero.attack_power) if (_hero != null and "attack_power" in _hero) else 24
		var spd_v: float = float(_hero.weapon_speed_mult) if (_hero != null and "weapon_speed_mult" in _hero) else 1.0
		var crt_v: int = int(roundf(float(_hero.weapon_crit_chance) * 100.0)) if (_hero != null and "weapon_crit_chance" in _hero) else 5
		_add_stat_chip("ATK", str(atk_v))
		_add_stat_chip("DEF", str(int(tot.get("armor", 0))))
		_add_stat_chip("CRIT", "%d%%" % crt_v)
		_add_stat_chip("SPD", "%.2fx" % spd_v)

	if _prog != null:
		_add_stat_chip("STR", str(int(_prog.stats["str"])))
		_add_stat_chip("DEX", str(int(_prog.stats["dex"])))
		_add_stat_chip("INT", str(int(_prog.stats["int"])))
		_add_stat_chip("VIT", str(int(_prog.stats["vit"])))
		_add_stat_chip("END", str(int(_prog.stats["end"])))
		_add_stat_chip("XP", str(int(_prog.xp)))
		_add_stat_chip("ORE", str(int(_prog.resources.get("iron_ore", 0))))
		_add_stat_chip("AETH", str(int(_prog.resources.get("ember_shard", 0))))

	var ally_txt: String = _party.get_hired_label() if (_party != null and _party.has_method("get_hired_label")) else "SOLO"
	_ally_lbl.text = "PARTY: %s" % ally_txt


func _add_stat_chip(k_txt: String, v_txt: String) -> void:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.add_theme_stylebox_override("panel", UiTheme.get_stat_pill_style())
	_stats_grid.add_child(pill)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	pill.add_child(hb)

	var kl := Label.new()
	kl.text = k_txt
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kl.add_theme_font_size_override("font_size", 5)
	kl.add_theme_color_override("font_color", Color(0.28, 0.19, 0.11, 1.0))
	hb.add_child(kl)

	var vl := Label.new()
	vl.text = v_txt
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.add_theme_font_size_override("font_size", 5)
	vl.add_theme_color_override("font_color", Color(0.42, 0.18, 0.06, 1.0))
	hb.add_child(vl)


func _get_ranks() -> Dictionary:
	if _prog == null or not ("tree_ranks" in _prog):
		return {}
	return _prog.tree_ranks


func _get_available_xp() -> int:
	if _prog == null or not ("xp" in _prog):
		return 0
	return int(_prog.xp)


func _get_node_xp_cost(cfg: Dictionary) -> int:
	var tier_num: int = int(cfg.get("tier", 1))
	if _prog != null and _prog.has_method("get_skill_node_xp_cost"):
		return int(_prog.get_skill_node_xp_cost(tier_num))
	return 100 * tier_num


func _scale_tree_pos(raw_pos: Vector2) -> Vector2:
	var sx: float = 376.0 / maxf(1.0, SkillTreeData.CANVAS_SIZE.x)
	return Vector2(roundf(raw_pos.x * sx), raw_pos.y)


func _is_node_available(nid: String) -> bool:
	var cfg: Dictionary = SkillTreeData.NODES.get(nid, {})
	if cfg.is_empty():
		return false
	var ranks := _get_ranks()
	if int(ranks.get(nid, 0)) >= int(cfg["max_rank"]):
		return false
	var reqs: Array = cfg["reqs"]
	if reqs.is_empty():
		return true
	for req_id in reqs:
		if int(ranks.get(req_id, 0)) > 0:
			return true
	return false


func _hit_test_tree_node(local_pos: Vector2) -> String:
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var pos: Vector2 = _scale_tree_pos(cfg["pos"])
		var hit_r: float = 19.0 if bool(cfg.get("keystone", false)) else (15.0 if bool(cfg.get("major", false)) else 13.0)
		if local_pos.distance_to(pos) <= hit_r:
			return String(nid)
	return ""


func _on_tree_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var hit: String = _hit_test_tree_node(mm.position)
		if hit != _tree_hovered_nid:
			_tree_hovered_nid = hit
			if hit != "":
				_on_tree_node_hover(hit)
				SfxPlayer.play(self, "hover", 0.08, -8.0)
			_tree_canvas.queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var hit_c: String = _hit_test_tree_node(mb.position)
			if hit_c != "":
				_on_tree_node_clicked(hit_c)


func _on_tree_node_hover(nid: String) -> void:
	var cfg: Dictionary = SkillTreeData.NODES.get(nid, {})
	if cfg.is_empty():
		return
	var ranks := _get_ranks()
	var cur := int(ranks.get(nid, 0))
	var mx := int(cfg["max_rank"])
	var tier_num: int = int(cfg.get("tier", 1))
	var xp_cost: int = _get_node_xp_cost(cfg)
	var tag: String = "KEYSTONE" if bool(cfg.get("keystone", false)) else ("MAJOR" if bool(cfg.get("major", false)) else "TIER %d" % tier_num)
	var status: String = "MAXED" if cur >= mx else (("COST: %d XP" % xp_cost) if _is_node_available(nid) else "LOCKED — UNLOCK PARENT")
	_tree_tooltip_title.text = "[%s] %s  (%d/%d)  —  %s" % [tag, String(cfg["name"]).to_upper(), cur, mx, status]
	_tree_tooltip_desc.text = String(cfg["desc"])


func _on_tree_node_clicked(nid: String) -> void:
	if _prog == null:
		return
	var cfg: Dictionary = SkillTreeData.NODES.get(nid, {})
	if cfg.is_empty():
		return
	_on_tree_node_hover(nid)
	if not _is_node_available(nid):
		SfxPlayer.play(self, "block", 0.04, -4.0)
		return
	var xp_cost: int = _get_node_xp_cost(cfg)
	if _get_available_xp() < xp_cost:
		SfxPlayer.play(self, "block", 0.04, -4.0)
		_tree_tooltip_title.text = "NEED %d XP (HAVE %d XP)" % [xp_cost, _get_available_xp()]
		_tree_tooltip_desc.text = "Slay monsters in dungeon runs to earn permanent XP (never lost on death)."
		return
	var ranks := _get_ranks()
	ranks[nid] = int(ranks.get(nid, 0)) + 1
	_prog.xp = int(_prog.xp) - xp_cost
	if _prog.has_signal("progression_changed"):
		_prog.progression_changed.emit()
	_apply_passives_to_hero()
	SfxPlayer.play(self, "skill", 0.04)
	_refresh_active_tab()
	_on_tree_node_hover(nid)


func _apply_passives_to_hero() -> void:
	if _hero == null or not is_instance_valid(_hero):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_hero = players[0]
	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_skill_tree_passives"):
		_hero.apply_skill_tree_passives(SkillTreeData.compute_modifiers(_get_ranks()))


func _refresh_skills_tab() -> void:
	var xp_now := _get_available_xp()
	var total_ranks: int = 0
	var ranks := _get_ranks()
	for k in ranks.keys():
		total_ranks += int(ranks[k])
	_tree_header_lbl.text = "PERMANENT XP: %d   |   INVESTED: %d   |   SCROLL FOR TIERS I-V" % [xp_now, total_ranks]
	if _tree_canvas != null:
		_tree_canvas.queue_redraw()


func _on_tree_canvas_draw() -> void:
	var c := _tree_canvas
	var sz := c.size
	var font := UiTheme.get_pixel_font()
	var ink := Color(0.05, 0.04, 0.07, 1.0)
	var ranks := _get_ranks()
	var xp_now := _get_available_xp()
	var pulse: float = 0.74 + 0.26 * sin(_tree_anim_t)
	var sx: float = 376.0 / maxf(1.0, SkillTreeData.CANVAS_SIZE.x)

	# 1) Deep starry obsidian backdrop with 3 vertical branch lanes
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.07, 0.07, 0.11, 1.0))

	for b in SkillTreeData.BRANCHES:
		var bx: float = roundf(float(b["x"]) * sx)
		var bcol: Color = b["color"]
		var lane := Rect2(Vector2(bx - 56.0, 4.0), Vector2(112.0, sz.y - 8.0))
		c.draw_rect(lane, Color(bcol.r * 0.14, bcol.g * 0.14, bcol.b * 0.14, 0.36))
		PixelDraw.draw_pixel_box_outline(c, lane, Color(bcol.r, bcol.g, bcol.b, 0.24), 1.0)
		var bname: String = String(b["name"])
		var bsub: String = String(b.get("subtitle", ""))
		var tw: float = font.get_string_size(bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		c.draw_string(font, Vector2(bx - tw * 0.5 + 1.0, 15.0), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, ink)
		c.draw_string(font, Vector2(bx - tw * 0.5, 14.0), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, bcol)
		var sw: float = font.get_string_size(bsub, HORIZONTAL_ALIGNMENT_LEFT, -1, 4).x
		c.draw_string(font, Vector2(bx - sw * 0.5, 22.0), bsub, HORIZONTAL_ALIGNMENT_LEFT, -1, 4, Color(0.76, 0.72, 0.66, 0.72))

	var tier_ys: Array[float] = [42.0, 112.0, 186.0, 264.0, 342.0]
	var tier_roman: Array[String] = ["I", "II", "III", "IV", "V"]
	for ti in range(tier_ys.size()):
		var ty: float = tier_ys[ti]
		c.draw_line(Vector2(6.0, ty), Vector2(sz.x - 6.0, ty), Color(0.45, 0.42, 0.52, 0.14), 1.0)
		c.draw_string(font, Vector2(6.0, ty + 3.0), tier_roman[ti], HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.62, 0.58, 0.50, 0.55))

	# 2) Glowing Rune Connector Lines
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var to_pos: Vector2 = _scale_tree_pos(cfg["pos"])
		var bcol: Color = SkillTreeData.get_branch_color(cfg["branch"])
		var cur_rank: int = int(ranks.get(nid, 0))
		for req_id in cfg["reqs"]:
			var req_cfg: Dictionary = SkillTreeData.NODES.get(req_id, {})
			if req_cfg.is_empty():
				continue
			var from_pos: Vector2 = _scale_tree_pos(req_cfg["pos"])
			var parent_rank: int = int(ranks.get(req_id, 0))
			var both_unlocked: bool = (cur_rank > 0 and parent_rank > 0)
			var can_flow: bool = (parent_rank > 0)
			c.draw_line(from_pos, to_pos, ink, 5.0 if both_unlocked else 3.0)
			if both_unlocked:
				c.draw_line(from_pos, to_pos, Color(bcol.r, bcol.g, bcol.b, 0.95), 2.5)
				c.draw_line(from_pos, to_pos, Color(1.0, 0.96, 0.76, 0.75 * pulse), 1.0)
			elif can_flow:
				c.draw_line(from_pos, to_pos, bcol.darkened(0.32), 1.8)
			else:
				c.draw_line(from_pos, to_pos, Color(0.24, 0.25, 0.32, 0.78), 1.2)

	# 3) Ornate Pixel-Art Node Sockets
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var pos: Vector2 = _scale_tree_pos(cfg["pos"])
		var bcol: Color = SkillTreeData.get_branch_color(cfg["branch"])
		var cur: int = int(ranks.get(nid, 0))
		var mx: int = int(cfg["max_rank"])
		var is_keystone: bool = bool(cfg.get("keystone", false))
		var is_major: bool = bool(cfg.get("major", false))
		var is_avail: bool = _is_node_available(nid)
		var can_afford: bool = xp_now >= _get_node_xp_cost(cfg)
		var is_hover: bool = (nid == _tree_hovered_nid)

		var rad: float = 16.0 if is_keystone else (13.0 if is_major else 11.0)
		var fill_col := Color(0.10, 0.10, 0.14, 0.98)
		var rim_col := Color(0.32, 0.32, 0.38, 0.92)
		if cur >= mx:
			fill_col = bcol.darkened(0.45)
			rim_col = Color(1.0, 0.92, 0.46, 1.0)
		elif cur > 0:
			fill_col = bcol.darkened(0.62)
			rim_col = bcol
		elif is_avail:
			fill_col = Color(0.15, 0.16, 0.23, 0.98)
			rim_col = bcol.lightened(0.18) if can_afford else Color(0.60, 0.56, 0.46, 0.92)

		if is_hover:
			rim_col = Color(1.0, 0.98, 0.72, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad + 4.5, Color(bcol.r, bcol.g, bcol.b, 0.28), 1.0, Color(1.0, 0.94, 0.56, 0.85))
		elif is_avail and can_afford and cur == 0:
			PixelDraw.draw_pixel_diamond(c, pos, rad + 3.0, Color(bcol.r, bcol.g, bcol.b, 0.16 * pulse), 1.0)

		if is_keystone:
			PixelDraw.draw_pixel_diamond(c, pos, rad + 2.5, ink, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad + 1.0, rim_col, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad - 2.0, fill_col, 1.0)
			var sq := Rect2(pos - Vector2(rad * 0.62, rad * 0.62), Vector2(rad * 1.24, rad * 1.24))
			PixelDraw.draw_pixel_box_outline(c, sq, rim_col, 1.0)
		elif is_major:
			PixelDraw.draw_pixel_diamond(c, pos, rad + 2.0, ink, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad, rim_col, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad - 2.0, fill_col, 1.0)
		else:
			var box := Rect2(pos - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
			c.draw_rect(box.grow(1.5), ink)
			c.draw_rect(box, rim_col)
			c.draw_rect(box.grow(-1.5), fill_col)
			c.draw_rect(Rect2(box.position, Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))
			c.draw_rect(Rect2(Vector2(box.end.x - 2.0, box.position.y), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))
			c.draw_rect(Rect2(Vector2(box.position.x, box.end.y - 2.0), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))
			c.draw_rect(Rect2(box.end - Vector2(2.0, 2.0), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))

		var tex: Texture2D = _tree_node_icons.get(nid, null) as Texture2D
		if tex != null:
			var isz: float = 16.0 if is_keystone else (14.0 if is_major else 12.0)
			var mod := Color.WHITE if (cur > 0 or is_avail) else Color(0.42, 0.42, 0.48, 0.88)
			c.draw_texture_rect(tex, Rect2(pos - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz)), false, mod)

		var pip_w: float = 3.5
		var pip_gap: float = 2.0
		var total_w: float = float(mx) * pip_w + float(maxi(0, mx - 1)) * pip_gap
		var px0: float = pos.x - total_w * 0.5
		var py: float = pos.y + rad + 3.5
		for p_i in range(mx):
			var pr := Rect2(Vector2(px0 + float(p_i) * (pip_w + pip_gap), py), Vector2(pip_w, 3.0))
			c.draw_rect(pr.grow(0.8), ink)
			var pcol: Color = Color(1.0, 0.92, 0.46, 1.0) if (p_i < cur) else Color(0.24, 0.24, 0.30, 0.92)
			c.draw_rect(pr, pcol)

		if is_keystone:
			var ktxt: String = String(cfg["name"]).to_upper()
			var ktw: float = font.get_string_size(ktxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 5).x
			c.draw_string(font, Vector2(pos.x - ktw * 0.5 + 1.0, py + 11.0), ktxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
			c.draw_string(font, Vector2(pos.x - ktw * 0.5, py + 10.0), ktxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(1.0, 0.92, 0.52, 1.0) if cur > 0 else bcol)
