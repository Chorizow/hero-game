extends Node2D

# Optional Risk-Reward Blood Shrine for Dungeon Shrine rooms.
# Press [E] to trigger an Elite Ambush Trial for a guaranteed high-tier weapon chest + full heal.

signal trial_activated()

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

var is_activated: bool = false
var is_completed: bool = false
var _anim_t: float = 0.0
var _player_near: bool = false


func _ready() -> void:
	z_index = 0
	add_to_group("interactable")


func _process(delta: float) -> void:
	_anim_t += delta * 3.0
	_player_near = false
	if not is_activated:
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node2D and is_instance_valid(players[0]):
			var hero := players[0] as Node2D
			_player_near = global_position.distance_to(hero.global_position) <= 36.0
	queue_redraw()


func interact() -> void:
	if is_activated:
		return
	is_activated = true
	if is_in_group("interactable"):
		remove_from_group("interactable")
	SfxPlayer.play(self, "boss_slam", 0.05)
	CombatVfx.spawn_ring(get_parent(), global_position, Color(0.96, 0.22, 0.32, 0.96), 8.0, 56.0, 0.36)
	CombatVfx.spawn_sparks(get_parent(), global_position, Vector2.UP, Color(1.0, 0.32, 0.38, 1.0), 16, PI, 26.0, 68.0)
	CombatVfx.spawn_popup(get_parent(), global_position + Vector2(0.0, -22.0), "BLOOD TRIAL BEGINS!", Color(1.0, 0.38, 0.42, 1.0))
	trial_activated.emit()


func mark_completed() -> void:
	is_completed = true
	CombatVfx.spawn_ring(get_parent(), global_position, Color(1.0, 0.86, 0.34, 0.96), 8.0, 52.0, 0.38)
	queue_redraw()


func get_interact_prompt() -> String:
	return "[E] BLOOD TRIAL" if not is_activated else ""


func _draw() -> void:
	var pulse: float = 0.70 + 0.30 * sin(_anim_t * 2.2)
	var ink := Color(0.06, 0.04, 0.07, 1.0)
	var stone := Color(0.24, 0.22, 0.28, 1.0)
	var stone_hi := Color(0.34, 0.31, 0.39, 1.0)
	var rune_col := Color(0.96, 0.24, 0.34, 0.95 * pulse)
	if is_completed:
		rune_col = Color(0.98, 0.84, 0.36, 0.92)
	elif is_activated:
		rune_col = Color(1.0, 0.38, 0.22, 1.0)

	# Pixelized ritual blood sigil on the floor
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 3.0), 21.0, 12.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.14 * pulse), 2.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.68 * pulse))
	PixelDraw.draw_pixel_diamond(self, Vector2(0.0, 3.0), 15.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.08 * pulse), 2.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.50 * pulse))
	for r_off in [Vector2(-18.0, 3.0), Vector2(18.0, 3.0), Vector2(0.0, -9.0), Vector2(0.0, 15.0)]:
		draw_rect(Rect2(r_off - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), rune_col)
	# Pedestal base
	draw_rect(Rect2(Vector2(-12.0, -4.0), Vector2(24.0, 8.0)), ink)
	draw_rect(Rect2(Vector2(-11.0, -3.0), Vector2(22.0, 6.0)), stone)
	# Obelisk shaft
	draw_rect(Rect2(Vector2(-7.0, -26.0), Vector2(14.0, 23.0)), ink)
	draw_rect(Rect2(Vector2(-6.0, -25.0), Vector2(12.0, 21.0)), stone)
	draw_rect(Rect2(Vector2(-5.0, -24.0), Vector2(4.0, 19.0)), stone_hi)
	# Glowing crimson/gold runes
	draw_rect(Rect2(Vector2(-2.0, -21.0), Vector2(4.0, 3.0)), rune_col)
	draw_rect(Rect2(Vector2(-1.0, -16.0), Vector2(2.0, 7.0)), rune_col)
	draw_rect(Rect2(Vector2(-3.0, -14.0), Vector2(6.0, 2.0)), rune_col)

	if _player_near and not is_activated:
		var bob: float = sin(_anim_t * 2.0) * 1.4
		var box := Rect2(Vector2(-36.0, -44.0 + bob), Vector2(72.0, 13.0))
		draw_rect(box.grow(1.0), Color(0.06, 0.04, 0.08, 0.96))
		draw_rect(box, Color(0.18, 0.08, 0.11, 0.95))
		draw_rect(box, Color(0.98, 0.36, 0.42, 0.96), false, 1.0)
		var fnt: Font = UiTheme.get_pixel_font()
		draw_string(fnt, Vector2(-34.0, -35.0 + bob), "[E] BLOOD TRIAL", HORIZONTAL_ALIGNMENT_CENTER, 68, 5, Color(1.0, 0.82, 0.82, 1.0))
