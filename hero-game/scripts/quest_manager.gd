extends Node

signal quests_changed
signal quest_notification(msg: String, color: Color)

const CombatVfx = preload("res://scripts/vfx/combat_vfx.gd")
const SfxPlayer = preload("res://scripts/audio/sfx_player.gd")

var quests: Array[Dictionary] = [
	{
		"id": "glade_patrol",
		"title": "GLADE RAIDERS",
		"region": "Verdant Wilds",
		"target_tag": "raider",
		"marker_pos": Vector2(-40, 185),
		"goal": 3,
		"progress": 0,
		"xp": 120,
		"gold": 80,
		"ore": 2,
		"ember": 0,
		"status": "available",
	},
	{
		"id": "ashen_beasts",
		"title": "MIASMA CHARGERS",
		"region": "Scorched Barrens",
		"target_tag": "charger",
		"marker_pos": Vector2(455, 35),
		"goal": 2,
		"progress": 0,
		"xp": 160,
		"gold": 120,
		"ore": 1,
		"ember": 2,
		"status": "available",
	},
	{
		"id": "cinder_boss",
		"title": "CINDER KNIGHT",
		"region": "Scorched Barrens",
		"target_tag": "boss_cinder",
		"marker_pos": Vector2(590, 130),
		"goal": 1,
		"progress": 0,
		"xp": 280,
		"gold": 200,
		"ore": 3,
		"ember": 2,
		"status": "available",
	},
	{
		"id": "warden_boss",
		"title": "DREAD WARDEN",
		"region": "Sunken Crypt",
		"target_tag": "boss_warden",
		"marker_pos": Vector2(-520, -470),
		"goal": 1,
		"progress": 0,
		"xp": 340,
		"gold": 260,
		"ore": 3,
		"ember": 3,
		"status": "available",
	},
]


func accept_quest(quest_id: String) -> String:
	for q in quests:
		if q["id"] == quest_id and q["status"] == "available":
			q["status"] = "active"
			SfxPlayer.play(self, "quest", 0.04)
			quests_changed.emit()
			quest_notification.emit("QUEST: " + q["title"], Color(1.0, 0.9, 0.45, 1.0))
			return "Accepted: " + q["title"]
	return "Cannot accept."


func record_kill(tag: String) -> void:
	var changed := false
	for q in quests:
		if q["status"] != "active":
			continue
		if q["target_tag"] == tag:
			q["progress"] = mini(int(q["goal"]), int(q["progress"]) + 1)
			changed = true
			if int(q["progress"]) >= int(q["goal"]):
				q["status"] = "ready"
				SfxPlayer.play(self, "quest", 0.02)
				quest_notification.emit("READY: " + q["title"] + " (BOARD)", Color(1.0, 0.94, 0.42, 1.0))
				var players := get_tree().get_nodes_in_group("player")
				if not players.is_empty() and get_parent() != null:
					CombatVfx.spawn_popup(get_parent(), (players[0] as Node2D).global_position + Vector2(0, -18), "CONTRACT READY!", Color(1.0, 0.92, 0.42, 1.0))
			else:
				quest_notification.emit("%s %d/%d" % [q["title"], q["progress"], q["goal"]], Color(0.95, 0.88, 0.56, 1.0))
	if changed:
		quests_changed.emit()


func claim_quest(quest_id: String) -> String:
	var world := get_parent()
	var pm: Node = world.get_node_or_null("ProgressionManager") if world != null else null
	for q in quests:
		if q["id"] == quest_id and q["status"] == "ready":
			q["status"] = "claimed"
			SfxPlayer.play(self, "chest", 0.03)
			if pm != null and pm.has_method("grant_rewards"):
				var players := get_tree().get_nodes_in_group("player")
				var pos := (players[0] as Node2D).global_position if not players.is_empty() else Vector2.ZERO
				pm.grant_rewards(q["xp"], q["gold"], q["ore"], q["ember"], pos)
			if world != null and world.has_method("auto_save"):
				world.auto_save("QUEST")
			quests_changed.emit()
			quest_notification.emit("CLAIMED +%dG +%dXP" % [q["gold"], q["xp"]], Color(0.55, 0.98, 0.65, 1.0))
			return "Claimed +%dXP +%dG!" % [q["xp"], q["gold"]]
	return "Not ready yet."


func has_ready_quests() -> bool:
	for q in quests:
		if q["status"] == "ready":
			return true
	return false


func has_available_quests() -> bool:
	for q in quests:
		if q["status"] == "available":
			return true
	return false


func is_tag_active(tag: String) -> bool:
	for q in quests:
		if q["status"] == "active" and q["target_tag"] == tag:
			return true
	return false


func get_tracked_quest() -> Dictionary:
	for q in quests:
		if q["status"] == "ready":
			return q
	for q in quests:
		if q["status"] == "active":
			return q
	return {}


func get_active_markers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q in quests:
		if q["status"] == "ready":
			out.append({"pos": Vector2(56, -24), "kind": "turnin", "title": q["title"]})
		elif q["status"] == "active":
			out.append({"pos": q["marker_pos"], "kind": "target", "title": q["title"], "tag": q["target_tag"]})
	if out.is_empty() and has_available_quests():
		out.append({"pos": Vector2(56, -24), "kind": "available", "title": "QUEST BOARD"})
	return out


func register_and_accept_quest(qdef: Dictionary, is_permanent: bool) -> String:
	var qid: String = String(qdef.get("id", ""))
	if qid == "":
		return "No contract available."
	for q in quests:
		if String(q.get("id", "")) == qid:
			var st: String = String(q.get("status", "available"))
			if st == "ready":
				return claim_quest(qid)
			if st == "active":
				return "Already active: %s (%d/%d)" % [String(q["title"]), int(q["progress"]), int(q["goal"])]
			if st == "claimed":
				return "Completed: %s" % String(q["title"])
			q["status"] = "active"
			quests_changed.emit()
			return "Accepted: %s" % String(q["title"])

	var entry: Dictionary = {
		"id": qid,
		"title": String(qdef.get("title", "FAVOR")),
		"region": "Verdant Wilds",
		"target_tag": String(qdef.get("tag", "raider")),
		"marker_pos": Vector2(0, -142),
		"goal": int(qdef.get("goal", 3)),
		"progress": 0,
		"xp": 220 if is_permanent else 110,
		"gold": 150 if is_permanent else 75,
		"ore": 2 if is_permanent else 1,
		"ember": 2 if is_permanent else 1,
		"status": "active",
		"is_run_favor": not is_permanent,
		"desc": String(qdef.get("desc", "")),
	}
	quests.append(entry)
	SfxPlayer.play(self, "quest", 0.03)
	quests_changed.emit()
	var tier_lbl: String = "PERMANENT QUEST" if is_permanent else "RUN FAVOR"
	quest_notification.emit("%s: %s" % [tier_lbl, entry["title"]], Color(0.55, 0.96, 0.84, 1.0) if is_permanent else Color(1.0, 0.88, 0.42, 1.0))
	return "Accepted %s: %s" % [tier_lbl, entry["title"]]


func clear_run_favors() -> void:
	var kept: Array[Dictionary] = []
	var changed: bool = false
	for q in quests:
		if bool(q.get("is_run_favor", false)) and String(q.get("status", "")) == "active":
			changed = true
			continue
		kept.append(q)
	if changed:
		quests = kept
		quests_changed.emit()
