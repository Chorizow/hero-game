extends CanvasLayer

const SkillTreeData = preload("res://scripts/data/skill_tree_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _prog: Node = null
var _hero: Node = null

var _header_lbl: Label = null
var _canvas_ctrl: Control = null
var _tooltip_lbl: Label = null
var _node_buttons: Dictionary = {}


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	call_deferred("_bind_refs")


func _bind_refs() -> void:
	var world := get_parent()
	if world == null:
		return
	_prog = world.get_node_or_null("ProgressionManager")
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_hero = players[0]
	_apply_passives_to_hero()


func open_menu() -> void:
	if _prog == null:
		_bind_refs()
	visible = true
	get_tree().paused = true
	_refresh_tree()
	SfxPlayer.play(self, "click", 0.03)


func close_menu() -> void:
	visible = false
	get_tree().paused = false
	SfxPlayer.play(self, "click", 0.03)


func _input(event: InputEvent) -> void:
	var is_k: bool = event.is_action_pressed("open_skill_tree")
	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_K or ke.physical_keycode == KEY_K:
				is_k = true
			elif ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE:
				is_esc = true
	if is_k:
		if visible:
			close_menu()
		elif not get_tree().paused:
			open_menu()
		get_viewport().set_input_as_handled()
	elif visible and is_esc:
		close_menu()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.76)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -280.0
	panel.offset_top = -152.0
	panel.offset_right = 280.0
	panel.offset_bottom = 152.0
	UiTheme.apply_to_control(panel)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vbox.add_child(top)

	_header_lbl = Label.new()
	_header_lbl.text = "PASSIVE SKILL TREE  |  POINTS: 0"
	_header_lbl.add_theme_font_size_override("font_size", 6)
	_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52, 1.0))
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_header_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [K]"
	close_btn.pressed.connect(close_menu)
	top.add_child(close_btn)

	# Node Graph Canvas
	_canvas_ctrl = Control.new()
	_canvas_ctrl.custom_minimum_size = Vector2(520, 200)
	_canvas_ctrl.size = Vector2(520, 200)
	_canvas_ctrl.draw.connect(_on_canvas_draw)
	vbox.add_child(_canvas_ctrl)

	# Branch headers
	for b in SkillTreeData.BRANCHES:
		var bl := Label.new()
		bl.text = b["name"]
		bl.position = Vector2(float(b["x"]) - 42.0, 2.0)
		bl.size = Vector2(84.0, 10.0)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.add_theme_font_size_override("font_size", 5)
		bl.add_theme_color_override("font_color", b["color"])
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas_ctrl.add_child(bl)

	# Create Node Buttons
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var pos: Vector2 = cfg["pos"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(44, 30)
		btn.size = Vector2(44, 30)
		btn.position = pos - Vector2(22.0, 15.0)
		btn.add_theme_font_size_override("font_size", 5)
		btn.mouse_entered.connect(_on_node_hover.bind(nid))
		btn.pressed.connect(_on_node_clicked.bind(nid))
		_canvas_ctrl.add_child(btn)
		_node_buttons[nid] = btn

	# Bottom Info Strip
	var info_panel := PanelContainer.new()
	UiTheme.apply_to_control(info_panel)
	vbox.add_child(info_panel)
	_tooltip_lbl = Label.new()
	_tooltip_lbl.text = "Hover any passive node to inspect bonuses. Click an available node to invest 1 Skill Point."
	_tooltip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_lbl.add_theme_font_size_override("font_size", 5)
	_tooltip_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.88, 1.0))
	info_panel.add_child(_tooltip_lbl)


func _get_ranks() -> Dictionary:
	if _prog == null:
		return {}
	if not ("tree_ranks" in _prog):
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
	var cur := int(ranks.get(nid, 0))
	if cur >= int(cfg["max_rank"]):
		return false
	for req_id in cfg["reqs"]:
		if int(ranks.get(req_id, 0)) <= 0:
			return false
	return true


func _on_node_hover(nid: String) -> void:
	var cfg: Dictionary = SkillTreeData.NODES.get(nid, {})
	if cfg.is_empty():
		return
	var ranks := _get_ranks()
	var cur := int(ranks.get(nid, 0))
	var mx := int(cfg["max_rank"])
	var status := "MAXED" if cur >= mx else ("AVAILABLE" if _is_node_available(nid) else "LOCKED (UNLOCK PARENT FIRST)")
	_tooltip_lbl.text = "%s (%d/%d) [%s] — %s" % [String(cfg["name"]).to_upper(), cur, mx, status, cfg["desc"]]


func _on_node_clicked(nid: String) -> void:
	if _prog == null:
		return
	if _get_skill_points() <= 0:
		SfxPlayer.play(self, "block", 0.04, -4.0)
		_tooltip_lbl.text = "NO SKILL POINTS! Level up via the Firekeeper or combat to earn Skill Points."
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
	_refresh_tree()
	_on_node_hover(nid)


func _apply_passives_to_hero() -> void:
	if _hero == null or not is_instance_valid(_hero):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_hero = players[0]
	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_skill_tree_passives"):
		_hero.apply_skill_tree_passives(SkillTreeData.compute_modifiers(_get_ranks()))


func _refresh_tree() -> void:
	var pts := _get_skill_points()
	_header_lbl.text = "PASSIVE SKILL TREE   |   AVAILABLE SKILL POINTS: %d   (LEVEL UP FOR MORE)" % pts
	var ranks := _get_ranks()
	for nid in _node_buttons.keys():
		var btn: Button = _node_buttons[nid]
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var cur := int(ranks.get(nid, 0))
		var mx := int(cfg["max_rank"])
		btn.text = "%s\n%d/%d" % [cfg["short"], cur, mx]
		var bcol: Color = SkillTreeData.get_branch_color(cfg["branch"])
		var sb := StyleBoxFlat.new()
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(0)
		if cur >= mx:
			sb.bg_color = bcol.darkened(0.45)
			sb.border_color = Color(1.0, 0.94, 0.56, 1.0)
		elif cur > 0:
			sb.bg_color = bcol.darkened(0.65)
			sb.border_color = bcol
		elif _is_node_available(nid):
			sb.bg_color = Color(0.12, 0.14, 0.20, 0.96)
			sb.border_color = bcol.lightened(0.15) if pts > 0 else Color(0.55, 0.52, 0.44, 0.9)
		else:
			sb.bg_color = Color(0.06, 0.07, 0.09, 0.85)
			sb.border_color = Color(0.24, 0.25, 0.30, 0.8)
		btn.add_theme_stylebox_override("normal", sb)
	_canvas_ctrl.queue_redraw()


func _on_canvas_draw() -> void:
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
			_canvas_ctrl.draw_line(from_pos, to_pos, line_col, 2.0 if both_unlocked else 1.2)
