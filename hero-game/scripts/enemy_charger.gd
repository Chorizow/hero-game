extends CharacterBody2D
class_name EnemyCharger

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")
const TelegraphOverlayScript = preload("res://scripts/vfx/telegraph_overlay.gd")
const EnemyTargeting = preload("res://scripts/components/enemy_targeting.gd")

enum State {
	IDLE,
	CHASE,
	TELEGRAPH,
	CHARGE,
	RECOVER,
	DEAD,
}

@export_group("Movement")
@export var move_speed: float = 36.0
@export var aggro_range: float = 250.0
@export var knockback_decay: float = 750.0

@export_group("Charge Attack")
@export var charge_trigger_range: float = 105.0
@export var telegraph_duration: float = 0.96
@export var charge_duration: float = 0.50
@export var charge_speed: float = 178.0
@export var recover_duration: float = 1.05

const COLOR_NORMAL := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_TELEGRAPH := Color(1.5, 0.75, 0.35, 1.0)
const COLOR_RECOVER := Color(0.65, 0.65, 0.72, 1.0)
const COLOR_FLASH := Color(2.4, 2.4, 2.4, 1.0)
const COLOR_DEAD := Color(0.4, 0.35, 0.38, 0.4)

var state: State = State.IDLE
var facing_direction: Vector2 = Vector2.LEFT

var _state_timer: float = 0.0
var _dust_timer: float = 0.0
var _charge_direction: Vector2 = Vector2.LEFT
var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _lane_fx = null

@onready var _visual: Sprite2D = $Visual
@onready var _hp_bar_bg: ColorRect = $HpBarBg
@onready var _hp_fill: ColorRect = $HpBarBg/HpBarFill
@onready var _body_collision: CollisionShape2D = $CollisionShape2D
@onready var _charge_pivot: Node2D = $ChargePivot
@onready var _charge_lane: ColorRect = $ChargePivot/ChargeLane
@onready var _weapon_visual: Sprite2D = $ChargePivot/WeaponVisual
@onready var _charge_hitbox: Area2D = $ChargeHitbox
@onready var _health: Node = $HealthComponent
@onready var _hurtbox: Area2D = $HurtboxComponent


func _ready() -> void:
	TextureLoader.ensure_texture(_visual, "res://assets/textures/enemy_charger.png")
	TextureLoader.ensure_texture(_weapon_visual, "res://assets/textures/enemy_lance.png")
	_charge_lane.visible = false
	_lane_fx = TelegraphOverlayScript.new()
	_charge_pivot.add_child(_lane_fx)
	_charge_hitbox.owner_node = self
	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_on_health_changed(_health.current_hp, _health.max_hp)
	var posture = Node2D.new()
	posture.name = "PostureComponent"
	posture.set_script(PostureScript)
	posture.max_posture = 90.0
	posture.bar_width = 20.0
	posture.bar_y_offset = -10.5
	add_child(posture)
	WorldShadow.attach(self, 5.5, 2.6, 7.0)
	_update_visuals()


func is_telegraphing() -> bool:
	return state == State.TELEGRAPH


func is_parryable_now() -> bool:
	return (state == State.TELEGRAPH and _state_timer <= 0.34) or state == State.CHARGE


func will_hit_point(world_pos: Vector2) -> bool:
	if state != State.TELEGRAPH and state != State.CHARGE:
		return false
	var rel: Vector2 = world_pos - global_position
	var dir_n: Vector2 = _charge_direction.normalized()
	var along: float = rel.dot(dir_n)
	var perp: float = absf(rel.cross(dir_n))
	return along >= -6.0 and along <= (charge_speed * charge_duration + 12.0) and perp <= 16.0


func get_telegraph_direction() -> Vector2:
	return _charge_direction


func apply_difficulty_scale(hp_mult: float, dmg_mult: float, posture_mult: float = 1.0) -> void:
	if _health != null:
		_health.max_hp = maxi(10, int(roundf(float(_health.max_hp) * hp_mult)))
		_health.current_hp = _health.max_hp
		_health.health_changed.emit(_health.current_hp, _health.max_hp)
	if _charge_hitbox != null:
		_charge_hitbox.damage = maxi(6, int(roundf(float(_charge_hitbox.damage) * dmg_mult)))
	var p := get_node_or_null("PostureComponent")
	if p != null and "max_posture" in p:
		p.max_posture = float(p.max_posture) * posture_mult


func on_parried(parrier: Node2D) -> void:
	if state == State.DEAD:
		return
	var away := (global_position - parrier.global_position).normalized() if parrier != null else -facing_direction
	_knockback_velocity = away * 190.0
	_hit_flash_timer = 0.24
	_enter_state(State.RECOVER)
	_state_timer = 1.7
	if _weapon_visual != null:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_weapon_visual, "rotation", -1.45, 0.09).set_ease(Tween.EASE_OUT)
		tw.tween_property(_weapon_visual, "position", Vector2(-5.0, -7.0), 0.09).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(_weapon_visual, "rotation", 0.0, 0.36).set_ease(Tween.EASE_IN_OUT)
	if _visual != null:
		var vtw := create_tween()
		vtw.tween_property(_visual, "rotation", -0.22 if away.x >= 0.0 else 0.22, 0.09).set_ease(Tween.EASE_OUT)
		vtw.tween_property(_visual, "rotation", 0.0, 0.32).set_ease(Tween.EASE_IN_OUT)
	CombatVfx.spawn_popup(get_parent(), global_position, "PARRIED!", Color(1.0, 0.88, 0.32, 1.0))


func apply_stun(duration: float, source: Node2D = null) -> void:
	if state == State.DEAD:
		return
	if source != null:
		var away := (global_position - source.global_position).normalized()
		if away != Vector2.ZERO:
			_knockback_velocity = away * 130.0
	_hit_flash_timer = 0.18
	_enter_state(State.RECOVER)
	_state_timer = maxf(_state_timer, duration)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(1.0, 0.9, 0.35, 0.85), 6.0, 26.0, 0.22)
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
				_enter_state(State.CHASE)

		State.CHASE:
			if target == null:
				velocity = _knockback_velocity
				_enter_state(State.IDLE)
			else:
				var to_target := target.global_position - global_position
				var dist := to_target.length()
				if dist > 0.001:
					facing_direction = to_target / dist
				if dist <= charge_trigger_range:
					_charge_direction = facing_direction
					_enter_state(State.TELEGRAPH)
					velocity = _knockback_velocity
				else:
					velocity = (facing_direction * move_speed) + _knockback_velocity

		State.TELEGRAPH:
			velocity = _knockback_velocity * 0.35
			_state_timer -= delta
			_update_charge_lane()
			if _state_timer <= 0.0:
				_enter_state(State.CHARGE)

		State.CHARGE:
			velocity = _charge_direction * charge_speed
			_state_timer -= delta
			_dust_timer += delta
			if _dust_timer >= 0.05:
				_dust_timer = 0.0
				CombatVfx.spawn_sparks(get_parent(), global_position - _charge_direction * 6.0, -_charge_direction, Color(1.0, 0.55, 0.25, 0.9), 2, 0.8, 16.0, 34.0)
			if _state_timer <= 0.0:
				_enter_state(State.RECOVER)

		State.RECOVER:
			velocity = _knockback_velocity
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_state(State.CHASE if target != null else State.IDLE)

		State.DEAD:
			velocity = Vector2.ZERO

	move_and_slide()
	if state == State.CHARGE and get_slide_collision_count() > 0:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			if col.get_collider() is StaticBody2D:
				CombatVfx.shake_camera(get_tree(), 3.0)
				CombatVfx.spawn_sparks(get_parent(), global_position, -_charge_direction, Color(1.0, 0.72, 0.35, 1.0), 8, 1.8, 22.0, 56.0)
				_enter_state(State.RECOVER)
				break
	_update_visuals()


func _enter_state(new_state: State) -> void:
	if state == State.TELEGRAPH:
		_charge_lane.visible = false
		if _lane_fx != null:
			_lane_fx.hide_telegraph()
	elif state == State.CHARGE:
		_charge_hitbox.deactivate()

	state = new_state

	match state:
		State.TELEGRAPH:
			_state_timer = telegraph_duration
			_charge_pivot.rotation = _charge_direction.angle()
			_charge_lane.visible = false
			if _lane_fx != null:
				_lane_fx.show_lane(charge_speed * charge_duration, 20.0, Color(1.0, 0.36, 0.18, 1.0))
			_update_charge_lane()
		State.CHARGE:
			_state_timer = charge_duration
			_dust_timer = 0.0
			_charge_hitbox.activate()
		State.RECOVER:
			_state_timer = recover_duration
		State.DEAD:
			_charge_lane.visible = false
			if _lane_fx != null:
				_lane_fx.hide_telegraph()
			_charge_hitbox.deactivate()


func _find_nearest_target() -> Node2D:
	return EnemyTargeting.select_target(global_position, get_tree())


func _is_entry_grace_active() -> bool:
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	return drm != null and drm.has_method("is_room_entry_grace_active") and bool(drm.is_room_entry_grace_active())


func _on_hurt(amount: int, knockback: Vector2, _source: Node2D) -> void:
	_knockback_velocity = knockback * 0.45
	_hit_flash_timer = 0.1
	var col := Color(1.0, 0.85, 0.3, 1.0) if amount >= 35 else Color.WHITE
	CombatVfx.spawn_popup(get_parent(), global_position, str(amount), col)
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	if drm != null and drm.has_method("end_room_entry_grace"):
		drm.end_room_entry_grace()
	if state == State.IDLE:
		_enter_state(State.CHASE)


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = (current_hp > 0 and current_hp < max_hp)
	if _hp_fill != null and max_hp > 0:
		var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_hp_fill.size.x = 20.0 * ratio


func _on_died() -> void:
	_enter_state(State.DEAD)
	_body_collision.set_deferred("disabled", true)
	await get_tree().create_timer(0.4).timeout
	queue_free()


func _update_charge_lane() -> void:
	if telegraph_duration <= 0.0:
		return
	var progress := clampf(1.0 - (_state_timer / telegraph_duration), 0.0, 1.0)
	if _lane_fx != null:
		_lane_fx.update_state(progress, is_parryable_now(), false)


func _update_visuals() -> void:
	var dir := _charge_direction if (state == State.TELEGRAPH or state == State.CHARGE) else facing_direction
	_charge_pivot.rotation = dir.angle()
	if _visual != null:
		if _hit_flash_timer > 0.0:
			_visual.self_modulate = COLOR_FLASH
		elif state == State.DEAD:
			_visual.self_modulate = COLOR_DEAD
		elif state == State.TELEGRAPH:
			_visual.self_modulate = COLOR_TELEGRAPH
		elif state == State.RECOVER:
			_visual.self_modulate = COLOR_RECOVER
		else:
			_visual.self_modulate = COLOR_NORMAL
		if absf(dir.x) > 0.1:
			_visual.flip_h = dir.x < 0.0

	if state == State.TELEGRAPH:
		var progress := clampf(1.0 - (_state_timer / maxf(0.01, telegraph_duration)), 0.0, 1.0)
		var jitter := randf_range(-0.9, 0.9) * progress
		_weapon_visual.position = Vector2(lerpf(10.0, 3.0, progress) + jitter, jitter)
	elif state == State.CHARGE:
		_weapon_visual.position = Vector2(15.0, 0.0)
	else:
		_weapon_visual.position = Vector2(10.0, 4.0)
