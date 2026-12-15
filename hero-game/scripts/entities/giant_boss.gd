extends CharacterBody2D

# Bram, the Mossbound Giant — Custom Boss with 3 telegraphed attacks + Phase 2 Moss Frenzy
# 1) Timber Sweep (wide melee arc with knockback)
# 2) Boulder Toss (3-boulder shockwave fan)
# 3) Earthshaker Stomp (double-ring seismic AoE)

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const HealthScript = preload("res://scripts/components/health_component.gd")
const HurtboxScript = preload("res://scripts/components/hurtbox_component.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")
const EnemyProjScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
const WorldDropScript = preload("res://scripts/world/world_drop.gd")

var boss_name: String = "Bram, the Mossbound Giant"
var boss_max_hp: int = 560
var xp_reward: int = 340
var coin_reward: int = 240
var aggro_range: float = 210.0

var _sprite: Sprite2D = null
var _health: Node = null
var _hurtbox: Area2D = null
var _facing: Vector2 = Vector2.DOWN
var _phase2: bool = false
var _engaged: bool = false
var _attack_cd: float = 1.6
var _windup: float = 0.0
var _pending_move: String = ""
var _move_cycle: int = 0
var _stun_timer: float = 0.0
var _flash_timer: float = 0.0
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 7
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

	var posture := Node2D.new()
	posture.name = "PostureComponent"
	posture.set_script(PostureScript)
	posture.max_posture = 210.0
	posture.bar_width = 34.0
	posture.bar_y_offset = -25.0
	add_child(posture)
	WorldShadow.attach(self, 15.0, 6.0, 9.0)


func is_telegraphing() -> bool:
	return _pending_move != "boulder_toss" and _windup > 0.0


func is_parryable_now() -> bool:
	return _pending_move == "timber_sweep" and _windup > 0.0 and _windup <= 0.44


func is_unblockable_now() -> bool:
	return _pending_move == "earthshaker_stomp" and _windup > 0.0 and _windup <= 0.48


func get_telegraph_direction() -> Vector2:
	return _facing


func on_parried(_by: Node2D) -> void:
	_windup = 0.0
	_stun_timer = maxf(_stun_timer, 0.95)
	_flash_timer = 0.16
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -18), "STAGGERED!", Color(1.0, 0.88, 0.35, 1.0))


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
	if dist <= aggro_range:
		if not _engaged:
			_engaged = true
			_update_hud_bar(true)
	elif _engaged and dist > aggro_range * 1.6:
		_engaged = false
		_update_hud_bar(false)

	if not _engaged or _stun_timer > 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_visual()
		return

	if dist > 4.0:
		_facing = to_t.normalized()

	if _windup > 0.0:
		_windup -= delta
		velocity = Vector2.ZERO
		if _windup <= 0.0:
			_execute_move(target)
	else:
		var spd := 40.0 if _phase2 else 30.0
		if dist > 46.0:
			velocity = _facing * spd
		else:
			velocity = Vector2.ZERO

		if _attack_cd <= 0.0:
			_choose_move(dist)

	move_and_slide()
	_update_visual()


func _choose_move(dist: float) -> void:
	var moves := ["timber_sweep", "earthshaker_stomp", "boulder_toss"]
	if dist > 95.0:
		_pending_move = "boulder_toss"
	else:
		_pending_move = moves[_move_cycle % moves.size()]
		_move_cycle += 1

	var telegraph := 0.58 if _phase2 else 0.74
	_windup = telegraph
	_attack_cd = 1.65 if _phase2 else 2.25
	var col := Color(0.55, 1.85, 0.92, 0.95) if _pending_move == "earthshaker_stomp" else Color(1.75, 1.15, 0.42, 0.95)
	CombatVfx.spawn_ring(get_parent(), global_position, col, 10.0, 48.0, telegraph * 0.9)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -24), _pending_move.replace("_", " ").to_upper() + "!", col)


func _execute_move(target: Node2D) -> void:
	var world := get_parent()
	if world == null:
		return
	match _pending_move:
		"timber_sweep":
			SfxPlayer.play(self, "boss_slam", 0.04)
			CombatVfx.spawn_thrust_beam(world, global_position, _facing, 58.0, 36.0, Color(1.55, 1.15, 0.52, 0.95), 0.25)
			_damage_party_in_radius(global_position + _facing * 24.0, 48.0, 26 if _phase2 else 20, 240.0)
		"earthshaker_stomp":
			SfxPlayer.play(self, "boss_slam", 0.02)
			CombatVfx.spawn_ring(world, global_position, Color(0.55, 1.85, 0.95, 0.95), 14.0, 128.0, 0.34)
			CombatVfx.spawn_ring(world, global_position, Color(1.65, 1.35, 0.55, 0.9), 8.0, 88.0, 0.24)
			_damage_party_in_radius(global_position, 68.0, 28 if _phase2 else 22, 270.0)
		"boulder_toss":
			SfxPlayer.play(self, "heavy", 0.04)
			var base_ang := (target.global_position - global_position).angle()
			var cnt := 5 if _phase2 else 3
			for i in range(cnt):
				var frac := float(i) / float(cnt - 1) - 0.5
				var proj := EnemyProjScene.instantiate()
				proj.global_position = global_position + _facing * 14.0
				proj.direction = Vector2.from_angle(base_ang + frac * 0.52)
				proj.damage = 18
				proj.speed = 128.0
				proj.shooter = self
				world.add_child(proj)


func _damage_party_in_radius(center: Vector2, radius: float, dmg: int, kb: float) -> void:
	for node in get_tree().get_nodes_in_group("party"):
		var p := node as Node2D
		if p != null and is_instance_valid(p) and center.distance_to(p.global_position) <= radius:
			var hb := p.get_node_or_null("HurtboxComponent")
			if hb != null and hb.has_method("receive_hit"):
				hb.receive_hit(dmg, (p.global_position - center).normalized() * kb, self)


func _find_nearest_party() -> Node2D:
	var best: Node2D = null
	var best_d := 99999.0
	for n in get_tree().get_nodes_in_group("party"):
		var n2 := n as Node2D
		if n2 == null or not is_instance_valid(n2):
			continue
		if n2.has_method("is_down") and n2.is_down():
			continue
		var d := global_position.distance_to(n2.global_position)
		if d < best_d:
			best_d = d
			best = n2
	return best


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
	_sprite.position.y = -10.0 - (absf(sin(_anim_t)) * 2.0 if velocity.length() > 8.0 else 0.0)


func _on_hurt(amount: int, _kb: Vector2, _src: Node2D) -> void:
	_flash_timer = 0.1
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -16), "-%d" % amount, Color(1.0, 0.9, 0.48, 1.0))


func _on_hp_changed(cur: int, mx: int) -> void:
	if not _phase2 and mx > 0 and float(cur) / float(mx) <= 0.5:
		_phase2 = true
		SfxPlayer.play(self, "boss_slam", 0.02)
		CombatVfx.spawn_ring(get_parent(), global_position, Color(0.55, 1.9, 0.95, 0.95), 14.0, 120.0, 0.35)
		CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -28), "MOSS FRENZY!", Color(0.55, 1.0, 0.72, 1.0))
	if _engaged:
		_update_hud_bar(cur > 0)


func _update_hud_bar(show_flag: bool) -> void:
	var world := get_parent()
	if world == null:
		return
	var hud := world.get_node_or_null("Hud")
	if hud != null and hud.has_method("update_boss_bar"):
		hud.update_boss_bar(boss_name, int(_health.current_hp), int(_health.max_hp), show_flag)


func _on_died() -> void:
	_update_hud_bar(false)
	var world := get_parent()
	if world != null:
		CombatVfx.spawn_ring(world, global_position, Color(0.65, 1.85, 0.95, 0.95), 12.0, 110.0, 0.4)
		for k in ["xp", "coin"]:
			var d := Node2D.new()
			d.set_script(WorldDropScript)
			d.drop_kind = k
			d.amount = xp_reward if k == "xp" else coin_reward
			d.global_position = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-8.0, 8.0))
			world.add_child(d)
		var hud := world.get_node_or_null("Hud")
		if hud != null and hud.has_method("show_biome_banner"):
			hud.show_biome_banner("GIANT FELLED — BRAM DEFEATED")
	queue_free()
