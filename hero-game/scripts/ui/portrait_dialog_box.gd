extends CanvasLayer

# Compact Portrait Dialogue Box:
# Displays 48x48 pixel-art portraits (Nearest) with lively idle animation,
# 5-Heart affinity meter, Converse, Run Favor -> Permanent Quest offering,
# Partner Bond Choice (Sworn Best Friends vs Romance at 3+ Hearts),
# Step-by-step Haven Guide dialogue, and NPC Services.

const PortraitData = preload("res://scripts/data/portrait_data.gd")
const RelationshipManager = preload("res://scripts/data/relationship_manager.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _npc_id: String = "lyraen"
var _npc_name: String = "Lyraen"
var _npc_role: String = "firekeeper"
var _role_title: String = "WAYKEEPER"

var _portrait_rect: TextureRect = null
var _portrait_anim_t: float = 0.0
var _talk_bounce: float = 0.0
var _name_lbl: Label = null
var _hearts_lbl: Label = null
var _body_lbl: Label = null
var _status_lbl: Label = null
var _btn_row: HBoxContainer = null
var _type_full_text: String = ""
var _type_char_f: float = 0.0
var _type_last_char: int = 0


func _ready() -> void:
	name = "PortraitDialogBox"
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _process(delta: float) -> void:
	if not visible or _portrait_rect == null:
		return
	_advance_typewriter(delta)
	_portrait_anim_t += delta
	if _talk_bounce > 0.0:
		_talk_bounce = maxf(0.0, _talk_bounce - delta * 4.5)
	var breath: float = sin(_portrait_anim_t * 2.8)
	var sway: float = sin(_portrait_anim_t * 1.55) * 0.026
	var talk_hop: float = sin(_talk_bounce * PI) * 2.2
	_portrait_rect.pivot_offset = Vector2(28.0, 52.0)
	_portrait_rect.position.y = -breath * 1.1 - talk_hop
	_portrait_rect.rotation = sway
	_portrait_rect.scale = Vector2(1.0 - breath * 0.018, 1.0 + breath * 0.026)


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
	elif p_role == "guide" or p_role == "elder":
		_npc_id = "aldric"
	else:
		_npc_id = "partner"

	visible = true
	_set_hero_dialogue_lock(true)

	if p_role == "guide" or p_role == "elder":
		_open_guide_dialogue()
		return

	var interact_res: Dictionary = RelationshipManager.record_interaction(_npc_id)
	var dlg: Dictionary = RelationshipManager.get_next_dialogue(_npc_id, false)
	var leveled: bool = bool(interact_res.get("leveled_up", false)) or bool(dlg.get("leveled_up", false))
	_apply_display(String(dlg["expr"]), String(dlg["text"]))
	if leveled:
		_status_lbl.text = "BOND DEEPENED! (%d/5)" % RelationshipManager.get_hearts(_npc_id)
		SfxPlayer.play(self, "quest", 0.02)
	else:
		_status_lbl.text = "Bonds deepen permanently as you converse across runs."
		SfxPlayer.play(self, "click", 0.03)
	_rebuild_action_buttons()


func _open_guide_dialogue() -> void:
	var world := get_parent()
	var guide: Node = world.get_node_or_null("HavenGuide") if world != null else null
	var step: int = 0
	if guide != null and guide.has_method("get_current_step"):
		step = int(guide.call("get_current_step"))
	var expr: String = "warm"
	var text: String = ""
	match step:
		0:
			text = "Welcome to Haven! First, visit Merchant Maren at the east stall to claim a free starter weapon—Sword & Shield, Bow, or Staff."
			_status_lbl.text = "STEP 1/3: Claim a free starter weapon from Merchant Maren (East)."
		1:
			text = "Good steel in hand! Next, head northeast to the Guild Hall and speak with Guildmaster Vex—you can recruit up to 3 allies for a 4-hero party."
			_status_lbl.text = "STEP 2/3: Recruit allies from Guildmaster Vex (NE Guild Hall)."
		2:
			text = "You're ready for the Wilds! Step through the North Gate. You keep 50G by default after every run, and all XP is permanent!"
			_status_lbl.text = "STEP 3/3: Enter the North Expedition Gate!"
		_:
			expr = "happy"
			text = "Spend permanent XP on Soul Blessings at Lyraen, Blueprints at Borrak, or your Skill Tree [K]. Spend Run Gold to level up in dungeon safe rooms!"
			_status_lbl.text = "TIP: 50G is kept after every run (expandable via Lyraen's Gold Vault)."
	_apply_display(expr, text)
	_hearts_lbl.text = "GUIDE"
	SfxPlayer.play(self, "click", 0.03)
	for ch in _btn_row.get_children():
		ch.queue_free()
	_add_btn("GOT IT", close_box)


func close_box() -> void:
	visible = false
	_set_hero_dialogue_lock(false)
	var world: Node = get_parent()
	if world != null and world.has_method("auto_save"):
		world.call("auto_save", "TALK")


func _apply_display(expr: String, text: String) -> void:
	_portrait_rect.texture = PortraitData.get_portrait(_npc_id, expr)
	_talk_bounce = 1.0
	var hearts: int = RelationshipManager.get_hearts(_npc_id)
	var bond_tag: String = ""
	if _npc_id == "partner":
		var b: String = RelationshipManager.get_bond("partner")
		if b == "romance":
			bond_tag = " [BELOVED]"
		elif b == "best_friend":
			bond_tag = " [SWORN]"
	_name_lbl.text = "%s — %s%s" % [_npc_name.to_upper(), _role_title, bond_tag]
	_hearts_lbl.text = RelationshipManager.get_heart_string(hearts)
	_set_dialog_text(text)


func _rebuild_action_buttons() -> void:
	for ch in _btn_row.get_children():
		ch.queue_free()

	_add_btn("CHAT", func() -> void:
		var dlg: Dictionary = RelationshipManager.get_next_dialogue(_npc_id, true)
		_apply_display(String(dlg["expr"]), String(dlg["text"]))
		_status_lbl.text = "BOND DEEPENED! (%d/5)" % int(dlg["hearts"]) if bool(dlg["leveled_up"]) else "Shared stories of The Continent."
		SfxPlayer.play(self, "quest" if bool(dlg["leveled_up"]) else "click", 0.03)
		_rebuild_action_buttons()
	)

	_add_btn("QUEST", func() -> void:
		_offer_npc_quest()
	)

	if _npc_id == "partner" and RelationshipManager.get_hearts("partner") >= 3:
		_add_btn("BOND", func() -> void:
			_open_bond_choice()
		)

	if _npc_role in ["firekeeper", "blacksmith", "merchant", "guildmaster"]:
		var world_chk: Node = get_parent()
		var drm_chk: Node = world_chk.get_node_or_null("DungeonRunManager") if world_chk != null else null
		var in_run_chk: bool = (drm_chk != null and "is_in_run" in drm_chk and bool(drm_chk.get("is_in_run")))
		var srv_lbl: String = ("LEVEL UP" if in_run_chk else "BLESSINGS") if _npc_role == "firekeeper" else ("FORGE" if _npc_role == "blacksmith" else ("SHOP" if _npc_role == "merchant" else "GUILD"))
		_add_btn(srv_lbl, func() -> void:
			visible = false
			var world: Node = get_parent()
			if world != null:
				var ndm: Node = world.get_node_or_null("NpcDialogMenu")
				if ndm != null and ndm.has_method("open_for_npc"):
					ndm.call("open_for_npc", _npc_name, _npc_role, _role_title)
		)

	_add_btn("CLOSE", close_box)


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
		var msg: String = String(qm.call("register_and_accept_quest", qdef, use_perm))
		_apply_display("warm" if use_perm else "serious", String(qdef["desc"]))
		_status_lbl.text = msg
		SfxPlayer.play(self, "quest", 0.02)


func _open_bond_choice() -> void:
	_apply_display("warm", "We've walked through Miasma and fire together since leaving home. Tell me—what are we to each other on this journey?")
	_status_lbl.text = "Choose your Partner Bond (permanent synergy perk):"
	for ch in _btn_row.get_children():
		ch.queue_free()
	_add_btn("BEST FRIENDS (+STAM)", func() -> void:
		RelationshipManager.set_partner_bond("best_friend")
		_apply_display("happy", "Sworn Best Friends—back to back against whatever the Continent throws at us! Oath of the Hearth sealed!")
		_status_lbl.text = "BOND SEALED: SWORN BEST FRIENDS"
		SfxPlayer.play(self, "quest", 0.02)
		_rebuild_action_buttons()
	)
	_add_btn("ROMANCE (+ATK)", func() -> void:
		RelationshipManager.set_partner_bond("romance")
		_apply_display("happy", "I was hoping you'd say that. Even if the Sovereign's shadow falls over the whole Continent, my heart is yours.")
		_status_lbl.text = "BOND SEALED: BELOVED"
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
	dim.color = Color(0.02, 0.02, 0.04, 0.50)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	frame.offset_left = -196.0
	frame.offset_right = 196.0
	frame.offset_top = -94.0
	frame.offset_bottom = -8.0
	UiTheme.apply_to_control(frame)
	frame.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	add_child(frame)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	frame.add_child(row)

	# Compact Portrait Card with animated portrait holder
	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(62, 62)
	p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_frame.clip_contents = true
	p_frame.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	row.add_child(p_frame)

	var p_holder := Control.new()
	p_holder.custom_minimum_size = Vector2(56, 56)
	p_holder.clip_contents = true
	p_frame.add_child(p_holder)

	_portrait_rect = TextureRect.new()
	_portrait_rect.size = Vector2(56, 56)
	_portrait_rect.custom_minimum_size = Vector2(56, 56)
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p_holder.add_child(_portrait_rect)

	# Right Dialogue Column
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)

	var hdr := HBoxContainer.new()
	col.add_child(hdr)

	_name_lbl = Label.new()
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.add_theme_font_size_override("font_size", 5)
	_name_lbl.add_theme_color_override("font_color", Color(0.32, 0.16, 0.08, 1.0))
	hdr.add_child(_name_lbl)

	_hearts_lbl = Label.new()
	_hearts_lbl.add_theme_font_size_override("font_size", 6)
	_hearts_lbl.add_theme_color_override("font_color", Color(0.76, 0.14, 0.24, 1.0))
	hdr.add_child(_hearts_lbl)

	_body_lbl = Label.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 5)
	_body_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.07, 1.0))
	col.add_child(_body_lbl)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 4)
	_status_lbl.add_theme_color_override("font_color", Color(0.18, 0.42, 0.24, 1.0))
	col.add_child(_status_lbl)

	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 3)
	col.add_child(_btn_row)


func _set_dialog_text(txt: String) -> void:
	_type_full_text = txt
	_type_char_f = 0.0
	_type_last_char = 0
	if _body_lbl != null:
		_body_lbl.text = txt
		_body_lbl.visible_characters = 0


func _advance_typewriter(delta: float) -> void:
	if _body_lbl == null or not visible:
		return
	var total_len: int = _type_full_text.length()
	if _type_last_char >= total_len:
		return
	_type_char_f += delta * 52.0
	var next_c: int = mini(total_len, int(_type_char_f))
	if next_c > _type_last_char:
		_body_lbl.visible_characters = next_c
		if next_c % 3 == 1 and _type_full_text.substr(next_c - 1, 1) != " ":
			SfxPlayer.play(self, "talk_blip", 0.08, -9.0)
		_type_last_char = next_c


func _set_hero_dialogue_lock(locked: bool) -> void:
	var world := get_parent()
	if world != null:
		var hero := world.get_node_or_null("Hero")
		if hero != null and "in_dialogue" in hero:
			hero.in_dialogue = locked
