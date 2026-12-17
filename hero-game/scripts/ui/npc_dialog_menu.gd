extends CanvasLayer

const ItemData = preload("res://scripts/data/item_data.gd")
const VocationData = preload("res://scripts/data/vocation_data.gd")
const PortraitData = preload("res://scripts/data/portrait_data.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _npc_name: String = ""
var _npc_role: String = ""
var _role_title: String = ""
var _status_msg: String = ""
var _pending_stats: Dictionary = {"str": 0, "dex": 0, "int": 0, "vit": 0, "end": 0}

var _panel: PanelContainer = null
var _portrait_rect: TextureRect = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _coin_lbl: Label = null
var _res_bar: HBoxContainer = null
var _content_box: VBoxContainer = null
var _status_lbl: Label = null


func _ready() -> void:
	layer = 27
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func open_for_npc(p_name: String, p_role: String, p_title: String) -> void:
	_npc_name = p_name
	_npc_role = p_role
	_role_title = p_title
	_status_msg = ""
	_pending_stats = {"str": 0, "dex": 0, "int": 0, "vit": 0, "end": 0}
	visible = true
	_set_hero_dialogue_lock(true)
	_rebuild()


func close_menu() -> void:
	visible = false
	_set_hero_dialogue_lock(false)
	SfxPlayer.play(self, "click", 0.03)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.04, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -132.0
	_panel.offset_top = -86.0
	_panel.offset_right = 132.0
	_panel.offset_bottom = 86.0
	UiTheme.apply_to_control(_panel)
	_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(_panel)

	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	_panel.add_child(page)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	page.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	vbox.add_child(top)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(42, 42)
	p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pf_sb := StyleBoxFlat.new()
	pf_sb.bg_color = Color(0.15, 0.11, 0.08, 1.0)
	pf_sb.border_color = Color(0.56, 0.43, 0.24, 1.0)
	pf_sb.set_border_width_all(1)
	pf_sb.set_content_margin_all(3.0)
	p_frame.add_theme_stylebox_override("panel", pf_sb)
	top.add_child(p_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(34, 34)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p_frame.add_child(_portrait_rect)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 2)
	top.add_child(title_col)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 6)
	_title_lbl.add_theme_color_override("font_color", Color(0.32, 0.13, 0.05, 1.0))
	title_col.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.add_theme_font_size_override("font_size", 4)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.34, 0.23, 0.14, 0.96))
	title_col.add_child(_subtitle_lbl)

	_res_bar = HBoxContainer.new()
	_res_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_res_bar.add_theme_constant_override("separation", 6)
	top.add_child(_res_bar)
	_coin_lbl = Label.new()
	_coin_lbl.visible = false
	top.add_child(_coin_lbl)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.custom_minimum_size = Vector2(22, 0)
	close_btn.pressed.connect(close_menu)
	top.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var scroll_pad := MarginContainer.new()
	scroll_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_pad.add_theme_constant_override("margin_left", 2)
	scroll_pad.add_theme_constant_override("margin_right", 6)
	scroll_pad.add_theme_constant_override("margin_top", 2)
	scroll_pad.add_theme_constant_override("margin_bottom", 4)
	scroll.add_child(scroll_pad)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 5)
	scroll_pad.add_child(_content_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 5)
	_status_lbl.add_theme_color_override("font_color", Color(0.12, 0.42, 0.20, 1.0))
	vbox.add_child(_status_lbl)


func _rebuild() -> void:
	for ch in _content_box.get_children():
		ch.queue_free()

	var world := get_parent()
	var prog: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	var party: Node = world.get_node_or_null("PartyManager") if world != null else null
	var coins_str: String = String(inv.format_coins()) if (inv != null and inv.has_method("format_coins")) else "0G"
	var xp_val: int = int(prog.xp) if (prog != null and "xp" in prog) else 0

	_title_lbl.text = "%s  ·  %s" % [_npc_name.to_upper(), _role_title]
	if _portrait_rect != null:
		var pid: String = "lyraen"
		var sub_line: String = ""
		match _npc_role:
			"firekeeper":
				pid = "lyraen"
				sub_line = "\"Permanent Soul Blessings & Dungeon Level-Ups.\""
			"merchant":
				pid = "maren"
				sub_line = "\"Free starter arms—or finer steel for Gold.\""
			"blacksmith":
				pid = "borrak"
				sub_line = "\"Unlock permanent blueprints with XP & Ore.\""
			"guildmaster":
				pid = "vex"
				sub_line = "\"Recruit up to 3 allies for a 4-hero expedition.\""
			"guide", "elder":
				pid = "aldric"
				sub_line = "\"Haven's ways, kept simple for every Wayfarer.\""
		_portrait_rect.texture = PortraitData.get_portrait(pid, "warm")
		if _subtitle_lbl != null:
			_subtitle_lbl.text = sub_line
	if _res_bar != null:
		for rch in _res_bar.get_children():
			rch.queue_free()
		var gold_num: int = int(inv.get_total_coins()) if (inv != null and inv.has_method("get_total_coins")) else (int(prog.gold) if (prog != null and "gold" in prog) else 0)
		var ore_num: int = int(prog.resources.get("iron_ore", 0)) if (prog != null and "resources" in prog) else 0
		var emb_num: int = int(prog.resources.get("ember_shard", 0)) if (prog != null and "resources" in prog) else 0
		_res_bar.add_child(UiTheme.make_resource_badge("gold", str(gold_num), 5, Color(0.48, 0.28, 0.04, 1.0), 8.0))
		_res_bar.add_child(UiTheme.make_resource_badge("xp", str(xp_val), 5, Color(0.14, 0.40, 0.22, 1.0), 8.0))
		_res_bar.add_child(UiTheme.make_resource_badge("ore", str(ore_num), 5, Color(0.28, 0.30, 0.36, 1.0), 8.0))
		_res_bar.add_child(UiTheme.make_resource_badge("ember", str(emb_num), 5, Color(0.16, 0.38, 0.56, 1.0), 8.0))
	_status_lbl.text = _status_msg
	_status_lbl.visible = (_status_msg != "")

	_resize_for_role(_npc_role)
	match _npc_role:
		"firekeeper":
			_build_firekeeper(world, prog, inv)
		"merchant":
			_build_merchant(world, prog, inv)
		"blacksmith":
			_build_blacksmith(prog, inv)
		"guildmaster":
			_build_guildmaster(party, inv)
		"guide", "elder":
			_build_guide(prog)


func _resize_for_role(role: String) -> void:
	if _panel == null:
		return
	var hw: float = 158.0
	var hh: float = 98.0
	match role:
		"firekeeper":
			hw = 212.0
			hh = 114.0
		"blacksmith":
			hw = 196.0
			hh = 128.0
		"guildmaster":
			hw = 182.0
			hh = 112.0
		"merchant":
			hw = 178.0
			hh = 102.0
	_panel.offset_left = -hw
	_panel.offset_right = hw
	_panel.offset_top = -hh
	_panel.offset_bottom = hh


func _make_icon_row(icon_path: String, primary_txt: String, badge_txt: String, btn_txt: String, btn_disabled: bool, on_press: Callable, tip_txt: String = "", title_col: Color = Color(0.16, 0.10, 0.06, 1.0)) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if tip_txt != "":
		row.tooltip_text = tip_txt

	if icon_path != "":
		var tex := TextureLoader.load_tex(icon_path)
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.custom_minimum_size = Vector2(18, 18)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if tip_txt != "":
				tr.mouse_filter = Control.MOUSE_FILTER_PASS
				tr.tooltip_text = tip_txt
			row.add_child(tr)

	var lbl := Label.new()
	lbl.text = primary_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", title_col)
	if tip_txt != "":
		lbl.mouse_filter = Control.MOUSE_FILTER_PASS
		lbl.tooltip_text = tip_txt
	row.add_child(lbl)

	if badge_txt != "":
		var b_lbl := Label.new()
		b_lbl.text = badge_txt
		b_lbl.add_theme_font_size_override("font_size", 5)
		b_lbl.add_theme_color_override("font_color", Color(0.16, 0.30, 0.46, 1.0))
		if tip_txt != "":
			b_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
			b_lbl.tooltip_text = tip_txt
		row.add_child(b_lbl)

	var btn := Button.new()
	btn.text = btn_txt
	btn.disabled = btn_disabled
	btn.custom_minimum_size = Vector2(42 if btn_txt.length() <= 3 else 62, 0)
	if tip_txt != "":
		btn.tooltip_text = tip_txt
	btn.pressed.connect(on_press)
	row.add_child(btn)
	return row


func _build_firekeeper(world: Node, prog: Node, inv: Node) -> void:
	if prog == null:
		return
	var drm: Node = world.get_node_or_null("DungeonRunManager") if world != null else null
	var in_run: bool = (drm != null and "is_in_run" in drm and bool(drm.is_in_run))
	if not in_run:
		_build_firekeeper_haven_blessings(world, prog)
		return

	var lvl: int = int(prog.level)
	var free_pts: int = int(prog.stat_points)
	var cur_xp: int = int(prog.xp)
	var cur_gold: int = int(inv.get_total_coins()) if (inv != null and inv.has_method("get_total_coins")) else int(prog.gold)

	var total_pending: int = 0
	var preview_stats: Dictionary = {}
	for k in ["str", "dex", "int", "vit", "end"]:
		var p_add: int = maxi(0, int(_pending_stats.get(k, 0)))
		total_pending += p_add
		preview_stats[k] = int(prog.stats[k]) + p_add

	var gold_cost: int = int(prog.get_pending_gold_cost(total_pending)) if prog.has_method("get_pending_gold_cost") else 0
	var next_lv_cost: int = int(prog.get_gold_cost_for_level(lvl + maxi(0, total_pending - free_pts))) if prog.has_method("get_gold_cost_for_level") else 45
	var paid_pts: int = maxi(0, total_pending - free_pts)
	var can_stage_more: bool = (total_pending < free_pts) or ((gold_cost + next_lv_cost) <= cur_gold)
	var can_apply: bool = (total_pending > 0 and gold_cost <= cur_gold)

	var cur_d: Dictionary = prog.compute_derived_preview(prog.stats) if prog.has_method("compute_derived_preview") else {}
	var nxt_d: Dictionary = prog.compute_derived_preview(preview_stats) if prog.has_method("compute_derived_preview") else cur_d

	# Top Summary Row: Level Preview + Skill Tree button
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	_content_box.add_child(top_bar)

	var lv_txt: String = "LV %d -> %d" % [lvl, lvl + paid_pts] if paid_pts > 0 else "LV %d" % lvl
	var cost_info: String = "COST: %dG" % gold_cost if total_pending > 0 else ("FREE PTS: %d" % free_pts if free_pts > 0 else "NEXT LV: %dG" % next_lv_cost)
	var hdr := Label.new()
	hdr.text = "%s  |  %s  (PERMANENT)" % [lv_txt, cost_info]
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_size_override("font_size", 5)
	hdr.add_theme_color_override("font_color", Color(0.14, 0.32, 0.48, 1.0) if total_pending > 0 else Color(0.34, 0.16, 0.06, 1.0))
	top_bar.add_child(hdr)

	var tree_btn := Button.new()
	tree_btn.text = "SKILLS (%d XP) [K]" % cur_xp
	tree_btn.pressed.connect(func() -> void:
		close_menu()
		var tm: Node = world.get_node_or_null("TomeMenu") if world != null else null
		if tm != null and tm.has_method("open_tab"):
			tm.open_tab(1)
	)
	top_bar.add_child(tree_btn)

	# 2-Column Elden Ring Split: Left Attributes | Right Live Derived Stats
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 8)
	_content_box.add_child(cols)

	# Left: 5 Attributes with clear role descriptions and - / + staging buttons
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 2)
	cols.add_child(left_col)

	var stats_def := [
		["str", "STR", "MELEE & SKILL"],
		["dex", "DEX", "BOW / DAGGER"],
		["int", "INT", "MP & SPELLS"],
		["vit", "VIT", "+3 MAX HP"],
		["end", "END", "+3 MAX STAM"],
	]
	for sd in stats_def:
		var k: String = String(sd[0])
		var cur_v: int = int(prog.stats[k])
		var add_v: int = maxi(0, int(_pending_stats.get(k, 0)))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		left_col.add_child(row)

		var name_l := Label.new()
		name_l.text = String(sd[1])
		name_l.custom_minimum_size = Vector2(24, 0)
		name_l.add_theme_font_size_override("font_size", 5)
		name_l.add_theme_color_override("font_color", Color(0.34, 0.16, 0.06, 1.0))
		row.add_child(name_l)

		var desc_l := Label.new()
		desc_l.text = String(sd[2])
		desc_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_l.add_theme_font_size_override("font_size", 4)
		desc_l.add_theme_color_override("font_color", Color(0.34, 0.24, 0.16, 0.95))
		row.add_child(desc_l)

		var val_l := Label.new()
		val_l.text = "%d->%d" % [cur_v, cur_v + add_v] if add_v > 0 else "%d" % cur_v
		val_l.custom_minimum_size = Vector2(36, 0)
		val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_l.add_theme_font_size_override("font_size", 5)
		val_l.add_theme_color_override("font_color", Color(0.12, 0.36, 0.54, 1.0) if add_v > 0 else Color(0.16, 0.10, 0.06, 1.0))
		row.add_child(val_l)

		var minus_b := Button.new()
		minus_b.text = "-"
		minus_b.disabled = (add_v <= 0)
		minus_b.custom_minimum_size = Vector2(18, 0)
		minus_b.pressed.connect(func() -> void:
			_pending_stats[k] = maxi(0, int(_pending_stats.get(k, 0)) - 1)
			SfxPlayer.play(self, "click", 0.03)
			_rebuild()
		)
		row.add_child(minus_b)

		var plus_b := Button.new()
		plus_b.text = "+"
		plus_b.disabled = not can_stage_more
		plus_b.custom_minimum_size = Vector2(18, 0)
		plus_b.pressed.connect(func() -> void:
			_pending_stats[k] = int(_pending_stats.get(k, 0)) + 1
			SfxPlayer.play(self, "click", 0.03)
			_rebuild()
		)
		row.add_child(plus_b)

	# Right: All Current & Preview Derived Stats Numerically (Elden Ring style)
	var right_frame := PanelContainer.new()
	right_frame.custom_minimum_size = Vector2(126, 0)
	right_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	cols.add_child(right_frame)

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 2)
	right_frame.add_child(right_col)

	var stat_rows := [
		["HP", int(cur_d.get("max_hp", 100)), int(nxt_d.get("max_hp", 100)), ""],
		["MP", int(cur_d.get("max_mp", 90)), int(nxt_d.get("max_mp", 90)), ""],
		["STAM", int(cur_d.get("max_stam", 100)), int(nxt_d.get("max_stam", 100)), ""],
		["ATK", int(cur_d.get("atk", 10)), int(nxt_d.get("atk", 10)), ""],
		["DEF", int(cur_d.get("def", 0)), int(nxt_d.get("def", 0)), ""],
		["SKILL", int(cur_d.get("skill_pct", 100)), int(nxt_d.get("skill_pct", 100)), "%"],
	]
	for sr in stat_rows:
		var r_hb := HBoxContainer.new()
		r_hb.add_theme_constant_override("separation", 4)
		right_col.add_child(r_hb)
		var kl := Label.new()
		kl.text = String(sr[0])
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kl.add_theme_font_size_override("font_size", 5)
		kl.add_theme_color_override("font_color", Color(0.82, 0.78, 0.66, 0.95))
		r_hb.add_child(kl)
		var v0: int = int(sr[1])
		var v1: int = int(sr[2])
		var suf: String = String(sr[3])
		var vl := Label.new()
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.add_theme_font_size_override("font_size", 5)
		if v1 > v0:
			vl.text = "%d->%d%s (+%d)" % [v0, v1, suf, v1 - v0]
			vl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.82, 1.0))
		else:
			vl.text = "%d%s" % [v0, suf]
			vl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88, 1.0))
		r_hb.add_child(vl)

	# Bottom Action Bar: RESET + APPLY LEVEL UP
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	_content_box.add_child(act_row)

	var reset_b := Button.new()
	reset_b.text = "RESET"
	reset_b.disabled = (total_pending <= 0)
	reset_b.pressed.connect(func() -> void:
		_pending_stats = {"str": 0, "dex": 0, "int": 0, "vit": 0, "end": 0}
		SfxPlayer.play(self, "click", 0.03)
		_rebuild()
	)
	act_row.add_child(reset_b)

	var apply_b := Button.new()
	apply_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_b.text = "APPLY LEVEL UP (%dG)" % gold_cost if gold_cost > 0 else ("APPLY (+%d FREE PTS)" % total_pending if total_pending > 0 else "SELECT STATS TO LEVEL UP")
	apply_b.disabled = not can_apply
	apply_b.pressed.connect(func() -> void:
		if prog.has_method("commit_level_up_allocations") and prog.commit_level_up_allocations(_pending_stats, inv):
			_pending_stats = {"str": 0, "dex": 0, "int": 0, "vit": 0, "end": 0}
			SfxPlayer.play(self, "quest", 0.04)
			_status_msg = "LEVEL UP APPLIED!"
			_rebuild()
	)
	act_row.add_child(apply_b)


func _build_firekeeper_haven_blessings(world: Node, prog: Node) -> void:
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	_content_box.add_child(top_bar)

	var hdr := Label.new()
	hdr.text = "PERMANENT SOUL BLESSINGS (XP)  |  GOLD LEVEL-UP IN DUNGEON"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_size_override("font_size", 4)
	hdr.add_theme_color_override("font_color", Color(0.16, 0.32, 0.46, 1.0))
	top_bar.add_child(hdr)

	var tree_btn := Button.new()
	tree_btn.text = "SKILLS [K]"
	tree_btn.pressed.connect(func() -> void:
		close_menu()
		var tm: Node = world.get_node_or_null("TomeMenu") if world != null else null
		if tm != null and tm.has_method("open_tab"):
			tm.open_tab(1)
	)
	top_bar.add_child(tree_btn)

	var defs: Array = prog.get_meta_perk_defs() if prog.has_method("get_meta_perk_defs") else []
	for d_raw in defs:
		if typeof(d_raw) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = d_raw as Dictionary
		var pk: String = String(d.get("id", ""))
		if pk == "":
			continue
		var cur_r: int = int(prog.get_perk_rank(pk)) if prog.has_method("get_perk_rank") else 0
		var max_r: int = int(d.get("max", d.get("max_rank", 1)))
		var cost: int = int(prog.get_meta_perk_cost(pk)) if prog.has_method("get_meta_perk_cost") else 150
		var is_max: bool = (cur_r >= max_r)
		var nm: String = "%s [%d/%d]" % [String(d.get("name", pk)), cur_r, max_r]
		var desc: String = String(d.get("desc", ""))
		var btn_txt: String = "MAXED" if is_max else "%d XP" % cost
		var row := _make_icon_row(
			"",
			nm,
			desc,
			btn_txt,
			is_max,
			func() -> void:
				if prog.has_method("buy_meta_perk") and prog.buy_meta_perk(pk):
					var tm2: Node = world.get_node_or_null("TomeMenu") if world != null else null
					if tm2 != null and tm2.has_method("_apply_passives_to_hero"):
						tm2._apply_passives_to_hero()
					SfxPlayer.play(self, "quest", 0.04)
					_status_msg = "%s UPGRADED!" % String(d.get("name", pk))
				else:
					_status_msg = "NEED %d XP" % cost
					SfxPlayer.play(self, "block", 0.04, -4.0)
				_rebuild()
		)
		_content_box.add_child(row)


func _build_guide(prog: Node) -> void:
	var cap: int = int(prog.get_gold_retention_cap()) if (prog != null and prog.has_method("get_gold_retention_cap")) else 50
	var tips: Array[String] = [
		"1. MERCHANT MAREN (EAST): Claim a free starter Sword, Bow, or Staff.",
		"2. GUILDMASTER VEX (NE): Hire up to 3 allies for a 4-hero party.",
		"3. WAYKEEPER LYRAEN (HAVEN): Spend permanent XP on Soul Blessings.",
		"4. DUNGEON SAFE ROOMS: Spend Run Gold with Lyraen for permanent Level-Ups.",
		"5. GOLD VAULT: You currently keep up to %dG after every run (50G base)." % cap,
	]
	for t in tips:
		var l := Label.new()
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 5)
		l.add_theme_color_override("font_color", Color(0.18, 0.12, 0.07, 1.0))
		_content_box.add_child(l)


func _build_merchant(world: Node, prog: Node, inv: Node) -> void:
	if inv == null:
		return
	var stock_tier: int = int(prog.get_merchant_stock_tier()) if (prog != null and prog.has_method("get_merchant_stock_tier")) else 0
	var intro := Label.new()
	intro.text = "FREE STARTER ARMS  ·  GUILD TIER %d (UPGRADE AT LYRAEN)" % stock_tier
	intro.add_theme_font_size_override("font_size", 4)
	intro.add_theme_color_override("font_color", Color(0.32, 0.22, 0.13, 0.96))
	_content_box.add_child(intro)

	# Basic 3 starters are FREE (0G); higher tiers unlock via Lyraen's Merchant Guild XP blessing!
	var stock: Array = [
		["iron_longsword", 0, "KNIGHT · FREE STARTER"],
		["yew_longbow", 0, "ROGUE · FREE STARTER"],
		["astral_staff", 0, "MAGE · FREE STARTER"],
	]
	if stock_tier >= 1:
		stock.append(["runed_longsword", 155, "T2 RUNED · SWORD"])
		stock.append(["runed_longbow", 165, "T2 RUNED · BOW"])
		stock.append(["runed_staff", 170, "T2 RUNED · STAFF"])
	if stock_tier >= 2:
		stock.append(["mythic_longsword", 330, "T3 MYTHIC · SWORD"])
		stock.append(["mythic_longbow", 350, "T3 MYTHIC · BOW"])
		stock.append(["mythic_staff", 360, "T3 MYTHIC · STAFF"])
	var cur_wid: String = inv.get_equipped_weapon_id(true) if inv.has_method("get_equipped_weapon_id") else ""
	for entry in stock:
		var iid: String = String(entry[0])
		var cost: int = int(entry[1])
		var role_tag: String = String(entry[2])
		var cfg: Dictionary = ItemData.get_item(iid)
		var nm: String = String(cfg.get("name", iid)).to_upper()
		var icon_p: String = String(cfg.get("icon", ""))
		var already: bool = (cur_wid == iid)
		var price_txt: String = "EQUIPPED" if already else ("FREE" if cost <= 0 else "%dG" % cost)
		var m_rar: int = ItemData.get_item_rarity(iid)
		var m_col: Color = UiTheme.get_ink_rarity_color(m_rar)
		var m_tip: String = ItemData.format_tooltip(iid)
		var row := _make_icon_row(
			icon_p,
			nm,
			role_tag,
			price_txt,
			already,
			func() -> void:
				var cur_c: int = inv.get_total_coins()
				if cost > 0 and cur_c < cost:
					_status_msg = "NEED %dG" % cost
					SfxPlayer.play(self, "block", 0.04, -4.0)
				else:
					if cost > 0:
						inv.set_total_coins(cur_c - cost)
					_equip_and_drop_old(world, inv, "weapon", iid)
					if iid == "iron_longsword" or iid == "runed_longsword" or iid == "mythic_longsword":
						inv.hero_equip["offhand"] = {"id": "iron_kite_shield", "qty": 1}
						inv.inventory_changed.emit()
					else:
						inv.enforce_two_handed_rule(true)
					var h: Node = world.get_node_or_null("Hero") if world != null else null
					if h != null and h.has_method("apply_equipment_from_inventory"):
						h.apply_equipment_from_inventory(inv)
					_status_msg = "EQUIPPED %s" % nm
					SfxPlayer.play(self, "coin", 0.06)
				_rebuild(),
			m_tip,
			m_col
		)
		_content_box.add_child(row)


func _equip_and_drop_old(world: Node, inv: Node, slot_key: String, new_id: String) -> void:
	var old_slot: Dictionary = inv.hero_equip.get(slot_key, {})
	var old_id: String = String(old_slot.get("id", ""))
	inv.hero_equip[slot_key] = {"id": new_id, "qty": 1}
	inv.inventory_changed.emit()
	if old_id != "" and old_id != "bare_hands" and old_id != new_id and world != null:
		var hero := world.get_node_or_null("Hero") as Node2D
		var drop_script := load("res://scripts/world/world_drop.gd")
		if hero != null and drop_script != null:
			var d = drop_script.new()
			d.set("drop_kind", "item")
			d.set("item_id", old_id)
			d.set("qty", 1)
			d.global_position = hero.global_position + Vector2(0.0, 14.0)
			world.add_child(d)


func _build_blacksmith(prog: Node, _inv: Node) -> void:
	if prog == null:
		return
	var ore: int = int(prog.resources.get("iron_ore", 0))
	var emb: int = int(prog.resources.get("ember_shard", 0))

	var intro_lbl := Label.new()
	intro_lbl.text = "UNLOCK PERMANENT BLUEPRINTS WITH XP + MATERIALS"
	intro_lbl.add_theme_font_size_override("font_size", 4)
	intro_lbl.add_theme_color_override("font_color", Color(0.32, 0.22, 0.13, 0.96))
	_content_box.add_child(intro_lbl)

	var mat_row := HBoxContainer.new()
	mat_row.add_theme_constant_override("separation", 8)
	mat_row.add_child(UiTheme.make_resource_badge("xp", str(int(prog.xp)), 5, Color(0.14, 0.40, 0.22, 1.0), 8.0))
	mat_row.add_child(UiTheme.make_resource_badge("ore", str(ore), 5, Color(0.28, 0.30, 0.36, 1.0), 8.0))
	mat_row.add_child(UiTheme.make_resource_badge("ember", str(emb), 5, Color(0.16, 0.38, 0.56, 1.0), 8.0))
	_content_box.add_child(mat_row)

	# Permanent Weapon Blueprints use XP (+ Ore / Aether) instead of Run Gold
	var blueprint_catalog: Array = ItemData.get_blacksmith_blueprints()

	for entry in blueprint_catalog:
		var wid: String = String(entry[0])
		var wtier: int = int(entry[1])
		var xp_cost: int = int(entry[2])
		var o_cost: int = int(entry[3])
		var a_cost: int = int(entry[4])
		var wcfg: Dictionary = ItemData.get_item(wid)
		var wname: String = String(wcfg.get("name", wid)).to_upper()
		var wrar: int = ItemData.get_item_rarity(wid)
		var wcol: Color = UiTheme.get_ink_rarity_color(wrar)
		var prefix: String = "★ " if wrar >= 5 else ""
		var crt_pct: int = int(roundf(float(wcfg.get("crit_chance", 0.05)) * 100.0))
		var unlocked: bool = prog.is_blueprint_unlocked(wid) if prog.has_method("is_blueprint_unlocked") else false
		var cost_txt: String = "IN POOL" if unlocked else "%dXP %dO%s" % [xp_cost, o_cost, (" %dA" % a_cost if a_cost > 0 else "")]
		var wtip: String = ItemData.format_tooltip(wid)
		var row := _make_icon_row(
			String(wcfg.get("icon", "")),
			"%s[T%d] %s" % [prefix, wtier, wname],
			"UNLOCKED" if unlocked else "%d ATK · %d%% CRT" % [int(wcfg.get("damage", 0)), crt_pct],
			cost_txt,
			unlocked,
			func() -> void:
				if int(prog.xp) < xp_cost or int(prog.resources.get("iron_ore", 0)) < o_cost or int(prog.resources.get("ember_shard", 0)) < a_cost:
					_status_msg = "NEED %d XP %dO%s" % [xp_cost, o_cost, (" %dA" % a_cost if a_cost > 0 else "")]
					SfxPlayer.play(self, "block", 0.04, -4.0)
				else:
					prog.xp = int(prog.xp) - xp_cost
					prog.resources["iron_ore"] = int(prog.resources.get("iron_ore", 0)) - o_cost
					prog.resources["ember_shard"] = int(prog.resources.get("ember_shard", 0)) - a_cost
					if prog.has_method("unlock_blueprint"):
						prog.unlock_blueprint(wid)
					if prog.has_signal("progression_changed"):
						prog.progression_changed.emit()
					SfxPlayer.play(self, "quest", 0.04)
					_status_msg = "%s NOW SPAWNS IN RUNS!" % wname
				_rebuild(),
			wtip,
			wcol
		)
		_content_box.add_child(row)


func _build_guildmaster(party: Node, inv: Node) -> void:
	if party == null:
		return
	var has_any: bool = party.has_hired_adventurer() if party.has_method("has_hired_adventurer") else false
	var can_more: bool = party.can_hire_more() if party.has_method("can_hire_more") else true

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	_content_box.add_child(hdr_row)

	var st_lbl := Label.new()
	st_lbl.text = "PARTY: %s" % (party.get_hired_label() if party.has_method("get_hired_label") else "SOLO (1/4)")
	st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_lbl.add_theme_font_size_override("font_size", 5)
	st_lbl.add_theme_color_override("font_color", Color(0.12, 0.38, 0.24, 1.0))
	hdr_row.add_child(st_lbl)

	if has_any:
		var dis_btn := Button.new()
		dis_btn.text = "DISMISS ALL"
		dis_btn.pressed.connect(func() -> void:
			party.dismiss_adventurer(-1)
			SfxPlayer.play(self, "click", 0.03)
			_status_msg = "PARTY: SOLO (1/4)"
			_rebuild()
		)
		hdr_row.add_child(dis_btn)

	var hint_lbl := Label.new()
	hint_lbl.text = "RECRUIT UP TO 3 ALLIES  ·  [Z]GO [X]COME [C]HELP [Q]CYCLE"
	hint_lbl.add_theme_font_size_override("font_size", 4)
	hint_lbl.add_theme_color_override("font_color", Color(0.34, 0.24, 0.15, 0.95))
	_content_box.add_child(hint_lbl)

	for i in range(VocationData.NPC_ROSTER.size()):
		var npc: Dictionary = VocationData.NPC_ROSTER[i]
		var voc_cfg: Dictionary = VocationData.get_vocation(String(npc["vocation"]))
		var nm: String = String(npc["name"]).to_upper()
		var role: String = String(npc.get("role", voc_cfg["label"]))
		var fee: int = int(npc.get("cost", 35))
		var is_active: bool = party.is_adventurer_hired(i) if party.has_method("is_adventurer_hired") else false
		var btn_txt: String = "DISMISS" if is_active else ("FULL" if not can_more else "HIRE %dG" % fee)
		var btn_disabled: bool = (not is_active) and (not can_more)
		var row := _make_icon_row(
			String(voc_cfg.get("texture", "")),
			nm,
			role,
			btn_txt,
			btn_disabled,
			func() -> void:
				if is_active:
					party.dismiss_adventurer(i)
					SfxPlayer.play(self, "click", 0.03)
					_status_msg = "DISMISSED %s" % nm
				else:
					var cur_c: int = inv.get_total_coins() if (inv != null and inv.has_method("get_total_coins")) else 999
					if cur_c < fee:
						_status_msg = "NEED %dG" % fee
						SfxPlayer.play(self, "block", 0.04, -4.0)
					elif party.hire_adventurer(i):
						if inv != null and inv.has_method("set_total_coins"):
							inv.set_total_coins(cur_c - fee)
						SfxPlayer.play(self, "quest", 0.04)
						_status_msg = "HIRED %s (%d/4)" % [nm, party.get_party_count()]
				_rebuild()
		)
		_content_box.add_child(row)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_menu()
		get_viewport().set_input_as_handled()


func _set_hero_dialogue_lock(locked: bool) -> void:
	var world := get_parent()
	if world == null:
		return
	var hero := world.get_node_or_null("Hero")
	if hero != null and "in_dialogue" in hero:
		hero.set("in_dialogue", locked)
