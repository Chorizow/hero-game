extends CharacterBody2D

# Upgraded v0.8.5 Special Enemy Archetypes with wider telegraphed movesets & status debuffs:
# - "pyromancer": Hollow Pyromancer (3-beam Scorching Sweep + Miasma Poison orbs + tactical strafe-kiting)
# - "shieldbearer": Crypt Shieldbearer (frontal tower shield, telegraphed Cone Shield Bash)
# - "miniboss": Ironjaw Brute (Jumping Stomp + Double Shockwave Rings, Wide Shaded Cone Cleave, Scorched/Vulnerable debuffs)

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const HealthScript = preload("res://scripts/components/health_component.gd")
const HurtboxScript = preload("res://scripts/components/hurtbox_component.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")
const StatusEffectScript = preload("res://scripts/components/status_effect_component.gd")
const TelegraphOverlayScript = preload("res://scripts/vfx/telegraph_overlay.gd")
const EnemyProjScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
const EnemyTargeting = preload("res://scripts/components/enemy_targeting.gd")

var archetype: String = "pyromancer" # pyromancer, shieldbearer, miniboss
var enemy_name: String = "Hollow Pyromancer"
var max_hp_val: int = 148
var move_spd: float = 46.0
var aggro_range: float = 215.0

var _sprite: Sprite2D = null
var _hp_fill: ColorRect = null
var _health: Node = null
var _hurtbox: Area2D = null
var _facing: Vector2 = Vector2.LEFT
var _knockback: Vector2 = Vector2.ZERO
var _attack_cd: float = 1.1
var _windup: float = 0.0
var _pending_move: String = ""
var _move_cycle: int = 0
var _jump_origin: Vector2 = Vector2.ZERO
var _jump_target: Vector2 = Vector2.ZERO
var _jump_total_t: float = 0.56
var _strafe_sign: float = 1.0
var _stun_timer: float = 0.0
var _flash_timer: float = 0.0
var _anim_t: float = 0.0
var _stomp_telegraph: Node2D = null


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 5
	motion_mode = MOTION_MODE_GROUNDED
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0

	var tex_path := "res://assets/textures/enemy_pyromancer.png"
	var col_r := 6.0
	if archetype == "shieldbearer":
		tex_path = "res://assets/textures/enemy_shieldbearer.png"
		max_hp_val = 122
		move_spd = 34.0
		enemy_name = "Crypt Shieldbearer"
	elif archetype == "miniboss":
		tex_path = "res://assets/textures/enemy_miniboss.png"
		max_hp_val = 480
		move_spd = 44.0
		col_r = 9.0
		enemy_name = "Ironjaw Brute"
	else:
		max_hp_val = 76
		move_spd = 46.0

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = col_r
	cs.shape = sh
	add_child(cs)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, tex_path)
	_sprite.position = Vector2(0, -4)
	add_child(_sprite)

	var bg := ColorRect.new()
	var bw := 26.0 if archetype == "miniboss" else 14.0
	bg.position = Vector2(-bw * 0.5, -18.0 if archetype == "miniboss" else -14.0)
	bg.size = Vector2(bw, 2.5)
	bg.color = Color(0.1, 0.08, 0.1, 0.9)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_hp_fill = ColorRect.new()
	_hp_fill.size = Vector2(bw, 2.5)
	_hp_fill.color = Color(0.95, 0.52, 0.2, 1.0) if archetype == "miniboss" else Color(0.88, 0.25, 0.25, 1.0)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(_hp_fill)

	_health = Node.new()
	_health.name = "HealthComponent"
	_health.set_script(HealthScript)
	_health.max_hp = max_hp_val
	add_child(_health)
	_health.health_changed.connect(_on_hp_changed)
	_health.died.connect(_on_died)

	_hurtbox = Area2D.new()
	_hurtbox.name = "HurtboxComponent"
	_hurtbox.collision_layer = 4
	_hurtbox.collision_mask = 0
	_hurtbox.set_script(HurtboxScript)
	_hurtbox.health_component = _health
	var hcs := CollisionShape2D.new()
	var hsh := RectangleShape2D.new()
	hsh.size = Vector2(18, 22) if archetype == "miniboss" else Vector2(12, 14)
	hcs.shape = hsh
	_hurtbox.add_child(hcs)
	add_child(_hurtbox)
	_hurtbox.hurt.connect(_on_hurt)

	if archetype != "pyromancer":
		var posture = Node2D.new()
		posture.name = "PostureComponent"
		posture.set_script(PostureScript)
		posture.max_posture = 140.0 if archetype == "miniboss" else 90.0
		posture.bar_width = 26.0 if archetype == "miniboss" else 14.0
		posture.bar_y_offset = -14.5 if archetype == "miniboss" else -10.5
		add_child(posture)
	WorldShadow.attach(self, 8.5 if archetype == "miniboss" else 5.5, 3.2, 6.0)


func modify_incoming_damage(amount: int) -> int:
	var mult: float = 1.0
	var se := get_node_or_null("StatusEffectComponent")
	if se != null and se.has_method("get_damage_taken_multiplier"):
		mult = float(se.get_damage_taken_multiplier())
	if archetype == "shieldbearer" and _stun_timer <= 0.0 and amount < 36:
		CombatVfx.spawn_popup(get_parent(), global_position, "GUARDED", Color(0.65, 0.85, 1.0, 1.0))
		return maxi(3, int(roundf(float(amount) * 0.30 * mult)))
	return maxi(1, int(roundf(float(amount) * mult)))


func _clear_stomp_telegraph() -> void:
	if _stomp_telegraph != null and is_instance_valid(_stomp_telegraph):
		_stomp_telegraph.queue_free()
	_stomp_telegraph = null


func apply_stun(duration: float, _source: Node2D = null) -> void:
	_stun_timer = maxf(_stun_timer, duration)
	_windup = 0.0
	_pending_move = ""
	_clear_stomp_telegraph()
	CombatVfx.spawn_popup(get_parent(), global_position, "STUNNED!", Color(1.0, 0.9, 0.42, 1.0))


func is_telegraphing() -> bool:
	return archetype != "pyromancer" and _windup > 0.0


func is_parryable_now() -> bool:
	if archetype == "shieldbearer":
		return _windup > 0.0 and _windup <= 0.38
	if archetype == "miniboss":
		# Knights can parry both melee cleaves and radial smashes!
		return (_pending_move == "cone_cleave" or _pending_move == "jump_stomp") and _windup > 0.0 and _windup <= 0.40
	return false


func is_unblockable_now() -> bool:
	return false


func will_hit_point(world_pos: Vector2) -> bool:
	if _windup <= 0.0:
		return false
	match _pending_move:
		"jump_stomp":
			return _jump_target.distance_to(world_pos) <= 64.0
		"cone_cleave":
			var rel: Vector2 = world_pos - global_position
			var d: float = rel.length()
			return d <= 70.0 and (d < 0.01 or (rel / d).dot(_facing) >= cos(0.78))
		"shield_bash":
			var rel_s: Vector2 = world_pos - global_position
			var ds: float = rel_s.length()
			return ds <= 44.0 and (ds < 0.01 or (rel_s / ds).dot(_facing) >= cos(0.64))
		"multi_beam":
			var rel_b: Vector2 = world_pos - global_position
			var db: float = rel_b.length()
			return db <= 140.0 and (db < 0.01 or (rel_b / db).dot(_facing) >= cos(0.46))
		_:
			return false


func get_telegraph_direction() -> Vector2:
	return _facing


var _dmg_scale: float = 1.0


func apply_difficulty_scale(hp_mult: float, dmg_mult: float, posture_mult: float = 1.0) -> void:
	_dmg_scale = dmg_mult
	if _health != null:
		_health.max_hp = maxi(20, int(roundf(float(_health.max_hp) * hp_mult)))
		_health.current_hp = _health.max_hp
		_health.health_changed.emit(_health.current_hp, _health.max_hp)
	var p := get_node_or_null("PostureComponent")
	if p != null and "max_posture" in p:
		p.max_posture = float(p.max_posture) * posture_mult


func on_parried(by: Node2D) -> void:
	_windup = 0.0
	_pending_move = ""
	_flash_timer = 0.24
	apply_stun(1.6)
	var away: Vector2 = (global_position - by.global_position).normalized() if by != null else -_facing
	_knockback = away * 145.0
	if _sprite != null:
		var tw := create_tween()
		tw.tween_property(_sprite, "rotation", -0.26 if away.x >= 0.0 else 0.26, 0.09).set_ease(Tween.EASE_OUT)
		tw.tween_property(_sprite, "rotation", 0.0, 0.34).set_ease(Tween.EASE_IN_OUT)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -14), "PARRIED!", Color(1.0, 0.88, 0.32, 1.0))


func _physics_process(delta: float) -> void:
	_anim_t += delta * 6.0
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)

	_knockback = _knockback.move_toward(Vector2.ZERO, 520.0 * delta)

	var spd_mod: float = 1.0
	var se := get_node_or_null("StatusEffectComponent")
	if se != null and se.has_method("get_speed_multiplier"):
		spd_mod = float(se.get_speed_multiplier())

	var target := _find_nearest_party()
	if _stun_timer > 0.0 or target == null or _is_entry_grace_active():
		velocity = _knockback
		move_and_slide()
		_update_visual()
		return

	var to_t := target.global_position - global_position
	var dist := to_t.length()
	if dist > 2.0 and _windup <= 0.0:
		_facing = to_t.normalized()

	if _windup > 0.0:
		_windup -= delta
		if _pending_move == "jump_stomp":
			var prog: float = clampf(1.0 - (_windup / maxf(0.05, _jump_total_t)), 0.0, 1.0)
			var desired := _jump_origin.lerp(_jump_target, prog)
			velocity = (desired - global_position) / maxf(0.016, delta)
			if _stomp_telegraph != null and is_instance_valid(_stomp_telegraph):
				_stomp_telegraph.update_state(prog, false, is_unblockable_now())
		else:
			velocity = _knockback * 0.35
		if _windup <= 0.0:
			_clear_stomp_telegraph()
			_execute_attack(target)
	elif dist <= aggro_range:
		if archetype == "pyromancer":
			var perp := Vector2(-_facing.y, _facing.x) * _strafe_sign
			if dist < 68.0:
				velocity = ((-_facing * 0.9 + perp * 0.5).normalized() * move_spd * 1.12 * spd_mod) + _knockback
			elif dist > 145.0:
				velocity = ((_facing * 0.85 + perp * 0.45).normalized() * move_spd * spd_mod) + _knockback
			else:
				velocity = (perp * move_spd * 0.72 * spd_mod) + _knockback
			if _attack_cd <= 0.0 and dist <= 180.0:
				_begin_windup(target)
		elif archetype == "miniboss":
			var reach := 54.0
			if dist > reach:
				velocity = (_facing * move_spd * spd_mod) + _knockback
			else:
				velocity = _knockback
			if _attack_cd <= 0.0 and dist <= 135.0:
				_begin_windup(target)
		else:
			var reach_s := 28.0
			if dist > reach_s:
				velocity = (_facing * move_spd * spd_mod) + _knockback
			else:
				velocity = _knockback
			if _attack_cd <= 0.0 and dist <= reach_s + 10.0:
				_begin_windup(target)
	else:
		velocity = _knockback

	move_and_slide()
	_update_visual()


func _begin_windup(target: Node2D) -> void:
	var world := get_parent()
	_move_cycle += 1
	if archetype == "pyromancer":
		if _move_cycle % 2 == 0:
			_pending_move = "multi_beam"
			_windup = 0.62
			_attack_cd = 2.35
			CombatVfx.spawn_cone_telegraph(world, global_position, _facing, 138.0, 0.42, Color(1.0, 0.48, 0.16, 0.42), 0.60, self)
		else:
			_pending_move = "miasma_orb"
			_windup = 0.46
			_attack_cd = 1.95
			CombatVfx.spawn_ring(world, global_position, Color(0.68, 0.28, 0.96, 0.85), 6.0, 22.0, 0.42)
	elif archetype == "miniboss":
		if _move_cycle % 2 == 0 or global_position.distance_to(target.global_position) > 64.0:
			_pending_move = "jump_stomp"
			_jump_total_t = 0.58
			_windup = _jump_total_t
			_attack_cd = 2.0
			_jump_origin = global_position
			var to_tar := target.global_position - global_position
			_jump_target = global_position + to_tar.limit_length(96.0)
			_clear_stomp_telegraph()
			if world != null:
				_stomp_telegraph = TelegraphOverlayScript.new()
				_stomp_telegraph.global_position = _jump_target
				world.add_child(_stomp_telegraph)
				_stomp_telegraph.show_circle(62.0, Color(1.0, 0.26, 0.20, 1.0), true)
			CombatVfx.spawn_popup(world, global_position + Vector2(0, -18), "LEAP STOMP!", Color(1.0, 0.46, 0.24, 1.0))
		else:
			_pending_move = "cone_cleave"
			_windup = 0.54
			_attack_cd = 1.75
			CombatVfx.spawn_cone_telegraph(world, global_position, _facing, 68.0, 0.72, Color(1.0, 0.36, 0.20, 0.45), 0.52, self)
			CombatVfx.spawn_popup(world, global_position + Vector2(0, -18), "HEAVY CLEAVE!", Color(1.0, 0.78, 0.32, 1.0))
	else:
		_pending_move = "shield_bash"
		_windup = 0.44
		_attack_cd = 1.45
		CombatVfx.spawn_cone_telegraph(world, global_position, _facing, 42.0, 0.58, Color(0.55, 0.85, 1.0, 0.42), 0.42, self)


func _execute_attack(target: Node2D) -> void:
	var world := get_parent()
	if world == null:
		return
	match _pending_move:
		"multi_beam":
			SfxPlayer.play_at(self, global_position, "magic_beam", 0.05)
			var base_a: float = _facing.angle()
			for off in [-0.28, 0.0, 0.28]:
				var bdir := Vector2.from_angle(base_a + off)
				CombatVfx.spawn_thrust_beam(world, global_position + bdir * 8.0, bdir, 138.0, 12.0, Color(1.0, 0.52, 0.18, 0.96), 0.28)
			CombatVfx.spawn_attack_light(world, global_position + _facing * 36.0, Color(1.0, 0.50, 0.14, 1.0), 1.35, 0.32, 2.0)
			_damage_party_in_cone(global_position, _facing, 138.0, 0.44, 16, 130.0, "scorched", 3.0)
		"miasma_orb":
			SfxPlayer.play_at(self, global_position, "venom_hiss", 0.08, -1.5)
			if target != null and is_instance_valid(target):
				var proj := EnemyProjScene.instantiate()
				proj.global_position = global_position + _facing * 8.0
				proj.direction = (target.global_position - global_position).normalized()
				proj.damage = maxi(10, int(roundf(17.0 * _dmg_scale)))
				proj.speed = 114.0
				proj.shooter = self
				world.add_child(proj)
				if global_position.distance_to(target.global_position) < 92.0:
					var se := StatusEffectScript.attach_or_get(target)
					if se != null and se.has_method("apply_effect"):
						se.apply_effect("miasma_poison", 3.2)
			CombatVfx.spawn_ring(world, global_position + _facing * 8.0, Color(0.72, 0.30, 0.98, 0.9), 4.0, 20.0, 0.18)
			CombatVfx.spawn_attack_light(world, global_position + _facing * 12.0, Color(0.76, 0.28, 1.0, 1.0), 1.05, 0.28, 1.75)
		"jump_stomp":
			SfxPlayer.play_at(self, global_position, "boss_slam", 0.04)
			CombatVfx.spawn_ring(world, global_position, Color(1.0, 0.46, 0.20, 0.96), 10.0, 74.0, 0.24)
			CombatVfx.spawn_ring(world, global_position, Color(1.0, 0.84, 0.32, 0.90), 16.0, 112.0, 0.36)
			CombatVfx.spawn_attack_light(world, global_position, Color(1.0, 0.42, 0.16, 1.0), 1.75, 0.42, 2.35)
			CombatVfx.shake_camera(get_tree(), 4.8)
			_damage_party_in_radius(global_position, 62.0, int(roundf(28.0 * _dmg_scale)), 225.0, "vulnerable", 4.0)
		"cone_cleave":
			SfxPlayer.play_at(self, global_position, "heavy", 0.04)
			CombatVfx.spawn_slash_crescent(world, global_position, _facing.angle(), 62.0, 1.5, 14.0, Color(1.0, 0.56, 0.22, 0.95), 0.24)
			CombatVfx.spawn_attack_light(world, global_position + _facing * 26.0, Color(1.0, 0.68, 0.24, 1.0), 1.30, 0.30, 1.90)
			CombatVfx.shake_camera(get_tree(), 3.6)
			_damage_party_in_cone(global_position, _facing, 68.0, 0.76, 22, 195.0, "scorched", 3.0)
		_:
			SfxPlayer.play_at(self, global_position, "shield_bash", 0.07)
			CombatVfx.spawn_slash_crescent(world, global_position, _facing.angle(), 36.0, 1.2, 8.0, Color(0.65, 0.88, 1.0, 0.92), 0.18)
			CombatVfx.spawn_attack_light(world, global_position + _facing * 18.0, Color(0.55, 0.86, 1.0, 1.0), 0.95, 0.24, 1.65)
			_damage_party_in_cone(global_position, _facing, 42.0, 0.62, 15, 145.0, "", 0.0)
	_pending_move = ""


func _damage_party_in_radius(center: Vector2, radius: float, dmg: int, kb: float, debuff: String, debuff_dur: float) -> void:
	for node in get_tree().get_nodes_in_group("party"):
		var p := node as Node2D
		if p != null and is_instance_valid(p) and center.distance_to(p.global_position) <= radius:
			var hb := p.get_node_or_null("HurtboxComponent")
			if hb != null and hb.has_method("receive_hit"):
				var hit_ok: bool = hb.receive_hit(dmg, (p.global_position - center).normalized() * kb, self)
				if hit_ok and debuff != "":
					var se := StatusEffectScript.attach_or_get(p)
					if se != null and se.has_method("apply_effect"):
						se.apply_effect(debuff, debuff_dur)


func _damage_party_in_cone(origin: Vector2, dir: Vector2, radius: float, half_angle: float, dmg: int, kb: float, debuff: String, debuff_dur: float) -> void:
	var min_dot: float = cos(half_angle)
	for node in get_tree().get_nodes_in_group("party"):
		var p := node as Node2D
		if p == null or not is_instance_valid(p):
			continue
		var rel := p.global_position - origin
		var d := rel.length()
		if d > radius or d < 0.01:
			continue
		if (rel / d).dot(dir) >= min_dot:
			var hb := p.get_node_or_null("HurtboxComponent")
			if hb != null and hb.has_method("receive_hit"):
				var hit_ok: bool = hb.receive_hit(dmg, (rel / d) * kb, self)
				if hit_ok and debuff != "":
					var se := StatusEffectScript.attach_or_get(p)
					if se != null and se.has_method("apply_effect"):
						se.apply_effect(debuff, debuff_dur)


func _find_nearest_party() -> Node2D:
	return EnemyTargeting.select_target(global_position, get_tree())


func _update_visual() -> void:
	if _sprite == null:
		return
	if _flash_timer > 0.0:
		_sprite.self_modulate = Color(2.4, 2.4, 2.4, 1.0)
	elif _windup > 0.0:
		_sprite.self_modulate = Color(1.65, 0.78, 0.55, 1.0)
	elif _stun_timer > 0.0:
		_sprite.self_modulate = Color(0.65, 0.75, 1.0, 1.0)
	else:
		_sprite.self_modulate = Color.WHITE
	if absf(_facing.x) > 0.1:
		_sprite.flip_h = _facing.x < 0.0

	var jump_arc: float = 0.0
	if _pending_move == "jump_stomp" and _windup > 0.0:
		var prog: float = clampf(1.0 - (_windup / maxf(0.05, _jump_total_t)), 0.0, 1.0)
		jump_arc = sin(prog * PI) * 28.0
	_sprite.position.y = -4.0 - jump_arc - (absf(sin(_anim_t)) * 1.4 if velocity.length() > 10.0 and jump_arc <= 0.1 else 0.0)


func _is_entry_grace_active() -> bool:
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	return drm != null and drm.has_method("is_room_entry_grace_active") and bool(drm.is_room_entry_grace_active())


func _on_hurt(amount: int, kb: Vector2, _src: Node2D) -> void:
	_knockback = kb * (0.45 if archetype == "miniboss" else 0.85)
	_flash_timer = 0.12
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	if drm != null and drm.has_method("end_room_entry_grace"):
		drm.end_room_entry_grace()
	CombatVfx.spawn_popup(get_parent(), global_position, "-%d" % amount, Color(1.0, 0.88, 0.52, 1.0))


func _on_hp_changed(cur: int, mx: int) -> void:
	if _hp_fill != null and mx > 0:
		var bw := 26.0 if archetype == "miniboss" else 14.0
		_hp_fill.size.x = bw * clampf(float(cur) / float(mx), 0.0, 1.0)


func _on_died() -> void:
	_clear_stomp_telegraph()
	CombatVfx.spawn_ring(get_parent(), global_position, Color(1.4, 0.65, 0.35, 0.85), 6.0, 32.0, 0.24)
	queue_free()
