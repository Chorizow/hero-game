extends Node
class_name HealthComponent

signal health_changed(current_hp: int, max_hp: int)
signal damaged(amount: int)
signal died

@export var max_hp: int = 100

var current_hp: int = 0


func _ready() -> void:
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)


func take_damage(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current_hp = maxi(0, current_hp - amount)
	damaged.emit(amount)
	health_changed.emit(current_hp, max_hp)
	if current_hp == 0:
		died.emit()


func heal(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current_hp = mini(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)


func reset_health() -> void:
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)


func is_dead() -> bool:
	return current_hp <= 0
