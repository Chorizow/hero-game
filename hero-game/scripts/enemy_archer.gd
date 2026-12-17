extends CharacterBody2D
class_name EnemyArcher

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const ProjectileScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
const TelegraphOverlayScript = preload("res://scripts/vfx/telegraph_overlay.gd")

enum State {
	IDLE,
	POSITION,
	TELEGRAPH,
	RECOVER,
	DEAD,
}

@export_group("Movement")
@export var move_speed: float = 52.0
@export var preferred_range: float = 95.0
@export var retreat_range: float = 54.0
@export var aggro_range: float = 240.0
@export var knockback_decay: float = 680.0

@export_group("Combat")
@export var telegraph_duration: float = 0.72
@export var recover_duration: float = 0.75
@export var projectile_speed: float = 158.0
@export var projectile_damage: int = 14

const COLOR_NORMAL := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_TELEGRAPH := Color(1.35, 0.85, 1.4, 1.0)
const COLOR_FLASH := Color(2.4, 2.4, 2.4, 1.0)
const COLOR_DEAD := Color(0.4, 0.3, 0.45, 0.4)

var state: State = State.IDLE
var facing_direction: Vector2 = Vector2.LEFT

var _state_timer: float = 0.0
var _aim_direction: Vector2 = Vector2.LEFT
var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _aim_fx = null

@onready var _visual: Sprite2D = $Visual
@onready var _hp_bar_bg: ColorRect = $HpBarBg
@onready var _hp_fill: ColorRect = $HpBarBg/HpBarFill
@onready var _body_collision: CollisionShape2D = $CollisionShape2D
@onready var _aim_pivot: Node2D = $AimPivot
@onready var _aim_line: ColorRect = $AimPivot/AimLine
@onready var _bow_visual: Sprite2D = $AimPivot/BowVisual
@onready var _nocked_arrow: Sprite2D = $AimPivot/NockedArrow
@onready var _health: Node = $HealthComponent
@onready var _hurtbox: Area2D = $HurtboxComponent


func _ready() -> void:
	TextureLoader.ensure_texture(_visual, "res://assets/textures/enemy_archer.png")
	TextureLoader.ensure_texture(_bow_visual, "res://assets/textures/enemy_bow.png")
	TextureLoader.ensure_texture(_nocked_arrow, "res://assets/textures/projectile.png")
	_aim_line.visible = false
	_nocked_arrow.visible = false
	_aim_fx = TelegraphOverlayScript.new()
	_aim_pivot.add_child(_aim_fx)
	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_on_health_changed(_health.current_hp, _health.max_hp)
	WorldShadow.attach(self, 5.5, 2.6, 7.0)
	_update_visuals()


func is_telegraphing() -> bool:
	return state == State.TELEGRAPH


func get_telegraph_direction() -> Vector2:
	return _aim_direction


func apply_stun(duration: float, source: Node2D = null) -> void:
	if state == State.DEAD:
		return
	if source != null:
		var away := (global_position - source.global_position).normalized()
		if away != Vector2.ZERO:
			_knockback_velocity = away * 150.0
	_hit_flash_timer = 0.18
	_enter_state(State.RECOVER)
	_state_timer = maxf(_state_timer, duration)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(1.0, 0.9, 0.35, 0.85), 5.0, 22.0, 0.22)
	CombatVfx.spawn_popup(get_parent(), global_position, "STUNNED!", Color(1.0, 0.9, 0.35, 1.0))


func _physics_process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)

	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
	var target := _find_nearest_target()

	var grace_active: bool = _is_entry_grace_active()

	match state:
		State.IDLE:
			velocity = _knockback_velocity
			if not grace_active and target != null and global_position.distance_to(target.global_position) <= aggro_range:
				_enter_state(State.POSITION)

		State.POSITION:
			if target == null:
				velocity = _knockback_velocity
				_enter_state(State.IDLE)
			else:
				var to_target := target.global_position - global_position
				var dist := to_target.length()
				if dist > 0.001:
					facing_direction = to_target / dist
				if dist < retreat_range:
					velocity = (-facing_direction * move_speed) + _knockback_velocity
				elif dist > preferred_range + 20.0:
					velocity = (facing_direction * move_speed) + _knockback_velocity
				else:
					_aim_direction = facing_direction
					_enter_state(State.TELEGRAPH)
					velocity = _knockback_velocity

		State.TELEGRAPH:
			velocity = _knockback_velocity
			_state_timer -= delta
			_update_aim_line()
			if _state_timer <= 0.0:
				_fire_projectile()
				_enter_state(State.RECOVER)

		State.RECOVER:
			velocity = _knockback_velocity
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_state(State.POSITION if target != null else State.IDLE)

		State.DEAD:
			velocity = Vector2.ZERO

	move_and_slide()
	_update_visuals()


func _enter_state(new_state: State) -> void:
	if state == State.TELEGRAPH:
		_aim_line.visible = false
		if _aim_fx != null:
			_aim_fx.hide_telegraph()
		_nocked_arrow.visible = false

	state = new_state

	match state:
		State.TELEGRAPH:
			_state_timer = telegraph_duration
			_aim_pivot.rotation = _aim_direction.angle()
			_aim_line.visible = false
			if _aim_fx != null:
				_aim_fx.show_line(130.0, Color(1.0, 0.42, 0.24, 1.0))
			_nocked_arrow.visible = true
			_update_aim_line()
		State.RECOVER:
			_state_timer = recover_duration
		State.DEAD:
			_aim_line.visible = false
			if _aim_fx != null:
				_aim_fx.hide_telegraph()
			_nocked_arrow.visible = false


func _fire_projectile() -> void:
	if get_parent() == null:
		return
	var spawn_pos := global_position + (_aim_direction * 10.0)
	var proj := ProjectileScene.instantiate()
	proj.global_position = spawn_pos
	proj.direction = _aim_direction
	proj.speed = projectile_speed
	proj.damage = projectile_damage
	proj.shooter = self
	get_parent().add_child(proj)
	CombatVfx.spawn_sparks(get_parent(), spawn_pos, _aim_direction, Color(1.0, 0.85, 0.35, 1.0), 5, 0.8, 20.0, 45.0)


func _find_nearest_target() -> Node2D:
	var candidates := get_tree().get_nodes_in_group("party")
	if candidates.is_empty():
		candidates = get_tree().get_nodes_in_group("player")
	var nearest: Node2D = null
	var nearest_dist_sq := INF
	for node in candidates:
		var body := node as Node2D
		if body == null or not is_instance_valid(body):
			continue
		var hc := body.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_dead") and hc.is_dead():
			continue
		var dist_sq := global_position.distance_squared_to(body.global_position)
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = body
	return nearest


func _is_entry_grace_active() -> bool:
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	return drm != null and drm.has_method("is_room_entry_grace_active") and bool(drm.is_room_entry_grace_active())


func _on_hurt(amount: int, knockback: Vector2, _source: Node2D) -> void:
	_knockback_velocity = knockback
	_hit_flash_timer = 0.1
	var col := Color(1.0, 0.85, 0.3, 1.0) if amount >= 35 else Color.WHITE
	CombatVfx.spawn_popup(get_parent(), global_position, str(amount), col)
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	if drm != null and drm.has_method("end_room_entry_grace"):
		drm.end_room_entry_grace()
	if state == State.IDLE:
		_enter_state(State.POSITION)


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = (current_hp > 0 and current_hp < max_hp)
	if _hp_fill != null and max_hp > 0:
		var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_hp_fill.size.x = 14.0 * ratio


func _on_died() -> void:
	_enter_state(State.DEAD)
	_body_collision.set_deferred("disabled", true)
	await get_tree().create_timer(0.35).timeout
	queue_free()


func _update_aim_line() -> void:
	if telegraph_duration <= 0.0:
		return
	var progress := clampf(1.0 - (_state_timer / telegraph_duration), 0.0, 1.0)
	if _aim_fx != null:
		_aim_fx.update_state(progress, _state_timer <= 0.24, false)
	_nocked_arrow.position = Vector2(lerpf(10.0, 4.0, progress), 0.0)


func _update_visuals() -> void:
	var dir := _aim_direction if state == State.TELEGRAPH else facing_direction
	_aim_pivot.rotation = dir.angle()
	if _visual != null:
		if _hit_flash_timer > 0.0:
			_visual.self_modulate = COLOR_FLASH
		elif state == State.DEAD:
			_visual.self_modulate = COLOR_DEAD
		elif state == State.TELEGRAPH:
			_visual.self_modulate = COLOR_TELEGRAPH
		else:
			_visual.self_modulate = COLOR_NORMAL
		if absf(dir.x) > 0.1:
			_visual.flip_h = dir.x < 0.0
