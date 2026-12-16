extends Area2D

# Timed dungeon floor spike trap: cycles IDLE -> TELEGRAPH (amber glint) -> ACTIVE (spikes up).
# Deals damage to party members standing on it unless they are dodge-rolling with i-frames.

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

@export var phase_offset: float = 0.0
@export var cycle_duration: float = 3.2
@export var telegraph_duration: float = 0.65
@export var active_duration: float = 0.85
@export var trap_damage: int = 16

var _spr: Sprite2D = null
var _tex_idle: Texture2D = null
var _tex_active: Texture2D = null
var _t: float = 0.0
var _was_active: bool = false
var _hit_cooldown: float = 0.0


func _ready() -> void:
	z_index = -6
	z_as_relative = false
	collision_layer = 0
	collision_mask = 2
	_t = fposmod(phase_offset, cycle_duration)

	_tex_idle = TextureLoader.load_tex("res://assets/textures/spike_trap_idle.png")
	_tex_active = TextureLoader.load_tex("res://assets/textures/spike_trap_active.png")

	_spr = Sprite2D.new()
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.texture = _tex_idle
	add_child(_spr)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(20.0, 18.0)
	cs.shape = sh
	add_child(cs)


func _physics_process(delta: float) -> void:
	_t = fposmod(_t + delta, cycle_duration)
	if _hit_cooldown > 0.0:
		_hit_cooldown = maxf(0.0, _hit_cooldown - delta)

	var idle_end: float = maxf(0.4, cycle_duration - telegraph_duration - active_duration)
	var tele_end: float = idle_end + telegraph_duration

	if _t < idle_end:
		_was_active = false
		if _spr != null:
			_spr.texture = _tex_idle
			_spr.self_modulate = Color.WHITE
	elif _t < tele_end:
		_was_active = false
		if _spr != null:
			_spr.texture = _tex_idle
			var pulse: float = 0.5 + 0.5 * sin(_t * 28.0)
			_spr.self_modulate = Color(1.0 + 0.65 * pulse, 0.72 + 0.25 * pulse, 0.35, 1.0)
	else:
		if not _was_active:
			_was_active = true
			SfxPlayer.play(self, "hit", 0.08, -6.0)
			if get_parent() != null:
				CombatVfx.spawn_attack_light(get_parent(), global_position, Color(1.0, 0.32, 0.22, 1.0), 0.55, 0.22, 1.15)
		if _spr != null:
			_spr.texture = _tex_active
			_spr.self_modulate = Color.WHITE
		if _hit_cooldown <= 0.0:
			_check_spike_hits()


func _check_spike_hits() -> void:
	for node in get_tree().get_nodes_in_group("party"):
		var body := node as Node2D
		if body == null or not is_instance_valid(body):
			continue
		if global_position.distance_to(body.global_position) <= 13.0:
			var hb := body.get_node_or_null("HurtboxComponent")
			if hb != null and hb.has_method("receive_hit"):
				var kb_dir := (body.global_position - global_position).normalized()
				if kb_dir == Vector2.ZERO:
					kb_dir = Vector2.DOWN
				var hit_ok: bool = hb.receive_hit(trap_damage, kb_dir * 120.0, self)
				if hit_ok:
					_hit_cooldown = 0.45
					if get_parent() != null:
						CombatVfx.spawn_popup(get_parent(), body.global_position, "SPIKED!", Color(1.0, 0.38, 0.26, 1.0))
					break
