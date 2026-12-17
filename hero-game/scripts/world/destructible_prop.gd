extends StaticBody2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")
const WorldDropScript = preload("res://scripts/world/world_drop.gd")

var prop_kind: String = "crate" # "crate", "barrel", "urn", "shrub"
var gold_drop: int = 4
var _broken: bool = false


func _ready() -> void:
	add_to_group("destructible_prop")
	collision_layer = 1
	collision_mask = 0

	var spr := Sprite2D.new()
	spr.name = "Visual"
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex_path: String = "res://assets/textures/crate.png"
	var y_off: float = -7.0
	if prop_kind == "barrel":
		tex_path = "res://assets/textures/barrel.png"
		y_off = -7.0
	elif prop_kind == "urn":
		tex_path = "res://assets/textures/urn.png"
		y_off = -8.0
	elif prop_kind == "shrub":
		tex_path = "res://assets/textures/shrub.png"
		y_off = -8.0
	TextureLoader.ensure_texture(spr, tex_path)
	spr.position = Vector2(0.0, y_off)
	add_child(spr)

	# Base-only collision footprint at y = 0 for crisp Y-sorting
	if prop_kind != "shrub":
		var body_col := CollisionShape2D.new()
		var body_shape := RectangleShape2D.new()
		body_shape.size = Vector2(11.0, 6.0)
		body_col.shape = body_shape
		body_col.position = Vector2(0.0, -1.0)
		add_child(body_col)

	# Hurtbox on Layer 3 (bit value 4) so Hero's SwordHitbox & HeavyHitbox smash it cleanly
	var hurt := Area2D.new()
	hurt.name = "PropHurtbox"
	hurt.collision_layer = 4
	hurt.collision_mask = 0
	var hshape := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(15.0, 14.0)
	hshape.shape = hrect
	hshape.position = Vector2(0.0, -4.0)
	hurt.add_child(hshape)
	hurt.set_script(preload("res://scripts/world/destructible_hurtbox.gd"))
	add_child(hurt)

	WorldShadow.attach(self, 6.0, 2.5, 0.0)


func break_prop(knockback: Vector2) -> void:
	if _broken:
		return
	_broken = true
	SfxPlayer.play(self, "wood_break", 0.12)
	var parent_world := get_parent()
	if parent_world != null:
		var dir := knockback.normalized() if knockback.length() > 1.0 else Vector2.UP
		var c1 := Color(0.68, 0.45, 0.24, 1.0)
		var c2 := Color(0.45, 0.30, 0.18, 1.0)
		if prop_kind == "urn":
			c1 = Color(0.72, 0.62, 0.54, 1.0)
			c2 = Color(0.48, 0.42, 0.40, 1.0)
		elif prop_kind == "shrub":
			c1 = Color(0.28, 0.62, 0.24, 1.0)
			c2 = Color(0.18, 0.42, 0.16, 1.0)
		CombatVfx.spawn_sparks(parent_world, global_position, dir, c1, 10, 2.4, 24.0, 62.0)
		CombatVfx.spawn_sparks(parent_world, global_position, dir, c2, 6, 2.6, 16.0, 44.0)
		CombatVfx.spawn_ring(parent_world, global_position, Color(c1.r, c1.g, c1.b, 0.65), 4.0, 16.0, 0.16)
		if gold_drop > 0:
			var drop = Node2D.new()
			drop.set_script(WorldDropScript)
			drop.drop_kind = "coin"
			drop.amount = gold_drop
			drop.global_position = global_position
			parent_world.add_child(drop)
	queue_free()
