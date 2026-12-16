extends Node2D

# Interactive Haven Hamlet NPCs (Lyraen, Borrak, Maren, Vex, Elder Aldric).
# - World nameplates are HIDDEN by default so the hub stays clean and uncluttered.
# - Hovering the mouse cursor over an NPC highlights them with a crisp 1px white pixel outline.
# - Pressing [E] nearby opens their dialogue (without pausing the background world).

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")
const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

const OUTLINE_SHADER_CODE: String = """
shader_type canvas_item;
uniform float outline_enabled = 0.0;
uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (outline_enabled > 0.5 && c.a < 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float a = 0.0;
		a = max(a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		a = max(a, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		if (a > 0.5) {
			COLOR = outline_color;
		} else {
			COLOR = c;
		}
	} else {
		COLOR = c;
	}
}
"""

static var _outline_shader: Shader = null

var npc_name: String = "NPC"
var npc_role: String = "firekeeper"
var role_title: String = "" # "firekeeper", "blacksmith", "merchant", "guildmaster", "elder"
var texture_path: String = "res://assets/textures/npc_firekeeper.png"
var interact_radius: float = 48.0

var _sprite: Sprite2D = null
var _shader_mat: ShaderMaterial = null
var _prompt: Control = null
var _hero: Node2D = null
var _bob_t: float = 0.0
var _hovered: bool = false


func _ready() -> void:
	add_to_group("interactable")
	_bob_t = randf() * TAU

	var shadow := Node2D.new()
	shadow.z_index = -1
	shadow.draw.connect(func() -> void:
		PixelDraw.draw_pixel_ellipse(shadow, Vector2(0, 7), 8.0, 3.5, Color(0, 0, 0, 0.34), 2.0)
	)
	add_child(shadow)
	shadow.queue_redraw()

	_sprite = Sprite2D.new()
	_sprite.texture = TextureLoader.load_tex(texture_path)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0, -6)
	if _outline_shader == null:
		_outline_shader = Shader.new()
		_outline_shader.code = OUTLINE_SHADER_CODE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = _outline_shader
	_shader_mat.set_shader_parameter("outline_enabled", 0.0)
	_shader_mat.set_shader_parameter("outline_color", Color(1.0, 1.0, 1.0, 1.0))
	_sprite.material = _shader_mat
	add_child(_sprite)

	# Keep world clean: no permanent nameplate above head; only show compact [E] TALK prompt when Hero is close
	var prompt_tag: Dictionary = UiTheme.create_world_tag(self, "[E] TALK", -26.0, Color(1.0, 0.94, 0.56, 1.0), true, 48)
	_prompt = prompt_tag["root"] as Control
	_prompt.visible = false


func _role_title() -> String:
	if role_title != "":
		return role_title
	match npc_role:
		"firekeeper":
			return "WAYKEEPER"
		"blacksmith":
			return "BLACKSMITH"
		"merchant":
			return "MERCHANT"
		"guildmaster":
			return "GUILDMASTER"
		"elder":
			return "HAVEN GUIDE"
		_:
			return "VILLAGER"


func _npc_id_key() -> String:
	match npc_role:
		"firekeeper":
			return "lyraen"
		"blacksmith":
			return "borrak"
		"merchant":
			return "maren"
		"guildmaster":
			return "vex"
		"elder", "guide":
			return "aldric"
		_:
			return npc_name.to_lower()


func _process(delta: float) -> void:
	_bob_t += delta * 2.5
	if _sprite != null:
		_sprite.position.y = -6.0 + sin(_bob_t) * 0.8

	# White 1px border outline when mouse cursor hovers over the NPC
	var mouse_world: Vector2 = get_global_mouse_position()
	var d_mouse: Vector2 = mouse_world - (global_position + Vector2(0.0, -6.0))
	var is_now_hovered: bool = absf(d_mouse.x) <= 13.0 and absf(d_mouse.y) <= 15.0
	if is_now_hovered != _hovered:
		_hovered = is_now_hovered
		if _shader_mat != null:
			_shader_mat.set_shader_parameter("outline_enabled", 1.0 if _hovered else 0.0)

	if _hero == null or not is_instance_valid(_hero):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_hero = players[0] as Node2D
	if _hero != null and is_instance_valid(_hero):
		if _sprite != null:
			_sprite.flip_h = _hero.global_position.x < global_position.x
		var best := InteractFocus.get_best_interactable(get_tree(), _hero)
		_prompt.visible = (best == self)


func get_interact_radius() -> float:
	return interact_radius


func can_interact() -> bool:
	return true


func _find_world_node(node_name: String) -> Node:
	var cur: Node = get_parent()
	while cur != null:
		var found: Node = cur.get_node_or_null(node_name)
		if found != null:
			return found
		cur = cur.get_parent()
	var cs: Node = get_tree().current_scene
	if cs != null:
		return cs.get_node_or_null(node_name)
	return null


func interact() -> void:
	SfxPlayer.play(self, "click", 0.04)
	var pbox: Node = _find_world_node("PortraitDialogBox")
	if pbox != null and pbox.has_method("open_npc_conversation"):
		pbox.open_npc_conversation(_npc_id_key(), npc_name, npc_role, _role_title(), texture_path)
		return
	var dialog: Node = _find_world_node("NpcDialogMenu")
	if dialog != null and dialog.has_method("open_for_npc"):
		dialog.open_for_npc(npc_name, npc_role, _role_title())
