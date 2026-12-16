extends Node2D

var marker_kind: String = "available" # "available" (!), "turnin" (?), "target" (diamond)
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta * 5.0
	queue_redraw()


func _draw() -> void:
	var bob := sin(_time) * 1.8
	var base := Vector2(0.0, -14.0 + bob)

	if marker_kind == "available":
		var col := Color(1.0, 0.88, 0.28, 1.0)
		var bg := Color(0.08, 0.07, 0.11, 0.9)
		draw_rect(Rect2(base.x - 2.0, base.y - 6.0, 4.0, 8.0), bg)
		draw_rect(Rect2(base.x - 1.0, base.y - 5.0, 2.0, 4.0), col)
		draw_rect(Rect2(base.x - 1.0, base.y, 2.0, 1.5), col)
	elif marker_kind == "turnin":
		var col := Color(0.45, 1.0, 0.62, 1.0)
		var bg := Color(0.06, 0.10, 0.08, 0.92)
		var qbox := Rect2(base + Vector2(-4.0, -6.0), Vector2(8.0, 8.0))
		draw_rect(qbox, bg)
		draw_rect(qbox, col, false, 1.0)
		draw_rect(Rect2(base.x - 1.0, base.y - 4.0, 2.0, 2.5), col)
		draw_rect(Rect2(base.x - 1.0, base.y - 0.5, 2.0, 1.2), col)
	else:
		# Active bounty target diamond
		var col := Color(1.0, 0.82, 0.25, 1.0)
		var pts := PackedVector2Array([
			base + Vector2(0, -4.5),
			base + Vector2(3.5, -1.0),
			base + Vector2(0, 2.5),
			base + Vector2(-3.5, -1.0),
		])
		draw_colored_polygon(pts, col)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.12, 0.08, 0.06, 1.0), 1.0)
