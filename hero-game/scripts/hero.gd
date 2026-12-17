extends CharacterBody2D
class_name Hero

signal stamina_changed(current_stamina: float, max_stamina: float)
signal mana_changed(current_mana: float, max_mana: float)
signal flasks_changed(current_flasks: int, max_flasks: int)
signal skill_used(slot_idx: int)

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const SkillData = preload("res://scripts/data/skill_data.gd")
const ReachCursorScript = preload("res://scripts/vfx/attack_reach_cursor.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const GameSettings = preload("res://scripts/data/game_settings.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const ItemData = preload("res://scripts/data/item_data.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const DeathPileScript = preload("res://scripts/world/death_pile.gd")
const ParryIndicatorScript = preload("res://scripts/vfx/parry_indicator.gd")
const PartyProjectileScene = preload("res://scenes/projectiles/party_projectile.tscn")
const AppearanceData = preload("res://scripts/data/appearance_data.gd")
const MenuCameraParallaxScript = preload("res://scripts/vfx/menu_camera_parallax.gd")

@export_group("Movement & Sprint")
@export var move_speed: float = 62.0
@export var sprint_speed_multiplier: float = 1.35
@export var sprint_stamina_cost_per_sec: float = 18.0
@export var attack_move_multiplier: float = 0.40
@export var charge_move_multiplier: float = 0.28
@export var guard_move_multiplier: float = 0.38

@export_group("Stamina & Dodge Roll")
@export var max_stamina: float = 100.0
@export var stamina_regen_rate: float = 34.0
@export var guard_stamina_regen_multiplier: float = 0.25
@export var stamina_regen_delay: float = 0.62
@export var roll_stamina_cost: float = 24.0
@export var guard_raise_stamina_cost: float = 8.0
@export var roll_speed: float = 162.0
@export var roll_duration: float = 0.34
@export var roll_cooldown: float = 0.56

@export_group("Mana")
@export var max_mana: float = 100.0
@export var mana_regen_rate: float = 12.0
@export var mana_regen_delay: float = 0.65

@export_group("Shield Guard & Parry")
@export var parry_window: float = 0.28
@export var guard_frontal_dot: float = 0.15
@export var parry_stamina_refund: float = 30.0
@export var block_stamina_multiplier: float = 0.85
@export var guard_break_duration: float = 0.65

@export_group("Combat & Charged Heavy Thrust")
@export var combo_window: float = 0.6
@export var heavy_min_stamina: float = 22.0
@export var heavy_max_stamina: float = 35.0
@export var heavy_max_charge_time: float = 0.8
@export var heavy_attack_duration: float = 0.18
@export var heavy_cooldown: float = 0.38
@export var knockback_decay: float = 700.0

@export_group("Healing Flasks")
@export var max_flasks: int = 3
@export var flask_heal_amount: int = 45

const COLOR_NORMAL := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_ROLL := Color(0.58, 0.92, 1.0, 0.78)
const COLOR_SPRINT := Color(1.08, 1.08, 1.12, 1.0)
const COLOR_PARRY_READY := Color(1.25, 1.32, 1.45, 1.0)
const COLOR_CHARGING := Color(1.25, 1.12, 0.75, 1.0)
const COLOR_CHARGED_FULL := Color(1.6, 1.35, 0.65, 1.0)
const COLOR_HIT := Color(2.4, 2.4, 2.4, 1.0)
const COLOR_GUARD_BROKEN := Color(1.2, 0.6, 0.6, 1.0)

const COMBO_DAMAGES: Array[int] = [20, 24, 38]
const COMBO_KNOCKBACKS: Array[float] = [120.0, 135.0, 185.0]
const COMBO_DURATIONS: Array[float] = [0.12, 0.12, 0.16]
const COMBO_COOLDOWNS: Array[float] = [0.19, 0.19, 0.34]
const COMBO_HITSTOPS: Array[float] = [0.028, 0.032, 0.06]
const COMBO_SHAKES: Array[float] = [1.5, 1.8, 3.6]

var facing_direction: Vector2 = Vector2.RIGHT
var guard_direction: Vector2 = Vector2.RIGHT
var current_stamina: float = 100.0
var current_mana: float = 100.0
var current_flasks: int = 3
var attack_power: int = 24
var weapon_reach: float = 24.0
var skill_damage_mult: float = 1.0

var equipped_weapon_id: String = "iron_longsword"
var weapon_style: String = "melee_1h"
var weapon_speed_mult: float = 1.0
var weapon_knockback: float = 130.0
var weapon_two_handed: bool = false
var weapon_ammo_type: String = ""
var weapon_crit_chance: float = 0.05
var _equipped_legendary_trait: String = ""
var _weapon_buff_descs: Array[String] = []
var _armor_damage_reduction: float = 0.0
var _armor_move_mult: float = 1.0
var _tree_mods: Dictionary = {}
var _tree_bonus_hp: int = 0
var _bulwark_timer: float = 0.0
var _phantom_timer: float = 0.0
var equipped_skills: Array[String] = [
	"aegis_rush",
	"radiant_bastion",
	"bulwark_aura",
]
var skill_cooldowns: Array[float] = [0.0, 0.0, 0.0]

var _reach_cursor: Node2D = null
var _stamina_regen_timer: float = 0.0
var _mana_regen_timer: float = 0.0

var _is_sprinting: bool = false
var _sprint_dust_timer: float = 0.0

var _is_rolling: bool = false
var _roll_timer: float = 0.0
var _roll_cooldown_timer: float = 0.0
var _roll_direction: Vector2 = Vector2.ZERO

var _is_guarding: bool = false
var _parry_window_timer: float = 0.0
var _guard_break_timer: float = 0.0
var _shield_recoil: float = 0.0
var _ranged_partial_block_active: bool = false
var _is_dying_drag: bool = false
var in_dialogue: bool = false

# Per-weapon combo perfect-timing ("ting!") stamina-discount window
var _combo_sweet_active: bool = false
var _combo_sweet_timer: float = 0.0
var _combo_sweet_lead_timer: float = 0.0
var _combo_sweet_played: bool = false
var _spam_strike_count: int = 0
var _spam_decay_timer: float = 0.0
var _mash_locked_sweet: bool = false

# Monster Hunter Wilds 2.0s gradual healing tonic drink (roll-cancelable)
var _flask_drink_timer: float = 0.0
var _flask_drink_duration: float = 2.0
var _flask_heal_remaining: float = 0.0
var _flask_heal_acc: float = 0.0
var _flask_gulp_timer: float = 0.0
var _flask_sprite: Sprite2D = null

var _is_attacking: bool = false
var _lmb_held: bool = false
var _lmb_hold_time: float = 0.0
var _is_charging_heavy: bool = false
var _heavy_charge_time: float = 0.0
var _heavy_charge_stage: int = 0
var _heavy_full_notified: bool = false
var _is_heavy_thrusting: bool = false
var _thrust_lunge_velocity: Vector2 = Vector2.ZERO

var _is_dash_stabbing: bool = false
var _dash_stab_timer: float = 0.0
var _dash_stab_dir: Vector2 = Vector2.RIGHT
var _dash_stab_speed: float = 285.0
var _dash_stab_damage: int = 48
var _dash_stab_knockback: float = 195.0
var _dash_stab_hit_ids: Dictionary = {}

var _attack_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _active_hitstop: float = 0.03
var _active_shake: float = 1.5
var _active_impact_frame: bool = false
var _active_slash_color: Color = Color(0.98, 0.95, 0.72, 1.0)
var _swing_windup_timer: float = 0.0
var _swing_active_timer: float = 0.0
var _swing_recovery_timer: float = 0.0
var _swing_start_rot: float = -1.25
var _swing_end_rot: float = 1.25
var _swing_active_dur: float = 0.14
var _swing_is_spear: bool = false
var _swing_combo_idx: int = 0

var _knockback_velocity: Vector2 = Vector2.ZERO
var _hit_flash_timer: float = 0.0
var _hitstop_active: bool = false
var _shake_strength: float = 0.0
var _sword_tween: Tween = null
var _offhand_tween: Tween = null
var _offhand_sword_visual: Sprite2D = null
var _guard_raise_stamina_spent: float = 0.0
var _main_hand_arm: Sprite2D = null
var _off_hand_arm: Sprite2D = null
var _shield_hand_arm: Sprite2D = null
var _hand_skin_col: Color = Color(0.95, 0.78, 0.64, 1.0)
var _hand_sleeve_col: Color = Color(0.24, 0.42, 0.78, 1.0)
var _weapon_behind_hero: bool = false
var _has_offhand_shield: bool = false
var _weapon_show_timer: float = 0.0
var _weapon_vis_alpha: float = 0.0
var _shield_vis_alpha: float = 0.0
var _anim_time: float = 0.0
var _roll_ghost_timer: float = 0.0
var _step_sfx_timer: float = 0.0
var _squash_scale: Vector2 = Vector2.ONE
var _buffered_action: String = ""
var _buffer_timer: float = 0.0
var _weapon_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var _weapon_scale: Vector2 = Vector2(0.92, 0.92)
var _armor_body_sprite: Sprite2D = null
var _headgear_sprite: Sprite2D = null
var _parry_indicator: Node2D = null
var _counter_target: Node2D = null
var _counter_projectile: Node2D = null
var _unblockable_threat: Node2D = null
var _parry_dash_timer: float = 0.0
var _parry_pose_timer: float = 0.0
var _parry_zoom_bonus: float = 0.0
var _parry_zoom_tween: Tween = null
var _death_zoom_bonus: float = 0.0
var _death_zoom_tween: Tween = null
var _stand_sheet_tex: Texture2D = null
var _roll_sheet_tex: ImageTexture = null
var _empowered_strike_timer: float = 0.0
var _slowmo_active: bool = false
var _active_posture_dmg: float = 16.0
var _magnet_lunge_speed: float = 0.0
var _torch_light: PointLight2D = null
var _torch_time: float = 0.0
var _torch_base_energy: float = 1.25
var _torch_base_scale: float = 1.75

@onready var _visual: Sprite2D = $Visual
@onready var _facing_indicator: ColorRect = $FacingIndicator
@onready var _hp_fill: ColorRect = $HpBarBg/HpBarFill
@onready var _charge_bar_bg: ColorRect = $ChargeBarBg
@onready var _charge_bar_fill: ColorRect = $ChargeBarBg/ChargeBarFill
@onready var _camera: Camera2D = $Camera2D
@onready var _attack_pivot: Node2D = $AttackPivot
@onready var _sword_visual: Sprite2D = $AttackPivot/SwordVisual
@onready var _slash_visual: Sprite2D = $AttackPivot/SlashVisual
@onready var _sword_hitbox: Area2D = $AttackPivot/SwordHitbox
@onready var _heavy_hitbox: Area2D = $AttackPivot/HeavyHitbox
@onready var _shield_pivot: Node2D = $ShieldPivot
@onready var _shield_visual: Sprite2D = $ShieldPivot/ShieldVisual
@onready var _shield_aura: ColorRect = $ShieldPivot/ShieldAura
@onready var _hurtbox: Area2D = $HurtboxComponent
@onready var _health: Node = $HealthComponent


func _ready() -> void:
	var hero_sheet := TextureLoader.load_tex("res://assets/textures/hero_sheet.png")
	if hero_sheet != null:
		_stand_sheet_tex = hero_sheet
		_visual.texture = hero_sheet
		_visual.hframes = 4
		_visual.vframes = 3
		_visual.frame_coords = Vector2i(0, 0)
	else:
		TextureLoader.ensure_texture(_visual, "res://assets/textures/hero.png")
		_stand_sheet_tex = _visual.texture
	_roll_sheet_tex = AppearanceData.build_roll_sheet({})
	# Keep Hero & all layered armor/gear at z_index = 0 with feet grounded at y = 0
	# so Y-sorting behind houses, lampposts, trees, and pillars never clips!
	z_index = 0
	_visual.position = Vector2(0, -11)
	_visual.z_index = 0
	_attack_pivot.position = Vector2(0, -5)
	_shield_pivot.position = Vector2(0, -5)

	_armor_body_sprite = Sprite2D.new()
	_armor_body_sprite.hframes = 4
	_armor_body_sprite.vframes = 3
	_armor_body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_armor_body_sprite.z_index = 0
	_visual.add_child(_armor_body_sprite)

	_headgear_sprite = Sprite2D.new()
	_headgear_sprite.hframes = 4
	_headgear_sprite.vframes = 3
	_headgear_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_headgear_sprite.z_index = 0
	_visual.add_child(_headgear_sprite)

	if _camera != null:
		_camera.position_smoothing_enabled = true
		_camera.position_smoothing_speed = 10.0
		var mcp = MenuCameraParallaxScript.new()
		mcp.name = "MenuCameraParallax"
		add_child(mcp)
		mcp.bind_camera(_camera)
	var def_wpn := TextureLoader.load_tex(ItemData.get_held_texture("iron_longsword"))
	if def_wpn != null:
		_sword_visual.texture = def_wpn
	else:
		TextureLoader.ensure_texture(_sword_visual, "res://assets/textures/sword.png")
	_offhand_sword_visual = Sprite2D.new()
	_offhand_sword_visual.name = "OffhandSwordVisual"
	_offhand_sword_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_offhand_sword_visual.z_index = 0
	_offhand_sword_visual.visible = false
	_attack_pivot.add_child(_offhand_sword_visual)
	var def_shd := TextureLoader.load_tex(ItemData.get_held_texture("iron_kite_shield"))
	if def_shd != null:
		_shield_visual.texture = def_shd
	else:
		TextureLoader.ensure_texture(_shield_visual, "res://assets/textures/shield.png")
	_shield_visual.scale = Vector2(0.84, 0.84)
	TextureLoader.ensure_texture(_slash_visual, "res://assets/textures/slash_arc.png")
	_setup_weapon_hands()

	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina)
	current_mana = max_mana
	mana_changed.emit(current_mana, max_mana)
	current_flasks = max_flasks
	flasks_changed.emit(current_flasks, max_flasks)

	_slash_visual.visible = false
	_shield_aura.visible = false
	_charge_bar_bg.visible = false
	var hp_bg := get_node_or_null("HpBarBg") as CanvasItem
	if hp_bg != null:
		hp_bg.visible = false

	_sword_hitbox.owner_node = self
	_sword_hitbox.hit_landed.connect(_on_sword_hit_landed)
	_heavy_hitbox.owner_node = self
	_heavy_hitbox.hit_landed.connect(_on_sword_hit_landed)

	_hurtbox.hurt.connect(_on_hurt)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_on_health_changed(_health.current_hp, _health.max_hp)

	_reach_cursor = ReachCursorScript.new()
	_reach_cursor.reach_radius = weapon_reach
	add_child(_reach_cursor)

	_parry_indicator = Node2D.new()
	_parry_indicator.set_script(ParryIndicatorScript)
	_parry_indicator.position = Vector2(0.0, -30.0)
	add_child(_parry_indicator)

	_flask_sprite = Sprite2D.new()
	_flask_sprite.name = "FlaskVisual"
	_flask_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flask_sprite.texture = TextureLoader.load_tex("res://assets/textures/held/held_flask.png")
	_flask_sprite.scale = Vector2(0.85, 0.85)
	_flask_sprite.z_index = 1
	_flask_sprite.visible = false
	add_child(_flask_sprite)

	WorldShadow.attach(self, 5.5, 2.4, 1.0)
	_setup_torch_light()
	apply_camera_settings()
	_update_visuals()


func _input(event: InputEvent) -> void:
	if get_tree().paused or in_dialogue:
		return
	if event.is_action_pressed("interact"):
		var target: Node = InteractFocus.get_best_interactable(get_tree(), self)
		if target != null and target.has_method("interact"):
			target.interact()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if GameSettings.scroll_wheel_zoom and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				GameSettings.adjust_zoom(GameSettings.ZOOM_STEP)
				apply_camera_settings()
				return
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				GameSettings.adjust_zoom(-GameSettings.ZOOM_STEP)
				apply_camera_settings()
				return
	if _guard_break_timer > 0.0 or _is_dying_drag or in_dialogue:
		return
	if event.is_action_pressed("sprint"):
		var move_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if _is_sprinting:
			_is_sprinting = false
		elif move_vec != Vector2.ZERO and (_is_free_sprint_zone() or current_stamina > 5.0) and not _is_guarding and not _is_attacking and not _is_charging_heavy and not _is_rolling and _flask_drink_timer <= 0.0:
			_is_sprinting = true
	elif event.is_action_pressed("guard"):
		_aim_guard_from_event(event)
		_start_guard()
	elif event.is_action_released("guard"):
		_end_guard()
	elif event.is_action_pressed("dash"):
		_buffer_input("dash")
	elif event.is_action_pressed("attack"):
		_aim_at_mouse_if_click(event)
		_lmb_held = true
		_lmb_hold_time = 0.0
	elif event.is_action_released("attack"):
		_aim_at_mouse_if_click(event)
		if _is_charging_heavy:
			_release_heavy_thrust()
		elif _lmb_held:
			if not _try_light_attack():
				_buffer_input("attack")
		_lmb_held = false
		_lmb_hold_time = 0.0
	elif event.is_action_pressed("skill_1"):
		if not _try_cast_skill(0):
			_buffer_input("skill_1")
	elif event.is_action_pressed("skill_2"):
		if not _try_cast_skill(1):
			_buffer_input("skill_2")
	elif event.is_action_pressed("skill_3"):
		if not _try_cast_skill(2):
			_buffer_input("skill_3")
	elif event.is_action_pressed("skill_4"):
		if not _try_cast_skill(3):
			_buffer_input("skill_4")
	elif event.is_action_pressed("use_flask"):
		_try_use_flask()


func _aim_at_mouse_if_click(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse != Vector2.ZERO:
			facing_direction = to_mouse.normalized()


func _aim_at_mouse_for_skill() -> void:
	var to_mouse := get_global_mouse_position() - global_position
	if to_mouse.length() > 4.0:
		facing_direction = to_mouse.normalized()


func _aim_guard_from_event(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse != Vector2.ZERO:
			guard_direction = to_mouse.normalized()
			facing_direction = guard_direction
			return
	guard_direction = facing_direction


func _physics_process(delta: float) -> void:
	if _is_dying_drag:
		velocity = Vector2.ZERO
		return
	if in_dialogue:
		velocity = Vector2.ZERO
		_is_sprinting = false
		_lmb_held = false
		_lmb_hold_time = 0.0
		_anim_time += delta * 2.6
		_update_visuals()
		return
	if _roll_cooldown_timer > 0.0:
		_roll_cooldown_timer = maxf(0.0, _roll_cooldown_timer - delta)
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if _guard_break_timer > 0.0:
		_guard_break_timer = maxf(0.0, _guard_break_timer - delta)
	if _shield_recoil > 0.0:
		_shield_recoil = maxf(0.0, _shield_recoil - delta * 18.0)
	if _bulwark_timer > 0.0:
		_bulwark_timer = maxf(0.0, _bulwark_timer - delta)
	if _phantom_timer > 0.0:
		_phantom_timer = maxf(0.0, _phantom_timer - delta)
	if _empowered_strike_timer > 0.0:
		_empowered_strike_timer = maxf(0.0, _empowered_strike_timer - delta)
	if _parry_pose_timer > 0.0:
		_parry_pose_timer = maxf(0.0, _parry_pose_timer - delta)

	for i in range(skill_cooldowns.size()):
		if skill_cooldowns[i] > 0.0:
			skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] - delta)

	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# Sprint toggle stays on while moving and turns off automatically when stopped
	# Sprinting costs ZERO stamina in Haven or in a cleared dungeon room!
	if _is_sprinting:
		if input_dir == Vector2.ZERO or _is_guarding or _is_attacking or _is_charging_heavy or _is_rolling or _is_dash_stabbing or _guard_break_timer > 0.0 or _flask_drink_timer > 0.0:
			_is_sprinting = false
		else:
			var free_sprint: bool = _is_free_sprint_zone()
			if not free_sprint:
				var drain := sprint_stamina_cost_per_sec * delta
				if current_stamina <= drain:
					current_stamina = 0.0
					stamina_changed.emit(current_stamina, max_stamina)
					_stamina_regen_timer = stamina_regen_delay
					_is_sprinting = false
				else:
					current_stamina -= drain
					stamina_changed.emit(current_stamina, max_stamina)
					_stamina_regen_timer = stamina_regen_delay
			if _is_sprinting:
				_sprint_dust_timer += delta
				if _sprint_dust_timer >= 0.11:
					_sprint_dust_timer = 0.0
					CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0, 5), -input_dir, Color(0.82, 0.86, 0.84, 0.65), 2, 0.6, 12.0, 24.0)

	# Tick Monster Hunter Wilds 2.0s gradual healing potion drink
	if _flask_drink_timer > 0.0:
		_update_flask_drinking(delta)

	# Tick per-weapon combo perfect-timing ("ting!") stamina-discount window
	if _combo_sweet_lead_timer > 0.0:
		_combo_sweet_lead_timer -= delta
		if _combo_sweet_lead_timer <= 0.0 and not _combo_sweet_played:
			_combo_sweet_played = true
			_combo_sweet_active = true
			var sweet_params: Vector2 = _get_combo_sweet_params()
			_combo_sweet_timer = sweet_params.y
			SfxPlayer.play(self, "combo_ting", 0.025, -6.0)
			CombatVfx.spawn_sparks(get_parent(), global_position + facing_direction * 11.0, facing_direction, Color(1.0, 0.94, 0.56, 0.92), 3, 0.7, 14.0, 28.0)
	if _combo_sweet_active:
		_combo_sweet_timer -= delta
		if _combo_sweet_timer <= 0.0:
			_combo_sweet_active = false
	if _spam_decay_timer > 0.0:
		_spam_decay_timer -= delta
		if _spam_decay_timer <= 0.0:
			_spam_strike_count = 0

	_update_stamina(delta)
	_update_mana(delta)
	if _buffer_timer > 0.0:
		_buffer_timer = maxf(0.0, _buffer_timer - delta)
		if _buffer_timer <= 0.0:
			_buffered_action = ""
	_squash_scale = _squash_scale.lerp(Vector2.ONE, minf(1.0, delta * 16.0))
	if _weapon_show_timer > 0.0:
		_weapon_show_timer = maxf(0.0, _weapon_show_timer - delta)
	var want_weapon_vis: bool = (_is_attacking or _is_charging_heavy or _is_dash_stabbing or _weapon_show_timer > 0.0)
	_weapon_vis_alpha = move_toward(_weapon_vis_alpha, 1.0 if want_weapon_vis else 0.0, delta * (14.0 if want_weapon_vis else 7.5))
	var want_shield_vis: bool = _is_guarding and (_has_offhand_shield or not weapon_two_handed)
	_shield_vis_alpha = move_toward(_shield_vis_alpha, 1.0 if want_shield_vis else 0.0, delta * (16.0 if want_shield_vis else 8.0))

	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
	if _parry_dash_timer > 0.0:
		_parry_dash_timer = maxf(0.0, _parry_dash_timer - delta)
		_thrust_lunge_velocity = _thrust_lunge_velocity.move_toward(Vector2.ZERO, 420.0 * delta)
	else:
		_thrust_lunge_velocity = _thrust_lunge_velocity.move_toward(Vector2.ZERO, 900.0 * delta)

	if _is_guarding and not Input.is_action_pressed("guard"):
		_end_guard()

	# Hold LMB (> 0.20s) transitions smoothly into 3-Stage Charged Heavy; quick tap fires Light Combo
	if _lmb_held and not _is_charging_heavy:
		if not Input.is_action_pressed("attack"):
			_lmb_held = false
			_lmb_hold_time = 0.0
			if not _try_light_attack():
				_buffer_input("attack")
		else:
			_lmb_hold_time += delta
			if _lmb_hold_time >= 0.20:
				_start_heavy_charge()

	if _is_charging_heavy:
		if not Input.is_action_pressed("attack"):
			_lmb_held = false
			_lmb_hold_time = 0.0
			_release_heavy_thrust()
		else:
			var max_ct := 1.60 if weapon_style == "greatsword" else heavy_max_charge_time
			_heavy_charge_time = minf(max_ct, _heavy_charge_time + delta)
			var to_mouse_ch := get_global_mouse_position() - global_position
			if to_mouse_ch.length() > 3.0:
				facing_direction = to_mouse_ch.normalized()
			elif input_dir != Vector2.ZERO:
				facing_direction = input_dir.normalized()

			var ratio := clampf(_heavy_charge_time / max_ct, 0.0, 1.0)
			_charge_bar_bg.visible = true
			_charge_bar_fill.size.x = 14.0 * ratio
			var new_stage := 1
			if ratio >= 0.92:
				new_stage = 3
			elif ratio >= 0.50:
				new_stage = 2
			if new_stage > _heavy_charge_stage:
				_heavy_charge_stage = new_stage
				var tip_pos := global_position + facing_direction * 8.0
				if new_stage == 2:
					_charge_bar_fill.color = Color(1.0, 0.78, 0.28, 1.0)
					CombatVfx.spawn_ring(get_parent(), tip_pos, Color(1.0, 0.78, 0.28, 0.85), 4.0, 18.0, 0.14)
					SfxPlayer.play(self, "click", 0.08)
				elif new_stage == 3:
					_heavy_full_notified = true
					_charge_bar_fill.color = Color(1.0, 0.96, 0.55, 1.0)
					CombatVfx.spawn_ring(get_parent(), tip_pos, Color(1.0, 0.92, 0.35, 0.95), 6.0, 28.0, 0.18)
					CombatVfx.spawn_sparks(get_parent(), tip_pos, facing_direction, Color(1.0, 0.92, 0.40, 1.0), 10, 2.4, 26.0, 58.0)
					SfxPlayer.play(self, "parry", 0.08)

	if _is_guarding:
		if _parry_window_timer > 0.0:
			_parry_window_timer = maxf(0.0, _parry_window_timer - delta)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			var to_mouse := get_global_mouse_position() - global_position
			if to_mouse != Vector2.ZERO:
				guard_direction = to_mouse.normalized()
				facing_direction = guard_direction
		elif input_dir != Vector2.ZERO:
			guard_direction = input_dir.normalized()
			facing_direction = guard_direction
	elif not _is_rolling and not _is_dash_stabbing and not _is_attacking and not _is_charging_heavy and _guard_break_timer <= 0.0:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse.length() > 3.0:
			facing_direction = to_mouse.normalized()
		elif input_dir != Vector2.ZERO:
			facing_direction = input_dir.normalized()

	if _guard_break_timer <= 0.0 and Input.is_action_just_pressed("dash") and not _is_rolling and not _is_dash_stabbing and _roll_cooldown_timer <= 0.0 and _can_roll_cancel():
		if _consume_stamina(roll_stamina_cost):
			_start_roll(input_dir)

	if _is_attacking:
		if _swing_windup_timer > 0.0:
			_swing_windup_timer -= delta
			if _swing_windup_timer <= 0.0:
				_begin_swing_active()
		elif _swing_active_timer > 0.0:
			_swing_active_timer -= delta
			if _swing_active_timer <= 0.0:
				_sword_hitbox.deactivate()
				_heavy_hitbox.deactivate()
				_slash_visual.visible = false
				if not _is_heavy_thrusting:
					_arm_combo_sweet_spot()
				if _swing_recovery_timer <= 0.0:
					_end_attack()
		elif _swing_recovery_timer > 0.0:
			_swing_recovery_timer -= delta
			if _swing_recovery_timer <= 0.0:
				_end_attack()
		else:
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				if not _is_heavy_thrusting and weapon_style in ["bow", "crossbow", "staff", "wand", "book"]:
					_arm_combo_sweet_spot()
				_end_attack()

	if _is_dash_stabbing:
		velocity = _dash_stab_dir * _dash_stab_speed
		_dash_stab_timer -= delta
		_check_dash_stab_hits()
		if _dash_stab_timer <= 0.0:
			_end_dash_stab()
	elif _is_rolling:
		velocity = _roll_direction * roll_speed
		_roll_timer -= delta
		_roll_ghost_timer += delta
		_break_destructibles_on_roll()
		if _roll_ghost_timer >= 0.07:
			_roll_ghost_timer = 0.0
			_spawn_roll_ghost()
		if _roll_timer <= 0.0:
			_end_roll()
	elif _guard_break_timer > 0.0:
		velocity = _knockback_velocity
	else:
		var mult := 1.0
		if _flask_drink_timer > 0.0:
			mult = 0.58
		elif _is_guarding:
			mult = guard_move_multiplier
		elif _is_charging_heavy:
			mult = charge_move_multiplier
		elif _is_attacking:
			mult = attack_move_multiplier
		elif _is_sprinting:
			mult = sprint_speed_multiplier
		var buff_spd := 1.24 if _phantom_timer > 0.0 else 1.0
		var status_spd := 1.0
		var se_node := get_node_or_null("StatusEffectComponent")
		if se_node != null and se_node.has_method("get_speed_multiplier"):
			status_spd = float(se_node.get_speed_multiplier())
		velocity = (input_dir * move_speed * mult * _armor_move_mult * buff_spd * status_spd) + _thrust_lunge_velocity + _knockback_velocity

	# Soft separation from enemies when not rolling/dashing so Hero never gets stuck inside monsters
	if not _is_rolling and not _is_dash_stabbing:
		var sep_push: Vector2 = Vector2.ZERO
		for enode in get_tree().get_nodes_in_group("enemy"):
			var e2d := enode as Node2D
			if e2d == null or not is_instance_valid(e2d):
				continue
			var ehc := e2d.get_node_or_null("HealthComponent")
			if ehc != null and ehc.has_method("is_dead") and ehc.is_dead():
				continue
			var min_sep: float = 22.0 if e2d.is_in_group("boss") else 13.0
			var diff: Vector2 = global_position - e2d.global_position
			var dist: float = diff.length()
			if dist < min_sep:
				var push_dir: Vector2 = (diff / dist) if dist > 0.01 else Vector2.DOWN
				sep_push += push_dir * ((min_sep - dist) * 7.5)
		if sep_push.length_squared() > 0.01:
			velocity += sep_push.limit_length(110.0)
	move_and_slide()
	_consume_buffered_input(input_dir)
	var speed := velocity.length()
	if speed > 22.0 and not _is_rolling and not _is_dash_stabbing:
		_step_sfx_timer -= delta
		if _step_sfx_timer <= 0.0:
			_step_sfx_timer = 0.24 if _is_sprinting else 0.34
			var step_id := "step_stone" if (global_position.x < -240.0 and global_position.y < -180.0) or (absf(global_position.x) < 100.0 and absf(global_position.y) < 64.0) else "step_grass"
			SfxPlayer.play(self, step_id, 0.14, -10.0)
	else:
		_step_sfx_timer = 0.08
	_anim_time += delta * (11.5 if speed > 15.0 else 2.6)
	_update_parry_indicator()
	_update_visuals()


func _update_stamina(delta: float) -> void:
	if (_is_sprinting and not _is_free_sprint_zone()) or _is_charging_heavy:
		return
	if _stamina_regen_timer > 0.0:
		_stamina_regen_timer = maxf(0.0, _stamina_regen_timer - delta)
		return
	if current_stamina < max_stamina:
		var rate := stamina_regen_rate * (guard_stamina_regen_multiplier if _is_guarding else 1.0)
		current_stamina = minf(max_stamina, current_stamina + rate * delta)
		stamina_changed.emit(current_stamina, max_stamina)


func _update_mana(delta: float) -> void:
	if _mana_regen_timer > 0.0:
		_mana_regen_timer = maxf(0.0, _mana_regen_timer - delta)
		return
	if current_mana < max_mana:
		current_mana = minf(max_mana, current_mana + mana_regen_rate * delta)
		mana_changed.emit(current_mana, max_mana)


func _consume_stamina(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if current_stamina < cost:
		return false
	current_stamina = maxf(0.0, current_stamina - cost)
	_stamina_regen_timer = stamina_regen_delay
	stamina_changed.emit(current_stamina, max_stamina)
	return true


func _consume_mana(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if current_mana < cost:
		return false
	current_mana = maxf(0.0, current_mana - cost)
	_mana_regen_timer = mana_regen_delay
	mana_changed.emit(current_mana, max_mana)
	return true


func _is_ranged_weapon() -> bool:
	return weapon_style in ["bow", "staff", "wand", "crossbow", "book"]


func _get_parry_archetype() -> String:
	if weapon_style in ["staff", "wand", "book"]:
		return "mage"
	if weapon_style in ["bow", "crossbow"]:
		return "ranger_bow"
	if weapon_style == "daggers":
		return "ranger_dagger"
	return "knight"


func _is_free_sprint_zone() -> bool:
	var world := get_parent()
	if world == null:
		return true
	var drm := world.get_node_or_null("DungeonRunManager")
	if drm == null:
		return true
	if "is_in_run" in drm and not bool(drm.is_in_run):
		return true
	if drm.has_method("is_room_cleared") and bool(drm.is_room_cleared()):
		return true
	return false


func _get_combo_sweet_params() -> Vector2:
	# Strict timing windows: Vector2(lead_delay, strict_sweet_window)
	match weapon_style:
		"greatsword", "melee_2h":
			return Vector2(0.13, 0.15)
		"daggers", "dual_swords", "unarmed":
			return Vector2(0.06, 0.12)
		"bow", "staff", "book", "wand", "crossbow":
			return Vector2(0.08, 0.13)
		_:
			return Vector2(0.08, 0.13)


func _arm_combo_sweet_spot() -> void:
	if _mash_locked_sweet:
		_mash_locked_sweet = false
		_combo_sweet_lead_timer = 0.0
		_combo_sweet_played = true
		_combo_sweet_active = false
		_combo_sweet_timer = 0.0
		return
	var params: Vector2 = _get_combo_sweet_params()
	_combo_sweet_lead_timer = params.x
	_combo_sweet_played = false
	_combo_sweet_active = false
	_combo_sweet_timer = 0.0


func _spawn_mage_forcefield(dir: Vector2) -> void:
	if get_parent() == null:
		return
	var norm: Vector2 = dir.normalized() if dir.length() > 0.01 else facing_direction
	var ff := Node2D.new()
	ff.name = "MageForceField"
	ff.global_position = global_position + norm * 14.0
	ff.rotation = norm.angle()
	ff.z_index = 18
	# Crisp 32-bit pixel-art curved arcane barrier (24x32)
	var img := Image.create(24, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var col_core := Color(0.88, 0.96, 1.0, 0.96)
	var col_mid := Color(0.45, 0.78, 1.0, 0.88)
	var col_rim := Color(0.62, 0.42, 1.0, 0.85)
	var col_ink := Color(0.14, 0.10, 0.28, 0.92)
	for y in range(32):
		var ny: float = (float(y) - 15.5) / 14.5
		if absf(ny) > 1.0:
			continue
		var arc_x: int = int(roundf(16.0 - ny * ny * 7.5))
		for dx in range(-3, 4):
			var px: int = arc_x + dx
			if px < 0 or px >= 24:
				continue
			var c: Color = col_ink
			if abs(dx) == 0:
				c = col_core
			elif abs(dx) == 1:
				c = col_mid if (y % 2 == 0) else col_core
			elif abs(dx) == 2:
				c = col_rim
			img.set_pixel(px, y, c)
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = ImageTexture.create_from_image(img)
	ff.add_child(sp)
	get_parent().add_child(ff)
	ff.scale = Vector2(0.4, 0.4)
	var tw := ff.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ff, "scale", Vector2(1.18, 1.18), 0.10).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(ff, "modulate:a", 0.0, 0.34).set_delay(0.18)
	tw.finished.connect(ff.queue_free)


func _play_hero_parry_pose(dir: Vector2, arch: String) -> void:
	_parry_pose_timer = 0.34
	_weapon_show_timer = maxf(_weapon_show_timer, 0.40)
	_weapon_vis_alpha = 1.0
	_attack_pivot.rotation = dir.angle()
	if _sword_tween != null and _sword_tween.is_running():
		_sword_tween.kill()
	if _offhand_tween != null and _offhand_tween.is_running():
		_offhand_tween.kill()
	_sword_tween = create_tween()
	_sword_tween.set_parallel(true)
	if arch == "mage":
		_sword_visual.position = Vector2(8.0, -2.0)
		_sword_visual.rotation = -0.75
		_sword_tween.tween_property(_sword_visual, "position", Vector2(14.0, 0.0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		_sword_tween.tween_property(_sword_visual, "rotation", -0.20, 0.14).set_ease(Tween.EASE_OUT)
	elif arch == "ranger_bow":
		_sword_visual.position = Vector2(14.0, 0.0)
		_sword_visual.rotation = 0.0
		_sword_tween.tween_property(_sword_visual, "position", Vector2(7.0, 0.0), 0.16).set_ease(Tween.EASE_OUT)
	elif arch == "ranger_dagger" and _is_dual_wield():
		_sword_visual.position = Vector2(12.0, 4.0)
		_sword_visual.rotation = -1.10
		_offhand_sword_visual.position = Vector2(12.0, -4.0)
		_offhand_sword_visual.rotation = 1.10
		_sword_tween.tween_property(_sword_visual, "rotation", 1.35, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		_sword_tween.tween_property(_offhand_sword_visual, "rotation", -1.35, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	else:
		_sword_visual.position = Vector2(12.0, -3.0)
		_sword_visual.rotation = -1.55
		_sword_tween.tween_property(_sword_visual, "rotation", 1.45, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


func _start_guard() -> void:
	if _is_rolling or _is_dash_stabbing or _guard_break_timer > 0.0 or _is_dying_drag:
		return
	_cancel_flask_drink()
	_is_sprinting = false
	if _is_attacking:
		_end_attack()
	if _is_charging_heavy:
		_cancel_heavy_charge()

	var arch: String = _get_parry_archetype()

	# Active Parry 1 (Knight ONLY): Incoming melee / smash / radial attack -> counter-dash!
	if arch == "knight" and _counter_target != null and is_instance_valid(_counter_target):
		if _counter_target.has_method("is_parryable_now") and _counter_target.is_parryable_now():
			_execute_active_counter(_counter_target)
			return

	# Active Parry 2 (Incoming projectile): class-specific ranged parry / perfect block
	if _counter_projectile != null and is_instance_valid(_counter_projectile):
		_execute_projectile_parry(_counter_projectile)
		return

	var guard_cost: float = guard_raise_stamina_cost * float(_tree_mods.get("stam_cost_mult", 1.0))
	if current_stamina < guard_cost:
		CombatVfx.spawn_popup(get_parent(), global_position, "LOW STAM", Color(1.0, 0.82, 0.35, 1.0))
		return
	_guard_raise_stamina_spent = guard_cost
	_consume_stamina(guard_cost)
	_is_guarding = true
	_parry_window_timer = parry_window
	_shield_aura.visible = true
	SfxPlayer.play(self, "guard_raise", 0.07, -2.5)
	var shield_pos := global_position + guard_direction * 9.0
	CombatVfx.spawn_ring(get_parent(), shield_pos, Color(0.55, 0.96, 1.0, 0.55), 5.0, 16.0, 0.14)


func _break_destructibles_on_roll() -> void:
	var probe_pos: Vector2 = global_position + _roll_direction * 4.0
	for node in get_tree().get_nodes_in_group("destructible_prop"):
		var prop := node as Node2D
		if prop == null or not is_instance_valid(prop):
			continue
		if prop.global_position.distance_to(probe_pos) <= 19.0 and prop.has_method("break_prop"):
			prop.call("break_prop", _roll_direction * 145.0)


func _execute_projectile_parry(proj: Node2D) -> void:
	_counter_projectile = null
	if _parry_indicator != null and _parry_indicator.has_method("set_active"):
		_parry_indicator.set_active(false)
	_is_guarding = false
	_parry_window_timer = 0.0
	_shield_aura.visible = false
	_shield_recoil = 2.2
	_hurtbox.set_invincible_for(0.42)
	_hit_flash_timer = 0.14

	var arch: String = _get_parry_archetype()
	var to_proj: Vector2 = proj.global_position - global_position
	var dir_to_proj: Vector2 = to_proj.normalized() if to_proj.length() > 0.01 else facing_direction
	var shooter_node: Node2D = proj.shooter if ("shooter" in proj and proj.shooter is Node2D and is_instance_valid(proj.shooter)) else null
	facing_direction = dir_to_proj
	guard_direction = dir_to_proj
	_attack_pivot.rotation = dir_to_proj.angle()
	var shield_pos := global_position + dir_to_proj * 12.0

	if arch == "knight":
		# Knight Perfect Block vs Ranged: cleanly stops projectile, no dash, no reflect, no attacker stun
		current_stamina = minf(max_stamina, current_stamina + _guard_raise_stamina_spent)
		_guard_raise_stamina_spent = 0.0
		stamina_changed.emit(current_stamina, max_stamina)
		SfxPlayer.play(self, "block", 0.04)
		add_screen_shake(2.6)
		_apply_hitstop(0.05)
		_squash_scale = Vector2(0.88, 1.12)
		_shield_vis_alpha = 1.0
		if proj.has_method("stop_cleanly"):
			proj.stop_cleanly(Color(0.85, 0.94, 1.0, 1.0))
		else:
			proj.queue_free()
		CombatVfx.spawn_ring(get_parent(), shield_pos, Color(0.82, 0.94, 1.0, 0.90), 5.0, 24.0, 0.18)
		CombatVfx.spawn_popup(get_parent(), global_position, "PERFECT BLOCK", Color(0.82, 0.94, 1.0, 1.0))
		return

	# Full Parry (Mage / Ranger Bow / Ranger Daggers): longer slow-mo + subtle zoom + stance
	current_stamina = minf(max_stamina, current_stamina + parry_stamina_refund * 0.65)
	stamina_changed.emit(current_stamina, max_stamina)
	SfxPlayer.play(self, "parry", 0.04)
	add_screen_shake(4.4)
	_apply_parry_slowmo(0.38)
	CombatVfx.spawn_impact_frame(get_tree(), Color(0.75, 0.96, 1.0, 0.36), 0.055)
	_play_hero_parry_pose(dir_to_proj, arch)

	if arch == "mage":
		# Mage Parry: small arcane force field stops ranged attack cleanly, NO dash
		_squash_scale = Vector2(0.90, 1.14)
		_spawn_mage_forcefield(dir_to_proj)
		if proj.has_method("stop_cleanly"):
			proj.stop_cleanly(Color(0.65, 0.88, 1.0, 1.0))
		else:
			proj.queue_free()
		CombatVfx.spawn_ring(get_parent(), shield_pos, Color(0.58, 0.82, 1.0, 0.95), 6.0, 34.0, 0.24)
		CombatVfx.spawn_sparks(get_parent(), shield_pos, dir_to_proj, Color(0.76, 0.62, 1.0, 1.0), 14, 1.8, 30.0, 74.0)
		CombatVfx.spawn_popup(get_parent(), global_position, "ARCANE WARD!", Color(0.68, 0.90, 1.0, 1.0))
	elif arch == "ranger_bow":
		# Ranger Bow/Crossbow Parry: stops incoming shot and fires a counter-attack shot at the attacker!
		_squash_scale = Vector2(0.84, 1.18)
		if proj.has_method("stop_cleanly"):
			proj.stop_cleanly(Color(1.0, 0.92, 0.45, 1.0))
		else:
			proj.queue_free()
		var aim_dir: Vector2 = (shooter_node.global_position - global_position).normalized() if shooter_node != null else dir_to_proj
		facing_direction = aim_dir
		guard_direction = aim_dir
		var counter_dmg: int = maxi(18, int(roundf(float(attack_power) * 1.15 * float(_tree_mods.get("atk_mult", 1.0)))))
		_fire_hero_projectile(aim_dir, counter_dmg, weapon_knockback * 1.35, Color(1.0, 0.94, 0.48, 1.0))
		CombatVfx.spawn_thrust_beam(get_parent(), global_position + aim_dir * 8.0, aim_dir, 92.0, 7.0, Color(1.0, 0.92, 0.45, 0.92), 0.22)
		CombatVfx.spawn_ring(get_parent(), shield_pos, Color(1.0, 0.92, 0.45, 0.95), 6.0, 36.0, 0.22)
		CombatVfx.spawn_popup(get_parent(), global_position, "COUNTER SHOT!", Color(1.0, 0.94, 0.48, 1.0))
	else:
		# Ranger Daggers Parry: deflects shot and dashes aggressively toward the attacker!
		var dash_dir: Vector2 = (shooter_node.global_position - global_position).normalized() if shooter_node != null else dir_to_proj
		var dash_dist: float = global_position.distance_to(shooter_node.global_position) if shooter_node != null else 90.0
		facing_direction = dash_dir
		guard_direction = dash_dir
		_thrust_lunge_velocity = dash_dir * clampf(dash_dist * 4.2, 240.0, 360.0)
		_parry_dash_timer = 0.25
		_spawn_roll_ghost()
		_squash_scale = Vector2(1.24, 0.78)
		if proj.has_method("deflect_by_parry"):
			proj.deflect_by_parry(self)
		CombatVfx.spawn_ring(get_parent(), shield_pos, Color(0.55, 0.96, 1.0, 0.95), 6.0, 38.0, 0.22)
		CombatVfx.spawn_sparks(get_parent(), shield_pos, dash_dir, Color(1.0, 0.92, 0.45, 1.0), 14, 1.8, 36.0, 82.0)
		CombatVfx.spawn_popup(get_parent(), global_position, "SHADOW PARRY!", Color(0.62, 0.98, 1.0, 1.0))

	for comp_node in get_tree().get_nodes_in_group("companion"):
		if comp_node != null and is_instance_valid(comp_node) and comp_node.has_method("on_hero_parry"):
			comp_node.on_hero_parry()


func _execute_active_counter(target: Node2D) -> void:
	_counter_target = null
	if _parry_indicator != null and _parry_indicator.has_method("set_active"):
		_parry_indicator.set_active(false)
	_is_guarding = false
	_parry_window_timer = 0.0
	_shield_aura.visible = false
	_shield_recoil = 2.4
	_hurtbox.set_invincible_for(0.48)
	current_stamina = minf(max_stamina, current_stamina + parry_stamina_refund)
	stamina_changed.emit(current_stamina, max_stamina)
	_hit_flash_timer = 0.16
	SfxPlayer.play(self, "parry", 0.04)
	add_screen_shake(5.2)
	_apply_parry_slowmo(0.42)
	CombatVfx.spawn_impact_frame(get_tree(), Color(1.0, 0.88, 0.82, 0.40), 0.06)

	var rel := target.global_position - global_position
	var dist := rel.length()
	var to_atk := rel.normalized() if dist > 0.01 else facing_direction
	facing_direction = to_atk
	guard_direction = to_atk
	# Decisive counter-dash toward melee/smash/radial attacker
	var snap_speed := clampf(dist * 6.4, 230.0, 370.0) if dist > 16.0 else 145.0
	_thrust_lunge_velocity = to_atk * snap_speed
	_parry_dash_timer = 0.26
	_spawn_roll_ghost()
	_attack_pivot.rotation = to_atk.angle()
	_squash_scale = Vector2(1.24, 0.78)
	_play_hero_parry_pose(to_atk, "knight")

	# Interrupt the enemy's windup/attack & trigger enemy weapon-parried recoil animation
	if target.has_method("on_parried"):
		target.on_parried(self)

	var riposte_dmg := maxi(14, int(roundf(float(attack_power) * 0.95 * float(_tree_mods.get("atk_mult", 1.0)))))
	var riposte_landed := false
	var enemy_hb := target.get_node_or_null("HurtboxComponent")
	if enemy_hb != null and enemy_hb.has_method("receive_hit"):
		riposte_landed = enemy_hb.receive_hit(riposte_dmg, to_atk * 185.0, self)

	var mid_pos := global_position + to_atk * minf(16.0, dist * 0.5)
	CombatVfx.spawn_ring(get_parent(), mid_pos, Color(1.0, 0.88, 0.42, 0.95), 7.0, 44.0, 0.26)
	CombatVfx.spawn_sparks(get_parent(), target.global_position, to_atk, Color(1.0, 0.92, 0.48, 1.0), 16, 2.0, 38.0, 88.0)
	if riposte_landed:
		CombatVfx.spawn_popup(get_parent(), global_position, "PARRY! -%d" % riposte_dmg, Color(1.0, 0.92, 0.42, 1.0))
		_apply_posture_and_execution(target, riposte_dmg, 55.0)
	else:
		CombatVfx.spawn_popup(get_parent(), global_position, "PARRY!", Color(1.0, 0.92, 0.42, 1.0))

	for comp_node in get_tree().get_nodes_in_group("companion"):
		if comp_node != null and is_instance_valid(comp_node) and comp_node.has_method("on_hero_parry"):
			comp_node.on_hero_parry()


func _end_guard() -> void:
	_is_guarding = false
	_parry_window_timer = 0.0
	_shield_aura.visible = false


func evaluate_incoming_hit(amount: int, knockback: Vector2, source: Node2D) -> String:
	if not _is_guarding or _guard_break_timer > 0.0:
		return "hit"

	var incoming_from := Vector2.ZERO
	if source != null and is_instance_valid(source):
		incoming_from = (source.global_position - global_position).normalized()
	elif knockback != Vector2.ZERO:
		incoming_from = -knockback.normalized()

	if incoming_from != Vector2.ZERO and incoming_from.dot(guard_direction) < guard_frontal_dot:
		return "hit"

	var shield_world_pos := global_position + (guard_direction * 10.0)
	var arch: String = _get_parry_archetype()
	var is_ranged_hit: bool = false
	if source != null and is_instance_valid(source):
		if source.is_in_group("enemy_projectile") or source.global_position.distance_to(global_position) > 125.0:
			is_ranged_hit = true

	# Ranger (Bow / Daggers) can PERFECT BLOCK melee attacks (zero damage, stamina refund), but CANNOT parry them.
	if (arch == "ranger_bow" or arch == "ranger_dagger") and not is_ranged_hit and _parry_window_timer > 0.0:
		_parry_window_timer = 0.0
		_shield_recoil = 2.2
		_hurtbox.set_invincible_for(0.32)
		if _guard_raise_stamina_spent > 0.0:
			current_stamina = minf(max_stamina, current_stamina + _guard_raise_stamina_spent)
			_guard_raise_stamina_spent = 0.0
			stamina_changed.emit(current_stamina, max_stamina)
		SfxPlayer.play(self, "block", 0.04)
		add_screen_shake(2.4)
		_apply_hitstop(0.05)
		_squash_scale = Vector2(0.88, 1.12)
		CombatVfx.spawn_ring(get_parent(), shield_world_pos, Color(0.80, 0.94, 1.0, 0.95), 5.0, 22.0, 0.18)
		CombatVfx.spawn_popup(get_parent(), global_position, "PERFECT BLOCK", Color(0.82, 0.94, 1.0, 1.0))
		return "blocked"

	# Mage & Ranger (Bow / Daggers) can ONLY parry ranged attacks; melee hits are partially warded.
	if arch != "knight" and not (_parry_window_timer > 0.0 and is_ranged_hit):
		var ward_stam: float = 16.0
		_stamina_regen_timer = stamina_regen_delay
		if current_stamina >= ward_stam:
			current_stamina = maxf(0.0, current_stamina - ward_stam)
			stamina_changed.emit(current_stamina, max_stamina)
			_ranged_partial_block_active = true
			SfxPlayer.play(self, "block", 0.10)
			CombatVfx.spawn_ring(get_parent(), shield_world_pos, Color(0.72, 0.56, 1.0, 0.72), 5.0, 18.0, 0.16)
			CombatVfx.spawn_popup(get_parent(), global_position, "WARDED", Color(0.78, 0.68, 1.0, 1.0))
		else:
			current_stamina = 0.0
			stamina_changed.emit(current_stamina, max_stamina)
			_end_guard()
		return "hit"

	if _parry_window_timer > 0.0:
		_parry_window_timer = 0.0
		_shield_recoil = 2.2
		_hurtbox.set_invincible_for(0.42)
		var dash_dir := incoming_from if incoming_from != Vector2.ZERO else guard_direction
		if dash_dir != Vector2.ZERO:
			facing_direction = dash_dir
			guard_direction = dash_dir
			_attack_pivot.rotation = dash_dir.angle()

		if is_ranged_hit:
			if arch == "knight":
				# Knight Perfect Block vs Ranged: stops projectile cleanly, no dash, no reflect, no stun
				current_stamina = minf(max_stamina, current_stamina + _guard_raise_stamina_spent)
				_guard_raise_stamina_spent = 0.0
				stamina_changed.emit(current_stamina, max_stamina)
				SfxPlayer.play(self, "block", 0.04)
				add_screen_shake(2.4)
				_apply_hitstop(0.05)
				CombatVfx.spawn_ring(get_parent(), shield_world_pos, Color(0.82, 0.94, 1.0, 0.92), 5.0, 24.0, 0.18)
				CombatVfx.spawn_popup(get_parent(), global_position, "PERFECT BLOCK", Color(0.82, 0.94, 1.0, 1.0))
				return "blocked"
			# Mage / Ranger Bow / Ranger Daggers ranged parry
			var parry_refund_r: float = _guard_raise_stamina_spent + parry_stamina_refund * 0.65
			_guard_raise_stamina_spent = 0.0
			current_stamina = minf(max_stamina, current_stamina + parry_refund_r)
			stamina_changed.emit(current_stamina, max_stamina)
			_hit_flash_timer = 0.14
			SfxPlayer.play(self, "parry", 0.04)
			add_screen_shake(4.4)
			_apply_parry_slowmo(0.38)
			CombatVfx.spawn_impact_frame(get_tree(), Color(0.75, 0.96, 1.0, 0.38), 0.055)
			_play_hero_parry_pose(dash_dir, arch)
			var shooter_n: Node2D = source.shooter if (source != null and is_instance_valid(source) and "shooter" in source and source.shooter is Node2D and is_instance_valid(source.shooter)) else null
			if arch == "mage":
				_spawn_mage_forcefield(dash_dir)
				CombatVfx.spawn_popup(get_parent(), global_position, "ARCANE WARD!", Color(0.68, 0.90, 1.0, 1.0))
				for comp_node in get_tree().get_nodes_in_group("companion"):
					if comp_node != null and is_instance_valid(comp_node) and comp_node.has_method("on_hero_parry"):
						comp_node.on_hero_parry()
				return "blocked"
			elif arch == "ranger_bow":
				var aim_d: Vector2 = (shooter_n.global_position - global_position).normalized() if shooter_n != null else dash_dir
				var c_dmg: int = maxi(18, int(roundf(float(attack_power) * 1.15 * float(_tree_mods.get("atk_mult", 1.0)))))
				_fire_hero_projectile(aim_d, c_dmg, weapon_knockback * 1.35, Color(1.0, 0.94, 0.48, 1.0))
				CombatVfx.spawn_thrust_beam(get_parent(), global_position + aim_d * 8.0, aim_d, 92.0, 7.0, Color(1.0, 0.92, 0.45, 0.92), 0.22)
				CombatVfx.spawn_popup(get_parent(), global_position, "COUNTER SHOT!", Color(1.0, 0.94, 0.48, 1.0))
				for comp_node in get_tree().get_nodes_in_group("companion"):
					if comp_node != null and is_instance_valid(comp_node) and comp_node.has_method("on_hero_parry"):
						comp_node.on_hero_parry()
				return "blocked"
			else:
				var d_dir: Vector2 = (shooter_n.global_position - global_position).normalized() if shooter_n != null else dash_dir
				_thrust_lunge_velocity = d_dir * 280.0
				_parry_dash_timer = 0.24
				_spawn_roll_ghost()
				CombatVfx.spawn_popup(get_parent(), global_position, "SHADOW PARRY!", Color(0.62, 0.98, 1.0, 1.0))
				for comp_node in get_tree().get_nodes_in_group("companion"):
					if comp_node != null and is_instance_valid(comp_node) and comp_node.has_method("on_hero_parry"):
						comp_node.on_hero_parry()
				return "parried"
		else:
			# Knight Melee / Smash / Radial Parry: counter-dash + riposte + enemy weapon recoil!
			var parry_refund_total: float = _guard_raise_stamina_spent + parry_stamina_refund
			_guard_raise_stamina_spent = 0.0
			current_stamina = minf(max_stamina, current_stamina + parry_refund_total)
			stamina_changed.emit(current_stamina, max_stamina)
			_hit_flash_timer = 0.16
			SfxPlayer.play(self, "parry", 0.04)
			add_screen_shake(5.2)
			_apply_parry_slowmo(0.42)
			CombatVfx.spawn_impact_frame(get_tree(), Color(0.75, 0.96, 1.0, 0.42), 0.06)
			CombatVfx.spawn_ring(get_parent(), shield_world_pos, Color(0.42, 0.92, 1.0, 0.95), 8.0, 46.0, 0.24)
			CombatVfx.spawn_sparks(get_parent(), shield_world_pos, guard_direction, Color(1.0, 0.92, 0.45, 1.0), 16, 2.2, 42.0, 92.0)
			_squash_scale = Vector2(1.22, 0.80)
			_spawn_roll_ghost()
			_play_hero_parry_pose(dash_dir, "knight")
			var riposte_landed := false
			var riposte_dmg := maxi(14, int(roundf(float(attack_power) * 0.95 * float(_tree_mods.get("atk_mult", 1.0)))))
			if source != null and is_instance_valid(source):
				var src_dist := source.global_position.distance_to(global_position)
				if source.has_method("on_parried"):
					source.on_parried(self)
				var to_atk := (source.global_position - global_position).normalized()
				if to_atk != Vector2.ZERO:
					facing_direction = to_atk
					guard_direction = to_atk
					_thrust_lunge_velocity = to_atk * clampf(src_dist * 6.4, 230.0, 370.0)
					_parry_dash_timer = 0.26
					_attack_pivot.rotation = to_atk.angle()
				var enemy_hb := source.get_node_or_null("HurtboxComponent")
				if enemy_hb != null and enemy_hb.has_method("receive_hit"):
					riposte_landed = enemy_hb.receive_hit(riposte_dmg, to_atk * 180.0, self)
					if riposte_landed:
						CombatVfx.spawn_ring(get_parent(), source.global_position, Color(1.0, 0.92, 0.42, 0.92), 6.0, 32.0, 0.20)
						CombatVfx.spawn_sparks(get_parent(), source.global_position, to_atk, Color(0.55, 0.96, 1.0, 1.0), 10, 1.6, 36.0, 82.0)
			if riposte_landed:
				CombatVfx.spawn_popup(get_parent(), global_position, "PARRY! -%d" % riposte_dmg, Color(0.52, 0.98, 1.0, 1.0))
			else:
				CombatVfx.spawn_popup(get_parent(), global_position, "PARRY!", Color(1.0, 0.92, 0.35, 1.0))
			for comp_node in get_tree().get_nodes_in_group("companion"):
				if comp_node != null and is_instance_valid(comp_node) and comp_node.has_method("on_hero_parry"):
					comp_node.on_hero_parry()
			return "parried"

	var stamina_cost := float(amount) * block_stamina_multiplier
	_stamina_regen_timer = stamina_regen_delay
	_shield_recoil = 3.5
	_knockback_velocity = knockback * 0.45

	if current_stamina >= stamina_cost:
		current_stamina = maxf(0.0, current_stamina - stamina_cost)
		stamina_changed.emit(current_stamina, max_stamina)
		SfxPlayer.play(self, "block", 0.06)
		_hurtbox.set_invincible_for(0.18)
		add_screen_shake(2.0)
		_apply_hitstop(0.035)
		CombatVfx.spawn_ring(get_parent(), shield_world_pos, Color(0.55, 0.85, 1.0, 0.75), 6.0, 22.0, 0.16)
		CombatVfx.spawn_sparks(get_parent(), shield_world_pos, guard_direction, Color(0.75, 0.92, 1.0, 1.0), 8, 1.5, 25.0, 58.0)
		CombatVfx.spawn_popup(get_parent(), global_position, "BLOCK", Color(0.65, 0.88, 1.0, 1.0))
		return "blocked"
	else:
		current_stamina = 0.0
		stamina_changed.emit(current_stamina, max_stamina)
		_end_guard()
		_guard_break_timer = guard_break_duration
		_knockback_velocity = knockback * 0.9
		add_screen_shake(3.8)
		CombatVfx.spawn_sparks(get_parent(), shield_world_pos, guard_direction, Color(1.0, 0.42, 0.3, 1.0), 12, 2.4, 30.0, 70.0)
		CombatVfx.spawn_popup(get_parent(), global_position, "GUARD BREAK!", Color(1.0, 0.35, 0.3, 1.0))
		return "blocked"


func _start_roll(input_dir: Vector2) -> void:
	_cancel_flask_drink()
	_is_sprinting = false
	if _is_attacking:
		_end_attack()
	if _is_charging_heavy:
		_cancel_heavy_charge()
	if _is_guarding:
		_end_guard()
	var is_perfect_dodge := (_counter_target != null or _unblockable_threat != null)
	if not is_perfect_dodge:
		for en in get_tree().get_nodes_in_group("enemy"):
			if en is Node2D and is_instance_valid(en):
				if global_position.distance_to((en as Node2D).global_position) <= 68.0:
					if (en.has_method("is_parryable_now") and en.is_parryable_now()) or (en.has_method("is_unblockable_now") and en.is_unblockable_now()):
						is_perfect_dodge = true
						break
	SfxPlayer.play(self, "parry" if is_perfect_dodge else "roll", 0.08)
	_is_rolling = true
	_roll_timer = roll_duration
	_roll_ghost_timer = 0.0
	_roll_cooldown_timer = roll_cooldown * (0.65 if is_perfect_dodge else 1.0)
	_roll_direction = input_dir.normalized() if input_dir != Vector2.ZERO else facing_direction
	facing_direction = _roll_direction
	_hurtbox.is_invincible = true
	if is_perfect_dodge:
		# Spider-Sense Perfect Dodge: free stamina, brief slow-mo flash, and empowered next strike!
		current_stamina = minf(max_stamina, current_stamina + roll_stamina_cost)
		stamina_changed.emit(current_stamina, max_stamina)
		_hurtbox.set_invincible_for(0.45)
		_empowered_strike_timer = 3.2
		_counter_target = null
		_unblockable_threat = null
		if _parry_indicator != null and _parry_indicator.has_method("set_active"):
			_parry_indicator.set_active(false)
		CombatVfx.spawn_ring(get_parent(), global_position, Color(0.45, 0.96, 1.0, 0.92), 8.0, 44.0, 0.24)
		CombatVfx.spawn_sparks(get_parent(), global_position, -_roll_direction, Color(1.0, 0.92, 0.45, 1.0), 12, 1.8, 28.0, 68.0)
		CombatVfx.spawn_popup(get_parent(), global_position, "PERFECT DODGE!", Color(0.55, 0.98, 1.0, 1.0))
		_apply_perfect_dodge_slowmo(0.24)
	else:
		CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0, 4), -_roll_direction, Color(0.85, 0.9, 0.92, 0.75), 5, 0.9, 14.0, 32.0)


func _end_roll() -> void:
	_is_rolling = false
	_hurtbox.is_invincible = false
	_squash_scale = Vector2(1.18, 0.82)
	CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0, 6), Vector2.UP, Color(0.84, 0.88, 0.82, 0.65), 4, 1.4, 10.0, 22.0)
	if _visual != null:
		_visual.rotation = 0.0
		if _stand_sheet_tex != null:
			_visual.texture = _stand_sheet_tex
			_visual.hframes = 4
			_visual.vframes = 3


func _buffer_input(action_name: String) -> void:
	_buffered_action = action_name
	_buffer_timer = 0.13


func _can_roll_cancel() -> bool:
	if not _is_attacking:
		return true
	# Hit-confirm cancel: Spider-Sense threats always allow instant dodge-cancel!
	if _counter_target != null or _unblockable_threat != null:
		return true
	if _swing_windup_timer > 0.0:
		return false
	if _swing_active_timer > 0.04:
		return false
	return true


func _consume_buffered_input(input_dir: Vector2) -> void:
	if _buffered_action == "" or _guard_break_timer > 0.0:
		return
	var act := _buffered_action
	var fired := false
	match act:
		"dash":
			if not _is_rolling and not _is_dash_stabbing and _roll_cooldown_timer <= 0.0 and _can_roll_cancel():
				if _consume_stamina(roll_stamina_cost):
					_start_roll(input_dir)
					fired = true
		"attack":
			fired = _try_light_attack()
		"skill_1":
			fired = _try_cast_skill(0)
		"skill_2":
			fired = _try_cast_skill(1)
		"skill_3":
			fired = _try_cast_skill(2)
		"skill_4":
			fired = _try_cast_skill(3)
	if fired:
		_buffered_action = ""
		_buffer_timer = 0.0


func _try_cast_skill(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= equipped_skills.size():
		return false
	if _is_rolling or _is_dash_stabbing or _is_attacking or _is_charging_heavy or _guard_break_timer > 0.0:
		return false
	if skill_cooldowns[slot_idx] > 0.0:
		return false

	var skill_id := equipped_skills[slot_idx]
	var cfg: Dictionary = ItemData.get_active_skill(skill_id)
	if cfg.is_empty():
		return false

	var stam_cost: float = maxf(16.0, float(cfg.get("stamina", 18.0)))
	var mp_cost: float = maxf(20.0, float(cfg.get("mana", 22.0)))
	if current_mana < mp_cost:
		CombatVfx.spawn_popup(get_parent(), global_position, "LOW MANA", Color(0.45, 0.75, 1.0, 1.0))
		return false
	if current_stamina < stam_cost:
		CombatVfx.spawn_popup(get_parent(), global_position, "LOW STAM", Color(1.0, 0.82, 0.35, 1.0))
		return false

	_cancel_flask_drink()
	_end_room_entry_grace()
	_consume_stamina(stam_cost)
	_consume_mana(mp_cost)
	var cd_mult := float(_tree_mods.get("skill_cd_mult", 1.0))
	skill_cooldowns[slot_idx] = float(cfg.get("cooldown", 4.0)) * cd_mult
	skill_used.emit(slot_idx)

	_is_sprinting = false
	if _is_guarding:
		_end_guard()
	_aim_at_mouse_for_skill()
	var _skill_sfx_map: Dictionary = {
		"aegis_rush": "shield_bash",
		"radiant_bastion": "sanctuary",
		"cleaving_arc": "holy_smite",
		"titans_sunder": "earth_fissure",
		"tempest_flurry": "whirlwind",
		"blade_dance": "shadow_blink",
		"viper_fang": "venom_hiss",
		"smoke_step": "shadow_blink",
		"spellfire_beam": "magic_beam",
		"sanctuary_sigil": "sanctuary",
		"arrow_rain": "arrow_rain",
		"vault_shot": "arrow_shoot",
		"grimoire_barrage": "magic_orb",
		"void_sigil": "magic_nova",
		"armor_buff": "aura_buff",
	}
	var _sfx_id: String = String(_skill_sfx_map.get(skill_id, "skill"))
	SfxPlayer.play_at(self, global_position, _sfx_id, 0.05)

	var is_unarmed_cast: bool = (weapon_style == "unarmed")
	var range_scale: float = 0.62 if is_unarmed_cast else 1.0
	var kind: String = String(cfg.get("kind", "aoe"))
	var col: Color = cfg.get("color", Color(1.5, 1.35, 0.72, 1.0))
	var tree_skl_mult := float(_tree_mods.get("skill_dmg_mult", 1.0))
	var unarmed_mult: float = 0.38 if is_unarmed_cast else 1.0
	var dmg := maxi(3, int(roundf(float(cfg.get("damage", 18)) * 0.80 * skill_damage_mult * tree_skl_mult * unarmed_mult)))
	var kb := float(cfg.get("knockback", 180.0))
	var stun := float(cfg.get("stun", 0.0))
	var sname: String = String(cfg.get("name", "SKILL")).to_upper()

	match kind:
		"aegis_rush":
			# Sword & Shield [1]: Armored shield-charge slamming through enemies with i-frames + shockwave
			_is_dash_stabbing = true
			_dash_stab_timer = float(cfg.get("duration", 0.24))
			_dash_stab_dir = facing_direction
			_dash_stab_speed = float(cfg.get("speed", 220.0)) * range_scale
			_dash_stab_damage = dmg
			_dash_stab_knockback = kb
			_dash_stab_hit_ids.clear()
			_hurtbox.set_invincible_for(0.32)
			_shield_recoil = -5.0
			_squash_scale = Vector2(1.26, 0.78)
			CombatVfx.spawn_thrust_beam(get_parent(), global_position, _dash_stab_dir, 64.0, 20.0, col, 0.26)
			CombatVfx.spawn_ring(get_parent(), global_position + _dash_stab_dir * 22.0, col, 10.0, 44.0, 0.22)
			CombatVfx.spawn_sparks(get_parent(), global_position, _dash_stab_dir, col, 16, 1.1, 40.0, 96.0)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			add_screen_shake(4.6)
		"radiant_bastion":
			# Sword & Shield [2]: Golden dome slam that knocks foes back and heals nearby allies
			_is_attacking = true
			_attack_timer = 0.28
			_attack_cooldown_timer = 0.32
			var rad_rb: float = float(cfg.get("radius", 46.0)) * range_scale
			_bulwark_timer = maxf(_bulwark_timer, 3.0)
			_squash_scale = Vector2(1.22, 0.80)
			CombatVfx.spawn_sanctuary_zone(get_parent(), global_position, rad_rb, col, 1.1)
			CombatVfx.spawn_ring(get_parent(), global_position, col, 12.0, rad_rb * 2.2, 0.30)
			CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, col, 18, PI, 38.0, 92.0)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			for cnode in get_tree().get_nodes_in_group("companion"):
				if cnode is Node2D and global_position.distance_to((cnode as Node2D).global_position) <= rad_rb + 36.0:
					var chc := cnode.get_node_or_null("HealthComponent")
					if chc != null and chc.has_method("heal"):
						chc.heal(20)
			var hits_rb := _hit_enemies_in_circle(global_position, rad_rb, dmg, kb, stun, col)
			add_screen_shake(5.2 if hits_rb > 0 else 3.4)
			if hits_rb > 0:
				_apply_hitstop(0.075)
		"cleaving_arc":
			# Greatsword [1]: Colossal 260-degree sweeping crescent arc with huge reach
			_is_attacking = true
			_attack_timer = 0.30
			_attack_cooldown_timer = 0.34
			var rad_ca: float = float(cfg.get("radius", 46.0)) * range_scale
			_attack_pivot.rotation = facing_direction.angle()
			_attack_pivot.scale = Vector2(1.45, 1.45)
			_play_sword_swing(-2.1, 2.2, 0.24, col)
			_thrust_lunge_velocity = facing_direction * 95.0
			_squash_scale = Vector2(1.25, 0.78)
			CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle(), rad_ca, 4.2, 13.0, col, 0.26)
			CombatVfx.spawn_ring(get_parent(), global_position, col, 14.0, rad_ca * 2.1, 0.26)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			var hits_ca := _hit_enemies_in_circle(global_position + facing_direction * 14.0, rad_ca, dmg, kb, stun, col)
			add_screen_shake(6.0 if hits_ca > 0 else 3.8)
			if hits_ca > 0:
				_apply_hitstop(0.09)
				CombatVfx.spawn_impact_frame(get_tree(), Color(1.0, 0.88, 0.55, 0.42), 0.06)
		"titans_sunder":
			# Greatsword [2]: Earth-splitting shockwave fissure straight ahead
			_is_attacking = true
			_attack_timer = 0.34
			_attack_cooldown_timer = 0.38
			var len_ts: float = float(cfg.get("length", 64.0)) * range_scale
			var wid_ts: float = float(cfg.get("width", 32.0))
			_attack_pivot.rotation = facing_direction.angle()
			_attack_pivot.scale = Vector2(1.5, 1.5)
			_play_sword_swing(-1.85, 1.85, 0.22, col)
			_thrust_lunge_velocity = facing_direction * 80.0
			_squash_scale = Vector2(1.30, 0.72)
			CombatVfx.spawn_ground_fissure(get_parent(), global_position + facing_direction * 12.0, facing_direction, len_ts, wid_ts, col, 0.52)
			CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 30.0, col, 10.0, 56.0, 0.28)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			add_screen_shake(6.8)
			var hits_ts := _hit_enemies_in_box(global_position, facing_direction, len_ts, wid_ts, dmg, kb, stun, col)
			if hits_ts > 0:
				_apply_hitstop(0.10)
				CombatVfx.spawn_impact_frame(get_tree(), Color(1.0, 0.72, 0.35, 0.48), 0.065)
		"tempest_flurry":
			# Dual Swords [1]: Blistering twin-crescent cyclone hitting 360 around hero
			_is_attacking = true
			_attack_timer = 0.22
			_attack_cooldown_timer = 0.22
			var rad_tf: float = float(cfg.get("radius", 34.0)) * range_scale
			_thrust_lunge_velocity = facing_direction * 85.0
			_squash_scale = Vector2(1.18, 0.84)
			_play_dual_whirlwind(0.22)
			CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle(), rad_tf, 3.6, 10.0, col, 0.20)
			CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle() + PI, rad_tf * 0.92, 3.6, 9.0, Color(0.85, 0.98, 1.0, 1.0), 0.22)
			CombatVfx.spawn_sparks(get_parent(), global_position, facing_direction, col, 20, PI, 42.0, 96.0)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			var hits_tf := _hit_enemies_in_circle(global_position, rad_tf, dmg, kb, stun, col)
			if hits_tf > 0:
				add_screen_shake(4.4)
				_apply_hitstop(0.055)
		"blade_dance":
			# Dual Swords [2]: High-speed slashing dash leaving twin afterimages
			_is_dash_stabbing = true
			_dash_stab_timer = float(cfg.get("duration", 0.22))
			_dash_stab_dir = facing_direction
			_dash_stab_speed = float(cfg.get("speed", 320.0))
			_dash_stab_damage = dmg
			_dash_stab_knockback = kb
			_dash_stab_hit_ids.clear()
			_hurtbox.set_invincible_for(0.24)
			_spawn_roll_ghost()
			_play_dual_thrust(_dash_stab_dir, 0.20)
			CombatVfx.spawn_thrust_beam(get_parent(), global_position, _dash_stab_dir, 66.0, 12.0, col, 0.22)
			CombatVfx.spawn_slash_crescent(get_parent(), global_position + _dash_stab_dir * 26.0, _dash_stab_dir.angle(), 34.0, 2.4, 9.0, col, 0.20)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
		"viper_fang":
			# Daggers [1]: Rapid forward venom lunge with triple needle-beam fan
			_is_attacking = true
			_attack_timer = 0.18
			_attack_cooldown_timer = 0.20
			var len_vf: float = float(cfg.get("length", 54.0))
			var wid_vf: float = float(cfg.get("width", 22.0))
			_thrust_lunge_velocity = facing_direction * 185.0
			_hurtbox.set_invincible_for(0.16)
			_play_dual_thrust(facing_direction, 0.16)
			var base_vf: float = facing_direction.angle()
			for a_off in [-0.18, 0.0, 0.18]:
				CombatVfx.spawn_thrust_beam(get_parent(), global_position, Vector2.from_angle(base_vf + a_off), len_vf, 5.5, col, 0.18)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			var hits_vf := _hit_enemies_in_box(global_position, facing_direction, len_vf, wid_vf, dmg, kb, stun, col)
			if hits_vf > 0:
				add_screen_shake(4.0)
				_apply_hitstop(0.055)
		"smoke_step":
			# Daggers [2]: Shadow teleport toward cursor + blinding violet smoke nova + empowered next hit
			_spawn_roll_ghost()
			var rad_ss: float = float(cfg.get("radius", 58.0))
			CombatVfx.spawn_ring(get_parent(), global_position, col, 10.0, rad_ss * 1.9, 0.28)
			_hit_enemies_in_circle(global_position, rad_ss, dmg, kb, stun, col)
			_hurtbox.set_invincible_for(0.36)
			_empowered_strike_timer = 3.5
			_thrust_lunge_velocity = facing_direction * 265.0
			CombatVfx.spawn_sparks(get_parent(), global_position, facing_direction, col, 18, PI, 32.0, 80.0)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			add_screen_shake(3.4)
		"spellfire_beam":
			# Arcane Staff [1]: Long-range high-energy arcane laser piercing entire rooms
			_is_attacking = true
			_attack_timer = 0.28
			_attack_cooldown_timer = 0.30
			var len_sb: float = float(cfg.get("length", 185.0))
			var wid_sb: float = float(cfg.get("width", 26.0))
			_thrust_lunge_velocity = -facing_direction * 75.0
			_squash_scale = Vector2(0.84, 1.18)
			CombatVfx.spawn_thrust_beam(get_parent(), global_position + facing_direction * 10.0, facing_direction, len_sb, wid_sb, col, 0.34)
			CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 14.0, col, 8.0, 34.0, 0.24)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			add_screen_shake(5.4)
			var hits_sb := _hit_enemies_in_box(global_position, facing_direction, len_sb, wid_sb, dmg, kb, stun, col)
			if hits_sb > 0:
				_apply_hitstop(0.075)
		"sanctuary_sigil":
			# Arcane Staff [2]: Places healing/damaging arcane sigil at cursor
			_is_attacking = true
			_attack_timer = 0.22
			_attack_cooldown_timer = 0.28
			var rad_sg: float = float(cfg.get("radius", 72.0))
			var to_cur: Vector2 = get_global_mouse_position() - global_position
			var sigil_pos: Vector2 = global_position + to_cur.limit_length(125.0)
			CombatVfx.spawn_sanctuary_zone(get_parent(), sigil_pos, rad_sg, col, 1.5)
			CombatVfx.spawn_popup(get_parent(), sigil_pos, sname + "!", col)
			if _health != null and global_position.distance_to(sigil_pos) <= rad_sg + 16.0:
				_health.heal(18)
			for cnode2 in get_tree().get_nodes_in_group("companion"):
				if cnode2 is Node2D and sigil_pos.distance_to((cnode2 as Node2D).global_position) <= rad_sg + 24.0:
					var chc2 := cnode2.get_node_or_null("HealthComponent")
					if chc2 != null and chc2.has_method("heal"):
						chc2.heal(26)
			var hits_sg := _hit_enemies_in_circle(sigil_pos, rad_sg, dmg, kb, stun, col)
			add_screen_shake(4.2 if hits_sg > 0 else 2.4)
		"arrow_rain":
			# Longbow [1]: Rains a hail of golden arrows down on target cursor area
			_is_attacking = true
			_attack_timer = 0.24
			_attack_cooldown_timer = 0.28
			var rad_ar: float = float(cfg.get("radius", 68.0))
			var to_cur_ar: Vector2 = get_global_mouse_position() - global_position
			var rain_pos: Vector2 = global_position + to_cur_ar.limit_length(165.0)
			CombatVfx.spawn_arrow_rain(get_parent(), rain_pos, rad_ar, col, 0.50)
			CombatVfx.spawn_popup(get_parent(), rain_pos, sname + "!", col)
			var hits_ar := _hit_enemies_in_circle(rain_pos, rad_ar, dmg, kb, stun, col)
			add_screen_shake(4.4 if hits_ar > 0 else 2.6)
		"vault_shot":
			# Longbow [2]: Acrobatic backward leap while loosing a 5-arrow fan
			_is_attacking = true
			_attack_timer = 0.20
			_attack_cooldown_timer = 0.24
			_hurtbox.set_invincible_for(0.24)
			_thrust_lunge_velocity = -facing_direction * 225.0
			_spawn_roll_ghost()
			_squash_scale = Vector2(0.84, 1.18)
			var cnt_vs: int = int(cfg.get("count", 5))
			var spread_vs: float = float(cfg.get("spread", 0.52))
			var base_vs: float = facing_direction.angle()
			for k in range(cnt_vs):
				var frac_vs: float = 0.0 if cnt_vs <= 1 else (float(k) / float(cnt_vs - 1) - 0.5)
				var dir_vs: Vector2 = Vector2.from_angle(base_vs + frac_vs * spread_vs)
				_fire_hero_projectile(dir_vs, dmg, kb, col)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			add_screen_shake(3.2)
		"grimoire_barrage":
			# Spellbook [1]: Swift 5-bolt fan of homing-feel arcane runes toward cursor
			_is_attacking = true
			_attack_timer = 0.20
			_attack_cooldown_timer = 0.24
			_thrust_lunge_velocity = -facing_direction * 45.0
			_squash_scale = Vector2(0.88, 1.14)
			var cnt_gb: int = int(cfg.get("count", 5))
			var spread_gb: float = float(cfg.get("spread", 0.44))
			var base_gb: float = facing_direction.angle()
			for kb_i in range(cnt_gb):
				var frac_gb: float = 0.0 if cnt_gb <= 1 else (float(kb_i) / float(cnt_gb - 1) - 0.5)
				var dir_gb: Vector2 = Vector2.from_angle(base_gb + frac_gb * spread_gb)
				_fire_hero_projectile(dir_gb, dmg, kb, col)
			CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 10.0, col, 6.0, 26.0, 0.20)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			add_screen_shake(3.4)
		"void_sigil":
			# Spellbook [2]: Detonates a crushing void sigil at cursor that stuns enemies
			_is_attacking = true
			_attack_timer = 0.24
			_attack_cooldown_timer = 0.30
			var rad_vsig: float = float(cfg.get("radius", 66.0))
			var to_cur_vs: Vector2 = get_global_mouse_position() - global_position
			var void_pos: Vector2 = global_position + to_cur_vs.limit_length(155.0)
			CombatVfx.spawn_sanctuary_zone(get_parent(), void_pos, rad_vsig, col, 0.85)
			CombatVfx.spawn_ring(get_parent(), void_pos, col, 10.0, rad_vsig * 2.1, 0.28)
			CombatVfx.spawn_sparks(get_parent(), void_pos, Vector2.UP, col, 18, PI, 34.0, 88.0)
			CombatVfx.spawn_popup(get_parent(), void_pos, sname + "!", col)
			var hits_vsig := _hit_enemies_in_circle(void_pos, rad_vsig, dmg, kb, stun, col)
			add_screen_shake(5.2 if hits_vsig > 0 else 2.8)
			if hits_vsig > 0:
				_apply_hitstop(0.075)
		"armor_buff":
			var buff_id: String = String(cfg.get("buff", "bulwark"))
			if buff_id == "bulwark":
				_bulwark_timer = 4.5
				CombatVfx.spawn_ring(get_parent(), global_position, col, 10.0, 108.0, 0.28)
				_hit_enemies_in_circle(global_position, float(cfg.get("radius", 60.0)), dmg, kb, stun, col)
			elif buff_id == "phantom":
				_phantom_timer = 4.5
				current_stamina = max_stamina
				stamina_changed.emit(current_stamina, max_stamina)
				CombatVfx.spawn_ring(get_parent(), global_position, col, 8.0, 82.0, 0.22)
			elif buff_id == "ember" or buff_id == "aether":
				current_mana = minf(max_mana, current_mana + 40.0)
				mana_changed.emit(current_mana, max_mana)
				CombatVfx.spawn_ring(get_parent(), global_position, col, 12.0, 128.0, 0.28)
				_hit_enemies_in_circle(global_position, float(cfg.get("radius", 68.0)), dmg, kb, stun, col)
			CombatVfx.spawn_popup(get_parent(), global_position, sname + "!", col)
			add_screen_shake(3.8)
	return true


func _execute_circular_sweep(cfg: Dictionary) -> void:
	_is_attacking = true
	_attack_timer = 0.22
	_attack_cooldown_timer = 0.25
	var col: Color = cfg["color"]

	if _sword_tween != null and _sword_tween.is_running():
		_sword_tween.kill()
	_attack_pivot.rotation = facing_direction.angle()
	_sword_visual.position = Vector2(15, 0)
	_sword_visual.rotation = 0.0
	_sword_tween = create_tween()
	_sword_tween.tween_property(_attack_pivot, "rotation", _attack_pivot.rotation + TAU, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

	CombatVfx.spawn_ring(get_parent(), global_position, col, 12.0, float(cfg["radius"]) * 2.1, 0.22)
	CombatVfx.spawn_sparks(get_parent(), global_position, facing_direction, col, 14, PI, 35.0, 82.0)
	CombatVfx.spawn_popup(get_parent(), global_position, "SWEEP!", col)

	var scaled_dmg := int(roundf(float(cfg["damage"]) * skill_damage_mult))
	var hits := _hit_enemies_in_circle(global_position, cfg["radius"], scaled_dmg, cfg["knockback"], 0.0, col)
	if hits > 0:
		add_screen_shake(4.0)
		_apply_hitstop(0.055)
		CombatVfx.spawn_impact_frame(get_tree(), Color(1.0, 0.95, 0.78, 0.35), 0.05)


func _execute_dash_stab(cfg: Dictionary) -> void:
	_is_dash_stabbing = true
	_dash_stab_timer = cfg["dash_duration"]
	_dash_stab_dir = facing_direction
	_dash_stab_speed = cfg["dash_speed"]
	_dash_stab_damage = int(roundf(float(cfg["damage"]) * skill_damage_mult))
	_dash_stab_knockback = cfg["knockback"]
	_dash_stab_hit_ids.clear()
	_hurtbox.set_invincible_for(0.16)

	var col: Color = cfg["color"]
	_attack_pivot.rotation = _dash_stab_dir.angle()
	_sword_visual.position = Vector2(18, 0)
	_sword_visual.rotation = 0.0

	CombatVfx.spawn_thrust_beam(get_parent(), global_position, _dash_stab_dir, 46.0, 7.0, col, 0.22)
	CombatVfx.spawn_sparks(get_parent(), global_position, _dash_stab_dir, col, 10, 0.6, 35.0, 85.0)
	CombatVfx.spawn_popup(get_parent(), global_position, "DASH STAB!", col)


func _check_dash_stab_hits() -> void:
	var col := Color(0.68, 0.94, 1.0, 1.0)
	var hits := _hit_enemies_in_box(global_position, _dash_stab_dir, 28.0, 16.0, _dash_stab_damage, _dash_stab_knockback, 0.0, col, _dash_stab_hit_ids)
	if hits > 0:
		add_screen_shake(4.2)
		_apply_hitstop(0.05)
		CombatVfx.spawn_impact_frame(get_tree(), Color(0.82, 0.98, 1.0, 0.35), 0.045)


func _end_dash_stab() -> void:
	_is_dash_stabbing = false
	_attack_cooldown_timer = 0.22


func _execute_shield_bash(cfg: Dictionary) -> void:
	_is_attacking = true
	_attack_timer = 0.2
	_attack_cooldown_timer = 0.26
	_thrust_lunge_velocity = facing_direction * 150.0
	_shield_recoil = -4.0

	var col: Color = cfg["color"]
	var slam_pos := global_position + facing_direction * 16.0
	CombatVfx.spawn_ring(get_parent(), slam_pos, col, 8.0, 34.0, 0.22)
	CombatVfx.spawn_sparks(get_parent(), slam_pos, facing_direction, col, 12, 1.3, 30.0, 72.0)
	CombatVfx.spawn_popup(get_parent(), global_position, "SHIELD BASH!", col)

	var scaled_dmg := int(roundf(float(cfg["damage"]) * skill_damage_mult))
	var hits := _hit_enemies_in_box(global_position, facing_direction, cfg["length"], cfg["width"], scaled_dmg, cfg["knockback"], cfg["stun_duration"], col)
	if hits > 0:
		add_screen_shake(5.0)
		_apply_hitstop(0.075)
		CombatVfx.spawn_impact_frame(get_tree(), Color(0.75, 0.94, 1.0, 0.4), 0.055)


func _execute_divine_smite(cfg: Dictionary) -> void:
	_is_attacking = true
	_attack_timer = 0.26
	_attack_cooldown_timer = 0.32
	var col: Color = cfg["color"]

	if _sword_tween != null and _sword_tween.is_running():
		_sword_tween.kill()
	_attack_pivot.rotation = facing_direction.angle()
	_sword_visual.position = Vector2(14, 0)
	_sword_visual.rotation = -1.6
	_sword_tween = create_tween()
	_sword_tween.tween_property(_sword_visual, "rotation", 1.6, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)

	# Wide, medium-short holy beam slash
	CombatVfx.spawn_thrust_beam(get_parent(), global_position, facing_direction, cfg["length"], cfg["width"], col, 0.26)
	CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 18.0, Color(1.0, 0.98, 0.72, 0.9), 10.0, 42.0, 0.24)
	CombatVfx.spawn_sparks(get_parent(), global_position + facing_direction * 24.0, facing_direction, col, 16, 1.4, 38.0, 96.0)
	CombatVfx.spawn_popup(get_parent(), global_position, "DIVINE SMITE!", col)
	add_screen_shake(5.5)

	var scaled_dmg := int(roundf(float(cfg["damage"]) * skill_damage_mult))
	var hits := _hit_enemies_in_box(global_position, facing_direction, cfg["length"], cfg["width"], scaled_dmg, cfg["knockback"], cfg["stun_duration"], col)
	if hits > 0:
		_apply_hitstop(0.085)
		CombatVfx.spawn_impact_frame(get_tree(), Color(1.0, 0.96, 0.65, 0.48), 0.065)


func _hit_enemies_in_circle(origin: Vector2, radius: float, damage: int, knockback_force: float, stun_duration: float, vfx_color: Color) -> int:
	var hit_count := 0
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if origin.distance_to(enemy.global_position) > radius:
			continue
		if _apply_skill_hit_to_enemy(enemy, damage, (enemy.global_position - origin).normalized(), knockback_force, stun_duration, vfx_color):
			hit_count += 1
	return hit_count


func _hit_enemies_in_box(origin: Vector2, dir: Vector2, length: float, width: float, damage: int, knockback_force: float, stun_duration: float, vfx_color: Color, exclude_ids: Dictionary = {}) -> int:
	var hit_count := 0
	var norm_dir := dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
	var perp := Vector2(-norm_dir.y, norm_dir.x)
	var half_w := width * 0.5

	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var eid := enemy.get_instance_id()
		if exclude_ids.has(eid):
			continue
		var rel := enemy.global_position - origin
		var forward := rel.dot(norm_dir)
		var side := absf(rel.dot(perp))
		if forward < -6.0 or forward > length + 8.0 or side > half_w + 8.0:
			continue
		if _apply_skill_hit_to_enemy(enemy, damage, norm_dir, knockback_force, stun_duration, vfx_color):
			exclude_ids[eid] = true
			hit_count += 1
	return hit_count


func _apply_skill_hit_to_enemy(enemy: Node2D, damage: int, knock_dir: Vector2, knockback_force: float, stun_duration: float, vfx_color: Color) -> bool:
	var hurtbox := enemy.get_node_or_null("HurtboxComponent")
	if hurtbox == null or not hurtbox.has_method("receive_hit"):
		return false
	var kb_dir := knock_dir if knock_dir != Vector2.ZERO else facing_direction
	var landed: bool = hurtbox.receive_hit(damage, kb_dir * knockback_force, self)
	if landed:
		CombatVfx.spawn_sparks(get_parent(), enemy.global_position, kb_dir, vfx_color, 8, 1.5, 30.0, 76.0)
		if stun_duration > 0.0 and enemy.has_method("apply_stun"):
			enemy.apply_stun(stun_duration, self)
		var p_amt := 44.0 if stun_duration > 0.0 else 30.0
		_apply_posture_and_execution(enemy, damage, p_amt)
		_apply_crit_and_legendary_on_hit(enemy, damage)
	return landed


func _get_light_attack_stamina_cost() -> float:
	var base_cost: float = 14.0
	if weapon_style == "greatsword" or weapon_style == "melee_2h" or weapon_two_handed:
		base_cost = 19.0
	elif weapon_style in ["daggers", "dual_swords", "wand"]:
		base_cost = 11.0
	return base_cost * float(_tree_mods.get("stam_cost_mult", 1.0))


func _try_light_attack() -> bool:
	var can_sweet_chain: bool = _combo_sweet_active and _is_attacking and _swing_windup_timer <= 0.0 and _swing_active_timer <= 0.0
	if (not can_sweet_chain and (_is_attacking or _attack_cooldown_timer > 0.0)) or _is_charging_heavy or _is_rolling or _is_dash_stabbing or _guard_break_timer > 0.0:
		# Mashing LMB mid-swing before the sweet-spot cue forfeits the timing window and builds spam fatigue!
		if _is_attacking and not _combo_sweet_active:
			_mash_locked_sweet = true
			_combo_sweet_lead_timer = 0.0
			_spam_strike_count = mini(_spam_strike_count + 1, 4)
			_spam_decay_timer = 0.95
		return false
	var is_perfect_combo: bool = _combo_sweet_active
	var is_spam_followup: bool = (not is_perfect_combo) and (_combo_reset_timer > 0.0 or _combo_sweet_lead_timer > 0.0 or _spam_strike_count > 0)
	if is_perfect_combo:
		_spam_strike_count = 0
		_spam_decay_timer = 0.0
		_mash_locked_sweet = false
	elif is_spam_followup:
		_spam_strike_count = mini(_spam_strike_count + 1, 4)
		_spam_decay_timer = 0.95
	var spam_stam_mult: float = 0.50 if is_perfect_combo else (1.0 + 0.28 * float(_spam_strike_count))
	var timing_spd_mult: float = 1.16 if is_perfect_combo else maxf(0.62, 1.0 - 0.13 * float(_spam_strike_count))
	var light_stam: float = _get_light_attack_stamina_cost() * spam_stam_mult
	if current_stamina < light_stam:
		CombatVfx.spawn_popup(get_parent(), global_position, "LOW STAM", Color(1.0, 0.82, 0.35, 1.0))
		return false
	_cancel_flask_drink()
	_end_room_entry_grace()
	if can_sweet_chain:
		_end_attack()
	_combo_sweet_active = false
	_combo_sweet_timer = 0.0
	_combo_sweet_lead_timer = 0.0
	if is_perfect_combo:
		CombatVfx.spawn_sparks(get_parent(), global_position + facing_direction * 10.0, facing_direction, Color(1.0, 0.94, 0.48, 1.0), 6, 1.0, 22.0, 52.0)
	_is_sprinting = false
	if _is_guarding:
		_end_guard()

	# Ranged weapon styles: Bow, Crossbow, Staff, Wand, Spellbook
	if weapon_style in ["bow", "crossbow", "staff", "wand", "book"]:
		# Infinite bow/crossbow ammo & 0-mana magic light attacks (still consume stamina!)
		var ammo_bonus: int = 4 if weapon_style in ["bow", "crossbow"] else 0

		_consume_stamina(light_stam)
		_is_attacking = true
		var spd: float = maxf(0.38, weapon_speed_mult * timing_spd_mult)
		_attack_timer = 0.14 / spd
		_attack_cooldown_timer = 0.28 / spd
		var p_col := Color(1.45, 1.38, 0.82, 1.0)
		if weapon_style == "staff":
			p_col = Color(1.25, 0.85, 1.85, 1.0)
		elif weapon_style == "book":
			p_col = Color(0.58, 0.86, 1.90, 1.0)
		elif weapon_style == "wand":
			p_col = Color(1.85, 0.95, 0.42, 1.0)
		elif weapon_style == "crossbow":
			p_col = Color(1.35, 1.55, 1.75, 1.0)
		var ranged_dmg: int = maxi(2, int(roundf(float(attack_power + ammo_bonus) * 0.84)))
		_fire_hero_projectile(facing_direction, ranged_dmg, weapon_knockback, p_col)
		_thrust_lunge_velocity = -facing_direction * (55.0 if weapon_style == "crossbow" else 24.0)
		_squash_scale = Vector2(0.88, 1.12)
		SfxPlayer.play_at(self, global_position, "magic_orb" if weapon_style in ["staff", "wand", "book"] else "arrow_shoot", 0.08)
		add_screen_shake(2.2 if weapon_style == "crossbow" else 1.1)
		return true

	# Melee weapon styles: Elden Ring 3-phase weighty cadence (Windup -> Active Swing -> Recovery)
	_consume_stamina(light_stam)
	var idx := clampi(_combo_step, 0, COMBO_DAMAGES.size() - 1)
	var spd_m: float = maxf(0.38, weapon_speed_mult * float(_tree_mods.get("atk_speed_mult", 1.0)) * timing_spd_mult)
	_is_attacking = true
	_is_heavy_thrusting = false
	_swing_combo_idx = idx
	_swing_is_spear = (weapon_style == "spear")

	var base_windup := (0.17 if weapon_two_handed else 0.12) + (0.04 if idx == 2 else 0.0)
	var base_active := (0.18 if weapon_two_handed else 0.14) + (0.02 if idx == 2 else 0.0)
	var base_recov := (0.27 if weapon_two_handed else 0.19) + (0.06 if idx == 2 else 0.0)
	_swing_windup_timer = base_windup / spd_m
	_swing_active_dur = base_active / spd_m
	_swing_active_timer = 0.0
	_swing_recovery_timer = base_recov / spd_m
	_attack_cooldown_timer = 0.07 / spd_m

	_active_hitstop = COMBO_HITSTOPS[idx] * (1.45 if weapon_two_handed else 1.05)
	_active_shake = COMBO_SHAKES[idx] * (1.4 if weapon_two_handed else 1.0)
	_active_impact_frame = (idx == 2) or (weapon_style == "melee_2h" and idx >= 1)

	# Soft Melee Attack Magnetism (Hades / Spider-Man style subtle forward lock-on)
	_magnet_lunge_speed = 0.0
	var mag_target := _find_melee_magnet_target()
	if mag_target != null:
		var rel_m := mag_target.global_position - global_position
		var dist_m := rel_m.length()
		if dist_m > 1.0:
			facing_direction = rel_m / dist_m
		if dist_m > 18.0:
			_magnet_lunge_speed = clampf((dist_m - 14.0) * 3.8, 34.0, 128.0)

	var emp_mult := 1.0
	if _empowered_strike_timer > 0.0:
		_empowered_strike_timer = 0.0
		emp_mult = 1.45
		CombatVfx.spawn_popup(get_parent(), global_position, "COUNTER STRIKE!", Color(0.55, 0.98, 1.0, 1.0))
		CombatVfx.spawn_sparks(get_parent(), global_position, facing_direction, Color(0.55, 0.98, 1.0, 1.0), 10, 1.2, 28.0, 64.0)

	var combo_mult := 0.82 if idx == 0 else (0.96 if idx == 1 else 1.30)
	var atk_mult := float(_tree_mods.get("atk_mult", 1.0))
	var kb_mult := float(_tree_mods.get("kb_mult", 1.0))
	_sword_hitbox.damage = int(roundf(float(attack_power) * combo_mult * atk_mult * emp_mult))
	_sword_hitbox.knockback_force = weapon_knockback * (1.35 if idx == 2 else 1.0) * kb_mult
	_active_posture_dmg = (24.0 if weapon_two_handed else 15.0) * (1.45 if idx == 2 else 1.0) * emp_mult

	var reach_scale := clampf(weapon_reach / 24.0, 0.85, 1.75)
	var scale_mult := (1.28 if idx == 2 else 1.0) * reach_scale
	_attack_pivot.scale = Vector2(scale_mult, scale_mult)
	_attack_pivot.rotation = facing_direction.angle()

	_swing_start_rot = -1.35
	_swing_end_rot = 1.35
	if _swing_is_spear:
		_swing_start_rot = -0.16
		_swing_end_rot = 0.16
		_active_slash_color = Color(1.15, 1.55, 1.75, 0.96)
	elif idx == 0:
		_active_slash_color = Color(1.45, 1.38, 0.82, 0.95)
		_slash_visual.flip_v = false
	elif idx == 1:
		_active_slash_color = Color(0.95, 1.45, 1.75, 0.95)
		_slash_visual.flip_v = true
		_swing_start_rot = 1.35
		_swing_end_rot = -1.35
	else:
		_active_slash_color = Color(1.68, 1.15, 0.42, 1.0)
		_slash_visual.flip_v = false
		_swing_start_rot = -1.72
		_swing_end_rot = 1.82

	# Windup telegraph: draw weapon(s) back before releasing the strike
	if _sword_tween != null and _sword_tween.is_running():
		_sword_tween.kill()
	if _offhand_tween != null and _offhand_tween.is_running():
		_offhand_tween.kill()
	_sword_tween = create_tween()
	_sword_tween.set_parallel(true)
	var pull_pos := Vector2(5.0, 0.0) if _swing_is_spear else Vector2(10.0, 0.0)
	if _is_dual_wield():
		if idx == 0:
			_sword_tween.tween_property(_sword_visual, "position", Vector2(10.0, 5.0), _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_sword_visual, "rotation", -1.42, _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_offhand_sword_visual, "position", Vector2(7.0, -6.0), _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_offhand_sword_visual, "rotation", -0.55, _swing_windup_timer).set_ease(Tween.EASE_OUT)
		elif idx == 1:
			_sword_tween.tween_property(_sword_visual, "position", Vector2(7.0, 6.0), _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_sword_visual, "rotation", 0.65, _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_offhand_sword_visual, "position", Vector2(10.0, -5.0), _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_offhand_sword_visual, "rotation", 1.48, _swing_windup_timer).set_ease(Tween.EASE_OUT)
		else:
			_sword_tween.tween_property(_sword_visual, "position", Vector2(11.0, 6.0), _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_sword_visual, "rotation", -1.78, _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_offhand_sword_visual, "position", Vector2(11.0, -6.0), _swing_windup_timer).set_ease(Tween.EASE_OUT)
			_sword_tween.tween_property(_offhand_sword_visual, "rotation", 1.78, _swing_windup_timer).set_ease(Tween.EASE_OUT)
	else:
		_sword_tween.tween_property(_sword_visual, "position", pull_pos, _swing_windup_timer).set_ease(Tween.EASE_OUT)
		_sword_tween.tween_property(_sword_visual, "rotation", _swing_start_rot, _swing_windup_timer).set_ease(Tween.EASE_OUT)
	_squash_scale = Vector2(0.92, 1.08)

	_combo_step = (idx + 1) % COMBO_DAMAGES.size()
	_combo_reset_timer = combo_window + base_windup + base_active + base_recov
	return true


func _begin_swing_active() -> void:
	if not _is_attacking:
		return
	_swing_active_timer = _swing_active_dur
	_attack_pivot.rotation = facing_direction.angle()
	var base_lunge := maxf(_magnet_lunge_speed, 48.0 if weapon_two_handed else 32.0)
	var is_gs := (weapon_style == "greatsword" or weapon_style == "melee_2h")
	var is_fast := (weapon_style == "dual_swords" or weapon_style == "daggers" or weapon_speed_mult >= 1.25)

	# Bespoke per-weapon crescent slash animations (or crisp punch burst when unarmed)
	if weapon_style == "unarmed":
		var punch_pos: Vector2 = global_position + facing_direction * 14.0
		CombatVfx.spawn_ring(get_parent(), punch_pos, Color(1.0, 0.92, 0.72, 0.85), 4.0, 18.0 if _swing_combo_idx == 2 else 13.0, 0.14)
		CombatVfx.spawn_sparks(get_parent(), punch_pos, facing_direction, Color(1.0, 0.92, 0.72, 0.95), 5, 0.9, 18.0, 42.0)
	else:
		var arc_rad := clampf(weapon_reach * (1.18 if _swing_combo_idx == 2 else 0.98), 24.0, 58.0)
		var arc_span := 3.0 if is_gs else (2.4 if _swing_combo_idx == 2 else 1.95)
		CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle(), arc_rad, arc_span, 11.0 if is_gs else 8.0, _active_slash_color, _swing_active_dur + 0.06)
		if weapon_style == "dual_swords":
			CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle() + 0.22, arc_rad * 0.88, 1.8, 7.0, Color(0.65, 0.98, 1.0, 0.95), _swing_active_dur + 0.05)

	if _swing_combo_idx == 2:
		if is_gs:
			# Greatsword 3rd-hit finisher: Ground-Cracking Shockwave Cleave!
			_thrust_lunge_velocity = facing_direction * maxf(_magnet_lunge_speed, 120.0)
			var slam_pos := global_position + facing_direction * 24.0
			CombatVfx.spawn_ground_fissure(get_parent(), global_position + facing_direction * 10.0, facing_direction, 58.0, 20.0, _active_slash_color, 0.36)
			CombatVfx.spawn_ring(get_parent(), slam_pos, _active_slash_color, 10.0, 58.0, 0.26)
			add_screen_shake(5.0)
			_hit_enemies_in_circle(slam_pos, 46.0, int(roundf(float(attack_power) * 0.60)), weapon_knockback * 1.15, 0.40, _active_slash_color)
		elif is_fast:
			# Dual Swords / Daggers 3rd-hit finisher: Shadow Blink-Cut!
			_spawn_roll_ghost()
			_hurtbox.set_invincible_for(0.20)
			_thrust_lunge_velocity = facing_direction * 205.0
			CombatVfx.spawn_thrust_beam(get_parent(), global_position, facing_direction, 44.0, 8.0, Color(0.75, 0.92, 1.0, 0.95), 0.16)
		else:
			# Sword & Shield 3rd-hit finisher: Heroic Crescent Surge!
			_thrust_lunge_velocity = facing_direction * maxf(_magnet_lunge_speed, 98.0)
			CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 16.0, _active_slash_color, 7.0, 38.0, 0.22)
	else:
		_thrust_lunge_velocity = facing_direction * base_lunge

	SfxPlayer.play(self, "heavy" if is_gs else "slash", 0.08)
	_play_sword_swing(_swing_start_rot, _swing_end_rot, _swing_active_dur, _active_slash_color)
	_sword_hitbox.activate()
	_squash_scale = Vector2(1.22, 0.80) if is_gs else Vector2(1.12, 0.88)


func _start_heavy_charge() -> void:
	if _is_attacking or _is_charging_heavy or _is_rolling or _is_dash_stabbing or _guard_break_timer > 0.0 or _attack_cooldown_timer > 0.0:
		return
	if current_stamina < heavy_min_stamina:
		return
	_is_sprinting = false
	if _is_guarding:
		_end_guard()
	_is_charging_heavy = true
	_heavy_charge_time = 0.0
	_heavy_charge_stage = 1
	_heavy_full_notified = false
	_charge_bar_bg.visible = true
	_charge_bar_fill.size.x = 0.0
	_charge_bar_fill.color = Color(1.0, 0.65, 0.25, 1.0)


func _cancel_heavy_charge() -> void:
	_is_charging_heavy = false
	_heavy_charge_time = 0.0
	_heavy_charge_stage = 0
	_heavy_full_notified = false
	_charge_bar_bg.visible = false


func _release_heavy_thrust() -> void:
	var max_ct := 1.60 if weapon_style == "greatsword" else heavy_max_charge_time
	var charge_ratio := clampf(_heavy_charge_time / max_ct, 0.0, 1.0)
	var stage := _heavy_charge_stage
	var is_full := charge_ratio >= 0.88 or stage >= 3
	var stamina_cost := lerpf(heavy_min_stamina, heavy_max_stamina, charge_ratio)
	_cancel_heavy_charge()

	if not _consume_stamina(minf(current_stamina, stamina_cost)):
		return

	_is_attacking = true
	_is_heavy_thrusting = true
	_attack_timer = heavy_attack_duration + (0.08 if weapon_style == "greatsword" else 0.0)
	_attack_cooldown_timer = heavy_cooldown
	_combo_step = 0
	_combo_reset_timer = 0.0

	var atk_mult := float(_tree_mods.get("atk_mult", 1.0)) * float(_tree_mods.get("heavy_dmg_mult", 1.0))
	var kb_mult := float(_tree_mods.get("kb_mult", 1.0))
	var min_mult: float = 1.12 if weapon_style == "greatsword" else 1.40
	var max_mult: float = 2.05 if weapon_style == "greatsword" else 2.45
	var dmg := int(roundf(float(attack_power) * lerpf(min_mult, max_mult, charge_ratio) * atk_mult))
	var kb := lerpf(175.0, 275.0, charge_ratio) * kb_mult
	_active_hitstop = 0.11 if (is_full and weapon_style == "greatsword") else (0.085 if is_full else 0.055)
	_active_shake = 6.8 if (is_full and weapon_style == "greatsword") else (5.0 if is_full else 3.2)
	_active_impact_frame = true
	_active_slash_color = Color(1.0, 0.90, 0.36, 1.0) if is_full else Color(1.0, 0.60, 0.25, 0.95)
	_active_posture_dmg = lerpf(32.0, 62.0, charge_ratio)
	_attack_pivot.rotation = facing_direction.angle()
	var _heavy_sfx: String = "heavy"
	if weapon_style == "greatsword":
		_heavy_sfx = "earth_fissure"
	elif weapon_style == "dual_swords":
		_heavy_sfx = "whirlwind"
	elif weapon_style == "daggers":
		_heavy_sfx = "shadow_blink"
	elif weapon_style in ["staff", "wand"]:
		_heavy_sfx = "magic_nova"
	elif weapon_style == "book":
		_heavy_sfx = "magic_orb"
	elif weapon_style in ["bow", "crossbow"]:
		_heavy_sfx = "arrow_shoot"
	SfxPlayer.play_at(self, global_position, _heavy_sfx, 0.04)

	match weapon_style:
		"greatsword", "melee_2h":
			# Monster Hunter 3-Tier True Overhead Charge Slam!
			var slam_reach := lerpf(46.0, 82.0, charge_ratio)
			var slam_rad := lerpf(32.0, 56.0, charge_ratio)
			var slam_pos := global_position + facing_direction * (slam_reach * 0.52)
			_thrust_lunge_velocity = facing_direction * lerpf(110.0, 185.0, charge_ratio)
			_play_sword_swing(-2.0, 2.0, 0.20, _active_slash_color)
			_squash_scale = Vector2(1.32, 0.70)
			CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle(), slam_reach * 0.82, 3.2, 14.0, _active_slash_color, 0.26)
			CombatVfx.spawn_ground_fissure(get_parent(), global_position + facing_direction * 10.0, facing_direction, slam_reach, 26.0, _active_slash_color, 0.48)
			CombatVfx.spawn_ring(get_parent(), slam_pos, _active_slash_color, 10.0, slam_rad * 2.1, 0.28)
			if is_full:
				CombatVfx.spawn_ring(get_parent(), slam_pos, Color(1.0, 0.55, 0.20, 0.9), 6.0, slam_rad * 2.6, 0.36)
				CombatVfx.spawn_popup(get_parent(), global_position, "TRUE CHARGE!", Color(1.0, 0.92, 0.38, 1.0))
			add_screen_shake(_active_shake)
			var hits_gs := _hit_enemies_in_circle(slam_pos, slam_rad, dmg, kb, 0.85 if is_full else 0.35, _active_slash_color)
			if hits_gs > 0:
				_apply_hitstop(_active_hitstop)
		"dual_swords":
			# Whirlwind Dash: spinning cyclone forward hitting all nearby foes
			_hurtbox.set_invincible_for(0.24)
			_thrust_lunge_velocity = facing_direction * lerpf(190.0, 290.0, charge_ratio)
			_spawn_roll_ghost()
			_play_dual_whirlwind(0.22)
			var rad_ds := lerpf(38.0, 56.0, charge_ratio)
			CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle(), rad_ds, 3.8, 10.0, Color(0.45, 0.96, 1.0, 1.0), 0.24)
			CombatVfx.spawn_slash_crescent(get_parent(), global_position, facing_direction.angle() + PI, rad_ds * 0.9, 3.8, 9.0, _active_slash_color, 0.26)
			_hit_enemies_in_circle(global_position + facing_direction * 22.0, rad_ds, dmg, kb * 0.85, 0.25, Color(0.45, 0.96, 1.0, 1.0))
			add_screen_shake(4.4)
		"daggers":
			# Shadow Blink-Strike: instant i-frame lunge + lethal violet burst
			_spawn_roll_ghost()
			_hurtbox.set_invincible_for(0.32)
			_thrust_lunge_velocity = facing_direction * lerpf(240.0, 340.0, charge_ratio)
			_play_dual_thrust(facing_direction, 0.20)
			var len_dg := lerpf(48.0, 74.0, charge_ratio)
			CombatVfx.spawn_thrust_beam(get_parent(), global_position, facing_direction, len_dg, 14.0, Color(0.75, 0.55, 1.0, 1.0), 0.22)
			_hit_enemies_in_box(global_position, facing_direction, len_dg, 20.0, dmg, kb * 0.7, 0.4, Color(0.75, 0.55, 1.0, 1.0))
			add_screen_shake(4.0)
		"staff", "wand":
			# Magic Heavy Attacks consume Mana (Light Attacks are 0-mana)
			var magic_heavy_mp: float = lerpf(14.0, 24.0, charge_ratio)
			if not _consume_mana(magic_heavy_mp):
				CombatVfx.spawn_popup(get_parent(), global_position, "LOW MANA!", Color(0.45, 0.78, 1.0, 1.0))
				_end_attack()
				return
			var to_cur_st := get_global_mouse_position() - global_position
			var nova_pos := global_position + to_cur_st.limit_length(145.0)
			var nova_rad := lerpf(42.0, 72.0, charge_ratio)
			var nova_col := Color(0.76, 0.48, 1.0, 1.0)
			CombatVfx.spawn_sanctuary_zone(get_parent(), nova_pos, nova_rad, nova_col, 0.65)
			CombatVfx.spawn_ring(get_parent(), nova_pos, nova_col, 8.0, nova_rad * 2.2, 0.28)
			CombatVfx.spawn_attack_light(get_parent(), nova_pos, Color(0.74, 0.46, 1.0, 1.0), 1.65, 0.36, 1.7)
			CombatVfx.spawn_sparks(get_parent(), nova_pos, Vector2.UP, nova_col, 18, PI, 36.0, 92.0)
			_hit_enemies_in_circle(nova_pos, nova_rad, dmg, kb, 0.55 if is_full else 0.2, nova_col)
			add_screen_shake(4.8)
		"book":
			# Spellbook Heavy: Void Burst 3-bolt piercing arcane fan (uses Mana)
			var book_mp: float = lerpf(12.0, 22.0, charge_ratio)
			if not _consume_mana(book_mp):
				CombatVfx.spawn_popup(get_parent(), global_position, "LOW MANA!", Color(0.45, 0.78, 1.0, 1.0))
				_end_attack()
				return
			var b_col := Color(0.65, 0.85, 2.0, 1.0) if is_full else Color(0.55, 0.78, 1.75, 1.0)
			_thrust_lunge_velocity = -facing_direction * 65.0
			_squash_scale = Vector2(0.84, 1.18)
			var base_bk: float = facing_direction.angle()
			for a_bk in [-0.20, 0.0, 0.20]:
				_fire_hero_projectile(Vector2.from_angle(base_bk + a_bk), int(roundf(float(dmg) * 0.65)), kb * 0.75, b_col)
			CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 10.0, b_col, 8.0, 38.0, 0.24)
			if is_full:
				CombatVfx.spawn_popup(get_parent(), global_position, "VOID BURST!", b_col)
			add_screen_shake(4.4)
		"bow":
			# Sweet-Spot Power Shot: piercing golden arrow beam + recoil
			var len_bw := lerpf(150.0, 230.0, charge_ratio)
			var col_bw := Color(1.0, 0.94, 0.45, 1.0) if is_full else Color(0.95, 0.84, 0.52, 1.0)
			_thrust_lunge_velocity = -facing_direction * 95.0
			_squash_scale = Vector2(0.84, 1.18)
			CombatVfx.spawn_thrust_beam(get_parent(), global_position + facing_direction * 10.0, facing_direction, len_bw, 10.0 if is_full else 6.0, col_bw, 0.26)
			if is_full:
				CombatVfx.spawn_popup(get_parent(), global_position, "SWEET SPOT!", col_bw)
			_hit_enemies_in_box(global_position, facing_direction, len_bw, 18.0, dmg, kb, 0.45 if is_full else 0.0, col_bw)
			add_screen_shake(4.4)
		_:
			# Sword & Shield: Blocking Guard-Thrust!
			_hurtbox.set_invincible_for(0.24)
			_shield_recoil = -4.0
			_heavy_hitbox.damage = dmg
			_heavy_hitbox.knockback_force = kb
			_attack_pivot.scale = Vector2.ONE
			_thrust_lunge_velocity = facing_direction * lerpf(150.0, 230.0, charge_ratio)
			if _sword_tween != null and _sword_tween.is_running():
				_sword_tween.kill()
			_sword_visual.rotation = 0.0
			_sword_visual.position = Vector2(2.0, 0.0)
			_sword_tween = create_tween()
			_sword_tween.tween_property(_sword_visual, "position", Vector2(24.0, 0.0), 0.07).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
			var beam_len := lerpf(38.0, 56.0, charge_ratio)
			CombatVfx.spawn_thrust_beam(get_parent(), global_position, facing_direction, beam_len, 10.0 if is_full else 7.0, _active_slash_color, 0.22)
			CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 12.0, Color(0.55, 0.92, 1.0, 0.85), 6.0, 32.0, 0.20)
			_heavy_hitbox.activate()

	if bool(_tree_mods.get("heavy_shockwave", false)):
		CombatVfx.spawn_ring(get_parent(), global_position + facing_direction * 18.0, Color(1.75, 1.25, 0.45, 0.92), 8.0, 56.0, 0.24)
		_hit_enemies_in_circle(global_position + facing_direction * 18.0, 42.0, int(roundf(float(dmg) * 0.45)), kb * 0.8, 0.45, _active_slash_color)


func _is_dual_wield() -> bool:
	return (weapon_style in ["dual_swords", "daggers"]) and _offhand_sword_visual != null and _offhand_sword_visual.visible


func _play_dual_whirlwind(duration: float) -> void:
	if not _is_dual_wield():
		return
	if _sword_tween != null and _sword_tween.is_running():
		_sword_tween.kill()
	if _offhand_tween != null and _offhand_tween.is_running():
		_offhand_tween.kill()
	_attack_pivot.rotation = facing_direction.angle()
	_sword_visual.position = Vector2(13.0, -3.0)
	_sword_visual.rotation = -0.35
	_offhand_sword_visual.position = Vector2(-13.0, 3.0)
	_offhand_sword_visual.rotation = PI - 0.35
	_sword_tween = create_tween()
	_sword_tween.tween_property(_attack_pivot, "rotation", _attack_pivot.rotation + TAU, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _play_dual_thrust(dir: Vector2, duration: float) -> void:
	if not _is_dual_wield():
		return
	if _sword_tween != null and _sword_tween.is_running():
		_sword_tween.kill()
	if _offhand_tween != null and _offhand_tween.is_running():
		_offhand_tween.kill()
	_attack_pivot.rotation = dir.angle()
	_sword_visual.position = Vector2(6.0, 5.0)
	_sword_visual.rotation = 0.0
	_offhand_sword_visual.position = Vector2(6.0, -5.0)
	_offhand_sword_visual.rotation = 0.0
	_sword_tween = create_tween()
	_sword_tween.set_parallel(true)
	_sword_tween.tween_property(_sword_visual, "position", Vector2(19.0, 5.0), duration * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_sword_tween.tween_property(_offhand_sword_visual, "position", Vector2(19.0, -5.0), duration * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


func _play_sword_swing(start_rot: float, end_rot: float, duration: float, slash_color: Color) -> void:
	_weapon_show_timer = maxf(_weapon_show_timer, duration + 0.24)
	_weapon_vis_alpha = 1.0
	if _sword_tween != null and _sword_tween.is_running():
		_sword_tween.kill()
	if _offhand_tween != null and _offhand_tween.is_running():
		_offhand_tween.kill()
	_slash_visual.visible = true
	_slash_visual.self_modulate = slash_color
	_slash_visual.scale = Vector2(0.85, 0.85)

	_sword_tween = create_tween()
	_sword_tween.set_parallel(true)
	if weapon_style == "unarmed":
		# Snappy 3-hit Jab -> Cross -> Uppercut punch animation using held_fist.png
		_slash_visual.visible = false
		if _swing_combo_idx == 0:
			_sword_visual.position = Vector2(5.0, 4.0)
			_sword_visual.rotation = -0.18
			_sword_tween.tween_property(_sword_visual, "position", Vector2(18.0, -1.0), duration * 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		elif _swing_combo_idx == 1:
			_sword_visual.position = Vector2(5.0, -4.0)
			_sword_visual.rotation = 0.18
			_sword_tween.tween_property(_sword_visual, "position", Vector2(19.0, 2.0), duration * 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		else:
			_sword_visual.position = Vector2(4.0, 5.0)
			_sword_visual.rotation = -0.45
			_sword_tween.tween_property(_sword_visual, "position", Vector2(20.0, -4.0), duration * 0.60).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
			_sword_tween.tween_property(_sword_visual, "rotation", 0.35, duration * 0.60).set_ease(Tween.EASE_OUT)
	elif _is_dual_wield():
		if _swing_combo_idx == 0:
			# Right-hand slash while left blade coils back
			_sword_visual.position = Vector2(12.0, 4.0)
			_sword_visual.rotation = -1.42
			_offhand_sword_visual.position = Vector2(7.0, -6.0)
			_offhand_sword_visual.rotation = -0.55
			_sword_tween.tween_property(_sword_visual, "rotation", 1.42, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			_sword_tween.tween_property(_offhand_sword_visual, "rotation", -1.15, duration).set_ease(Tween.EASE_OUT)
		elif _swing_combo_idx == 1:
			# Left-hand reverse slash while right blade follows through
			_sword_visual.position = Vector2(7.0, 6.0)
			_sword_visual.rotation = 0.75
			_offhand_sword_visual.position = Vector2(12.0, -4.0)
			_offhand_sword_visual.rotation = 1.48
			_sword_tween.tween_property(_offhand_sword_visual, "rotation", -1.48, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			_sword_tween.tween_property(_sword_visual, "rotation", 0.28, duration).set_ease(Tween.EASE_OUT)
		else:
			# Twin Scissor X-Slash: BOTH blades sweep simultaneously in opposite arcs!
			_sword_visual.position = Vector2(13.0, 4.0)
			_sword_visual.rotation = -1.78
			_offhand_sword_visual.position = Vector2(13.0, -4.0)
			_offhand_sword_visual.rotation = 1.78
			_sword_tween.tween_property(_sword_visual, "rotation", 1.65, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
			_sword_tween.tween_property(_offhand_sword_visual, "rotation", -1.65, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	else:
		_sword_visual.position = Vector2(12, 0)
		_sword_visual.rotation = start_rot
		_sword_tween.tween_property(_sword_visual, "rotation", end_rot, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

	_sword_tween.tween_property(_slash_visual, "scale", Vector2(1.15, 1.15), duration).set_ease(Tween.EASE_OUT)
	_sword_tween.tween_property(_slash_visual, "self_modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)

	var swing_pos := global_position + facing_direction * 14.0
	CombatVfx.spawn_sparks(get_parent(), swing_pos, facing_direction, slash_color, 5, 1.2, 22.0, 48.0)


func _end_attack() -> void:
	_is_attacking = false
	_is_heavy_thrusting = false
	_swing_windup_timer = 0.0
	_swing_active_timer = 0.0
	_swing_recovery_timer = 0.0
	_slash_visual.visible = false
	_attack_pivot.scale = Vector2.ONE
	_sword_hitbox.deactivate()
	_heavy_hitbox.deactivate()


func _on_sword_hit_landed(hurtbox_hit: Area2D) -> void:
	SfxPlayer.play(self, "hit", 0.08)
	add_screen_shake(_active_shake)
	_apply_hitstop(_active_hitstop)
	if _active_impact_frame:
		CombatVfx.spawn_impact_frame(get_tree(), Color(1.0, 0.96, 0.82, 0.42), 0.055)
	var impact_pos := hurtbox_hit.global_position if hurtbox_hit != null else global_position + facing_direction * 18.0
	CombatVfx.spawn_sparks(get_parent(), impact_pos, facing_direction, _active_slash_color, 12 if _active_impact_frame else 8, 1.8, 36.0, 86.0)
	CombatVfx.spawn_ring(get_parent(), impact_pos, _active_slash_color, 6.0, 26.0 if _active_impact_frame else 16.0, 0.16)
	if hurtbox_hit != null and hurtbox_hit.get_parent() is Node2D:
		var enemy_node := hurtbox_hit.get_parent() as Node2D
		var base_dmg: int = int(_heavy_hitbox.damage) if _is_heavy_thrusting else int(_sword_hitbox.damage)
		_apply_posture_and_execution(enemy_node, base_dmg, _active_posture_dmg)
		_apply_crit_and_legendary_on_hit(enemy_node, base_dmg)


func modify_incoming_damage(amount: int) -> int:
	var reduction := _armor_damage_reduction
	if _bulwark_timer > 0.0:
		reduction = clampf(reduction + 0.35, 0.0, 0.72)
	var status_mult := 1.0
	var se_node := get_node_or_null("StatusEffectComponent")
	if se_node != null and se_node.has_method("get_damage_taken_multiplier"):
		status_mult = float(se_node.get_damage_taken_multiplier())
	var ward_mult: float = 1.0
	if _ranged_partial_block_active:
		_ranged_partial_block_active = false
		ward_mult = 0.60
	var hardcore_mult: float = 3.65
	return maxi(1, int(roundf(float(amount) * hardcore_mult * (1.0 - reduction) * status_mult * ward_mult)))


func _apply_crit_and_legendary_on_hit(enemy_node: Node2D, base_dmg: int) -> void:
	if enemy_node == null or not is_instance_valid(enemy_node):
		return
	var hc: Node = enemy_node.get_node_or_null("HealthComponent")
	if hc == null or not hc.has_method("take_damage"):
		return
	var is_crit: bool = randf() < clampf(weapon_crit_chance, 0.0, 0.90)
	if is_crit:
		var crit_mult: float = 0.55 if _equipped_legendary_trait == "soul_crit" else 0.38
		var crit_extra: int = maxi(4, int(roundf(float(base_dmg) * crit_mult)))
		hc.take_damage(crit_extra)
		CombatVfx.spawn_popup(get_parent(), enemy_node.global_position + Vector2(0.0, -14.0), "CRIT +%d!" % crit_extra, Color(1.0, 0.88, 0.25, 1.0))
		CombatVfx.spawn_ring(get_parent(), enemy_node.global_position, Color(1.0, 0.86, 0.28, 1.0), 5.0, 22.0, 0.16)
		if _equipped_legendary_trait == "soul_crit" and _health != null and _health.has_method("heal"):
			_health.heal(4)
	if _equipped_legendary_trait != "":
		_trigger_legendary_weapon_trait(enemy_node, base_dmg)


func _trigger_legendary_weapon_trait(enemy_node: Node2D, base_dmg: int) -> void:
	if enemy_node == null or not is_instance_valid(enemy_node):
		return
	var hc: Node = enemy_node.get_node_or_null("HealthComponent")
	var se: Node = enemy_node.get_node_or_null("StatusEffectComponent")
	match _equipped_legendary_trait:
		"lifesteal":
			if _health != null and _health.has_method("heal"):
				var heal_amt: int = maxi(3, int(roundf(float(base_dmg) * 0.22)))
				_health.heal(heal_amt)
				SfxPlayer.play_at(self, global_position, "heal", 0.08, -2.5)
				CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -14.0), "+%d HP" % heal_amt, Color(0.95, 0.35, 0.45, 1.0))
		"ignite":
			SfxPlayer.play_at(self, enemy_node.global_position, "fire_ignite", 0.07, -1.5)
			var burn_dmg: int = maxi(6, int(roundf(float(base_dmg) * 0.25)))
			if hc != null and hc.has_method("take_damage"):
				hc.take_damage(burn_dmg)
			if se != null and se.has_method("apply_effect"):
				se.apply_effect("scorched", 4.0)
			CombatVfx.spawn_sparks(get_parent(), enemy_node.global_position, Vector2.UP, Color(1.0, 0.48, 0.14, 1.0), 8, 1.8, 28.0, 66.0)
			CombatVfx.spawn_popup(get_parent(), enemy_node.global_position + Vector2(0.0, -20.0), "IGNITE!", Color(1.0, 0.52, 0.16, 1.0))
		"frostbite":
			SfxPlayer.play_at(self, enemy_node.global_position, "frost_shatter", 0.07, -1.5)
			var frost_dmg: int = maxi(5, int(roundf(float(base_dmg) * 0.20)))
			if hc != null and hc.has_method("take_damage"):
				hc.take_damage(frost_dmg)
			if se != null and se.has_method("apply_effect"):
				se.apply_effect("rooted", 1.8)
			elif enemy_node.has_method("apply_stun"):
				enemy_node.apply_stun(0.75, self)
			CombatVfx.spawn_ring(get_parent(), enemy_node.global_position, Color(0.55, 0.88, 1.0, 1.0), 6.0, 24.0, 0.18)
			CombatVfx.spawn_popup(get_parent(), enemy_node.global_position + Vector2(0.0, -20.0), "FROSTBITE!", Color(0.60, 0.92, 1.0, 1.0))
		"chain_lightning":
			var hits: int = 0
			var arc_dmg: int = maxi(8, int(roundf(float(base_dmg) * 0.50)))
			for other in get_tree().get_nodes_in_group("enemies"):
				if other == enemy_node or not (other is Node2D) or not is_instance_valid(other):
					continue
				var o2 := other as Node2D
				if o2.global_position.distance_to(enemy_node.global_position) <= 110.0:
					var ohc: Node = o2.get_node_or_null("HealthComponent")
					if ohc != null and ohc.has_method("take_damage"):
						ohc.take_damage(arc_dmg)
						CombatVfx.spawn_ring(get_parent(), o2.global_position, Color(0.45, 0.92, 1.0, 1.0), 4.0, 20.0, 0.15)
						SfxPlayer.play_at(self, o2.global_position, "lightning_arc", 0.08, -1.5)
						CombatVfx.spawn_popup(get_parent(), o2.global_position + Vector2(0.0, -14.0), "CHAIN -%d" % arc_dmg, Color(0.55, 0.95, 1.0, 1.0))
						hits += 1
						if hits >= 2:
							break
		"executioner":
			if hc != null and "current_hp" in hc and "max_hp" in hc and int(hc.max_hp) > 0:
				var ratio: float = float(hc.current_hp) / float(hc.max_hp)
				if ratio <= 0.35 and hc.has_method("take_damage"):
					var exec_dmg: int = maxi(10, int(roundf(float(base_dmg) * 0.45)))
					hc.take_damage(exec_dmg)
					CombatVfx.spawn_ring(get_parent(), enemy_node.global_position, Color(1.0, 0.22, 0.26, 1.0), 6.0, 28.0, 0.18)
					SfxPlayer.play_at(self, enemy_node.global_position, "holy_smite", 0.05)
					CombatVfx.spawn_popup(get_parent(), enemy_node.global_position + Vector2(0.0, -22.0), "EXECUTE +%d!" % exec_dmg, Color(1.0, 0.28, 0.28, 1.0))
		"venom":
			SfxPlayer.play_at(self, enemy_node.global_position, "venom_hiss", 0.07, -1.5)
			if hc != null and hc.has_method("take_damage"):
				hc.take_damage(6)
			if se != null and se.has_method("apply_effect"):
				se.apply_effect("miasma_poison", 5.0)
				se.apply_effect("vulnerable", 3.0)
			CombatVfx.spawn_sparks(get_parent(), enemy_node.global_position, Vector2.UP, Color(0.68, 0.30, 0.96, 1.0), 7, 1.5, 22.0, 56.0)
			CombatVfx.spawn_popup(get_parent(), enemy_node.global_position + Vector2(0.0, -20.0), "VENOM!", Color(0.74, 0.38, 1.0, 1.0))
		"mana_surge":
			SfxPlayer.play_at(self, global_position, "aura_buff", 0.08, -2.5)
			current_mana = minf(max_mana, current_mana + 14.0)
			mana_changed.emit(current_mana, max_mana)
			var surge_dmg: int = maxi(5, int(roundf(float(base_dmg) * 0.18)))
			if hc != null and hc.has_method("take_damage"):
				hc.take_damage(surge_dmg)
			CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -16.0), "+14 MP", Color(0.45, 0.78, 1.0, 1.0))


func _on_hurt(amount: int, knockback: Vector2, source: Node2D) -> void:
	SfxPlayer.play(self, "hit", 0.08)
	_knockback_velocity = knockback
	_hit_flash_timer = 0.12
	add_screen_shake(3.5)
	CombatVfx.spawn_sparks(get_parent(), global_position, -knockback.normalized(), Color(1.0, 0.35, 0.3, 1.0), 7, 1.6, 25.0, 55.0)
	CombatVfx.spawn_popup(get_parent(), global_position, "-%d" % amount, Color(1.0, 0.32, 0.32, 1.0))
	if _equipped_legendary_trait == "aegis_thorns" and source != null and is_instance_valid(source):
		var shc: Node = source.get_node_or_null("HealthComponent")
		if shc != null and shc.has_method("take_damage"):
			shc.take_damage(12)
			CombatVfx.spawn_ring(get_parent(), source.global_position, Color(1.0, 0.86, 0.35, 1.0), 5.0, 24.0, 0.16)
			CombatVfx.spawn_popup(get_parent(), source.global_position + Vector2(0.0, -14.0), "THORNS -12!", Color(1.0, 0.88, 0.40, 1.0))


func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if _hp_fill != null and max_hp > 0:
		var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
		_hp_fill.size.x = 14.0 * ratio


func _on_died() -> void:
	var world := get_parent()
	if world != null:
		var run_mgr := world.get_node_or_null("DungeonRunManager")
		if run_mgr != null and "is_in_run" in run_mgr and bool(run_mgr.is_in_run):
			SfxPlayer.play(self, "boss_slam", 0.04)
			run_mgr.on_hero_run_death(self)
			return
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	var prog: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var hud: Node = world.get_node_or_null("Hud") if world != null else null

	# Souls-like Death Penalty: drop ALL unspent XP & ALL carried Coins (keep all inventory items!)
	var drop_xp := 0
	var drop_coins := 0
	if prog != null and "xp" in prog:
		drop_xp = int(prog.xp)
		prog.xp = 0
	if inv != null and inv.has_method("get_total_coins"):
		drop_coins = inv.get_total_coins()
		inv.set_total_coins(0)
	if prog != null and "gold" in prog:
		prog.gold = 0
		if prog.has_signal("progression_changed"):
			prog.progression_changed.emit()

	# Dying again before recovery destroys the previous unrecovered pile!
	if inv != null and "active_death_pile" in inv and inv.active_death_pile != null and is_instance_valid(inv.active_death_pile):
		inv.active_death_pile.queue_free()
		inv.active_death_pile = null

	if world != null and (drop_xp > 0 or drop_coins > 0):
		var pile = Node2D.new()
		pile.set_script(DeathPileScript)
		pile.dropped_xp = drop_xp
		pile.dropped_coins = drop_coins
		pile.global_position = global_position
		world.add_child(pile)
		if inv != null and "active_death_pile" in inv:
			inv.active_death_pile = pile

	# Respawn at last rested Campfire
	if inv != null and "respawn_position" in inv:
		global_position = inv.respawn_position
	_health.reset_health()
	refill_flasks()
	refill_mana()
	SfxPlayer.play(self, "boss_slam", 0.04)
	if hud != null and hud.has_method("show_biome_banner"):
		hud.show_biome_banner("YOU DIED — XP & COINS DROPPED")


func _try_use_flask() -> void:
	if _flask_drink_timer > 0.0 or _is_rolling or _is_dash_stabbing or _guard_break_timer > 0.0:
		return
	if current_flasks <= 0:
		CombatVfx.spawn_popup(get_parent(), global_position, "NO TONICS", Color(0.9, 0.5, 0.4, 1.0))
		return
	if _health.current_hp >= _health.max_hp:
		CombatVfx.spawn_popup(get_parent(), global_position, "FULL HP", Color(0.75, 0.9, 0.75, 1.0))
		return
	_is_sprinting = false
	if _is_guarding:
		_end_guard()
	if _is_charging_heavy:
		_cancel_heavy_charge()
	if _is_attacking:
		_end_attack()
	current_flasks -= 1
	flasks_changed.emit(current_flasks, max_flasks)
	skill_used.emit(3)
	_flask_drink_duration = 2.0
	_flask_drink_timer = _flask_drink_duration
	_flask_heal_remaining = float(maxi(flask_heal_amount, int(roundf(float(_health.max_hp) * 0.55))))
	_flask_heal_acc = 0.0
	_flask_gulp_timer = 0.05
	if _flask_sprite != null:
		_flask_sprite.visible = true
	SfxPlayer.play(self, "gulp", 0.05)


func _update_flask_drinking(delta: float) -> void:
	var prev_t: float = _flask_drink_timer
	_flask_drink_timer = maxf(0.0, _flask_drink_timer - delta)
	var rate: float = _flask_heal_remaining / maxf(delta, prev_t)
	_flask_heal_acc += rate * delta
	if _flask_heal_acc >= 1.0:
		var pts: int = int(floor(_flask_heal_acc))
		_flask_heal_acc -= float(pts)
		_flask_heal_remaining = maxf(0.0, _flask_heal_remaining - float(pts))
		if _health != null:
			_health.heal(pts)
	_flask_gulp_timer -= delta
	if _flask_gulp_timer <= 0.0:
		_flask_gulp_timer = 0.56
		SfxPlayer.play(self, "gulp", 0.08, -2.0)
		CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0.0, -6.0), Vector2.UP, Color(0.40, 1.0, 0.62, 0.92), 4, 1.4, 14.0, 32.0)
	if _flask_sprite != null:
		var side: float = 5.0 if facing_direction.x >= 0.0 else -5.0
		var sip_bob: float = sin((_flask_drink_duration - _flask_drink_timer) * 14.0) * 1.4
		_flask_sprite.position = Vector2(side, -10.5 + sip_bob)
		_flask_sprite.rotation = -0.35 if side > 0.0 else 0.35
	if _flask_drink_timer <= 0.0:
		if _flask_heal_remaining >= 0.5 and _health != null:
			_health.heal(int(roundf(_flask_heal_remaining)))
		_flask_heal_remaining = 0.0
		_flask_heal_acc = 0.0
		if _flask_sprite != null:
			_flask_sprite.visible = false
		CombatVfx.spawn_ring(get_parent(), global_position, Color(0.35, 1.0, 0.55, 0.85), 6.0, 26.0, 0.22)


func _cancel_flask_drink() -> void:
	if _flask_drink_timer <= 0.0:
		return
	_flask_drink_timer = 0.0
	_flask_heal_remaining = 0.0
	_flask_heal_acc = 0.0
	if _flask_sprite != null:
		_flask_sprite.visible = false


func refill_flasks() -> void:
	current_flasks = max_flasks
	flasks_changed.emit(current_flasks, max_flasks)


func refill_mana() -> void:
	current_mana = max_mana
	mana_changed.emit(current_mana, max_mana)


func apply_rpg_stats(p_max_stam: float, p_stam_regen: float, p_max_mana: float, p_mana_regen: float, p_block_mult: float, p_atk: int, p_reach: float, p_skill_mult: float) -> void:
	max_stamina = p_max_stam
	current_stamina = minf(current_stamina, max_stamina)
	stamina_regen_rate = p_stam_regen
	stamina_changed.emit(current_stamina, max_stamina)

	max_mana = p_max_mana
	current_mana = minf(current_mana, max_mana)
	mana_regen_rate = p_mana_regen
	mana_changed.emit(current_mana, max_mana)

	block_stamina_multiplier = p_block_mult
	attack_power = p_atk
	weapon_reach = p_reach
	skill_damage_mult = p_skill_mult
	if _reach_cursor != null:
		_reach_cursor.reach_radius = weapon_reach


func apply_custom_appearance(app: Dictionary) -> void:
	if _visual == null or app.is_empty():
		return
	var custom_tex := AppearanceData.build_character_sheet(app)
	if custom_tex != null:
		_stand_sheet_tex = custom_tex
		_visual.texture = custom_tex
		_visual.hframes = 4
		_visual.vframes = 3
	_roll_sheet_tex = AppearanceData.build_roll_sheet(app)
	var skin_idx: int = int(app.get("skin", 0))
	var tunic_idx: int = int(app.get("tunic_color", 0))
	if skin_idx >= 0 and skin_idx < AppearanceData.SKIN_TONES.size():
		var sd: Dictionary = AppearanceData.SKIN_TONES[skin_idx]
		if sd.has("base"):
			_hand_skin_col = sd["base"]
	if tunic_idx >= 0 and tunic_idx < AppearanceData.TUNIC_COLORS.size():
		var td: Dictionary = AppearanceData.TUNIC_COLORS[tunic_idx]
		if td.has("base"):
			_hand_sleeve_col = td["base"]
	_refresh_weapon_hand_textures()


func _setup_weapon_hands() -> void:
	if _sword_visual != null and _main_hand_arm == null:
		_main_hand_arm = Sprite2D.new()
		_main_hand_arm.name = "MainHandArm"
		_main_hand_arm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_main_hand_arm.position = Vector2(-8.0, 0.5)
		_main_hand_arm.z_index = 0
		_sword_visual.add_child(_main_hand_arm)
	if _offhand_sword_visual != null and _off_hand_arm == null:
		_off_hand_arm = Sprite2D.new()
		_off_hand_arm.name = "OffHandArm"
		_off_hand_arm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_off_hand_arm.position = Vector2(-7.0, 0.5)
		_off_hand_arm.z_index = 0
		_offhand_sword_visual.add_child(_off_hand_arm)
	if _shield_visual != null and _shield_hand_arm == null:
		_shield_hand_arm = Sprite2D.new()
		_shield_hand_arm.name = "ShieldHandArm"
		_shield_hand_arm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_shield_hand_arm.position = Vector2(-3.0, 1.0)
		_shield_hand_arm.z_index = 0
		_shield_hand_arm.show_behind_parent = true
		_shield_visual.add_child(_shield_hand_arm)
	_refresh_weapon_hand_textures()


func _refresh_weapon_hand_textures() -> void:
	# Keep low-bit 7x5 procedural arm blobs hidden so 32-bit weapons and gauntlets stay crisp
	if _main_hand_arm != null:
		_main_hand_arm.visible = false
	if _off_hand_arm != null:
		_off_hand_arm.visible = false
	if _shield_hand_arm != null:
		_shield_hand_arm.visible = false
	if weapon_style == "unarmed" and _sword_visual != null:
		var ftex: Texture2D = TextureLoader.load_tex("res://assets/textures/held/held_fist.png")
		if ftex == null:
			ftex = _build_bare_fist_texture(_hand_skin_col, _hand_sleeve_col)
		_sword_visual.texture = ftex
		_sword_visual.region_enabled = false
		if _offhand_sword_visual != null:
			_offhand_sword_visual.texture = ftex
			_offhand_sword_visual.region_enabled = false
			_offhand_sword_visual.visible = true


func _build_arm_grip_texture(skin: Color, sleeve: Color) -> ImageTexture:
	var img := Image.create(7, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color(0.07, 0.05, 0.09, 1.0)
	var sl_hi := sleeve.lightened(0.14)
	var sl_sh := sleeve.darkened(0.24)
	var sk_hi := skin.lightened(0.12)
	var sk_sh := skin.darkened(0.22)
	var rows: Array[String] = [
		".ooooo.",
		"oLSHHSo",
		"oLSSkSo",
		"oDKKkKo",
		".ooooo.",
	]
	var pal: Dictionary = {
		"o": ink, "L": sl_hi, "D": sl_sh,
		"H": sk_hi, "S": skin, "k": sk_sh, "K": sk_sh,
	}
	for y in range(5):
		var r: String = rows[y]
		for x in range(7):
			var ch: String = r.substr(x, 1)
			if pal.has(ch):
				img.set_pixel(x, y, pal[ch])
	return ImageTexture.create_from_image(img)


func _build_bare_fist_texture(skin: Color, sleeve: Color) -> ImageTexture:
	var img := Image.create(10, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color(0.07, 0.05, 0.09, 1.0)
	var sl_hi := sleeve.lightened(0.14)
	var sl_sh := sleeve.darkened(0.24)
	var sk_hi := skin.lightened(0.14)
	var sk_sh := skin.darkened(0.22)
	var rows: Array[String] = [
		"...ooooo..",
		".ooSHHHSo.",
		"oLoSSkSSSo",
		"oLoSSkSSSo",
		"oDoSSSSKSo",
		"oDoKKkKKKo",
		".ooKKKKKo.",
		"...ooooo..",
	]
	var pal: Dictionary = {
		"o": ink, "L": sl_hi, "D": sl_sh,
		"H": sk_hi, "S": skin, "k": sk_sh, "K": sk_sh,
	}
	for y in range(8):
		var r: String = rows[y]
		for x in range(10):
			var ch: String = r.substr(x, 1)
			if pal.has(ch):
				img.set_pixel(x, y, pal[ch])
	return ImageTexture.create_from_image(img)


func set_weapon_appearance(weapon_id: String) -> void:
	match weapon_id:
		"claymore":
			_weapon_tint = Color(0.92, 0.94, 1.0, 1.0)
			_weapon_scale = Vector2(1.32, 1.2)
		"runed_blade":
			_weapon_tint = Color(0.62, 0.92, 1.35, 1.0)
			_weapon_scale = Vector2(1.15, 1.08)
		"twin_scimitar", "rapier":
			_weapon_tint = Color(1.05, 0.98, 0.85, 1.0)
			_weapon_scale = Vector2(1.08, 0.85)
		"warhammer":
			_weapon_tint = Color(1.15, 0.82, 0.58, 1.0)
			_weapon_scale = Vector2(1.22, 1.35)
		_:
			_weapon_tint = Color(1.0, 1.0, 1.0, 1.0)
			_weapon_scale = Vector2.ONE
	if _sword_visual != null:
		_sword_visual.scale = _weapon_scale


func apply_camera_settings() -> void:
	if _camera != null:
		var z := clampf(GameSettings.camera_zoom, GameSettings.ZOOM_MIN, GameSettings.ZOOM_MAX)
		_camera.zoom = Vector2(z, z)


func _spawn_roll_ghost() -> void:
	if get_parent() == null or _visual == null or _visual.texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = _visual.texture
	ghost.hframes = _visual.hframes
	ghost.vframes = _visual.vframes
	ghost.frame_coords = _visual.frame_coords
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.flip_h = _visual.flip_h
	ghost.global_position = global_position + _visual.position
	ghost.rotation = _visual.rotation
	ghost.modulate = Color(0.48, 0.92, 1.0, 0.5)
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.16)
	tw.finished.connect(ghost.queue_free)


func add_screen_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength * GameSettings.screen_shake_scale)


func _process(delta: float) -> void:
	_update_camera_shake(delta)
	_update_torch_light(delta)


func _setup_torch_light() -> void:
	if _torch_light != null:
		return
	# Smooth radial quadratic gradient light (explicitly approved for all light sources!)
	var sz: int = 192
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c: float = float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var intensity: float = pow(1.0 - d, 2.0)
				img.set_pixel(x, y, Color(1.0, 0.90, 0.72, intensity))
	var tex := ImageTexture.create_from_image(img)
	_torch_light = PointLight2D.new()
	_torch_light.name = "HeroTorchLight"
	_torch_light.texture = tex
	_torch_light.color = Color(1.0, 0.85, 0.58, 1.0)
	_torch_light.energy = _torch_base_energy
	_torch_light.texture_scale = _torch_base_scale
	_torch_light.blend_mode = Light2D.BLEND_MODE_ADD
	_torch_light.position = Vector2(0.0, -6.0)
	add_child(_torch_light)


func set_torch_intensity(energy_val: float, scale_val: float) -> void:
	_torch_base_energy = energy_val
	_torch_base_scale = scale_val
	if _torch_light != null:
		_torch_light.energy = energy_val
		_torch_light.texture_scale = scale_val


func _update_torch_light(delta: float) -> void:
	if _torch_light == null:
		return
	_torch_time += delta
	var flick: float = sin(_torch_time * 9.5) * 0.055 + sin(_torch_time * 23.0) * 0.03
	_torch_light.energy = maxf(0.25, _torch_base_energy + flick)
	_torch_light.texture_scale = maxf(0.8, _torch_base_scale + flick * 0.14)


func _update_camera_shake(delta: float) -> void:
	if _camera == null:
		return
	var look_offset: Vector2 = Vector2.ZERO
	if GameSettings.camera_look_ahead and not _is_dying_drag and _death_zoom_bonus <= 0.01:
		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		look_offset = to_mouse.limit_length(110.0) * 0.14
	var shake_offset: Vector2 = Vector2.ZERO
	if _shake_strength > 0.05:
		shake_offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = lerpf(_shake_strength, 0.0, minf(1.0, delta * 18.0))
	else:
		_shake_strength = 0.0
	var offset_lerp: float = minf(1.0, delta * (24.0 if _is_dying_drag else 8.0))
	_camera.offset = _camera.offset.lerp(look_offset, offset_lerp) + shake_offset
	var target_z: float = clampf(GameSettings.camera_zoom, GameSettings.ZOOM_MIN, GameSettings.ZOOM_MAX) + _parry_zoom_bonus + _death_zoom_bonus
	_camera.zoom = Vector2(target_z, target_z)


func reset_death_camera() -> void:
	if _death_zoom_tween != null and _death_zoom_tween.is_running():
		_death_zoom_tween.kill()
	_death_zoom_tween = null
	_death_zoom_bonus = 0.0
	Engine.time_scale = 1.0
	apply_camera_settings()


func _apply_hitstop(duration: float) -> void:
	if _hitstop_active or duration <= 0.0:
		return
	_hitstop_active = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


func _update_visuals() -> void:
	var look_dir := guard_direction if _is_guarding else facing_direction
	if _visual != null:
		if _hit_flash_timer > 0.0:
			_visual.self_modulate = COLOR_HIT
		elif _guard_break_timer > 0.0:
			_visual.self_modulate = COLOR_GUARD_BROKEN
		elif _is_rolling:
			_visual.self_modulate = COLOR_ROLL
			var roll_progress := 1.0 - clampf(_roll_timer / maxf(0.01, roll_duration), 0.0, 1.0)
			_visual.rotation = 0.0
			if _roll_sheet_tex != null:
				if _visual.texture != _roll_sheet_tex:
					_visual.texture = _roll_sheet_tex
					_visual.hframes = 4
					_visual.vframes = 1
				var rframe: int = clampi(int(floorf(roll_progress * 4.0)), 0, 3)
				_visual.frame_coords = Vector2i(rframe, 0)
				_visual.flip_h = _roll_direction.x < 0.0
				_visual.position = Vector2(0.0, -13.0 - sin(roll_progress * PI) * 2.5)
				_visual.scale = Vector2(1.04, 0.96)
		elif _is_guarding and _parry_window_timer > 0.0:
			_visual.self_modulate = COLOR_PARRY_READY
		elif _is_charging_heavy:
			_visual.self_modulate = COLOR_CHARGED_FULL if _heavy_full_notified else COLOR_CHARGING
		elif _is_sprinting:
			_visual.self_modulate = COLOR_SPRINT
		else:
			_visual.self_modulate = COLOR_NORMAL

		var anim_frame := 0
		var is_moving := velocity.length() > 15.0 and not _is_rolling
		var stride_rate := 1.45 if _is_sprinting else 1.10
		if is_moving:
			var step_idx := int(floor(_anim_time * stride_rate)) % 4
			anim_frame = 1 if step_idx == 1 else (3 if step_idx == 3 else 0)
		else:
			anim_frame = 2 if sin(_anim_time * 0.85) > 0.15 else 0

		var dir_row := 0
		var face_flip := false
		if absf(look_dir.x) > absf(look_dir.y) * 0.85:
			dir_row = 1
			face_flip = (look_dir.x < 0.0)
		elif look_dir.y < 0.0:
			dir_row = 2
			face_flip = false
		else:
			dir_row = 0
			face_flip = false

		if not _is_rolling:
			if _stand_sheet_tex != null and _visual.texture != _stand_sheet_tex:
				_visual.texture = _stand_sheet_tex
				_visual.hframes = 4
				_visual.vframes = 3
			if _visual.hframes == 4 and _visual.vframes == 3:
				_visual.frame_coords = Vector2i(anim_frame, dir_row)
				_visual.flip_h = face_flip
			elif _visual.hframes == 4:
				_visual.frame = anim_frame
				if absf(look_dir.x) > 0.1:
					_visual.flip_h = look_dir.x < 0.0

			var lunge_off := (facing_direction * 2.6) if (_is_attacking or _is_dash_stabbing) else Vector2.ZERO
			if _parry_pose_timer > 0.0:
				var brace_dir: float = 1.0 if look_dir.x >= 0.0 else -1.0
				_visual.rotation = -0.14 * brace_dir
				_visual.position = Vector2(-look_dir.x * 2.0, -15.0)
				_visual.scale = _squash_scale
			elif _is_attacking or _is_dash_stabbing:
				_visual.rotation = clampf(facing_direction.x * 0.14, -0.14, 0.14)
				_visual.position = Vector2(lunge_off.x, -15.0 + lunge_off.y * 0.45)
				_visual.scale = _squash_scale
			elif is_moving:
				var stride_wave := sin(_anim_time * stride_rate * 1.55)
				var bob_h := absf(stride_wave) * (2.2 if _is_sprinting else 1.5)
				_visual.rotation = stride_wave * (0.085 if _is_sprinting else 0.052)
				_visual.position = Vector2(lunge_off.x, -15.0 - bob_h + lunge_off.y * 0.4)
				var str_y := 1.0 + absf(stride_wave) * (0.045 if _is_sprinting else 0.028)
				var str_x := 1.0 - absf(stride_wave) * (0.032 if _is_sprinting else 0.020)
				_visual.scale = Vector2(str_x * _squash_scale.x, str_y * _squash_scale.y)
			else:
				var breath := sin(_anim_time * 0.85) * 0.030
				_visual.rotation = sin(_anim_time * 0.45) * 0.018
				_visual.position = Vector2(lunge_off.x, -15.0 + sin(_anim_time * 0.85) * 0.45 + lunge_off.y * 0.4)
				_visual.scale = Vector2((1.0 - breath * 0.45) * _squash_scale.x, (1.0 + breath) * _squash_scale.y)

		# Legacy 28x28 blocky armor overlays stay hidden so our 36x36 32-bit hero sprite stays crisp
		if _armor_body_sprite != null:
			_armor_body_sprite.visible = false
		if _headgear_sprite != null:
			_headgear_sprite.visible = false

		# Draw weapon & shield behind the hero when facing forward (up/away from camera),
		# and in front of the hero when facing towards the camera (down) or sideways.
		var should_be_behind: bool = (dir_row == 2) or (look_dir.y < -0.45)
		if should_be_behind != _weapon_behind_hero:
			_weapon_behind_hero = should_be_behind
			if _weapon_behind_hero:
				move_child(_attack_pivot, 0)
				move_child(_shield_pivot, 0)
			else:
				var last_idx: int = get_child_count() - 1
				move_child(_attack_pivot, last_idx)
				move_child(_shield_pivot, last_idx)

	# Anchor attack & shield pivots to the Hero's chest/shoulders (not their boots!)
	var torso_y: float = (_visual.position.y + 2.0) if _visual != null else -13.0
	_attack_pivot.position = Vector2(0.0, torso_y)
	_shield_pivot.position = Vector2(0.0, torso_y)

	# Weapons stay cleanly sheathed/hidden during idle & walking; appear seamlessly on attack/charge/skill
	var show_wpn: bool = _weapon_vis_alpha > 0.02
	var dual_active: bool = (weapon_style in ["dual_swords", "daggers", "unarmed"])
	_sword_visual.visible = show_wpn
	if _offhand_sword_visual != null:
		_offhand_sword_visual.visible = show_wpn and dual_active
	if _main_hand_arm != null:
		_main_hand_arm.visible = false
	if _off_hand_arm != null:
		_off_hand_arm.visible = false

	if _is_charging_heavy:
		_attack_pivot.rotation = facing_direction.angle()
		var jitter := randf_range(-0.6, 0.6) if _heavy_full_notified else 0.0
		var ch_mod := Color(1.25, 1.16, 0.86, _weapon_vis_alpha) if _heavy_full_notified else Color(1.08, 1.04, 0.94, _weapon_vis_alpha)
		if _is_dual_wield():
			_sword_visual.position = Vector2(2.0 + jitter, 4.5 + jitter)
			_sword_visual.rotation = 0.48
			_offhand_sword_visual.position = Vector2(2.0 + jitter, -4.5 - jitter)
			_offhand_sword_visual.rotation = -0.48
			_offhand_sword_visual.scale = _weapon_scale
			_offhand_sword_visual.flip_v = not (facing_direction.x < 0.0)
			_offhand_sword_visual.self_modulate = ch_mod
		else:
			_sword_visual.position = Vector2(2.0 + jitter, jitter)
			_sword_visual.rotation = 0.0
		_sword_visual.scale = _weapon_scale
		_sword_visual.flip_v = (facing_direction.x < 0.0)
		_sword_visual.self_modulate = ch_mod
	elif not _is_attacking and not _is_dash_stabbing:
		_attack_pivot.rotation = facing_direction.angle()
		var wt_a := Color(_weapon_tint.r, _weapon_tint.g, _weapon_tint.b, _weapon_vis_alpha)
		if weapon_style == "unarmed" and _offhand_sword_visual != null:
			_sword_visual.position = Vector2(7.0, 4.0)
			_sword_visual.rotation = -0.10
			_offhand_sword_visual.position = Vector2(6.0, -4.0)
			_offhand_sword_visual.rotation = 0.10
			_offhand_sword_visual.scale = _weapon_scale
			_offhand_sword_visual.flip_v = not (facing_direction.x < 0.0)
			_offhand_sword_visual.self_modulate = Color(1.0, 1.0, 1.0, _weapon_vis_alpha)
		elif _is_dual_wield():
			_sword_visual.position = Vector2(8.0, 4.5)
			_sword_visual.rotation = 0.22
			_offhand_sword_visual.position = Vector2(8.0, -4.5)
			_offhand_sword_visual.rotation = -0.22
			_offhand_sword_visual.scale = _weapon_scale
			_offhand_sword_visual.flip_v = not (facing_direction.x < 0.0)
			_offhand_sword_visual.self_modulate = wt_a
		else:
			_sword_visual.position = Vector2(8.0, 3.0)
			_sword_visual.rotation = 0.0
		_sword_visual.scale = _weapon_scale
		_sword_visual.flip_v = (facing_direction.x < 0.0)
		_sword_visual.self_modulate = wt_a
	else:
		var wt_act := Color(_weapon_tint.r, _weapon_tint.g, _weapon_tint.b, _weapon_vis_alpha)
		_sword_visual.flip_v = (facing_direction.x < 0.0)
		_sword_visual.self_modulate = wt_act
		if _is_dual_wield():
			_offhand_sword_visual.flip_v = not (facing_direction.x < 0.0)
			_offhand_sword_visual.self_modulate = wt_act

	# Shield stays hidden until actively guarding/parrying, and ALWAYS stays UPRIGHT (never sideways!)
	var show_shd: bool = _shield_vis_alpha > 0.02
	_shield_pivot.rotation = 0.0
	_shield_visual.visible = show_shd
	if _shield_hand_arm != null:
		_shield_hand_arm.visible = false
	if show_shd:
		var shd_off: Vector2 = guard_direction * (9.5 - _shield_recoil)
		_shield_visual.position = shd_off
		_shield_visual.rotation = 0.0
		_shield_visual.flip_h = (guard_direction.x < 0.0)
		_shield_aura.visible = _is_guarding
		_shield_aura.position = shd_off - (_shield_aura.size * 0.5)
		if _parry_window_timer > 0.0:
			_shield_aura.color = Color(0.95, 0.84, 0.52, 0.52 * _shield_vis_alpha)
			_shield_visual.self_modulate = Color(1.22, 1.15, 0.96, _shield_vis_alpha)
		else:
			_shield_aura.color = Color(0.58, 0.68, 0.78, 0.28 * _shield_vis_alpha)
			_shield_visual.self_modulate = Color(1.0, 1.0, 1.0, _shield_vis_alpha)
	else:
		_shield_aura.visible = false

	if _facing_indicator != null:
		var dir := guard_direction if _is_guarding else facing_direction
		var offset := dir * 6.0
		_facing_indicator.position = offset - (_facing_indicator.size * 0.5)


func _fire_hero_projectile(dir: Vector2, dmg: int, kb: float, tint_col: Color) -> void:
	if get_parent() == null:
		return
	var proj := PartyProjectileScene.instantiate()
	proj.global_position = global_position + (dir * 10.0)
	proj.direction = dir.normalized()
	proj.damage = dmg
	proj.knockback_force = kb
	proj.shooter = self
	proj.tint = tint_col
	get_parent().add_child(proj)


func _try_quick_swap_weapon() -> void:
	var world := get_parent()
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	if inv == null or not inv.has_method("cycle_quick_weapon"):
		return
	var new_id: String = inv.cycle_quick_weapon()
	var nm: String = String(ItemData.get_item(new_id).get("name", new_id))
	SfxPlayer.play(self, "click", 0.08)
	CombatVfx.spawn_popup(world, global_position, nm.to_upper(), Color(1.0, 0.92, 0.55, 1.0))


func apply_equipment_from_inventory(inv: Node) -> void:
	if inv == null:
		return
	equipped_weapon_id = inv.get_equipped_weapon_id(true)
	var wcfg: Dictionary = ItemData.get_item(equipped_weapon_id)
	if not wcfg.is_empty():
		weapon_style = String(wcfg.get("style", "melee_1h"))
		weapon_two_handed = bool(wcfg.get("two_handed", false))
		weapon_speed_mult = float(wcfg.get("speed_mult", 1.0))
		weapon_knockback = float(wcfg.get("knockback", 130.0))
		weapon_ammo_type = String(wcfg.get("ammo_type", ""))
		attack_power = int(wcfg.get("damage", 24))
		weapon_reach = float(wcfg.get("reach", 26.0))
		weapon_crit_chance = float(wcfg.get("crit_chance", 0.05))
		_equipped_legendary_trait = String(wcfg.get("legendary_trait", ""))
		var raw_tint = wcfg.get("tint", Color.WHITE)
		_weapon_tint = raw_tint if raw_tint is Color else Color.WHITE
		_weapon_scale = Vector2(1.0, 1.0) if weapon_two_handed else Vector2(0.92, 0.92)
		if _reach_cursor != null:
			_reach_cursor.reach_radius = minf(weapon_reach, 52.0)
		if _sword_visual != null:
			if equipped_weapon_id == "" or equipped_weapon_id == "bare_hands" or weapon_style == "unarmed":
				var fist_path: String = ItemData.get_held_texture("bare_hands")
				if fist_path == "":
					fist_path = "res://assets/textures/held/held_fist.png"
				var fist_tex: Texture2D = TextureLoader.load_tex(fist_path)
				if fist_tex != null:
					_sword_visual.texture = fist_tex
				_sword_visual.region_enabled = false
				_sword_visual.visible = true
				_weapon_scale = Vector2(0.82, 0.82)
				_sword_visual.scale = _weapon_scale
				_sword_visual.self_modulate = Color.WHITE
				if _offhand_sword_visual != null:
					_offhand_sword_visual.visible = false
			else:
				_sword_visual.visible = true
				var held_path := ItemData.get_held_texture(equipped_weapon_id)
				var held_tex: Texture2D = TextureLoader.load_tex(held_path) if held_path != "" else null
				if held_tex != null:
					_sword_visual.texture = held_tex
				var dual_mode: bool = weapon_style in ["dual_swords", "daggers"]
				if dual_mode and held_tex != null:
					var tw: float = float(held_tex.get_width())
					var th: float = float(held_tex.get_height())
					var half_h: float = floorf(th * 0.5)
					_sword_visual.region_enabled = true
					_sword_visual.region_rect = Rect2(0.0, 0.0, tw, half_h)
					if _offhand_sword_visual != null:
						_offhand_sword_visual.texture = held_tex
						_offhand_sword_visual.region_enabled = true
						_offhand_sword_visual.region_rect = Rect2(0.0, half_h, tw, th - half_h)
						_offhand_sword_visual.scale = _weapon_scale
						_offhand_sword_visual.self_modulate = _weapon_tint
						_offhand_sword_visual.visible = true
				else:
					_sword_visual.region_enabled = false
					if _offhand_sword_visual != null:
						_offhand_sword_visual.visible = false
				_sword_visual.scale = _weapon_scale
				_sword_visual.self_modulate = _weapon_tint
	var world_eq := get_parent()
	if world_eq != null:
		var drm_eq := world_eq.get_node_or_null("DungeonRunManager")
		if drm_eq != null and drm_eq.has_method("record_weapon_used"):
			drm_eq.record_weapon_used(equipped_weapon_id)

	if _shield_visual != null:
		var off_slot: Dictionary = inv.hero_equip.get("offhand", {})
		var off_id := String(off_slot.get("id", ""))
		_has_offhand_shield = (off_id != "" and not weapon_two_handed)
		if _has_offhand_shield:
			var off_path := ItemData.get_held_texture(off_id)
			var off_tex: Texture2D = TextureLoader.load_tex(off_path) if off_path != "" else null
			if off_tex != null:
				_shield_visual.texture = off_tex
		_shield_visual.visible = false

	# Visible equipped armor overlays (defaults to unarmored white tunic & pants when empty)
	if _armor_body_sprite != null:
		var body_set := ""
		var chest_slot: Dictionary = inv.hero_equip.get("chest", {})
		var legs_slot: Dictionary = inv.hero_equip.get("legs", {})
		if not chest_slot.is_empty():
			body_set = String(ItemData.get_item(String(chest_slot.get("id", ""))).get("set_id", ""))
		elif not legs_slot.is_empty():
			body_set = String(ItemData.get_item(String(legs_slot.get("id", ""))).get("set_id", ""))
		var body_path := ItemData.get_armor_body_sheet(body_set)
		_armor_body_sprite.texture = TextureLoader.load_tex(body_path) if body_path != "" else null

	if _headgear_sprite != null:
		var head_set := ""
		var head_slot: Dictionary = inv.hero_equip.get("head", {})
		if not head_slot.is_empty():
			head_set = String(ItemData.get_item(String(head_slot.get("id", ""))).get("set_id", ""))
		var head_path := ItemData.get_armor_head_sheet(head_set)
		_headgear_sprite.texture = TextureLoader.load_tex(head_path) if head_path != "" else null

	var arm: Dictionary = inv.get_armor_totals(true)
	attack_power += int(arm.get("weapon_dmg_bonus", 0))
	weapon_speed_mult = clampf(weapon_speed_mult + float(arm.get("weapon_spd_bonus", 0.0)), 0.55, 2.40)
	weapon_crit_chance = clampf(weapon_crit_chance + float(arm.get("weapon_crit_bonus", 0.0)), 0.0, 0.90)
	_weapon_buff_descs.clear()
	for bd in arm.get("weapon_buff_descs", []):
		_weapon_buff_descs.append(String(bd))
	_armor_damage_reduction = clampf(float(arm.get("armor", 0)) * 0.010, 0.0, 0.46)
	var active_set: String = String(arm.get("active_set", ""))
	var sb: Dictionary = ItemData.get_set_bonus(active_set) if active_set != "" else {}
	_armor_move_mult = float(sb.get("move_mult", 1.0))
	skill_damage_mult = float(sb.get("skill_mult", 1.0))
	block_stamina_multiplier = 0.85 * float(sb.get("block_mult", 1.0))

	if _health != null:
		var class_base_hp: int = ItemData.get_class_base_hp(weapon_style)
		var vit_bonus: int = 0
		if world_eq != null:
			var prog_eq := world_eq.get_node_or_null("ProgressionManager")
			if prog_eq != null and "stats" in prog_eq:
				vit_bonus = (int(prog_eq.stats.get("vit", 10)) - 10) * 3
				if "unlocked_nodes" in prog_eq and prog_eq.unlocked_nodes.has("iron_vitality"):
					vit_bonus += 25
		var bonus_hp := int(sb.get("bonus_hp", 0)) + int(arm.get("armor", 0)) + _tree_bonus_hp + vit_bonus
		var target_max := maxi(50, class_base_hp + bonus_hp)
		var cur_max := int(_health.max_hp)
		if cur_max != target_max:
			var diff := target_max - cur_max
			_health.max_hp = target_max
			_health.current_hp = clampi(int(_health.current_hp) + maxi(0, diff), 1, target_max)
			_health.health_changed.emit(_health.current_hp, _health.max_hp)

	# Bind 2 Weapon Skills (1, 2) + 1 Armor Active Skill (3)!
	var wsks: Array = wcfg.get("skills", ["aegis_rush", "radiant_bastion"])
	var ask: String = String(arm.get("armor_skill", "bulwark_aura"))
	equipped_skills = [
		String(wsks[0]) if wsks.size() > 0 else "aegis_rush",
		String(wsks[1]) if wsks.size() > 1 else "radiant_bastion",
		ask,
	]
	skill_cooldowns = [0.0, 0.0, 0.0]
	_refresh_weapon_hand_textures()


func apply_skill_tree_passives(mods: Dictionary) -> void:
	_tree_mods = mods.duplicate()
	move_speed = 62.0 * float(mods.get("move_mult", 1.0))
	sprint_stamina_cost_per_sec = 18.0 * float(mods.get("sprint_cost_mult", 1.0))
	roll_stamina_cost = 24.0 * float(mods.get("roll_cost_mult", 1.0))
	roll_cooldown = maxf(0.32, 0.56 - float(mods.get("roll_cd_sub", 0.0)))
	roll_duration = 0.34 + float(mods.get("roll_dur_add", 0.0))
	parry_window = 0.28 + float(mods.get("parry_bonus", 0.0))
	heavy_max_charge_time = 0.88 * float(mods.get("heavy_charge_mult", 1.0))
	block_stamina_multiplier = 0.85 * float(mods.get("block_mult", 1.0))
	stamina_regen_rate = 34.0 * float(mods.get("stam_regen_mult", 1.0))
	mana_regen_rate = 12.0 * float(mods.get("mana_regen_mult", 1.0))

	var new_max_mana := 100.0 + float(mods.get("bonus_mana", 0.0))
	if new_max_mana != max_mana:
		var mdiff := new_max_mana - max_mana
		max_mana = new_max_mana
		current_mana = clampf(current_mana + maxf(0.0, mdiff), 0.0, max_mana)
		mana_changed.emit(current_mana, max_mana)

	var meta_flasks: int = 0
	var world_p := get_parent()
	if world_p != null:
		var prog_p := world_p.get_node_or_null("ProgressionManager")
		if prog_p != null and prog_p.has_method("get_perk_rank"):
			meta_flasks = int(prog_p.get_perk_rank("extra_flask"))
	var new_flasks := 3 + int(mods.get("bonus_flasks", 0)) + meta_flasks
	if new_flasks != max_flasks:
		var fdiff := new_flasks - max_flasks
		max_flasks = new_flasks
		current_flasks = clampi(current_flasks + maxi(0, fdiff), 0, max_flasks)
		flasks_changed.emit(current_flasks, max_flasks)
	flask_heal_amount = 45 + int(mods.get("bonus_flask_heal", 0))

	var new_bonus_hp := int(mods.get("bonus_hp", 0))
	if _health != null and new_bonus_hp != _tree_bonus_hp:
		var hp_diff := new_bonus_hp - _tree_bonus_hp
		_tree_bonus_hp = new_bonus_hp
		var cur_max := int(_health.max_hp)
		var target_max := maxi(50, cur_max + hp_diff)
		_health.max_hp = target_max
		_health.current_hp = clampi(int(_health.current_hp) + maxi(0, hp_diff), 1, target_max)
		_health.health_changed.emit(_health.current_hp, _health.max_hp)


func _end_room_entry_grace() -> void:
	var world := get_parent()
	if world == null:
		return
	var drm := world.get_node_or_null("DungeonRunManager")
	if drm != null and drm.has_method("end_room_entry_grace"):
		drm.end_room_entry_grace()


func _update_parry_indicator() -> void:
	if _parry_indicator == null or not _parry_indicator.has_method("set_active"):
		return
	if _is_rolling or _is_dash_stabbing or _guard_break_timer > 0.0:
		_counter_target = null
		_counter_projectile = null
		_unblockable_threat = null
		_parry_indicator.set_active(false)
		return
	var best_parry: Node2D = null
	var best_parry_dist := INF
	var best_unblock: Node2D = null
	var best_unblock_dist := INF
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var hc := enemy.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_dead") and hc.is_dead():
			continue
		var will_hit: bool = true
		if enemy.has_method("will_hit_point"):
			will_hit = bool(enemy.will_hit_point(global_position))
		if not will_hit:
			continue
		var dist := global_position.distance_to(enemy.global_position)
		if enemy.has_method("is_unblockable_now") and enemy.is_unblockable_now():
			if dist < best_unblock_dist:
				best_unblock_dist = dist
				best_unblock = enemy
		elif enemy.has_method("is_parryable_now") and enemy.is_parryable_now():
			if dist < best_parry_dist:
				best_parry_dist = dist
				best_parry = enemy

	# Class-specific projectile parry windows:
	# Mage: medium arcane barrier range; Ranger (bow/daggers): tight last-moment window; Knight: perfect-block range.
	var arch: String = _get_parry_archetype()
	var proj_max_dist: float = 115.0 if arch == "mage" else (56.0 if (arch == "ranger_bow" or arch == "ranger_dagger") else 110.0)
	var proj_max_tti: float = 0.75 if arch == "mage" else (0.36 if (arch == "ranger_bow" or arch == "ranger_dagger") else 0.72)
	var best_proj: Node2D = null
	var best_proj_dist := INF
	for pnode in get_tree().get_nodes_in_group("enemy_projectile"):
		var proj := pnode as Node2D
		if proj == null or not is_instance_valid(proj):
			continue
		if proj.has_method("is_threatening") and bool(proj.is_threatening(global_position, proj_max_dist, proj_max_tti)):
			var pdist := global_position.distance_to(proj.global_position)
			if pdist < best_proj_dist:
				best_proj_dist = pdist
				best_proj = proj

	_counter_target = best_parry if arch == "knight" else null
	_counter_projectile = best_proj
	_unblockable_threat = best_unblock

	if _unblockable_threat != null and (_counter_target == null or best_unblock_dist <= best_parry_dist) and _counter_projectile == null:
		var u_off: float = -42.0 if _unblockable_threat.is_in_group("boss") else -26.0
		_parry_indicator.global_position = _unblockable_threat.global_position + Vector2(0.0, u_off)
		_parry_indicator.set_active(true, "unblockable")
	elif _counter_target != null:
		var p_off: float = -42.0 if _counter_target.is_in_group("boss") else -26.0
		_parry_indicator.global_position = _counter_target.global_position + Vector2(0.0, p_off)
		_parry_indicator.set_active(true, "parry")
	elif _counter_projectile != null:
		_parry_indicator.global_position = _counter_projectile.global_position + Vector2(0.0, -18.0)
		_parry_indicator.set_active(true, "parry")
	else:
		_parry_indicator.set_active(false)


func _find_melee_magnet_target() -> Node2D:
	var best: Node2D = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var hc := enemy.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_dead") and hc.is_dead():
			continue
		var rel := enemy.global_position - global_position
		var dist := rel.length()
		if dist > 48.0 or dist < 1.0:
			continue
		var dot_val := (rel / dist).dot(facing_direction)
		if dot_val > 0.25 and dist < best_score:
			best_score = dist
			best = enemy
	return best


func _apply_posture_and_execution(enemy: Node2D, base_dmg: int, posture_amt: float) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var posture := enemy.get_node_or_null("PostureComponent")
	if posture == null:
		return
	if posture.has_method("is_broken") and posture.is_broken():
		posture.consume_execution()
		var exec_bonus := maxi(18, int(roundf(float(base_dmg) * 1.2)))
		var hc := enemy.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("take_damage"):
			hc.take_damage(exec_bonus)
		SfxPlayer.play(self, "heavy", 0.02)
		add_screen_shake(6.2)
		_apply_hitstop(0.11)
		CombatVfx.spawn_impact_frame(get_tree(), Color(1.0, 0.92, 0.45, 0.50), 0.07)
		CombatVfx.spawn_ring(get_parent(), enemy.global_position, Color(1.0, 0.88, 0.25, 0.98), 8.0, 48.0, 0.28)
		CombatVfx.spawn_sparks(get_parent(), enemy.global_position, facing_direction, Color(1.0, 0.92, 0.35, 1.0), 16, PI, 40.0, 96.0)
		CombatVfx.spawn_popup(get_parent(), enemy.global_position + Vector2(0, -14), "EXECUTE! -%d" % (base_dmg + exec_bonus), Color(1.0, 0.92, 0.32, 1.0))
	elif posture.has_method("add_posture"):
		var broke: bool = posture.add_posture(posture_amt)
		if broke and enemy.has_method("apply_stun"):
			enemy.apply_stun(2.4, self)
			add_screen_shake(4.5)
			_apply_hitstop(0.07)


func _apply_perfect_dodge_slowmo(duration: float) -> void:
	if _slowmo_active or _hitstop_active:
		return
	_slowmo_active = true
	Engine.time_scale = 0.28
	await get_tree().create_timer(duration, true, false, true).timeout
	if not _hitstop_active:
		Engine.time_scale = 1.0
	_slowmo_active = false


func _apply_parry_slowmo(duration: float = 0.40) -> void:
	if _slowmo_active:
		return
	_slowmo_active = true
	Engine.time_scale = 0.16
	if _parry_zoom_tween != null and _parry_zoom_tween.is_running():
		_parry_zoom_tween.kill()
	_parry_zoom_tween = create_tween()
	_parry_zoom_tween.set_ignore_time_scale(true)
	_parry_zoom_tween.tween_property(self, "_parry_zoom_bonus", 0.16, 0.10).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_parry_zoom_tween.tween_interval(maxf(0.08, duration - 0.14))
	_parry_zoom_tween.tween_property(self, "_parry_zoom_bonus", 0.0, 0.22).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(duration, true, false, true).timeout
	if not _hitstop_active:
		Engine.time_scale = 1.0
	_slowmo_active = false


func play_drag_down_death() -> void:
	if _is_dying_drag:
		return
	_is_dying_drag = true
	_cancel_flask_drink()
	_is_sprinting = false
	_is_rolling = false
	_is_dash_stabbing = false
	_end_attack()
	_end_guard()
	_cancel_heavy_charge()
	velocity = Vector2.ZERO
	if _hurtbox != null:
		_hurtbox.is_invincible = true

	# Dramatic slow-motion + smooth camera zoom-in on the dying hero
	if _parry_zoom_tween != null and _parry_zoom_tween.is_running():
		_parry_zoom_tween.kill()
	_parry_zoom_bonus = 0.0
	if _death_zoom_tween != null and _death_zoom_tween.is_running():
		_death_zoom_tween.kill()
	Engine.time_scale = 0.22
	_death_zoom_tween = create_tween()
	_death_zoom_tween.set_ignore_time_scale(true)
	_death_zoom_tween.tween_property(self, "_death_zoom_bonus", 0.55, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -14.0), "DRAGGED BELOW...", Color(0.74, 0.34, 0.88, 1.0))
	add_screen_shake(5.5)

	# Spawn dark shadow-rift fissure and 4 clutching shadow tendrils beneath the Hero
	var rift := Node2D.new()
	rift.name = "DragDownRift"
	rift.z_index = -1
	rift.position = Vector2(0.0, 2.0)
	add_child(rift)

	var hole := Polygon2D.new()
	hole.color = Color(0.04, 0.02, 0.07, 0.94)
	hole.polygon = PackedVector2Array([
		Vector2(-12.0, -2.0), Vector2(-6.0, -6.0), Vector2(6.0, -6.0), Vector2(12.0, -2.0),
		Vector2(12.0, 3.0), Vector2(6.0, 6.0), Vector2(-6.0, 6.0), Vector2(-12.0, 3.0),
	])
	hole.scale = Vector2(0.2, 0.2)
	rift.add_child(hole)

	var tendrils: Array[ColorRect] = []
	var tx_offsets: Array[float] = [-7.0, -3.0, 2.0, 6.0]
	for tx in tx_offsets:
		var tr := ColorRect.new()
		tr.color = Color(0.08, 0.03, 0.14, 0.95)
		tr.position = Vector2(tx, 0.0)
		tr.size = Vector2(2.0, 1.0)
		rift.add_child(tr)
		tendrils.append(tr)

	var orig_vis_pos: Vector2 = _visual.position if _visual != null else Vector2(0.0, -11.0)
	var orig_vis_scale: Vector2 = _visual.scale if _visual != null else Vector2.ONE
	var orig_vis_mod: Color = _visual.modulate if _visual != null else Color.WHITE

	# Phase 1: Rift tears open & tendrils reach up to grip Hero in slow motion (0.42s real-time)
	var tw1 := create_tween()
	tw1.set_ignore_time_scale(true)
	tw1.set_parallel(true)
	tw1.tween_property(hole, "scale", Vector2(1.15, 1.0), 0.42).set_ease(Tween.EASE_OUT)
	for tr in tendrils:
		tw1.tween_property(tr, "position:y", -14.0, 0.42).set_ease(Tween.EASE_OUT)
		tw1.tween_property(tr, "size:y", 15.0, 0.42).set_ease(Tween.EASE_OUT)
	await tw1.finished

	# Phase 2: Drag Hero down into the earth & dissolve into the cycle (0.85s real-time)
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(0.55, 0.22, 0.78, 0.92), 14, PI, 18.0, 48.0)
	var tw2 := create_tween()
	tw2.set_ignore_time_scale(true)
	tw2.set_parallel(true)
	if _visual != null:
		tw2.tween_property(_visual, "position:y", orig_vis_pos.y + 15.0, 0.85).set_ease(Tween.EASE_IN)
		tw2.tween_property(_visual, "scale", Vector2(0.75, 0.12), 0.85).set_ease(Tween.EASE_IN)
		tw2.tween_property(_visual, "modulate", Color(0.18, 0.06, 0.24, 0.0), 0.85).set_ease(Tween.EASE_IN)
	for tr in tendrils:
		tw2.tween_property(tr, "position:y", 2.0, 0.80).set_ease(Tween.EASE_IN)
		tw2.tween_property(tr, "size:y", 1.0, 0.80).set_ease(Tween.EASE_IN)
	tw2.tween_property(hole, "scale", Vector2(0.05, 0.05), 0.88).set_ease(Tween.EASE_IN)
	await tw2.finished

	# Hold briefly on the empty rift before the summary sheet transitions in
	await get_tree().create_timer(0.18, true, false, true).timeout
	Engine.time_scale = 1.0

	if is_instance_valid(rift):
		rift.queue_free()
	if _visual != null:
		_visual.position = orig_vis_pos
		_visual.scale = orig_vis_scale
		_visual.modulate = orig_vis_mod
	if _hurtbox != null:
		_hurtbox.is_invincible = false
	_is_dying_drag = false


func play_dig_out_revive() -> void:
	if _is_dying_drag:
		return
	_is_dying_drag = true
	_cancel_flask_drink()
	_is_sprinting = false
	_is_rolling = false
	_is_dash_stabbing = false
	_end_attack()
	_end_guard()
	_cancel_heavy_charge()
	velocity = Vector2.ZERO
	if _hurtbox != null:
		_hurtbox.is_invincible = true

	# Slow, dramatic curse-revival: crisp pixel-art cracked rift & disturbed earth in Haven
	SfxPlayer.play_at(self, global_position, "curse_revive", 0.03)
	var mound := Node2D.new()
	mound.name = "ReviveSoilMound"
	mound.z_index = -1
	mound.position = Vector2(0.0, 3.0)
	add_child(mound)

	var pit_img := Image.create(32, 16, false, Image.FORMAT_RGBA8)
	pit_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var col_rim_dark := Color(0.14, 0.09, 0.08, 1.0)
	var col_rim := Color(0.26, 0.17, 0.14, 1.0)
	var col_rim_hi := Color(0.36, 0.25, 0.19, 1.0)
	var col_pit := Color(0.07, 0.04, 0.11, 1.0)
	for py in range(16):
		for px in range(32):
			var dx: float = (float(px) - 15.5) / 14.5
			var dy: float = (float(py) - 8.0) / 6.2
			var d2: float = dx * dx + dy * dy
			if d2 <= 0.56:
				pit_img.set_pixel(px, py, col_pit)
			elif d2 <= 0.92:
				var c_r: Color = col_rim_hi if (py < 7 and (px + py) % 3 == 0) else (col_rim_dark if py >= 11 else col_rim)
				pit_img.set_pixel(px, py, c_r)
			elif d2 <= 1.06 and ((px * 5 + py * 3) % 4 != 0):
				pit_img.set_pixel(px, py, col_rim_dark)
	var pit_spr := Sprite2D.new()
	pit_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pit_spr.texture = ImageTexture.create_from_image(pit_img)
	mound.add_child(pit_spr)

	var rune_img := Image.create(24, 12, false, Image.FORMAT_RGBA8)
	rune_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for ry in range(12):
		for rx in range(24):
			var rdx: float = (float(rx) - 11.5) / 9.5
			var rdy: float = (float(ry) - 5.5) / 4.2
			var rd2: float = rdx * rdx + rdy * rdy
			if rd2 <= 0.72 and ((rx + ry) % 2 == 0 or rd2 <= 0.30):
				rune_img.set_pixel(rx, ry, Color(1.0, 1.0, 1.0, 1.0))
	var rune_glow := Sprite2D.new()
	rune_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rune_glow.texture = ImageTexture.create_from_image(rune_img)
	rune_glow.modulate = Color(0.58, 0.24, 0.88, 0.78)
	mound.add_child(rune_glow)

	var orig_vis_pos: Vector2 = _visual.position if _visual != null else Vector2(0.0, -11.0)
	var orig_vis_scale: Vector2 = _visual.scale if _visual != null else Vector2.ONE
	var orig_vis_mod: Color = _visual.modulate if _visual != null else Color.WHITE

	if _visual != null:
		_visual.position = Vector2(orig_vis_pos.x, orig_vis_pos.y + 16.0)
		_visual.scale = Vector2(orig_vis_scale.x * 1.12, orig_vis_scale.y * 0.12)
		_visual.modulate = Color(0.56, 0.36, 0.84, 0.86)

	# Phase 1 (0.52s): Ground cracks open & cursed violet aura pulses beneath
	SfxPlayer.play(self, "step_grass", 0.05)
	add_screen_shake(2.2)
	CombatVfx.spawn_attack_light(get_parent(), global_position + Vector2(0.0, 3.0), Color(0.64, 0.28, 0.96, 1.0), 1.4, 2.1, 1.85)
	CombatVfx.spawn_ring(get_parent(), global_position + Vector2(0.0, 3.0), Color(0.62, 0.28, 0.95, 0.85), 4.0, 30.0, 0.56)
	CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0.0, 3.0), Vector2.UP, Color(0.64, 0.34, 0.94, 0.95), 10, 1.5, 14.0, 38.0)
	var tw0 := create_tween()
	tw0.tween_property(rune_glow, "modulate", Color(0.84, 0.46, 1.0, 0.96), 0.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw0.finished
	if not is_instance_valid(self):
		return

	# Phase 2 (0.90s): Slow, heavy first heave halfway out of the cursed earth
	add_screen_shake(2.6)
	CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0.0, 2.0), Vector2.UP, Color(0.46, 0.32, 0.24, 0.96), 10, 1.4, 18.0, 48.0)
	var tw1 := create_tween()
	tw1.set_parallel(true)
	if _visual != null:
		tw1.tween_property(_visual, "position:y", orig_vis_pos.y + 6.5, 0.90).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw1.tween_property(_visual, "scale", Vector2(orig_vis_scale.x * 1.04, orig_vis_scale.y * 0.60), 0.90).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw1.tween_property(_visual, "modulate", Color(0.76, 0.60, 0.92, 0.96), 0.90)
		var tw_sh := create_tween()
		tw_sh.tween_property(_visual, "position:x", orig_vis_pos.x - 1.2, 0.16)
		tw_sh.tween_property(_visual, "position:x", orig_vis_pos.x + 1.2, 0.18)
		tw_sh.tween_property(_visual, "position:x", orig_vis_pos.x - 0.8, 0.18)
		tw_sh.tween_property(_visual, "position:x", orig_vis_pos.x, 0.18)
	await tw1.finished
	if not is_instance_valid(self):
		return

	# Phase 3 (0.82s): Slow final rise to full stature as curse embers lift off
	SfxPlayer.play(self, "roll", 0.05)
	add_screen_shake(3.4)
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(0.78, 0.52, 1.0, 1.0), 16, PI, 22.0, 58.0)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.76, 0.42, 1.0, 0.90), 6.0, 38.0, 0.54)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -16.0), "REVIVED BY THE CURSE", Color(0.84, 0.64, 1.0, 1.0))
	var tw2 := create_tween()
	tw2.set_parallel(true)
	if _visual != null:
		tw2.tween_property(_visual, "position:y", orig_vis_pos.y - 1.5, 0.82).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw2.tween_property(_visual, "scale", Vector2(orig_vis_scale.x * 0.96, orig_vis_scale.y * 1.06), 0.82).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw2.tween_property(_visual, "modulate", orig_vis_mod, 0.78)
	await tw2.finished
	if not is_instance_valid(self):
		return

	# Phase 4 (0.38s): Settle into stance while cursed rift slowly fades closed
	var tw3 := create_tween()
	tw3.set_parallel(true)
	if _visual != null:
		tw3.tween_property(_visual, "position", orig_vis_pos, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw3.tween_property(_visual, "scale", orig_vis_scale, 0.38).set_ease(Tween.EASE_OUT)
	if is_instance_valid(mound):
		tw3.tween_property(mound, "modulate:a", 0.0, 0.76)
	await tw3.finished
	if not is_instance_valid(self):
		return

	if is_instance_valid(mound):
		mound.queue_free()
	if _visual != null:
		_visual.position = orig_vis_pos
		_visual.scale = orig_vis_scale
		_visual.modulate = orig_vis_mod
	if _hurtbox != null:
		_hurtbox.is_invincible = false
	_is_dying_drag = false
