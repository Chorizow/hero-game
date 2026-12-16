extends Node2D

# Starter Weapon Pedestal beside Haven's North Expedition Gate.
# Lets the player pick a Sword (+ Kite Shield), Bow, or Staff before entering a run.

const ItemData = preload("res://scripts/data/item_data.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")

@export var weapon_id: String = "iron_longsword"
@export var offhand_id: String = ""
@export var display_label: String = "SWORD"
@export var accent_color: Color = Color(0.95, 0.85, 0.52, 1.0)
@export var interact_radius: float = 34.0

var _icon_sprite: Sprite2D = null
var _prompt: Control = null
var _bob_t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("weapon_pedestal")
	y_sort_enabled = false
	z_index = 0

	var cfg: Dictionary = ItemData.get_item(weapon_id)
	var icon_path: String = String(cfg.get("icon", "res://assets/textures/items/wpn_sword.png"))
	_icon_sprite = Sprite2D.new()
	_icon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon_sprite.texture = TextureLoader.load_tex(icon_path)
	_icon_sprite.position = Vector2(0.0, -13.0)
	_icon_sprite.z_index = 2
	add_child(_icon_sprite)

	UiTheme.create_world_tag(self, display_label, -26.0, accent_color, false, 45)
	var ptag: Dictionary = UiTheme.create_world_tag(self, "[E] EQUIP %s" % display_label, -38.0, Color(1.0, 0.94, 0.52, 1.0), true, 48)
	_prompt = ptag["root"] as Control
	_prompt.visible = false

	WorldShadow.attach(self, 7.0, 3.0, 3.0)


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	var world := get_parent()
	if world == null:
		return
	var inv: Node = world.get_node_or_null("InventoryManager")
	var hero: Node2D = world.get_node_or_null("Hero") as Node2D
	if inv == null or hero == null:
		return

	inv.hero_equip["weapon"] = {"id": weapon_id, "qty": 1}
	if offhand_id != "":
		inv.hero_equip["offhand"] = {"id": offhand_id, "qty": 1}
	else:
		inv.hero_equip["offhand"] = {}
	inv.enforce_two_handed_rule(true)
	inv.inventory_changed.emit()

	if hero.has_method("apply_equipment_from_inventory"):
		hero.apply_equipment_from_inventory(inv)

	SfxPlayer.play(self, "parry", 0.05)
	CombatVfx.spawn_ring(world, global_position + Vector2(0.0, -8.0), accent_color, 5.0, 26.0, 0.24)
	CombatVfx.spawn_popup(world, hero.global_position + Vector2(0.0, -12.0), "EQUIPPED %s!" % display_label, accent_color)
	var hud := world.get_node_or_null("Hud")
	if hud != null and hud.has_method("show_toast"):
		hud.show_toast("CLAIMED %s" % display_label, accent_color)


func _process(delta: float) -> void:
	_bob_t += delta * 3.4
	if _icon_sprite != null:
		_icon_sprite.position.y = -13.0 + sin(_bob_t) * 1.8
	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)
	queue_redraw()


func _draw() -> void:
	# Compact 16-bit carved stone pedestal with dark 1px outline & brass trim
	var ink := Color(0.07, 0.06, 0.08, 1.0)
	var stone_dark := Color(0.24, 0.23, 0.27, 1.0)
	var stone_mid := Color(0.38, 0.37, 0.42, 1.0)
	var stone_hi := Color(0.54, 0.53, 0.58, 1.0)

	# Base block
	draw_rect(Rect2(-9.0, -3.0, 18.0, 7.0), ink)
	draw_rect(Rect2(-8.0, -2.0, 16.0, 5.0), stone_dark)
	draw_rect(Rect2(-7.0, -2.0, 14.0, 2.0), stone_mid)

	# Pillar column
	draw_rect(Rect2(-6.0, -9.0, 12.0, 7.0), ink)
	draw_rect(Rect2(-5.0, -8.0, 10.0, 6.0), stone_mid)
	draw_rect(Rect2(-4.0, -8.0, 3.0, 5.0), stone_hi)

	# Glowing rune strip
	var glow_a: float = 0.55 + 0.35 * sin(_bob_t * 1.3)
	draw_rect(Rect2(-4.0, -6.0, 8.0, 2.0), Color(accent_color.r, accent_color.g, accent_color.b, glow_a))
