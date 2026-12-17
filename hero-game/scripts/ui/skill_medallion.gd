extends Control

# 16-Bit Chamfered-Octagon Brass & Iron Skill Socket (ZERO smooth circles or arcs).
# Drawn strictly with integer-snapped pixel scanlines, beveled metallic rim,
# corner rivets, and a stepped pixel cooldown curtain.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

signal hovered(medallion)
signal unhovered(medallion)

var key_text: String = "1"
var skill_id: String = ""
var accent_color: Color = Color(0.86, 0.70, 0.36, 1.0)
var icon_texture: Texture2D = null
var cooldown_ratio: float = 0.0 # 0.0 = ready, 1.0 = full cooldown
var cooldown_text: String = ""
var count_text: String = ""
var is_affordable: bool = true
var is_flask: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(17.0, 17.0)
	size = Vector2(17.0, 17.0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(func() -> void: hovered.emit(self))
	mouse_exited.connect(func() -> void: unhovered.emit(self))


func set_state(tex: Texture2D, cd_ratio: float, cd_txt: String, affordable: bool, cnt_txt: String = "") -> void:
	icon_texture = tex
	cooldown_ratio = clampf(cd_ratio, 0.0, 1.0)
	cooldown_text = cd_txt
	is_affordable = affordable
	count_text = cnt_txt
	queue_redraw()


func _draw_chamfered_rect(rect: Rect2, cut: int, col: Color) -> void:
	var x0: float = floorf(rect.position.x)
	var y0: float = floorf(rect.position.y)
	var w: float = floorf(rect.size.x)
	var h: float = floorf(rect.size.y)
	if w <= 0.0 or h <= 0.0:
		return
	var c: int = maxi(0, mini(cut, int(minf(w, h) * 0.5) - 1))
	for row in range(int(h)):
		var inset: int = 0
		if row < c:
			inset = c - row
		elif row >= int(h) - c:
			inset = c - (int(h) - 1 - row)
		var rw: float = w - float(inset * 2)
		if rw > 0.0:
			draw_rect(Rect2(x0 + float(inset), y0 + float(row), rw, 1.0), col)


func _draw() -> void:
	var w: float = floorf(size.x)
	var h: float = floorf(size.y)
	var ink := Color(0.05, 0.04, 0.06, 0.92)
	var ready_now: bool = cooldown_ratio <= 0.01 and is_affordable
	var rim_col: Color = accent_color if ready_now else Color(0.30, 0.28, 0.30, 0.85)
	var rim_hi: Color = rim_col.lightened(0.18)
	var rim_lo: Color = rim_col.darkened(0.38)
	var fill_col := Color(0.08, 0.07, 0.09, 0.88)

	# 1. Outer 1px dark iron chamfered frame
	_draw_chamfered_rect(Rect2(0.0, 0.0, w, h), 2, ink)

	# 2. Thin 1px weathered bronze/iron rim
	_draw_chamfered_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), 2, rim_col)
	draw_rect(Rect2(3.0, 1.0, w - 6.0, 1.0), rim_hi)
	draw_rect(Rect2(3.0, h - 2.0, w - 6.0, 1.0), rim_lo)

	# 3. Recessed dark stone socket
	_draw_chamfered_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), 1, fill_col)

	# 4. Centered 10x10 muted pixel-art skill icon
	if icon_texture != null:
		var ix: float = floorf((w - 10.0) * 0.5)
		var iy: float = floorf((h - 10.0) * 0.5)
		var mod := Color(0.84, 0.80, 0.74, 0.92)
		if cooldown_ratio > 0.01:
			mod = Color(0.38, 0.38, 0.42, 0.86)
		elif not is_affordable:
			mod = Color(0.48, 0.32, 0.32, 0.86)
		draw_texture_rect(icon_texture, Rect2(ix, iy, 10.0, 10.0), false, mod)

	# 5. Stepped pixel vertical cooldown curtain
	if cooldown_ratio > 0.01:
		var inner_h: float = h - 4.0
		var cover_h: float = maxf(1.0, roundf(inner_h * cooldown_ratio))
		var cover_y: float = 2.0 + (inner_h - cover_h)
		draw_rect(Rect2(2.0, cover_y, w - 4.0, cover_h), Color(0.03, 0.03, 0.05, 0.66))
		draw_rect(Rect2(2.0, cover_y, w - 4.0, 1.0), Color(0.76, 0.64, 0.36, 0.85))

	var font := UiTheme.get_pixel_font()

	if cooldown_text != "":
		var tw: float = font.get_string_size(cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5).x
		var tpos := Vector2(floorf((w - tw) * 0.5), floorf(h * 0.5 + 2.5))
		draw_string(font, tpos + Vector2(1.0, 1.0), cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
		draw_string(font, tpos, cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.92, 0.86, 0.70, 0.96))

	# Quiet top-left keybind numeral
	var k_col := Color(0.78, 0.72, 0.58, 0.84)
	draw_string(font, Vector2(2.0, 5.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 4, ink)
	draw_string(font, Vector2(1.0, 4.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 4, k_col)

	# Bottom-right flask count badge
	if count_text != "":
		var c_col := Color(0.84, 0.40, 0.38, 0.96) if count_text == "0" else Color(0.90, 0.86, 0.76, 0.94)
		draw_string(font, Vector2(w - 5.0, h - 1.0), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 4, ink)
		draw_string(font, Vector2(w - 6.0, h - 2.0), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 4, c_col)
