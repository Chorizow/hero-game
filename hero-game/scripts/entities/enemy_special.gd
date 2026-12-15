extends CharacterBody2D

# Powers the new enemy archetypes in v0.6.2:
# - "pyromancer": Hollow Pyromancer (casts blooming firebolts, teleports/steps back when crowded)
# - "shieldbearer": Crypt Shieldbearer (frontal tower shield reduces light hits by 70%; heavy/flank breaks guard)
# - "miniboss": Ironjaw Brute (roaming champion with high HP, sweeping cleave & shockwave slam)

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const HealthScript = preload("res://scripts/components/health_component.gd")
const HurtboxScript = preload("res://scripts/components/hurtbox_component.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")
const EnemyProjScene = preload("res://scenes/projectiles/enemy_projectile.tscn")

var archetype: String = "pyromancer" # pyromancer, shieldbearer, miniboss
var enemy_name: String = "Hollow Pyromancer"
var max_hp_val: int = 58
var move_spd: float = 42.0
var aggro_range: float = 175.0

var _sprite: Sprite2D = null
var _hp_fill: ColorRect = null
var _health: Node = null
var _hurtbox: Area2D = null
var _facing: Vector2 = Vector2.LEFT
var _knockback: Vector2 = Vector2.ZERO
var _attack_cd: float = 1.2
var _windup: float = 0.0
var _stun_timer: float = 0.0
var _flash_timer: float = 0.0
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 7
	motion_mode = MOTION_MODE_GROUNDED

	var tex_path := "res://assets/textures/enemy_pyromancer.png"
	var col_r := 6.0
	if archetype == "shieldbearer":
		tex_path = "res://assets/textures/enemy_shieldbearer.png"
		max_hp_val = 95
		move_spd = 36.0
		enemy_name = "Crypt Shieldbearer"
	elif archetype == "miniboss":
		tex_path = "res://assets/textures/enemy_miniboss.png"
		max_hp_val = 220
		move_spd = 46.0
		col_r = 9.0
		enemy_name = "Ironjaw Brute"
	else:
		max_hp_val = 58
		move_spd = 42.0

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

	# Compact HP bar
	var bg := ColorRect.new()
	var bw := 24.0 if archetype == "miniboss" else 14.0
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
		var posture := Node2D.new()
		posture.name = "PostureComponent"
		posture.set_script(PostureScript)
		posture.max_posture = 130.0 if archetype == "miniboss" else 90.0
		posture.bar_width = 24.0 if archetype == "miniboss" else 14.0
		posture.bar_y_offset = -14.5 if archetype == "miniboss" else -10.5
		add_child(posture)
	WorldShadow.attach(self, 8.5 if archetype == "miniboss" else 5.5, 3.2, 6.0)


func modify_incoming_damage(amount: int) -> int:
	# Crypt Shieldbearer blocks frontal light attacks unless stunned or heavy hit!
	if archetype == "shieldbearer" and _stun_timer <= 0.0 and amount < 36:
		CombatVfx.spawn_popup(get_parent(), global_position, "GUARDED", Color(0.65, 0.85, 1.0, 1.0))
		return maxi(3, int(roundf(float(amount) * 0.3)))
	return amount


func apply_stun(duration: float, _source: Node2D = null) -> void:
	_stun_timer = maxf(_stun_timer, duration)
	_windup = 0.0
	CombatVfx.spawn_popup(get_parent(), global_position, "STUNNED!", Color(1.0, 0.9, 0.42, 1.0))


func is_telegraphing() -> bool:
	return archetype != "pyromancer" and _windup > 0.0


func is_parryable_now() -> bool:
	return archetype == "shieldbearer" and _windup > 0.0 and _windup <= 0.42


func is_unblockable_now() -> bool:
	return archetype == "miniboss" and _windup > 0.0 and _windup <= 0.46


func get_telegraph_direction() -> Vector2:
	return _facing


func on_parried(_by: Node2D) -> void:
	apply_stun(1.4)


func _physics_process(delta: float) -> void:
	_anim_t += delta * 6.0
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)

	_knockback = _knockback.move_toward(Vector2.ZERO, 520.0 * delta)

	var target := _find_nearest_party()
	if _stun_timer > 0.0 or target == null:
		velocity = _knockback
		move_and_slide()
		_update_visual()
		return

	var to_t := target.global_position - global_position
	var dist := to_t.length()
	if dist > 2.0:
		_facing = to_t.normalized()

	if _windup > 0.0:
		_windup -= delta
		velocity = _knockback * 0.4
		if _windup <= 0.0:
			_execute_attack(target)
	elif dist <= aggro_range:
		if archetype == "pyromancer":
			if dist < 56.0:
				velocity = (-_facing * move_spd * 1.1) + _knockback
			elif dist > 120.0:
				velocity = (_facing * move_spd) + _knockback
			else:
				velocity = _knockback
			if _attack_cd <= 0.0 and dist <= 155.0:
				_windup = 0.48
				_attack_cd = 2.1
		else:
			var reach := 34.0 if archetype == "miniboss" else 22.0
			if dist > reach:
				velocity = (_facing * move_spd) + _knockback
			else:
				velocity = _knockback
			if _attack_cd <= 0.0 and dist <= reach + 6.0:
				_windup = 0.52 if archetype == "miniboss" else 0.38
				_attack_cd = 1.65 if archetype == "miniboss" else 1.35
	else:
		velocity = _knockback

	move_and_slide()
	_update_visual()


func _execute_attack(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var world := get_parent()
	if archetype == "pyromancer":
		SfxPlayer.play(self, "skill", 0.08, -2.0)
		var proj := EnemyProjScene.instantiate()
		proj.global_position = global_position + _facing * 8.0
		proj.direction = (target.global_position - global_position).normalized()
		proj.damage = 16
		proj.speed = 135.0
		proj.shooter = self
		if world != null:
			world.add_child(proj)
		CombatVfx.spawn_ring(world, global_position + _facing * 8.0, Color(1.75, 0.85, 0.32, 0.9), 4.0, 16.0, 0.16)
	elif archetype == "miniboss":
		SfxPlayer.play(self, "boss_slam", 0.05)
		CombatVfx.spawn_ring(world, global_position, Color(1.75, 0.65, 0.25, 0.95), 8.0, 56.0, 0.24)
		for node in get_tree().get_nodes_in_group("party"):
			var p := node as Node2D
			if p != null and is_instance_valid(p) and global_position.distance_to(p.global_position) <= 46.0:
				var hb := p.get_node_or_null("HurtboxComponent")
				if hb != null and hb.has_method("receive_hit"):
					hb.receive_hit(24, (p.global_position - global_position).normalized() * 195.0, self)
	else:
		SfxPlayer.play(self, "slash", 0.08)
		if global_position.distance_to(target.global_position) <= 30.0:
			var hb := target.get_node_or_null("HurtboxComponent")
			if hb != null and hb.has_method("receive_hit"):
				hb.receive_hit(14, _facing * 135.0, self)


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
		_sprite.self_modulate = Color(1.65, 0.78, 0.55, 1.0)
	elif _stun_timer > 0.0:
		_sprite.self_modulate = Color(0.65, 0.75, 1.0, 1.0)
	else:
		_sprite.self_modulate = Color.WHITE
	if absf(_facing.x) > 0.1:
		_sprite.flip_h = _facing.x < 0.0
	_sprite.position.y = -4.0 - (absf(sin(_anim_t)) * 1.4 if velocity.length() > 10.0 else 0.0)


func _on_hurt(amount: int, kb: Vector2, _src: Node2D) -> void:
	_knockback = kb * (0.45 if archetype == "miniboss" else 0.85)
	_flash_timer = 0.12
	CombatVfx.spawn_popup(get_parent(), global_position, "-%d" % amount, Color(1.0, 0.88, 0.52, 1.0))


func _on_hp_changed(cur: int, mx: int) -> void:
	if _hp_fill != null and mx > 0:
		var bw := 24.0 if archetype == "miniboss" else 14.0
		_hp_fill.size.x = bw * clampf(float(cur) / float(mx), 0.0, 1.0)


func _on_died() -> void:
	CombatVfx.spawn_ring(get_parent(), global_position, Color(1.4, 0.65, 0.35, 0.85), 6.0, 28.0, 0.24)
	queue_free()
