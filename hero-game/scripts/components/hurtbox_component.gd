extends Area2D
class_name HurtboxComponent

signal hurt(amount: int, knockback: Vector2, source: Node2D)
signal parried(amount: int, knockback: Vector2, source: Node2D)

@export var health_component: Node
@export var invincibility_duration: float = 0.0

var is_invincible: bool = false
var last_hit_result: String = "ignored"
var _invincibility_timer: float = 0.0


func _ready() -> void:
	if health_component == null and get_parent() != null:
		health_component = get_parent().get_node_or_null("HealthComponent")


func _physics_process(delta: float) -> void:
	if _invincibility_timer > 0.0:
		_invincibility_timer = maxf(0.0, _invincibility_timer - delta)
		if _invincibility_timer <= 0.0:
			is_invincible = false


func receive_hit(amount: int, knockback: Vector2 = Vector2.ZERO, source: Node2D = null) -> bool:
	last_hit_result = "ignored"
	if is_invincible:
		return false
	if health_component != null and health_component.has_method("is_dead") and health_component.is_dead():
		return false

	var owner_body := get_parent()
	if owner_body != null and owner_body.has_method("evaluate_incoming_hit"):
		var outcome: String = owner_body.evaluate_incoming_hit(amount, knockback, source)
		if outcome == "parried":
			last_hit_result = "parried"
			parried.emit(amount, knockback, source)
			return true
		elif outcome == "blocked":
			last_hit_result = "blocked"
			return true

	if owner_body != null and owner_body.has_method("modify_incoming_damage"):
		amount = maxi(1, int(owner_body.modify_incoming_damage(amount)))

	if invincibility_duration > 0.0:
		set_invincible_for(invincibility_duration)

	if health_component != null and health_component.has_method("take_damage"):
		health_component.take_damage(amount)

	last_hit_result = "hit"
	hurt.emit(amount, knockback, source)
	return true


func set_invincible_for(duration: float) -> void:
	is_invincible = true
	_invincibility_timer = maxf(_invincibility_timer, duration)
