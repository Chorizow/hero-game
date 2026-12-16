extends Node2D

# Haven North Expedition Gate — launches an Act 1 Roguelite Expedition into The Verdant Wilds!

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var interact_radius: float = 46.0
var _prompt: Label = null
var _hero: Node2D = null
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	z_index = 2

	_prompt = Label.new()
	_prompt.text = "[E] ENTER VERDANT WILDS (EXPEDITION)"
	_prompt.position = Vector2(-78.0, -48.0)
	_prompt.size = Vector2(156.0, 12.0)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_override("font", UiTheme.get_pixel_font())
	_prompt.add_theme_font_size_override("font_size", 5)
	_prompt.add_theme_color_override("font_color", Color(0.55, 1.0, 0.78, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.95))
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
	var pulse: float = 0.80 + 0.20 * sin(_anim_t * 2.0)
	# Shadow base
	draw_circle(Vector2(0.0, 6.0), 22.0, Color(0.04, 0.05, 0.06, 0.42))
	# Left & right ancient stone pillars
	draw_rect(Rect2(Vector2(-24.0, -34.0), Vector2(10.0, 38.0)), Color(0.28, 0.30, 0.32, 1.0))
	draw_rect(Rect2(Vector2(14.0, -34.0), Vector2(10.0, 38.0)), Color(0.28, 0.30, 0.32, 1.0))
	# Arch lintel
	draw_rect(Rect2(Vector2(-28.0, -40.0), Vector2(56.0, 9.0)), Color(0.36, 0.38, 0.40, 1.0))
	# Swirling emerald-gold expedition portal inside archway
	draw_rect(Rect2(Vector2(-14.0, -31.0), Vector2(28.0, 33.0)), Color(0.16, 0.62, 0.46, 0.55 * pulse))
	draw_arc(Vector2(0.0, -14.0), 10.0 * pulse, _anim_t, _anim_t + PI * 1.4, 16, Color(0.62, 1.0, 0.78, 0.92), 1.8, true)
	draw_circle(Vector2(0.0, -14.0), 4.0 * pulse, Color(1.0, 0.96, 0.72, 0.92))
