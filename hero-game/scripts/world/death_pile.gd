extends Node2D

const PixelDraw = preload("res://scripts/vfx/pixel_draw.gd")

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var dropped_xp: int = 0
var dropped_coins: int = 0
var _pulse: float = 0.0
var _label: Label = null


func _ready() -> void:
	add_to_group("death_pile")
	_label = Label.new()
	_label.text = "[E] RECOVER SOULS"
	_label.position = Vector2(-46, -24)
	_label.add_theme_font_size_override("font_size", 5)
	_label.add_theme_color_override("font_color", Color(0.65, 1.0, 0.82, 1.0))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_to_control(_label)
	add_child(_label)


func _process(delta: float) -> void:
	_pulse += delta * 4.5
	queue_redraw()
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var hero := players[0] as Node2D
	if hero == null or not is_instance_valid(hero):
		return
	var d := global_position.distance_to(hero.global_position)
	_label.visible = (d <= 44.0)
	if d <= 18.0:
		_recover(hero)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _label != null and _label.visible:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_recover(players[0] as Node2D)


func _recover(hero: Node2D) -> void:
	var world := hero.get_parent()
	if world != null:
		var inv := world.get_node_or_null("InventoryManager")
		var prog := world.get_node_or_null("ProgressionManager")
		if inv != null and dropped_coins > 0 and inv.has_method("add_coins"):
			inv.add_coins(dropped_coins)
		if prog != null:
			if dropped_xp > 0 and "xp" in prog:
				prog.xp += dropped_xp
			if dropped_coins > 0 and "gold" in prog:
				prog.gold += dropped_coins
			if prog.has_signal("progression_changed"):
				prog.progression_changed.emit()
		if inv != null and "active_death_pile" in inv and inv.active_death_pile == self:
			inv.active_death_pile = null
		SfxPlayer.play(self, "quest", 0.04)
		CombatVfx.spawn_ring(world, global_position, Color(0.7, 1.75, 1.2, 1.0), 6.0, 34.0, 0.3)
		CombatVfx.spawn_popup(world, hero.global_position, "RECOVERED %d XP / %dC!" % [dropped_xp, dropped_coins], Color(0.55, 1.0, 0.78, 1.0))
	queue_free()


func _draw() -> void:
	var r := 6.0 + sin(_pulse) * 1.5
	PixelDraw.draw_pixel_diamond(self, Vector2(0, -4), r + 3.0, Color(0.45, 1.4, 0.95, 0.28), 2.0)
	PixelDraw.draw_pixel_diamond(self, Vector2(0, -4), r * 0.7, Color(0.85, 1.85, 1.25, 0.95), 2.0)
	draw_rect(Rect2(Vector2(3, 0), Vector2(4, 4)), Color(1.65, 1.38, 0.42, 0.95))
	PixelDraw.draw_pixel_ring(self, Vector2(0, -4), r + 2.0, Color(1.4, 1.75, 1.1, 0.85), 2.0)
