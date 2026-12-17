extends Object
class_name EnemyTargeting

# Shared party-target prioritization for all enemies & bosses:
#   fighter > rogue (and ranger) > mage
# Lower score = higher priority to be attacked.


static func get_target_role(body: Node2D) -> String:
	if body == null or not is_instance_valid(body):
		return "rogue"
	if "vocation_id" in body:
		var vid: String = String(body.get("vocation_id"))
		if vid == "fighter":
			return "fighter"
		if vid == "mage":
			return "mage"
		return "rogue"
	if "weapon_style" in body:
		var ws: String = String(body.get("weapon_style"))
		if ws in ["staff", "wand", "book"]:
			return "mage"
		if ws in ["daggers", "dual_swords", "bow", "crossbow"]:
			return "rogue"
		return "fighter"
	return "rogue"


static func get_priority_score(origin: Vector2, body: Node2D) -> float:
	var dist: float = origin.distance_to(body.global_position)
	var role: String = get_target_role(body)
	match role:
		"fighter":
			return dist * 0.48 - 55.0
		"mage":
			return dist * 1.65 + 55.0
		_:
			return dist


static func select_target(origin: Vector2, tree: SceneTree) -> Node2D:
	if tree == null:
		return null
	var candidates: Array[Node] = tree.get_nodes_in_group("party")
	if candidates.is_empty():
		candidates = tree.get_nodes_in_group("player")
	var best: Node2D = null
	var best_score: float = INF
	for node in candidates:
		var body: Node2D = node as Node2D
		if body == null or not is_instance_valid(body):
			continue
		if body.has_method("is_down") and bool(body.call("is_down")):
			continue
		var hc: Node = body.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_dead") and bool(hc.call("is_dead")):
			continue
		var score: float = get_priority_score(origin, body)
		if score < best_score:
			best_score = score
			best = body
	return best
