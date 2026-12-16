extends StaticBody2D

# Haven Training Yard Dummy — lets the player test all 6 weapons, Hold-LMB Heavy Charges,
# Guard/Stagger breaks, and live 3-second DPS right in Haven Hamlet!

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const HealthScript = preload("res://scripts/components/health_component.gd")
const HurtboxScript = preload("res://scripts/components/hurtbox_component.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")

var _health: Node = null
var _dps_label: Label = null
var _hit_log: Array[Dictionary] = [] # {t, dmg}
var _wobble: float = 0.0
var _flash_t: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("training_dummy")
	collision_layer = 4
	collision_mask = 0

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 7.0
	cs.shape = sh
	add_child(cs)

	_health = Node.new()
	_health.name = "HealthComponent"
	_health.set_script(HealthScript)
	_health.max_hp = 99999
	add_child(_health)

	var hb := Area2D.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.set_script(HurtboxScript)
	hb.health_component = _health
	var hcs := CollisionShape2D.new()
	var hsh := RectangleShape2D.new()
	hsh.size = Vector2(14.0, 18.0)
	hcs.shape = hsh
	hb.add_child(hcs)
	add_child(hb)
	hb.hurt.connect(_on_hurt)

	var posture := Node2D.new()
	posture.name = "PostureComponent"
	posture.set_script(PostureScript)
	posture.max_posture = 90.0
	posture.bar_width = 18.0
	posture.bar_y_offset = -19.0
	add_child(posture)

	_dps_label = Label.new()
	_dps_label.text = "TRAINING DUMMY"
	_dps_label.position = Vector2(-42.0, -32.0)
	_dps_label.size = Vector2(84.0, 10.0)
	_dps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dps_label.add_theme_font_override("font", UiTheme.get_pixel_font())
	_dps_label.add_theme_font_size_override("font_size", 5)
	_dps_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.56, 1.0))
	_dps_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.95))
	_dps_label.add_theme_constant_override("outline_size", 2)
	_dps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dps_label)

	WorldShadow.attach(self, 6.5, 2.8, 6.0)


func apply_stun(_duration: float, _source: Node2D = null) -> void:
	_wobble = 0.42
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -14), "STAGGERED!", Color(1.0, 0.92, 0.42, 1.0))


func _on_hurt(amount: int, _kb: Vector2, _src: Node2D) -> void:
	_health.current_hp = _health.max_hp
	_wobble = 0.35
	_flash_t = 0.12
	var now: float = float(Time.get_ticks_msec()) * 0.001
	_hit_log.append({"t": now, "dmg": amount})
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -12), "-%d" % amount, Color(1.0, 0.90, 0.46, 1.0))


func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta * 2.4)
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)

	var now: float = float(Time.get_ticks_msec()) * 0.001
	var total: int = 0
	var fresh: Array[Dictionary] = []
	for h in _hit_log:
		if now - float(h["t"]) <= 3.0:
			fresh.append(h)
			total += int(h["dmg"])
	_hit_log = fresh
	if total > 0:
		_dps_label.text = "DPS: %d" % int(roundf(float(total) / 3.0))
	else:
		_dps_label.text = "TRAINING DUMMY"
	queue_redraw()


func _draw() -> void:
	var tilt: float = sin(_wobble * 24.0) * _wobble * 6.0
	var body_col := Color(1.0, 1.0, 1.0, 1.0) if _flash_t > 0.0 else Color(0.76, 0.58, 0.36, 1.0)
	var wood_col := Color(0.42, 0.28, 0.16, 1.0)
	# Wooden stand
	draw_line(Vector2(0.0, 6.0), Vector2(tilt, -12.0), wood_col, 3.0)
	draw_line(Vector2(-7.0 + tilt, -7.0), Vector2(7.0 + tilt, -7.0), wood_col, 2.4)
	# Burlap torso & head
	draw_rect(Rect2(Vector2(-5.0 + tilt, -11.0), Vector2(10.0, 10.0)), body_col)
	draw_rect(Rect2(Vector2(floorf(tilt) - 4.0, -18.0), Vector2(8.0, 7.0)), body_col)
	# Painted red bullseye target
	draw_rect(Rect2(Vector2(floorf(tilt) - 3.0, -9.0), Vector2(6.0, 6.0)), Color(0.92, 0.24, 0.24, 1.0))
	draw_rect(Rect2(Vector2(floorf(tilt) - 1.0, -7.0), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.80, 1.0))
