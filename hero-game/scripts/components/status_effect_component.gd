extends Node2D

# StatusEffectComponent — manages combat debuffs/buffs with overhead pixel badges:
# - "miasma_poison": 4 dmg/sec DoT (violet-green)
# - "rooted": immobilizes movement (emerald-brown vines)
# - "scorched": 5 dmg/sec DoT (ember orange)
# - "vulnerable": +25% incoming damage (crimson)

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")

const EFFECT_COLORS: Dictionary = {
	"miasma_poison": Color(0.62, 0.25, 0.92, 1.0),
	"rooted": Color(0.32, 0.82, 0.36, 1.0),
	"scorched": Color(1.0, 0.45, 0.16, 1.0),
	"vulnerable": Color(1.0, 0.22, 0.28, 1.0),
}

const EFFECT_LABELS: Dictionary = {
	"miasma_poison": "MIASMA",
	"rooted": "ROOTED",
	"scorched": "SCORCHED",
	"vulnerable": "VULNERABLE",
}

var effects: Dictionary = {} # effect_id -> remaining_seconds
var _dot_tick_timer: float = 0.0
var _anim_t: float = 0.0


static func attach_or_get(actor: Node2D) -> Node:
	if actor == null or not is_instance_valid(actor):
		return null
	var existing := actor.get_node_or_null("StatusEffectComponent")
	if existing != null:
		return existing
	var comp := Node2D.new()
	comp.name = "StatusEffectComponent"
	comp.set_script(load("res://scripts/components/status_effect_component.gd"))
	comp.position = Vector2(0.0, -24.0)
	comp.z_index = 25
	actor.add_child(comp)
	return comp


func apply_effect(effect_id: String, duration: float) -> void:
	if duration <= 0.0:
		return
	var prev: float = float(effects.get(effect_id, 0.0))
	effects[effect_id] = maxf(prev, duration)
	if prev <= 0.0 and get_parent() is Node2D:
		var p := get_parent() as Node2D
		var col: Color = EFFECT_COLORS.get(effect_id, Color.WHITE)
		var lbl: String = String(EFFECT_LABELS.get(effect_id, effect_id.to_upper()))
		CombatVfx.spawn_popup(p.get_parent(), p.global_position + Vector2(0, -10), lbl + "!", col)
	queue_redraw()


func has_effect(effect_id: String) -> bool:
	return float(effects.get(effect_id, 0.0)) > 0.0


func get_speed_multiplier() -> float:
	if has_effect("rooted"):
		return 0.0
	if has_effect("miasma_poison"):
		return 0.84
	return 1.0


func get_damage_taken_multiplier() -> float:
	if has_effect("vulnerable"):
		return 1.25
	return 1.0


func clear_all() -> void:
	effects.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if effects.is_empty():
		return
	_anim_t += delta * 5.0
	var expired: Array[String] = []
	for k in effects.keys():
		var rem: float = float(effects[k]) - delta
		if rem <= 0.0:
			expired.append(String(k))
		else:
			effects[k] = rem
	for ek in expired:
		effects.erase(ek)

	_dot_tick_timer += delta
	if _dot_tick_timer >= 1.0:
		_dot_tick_timer -= 1.0
		_apply_dot_ticks()
	queue_redraw()


func _apply_dot_ticks() -> void:
	var owner_actor := get_parent() as Node2D
	if owner_actor == null or not is_instance_valid(owner_actor):
		return
	var hc := owner_actor.get_node_or_null("HealthComponent")
	if hc == null or not hc.has_method("take_damage"):
		return
	if hc.has_method("is_dead") and hc.is_dead():
		return
	var dot_dmg: int = 0
	var dot_col := Color.WHITE
	if has_effect("miasma_poison"):
		dot_dmg += 4
		dot_col = EFFECT_COLORS["miasma_poison"]
	if has_effect("scorched"):
		dot_dmg += 5
		dot_col = EFFECT_COLORS["scorched"]
	if dot_dmg > 0:
		hc.take_damage(dot_dmg)
		CombatVfx.spawn_popup(owner_actor.get_parent(), owner_actor.global_position + Vector2(0, -8), "-%d" % dot_dmg, dot_col)


func _draw() -> void:
	if effects.is_empty():
		return
	var keys: Array = effects.keys()
	var count: int = keys.size()
	var spacing: float = 8.0
	var start_x: float = -float(count - 1) * spacing * 0.5
	var bob: float = sin(_anim_t) * 1.2
	for i in range(count):
		var eid: String = String(keys[i])
		var col: Color = EFFECT_COLORS.get(eid, Color.WHITE)
		var pt := Vector2(start_x + float(i) * spacing, bob)
		var q := Vector2(floorf(pt.x), floorf(pt.y))
		draw_rect(Rect2(q - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.06, 0.06, 0.08, 0.95))
		draw_rect(Rect2(q - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), col)
		draw_rect(Rect2(q - Vector2(2.0, 2.0), Vector2(1.0, 1.0)), Color(1.0, 1.0, 1.0, 0.80))
