extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")

@export var interact_radius: float = 34.0

var _marker: Node2D = null

@onready var _visual: Sprite2D = $Visual
@onready var _prompt: Label = $PromptLabel


func _ready() -> void:
	TextureLoader.ensure_texture(_visual, "res://assets/textures/quest_board.png")
	UiTheme.apply_to_control(_prompt)
	WorldShadow.attach(self, 7.5, 3.0, 6.5)
	_prompt.visible = false

	_marker = Node2D.new()
	_marker.set_script(QuestMarkerScript)
	_marker.position = Vector2(0, -4)
	add_child(_marker)
	call_deferred("_bind_quests")


func _bind_quests() -> void:
	var world := get_parent()
	if world == null:
		return
	var qm := world.get_node_or_null("QuestManager")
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
	_prompt.visible = _is_hero_in_range()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _is_hero_in_range():
		var world := get_parent()
		if world != null:
			var menu := world.get_node_or_null("QuestBoardMenu")
			if menu != null and menu.has_method("open_menu"):
				menu.open_menu()
				get_viewport().set_input_as_handled()


func _is_hero_in_range() -> bool:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return false
	var hero := players[0] as Node2D
	return hero != null and global_position.distance_to(hero.global_position) <= interact_radius
