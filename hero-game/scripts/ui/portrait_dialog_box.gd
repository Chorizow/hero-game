extends CanvasLayer

# Fields of Mistria-Style Bust Portrait Dialogue Box (Ashbound 32-Bit):
# - Large waist-up transparent 32-bit pixel-art bust (108x120) standing ABOVE
#   the left lip of a wide dark-slate dialogue box so the game world shows behind it.
# - Compact parchment nameplate pill tab tucked on the top-left lip ([♥] Name)
#   and heart affinity pips on the top-right lip.
# - Multi-beat NPC <-> Protagonist conversations where our hero steps in with
#   his own bust portrait and warm, hopeful Himmel-style replies.
# - [E] / Space / Click advances beats; service/action buttons appear once finished.

const PortraitData = preload("res://scripts/data/portrait_data.gd")
const RelationshipManager = preload("res://scripts/data/relationship_manager.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _npc_id: String = "lyraen"
var _npc_name: String = "Lyraen"
var _npc_role: String = "firekeeper"
var _role_title: String = "WAYKEEPER"
var _is_rescue_mode: bool = false

var _bust_rect: TextureRect = null
var _portrait_anim_t: float = 0.0
var _talk_bounce: float = 0.0
var _bust_base_pos: Vector2 = Vector2(-196.0, -154.0)

var _name_icon_rect: TextureRect = null
var _name_lbl: Label = null
var _hearts_pill: PanelContainer = null
var _hearts_lbl: Label = null
var _hearts_row: HBoxContainer = null
var _heart_rects: Array[TextureRect] = []
var _tex_heart_full: ImageTexture = null
var _tex_heart_empty: ImageTexture = null
var _tex_hero_star: ImageTexture = null
var _body_lbl: Label = null
var _status_lbl: Label = null
var _btn_row: HBoxContainer = null
var _advance_badge: PanelContainer = null
var _advance_lbl: Label = null

var _beats: Array = []
var _beat_idx: int = 0
var _type_full_text: String = ""
var _type_char_f: float = 0.0
var _type_last_char: int = 0
var _status_override: String = ""


func _ready() -> void:
	name = "PortraitDialogBox"
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _process(delta: float) -> void:
	if not visible or _bust_rect == null:
		return
	_advance_typewriter(delta)
	_portrait_anim_t += delta
	if _talk_bounce > 0.0:
		_talk_bounce = maxf(0.0, _talk_bounce - delta * 5.2)

	# Subtle alive breathing & gentle hop on new dialogue beat
	var breath: float = sin(_portrait_anim_t * 2.4)
	var talk_hop: float = sin(_talk_bounce * PI) * 3.0
	_bust_rect.pivot_offset = Vector2(36.0, 72.0)
	_bust_rect.offset_top = -164.0 - breath * 1.0 - talk_hop
	_bust_rect.offset_bottom = -92.0 - breath * 1.0 - talk_hop
	_bust_rect.scale = Vector2(1.0 - breath * 0.008, 1.0 + breath * 0.012)

	if _advance_badge != null and _advance_badge.visible:
		var pulse: float = sin(_portrait_anim_t * 6.0) * 1.2
		_advance_badge.offset_bottom = -18.0 + pulse
		_advance_badge.offset_top = -31.0 + pulse


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close_box()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_handle_advance_input()
		get_viewport().set_input_as_handled()


func _handle_advance_input() -> void:
	# 1) If typewriter is still revealing text, snap to full line first
	if _type_last_char < _type_full_text.length():
		_type_last_char = _type_full_text.length()
		_type_char_f = float(_type_last_char)
		if _body_lbl != null:
			_body_lbl.visible_characters = _type_last_char
		_refresh_beat_footer()
		return
	# 2) If there are more beats in the conversation, advance to the next beat
	if _beat_idx + 1 < _beats.size():
		_beat_idx += 1
		_show_current_beat()
		SfxPlayer.play(self, "click", 0.04)
		return
	# 3) On final beat of rescue exchange, [E] closes cleanly
	if _is_rescue_mode:
		close_box()


func open_for_npc(p_name: String, p_role: String, p_title: String, explicit_id: String = "") -> void:
	_is_rescue_mode = false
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
	if leveled:
		_status_override = "BOND DEEPENED! (%d/5)" % RelationshipManager.get_hearts(_npc_id)
		SfxPlayer.play(self, "quest", 0.02)
	else:
		_status_override = ""
		SfxPlayer.play(self, "click", 0.03)
	var beats_v: Variant = dlg.get("beats", [])
	_start_beats(beats_v as Array if typeof(beats_v) == TYPE_ARRAY else [])


func open_rescue_exchange(ward_name: String) -> void:
	_is_rescue_mode = true
	_npc_id = "ward"
	_npc_name = ward_name.capitalize()
	_npc_role = "ward"
	_role_title = "RESCUED TRAVELER"
	_status_override = "SAVED IN THE WILDS · BONUS CHEST GRANTED"
	visible = true
	_set_hero_dialogue_lock(true)
	SfxPlayer.play(self, "quest", 0.02)
	_start_beats(RelationshipManager.get_ward_rescue_beats())


func _open_guide_dialogue() -> void:
	var world := get_parent()
	var guide: Node = world.get_node_or_null("HavenGuide") if world != null else null
	var step: int = 0
	if guide != null and guide.has_method("get_current_step"):
		step = int(guide.call("get_current_step"))
	var guide_beats: Array = []
	match step:
		0:
			guide_beats = [
				{"speaker": "npc", "expr": "warm", "text": "Welcome to Haven, young friend. Visit Merchant Maren at the east stall first—she'll fit you with a free starter weapon."},
				{"speaker": "hero", "expr": "happy", "text": "Thank you, Elder Aldric! I'll grab a blade and make sure everyone here can breathe a little easier."},
			]
			_status_override = "STEP 1/3: Claim a free starter weapon from Merchant Maren (East)."
		1:
			guide_beats = [
				{"speaker": "npc", "expr": "warm", "text": "Good steel in hand! Head northeast to the Guild Hall and speak with Vex—you can bring up to three allies into the Wilds."},
				{"speaker": "hero", "expr": "warm", "text": "Nobody should have to face the ash alone. I'll go rally the squad!"},
			]
			_status_override = "STEP 2/3: Recruit allies from Guildmaster Vex (NE Guild Hall)."
		2:
			guide_beats = [
				{"speaker": "npc", "expr": "warm", "text": "You're ready for the North Gate. You keep 50G by default after every run, and every drop of XP stays with you forever."},
				{"speaker": "hero", "expr": "happy", "text": "We'll bring some light back from those ruins, Elder. Keep the lantern burning for us!"},
			]
			_status_override = "STEP 3/3: Step through the North Expedition Gate!"
		_:
			guide_beats = [
				{"speaker": "npc", "expr": "happy", "text": "Spend permanent XP on Soul Blessings at Lyraen, Blueprints at Borrak, or your Skill Tree [K]. Spend Run Gold to level up in safe rooms!"},
				{"speaker": "hero", "expr": "happy", "text": "Got it! And don't worry—we'll keep pushing until the sky over Haven clears."},
			]
			_status_override = "TIP: 50G kept after every run (expandable via Lyraen's Gold Vault)."
	SfxPlayer.play(self, "click", 0.03)
	_start_beats(guide_beats)


func _start_beats(beats_arr: Array) -> void:
	_beats = beats_arr
	if _beats.is_empty():
		_beats = [{"speaker": "npc", "expr": "warm", "text": "May the hearth keep you warm out there."}]
	_beat_idx = 0
	_show_current_beat()


func _show_current_beat() -> void:
	if _beat_idx < 0 or _beat_idx >= _beats.size():
		return
	var beat: Dictionary = _beats[_beat_idx]
	var speaker: String = String(beat.get("speaker", "npc")).to_lower()
	var expr: String = String(beat.get("expr", "warm"))
	var text: String = String(beat.get("text", ""))
	_apply_beat_display(speaker, expr, text)


func _get_hero_display_name() -> String:
	if not SaveManager.current_data.is_empty():
		var hn: String = String(SaveManager.current_data.get("hero_name", "")).strip_edges()
		if hn != "":
			return hn
	return "You"


func _apply_beat_display(speaker: String, expr: String, text: String) -> void:
	var is_hero: bool = (speaker == "hero")
	var portrait_id: String = "hero" if is_hero else _npc_id
	_bust_rect.texture = PortraitData.get_portrait(portrait_id, expr)
	_talk_bounce = 1.0

	if is_hero:
		if _name_icon_rect != null:
			_name_icon_rect.texture = _tex_hero_star
		_name_lbl.text = _get_hero_display_name()
	else:
		if _name_icon_rect != null:
			_name_icon_rect.texture = _tex_heart_full
		var bond_tag: String = ""
		if _npc_id == "partner":
			var b: String = RelationshipManager.get_bond("partner")
			if b == "romance":
				bond_tag = " · Beloved"
			elif b == "best_friend":
				bond_tag = " · Sworn"
		_name_lbl.text = "%s%s" % [_npc_name, bond_tag]

	if _is_rescue_mode:
		_hearts_pill.visible = true
		_hearts_lbl.text = "RESCUED"
		if _hearts_row != null:
			_hearts_row.visible = false
	elif _npc_role == "guide" or _npc_role == "elder":
		_hearts_pill.visible = true
		_hearts_lbl.text = "HAVEN ELDER"
		if _hearts_row != null:
			_hearts_row.visible = false
	else:
		_hearts_pill.visible = true
		var hearts: int = RelationshipManager.get_hearts(_npc_id)
		_hearts_lbl.text = _role_title
		if _hearts_row != null:
			_hearts_row.visible = true
			for i in range(_heart_rects.size()):
				_heart_rects[i].texture = _tex_heart_full if i < hearts else _tex_heart_empty

	_set_dialog_text(text)
	_refresh_beat_footer()


func _refresh_beat_footer() -> void:
	var typing_done: bool = (_type_last_char >= _type_full_text.length())
	var has_more_beats: bool = (_beat_idx + 1 < _beats.size())

	if _advance_badge != null:
		_advance_badge.visible = typing_done and (has_more_beats or _is_rescue_mode)

	if has_more_beats:
		_btn_row.visible = false
		_status_lbl.text = "[E] / SPACE TO CONTINUE (%d/%d)" % [_beat_idx + 1, _beats.size()]
		_status_lbl.add_theme_color_override("font_color", Color(0.36, 0.22, 0.12, 0.95))
	else:
		_status_lbl.text = _status_override
		_status_lbl.add_theme_color_override("font_color", Color(0.46, 0.22, 0.06, 1.0))
		if typing_done:
			_btn_row.visible = true
			_rebuild_action_buttons()
		else:
			_btn_row.visible = false


func close_box() -> void:
	visible = false
	_set_hero_dialogue_lock(false)
	var world: Node = get_parent()
	if world != null and world.has_method("auto_save"):
		world.call("auto_save", "TALK")


func _rebuild_action_buttons() -> void:
	for ch in _btn_row.get_children():
		ch.queue_free()

	if _is_rescue_mode:
		_add_btn("STAY SAFE [E]", close_box)
		return

	if _npc_role == "guide" or _npc_role == "elder":
		_add_btn("CHAT", func() -> void:
			var dlg: Dictionary = RelationshipManager.get_next_dialogue("aldric", true)
			_status_override = ""
			var beats_v: Variant = dlg.get("beats", [])
			_start_beats(beats_v as Array if typeof(beats_v) == TYPE_ARRAY else [])
		)
		_add_btn("CLOSE", close_box)
		return

	_add_btn("CHAT", func() -> void:
		var dlg: Dictionary = RelationshipManager.get_next_dialogue(_npc_id, true)
		_status_override = "BOND DEEPENED! (%d/5)" % int(dlg["hearts"]) if bool(dlg["leveled_up"]) else ""
		SfxPlayer.play(self, "quest" if bool(dlg["leveled_up"]) else "click", 0.03)
		var beats_v: Variant = dlg.get("beats", [])
		_start_beats(beats_v as Array if typeof(beats_v) == TYPE_ARRAY else [])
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
		_status_override = msg
		SfxPlayer.play(self, "quest", 0.02)
		_start_beats([
			{"speaker": "npc", "expr": "warm" if use_perm else "serious", "text": String(qdef["desc"])},
			{"speaker": "hero", "expr": "happy", "text": "Leave it to me! I'll get it done and make it back before the embers cool."},
		])


func _open_bond_choice() -> void:
	_status_override = "Choose your Partner Bond (permanent synergy perk):"
	_beats = [{"speaker": "npc", "expr": "warm", "text": "We've walked through ash and fire together since leaving home. Tell me—what are we to each other on this journey?"}]
	_beat_idx = 0
	_apply_beat_display("npc", "warm", String(_beats[0]["text"]))
	_type_last_char = _type_full_text.length()
	_body_lbl.visible_characters = _type_last_char
	_btn_row.visible = true
	for ch in _btn_row.get_children():
		ch.queue_free()
	_add_btn("BEST FRIENDS (+STAM)", func() -> void:
		RelationshipManager.set_partner_bond("best_friend")
		_status_override = "BOND SEALED: SWORN BEST FRIENDS"
		SfxPlayer.play(self, "quest", 0.02)
		_start_beats([
			{"speaker": "hero", "expr": "happy", "text": "Sworn best friends—back to back through every dark room until we see clear skies again!"},
			{"speaker": "npc", "expr": "happy", "text": "Oath of the Hearth sealed! Nothing on this Continent is breaking us apart."},
		])
	)
	_add_btn("ROMANCE (+ATK)", func() -> void:
		RelationshipManager.set_partner_bond("romance")
		_status_override = "BOND SEALED: BELOVED"
		SfxPlayer.play(self, "quest", 0.02)
		_start_beats([
			{"speaker": "hero", "expr": "warm", "text": "Even if this whole Continent stays dark for a hundred years, walking beside you makes it feel like home."},
			{"speaker": "npc", "expr": "happy", "text": "I was hoping you'd say that. My heart is yours—through every storm ahead."},
		])
	)
	_add_btn("BACK", _rebuild_action_buttons)


func _add_btn(label_txt: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = label_txt
	btn.add_theme_font_size_override("font_size", 5)
	UiTheme.apply_to_control(btn)
	btn.pressed.connect(cb)
	_btn_row.add_child(btn)


func _make_mistria_box_style() -> StyleBox:
	return UiTheme.get_parchment_dialog_style()


func _make_name_pill_style() -> StyleBox:
	return UiTheme.get_parchment_tag_style()


func _make_hearts_pill_style() -> StyleBox:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.12, 0.08, 0.96)
	sb.border_color = Color(0.58, 0.44, 0.25, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb


func _make_keycap_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.15, 0.10, 1.0)
	sb.border_color = Color(0.66, 0.52, 0.32, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	return sb


func _make_pixel_icon(rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
	var h: int = rows.size()
	var w: int = rows[0].length() if h > 0 else 1
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(h):
		var row_str: String = rows[y]
		for x in range(mini(w, row_str.length())):
			var ch: String = row_str.substr(x, 1)
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch] as Color)
	return ImageTexture.create_from_image(img)


func _init_pixel_icons() -> void:
	_tex_heart_full = _make_pixel_icon(PackedStringArray([
		".oo...oo.",
		"oHro.orro",
		"oHRrorrdo",
		"orrrrrrdo",
		".orrrrdo.",
		"..orrdo..",
		"...odo...",
		"....o....",
	]), {
		"o": Color(0.18, 0.05, 0.08, 1.0),
		"H": Color(1.0, 0.72, 0.76, 1.0),
		"R": Color(0.95, 0.36, 0.40, 1.0),
		"r": Color(0.86, 0.22, 0.28, 1.0),
		"d": Color(0.60, 0.12, 0.18, 1.0),
	})
	_tex_heart_empty = _make_pixel_icon(PackedStringArray([
		".oo...oo.",
		"oeeo.oeeo",
		"oeeeoeeeo",
		"oeeeeeeeo",
		".oeeeeeo.",
		"..oeeeo..",
		"...oeo...",
		"....o....",
	]), {
		"o": Color(0.60, 0.40, 0.44, 0.92),
		"e": Color(0.14, 0.12, 0.18, 0.65),
	})
	_tex_hero_star = _make_pixel_icon(PackedStringArray([
		"....o....",
		"...oHo...",
		"..oHggo..",
		"ooHggggoo",
		"ooHggddoo",
		"..ogddo..",
		"...odo...",
		"....o....",
	]), {
		"o": Color(0.24, 0.14, 0.04, 1.0),
		"H": Color(1.0, 0.96, 0.74, 1.0),
		"g": Color(0.94, 0.74, 0.28, 1.0),
		"d": Color(0.72, 0.48, 0.14, 1.0),
	})


func _build_ui() -> void:
	_init_pixel_icons()
	# Light subtle atmospheric tint so the game world remains clearly visible behind the bust
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.22)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_handle_advance_input()
	)
	add_child(dim)

	# 1) Scaled 32-bit Character Portrait standing ABOVE the left lip of the compact bottom-middle box
	_bust_rect = TextureRect.new()
	_bust_rect.anchor_left = 0.5
	_bust_rect.anchor_right = 0.5
	_bust_rect.anchor_top = 1.0
	_bust_rect.anchor_bottom = 1.0
	_bust_rect.offset_left = -196.0
	_bust_rect.offset_right = -124.0
	_bust_rect.offset_top = -164.0
	_bust_rect.offset_bottom = -92.0
	_bust_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bust_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bust_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bust_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bust_rect)

	# 2) Compact Bottom-Middle Parchment Dialogue Box (384x76 centered on 640x360)
	var frame := PanelContainer.new()
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 1.0
	frame.anchor_bottom = 1.0
	frame.offset_left = -192.0
	frame.offset_right = 192.0
	frame.offset_top = -86.0
	frame.offset_bottom = -10.0
	UiTheme.apply_to_control(frame)
	frame.add_theme_stylebox_override("panel", _make_mistria_box_style())
	frame.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_handle_advance_input()
	)
	add_child(frame)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	frame.add_child(col)

	_body_lbl = Label.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 6)
	_body_lbl.add_theme_color_override("font_color", Color(0.17, 0.11, 0.07, 1.0))
	_body_lbl.add_theme_color_override("font_shadow_color", Color(0.98, 0.94, 0.84, 0.45))
	_body_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_body_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_body_lbl.add_theme_constant_override("line_spacing", 2)
	col.add_child(_body_lbl)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	col.add_child(footer)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 4)
	_status_lbl.add_theme_color_override("font_color", Color(0.42, 0.24, 0.12, 1.0))
	footer.add_child(_status_lbl)

	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 4)
	footer.add_child(_btn_row)

	# 3) Tucked Top-Left Nameplate Pill Tab ([♥] Name) sitting cleanly above the box top lip
	var name_pill := PanelContainer.new()
	name_pill.anchor_left = 0.5
	name_pill.anchor_right = 0.5
	name_pill.anchor_top = 1.0
	name_pill.anchor_bottom = 1.0
	name_pill.offset_left = -184.0
	name_pill.offset_top = -102.0
	name_pill.offset_bottom = -85.0
	UiTheme.apply_to_control(name_pill)
	name_pill.add_theme_stylebox_override("panel", _make_name_pill_style())
	name_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_pill)

	var np_row := HBoxContainer.new()
	np_row.add_theme_constant_override("separation", 4)
	np_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_pill.add_child(np_row)

	_name_icon_rect = TextureRect.new()
	_name_icon_rect.texture = _tex_heart_full
	_name_icon_rect.custom_minimum_size = Vector2(9.0, 8.0)
	_name_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_name_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_name_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_name_icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np_row.add_child(_name_icon_rect)

	_name_lbl = Label.new()
	_name_lbl.text = "Lyraen"
	_name_lbl.add_theme_font_size_override("font_size", 6)
	_name_lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.07, 1.0))
	np_row.add_child(_name_lbl)

	# 4) Top-Right Affinity / Role Pill sitting cleanly above the box top lip (never overlaps text)
	_hearts_pill = PanelContainer.new()
	_hearts_pill.anchor_left = 0.5
	_hearts_pill.anchor_right = 0.5
	_hearts_pill.anchor_top = 1.0
	_hearts_pill.anchor_bottom = 1.0
	_hearts_pill.offset_left = 36.0
	_hearts_pill.offset_right = 184.0
	_hearts_pill.offset_top = -102.0
	_hearts_pill.offset_bottom = -85.0
	UiTheme.apply_to_control(_hearts_pill)
	_hearts_pill.add_theme_stylebox_override("panel", _make_hearts_pill_style())
	_hearts_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hearts_pill)

	var hp_row := HBoxContainer.new()
	hp_row.alignment = BoxContainer.ALIGNMENT_END
	hp_row.add_theme_constant_override("separation", 4)
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hearts_pill.add_child(hp_row)

	_hearts_lbl = Label.new()
	_hearts_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hearts_lbl.add_theme_font_size_override("font_size", 5)
	_hearts_lbl.add_theme_color_override("font_color", Color(0.92, 0.85, 0.70, 1.0))
	hp_row.add_child(_hearts_lbl)

	_hearts_row = HBoxContainer.new()
	_hearts_row.add_theme_constant_override("separation", 2)
	_hearts_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hearts_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(_hearts_row)

	_heart_rects.clear()
	for _i in range(5):
		var hr := TextureRect.new()
		hr.texture = _tex_heart_empty
		hr.custom_minimum_size = Vector2(9.0, 8.0)
		hr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hearts_row.add_child(hr)
		_heart_rects.append(hr)

	# 5) Bottom-Right [E] Keycap Advance Indicator
	_advance_badge = PanelContainer.new()
	_advance_badge.anchor_left = 0.5
	_advance_badge.anchor_right = 0.5
	_advance_badge.anchor_top = 1.0
	_advance_badge.anchor_bottom = 1.0
	_advance_badge.offset_left = 166.0
	_advance_badge.offset_right = 180.0
	_advance_badge.offset_top = -31.0
	_advance_badge.offset_bottom = -18.0
	UiTheme.apply_to_control(_advance_badge)
	_advance_badge.add_theme_stylebox_override("panel", _make_keycap_style())
	_advance_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_advance_badge.visible = false
	add_child(_advance_badge)

	_advance_lbl = Label.new()
	_advance_lbl.text = "E"
	_advance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_advance_lbl.add_theme_font_size_override("font_size", 5)
	_advance_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82, 1.0))
	_advance_badge.add_child(_advance_lbl)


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
	_type_char_f += delta * 56.0
	var next_c: int = mini(total_len, int(_type_char_f))
	if next_c > _type_last_char:
		_body_lbl.visible_characters = next_c
		if next_c % 3 == 1 and _type_full_text.substr(next_c - 1, 1) != " ":
			SfxPlayer.play(self, "talk_blip", 0.08, -9.0)
		_type_last_char = next_c
		if _type_last_char >= total_len:
			_refresh_beat_footer()


func _set_hero_dialogue_lock(locked: bool) -> void:
	var world := get_parent()
	if world != null:
		var hero := world.get_node_or_null("Hero")
		if hero != null and "in_dialogue" in hero:
			hero.in_dialogue = locked
