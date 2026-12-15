extends CanvasLayer

const VocationData = preload("res://scripts/data/vocation_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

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
	UiTheme.apply_button_icon(_rest_btn, "res://assets/textures/icons/icon_flask.png")
	UiTheme.apply_button_icon(_pawn_btn, "res://assets/textures/icons/icon_stats.png")
	UiTheme.apply_button_icon(_npc1_btn, "res://assets/textures/icons/icon_skills.png")
	UiTheme.apply_button_icon(_npc2_btn, "res://assets/textures/icons/icon_skills.png")
	for b in [_rest_btn, _pawn_btn, _npc1_btn, _npc2_btn]:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	visible = false
	_rest_btn.pressed.connect(_on_rest_pressed)
	_pawn_btn.pressed.connect(_on_pawn_vocation_pressed)
	_npc1_btn.pressed.connect(_on_npc1_pressed)
	_npc2_btn.pressed.connect(_on_npc2_pressed)
	_close_btn.pressed.connect(close_menu)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close_menu()
		get_viewport().set_input_as_handled()


func open_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	visible = true
	get_tree().paused = true
	_status_label.text = "Rest, refill flasks, or swap party."
	_refresh_labels()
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


func _refresh_labels() -> void:
	var pm := _get_party_manager()
	if pm == null:
		return
	var perm_cfg: Dictionary = VocationData.get_vocation(pm.permanent_vocation)
	_pawn_btn.text = "PAWN (%s): %s" % [pm.permanent_name, perm_cfg["title"]]
	_npc1_btn.text = "ALLY 1: %s" % pm.get_npc_slot_label(0)
	_npc2_btn.text = "ALLY 2: %s" % pm.get_npc_slot_label(1)


func _on_rest_pressed() -> void:
	SfxPlayer.play(self, "flask", 0.03)
	var pm := _get_party_manager()
	if pm != null and pm.has_method("rest_party"):
		pm.rest_party()
	_status_label.text = "Party healed & flasks refilled!"


func _on_pawn_vocation_pressed() -> void:
	SfxPlayer.play(self, "click", 0.03)
	var pm := _get_party_manager()
	if pm != null and pm.has_method("cycle_permanent_vocation"):
		var new_title: String = pm.cycle_permanent_vocation()
		_status_label.text = "%s switched to %s." % [pm.permanent_name, new_title]
	_refresh_labels()


func _on_npc1_pressed() -> void:
	SfxPlayer.play(self, "click", 0.03)
	var pm := _get_party_manager()
	if pm != null and pm.has_method("cycle_npc_slot"):
		var label: String = pm.cycle_npc_slot(0)
		_status_label.text = "Ally 1 set to %s." % label
	_refresh_labels()


func _on_npc2_pressed() -> void:
	SfxPlayer.play(self, "click", 0.03)
	var pm := _get_party_manager()
	if pm != null and pm.has_method("cycle_npc_slot"):
		var label: String = pm.cycle_npc_slot(1)
		_status_label.text = "Ally 2 set to %s." % label
	_refresh_labels()
