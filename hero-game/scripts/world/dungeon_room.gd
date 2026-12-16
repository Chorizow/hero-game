extends Node2D

# Elevated 3/4 Diorama Roguelite Room (16-bit pixel-art architecture, tall walls,
# cast shadows, interior cover pillars, and glowing pixel rune exit doors).
# Always renders at z_index = -10 (non-relative) so Hero, Companions, and Enemies
# at z_index = 0 are 100% visible and Y-sorted cleanly above the floor.

signal door_entered(next_room_index: int)

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

const ROOM_SIZES: Dictionary = {
	"small": Vector2(560.0, 360.0),
	"medium": Vector2(720.0, 460.0),
	"large": Vector2(880.0, 520.0),
}

const PREVIEW_COLORS: Dictionary = {
	"combat": Color(0.95, 0.36, 0.28, 1.0),
	"treasure": Color(0.98, 0.82, 0.28, 1.0),
	"npc": Color(0.42, 0.84, 0.98, 1.0),
	"hybrid": Color(0.82, 0.56, 0.96, 1.0),
	"respite": Color(0.38, 0.92, 0.62, 1.0),
	"miniboss": Color(0.98, 0.52, 0.20, 1.0),
	"boss": Color(0.92, 0.22, 0.44, 1.0),
	"haven": Color(0.46, 0.94, 0.82, 1.0),
}

const PREVIEW_LABELS: Dictionary = {
	"combat": "BATTLE",
	"treasure": "TREASURE",
	"npc": "TRAVELER",
	"hybrid": "TRIAL+NPC",
	"respite": "WAYSTONE",
	"miniboss": "CHAMPION",
	"boss": "BRAM BOSS",
	"haven": "HAVEN",
}

var room_size: Vector2 = Vector2(720.0, 460.0)
var room_theme: String = "verdant" # verdant, ruin, sanctum
var doors_locked: bool = false
var _pillars: Array[Rect2] = []
var _doors: Array[Dictionary] = [] # {side, next_idx, preview_kind, pos, area, label}
var _anim_t: float = 0.0
var _entry_cooldown: float = 0.65
var _door_triggered: bool = false
var _floor_accents: Array[Dictionary] = []


func _ready() -> void:
	z_index = -10
	z_as_relative = false


func configure(size_key: String, theme_key: String, pillar_count: int, seed_val: int) -> void:
	z_index = -10
	z_as_relative = false
	room_size = ROOM_SIZES.get(size_key, Vector2(720.0, 460.0))
	room_theme = theme_key
	_entry_cooldown = 0.65
	_door_triggered = false
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	_pillars.clear()
	_floor_accents.clear()
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5

	# Symmetric 3/4 cover pillars away from center and doors
	if pillar_count >= 2:
		var px: float = floorf(hw * 0.46)
		var py: float = floorf(hh * 0.42)
		_pillars.append(Rect2(Vector2(-px - 18.0, -py - 18.0), Vector2(36.0, 36.0)))
		_pillars.append(Rect2(Vector2(px - 18.0, -py - 18.0), Vector2(36.0, 36.0)))
	if pillar_count >= 4:
		var px2: float = floorf(hw * 0.46)
		var py2: float = floorf(hh * 0.42)
		_pillars.append(Rect2(Vector2(-px2 - 18.0, py2 - 18.0), Vector2(36.0, 36.0)))
		_pillars.append(Rect2(Vector2(px2 - 18.0, py2 - 18.0), Vector2(36.0, 36.0)))

	for _i in range(34):
		var ax: float = floorf(rng.randf_range(-hw + 32.0, hw - 32.0) / 2.0) * 2.0
		var ay: float = floorf(rng.randf_range(-hh + 32.0, hh - 32.0) / 2.0) * 2.0
		_floor_accents.append({
			"pos": Vector2(ax, ay),
			"w": float(rng.randi_range(6, 18)) * 2.0,
			"h": float(rng.randi_range(4, 12)) * 2.0,
			"kind": rng.randi() % 3,
		})

	_build_collision_geometry()
	queue_redraw()


func _build_collision_geometry() -> void:
	var body := StaticBody2D.new()
	body.name = "RoomWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var thick: float = 42.0

	var wall_rects: Array[Rect2] = [
		Rect2(Vector2(-hw - thick, -hh - thick), Vector2(room_size.x + thick * 2.0, thick)),
		Rect2(Vector2(-hw - thick, hh), Vector2(room_size.x + thick * 2.0, thick)),
		Rect2(Vector2(-hw - thick, -hh), Vector2(thick, room_size.y)),
		Rect2(Vector2(hw, -hh), Vector2(thick, room_size.y)),
	]
	for wr in wall_rects:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = wr.size
		cs.shape = sh
		cs.position = wr.position + wr.size * 0.5
		body.add_child(cs)

	for pr in _pillars:
		var pcs := CollisionShape2D.new()
		var psh := RectangleShape2D.new()
		psh.size = pr.size
		pcs.shape = psh
		pcs.position = pr.position + pr.size * 0.5
		body.add_child(pcs)


func add_exit_door(side: String, next_room_index: int, preview_kind: String) -> void:
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var dpos := Vector2(0.0, -hh + 14.0)
	if side == "E":
		dpos = Vector2(hw - 16.0, 0.0)
	elif side == "W":
		dpos = Vector2(-hw + 16.0, 0.0)
	elif side == "S":
		dpos = Vector2(0.0, hh - 16.0)

	var area := Area2D.new()
	area.position = dpos
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(54.0, 32.0) if (side == "N" or side == "S") else Vector2(32.0, 54.0)
	cs.shape = sh
	area.add_child(cs)
	add_child(area)

	var lbl := Label.new()
	lbl.text = String(PREVIEW_LABELS.get(preview_kind, preview_kind.to_upper()))
	lbl.position = dpos + Vector2(-38.0, -28.0)
	lbl.size = Vector2(76.0, 12.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", PREVIEW_COLORS.get(preview_kind, Color.WHITE))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.98))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 25
	lbl.z_as_relative = false
	add_child(lbl)

	var target_idx: int = next_room_index
	area.body_entered.connect(func(body: Node) -> void:
		if doors_locked or _door_triggered or _entry_cooldown > 0.0:
			return
		if body != null and body.is_in_group("player"):
			_door_triggered = true
			door_entered.emit(target_idx)
	)

	_doors.append({
		"side": side,
		"next_idx": next_room_index,
		"preview_kind": preview_kind,
		"pos": dpos,
		"area": area,
		"label": lbl,
	})
	queue_redraw()


func set_doors_locked(locked: bool) -> void:
	if doors_locked == locked:
		return
	doors_locked = locked
	if not locked:
		SfxPlayer.play(self, "chest", 0.02)
		for d in _doors:
			var p: Vector2 = d["pos"]
			var col: Color = PREVIEW_COLORS.get(String(d["preview_kind"]), Color.WHITE)
			CombatVfx.spawn_ring(self, p, col, 10.0, 44.0, 0.34)
	queue_redraw()


func get_spawn_position() -> Vector2:
	return global_position + Vector2(0.0, room_size.y * 0.5 - 56.0)


func get_random_combat_point(rng: RandomNumberGenerator) -> Vector2:
	var hw: float = room_size.x * 0.5 - 64.0
	var hh: float = room_size.y * 0.5 - 64.0
	for _attempt in range(14):
		var pt := Vector2(rng.randf_range(-hw, hw), rng.randf_range(-hh, hh * 0.45))
		var blocked := false
		for pr in _pillars:
			if pr.grow(22.0).has_point(pt):
				blocked = true
				break
		if not blocked:
			return global_position + pt
	return global_position + Vector2(0.0, -32.0)


func _process(delta: float) -> void:
	_anim_t += delta * 3.5
	if _entry_cooldown > 0.0:
		_entry_cooldown = maxf(0.0, _entry_cooldown - delta)

	# Reliable proximity backup so walking into any unlocked door ALWAYS transitions
	if not doors_locked and not _door_triggered and _entry_cooldown <= 0.0:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null and is_instance_valid(player):
			for d in _doors:
				var d_world: Vector2 = global_position + (d["pos"] as Vector2)
				if player.global_position.distance_to(d_world) <= 30.0:
					_door_triggered = true
					door_entered.emit(int(d["next_idx"]))
					break

	queue_redraw()


func _draw() -> void:
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var wall_h: float = 38.0
	var ink := Color(0.07, 0.06, 0.08, 1.0)

	# 1) Deep dark void backdrop outside the elevated room
	draw_rect(Rect2(Vector2(-hw - 260.0, -hh - 260.0), Vector2(room_size.x + 520.0, room_size.y + 520.0)), Color(0.05, 0.04, 0.06, 1.0))

	# 2) Darker, richer 16-bit palette designed to pop under Hero's flickering torchlight
	var floor_col := Color(0.15, 0.22, 0.15, 1.0)
	var tile_alt := Color(0.12, 0.19, 0.13, 1.0)
	var stone_col := Color(0.23, 0.25, 0.21, 1.0)
	var moss_col := Color(0.18, 0.32, 0.16, 0.78)
	var wall_face_col := Color(0.18, 0.18, 0.22, 1.0)
	var wall_brick_col := Color(0.24, 0.23, 0.28, 1.0)
	var wall_top_col := Color(0.30, 0.30, 0.34, 1.0)
	if room_theme == "ruin":
		floor_col = Color(0.16, 0.15, 0.20, 1.0)
		tile_alt = Color(0.13, 0.12, 0.17, 1.0)
		stone_col = Color(0.25, 0.22, 0.28, 1.0)
		moss_col = Color(0.20, 0.25, 0.19, 0.64)
		wall_face_col = Color(0.15, 0.14, 0.21, 1.0)
		wall_brick_col = Color(0.22, 0.20, 0.29, 1.0)
		wall_top_col = Color(0.28, 0.26, 0.36, 1.0)
	elif room_theme == "sanctum":
		floor_col = Color(0.12, 0.19, 0.16, 1.0)
		tile_alt = Color(0.10, 0.16, 0.14, 1.0)
		stone_col = Color(0.19, 0.29, 0.24, 1.0)
		moss_col = Color(0.18, 0.38, 0.24, 0.78)
		wall_face_col = Color(0.14, 0.21, 0.19, 1.0)
		wall_brick_col = Color(0.20, 0.28, 0.24, 1.0)
		wall_top_col = Color(0.26, 0.36, 0.30, 1.0)

	# Base floor
	draw_rect(Rect2(Vector2(-hw, -hh), room_size), floor_col)

	# 16-bit checkerboard flagstone pattern with crisp pixel mortar
	var step: float = 32.0
	var gx: float = -hw
	var col_i: int = 0
	while gx < hw:
		var gy: float = -hh
		var row_i: int = 0
		while gy < hh:
			var tw: float = minf(step, hw - gx)
			var th: float = minf(step, hh - gy)
			if (col_i + row_i) % 2 == 0:
				draw_rect(Rect2(Vector2(gx, gy), Vector2(tw, th)), tile_alt)
			# Crisp 1px top highlight and dark mortar bottom/right
			draw_rect(Rect2(Vector2(gx, gy), Vector2(tw, 1.0)), Color(1.0, 1.0, 1.0, 0.05))
			draw_rect(Rect2(Vector2(gx, gy + th - 1.0), Vector2(tw, 1.0)), Color(0.06, 0.07, 0.08, 0.35))
			draw_rect(Rect2(Vector2(gx + tw - 1.0, gy), Vector2(1.0, th)), Color(0.06, 0.07, 0.08, 0.30))
			gy += step
			row_i += 1
		gx += step
		col_i += 1

	# Pixel-stepped mossy flagstone patches (ZERO circles)
	for acc in _floor_accents:
		var ap: Vector2 = acc["pos"]
		var aw: float = float(acc["w"])
		var ah: float = float(acc["h"])
		var ak: int = int(acc["kind"])
		var ac: Color = stone_col if ak == 0 else (moss_col if ak == 1 else Color(0.11, 0.12, 0.14, 0.40))
		draw_rect(Rect2(ap - Vector2(aw * 0.5, ah * 0.5), Vector2(aw, ah)), ac)
		draw_rect(Rect2(ap - Vector2(aw * 0.5 - 2.0, ah * 0.5 + 2.0), Vector2(maxf(2.0, aw - 4.0), 2.0)), ac)
		draw_rect(Rect2(ap - Vector2(aw * 0.5 - 2.0, -ah * 0.5), Vector2(maxf(2.0, aw - 4.0), 2.0)), ac)
		# Crisp stepped stone crack & chipped highlight pixel detail
		draw_rect(Rect2(ap + Vector2(-4.0, 0.0), Vector2(4.0, 1.0)), ink)
		draw_rect(Rect2(ap + Vector2(0.0, 1.0), Vector2(3.0, 1.0)), ink)
		draw_rect(Rect2(ap + Vector2(3.0, 2.0), Vector2(3.0, 1.0)), ink)
		draw_rect(Rect2(ap + Vector2(-3.0, -2.0), Vector2(3.0, 1.0)), Color(1.0, 1.0, 1.0, 0.08))

	# 3) Elevated 3/4 Top Wall (staggered fantasy stone bricks + dark 1px outline)
	var top_cap := Rect2(Vector2(-hw - 16.0, -hh - wall_h - 14.0), Vector2(room_size.x + 32.0, 14.0))
	var top_face := Rect2(Vector2(-hw - 16.0, -hh - wall_h), Vector2(room_size.x + 32.0, wall_h))
	draw_rect(top_cap, wall_top_col)
	draw_rect(top_face, wall_face_col)
	# Staggered pixel stone bricks on north wall
	var by: float = -hh - wall_h + 2.0
	var brow: int = 0
	while by < -hh - 2.0:
		var bx: float = -hw - 14.0 + (14.0 if (brow % 2 == 1) else 0.0)
		while bx < hw + 10.0:
			var bw: float = minf(26.0, hw + 14.0 - bx)
			draw_rect(Rect2(Vector2(bx, by), Vector2(bw, 9.0)), wall_brick_col)
			draw_rect(Rect2(Vector2(bx, by), Vector2(bw, 1.0)), Color(1.0, 1.0, 1.0, 0.10))
			draw_rect(Rect2(Vector2(bx, by + 9.0), Vector2(bw, 2.0)), ink)
			bx += 28.0
		by += 12.0
		brow += 1
	PixelDraw.draw_pixel_box_outline(self, top_cap, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, top_face, ink, 2.0)
	# Cast shadow onto floor
	draw_rect(Rect2(Vector2(-hw, -hh), Vector2(room_size.x, 14.0)), Color(0.03, 0.03, 0.05, 0.45))

	# 4) Left, Right & Bottom Beveled Stone Walls with 1px dark outlines
	var left_w := Rect2(Vector2(-hw - 16.0, -hh), Vector2(16.0, room_size.y + 18.0))
	var right_w := Rect2(Vector2(hw, -hh), Vector2(16.0, room_size.y + 18.0))
	var bot_w := Rect2(Vector2(-hw - 16.0, hh), Vector2(room_size.x + 32.0, 18.0))
	draw_rect(left_w, wall_top_col)
	draw_rect(right_w, wall_top_col)
	draw_rect(bot_w, wall_face_col)
	PixelDraw.draw_pixel_box_outline(self, left_w, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, right_w, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, bot_w, ink, 2.0)
	draw_rect(Rect2(Vector2(-hw, -hh), Vector2(8.0, room_size.y)), Color(0.03, 0.03, 0.05, 0.28))

	# 5) 3/4 Interior Cover Pillars (chunky stone blocks with dark outlines)
	for pr in _pillars:
		draw_rect(Rect2(pr.position + Vector2(6.0, 6.0), pr.size), Color(0.03, 0.03, 0.05, 0.44))
		var p_face := Rect2(pr.position + Vector2(0.0, -14.0), Vector2(pr.size.x, pr.size.y + 14.0))
		var p_cap := Rect2(pr.position + Vector2(0.0, -24.0), Vector2(pr.size.x, 14.0))
		draw_rect(p_face, wall_face_col)
		draw_rect(Rect2(p_face.position + Vector2(4.0, 6.0), Vector2(p_face.size.x - 8.0, 10.0)), wall_brick_col)
		draw_rect(p_cap, wall_top_col)
		draw_rect(Rect2(p_cap.position + Vector2(3.0, 3.0), Vector2(p_cap.size.x - 6.0, 8.0)), stone_col)
		PixelDraw.draw_pixel_box_outline(self, p_face, ink, 2.0)
		PixelDraw.draw_pixel_box_outline(self, p_cap, ink, 2.0)

	# 6) Glowing Pixel Rune Exit Doors + Pulsing Pixel Chevron Arrows
	var pulse: float = 0.78 + 0.22 * sin(_anim_t * 2.2)
	var bob: float = floorf(sin(_anim_t * 3.0) * 3.0)
	for d in _doors:
		var side: String = String(d["side"])
		var p: Vector2 = d["pos"]
		var col: Color = PREVIEW_COLORS.get(String(d["preview_kind"]), Color.WHITE)
		var door_rect := Rect2(p - Vector2(26.0, 14.0), Vector2(52.0, 26.0))
		if side == "E" or side == "W":
			door_rect = Rect2(p - Vector2(12.0, 26.0), Vector2(24.0, 52.0))

		# Stone doorframe surround
		draw_rect(door_rect.grow(3.0), Color(0.16, 0.14, 0.18, 1.0))
		PixelDraw.draw_pixel_box_outline(self, door_rect.grow(3.0), ink, 2.0)

		if doors_locked:
			draw_rect(door_rect, Color(0.24, 0.08, 0.10, 0.96))
			PixelDraw.draw_pixel_box_outline(self, door_rect, Color(0.95, 0.24, 0.26, 0.92), 2.0)
			# Chunky iron portcullis bars (pixel-aligned, zero diagonal anti-alias)
			var bar_x: float = door_rect.position.x + 8.0
			while bar_x < door_rect.end.x - 4.0:
				draw_rect(Rect2(Vector2(bar_x, door_rect.position.y + 2.0), Vector2(3.0, door_rect.size.y - 4.0)), Color(0.65, 0.20, 0.24, 0.95))
				bar_x += 10.0
		else:
			draw_rect(door_rect, Color(col.r * 0.26, col.g * 0.26, col.b * 0.26, 0.95))
			draw_rect(door_rect.grow(-4.0), Color(col.r, col.g, col.b, 0.36 * pulse))
			PixelDraw.draw_pixel_box_outline(self, door_rect, Color(col.r, col.g, col.b, 1.0), 2.0)
			# Pixel diamond rune core (ZERO circles)
			PixelDraw.draw_pixel_diamond(self, p, 8.0 * pulse, Color(col.r, col.g, col.b, 0.90), 2.0)
			PixelDraw.draw_pixel_diamond(self, p, 4.0, Color(1.0, 0.98, 0.92, 0.96), 2.0)
			# Pulsing pixel chevron pointing into the open exit
			var arrow_c: Vector2 = p + (Vector2(0.0, 22.0 + bob) if side == "N" else (Vector2(-24.0 - bob, 0.0) if side == "E" else Vector2(24.0 + bob, 0.0)))
			_draw_pixel_chevron(arrow_c, side, col)


func _draw_pixel_chevron(center: Vector2, side: String, col: Color) -> void:
	var c := Vector2(floorf(center.x), floorf(center.y))
	var outline := Color(0.06, 0.04, 0.03, 0.95)
	if side == "N":
		draw_rect(Rect2(c + Vector2(-6.0, 2.0), Vector2(12.0, 3.0)), outline)
		draw_rect(Rect2(c + Vector2(-4.0, -1.0), Vector2(8.0, 3.0)), outline)
		draw_rect(Rect2(c + Vector2(-2.0, -4.0), Vector2(4.0, 3.0)), outline)
		draw_rect(Rect2(c + Vector2(-5.0, 2.0), Vector2(10.0, 2.0)), col)
		draw_rect(Rect2(c + Vector2(-3.0, 0.0), Vector2(6.0, 2.0)), col)
		draw_rect(Rect2(c + Vector2(-1.0, -2.0), Vector2(2.0, 2.0)), Color.WHITE)
	elif side == "E":
		draw_rect(Rect2(c + Vector2(-4.0, -6.0), Vector2(3.0, 12.0)), outline)
		draw_rect(Rect2(c + Vector2(-1.0, -4.0), Vector2(3.0, 8.0)), outline)
		draw_rect(Rect2(c + Vector2(2.0, -2.0), Vector2(3.0, 4.0)), outline)
		draw_rect(Rect2(c + Vector2(-3.0, -5.0), Vector2(2.0, 10.0)), col)
		draw_rect(Rect2(c + Vector2(-1.0, -3.0), Vector2(2.0, 6.0)), col)
		draw_rect(Rect2(c + Vector2(1.0, -1.0), Vector2(2.0, 2.0)), Color.WHITE)
	else:
		draw_rect(Rect2(c + Vector2(1.0, -6.0), Vector2(3.0, 12.0)), outline)
		draw_rect(Rect2(c + Vector2(-2.0, -4.0), Vector2(3.0, 8.0)), outline)
		draw_rect(Rect2(c + Vector2(-5.0, -2.0), Vector2(3.0, 4.0)), outline)
		draw_rect(Rect2(c + Vector2(1.0, -5.0), Vector2(2.0, 10.0)), col)
		draw_rect(Rect2(c + Vector2(-1.0, -3.0), Vector2(2.0, 6.0)), col)
		draw_rect(Rect2(c + Vector2(-3.0, -1.0), Vector2(2.0, 2.0)), Color.WHITE)
