extends Node2D

const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")

var interact_radius: float = 36.0
var _prompt: Label = null
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	WorldShadow.attach(self, 7.0, 2.8, 6.0)

	var lbl := Label.new()
	lbl.text = "WARDROBE"
	lbl.position = Vector2(-36, -24)
	lbl.size = Vector2(72, 10)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0, 0.92))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(lbl)
	add_child(lbl)

	_prompt = Label.new()
	_prompt.text = "[E] CUSTOMIZE"
	_prompt.position = Vector2(-42, -35)
	_prompt.size = Vector2(84, 10)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	_prompt.add_theme_font_size_override("font_size", 5)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45, 1.0))
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_prompt)
	add_child(_prompt)


func _draw() -> void:
	# Ornate wooden standing mirror in Haven Hamlet
	draw_rect(Rect2(-7, -16, 14, 20), Color(0.36, 0.22, 0.12, 1.0))
	draw_rect(Rect2(-5, -14, 10, 15), Color(0.62, 0.84, 0.98, 0.92))
	var shimmer := 0.35 + 0.25 * sin(_anim_t * 3.0)
	draw_line(Vector2(-3, -12), Vector2(3, -3), Color(1.0, 1.0, 1.0, shimmer), 1.5)
	draw_rect(Rect2(-8, 3, 16, 3), Color(0.28, 0.16, 0.08, 1.0))


func _process(delta: float) -> void:
	_anim_t += delta
	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)
	queue_redraw()


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	var world := get_parent()
	if world != null and world.has_method("open_wardrobe_customizer"):
		SfxPlayer.play(self, "click", 0.03)
		world.open_wardrobe_customizer()
