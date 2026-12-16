extends CanvasLayer

# Stardew Valley x Hades Portrait Dialogue Box:
# Displays 48x48 pixel-art portraits (2x crisp Nearest), 5-Heart affinity meter,
# Chat, Gift (Ore / Aether Shard), Run Favor -> Permanent Quest offering,
# Partner Bond Choice (Sworn Best Friends vs Romance at 3+ Hearts), and NPC Services.

const PortraitData = preload("res://scripts/data/portrait_data.gd")
const RelationshipManager = preload("res://scripts/data/relationship_manager.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _npc_id: String = "lyraen"
var _npc_name: String = "Lyraen"
var _npc_role: String = "firekeeper"
var _role_title: String = "WAYKEEPER"

var _portrait_rect: TextureRect = null
var _name_lbl: Label = null
var _hearts_lbl: Label = null
var _body_lbl: Label = null
var _status_lbl: Label = null
var _btn_row: HBoxContainer = null


func _ready() -> void:
	name = "PortraitDialogBox"
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close_box()
		get_viewport().set_input_as_handled()


func open_for_npc(p_name: String, p_role: String, p_title: String, explicit_id: String = "") -> void:
	_npc_name = p_name
	_npc_role = p_role
	_role_title = p_title
	if explicit_id != "":
		_npc_id = explicit_id.to_lower()
	elif p_role == "firekeeper":
		_npc_id = "lyraen"
	elif p_role == "blacksmith":
		_npc_id = "borrak"
	elif p_role == "merchant":
		_npc_id = "maren"
	elif p_role == "guildmaster":
		_npc_id = "vex"
	else:
		_npc_id = "partner"

	visible = true
	get_tree().paused = true
	var dlg: Dictionary = RelationshipManager.get_next_dialogue(_npc_id)
	_apply_display(String(dlg["expr"]), String(dlg["text"]))
	if bool(dlg["leveled_up"]):
		_status_lbl.text = "HEART INCREASED! (%d/5)" % int(dlg["hearts"])
		SfxPlayer.play(self, "quest", 0.02)
	else:
		_status_lbl.text = "Affinity grows as you chat, share gifts, and complete Run Favors."
		SfxPlayer.play(self, "click", 0.03)
	_rebuild_action_buttons()


func close_box() -> void:
	visible = false
	get_tree().paused = false
	var world := get_parent()
	if world != null and world.has_method("auto_save"):
		world.auto_save("TALK")


func _apply_display(expr: String, text: String) -> void:
	_portrait_rect.texture = PortraitData.get_portrait(_npc_id, expr)
	var hearts: int = RelationshipManager.get_hearts(_npc_id)
	var bond_tag: String = ""
	if _npc_id == "partner":
		var b: String = RelationshipManager.get_bond("partner")
		if b == "romance":
			bond_tag = "  [BELOVED]"
		elif b == "best_friend":
			bond_tag = "  [SWORN BEST FRIEND]"
	_name_lbl.text = "%s — %s%s" % [_npc_name.to_upper(), _role_title, bond_tag]
	_hearts_lbl.text = RelationshipManager.get_heart_string(hearts)
	_body_lbl.text = text


func _rebuild_action_buttons() -> void:
	for ch in _btn_row.get_children():
		ch.queue_free()

	_add_btn("CHAT", func() -> void:
		var dlg: Dictionary = RelationshipManager.get_next_dialogue(_npc_id)
		_apply_display(String(dlg["expr"]), String(dlg["text"]))
		_status_lbl.text = "HEART UP! (%d/5)" % int(dlg["hearts"]) if bool(dlg["leveled_up"]) else "Shared stories of The Continent."
		SfxPlayer.play(self, "quest" if bool(dlg["leveled_up"]) else "click", 0.03)
		_rebuild_action_buttons()
	)

	_add_btn("GIFT ORE", func() -> void:
		_do_gift("iron_ore")
	)

	_add_btn("GIFT SHARD", func() -> void:
		_do_gift("ember_shard")
	)

	_add_btn("QUEST / FAVOR", func() -> void:
		_offer_npc_quest()
	)

	if _npc_id == "partner" and RelationshipManager.get_hearts("partner") >= 3:
		_add_btn("CHOOSE BOND", func() -> void:
			_open_bond_choice()
		)

	if _npc_role in ["firekeeper", "blacksmith", "merchant", "guildmaster"]:
		var srv_lbl: String = "LEVEL UP" if _npc_role == "firekeeper" else ("FORGE" if _npc_role == "blacksmith" else ("SHOP" if _npc_role == "merchant" else "GUILD"))
		_add_btn(srv_lbl, func() -> void:
			visible = false
			var world := get_parent()
			if world != null:
				var ndm := world.get_node_or_null("NpcDialogMenu")
				if ndm != null and ndm.has_method("open_for_npc"):
					ndm.open_for_npc(_npc_name, _npc_role, _role_title)
		)

	_add_btn("CLOSE", close_box)


func _do_gift(res_key: String) -> void:
	var world := get_parent()
	var prog: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var res: Dictionary = RelationshipManager.give_gift(_npc_id, res_key, prog)
	_apply_display(String(res["expr"]), String(res["text"]))
	if bool(res["ok"]):
		_status_lbl.text = "HEART UP! (%d/5)" % int(res["hearts"]) if bool(res["leveled_up"]) else "Gift accepted! Affinity increased."
		SfxPlayer.play(self, "chest", 0.03)
	else:
		_status_lbl.text = String(res["text"])
		SfxPlayer.play(self, "block", 0.03)
	_rebuild_action_buttons()


func _offer_npc_quest() -> void:
	var world := get_parent()
	var qm: Node = world.get_node_or_null("QuestManager") if world != null else null
	if qm == null:
		return
	var lore: Dictionary = RelationshipManager.NPC_LORE.get(_npc_id, RelationshipManager.NPC_LORE["lyraen"])
	var hearts: int = RelationshipManager.get_hearts(_npc_id)
	var use_perm: bool = (hearts >= 2)
	var qdef: Dictionary = lore["perm_quest"] if use_perm else lore["run_favor"]
	if qm.has_method("register_and_accept_quest"):
		var msg: String = qm.register_and_accept_quest(qdef, use_perm)
		_apply_display("warm" if use_perm else "serious", String(qdef["desc"]))
		_status_lbl.text = msg
		SfxPlayer.play(self, "quest", 0.02)


func _open_bond_choice() -> void:
	_apply_display("warm", "We've walked through Miasma and fire together since leaving home. Tell me—what are we to each other on this journey?")
	_status_lbl.text = "Choose your Partner Bond (unlocks permanent synergy perk):"
	for ch in _btn_row.get_children():
		ch.queue_free()
	_add_btn("SWORN BEST FRIENDS (+STAM)", func() -> void:
		RelationshipManager.set_partner_bond("best_friend")
		_apply_display("happy", "Sworn Best Friends—back to back against whatever the Continent throws at us! Oath of the Hearth sealed!")
		_status_lbl.text = "BOND SEALED: SWORN BEST FRIENDS (Oath of the Hearth)"
		SfxPlayer.play(self, "quest", 0.02)
		_rebuild_action_buttons()
	)
	_add_btn("ROMANCE (+ATK & SKILL)", func() -> void:
		RelationshipManager.set_partner_bond("romance")
		_apply_display("happy", "I was hoping you'd say that. Even if the Sovereign's shadow falls over the whole Continent, my heart is yours.")
		_status_lbl.text = "BOND SEALED: BELOVED (Oath of the Starlight)"
		SfxPlayer.play(self, "quest", 0.02)
		_rebuild_action_buttons()
	)
	_add_btn("BACK", _rebuild_action_buttons)


func _add_btn(label_txt: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = label_txt
	btn.add_theme_font_size_override("font_size", 5)
	UiTheme.apply_to_control(btn)
	btn.pressed.connect(cb)
	_btn_row.add_child(btn)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.56)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	frame.offset_left = 44.0
	frame.offset_right = -44.0
	frame.offset_top = -134.0
	frame.offset_bottom = -10.0
	UiTheme.apply_to_control(frame)
	frame.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	add_child(frame)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	frame.add_child(row)

	# Portrait Card
	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(92, 92)
	p_frame.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	row.add_child(p_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(90, 90)
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p_frame.add_child(_portrait_rect)

	# Right Dialogue Column
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)

	var hdr := HBoxContainer.new()
	col.add_child(hdr)

	_name_lbl = Label.new()
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.add_theme_font_size_override("font_size", 6)
	_name_lbl.add_theme_color_override("font_color", Color(0.32, 0.16, 0.08, 1.0))
	hdr.add_child(_name_lbl)

	_hearts_lbl = Label.new()
	_hearts_lbl.add_theme_font_size_override("font_size", 7)
	_hearts_lbl.add_theme_color_override("font_color", Color(0.76, 0.14, 0.24, 1.0))
	hdr.add_child(_hearts_lbl)

	_body_lbl = Label.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 6)
	_body_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.07, 1.0))
	col.add_child(_body_lbl)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 5)
	_status_lbl.add_theme_color_override("font_color", Color(0.18, 0.42, 0.24, 1.0))
	col.add_child(_status_lbl)

	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 4)
	col.add_child(_btn_row)
