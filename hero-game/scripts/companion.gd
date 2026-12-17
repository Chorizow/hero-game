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
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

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
@export var go_engage_range: float = 210.0
@export var help_guard_range: float = 90.0
@export var attack_range: float = 28.0
@export var preferred_range: float = 24.0
@export var attack_duration: float = 0.13
@export var recover_duration: float = 1.85
@export var revive_range: float = 36.0
@export var revive_hold_duration: float = 3.0
@export var heal_amount: int = 16
@export var heal_cooldown: float = 11.5
var _room_clear_regen_active: bool = false
var _room_clear_regen_acc: float = 0.0

@export_group("Telegraph Dodge")
@export var dodge_speed: float = 215.0
@export var dodge_duration: float = 0.16
@export var dodge_cooldown: float = 1.8
@export var dodge_threat_range: float = 64.0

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
var _special_cooldown_timer: float = 2.0
var _shield_brace_timer: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_switch_timer: float = 1.8
var _attack_direction: Vector2 = Vector2.RIGHT
var _dodge_direction: Vector2 = Vector2.RIGHT
var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _revive_hold_time: float = 0.0
var _revive_progress: float = 0.0
var _revive_widget: Control = null

var _name_label: Label = null
var _chatter_panel: PanelContainer = null
var _chatter_lbl: Label = null
var _chatter_timer: float = 0.0
var _chatter_cooldown: float = 5.0
var _explore_target: Vector2 = Vector2.ZERO
var _has_explore_target: bool = false
var _explore_pause_timer: float = 0.0
var _explore_retarget_timer: float = 0.0
var _is_reviving_curse: bool = false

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
	_strafe_sign = -1.0 if (slot_index % 2 == 1) else 1.0
	_special_cooldown_timer = randf_range(5.0, 8.0)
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
	var name_root: Control = name_tag.get("root", null) as Control
	if name_root != null:
		name_root.visible = false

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

	_revive_widget = Control.new()
	_revive_widget.position = Vector2(-12.0, -40.0)
	_revive_widget.size = Vector2(24.0, 24.0)
	_revive_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_revive_widget.z_index = 49
	_revive_widget.material = unshaded
	_revive_widget.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_revive_widget.visible = false
	_revive_widget.draw.connect(_on_revive_widget_draw)
	add_child(_revive_widget)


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
	# Early companions are cautious, defensive, and deal light chip damage
	_attack_damage = maxi(2, int(roundf(float(cfg["damage"]) * 0.34)))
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
		_health.max_hp = int(cfg["max_hp"])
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
	_revive_progress = 0.0
	if _revive_widget != null:
		_revive_widget.visible = false
	_body_collision.set_deferred("disabled", false)
	_revive_prompt.visible = false
	var was_down := (state == State.DOWN)
	_health.reset_health()
	_enter_state(State.FOLLOW)
	if was_down:
		downed_state_changed.emit(false)
	_update_visuals()


func can_interact() -> bool:
	return state == State.DOWN


func get_interact_radius() -> float:
	return revive_range


func _on_revive_widget_draw() -> void:
	if _revive_widget == null:
		return
	var fill_col: Color = Color(0.42, 0.98, 0.66, 1.0).lerp(Color(1.0, 0.92, 0.48, 1.0), _revive_progress)
	var bg_col := Color(0.05, 0.04, 0.08, 0.86)
	var rim_col := Color(0.02, 0.02, 0.04, 0.96)
	var track_col := Color(0.32, 0.30, 0.38, 0.78)
	var sweep: float = TAU * _revive_progress
	for py in range(24):
		var dy: float = float(py) + 0.5 - 12.0
		for px in range(24):
			var dx: float = float(px) + 0.5 - 12.0
			var d: float = sqrt(dx * dx + dy * dy)
			if d > 11.4:
				continue
			var col: Color = bg_col
			if d > 10.3:
				col = rim_col
			elif d >= 7.8:
				col = track_col
				if _revive_progress > 0.001:
					var ang: float = atan2(dy, dx) + PI * 0.5
					if ang < 0.0:
						ang += TAU
					if ang <= sweep:
						col = fill_col
			_revive_widget.draw_rect(Rect2(float(px), float(py), 1.0, 1.0), col)
	var key_tex: Texture2D = UiTheme.get_keycap_texture("E")
	if key_tex != null:
		var ksz: Vector2 = key_tex.get_size()
		var kpos := Vector2(floorf(12.0 - ksz.x * 0.5), floorf(12.0 - ksz.y * 0.5))
		_revive_widget.draw_texture_rect(key_tex, Rect2(kpos, ksz), false)


func interact() -> void:
	pass


func _physics_process(delta: float) -> void:
	if _is_reviving_curse:
		velocity = Vector2.ZERO
		return
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	if _heal_cooldown_timer > 0.0:
		_heal_cooldown_timer = maxf(0.0, _heal_cooldown_timer - delta)
	if _special_cooldown_timer > 0.0:
		_special_cooldown_timer = maxf(0.0, _special_cooldown_timer - delta)
	if _shield_brace_timer > 0.0:
		_shield_brace_timer = maxf(0.0, _shield_brace_timer - delta)
	_strafe_switch_timer -= delta
	if _strafe_switch_timer <= 0.0:
		_strafe_switch_timer = randf_range(1.4, 2.8)
		_strafe_sign = -_strafe_sign
	if _chatter_cooldown > 0.0:
		_chatter_cooldown = maxf(0.0, _chatter_cooldown - delta)
	if _chatter_timer > 0.0:
		_chatter_timer -= delta
		if _chatter_timer <= 0.0 and _chatter_panel != null:
			_chatter_panel.visible = false

	_process_room_clear_regen(delta)
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)

	var hero := _find_hero()

	if state == State.DOWN:
		velocity = Vector2.ZERO
		var in_revive_range: bool = hero != null and global_position.distance_to(hero.global_position) <= revive_range + 4.0
		_revive_prompt.visible = false
		if in_revive_range and Input.is_action_pressed("interact"):
			_revive_hold_time += delta
			_revive_progress = clampf(_revive_hold_time / maxf(0.1, revive_hold_duration), 0.0, 1.0)
			if _revive_widget != null:
				_revive_widget.visible = true
				_revive_widget.queue_redraw()
			if _revive_hold_time >= revive_hold_duration:
				_revive(0.65)
		else:
			_revive_hold_time = 0.0
			_revive_progress = 0.0
			if _revive_widget != null:
				_revive_widget.visible = InteractFocus.is_focused_target(self) or in_revive_range
				if _revive_widget.visible:
					_revive_widget.queue_redraw()
		move_and_slide()
		_update_visuals()
		return

	_revive_hold_time = 0.0
	_revive_progress = 0.0
	if _revive_widget != null:
		_revive_widget.visible = false
	_revive_prompt.visible = false

	# Class-flavored telegraph reaction: Fighter braces shield; others evade/vault
	if state != State.DODGE and _dodge_cooldown_timer <= 0.0:
		var dodge_dir := _check_telegraph_threat()
		if dodge_dir != Vector2.ZERO:
			if vocation_id == "fighter" and _shield_brace_timer <= 0.0 and randf() < 0.85:
				_trigger_fighter_shield_brace()
			else:
				_dodge_direction = dodge_dir
				_enter_state(State.DODGE)

	# Mage heals party proactively (single or AoE sanctuary); any companion can emergency-heal in HELP mode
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
				_process_class_engage(enemy, hero)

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
			# Defensive spacing and circling between attacks for all classes
			if enemy != null and (vocation_id == "ranger" or vocation_id == "mage"):
				var away: Vector2 = (global_position - enemy.global_position).normalized()
				var perp: Vector2 = Vector2(-away.y, away.x) * _strafe_sign
				var dist_e: float = global_position.distance_to(enemy.global_position)
				var move_v: Vector2 = (away * 0.65 + perp * 0.75).normalized() if dist_e < 86.0 else perp
				velocity = (move_v * move_speed * 0.55) + _knockback_velocity
			elif enemy != null and vocation_id == "rogue":
				var away_r: Vector2 = (global_position - enemy.global_position).normalized()
				var perp_r: Vector2 = Vector2(-away_r.y, away_r.x) * _strafe_sign
				velocity = ((perp_r * 0.65 + away_r * 0.55).normalized() * move_speed * 0.65) + _knockback_velocity
			elif enemy != null and vocation_id == "fighter":
				var away_f: Vector2 = (global_position - enemy.global_position).normalized()
				var perp_f: Vector2 = Vector2(-away_f.y, away_f.x) * _strafe_sign
				var dist_f: float = global_position.distance_to(enemy.global_position)
				var guard_dir: Vector2 = (away_f * 0.45 + perp_f * 0.60).normalized() if dist_f < 32.0 else perp_f * 0.45
				velocity = (guard_dir * move_speed * 0.48) + _knockback_velocity
			else:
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
				SfxPlayer.play_at(self, global_position, "magic_orb" if vocation_id == "mage" else "arrow_shoot", 0.08, -2.0)
			else:
				_slash_visual.visible = true
				_weapon_hitbox.activate()
				SfxPlayer.play_at(self, global_position, "slash", 0.09, -2.5)
				CombatVfx.spawn_sparks(get_parent(), global_position + _attack_direction * 12.0, _attack_direction, _slash_color, 4, 1.0, 18.0, 38.0)
		State.DODGE:
			_state_timer = dodge_duration
			_dodge_cooldown_timer = dodge_cooldown
			_hurtbox.is_invincible = true
			facing_direction = _dodge_direction
		State.RECOVER:
			_state_timer = recover_duration * randf_range(0.95, 1.35)
		State.DOWN:
			_slash_visual.visible = false
			_weapon_hitbox.deactivate()
			_hurtbox.is_invincible = false


func _process_class_engage(enemy: Node2D, hero: Node2D) -> void:
	var to_enemy: Vector2 = enemy.global_position - global_position
	var dist: float = to_enemy.length()
	if dist > 0.001:
		facing_direction = to_enemy / dist

	match vocation_id:
		"fighter":
			# Vanguard Tank: closes aggressively, uses Shield Bash AoE knockback when enemies cluster
			if _special_cooldown_timer <= 0.0 and dist <= 44.0:
				_execute_fighter_shield_bash(enemy)
				return
			if dist <= attack_range:
				_attack_direction = facing_direction
				_enter_state(State.ATTACK)
				velocity = _knockback_velocity
			else:
				velocity = (facing_direction * move_speed * 0.96) + _knockback_velocity

		"ranger":
			# Bow Sniper: maintains kiting band, vaults back with a parting shot if rushed, fires Triple Fan Volley
			if dist < 54.0 and _dodge_cooldown_timer <= 0.0:
				_attack_direction = facing_direction
				_fire_party_projectile_dir(facing_direction, maxi(2, int(roundf(float(_attack_damage) * 0.65))))
				_dodge_direction = (-facing_direction + Vector2(-facing_direction.y, facing_direction.x) * (_strafe_sign * 0.45)).normalized()
				CombatVfx.spawn_sparks(get_parent(), global_position, -facing_direction, _slash_color, 5, 1.0, 22.0, 48.0)
				_enter_state(State.DODGE)
				return
			if _special_cooldown_timer <= 0.0 and dist >= 52.0 and dist <= attack_range + 16.0:
				_execute_ranger_fan_volley(facing_direction)
				return
			if dist < 64.0:
				var kite_dir: Vector2 = (-facing_direction * 0.78 + Vector2(-facing_direction.y, facing_direction.x) * (_strafe_sign * 0.62)).normalized()
				velocity = (kite_dir * move_speed) + _knockback_velocity
			elif dist <= attack_range:
				_attack_direction = facing_direction
				_enter_state(State.ATTACK)
				velocity = _knockback_velocity
			else:
				var strafe_in: Vector2 = (facing_direction * 0.85 + Vector2(-facing_direction.y, facing_direction.x) * (_strafe_sign * 0.35)).normalized()
				velocity = (strafe_in * move_speed) + _knockback_velocity

		"mage":
			# Arcanist Support: blasts Arcane Nova if crowded, fires Twin Arcane Orbs at range, stays near backline
			if _special_cooldown_timer <= 0.0 and dist <= 52.0:
				_execute_mage_arcane_nova()
				return
			if _special_cooldown_timer <= 0.0 and dist >= 64.0 and dist <= attack_range + 10.0:
				_execute_mage_twin_orb(facing_direction)
				return
			if dist < 68.0:
				var retreat_dir: Vector2 = -facing_direction
				if hero != null:
					var to_hero: Vector2 = (hero.global_position - global_position).normalized()
					retreat_dir = (retreat_dir * 0.7 + to_hero * 0.3).normalized()
				velocity = (retreat_dir * move_speed) + _knockback_velocity
			elif dist <= attack_range:
				_attack_direction = facing_direction
				_enter_state(State.ATTACK)
				velocity = _knockback_velocity
			else:
				velocity = (facing_direction * move_speed) + _knockback_velocity

		"rogue":
			# Fast Blade Flanker: curves around enemy flanks and Shadowstep-backstabs isolated/low-HP targets
			if _special_cooldown_timer <= 0.0 and dist >= 34.0 and dist <= 112.0:
				_execute_rogue_shadowstep(enemy)
				return
			if dist <= attack_range:
				_attack_direction = facing_direction
				_enter_state(State.ATTACK)
				velocity = _knockback_velocity
			else:
				# Curved flanking approach rather than running straight into enemy swings
				var flank_perp: Vector2 = Vector2(-facing_direction.y, facing_direction.x) * _strafe_sign
				var flank_weight: float = clampf((dist - 22.0) / 70.0, 0.15, 0.58)
				var move_dir: Vector2 = (facing_direction + flank_perp * flank_weight).normalized()
				velocity = (move_dir * move_speed) + _knockback_velocity

		_:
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


func _trigger_fighter_shield_brace() -> void:
	_shield_brace_timer = 1.25
	_dodge_cooldown_timer = 2.6
	SfxPlayer.play_at(self, global_position, "guard_raise", 0.05)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(1.0, 0.88, 0.42, 0.96), 5.0, 26.0, 0.28)
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(1.0, 0.94, 0.58, 1.0), 10, PI, 16.0, 44.0)
	CombatVfx.spawn_attack_light(get_parent(), global_position, Color(1.0, 0.86, 0.38, 1.0), 1.1, 0.26, 1.45)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -8.0), "SHIELD BRACE!", Color(1.0, 0.90, 0.48, 1.0))


func _execute_fighter_shield_bash(enemy: Node2D) -> void:
	_special_cooldown_timer = 11.5
	var dir: Vector2 = (enemy.global_position - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = facing_direction
	_attack_direction = dir
	facing_direction = dir
	_knockback_velocity = dir * 135.0
	var bash_pos: Vector2 = global_position + dir * 14.0
	SfxPlayer.play_at(self, bash_pos, "shield_bash", 0.05)
	CombatVfx.spawn_ring(get_parent(), bash_pos, Color(1.0, 0.86, 0.36, 0.98), 8.0, 48.0, 0.28)
	CombatVfx.spawn_ring(get_parent(), bash_pos, Color(1.0, 0.96, 0.72, 0.85), 4.0, 28.0, 0.22)
	CombatVfx.spawn_sparks(get_parent(), bash_pos, dir, Color(1.0, 0.92, 0.52, 1.0), 14, 1.6, 26.0, 68.0)
	CombatVfx.spawn_attack_light(get_parent(), bash_pos, Color(1.0, 0.84, 0.34, 1.0), 1.25, 0.28, 1.65)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -8.0), "SHIELD BASH!", Color(1.0, 0.88, 0.42, 1.0))
	var bash_dmg: int = maxi(3, int(roundf(float(_attack_damage) * 1.05)))
	for node in get_tree().get_nodes_in_group("enemy"):
		var e2 := node as Node2D
		if e2 == null or not is_instance_valid(e2) or e2.is_in_group("training_dummy"):
			continue
		if e2.global_position.distance_to(bash_pos) <= 46.0:
			var hb := e2.get_node_or_null("HurtboxComponent")
			if hb != null and hb.has_method("receive_hit"):
				var push: Vector2 = (e2.global_position - global_position).normalized()
				hb.receive_hit(bash_dmg, push * (_attack_knockback * 1.75), self)
			if e2.has_method("apply_stun"):
				e2.call("apply_stun", 0.55)
	if randf() < 0.38:
		say_chatter("Hold the line!")
	_enter_state(State.RECOVER)


func _execute_ranger_fan_volley(dir: Vector2) -> void:
	_special_cooldown_timer = 12.0
	_attack_direction = dir
	var volley_dmg: int = maxi(2, int(roundf(float(_attack_damage) * 0.65)))
	var angles: Array[float] = [-0.22, 0.0, 0.22]
	for a in angles:
		_fire_party_projectile_dir(dir.rotated(a), volley_dmg)
	SfxPlayer.play_at(self, global_position, "arrow_shoot", 0.06, 0.5)
	CombatVfx.spawn_ring(get_parent(), global_position + dir * 8.0, Color(0.62, 1.0, 0.56, 0.92), 4.0, 24.0, 0.22)
	CombatVfx.spawn_sparks(get_parent(), global_position + dir * 10.0, dir, Color(0.74, 1.0, 0.62, 1.0), 14, 1.0, 28.0, 66.0)
	CombatVfx.spawn_attack_light(get_parent(), global_position + dir * 10.0, Color(0.58, 1.0, 0.52, 1.0), 1.1, 0.22, 1.4)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -8.0), "FAN VOLLEY!", Color(0.68, 1.0, 0.58, 1.0))
	if randf() < 0.36:
		say_chatter("Volley loose!")
	_enter_state(State.RECOVER)


func _execute_mage_arcane_nova() -> void:
	_special_cooldown_timer = 13.0
	SfxPlayer.play_at(self, global_position, "magic_nova", 0.05)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.55, 0.86, 1.0, 0.98), 8.0, 58.0, 0.30)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.84, 0.72, 1.0, 0.88), 4.0, 36.0, 0.24)
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.RIGHT, Color(0.72, 0.94, 1.0, 1.0), 16, PI, 28.0, 74.0)
	CombatVfx.spawn_attack_light(get_parent(), global_position, Color(0.54, 0.84, 1.0, 1.0), 1.35, 0.30, 1.8)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -8.0), "ARCANE NOVA!", Color(0.62, 0.90, 1.0, 1.0))
	var nova_dmg: int = maxi(3, int(roundf(float(_attack_damage) * 0.95)))
	for node in get_tree().get_nodes_in_group("enemy"):
		var e2 := node as Node2D
		if e2 == null or not is_instance_valid(e2) or e2.is_in_group("training_dummy"):
			continue
		if e2.global_position.distance_to(global_position) <= 58.0:
			var hb := e2.get_node_or_null("HurtboxComponent")
			if hb != null and hb.has_method("receive_hit"):
				var push: Vector2 = (e2.global_position - global_position).normalized()
				hb.receive_hit(nova_dmg, push * 195.0, self)
	if randf() < 0.35:
		say_chatter("Stand back!")
	_enter_state(State.RECOVER)


func _execute_mage_twin_orb(dir: Vector2) -> void:
	_special_cooldown_timer = 11.0
	_attack_direction = dir
	var orb_dmg: int = maxi(2, int(roundf(float(_attack_damage) * 0.70)))
	_fire_party_projectile_dir(dir.rotated(-0.09), orb_dmg)
	_fire_party_projectile_dir(dir.rotated(0.09), orb_dmg)
	SfxPlayer.play_at(self, global_position, "magic_orb", 0.06, 0.5)
	CombatVfx.spawn_ring(get_parent(), global_position + dir * 10.0, Color(0.62, 0.88, 1.0, 0.95), 4.0, 22.0, 0.22)
	CombatVfx.spawn_sparks(get_parent(), global_position + dir * 10.0, dir, Color(0.74, 0.94, 1.0, 1.0), 10, 0.9, 24.0, 58.0)
	CombatVfx.spawn_attack_light(get_parent(), global_position + dir * 10.0, Color(0.56, 0.86, 1.0, 1.0), 1.15, 0.22, 1.45)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -8.0), "TWIN ORB!", Color(0.64, 0.92, 1.0, 1.0))
	_enter_state(State.RECOVER)


func _execute_rogue_shadowstep(enemy: Node2D) -> void:
	_special_cooldown_timer = 10.5
	var start_pos: Vector2 = global_position
	var to_e: Vector2 = (enemy.global_position - global_position).normalized()
	if to_e == Vector2.ZERO:
		to_e = facing_direction
	# Blink to the far side / flank of the target
	var target_pos: Vector2 = enemy.global_position + to_e * 18.0
	SfxPlayer.play_at(self, start_pos, "shadow_blink", 0.06)
	CombatVfx.spawn_ring(get_parent(), start_pos, Color(0.58, 0.36, 1.0, 0.96), 4.0, 24.0, 0.24)
	CombatVfx.spawn_sparks(get_parent(), start_pos, to_e, Color(0.52, 0.98, 0.96, 1.0), 12, PI, 18.0, 54.0)
	global_position = target_pos
	_clamp_inside_hub_walls()
	var blink_vec: Vector2 = global_position - start_pos
	var blink_len: float = blink_vec.length()
	if blink_len > 6.0:
		CombatVfx.spawn_thrust_beam(get_parent(), start_pos, blink_vec / blink_len, blink_len, 10.0, Color(0.46, 0.92, 1.0, 0.88), 0.24)
	var back_dir: Vector2 = (enemy.global_position - global_position).normalized()
	if back_dir == Vector2.ZERO:
		back_dir = -to_e
	facing_direction = back_dir
	_attack_direction = back_dir
	_hurtbox.set_invincible_for(0.28)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.45, 0.98, 0.92, 0.98), 5.0, 28.0, 0.24)
	CombatVfx.spawn_slash_crescent(get_parent(), global_position, back_dir.angle(), 24.0, 2.4, 7.0, Color(0.45, 0.98, 0.92, 0.98), 0.22)
	CombatVfx.spawn_sparks(get_parent(), enemy.global_position, back_dir, Color(0.65, 1.0, 0.95, 1.0), 14, 1.5, 26.0, 68.0)
	CombatVfx.spawn_attack_light(get_parent(), global_position, Color(0.48, 0.96, 0.94, 1.0), 1.25, 0.24, 1.55)
	CombatVfx.spawn_popup(get_parent(), start_pos + Vector2(0.0, -8.0), "SHADOWSTEP!", Color(0.56, 0.96, 1.0, 1.0))
	var stab_dmg: int = maxi(3, int(roundf(float(_attack_damage) * 1.15)))
	var hb := enemy.get_node_or_null("HurtboxComponent")
	if hb != null and hb.has_method("receive_hit"):
		hb.receive_hit(stab_dmg, back_dir * (_attack_knockback * 0.9), self)
		CombatVfx.spawn_popup(get_parent(), enemy.global_position + Vector2(0.0, -8.0), "BACKSTAB!", Color(0.52, 0.98, 0.92, 1.0))
	if randf() < 0.38:
		say_chatter("Too slow!")
	_enter_state(State.RECOVER)


func _fire_party_projectile() -> void:
	_fire_party_projectile_dir(_attack_direction, _attack_damage)


func _fire_party_projectile_dir(dir: Vector2, dmg: int) -> void:
	if get_parent() == null:
		return
	var proj := PartyProjectileScene.instantiate()
	proj.global_position = global_position + (dir * 9.0)
	proj.direction = dir
	proj.damage = dmg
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
	var hurt_allies: Array[Dictionary] = []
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
		if ratio < 0.85:
			hurt_allies.append({"node": body, "hc": hc, "ratio": ratio})
		if ratio < lowest_ratio:
			lowest_ratio = ratio
			lowest_node = body
			lowest_hc = hc

	if lowest_node == null or lowest_hc == null:
		return

	# Mage casts an AoE Sanctuary Pulse when multiple allies are hurt or someone is critically low
	if _can_heal and (hurt_allies.size() >= 2 or lowest_ratio < 0.55):
		var pulse_center: Vector2 = lowest_node.global_position
		SfxPlayer.play_at(self, pulse_center, "sanctuary", 0.04)
		CombatVfx.spawn_sanctuary_zone(get_parent(), pulse_center, 58.0, Color(0.42, 0.98, 0.76, 0.88), 1.6)
		var aoe_amt: int = maxi(10, int(roundf(float(heal_amount) * 0.85)))
		for entry in hurt_allies:
			var ally: Node2D = entry["node"] as Node2D
			var ahc: Node = entry["hc"] as Node
			if ally != null and is_instance_valid(ally) and ally.global_position.distance_to(pulse_center) <= 68.0:
				ahc.heal(aoe_amt)
				CombatVfx.spawn_popup(get_parent(), ally.global_position, "+%d HP" % aoe_amt, Color(0.42, 1.0, 0.74, 1.0))
		_heal_cooldown_timer = heal_cooldown + 2.0
		if randf() < 0.45:
			say_chatter("Sanctuary light!")
		return

	var amount: int = heal_amount if _can_heal else 12
	lowest_hc.heal(amount)
	_heal_cooldown_timer = heal_cooldown if _can_heal else 13.0
	SfxPlayer.play_at(self, lowest_node.global_position, "heal", 0.05)
	CombatVfx.spawn_ring(get_parent(), lowest_node.global_position, Color(0.35, 1.0, 0.55, 0.75), 6.0, 26.0, 0.25)
	CombatVfx.spawn_popup(get_parent(), lowest_node.global_position, "+%d HP" % amount, Color(0.35, 1.0, 0.55, 1.0))


func _select_target_enemy(hero: Node2D) -> Node2D:
	if command_mode == CommandMode.COME:
		return null

	var enemies := get_tree().get_nodes_in_group("enemy")
	var best: Node2D = null
	var best_score: float = INF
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
		if dist_sq > max_range_sq:
			continue

		# Class-specific target priority (lower score = higher priority)
		var score: float = sqrt(dist_sq)
		match vocation_id:
			"fighter":
				# Peels enemies closest to the Hero or actively telegraphing
				if hero != null:
					score = body.global_position.distance_to(hero.global_position) * 0.75 + score * 0.25
				if body.has_method("is_telegraphing") and bool(body.call("is_telegraphing")):
					score -= 42.0
			"ranger":
				# Prioritizes ranged/caster enemies (archers, pyromancers) to snipe the backline
				var n_low: String = body.name.to_lower()
				if "archer" in n_low or "pyro" in n_low or "special" in n_low:
					score -= 55.0
			"rogue":
				# Finisher instinct: hunts wounded/low-HP enemies
				if hc != null and int(hc.max_hp) > 0:
					var hp_r: float = float(hc.current_hp) / float(hc.max_hp)
					score -= (1.0 - hp_r) * 75.0
			"mage":
				# Prefers high-HP elites or targets near other enemies
				if hc != null and int(hc.max_hp) >= 90:
					score -= 30.0

		if score < best_score:
			best_score = score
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
	_revive_progress = 0.0
	if _revive_widget != null:
		_revive_widget.visible = false
	SfxPlayer.play_at(self, global_position, "heal", 0.04)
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
	var mult: float = 0.85
	if vocation_id == "fighter":
		mult = 0.35 if _shield_brace_timer > 0.0 else 0.72
	return maxi(1, int(roundf(float(amount) * mult)))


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
		_attack_damage = maxi(2, int(roundf(float(wcfg.get("damage", 16)) * 0.25)))
		_attack_knockback = float(wcfg.get("knockback", 110.0))
		attack_range = 135.0 if _is_ranged else clampf(float(wcfg.get("reach", 28.0)) + 4.0, 24.0, 48.0)
		recover_duration = clampf(1.55 / maxf(0.4, float(wcfg.get("speed_mult", 1.0))), 1.05, 2.40)
		if _weapon_hitbox != null:
			_weapon_hitbox.damage = _attack_damage
			_weapon_hitbox.knockback_force = _attack_knockback
	var arm: Dictionary = inv.get_armor_totals(false)
	if _health != null:
		var base_voc_hp: int = int(VocationData.get_vocation(vocation_id).get("max_hp", 92))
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
	match vocation_id:
		"fighter":
			var f_lines: Array[String] = ["Stay behind my shield!", "Eyes on me!", "I'll hold the front!"]
			return f_lines[randi() % f_lines.size()]
		"ranger":
			var r_lines: Array[String] = ["Target locked!", "Picking off the backline!", "Watch your head!"]
			return r_lines[randi() % r_lines.size()]
		"mage":
			var m_lines: Array[String] = ["Channeling arcane light!", "I'll keep us standing!", "Weaving a ward!"]
			return m_lines[randi() % m_lines.size()]
		"rogue":
			var g_lines: Array[String] = ["Taking their flank!", "They won't see me coming!", "Finishing the weak ones!"]
			return g_lines[randi() % g_lines.size()]
		_:
			var lines: Array[String] = ["Foes ahead!", "I've got your flank!", "Let's take them!"]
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


func play_curse_revive(start_delay: float = 0.0) -> void:
	# Synchronized slow curse-revival rising out of the earth alongside the Hero
	if _visual == null:
		return
	_is_reviving_curse = true
	velocity = Vector2.ZERO
	if _hurtbox != null:
		_hurtbox.is_invincible = true
	SfxPlayer.play_at(self, global_position, "curse_revive", 0.04, -2.5)

	var orig_x: float = _visual.position.x
	var orig_y: float = -4.0
	var orig_mod: Color = _visual.modulate

	var soil := Node2D.new()
	soil.name = "CompReviveSoil"
	soil.z_index = -1
	soil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(soil)
	var pit_img := Image.create(24, 12, false, Image.FORMAT_RGBA8)
	pit_img.fill(Color(0, 0, 0, 0))
	for py in range(12):
		for px in range(24):
			var nx: float = (float(px) - 11.5) / 10.5
			var ny: float = (float(py) - 5.5) / 4.5
			var d2: float = nx * nx + ny * ny
			if d2 <= 0.78:
				pit_img.set_pixel(px, py, Color(0.08, 0.04, 0.11, 0.96))
			elif d2 <= 1.0:
				pit_img.set_pixel(px, py, Color(0.24, 0.16, 0.14, 0.94) if py >= 5 else Color(0.16, 0.10, 0.12, 0.92))
	var pit_sp := Sprite2D.new()
	pit_sp.texture = ImageTexture.create_from_image(pit_img)
	pit_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pit_sp.position = Vector2(0.0, 5.0)
	soil.add_child(pit_sp)

	var rune_img := Image.create(18, 10, false, Image.FORMAT_RGBA8)
	rune_img.fill(Color(0, 0, 0, 0))
	for py in range(10):
		for px in range(18):
			var nx: float = (float(px) - 8.5) / 7.5
			var ny: float = (float(py) - 4.5) / 3.5
			var d2: float = nx * nx + ny * ny
			if d2 <= 0.95 and d2 >= 0.42:
				rune_img.set_pixel(px, py, Color(1.0, 1.0, 1.0, 0.92))
	var glow := Sprite2D.new()
	glow.texture = ImageTexture.create_from_image(rune_img)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glow.position = Vector2(0.0, 5.0)
	glow.modulate = Color(0.56, 0.24, 0.88, 0.78)
	soil.add_child(glow)

	_visual.position = Vector2(orig_x, orig_y + 15.0)
	_visual.scale = Vector2(1.16, 0.14)
	_visual.modulate = Color(0.58, 0.40, 0.82, 0.86)

	if start_delay > 0.0:
		await get_tree().create_timer(start_delay).timeout
		if not is_instance_valid(self):
			return

	CombatVfx.spawn_ring(get_parent(), global_position + Vector2(0.0, 4.0), Color(0.60, 0.28, 0.94, 0.80), 3.0, 22.0, 0.50)
	CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0.0, 4.0), Vector2.UP, Color(0.64, 0.34, 0.94, 0.90), 8, 1.4, 12.0, 34.0)

	var tw0 := create_tween()
	tw0.tween_property(glow, "modulate", Color(0.84, 0.44, 1.0, 0.95), 0.46)
	await tw0.finished
	if not is_instance_valid(self):
		return

	var tw1 := create_tween()
	tw1.set_parallel(true)
	tw1.tween_property(_visual, "position:y", orig_y + 6.0, 0.88).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw1.tween_property(_visual, "scale", Vector2(1.05, 0.62), 0.88).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw1.tween_property(_visual, "modulate", Color(0.76, 0.60, 0.92, 0.95), 0.88)
	await tw1.finished
	if not is_instance_valid(self):
		return

	CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0.0, 2.0), Vector2.UP, Color(0.76, 0.50, 1.0, 0.96), 10, 1.6, 18.0, 48.0)
	var tw2 := create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(_visual, "position:y", orig_y - 1.0, 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw2.tween_property(_visual, "scale", Vector2(0.96, 1.05), 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw2.tween_property(_visual, "modulate", orig_mod, 0.76)
	await tw2.finished
	if not is_instance_valid(self):
		return

	var tw3 := create_tween()
	tw3.set_parallel(true)
	tw3.tween_property(_visual, "position", Vector2(orig_x, orig_y), 0.36)
	tw3.tween_property(_visual, "scale", Vector2.ONE, 0.36)
	if is_instance_valid(soil):
		tw3.tween_property(soil, "modulate:a", 0.0, 0.68)
	await tw3.finished
	if not is_instance_valid(self):
		return
	if is_instance_valid(soil):
		soil.queue_free()
	if _hurtbox != null:
		_hurtbox.is_invincible = false
	_is_reviving_curse = false
