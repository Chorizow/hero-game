extends Area2D
class_name HitboxComponent

signal hit_landed(hurtbox: Area2D)

@export var damage: int = 20
@export var knockback_force: float = 130.0
@export var owner_node: Node2D

var _hit_targets: Array[Area2D] = []


func _ready() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)


func activate() -> void:
	_hit_targets.clear()
	monitoring = true
	monitorable = true
	for area in get_overlapping_areas():
		_try_hit(area)


func deactivate() -> void:
	monitoring = false
	monitorable = false
	_hit_targets.clear()


func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)


func _try_hit(area: Area2D) -> void:
	if not monitoring:
		return
	if area == null or not area.has_method("receive_hit") or area in _hit_targets:
		return

	var source := owner_node if owner_node != null else self
	var dir := (area.global_position - source.global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var knockback := dir * knockback_force

	if area.receive_hit(damage, knockback, source):
		_hit_targets.append(area)
		hit_landed.emit(area)
