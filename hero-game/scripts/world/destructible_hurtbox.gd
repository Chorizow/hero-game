extends Area2D


func receive_hit(_amount: int, knockback: Vector2, _source: Node2D) -> bool:
	var p := get_parent()
	if p != null and p.has_method("break_prop"):
		p.break_prop(knockback)
		return true
	return false
