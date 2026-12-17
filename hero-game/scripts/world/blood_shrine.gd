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
	var pulse: float = 0.72 + 0.28 * sin(_anim_t * 2.2)
	var ink := Color(0.05, 0.03, 0.06, 1.0)
	var stone_dk := Color(0.14, 0.12, 0.17, 1.0)
	var stone := Color(0.22, 0.20, 0.27, 1.0)
	var stone_hi := Color(0.35, 0.32, 0.42, 1.0)
	var stone_rim := Color(0.46, 0.42, 0.52, 1.0)
	var moss_col := Color(0.22, 0.34, 0.18, 0.92)
	var brass_col := Color(0.54, 0.40, 0.22, 1.0)
	var rune_col := Color(0.96, 0.20, 0.30, 0.95 * pulse)
	var rune_core := Color(1.0, 0.66, 0.68, 0.95 * pulse)
	if is_completed:
		rune_col = Color(0.96, 0.80, 0.30, 0.94)
		rune_core = Color(1.0, 0.96, 0.72, 0.96)
	elif is_activated:
		rune_col = Color(1.0, 0.34, 0.18, 1.0)
		rune_core = Color(1.0, 0.82, 0.46, 1.0)

	# 1) Ground Ritual Sigil (dark blood stain + crisp runic circle + cardinal glyphs)
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 4.0), 23.0, 12.0, Color(0.16, 0.03, 0.06, 0.42), 2.0)
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 4.0), 20.0, 10.5, Color(rune_col.r, rune_col.g, rune_col.b, 0.14 * pulse), 2.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.62 * pulse))
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 4.0), 14.0, 7.0, Color(0.0, 0.0, 0.0, 0.0), 2.0, Color(rune_col.r, rune_col.g, rune_col.b, 0.44 * pulse))
	for r_off in [Vector2(-19.0, 4.0), Vector2(19.0, 4.0), Vector2(0.0, -7.0), Vector2(0.0, 15.0)]:
		draw_rect(Rect2(r_off - Vector2(2.0, 1.0), Vector2(4.0, 2.0)), Color(rune_col.r, rune_col.g, rune_col.b, 0.55 * pulse))
		draw_rect(Rect2(r_off - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), rune_core)

	# 2) Two-Tier Stepped Mossy Basalt Plinth
	draw_rect(Rect2(Vector2(-15.0, -1.0), Vector2(30.0, 8.0)), ink)
	draw_rect(Rect2(Vector2(-14.0, 0.0), Vector2(28.0, 6.0)), stone_dk)
	draw_rect(Rect2(Vector2(-14.0, 0.0), Vector2(28.0, 2.0)), stone)
	draw_rect(Rect2(Vector2(-13.0, 0.0), Vector2(14.0, 1.0)), stone_hi)
	# Upper plinth step
	draw_rect(Rect2(Vector2(-11.0, -5.0), Vector2(22.0, 6.0)), ink)
	draw_rect(Rect2(Vector2(-10.0, -4.0), Vector2(20.0, 4.0)), stone)
	draw_rect(Rect2(Vector2(-10.0, -4.0), Vector2(12.0, 1.0)), stone_rim)
	draw_rect(Rect2(Vector2(2.0, -4.0), Vector2(8.0, 4.0)), stone_dk)
	# Moss tufts clinging to plinth corners
	draw_rect(Rect2(Vector2(-13.0, 3.0), Vector2(3.0, 2.0)), moss_col)
	draw_rect(Rect2(Vector2(9.0, 4.0), Vector2(3.0, 2.0)), moss_col)
	draw_rect(Rect2(Vector2(-9.0, -3.0), Vector2(2.0, 2.0)), moss_col)

	# 3) Tapered Faceted Obsidian Monolith + Pointed Pyramidal Apex
	var body_outer := PackedVector2Array([
		Vector2(-8.0, -5.0),
		Vector2(-6.0, -29.0),
		Vector2(0.0, -36.0),
		Vector2(6.0, -29.0),
		Vector2(8.0, -5.0),
	])
	draw_colored_polygon(body_outer, ink)
	var body_mid := PackedVector2Array([
		Vector2(-7.0, -6.0),
		Vector2(-5.0, -28.0),
		Vector2(0.0, -34.0),
		Vector2(5.0, -28.0),
		Vector2(7.0, -6.0),
	])
	draw_colored_polygon(body_mid, stone)
	# Lit left bevel facet
	var left_facet := PackedVector2Array([
		Vector2(-7.0, -6.0),
		Vector2(-5.0, -28.0),
		Vector2(0.0, -34.0),
		Vector2(-1.0, -27.0),
		Vector2(-3.0, -6.0),
	])
	draw_colored_polygon(left_facet, stone_hi)
	# Deep shadow right bevel facet
	var right_facet := PackedVector2Array([
		Vector2(3.0, -6.0),
		Vector2(2.0, -27.0),
		Vector2(0.0, -34.0),
		Vector2(5.0, -28.0),
		Vector2(7.0, -6.0),
	])
	draw_colored_polygon(right_facet, stone_dk)
	# Crisp specular ridge highlight on upper-left apex
	draw_line(Vector2(-5.0, -28.0), Vector2(0.0, -34.0), stone_rim, 1.0, false)
	# Weathered brass collar band at monolith base
	draw_rect(Rect2(Vector2(-7.0, -8.0), Vector2(14.0, 2.0)), brass_col)
	draw_rect(Rect2(Vector2(-6.0, -8.0), Vector2(6.0, 1.0)), Color(0.76, 0.60, 0.34, 1.0))

	# 4) Carved Glowing Blood-Rune Inscription (diamond eye + vertical spine + chevron wards)
	# Recessed dark carving channel
	draw_rect(Rect2(Vector2(-2.0, -27.0), Vector2(4.0, 16.0)), Color(0.08, 0.04, 0.08, 0.85))
	# Crown diamond eye
	PixelDraw.draw_pixel_diamond(self, Vector2(0.0, -26.0), 3.0, rune_col, 1.0)
	draw_rect(Rect2(Vector2(-1.0, -27.0), Vector2(2.0, 2.0)), rune_core)
	# Central carved spine + chevron barbs
	draw_rect(Rect2(Vector2(-1.0, -22.0), Vector2(2.0, 11.0)), rune_col)
	draw_rect(Rect2(Vector2(0.0, -21.0), Vector2(1.0, 9.0)), rune_core)
	draw_rect(Rect2(Vector2(-3.0, -19.0), Vector2(2.0, 1.0)), rune_col)
	draw_rect(Rect2(Vector2(1.0, -19.0), Vector2(2.0, 1.0)), rune_col)
	draw_rect(Rect2(Vector2(-4.0, -15.0), Vector2(2.0, 1.0)), rune_col)
	draw_rect(Rect2(Vector2(2.0, -15.0), Vector2(2.0, 1.0)), rune_col)

	# 5) Rising Pixel Blood-Ember Motes
	for i in range(5):
		var phase: float = fposmod(_anim_t * 0.42 + float(i) * 0.21, 1.0)
		var ex: float = sin(_anim_t * 0.9 + float(i) * 1.9) * (7.0 + float(i % 3) * 3.0)
		var ey: float = -4.0 - phase * 32.0
		var ea: float = sin(phase * PI) * 0.90
		draw_rect(Rect2(floorf(ex), floorf(ey), 1.5, 1.5), Color(rune_core.r, rune_core.g, rune_core.b, ea))

	if _player_near and not is_activated:
		var bob: float = sin(_anim_t * 2.0) * 1.4
		var box := Rect2(Vector2(-38.0, -52.0 + bob), Vector2(76.0, 13.0))
		draw_rect(box.grow(1.0), Color(0.06, 0.04, 0.08, 0.96))
		draw_rect(box, Color(0.18, 0.08, 0.11, 0.95))
		draw_rect(box, Color(0.98, 0.36, 0.42, 0.96), false, 1.0)
		var fnt: Font = UiTheme.get_pixel_font()
		draw_string(fnt, Vector2(-36.0, -43.0 + bob), "[E] BLOOD TRIAL", HORIZONTAL_ALIGNMENT_CENTER, 72, 5, Color(1.0, 0.82, 0.82, 1.0))
