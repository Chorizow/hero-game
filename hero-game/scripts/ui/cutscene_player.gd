extends CanvasLayer

# Skippable (ESC) Animated Dark-Fantasy Cutscene Player:
# 1) "opening_arrival" — Animated 4-scene Voyage -> Shipwreck -> Cottage Awakening with Lyraen -> The Calling
# 2) "mid_act_miasma"  — Entering the Miasma Gauntlet before Bram's Sanctum
# 3) "bram_entrance"   — Bram, the Mossbound Giant awakens
# 4) "act1_victory"    — Act 1 Victory Finale & Return to Haven

signal cutscene_finished(cutscene_id: String)

const PortraitData = preload("res://scripts/data/portrait_data.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var _active_id: String = ""
var _slides: Array[Dictionary] = []
var _slide_idx: int = 0

var _stage_canvas: Control = null
var _portrait_frame: PanelContainer = null
var _portrait: TextureRect = null
var _speaker_lbl: Label = null
var _text_lbl: Label = null
var _title_lbl: Label = null
var _page_lbl: Label = null

var _full_text: String = ""
var _type_char_f: float = 0.0
var _scene_t: float = 0.0
var _active_scene_key: String = ""


func _ready() -> void:
	name = "CutscenePlayer"
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_scene_t += delta
	if _stage_canvas != null and _stage_canvas.visible:
		_stage_canvas.queue_redraw()
	if _full_text != "" and _text_lbl != null:
		var target_len: int = _full_text.length()
		if _text_lbl.visible_characters >= 0 and _text_lbl.visible_characters < target_len:
			_type_char_f += delta * 46.0
			_text_lbl.visible_characters = mini(target_len, int(_type_char_f))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_finish_cutscene()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("dash"):
		_on_advance_input()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_on_advance_input()
			get_viewport().set_input_as_handled()


func _on_advance_input() -> void:
	if _text_lbl != null and _text_lbl.visible_characters >= 0 and _text_lbl.visible_characters < _full_text.length():
		_text_lbl.visible_characters = _full_text.length()
		_type_char_f = float(_full_text.length())
		return
	_advance_slide()


func play_cutscene(cutscene_id: String, force_replay: bool = false) -> void:
	if not force_replay and _is_flag_seen(cutscene_id):
		return
	_active_id = cutscene_id
	_slides = _get_slides_for(cutscene_id)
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
	_speaker_lbl.text = String(s.get("speaker", "THE OLD CHRONICLE"))
	_full_text = String(s.get("text", ""))
	_text_lbl.text = _full_text
	_type_char_f = 0.0
	_text_lbl.visible_characters = 0
	_page_lbl.text = "%d / %d" % [_slide_idx + 1, _slides.size()]
	_scene_t = 0.0

	_active_scene_key = String(s.get("scene", ""))
	if _active_scene_key != "":
		_stage_canvas.visible = true
		_stage_canvas.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_stage_canvas, "modulate:a", 1.0, 0.35)
		_stage_canvas.queue_redraw()
	else:
		_stage_canvas.visible = false

	var cid: String = String(s.get("char_id", ""))
	if cid != "":
		_portrait_frame.visible = true
		var expr: String = String(s.get("expr", "neutral"))
		_portrait.texture = PortraitData.get_portrait(cid, expr)
	else:
		_portrait_frame.visible = false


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


func _get_slides_for(cid: String) -> Array[Dictionary]:
	match cid:
		"opening_arrival":
			return [
				{
					"banner": "I  ·  THE BLACK STRAIT",
					"speaker": "THE OLD CHRONICLE",
					"scene": "voyage",
					"text": "Like countless seekers before you, your vessel braved the black strait toward The Continent—drawn by whispers of a Nameless Sovereign and a Miasma that drinks memory itself.",
				},
				{
					"banner": "II  ·  WASHED ASHORE",
					"speaker": "THE OLD CHRONICLE",
					"scene": "shipwreck",
					"text": "A violet squall tore the hull apart before dawn. Yet the sea did not keep you—and before the tide could drag you under, a lone golden lantern found the shore.",
				},
				{
					"banner": "III  ·  HAVEN'S HEARTH",
					"speaker": "WAYKEEPER LYRAEN",
					"char_id": "lyraen",
					"expr": "warm",
					"scene": "awakening",
					"text": "Easy now, traveler. You washed up beneath the cliffs half-drowned in Miasma. I carried you to this room—as I have for every hero who comes seeking to break this land's curse.",
				},
				{
					"banner": "IV  ·  THE UNDYING SOIL",
					"speaker": "WAYKEEPER LYRAEN",
					"char_id": "lyraen",
					"expr": "serious",
					"scene": "calling",
					"text": "None on this Continent may truly die until the Sovereign falls. Claim a blade from Maren, heed what the ruins whisper, and return to me whenever you seek strength.",
				},
			]
		"mid_act_miasma":
			return [
				{
					"banner": "THE VERDANT WILDS  ·  DEEPENING MIASMA",
					"speaker": "WAYKEEPER LYRAEN",
					"char_id": "lyraen",
					"expr": "serious",
					"text": "The air grows heavy. Beyond this chamber lies the Mossbound Sanctum, where Bram—once guardian of the roots—now drowns in violet blight.",
				},
			]
		"bram_entrance":
			return [
				{
					"banner": "ACT I WARDEN  ·  THE MOSSBOUND SANCTUM",
					"speaker": "BRAM, THE MOSSBOUND GIANT",
					"char_id": "bram",
					"expr": "serious",
					"text": "THE ROOTS BURN... NO MORTAL STEPS PAST THE SANCTUM!",
				},
			]
		"act1_victory":
			return [
				{
					"banner": "ACT I  ·  THE WILDS BREATHE AGAIN",
					"speaker": "BRAM, THE MOSSBOUND GIANT",
					"char_id": "bram",
					"expr": "warm",
					"text": "...The purple fog recedes. Beware the Scorched Barrens beyond my roots... the Nameless Sovereign still dreams beneath the ash.",
				},
				{
					"banner": "ACT I  ·  ECHOES OF HAVEN",
					"speaker": "WAYKEEPER LYRAEN",
					"char_id": "lyraen",
					"expr": "warm",
					"text": "The forest exhales at last. Return to Haven's Waystone—what you uncovered in the Sanctum is only the first seal.",
				},
			]
	return []


func _build_ui() -> void:
	# Live animated scene canvas (covers screen behind top/bottom letterbox bars)
	_stage_canvas = Control.new()
	_stage_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage_canvas.visible = false
	_stage_canvas.draw.connect(_draw_animated_scene)
	add_child(_stage_canvas)

	# Cinematic Top Letterbox Bar (bright gilded title)
	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 32.0
	top_bar.color = Color(0.03, 0.02, 0.05, 0.96)
	top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(top_bar)

	var top_rule := ColorRect.new()
	top_rule.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	top_rule.offset_top = -1.0
	top_rule.color = Color(0.82, 0.68, 0.36, 0.62)
	top_bar.add_child(top_rule)

	_title_lbl = Label.new()
	_title_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_title_lbl.add_theme_font_size_override("font_size", 7)
	_title_lbl.add_theme_color_override("font_color", Color(0.99, 0.87, 0.50, 1.0))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_title_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 1)
	top_bar.add_child(_title_lbl)

	# Compact Bottom Letterbox Bar (crisp high-contrast ivory text, zero dead space)
	var bot_bar := ColorRect.new()
	bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -76.0
	bot_bar.color = Color(0.04, 0.03, 0.06, 0.97)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bot_bar)

	var bot_rule := ColorRect.new()
	bot_rule.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bot_rule.offset_bottom = 1.0
	bot_rule.color = Color(0.82, 0.68, 0.36, 0.68)
	bot_bar.add_child(bot_rule)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 30.0
	row.offset_right = -30.0
	row.offset_top = 6.0
	row.offset_bottom = -6.0
	row.add_theme_constant_override("separation", 10)
	bot_bar.add_child(row)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(58, 58)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_frame.add_theme_stylebox_override("panel", UiTheme.get_slot_box_style())
	row.add_child(_portrait_frame)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(52, 52)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_frame.add_child(_portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)

	var hdr_row := HBoxContainer.new()
	col.add_child(hdr_row)

	_speaker_lbl = Label.new()
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speaker_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_speaker_lbl.add_theme_font_size_override("font_size", 6)
	_speaker_lbl.add_theme_color_override("font_color", Color(0.66, 0.95, 0.88, 1.0))
	_speaker_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_speaker_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_speaker_lbl.add_theme_constant_override("shadow_offset_y", 1)
	hdr_row.add_child(_speaker_lbl)

	_page_lbl = Label.new()
	_page_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_page_lbl.add_theme_font_size_override("font_size", 5)
	_page_lbl.add_theme_color_override("font_color", Color(0.88, 0.76, 0.52, 0.94))
	hdr_row.add_child(_page_lbl)

	_text_lbl = Label.new()
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	_text_lbl.add_theme_font_size_override("font_size", 6)
	_text_lbl.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86, 1.0))
	_text_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.96))
	_text_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_text_lbl.add_theme_constant_override("shadow_offset_y", 1)
	col.add_child(_text_lbl)

	var hint := Label.new()
	hint.text = "[CLICK / SPACE] CONTINUE   ·   [ESC] SKIP"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_override("font", UiTheme.get_pixel_font())
	hint.add_theme_font_size_override("font_size", 5)
	hint.add_theme_color_override("font_color", Color(0.78, 0.82, 0.90, 0.92))
	col.add_child(hint)


func _draw_animated_scene() -> void:
	if _stage_canvas == null:
		return
	var c := _stage_canvas
	var w: float = 640.0
	var top_y: float = 32.0
	var bot_y: float = 262.0
	var t: float = _scene_t

	match _active_scene_key:
		"voyage":
			# Stormy night sky with occasional violet lightning flash
			var flash: float = 0.0
			var fcycle: float = fmod(t, 4.2)
			if fcycle > 3.85 and fcycle < 4.02:
				flash = 0.35
			c.draw_rect(Rect2(0.0, top_y, w, bot_y - top_y), Color(0.05 + flash * 0.4, 0.04 + flash * 0.25, 0.11 + flash * 0.5, 1.0))
			# Eclipsed moon halo
			PixelDraw.draw_pixel_disc(c, Vector2(475.0, 86.0), 34.0, Color(0.76, 0.34, 0.48, 0.16), 2.0)
			PixelDraw.draw_pixel_disc(c, Vector2(475.0, 86.0), 20.0, Color(0.96, 0.62, 0.40, 0.48), 2.0)
			PixelDraw.draw_pixel_disc(c, Vector2(475.0, 86.0), 16.0, Color(0.05, 0.03, 0.09, 1.0), 2.0)
			# Distant jagged Continent silhouette
			var ridge_pts := PackedVector2Array([
				Vector2(340.0, 178.0), Vector2(395.0, 140.0), Vector2(438.0, 152.0),
				Vector2(478.0, 114.0), Vector2(520.0, 148.0), Vector2(572.0, 128.0),
				Vector2(640.0, 166.0), Vector2(640.0, 195.0), Vector2(340.0, 195.0),
			])
			c.draw_colored_polygon(ridge_pts, Color(0.07, 0.05, 0.11, 0.96))
			# Animated rocking wooden ship crossing left-to-right
			var ship_x: float = 175.0 + minf(t * 9.0, 80.0)
			var ship_y: float = 178.0 + sin(t * 2.8) * 6.0
			var bob_tilt: float = sin(t * 2.4) * 4.0
			var hull := PackedVector2Array([
				Vector2(ship_x - 36.0, ship_y - 6.0 + bob_tilt),
				Vector2(ship_x + 40.0, ship_y - 8.0 - bob_tilt),
				Vector2(ship_x + 26.0, ship_y + 12.0 - bob_tilt),
				Vector2(ship_x - 24.0, ship_y + 12.0 + bob_tilt),
			])
			c.draw_colored_polygon(hull, Color(0.18, 0.11, 0.08, 1.0))
			# Mast & billowing torn sail
			c.draw_rect(Rect2(ship_x - 2.0, ship_y - 54.0, 4.0, 48.0), Color(0.24, 0.16, 0.10, 1.0))
			var sail := PackedVector2Array([
				Vector2(ship_x + 2.0, ship_y - 50.0),
				Vector2(ship_x + 30.0 + sin(t * 5.0) * 3.0, ship_y - 32.0),
				Vector2(ship_x + 2.0, ship_y - 12.0),
			])
			c.draw_colored_polygon(sail, Color(0.82, 0.78, 0.72, 0.88))
			# Warm ship bow lantern
			PixelDraw.draw_pixel_disc(c, Vector2(ship_x + 34.0, ship_y - 10.0 - bob_tilt), 10.0, Color(1.0, 0.78, 0.32, 0.25), 2.0)
			c.draw_rect(Rect2(ship_x + 32.0, ship_y - 12.0 - bob_tilt, 4.0, 4.0), Color(1.0, 0.92, 0.56, 1.0))
			# Rolling dark ocean wave layers
			for layer_i in range(3):
				var wy: float = 186.0 + float(layer_i) * 20.0
				var wcol: Color = Color(0.05 + float(layer_i) * 0.02, 0.08 + float(layer_i) * 0.02, 0.16 + float(layer_i) * 0.03, 1.0)
				for seg in range(18):
					var sx: float = float(seg) * 40.0 - fmod(t * (26.0 + float(layer_i) * 14.0), 40.0)
					var sy: float = wy + sin(t * 3.0 + float(seg) * 0.9 + float(layer_i)) * 4.5
					c.draw_rect(Rect2(sx, sy, 42.0, bot_y - sy + 8.0), wcol)
					c.draw_rect(Rect2(sx + 6.0, sy, 18.0, 2.0), Color(0.55, 0.68, 0.86, 0.28))
			# Slanted pouring storm rain
			for r_i in range(44):
				var rx: float = fmod(float(r_i * 53) - t * 180.0 + 640.0 * 10.0, 640.0)
				var ry: float = top_y + fmod(float(r_i * 29) + t * 240.0, bot_y - top_y)
				c.draw_line(Vector2(rx, ry), Vector2(rx - 5.0, ry + 12.0), Color(0.68, 0.78, 0.96, 0.32), 1.0)

		"shipwreck":
			# Misty dawn twilight over dark pebbled beach
			c.draw_rect(Rect2(0.0, top_y, w, bot_y - top_y), Color(0.07, 0.06, 0.13, 1.0))
			c.draw_rect(Rect2(0.0, 148.0, w, 46.0), Color(0.08, 0.11, 0.18, 1.0))
			# Shoreline & wet dark sand
			c.draw_rect(Rect2(0.0, 184.0, w, bot_y - 184.0), Color(0.14, 0.12, 0.11, 1.0))
			# Animated lapping sea foam tide
			var tide_y: float = 184.0 + sin(t * 1.8) * 6.0
			c.draw_rect(Rect2(0.0, 174.0, w, tide_y - 170.0), Color(0.10, 0.14, 0.22, 0.92))
			c.draw_rect(Rect2(0.0, tide_y, w, 3.0), Color(0.76, 0.86, 0.94, 0.52))
			# Broken ship mast & driftwood debris
			c.draw_line(Vector2(92.0, 206.0), Vector2(146.0, 176.0), Color(0.24, 0.16, 0.11, 1.0), 5.0)
			c.draw_rect(Rect2(106.0, 208.0, 24.0, 5.0), Color(0.22, 0.15, 0.10, 1.0))
			# Hero silhouette washed up on the sand
			c.draw_rect(Rect2(236.0, 212.0, 26.0, 10.0), Color(0.24, 0.36, 0.56, 1.0))
			c.draw_rect(Rect2(226.0, 211.0, 10.0, 10.0), Color(0.86, 0.70, 0.56, 1.0))
			c.draw_rect(Rect2(224.0, 210.0, 10.0, 5.0), Color(0.32, 0.20, 0.14, 1.0))
			# Waykeeper Lyraen walking slowly from the right carrying a warm golden lantern!
			var ly_x: float = maxf(310.0, 470.0 - t * 34.0)
			var ly_bob: float = absf(sin(t * 5.0)) * 2.0 if ly_x > 310.5 else 0.0
			# Lantern glow halo
			var lan_p := Vector2(ly_x - 14.0, 198.0 - ly_bob)
			PixelDraw.draw_pixel_disc(c, lan_p, 42.0 + sin(t * 6.0) * 3.0, Color(1.0, 0.78, 0.34, 0.16), 2.0)
			PixelDraw.draw_pixel_disc(c, lan_p, 18.0, Color(1.0, 0.86, 0.44, 0.34), 2.0)
			c.draw_rect(Rect2(lan_p.x - 2.0, lan_p.y - 3.0, 5.0, 6.0), Color(1.0, 0.96, 0.74, 1.0))
			# Hooded robe silhouette
			c.draw_rect(Rect2(ly_x - 7.0, 194.0 - ly_bob, 14.0, 26.0), Color(0.26, 0.20, 0.42, 1.0))
			c.draw_rect(Rect2(ly_x - 6.0, 182.0 - ly_bob, 12.0, 13.0), Color(0.32, 0.24, 0.50, 1.0))
			c.draw_rect(Rect2(ly_x - 4.0, 186.0 - ly_bob, 6.0, 7.0), Color(0.92, 0.80, 0.70, 1.0))
			# Drifting violet miasma wisps
			for m_i in range(10):
				var mx: float = fmod(float(m_i * 78) + t * 14.0, 660.0) - 20.0
				var my: float = 136.0 + sin(t + float(m_i)) * 12.0
				PixelDraw.draw_pixel_disc(c, Vector2(mx, my), 18.0, Color(0.46, 0.24, 0.62, 0.12), 2.0)

		"awakening":
			# Cozy candlelit Haven cottage interior where the Hero wakes up!
			c.draw_rect(Rect2(0.0, top_y, w, bot_y - top_y), Color(0.11, 0.08, 0.07, 1.0))
			# Stone cottage back wall + timber beams
			c.draw_rect(Rect2(60.0, 44.0, 520.0, 128.0), Color(0.18, 0.14, 0.13, 1.0))
			c.draw_rect(Rect2(60.0, 44.0, 520.0, 8.0), Color(0.28, 0.18, 0.11, 1.0))
			c.draw_rect(Rect2(60.0, 166.0, 520.0, 6.0), Color(0.24, 0.15, 0.10, 1.0))
			# Wooden floorboards
			c.draw_rect(Rect2(60.0, 172.0, 520.0, 90.0), Color(0.22, 0.15, 0.10, 1.0))
			for fy in [190.0, 210.0, 232.0]:
				c.draw_line(Vector2(60.0, fy), Vector2(580.0, fy), Color(0.14, 0.09, 0.06, 0.8), 1.0)
			# Cottage window showing misty moonlit night outside
			c.draw_rect(Rect2(124.0, 74.0, 76.0, 56.0), Color(0.07, 0.09, 0.18, 1.0))
			PixelDraw.draw_pixel_disc(c, Vector2(174.0, 92.0), 9.0, Color(0.92, 0.88, 0.76, 0.85), 2.0)
			c.draw_rect(Rect2(124.0, 74.0, 76.0, 56.0), Color(0.32, 0.21, 0.13, 1.0), false, 4.0)
			c.draw_line(Vector2(162.0, 74.0), Vector2(162.0, 130.0), Color(0.32, 0.21, 0.13, 1.0), 3.0)
			c.draw_line(Vector2(124.0, 102.0), Vector2(200.0, 102.0), Color(0.32, 0.21, 0.13, 1.0), 3.0)
			# Flickering stone hearth on the right
			c.draw_rect(Rect2(458.0, 100.0, 72.0, 72.0), Color(0.24, 0.22, 0.25, 1.0))
			c.draw_rect(Rect2(474.0, 126.0, 40.0, 46.0), Color(0.06, 0.04, 0.05, 1.0))
			var flk: float = sin(t * 11.0) * 3.0
			PixelDraw.draw_pixel_disc(c, Vector2(494.0, 152.0), 48.0 + flk, Color(1.0, 0.62, 0.22, 0.14), 2.0)
			PixelDraw.draw_pixel_disc(c, Vector2(494.0, 156.0), 14.0 + flk * 0.5, Color(1.0, 0.56, 0.16, 0.88), 2.0)
			PixelDraw.draw_pixel_disc(c, Vector2(494.0, 159.0), 8.0, Color(1.0, 0.88, 0.42, 0.96), 2.0)
			# Wooden cot/bed with Hero sitting up as they wake!
			c.draw_rect(Rect2(204.0, 174.0, 104.0, 32.0), Color(0.34, 0.21, 0.13, 1.0))
			c.draw_rect(Rect2(210.0, 166.0, 92.0, 20.0), Color(0.76, 0.72, 0.64, 1.0))
			c.draw_rect(Rect2(240.0, 168.0, 62.0, 18.0), Color(0.26, 0.36, 0.58, 1.0))
			# Hero sitting up smoothly over first 1.2s
			var sit_up: float = clampf(t / 1.1, 0.0, 1.0)
			var hx: float = 232.0
			var hy: float = lerpf(164.0, 146.0, sit_up)
			c.draw_rect(Rect2(hx - 7.0, hy + 8.0, 14.0, 16.0), Color(0.88, 0.88, 0.84, 1.0))
			c.draw_rect(Rect2(hx - 6.0, hy - 4.0, 12.0, 12.0), Color(0.95, 0.78, 0.64, 1.0))
			c.draw_rect(Rect2(hx - 7.0, hy - 6.0, 14.0, 5.0), Color(0.36, 0.22, 0.14, 1.0))
			# Waykeeper Lyraen beside the bed tending a warm lantern
			var ly_y: float = 154.0 + sin(t * 2.2) * 1.2
			PixelDraw.draw_pixel_disc(c, Vector2(354.0, ly_y + 10.0), 34.0 + flk, Color(1.0, 0.82, 0.40, 0.15), 2.0)
			c.draw_rect(Rect2(344.0, ly_y + 10.0, 20.0, 34.0), Color(0.32, 0.24, 0.54, 1.0))
			c.draw_rect(Rect2(346.0, ly_y + 10.0, 16.0, 6.0), Color(0.92, 0.78, 0.36, 1.0))
			c.draw_rect(Rect2(347.0, ly_y - 4.0, 14.0, 14.0), Color(0.94, 0.82, 0.72, 1.0))
			c.draw_rect(Rect2(346.0, ly_y - 7.0, 16.0, 6.0), Color(0.84, 0.88, 0.96, 1.0))

		_:
			# "calling": Haven Waystone lantern & glowing North Expedition Gate under starry night
			c.draw_rect(Rect2(0.0, top_y, w, bot_y - top_y), Color(0.05, 0.06, 0.11, 1.0))
			# Forest treeline & North Gate arch
			c.draw_rect(Rect2(0.0, 180.0, w, bot_y - 180.0), Color(0.09, 0.13, 0.09, 1.0))
			c.draw_rect(Rect2(258.0, 180.0, 124.0, bot_y - 180.0), Color(0.24, 0.18, 0.12, 1.0))
			# Stone Expedition Gate archway
			c.draw_rect(Rect2(266.0, 86.0, 108.0, 96.0), Color(0.22, 0.23, 0.28, 1.0))
			c.draw_rect(Rect2(284.0, 104.0, 72.0, 78.0), Color(0.10, 0.18, 0.20, 1.0))
			var pulse_g: float = 0.65 + 0.35 * sin(t * 2.6)
			PixelDraw.draw_pixel_disc(c, Vector2(320.0, 142.0), 42.0 * pulse_g, Color(0.32, 0.92, 0.74, 0.22), 2.0)
			c.draw_rect(Rect2(292.0, 112.0, 56.0, 68.0), Color(0.30, 0.88, 0.72, 0.34 * pulse_g))
			# Drifting golden fireflies
			for f_i in range(22):
				var fx: float = 80.0 + float((f_i * 47) % 480) + sin(t * 1.4 + float(f_i)) * 12.0
				var fy: float = 64.0 + float((f_i * 31) % 160) + cos(t * 1.7 + float(f_i)) * 8.0
				PixelDraw.draw_pixel_disc(c, Vector2(fx, fy), 2.0, Color(1.0, 0.92, 0.56, 0.85), 2.0)
