extends Node2D

# Elevated 3/4 Diorama Roguelite Room (Hades-style tall architectural walls, cast shadows,
# interior cover pillars, and glowing exit doors with next-room preview icons).

signal door_entered(next_room_index: int)

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

const ROOM_SIZES: Dictionary = {
	"small": Vector2(580.0, 380.0),
	"medium": Vector2(760.0, 480.0),
	"large": Vector2(960.0, 560.0),
}

const PREVIEW_COLORS: Dictionary = {
	"combat": Color(1.0, 0.42, 0.34, 1.0),
	"treasure": Color(1.0, 0.86, 0.32, 1.0),
	"npc": Color(0.45, 0.88, 1.0, 1.0),
	"hybrid": Color(0.86, 0.62, 1.0, 1.0),
	"respite": Color(0.42, 1.0, 0.68, 1.0),
	"miniboss": Color(1.0, 0.56, 0.22, 1.0),
	"boss": Color(0.95, 0.24, 0.48, 1.0),
	"haven": Color(0.48, 0.96, 0.86, 1.0),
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

var room_size: Vector2 = Vector2(760.0, 480.0)
var room_theme: String = "verdant" # verdant, ruin, sanctum
var doors_locked: bool = false
var _pillars: Array[Rect2] = []
var _doors: Array[Dictionary] = [] # {side, next_idx, preview_kind, pos, area, label}
var _anim_t: float = 0.0
var _floor_accents: Array[Dictionary] = []


func configure(size_key: String, theme_key: String, pillar_count: int, seed_val: int) -> void:
	room_size = ROOM_SIZES.get(size_key, Vector2(760.0, 480.0))
	room_theme = theme_key
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	_pillars.clear()
	_floor_accents.clear()
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5

	# Generate symmetric or organic 3/4 cover pillars away from center and doors
	if pillar_count >= 2:
		var px: float = hw * 0.46
		var py: float = hh * 0.42
		_pillars.append(Rect2(Vector2(-px - 18.0, -py - 18.0), Vector2(36.0, 36.0)))
		_pillars.append(Rect2(Vector2(px - 18.0, -py - 18.0), Vector2(36.0, 36.0)))
	if pillar_count >= 4:
		var px2: float = hw * 0.46
		var py2: float = hh * 0.42
		_pillars.append(Rect2(Vector2(-px2 - 18.0, py2 - 18.0), Vector2(36.0, 36.0)))
		_pillars.append(Rect2(Vector2(px2 - 18.0, py2 - 18.0), Vector2(36.0, 36.0)))

	for _i in range(28):
		_floor_accents.append({
			"pos": Vector2(rng.randf_range(-hw + 36.0, hw - 36.0), rng.randf_range(-hh + 36.0, hh - 36.0)),
			"r": rng.randf_range(6.0, 16.0),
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
		Rect2(Vector2(-hw - thick, -hh - thick), Vector2(room_size.x + thick * 2.0, thick)), # Top
		Rect2(Vector2(-hw - thick, hh), Vector2(room_size.x + thick * 2.0, thick)), # Bottom
		Rect2(Vector2(-hw - thick, -hh), Vector2(thick, room_size.y)), # Left
		Rect2(Vector2(hw, -hh), Vector2(thick, room_size.y)), # Right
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
	sh.size = Vector2(46.0, 28.0) if (side == "N" or side == "S") else Vector2(28.0, 46.0)
	cs.shape = sh
	area.add_child(cs)
	add_child(area)

	var lbl := Label.new()
	lbl.text = String(PREVIEW_LABELS.get(preview_kind, preview_kind.to_upper()))
	lbl.position = dpos + Vector2(-34.0, -24.0)
	lbl.size = Vector2(68.0, 12.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", UiTheme.get_pixel_font())
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", PREVIEW_COLORS.get(preview_kind, Color.WHITE))
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.95))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 20
	add_child(lbl)

	var target_idx: int = next_room_index
	area.body_entered.connect(func(body: Node) -> void:
		if doors_locked:
			return
		if body != null and body.is_in_group("player"):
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
			CombatVfx.spawn_ring(self, p, col, 10.0, 46.0, 0.34)
	queue_redraw()


func get_spawn_position() -> Vector2:
	return global_position + Vector2(0.0, room_size.y * 0.5 - 52.0)


func get_random_combat_point(rng: RandomNumberGenerator) -> Vector2:
	var hw: float = room_size.x * 0.5 - 64.0
	var hh: float = room_size.y * 0.5 - 64.0
	for _attempt in range(12):
		var pt := Vector2(rng.randf_range(-hw, hw), rng.randf_range(-hh, hh * 0.55))
		var blocked := false
		for pr in _pillars:
			if pr.grow(20.0).has_point(pt):
				blocked = true
				break
		if not blocked:
			return global_position + pt
	return global_position + Vector2(0.0, -30.0)


func _process(delta: float) -> void:
	_anim_t += delta * 3.5
	queue_redraw()


func _draw() -> void:
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var wall_h: float = 38.0 # Elevated 3/4 wall height (Hades diorama look)

	# 1) Deep void backdrop outside the elevated room
	draw_rect(Rect2(Vector2(-hw - 220.0, -hh - 220.0), Vector2(room_size.x + 440.0, room_size.y + 440.0)), Color(0.04, 0.05, 0.07, 1.0))

	# 2) Floor base by biome theme
	var floor_col := Color(0.18, 0.24, 0.17, 1.0)
	var stone_col := Color(0.24, 0.27, 0.24, 1.0)
	var wall_face_col := Color(0.22, 0.24, 0.26, 1.0)
	var wall_top_col := Color(0.32, 0.35, 0.36, 1.0)
	if room_theme == "ruin":
		floor_col = Color(0.20, 0.21, 0.24, 1.0)
		stone_col = Color(0.28, 0.27, 0.30, 1.0)
		wall_face_col = Color(0.20, 0.20, 0.26, 1.0)
		wall_top_col = Color(0.30, 0.30, 0.38, 1.0)
	elif room_theme == "sanctum":
		floor_col = Color(0.15, 0.22, 0.18, 1.0)
		stone_col = Color(0.20, 0.30, 0.24, 1.0)
		wall_face_col = Color(0.18, 0.24, 0.22, 1.0)
		wall_top_col = Color(0.28, 0.38, 0.32, 1.0)

	draw_rect(Rect2(Vector2(-hw, -hh), room_size), floor_col)

	# Subtle stone flagstone grid
	var step: float = 40.0
	var x_pos: float = -hw
	while x_pos < hw:
		draw_line(Vector2(x_pos, -hh), Vector2(x_pos, hh), Color(0.08, 0.10, 0.09, 0.28), 1.0)
		x_pos += step
	var y_pos: float = -hh
	while y_pos < hh:
		draw_line(Vector2(-hw, y_pos), Vector2(hw, y_pos), Color(0.08, 0.10, 0.09, 0.28), 1.0)
		y_pos += step

	# Organic moss/stone accents
	for acc in _floor_accents:
		var ap: Vector2 = acc["pos"]
		var ar: float = float(acc["r"])
		var ak: int = int(acc["kind"])
		var ac := stone_col if ak == 0 else (Color(0.24, 0.36, 0.20, 0.45) if ak == 1 else Color(0.12, 0.14, 0.12, 0.32))
		draw_circle(ap, ar, ac)

	# 3) Elevated 3/4 Top Wall (tall architectural facade + parapet + cast shadow onto floor)
	draw_rect(Rect2(Vector2(-hw - 16.0, -hh - wall_h - 14.0), Vector2(room_size.x + 32.0, 14.0)), wall_top_col)
	draw_rect(Rect2(Vector2(-hw - 16.0, -hh - wall_h), Vector2(room_size.x + 32.0, wall_h)), wall_face_col)
	# Wall stone seam accents
	var sx: float = -hw
	while sx < hw:
		draw_line(Vector2(sx, -hh - wall_h), Vector2(sx, -hh), Color(0.10, 0.11, 0.13, 0.55), 1.0)
		sx += 48.0
	# Cast shadow from elevated north wall onto the arena floor
	draw_rect(Rect2(Vector2(-hw, -hh), Vector2(room_size.x, 18.0)), Color(0.03, 0.04, 0.05, 0.42))

	# 4) Left, Right & Bottom Beveled Stone Walls
	draw_rect(Rect2(Vector2(-hw - 16.0, -hh), Vector2(16.0, room_size.y + 16.0)), wall_top_col)
	draw_rect(Rect2(Vector2(hw, -hh), Vector2(16.0, room_size.y + 16.0)), wall_top_col)
	draw_rect(Rect2(Vector2(-hw - 16.0, hh), Vector2(room_size.x + 32.0, 18.0)), wall_face_col)
	draw_rect(Rect2(Vector2(-hw, -hh), Vector2(10.0, room_size.y)), Color(0.03, 0.04, 0.05, 0.26))

	# 5) 3/4 Interior Cover Pillars (cast shadow + tall facade + top cap)
	for pr in _pillars:
		# Cast shadow down-right
		draw_rect(Rect2(pr.position + Vector2(6.0, 8.0), pr.size), Color(0.03, 0.04, 0.05, 0.42))
		# Pillar vertical face
		draw_rect(Rect2(pr.position + Vector2(0.0, -14.0), Vector2(pr.size.x, pr.size.y + 14.0)), wall_face_col)
		# Pillar top cap
		draw_rect(Rect2(pr.position + Vector2(0.0, -24.0), Vector2(pr.size.x, 14.0)), wall_top_col)
		draw_rect(Rect2(pr.position + Vector2(2.0, -22.0), Vector2(pr.size.x - 4.0, 10.0)), stone_col)

	# 6) Glowing Hades-Style Exit Doors with Lock Barriers & Preview Runes
	var pulse: float = 0.78 + 0.22 * sin(_anim_t * 2.0)
	for d in _doors:
		var side: String = String(d["side"])
		var p: Vector2 = d["pos"]
		var col: Color = PREVIEW_COLORS.get(String(d["preview_kind"]), Color.WHITE)
		var door_rect := Rect2(p - Vector2(24.0, 16.0), Vector2(48.0, 26.0))
		if side == "E" or side == "W":
			door_rect = Rect2(p - Vector2(12.0, 24.0), Vector2(24.0, 48.0))
		if doors_locked:
			draw_rect(door_rect, Color(0.24, 0.08, 0.12, 0.92))
			draw_rect(door_rect, Color(0.95, 0.22, 0.26, 0.85 * pulse), false, 2.0)
			# Crimson lock bars
			draw_line(door_rect.position, door_rect.end, Color(0.95, 0.22, 0.28, 0.8), 2.0)
			draw_line(Vector2(door_rect.end.x, door_rect.position.y), Vector2(door_rect.position.x, door_rect.end.y), Color(0.95, 0.22, 0.28, 0.8), 2.0)
		else:
			draw_rect(door_rect, Color(col.r, col.g, col.b, 0.28 * pulse))
			draw_rect(door_rect, Color(col.r, col.g, col.b, 0.95), false, 2.0)
			draw_circle(p, 7.0 * pulse, Color(col.r, col.g, col.b, 0.85))
			draw_circle(p, 3.2, Color(1.0, 1.0, 1.0, 0.95))
