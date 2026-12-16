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
	custom_minimum_size = Vector2(22.0, 22.0)
	size = Vector2(22.0, 22.0)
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
	var ink := Color(0.06, 0.05, 0.07, 1.0)
	var ready_now: bool = cooldown_ratio <= 0.01 and is_affordable
	var rim_col: Color = accent_color if ready_now else Color(0.42, 0.39, 0.44, 0.94)
	var rim_hi: Color = rim_col.lightened(0.28)
	var rim_lo: Color = rim_col.darkened(0.36)
	var inner_frame := Color(0.20, 0.16, 0.13, 1.0)
	var fill_col := Color(0.10, 0.09, 0.13, 0.97)

	# 1. Outer 1px dark ink chamfered octagon
	_draw_chamfered_rect(Rect2(0.0, 0.0, w, h), 3, ink)

	# 2. Hammered brass/accent beveled rim (2px thick, stepped octagon)
	_draw_chamfered_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), 3, rim_col)
	# Top & left metallic highlight bevel
	draw_rect(Rect2(4.0, 1.0, w - 8.0, 1.0), rim_hi)
	draw_rect(Rect2(1.0, 4.0, 1.0, h - 8.0), rim_hi)
	# Bottom & right metallic shadow bevel
	draw_rect(Rect2(4.0, h - 2.0, w - 8.0, 1.0), rim_lo)
	draw_rect(Rect2(w - 2.0, 4.0, 1.0, h - 8.0), rim_lo)

	# 3. Inner dark bronze lip + recessed dark iron socket
	_draw_chamfered_rect(Rect2(3.0, 3.0, w - 6.0, h - 6.0), 2, inner_frame)
	_draw_chamfered_rect(Rect2(4.0, 4.0, w - 8.0, h - 8.0), 1, fill_col)
	# Subtle 1px inner top shadow for depth
	draw_rect(Rect2(5.0, 4.0, w - 10.0, 1.0), Color(0.04, 0.04, 0.06, 0.85))

	# 4. Crisp 1px brass studs at the 4 chamfered corners
	var stud_col := Color(1.0, 0.94, 0.66, 0.96) if ready_now else Color(0.58, 0.54, 0.56, 0.9)
	draw_rect(Rect2(2.0, 2.0, 1.0, 1.0), stud_col)
	draw_rect(Rect2(w - 3.0, 2.0, 1.0, 1.0), stud_col)
	draw_rect(Rect2(2.0, h - 3.0, 1.0, 1.0), stud_col)
	draw_rect(Rect2(w - 3.0, h - 3.0, 1.0, 1.0), stud_col)

	# 5. Centered 12x12 pixel-art skill icon (integer-snapped)
	if icon_texture != null:
		var ix: float = floorf((w - 12.0) * 0.5)
		var iy: float = floorf((h - 12.0) * 0.5)
		var mod := Color.WHITE
		if cooldown_ratio > 0.01:
			mod = Color(0.45, 0.45, 0.52, 0.92)
		elif not is_affordable:
			mod = Color(0.58, 0.34, 0.34, 0.92)
		draw_texture_rect(icon_texture, Rect2(ix, iy, 12.0, 12.0), false, mod)

	# 6. Stepped pixel vertical cooldown curtain + bright gold waterline
	if cooldown_ratio > 0.01:
		var inner_h: float = h - 8.0
		var cover_h: float = maxf(1.0, roundf(inner_h * cooldown_ratio))
		var cover_y: float = 4.0 + (inner_h - cover_h)
		draw_rect(Rect2(4.0, cover_y, w - 8.0, cover_h), Color(0.03, 0.03, 0.06, 0.64))
		draw_rect(Rect2(4.0, cover_y, w - 8.0, 1.0), Color(0.98, 0.82, 0.34, 0.95))

	var font := UiTheme.get_pixel_font()

	# Cooldown seconds centered in pixel font
	if cooldown_text != "":
		var tw: float = font.get_string_size(cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		var tpos := Vector2(floorf((w - tw) * 0.5), floorf(h * 0.5 + 3.0))
		draw_string(font, tpos + Vector2(1.0, 1.0), cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, ink)
		draw_string(font, tpos, cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.96, 0.76, 1.0))

	# Top-left small pixel keybind badge
	var k_col := Color(0.50, 1.0, 0.68, 1.0) if is_flask else Color(1.0, 0.90, 0.52, 1.0)
	draw_string(font, Vector2(2.0, 6.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
	draw_string(font, Vector2(1.0, 5.0), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, k_col)

	# Bottom-right flask count badge
	if count_text != "":
		var c_col := Color(0.96, 0.42, 0.40, 1.0) if count_text == "0" else Color(1.0, 1.0, 1.0, 1.0)
		draw_string(font, Vector2(w - 6.0, h - 1.0), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, ink)
		draw_string(font, Vector2(w - 7.0, h - 2.0), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, c_col)
