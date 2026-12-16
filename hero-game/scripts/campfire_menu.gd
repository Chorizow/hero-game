extends CanvasLayer

const VocationData = preload("res://scripts/data/vocation_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

const FAST_TRAVEL_DESTS: Array[Dictionary] = [
	{"name": "HAVEN HAMLET", "pos": Vector2(-56, -4)},
	{"name": "SCORCHED OUTPOST", "pos": Vector2(360, 20)},
	{"name": "SUNKEN CRYPT GATE", "pos": Vector2(-430, -145)},
]

var _active_campfire: Node2D = null

@onready var _panel: PanelContainer = $CenterPanel
@onready var _vbox: VBoxContainer = $CenterPanel/VBox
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
	_build_fast_travel_buttons()
	visible = false
	_rest_btn.pressed.connect(_on_rest_pressed)
	_pawn_btn.pressed.connect(_on_pawn_vocation_pressed)
	_npc1_btn.pressed.connect(_on_npc1_pressed)
	_npc2_btn.pressed.connect(_on_npc2_pressed)
	_close_btn.pressed.connect(close_menu)


func _build_fast_travel_buttons() -> void:
	if _vbox == null:
		return
	var close_idx := _close_btn.get_index()
	var travel_lbl := Label.new()
	travel_lbl.text = "WAYSTONE FAST TRAVEL"
	travel_lbl.add_theme_font_size_override("font_size", 5)
	travel_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45, 1.0))
	_vbox.add_child(travel_lbl)
	_vbox.move_child(travel_lbl, close_idx)
	close_idx += 1

	for dest in FAST_TRAVEL_DESTS:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "TRAVEL: %s" % dest["name"]
		var target_pos: Vector2 = dest["pos"]
		var dest_name: String = dest["name"]
		btn.pressed.connect(func() -> void: _fast_travel_to(dest_name, target_pos))
		_vbox.add_child(btn)
		_vbox.move_child(btn, close_idx)
		close_idx += 1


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
	_status_label.text = "%s — Rest & Save, manage party, or travel." % bname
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
	_pawn_btn.text = "PARTNER (%s): %s" % [pm.permanent_name, perm_cfg["title"]]
	_npc1_btn.text = "ALLY 1: %s" % pm.get_npc_slot_label(0)
	_npc2_btn.text = "ALLY 2: %s" % pm.get_npc_slot_label(1)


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
		if world.has_method("respawn_overworld_enemies"):
			world.respawn_overworld_enemies()
		if world.has_method("auto_save"):
			world.auto_save("WAYSTONE")

	_status_label.text = "Rested & Saved! Party healed and Sunleaf Tonics refilled."


func _fast_travel_to(dest_name: String, target_pos: Vector2) -> void:
	SfxPlayer.play(self, "quest", 0.03)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var hero := players[0] as Node2D
		if hero != null:
			hero.global_position = target_pos
	var idx := 0
	for comp in get_tree().get_nodes_in_group("companion"):
		var c2 := comp as Node2D
		if c2 != null and is_instance_valid(c2):
			c2.global_position = target_pos + Vector2(-18 + idx * 18, 14)
			idx += 1
	var world := get_parent()
	if world != null:
		var inv: Node = world.get_node_or_null("InventoryManager")
		if inv != null and "respawn_position" in inv:
			inv.respawn_position = target_pos
		var hud: Node = world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_biome_banner"):
			hud.show_biome_banner(dest_name)
	close_menu()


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
