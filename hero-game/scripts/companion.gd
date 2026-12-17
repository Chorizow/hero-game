extends CharacterBody2D
class_name Companion

signal downed_state_changed(is_down: bool)

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const VocationData = preload("res://scripts/data/vocation_data.gd")
const ItemData = preload("res://scripts/data/item_data.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PartyProjectileScene = preload("res://scenes/projectiles/party_projectile.tscn")
const AppearanceData = preload("res://scripts/data/appearance_data.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

enum CommandMode {
	GO,
	COME,
	HELP,
}

enum State {
	FOLLOW,
	ENGAGE,
	ATTACK,
	DODGE,
	RECOVER,
	DOWN,
}

@export_group("Identity")
@export var slot_index: int = 0
@export var member_name: String = "Aegis"
@export var vocation_id: String = "fighter"
@export var is_permanent: bool = true

@export_group("Movement")
@export var move_speed: float = 88.0
@export var follow_offset: Vector2 = Vector2(22, -18)
@export var follow_stop_distance: float = 10.0
@export var knockback_decay: float = 700.0

@export_group("Tactics & Combat")
@export var go_engage_range: float = 270.0
@export var help_guard_range: float = 90.0
@export var attack_range: float = 28.0
@export var preferred_range: float = 24.0
@export var attack_duration: float = 0.13
@export var recover_duration: float = 0.45
@export var revive_range: float = 36.0
@export var revive_hold_duration: float = 3.0
@export var heal_amount: int = 28
@export var heal_cooldown: float = 6.5
var _room_clear_regen_active: bool = false
var _room_clear_regen_acc: float = 0.0

@export_group("Telegraph Dodge")
@export var dodge_speed: float = 215.0
@export var dodge_duration: float = 0.16
@export var dodge_cooldown: float = 1.6
@export var dodge_threat_range: float = 52.0

const COLOR_NORMAL := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_COME := Color(0.75, 0.95, 1.0, 1.0)
const COLOR_HELP := Color(0.72, 1.0, 0.78, 1.0)
const COLOR_DODGE := Color(0.55, 0.95, 1.0, 0.72)
const COLOR_FLASH := Color(2.4, 2.4, 2.4, 1.0)
const COLOR_DOWN := Color(0.45, 0.5, 0.5, 0.45)

var command_mode: CommandMode = CommandMode.GO
var state: State = State.FOLLOW
var facing_direction: Vector2 = Vector2.RIGHT

var _is_ranged: bool = false
var _can_heal: bool = false
var _attack_damage: int = 18
var _attack_knockback: float = 100.0
var _slash_color: Color = Color(0.62, 0.98, 0.86, 0.85)
var _vocation_label: String = "FGTR"

var _state_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _heal_cooldown_timer: float = 0.0
var _attack_direction: Vector2 = Vector2.RIGHT
var _dodge_direction: Vector2 = Vector2.RIGHT
var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _revive_hold_time: float = 0.0
var _revive_bar_bg: ColorRect = null
var _revive_bar_fill: ColorRect = null

var _name_label: Label = null
var _chatter_panel: PanelContainer = null
var _chatter_lbl: Label = null
var _chatter_timer: float = 0.0
var _chatter_cooldown: float = 5.0
var _explore_target: Vector2 = Vector2.ZERO
var _has_explore_target: bool = false
var _explore_pause_timer: float = 0.0
var _explore_retarget_timer: float = 0.0

@onready var _visual: Sprite2D = $Visual
@onready var _facing_indicator: ColorRect = $FacingIndicator
@onready var _hp_bg: ColorRect = $HpBarBg
@onready var _hp_fill: ColorRect = $HpBarBg/HpBarFill
@onready var _revive_prompt: Label = $RevivePrompt
@onready var _body_collision: CollisionShape2D = $CollisionShape2D
@onready var _attack_pivot: Node2D = $AttackPivot
@onready var _slash_visual: ColorRect = $AttackPivot/SlashVisual
@onready var _weapon_hitbox: Area2D = $AttackPivot/WeaponHitbox
@onready var _hurtbox: Area2D = $HurtboxComponent
@onready var _health: Node = $HealthComponent


func _ready() -> void:
	add_to_group("interactable")
	_slash_visual.visible = false
	_revive_prompt.visible = false
	_setup_overhead_ui()
	_weapon_hitbox.owner_node = self
	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	apply_vocation(vocation_id)
	WorldShadow.attach(self, 5.5, 2.6, 7.0)
	_update_visuals()


func _setup_overhead_ui() -> void:
	if _hp_bg != null:
		_hp_bg.position = Vector2(-10.0, -23.0)
		_hp_bg.size = Vector2(20.0, 3.0)
		_hp_bg.color = Color(0.06, 0.07, 0.10, 0.90)
		_hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_bg.z_index = 20
	if _hp_fill != null:
		_hp_fill.position = Vector2(1.0, 1.0)
		_hp_fill.size = Vector2(18.0, 1.0)
		_hp_fill.color = Color(0.32, 0.88, 0.96, 1.0) if is_permanent else Color(0.46, 0.92, 0.56, 1.0)
		_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var unshaded := UiTheme.get_unshaded_material()
	if _revive_prompt != null:
		_revive_prompt.material = unshaded
		_revive_prompt.z_index = 48
		_revive_prompt.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 1.0))
		_revive_prompt.add_theme_constant_override("shadow_offset_x", 1)
		_revive_prompt.add_theme_constant_override("shadow_offset_y", 1)
		UiTheme.apply_to_control(_revive_prompt)

	var name_tag: Dictionary = UiTheme.create_world_tag(self, member_name, -36.0, Color(0.92, 0.96, 1.0, 1.0), false, 44)
	_name_label = name_tag["label"] as Label

	_chatter_panel = PanelContainer.new()
	_chatter_panel.position = Vector2(-58.0, -54.0)
	_chatter_panel.custom_minimum_size = Vector2(116.0, 14.0)
	_chatter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chatter_panel.z_index = 46
	_chatter_panel.material = unshaded
	_chatter_panel.visible = false
	_chatter_panel.add_theme_stylebox_override("panel", UiTheme.get_parchment_dialog_style())
	_chatter_lbl = Label.new()
	_chatter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chatter_lbl.add_theme_font_size_override("font_size", 5)
	_chatter_lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.08, 1.0))
	_chatter_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chatter_lbl.material = unshaded
	UiTheme.apply_to_control(_chatter_lbl)
	_chatter_panel.add_child(_chatter_lbl)
	add_child(_chatter_panel)

	_revive_bar_bg = ColorRect.new()
	_revive_bar_bg.position = Vector2(-13.0, -30.0)
	_revive_bar_bg.size = Vector2(26.0, 4.0)
	_revive_bar_bg.color = Color(0.06, 0.05, 0.08, 0.94)
	_revive_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_revive_bar_bg.z_index = 26
	_revive_bar_bg.visible = false
	add_child(_revive_bar_bg)
	_revive_bar_fill = ColorRect.new()
	_revive_bar_fill.position = Vector2(1.0, 1.0)
	_revive_bar_fill.size = Vector2(0.0, 2.0)
	_revive_bar_fill.color = Color(0.42, 0.98, 0.66, 1.0)
	_revive_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_revive_bar_bg.add_child(_revive_bar_fill)


func configure(p_slot: int, p_name: String, p_vocation: String, p_permanent: bool) -> void:
	slot_index = p_slot
	member_name = p_name
	vocation_id = p_vocation
	is_permanent = p_permanent
	if _name_label != null:
		_name_label.text = member_name
	if _hp_fill != null:
		_hp_fill.color = Color(0.32, 0.88, 0.96, 1.0) if is_permanent else Color(0.46, 0.92, 0.56, 1.0)
	if is_node_ready():
		apply_vocation(vocation_id)


func apply_vocation(p_vocation: String) -> void:
	vocation_id = p_vocation
	var cfg: Dictionary = VocationData.get_vocation(vocation_id)
	_vocation_label = cfg["label"]
	move_speed = cfg["move_speed"]
	attack_range = cfg["attack_range"]
	preferred_range = cfg["preferred_range"]
	recover_duration = cfg["attack_cooldown"]
	dodge_cooldown = cfg["dodge_cooldown"]
	_is_ranged = cfg["is_ranged"]
	_can_heal = cfg["can_heal"]
	_attack_damage = cfg["damage"]
	_attack_knockback = cfg["knockback"]
	_slash_color = cfg["slash_color"]
	follow_offset = cfg["formation_offset"] + Vector2(0.0, float(slot_index) * 4.0)

	if _weapon_hitbox != null:
		_weapon_hitbox.damage = _attack_damage
		_weapon_hitbox.knockback_force = _attack_knockback
	if _slash_visual != null:
		_slash_visual.color = _slash_color
	if _visual != null:
		var applied_custom := false
		if is_permanent and not SaveManager.current_data.is_empty():
			var pa_v: Variant = SaveManager.current_data.get("partner_appearance", {})
			if typeof(pa_v) == TYPE_DICTIONARY and not (pa_v as Dictionary).is_empty():
				var ctex := AppearanceData.build_character_sheet(pa_v as Dictionary)
				if ctex != null:
					_visual.texture = ctex
					_visual.hframes = 4
					_visual.vframes = 3
					_visual.frame_coords = Vector2i(0, 0)
					applied_custom = true
		if not applied_custom:
			_visual.texture = null
			var sheet_path := String(cfg["texture"]).replace(".png", "_sheet.png")
			var sheet_tex := TextureLoader.load_tex(sheet_path)
			if sheet_tex != null:
				_visual.texture = sheet_tex
				_visual.hframes = 4
				_visual.vframes = 3 if sheet_tex.get_height() >= 84 else 1
				_visual.frame_coords = Vector2i(0, 0)
			else:
				_visual.hframes = 1
				_visual.vframes = 1
				TextureLoader.ensure_texture(_visual, cfg["texture"])
		_visual.position = Vector2(0, -4)
	if _health != null:
		_health.max_hp = cfg["max_hp"]
		_health.reset_health()
		_on_health_changed(_health.current_hp, _health.max_hp)


func get_vocation_label() -> String:
	return _vocation_label


func set_command_mode(mode: CommandMode) -> void:
	command_mode = mode
	if mode == CommandMode.COME and state != State.DOWN and state != State.DODGE:
		_enter_state(State.FOLLOW)


func is_down() -> bool:
	return state == State.DOWN


func force_full_restore() -> void:
	_knockback_velocity = Vector2.ZERO
	_revive_hold_time = 0.0
	if _revive_bar_bg != null:
		_revive_bar_bg.visible = false
	_body_collision.set_deferred("disabled", false)
	_revive_prompt.visible = false
	var was_down := (state == State.DOWN)
	_health.reset_health()
	_enter_state(State.FOLLOW)
	if was_down:
		downed_state_changed.emit(false)


func can_interact() -> bool:
	return state == State.DOWN


func get_interact_radius() -> float:
	return revive_range


func interact() -> void:
	if state == State.DOWN:
		CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -10), "HOLD [E] 3s", Color(1.0, 0.90, 0.45, 1.0))


func _physics_process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	if _heal_cooldown_timer > 0.0:
		_heal_cooldown_timer = maxf(0.0, _heal_cooldown_timer - delta)
	if _chatter_cooldown > 0.0:
		_chatter_cooldown = maxf(0.0, _chatter_cooldown - delta)
	if _chatter_timer > 0.0:
		_chatter_timer -= delta
		if _chatter_timer <= 0.0 and _chatter_panel != null:
			_chatter_panel.visible = false

	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)

	var hero := _find_hero()

	if state == State.DOWN:
		velocity = Vector2.ZERO
		var in_revive_range: bool = hero != null and global_position.distance_to(hero.global_position) <= revive_range + 4.0
		if in_revive_range and Input.is_action_pressed("interact"):
			_revive_hold_time += delta
			var ratio_r: float = clampf(_revive_hold_time / maxf(0.1, revive_hold_duration), 0.0, 1.0)
			if _revive_bar_bg != null and _revive_bar_fill != null:
				_revive_bar_bg.visible = true
				_revive_bar_fill.size.x = 24.0 * ratio_r
			_revive_prompt.text = "REVIVE %.1fs" % maxf(0.0, revive_hold_duration - _revive_hold_time)
			_revive_prompt.visible = true
			if _revive_hold_time >= revive_hold_duration:
				_revive(0.65)
		else:
			_revive_hold_time = 0.0
			if _revive_bar_bg != null:
				_revive_bar_bg.visible = false
			_revive_prompt.text = "HOLD [E] 3s"
			_revive_prompt.visible = InteractFocus.is_focused_target(self)
		move_and_slide()
		_update_visuals()
		return

	_revive_hold_time = 0.0
	if _revive_bar_bg != null:
		_revive_bar_bg.visible = false
	_revive_prompt.visible = false

	# Telegraph dodge reflex
	if state != State.DODGE and _dodge_cooldown_timer <= 0.0:
		var dodge_dir := _check_telegraph_threat()
		if dodge_dir != Vector2.ZERO:
			_dodge_direction = dodge_dir
			_enter_state(State.DODGE)

	# Mage heals party proactively; any companion can emergency-heal in HELP mode
	if _heal_cooldown_timer <= 0.0 and (_can_heal or command_mode == CommandMode.HELP):
		_try_party_heal()

	var enemy := _select_target_enemy(hero)

	match state:
		State.FOLLOW:
			if enemy != null:
				_has_explore_target = false
				_enter_state(State.ENGAGE)
				if randf() < 0.25:
					say_chatter(_pick_combat_line())
			elif hero != null:
				_process_follow_or_explore(delta, hero)
			else:
				velocity = _knockback_velocity

		State.ENGAGE:
			if enemy == null:
				_enter_state(State.FOLLOW)
				velocity = _knockback_velocity
			else:
				var to_enemy := enemy.global_position - global_position
				var dist := to_enemy.length()
				if dist > 0.001:
					facing_direction = to_enemy / dist

				if _is_ranged:
					if dist < 52.0:
						velocity = (-facing_direction * move_speed) + _knockback_velocity
					elif dist <= attack_range:
						_attack_direction = facing_direction
						_enter_state(State.ATTACK)
						velocity = _knockback_velocity
					else:
						velocity = (facing_direction * move_speed) + _knockback_velocity
				else:
					if dist <= attack_range:
						_attack_direction = facing_direction
						_enter_state(State.ATTACK)
						velocity = _knockback_velocity
					else:
						velocity = (facing_direction * move_speed) + _knockback_velocity

		State.ATTACK:
			velocity = _knockback_velocity
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_state(State.RECOVER)

		State.DODGE:
			velocity = _dodge_direction * dodge_speed
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_state(State.FOLLOW)

		State.RECOVER:
			velocity = _knockback_velocity
			_state_timer -= delta
			if _state_timer <= 0.0:
				if enemy != null:
					_enter_state(State.ENGAGE)
				else:
					_enter_state(State.FOLLOW)

	move_and_slide()
	_clamp_inside_hub_walls()
	_anim_time += delta * (10.0 if velocity.length() > 14.0 else 2.5)
	_update_visuals()


func _enter_state(new_state: State) -> void:
	if state == State.ATTACK:
		_slash_visual.visible = false
		_weapon_hitbox.deactivate()
	elif state == State.DODGE:
		_hurtbox.is_invincible = false

	state = new_state

	match state:
		State.ATTACK:
			_state_timer = attack_duration
			_attack_pivot.rotation = _attack_direction.angle()
			if _is_ranged:
				_fire_party_projectile()
			else:
				_slash_visual.visible = true
				_weapon_hitbox.activate()
				CombatVfx.spawn_sparks(get_parent(), global_position + _attack_direction * 12.0, _attack_direction, _slash_color, 4, 1.0, 18.0, 38.0)
		State.DODGE:
			_state_timer = dodge_duration
			_dodge_cooldown_timer = dodge_cooldown
			_hurtbox.is_invincible = true
			facing_direction = _dodge_direction
		State.RECOVER:
			_state_timer = recover_duration
		State.DOWN:
			_slash_visual.visible = false
			_weapon_hitbox.deactivate()
			_hurtbox.is_invincible = false


func _fire_party_projectile() -> void:
	if get_parent() == null:
		return
	var proj := PartyProjectileScene.instantiate()
	proj.global_position = global_position + (_attack_direction * 9.0)
	proj.direction = _attack_direction
	proj.damage = _attack_damage
	proj.knockback_force = _attack_knockback
	proj.shooter = self
	proj.tint = _slash_color
	get_parent().add_child(proj)


func _check_telegraph_threat() -> Vector2:
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not enemy.has_method("is_telegraphing") or not enemy.is_telegraphing():
			continue
		var dist := global_position.distance_to(enemy.global_position)
		if dist > dodge_threat_range:
			continue
		var attack_dir: Vector2 = enemy.get_telegraph_direction() if enemy.has_method("get_telegraph_direction") else (global_position - enemy.global_position).normalized()
		var to_me := (global_position - enemy.global_position).normalized()
		if to_me.dot(attack_dir) > 0.35:
			var perp := Vector2(-attack_dir.y, attack_dir.x)
			if randf() < 0.5:
				perp = -perp
			return perp.normalized()
	return Vector2.ZERO


func _try_party_heal() -> void:
	var lowest_node: Node2D = null
	var lowest_hc: Node = null
	var lowest_ratio: float = 0.78

	for node in get_tree().get_nodes_in_group("party"):
		var body := node as Node2D
		if body == null or not is_instance_valid(body):
			continue
		var hc := body.get_node_or_null("HealthComponent")
		if hc == null or hc.is_dead() or hc.max_hp <= 0:
			continue
		var ratio := float(hc.current_hp) / float(hc.max_hp)
		if ratio < lowest_ratio:
			lowest_ratio = ratio
			lowest_node = body
			lowest_hc = hc

	if lowest_node != null and lowest_hc != null:
		var amount := heal_amount if _can_heal else 20
		lowest_hc.heal(amount)
		_heal_cooldown_timer = heal_cooldown if _can_heal else 9.0
		CombatVfx.spawn_ring(get_parent(), lowest_node.global_position, Color(0.35, 1.0, 0.55, 0.75), 6.0, 26.0, 0.25)
		CombatVfx.spawn_popup(get_parent(), lowest_node.global_position, "+%d HP" % amount, Color(0.35, 1.0, 0.55, 1.0))


func _select_target_enemy(hero: Node2D) -> Node2D:
	if command_mode == CommandMode.COME:
		return null

	var enemies := get_tree().get_nodes_in_group("enemy")
	var best: Node2D = null
	var best_dist_sq := INF
	var origin := hero.global_position if (command_mode == CommandMode.HELP and hero != null) else global_position
	var max_range := help_guard_range if command_mode == CommandMode.HELP else go_engage_range
	var max_range_sq := max_range * max_range

	for node in enemies:
		var body := node as Node2D
		if body == null or not is_instance_valid(body):
			continue
		if body.is_in_group("training_dummy"):
			continue
		var hc := body.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_dead") and hc.is_dead():
			continue
		var dist_sq := origin.distance_squared_to(body.global_position)
		if dist_sq <= max_range_sq and dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best = body
	return best


func _try_manual_revive() -> void:
	var hero := _find_hero()
	if hero == null or global_position.distance_to(hero.global_position) > revive_range:
		return
	_revive(0.65)


func _revive(hp_ratio: float) -> void:
	if state != State.DOWN:
		return
	_knockback_velocity = Vector2.ZERO
	_revive_hold_time = 0.0
	if _revive_bar_bg != null:
		_revive_bar_bg.visible = false
	_health.current_hp = maxi(1, int(roundf(float(_health.max_hp) * hp_ratio)))
	_health.health_changed.emit(_health.current_hp, _health.max_hp)
	_body_collision.set_deferred("disabled", false)
	_revive_prompt.visible = false
	_enter_state(State.FOLLOW)
	downed_state_changed.emit(false)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.45, 1.0, 0.72, 0.8), 6.0, 28.0, 0.24)
	CombatVfx.spawn_popup(get_parent(), global_position, "REVIVED!", Color(0.45, 1.0, 0.72, 1.0))


func _find_hero() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as Node2D


func modify_incoming_damage(amount: int) -> int:
	return maxi(1, int(roundf(float(amount) * 0.85)))


func _on_hurt(amount: int, knockback: Vector2, _source: Node2D) -> void:
	_knockback_velocity = knockback
	_hit_flash_timer = 0.1
	CombatVfx.spawn_popup(get_parent(), global_position, "-%d" % amount, Color(1.0, 0.45, 0.35, 1.0))


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if _hp_fill != null and max_hp > 0:
		var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_hp_fill.size.x = 18.0 * ratio


func _on_died() -> void:
	_enter_state(State.DOWN)
	_body_collision.set_deferred("disabled", true)
	downed_state_changed.emit(true)
	CombatVfx.spawn_popup(get_parent(), global_position, "DOWN!", Color(1.0, 0.35, 0.35, 1.0))


func _update_visuals() -> void:
	var dir := _attack_direction if state == State.ATTACK else facing_direction
	if _visual != null:
		if _hit_flash_timer > 0.0:
			_visual.self_modulate = COLOR_FLASH
		elif state == State.DOWN:
			_visual.self_modulate = COLOR_DOWN
		elif state == State.DODGE:
			_visual.self_modulate = COLOR_DODGE
		elif command_mode == CommandMode.COME:
			_visual.self_modulate = COLOR_COME
		elif command_mode == CommandMode.HELP:
			_visual.self_modulate = COLOR_HELP
		else:
			_visual.self_modulate = COLOR_NORMAL
		var anim_frame := 0
		var spd_c := velocity.length()
		if state == State.DOWN:
			anim_frame = 0
		elif spd_c > 14.0:
			var step_idx := int(floor(_anim_time * 1.1)) % 4
			anim_frame = 1 if step_idx == 1 else (3 if step_idx == 3 else 0)
		else:
			anim_frame = 2 if sin(_anim_time * 0.85) > 0.15 else 0

		var dir_row := 0
		var face_flip := false
		if absf(dir.x) > absf(dir.y) * 0.85:
			dir_row = 1
			face_flip = (dir.x < 0.0)
		elif dir.y < 0.0:
			dir_row = 2
			face_flip = false
		else:
			dir_row = 0
			face_flip = false

		if _visual.hframes == 4 and _visual.vframes == 3:
			_visual.frame_coords = Vector2i(anim_frame, dir_row)
			_visual.flip_h = face_flip
		elif _visual.hframes == 4:
			_visual.frame = anim_frame
			if absf(dir.x) > 0.1:
				_visual.flip_h = dir.x < 0.0
		if state != State.DOWN:
			if spd_c > 14.0:
				var sw := sin(_anim_time * 1.1)
				_visual.position.y = -4.0 - absf(sw) * 1.6
				_visual.rotation = sw * 0.055
				_visual.scale = Vector2(1.0 - absf(sw) * 0.02, 1.0 + absf(sw) * 0.04)
			else:
				var br := sin(_anim_time * 0.85) * 0.028
				_visual.position.y = -4.0
				_visual.rotation = sin(_anim_time * 0.5) * 0.015
				_visual.scale = Vector2(1.0 - br * 0.35, 1.0 + br)
		else:
			_visual.rotation = 0.0
			_visual.scale = Vector2.ONE
	if _facing_indicator != null:
		var offset := dir * 6.0
		_facing_indicator.position = offset - (_facing_indicator.size * 0.5)


func apply_custom_appearance(app: Dictionary) -> void:
	if not is_permanent or _visual == null or app.is_empty():
		return
	var ctex := AppearanceData.build_character_sheet(app)
	if ctex != null:
		_visual.texture = ctex
		_visual.hframes = 4
		_visual.vframes = 3


func apply_custom_equipment(inv: Node) -> void:
	if not is_permanent or inv == null:
		return
	var wid: String = inv.get_equipped_weapon_id(false)
	var wcfg: Dictionary = ItemData.get_item(wid)
	if not wcfg.is_empty():
		var st: String = String(wcfg.get("style", "melee_1h"))
		_is_ranged = st in ["bow", "crossbow", "staff", "wand"]
		_attack_damage = maxi(10, int(roundf(float(wcfg.get("damage", 20)) * 0.85)))
		_attack_knockback = float(wcfg.get("knockback", 110.0))
		attack_range = 135.0 if _is_ranged else clampf(float(wcfg.get("reach", 28.0)) + 4.0, 24.0, 48.0)
		recover_duration = clampf(0.52 / maxf(0.4, float(wcfg.get("speed_mult", 1.0))), 0.24, 0.95)
		if _weapon_hitbox != null:
			_weapon_hitbox.damage = _attack_damage
			_weapon_hitbox.knockback_force = _attack_knockback
	var arm: Dictionary = inv.get_armor_totals(false)
	if _health != null:
		var base_voc_hp: int = int(VocationData.get_vocation(vocation_id).get("max_hp", 165))
		var new_max: int = base_voc_hp + int(arm.get("armor", 0)) * 3
		var cur_max := int(_health.max_hp)
		if cur_max != new_max:
			var diff := new_max - cur_max
			_health.max_hp = new_max
			_health.current_hp = clampi(int(_health.current_hp) + maxi(0, diff), 1, new_max)
			_health.health_changed.emit(_health.current_hp, _health.max_hp)


func _process_follow_or_explore(delta: float, hero: Node2D) -> void:
	if command_mode == CommandMode.COME:
		_has_explore_target = false
		var anchor := hero.global_position + follow_offset
		var to_anchor := anchor - global_position
		var dist := to_anchor.length()
		if dist > follow_stop_distance:
			facing_direction = to_anchor / dist
			velocity = (facing_direction * move_speed) + _knockback_velocity
		else:
			velocity = _knockback_velocity
		return

	var dist_to_hero := global_position.distance_to(hero.global_position)
	if dist_to_hero > 125.0:
		_has_explore_target = false
		var anchor := hero.global_position + follow_offset
		var to_anchor := anchor - global_position
		var dist := to_anchor.length()
		if dist > 4.0:
			facing_direction = to_anchor / dist
			velocity = (facing_direction * move_speed) + _knockback_velocity
		else:
			velocity = _knockback_velocity
		return

	if _explore_pause_timer > 0.0:
		_explore_pause_timer -= delta
		velocity = _knockback_velocity
		return

	_explore_retarget_timer -= delta
	if not _has_explore_target or _explore_retarget_timer <= 0.0:
		_pick_explore_target(hero)

	var to_target := _explore_target - global_position
	var d := to_target.length()
	if d > 9.0:
		facing_direction = to_target / d
		velocity = (facing_direction * move_speed * 0.68) + _knockback_velocity
	else:
		_has_explore_target = false
		_explore_pause_timer = randf_range(1.8, 3.6)
		velocity = _knockback_velocity
		if randf() < 0.42:
			say_chatter(_pick_idle_line(hero))


func _pick_explore_target(hero: Node2D) -> void:
	# Check for nearby unopened chests to investigate (Dragon's Dogma 2 style)
	for node in get_tree().get_nodes_in_group("interactable"):
		var n2d := node as Node2D
		if n2d == null or not is_instance_valid(n2d):
			continue
		if "chest" in n2d.name.to_lower() and n2d.has_method("can_interact") and n2d.can_interact():
			if hero.global_position.distance_to(n2d.global_position) <= 115.0:
				_explore_target = n2d.global_position + Vector2(randf_range(-16.0, 16.0), randf_range(10.0, 18.0))
				_has_explore_target = true
				_explore_retarget_timer = randf_range(4.0, 6.0)
				if randf() < 0.65:
					say_chatter("Ooh, a chest over here!")
				return

	var ang := randf_range(0.0, TAU)
	var rad := randf_range(40.0, 102.0)
	_explore_target = hero.global_position + Vector2.from_angle(ang) * rad
	if _is_in_hub():
		_explore_target.x = clampf(_explore_target.x, -180.0, 180.0)
		_explore_target.y = clampf(_explore_target.y, -132.0, 132.0)
	_has_explore_target = true
	_explore_retarget_timer = randf_range(3.5, 6.2)


func _is_in_hub() -> bool:
	var world := get_parent()
	if world == null:
		return false
	var drm := world.get_node_or_null("DungeonRunManager")
	if drm != null and "is_in_run" in drm and bool(drm.is_in_run):
		return false
	return world.get_node_or_null("HavenSanctuaryWalls") != null


func _clamp_inside_hub_walls() -> void:
	if not _is_in_hub():
		return
	var cx: float = clampf(global_position.x, -184.0, 184.0)
	var cy: float = clampf(global_position.y, -136.0, 136.0)
	if cx != global_position.x or cy != global_position.y:
		global_position = Vector2(cx, cy)
		_has_explore_target = false


func say_chatter(text: String, force: bool = false) -> void:
	if state == State.DOWN:
		return
	if not force and _chatter_cooldown > 0.0:
		return
	_chatter_cooldown = randf_range(9.5, 17.0)
	if _chatter_panel != null:
		_chatter_panel.visible = false
	var world := get_parent()
	var hud := world.get_node_or_null("Hud") if world != null else null
	if hud != null and hud.has_method("show_companion_dialogue"):
		var p_tex: Texture2D = null
		if _visual != null and _visual.texture != null:
			var at := AtlasTexture.new()
			at.atlas = _visual.texture
			at.region = Rect2(0, 0, 28, 28)
			p_tex = at
		hud.show_companion_dialogue(member_name, p_tex, text, Color(0.68, 0.94, 1.0, 1.0))


func on_hero_parry() -> void:
	if state == State.DOWN or randf() > 0.55:
		return
	var cheers: Array[String] = [
		"Clean counter!",
		"Nice parry!",
		"What a riposte!",
		"Right on cue!",
	]
	say_chatter(cheers[randi() % cheers.size()], true)


func _pick_combat_line() -> String:
	var lines: Array[String] = [
		"Foes ahead!",
		"I've got your flank!",
		"Watch their swing!",
		"Let's take them!",
	]
	return lines[randi() % lines.size()]


func _pick_idle_line(hero: Node2D) -> String:
	var pos := hero.global_position
	if pos.x > 280.0:
		var ashen: Array[String] = [
			"Ash in my boots...",
			"Stay sharp out here.",
			"Smells like cinders.",
		]
		return ashen[randi() % ashen.size()]
	if pos.x < -240.0 and pos.y < -180.0:
		var crypt: Array[String] = [
			"Spooky down here...",
			"Hear those echoes?",
			"Keep torches close!",
		]
		return crypt[randi() % crypt.size()]
	match vocation_id:
		"ranger":
			var r_lines: Array[String] = ["Spotted tracks!", "Nice breeze today.", "Arrows ready!"]
			return r_lines[randi() % r_lines.size()]
		"mage":
			var m_lines: Array[String] = ["Mana feels calm.", "Pretty wildflowers!", "Need a heal soon?"]
			return m_lines[randi() % m_lines.size()]
		"rogue":
			var g_lines: Array[String] = ["Any hidden loot?", "Quiet... too quiet.", "Light on my feet!"]
			return g_lines[randi() % g_lines.size()]
		_:
			var f_lines: Array[String] = ["Lead the way!", "Shield's polished.", "Nice day to roam!"]
			return f_lines[randi() % f_lines.size()]


func start_room_clear_regen() -> void:
	if _health == null:
		return
	if state == State.DOWN:
		# Revive cleanly on room clear and regenerate to full
		state = State.FOLLOW
		downed_state_changed.emit(false)
		_health.current_hp = maxi(1, int(roundf(float(_health.max_hp) * 0.25)))
		_health.health_changed.emit(_health.current_hp, _health.max_hp)
	if _health.current_hp < _health.max_hp:
		_room_clear_regen_active = true
		_room_clear_regen_acc = 0.0


func _process_room_clear_regen(delta: float) -> void:
	if not _room_clear_regen_active or _health == null:
		return
	if state == State.DOWN or _health.current_hp >= _health.max_hp:
		_room_clear_regen_active = false
		return
	# Regenerate smoothly to 100% HP over ~2.2 seconds
	var rate: float = maxf(18.0, float(_health.max_hp) * 0.48)
	_room_clear_regen_acc += rate * delta
	var heal_now: int = int(_room_clear_regen_acc)
	if heal_now >= 1:
		_room_clear_regen_acc -= float(heal_now)
		_health.heal(heal_now)
		if _health.current_hp >= _health.max_hp:
			_room_clear_regen_active = false
