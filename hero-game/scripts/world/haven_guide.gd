extends CanvasLayer

# Step-by-Step Haven Guide HUD:
# Guides new players through preparing before their first run:
#   1) Buy a starter weapon (Sword & Shield, Bow, or Staff) from Merchant Maren
#   2) Recruit a companion from Guildmaster Vex (NE Guild Hall)
#   3) Enter the North Expedition Gate portal

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

var _panel: PanelContainer = null
var _title_lbl: Label = null
var _step_lbl: Label = null
var _hint_lbl: Label = null
var _current_step: int = 0
var _completed: bool = false


func _ready() -> void:
	name = "HavenGuide"
	layer = 11
	_build_ui()


func get_current_step() -> int:
	return _current_step


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.offset_left = 8.0
	_panel.offset_top = 8.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_panel)
	_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.text = "HAVEN GUIDE"
	_title_lbl.add_theme_font_size_override("font_size", 5)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46, 1.0))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_title_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_title_lbl)

	_step_lbl = Label.new()
	_step_lbl.add_theme_font_size_override("font_size", 5)
	_step_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88, 1.0))
	_step_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_step_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_step_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_step_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_step_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_size_override("font_size", 4)
	_hint_lbl.add_theme_color_override("font_color", Color(0.62, 0.94, 0.72, 0.96))
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_hint_lbl)


func get_current_objective() -> Dictionary:
	var world := get_parent()
	if world == null:
		return {}
	var inv := world.get_node_or_null("InventoryManager")
	var party := world.get_node_or_null("PartyManager")
	var wid: String = inv.get_equipped_weapon_id(true) if (inv != null and inv.has_method("get_equipped_weapon_id")) else "bare_hands"
	var has_weapon: bool = (wid != "" and wid != "bare_hands")
	var has_ally: bool = (party != null and "hired_adventurer_idx" in party and int(party.hired_adventurer_idx) >= 0)
	if _completed:
		if not has_weapon:
			return {"title": "PREPARE FOR RUN", "step": "CLAIM A FREE WEAPON FROM MAREN", "hint": "Free Sword & Shield, Bow, or Staff at the East Stall"}
		return {}
	if not has_weapon:
		return {"title": "HAVEN GUIDE · STEP 1/3", "step": "CLAIM A FREE STARTER WEAPON", "hint": "Visit Merchant Maren (East Stall) for Sword, Bow, or Staff"}
	if not has_ally:
		return {"title": "HAVEN GUIDE · STEP 2/3", "step": "RECRUIT A COMPANION", "hint": "Talk to Guildmaster Vex (NE Guild Hall)"}
	return {"title": "HAVEN GUIDE · STEP 3/3", "step": "ENTER THE DUNGEON PORTAL", "hint": "Walk to the North Gate & press [E]"}


func _process(_delta: float) -> void:
	var world := get_parent()
	if world == null or _panel == null:
		return
	# Missions & Haven Guide live in the Tome's Quests [J] tab instead of the top-left HUD
	_panel.visible = false
	var drm := world.get_node_or_null("DungeonRunManager")
	var in_run: bool = drm != null and "is_in_run" in drm and bool(drm.is_in_run)
	if in_run:
		if not _completed:
			_completed = true
			_current_step = 3
			_mark_guide_completed()
		return

	if not _completed and _is_guide_saved_complete():
		_completed = true
		_current_step = 3

	var inv := world.get_node_or_null("InventoryManager")
	var party := world.get_node_or_null("PartyManager")
	var wid: String = inv.get_equipped_weapon_id(true) if (inv != null and inv.has_method("get_equipped_weapon_id")) else "bare_hands"
	var has_weapon: bool = (wid != "" and wid != "bare_hands")
	var has_ally: bool = (party != null and "hired_adventurer_idx" in party and int(party.hired_adventurer_idx) >= 0)

	if not _completed:
		if not has_weapon:
			_current_step = 0
		elif not has_ally:
			_current_step = 1
		else:
			_current_step = 2


func _is_guide_saved_complete() -> bool:
	if SaveManager.current_data.is_empty():
		return false
	var flags_v: Variant = SaveManager.current_data.get("story_flags", {})
	if typeof(flags_v) == TYPE_DICTIONARY:
		return bool((flags_v as Dictionary).get("guide_completed", false))
	return false


func _mark_guide_completed() -> void:
	if SaveManager.current_data.is_empty():
		return
	var flags_v: Variant = SaveManager.current_data.get("story_flags", {})
	if typeof(flags_v) == TYPE_DICTIONARY:
		(flags_v as Dictionary)["guide_completed"] = true
