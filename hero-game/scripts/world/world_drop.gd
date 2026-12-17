extends Node2D

# Borderlands 2–Style World Drop with Tall Glowing Vertical Rarity Beam
# Ranks: 1=Common (White), 2=Uncommon (Green), 3=Rare (Blue), 4=Epic (Purple), 5=Legendary (Orange)

const ItemData = preload("res://scripts/data/item_data.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const AmbientPropsScript = preload("res://scripts/vfx/ambient_props.gd")

var drop_kind: String = "item" # "item", "coin", "xp"
var item_id: String = ""
var qty: int = 1
var amount: int = 10 # for coins or xp

var _vel: Vector2 = Vector2.ZERO
var _z_height: float = 10.0
var _z_vel: float = 65.0
var _age: float = 0.0
var _sprite: Sprite2D = null
var _tooltip_panel: PanelContainer = null
var _tooltip_lbl: Label = null
var _prompt_key: Control = null
var _beam_light: PointLight2D = null
var _picked: bool = false
var _is_gear: bool = false
var _gear_slot: String = ""
var _rarity: int = 1
var _rarity_color: Color = Color(0.95, 0.95, 0.98, 1.0)

const MAGNET_RADIUS: float = 62.0
const PICKUP_RADIUS: float = 13.0
const GEAR_SWAP_RADIUS: float = 28.0


func _ready() -> void:
	add_to_group("world_drop")
	var ang: float = randf() * TAU
	_vel = Vector2(cos(ang), sin(ang)) * randf_range(22.0, 44.0)

	var cfg: Dictionary = ItemData.get_item(item_id) if drop_kind == "item" else {}
	_gear_slot = String(cfg.get("slot", ""))
	_is_gear = (drop_kind == "item" and _gear_slot in ["weapon", "offhand", "head", "chest", "legs"])

	if _is_gear:
		add_to_group("interactable")
		_rarity = ItemData.get_item_rarity(item_id)
		_rarity_color = ItemData.get_rarity_color(_rarity)

		# Smooth radial gradient rarity glow on the ground
		_beam_light = PointLight2D.new()
		_beam_light.texture = AmbientPropsScript.get_smooth_light_texture()
		_beam_light.color = _rarity_color
		_beam_light.energy = 0.52 + float(_rarity - 1) * 0.18
		_beam_light.texture_scale = 0.65 + float(_rarity - 1) * 0.16
		_beam_light.blend_mode = Light2D.BLEND_MODE_ADD
		_beam_light.position = Vector2(0.0, -8.0)
		add_child(_beam_light)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(0.88, 0.88) if _is_gear else Vector2(0.75, 0.75)

	var icon_path: String = "res://assets/textures/items/xp_orb.png"
	if drop_kind == "coin":
		icon_path = "res://assets/textures/items/coin_gold.png" if amount >= 100 else ("res://assets/textures/items/coin_silver.png" if amount >= 25 else "res://assets/textures/items/coin_copper.png")
		_sprite.modulate = Color(1.45, 1.32, 0.85, 1.0)
	elif drop_kind == "xp":
		icon_path = "res://assets/textures/items/xp_orb.png"
		_sprite.modulate = Color(0.85, 1.65, 1.25, 1.0)
	else:
		icon_path = String(cfg.get("icon", "res://assets/textures/items/wpn_sword.png"))
		_sprite.modulate = Color(1.30, 1.24, 1.12, 1.0)

	TextureLoader.ensure_texture(_sprite, icon_path)
	add_child(_sprite)

	var unshaded := UiTheme.get_unshaded_material()
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.visible = false
	_tooltip_panel.z_index = 50
	_tooltip_panel.material = unshaded
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.scale = Vector2(0.75, 0.75)
	UiTheme.apply_to_control(_tooltip_panel)
	var compact_sb := StyleBoxFlat.new()
	compact_sb.bg_color = Color(0.07, 0.06, 0.09, 0.92)
	compact_sb.border_color = _rarity_color.darkened(0.25) if _is_gear else Color(0.52, 0.44, 0.30, 0.90)
	compact_sb.set_border_width_all(1)
	compact_sb.content_margin_left = 4.0
	compact_sb.content_margin_right = 4.0
	compact_sb.content_margin_top = 2.0
	compact_sb.content_margin_bottom = 2.0
	_tooltip_panel.add_theme_stylebox_override("panel", compact_sb)

	_tooltip_lbl = Label.new()
	_tooltip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_lbl.material = unshaded
	_tooltip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tooltip_lbl.add_theme_font_size_override("font_size", 4)
	_tooltip_lbl.add_theme_color_override("font_color", _rarity_color if _is_gear else Color(0.92, 0.88, 0.76, 1.0))
	_tooltip_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 1.0))
	_tooltip_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_tooltip_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_tooltip_panel.add_child(_tooltip_lbl)
	_tooltip_panel.position = Vector2(-42.0, -34.0)
	add_child(_tooltip_panel)
	if _is_gear:
		_prompt_key = UiTheme.create_keycap_prompt(self, -24.0, "E", 48)
		_prompt_key.visible = false
	_refresh_tooltip_text()


func can_interact() -> bool:
	return _is_gear and (not _picked) and _age >= 0.25


func get_interact_radius() -> float:
	return GEAR_SWAP_RADIUS


func interact() -> void:
	if not can_interact():
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var hero := players[0] as Node2D
	if hero == null or not is_instance_valid(hero):
		return
	_swap_gear_with_hero(hero)


func _draw() -> void:
	# Tight grounded pixel shadow
	PixelDraw.draw_pixel_ellipse(self, Vector2(0.0, 2.0), 5.0 if _is_gear else 3.5, 2.0, Color(0.03, 0.02, 0.04, 0.55), 1.0)
	if not _is_gear:
		return

	var col: Color = _rarity_color
	var pulse: float = 0.76 + 0.24 * sin(_age * (4.2 + float(_rarity) * 0.7))
	var base_rad: float = 6.0 + float(_rarity - 1) * 1.4
	PixelDraw.draw_pixel_diamond(self, Vector2(0.0, 1.0), base_rad, Color(col.r, col.g, col.b, 0.28 * pulse), 1.0, Color(col.r, col.g, col.b, 0.92 * pulse))

	# Borderlands 2 Tall Glowing Vertical Loot Beam!
	# Scales cleanly in height, width, and energy across White -> Green -> Blue -> Purple -> Orange
	var beam_h: float = 34.0 + float(_rarity - 1) * 13.0
	var outer_w: float = 4.0 + float(_rarity - 1) * 1.0
	var core_w: float = 2.0 if _rarity >= 3 else 1.5
	var segments: int = 12
	var seg_h: float = beam_h / float(segments)
	for i in range(segments):
		var frac: float = float(i) / float(segments)
		var fade: float = pow(1.0 - frac, 1.35) * pulse
		var y_top: float = -2.0 - float(i + 1) * seg_h
		var w_out: float = maxf(2.0, outer_w * (1.0 - frac * 0.45))
		draw_rect(Rect2(Vector2(-w_out * 0.5, y_top), Vector2(w_out, seg_h + 0.6)), Color(col.r, col.g, col.b, 0.34 * fade))
		draw_rect(Rect2(Vector2(-core_w * 0.5, y_top), Vector2(core_w, seg_h + 0.6)), Color(minf(1.0, col.r + 0.35), minf(1.0, col.g + 0.35), minf(1.0, col.b + 0.35), 0.88 * fade))

	# Bright ground base flare
	draw_rect(Rect2(Vector2(-outer_w * 0.8, -3.0), Vector2(outer_w * 1.6, 3.0)), Color(1.0, 1.0, 1.0, 0.55 * pulse))

	# Rising rarity sparkle motes along the beam (more intense for Rare/Epic/Legendary)
	var mote_count: int = 2 + _rarity
	for m in range(mote_count):
		var phase: float = fmod(_age * (0.75 + float(m) * 0.17) + float(m) * 0.31, 1.0)
		var my: float = -4.0 - phase * beam_h * 0.95
		var mx: float = sin(_age * 5.0 + float(m) * 2.1) * (outer_w * 0.65)
		var ma: float = sin(phase * PI) * 0.92
		draw_rect(Rect2(Vector2(floorf(mx), floorf(my)), Vector2(1.5, 1.5)), Color(minf(1.0, col.r + 0.25), minf(1.0, col.g + 0.25), minf(1.0, col.b + 0.25), ma))


func _process(delta: float) -> void:
	if _picked:
		return
	_age += delta

	if _z_height > 0.0 or _z_vel > 0.0:
		_z_vel -= 220.0 * delta
		_z_height += _z_vel * delta
		if _z_height <= 0.0:
			_z_height = 0.0
			_z_vel = absf(_z_vel) * 0.35
			if _z_vel < 14.0:
				_z_vel = 0.0
		global_position += _vel * delta
		_vel = _vel.lerp(Vector2.ZERO, minf(1.0, delta * 5.0))
	else:
		_vel = Vector2.ZERO

	var bob: float = sin(_age * 5.0) * (1.2 if _is_gear else 1.5)
	_sprite.position = Vector2(0.0, -_z_height - 5.0 + bob)

	if _is_gear:
		if _beam_light != null and is_instance_valid(_beam_light):
			var base_e: float = 0.52 + float(_rarity - 1) * 0.18
			_beam_light.energy = base_e * (0.86 + 0.22 * sin(_age * 5.0))
		queue_redraw()
		var focused: bool = InteractFocus.is_focused_target(self)
		var hovered: bool = global_position.distance_to(get_global_mouse_position()) <= 18.0
		_tooltip_panel.visible = hovered and _age >= 0.25
		if _prompt_key != null:
			_prompt_key.visible = focused and (not hovered) and _age >= 0.25
		if _tooltip_panel.visible:
			_refresh_tooltip_text()
		return

	# Non-gear drops (coins, XP, arrows) auto-magnet to Hero
	var mouse_dist: float = global_position.distance_to(get_global_mouse_position())
	_tooltip_panel.visible = (mouse_dist <= 16.0)

	if _age < 0.35:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var hero := players[0] as Node2D
	if hero == null or not is_instance_valid(hero):
		return
	var to_hero: Vector2 = hero.global_position - global_position
	var dist: float = to_hero.length()
	if dist <= PICKUP_RADIUS:
		_collect(hero)
	elif dist <= MAGNET_RADIUS:
		var pull_speed: float = lerpf(240.0, 75.0, dist / MAGNET_RADIUS)
		global_position += to_hero.normalized() * pull_speed * delta


func _refresh_tooltip_text() -> void:
	if _tooltip_lbl == null:
		return
	if drop_kind == "coin":
		_tooltip_lbl.text = "+%d" % amount
		return
	if drop_kind == "xp":
		_tooltip_lbl.text = "+%d XP" % amount
		return
	var cfg: Dictionary = ItemData.get_item(item_id)
	var nm: String = String(cfg.get("name", item_id)).to_upper()
	if not _is_gear:
		_tooltip_lbl.text = "%s x%d" % [nm, qty]
		return

	var rname: String = ItemData.get_rarity_name(_rarity)
	var delta_txt: String = _compute_stat_delta_text(cfg)
	var lines: Array[String] = ["[%s] %s" % [rname, nm], delta_txt]
	if _gear_slot == "weapon":
		var tr_name: String = String(cfg.get("trait_name", ""))
		if tr_name != "":
			lines.append("★ %s: %s" % [tr_name.to_upper(), String(cfg.get("trait_desc", ""))])
	else:
		var wb_desc: String = String(cfg.get("weapon_buff_desc", ""))
		if wb_desc != "":
			lines.append(wb_desc)
	_tooltip_lbl.text = "\n".join(lines)
	_tooltip_lbl.add_theme_color_override("font_color", _rarity_color)
	if _tooltip_panel != null:
		_tooltip_panel.reset_size()
		var tw: float = _tooltip_panel.size.x * _tooltip_panel.scale.x
		var th: float = _tooltip_panel.size.y * _tooltip_panel.scale.y
		_tooltip_panel.position = Vector2(-tw * 0.5, -18.0 - th)


func _compute_stat_delta_text(cfg: Dictionary) -> String:
	var player := get_tree().get_first_node_in_group("player")
	var world: Node = player.get_parent() if (player != null and is_instance_valid(player)) else get_parent()
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	var cur_id: String = ""
	if inv != null and "hero_equip" in inv:
		var cur_slot: Dictionary = inv.hero_equip.get(_gear_slot, {})
		cur_id = String(cur_slot.get("id", ""))
	var cur_cfg: Dictionary = ItemData.get_item(cur_id) if cur_id != "" else {}

	if _gear_slot == "weapon":
		var new_atk: int = int(cfg.get("damage", 0))
		var old_atk: int = int(cur_cfg.get("damage", 0))
		var diff: int = new_atk - old_atk
		var diff_s: String = "+%d" % diff if diff > 0 else ("%d" % diff if diff < 0 else "=")
		var spd: float = float(cfg.get("speed_mult", 1.0))
		var rng_v: int = int(cfg.get("reach", 24))
		var crt_v: int = int(roundf(float(cfg.get("crit_chance", 0.05)) * 100.0))
		return "ATK %d(%s) SPD %.2fx RNG %d CRT %d%%" % [new_atk, diff_s, spd, rng_v, crt_v]
	else:
		var new_def: int = int(cfg.get("armor", 0))
		var old_def: int = int(cur_cfg.get("armor", 0))
		var diff_d: int = new_def - old_def
		if diff_d > 0:
			return "DEF %d (+%d)" % [new_def, diff_d]
		elif diff_d < 0:
			return "DEF %d (%d)" % [new_def, diff_d]
		return "DEF %d (=)" % new_def


func _swap_gear_with_hero(hero: Node2D) -> void:
	_picked = true
	var world := hero.get_parent()
	if world != null:
		var inv: Node = world.get_node_or_null("InventoryManager")
		if inv != null and "hero_equip" in inv:
			var prev_slot: Dictionary = inv.hero_equip.get(_gear_slot, {})
			var prev_id: String = String(prev_slot.get("id", ""))
			inv.hero_equip[_gear_slot] = {"id": item_id, "qty": 1}
			inv.inventory_changed.emit()

			var nm: String = String(ItemData.get_item(item_id).get("name", item_id)).to_upper()
			SfxPlayer.play(self, "parry", 0.05)
			CombatVfx.spawn_ring(world, global_position, _rarity_color, 5.0, 26.0, 0.22)
			CombatVfx.spawn_popup(world, hero.global_position, "EQUIP: %s" % nm, _rarity_color)

			var drm := world.get_node_or_null("DungeonRunManager")
			if drm != null and drm.has_method("record_item_gained"):
				drm.record_item_gained(item_id)

			# Drop previously equipped item onto the floor so player can always swap back!
			if prev_id != "" and prev_id != "bare_hands" and prev_id != item_id:
				var drop_script := load("res://scripts/world/world_drop.gd")
				if drop_script != null:
					var old_drop = Node2D.new()
					old_drop.set_script(drop_script)
					old_drop.drop_kind = "item"
					old_drop.item_id = prev_id
					old_drop.qty = 1
					old_drop.global_position = global_position
					var drop_parent: Node = get_parent() if get_parent() != null else world
					drop_parent.add_child(old_drop)
	queue_free()


func _collect(hero: Node2D) -> void:
	_picked = true
	var world := hero.get_parent()
	if world != null:
		var inv := world.get_node_or_null("InventoryManager")
		var prog := world.get_node_or_null("ProgressionManager")
		if drop_kind == "coin":
			if inv != null and inv.has_method("add_coins"):
				inv.add_coins(amount)
			if prog != null and "gold" in prog:
				prog.gold += amount
				prog.progression_changed.emit()
			SfxPlayer.play(self, "coin", 0.10, -2.0)
			CombatVfx.spawn_icon_popup(world, hero.global_position, UiTheme.get_resource_icon("gold"), "+%d" % amount, Color(1.0, 0.9, 0.38, 1.0))
		elif drop_kind == "xp":
			if prog != null and prog.has_method("grant_rewards"):
				prog.grant_rewards(amount, 0, 0, 0, hero.global_position)
			SfxPlayer.play(self, "hover", 0.12, 2.0)
		else:
			if inv != null and inv.has_method("add_item"):
				inv.add_item(item_id, qty)
			SfxPlayer.play(self, "coin", 0.06, -1.0)
			var nm: String = String(ItemData.get_item(item_id).get("name", item_id))
			CombatVfx.spawn_popup(world, hero.global_position, "+%s" % nm, Color(0.65, 1.0, 0.82, 1.0))
	queue_free()
