extends Node2D

var rx: float = 6.0
var ry: float = 2.8
var shadow_color: Color = Color(0.04, 0.04, 0.07, 0.42)


func _draw() -> void:
	var pts := PackedVector2Array()
	var segs := 14
	for i in range(segs):
		var a := (TAU * float(i)) / float(segs)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, shadow_color)


static func attach(parent: Node2D, p_rx: float = 6.0, p_ry: float = 2.8, y_offset: float = 6.5) -> Node2D:
	if parent == null:
		return null
	var existing := parent.get_node_or_null("GroundShadow")
	if existing != null:
		return existing
	var script_res := preload("res://scripts/vfx/world_shadow.gd")
	var shadow := Node2D.new()
	shadow.name = "GroundShadow"
	shadow.set_script(script_res)
	shadow.rx = p_rx
	shadow.ry = p_ry
	shadow.position = Vector2(0.0, y_offset)
	shadow.z_index = -1
	parent.add_child(shadow)
	return shadow
