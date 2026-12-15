extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")

@export var interact_radius: float = 36.0

var _marker: Node2D = null

@onready var _visual: Sprite2D = $Visual
@onready var _prompt: Label = $PromptLabel


func _ready() -> void:
	add_to_group("interactable")
	TextureLoader.ensure_texture(_visual, "res://assets/textures/quest_board.png")
	UiTheme.apply_to_control(_prompt)
	WorldShadow.attach(self, 7.5, 3.0, 6.5)
	_prompt.visible = false

	_marker = Node2D.new()
	_marker.set_script(QuestMarkerScript)
	_marker.position = Vector2(0, -4)
	add_child(_marker)
	call_deferred("_bind_quests")


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	var world := get_parent()
	if world != null:
		var menu: Node = world.get_node_or_null("QuestBoardMenu")
		if menu != null and menu.has_method("open_menu"):
			menu.open_menu()


func _bind_quests() -> void:
	var world := get_parent()
	if world == null:
		return
	var qm: Node = world.get_node_or_null("QuestManager")
	if qm != null and qm.has_signal("quests_changed"):
		qm.quests_changed.connect(_refresh_marker)
	_refresh_marker()


func _refresh_marker() -> void:
	if _marker == null:
		return
	var world := get_parent()
	var qm: Node = world.get_node_or_null("QuestManager") if world != null else null
	if qm == null:
		_marker.visible = false
		return
	if qm.has_method("has_ready_quests") and qm.has_ready_quests():
		_marker.visible = true
		_marker.marker_kind = "turnin"
	elif qm.has_method("has_available_quests") and qm.has_available_quests():
		_marker.visible = true
		_marker.marker_kind = "available"
	else:
		_marker.visible = false


func _process(_delta: float) -> void:
	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)
