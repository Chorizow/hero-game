extends Node
class_name WaveManager

signal wave_changed(wave_num: int, remaining_enemies: int)

const MarauderScene = preload("res://scenes/entities/enemy.tscn")
const ArcherScene = preload("res://scenes/entities/enemy_archer.tscn")
const ChargerScene = preload("res://scenes/entities/enemy_charger.tscn")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

@export var intermission_delay: float = 2.2

const SPAWN_POINTS: Array[Vector2] = [
	Vector2(105, -45),
	Vector2(105, 45),
	Vector2(-105, -55),
	Vector2(145, 0),
]

var current_wave: int = 0
var _alive_enemies: int = 0
var _spawning_next: bool = false


func _ready() -> void:
	call_deferred("_start_next_wave")


func _start_next_wave() -> void:
	_spawning_next = false
	current_wave += 1
	var roster := _get_wave_roster(current_wave)
	_alive_enemies = roster.size()
	wave_changed.emit(current_wave, _alive_enemies)

	var arena := get_parent()
	if arena == null:
		return

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		CombatVfx.spawn_popup(arena, players[0].global_position, "WAVE %d" % current_wave, Color(1.0, 0.9, 0.45, 1.0))

	for i in range(roster.size()):
		var entry: Dictionary = roster[i]
		var scene: PackedScene = entry["scene"]
		var enemy := scene.instantiate()
		enemy.global_position = SPAWN_POINTS[i % SPAWN_POINTS.size()]
		arena.add_child(enemy)
		var hc := enemy.get_node_or_null("HealthComponent")
		if hc != null and hc.has_signal("died"):
			hc.died.connect(_on_enemy_died.bind(enemy, entry["xp"], entry["gold"], entry["ore_chance"], entry["ember_chance"]))


func _get_wave_roster(wave: int) -> Array[Dictionary]:
	var marauder := {"scene": MarauderScene, "xp": 35, "gold": 18, "ore_chance": 0.6, "ember_chance": 0.15}
	var archer := {"scene": ArcherScene, "xp": 40, "gold": 22, "ore_chance": 0.25, "ember_chance": 0.5}
	var charger := {"scene": ChargerScene, "xp": 65, "gold": 36, "ore_chance": 0.85, "ember_chance": 0.6}
	match wave:
		1:
			return [marauder]
		2:
			return [marauder, archer]
		3:
			return [charger, archer]
		_:
			return [charger, marauder, archer]


func _on_enemy_died(enemy: Node2D, xp_reward: int, gold_reward: int, ore_chance: float, ember_chance: float) -> void:
	var arena := get_parent()
	var pm: Node = arena.get_node_or_null("ProgressionManager") if arena != null else null
	if pm != null and pm.has_method("grant_rewards"):
		var ore := 1 if randf() <= ore_chance else 0
		var ember := 1 if randf() <= ember_chance else 0
		var pos := enemy.global_position if is_instance_valid(enemy) else Vector2.ZERO
		pm.grant_rewards(xp_reward, gold_reward, ore, ember, pos)

	_alive_enemies = maxi(0, _alive_enemies - 1)
	wave_changed.emit(current_wave, _alive_enemies)
	if _alive_enemies == 0 and not _spawning_next:
		_spawning_next = true
		_heal_party_between_waves()
		if pm != null and pm.has_method("grant_rewards"):
			var players := get_tree().get_nodes_in_group("player")
			var hero_pos := (players[0] as Node2D).global_position if not players.is_empty() else Vector2.ZERO
			pm.grant_rewards(50, 35, 1, 0, hero_pos + Vector2(0, -14))
		await get_tree().create_timer(intermission_delay).timeout
		_start_next_wave()


func _heal_party_between_waves() -> void:
	for member in get_tree().get_nodes_in_group("party"):
		var hc := member.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("heal") and not hc.is_dead():
			hc.heal(20)
