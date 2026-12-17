extends CharacterBody2D

# Protected NPC for Dungeon Defense rooms ("Protect the Ward" multi-wave siege).
# Joins the "party" group so dungeon monsters automatically target and surround them,
# and healer companions (like Solis) can heal them.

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


func _ready() -> void:
	z_index = 0
	collision_layer = 2
	collision_mask = 1
	add_to_group("party")
	add_to_group("defense_ward")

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
	if _sprite != null:
		if _is_fallen:
			_sprite.modulate = Color(0.45, 0.42, 0.48, 0.72)
			_sprite.rotation = PI * 0.48
			_sprite.position = Vector2(0.0, -4.0)
		elif _hit_flash_t > 0.0:
			_sprite.modulate = Color(2.2, 0.75, 0.75, 1.0)
		else:
			_sprite.modulate = Color.WHITE
			_sprite.position = Vector2(0.0, -10.0 + sin(_anim_t) * 0.8)
	queue_redraw()
	if _overhead_ui != null:
		_overhead_ui.queue_redraw()


func _on_hurt(amount: int, _knockback: Vector2, _source: Node2D) -> void:
	if _is_safe or _is_fallen:
		return
	_hit_flash_t = 0.16
	SfxPlayer.play(self, "hit", 0.08)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -14.0), "-%d" % amount, Color(1.0, 0.42, 0.36, 1.0))
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(1.0, 0.55, 0.42, 0.95), 6, PI, 18.0, 44.0)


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
	ward_died.emit()


func set_victory_safe() -> void:
	_is_safe = true
	if is_in_group("party"):
		remove_from_group("party")
	if _hurtbox != null:
		_hurtbox.is_invincible = true
	if not _is_fallen:
		CombatVfx.spawn_ring(get_parent(), global_position, Color(0.42, 1.0, 0.72, 0.94), 8.0, 44.0, 0.38)
		CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -18.0), "SAVED! TAKE THIS!", Color(0.55, 1.0, 0.74, 1.0))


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

	pass


func _on_overhead_ui_draw() -> void:
	if _is_fallen or _overhead_ui == null:
		return
	var fnt: Font = UiTheme.get_pixel_font()
	var title_txt: String = "SAVED" if _is_safe else ("PROTECT: " + ward_name)
	var title_col: Color = Color(0.55, 1.0, 0.72, 1.0) if _is_safe else Color(0.76, 0.96, 1.0, 1.0)
	_overhead_ui.draw_string(fnt, Vector2(-48.0, -37.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, 96, 5, Color(0.04, 0.03, 0.06, 0.96))
	_overhead_ui.draw_string(fnt, Vector2(-48.0, -38.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, 96, 5, title_col)

	var bar_w: float = 34.0
	var bar_h: float = 4.0
	var bar_r := Rect2(Vector2(-bar_w * 0.5, -34.0), Vector2(bar_w, bar_h))
	_overhead_ui.draw_rect(bar_r.grow(2.0), Color(0.05, 0.04, 0.07, 0.96))
	_overhead_ui.draw_rect(bar_r.grow(1.0), Color(0.52, 0.44, 0.28, 0.92))
	_overhead_ui.draw_rect(bar_r, Color(0.14, 0.10, 0.13, 0.96))
	var ratio: float = get_hp_ratio()
	var fill_w: float = roundf(bar_w * ratio)
	if fill_w > 0.0:
		var hi_col: Color = Color(0.58, 0.98, 0.72, 1.0) if ratio > 0.5 else (Color(1.0, 0.88, 0.46, 1.0) if ratio > 0.25 else Color(1.0, 0.50, 0.44, 1.0))
		var mid_col: Color = Color(0.28, 0.82, 0.48, 1.0) if ratio > 0.5 else (Color(0.92, 0.64, 0.18, 1.0) if ratio > 0.25 else Color(0.84, 0.20, 0.22, 1.0))
		var lo_col: Color = Color(0.14, 0.50, 0.28, 1.0) if ratio > 0.5 else (Color(0.58, 0.36, 0.08, 1.0) if ratio > 0.25 else Color(0.48, 0.08, 0.10, 1.0))
		_overhead_ui.draw_rect(Rect2(bar_r.position, Vector2(fill_w, 1.0)), hi_col)
		_overhead_ui.draw_rect(Rect2(bar_r.position + Vector2(0.0, 1.0), Vector2(fill_w, 2.0)), mid_col)
		_overhead_ui.draw_rect(Rect2(bar_r.position + Vector2(0.0, 3.0), Vector2(fill_w, 1.0)), lo_col)
