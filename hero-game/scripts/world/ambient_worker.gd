extends Node2D

# Ambient non-interactable Haven Bastion townsfolk using crisp 32-bit
# Dragon's Dogma 2 pixel-art sprites so they match all Haven NPCs and companions.

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const WorldShadow = preload("res://scripts/vfx/world_shadow.gd")

var role_kind: String = "carrier" # "cook", "carrier", "planner", "smith", "scout"
var home_pos: Vector2 = Vector2.ZERO
var patrol_points: Array[Vector2] = []
var walk_speed: float = 22.0

var _target_idx: int = 0
var _wait_t: float = 1.2
var _anim_t: float = 0.0
var _facing_left: bool = false
var _sprite: Sprite2D = null


func _ready() -> void:
	z_index = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(home_pos.x * 31.0 + home_pos.y * 17.0) + role_kind.hash()
	_wait_t = rng.randf_range(0.5, 2.8)
	_anim_t = rng.randf_range(0.0, TAU)

	WorldShadow.attach(self, 6.0, 2.4, 2.0)

	_sprite = Sprite2D.new()
	_sprite.name = "VillagerSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TextureLoader.ensure_texture(_sprite, "res://assets/textures/ambient_villager.png")
	_sprite.position = Vector2(0.0, -14.0)
	match role_kind:
		"cook":
			_sprite.modulate = Color(1.04, 1.00, 0.94, 1.0)
		"planner":
			_sprite.modulate = Color(0.88, 0.94, 1.04, 1.0)
		"smith":
			_sprite.modulate = Color(0.96, 0.88, 0.84, 1.0)
		"scout":
			_sprite.modulate = Color(0.88, 0.98, 0.90, 1.0)
		_:
			_sprite.modulate = Color(0.96, 0.94, 0.90, 1.0)
	add_child(_sprite)


func _process(delta: float) -> void:
	var moving: bool = false
	if patrol_points.size() >= 2:
		if _wait_t > 0.0:
			_wait_t -= delta
		else:
			var tgt: Vector2 = patrol_points[_target_idx]
			var diff: Vector2 = tgt - global_position
			if diff.length() <= 3.0:
				_target_idx = (_target_idx + 1) % patrol_points.size()
				_wait_t = randf_range(1.6, 4.2)
			else:
				var dir: Vector2 = diff.normalized()
				global_position += dir * walk_speed * delta
				if absf(dir.x) > 0.15:
					_facing_left = dir.x < 0.0
				moving = true
	_anim_t += delta * (7.5 if moving else 2.2)
	if _sprite != null:
		_sprite.flip_h = _facing_left
		var bob: float = absf(sin(_anim_t)) * 1.4 if moving else sin(_anim_t) * 0.35
		_sprite.position.y = -14.0 - bob
