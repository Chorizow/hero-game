extends Node2D

# Optional Risk-Reward Blood Shrine for Dungeon Shrine rooms.
# Press [E] to trigger an Elite Ambush Trial for a guaranteed high-tier weapon chest + full heal.

signal trial_activated()

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")

var is_activated: bool = false
var is_completed: bool = false
var _anim_t: float = 0.0
var _player_near: bool = false
var _sprite: Sprite2D = null
var _light: PointLight2D = null
var _prompt_box: Control = null


func _ready() -> void:
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("interactable")

	WorldShadow.attach(self, 11.0, 4.5, 4.0)

	_sprite = Sprite2D.new()
	_sprite.name = "ShrineSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0.0, -18.0)
	TextureLoader.ensure_texture(_sprite, "res://assets/textures/blood_shrine.png")
	add_child(_sprite)

	_light = PointLight2D.new()
	_light.texture = CombatVfx.get_smooth_light_texture()
	_light.color = Color(0.95, 0.24, 0.30, 1.0)
	_light.energy = 0.72
	_light.texture_scale = 1.05
	_light.blend_mode = Light2D.BLEND_MODE_ADD
	_light.position = Vector2(0.0, -16.0)
	add_child(_light)

	_prompt_box = UiTheme.create_keycap_prompt(self, -46.0, "E", 44)
	if _prompt_box != null:
		_prompt_box.visible = false


func _process(delta: float) -> void:
	_anim_t += delta * 3.0
	_player_near = false
	if not is_activated:
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node2D and is_instance_valid(players[0]):
			var hero := players[0] as Node2D
			_player_near = global_position.distance_to(hero.global_position) <= 36.0

	if _prompt_box != null:
		_prompt_box.visible = _player_near and not is_activated
		if _prompt_box.visible:
			_prompt_box.position.y = -46.0 + sin(_anim_t * 2.0) * 1.2

	if _light != null:
		var pulse: float = 0.5 + 0.5 * sin(_anim_t * 2.2)
		if is_completed:
			_light.color = Color(0.96, 0.80, 0.34, 1.0)
			_light.energy = lerpf(0.65, 0.92, pulse)
		elif is_activated:
			_light.color = Color(1.0, 0.34, 0.20, 1.0)
			_light.energy = lerpf(0.95, 1.28, pulse)
		else:
			_light.color = Color(0.92, 0.22, 0.28, 1.0)
			_light.energy = lerpf(0.55, 0.82, pulse)

	if _sprite != null:
		if is_completed:
			_sprite.modulate = Color(1.06, 1.02, 0.92, 1.0)
		elif is_activated:
			_sprite.modulate = Color(1.08, 0.92, 0.92, 1.0)
		else:
			_sprite.modulate = Color(0.96, 0.95, 0.93, 1.0)

	queue_redraw()


func can_interact() -> bool:
	return not is_activated


func get_interact_radius() -> float:
	return 42.0


func interact() -> void:
	if is_activated:
		return
	is_activated = true
	if is_in_group("interactable"):
		remove_from_group("interactable")
	if _prompt_box != null:
		_prompt_box.visible = false
	SfxPlayer.play_at(self, global_position, "earth_fissure", 0.05)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.96, 0.22, 0.32, 0.96), 8.0, 56.0, 0.36)
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(1.0, 0.32, 0.38, 1.0), 16, PI, 26.0, 68.0)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -22.0), "BLOOD TRIAL BEGINS!", Color(1.0, 0.38, 0.42, 1.0))
	trial_activated.emit()


func mark_completed() -> void:
	is_completed = true
	SfxPlayer.play_at(self, global_position, "sanctuary", 0.04)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(1.0, 0.86, 0.34, 0.96), 8.0, 52.0, 0.38)
	queue_redraw()


func get_interact_prompt() -> String:
	return "[E] BLOOD TRIAL" if not is_activated else ""


func _draw() -> void:
	var pulse: float = 0.72 + 0.28 * sin(_anim_t * 2.2)
	var rune_col := Color(0.76, 0.16, 0.22, 0.56 * pulse)
	var rune_core := Color(0.96, 0.48, 0.46, 0.78 * pulse)
	if is_completed:
		rune_col = Color(0.86, 0.72, 0.28, 0.58)
		rune_core = Color(1.0, 0.92, 0.62, 0.82)
	elif is_activated:
		rune_col = Color(0.96, 0.30, 0.18, 0.72 * pulse)
		rune_core = Color(1.0, 0.76, 0.44, 0.88 * pulse)

	# Grounded weathered ritual ring beneath the stone plinth (soft, blends with dungeon stone)
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 4.0), 21.0, 10.5, Color(0.10, 0.03, 0.04, 0.24), 2.0)
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 4.0), 18.0, 9.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.08 * pulse), 2.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.42 * pulse))
	for r_off in [Vector2(-17.0, 4.0), Vector2(17.0, 4.0), Vector2(0.0, -5.0), Vector2(0.0, 13.0)]:
		draw_rect(Rect2(r_off - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), rune_core)

	# Subtle rising pixel ember motes
	for i in range(4):
		var phase: float = fposmod(_anim_t * 0.38 + float(i) * 0.25, 1.0)
		var ex: float = sin(_anim_t * 0.85 + float(i) * 1.9) * (6.0 + float(i % 2) * 3.0)
		var ey: float = -6.0 - phase * 28.0
		var ea: float = sin(phase * PI) * 0.72
		draw_rect(Rect2(floorf(ex), floorf(ey), 1.5, 1.5), Color(rune_core.r, rune_core.g, rune_core.b, ea))
