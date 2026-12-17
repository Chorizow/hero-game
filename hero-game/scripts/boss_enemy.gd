extends CharacterBody2D

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const ProjectileScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")
const TelegraphOverlayScript = preload("res://scripts/vfx/telegraph_overlay.gd")

enum State {
	IDLE,
	CHASE,
	TELEGRAPH_SLAM,
	ATTACK_SLAM,
	TELEGRAPH_CHARGE,
	ATTACK_CHARGE,
	RECOVER,
	DEAD,
}

@export var boss_name: String = "Cinder Knight"
@export var boss_tag: String = "boss_cinder"
@export var texture_path: String = "res://assets/textures/boss_cinder.png"
@export var accent_color: Color = Color(1.0, 0.45, 0.2, 1.0)
@export var boss_max_hp: int = 380
@export var move_speed: float = 48.0
@export var aggro_range: float = 165.0
@export var leash_range: float = 280.0
@export var xp_reward: int = 240
@export var gold_reward: int = 160

var state: State = State.IDLE
var phase: int = 1
var facing_direction: Vector2 = Vector2.LEFT

var _spawn_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.LEFT
var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _hud_engaged: bool = false
var _anim_time: float = 0.0
var _telegraph_overlay: Node2D = null

@onready var _visual: Sprite2D = $Visual
@onready var _body_collision: CollisionShape2D = $CollisionShape2D
@onready var _telegraph_ring: ColorRect = $TelegraphRing
@onready var _health: Node = $HealthComponent
@onready var _hurtbox: Area2D = $HurtboxComponent


func _ready() -> void:
	_spawn_pos = global_position
	TextureLoader.ensure_texture(_visual, texture_path)
	_telegraph_ring.visible = false
	_health.max_hp = boss_max_hp
	_health.reset_health()
	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	var posture = Node2D.new()
	posture.name = "PostureComponent"
	posture.set_script(PostureScript)
	posture.max_posture = 175.0
	posture.bar_width = 28.0
	posture.bar_y_offset = -18.0
	add_child(posture)
	_telegraph_overlay = Node2D.new()
	_telegraph_overlay.name = "TelegraphOverlay"
	_telegraph_overlay.set_script(TelegraphOverlayScript)
	add_child(_telegraph_overlay)
	WorldShadow.attach(self, 9.5, 4.2, 10.5)


func is_telegraphing() -> bool:
	return state == State.TELEGRAPH_SLAM or state == State.TELEGRAPH_CHARGE


func is_parryable_now() -> bool:
	return (state == State.TELEGRAPH_CHARGE and _state_timer <= 0.36) or state == State.ATTACK_CHARGE


func is_unblockable_now() -> bool:
	return state == State.TELEGRAPH_SLAM and _state_timer <= 0.38


func will_hit_point(world_pos: Vector2) -> bool:
	if state == State.TELEGRAPH_SLAM or state == State.ATTACK_SLAM:
		return global_position.distance_to(world_pos) <= 52.0
	if state == State.TELEGRAPH_CHARGE or state == State.ATTACK_CHARGE:
		var rel: Vector2 = world_pos - global_position
		var dir_n: Vector2 = _attack_dir.normalized()
		var along: float = rel.dot(dir_n)
		var perp: float = absf(rel.cross(dir_n))
		return along >= -6.0 and along <= 104.0 and perp <= 18.0
	return false


func get_telegraph_direction() -> Vector2:
	return _attack_dir


func on_parried(parrier: Node2D) -> void:
	if state == State.DEAD:
		return
	var away := (global_position - parrier.global_position).normalized() if parrier != null else -facing_direction
	_knockback_velocity = away * 120.0
	_hit_flash_timer = 0.16
	_enter_state(State.RECOVER)
	_state_timer = 1.15
	CombatVfx.spawn_popup(get_parent(), global_position, "STAGGERED!", Color(1.0, 0.88, 0.35, 1.0))


func apply_stun(duration: float, source: Node2D = null) -> void:
	if state == State.DEAD:
		return
	if source != null:
		var away := (global_position - source.global_position).normalized()
		if away != Vector2.ZERO:
			_knockback_velocity = away * 95.0
	_hit_flash_timer = 0.16
	_enter_state(State.RECOVER)
	_state_timer = maxf(_state_timer, duration * 0.6)
	CombatVfx.spawn_popup(get_parent(), global_position, "STUNNED!", Color(1.0, 0.9, 0.35, 1.0))


func _physics_process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 720.0 * delta)

	var target := _find_nearest_target()
	var dist_to_target := global_position.distance_to(target.global_position) if target != null else INF
	var entry_grace := _is_entry_grace_active()

	if state != State.DEAD:
		if not _hud_engaged and not entry_grace and dist_to_target <= aggro_range:
			_hud_engaged = true
			_update_hud_boss_bar(true)
		elif _hud_engaged and global_position.distance_to(_spawn_pos) > leash_range and dist_to_target > leash_range:
			_hud_engaged = false
			_update_hud_boss_bar(false)
			_enter_state(State.IDLE)

	match state:
		State.IDLE:
			velocity = _knockback_velocity
			if not entry_grace and target != null and dist_to_target <= aggro_range:
				_enter_state(State.CHASE)

		State.CHASE:
			if target == null or dist_to_target > leash_range:
				velocity = _knockback_velocity
				_enter_state(State.IDLE)
			else:
				var to_t := target.global_position - global_position
				if to_t.length() > 0.01:
					facing_direction = to_t.normalized()
				var spd := move_speed * (1.22 if phase == 2 else 1.0)
				if dist_to_target <= 44.0:
					_attack_dir = facing_direction
					_enter_state(State.TELEGRAPH_SLAM)
				elif dist_to_target <= 120.0 and randf() < delta * (1.4 if phase == 2 else 0.7):
					_attack_dir = facing_direction
					_enter_state(State.TELEGRAPH_CHARGE)
				else:
					velocity = (facing_direction * spd) + _knockback_velocity

		State.TELEGRAPH_SLAM:
			velocity = _knockback_velocity * 0.2
			_state_timer -= delta
			var slam_dur: float = 0.55 if phase == 2 else 0.72
			if _telegraph_overlay != null and _telegraph_overlay.has_method("update_state"):
				_telegraph_overlay.update_state(clampf(1.0 - _state_timer / slam_dur, 0.0, 1.0), false, true)
			if _state_timer <= 0.0:
				_enter_state(State.ATTACK_SLAM)

		State.ATTACK_SLAM:
			velocity = _knockback_velocity * 0.2
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_state(State.RECOVER)

		State.TELEGRAPH_CHARGE:
			velocity = _knockback_velocity * 0.2
			_state_timer -= delta
			var chg_dur: float = 0.55 if phase == 2 else 0.70
			if _telegraph_overlay != null and _telegraph_overlay.has_method("update_state"):
				_telegraph_overlay.update_state(clampf(1.0 - _state_timer / chg_dur, 0.0, 1.0), is_parryable_now(), false)
			if _state_timer <= 0.0:
				_enter_state(State.ATTACK_CHARGE)

		State.ATTACK_CHARGE:
			velocity = _attack_dir * (225.0 if phase == 2 else 195.0)
			_state_timer -= delta
			_hit_party_in_radius(22.0, 26 if phase == 2 else 20, 175.0)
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
	_anim_time += delta * (7.5 if velocity.length() > 12.0 else 2.5)
	_update_visuals()


func _enter_state(new_state: State) -> void:
	_telegraph_ring.visible = false
	if _telegraph_overlay != null and _telegraph_overlay.has_method("hide_telegraph"):
		_telegraph_overlay.hide_telegraph()
	state = new_state

	match state:
		State.TELEGRAPH_SLAM:
			_state_timer = 0.55 if phase == 2 else 0.72
			if _telegraph_overlay != null and _telegraph_overlay.has_method("show_circle"):
				_telegraph_overlay.rotation = 0.0
				_telegraph_overlay.show_circle(48.0, accent_color, true)
			CombatVfx.spawn_ring(get_parent(), global_position + Vector2(0, -10), Color(1.0, 0.88, 0.35, 0.9), 4.0, 18.0, 0.18)
		State.ATTACK_SLAM:
			_state_timer = 0.2
			SfxPlayer.play(self, "boss_slam", 0.04)
			CombatVfx.spawn_ring(get_parent(), global_position, accent_color, 14.0, 82.0, 0.26)
			CombatVfx.spawn_sparks(get_parent(), global_position, facing_direction, accent_color, 16, PI, 35.0, 88.0)
			CombatVfx.shake_camera(get_tree(), 4.5)
			_hit_party_in_radius(48.0, 30 if phase == 2 else 22, 195.0)
			if phase == 2:
				_fire_radial_burst(6)
		State.TELEGRAPH_CHARGE:
			_state_timer = 0.55 if phase == 2 else 0.7
			if _telegraph_overlay != null and _telegraph_overlay.has_method("show_lane"):
				_telegraph_overlay.rotation = _attack_dir.angle()
				_telegraph_overlay.show_lane(96.0, 26.0, accent_color)
			CombatVfx.spawn_ring(get_parent(), global_position, accent_color, 6.0, 26.0, 0.2)
		State.ATTACK_CHARGE:
			_state_timer = 0.42
		State.RECOVER:
			_state_timer = 0.65 if phase == 2 else 0.95


func _hit_party_in_radius(radius: float, dmg: int, kb_force: float) -> void:
	for node in get_tree().get_nodes_in_group("party"):
		var body := node as Node2D
		if body == null or not is_instance_valid(body):
			continue
		if global_position.distance_to(body.global_position) > radius:
			continue
		var hb := body.get_node_or_null("HurtboxComponent")
		if hb != null and hb.has_method("receive_hit"):
			var dir := (body.global_position - global_position).normalized()
			hb.receive_hit(dmg, dir * kb_force, self)


func _fire_radial_burst(count: int) -> void:
	if get_parent() == null:
		return
	for i in range(count):
		var angle := (TAU / float(count)) * float(i)
		var dir := Vector2.from_angle(angle)
		var proj := ProjectileScene.instantiate()
		proj.global_position = global_position + dir * 14.0
		proj.direction = dir
		proj.speed = 135.0
		proj.damage = 14
		proj.shooter = self
		get_parent().add_child(proj)


func _find_nearest_target() -> Node2D:
	var best: Node2D = null
	var best_sq := INF
	for node in get_tree().get_nodes_in_group("party"):
		var body := node as Node2D
		if body == null or not is_instance_valid(body):
			continue
		var hc := body.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_dead") and hc.is_dead():
			continue
		var d := global_position.distance_squared_to(body.global_position)
		if d < best_sq:
			best_sq = d
			best = body
	return best


func _is_entry_grace_active() -> bool:
	var world := get_parent()
	if world == null:
		return false
	var drm := world.get_node_or_null("DungeonRunManager")
	if drm != null and drm.has_method("is_room_entry_grace_active"):
		return bool(drm.is_room_entry_grace_active())
	return false


func _on_hurt(amount: int, knockback: Vector2, _source: Node2D) -> void:
	var world := get_parent()
	if world != null:
		var drm := world.get_node_or_null("DungeonRunManager")
		if drm != null and drm.has_method("end_room_entry_grace"):
			drm.end_room_entry_grace()
	_knockback_velocity = knockback * 0.25
	_hit_flash_timer = 0.1
	var col := Color(1.0, 0.85, 0.3, 1.0) if amount >= 35 else Color.WHITE
	CombatVfx.spawn_popup(get_parent(), global_position, str(amount), col)
	if state == State.IDLE:
		_enter_state(State.CHASE)


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if phase == 1 and max_hp > 0 and float(current_hp) / float(max_hp) <= 0.5:
		phase = 2
		CombatVfx.spawn_ring(get_parent(), global_position, accent_color, 12.0, 96.0, 0.35)
		CombatVfx.spawn_popup(get_parent(), global_position, "PHASE 2!", accent_color)
		CombatVfx.shake_camera(get_tree(), 6.0)
	if _hud_engaged:
		_update_hud_boss_bar(true)


func _on_died() -> void:
	_enter_state(State.DEAD)
	_body_collision.set_deferred("disabled", true)
	_hud_engaged = false
	_update_hud_boss_bar(false)

	var world := get_parent()
	if world != null:
		CombatVfx.spawn_ring(world, global_position, Color(1.0, 0.92, 0.42, 0.95), 10.0, 90.0, 0.4)
		CombatVfx.spawn_popup(world, global_position, "BOSS FELLED!", Color(1.0, 0.92, 0.42, 1.0))
		var pm := world.get_node_or_null("ProgressionManager")
		if pm != null and pm.has_method("grant_rewards"):
			pm.grant_rewards(xp_reward, gold_reward, 3, 2, global_position)
		var qm := world.get_node_or_null("QuestManager")
		if qm != null and qm.has_method("record_kill"):
			qm.record_kill(boss_tag)

	await get_tree().create_timer(0.55).timeout
	queue_free()


func _update_hud_boss_bar(show_flag: bool) -> void:
	var world := get_parent()
	if world == null:
		return
	var hud := world.get_node_or_null("Hud")
	if hud != null and hud.has_method("update_boss_bar"):
		var title := boss_name + (" (II)" if phase == 2 else "")
		hud.update_boss_bar(title, _health.current_hp, _health.max_hp, show_flag)


func _update_visuals() -> void:
	if _visual != null:
		if _hit_flash_timer > 0.0:
			_visual.self_modulate = Color(2.4, 2.4, 2.4, 1.0)
		elif state == State.DEAD:
			_visual.self_modulate = Color(0.4, 0.35, 0.4, 0.4)
		elif is_telegraphing():
			_visual.self_modulate = Color(1.45, 0.8, 0.45, 1.0)
		elif phase == 2:
			_visual.self_modulate = Color(1.25, 0.95, 0.95, 1.0)
		else:
			_visual.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
		if absf(facing_direction.x) > 0.1:
			_visual.flip_h = facing_direction.x < 0.0
		if state != State.DEAD:
			_visual.position.y = -absf(sin(_anim_time)) * 1.4 if velocity.length() > 12.0 else sin(_anim_time) * 0.5
