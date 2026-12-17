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
		"marker_pos": Vector2(0, -130),
		"goal": 4,
		"progress": 0,
		"xp": 55,
		"gold": 32,
		"ore": 1,
		"ember": 0,
		"status": "available",
		"unlocked": true,
	},
	{
		"id": "raider_sweep",
		"title": "VETERAN RAIDER SWEEP",
		"region": "Verdant Wilds",
		"target_tag": "raider",
		"marker_pos": Vector2(0, -130),
		"goal": 10,
		"progress": 0,
		"xp": 95,
		"gold": 58,
		"ore": 2,
		"ember": 1,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "raider_purge",
		"title": "RAIDER EXTERMINATOR",
		"region": "Verdant Wilds",
		"target_tag": "raider",
		"marker_pos": Vector2(0, -130),
		"goal": 18,
		"progress": 0,
		"xp": 150,
		"gold": 92,
		"ore": 3,
		"ember": 1,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "ashen_beasts",
		"title": "MIASMA CHARGERS",
		"region": "Hollow Crossroads",
		"target_tag": "charger",
		"marker_pos": Vector2(0, -130),
		"goal": 3,
		"progress": 0,
		"xp": 75,
		"gold": 48,
		"ore": 1,
		"ember": 1,
		"status": "available",
		"unlocked": true,
	},
	{
		"id": "stampede_breaker",
		"title": "STAMPEDE BREAKER",
		"region": "Miasma Gauntlet",
		"target_tag": "charger",
		"marker_pos": Vector2(0, -130),
		"goal": 6,
		"progress": 0,
		"xp": 125,
		"gold": 78,
		"ore": 2,
		"ember": 1,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "ironjaw_fall",
		"title": "IRONJAW'S FALL",
		"region": "Ironjaw's Bastion",
		"target_tag": "miniboss",
		"marker_pos": Vector2(0, -130),
		"goal": 1,
		"progress": 0,
		"xp": 130,
		"gold": 85,
		"ore": 2,
		"ember": 1,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "bastion_crusher",
		"title": "BASTION CRUSHER",
		"region": "Ironjaw's Bastion",
		"target_tag": "miniboss",
		"marker_pos": Vector2(0, -130),
		"goal": 2,
		"progress": 0,
		"xp": 200,
		"gold": 130,
		"ore": 3,
		"ember": 2,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "bram_sovereign",
		"title": "MOSSBOUND SOVEREIGN",
		"region": "Mossbound Sanctum",
		"target_tag": "boss_bram",
		"marker_pos": Vector2(0, -130),
		"goal": 1,
		"progress": 0,
		"xp": 240,
		"gold": 165,
		"ore": 4,
		"ember": 2,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "delver_steps",
		"title": "DELVER'S FIRST STEPS",
		"region": "Any Dungeon Room",
		"target_tag": "room_clear",
		"marker_pos": Vector2(0, -130),
		"goal": 4,
		"progress": 0,
		"xp": 70,
		"gold": 45,
		"ore": 1,
		"ember": 1,
		"status": "available",
		"unlocked": true,
	},
	{
		"id": "deep_expedition",
		"title": "DEEP EXPEDITION",
		"region": "Any Dungeon Room",
		"target_tag": "room_clear",
		"marker_pos": Vector2(0, -130),
		"goal": 10,
		"progress": 0,
		"xp": 140,
		"gold": 90,
		"ore": 2,
		"ember": 2,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "sword_mastery",
		"title": "BLADE MASTERY (SWORD)",
		"region": "Weapon Contract",
		"target_tag": "weapon_sword",
		"marker_pos": Vector2(0, -130),
		"goal": 6,
		"progress": 0,
		"xp": 80,
		"gold": 52,
		"ore": 1,
		"ember": 1,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "marksman_trial",
		"title": "MARKSMAN'S TRIAL (BOW)",
		"region": "Weapon Contract",
		"target_tag": "weapon_bow",
		"marker_pos": Vector2(0, -130),
		"goal": 6,
		"progress": 0,
		"xp": 80,
		"gold": 52,
		"ore": 1,
		"ember": 1,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "arcane_reckoning",
		"title": "ARCANE RECKONING (STAFF)",
		"region": "Weapon Contract",
		"target_tag": "weapon_staff",
		"marker_pos": Vector2(0, -130),
		"goal": 6,
		"progress": 0,
		"xp": 80,
		"gold": 52,
		"ore": 1,
		"ember": 1,
		"status": "available",
		"unlocked": false,
	},
	{
		"id": "twin_blade_flurry",
		"title": "TWIN-BLADE FLURRY",
		"region": "Weapon Contract",
		"target_tag": "weapon_dual",
		"marker_pos": Vector2(0, -130),
		"goal": 6,
		"progress": 0,
		"xp": 85,
		"gold": 55,
		"ore": 1,
		"ember": 1,
		"status": "available",
		"unlocked": false,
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
	_advance_tag(tag)


func record_room_clear() -> void:
	_advance_tag("room_clear")


func record_weapon_kill(weapon_style: String) -> void:
	match weapon_style:
		"sword_shield", "melee_1h", "greatsword", "melee_2h":
			_advance_tag("weapon_sword")
		"bow", "crossbow":
			_advance_tag("weapon_bow")
		"staff", "wand":
			_advance_tag("weapon_staff")
		"dual_swords", "daggers":
			_advance_tag("weapon_dual")


func _advance_tag(tag: String) -> void:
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
		if bool(q.get("unlocked", true)) and q["status"] == "available":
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


func unlock_quest_from_npc(npc_id: String, npc_name: String, quest_entries: Array) -> Dictionary:
	for entry in quest_entries:
		if typeof(entry) == TYPE_STRING:
			var qid: String = String(entry)
			for q in quests:
				if String(q.get("id", "")) == qid:
					if not bool(q.get("unlocked", true)):
						q["unlocked"] = true
						q["giver"] = npc_name
						quests_changed.emit()
						quest_notification.emit("QUEST BOARD UNLOCKED: " + String(q.get("title", "")), Color(1.0, 0.88, 0.45, 1.0))
						return {
							"unlocked": true,
							"title": String(q.get("title", "")),
							"desc": "I've posted '" + String(q.get("title", "")) + "' to Haven's Quest Board for you. Check the board back in camp when you're ready to take it on!",
							"msg": "Unlocked on Quest Board: " + String(q.get("title", "")),
						}
		elif typeof(entry) == TYPE_DICTIONARY:
			var qd: Dictionary = entry
			var qid2: String = String(qd.get("id", ""))
			if qid2 == "":
				continue
			var exists: bool = false
			for q in quests:
				if String(q.get("id", "")) == qid2:
					exists = true
					if not bool(q.get("unlocked", true)):
						q["unlocked"] = true
						q["giver"] = npc_name
						quests_changed.emit()
						quest_notification.emit("QUEST BOARD UNLOCKED: " + String(q.get("title", "")), Color(1.0, 0.88, 0.45, 1.0))
						return {
							"unlocked": true,
							"title": String(q.get("title", "")),
							"desc": String(qd.get("desc", "I've posted a new contract on Haven's Quest Board for you.")),
							"msg": "Unlocked on Quest Board: " + String(q.get("title", "")),
						}
					break
			if not exists:
				var new_q: Dictionary = {
					"id": qid2,
					"title": String(qd.get("title", "NPC CONTRACT")),
					"region": String(qd.get("region", "Ashbound Wilds")),
					"target_tag": String(qd.get("target_tag", "room_clear")),
					"marker_pos": Vector2(0, -130),
					"goal": int(qd.get("goal", 3)),
					"progress": 0,
					"xp": int(qd.get("xp", 90)),
					"gold": int(qd.get("gold", 55)),
					"ore": int(qd.get("ore", 2)),
					"ember": int(qd.get("ember", 1)),
					"status": "available",
					"unlocked": true,
					"giver": npc_name,
				}
				quests.append(new_q)
				quests_changed.emit()
				quest_notification.emit("QUEST BOARD UNLOCKED: " + String(new_q["title"]), Color(1.0, 0.88, 0.45, 1.0))
				return {
					"unlocked": true,
					"title": String(new_q["title"]),
					"desc": String(qd.get("desc", "I've posted a new contract on Haven's Quest Board for you.")),
					"msg": "Unlocked on Quest Board: " + String(new_q["title"]),
				}
	# Fallback: unlock any remaining locked built-in quest
	for q in quests:
		if not bool(q.get("unlocked", true)):
			q["unlocked"] = true
			q["giver"] = npc_name
			quests_changed.emit()
			quest_notification.emit("QUEST BOARD UNLOCKED: " + String(q.get("title", "")), Color(1.0, 0.88, 0.45, 1.0))
			return {
				"unlocked": true,
				"title": String(q.get("title", "")),
				"desc": "I heard word of another bounty out in the wilds—I've pinned '" + String(q.get("title", "")) + "' to Haven's Quest Board for you.",
				"msg": "Unlocked on Quest Board: " + String(q.get("title", "")),
			}
	return {
		"unlocked": false,
		"title": "",
		"desc": "All of my contracts are already posted on Haven's Quest Board! Check the board in camp whenever you're ready.",
		"msg": "All contracts from " + npc_name + " are already on the Quest Board.",
	}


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
