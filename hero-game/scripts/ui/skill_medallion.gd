extends Control

# Circular Ornate Brass Skill Medallion (explicitly circular for Skills,
# with crisp pixel-font keybind & cooldown overlays — zero Arial).

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var key_text: String = "1"
var accent_color: Color = Color(0.86, 0.70, 0.36, 1.0)
var icon_texture: Texture2D = null
var cooldown_ratio: float = 0.0 # 0.0 = ready, 1.0 = full cooldown
var cooldown_text: String = ""
var count_text: String = ""
var is_affordable: bool = true
var is_flask: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(22.0, 22.0)
	size = Vector2(22.0, 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_state(tex: Texture2D, cd_ratio: float, cd_txt: String, affordable: bool, cnt_txt: String = "") -> void:
	icon_texture = tex
	cooldown_ratio = clampf(cd_ratio, 0.0, 1.0)
	cooldown_text = cd_txt
	is_affordable = affordable
	count_text = cnt_txt
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 1.0
	var ink := Color(0.06, 0.05, 0.07, 1.0)
	var rim_col: Color = accent_color if (cooldown_ratio <= 0.01 and is_affordable) else Color(0.46, 0.42, 0.44, 0.92)
	var fill_col := Color(0.11, 0.10, 0.14, 0.96)

	# Outer dark ink ring + hammered brass circular bezel + inner iron socket
	draw_circle(c, r + 1.0, ink)
	draw_circle(c, r, rim_col)
	draw_circle(c, r - 1.6, Color(0.24, 0.19, 0.14, 1.0))
	draw_circle(c, r - 2.2, fill_col)

	# Cardinal brass studs on the circular bezel
	var stud_col := Color(1.0, 0.92, 0.62, 0.95)
	draw_rect(Rect2(c + Vector2(-0.5, -r), Vector2(1.5, 1.5)), stud_col)
	draw_rect(Rect2(c + Vector2(-0.5, r - 1.0), Vector2(1.5, 1.5)), stud_col)
	draw_rect(Rect2(c + Vector2(-r, -0.5), Vector2(1.5, 1.5)), stud_col)
	draw_rect(Rect2(c + Vector2(r - 1.0, -0.5), Vector2(1.5, 1.5)), stud_col)

	# Centered pixel-art skill icon
	if icon_texture != null:
		var icon_sz := Vector2(12.0, 12.0)
		var mod := Color.WHITE
		if cooldown_ratio > 0.01:
			mod = Color(0.45, 0.45, 0.52, 0.92)
		elif not is_affordable:
			mod = Color(0.58, 0.34, 0.34, 0.92)
		draw_texture_rect(icon_texture, Rect2(c - icon_sz * 0.5, icon_sz), false, mod)

	# Circular radial cooldown wedge overlay
	if cooldown_ratio > 0.01:
		draw_circle(c, r - 2.2, Color(0.03, 0.03, 0.06, 0.58))
		var arc_end: float = -PI * 0.5 + TAU * cooldown_ratio
		draw_arc(c, r - 1.0, -PI * 0.5, arc_end, 20, Color(0.95, 0.78, 0.32, 0.92), 1.6, true)

	var font := UiTheme.get_pixel_font()

	# Cooldown timer centered in pixel font
	if cooldown_text != "":
		var tw: float = font.get_string_size(cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		var tpos := Vector2(c.x - tw * 0.5, c.y + 2.5)
		draw_string(font, tpos + Vector2(1, 1), cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, ink)
		draw_string(font, tpos, cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.96, 0.76, 1.0))

	# Top-left small pixel keybind badge
	var k_col := Color(0.50, 1.0, 0.68, 1.0) if is_flask else Color(1.0, 0.90, 0.52, 1.0)
	draw_string(font, Vector2(2.0, 6.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
	draw_string(font, Vector2(1.0, 5.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, k_col)

	# Bottom-right flask count badge
	if count_text != "":
		var c_col := Color(0.96, 0.42, 0.40, 1.0) if count_text == "0" else Color(1.0, 1.0, 1.0, 1.0)
		draw_string(font, Vector2(size.x - 6.0, size.y - 1.0), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
		draw_string(font, Vector2(size.x - 7.0, size.y - 2.0), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, c_col)
