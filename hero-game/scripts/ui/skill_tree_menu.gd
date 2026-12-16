extends CanvasLayer

# Stylized 16-Bit Fantasy Constellation Skill Tree (5 Tiers, 27 Nodes, Scrollable)
# Replaces plain boxes with ornate octagonal/diamond brass-and-iron sockets,
# gilded Keystone crowns, pixel-art node icons, glowing rune connectors, and a
# warm parchment inspection footer.

const SkillTreeData = preload("res://scripts/data/skill_tree_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _prog: Node = null
var _hero: Node = null

var _header_lbl: Label = null
var _points_badge: Label = null
var _scroll: ScrollContainer = null
var _canvas_ctrl: Control = null
var _tooltip_title_lbl: Label = null
var _tooltip_desc_lbl: Label = null
var _hovered_nid: String = ""
var _selected_nid: String = ""
var _node_icons: Dictionary = {}
var _anim_t: float = 0.0


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	_preload_icons()
	_build_ui()
	visible = false
	call_deferred("_bind_refs")


func _preload_icons() -> void:
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var ip: String = String(cfg.get("icon", ""))
		if ip != "":
			var tex := TextureLoader.load_tex(ip)
			if tex != null:
				_node_icons[nid] = tex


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


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta * 3.5
	if _canvas_ctrl != null:
		_canvas_ctrl.queue_redraw()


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
	bg.color = Color(0.02, 0.02, 0.04, 0.80)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -290.0
	panel.offset_top = -162.0
	panel.offset_right = 290.0
	panel.offset_bottom = 162.0
	UiTheme.apply_to_control(panel)
	panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	# Top Title Bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vbox.add_child(top)

	_header_lbl = Label.new()
	_header_lbl.text = "CONSTELLATION OF MASTERY"
	_header_lbl.add_theme_font_size_override("font_size", 7)
	_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_header_lbl)

	_points_badge = Label.new()
	_points_badge.text = "POINTS: 0"
	_points_badge.add_theme_font_size_override("font_size", 6)
	_points_badge.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72, 1.0))
	top.add_child(_points_badge)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [K]"
	close_btn.pressed.connect(close_menu)
	top.add_child(close_btn)

	# Scrollable Ornate Constellation Canvas
	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.apply_to_control(canvas_frame)
	canvas_frame.add_theme_stylebox_override("panel", UiTheme.get_slate_frame_style())
	vbox.add_child(canvas_frame)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	canvas_frame.add_child(_scroll)

	_canvas_ctrl = Control.new()
	_canvas_ctrl.custom_minimum_size = SkillTreeData.CANVAS_SIZE
	_canvas_ctrl.size = SkillTreeData.CANVAS_SIZE
	_canvas_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas_ctrl.draw.connect(_on_canvas_draw)
	_canvas_ctrl.gui_input.connect(_on_canvas_gui_input)
	_scroll.add_child(_canvas_ctrl)

	# Bottom Warm Parchment Inspection Scroll
	var info_panel := PanelContainer.new()
	UiTheme.apply_to_control(info_panel)
	info_panel.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	vbox.add_child(info_panel)

	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 2)
	info_panel.add_child(ivb)

	_tooltip_title_lbl = Label.new()
	_tooltip_title_lbl.text = "HOVER OR CLICK ANY CONSTELLATION NODE  (SCROLL FOR TIERS I-V)"
	_tooltip_title_lbl.add_theme_font_size_override("font_size", 6)
	_tooltip_title_lbl.add_theme_color_override("font_color", Color(0.26, 0.14, 0.08, 1.0))
	ivb.add_child(_tooltip_title_lbl)

	_tooltip_desc_lbl = Label.new()
	_tooltip_desc_lbl.text = "Unlock parent nodes to ascend toward Tier V Keystones. Invest Skill Points earned from leveling up."
	_tooltip_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_desc_lbl.add_theme_font_size_override("font_size", 5)
	_tooltip_desc_lbl.add_theme_color_override("font_color", Color(0.20, 0.13, 0.09, 1.0))
	ivb.add_child(_tooltip_desc_lbl)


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
	var cur := int(ranks.get(nid, 0))
	if cur >= int(cfg["max_rank"]):
		return false
	var reqs: Array = cfg["reqs"]
	if reqs.is_empty():
		return true
	# Any-parent unlock for diamond-merge nodes (so branching paths feel flexible & rewarding!)
	# except Tier 5 Keystones which require at least one Tier 4 parent unlocked.
	for req_id in reqs:
		if int(ranks.get(req_id, 0)) > 0:
			return true
	return false


func _hit_test_node(local_pos: Vector2) -> String:
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var pos: Vector2 = cfg["pos"]
		var hit_r: float = 20.0 if bool(cfg.get("keystone", false)) else (16.0 if bool(cfg.get("major", false)) else 14.0)
		if local_pos.distance_to(pos) <= hit_r:
			return String(nid)
	return ""


func _on_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var hit: String = _hit_test_node(mm.position)
		if hit != _hovered_nid:
			_hovered_nid = hit
			if hit != "":
				_inspect_node(hit)
				SfxPlayer.play(self, "hover", 0.08, -8.0)
			_canvas_ctrl.queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var hit_c: String = _hit_test_node(mb.position)
			if hit_c != "":
				_selected_nid = hit_c
				_on_node_clicked(hit_c)


func _inspect_node(nid: String) -> void:
	var cfg: Dictionary = SkillTreeData.NODES.get(nid, {})
	if cfg.is_empty():
		return
	var ranks := _get_ranks()
	var cur := int(ranks.get(nid, 0))
	var mx := int(cfg["max_rank"])
	var tier_num: int = int(cfg.get("tier", 1))
	var tag: String = "KEYSTONE" if bool(cfg.get("keystone", false)) else ("MAJOR" if bool(cfg.get("major", false)) else "TIER %d" % tier_num)
	var status: String = "MAXED" if cur >= mx else ("READY TO UNLOCK" if _is_node_available(nid) else "LOCKED — UNLOCK PARENT")
	_tooltip_title_lbl.text = "[%s] %s  (%d/%d)  —  %s" % [tag, String(cfg["name"]).to_upper(), cur, mx, status]
	_tooltip_desc_lbl.text = String(cfg["desc"])


func _on_node_clicked(nid: String) -> void:
	if _prog == null:
		return
	_inspect_node(nid)
	if _get_skill_points() <= 0:
		SfxPlayer.play(self, "block", 0.04, -4.0)
		_tooltip_title_lbl.text = "NO SKILL POINTS AVAILABLE"
		_tooltip_desc_lbl.text = "Level up via combat or at the Haven Waystone to earn more Skill Points."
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
	_inspect_node(nid)


func _apply_passives_to_hero() -> void:
	if _hero == null or not is_instance_valid(_hero):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_hero = players[0]
	if _hero != null and is_instance_valid(_hero) and _hero.has_method("apply_skill_tree_passives"):
		_hero.apply_skill_tree_passives(SkillTreeData.compute_modifiers(_get_ranks()))


func _refresh_tree() -> void:
	var pts := _get_skill_points()
	var total_ranks: int = 0
	var ranks := _get_ranks()
	for k in ranks.keys():
		total_ranks += int(ranks[k])
	_points_badge.text = "POINTS: %d  |  RANK: %d" % [pts, total_ranks]
	_points_badge.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72, 1.0) if pts > 0 else Color(0.78, 0.74, 0.66, 1.0))
	if _canvas_ctrl != null:
		_canvas_ctrl.queue_redraw()


func _on_canvas_draw() -> void:
	var c := _canvas_ctrl
	var sz := c.size
	var font := UiTheme.get_pixel_font()
	var ink := Color(0.05, 0.04, 0.07, 1.0)
	var ranks := _get_ranks()
	var pts := _get_skill_points()
	var pulse: float = 0.74 + 0.26 * sin(_anim_t)

	# 1) Deep nocturnal starry obsidian parchment backdrop with subtle vertical branch lanes
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.07, 0.07, 0.11, 1.0))

	for b in SkillTreeData.BRANCHES:
		var bx: float = float(b["x"])
		var bcol: Color = b["color"]
		var lane := Rect2(Vector2(bx - 78.0, 4.0), Vector2(156.0, sz.y - 8.0))
		c.draw_rect(lane, Color(bcol.r * 0.14, bcol.g * 0.14, bcol.b * 0.14, 0.36))
		PixelDraw.draw_pixel_box_outline(c, lane, Color(bcol.r, bcol.g, bcol.b, 0.24), 1.0)
		# Branch crest banner
		var bname: String = String(b["name"])
		var bsub: String = String(b.get("subtitle", ""))
		var tw: float = font.get_string_size(bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		c.draw_string(font, Vector2(bx - tw * 0.5 + 1.0, 15.0), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, ink)
		c.draw_string(font, Vector2(bx - tw * 0.5, 14.0), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, bcol)
		var sw: float = font.get_string_size(bsub, HORIZONTAL_ALIGNMENT_LEFT, -1, 4).x
		c.draw_string(font, Vector2(bx - sw * 0.5, 22.0), bsub, HORIZONTAL_ALIGNMENT_LEFT, -1, 4, Color(0.76, 0.72, 0.66, 0.72))

	# Subtle horizontal Tier guide markings (T1..T5)
	var tier_ys: Array[float] = [42.0, 112.0, 186.0, 264.0, 342.0]
	var tier_roman: Array[String] = ["I", "II", "III", "IV", "V"]
	for ti in range(tier_ys.size()):
		var ty: float = tier_ys[ti]
		c.draw_line(Vector2(6.0, ty), Vector2(sz.x - 6.0, ty), Color(0.45, 0.42, 0.52, 0.14), 1.0)
		c.draw_string(font, Vector2(6.0, ty + 3.0), tier_roman[ti], HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.62, 0.58, 0.50, 0.55))

	# 2) Glowing Rune Connector Lines between parent & child nodes
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var to_pos: Vector2 = cfg["pos"]
		var bcol: Color = SkillTreeData.get_branch_color(cfg["branch"])
		var cur_rank: int = int(ranks.get(nid, 0))
		for req_id in cfg["reqs"]:
			var req_cfg: Dictionary = SkillTreeData.NODES.get(req_id, {})
			if req_cfg.is_empty():
				continue
			var from_pos: Vector2 = req_cfg["pos"]
			var parent_rank: int = int(ranks.get(req_id, 0))
			var both_unlocked: bool = (cur_rank > 0 and parent_rank > 0)
			var can_flow: bool = (parent_rank > 0)
			# Dark etched ink bed under every line
			c.draw_line(from_pos, to_pos, ink, 5.0 if both_unlocked else 3.0)
			if both_unlocked:
				c.draw_line(from_pos, to_pos, Color(bcol.r, bcol.g, bcol.b, 0.95), 2.5)
				c.draw_line(from_pos, to_pos, Color(1.0, 0.96, 0.76, 0.75 * pulse), 1.0)
			elif can_flow:
				c.draw_line(from_pos, to_pos, bcol.darkened(0.32), 1.8)
			else:
				c.draw_line(from_pos, to_pos, Color(0.24, 0.25, 0.32, 0.78), 1.2)

	# 3) Ornate Pixel-Art Node Sockets (Octagonal/Diamond Medallions & Gilded Keystones)
	for nid in SkillTreeData.NODES.keys():
		var cfg: Dictionary = SkillTreeData.NODES[nid]
		var pos: Vector2 = cfg["pos"]
		var bcol: Color = SkillTreeData.get_branch_color(cfg["branch"])
		var cur: int = int(ranks.get(nid, 0))
		var mx: int = int(cfg["max_rank"])
		var is_keystone: bool = bool(cfg.get("keystone", false))
		var is_major: bool = bool(cfg.get("major", false))
		var is_avail: bool = _is_node_available(nid)
		var is_hover: bool = (nid == _hovered_nid)

		var rad: float = 17.0 if is_keystone else (14.0 if is_major else 11.5)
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
			rim_col = bcol.lightened(0.18) if pts > 0 else Color(0.60, 0.56, 0.46, 0.92)

		if is_hover:
			rim_col = Color(1.0, 0.98, 0.72, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad + 4.5, Color(bcol.r, bcol.g, bcol.b, 0.28), 1.0, Color(1.0, 0.94, 0.56, 0.85))
		elif is_avail and pts > 0 and cur == 0:
			PixelDraw.draw_pixel_diamond(c, pos, rad + 3.0, Color(bcol.r, bcol.g, bcol.b, 0.16 * pulse), 1.0)

		if is_keystone:
			# Ornate Gilded Crown Diamond + Square Crest for Tier V Keystones
			PixelDraw.draw_pixel_diamond(c, pos, rad + 2.5, ink, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad + 1.0, rim_col, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad - 2.0, fill_col, 1.0)
			var sq := Rect2(pos - Vector2(rad * 0.62, rad * 0.62), Vector2(rad * 1.24, rad * 1.24))
			PixelDraw.draw_pixel_box_outline(c, sq, rim_col, 1.0)
		elif is_major:
			# Octagonal Brass-Riveted Socket for Major Nodes
			PixelDraw.draw_pixel_diamond(c, pos, rad + 2.0, ink, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad, rim_col, 1.0)
			PixelDraw.draw_pixel_diamond(c, pos, rad - 2.0, fill_col, 1.0)
		else:
			# Beveled Iron & Brass Frame for Standard Nodes
			var box := Rect2(pos - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
			c.draw_rect(box.grow(1.5), ink)
			c.draw_rect(box, rim_col)
			c.draw_rect(box.grow(-1.5), fill_col)
			# Corner brass rivets
			c.draw_rect(Rect2(box.position, Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))
			c.draw_rect(Rect2(Vector2(box.end.x - 2.0, box.position.y), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))
			c.draw_rect(Rect2(Vector2(box.position.x, box.end.y - 2.0), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))
			c.draw_rect(Rect2(box.end - Vector2(2.0, 2.0), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.85))

		# Node pixel-art icon inside the socket
		var tex: Texture2D = _node_icons.get(nid, null) as Texture2D
		if tex != null:
			var isz: float = 16.0 if is_keystone else (14.0 if is_major else 12.0)
			var mod := Color.WHITE if (cur > 0 or is_avail) else Color(0.42, 0.42, 0.48, 0.88)
			c.draw_texture_rect(tex, Rect2(pos - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz)), false, mod)

		# Crisp Rank Pip Dots below each node (e.g., ● ● ○)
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

		# Keystone title tag underneath
		if is_keystone:
			var ktxt: String = String(cfg["name"]).to_upper()
			var ktw: float = font.get_string_size(ktxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 5).x
			c.draw_string(font, Vector2(pos.x - ktw * 0.5 + 1.0, py + 11.0), ktxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
			c.draw_string(font, Vector2(pos.x - ktw * 0.5, py + 10.0), ktxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(1.0, 0.92, 0.52, 1.0) if cur > 0 else bcol)
