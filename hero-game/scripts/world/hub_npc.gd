extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const InteractFocus = preload("res://scripts/world/interact_focus.gd")

var npc_name: String = "Lyraen"
var npc_role: String = "firekeeper" # firekeeper, merchant, blacksmith, guildmaster
var role_title: String = "WAYKEEPER"
var texture_path: String = "res://assets/textures/npc_firekeeper.png"
var interact_radius: float = 38.0

var _sprite: Sprite2D = null
var _prompt: Label = null
var _name_lbl: Label = null
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("hub_npc")

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, texture_path)
	_sprite.position = Vector2(0, -6)
	add_child(_sprite)

	_name_lbl = Label.new()
	_name_lbl.text = "%s (%s)" % [npc_name.to_upper(), role_title]
	_name_lbl.position = Vector2(-56, -25)
	_name_lbl.size = Vector2(112, 10)
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_font_size_override("font_size", 5)
	_name_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 0.84, 0.94))
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_name_lbl)
	add_child(_name_lbl)

	_prompt = Label.new()
	_prompt.text = "[E] TALK"
	_prompt.position = Vector2(-34, -36)
	_prompt.size = Vector2(68, 10)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	_prompt.add_theme_font_size_override("font_size", 5)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45, 1.0))
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_prompt)
	add_child(_prompt)

	WorldShadow.attach(self, 6.5, 2.8, 5.5)


func can_interact() -> bool:
	return true


func get_interact_radius() -> float:
	return interact_radius


func interact() -> void:
	var root_scene: Node = get_tree().current_scene if get_tree() != null else get_parent()
	if root_scene == null:
		return
	var pbox: Node = root_scene.get_node_or_null("PortraitDialogBox")
	if pbox != null and pbox.has_method("open_for_npc"):
		SfxPlayer.play(self, "click", 0.03)
		pbox.open_for_npc(npc_name, npc_role, role_title, "partner" if npc_role == "partner" else "")
		return
	var dlg: Node = root_scene.get_node_or_null("NpcDialogMenu")
	if dlg != null and dlg.has_method("open_for_npc"):
		SfxPlayer.play(self, "click", 0.03)
		dlg.open_for_npc(npc_name, npc_role, role_title)


func _process(delta: float) -> void:
	_anim_t += delta * 2.8
	if _sprite != null:
		var breath := sin(_anim_t) * 0.03
		_sprite.scale = Vector2(1.0 - breath * 0.5, 1.0 + breath)
	if _prompt != null:
		_prompt.visible = InteractFocus.is_focused_target(self)
