extends CanvasLayer

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var _active_campfire: Node2D = null

@onready var _panel: PanelContainer = $CenterPanel
@onready var _rest_btn: Button = $CenterPanel/VBox/RestButton
@onready var _pawn_btn: Button = $CenterPanel/VBox/PawnVocationButton
@onready var _npc1_btn: Button = $CenterPanel/VBox/NpcSlot1Button
@onready var _npc2_btn: Button = $CenterPanel/VBox/NpcSlot2Button
@onready var _close_btn: Button = $CenterPanel/VBox/CloseButton
@onready var _status_label: Label = $CenterPanel/VBox/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiTheme.apply_to_control(_panel)
	_panel.add_theme_stylebox_override("panel", UiTheme.get_tome_cover_style())
	var vbox: Node = _panel.get_node_or_null("VBox")
	if vbox != null:
		vbox.add_theme_constant_override("separation", 6)
		var page := PanelContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.add_theme_stylebox_override("panel", UiTheme.get_tome_page_style())
		_panel.remove_child(vbox)
		_panel.add_child(page)
		page.add_child(vbox)
	UiTheme.apply_button_icon(_rest_btn, "res://assets/textures/icons/icon_flask.png")
	_rest_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rest_btn.text = "REST & SAVE"
	_close_btn.text = "LEAVE [ESC]"
	_status_label.add_theme_color_override("font_color", Color(0.24, 0.14, 0.07, 1.0))
	# Duo party hiring lives at the Haven Guild Hall — hide legacy 4-party buttons
	_pawn_btn.visible = false
	_npc1_btn.visible = false
	_npc2_btn.visible = false
	# Lock a consistent fixed panel size with generous tome margins
	_status_label.custom_minimum_size = Vector2(236.0, 12.0)
	_panel.custom_minimum_size = Vector2(288.0, 136.0)
	_panel.offset_left = -144.0
	_panel.offset_right = 144.0
	_panel.offset_top = -68.0
	_panel.offset_bottom = 68.0
	visible = false
	_rest_btn.pressed.connect(_on_rest_pressed)
	_close_btn.pressed.connect(close_menu)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if not is_esc and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE):
			is_esc = true
	if is_esc or event.is_action_pressed("interact"):
		close_menu()
		get_viewport().set_input_as_handled()


func open_menu(campfire: Node2D = null) -> void:
	_active_campfire = campfire
	SfxPlayer.play(self, "click", 0.02)
	visible = true
	get_tree().paused = true
	var bname := "WAYSTONE"
	if campfire != null and "bonfire_name" in campfire:
		bname = String(campfire.bonfire_name).to_upper()
	var pm := _get_party_manager()
	var ally_str: String = pm.get_hired_label() if (pm != null and pm.has_method("get_hired_label")) else "SOLO"
	_status_label.text = "%s  ·  PARTY: %s" % [bname, ally_str]
	_rest_btn.grab_focus()


func close_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	visible = false
	get_tree().paused = false


func _get_party_manager() -> Node:
	var arena := get_parent()
	if arena == null:
		return null
	return arena.get_node_or_null("PartyManager")


func _on_rest_pressed() -> void:
	SfxPlayer.play(self, "flask", 0.03)
	var pm := _get_party_manager()
	if pm != null and pm.has_method("rest_party"):
		pm.rest_party()

	var world := get_parent()
	if world != null:
		var inv: Node = world.get_node_or_null("InventoryManager")
		if inv != null and _active_campfire != null and "respawn_position" in inv:
			inv.respawn_position = _active_campfire.global_position + Vector2(0, 18)
		if world.has_method("auto_save"):
			world.auto_save("WAYSTONE")

	_status_label.text = "RESTED & SAVED · TONICS REFILLED"
