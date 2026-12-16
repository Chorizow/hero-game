extends CanvasLayer

# Game Over / Run Summary Modal:
# Shows total kills, weapons used + kills per weapon, items gained,
# levels & stat points chosen during the run, rooms cleared, gold earned,
# and run duration before returning the player to Haven (with gear reset).

const ItemData = preload("res://scripts/data/item_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _on_return_cb: Callable = Callable()

var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _overview_lbl: Label = null
var _weapons_box: VBoxContainer = null
var _items_box: VBoxContainer = null
var _levels_lbl: Label = null
var _return_btn: Button = null


func _ready() -> void:
	name = "GameOverMenu"
	layer = 36
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_trigger_return()
		get_viewport().set_input_as_handled()


func open_summary(summary: Dictionary, on_return: Callable) -> void:
	_on_return_cb = on_return
	var victory: bool = bool(summary.get("victory", false))
	var room_title: String = String(summary.get("room_title", "THE VERDANT WILDS"))
	var rooms_cleared: int = int(summary.get("rooms_cleared", 0))
	var total_kills: int = int(summary.get("total_kills", 0))
	var gold_earned: int = int(summary.get("gold_earned", 0))
	var duration_sec: int = maxi(0, int(summary.get("duration_sec", 0)))
	var mins: int = int(duration_sec / 60)
	var secs: int = duration_sec % 60

	_title_lbl.text = "EXPEDITION COMPLETE" if victory else "YOU HAVE FALLEN"
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0) if victory else Color(0.96, 0.30, 0.28, 1.0))
	_subtitle_lbl.text = "%s  ·  TIME %02d:%02d" % [room_title.to_upper(), mins, secs]
	_overview_lbl.text = "KILLS: %d   |   ROOMS CLEARED: %d   |   GOLD EARNED: %dG" % [total_kills, rooms_cleared, gold_earned]

	# Weapons Used & Kills per Weapon
	for ch in _weapons_box.get_children():
		ch.queue_free()
	var w_kills: Dictionary = summary.get("kills_by_weapon", {})
	var w_used: Array = summary.get("weapons_used", [])
	var seen_w: Dictionary = {}
	var w_entries: Array[Dictionary] = []
	for wid_v in w_used:
		var wid: String = String(wid_v)
		if wid == "" or seen_w.has(wid):
			continue
		seen_w[wid] = true
		w_entries.append({"id": wid, "kills": int(w_kills.get(wid, 0))})
	for wid_v in w_kills.keys():
		var wid: String = String(wid_v)
		if wid == "" or seen_w.has(wid):
			continue
		seen_w[wid] = true
		w_entries.append({"id": wid, "kills": int(w_kills.get(wid, 0))})
	w_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["kills"]) > int(b["kills"])
	)
	if w_entries.is_empty():
		_add_row(_weapons_box, "No weapons recorded", "", Color(0.75, 0.72, 0.66, 1.0))
	else:
		for we in w_entries:
			var wid: String = String(we["id"])
			var wcfg: Dictionary = ItemData.get_item(wid)
			var wname: String = String(wcfg.get("name", wid)).to_upper()
			var wcol: Color = ItemData.get_rarity_color(ItemData.get_item_rarity(wid))
			_add_row(_weapons_box, wname, "%d KILLS" % int(we["kills"]), wcol)

	# Items Gained
	for ch in _items_box.get_children():
		ch.queue_free()
	var items_gained: Array = summary.get("items_gained", [])
	if items_gained.is_empty():
		_add_row(_items_box, "No gear looted this run", "", Color(0.75, 0.72, 0.66, 1.0))
	else:
		var item_counts: Dictionary = {}
		var item_order: Array[String] = []
		for iid_v in items_gained:
			var iid: String = String(iid_v)
			if iid == "":
				continue
			if not item_counts.has(iid):
				item_order.append(iid)
				item_counts[iid] = 0
			item_counts[iid] = int(item_counts[iid]) + 1
		for iid in item_order:
			var icfg: Dictionary = ItemData.get_item(iid)
			var iname: String = String(icfg.get("name", iid)).to_upper()
			var icol: Color = ItemData.get_rarity_color(ItemData.get_item_rarity(iid))
			var cnt: int = int(item_counts[iid])
			var cnt_txt: String = "x%d" % cnt if cnt > 1 else ItemData.get_rarity_name(ItemData.get_item_rarity(iid))
			_add_row(_items_box, iname, cnt_txt, icol)

	# Levels & Stats Chosen
	var lv_gained: int = int(summary.get("levels_gained", 0))
	var stats_chosen: Dictionary = summary.get("stats_chosen", {})
	var stat_parts: Array[String] = []
	for k in ["str", "dex", "int", "vit", "end"]:
		var v: int = int(stats_chosen.get(k, 0))
		if v > 0:
			stat_parts.append("%s +%d" % [k.to_upper(), v])
	var stat_str: String = ", ".join(stat_parts) if not stat_parts.is_empty() else "NONE SPENT"
	_levels_lbl.text = "LEVELS GAINED: +%d   |   STATS CHOSEN: %s" % [lv_gained, stat_str]

	visible = true
	get_tree().paused = true
	SfxPlayer.play(self, "quest" if victory else "boss_slam", 0.02)


func _trigger_return() -> void:
	visible = false
	get_tree().paused = false
	SfxPlayer.play(self, "click", 0.03)
	if _on_return_cb.is_valid():
		var cb := _on_return_cb
		_on_return_cb = Callable()
		cb.call()


func _add_row(parent: VBoxContainer, left_txt: String, right_txt: String, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var l := Label.new()
	l.text = left_txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.add_theme_font_size_override("font_size", 4)
	l.add_theme_color_override("font_color", col)
	row.add_child(l)
	if right_txt != "":
		var r := Label.new()
		r.text = right_txt
		r.add_theme_font_size_override("font_size", 4)
		r.add_theme_color_override("font_color", Color(0.95, 0.90, 0.76, 1.0))
		row.add_child(r)
	parent.add_child(row)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.04, 0.78)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -124.0
	frame.offset_right = 124.0
	frame.offset_top = -84.0
	frame.offset_bottom = 84.0
	UiTheme.apply_to_control(frame)
	frame.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(frame)

	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	frame.add_child(page)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 4)
	page.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pad.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 8)
	vb.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 4)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64, 1.0))
	vb.add_child(_subtitle_lbl)

	_overview_lbl = Label.new()
	_overview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overview_lbl.add_theme_font_size_override("font_size", 4)
	_overview_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50, 1.0))
	vb.add_child(_overview_lbl)

	var cols_panel := PanelContainer.new()
	cols_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cp_sb := StyleBoxFlat.new()
	cp_sb.bg_color = Color(0.08, 0.07, 0.09, 0.72)
	cp_sb.border_color = Color(0.46, 0.36, 0.22, 0.85)
	cp_sb.set_border_width_all(1)
	cp_sb.content_margin_left = 6.0
	cp_sb.content_margin_right = 6.0
	cp_sb.content_margin_top = 4.0
	cp_sb.content_margin_bottom = 4.0
	cols_panel.add_theme_stylebox_override("panel", cp_sb)
	vb.add_child(cols_panel)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	cols_panel.add_child(cols)

	# Left column: Weapons Used & Kills
	var w_col := VBoxContainer.new()
	w_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_col.add_theme_constant_override("separation", 2)
	cols.add_child(w_col)

	var w_hdr := Label.new()
	w_hdr.text = "WEAPONS & KILLS"
	w_hdr.add_theme_font_size_override("font_size", 4)
	w_hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
	w_col.add_child(w_hdr)

	var w_scroll := ScrollContainer.new()
	w_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	w_col.add_child(w_scroll)

	_weapons_box = VBoxContainer.new()
	_weapons_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapons_box.add_theme_constant_override("separation", 2)
	w_scroll.add_child(_weapons_box)

	# Right column: Items Gained
	var i_col := VBoxContainer.new()
	i_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	i_col.add_theme_constant_override("separation", 2)
	cols.add_child(i_col)

	var i_hdr := Label.new()
	i_hdr.text = "ITEMS GAINED"
	i_hdr.add_theme_font_size_override("font_size", 4)
	i_hdr.add_theme_color_override("font_color", Color(0.56, 0.94, 0.80, 1.0))
	i_col.add_child(i_hdr)

	var i_scroll := ScrollContainer.new()
	i_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	i_col.add_child(i_scroll)

	_items_box = VBoxContainer.new()
	_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_box.add_theme_constant_override("separation", 2)
	i_scroll.add_child(_items_box)

	_levels_lbl = Label.new()
	_levels_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levels_lbl.add_theme_font_size_override("font_size", 4)
	_levels_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0, 1.0))
	vb.add_child(_levels_lbl)

	var reset_note := Label.new()
	reset_note.text = "DRAGGED BENEATH THE SOIL — NONE MAY TRULY DIE UNTIL THE DARK LORD FALLS"
	reset_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_note.add_theme_font_size_override("font_size", 4)
	reset_note.add_theme_color_override("font_color", Color(0.86, 0.64, 0.56, 1.0))
	vb.add_child(reset_note)

	var gear_note := Label.new()
	gear_note.text = "GEAR RESET TO BARE HANDS  ·  BLUEPRINTS & MATERIALS KEPT"
	gear_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gear_note.add_theme_font_size_override("font_size", 4)
	gear_note.add_theme_color_override("font_color", Color(0.72, 0.70, 0.64, 1.0))
	vb.add_child(gear_note)

	_return_btn = Button.new()
	_return_btn.text = "RETURN TO HAVEN"
	_return_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_return_btn.custom_minimum_size = Vector2(118.0, 16.0)
	_return_btn.add_theme_font_size_override("font_size", 5)
	UiTheme.apply_to_control(_return_btn)
	_return_btn.pressed.connect(_trigger_return)
	vb.add_child(_return_btn)
