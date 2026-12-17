extends CanvasLayer

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

@onready var _panel: PanelContainer = $CenterPanel
@onready var _list_box: VBoxContainer = $CenterPanel/VBox/Scroll/ListVBox
@onready var _status_label: Label = $CenterPanel/VBox/StatusLabel
@onready var _close_btn: Button = $CenterPanel/VBox/CloseBtn

var _status_msg: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiTheme.apply_to_control(_panel)
	_list_box.add_theme_constant_override("separation", 3)
	visible = false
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


func open_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	_status_msg = "Accept contracts or claim completed bounties."
	visible = true
	get_tree().paused = true
	_rebuild()


func close_menu() -> void:
	SfxPlayer.play(self, "click", 0.02)
	visible = false
	get_tree().paused = false


func _rebuild() -> void:
	for child in _list_box.get_children():
		child.queue_free()

	var world := get_parent()
	var qm: Node = world.get_node_or_null("QuestManager") if world != null else null
	if qm == null:
		_status_label.text = _status_msg
		return

	var locked_count: int = 0
	for q in qm.quests:
		if not bool(q.get("unlocked", true)):
			locked_count += 1
			continue
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiTheme.apply_button_icon(btn, "res://assets/textures/icons/icon_quest.png")
		var st: String = q["status"]
		var qid: String = q["id"]
		if st == "available":
			btn.text = "%s (%dG %dXP) [ACCEPT]" % [q["title"], q["gold"], q["xp"]]
			btn.pressed.connect(func() -> void:
				_status_msg = qm.accept_quest(qid)
				_rebuild()
			)
		elif st == "active":
			btn.text = "%s [%d/%d ACTIVE]" % [q["title"], q["progress"], q["goal"]]
			btn.disabled = true
		elif st == "ready":
			btn.text = "%s [CLAIM %dG %dXP!]" % [q["title"], q["gold"], q["xp"]]
			btn.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65, 1.0))
			btn.pressed.connect(func() -> void:
				_status_msg = qm.claim_quest(qid)
				_rebuild()
			)
		else:
			btn.text = "%s [DONE]" % q["title"]
			btn.disabled = true
		_list_box.add_child(btn)
	if locked_count > 0:
		_status_label.text = (_status_msg + "  |  " if _status_msg != "" else "") + "Speak with dungeon NPCs (QUEST) to unlock %d more contracts" % locked_count
	else:
		_status_label.text = _status_msg
