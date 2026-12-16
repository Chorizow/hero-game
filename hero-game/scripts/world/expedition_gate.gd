extends Node2D

# Haven North Expedition Gate — 16-bit pixel stone archway launching Act 1 Roguelite Expeditions.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var interact_radius: float = 48.0
var _prompt: Label = null
var _hero: Node2D = null
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	z_index = 2

	_prompt = Label.new()
	_prompt.text = "[E] ENTER VERDANT WILDS (EXPEDITION)"
	_prompt.position = Vector2(-84.0, -52.0)
	_prompt.size = Vector2(168.0, 12.0)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_override("font", UiTheme.get_pixel_font())
	_prompt.add_theme_font_size_override("font_size", 5)
	_prompt.add_theme_color_override("font_color", Color(0.62, 1.0, 0.78, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.98))
	_prompt.add_theme_constant_override("outline_size", 2)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	_prompt.z_index = 30
	add_child(_prompt)


func _process(delta: float) -> void:
	_anim_t += delta * 2.8
	queue_redraw()
	if _hero == null or not is_instance_valid(_hero):
		var ps := get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			_hero = ps[0] as Node2D
	if _hero != null and is_instance_valid(_hero):
		var best: Node = InteractFocus.get_best_interactable(get_tree(), _hero)
		_prompt.visible = (best == self)


func interact() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var world := get_parent()
	if world == null:
		return
	var run_mgr := world.get_node_or_null("DungeonRunManager")
	if run_mgr != null and run_mgr.has_method("start_expedition"):
		SfxPlayer.play(self, "skill", 0.02)
		run_mgr.start_expedition(_hero)


func _draw() -> void:
	var ink := Color(0.07, 0.06, 0.08, 1.0)
	var pulse: float = 0.80 + 0.20 * sin(_anim_t * 2.2)

	# Stepped pixel contact shadow (ZERO circles)
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 6.0), 26.0, 8.0, Color(0.04, 0.04, 0.06, 0.45), 2.0)

	# Left & right ancient stone pillars with dark 1px outlines
	var lp := Rect2(Vector2(-24.0, -34.0), Vector2(10.0, 38.0))
	var rp := Rect2(Vector2(14.0, -34.0), Vector2(10.0, 38.0))
	var top_b := Rect2(Vector2(-28.0, -42.0), Vector2(56.0, 10.0))
	draw_rect(lp, Color(0.28, 0.30, 0.32, 1.0))
	draw_rect(rp, Color(0.28, 0.30, 0.32, 1.0))
	draw_rect(top_b, Color(0.36, 0.38, 0.40, 1.0))
	PixelDraw.draw_pixel_box_outline(self, lp, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, rp, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, top_b, ink, 2.0)

	# Pixel rune vortex inside archway (stepped diamonds + animated shimmer bars)
	var portal_r := Rect2(Vector2(-14.0, -32.0), Vector2(28.0, 34.0))
	draw_rect(portal_r, Color(0.10, 0.46, 0.36, 0.72 * pulse))
	PixelDraw.draw_pixel_diamond(self, Vector2(0.0, -15.0), 11.0 * pulse, Color(0.32, 0.92, 0.68, 0.78), 2.0)
	PixelDraw.draw_pixel_diamond(self, Vector2(0.0, -15.0), 5.0 * pulse, Color(0.98, 0.96, 0.76, 0.95), 2.0)
	# Floating pixel rune motes
	var my: float = floorf(sin(_anim_t * 2.5) * 4.0)
	draw_rect(Rect2(Vector2(-8.0, -22.0 + my), Vector2(2.0, 2.0)), Color(0.75, 1.0, 0.86, 0.9))
	draw_rect(Rect2(Vector2(6.0, -10.0 - my), Vector2(2.0, 2.0)), Color(1.0, 0.94, 0.68, 0.9))
