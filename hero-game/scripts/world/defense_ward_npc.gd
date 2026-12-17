extends CharacterBody2D

# Protected NPC for Dungeon Defense rooms ("Protect the Ward" multi-wave siege).
# Joins the "party" group so dungeon monsters automatically target and surround them,
# and healer companions (like Solis) can heal them.
# Reacts dynamically to nearby foes by cowering, stepping back inside their sanctuary,
# and calling out to the Hero on the right-side parchment dialogue card.

signal ward_died()
signal ward_hp_changed(current_hp: int, max_hp: int)

const HealthComponentScript = preload("res://scripts/components/health_component.gd")
const HurtboxComponentScript = preload("res://scripts/components/hurtbox_component.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var ward_name: String = "PILGRIM ELDEN"
var texture_path: String = "res://assets/textures/npc_merchant.png"
var max_ward_hp: int = 180

var _health: Node = null
var _hurtbox: Area2D = null
var _sprite: Sprite2D = null
var _overhead_ui: Node2D = null
var _anim_t: float = 0.0
var _hit_flash_t: float = 0.0
var _is_safe: bool = false
var _is_fallen: bool = false
var _is_cowering: bool = false
var _anchor_pos: Vector2 = Vector2.ZERO
var _callout_cooldown: float = 1.6
var _greeted_wave: bool = false
var _low_hp_called: bool = false
var _cower_flinch_t: float = 0.0


func _ready() -> void:
	z_index = 0
	collision_layer = 2
	collision_mask = 1
	add_to_group("party")
	add_to_group("defense_ward")
	_anchor_pos = global_position

	var body_col := CollisionShape2D.new()
	var cshape := CircleShape2D.new()
	cshape.radius = 6.0
	body_col.shape = cshape
	add_child(body_col)

	_health = Node.new()
	_health.name = "HealthComponent"
	_health.set_script(HealthComponentScript)
	_health.max_hp = max_ward_hp
	add_child(_health)

	_hurtbox = Area2D.new()
	_hurtbox.name = "HurtboxComponent"
	_hurtbox.set_script(HurtboxComponentScript)
	_hurtbox.collision_layer = 2
	_hurtbox.collision_mask = 0
	_hurtbox.invincibility_duration = 0.45
	_hurtbox.health_component = _health
	var hcol := CollisionShape2D.new()
	var hshape := RectangleShape2D.new()
	hshape.size = Vector2(14.0, 16.0)
	hcol.shape = hshape
	hcol.position = Vector2(0.0, -5.0)
	_hurtbox.add_child(hcol)
	add_child(_hurtbox)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0.0, -10.0)
	TextureLoader.ensure_texture(_sprite, texture_path)
	add_child(_sprite)

	WorldShadow.attach(self, 6.0, 2.5, 0.9)

	_overhead_ui = Node2D.new()
	_overhead_ui.name = "OverheadUi"
	_overhead_ui.z_index = 26
	_overhead_ui.material = UiTheme.get_unshaded_material()
	_overhead_ui.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_overhead_ui.draw.connect(_on_overhead_ui_draw)
	add_child(_overhead_ui)

	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_anim_t += delta * 3.2
	if _hit_flash_t > 0.0:
		_hit_flash_t = maxf(0.0, _hit_flash_t - delta)
	if _cower_flinch_t > 0.0:
		_cower_flinch_t = maxf(0.0, _cower_flinch_t - delta)
	if _callout_cooldown > 0.0:
		_callout_cooldown = maxf(0.0, _callout_cooldown - delta)

	_is_cowering = false
	if not _is_fallen and not _is_safe:
		var nearest_enemy: Node2D = _find_nearest_threat(92.0)
		if not _greeted_wave and _callout_cooldown <= 0.0:
			_greeted_wave = true
			_say_callout(_pick_intro_line(), true)
		if nearest_enemy != null:
			_is_cowering = true
			var away: Vector2 = global_position - nearest_enemy.global_position
			var dist: float = away.length()
			if dist > 0.1:
				var away_dir: Vector2 = away / dist
				if _sprite != null and absf(away_dir.x) > 0.15:
					_sprite.flip_h = away_dir.x < 0.0
				# Shuffle backward away from attacker while staying within the sanctuary leash
				var desired: Vector2 = global_position + away_dir * 26.0
				var from_anchor: Vector2 = desired - _anchor_pos
				if from_anchor.length() > 24.0:
					desired = _anchor_pos + from_anchor.normalized() * 24.0
				var to_des: Vector2 = desired - global_position
				if to_des.length() > 2.0 and dist < 68.0:
					velocity = to_des.normalized() * 26.0
				else:
					velocity = Vector2.ZERO
			else:
				velocity = Vector2.ZERO
			if _callout_cooldown <= 0.0:
				_say_callout(_pick_threat_line())
		else:
			# Drift gently back toward sanctuary center when foes are far
			var back_v: Vector2 = _anchor_pos - global_position
			velocity = back_v.normalized() * 18.0 if back_v.length() > 6.0 else Vector2.ZERO
	else:
		velocity = Vector2.ZERO

	move_and_slide()

	if _sprite != null:
		if _is_fallen:
			_sprite.modulate = Color(0.45, 0.42, 0.48, 0.72)
			_sprite.rotation = PI * 0.48
			_sprite.scale = Vector2.ONE
			_sprite.position = Vector2(0.0, -4.0)
		elif _hit_flash_t > 0.0:
			_sprite.modulate = Color(2.2, 0.75, 0.75, 1.0)
			_sprite.scale = Vector2(1.12, 0.84)
			_sprite.position = Vector2(randf_range(-1.5, 1.5), -8.0)
		elif _is_cowering or _cower_flinch_t > 0.0:
			_sprite.modulate = Color.WHITE
			var shiver_x: float = sin(_anim_t * 14.0) * 1.1
			var crouch_bob: float = absf(sin(_anim_t * 4.5)) * 0.6
			_sprite.scale = Vector2(1.06, 0.86)
			_sprite.rotation = sin(_anim_t * 11.0) * 0.07
			_sprite.position = Vector2(shiver_x, -8.2 + crouch_bob)
		else:
			_sprite.modulate = Color.WHITE
			_sprite.scale = Vector2.ONE
			_sprite.rotation = 0.0
			_sprite.position = Vector2(0.0, -10.0 + sin(_anim_t) * 0.8)
	queue_redraw()
	if _overhead_ui != null:
		_overhead_ui.queue_redraw()


func _find_nearest_threat(max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = max_dist
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Node2D
		if e == null or not is_instance_valid(e) or not e.visible:
			continue
		var hc := e.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_dead") and hc.is_dead():
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _say_callout(text: String, force: bool = false) -> void:
	if not force and _callout_cooldown > 0.0:
		return
	_callout_cooldown = randf_range(5.2, 8.0)
	var root: Node = get_tree().current_scene if get_tree() != null else null
	var hud: Node = root.get_node_or_null("Hud") if root != null else null
	if hud != null and hud.has_method("show_npc_callout"):
		var p_tex: Texture2D = _sprite.texture if _sprite != null else null
		var tint := Color(0.32, 0.78, 0.92, 1.0) if not _is_safe else Color(0.36, 0.86, 0.56, 1.0)
		hud.call("show_npc_callout", ward_name, p_tex, text, tint)


func _pick_intro_line() -> String:
	var lines: Array[String] = [
		"Over here! Don't let them surround me!",
		"Traveler, please—they're closing in!",
		"I'm cornered! Stay close to the circle!",
	]
	return lines[randi() % lines.size()]


func _pick_threat_line() -> String:
	var lines: Array[String] = [
		"Stay back! Someone help me!",
		"They're right on top of me!",
		"Over here—watch my flank!",
		"I can't fight them off myself!",
	]
	return lines[randi() % lines.size()]


func _pick_hurt_line() -> String:
	var lines: Array[String] = [
		"Agh! Get them off me!",
		"Gah—help! I'm hit!",
		"Please, draw their blade away!",
	]
	return lines[randi() % lines.size()]


func _on_hurt(amount: int, _knockback: Vector2, _source: Node2D) -> void:
	if _is_safe or _is_fallen:
		return
	_hit_flash_t = 0.16
	_cower_flinch_t = 0.90
	SfxPlayer.play(self, "hit", 0.08)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -14.0), "-%d" % amount, Color(1.0, 0.42, 0.36, 1.0))
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(1.0, 0.55, 0.42, 0.95), 6, PI, 18.0, 44.0)
	if not _low_hp_called and get_hp_ratio() <= 0.40:
		_low_hp_called = true
		_say_callout("I'm barely standing—please, help!", true)
	else:
		_say_callout(_pick_hurt_line())


func _on_health_changed(cur_hp: int, m_hp: int) -> void:
	ward_hp_changed.emit(cur_hp, m_hp)


func _on_died() -> void:
	if _is_fallen:
		return
	_is_fallen = true
	if is_in_group("party"):
		remove_from_group("party")
	if _hurtbox != null:
		_hurtbox.is_invincible = true
	SfxPlayer.play(self, "boss_slam", 0.05)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.95, 0.28, 0.28, 0.92), 6.0, 32.0, 0.34)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -16.0), "WARD FALLEN!", Color(1.0, 0.32, 0.32, 1.0))
	_say_callout("No... I couldn't hold on...", true)
	ward_died.emit()


func set_victory_safe() -> void:
	_is_safe = true
	_is_cowering = false
	if is_in_group("party"):
		remove_from_group("party")
	if _hurtbox != null:
		_hurtbox.is_invincible = true
	if not _is_fallen:
		CombatVfx.spawn_ring(get_parent(), global_position, Color(0.42, 1.0, 0.72, 0.94), 8.0, 44.0, 0.38)
		CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -18.0), "SAVED! TAKE THIS!", Color(0.55, 1.0, 0.74, 1.0))
		_say_callout("You saved me! Thank the Light!", true)


func get_hp_ratio() -> float:
	if _health == null or int(_health.max_hp) <= 0:
		return 0.0
	return clampf(float(_health.current_hp) / float(_health.max_hp), 0.0, 1.0)


func is_ward_alive() -> bool:
	return not _is_fallen and _health != null and not _health.is_dead()


func _draw() -> void:
	# Protective sanctuary circle on the ground beneath the ward
	var pulse: float = 0.65 + 0.35 * sin(_anim_t * 1.4)
	var ring_col: Color = Color(0.35, 0.88, 1.0, 0.34 * pulse)
	if _is_fallen:
		ring_col = Color(0.65, 0.22, 0.22, 0.24)
	elif _is_safe:
		ring_col = Color(0.42, 0.98, 0.66, 0.42 * pulse)
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 2.0), 23.0, 13.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.14), 2.0, ring_col)
	for s_off in [Vector2(-21.0, 2.0), Vector2(21.0, 2.0), Vector2(0.0, -10.0), Vector2(0.0, 14.0)]:
		draw_rect(Rect2(s_off - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(ring_col.r, ring_col.g, ring_col.b, 0.92))


func _on_overhead_ui_draw() -> void:
	if _is_fallen or _overhead_ui == null:
		return
	var fnt: Font = UiTheme.get_pixel_font()
	var title_txt: String = "SAVED" if _is_safe else ward_name
	var title_col: Color = Color(0.55, 1.0, 0.72, 1.0) if _is_safe else Color(0.76, 0.96, 1.0, 0.92)
	_overhead_ui.draw_string(fnt, Vector2(-48.0, -29.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, 96, 5, Color(0.04, 0.03, 0.06, 0.96))
	_overhead_ui.draw_string(fnt, Vector2(-48.0, -30.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, 96, 5, title_col)
