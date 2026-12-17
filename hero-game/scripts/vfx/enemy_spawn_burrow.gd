extends Node2D

# Ground-emergence enemy spawn animation:
# 1) Shrinking crimson/earth telegraph circle warns the player where a foe is burrowing up (0.0 -> 0.44s)
# 2) Cracked earth pit opens and the enemy crawls/rises out of the ground with dirt clods (0.44 -> 0.86s)
# 3) Enemy is restored to full AI/collision control and the burrow fades out cleanly.

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var target_enemy: Node2D = null
var telegraph_duration: float = 0.44
var crawl_duration: float = 0.42
var fade_duration: float = 0.30

var _elapsed: float = 0.0
var _revealed: bool = false
var _released: bool = false
var _orig_pos: Vector2 = Vector2.ZERO
var _orig_scale: Vector2 = Vector2.ONE
var _orig_mod: Color = Color.WHITE


func setup(enemy: Node2D, pos: Vector2) -> void:
	target_enemy = enemy
	global_position = pos
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if target_enemy != null and is_instance_valid(target_enemy):
		_orig_pos = pos
		_orig_scale = target_enemy.scale
		_orig_mod = target_enemy.modulate
		target_enemy.global_position = pos + Vector2(0.0, 10.0)
		target_enemy.visible = false
		target_enemy.process_mode = Node.PROCESS_MODE_DISABLED


func _process(delta: float) -> void:
	_elapsed += delta
	var total_spawn: float = telegraph_duration + crawl_duration

	if not _revealed and _elapsed >= telegraph_duration:
		_revealed = true
		SfxPlayer.play(self, "step_grass", 0.08, -4.0)
		CombatVfx.spawn_sparks(get_parent(), global_position + Vector2(0.0, 2.0), Vector2.UP, Color(0.46, 0.32, 0.20, 0.96), 9, 1.5, 18.0, 48.0)
		if target_enemy != null and is_instance_valid(target_enemy):
			target_enemy.visible = true

	if _revealed and not _released:
		var crawl_t: float = clampf((_elapsed - telegraph_duration) / maxf(0.05, crawl_duration), 0.0, 1.0)
		var ease_out: float = 1.0 - pow(1.0 - crawl_t, 2.2)
		if target_enemy != null and is_instance_valid(target_enemy):
			var wiggle: float = sin(crawl_t * PI * 3.0) * (1.0 - crawl_t) * 2.4
			target_enemy.global_position = _orig_pos + Vector2(wiggle, lerpf(11.0, 0.0, ease_out))
			target_enemy.scale = Vector2(_orig_scale.x * lerpf(0.76, 1.0, ease_out), _orig_scale.y * lerpf(0.22, 1.0, ease_out))
			target_enemy.modulate = Color(
				lerpf(0.45, _orig_mod.r, ease_out),
				lerpf(0.36, _orig_mod.g, ease_out),
				lerpf(0.30, _orig_mod.b, ease_out),
				_orig_mod.a
			)

	if not _released and _elapsed >= total_spawn:
		_released = true
		if target_enemy != null and is_instance_valid(target_enemy):
			target_enemy.global_position = _orig_pos
			target_enemy.scale = _orig_scale
			target_enemy.modulate = _orig_mod
			target_enemy.visible = true
			target_enemy.process_mode = Node.PROCESS_MODE_INHERIT
		CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(0.54, 0.38, 0.24, 0.92), 6, PI, 14.0, 36.0)

	if _elapsed >= total_spawn + fade_duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var total_spawn: float = telegraph_duration + crawl_duration
	var alpha_fade: float = 1.0
	if _elapsed > total_spawn:
		alpha_fade = clampf(1.0 - ((_elapsed - total_spawn) / maxf(0.05, fade_duration)), 0.0, 1.0)

	# 1) Shrinking telegraph circle around spawn point (contracts from 22px -> 6px during telegraph)
	if _elapsed < telegraph_duration:
		var t_tele: float = clampf(_elapsed / maxf(0.05, telegraph_duration), 0.0, 1.0)
		var ring_rx: float = lerpf(22.0, 6.0, t_tele)
		var ring_ry: float = ring_rx * 0.54
		var ring_col := Color(0.98, 0.30, 0.26, lerpf(0.55, 0.96, t_tele))
		var fill_col := Color(0.75, 0.14, 0.16, lerpf(0.10, 0.24, t_tele))
		PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 2.0), ring_rx, ring_ry, fill_col, 2.0, ring_col)

	# 2) Dark cracked earth burrow pit + upturned soil rim
	var pit_scale: float = clampf(_elapsed / maxf(0.05, telegraph_duration * 0.85), 0.25, 1.0)
	var pit_rx: float = 11.0 * pit_scale
	var pit_ry: float = 5.5 * pit_scale
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 2.0), pit_rx + 2.0, pit_ry + 1.5, Color(0.28, 0.19, 0.12, 0.86 * alpha_fade), 2.0)
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 2.0), pit_rx, pit_ry, Color(0.06, 0.04, 0.05, 0.94 * alpha_fade), 2.0)

	# 3) Small jumping soil clods during the crawl phase
	if _revealed and not _released:
		var crawl_t: float = clampf((_elapsed - telegraph_duration) / maxf(0.05, crawl_duration), 0.0, 1.0)
		for i in range(4):
			var ang: float = float(i) * 1.6 + 0.5
			var dist: float = 6.0 + crawl_t * 9.0
			var cx: float = floorf(cos(ang) * dist)
			var cy: float = floorf(sin(ang) * dist * 0.5 - sin(crawl_t * PI) * 6.0)
			draw_rect(Rect2(cx, cy, 2.0, 2.0), Color(0.38, 0.26, 0.16, (1.0 - crawl_t) * 0.95))
