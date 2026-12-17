extends CharacterBody2D

# Bram, the Mossbound Giant — Act 1 Main Boss (v0.8.5 Upgraded Moveset):
# 1) Timber Sweep: Wide shaded cone telegraph -> colossal crescent cleave (Parryable!)
# 2) Jumping Root-Stomp: Parabolic leap -> double seismic shockwave rings + Rooted debuff (Unblockable -> Perfect Dodge!)
# 3) Cross-Slam Fissures: 4-way (8-way in Phase 2) ground fissures + Vulnerable debuff
# 4) Miasma Multi-Beam Sweep (Phase 2): Wide rotating 3-beam Miasma burst + Miasma Poison debuff

signal boss_defeated()

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const HealthScript = preload("res://scripts/components/health_component.gd")
const HurtboxScript = preload("res://scripts/components/hurtbox_component.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")
const StatusEffectScript = preload("res://scripts/components/status_effect_component.gd")
const EnemyProjScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
const WorldDropScript = preload("res://scripts/world/world_drop.gd")
const EnemyTargeting = preload("res://scripts/components/enemy_targeting.gd")

var boss_name: String = "Bram, the Mossbound Giant"
var boss_max_hp: int = 1350
var xp_reward: int = 380
var coin_reward: int = 260
var aggro_range: float = 280.0

var _sprite: Sprite2D = null
var _health: Node = null
var _hurtbox: Area2D = null
var _facing: Vector2 = Vector2.DOWN
var _phase2: bool = false
var _engaged: bool = false
var _attack_cd: float = 1.5
var _windup: float = 0.0
var _windup_total: float = 0.72
var _pending_move: String = ""
var _move_cycle: int = 0
var _jump_origin: Vector2 = Vector2.ZERO
var _jump_target: Vector2 = Vector2.ZERO
var _stun_timer: float = 0.0
var _flash_timer: float = 0.0
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 5
	motion_mode = MOTION_MODE_GROUNDED

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 15.0
	cs.shape = sh
	add_child(cs)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, "res://assets/textures/boss_giant.png")
	_sprite.position = Vector2(0, -10)
	add_child(_sprite)

	_health = Node.new()
	_health.name = "HealthComponent"
	_health.set_script(HealthScript)
	_health.max_hp = boss_max_hp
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
	hsh.size = Vector2(30, 34)
	hcs.shape = hsh
	_hurtbox.add_child(hcs)
	add_child(_hurtbox)
	_hurtbox.hurt.connect(_on_hurt)

	var posture = Node2D.new()
	posture.name = "PostureComponent"
	posture.set_script(PostureScript)
	posture.max_posture = 220.0
	posture.bar_width = 36.0
	posture.bar_y_offset = -26.0
	add_child(posture)
	WorldShadow.attach(self, 15.0, 6.0, 9.0)


func is_telegraphing() -> bool:
	return _pending_move != "boulder_toss" and _windup > 0.0


func is_parryable_now() -> bool:
	# Knights can parry melee sweeps, smashes, and radial fissure slams!
	return (_pending_move == "timber_sweep" or _pending_move == "earthshaker_stomp" or _pending_move == "cross_fissure") and _windup > 0.0 and _windup <= 0.46


func is_unblockable_now() -> bool:
	return false


func get_telegraph_direction() -> Vector2:
	return _facing


var _dmg_scale: float = 1.0


func apply_difficulty_scale(hp_mult: float, dmg_mult: float, posture_mult: float = 1.0) -> void:
	_dmg_scale = dmg_mult
	if _health != null:
		_health.max_hp = maxi(200, int(roundf(float(_health.max_hp) * hp_mult)))
		_health.current_hp = _health.max_hp
		_health.health_changed.emit(_health.current_hp, _health.max_hp)
	var p := get_node_or_null("PostureComponent")
	if p != null and "max_posture" in p:
		p.max_posture = float(p.max_posture) * posture_mult


func on_parried(by: Node2D) -> void:
	_windup = 0.0
	_pending_move = ""
	_stun_timer = maxf(_stun_timer, 1.35)
	_flash_timer = 0.24
	var away: Vector2 = (global_position - by.global_position).normalized() if by != null else -_facing
	if _sprite != null:
		var tw := create_tween()
		tw.tween_property(_sprite, "rotation", -0.22 if away.x >= 0.0 else 0.22, 0.10).set_ease(Tween.EASE_OUT)
		tw.tween_property(_sprite, "rotation", 0.0, 0.40).set_ease(Tween.EASE_IN_OUT)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -18), "PARRIED!", Color(1.0, 0.88, 0.35, 1.0))


func apply_stun(duration: float, _source: Node2D = null) -> void:
	_stun_timer = maxf(_stun_timer, duration * 0.5)


func _physics_process(delta: float) -> void:
	_anim_t += delta * 4.2
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)

	var target := _find_nearest_party()
	if target == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var to_t := target.global_position - global_position
	var dist := to_t.length()
	if not _is_entry_grace_active() and dist <= aggro_range:
		if not _engaged:
			_engaged = true
			_update_hud_bar(true)
	elif _engaged and dist > aggro_range * 1.8:
		_engaged = false
		_update_hud_bar(false)

	if not _engaged or _stun_timer > 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_visual()
		return

	if dist > 4.0 and _windup <= 0.0:
		_facing = to_t.normalized()

	if _windup > 0.0:
		_windup -= delta
		if _pending_move == "earthshaker_stomp":
			var prog: float = clampf(1.0 - (_windup / maxf(0.05, _windup_total)), 0.0, 1.0)
			var desired := _jump_origin.lerp(_jump_target, prog)
			velocity = (desired - global_position) / maxf(0.016, delta)
		else:
			velocity = Vector2.ZERO
		if _windup <= 0.0:
			_execute_move(target)
	else:
		var spd := 48.0 if _phase2 else 36.0
		if dist > 54.0:
			velocity = _facing * spd
		else:
			velocity = Vector2.ZERO

		if _attack_cd <= 0.0:
			_choose_move(target, dist)

	move_and_slide()
	_update_visual()


func _choose_move(target: Node2D, dist: float) -> void:
	var moves: Array[String] = ["timber_sweep", "earthshaker_stomp", "cross_fissure", "boulder_toss"]
	if _phase2:
		moves = ["timber_sweep", "earthshaker_stomp", "miasma_beams", "cross_fissure"]
	if dist > 140.0 and not _phase2:
		_pending_move = "boulder_toss"
	else:
		_pending_move = moves[_move_cycle % moves.size()]
		_move_cycle += 1

	var telegraph: float = 0.60 if _phase2 else 0.74
	_windup_total = telegraph
	_windup = telegraph
	_attack_cd = 1.55 if _phase2 else 2.05

	var world := get_parent()
	if _pending_move == "timber_sweep":
		CombatVfx.spawn_cone_telegraph(world, global_position, _facing, 86.0, 0.78, Color(1.0, 0.72, 0.25, 0.44), telegraph, self)
		CombatVfx.spawn_popup(world, global_position + Vector2(0, -24), "TIMBER SWEEP!", Color(1.0, 0.80, 0.35, 1.0))
	elif _pending_move == "earthshaker_stomp":
		_jump_origin = global_position
		_jump_target = global_position + (target.global_position - global_position).limit_length(108.0)
		CombatVfx.spawn_ring(world, _jump_target, Color(0.42, 1.0, 0.62, 0.92), 18.0, 86.0, telegraph)
		CombatVfx.spawn_popup(world, global_position + Vector2(0, -24), "ROOT-STOMP LEAP!", Color(0.50, 1.0, 0.68, 1.0))
	elif _pending_move == "cross_fissure":
		CombatVfx.spawn_ring(world, global_position, Color(1.0, 0.42, 0.26, 0.90), 12.0, 74.0, telegraph)
		CombatVfx.spawn_popup(world, global_position + Vector2(0, -24), "CROSS FISSURES!", Color(1.0, 0.52, 0.28, 1.0))
	elif _pending_move == "miasma_beams":
		CombatVfx.spawn_cone_telegraph(world, global_position, _facing, 170.0, 0.58, Color(0.68, 0.26, 0.96, 0.46), telegraph, self)
		CombatVfx.spawn_popup(world, global_position + Vector2(0, -24), "MIASMA BEAMS!", Color(0.78, 0.40, 1.0, 1.0))
	else:
		CombatVfx.spawn_ring(world, global_position, Color(1.0, 0.85, 0.42, 0.88), 10.0, 48.0, telegraph * 0.9)
		CombatVfx.spawn_popup(world, global_position + Vector2(0, -24), "BOULDER VOLLEY!", Color(1.0, 0.85, 0.42, 1.0))


func _execute_move(target: Node2D) -> void:
	var world := get_parent()
	if world == null:
		return
	match _pending_move:
		"timber_sweep":
			SfxPlayer.play(self, "boss_slam", 0.04)
			CombatVfx.spawn_slash_crescent(world, global_position, _facing.angle(), 82.0, 1.6, 16.0, Color(1.0, 0.78, 0.34, 0.96), 0.26)
			CombatVfx.shake_camera(get_tree(), 4.8)
			_damage_party_in_cone(global_position, _facing, 86.0, 0.82, 26 if _phase2 else 20, 240.0, "", 0.0)
		"earthshaker_stomp":
			SfxPlayer.play(self, "boss_slam", 0.02)
			CombatVfx.spawn_ring(world, global_position, Color(0.45, 1.0, 0.65, 0.96), 14.0, 110.0, 0.28)
			CombatVfx.spawn_ring(world, global_position, Color(1.0, 0.86, 0.38, 0.90), 20.0, 165.0, 0.40)
			CombatVfx.spawn_attack_light(world, global_position, Color(0.42, 1.0, 0.60, 1.0), 2.4, 0.48, 2.1)
			CombatVfx.shake_camera(get_tree(), 6.5)
			_damage_party_in_radius(global_position, 82.0, 28 if _phase2 else 22, 275.0, "rooted", 1.6)
		"cross_fissure":
			SfxPlayer.play(self, "boss_slam", 0.02)
			var rays: int = 8 if _phase2 else 4
			for i in range(rays):
				var ang: float = float(i) * (TAU / float(rays))
				var fdir := Vector2.from_angle(ang)
				CombatVfx.spawn_ground_fissure(world, global_position + fdir * 12.0, fdir, 145.0, 20.0, Color(1.0, 0.56, 0.24, 0.96), 0.55)
				_damage_party_in_cone(global_position, fdir, 145.0, 0.18, 22 if _phase2 else 18, 190.0, "vulnerable", 4.5)
			CombatVfx.shake_camera(get_tree(), 5.8)
		"miasma_beams":
			SfxPlayer.play(self, "skill", 0.02)
			var base_a: float = _facing.angle()
			for off in [-0.42, 0.0, 0.42]:
				var bdir := Vector2.from_angle(base_a + off)
				CombatVfx.spawn_thrust_beam(world, global_position + bdir * 12.0, bdir, 175.0, 16.0, Color(0.72, 0.28, 1.0, 0.96), 0.36)
			CombatVfx.shake_camera(get_tree(), 5.2)
			_damage_party_in_cone(global_position, _facing, 175.0, 0.60, 24, 175.0, "miasma_poison", 4.0)
		"boulder_toss":
			SfxPlayer.play(self, "heavy", 0.04)
			var base_ang := (target.global_position - global_position).angle()
			var cnt := 5 if _phase2 else 3
			for i in range(cnt):
				var frac := float(i) / float(cnt - 1) - 0.5
				var proj := EnemyProjScene.instantiate()
				proj.global_position = global_position + _facing * 14.0
				proj.direction = Vector2.from_angle(base_ang + frac * 0.56)
				proj.damage = 18
				proj.speed = 136.0
				proj.shooter = self
				world.add_child(proj)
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
		_sprite.self_modulate = Color(1.45, 1.75, 1.15, 1.0)
	elif _phase2:
		_sprite.self_modulate = Color(1.12, 1.32, 1.08, 1.0)
	else:
		_sprite.self_modulate = Color.WHITE
	if absf(_facing.x) > 0.1:
		_sprite.flip_h = _facing.x < 0.0

	var jump_arc: float = 0.0
	if _pending_move == "earthshaker_stomp" and _windup > 0.0:
		var prog: float = clampf(1.0 - (_windup / maxf(0.05, _windup_total)), 0.0, 1.0)
		jump_arc = sin(prog * PI) * 34.0
	_sprite.position.y = -10.0 - jump_arc - (absf(sin(_anim_t)) * 2.0 if velocity.length() > 8.0 and jump_arc <= 0.1 else 0.0)


func _is_entry_grace_active() -> bool:
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	return drm != null and drm.has_method("is_room_entry_grace_active") and bool(drm.is_room_entry_grace_active())


func _on_hurt(amount: int, _kb: Vector2, _src: Node2D) -> void:
	_flash_timer = 0.1
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var drm: Node = root.get_node_or_null("DungeonRunManager") if root != null else null
	if drm != null and drm.has_method("end_room_entry_grace"):
		drm.end_room_entry_grace()
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -16), "-%d" % amount, Color(1.0, 0.9, 0.48, 1.0))


func _on_hp_changed(cur: int, mx: int) -> void:
	if not _phase2 and mx > 0 and float(cur) / float(mx) <= 0.5:
		_phase2 = true
		SfxPlayer.play(self, "boss_slam", 0.02)
		CombatVfx.spawn_ring(get_parent(), global_position, Color(0.55, 1.9, 0.95, 0.95), 14.0, 140.0, 0.38)
		CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -28), "PHASE 2: MIASMA FRENZY!", Color(0.68, 1.0, 0.72, 1.0))
	if _engaged:
		_update_hud_bar(cur > 0)


func _exit_tree() -> void:
	if _engaged and get_tree() != null and get_tree().current_scene != null:
		var hud: Node = get_tree().current_scene.get_node_or_null("Hud")
		if hud != null and hud.has_method("update_boss_bar"):
			hud.update_boss_bar("", 0, 1, false)


func _update_hud_bar(show_flag: bool) -> void:
	var hud: Node = get_tree().current_scene.get_node_or_null("Hud") if get_tree().current_scene != null else null
	if hud != null and hud.has_method("update_boss_bar"):
		hud.update_boss_bar(boss_name, int(_health.current_hp), int(_health.max_hp), show_flag)


func _on_died() -> void:
	_update_hud_bar(false)
	var world := get_parent()
	if world != null:
		CombatVfx.spawn_ring(world, global_position, Color(0.65, 1.85, 0.95, 0.95), 12.0, 125.0, 0.42)
		for k in ["xp", "coin"]:
			var d = Node2D.new()
			d.set_script(WorldDropScript)
			d.drop_kind = k
			d.amount = xp_reward if k == "xp" else coin_reward
			d.global_position = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-8.0, 8.0))
			world.add_child(d)
		var hud: Node = get_tree().current_scene.get_node_or_null("Hud") if get_tree().current_scene != null else null
		if hud != null and hud.has_method("show_biome_banner"):
			hud.show_biome_banner("ACT 1 BOSS FELLED — BRAM DEFEATED!")
	boss_defeated.emit()
	queue_free()
