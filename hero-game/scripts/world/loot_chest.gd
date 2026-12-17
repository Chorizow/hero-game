extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")

const RARE_GEAR_POOL: Array[String] = [
	"claymore_greatsword",
	"twin_fang_blades",
	"shadow_daggers",
	"astral_staff",
	"yew_longbow",
	"runed_longsword",
	"runed_greatsword",
	"runed_dual_swords",
	"runed_daggers",
	"runed_staff",
	"runed_longbow",
	"ironclad_helm",
	"ironclad_cuirass",
	"shadowstep_hood",
	"shadowstep_jerkin",
	"emberweave_crown",
	"emberweave_mantle",
]

@export var gold_reward: int = 55
@export var ore_reward: int = 2
@export var ember_reward: int = 1
@export var weapon_reward_id: String = ""
@export var gear_drop_chance: float = 0.28
@export var interact_radius: float = 30.0

var is_opened: bool = false
var _prompt_key: Control = null

@onready var _visual: Sprite2D = $Visual
@onready var _prompt: Label = $PromptLabel


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("loot_chest")
	TextureLoader.ensure_texture(_visual, "res://assets/textures/chest_closed.png")
	_visual.position = Vector2(0.0, -10.0)
	WorldShadow.attach(self, 13.0, 4.8, 2.0)
	if _prompt != null:
		_prompt.visible = false
	_prompt_key = UiTheme.create_keycap_prompt(self, -24.0, "E", 48)
	_prompt_key.visible = false


func can_interact() -> bool:
	return not is_opened


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	if not is_opened:
		_open_chest()


func _process(_delta: float) -> void:
	if _prompt != null:
		_prompt.visible = false
	if _prompt_key != null:
		_prompt_key.visible = (not is_opened) and InteractFocus.is_focused_target(self)


func _open_chest() -> void:
	is_opened = true
	if _prompt_key != null:
		_prompt_key.visible = false
	TextureLoader.ensure_texture(_visual, "res://assets/textures/chest_open.png")
	SfxPlayer.play(self, "chest", 0.04)

	var spawn_parent := get_parent()
	var player := get_tree().get_first_node_in_group("player")
	var world: Node = player.get_parent() if (player != null and is_instance_valid(player)) else spawn_parent
	var pm: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	var inv: Node = world.get_node_or_null("InventoryManager") if world != null else null
	if pm != null:
		pm.grant_rewards(25, 0 if inv != null else gold_reward, ore_reward, ember_reward, global_position)

	var drop_script := load("res://scripts/world/world_drop.gd")
	if spawn_parent != null and drop_script != null:
		if gold_reward > 0:
			var c = Node2D.new()
			c.set_script(drop_script)
			c.drop_kind = "coin"
			c.item_id = "coin_silver"
			c.amount = gold_reward
			c.global_position = global_position + Vector2(0.0, 6.0)
			spawn_parent.add_child(c)

		# Rare Ground-Swap gear drop (far less common; pops physically onto the floor!)
		var gear_to_drop: String = weapon_reward_id
		if gear_to_drop == "" and randf() <= gear_drop_chance:
			gear_to_drop = RARE_GEAR_POOL[randi() % RARE_GEAR_POOL.size()]
		if gear_to_drop != "":
			var g = Node2D.new()
			g.set_script(drop_script)
			g.drop_kind = "item"
			g.item_id = gear_to_drop
			g.qty = 1
			g.global_position = global_position + Vector2(0.0, 12.0)
			spawn_parent.add_child(g)

	CombatVfx.spawn_ring(spawn_parent, global_position, Color(1.0, 0.88, 0.38, 0.85), 6.0, 30.0, 0.28)
	CombatVfx.spawn_sparks(spawn_parent, global_position, Vector2.UP, Color(1.0, 0.9, 0.42, 1.0), 10, 2.2, 22.0, 56.0)
