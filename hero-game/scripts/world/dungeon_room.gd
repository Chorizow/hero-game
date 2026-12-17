extends Node2D

# Elevated 3/4 Roguelite Room with varied Act 1 geometries (rect, square, cavern,
# l_shape, u_shape, cross), organic cavernous natural floors (no tile grid!),
# wall-aligned carved archway doors with icon-only badges (zero text!), and
# pillar placement coordinates for real Y-sorted StaticBody2D pillars.

signal door_entered(next_room_index: int, door_side: String, chosen_kind: String)

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const RadialGlowScript = preload("res://scripts/vfx/radial_glow.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")

const ROOM_SIZES: Dictionary = {
	"small": Vector2(540.0, 360.0),
	"square": Vector2(480.0, 440.0),
	"medium": Vector2(680.0, 440.0),
	"large": Vector2(820.0, 490.0),
}

const PREVIEW_COLORS: Dictionary = {
	"combat": Color(0.95, 0.36, 0.28, 1.0),
	"defense": Color(0.32, 0.86, 1.0, 1.0),
	"ambush": Color(1.0, 0.48, 0.22, 1.0),
	"survival": Color(0.76, 0.42, 1.0, 1.0),
	"shrine": Color(0.96, 0.20, 0.36, 1.0),
	"treasure": Color(0.98, 0.82, 0.28, 1.0),
	"npc": Color(0.42, 0.84, 0.98, 1.0),
	"hybrid": Color(0.82, 0.56, 0.96, 1.0),
	"respite": Color(0.38, 0.92, 0.62, 1.0),
	"miniboss": Color(0.98, 0.52, 0.20, 1.0),
	"boss": Color(0.92, 0.22, 0.44, 1.0),
	"haven": Color(0.46, 0.94, 0.82, 1.0),
}

const DOOR_ICON_PATHS: Dictionary = {
	"combat": "res://assets/textures/icons/door_combat.png",
	"defense": "res://assets/textures/icons/door_npc.png",
	"ambush": "res://assets/textures/icons/door_miniboss.png",
	"survival": "res://assets/textures/icons/door_combat.png",
	"shrine": "res://assets/textures/icons/door_treasure.png",
	"treasure": "res://assets/textures/icons/door_treasure.png",
	"npc": "res://assets/textures/icons/door_npc.png",
	"hybrid": "res://assets/textures/icons/door_hybrid.png",
	"respite": "res://assets/textures/icons/door_respite.png",
	"miniboss": "res://assets/textures/icons/door_miniboss.png",
	"boss": "res://assets/textures/icons/door_boss.png",
	"haven": "res://assets/textures/icons/door_haven.png",
}

var room_size: Vector2 = Vector2(680.0, 440.0)
var room_theme: String = "verdant" # verdant, ruin, sanctum
var room_shape: String = "rect" # rect, square, cavern, l_shape, u_shape, cross
var doors_locked: bool = false

var _cutouts: Array[Rect2] = []
var _pillar_positions: Array[Vector2] = []
var _doors: Array[Dictionary] = [] # {side, next_idx, preview_kind, pos, area, icon_spr, light}
var _wall_torches: Array[Dictionary] = [] # {light, glow, phase}
var _anim_t: float = 0.0
var _entry_cooldown: float = 0.65
var _door_triggered: bool = false
var _nearby_door: Dictionary = {}
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

# 32-bit tiled floor & wall textures + organic weathering overlays
var _floor_tex: Texture2D = null
var _wall_tex: Texture2D = null
var _door_locked_tex: Texture2D = null
var _door_open_tex: Texture2D = null
var _earth_patches: Array[Dictionary] = []
var _flagstones: Array[Dictionary] = []
var _cracks: Array[Dictionary] = []
var _cavern_outcrops: Array[Rect2] = []


func _ready() -> void:
	z_index = -10
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_load_theme_textures()


func _load_theme_textures() -> void:
	var floor_path: String = "res://assets/textures/dungeon_floor_verdant.png"
	if room_theme == "ruin":
		floor_path = "res://assets/textures/dungeon_floor_ruin.png"
	elif room_theme == "sanctum":
		floor_path = "res://assets/textures/dungeon_floor_sanctum.png"
	_floor_tex = TextureLoader.load_tex(floor_path)
	_wall_tex = TextureLoader.load_tex("res://assets/textures/dungeon_wall_tile.png")
	_door_locked_tex = TextureLoader.load_tex("res://assets/textures/dungeon_door_locked.png")
	_door_open_tex = TextureLoader.load_tex("res://assets/textures/dungeon_door_open.png")


func configure(size_key: String, theme_key: String, pillar_count: int, seed_val: int, shape_key: String = "rect") -> void:
	z_index = -10
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	room_shape = shape_key
	if shape_key == "square":
		room_size = ROOM_SIZES["square"]
	else:
		room_size = ROOM_SIZES.get(size_key, Vector2(680.0, 440.0))
	room_theme = theme_key
	_load_theme_textures()
	_entry_cooldown = 0.65
	_door_triggered = false

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	_cutouts.clear()
	_pillar_positions.clear()
	_earth_patches.clear()
	_flagstones.clear()
	_cracks.clear()
	_cavern_outcrops.clear()

	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5

	# Curated, intentional architectural room templates (ALWAYS preserving N/S/E/W door corridors!)
	var door_safe_zones: Array[Rect2] = [
		Rect2(Vector2(-74.0, -hh - 10.0), Vector2(148.0, 96.0)),   # North door corridor
		Rect2(Vector2(-74.0, hh - 86.0), Vector2(148.0, 96.0)),    # South door corridor
		Rect2(Vector2(-hw - 10.0, -68.0), Vector2(104.0, 136.0)),  # West door corridor
		Rect2(Vector2(hw - 94.0, -68.0), Vector2(104.0, 136.0)),   # East door corridor
	]
	var raw_cutouts: Array[Rect2] = []
	var cw_c: float = floorf(minf(hw * 0.28, hw - 96.0))
	var ch_c: float = floorf(minf(hh * 0.28, hh - 84.0))
	if room_shape == "cross" or room_shape == "u_shape":
		# Sanctum Nave / Cruciform Bastion: symmetric recessed corner bastions framing all 4 doors
		if cw_c >= 40.0 and ch_c >= 36.0:
			raw_cutouts.append(Rect2(Vector2(-hw, -hh), Vector2(cw_c, ch_c)))
			raw_cutouts.append(Rect2(Vector2(hw - cw_c, -hh), Vector2(cw_c, ch_c)))
			raw_cutouts.append(Rect2(Vector2(-hw, hh - ch_c), Vector2(cw_c, ch_c)))
			raw_cutouts.append(Rect2(Vector2(hw - cw_c, hh - ch_c), Vector2(cw_c, ch_c)))
	elif room_shape == "l_shape":
		# Watchtower Corner Keep: one fortified bastion corner (NW or NE) keeping all cardinal doors wide open
		var bw: float = floorf(minf(hw * 0.34, hw - 96.0))
		var bh: float = floorf(minf(hh * 0.34, hh - 84.0))
		if bw >= 44.0 and bh >= 40.0:
			if (seed_val % 2) == 0:
				raw_cutouts.append(Rect2(Vector2(-hw, -hh), Vector2(bw, bh)))
			else:
				raw_cutouts.append(Rect2(Vector2(hw - bw, -hh), Vector2(bw, bh)))
	elif room_shape == "cavern":
		# Overgrown Hollow / Ruined Glade: gentle symmetrical corner ledges (never obstructing cardinal lanes)
		var bw2: float = floorf(minf(hw * 0.22, hw - 98.0))
		var bh2: float = floorf(minf(hh * 0.22, hh - 86.0))
		if bw2 >= 34.0 and bh2 >= 30.0:
			raw_cutouts.append(Rect2(Vector2(-hw, -hh), Vector2(bw2, bh2)))
			raw_cutouts.append(Rect2(Vector2(hw - bw2, -hh), Vector2(bw2, bh2)))
			raw_cutouts.append(Rect2(Vector2(-hw, hh - bh2), Vector2(bw2, bh2)))
			raw_cutouts.append(Rect2(Vector2(hw - bw2, hh - bh2), Vector2(bw2, bh2)))

	for rc in raw_cutouts:
		var safe := true
		for dz in door_safe_zones:
			if rc.intersects(dz):
				safe = false
				break
		if safe:
			_cutouts.append(rc)

	# Theme-matched intentional pillar architecture (Colonnade, Courtyard, or Sanctum Circle)
	var candidates: Array[Vector2] = []
	if room_theme == "sanctum":
		# Grand ceremonial aisle flanking the central nave
		var ax: float = floorf(hw * 0.34)
		var ay: float = floorf(hh * 0.36)
		candidates = [Vector2(-ax, -ay), Vector2(ax, -ay), Vector2(-ax, ay), Vector2(ax, ay)]
	elif room_theme == "ruin":
		# Twin inner courtyard columns framing a central combat square
		var rx_p: float = floorf(hw * 0.38)
		var ry_p: float = floorf(hh * 0.32)
		candidates = [Vector2(-rx_p, -ry_p), Vector2(rx_p, -ry_p), Vector2(-rx_p, ry_p), Vector2(rx_p, ry_p)]
	else:
		# Verdant clearing: offset standing stones around the glade perimeter
		var vx: float = floorf(hw * 0.44)
		var vy: float = floorf(hh * 0.38)
		candidates = [Vector2(-vx, -vy), Vector2(vx, -vy), Vector2(-vx, vy), Vector2(vx, vy)]
	for cand in candidates:
		if _pillar_positions.size() >= pillar_count:
			break
		var near_door := false
		for dz in door_safe_zones:
			if dz.grow(14.0).has_point(cand):
				near_door = true
				break
		if not near_door and not _is_point_blocked(cand, 36.0):
			_pillar_positions.append(cand)

	# Generate natural organic earth/moss veins (irregular stepped blobs)
	for _e in range(28):
		var ex: float = floorf(rng.randf_range(-hw + 20.0, hw - 20.0) / 2.0) * 2.0
		var ey: float = floorf(rng.randf_range(-hh + 20.0, hh - 20.0) / 2.0) * 2.0
		_earth_patches.append({
			"pos": Vector2(ex, ey),
			"w": float(rng.randi_range(24, 64)) * 2.0,
			"h": float(rng.randi_range(16, 40)) * 2.0,
			"tone": rng.randi() % 3,
		})

	# Generate varied irregular natural flagstones (NOT a grid)
	for _f in range(54):
		var fx: float = floorf(rng.randf_range(-hw + 18.0, hw - 18.0) / 2.0) * 2.0
		var fy: float = floorf(rng.randf_range(-hh + 18.0, hh - 18.0) / 2.0) * 2.0
		_flagstones.append({
			"pos": Vector2(fx, fy),
			"w": float(rng.randi_range(10, 26)) * 2.0,
			"h": float(rng.randi_range(8, 18)) * 2.0,
			"kind": rng.randi() % 4,
		})

	# Generate stepped crevices, pebbles & mossy cracks
	for _c in range(38):
		var cx: float = floorf(rng.randf_range(-hw + 22.0, hw - 22.0) / 2.0) * 2.0
		var cy: float = floorf(rng.randf_range(-hh + 22.0, hh - 22.0) / 2.0) * 2.0
		_cracks.append({
			"pos": Vector2(cx, cy),
			"len": rng.randi_range(3, 6),
			"dir": 1.0 if rng.randf() < 0.5 else -1.0,
		})

	_build_collision_geometry()
	_spawn_wall_torches()
	queue_redraw()


func _is_point_blocked(local_pt: Vector2, margin: float = 18.0) -> bool:
	for cr in _cutouts:
		if cr.grow(margin).has_point(local_pt):
			return true
	for out in _cavern_outcrops:
		if out.grow(margin).has_point(local_pt):
			return true
	return false


func get_pillar_positions() -> Array[Vector2]:
	var world_pts: Array[Vector2] = []
	for p in _pillar_positions:
		world_pts.append(global_position + p)
	return world_pts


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
	for cr in _cutouts:
		wall_rects.append(cr)
	for out in _cavern_outcrops:
		wall_rects.append(out)

	for wr in wall_rects:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = wr.size
		cs.shape = sh
		cs.position = wr.position + wr.size * 0.5
		body.add_child(cs)


func _spawn_wall_torches() -> void:
	for t in _wall_torches:
		var l: Node = t.get("light", null)
		if l != null and is_instance_valid(l):
			l.queue_free()
		var g: Node = t.get("glow", null)
		if g != null and is_instance_valid(g):
			g.queue_free()
	_wall_torches.clear()
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var torch_pts: Array[Vector2] = [
		Vector2(-hw * 0.52, -hh - 14.0),
		Vector2(hw * 0.52, -hh - 14.0),
		Vector2(-hw * 0.22, -hh - 14.0),
		Vector2(hw * 0.22, -hh - 14.0),
	]
	var torch_col := Color(1.0, 0.66, 0.28, 1.0)
	if room_theme == "sanctum":
		torch_col = Color(0.42, 0.96, 0.72, 1.0)
	elif room_theme == "ruin":
		torch_col = Color(0.98, 0.54, 0.30, 1.0)
	var idx: int = 0
	for tp in torch_pts:
		if _is_point_blocked(Vector2(tp.x, -hh + 12.0), 10.0):
			continue
		var glow := RadialGlowScript.new()
		glow.base_radius = 7.5
		glow.glow_color = Color(torch_col.r, torch_col.g, torch_col.b, 0.36)
		glow.position = tp
		glow.z_index = 2
		add_child(glow)
		var pt := PointLight2D.new()
		pt.texture = AmbientPropsScript.get_smooth_light_texture()
		pt.color = torch_col
		pt.energy = 0.95
		pt.texture_scale = 1.55
		pt.blend_mode = Light2D.BLEND_MODE_ADD
		pt.position = tp
		add_child(pt)
		_wall_torches.append({"light": pt, "glow": glow, "phase": float(idx) * 1.4})
		idx += 1


func add_exit_door(side: String, next_room_index: int, preview_kind: String, wall_offset_ratio: float = 0.0) -> void:
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var clamped_off: float = clampf(wall_offset_ratio, -0.46, 0.46)
	# Flush wall-aligned archway positions with cutout-safe varied wall offsets!
	var dpos := Vector2(floorf(clamped_off * (hw - 72.0)), -hh)
	var trigger_off := Vector2(0.0, 10.0)
	var icon_off := Vector2(0.0, -24.0)
	if side == "E":
		dpos = Vector2(hw, floorf(clamped_off * (hh - 68.0)))
		trigger_off = Vector2(-12.0, 0.0)
		icon_off = Vector2(8.0, -20.0)
	elif side == "W":
		dpos = Vector2(-hw, floorf(clamped_off * (hh - 68.0)))
		trigger_off = Vector2(12.0, 0.0)
		icon_off = Vector2(-8.0, -20.0)
	elif side == "S":
		dpos = Vector2(floorf(clamped_off * (hw - 72.0)), hh)
		trigger_off = Vector2(0.0, -12.0)
		icon_off = Vector2(0.0, 8.0)
	# Fall back to wall center if the randomized offset hits a shape cutout/outcrop
	if _is_point_blocked(dpos + trigger_off, 24.0):
		if side == "N":
			dpos = Vector2(0.0, -hh)
		elif side == "S":
			dpos = Vector2(0.0, hh)
		elif side == "E":
			dpos = Vector2(hw, 0.0)
		elif side == "W":
			dpos = Vector2(-hw, 0.0)

	var area := Area2D.new()
	area.position = dpos + trigger_off
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(54.0, 28.0) if (side == "N" or side == "S") else Vector2(28.0, 54.0)
	cs.shape = sh
	area.add_child(cs)
	add_child(area)

	# Icon-only visual badge mounted on the stone archway (ZERO text words!)
	var icon_spr := Sprite2D.new()
	icon_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ipath: String = String(DOOR_ICON_PATHS.get(preview_kind, "res://assets/textures/icons/door_combat.png"))
	TextureLoader.ensure_texture(icon_spr, ipath)
	icon_spr.position = dpos + icon_off
	icon_spr.z_index = 20
	icon_spr.z_as_relative = false
	add_child(icon_spr)

	# Soft smooth gradient door glow when unlocked
	var dlight := PointLight2D.new()
	dlight.texture = CombatVfx.get_smooth_light_texture()
	dlight.color = PREVIEW_COLORS.get(preview_kind, Color.WHITE)
	dlight.energy = 0.0 if doors_locked else 1.1
	dlight.texture_scale = 1.05
	dlight.position = dpos + trigger_off
	add_child(dlight)

	# Doors require pressing [E] near the archway (no accidental auto-entry)

	_doors.append({
		"side": side,
		"next_idx": next_room_index,
		"preview_kind": preview_kind,
		"pos": dpos,
		"trigger_pos": dpos + trigger_off,
		"area": area,
		"icon_spr": icon_spr,
		"light": dlight,
	})
	queue_redraw()


func get_unlocked_exit_doors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if doors_locked:
		return out
	for d in _doors:
		var kind: String = String(d.get("preview_kind", "combat"))
		out.append({
			"world_pos": global_position + (d["pos"] as Vector2),
			"side": String(d.get("side", "N")),
			"preview_kind": kind,
			"color": PREVIEW_COLORS.get(kind, Color(0.95, 0.85, 0.45, 1.0)),
		})
	return out


func set_doors_locked(locked: bool) -> void:
	if doors_locked == locked:
		return
	doors_locked = locked
	for d in _doors:
		var dl: PointLight2D = d.get("light", null) as PointLight2D
		if dl != null:
			dl.energy = 0.0 if locked else 1.15
	if not locked:
		SfxPlayer.play(self, "chest", 0.02)
		for d in _doors:
			var p: Vector2 = d["trigger_pos"]
			var col: Color = PREVIEW_COLORS.get(String(d["preview_kind"]), Color.WHITE)
			CombatVfx.spawn_ring(self, p, col, 10.0, 44.0, 0.34)
	queue_redraw()


func get_spawn_position(entry_side: String = "S") -> Vector2:
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var local_sp := Vector2(0.0, hh - 52.0)
	if entry_side == "N":
		local_sp = Vector2(0.0, -hh + 52.0)
	elif entry_side == "E":
		local_sp = Vector2(hw - 56.0, 0.0)
	elif entry_side == "W":
		local_sp = Vector2(-hw + 56.0, 0.0)
	if _is_point_blocked(local_sp, 22.0):
		local_sp = Vector2(0.0, 0.0)
	return global_position + local_sp


func get_random_combat_point(rng: RandomNumberGenerator) -> Vector2:
	var hw: float = room_size.x * 0.5 - 58.0
	var hh: float = room_size.y * 0.5 - 58.0
	for _attempt in range(22):
		var pt := Vector2(rng.randf_range(-hw, hw), rng.randf_range(-hh, hh * 0.48))
		if _is_point_blocked(pt, 26.0):
			continue
		var near_pillar := false
		for pp in _pillar_positions:
			if pt.distance_to(pp) < 34.0:
				near_pillar = true
				break
		if not near_pillar:
			return global_position + pt
	return global_position + Vector2(0.0, -24.0)


func get_random_prop_point(rng: RandomNumberGenerator, min_center_dist: float = 56.0) -> Vector2:
	var hw: float = room_size.x * 0.5 - 56.0
	var hh: float = room_size.y * 0.5 - 56.0
	for _attempt in range(22):
		var pt := Vector2(rng.randf_range(-hw, hw), rng.randf_range(-hh, hh - 38.0))
		if pt.length() < min_center_dist:
			continue
		if _is_point_blocked(pt, 34.0):
			continue
		if pt.distance_to(Vector2(0.0, room_size.y * 0.5 - 52.0)) < 58.0:
			continue
		var ok := true
		for pp in _pillar_positions:
			if pt.distance_to(pp) < 38.0:
				ok = false
				break
		for d in _doors:
			if pt.distance_to(d["trigger_pos"] as Vector2) < 58.0:
				ok = false
				break
		if ok:
			return global_position + pt
	return Vector2.INF


func _process(delta: float) -> void:
	_anim_t += delta * 3.5
	if _entry_cooldown > 0.0:
		_entry_cooldown = maxf(0.0, _entry_cooldown - delta)

	for d in _doors:
		var spr: Sprite2D = d.get("icon_spr", null) as Sprite2D
		if spr != null:
			spr.modulate = Color(0.55, 0.48, 0.52, 0.85) if doors_locked else Color(1.0 + 0.15 * sin(_anim_t * 2.4), 1.0 + 0.15 * sin(_anim_t * 2.4), 1.0 + 0.15 * sin(_anim_t * 2.4), 1.0)
	for t in _wall_torches:
		var p_val: float = 0.5 + 0.5 * sin(_anim_t * 2.4 + float(t["phase"]))
		var pt: PointLight2D = t.get("light", null) as PointLight2D
		if pt != null and is_instance_valid(pt):
			pt.energy = lerpf(0.84, 1.12, p_val)
		var gl: Node2D = t.get("glow", null) as Node2D
		if gl != null and is_instance_valid(gl) and gl.has_method("set_pulse"):
			gl.set_pulse(lerpf(0.22, 0.38, p_val))

	# Track nearby unlocked door and enter ONLY when player presses [E] (interact)
	_nearby_door = {}
	if not doors_locked and not _door_triggered and _entry_cooldown <= 0.0:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null and is_instance_valid(player):
			var best_dist: float = 36.0
			for d in _doors:
				var d_world: Vector2 = global_position + (d["trigger_pos"] as Vector2)
				var dist: float = player.global_position.distance_to(d_world)
				if dist <= best_dist:
					best_dist = dist
					_nearby_door = d
			if not _nearby_door.is_empty() and Input.is_action_just_pressed("interact"):
				_door_triggered = true
				SfxPlayer.play(self, "click", 0.04)
				door_entered.emit(int(_nearby_door["next_idx"]), String(_nearby_door["side"]), String(_nearby_door["preview_kind"]))

	queue_redraw()


func _draw() -> void:
	var hw: float = room_size.x * 0.5
	var hh: float = room_size.y * 0.5
	var wall_h: float = 40.0
	var ink := Color(0.06, 0.05, 0.07, 1.0)

	# 1) Deep cavern void backdrop outside the room
	draw_rect(Rect2(Vector2(-hw - 280.0, -hh - 280.0), Vector2(room_size.x + 560.0, room_size.y + 560.0)), Color(0.04, 0.03, 0.05, 1.0))

	# 2) Rich natural cavernous palette tailored to Act 1 theme
	var earth_base := Color(0.14, 0.18, 0.13, 1.0)
	var earth_mid := Color(0.17, 0.21, 0.15, 1.0)
	var earth_dark := Color(0.10, 0.13, 0.10, 1.0)
	var stone_a := Color(0.22, 0.24, 0.20, 1.0)
	var stone_b := Color(0.18, 0.20, 0.17, 1.0)
	var moss_col := Color(0.17, 0.30, 0.15, 0.85)
	var wall_face_col := Color(0.16, 0.17, 0.19, 1.0)
	var wall_brick_col := Color(0.22, 0.23, 0.25, 1.0)
	var wall_top_col := Color(0.28, 0.29, 0.31, 1.0)

	if room_theme == "ruin":
		earth_base = Color(0.14, 0.13, 0.17, 1.0)
		earth_mid = Color(0.18, 0.16, 0.21, 1.0)
		earth_dark = Color(0.10, 0.09, 0.13, 1.0)
		stone_a = Color(0.24, 0.22, 0.27, 1.0)
		stone_b = Color(0.19, 0.18, 0.23, 1.0)
		moss_col = Color(0.19, 0.24, 0.18, 0.72)
		wall_face_col = Color(0.14, 0.13, 0.19, 1.0)
		wall_brick_col = Color(0.21, 0.19, 0.27, 1.0)
		wall_top_col = Color(0.27, 0.25, 0.34, 1.0)
	elif room_theme == "sanctum":
		earth_base = Color(0.11, 0.17, 0.15, 1.0)
		earth_mid = Color(0.14, 0.21, 0.18, 1.0)
		earth_dark = Color(0.08, 0.12, 0.11, 1.0)
		stone_a = Color(0.19, 0.27, 0.23, 1.0)
		stone_b = Color(0.15, 0.22, 0.19, 1.0)
		moss_col = Color(0.16, 0.36, 0.22, 0.86)
		wall_face_col = Color(0.13, 0.19, 0.17, 1.0)
		wall_brick_col = Color(0.19, 0.27, 0.23, 1.0)
		wall_top_col = Color(0.25, 0.34, 0.29, 1.0)

	# 32-bit seamless tiled stone/earth floor (with subtle organic weathering overlays)
	var floor_rect := Rect2(Vector2(-hw, -hh), room_size)
	if _floor_tex != null:
		draw_texture_rect(_floor_tex, floor_rect, true, Color(0.92, 0.90, 0.88, 1.0))
		# Soft translucent damp shadow & moss veins to break up tile seams naturally
		for ep in _earth_patches:
			var p: Vector2 = ep["pos"]
			var w: float = float(ep["w"])
			var h: float = float(ep["h"])
			var t: int = int(ep["tone"])
			var base_c: Color = earth_dark if t != 2 else moss_col
			var tint_c := Color(base_c.r, base_c.g, base_c.b, 0.24 if t != 2 else 0.20)
			draw_rect(Rect2(p - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), tint_c)
		for ck in _cracks:
			var cp: Vector2 = ck["pos"]
			var cl: int = int(ck["len"])
			var cd: float = float(ck["dir"])
			for s in range(cl):
				draw_rect(Rect2(cp + Vector2(float(s) * 3.0, float(s) * cd * 1.5), Vector2(3.0, 1.0)), Color(ink.r, ink.g, ink.b, 0.36))
	else:
		draw_rect(floor_rect, earth_base)
		for ep in _earth_patches:
			var p: Vector2 = ep["pos"]
			var w: float = float(ep["w"])
			var h: float = float(ep["h"])
			var t: int = int(ep["tone"])
			var col: Color = earth_mid if t == 0 else (earth_dark if t == 1 else moss_col)
			draw_rect(Rect2(p - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), col)
		for fs in _flagstones:
			var fp: Vector2 = fs["pos"]
			var fw: float = float(fs["w"])
			var fh: float = float(fs["h"])
			var fk: int = int(fs["kind"])
			var fc: Color = stone_a if (fk % 2 == 0) else stone_b
			var fr := Rect2(fp - Vector2(fw * 0.5, fh * 0.5), Vector2(fw, fh))
			draw_rect(fr, fc)
			PixelDraw.draw_pixel_box_outline(self, fr, Color(ink.r, ink.g, ink.b, 0.55), 1.0)

	# 3) Elevated 3/4 Perimeter Walls textured with 32-bit dungeon masonry
	var wall_tint := Color(0.86, 0.88, 0.82, 1.0)
	if room_theme == "ruin":
		wall_tint = Color(0.84, 0.80, 0.88, 1.0)
	elif room_theme == "sanctum":
		wall_tint = Color(0.76, 0.88, 0.82, 1.0)
	var cap_tint := Color(minf(1.0, wall_tint.r + 0.10), minf(1.0, wall_tint.g + 0.10), minf(1.0, wall_tint.b + 0.10), 1.0)
	var side_tint := Color(wall_tint.r * 0.82, wall_tint.g * 0.82, wall_tint.b * 0.82, 1.0)

	var top_cap := Rect2(Vector2(-hw - 18.0, -hh - wall_h - 14.0), Vector2(room_size.x + 36.0, 14.0))
	var top_face := Rect2(Vector2(-hw - 18.0, -hh - wall_h), Vector2(room_size.x + 36.0, wall_h))
	if _wall_tex != null:
		draw_texture_rect(_wall_tex, top_cap, true, cap_tint)
		draw_texture_rect(_wall_tex, top_face, true, wall_tint)
		draw_rect(Rect2(Vector2(top_face.position.x, top_face.end.y - 6.0), Vector2(top_face.size.x, 6.0)), Color(0.04, 0.04, 0.06, 0.36))
	else:
		draw_rect(top_cap, wall_top_col)
		draw_rect(top_face, wall_face_col)
		_draw_wall_masonry(top_face, wall_brick_col, ink)
	PixelDraw.draw_pixel_box_outline(self, top_cap, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, top_face, ink, 2.0)
	# North wall cast shadow onto floor
	draw_rect(Rect2(Vector2(-hw, -hh), Vector2(room_size.x, 12.0)), Color(0.03, 0.03, 0.05, 0.44))

	var left_w := Rect2(Vector2(-hw - 18.0, -hh), Vector2(18.0, room_size.y + 18.0))
	var right_w := Rect2(Vector2(hw, -hh), Vector2(18.0, room_size.y + 18.0))
	var bot_w := Rect2(Vector2(-hw - 18.0, hh), Vector2(room_size.x + 36.0, 18.0))
	if _wall_tex != null:
		draw_texture_rect(_wall_tex, left_w, true, side_tint)
		draw_texture_rect(_wall_tex, right_w, true, side_tint)
		draw_texture_rect(_wall_tex, bot_w, true, side_tint)
	else:
		draw_rect(left_w, wall_top_col)
		draw_rect(right_w, wall_top_col)
		draw_rect(bot_w, wall_face_col)
	PixelDraw.draw_pixel_box_outline(self, left_w, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, right_w, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, bot_w, ink, 2.0)

	# 4) Shape Cutout Walls & Cavern Rock Outcrops (elevated 3/4 masonry blocks)
	for cr in _cutouts:
		_draw_cutout_block(cr, cap_tint, wall_tint, wall_brick_col, ink)
	for out in _cavern_outcrops:
		_draw_cutout_block(out, cap_tint, wall_tint, wall_brick_col, ink)

	# 5) Wall-Aligned Carved Stone Archway Doors (flush into the N/E/W/S walls!)
	var pulse: float = 0.78 + 0.22 * sin(_anim_t * 2.2)
	var bob: float = floorf(sin(_anim_t * 3.0) * 2.0)
	for d in _doors:
		var side: String = String(d["side"])
		var p: Vector2 = d["pos"]
		var col: Color = PREVIEW_COLORS.get(String(d["preview_kind"]), Color.WHITE)
		_draw_wall_archway_door(side, p, col, pulse, bob, wall_top_col, ink)
	_draw_nearby_door_prompt()


func _draw_nearby_door_prompt() -> void:
	if _nearby_door.is_empty() or doors_locked:
		return
	var tp: Vector2 = (_nearby_door["trigger_pos"] as Vector2) + Vector2(0.0, -20.0 + sin(_anim_t * 2.2) * 1.0)
	var ktex: Texture2D = UiTheme.get_keycap_texture("E")
	if ktex != null:
		draw_texture(ktex, Vector2(floorf(tp.x - 4.0), floorf(tp.y - 5.0)))


func _draw_wall_masonry(face: Rect2, brick_col: Color, ink: Color) -> void:
	var by: float = face.position.y + 2.0
	var brow: int = 0
	while by < face.end.y - 3.0:
		var bx: float = face.position.x + 2.0 + (12.0 if (brow % 2 == 1) else 0.0)
		while bx < face.end.x - 4.0:
			var bw: float = minf(22.0, face.end.x - 2.0 - bx)
			draw_rect(Rect2(Vector2(bx, by), Vector2(bw, 8.0)), brick_col)
			draw_rect(Rect2(Vector2(bx, by), Vector2(bw, 1.0)), Color(1.0, 1.0, 1.0, 0.08))
			draw_rect(Rect2(Vector2(bx, by + 8.0), Vector2(bw, 1.0)), ink)
			bx += 24.0
		by += 11.0
		brow += 1


func _draw_cutout_block(cr: Rect2, top_col: Color, face_col: Color, brick_col: Color, ink: Color) -> void:
	# Shadow below cutout
	draw_rect(Rect2(Vector2(cr.position.x, cr.end.y), Vector2(cr.size.x, 8.0)), Color(0.03, 0.03, 0.05, 0.44))
	var face_h: float = minf(24.0, cr.size.y * 0.45)
	var top_r := Rect2(cr.position, Vector2(cr.size.x, cr.size.y - face_h))
	var face_r := Rect2(Vector2(cr.position.x, cr.end.y - face_h), Vector2(cr.size.x, face_h))
	if _wall_tex != null:
		draw_texture_rect(_wall_tex, top_r, true, top_col)
		draw_texture_rect(_wall_tex, face_r, true, face_col)
		draw_rect(Rect2(Vector2(face_r.position.x, face_r.end.y - 5.0), Vector2(face_r.size.x, 5.0)), Color(0.04, 0.04, 0.06, 0.36))
	else:
		draw_rect(top_r, top_col)
		draw_rect(face_r, face_col)
		_draw_wall_masonry(face_r, brick_col, ink)
	PixelDraw.draw_pixel_box_outline(self, top_r, ink, 2.0)
	PixelDraw.draw_pixel_box_outline(self, face_r, ink, 2.0)


func _draw_wall_archway_door(side: String, p: Vector2, col: Color, pulse: float, bob: float, stone_col: Color, ink: Color) -> void:
	var frame_r := Rect2()
	var inner_r := Rect2()
	var crest_r := Rect2()

	if side == "N":
		# Carved archway flush into the north wall face
		frame_r = Rect2(Vector2(p.x - 26.0, p.y - 36.0), Vector2(52.0, 38.0))
		inner_r = Rect2(Vector2(p.x - 18.0, p.y - 28.0), Vector2(36.0, 28.0))
		crest_r = Rect2(Vector2(p.x - 11.0, p.y - 35.0), Vector2(22.0, 22.0))
	elif side == "S":
		frame_r = Rect2(Vector2(p.x - 26.0, p.y - 4.0), Vector2(52.0, 22.0))
		inner_r = Rect2(Vector2(p.x - 18.0, p.y), Vector2(36.0, 14.0))
		crest_r = Rect2(Vector2(p.x - 11.0, p.y - 3.0), Vector2(22.0, 22.0))
	elif side == "E":
		frame_r = Rect2(Vector2(p.x - 4.0, p.y - 26.0), Vector2(22.0, 52.0))
		inner_r = Rect2(Vector2(p.x, p.y - 18.0), Vector2(14.0, 36.0))
		crest_r = Rect2(Vector2(p.x - 3.0, p.y - 31.0), Vector2(22.0, 22.0))
	else:
		frame_r = Rect2(Vector2(p.x - 18.0, p.y - 26.0), Vector2(22.0, 52.0))
		inner_r = Rect2(Vector2(p.x - 14.0, p.y - 18.0), Vector2(14.0, 36.0))
		crest_r = Rect2(Vector2(p.x - 19.0, p.y - 31.0), Vector2(22.0, 22.0))

	var door_tex: Texture2D = _door_locked_tex if doors_locked else _door_open_tex
	if side == "N" and door_tex != null:
		# 32-bit mossy gothic stone archway flush into the north wall
		var arch_r := Rect2(Vector2(p.x - 27.0, p.y - 40.0), Vector2(54.0, 42.0))
		draw_texture_rect(door_tex, arch_r, false, Color(0.95, 0.94, 0.92, 1.0))
		if not doors_locked:
			draw_rect(Rect2(Vector2(p.x - 16.0, p.y), Vector2(32.0, 10.0)), Color(col.r, col.g, col.b, 0.18 * pulse))
			_draw_pixel_chevron(Vector2(p.x, p.y + 14.0 + bob), "N", col)
	else:
		# 32-bit carved stone archway, masonry blocks, moss tufts, timber+iron locked door & open sconces for E/W/S walls
		var stone_hi := Color(0.46, 0.44, 0.39, 1.0)
		var stone_mid := Color(0.28, 0.27, 0.25, 1.0)
		var stone_dk := Color(0.14, 0.13, 0.14, 1.0)
		var mortar_col := Color(0.08, 0.07, 0.09, 0.85)
		var moss_a := Color(0.20, 0.33, 0.16, 0.92)
		var moss_b := Color(0.30, 0.44, 0.22, 0.88)
		var wood_dk := Color(0.18, 0.11, 0.08, 1.0)
		var wood_mid := Color(0.27, 0.17, 0.11, 1.0)
		var wood_hi := Color(0.35, 0.23, 0.15, 1.0)
		var iron_hi := Color(0.50, 0.48, 0.46, 1.0)
		var iron_mid := Color(0.27, 0.26, 0.29, 1.0)
		var iron_dk := Color(0.11, 0.10, 0.12, 1.0)

		# Outer cast shadow on floor adjacent to archway
		if side == "W":
			draw_rect(Rect2(Vector2(frame_r.end.x, frame_r.position.y + 2.0), Vector2(6.0, frame_r.size.y - 2.0)), Color(0.03, 0.03, 0.05, 0.42))
		elif side == "E":
			draw_rect(Rect2(Vector2(frame_r.position.x - 6.0, frame_r.position.y + 2.0), Vector2(6.0, frame_r.size.y - 2.0)), Color(0.03, 0.03, 0.05, 0.42))
		elif side == "S":
			draw_rect(Rect2(Vector2(frame_r.position.x + 2.0, frame_r.position.y - 5.0), Vector2(frame_r.size.x - 4.0, 5.0)), Color(0.03, 0.03, 0.05, 0.38))

		# Carved stone frame base + weathered masonry texture
		if _wall_tex != null:
			draw_texture_rect(_wall_tex, frame_r, true, Color(0.78, 0.79, 0.73, 1.0))
		else:
			draw_rect(frame_r, stone_mid)
		# Carved stone lintel/jamb bevels
		draw_rect(Rect2(frame_r.position, Vector2(frame_r.size.x, 2.0)), stone_hi)
		draw_rect(Rect2(frame_r.position, Vector2(2.0, frame_r.size.y)), stone_hi)
		draw_rect(Rect2(Vector2(frame_r.position.x, frame_r.end.y - 2.0), Vector2(frame_r.size.x, 2.0)), stone_dk)
		draw_rect(Rect2(Vector2(frame_r.end.x - 2.0, frame_r.position.y), Vector2(2.0, frame_r.size.y)), stone_dk)
		# Individual stone block seams along the jambs/lintel
		if side == "S":
			for sx in [frame_r.position.x + 12.0, frame_r.end.x - 13.0]:
				draw_rect(Rect2(Vector2(sx, frame_r.position.y + 2.0), Vector2(1.0, frame_r.size.y - 4.0)), mortar_col)
			# Moss tufts on corners
			draw_rect(Rect2(Vector2(frame_r.position.x + 3.0, frame_r.position.y + 2.0), Vector2(4.0, 2.0)), moss_a)
			draw_rect(Rect2(Vector2(frame_r.end.x - 7.0, frame_r.end.y - 4.0), Vector2(4.0, 2.0)), moss_b)
		else:
			for sy in [frame_r.position.y + 10.0, frame_r.position.y + 22.0, frame_r.position.y + 34.0, frame_r.position.y + 44.0]:
				draw_rect(Rect2(Vector2(frame_r.position.x + 2.0, sy), Vector2(frame_r.size.x - 4.0, 1.0)), mortar_col)
			# Moss tufts on stone jambs
			draw_rect(Rect2(Vector2(frame_r.position.x + 2.0, frame_r.position.y + 4.0), Vector2(3.0, 3.0)), moss_a)
			draw_rect(Rect2(Vector2(frame_r.position.x + 3.0, frame_r.position.y + 5.0), Vector2(2.0, 1.0)), moss_b)
			draw_rect(Rect2(Vector2(frame_r.end.x - 5.0, frame_r.end.y - 8.0), Vector2(3.0, 4.0)), moss_a)
			draw_rect(Rect2(Vector2(frame_r.end.x - 4.0, frame_r.end.y - 7.0), Vector2(2.0, 2.0)), moss_b)
		PixelDraw.draw_pixel_box_outline(self, frame_r, ink, 2.0)

		# Deep stone jamb recess around the doorway
		var recess_r := inner_r.grow(1.0)
		draw_rect(recess_r, ink)
		if doors_locked:
			# Heavy iron-bound timber dungeon door with plank seams, iron straps & rivets
			draw_rect(inner_r, wood_mid)
			if side == "S":
				var px_w: float = inner_r.position.x + 6.0
				while px_w < inner_r.end.x - 2.0:
					draw_rect(Rect2(Vector2(px_w, inner_r.position.y), Vector2(1.0, inner_r.size.y)), wood_dk)
					draw_rect(Rect2(Vector2(px_w + 1.0, inner_r.position.y), Vector2(1.0, inner_r.size.y)), wood_hi)
					px_w += 6.0
				# Forged iron cross-bands + rivets
				for by_i in [inner_r.position.y + 3.0, inner_r.end.y - 5.0]:
					draw_rect(Rect2(Vector2(inner_r.position.x, by_i), Vector2(inner_r.size.x, 2.0)), iron_dk)
					draw_rect(Rect2(Vector2(inner_r.position.x, by_i), Vector2(inner_r.size.x, 1.0)), iron_mid)
					for rx_i in [inner_r.position.x + 4.0, inner_r.position.x + 16.0, inner_r.end.x - 5.0]:
						draw_rect(Rect2(Vector2(rx_i, by_i), Vector2(1.0, 1.0)), iron_hi)
			else:
				var py_w: float = inner_r.position.y + 6.0
				while py_w < inner_r.end.y - 2.0:
					draw_rect(Rect2(Vector2(inner_r.position.x, py_w), Vector2(inner_r.size.x, 1.0)), wood_dk)
					draw_rect(Rect2(Vector2(inner_r.position.x, py_w + 1.0), Vector2(inner_r.size.x, 1.0)), wood_hi)
					py_w += 6.0
				# Forged iron vertical lock bar + horizontal hinge straps with rivets
				var mid_x: float = floorf(inner_r.position.x + inner_r.size.x * 0.5) - 1.0
				draw_rect(Rect2(Vector2(mid_x, inner_r.position.y), Vector2(2.0, inner_r.size.y)), iron_dk)
				draw_rect(Rect2(Vector2(mid_x, inner_r.position.y), Vector2(1.0, inner_r.size.y)), iron_hi)
				for hy_i in [inner_r.position.y + 6.0, inner_r.position.y + 17.0, inner_r.end.y - 8.0]:
					draw_rect(Rect2(Vector2(inner_r.position.x, hy_i), Vector2(inner_r.size.x, 2.0)), iron_mid)
					draw_rect(Rect2(Vector2(inner_r.position.x + 2.0, hy_i), Vector2(1.0, 1.0)), iron_hi)
					draw_rect(Rect2(Vector2(inner_r.end.x - 3.0, hy_i), Vector2(1.0, 1.0)), iron_hi)
			PixelDraw.draw_pixel_box_outline(self, inner_r, iron_mid, 1.0)
		else:
			# Open shadowed stone passage with stepped threshold flagstones & light spill
			draw_rect(inner_r, Color(0.05, 0.04, 0.07, 0.98))
			if side == "S":
				draw_rect(Rect2(Vector2(inner_r.position.x + 1.0, inner_r.position.y), Vector2(inner_r.size.x - 2.0, 3.0)), stone_mid)
				draw_rect(Rect2(Vector2(inner_r.position.x + 1.0, inner_r.position.y), Vector2(inner_r.size.x - 2.0, 1.0)), stone_hi)
			elif side == "W":
				draw_rect(Rect2(Vector2(inner_r.end.x - 3.0, inner_r.position.y + 1.0), Vector2(3.0, inner_r.size.y - 2.0)), stone_mid)
				draw_rect(Rect2(Vector2(inner_r.end.x - 1.0, inner_r.position.y + 1.0), Vector2(1.0, inner_r.size.y - 2.0)), stone_hi)
			else:
				draw_rect(Rect2(Vector2(inner_r.position.x, inner_r.position.y + 1.0), Vector2(3.0, inner_r.size.y - 2.0)), stone_mid)
				draw_rect(Rect2(Vector2(inner_r.position.x, inner_r.position.y + 1.0), Vector2(1.0, inner_r.size.y - 2.0)), stone_hi)
			draw_rect(inner_r.grow(-2.0), Color(col.r, col.g, col.b, 0.24 * pulse))
			PixelDraw.draw_pixel_box_outline(self, inner_r, Color(0.34, 0.31, 0.28, 0.95), 1.0)
			# Small iron sconces flanking the open doorway
			var sconce_c := Color(col.r, col.g, col.b, 0.92 * pulse)
			if side == "S":
				for sc_x in [frame_r.position.x + 3.0, frame_r.end.x - 6.0]:
					draw_rect(Rect2(Vector2(sc_x, frame_r.position.y + 4.0), Vector2(3.0, 3.0)), iron_dk)
					draw_rect(Rect2(Vector2(sc_x + 1.0, frame_r.position.y + 4.0), Vector2(1.0, 2.0)), sconce_c)
				draw_rect(Rect2(Vector2(p.x - 16.0, p.y - 10.0), Vector2(32.0, 10.0)), Color(col.r, col.g, col.b, 0.16 * pulse))
			else:
				var sc_x2: float = frame_r.end.x - 5.0 if side == "W" else frame_r.position.x + 2.0
				for sc_y in [frame_r.position.y + 3.0, frame_r.end.y - 6.0]:
					draw_rect(Rect2(Vector2(sc_x2, sc_y), Vector2(3.0, 3.0)), iron_dk)
					draw_rect(Rect2(Vector2(sc_x2 + 1.0, sc_y + 1.0), Vector2(1.0, 1.0)), sconce_c)
				if side == "E":
					draw_rect(Rect2(Vector2(p.x - 10.0, p.y - 16.0), Vector2(10.0, 32.0)), Color(col.r, col.g, col.b, 0.16 * pulse))
					_draw_pixel_chevron(Vector2(p.x - 16.0 - bob, p.y), "E", col)
				else:
					draw_rect(Rect2(Vector2(p.x, p.y - 16.0), Vector2(10.0, 32.0)), Color(col.r, col.g, col.b, 0.16 * pulse))
					_draw_pixel_chevron(Vector2(p.x + 16.0 + bob, p.y), "W", col)

	# Carved octagonal dark-stone & weathered-iron crest medallion behind the icon badge
	var cr_x: float = floorf(crest_r.position.x)
	var cr_y: float = floorf(crest_r.position.y)
	var cr_w: float = floorf(crest_r.size.x)
	var cr_h: float = floorf(crest_r.size.y)
	var rim_col: Color = Color(0.56, 0.48, 0.34, 0.95) if not doors_locked else Color(0.34, 0.32, 0.34, 0.92)
	# Outer dark ink chamfered octagon
	draw_rect(Rect2(Vector2(cr_x + 2.0, cr_y), Vector2(cr_w - 4.0, cr_h)), ink)
	draw_rect(Rect2(Vector2(cr_x, cr_y + 2.0), Vector2(cr_w, cr_h - 4.0)), ink)
	# Beveled iron/brass ring
	draw_rect(Rect2(Vector2(cr_x + 2.0, cr_y + 1.0), Vector2(cr_w - 4.0, cr_h - 2.0)), rim_col)
	draw_rect(Rect2(Vector2(cr_x + 1.0, cr_y + 2.0), Vector2(cr_w - 2.0, cr_h - 4.0)), rim_col)
	# Recessed dark slate core
	draw_rect(Rect2(Vector2(cr_x + 3.0, cr_y + 2.0), Vector2(cr_w - 6.0, cr_h - 4.0)), Color(0.11, 0.10, 0.13, 0.96))
	draw_rect(Rect2(Vector2(cr_x + 2.0, cr_y + 3.0), Vector2(cr_w - 4.0, cr_h - 6.0)), Color(0.11, 0.10, 0.13, 0.96))
	# Subtle corner rivets + unlocked status gem
	draw_rect(Rect2(Vector2(cr_x + 3.0, cr_y + 3.0), Vector2(1.0, 1.0)), rim_col)
	draw_rect(Rect2(Vector2(cr_x + cr_w - 4.0, cr_y + 3.0), Vector2(1.0, 1.0)), rim_col)
	draw_rect(Rect2(Vector2(cr_x + 3.0, cr_y + cr_h - 4.0), Vector2(1.0, 1.0)), rim_col)
	draw_rect(Rect2(Vector2(cr_x + cr_w - 4.0, cr_y + cr_h - 4.0), Vector2(1.0, 1.0)), rim_col)
	if not doors_locked:
		draw_rect(Rect2(Vector2(cr_x + floorf(cr_w * 0.5) - 1.0, cr_y + cr_h - 3.0), Vector2(2.0, 2.0)), col)


func _draw_pixel_chevron(center: Vector2, side: String, col: Color) -> void:
	var c := Vector2(floorf(center.x), floorf(center.y))
	var outline := Color(0.06, 0.04, 0.03, 0.95)
	if side == "N":
		draw_rect(Rect2(c + Vector2(-5.0, 2.0), Vector2(10.0, 3.0)), outline)
		draw_rect(Rect2(c + Vector2(-3.0, -1.0), Vector2(6.0, 3.0)), outline)
		draw_rect(Rect2(c + Vector2(-4.0, 2.0), Vector2(8.0, 2.0)), col)
		draw_rect(Rect2(c + Vector2(-2.0, 0.0), Vector2(4.0, 2.0)), Color.WHITE)
	elif side == "E":
		draw_rect(Rect2(c + Vector2(-3.0, -5.0), Vector2(3.0, 10.0)), outline)
		draw_rect(Rect2(c + Vector2(0.0, -3.0), Vector2(3.0, 6.0)), outline)
		draw_rect(Rect2(c + Vector2(-2.0, -4.0), Vector2(2.0, 8.0)), col)
		draw_rect(Rect2(c + Vector2(0.0, -2.0), Vector2(2.0, 4.0)), Color.WHITE)
	else:
		draw_rect(Rect2(c + Vector2(0.0, -5.0), Vector2(3.0, 10.0)), outline)
		draw_rect(Rect2(c + Vector2(-3.0, -3.0), Vector2(3.0, 6.0)), outline)
		draw_rect(Rect2(c + Vector2(0.0, -4.0), Vector2(2.0, 8.0)), col)
		draw_rect(Rect2(c + Vector2(-2.0, -2.0), Vector2(2.0, 4.0)), Color.WHITE)
