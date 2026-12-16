extends Node
class_name PartyManager

signal party_updated
signal command_mode_changed(mode_label: String)

const CompanionScene = preload("res://scenes/entities/companion.tscn")
const VocationData = preload("res://scripts/data/vocation_data.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

# Duo Party Only: Hero + 0 or 1 Hired Guild Adventurer (-1 = Solo)
var hired_adventurer_idx: int = -1
var command_mode: int = 0 # 0=GO, 1=COME, 2=HELP
var active_companions: Array[Node] = []


func _ready() -> void:
	call_deferred("rebuild_party")


func _unhandled_input(event: InputEvent) -> void:
	if active_companions.is_empty():
		return
	if event.is_action_pressed("cmd_go"):
		set_party_command(0)
	elif event.is_action_pressed("cmd_come"):
		set_party_command(1)
	elif event.is_action_pressed("cmd_help"):
		set_party_command(2)


func get_command_label() -> String:
	match command_mode:
		0:
			return "GO"
		1:
			return "COME"
		2:
			return "HELP"
	return "GO"


func set_party_command(mode: int) -> void:
	command_mode = mode
	for comp in active_companions:
		if is_instance_valid(comp) and comp.has_method("set_command_mode"):
			comp.set_command_mode(mode)
	command_mode_changed.emit(get_command_label())
	var hero := _find_hero()
	if hero != null and not active_companions.is_empty():
		CombatVfx.spawn_popup(get_parent(), hero.global_position, "ALLY: " + get_command_label(), Color(0.62, 0.98, 0.86, 1.0))


func has_hired_adventurer() -> bool:
	return hired_adventurer_idx >= 0 and hired_adventurer_idx < VocationData.NPC_ROSTER.size()


func get_hired_label() -> String:
	if not has_hired_adventurer():
		return "SOLO"
	var npc: Dictionary = VocationData.NPC_ROSTER[hired_adventurer_idx]
	return "%s (%s)" % [String(npc["name"]).to_upper(), String(npc.get("role", "ALLY"))]


func hire_adventurer(roster_idx: int) -> void:
	if roster_idx < 0 or roster_idx >= VocationData.NPC_ROSTER.size():
		return
	hired_adventurer_idx = roster_idx
	rebuild_party()


func dismiss_adventurer() -> void:
	hired_adventurer_idx = -1
	rebuild_party()


func rebuild_party() -> void:
	var arena := get_parent()
	if arena == null:
		return

	for comp in active_companions:
		if is_instance_valid(comp):
			comp.queue_free()
	active_companions.clear()

	var hero := _find_hero()
	var base_pos := hero.global_position if hero != null else Vector2.ZERO

	if has_hired_adventurer():
		var npc: Dictionary = VocationData.NPC_ROSTER[hired_adventurer_idx]
		var comp := _spawn_companion(arena, 0, String(npc["name"]), String(npc["vocation"]), false, base_pos)
		active_companions.append(comp)

	command_mode_changed.emit(get_command_label())
	party_updated.emit()


func _spawn_companion(arena: Node, slot_idx: int, p_name: String, p_vocation: String, p_permanent: bool, base_pos: Vector2) -> Node:
	var comp := CompanionScene.instantiate()
	var spawn_pos: Vector2 = base_pos + Vector2(26.0, 10.0)
	comp.global_position = spawn_pos
	comp.visible = true
	comp.z_index = 0
	comp.configure(slot_idx, p_name, p_vocation, p_permanent)
	arena.add_child(comp)
	if comp.has_method("reset_physics_interpolation"):
		comp.reset_physics_interpolation()
	comp.set_command_mode(command_mode)
	CombatVfx.spawn_ring(arena, spawn_pos, Color(0.46, 0.96, 0.72, 0.90), 8.0, 34.0, 0.28)
	CombatVfx.spawn_popup(arena, spawn_pos + Vector2(0.0, -14.0), "%s JOINED!" % p_name.to_upper(), Color(0.55, 1.0, 0.78, 1.0))
	return comp


func rest_party() -> void:
	var hero := _find_hero()
	if hero != null:
		var hc := hero.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("reset_health"):
			hc.reset_health()
		if hero.has_method("refill_flasks"):
			hero.refill_flasks()
		if hero.has_method("refill_mana"):
			hero.refill_mana()
		CombatVfx.spawn_ring(get_parent(), hero.global_position, Color(1.0, 0.85, 0.35, 0.85), 8.0, 38.0, 0.32)
		CombatVfx.spawn_popup(get_parent(), hero.global_position, "RESTED!", Color(1.0, 0.88, 0.38, 1.0))

	for comp in active_companions:
		if is_instance_valid(comp) and comp.has_method("force_full_restore"):
			comp.force_full_restore()

	party_updated.emit()


func _find_hero() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as Node2D
