extends RefCounted

# Permanent Relationship & Lore Manager for The Continent (Act 1):
# - Tracks 0-5 Hearts (20 hidden affinity points/heart) per NPC & Partner
# - Affinity grows permanently through interactions across runs and conversing (no gifting)
# - Run Favors -> Permanent Quests progression
# - Gender-neutral Partner Bond Choice at 3+ Hearts (Sworn Best Friends vs. Romance)

const SaveManager = preload("res://scripts/data/save_manager.gd")

const MAX_HEARTS: int = 5
const POINTS_PER_HEART: int = 20

const NPC_LORE: Dictionary = {
	"lyraen": {
		"title": "WAYKEEPER",
		"run_favor": {"id": "favor_lyraen", "title": "PURGE MIASMA FOES", "tag": "raider", "goal": 3, "desc": "Clear 3 corrupted foes in a single run to calm the Waystone."},
		"perm_quest": {"id": "perm_lyraen", "title": "BRAM'S LAST MERCY", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Free Bram, the Mossbound Giant, from the Nameless Sovereign's Miasma."},
		"lines": [
			{"expr": "warm", "text": "The Waystones hum softly whenever the earth returns you to Haven. None on this Continent may truly die until the Dark Lord falls."},
			{"expr": "serious", "text": "When you fall in the Wilds, shadows drag you beneath the soil and bind you back to Haven's hearth. Break the Dark Lord's reign to end the cycle."},
			{"expr": "neutral", "text": "Bram was once a gentle guardian of the Verdant Wilds. Defeating him in the Sanctum is not cruelty—it is release."},
			{"expr": "happy", "text": "With every expedition you brave, the light around Haven grows steadier. I am grateful you came to the Continent."},
		],
	},
	"borrak": {
		"title": "BLACKSMITH",
		"run_favor": {"id": "favor_borrak", "title": "IRONJAW'S SCRAP", "tag": "miniboss", "goal": 1, "desc": "Defeat Ironjaw Brute inside an expedition to recover pure anvil steel."},
		"perm_quest": {"id": "perm_borrak", "title": "FORGE OF THE CONTINENT", "tag": "charger", "goal": 4, "desc": "Permanent Quest: Fell 4 armored Chargers across runs to temper Haven's master anvil."},
		"lines": [
			{"expr": "neutral", "text": "I don't hand out free steel at the gate—unlock my blueprints and those weapons will start turning up in the Wilds!"},
			{"expr": "happy", "text": "Ha! The earth drags us down and spits us back into Haven, yet our craft endures. Keep unlocking blueprints as you push deeper."},
			{"expr": "serious", "text": "That Miasma rusts ordinary iron overnight. Only Aether-tempered blades hold true inside the Wilds."},
			{"expr": "warm", "text": "You and your partner remind me of my old vanguard days. Don't let the Sovereign's shadow break your stride."},
		],
	},
	"maren": {
		"title": "MERCHANT",
		"run_favor": {"id": "favor_maren", "title": "SAFE TRADE ROAD", "tag": "raider", "goal": 4, "desc": "Drive back 4 raiders during an expedition so caravans can reach Haven."},
		"perm_quest": {"id": "perm_maren", "title": "RELICS OF THE WILDS", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Reopen the Mossbound Sanctum trade route by defeating Bram."},
		"lines": [
			{"expr": "happy", "text": "Sunleaf Tonics, crisp fletching, and fresh armor—everything an adventurer needs before crossing the North Gate!"},
			{"expr": "warm", "text": "Folks arrive on the Continent every week for riches and fame, but Haven survives because of people who stay."},
			{"expr": "surprised", "text": "You actually brought back intact Aether Shards from the Wilds? Most runners barely keep their boots!"},
			{"expr": "warm", "text": "Take a breath between runs, alright? Even heroes deserve warm tea and honest company."},
		],
	},
	"vex": {
		"title": "GUILDMASTER",
		"run_favor": {"id": "favor_vex", "title": "VANGUARD TRIAL", "tag": "miniboss", "goal": 1, "desc": "Best Ironjaw Brute in an expedition to earn Guild Renown."},
		"perm_quest": {"id": "perm_vex", "title": "THE VERDANT CROWN", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Conquer Act 1 by felling Bram, the Mossbound Giant."},
		"lines": [
			{"expr": "serious", "text": "Sera and Kael are at your back for Act 1. Keep your formation tight—the Miasma makes beasts hit twice as wide."},
			{"expr": "neutral", "text": "The Guild posts bounties from across the Continent, but the Nameless Sovereign is the root of every contract."},
			{"expr": "happy", "text": "Good work out there. Your Renown is climbing fast—Haven's newcomers already whisper your name."},
			{"expr": "warm", "text": "Watch your partner's back, and they'll watch yours. That's how squads outlive legends."},
		],
	},
	"partner": {
		"title": "PARTNER",
		"run_favor": {"id": "favor_partner", "title": "SIDE BY SIDE", "tag": "raider", "goal": 3, "desc": "Clear 3 foes together in an expedition to sharpen our combo rhythm."},
		"perm_quest": {"id": "perm_partner", "title": "PROMISE FROM HOME", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Stand together against Bram and prove we belong on the Continent."},
		"lines": [
			{"expr": "warm", "text": "Feels like yesterday we were sparring with wooden swords behind our hometown ridge. Look at us now."},
			{"expr": "happy", "text": "Whatever waits past the North Gate—Miasma, giants, or a Sovereign with no name—I'm right beside you."},
			{"expr": "surprised", "text": "Did you see that counter-parry earlier? Teach me that timing back at the Haven Training Dummy!"},
			{"expr": "warm", "text": "I followed you to the Continent because I didn't want you carrying the whole world alone."},
		],
	},
}


static func _ensure_rel_dict() -> Dictionary:
	if SaveManager.current_data.is_empty():
		SaveManager.current_data = SaveManager.create_default_data(SaveManager.active_slot)
	var rv: Variant = SaveManager.current_data.get("relationships", {})
	if typeof(rv) != TYPE_DICTIONARY:
		SaveManager.current_data["relationships"] = {}
	return SaveManager.current_data["relationships"] as Dictionary


static func get_runs_played() -> int:
	if SaveManager.current_data.is_empty():
		return 0
	var fv: Variant = SaveManager.current_data.get("story_flags", {})
	if typeof(fv) != TYPE_DICTIONARY:
		return 0
	var flags: Dictionary = fv
	return int(flags.get("runs_attempted", 0))


static func get_entry(npc_id: String) -> Dictionary:
	var cid: String = npc_id.to_lower()
	var rels: Dictionary = _ensure_rel_dict()
	if not rels.has(cid) or typeof(rels[cid]) != TYPE_DICTIONARY:
		rels[cid] = {
			"hearts": 0,
			"points": 0,
			"bond": "friend",
			"talked": 0,
			"interactions": 0,
			"last_run_interacted": -1,
			"run_chats": 0,
			"last_chat_run": -1,
			"favors_done": 0,
		}
	return rels[cid] as Dictionary


static func get_hearts(npc_id: String) -> int:
	return clampi(int(get_entry(npc_id).get("hearts", 0)), 0, MAX_HEARTS)


static func get_bond(npc_id: String) -> String:
	return String(get_entry(npc_id).get("bond", "friend"))


static func set_partner_bond(bond_type: String) -> void:
	var entry: Dictionary = get_entry("partner")
	entry["bond"] = bond_type
	SaveManager.current_data["partner_bond"] = bond_type


static func add_affinity(npc_id: String, points: int) -> Dictionary:
	var entry: Dictionary = get_entry(npc_id)
	var old_h: int = int(entry.get("hearts", 0))
	var new_pts: int = mini(MAX_HEARTS * POINTS_PER_HEART, int(entry.get("points", 0)) + maxi(0, points))
	var new_h: int = mini(MAX_HEARTS, int(new_pts / POINTS_PER_HEART))
	entry["points"] = new_pts
	entry["hearts"] = new_h
	return {"old_hearts": old_h, "new_hearts": new_h, "leveled_up": new_h > old_h}


static func record_interaction(npc_id: String) -> Dictionary:
	var cid: String = npc_id.to_lower()
	var entry: Dictionary = get_entry(cid)
	var runs: int = get_runs_played()
	entry["interactions"] = int(entry.get("interactions", 0)) + 1
	var last_run: int = int(entry.get("last_run_interacted", -1))
	var gained: int = 0
	if runs > last_run:
		entry["last_run_interacted"] = runs
		# Permanent affinity grows as you keep crossing paths across runs
		gained = 10 + mini(6, runs)
	elif int(entry.get("interactions", 0)) == 1:
		entry["last_run_interacted"] = runs
		gained = 8
	var res: Dictionary = add_affinity(cid, gained)
	res["gained"] = gained
	return res


static func get_next_dialogue(npc_id: String, is_converse: bool = true) -> Dictionary:
	var cid: String = npc_id.to_lower()
	var entry: Dictionary = get_entry(cid)
	var talked: int = int(entry.get("talked", 0))
	entry["talked"] = talked + 1
	var lore: Dictionary = NPC_LORE.get(cid, NPC_LORE["lyraen"])
	var lines: Array = lore["lines"]
	var pick: Dictionary = lines[talked % lines.size()]

	var gained: int = 0
	if is_converse:
		var runs: int = get_runs_played()
		var last_cr: int = int(entry.get("last_chat_run", -1))
		var rchats: int = int(entry.get("run_chats", 0))
		if runs != last_cr:
			entry["last_chat_run"] = runs
			rchats = 0
		rchats += 1
		entry["run_chats"] = rchats
		# Meaningful conversations add permanent hidden affinity points
		gained = 6 if rchats <= 2 else 2

	var res: Dictionary = add_affinity(cid, gained)
	return {
		"expr": String(pick["expr"]),
		"text": String(pick["text"]),
		"hearts": int(res["new_hearts"]),
		"leveled_up": bool(res["leveled_up"]),
	}


static func get_heart_string(hearts: int) -> String:
	var out: String = ""
	for i in range(MAX_HEARTS):
		out += "♥ " if i < hearts else "♡ "
	return out.strip_edges()
