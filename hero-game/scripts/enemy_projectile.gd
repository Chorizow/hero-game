extends Area2D
class_name EnemyProjectile

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

@export var speed: float = 124.0
@export var damage: int = 17
@export var knockback_force: float = 110.0
@export var lifetime: float = 3.2

var direction: Vector2 = Vector2.RIGHT
var shooter: Node2D = null
var _age: float = 0.0
var _trail_timer: float = 0.0
var _reflected: bool = false

@onready var _visual: Sprite2D = $Visual


func _ready() -> void:
	add_to_group("enemy_projectile")
	TextureLoader.ensure_texture(_visual, "res://assets/textures/projectile.png")
	rotation = direction.angle()
	z_index = 15
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func is_threatening(target_pos: Vector2, max_dist: float = 120.0, max_tti: float = 0.34) -> bool:
	if _reflected:
		return false
	var to_target: Vector2 = target_pos - global_position
	var dist: float = to_target.length()
	if dist > max_dist or dist < 1.0:
		return false
	var dir_norm: Vector2 = direction.normalized()
	var along: float = to_target.dot(dir_norm)
	if along <= -4.0:
		return false
	var perp: float = absf(to_target.cross(dir_norm))
	if perp > 18.0:
		return false
	var tti: float = along / maxf(40.0, speed)
	return tti <= max_tti


func deflect_by_parry(parrier: Node2D) -> void:
	if _reflected:
		return
	_reflect(parrier)


func stop_cleanly(spark_color: Color = Color(0.55, 0.92, 1.0, 1.0)) -> void:
	if _reflected:
		return
	_reflected = true
	remove_from_group("enemy_projectile")
	if get_parent() != null:
		CombatVfx.spawn_sparks(get_parent(), global_position, -direction, spark_color, 10, 1.7, 26.0, 62.0)
	queue_free()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	rotation = direction.angle()
	_age += delta
	_trail_timer += delta
	if _trail_timer >= 0.045:
		_trail_timer = 0.0
		var col := Color(0.45, 0.96, 1.0, 0.85) if _reflected else Color(1.0, 0.65, 0.25, 0.8)
		CombatVfx.spawn_sparks(get_parent(), global_position - direction * 5.0, -direction, col, 1, 0.35, 8.0, 18.0)
	if _age >= lifetime:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if area == null or not area.has_method("receive_hit"):
		return
	var kb := direction * knockback_force
	if area.receive_hit(damage, kb, self):
		var outcome: String = area.last_hit_result if "last_hit_result" in area else "hit"
		if outcome == "parried" and not _reflected:
			_reflect(area.get_parent() as Node2D)
		else:
			CombatVfx.spawn_sparks(get_parent(), global_position, -direction, Color(1.0, 0.72, 0.3, 1.0), 6, 1.4, 20.0, 45.0)
			queue_free()


func _reflect(parrier: Node2D) -> void:
	_reflected = true
	remove_from_group("enemy_projectile")
	_age = 0.0
	if shooter != null and is_instance_valid(shooter):
		direction = (shooter.global_position - global_position).normalized()
	else:
		direction = -direction
	rotation = direction.angle()
	shooter = parrier
	speed *= 1.85
	damage = 32
	knockback_force = 160.0
	collision_layer = 8
	collision_mask = 5
	if _visual != null:
		_visual.self_modulate = Color(0.55, 0.96, 1.0, 1.0)


func _on_body_entered(_body: Node2D) -> void:
	CombatVfx.spawn_sparks(get_parent(), global_position, -direction, Color(1.0, 0.72, 0.3, 1.0), 5, 1.4, 18.0, 40.0)
	queue_free()
