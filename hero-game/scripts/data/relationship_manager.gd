extends RefCounted

# Stardew-inspired Relationship & Lore Manager for The Continent (Act 1):
# - Tracks 0-5 Hearts (20 points/heart) per NPC & Partner
# - Favorite gifts (Iron Ore, Aether Shards)
# - Run Favors -> Permanent Quests progression
# - Gender-neutral Partner Bond Choice at 3+ Hearts (Sworn Best Friends vs. Romance)

const SaveManager = preload("res://scripts/data/save_manager.gd")

const MAX_HEARTS: int = 5
const POINTS_PER_HEART: int = 20

const NPC_LORE: Dictionary = {
	"lyraen": {
		"title": "WAYKEEPER",
		"favorite_gift": "ember_shard",
		"run_favor": {"id": "favor_lyraen", "title": "PURGE MIASMA FOES", "tag": "raider", "goal": 3, "desc": "Clear 3 corrupted foes in a single run to calm the Waystone."},
		"perm_quest": {"id": "perm_lyraen", "title": "BRAM'S LAST MERCY", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Free Bram, the Mossbound Giant, from the Nameless Sovereign's Miasma."},
		"lines": [
			{"expr": "warm", "text": "The Waystones hum softly whenever you return to Haven. Even the Continent remembers kindness."},
			{"expr": "serious", "text": "People ask for the name of the Sovereign behind the Miasma. No chronicle preserves it—their true name is lost to time."},
			{"expr": "neutral", "text": "Bram was once a gentle guardian of the Verdant Wilds. Defeating him in the Sanctum is not cruelty—it is release."},
			{"expr": "happy", "text": "With every expedition you brave, the light around Haven grows steadier. I am grateful you came to the Continent."},
		],
	},
	"borrak": {
		"title": "BLACKSMITH",
		"favorite_gift": "iron_ore",
		"run_favor": {"id": "favor_borrak", "title": "IRONJAW'S SCRAP", "tag": "miniboss", "goal": 1, "desc": "Defeat Ironjaw Brute inside an expedition to recover pure anvil steel."},
		"perm_quest": {"id": "perm_borrak", "title": "FORGE OF THE CONTINENT", "tag": "charger", "goal": 4, "desc": "Permanent Quest: Fell 4 armored Chargers across runs to temper Haven's master anvil."},
		"lines": [
			{"expr": "neutral", "text": "Six weapon arts, each with its own weight. Hold your strike past a breath and feel the steel bite deep!"},
			{"expr": "happy", "text": "Ha! Travelers from a dozen distant shores pass through my forge, chasing glory—yet you actually keep your edge sharp."},
			{"expr": "serious", "text": "That Miasma rusts ordinary iron overnight. Only Aether-tempered blades hold true inside the Wilds."},
			{"expr": "warm", "text": "You and your partner remind me of my old vanguard days. Don't let the Sovereign's shadow break your stride."},
		],
	},
	"maren": {
		"title": "MERCHANT",
		"favorite_gift": "ember_shard",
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
		"favorite_gift": "iron_ore",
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
		"favorite_gift": "ember_shard",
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


static func get_entry(npc_id: String) -> Dictionary:
	var cid: String = npc_id.to_lower()
	var rels: Dictionary = _ensure_rel_dict()
	if not rels.has(cid) or typeof(rels[cid]) != TYPE_DICTIONARY:
		rels[cid] = {"hearts": 0, "points": 0, "bond": "friend", "talked": 0, "gifted": 0, "favors_done": 0}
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
	var new_pts: int = mini(MAX_HEARTS * POINTS_PER_HEART, int(entry.get("points", 0)) + points)
	var new_h: int = mini(MAX_HEARTS, int(new_pts / POINTS_PER_HEART))
	entry["points"] = new_pts
	entry["hearts"] = new_h
	return {"old_hearts": old_h, "new_hearts": new_h, "leveled_up": new_h > old_h}


static func get_next_dialogue(npc_id: String) -> Dictionary:
	var cid: String = npc_id.to_lower()
	var entry: Dictionary = get_entry(cid)
	var talked: int = int(entry.get("talked", 0))
	entry["talked"] = talked + 1
	var lore: Dictionary = NPC_LORE.get(cid, NPC_LORE["lyraen"])
	var lines: Array = lore["lines"]
	var pick: Dictionary = lines[talked % lines.size()]
	var res: Dictionary = add_affinity(cid, 8)
	return {
		"expr": String(pick["expr"]),
		"text": String(pick["text"]),
		"hearts": int(res["new_hearts"]),
		"leveled_up": bool(res["leveled_up"]),
	}


static func give_gift(npc_id: String, resource_key: String, prog: Node) -> Dictionary:
	var cid: String = npc_id.to_lower()
	if prog == null or not ("resources" in prog):
		return {"ok": false, "expr": "neutral", "text": "No supplies to gift right now."}
	var avail: int = int(prog.resources.get(resource_key, 0))
	if avail <= 0:
		return {"ok": false, "expr": "neutral", "text": "You don't have any %s left to gift." % resource_key.replace("_", " ").capitalize()}

	prog.resources[resource_key] = avail - 1
	if prog.has_signal("progression_changed"):
		prog.progression_changed.emit()

	var lore: Dictionary = NPC_LORE.get(cid, NPC_LORE["lyraen"])
	var is_fav: bool = (String(lore.get("favorite_gift", "")) == resource_key)
	var pts: int = 20 if is_fav else 10
	var entry: Dictionary = get_entry(cid)
	entry["gifted"] = int(entry.get("gifted", 0)) + 1
	var res: Dictionary = add_affinity(cid, pts)
	var txt: String = "Wait—is this really for me?! You remembered my favorite! Thank you!" if is_fav else "Thoughtful of you to share from your pack. I appreciate it."
	return {
		"ok": true,
		"expr": "happy" if is_fav else "warm",
		"text": txt,
		"hearts": int(res["new_hearts"]),
		"leveled_up": bool(res["leveled_up"]),
	}


static func get_heart_string(hearts: int) -> String:
	var out: String = ""
	for i in range(MAX_HEARTS):
		out += "♥ " if i < hearts else "♡ "
	return out.strip_edges()
