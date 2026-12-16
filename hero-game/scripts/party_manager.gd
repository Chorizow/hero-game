extends Node
class_name PartyManager

signal party_updated
signal command_mode_changed(mode_label: String)

const CompanionScene = preload("res://scenes/entities/companion.tscn")
const VocationData = preload("res://scripts/data/vocation_data.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

# 4-Party System: Hero + up to 3 Hired Guild Adventurers
const MAX_COMPANIONS: int = 3

var hired_adventurer_indices: Array[int] = []
var hired_adventurer_idx: int = -1 # Legacy primary slot mirror for compatibility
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
	elif event.is_action_pressed("command_toggle"):
		set_party_command((command_mode + 1) % 3)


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
		var prefix: String = "PARTY: " if active_companions.size() > 1 else "ALLY: "
		CombatVfx.spawn_popup(get_parent(), hero.global_position, prefix + get_command_label(), Color(0.62, 0.98, 0.86, 1.0))


func has_hired_adventurer() -> bool:
	return not hired_adventurer_indices.is_empty()


func is_adventurer_hired(roster_idx: int) -> bool:
	return hired_adventurer_indices.has(roster_idx)


func get_party_count() -> int:
	return 1 + hired_adventurer_indices.size()


func can_hire_more() -> bool:
	return hired_adventurer_indices.size() < MAX_COMPANIONS


func get_hired_label() -> String:
	if hired_adventurer_indices.is_empty():
		return "SOLO (1/4)"
	var names: Array[String] = []
	for idx in hired_adventurer_indices:
		if idx >= 0 and idx < VocationData.NPC_ROSTER.size():
			names.append(String(VocationData.NPC_ROSTER[idx]["name"]).to_upper())
	return "%d/4 · %s" % [get_party_count(), ", ".join(names)]


func _sync_legacy_index() -> void:
	hired_adventurer_idx = hired_adventurer_indices[0] if not hired_adventurer_indices.is_empty() else -1


func set_hired_indices(indices: Array) -> void:
	hired_adventurer_indices.clear()
	for raw in indices:
		var idx: int = int(raw)
		if idx >= 0 and idx < VocationData.NPC_ROSTER.size() and not hired_adventurer_indices.has(idx):
			hired_adventurer_indices.append(idx)
			if hired_adventurer_indices.size() >= MAX_COMPANIONS:
				break
	_sync_legacy_index()


func hire_adventurer(roster_idx: int) -> bool:
	if roster_idx < 0 or roster_idx >= VocationData.NPC_ROSTER.size():
		return false
	if hired_adventurer_indices.has(roster_idx):
		return false
	if hired_adventurer_indices.size() >= MAX_COMPANIONS:
		return false
	hired_adventurer_indices.append(roster_idx)
	_sync_legacy_index()
	rebuild_party()
	return true


func dismiss_adventurer(roster_idx: int = -1) -> void:
	if roster_idx < 0:
		hired_adventurer_indices.clear()
	else:
		hired_adventurer_indices.erase(roster_idx)
	_sync_legacy_index()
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

	# Sync if legacy field was set directly without array
	if hired_adventurer_indices.is_empty() and hired_adventurer_idx >= 0 and hired_adventurer_idx < VocationData.NPC_ROSTER.size():
		hired_adventurer_indices.append(hired_adventurer_idx)

	for slot_i in range(hired_adventurer_indices.size()):
		var r_idx: int = hired_adventurer_indices[slot_i]
		if r_idx < 0 or r_idx >= VocationData.NPC_ROSTER.size():
			continue
		var npc: Dictionary = VocationData.NPC_ROSTER[r_idx]
		var comp := _spawn_companion(arena, slot_i, String(npc["name"]), String(npc["vocation"]), false, base_pos)
		active_companions.append(comp)

	command_mode_changed.emit(get_command_label())
	party_updated.emit()


func _spawn_companion(arena: Node, slot_idx: int, p_name: String, p_vocation: String, p_permanent: bool, base_pos: Vector2) -> Node:
	var comp := CompanionScene.instantiate()
	var cfg: Dictionary = VocationData.get_vocation(p_vocation)
	var form_off: Vector2 = cfg.get("formation_offset", Vector2(24.0, 10.0)) as Vector2
	var spawn_pos: Vector2 = base_pos + form_off + Vector2(0.0, float(slot_idx) * 4.0)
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
