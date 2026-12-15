extends Node2D

const ItemData = preload("res://scripts/data/item_data.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var drop_kind: String = "item" # "item", "coin", "xp"
var item_id: String = ""
var qty: int = 1
var amount: int = 10 # for coins or xp

var _vel: Vector2 = Vector2.ZERO
var _z_height: float = 10.0
var _z_vel: float = 65.0
var _age: float = 0.0
var _sprite: Sprite2D = null
var _tooltip_lbl: PanelContainer = null
var _picked: bool = false

const MAGNET_RADIUS: float = 62.0
const PICKUP_RADIUS: float = 13.0


func _ready() -> void:
	var ang := randf() * TAU
	_vel = Vector2(cos(ang), sin(ang)) * randf_range(26.0, 52.0)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(0.75, 0.75)

	var icon_path := "res://assets/textures/items/xp_orb.png"
	if drop_kind == "coin":
		icon_path = "res://assets/textures/items/coin_gold.png" if amount >= 100 else ("res://assets/textures/items/coin_silver.png" if amount >= 25 else "res://assets/textures/items/coin_copper.png")
		_sprite.modulate = Color(1.45, 1.32, 0.85, 1.0) # Triggers Gungeon bloom!
	elif drop_kind == "xp":
		icon_path = "res://assets/textures/items/xp_orb.png"
		_sprite.modulate = Color(0.85, 1.65, 1.25, 1.0)
	else:
		icon_path = String(ItemData.get_item(item_id).get("icon", "res://assets/textures/items/wpn_sword.png"))
		_sprite.modulate = Color(1.25, 1.22, 1.15, 1.0)

	TextureLoader.ensure_texture(_sprite, icon_path)
	add_child(_sprite)

	# Hover tooltip box in world space
	_tooltip_lbl = PanelContainer.new()
	_tooltip_lbl.visible = false
	_tooltip_lbl.z_index = 40
	_tooltip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_tooltip_lbl)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 5)
	if drop_kind == "coin":
		lbl.text = "+%d COINS" % amount
		lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.42, 1.0))
	elif drop_kind == "xp":
		lbl.text = "+%d XP ORB" % amount
		lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.75, 1.0))
	else:
		lbl.text = ItemData.format_tooltip(item_id, qty)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.94, 0.86, 1.0))
	_tooltip_lbl.add_child(lbl)
	_tooltip_lbl.position = Vector2(-42, -38)
	add_child(_tooltip_lbl)


func _process(delta: float) -> void:
	if _picked:
		return
	_age += delta

	# Bouncing drop physics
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

	var bob := sin(_age * 5.5) * 1.6
	_sprite.position = Vector2(0.0, -_z_height - 4.0 + bob)

	# Hover tooltip when mouse is near the dropped item
	var mouse_dist := global_position.distance_to(get_global_mouse_position())
	_tooltip_lbl.visible = (mouse_dist <= 16.0)

	# Magnetic pull toward Hero after short spawn settle (0.35s)
	if _age < 0.35:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var hero := players[0] as Node2D
	if hero == null or not is_instance_valid(hero):
		return
	var to_hero := hero.global_position - global_position
	var dist := to_hero.length()
	if dist <= PICKUP_RADIUS:
		_collect(hero)
	elif dist <= MAGNET_RADIUS:
		var pull_speed := lerpf(240.0, 75.0, dist / MAGNET_RADIUS)
		global_position += to_hero.normalized() * pull_speed * delta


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
			CombatVfx.spawn_popup(world, hero.global_position, "+%dC" % amount, Color(1.0, 0.9, 0.38, 1.0))
		elif drop_kind == "xp":
			if prog != null and prog.has_method("grant_rewards"):
				prog.grant_rewards(amount, 0, 0, 0, hero.global_position)
			SfxPlayer.play(self, "hover", 0.12, 2.0)
		else:
			if inv != null and inv.has_method("add_item"):
				inv.add_item(item_id, qty)
			SfxPlayer.play(self, "coin", 0.06, -1.0)
			var nm: String = ItemData.get_item(item_id).get("name", item_id)
			CombatVfx.spawn_popup(world, hero.global_position, "+%s" % nm, Color(0.65, 1.0, 0.82, 1.0))
	queue_free()
