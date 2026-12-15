extends StaticBody2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const WorldDropScript = preload("res://scripts/world/world_drop.gd")

var prop_kind: String = "crate" # "crate" or "barrel"
var gold_drop: int = 4
var _broken: bool = false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0

	var spr := Sprite2D.new()
	spr.name = "Visual"
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex_path := "res://assets/textures/barrel.png" if prop_kind == "barrel" else "res://assets/textures/crate.png"
	TextureLoader.ensure_texture(spr, tex_path)
	spr.position = Vector2(0, -3)
	add_child(spr)

	var body_col := CollisionShape2D.new()
	var body_shape := RectangleShape2D.new()
	body_shape.size = Vector2(11, 8)
	body_col.shape = body_shape
	body_col.position = Vector2(0, 1)
	add_child(body_col)

	# Hurtbox on Layer 3 (bit value 4) so Hero's SwordHitbox & HeavyHitbox smash it cleanly
	var hurt := Area2D.new()
	hurt.name = "PropHurtbox"
	hurt.collision_layer = 4
	hurt.collision_mask = 0
	var hshape := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(14, 14)
	hshape.shape = hrect
	hurt.add_child(hshape)
	hurt.set_script(preload("res://scripts/world/destructible_hurtbox.gd"))
	add_child(hurt)

	WorldShadow.attach(self, 6.0, 2.8, 5.0)


func break_prop(knockback: Vector2) -> void:
	if _broken:
		return
	_broken = true
	SfxPlayer.play(self, "wood_break", 0.12)
	var parent_world := get_parent()
	if parent_world != null:
		var dir := knockback.normalized() if knockback.length() > 1.0 else Vector2.UP
		CombatVfx.spawn_sparks(parent_world, global_position, dir, Color(0.68, 0.45, 0.24, 1.0), 10, 2.4, 24.0, 62.0)
		CombatVfx.spawn_sparks(parent_world, global_position, dir, Color(0.45, 0.30, 0.18, 1.0), 6, 2.6, 16.0, 44.0)
		CombatVfx.spawn_ring(parent_world, global_position, Color(0.85, 0.74, 0.52, 0.65), 4.0, 16.0, 0.16)
		if gold_drop > 0:
			var drop := Node2D.new()
			drop.set_script(WorldDropScript)
			drop.drop_kind = "coin"
			drop.amount = gold_drop
			drop.global_position = global_position
			parent_world.add_child(drop)
	queue_free()
