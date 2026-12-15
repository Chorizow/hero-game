extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const RpgData = preload("res://scripts/data/rpg_data.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

@export var gold_reward: int = 55
@export var ore_reward: int = 2
@export var ember_reward: int = 1
@export var weapon_reward_id: String = ""
@export var interact_radius: float = 28.0

var is_opened: bool = false

@onready var _visual: Sprite2D = $Visual
@onready var _prompt: Label = $PromptLabel


func _ready() -> void:
	add_to_group("loot_chest")
	TextureLoader.ensure_texture(_visual, "res://assets/textures/chest_closed.png")
	UiTheme.apply_to_control(_prompt)
	WorldShadow.attach(self, 6.5, 2.8, 5.5)
	_prompt.visible = false


func _process(_delta: float) -> void:
	_prompt.visible = (not is_opened) and _is_hero_in_range()


func _unhandled_input(event: InputEvent) -> void:
	if not is_opened and event.is_action_pressed("interact") and _is_hero_in_range():
		_open_chest()
		get_viewport().set_input_as_handled()


func _open_chest() -> void:
	is_opened = true
	_prompt.visible = false
	TextureLoader.ensure_texture(_visual, "res://assets/textures/chest_open.png")
	SfxPlayer.play(self, "chest", 0.04)

	var world := get_parent()
	var pm: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	var hud: Node = world.get_node_or_null("Hud") if world != null else null
	if pm != null:
		pm.grant_rewards(25, 0 if inv != null else gold_reward, ore_reward, ember_reward, global_position)
		if weapon_reward_id != "" and not pm.owned_weapons.has(weapon_reward_id):
			pm.owned_weapons[weapon_reward_id] = 0
			pm.progression_changed.emit()
			var w: Dictionary = RpgData.get_weapon(weapon_reward_id)
			CombatVfx.spawn_popup(world, global_position + Vector2(0, -18), "FOUND: " + w["name"].to_upper() + "!", Color(1.0, 0.92, 0.42, 1.0))
			if hud != null and hud.has_method("show_toast"):
				hud.show_toast("FOUND WEAPON: " + w["name"].to_upper(), Color(1.0, 0.92, 0.42, 1.0))
	if inv != null and gold_reward > 0 and world != null:
		var drop_script := load("res://scripts/world/world_drop.gd")
		if drop_script != null:
			var c := Node2D.new()
			c.set_script(drop_script)
			c.drop_kind = "coin"
			c.item_id = "coin_silver"
			c.amount = gold_reward
			c.global_position = global_position + Vector2(0, 6)
			world.add_child(c)

	CombatVfx.spawn_ring(world, global_position, Color(1.0, 0.88, 0.38, 0.85), 6.0, 30.0, 0.28)
	CombatVfx.spawn_sparks(world, global_position, Vector2.UP, Color(1.0, 0.9, 0.42, 1.0), 10, 2.2, 22.0, 56.0)


func _is_hero_in_range() -> bool:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return false
	var hero := players[0] as Node2D
	return hero != null and global_position.distance_to(hero.global_position) <= interact_radius
