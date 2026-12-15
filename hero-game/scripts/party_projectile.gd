extends Area2D
class_name PartyProjectile

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

@export var speed: float = 195.0
@export var damage: int = 18
@export var knockback_force: float = 85.0
@export var lifetime: float = 2.0

var direction: Vector2 = Vector2.RIGHT
var shooter: Node2D = null
var tint: Color = Color(0.55, 0.96, 1.0, 1.0)
var _age: float = 0.0
var _trail_timer: float = 0.0

@onready var _visual: Sprite2D = $Visual


func _ready() -> void:
	TextureLoader.ensure_texture(_visual, "res://assets/textures/party_projectile.png")
	_visual.self_modulate = tint
	rotation = direction.angle()
	z_index = 14
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	rotation = direction.angle()
	_age += delta
	_trail_timer += delta
	if _trail_timer >= 0.05:
		_trail_timer = 0.0
		CombatVfx.spawn_sparks(get_parent(), global_position - direction * 4.0, -direction, tint, 1, 0.3, 6.0, 14.0)
	if _age >= lifetime:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if area == null or not area.has_method("receive_hit"):
		return
	var kb := direction * knockback_force
	if area.receive_hit(damage, kb, shooter if shooter != null else self):
		CombatVfx.spawn_sparks(get_parent(), global_position, -direction, tint, 5, 1.3, 18.0, 42.0)
		queue_free()


func _on_body_entered(_body: Node2D) -> void:
	CombatVfx.spawn_sparks(get_parent(), global_position, -direction, tint, 4, 1.2, 16.0, 34.0)
	queue_free()
