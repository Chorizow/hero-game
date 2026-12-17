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
const QuestMarkerScript = preload("res://scripts/vfx/quest_marker.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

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
const NPC_IDLE_SEQ: Array[int] = [0, 1, 2, 1, 0, 3]

var npc_name: String = "NPC"
var npc_role: String = "firekeeper"
var role_title: String = "" # "firekeeper", "blacksmith", "merchant", "guildmaster", "elder"
var texture_path: String = "res://assets/textures/npc_firekeeper.png"
var interact_radius: float = 48.0

var _sprite: Sprite2D = null
var _shader_mat: ShaderMaterial = null
var _prompt: Control = null
var _marker: Node2D = null
var _talked_once: bool = false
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
	var sheet_path: String = texture_path.replace(".png", "_sheet.png")
	var sheet_tex: Texture2D = TextureLoader.load_tex(sheet_path)
	if sheet_tex != null and sheet_tex.get_width() >= sheet_tex.get_height() * 3:
		_sprite.texture = sheet_tex
		_sprite.hframes = 4
		_sprite.vframes = 1
		_sprite.frame = 0
	else:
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

	if not _is_in_dungeon_room():
		_talked_once = _was_hub_npc_talked()

	# Discovery (!) marker: first-time in Haven hub (or when something new is available), always active in dungeon rooms
	_marker = Node2D.new()
	_marker.set_script(QuestMarkerScript)
	_marker.position = Vector2(0.0, -14.0)
	add_child(_marker)

	# Uniform E keyboard keycap prompt when Hero is close
	_prompt = UiTheme.create_keycap_prompt(self, -34.0, "E", 48)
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
	var lower_name: String = npc_name.to_lower().strip_edges()
	if lower_name in ["orin", "tamsin", "bramwell", "sera", "doran"]:
		return lower_name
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
			return lower_name


func _process(delta: float) -> void:
	_bob_t += delta * 2.4
	if _sprite != null:
		if _sprite.hframes == 4:
			var seq_idx: int = int(floor(_bob_t * 0.85)) % NPC_IDLE_SEQ.size()
			_sprite.frame = NPC_IDLE_SEQ[seq_idx]
		var breath: float = sin(_bob_t) * 0.024
		_sprite.position.y = -6.0 + sin(_bob_t) * 0.65
		_sprite.scale = Vector2(1.0 - breath * 0.45, 1.0 + breath)
		_sprite.rotation = sin(_bob_t * 0.65) * 0.018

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
	if _marker != null:
		var show_marker: bool = (not _talked_once) or _has_hub_new_notice()
		_marker.visible = show_marker and (_prompt == null or not _prompt.visible)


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


func _is_in_dungeon_room() -> bool:
	var p: Node = get_parent()
	return p != null and p.name == "DungeonActors"


func _was_hub_npc_talked() -> bool:
	var key: String = "npc_" + _npc_id_key()
	if SaveManager.is_hub_discovered(key):
		return true
	var rels_v: Variant = SaveManager.current_data.get("relationships", {})
	if typeof(rels_v) == TYPE_DICTIONARY:
		var entry_v: Variant = (rels_v as Dictionary).get(_npc_id_key(), {})
		if typeof(entry_v) == TYPE_DICTIONARY and int((entry_v as Dictionary).get("talked", 0)) > 0:
			return true
	return false


func _has_hub_new_notice() -> bool:
	if _is_in_dungeon_room():
		return false
	if npc_role == "firekeeper":
		var prog: Node = _find_world_node("ProgressionManager")
		if prog != null:
			var sp: int = int(prog.stat_points) if "stat_points" in prog else 0
			var skp: int = int(prog.skill_points) if "skill_points" in prog else 0
			if sp > 0 or skp > 0:
				return true
	elif npc_role == "guildmaster":
		var qm: Node = _find_world_node("QuestManager")
		if qm != null and qm.has_method("has_ready_quests") and bool(qm.call("has_ready_quests")):
			return true
	return false


func interact() -> void:
	_talked_once = true
	if not _is_in_dungeon_room():
		SaveManager.mark_hub_discovered("npc_" + _npc_id_key())
	if _marker != null:
		_marker.visible = false
	SfxPlayer.play(self, "click", 0.04)
	var pbox: Node = _find_world_node("PortraitDialogBox")
	if pbox != null and pbox.has_method("open_for_npc"):
		pbox.call("open_for_npc", npc_name, npc_role, _role_title(), _npc_id_key())
		return
	var dialog: Node = _find_world_node("NpcDialogMenu")
	if dialog != null and dialog.has_method("open_for_npc"):
		dialog.call("open_for_npc", npc_name, npc_role, _role_title())
