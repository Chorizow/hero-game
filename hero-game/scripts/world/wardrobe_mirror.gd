extends Node2D

const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")

var interact_radius: float = 36.0
var _prompt: Control = null
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	WorldShadow.attach(self, 7.0, 2.8, 6.0)

	UiTheme.create_world_tag(self, "WARDROBE", -27.0, Color(0.84, 0.94, 1.0, 1.0), false, 45)

	var prompt_tag: Dictionary = UiTheme.create_world_tag(self, "[E] CUSTOMIZE", -40.0, Color(1.0, 0.92, 0.45, 1.0), true, 48)
	_prompt = prompt_tag["root"] as Control
	_prompt.visible = false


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
