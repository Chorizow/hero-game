extends CharacterBody2D
class_name TelegraphEnemy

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
	ATTACK,
	RECOVER,
	DEAD,
}

@export_group("Movement")
@export var move_speed: float = 46.0
@export var aggro_range: float = 220.0
@export var leash_range: float = 340.0
@export var knockback_decay: float = 650.0

@export_group("Combat")
@export var attack_range: float = 34.0
@export var telegraph_duration: float = 0.76
@export var attack_duration: float = 0.18
@export var recover_duration: float = 0.66
@export var lunge_speed: float = 72.0
@export var auto_respawn: bool = false
@export var respawn_delay: float = 2.5

const COLOR_NORMAL := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_TELEGRAPH := Color(1.4, 0.8, 0.45, 1.0)
const COLOR_RECOVER := Color(0.7, 0.65, 0.65, 1.0)
const COLOR_FLASH := Color(2.4, 2.4, 2.4, 1.0)
const COLOR_DEAD := Color(0.45, 0.35, 0.35, 0.4)

var state: State = State.IDLE
var facing_direction: Vector2 = Vector2.LEFT

var _spawn_position: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _attack_direction: Vector2 = Vector2.LEFT
var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _weapon_tween: Tween = null
var _anim_time: float = 0.0
var _telegraph_fx = null

@onready var _visual: Sprite2D = $Visual
@onready var _facing_indicator: ColorRect = $FacingIndicator
@onready var _hp_bar_bg: ColorRect = $HpBarBg
@onready var _hp_fill: ColorRect = $HpBarBg/HpBarFill
@onready var _body_collision: CollisionShape2D = $CollisionShape2D
@onready var _attack_pivot: Node2D = $AttackPivot
@onready var _telegraph_visual: ColorRect = $AttackPivot/TelegraphVisual
@onready var _weapon_visual: Sprite2D = $AttackPivot/WeaponVisual
@onready var _attack_visual: Sprite2D = $AttackPivot/AttackVisual
@onready var _attack_hitbox: Area2D = $AttackPivot/AttackHitbox
@onready var _health: Node = $HealthComponent
@onready var _hurtbox: Area2D = $HurtboxComponent


func _ready() -> void:
	TextureLoader.ensure_texture(_visual, "res://assets/textures/enemy.png")
	TextureLoader.ensure_texture(_weapon_visual, "res://assets/textures/enemy_axe.png")
	TextureLoader.ensure_texture(_attack_visual, "res://assets/textures/slash_arc.png")
	_spawn_position = global_position
	_telegraph_visual.visible = false
	_telegraph_fx = TelegraphOverlayScript.new()
	_attack_pivot.add_child(_telegraph_fx)
	_attack_visual.visible = false
	_attack_hitbox.owner_node = self
	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_on_health_changed(_health.current_hp, _health.max_hp)
	var posture = Node2D.new()
	posture.name = "PostureComponent"
	posture.set_script(PostureScript)
	posture.max_posture = 55.0
	posture.bar_width = 16.0
	posture.bar_y_offset = -9.5
	add_child(posture)
	WorldShadow.attach(self, 5.5, 2.6, 7.0)
	_update_visuals()


func is_telegraphing() -> bool:
	return state == State.TELEGRAPH


func is_parryable_now() -> bool:
	return (state == State.TELEGRAPH and _state_timer <= 0.34) or state == State.ATTACK


func will_hit_point(world_pos: Vector2) -> bool:
	if state != State.TELEGRAPH and state != State.ATTACK:
		return false
	var rel: Vector2 = world_pos - global_position
	var dist: float = rel.length()
	if dist > attack_range + 12.0:
		return false
	if dist <= 16.0:
		return true
	var dir_n: Vector2 = _attack_direction.normalized()
	return (rel / dist).dot(dir_n) >= cos(0.66)


func get_telegraph_direction() -> Vector2:
	return _attack_direction


func apply_difficulty_scale(hp_mult: float, dmg_mult: float, posture_mult: float = 1.0) -> void:
	if _health != null and "max_hp" in _health:
		var nhp: int = maxi(20, int(roundf(float(_health.max_hp) * hp_mult)))
		_health.max_hp = nhp
		_health.current_hp = nhp
		_on_health_changed(nhp, nhp)
	if _attack_hitbox != null and "damage" in _attack_hitbox:
		_attack_hitbox.damage = maxi(6, int(roundf(float(_attack_hitbox.damage) * dmg_mult * 1.25)))
	var p := get_node_or_null("PostureComponent")
	if p != null and "max_posture" in p:
		p.max_posture = float(p.max_posture) * posture_mult


func on_parried(parrier: Node2D) -> void:
	if state == State.DEAD:
		return
	var away := (global_position - parrier.global_position).normalized() if parrier != null else -facing_direction
	_knockback_velocity = away * 185.0
	_hit_flash_timer = 0.22
	_enter_state(State.RECOVER)
	_state_timer = 1.45
	# Visible weapon-parried recoil animation: axe snaps back wide & body staggers
	if _weapon_tween != null and _weapon_tween.is_running():
		_weapon_tween.kill()
	_weapon_tween = create_tween()
	_weapon_tween.set_parallel(true)
	if _weapon_visual != null:
		_weapon_tween.tween_property(_weapon_visual, "rotation", -2.55, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		_weapon_tween.tween_property(_weapon_visual, "position", Vector2(2.0, -9.0), 0.14).set_ease(Tween.EASE_OUT)
	if _visual != null:
		var recoil_tilt: float = 0.32 if away.x >= 0.0 else -0.32
		_weapon_tween.tween_property(_visual, "rotation", recoil_tilt, 0.12).set_ease(Tween.EASE_OUT)
		_weapon_tween.tween_property(_visual, "rotation", 0.0, 0.42).set_delay(0.18).set_ease(Tween.EASE_IN_OUT)
	CombatVfx.spawn_popup(get_parent(), global_position, "PARRIED!", Color(1.0, 0.88, 0.35, 1.0))


func apply_stun(duration: float, source: Node2D = null) -> void:
	if state == State.DEAD:
		return
	if source != null:
		var away := (global_position - source.global_position).normalized()
		if away != Vector2.ZERO:
			_knockback_velocity = away * 140.0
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
				_enter_state(State.CHASE)

		State.CHASE:
			if target == null or global_position.distance_to(target.global_position) > leash_range:
				velocity = _knockback_velocity
				_enter_state(State.IDLE)
			else:
				var to_target := target.global_position - global_position
				var dist := to_target.length()
				if dist > 0.001:
					facing_direction = to_target / dist
				if dist <= attack_range:
					_attack_direction = facing_direction
					_enter_state(State.TELEGRAPH)
					velocity = _knockback_velocity
				else:
					velocity = (facing_direction * move_speed) + _knockback_velocity

		State.TELEGRAPH:
			velocity = _knockback_velocity
			_state_timer -= delta
			_update_telegraph_visual()
			if _state_timer <= 0.0:
				_enter_state(State.ATTACK)

		State.ATTACK:
			velocity = (_attack_direction * lunge_speed) + _knockback_velocity
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_state(State.RECOVER)

		State.RECOVER:
			velocity = _knockback_velocity
			_state_timer -= delta
			if _state_timer <= 0.0:
				if target != null and global_position.distance_to(target.global_position) <= leash_range:
					_enter_state(State.CHASE)
				else:
					_enter_state(State.IDLE)

		State.DEAD:
			velocity = Vector2.ZERO

	move_and_slide()
	_anim_time += delta * (9.5 if velocity.length() > 12.0 else 2.8)
	_update_visuals()


func _enter_state(new_state: State) -> void:
	if state == State.TELEGRAPH:
		_telegraph_visual.visible = false
		if _telegraph_fx != null:
			_telegraph_fx.hide_telegraph()
	elif state == State.ATTACK:
		_attack_visual.visible = false
		_attack_hitbox.deactivate()

	state = new_state

	match state:
		State.TELEGRAPH:
			_state_timer = telegraph_duration
			_attack_pivot.rotation = _attack_direction.angle()
			_telegraph_visual.visible = false
			if _telegraph_fx != null:
				_telegraph_fx.show_cone(attack_range + 10.0, 0.62, Color(1.0, 0.34, 0.20, 1.0))
			_update_telegraph_visual()
			CombatVfx.spawn_ring(get_parent(), global_position + Vector2(0, -6), Color(1.0, 0.85, 0.3, 0.85), 3.0, 14.0, 0.16)
		State.ATTACK:
			_state_timer = attack_duration
			_attack_pivot.rotation = _attack_direction.angle()
			_play_axe_swing()
			_attack_hitbox.activate()
		State.RECOVER:
			_state_timer = recover_duration
		State.DEAD:
			_telegraph_visual.visible = false
			if _telegraph_fx != null:
				_telegraph_fx.hide_telegraph()
			_attack_visual.visible = false
			_attack_hitbox.deactivate()


func _play_axe_swing() -> void:
	if _weapon_tween != null and _weapon_tween.is_running():
		_weapon_tween.kill()
	_weapon_visual.position = Vector2(12, 0)
	_weapon_visual.rotation = -1.55
	_attack_visual.visible = true
	_attack_visual.self_modulate = Color(1.0, 0.25, 0.2, 0.95)
	_attack_visual.scale = Vector2(0.95, 0.95)

	_weapon_tween = create_tween()
	_weapon_tween.set_parallel(true)
	_weapon_tween.tween_property(_weapon_visual, "rotation", 1.55, attack_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_weapon_tween.tween_property(_attack_visual, "scale", Vector2(1.35, 1.35), attack_duration)
	_weapon_tween.tween_property(_attack_visual, "self_modulate:a", 0.0, attack_duration)
	CombatVfx.spawn_sparks(get_parent(), global_position + _attack_direction * 16.0, _attack_direction, Color(1.0, 0.35, 0.2, 1.0), 6, 1.2, 24.0, 52.0)
	CombatVfx.spawn_attack_light(get_parent(), global_position + _attack_direction * 14.0, Color(1.0, 0.42, 0.20, 1.0), 0.72, 0.20, 1.45)


func _find_nearest_target() -> Node2D:
	return EnemyTargeting.select_target(global_position, get_tree())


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
		_enter_state(State.CHASE)


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = (current_hp > 0 and current_hp < max_hp)
	if _hp_fill != null and max_hp > 0:
		var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_hp_fill.size.x = 16.0 * ratio


func _on_died() -> void:
	_enter_state(State.DEAD)
	_body_collision.set_deferred("disabled", true)
	if auto_respawn:
		await get_tree().create_timer(respawn_delay).timeout
		global_position = _spawn_position
		_knockback_velocity = Vector2.ZERO
		_health.reset_health()
		_body_collision.set_deferred("disabled", false)
		_enter_state(State.IDLE)
	else:
		await get_tree().create_timer(0.35).timeout
		queue_free()


func _update_telegraph_visual() -> void:
	if telegraph_duration <= 0.0:
		return
	var progress := clampf(1.0 - (_state_timer / telegraph_duration), 0.0, 1.0)
	if _telegraph_fx != null:
		_telegraph_fx.update_state(progress, is_parryable_now(), false)


func _update_visuals() -> void:
	var dir := _attack_direction if (state == State.TELEGRAPH or state == State.ATTACK) else facing_direction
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
		if state != State.DEAD:
			_visual.position.y = -absf(sin(_anim_time)) * 1.1 if velocity.length() > 12.0 else 0.0

	if state == State.TELEGRAPH:
		_attack_pivot.rotation = _attack_direction.angle()
		var progress := clampf(1.0 - (_state_timer / maxf(0.01, telegraph_duration)), 0.0, 1.0)
		var shake := randf_range(-0.9, 0.9) * progress
		_weapon_visual.position = Vector2(4.0 + shake, -6.0 + shake)
		_weapon_visual.rotation = lerpf(-0.9, -1.75, progress)
	elif state != State.ATTACK:
		_attack_pivot.rotation = facing_direction.angle()
		_weapon_visual.position = Vector2(8.0, 4.0)
		_weapon_visual.rotation = -0.3

	if _facing_indicator != null:
		var offset := dir * 7.0
		_facing_indicator.position = offset - (_facing_indicator.size * 0.5)
