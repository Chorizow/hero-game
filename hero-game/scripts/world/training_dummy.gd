extends StaticBody2D

# Haven Training Yard Dummy — 32-bit weathered straw & burlap knight dummy
# for testing all 50 weapons, Hold-LMB Heavy Charges, Stagger breaks, and 3-second DPS!

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const HealthScript = preload("res://scripts/components/health_component.gd")
const HurtboxScript = preload("res://scripts/components/hurtbox_component.gd")
const PostureScript = preload("res://scripts/components/posture_component.gd")

var _health: Node = null
var _sprite: Sprite2D = null
var _dps_root: Control = null
var _dps_label: Label = null
var _hit_log: Array[Dictionary] = [] # {t, dmg}
var _wobble: float = 0.0
var _flash_t: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("training_dummy")
	collision_layer = 4
	collision_mask = 0

	_sprite = Sprite2D.new()
	_sprite.name = "DummySprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, "res://assets/textures/training_dummy.png")
	_sprite.offset = Vector2(0.0, -15.0)
	_sprite.position = Vector2(0.0, 5.0)
	add_child(_sprite)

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

	var hb = Area2D.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.set_script(HurtboxScript)
	hb.health_component = _health
	var hcs := CollisionShape2D.new()
	var hsh := RectangleShape2D.new()
	hsh.size = Vector2(16.0, 22.0)
	hcs.shape = hsh
	hb.add_child(hcs)
	add_child(hb)
	hb.hurt.connect(_on_hurt)

	var posture = Node2D.new()
	posture.name = "PostureComponent"
	posture.set_script(PostureScript)
	posture.max_posture = 90.0
	posture.bar_width = 18.0
	posture.bar_y_offset = -27.0
	add_child(posture)

	var tag: Dictionary = UiTheme.create_world_tag(self, "", -41.0, Color(1.0, 0.92, 0.58, 1.0), false, 45)
	_dps_root = tag["root"] as Control
	_dps_label = tag["label"] as Label
	_dps_root.visible = false

	WorldShadow.attach(self, 7.5, 3.0, 6.0)


func apply_stun(_duration: float, _source: Node2D = null) -> void:
	_wobble = 0.48
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -18), "STAGGERED!", Color(1.0, 0.92, 0.42, 1.0))


func _on_hurt(amount: int, _kb: Vector2, _src: Node2D) -> void:
	_health.current_hp = _health.max_hp
	_wobble = 0.38
	_flash_t = 0.12
	var now: float = float(Time.get_ticks_msec()) * 0.001
	_hit_log.append({"t": now, "dmg": amount})
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0, -16), "-%d" % amount, Color(1.0, 0.90, 0.46, 1.0))


func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta * 2.4)
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)

	if _sprite != null:
		_sprite.rotation = sin(_wobble * 26.0) * _wobble * 0.45
		_sprite.modulate = Color(1.9, 1.85, 1.7, 1.0) if _flash_t > 0.0 else Color.WHITE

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
		if _dps_root != null:
			_dps_root.visible = true
	else:
		if _dps_root != null:
			_dps_root.visible = false
