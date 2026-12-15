extends Node2D

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")


func _ready() -> void:
	TextureLoader.ensure_texture($Ground, "res://assets/textures/ground_tile.png")
