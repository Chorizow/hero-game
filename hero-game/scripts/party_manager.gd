extends Node
class_name PartyManager

signal party_updated
signal command_mode_changed(mode_label: String)

const CompanionScene = preload("res://scenes/entities/companion.tscn")
const VocationData = preload("res://scripts/data/vocation_data.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

var permanent_name: String = "Aegis"
var permanent_vocation: String = "fighter"

# Indices into VocationData.NPC_ROSTER, or -1 for Empty slot
var npc_slot_indices: Array[int] = [0, 1]

var command_mode: int = 0 # 0=GO, 1=COME, 2=HELP
var active_companions: Array[Node] = []


func _ready() -> void:
	call_deferred("rebuild_party")


func _unhandled_input(event: InputEvent) -> void:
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
	if hero != null:
		CombatVfx.spawn_popup(get_parent(), hero.global_position, "PARTY: " + get_command_label(), Color(0.62, 0.98, 0.86, 1.0))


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

	# Slot 0: Permanent Custom Companion
	var main_comp := _spawn_companion(arena, 0, permanent_name, permanent_vocation, true, base_pos)
	active_companions.append(main_comp)

	# Slots 1 & 2: Recruitable NPC Companions
	for i in range(2):
		var roster_idx := npc_slot_indices[i]
		if roster_idx >= 0 and roster_idx < VocationData.NPC_ROSTER.size():
			var npc: Dictionary = VocationData.NPC_ROSTER[roster_idx]
			var comp := _spawn_companion(arena, i + 1, npc["name"], npc["vocation"], false, base_pos)
			active_companions.append(comp)

	command_mode_changed.emit(get_command_label())
	party_updated.emit()


func _spawn_companion(arena: Node, slot_idx: int, p_name: String, p_vocation: String, p_permanent: bool, base_pos: Vector2) -> Node:
	var comp := CompanionScene.instantiate()
	var cfg: Dictionary = VocationData.get_vocation(p_vocation)
	comp.global_position = base_pos + cfg["formation_offset"] + Vector2(0.0, float(slot_idx) * 6.0)
	comp.configure(slot_idx, p_name, p_vocation, p_permanent)
	arena.add_child(comp)
	comp.set_command_mode(command_mode)
	return comp


func cycle_permanent_vocation() -> String:
	var idx := VocationData.VOCATION_ORDER.find(permanent_vocation)
	idx = (idx + 1) % VocationData.VOCATION_ORDER.size()
	permanent_vocation = VocationData.VOCATION_ORDER[idx]
	rebuild_party()
	return VocationData.get_vocation(permanent_vocation)["title"]


func cycle_npc_slot(npc_slot: int) -> String:
	if npc_slot < 0 or npc_slot >= npc_slot_indices.size():
		return "Empty"
	var other_slot := 1 - npc_slot
	var other_idx := npc_slot_indices[other_slot]
	var total := VocationData.NPC_ROSTER.size()
	var cur := npc_slot_indices[npc_slot]

	# Cycle through roster indices and -1 (Empty), skipping duplicates in the other slot
	for _step in range(total + 2):
		cur += 1
		if cur >= total:
			cur = -1
		if cur == -1 or cur != other_idx:
			break

	npc_slot_indices[npc_slot] = cur
	rebuild_party()
	return get_npc_slot_label(npc_slot)


func get_npc_slot_label(npc_slot: int) -> String:
	var idx := npc_slot_indices[npc_slot]
	if idx < 0 or idx >= VocationData.NPC_ROSTER.size():
		return "Empty"
	var npc: Dictionary = VocationData.NPC_ROSTER[idx]
	var title: String = VocationData.get_vocation(npc["vocation"])["title"]
	return "%s (%s)" % [npc["name"], title]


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
