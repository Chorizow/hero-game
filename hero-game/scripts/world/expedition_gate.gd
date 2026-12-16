extends Node2D

# Haven North Expedition Gate — rough weathered ancient stonework archway
# launching Act 1 Roguelite Expeditions into the corrupted Verdant Wilds.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

var interact_radius: float = 58.0
var _prompt: Control = null
var _hero: Node2D = null
var _portal_light: PointLight2D = null
var _anim_t: float = 0.0
var _walk_cooldown: float = 0.8


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0

	# Solid stone threshold collider so the player stands cleanly in front of the archway without clipping into it
	var body := StaticBody2D.new()
	body.name = "PortalCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(54.0, 14.0)
	cs.shape = sh
	cs.position = Vector2(0.0, -6.0)
	body.add_child(cs)
	add_child(body)

	_portal_light = PointLight2D.new()
	_portal_light.texture = CombatVfx.get_smooth_light_texture()
	_portal_light.color = Color(0.32, 0.96, 0.72, 1.0)
	_portal_light.energy = 1.25
	_portal_light.texture_scale = 1.35
	_portal_light.position = Vector2(0.0, -14.0)
	add_child(_portal_light)

	var prompt_tag: Dictionary = UiTheme.create_world_tag(self, "[E] ENTER VERDANT WILDS", -56.0, Color(0.62, 1.0, 0.78, 1.0), true, 48)
	_prompt = prompt_tag["root"] as Control
	_prompt.visible = false


func can_interact() -> bool:
	var world := get_parent()
	var run_mgr: Node = world.get_node_or_null("DungeonRunManager") if world != null else null
	if run_mgr != null and "is_in_run" in run_mgr and bool(run_mgr.is_in_run):
		return false
	return true


func get_interact_radius() -> float:
	return interact_radius


func _process(delta: float) -> void:
	_anim_t += delta * 2.8
	if _walk_cooldown > 0.0:
		_walk_cooldown = maxf(0.0, _walk_cooldown - delta)
	if _portal_light != null:
		_portal_light.energy = 1.12 + 0.22 * sin(_anim_t * 2.2)
	queue_redraw()

	if _hero == null or not is_instance_valid(_hero):
		var ps := get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			_hero = ps[0] as Node2D
	if _hero == null or not is_instance_valid(_hero):
		return

	if not can_interact():
		_prompt.visible = false
		_walk_cooldown = 1.1
		return

	var d_vec: Vector2 = _hero.global_position - global_position
	var best: Node = InteractFocus.get_best_interactable(get_tree(), _hero)
	_prompt.visible = (best == self or d_vec.length() <= interact_radius)

	# Portal entry is strictly triggered via [E] (interact) — no accidental walk-in.


func interact() -> void:
	if can_interact():
		_enter_portal()


func _enter_portal() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var world := get_parent()
	if world == null:
		return
	var run_mgr := world.get_node_or_null("DungeonRunManager")
	if run_mgr != null and run_mgr.has_method("start_expedition"):
		_walk_cooldown = 1.5
		SfxPlayer.play(self, "skill", 0.02)
		run_mgr.start_expedition(_hero)


func _draw_rough_pillar(rect: Rect2, seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var ink := Color(0.07, 0.06, 0.08, 1.0)
	draw_rect(rect, Color(0.14, 0.14, 0.16, 1.0))
	var y: float = rect.position.y + 1.0
	while y < rect.end.y - 1.0:
		var bh: float = minf(rect.end.y - 1.0 - y, float(rng.randi_range(5, 8)))
		var j: float = rng.randf_range(-0.05, 0.05)
		var col := Color(0.28 + j, 0.30 + j, 0.32 + j, 1.0)
		var x_off: float = float(rng.randi_range(0, 1))
		var br := Rect2(Vector2(rect.position.x + 1.0 + x_off, y), Vector2(rect.size.x - 2.0 - x_off, bh))
		draw_rect(br, col)
		draw_rect(Rect2(br.position, Vector2(br.size.x, 1.0)), col.lightened(0.18))
		draw_rect(Rect2(Vector2(br.position.x, br.end.y - 1.0), Vector2(br.size.x, 1.0)), col.darkened(0.24))
		# Carved rune / moss detail
		if rng.randf() < 0.35:
			draw_rect(Rect2(br.position + Vector2(3.0, 2.0), Vector2(2.0, 2.0)), Color(0.22, 0.56, 0.42, 0.72))
		y += bh + 1.0
	PixelDraw.draw_pixel_box_outline(self, rect, ink, 2.0)


func _draw() -> void:
	var ink := Color(0.07, 0.06, 0.08, 1.0)
	var pulse: float = 0.80 + 0.20 * sin(_anim_t * 2.2)

	# Stepped pixel contact shadow
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 6.0), 28.0, 8.0, Color(0.04, 0.04, 0.06, 0.48), 2.0)

	# Rough-hewn ancient stone pillars & cracked lintel
	var lp := Rect2(Vector2(-25.0, -34.0), Vector2(11.0, 38.0))
	var rp := Rect2(Vector2(14.0, -34.0), Vector2(11.0, 38.0))
	var top_b := Rect2(Vector2(-29.0, -43.0), Vector2(58.0, 11.0))
	_draw_rough_pillar(lp, 9101)
	_draw_rough_pillar(rp, 9102)

	# Cracked segmented stone lintel
	draw_rect(top_b, Color(0.15, 0.15, 0.17, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9103
	var lx: float = top_b.position.x + 1.0
	while lx < top_b.end.x - 2.0:
		var bw: float = minf(top_b.end.x - 1.0 - lx, float(rng.randi_range(9, 15)))
		var j: float = rng.randf_range(-0.05, 0.05)
		var lc := Color(0.35 + j, 0.37 + j, 0.39 + j, 1.0)
		draw_rect(Rect2(Vector2(lx, top_b.position.y + 1.0), Vector2(bw, top_b.size.y - 2.0)), lc)
		draw_rect(Rect2(Vector2(lx, top_b.position.y + 1.0), Vector2(bw, 2.0)), lc.lightened(0.16))
		lx += bw + 1.0
	# Moss & glowing keystone sigil on lintel
	draw_rect(Rect2(Vector2(-18.0, -42.0), Vector2(6.0, 3.0)), Color(0.22, 0.40, 0.22, 0.85))
	draw_rect(Rect2(Vector2(12.0, -41.0), Vector2(5.0, 2.0)), Color(0.20, 0.36, 0.20, 0.85))
	draw_rect(Rect2(Vector2(-3.0, -40.0), Vector2(6.0, 5.0)), Color(0.28, 0.88, 0.66, 0.85 * pulse))
	PixelDraw.draw_pixel_box_outline(self, top_b, ink, 2.0)

	# Pixel rune vortex inside archway (stepped diamonds + animated shimmer bars)
	var portal_r := Rect2(Vector2(-14.0, -32.0), Vector2(28.0, 34.0))
	draw_rect(portal_r, Color(0.08, 0.38, 0.30, 0.78 * pulse))
	# Dithered energy edges
	for sy in range(-30, 0, 4):
		draw_rect(Rect2(Vector2(-13.0, float(sy)), Vector2(2.0, 2.0)), Color(0.24, 0.74, 0.56, 0.6))
		draw_rect(Rect2(Vector2(11.0, float(sy) + 2.0), Vector2(2.0, 2.0)), Color(0.24, 0.74, 0.56, 0.6))
	PixelDraw.draw_pixel_diamond(self, Vector2(0.0, -15.0), 11.0 * pulse, Color(0.32, 0.92, 0.68, 0.78), 2.0)
	PixelDraw.draw_pixel_diamond(self, Vector2(0.0, -15.0), 5.0 * pulse, Color(0.98, 0.96, 0.76, 0.95), 2.0)
	var my: float = floorf(sin(_anim_t * 2.5) * 4.0)
	draw_rect(Rect2(Vector2(-8.0, -22.0 + my), Vector2(2.0, 2.0)), Color(0.75, 1.0, 0.86, 0.9))
	draw_rect(Rect2(Vector2(6.0, -10.0 - my), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.9))
