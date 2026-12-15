extends RefCounted

# Centralized Cursor-Smart Interaction Resolver.
# Scores all in-range interactables by cursor proximity + hero->cursor facing alignment,
# ensuring ONLY ONE prompt is shown and ONLY ONE target activates when pressing [E].


static func get_best_interactable(tree: SceneTree, hero: Node2D) -> Node2D:
	if tree == null or hero == null or not is_instance_valid(hero):
		return null
	var mouse_pos := hero.get_global_mouse_position()
	var to_mouse := mouse_pos - hero.global_position
	var aim_dir := to_mouse.normalized() if to_mouse.length() > 2.0 else Vector2.RIGHT

	var best: Node2D = null
	var best_score := 999999.0

	for node in tree.get_nodes_in_group("interactable"):
		var cand := node as Node2D
		if cand == null or not is_instance_valid(cand):
			continue
		if cand.has_method("can_interact") and not cand.can_interact():
			continue
		var rad := 34.0
		if cand.has_method("get_interact_radius"):
			rad = float(cand.get_interact_radius())
		elif "interact_radius" in cand:
			rad = float(cand.interact_radius)
		elif "interact_range" in cand:
			rad = float(cand.interact_range)

		var dist_hero := hero.global_position.distance_to(cand.global_position)
		if dist_hero > rad:
			continue

		var dist_cursor := mouse_pos.distance_to(cand.global_position)
		var dir_to_cand := (cand.global_position - hero.global_position).normalized() if dist_hero > 1.0 else aim_dir
		var align := dir_to_cand.dot(aim_dir)
		# Lower score wins: strongly prefers the object your cursor is closest to / pointing toward
		var score := dist_cursor * 0.75 + dist_hero * 0.30 - align * 22.0
		if score < best_score:
			best_score = score
			best = cand

	return best


static func is_focused_target(candidate: Node2D) -> bool:
	if candidate == null or not is_instance_valid(candidate) or not candidate.is_inside_tree():
		return false
	var tree := candidate.get_tree()
	if tree.paused:
		return false
	var players := tree.get_nodes_in_group("player")
	if players.is_empty():
		return false
	var hero := players[0] as Node2D
	return get_best_interactable(tree, hero) == candidate
