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


const FIGHTER_AGGRO_MAX_DIST: float = 165.0
const ROGUE_AGGRO_MAX_DIST: float = 210.0
const PLAYER_CLOSE_AGGRO_DIST: float = 95.0
const PLAYER_FALLOFF_END_DIST: float = 130.0


static func get_priority_score(origin: Vector2, body: Node2D) -> float:
	var dist: float = origin.distance_to(body.global_position)
	var role: String = get_target_role(body)
	var role_score: float = dist
	match role:
		"fighter":
			# Strong frontline aggro when nearby, but if the knight is too far away,
			# drop the priority bonus so enemies pivot to the next priority target.
			if dist <= FIGHTER_AGGRO_MAX_DIST:
				var falloff: float = clampf(1.0 - (dist / FIGHTER_AGGRO_MAX_DIST) * 0.35, 0.0, 1.0)
				role_score = dist - (52.0 * falloff)
			else:
				role_score = dist + (dist - FIGHTER_AGGRO_MAX_DIST) * 0.65
		"mage":
			role_score = dist + 46.0
		_:
			if dist <= ROGUE_AGGRO_MAX_DIST:
				role_score = dist
			else:
				role_score = dist + (dist - ROGUE_AGGRO_MAX_DIST) * 0.35

	# If the player (including mage/ranger) steps within close aggro range,
	# enemies strongly lock onto them; once the player backs off, smoothly
	# fall back to the normal role-based priority so companions take over.
	if body.is_in_group("player") and dist < PLAYER_FALLOFF_END_DIST:
		var player_close_score: float = dist * 0.65 - 64.0
		if dist <= PLAYER_CLOSE_AGGRO_DIST:
			return minf(role_score, player_close_score)
		var blend: float = (dist - PLAYER_CLOSE_AGGRO_DIST) / (PLAYER_FALLOFF_END_DIST - PLAYER_CLOSE_AGGRO_DIST)
		return minf(role_score, lerpf(player_close_score, role_score, blend))

	return role_score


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
