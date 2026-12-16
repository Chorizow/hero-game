extends CanvasLayer

# Skippable (ESC) In-Engine Letterbox Cutscene Player for Act 1:
# 1) "opening_arrival" — Arrival at Haven Hamlet, The Continent & The Nameless Sovereign
# 2) "mid_act_miasma"  — Entering the Miasma Gauntlet before Bram's Sanctum
# 3) "bram_entrance"   — Bram, the Mossbound Giant awakens
# 4) "act1_victory"    — Act 1 Victory Finale & Return to Haven

signal cutscene_finished(cutscene_id: String)

const PortraitData = preload("res://scripts/data/portrait_data.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _active_id: String = ""
var _slides: Array[Dictionary] = []
var _slide_idx: int = 0
var _portrait: TextureRect = null
var _speaker_lbl: Label = null
var _text_lbl: Label = null
var _title_lbl: Label = null


func _ready() -> void:
	name = "CutscenePlayer"
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_finish_cutscene()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("dash"):
		_advance_slide()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_advance_slide()
			get_viewport().set_input_as_handled()


func play_cutscene(cutscene_id: String, force_replay: bool = false) -> void:
	if not force_replay and _is_flag_seen(cutscene_id):
		return
	var pname: String = String(SaveManager.current_data.get("partner_name", "Aegis"))
	_active_id = cutscene_id
	_slides = _get_slides_for(cutscene_id, pname)
	if _slides.is_empty():
		return
	_slide_idx = 0
	visible = true
	get_tree().paused = true
	_show_current_slide()
	SfxPlayer.play(self, "quest", 0.02)


func _is_flag_seen(cid: String) -> bool:
	var sf_v: Variant = SaveManager.current_data.get("story_flags", {})
	if typeof(sf_v) != TYPE_DICTIONARY:
		return false
	return bool((sf_v as Dictionary).get("cs_" + cid, false))


func _mark_flag_seen(cid: String) -> void:
	if SaveManager.current_data.is_empty():
		SaveManager.current_data = SaveManager.create_default_data(SaveManager.active_slot)
	var sf_v: Variant = SaveManager.current_data.get("story_flags", {})
	if typeof(sf_v) != TYPE_DICTIONARY:
		SaveManager.current_data["story_flags"] = {}
	(SaveManager.current_data["story_flags"] as Dictionary)["cs_" + cid] = true
	if cid == "opening_arrival":
		(SaveManager.current_data["story_flags"] as Dictionary)["intro_seen"] = true
	elif cid == "act1_victory":
		(SaveManager.current_data["story_flags"] as Dictionary)["bram_defeated"] = true


func _show_current_slide() -> void:
	var s: Dictionary = _slides[_slide_idx]
	_title_lbl.text = String(s.get("banner", "THE CONTINENT"))
	_speaker_lbl.text = String(s.get("speaker", "NARRATOR"))
	_text_lbl.text = String(s.get("text", ""))
	var cid: String = String(s.get("char_id", "lyraen"))
	var expr: String = String(s.get("expr", "neutral"))
	_portrait.texture = PortraitData.get_portrait(cid, expr)


func _advance_slide() -> void:
	_slide_idx += 1
	SfxPlayer.play(self, "click", 0.03)
	if _slide_idx >= _slides.size():
		_finish_cutscene()
	else:
		_show_current_slide()


func _finish_cutscene() -> void:
	var cid: String = _active_id
	_mark_flag_seen(cid)
	visible = false
	get_tree().paused = false
	cutscene_finished.emit(cid)


func _get_slides_for(cid: String, pname: String) -> Array[Dictionary]:
	match cid:
		"opening_arrival":
			return [
				{
					"banner": "ACT I — ARRIVAL ON THE CONTINENT",
					"speaker": "WAYKEEPER LYRAEN",
					"char_id": "lyraen",
					"expr": "serious",
					"text": "Adventurers sail from every distant realm to The Continent—some for gold, some for glory, and a brave few to push back the encroaching Miasma.",
				},
				{
					"banner": "ACT I — THE NAMELESS SOVEREIGN",
					"speaker": "WAYKEEPER LYRAEN",
					"char_id": "lyraen",
					"expr": "neutral",
					"text": "Its corruption twists even the gentlest mystical races into raging beasts. The sovereign behind it has no chronicle left—their true name is lost to time.",
				},
				{
					"banner": "ACT I — HAVEN HAMLET",
					"speaker": pname.to_upper() + " (PARTNER)",
					"char_id": "partner",
					"expr": "warm",
					"text": "We made it! Haven Hamlet's Waystone is right ahead—and the North Expedition Gate leads straight into the Verdant Wilds. Ready to write our story?",
				},
			]
		"mid_act_miasma":
			return [
				{
					"banner": "THE VERDANT WILDS — DEEPENING MIASMA",
					"speaker": "WAYKEEPER LYRAEN",
					"char_id": "lyraen",
					"expr": "serious",
					"text": "Hold steady. Ahead lies the Miasma Gauntlet—and beyond it, the Mossbound Sanctum. Bram's ancient forest magic is drowning in blight.",
				},
				{
					"banner": "THE VERDANT WILDS — DEEPENING MIASMA",
					"speaker": pname.to_upper() + " (PARTNER)",
					"char_id": "partner",
					"expr": "warm",
					"text": "Stay close and watch for the crimson cross-slams. One more room and we reach Bram—we've got this!",
				},
			]
		"bram_entrance":
			return [
				{
					"banner": "ACT I BOSS — THE MOSSBOUND SANCTUM",
					"speaker": "BRAM, THE MOSSBOUND GIANT",
					"char_id": "bram",
					"expr": "serious",
					"text": "RRROOOAAAARRR!! THE ROOTS BURN... NO MORTAL STEPS PAST THE SANCTUM!",
				},
				{
					"banner": "ACT I BOSS — THE MOSSBOUND SANCTUM",
					"speaker": pname.to_upper() + " (PARTNER)",
					"char_id": "partner",
					"expr": "surprised",
					"text": "Watch his leaping Root-Stomp and timber sweeps! Break his Guard and free him from the Miasma!",
				},
			]
		"act1_victory":
			return [
				{
					"banner": "ACT I COMPLETE — THE WILDS BREATHE AGAIN",
					"speaker": "BRAM, THE MOSSBOUND GIANT",
					"char_id": "bram",
					"expr": "warm",
					"text": "...The purple fog... fades. Thank you, little shields of Haven. Beware the Scorched Barrens... the Nameless Sovereign still wakes.",
				},
				{
					"banner": "ACT I COMPLETE — HEROES OF HAVEN",
					"speaker": pname.to_upper() + " (PARTNER)",
					"char_id": "partner",
					"expr": "happy",
					"text": "We did it! Bram is free and the Verdant Wilds are clear! Let's head back to Haven Hamlet—Borrak, Maren, and Lyraen won't believe this!",
				},
			]
	return []


func _build_ui() -> void:
	# Cinematic Top & Bottom Letterbox Bars
	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 44.0
	top_bar.color = Color(0.02, 0.02, 0.04, 0.96)
	top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(top_bar)

	_title_lbl = Label.new()
	_title_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_title_lbl.add_theme_font_size_override("font_size", 7)
	_title_lbl.add_theme_color_override("font_color", Color(0.32, 0.16, 0.08, 1.0))
	top_bar.add_child(_title_lbl)

	var bot_bar := ColorRect.new()
	bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -126.0
	bot_bar.color = Color(0.02, 0.02, 0.04, 0.96)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bot_bar)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 48.0
	row.offset_right = -48.0
	row.offset_top = 12.0
	row.offset_bottom = -12.0
	row.add_theme_constant_override("separation", 12)
	bot_bar.add_child(row)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(96, 96)
	p_frame.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
	row.add_child(p_frame)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(90, 90)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p_frame.add_child(_portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_speaker_lbl.add_theme_font_size_override("font_size", 6)
	_speaker_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.86, 1.0))
	col.add_child(_speaker_lbl)

	_text_lbl = Label.new()
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_text_lbl.add_theme_font_size_override("font_size", 6)
	_text_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.07, 1.0))
	col.add_child(_text_lbl)

	var hint := Label.new()
	hint.text = "[CLICK / SPACE] NEXT   |   [ESC] SKIP CUTSCENE"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_override("font", UiTheme.get_pixel_font())
	hint.add_theme_font_size_override("font_size", 5)
	hint.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84, 0.88))
	col.add_child(hint)
