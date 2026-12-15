extends CharacterBody2D
class_name TargetDummy

@export var knockback_decay: float = 650.0
@export var respawn_delay: float = 1.5

const COLOR_NORMAL := Color(0.76, 0.34, 0.28, 1.0)
const COLOR_FLASH := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_DOWN := Color(0.4, 0.25, 0.25, 0.6)

var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _is_down: bool = false

@onready var _visual: ColorRect = $Visual
@onready var _hp_fill: ColorRect = $HpBarBg/HpBarFill
@onready var _health: Node = $HealthComponent
@onready var _hurtbox: Area2D = $HurtboxComponent


func _ready() -> void:
	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_on_health_changed(_health.current_hp, _health.max_hp)


func _physics_process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)

	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
	velocity = _knockback_velocity
	move_and_slide()

	if _hit_flash_timer > 0.0:
		_visual.color = COLOR_FLASH
	elif _is_down:
		_visual.color = COLOR_DOWN
	else:
		_visual.color = COLOR_NORMAL


func _on_hurt(_amount: int, knockback: Vector2, _source: Node2D) -> void:
	_knockback_velocity = knockback
	_hit_flash_timer = 0.1


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if _hp_fill != null and max_hp > 0:
		var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_hp_fill.size.x = 14.0 * ratio


func _on_died() -> void:
	_is_down = true
	await get_tree().create_timer(respawn_delay).timeout
	_health.reset_health()
	_is_down = false
