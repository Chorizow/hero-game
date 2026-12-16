extends RefCounted

# Permanent Relationship & Lore Manager for Ashbound (Act 1):
# - Tracks 0-5 Hearts (20 hidden affinity points/heart) per NPC & Partner
# - Multi-beat two-way conversations where our protagonist brings genuine
#   warmth, quiet courage, and Himmel-like hope into a grim, ash-choked world.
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
			{
				"expr": "warm",
				"text": "The ash never truly stops falling out here. Most who wash ashore stop looking at the sky by their third night.",
				"beats": [
					{"speaker": "npc", "expr": "serious", "text": "The ash never truly stops falling out here. Most who wash ashore stop looking at the sky by their third night."},
					{"speaker": "hero", "expr": "warm", "text": "Then I'll keep looking up for both of us, Lyraen. Even behind all that gray, the stars didn't leave—they're just waiting for us to clear the air."},
					{"speaker": "npc", "expr": "warm", "text": "...You say impossible things so lightly. Still, when the Waystone pulls you back to Haven, the hearth burns a little warmer."},
				],
			},
			{
				"expr": "serious",
				"text": "Every time the earth drags you home from the Wilds, it takes a toll. Doesn't being trapped in this cycle frighten you?",
				"beats": [
					{"speaker": "npc", "expr": "serious", "text": "Every time the earth drags you home from the Wilds, it takes a toll. Doesn't being trapped in this cycle frighten you?"},
					{"speaker": "hero", "expr": "happy", "text": "Of course it does. But if I get to stand back up, it means nobody I promised to help has to be left behind. That's not a curse I'm going to waste."},
					{"speaker": "npc", "expr": "happy", "text": "Hah... you really are something else. Keep your flame close out there—Haven needs it."},
				],
			},
			{
				"expr": "neutral",
				"text": "Bram was once a gentle guardian of the Verdant Wilds before the Miasma hollowed him out. Putting him to rest will not be easy.",
				"beats": [
					{"speaker": "npc", "expr": "neutral", "text": "Bram was once a gentle guardian of the Verdant Wilds before the Miasma hollowed him out. Putting him to rest will not be easy."},
					{"speaker": "hero", "expr": "warm", "text": "Then we won't treat him like a monster. We'll free him with respect, and make sure people still remember who he was before the dark took hold."},
					{"speaker": "npc", "expr": "warm", "text": "Yes... he would have liked you, I think. May the Waystones keep your path clear."},
				],
			},
			{
				"expr": "happy",
				"text": "I used to think tending the Waystone was just keeping a candle lit in a tomb. Lately, it feels like waiting for dawn.",
				"beats": [
					{"speaker": "npc", "expr": "warm", "text": "I used to think tending the Waystone was just keeping a candle lit in a tomb. Lately, it feels like waiting for dawn."},
					{"speaker": "hero", "expr": "happy", "text": "You kept the light alive long enough for us to find it, Lyraen. When the dawn finally breaks, you deserve to see it first."},
				],
			},
		],
	},
	"borrak": {
		"title": "BLACKSMITH",
		"run_favor": {"id": "favor_borrak", "title": "IRONJAW'S SCRAP", "tag": "miniboss", "goal": 1, "desc": "Defeat Ironjaw Brute inside an expedition to recover pure anvil steel."},
		"perm_quest": {"id": "perm_borrak", "title": "FORGE OF THE CONTINENT", "tag": "charger", "goal": 4, "desc": "Permanent Quest: Fell 4 armored Chargers across runs to temper Haven's master anvil."},
		"lines": [
			{
				"expr": "neutral",
				"text": "Bah—everything out in the Wilds rusts to dust in a week. Half the time I wonder why I bother hammering steel in a dying land.",
				"beats": [
					{"speaker": "npc", "expr": "serious", "text": "Bah—everything out in the Wilds rusts to dust in a week. Half the time I wonder why I bother hammering steel in a dying land."},
					{"speaker": "hero", "expr": "warm", "text": "Because the blade you forged kept a pilgrim alive yesterday, Borrak. Even if the iron wears down, the people it saves get another tomorrow."},
					{"speaker": "npc", "expr": "happy", "text": "...Hmph. Smooth talk won't get you a discount, kid. Bring me Ore and Aether, and I'll make sure your next blueprint cuts straight through the dark."},
				],
			},
			{
				"expr": "happy",
				"text": "You always come back covered in soot and mud, grinning like you just went for a stroll. Ain't you ever tired?",
				"beats": [
					{"speaker": "npc", "expr": "neutral", "text": "You always come back covered in soot and mud, grinning like you just went for a stroll. Ain't you ever tired?"},
					{"speaker": "hero", "expr": "happy", "text": "Dead tired! Honestly, the smell of your forge fire and hot iron is the best part of coming home. Makes Haven feel alive."},
					{"speaker": "npc", "expr": "warm", "text": "Ha! Alright, pull up a stool by the embers when you've got a minute. An old smith can always spare some warmth."},
				],
			},
			{
				"expr": "serious",
				"text": "The Miasma eats ordinary iron overnight. Only Aether-tempered blueprints hold their edge when you push deep into the Wilds.",
				"beats": [
					{"speaker": "npc", "expr": "serious", "text": "The Miasma eats ordinary iron overnight. Only Aether-tempered blueprints hold their edge when you push deep into the Wilds."},
					{"speaker": "hero", "expr": "warm", "text": "Then I'll keep bringing back every shard I find. When this is over, you're going to be remembered as the smith who armed the dawn."},
				],
			},
		],
	},
	"maren": {
		"title": "MERCHANT",
		"run_favor": {"id": "favor_maren", "title": "SAFE TRADE ROAD", "tag": "raider", "goal": 4, "desc": "Drive back 4 raiders during an expedition so caravans can reach Haven."},
		"perm_quest": {"id": "perm_maren", "title": "RELICS OF THE WILDS", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Reopen the Mossbound Sanctum trade route by defeating Bram."},
		"lines": [
			{
				"expr": "warm",
				"text": "I keep the lantern lit at my stall even when no caravans make it through. Folks pass by slower when the square isn't pitch-black.",
				"beats": [
					{"speaker": "npc", "expr": "warm", "text": "I keep the lantern lit at my stall even when no caravans make it through. Folks pass by slower when the square isn't pitch-black."},
					{"speaker": "hero", "expr": "happy", "text": "That's a wonderful thing to do, Maren. It's the small kindnesses like a warm lantern that remind everyone why we're fighting to save this place."},
					{"speaker": "npc", "expr": "happy", "text": "Oh, stop it—you'll make an old peddler misty-eyed! Take a starter blade on the house whenever you need one, friend."},
				],
			},
			{
				"expr": "surprised",
				"text": "Most runners come through my stall looking for glory or a pile of gold. You're the only one who asks if my tea kettle's holding up.",
				"beats": [
					{"speaker": "npc", "expr": "surprised", "text": "Most runners come through my stall looking for glory or a pile of gold. You're the only one who asks if my tea kettle's holding up."},
					{"speaker": "hero", "expr": "warm", "text": "Well, a good cup of tea after a rough expedition is worth more than a chest of gold! Once we clear the Sanctum road, we'll get you proper Sunleaf again."},
					{"speaker": "npc", "expr": "warm", "text": "I'm holding you to that promise! Come back safe, alright?"},
				],
			},
			{
				"expr": "happy",
				"text": "Folks arrive on the Continent for riches and fame, but Haven only survives because of people who choose to stay and care.",
				"beats": [
					{"speaker": "npc", "expr": "warm", "text": "Folks arrive on the Continent for riches and fame, but Haven only survives because of people who choose to stay and care."},
					{"speaker": "hero", "expr": "happy", "text": "Then we're in good company, Maren. Let's make Haven a place people actually want to come home to."},
				],
			},
		],
	},
	"vex": {
		"title": "GUILDMASTER",
		"run_favor": {"id": "favor_vex", "title": "VANGUARD TRIAL", "tag": "miniboss", "goal": 1, "desc": "Best Ironjaw Brute in an expedition to earn Guild Renown."},
		"perm_quest": {"id": "perm_vex", "title": "THE VERDANT CROWN", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Conquer Act 1 by felling Bram, the Mossbound Giant."},
		"lines": [
			{
				"expr": "serious",
				"text": "I've buried half a dozen squads in these Wilds. Hope is a dangerous habit when the fog closes in.",
				"beats": [
					{"speaker": "npc", "expr": "serious", "text": "I've buried half a dozen squads in these Wilds. Hope is a dangerous habit when the fog closes in."},
					{"speaker": "hero", "expr": "warm", "text": "Maybe. But nobody ever survived a night this long by giving up before sunrise, Captain. Look at your recruits—they stand taller when you're in the yard."},
					{"speaker": "npc", "expr": "warm", "text": "...Heh. Stubborn idealist. Alright—take up to three of my best with you. Bring every last one of them back breathing."},
				],
			},
			{
				"expr": "happy",
				"text": "Funny thing—my rookies used to freeze up at the North Gate. Now they're practically volunteering to march behind you.",
				"beats": [
					{"speaker": "npc", "expr": "happy", "text": "Funny thing—my rookies used to freeze up at the North Gate. Now they're practically volunteering to march behind you."},
					{"speaker": "hero", "expr": "happy", "text": "It's easier to be brave when you know someone's watching your back. I'll look after them out there, Vex."},
					{"speaker": "npc", "expr": "warm", "text": "I know you will. That's why the Guild stands with you."},
				],
			},
			{
				"expr": "neutral",
				"text": "The Nameless Sovereign wants this whole Continent numb and broken. Every room you clear is a crack in that armor.",
				"beats": [
					{"speaker": "npc", "expr": "serious", "text": "The Nameless Sovereign wants this whole Continent numb and broken. Every room you clear is a crack in that armor."},
					{"speaker": "hero", "expr": "warm", "text": "Then we'll keep chipping away—one room, one rescued traveler, one sunrise at a time."},
				],
			},
		],
	},
	"aldric": {
		"title": "HAVEN ELDER",
		"run_favor": {"id": "favor_aldric", "title": "LIGHT THE PATH", "tag": "raider", "goal": 3, "desc": "Drive back 3 raiders in the Wilds so lost travelers can spot Haven's beacon."},
		"perm_quest": {"id": "perm_aldric", "title": "DAWN OVER HAVEN", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Clear the Mossbound Sanctum and restore hope to Act 1."},
		"lines": [
			{
				"expr": "warm",
				"text": "My eyes aren't what they were, young friend, yet I swear the mist beyond the gate looks thinner whenever you laugh.",
				"beats": [
					{"speaker": "npc", "expr": "warm", "text": "My eyes aren't what they were, young friend, yet I swear the mist beyond the gate looks thinner whenever you laugh."},
					{"speaker": "hero", "expr": "happy", "text": "We're all stuck in this ash together, Elder—we might as well keep each other's spirits warm until we find the way out."},
					{"speaker": "npc", "expr": "happy", "text": "Spoken like a true hero. Not the kind carved in cold marble, but the kind people actually remember with a smile."},
				],
			},
		],
	},
	"partner": {
		"title": "COMPANION",
		"run_favor": {"id": "favor_partner", "title": "SIDE BY SIDE", "tag": "raider", "goal": 3, "desc": "Clear 3 foes together in an expedition to sharpen our combo rhythm."},
		"perm_quest": {"id": "perm_partner", "title": "PROMISE FROM HOME", "tag": "boss_bram", "goal": 1, "desc": "Permanent Quest: Stand together against Bram and prove we belong on the Continent."},
		"lines": [
			{
				"expr": "warm",
				"text": "Hey... be honest with me for a second. You're always cheering everyone else up in Haven. Are you really okay out here?",
				"beats": [
					{"speaker": "npc", "expr": "serious", "text": "Hey... be honest with me for a second. You're always cheering everyone else up in Haven. Are you really okay out here?"},
					{"speaker": "hero", "expr": "warm", "text": "Honestly? This place is rough, and some days the ash feels heavy. But looking over and seeing you ready to charge in beside me makes it all bearable."},
					{"speaker": "npc", "expr": "happy", "text": "Good—because I didn't follow you into this hell to watch you carry it by yourself. Next run, we split the trouble fifty-fifty!"},
				],
			},
			{
				"expr": "happy",
				"text": "You know what's wild? That pilgrim we pulled out of the Wilds was smiling by the time we reached the door. You do that to people.",
				"beats": [
					{"speaker": "npc", "expr": "happy", "text": "You know what's wild? That pilgrim we pulled out of the Wilds was smiling by the time we reached the door. You do that to people."},
					{"speaker": "hero", "expr": "happy", "text": "That was all of us! When someone's cornered in the dark, just showing up and refusing to leave them there changes everything."},
					{"speaker": "npc", "expr": "warm", "text": "Heh... alright, hero. Lead the way—I've got your flank."},
				],
			},
			{
				"expr": "warm",
				"text": "When we finally break the Sovereign's curse and get out of this gray wasteland... what's the first thing you want to do?",
				"beats": [
					{"speaker": "npc", "expr": "warm", "text": "When we finally break the Sovereign's curse and get out of this gray wasteland... what's the first thing you want to do?"},
					{"speaker": "hero", "expr": "happy", "text": "Throw a proper feast in Haven square—invite Lyraen, Borrak, Maren, Vex, every traveler we saved—and sit under a clear blue sky."},
					{"speaker": "npc", "expr": "happy", "text": "Count me in. Let's go earn that sky."},
				],
			},
		],
	},
	"ward": {
		"title": "RESCUED TRAVELER",
		"run_favor": {"id": "favor_ward", "title": "SAFE PASSAGE", "tag": "raider", "goal": 2, "desc": "Keep the Wilds clear for stranded travelers."},
		"perm_quest": {"id": "perm_ward", "title": "HOPE IN THE ASH", "tag": "boss_bram", "goal": 1, "desc": "Defeat Bram to open the road back to Haven."},
		"lines": [],
	},
}

const WARD_RESCUE_EXCHANGES: Array[Dictionary] = [
	{
		"beats": [
			{"speaker": "npc", "expr": "warm", "text": "I... I thought that was the end. Nobody ever stops to help strangers in the Miasma—why did you risk your neck for me?"},
			{"speaker": "hero", "expr": "happy", "text": "Because you were here, and you needed a hand! Take a breath—the worst is over. Follow the lit stones south and you'll make it straight to Haven."},
			{"speaker": "npc", "expr": "happy", "text": "Thank you... truly. Please take what I was carrying—and if I make it through this, I'll never forget the smile that pulled me out of the dark."},
		],
	},
	{
		"beats": [
			{"speaker": "npc", "expr": "serious", "text": "My lantern went out an hour ago. When those things closed in, I was sure the Continent had swallowed me for good..."},
			{"speaker": "hero", "expr": "warm", "text": "Not on my watch. You're still standing, and Haven's hearth is warm. Rest up once you're back—I'll tell Maren to put the kettle on for you."},
			{"speaker": "npc", "expr": "happy", "text": "Hah... you actually made me laugh in the middle of a dungeon. Stay safe out there, friend!"},
		],
	},
	{
		"beats": [
			{"speaker": "npc", "expr": "warm", "text": "You fought through all three waves just to keep one lost scout alive? Even in this hell, there are still real heroes..."},
			{"speaker": "hero", "expr": "happy", "text": "Just doing what anyone would hope for if they were in your boots. Keep your head up—we're going to get everyone out of this ash."},
			{"speaker": "npc", "expr": "happy", "text": "I believe you. I really do. Take my supply cache—you'll put it to better use than I could!"},
		],
	},
]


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
	if lines.is_empty():
		lines = NPC_LORE["lyraen"]["lines"]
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
		gained = 6 if rchats <= 2 else 2

	var res: Dictionary = add_affinity(cid, gained)
	var beats_v: Variant = pick.get("beats", [])
	var beats: Array = []
	if typeof(beats_v) == TYPE_ARRAY and not (beats_v as Array).is_empty():
		beats = (beats_v as Array).duplicate(true)
	else:
		beats = [{"speaker": "npc", "expr": String(pick.get("expr", "warm")), "text": String(pick.get("text", ""))}]
	return {
		"expr": String(pick.get("expr", "warm")),
		"text": String(pick.get("text", "")),
		"beats": beats,
		"hearts": int(res["new_hearts"]),
		"leveled_up": bool(res["leveled_up"]),
	}


static func get_ward_rescue_beats() -> Array:
	var idx: int = randi() % WARD_RESCUE_EXCHANGES.size()
	var ex: Dictionary = WARD_RESCUE_EXCHANGES[idx]
	return (ex["beats"] as Array).duplicate(true)


static func get_heart_string(hearts: int) -> String:
	var out: String = ""
	for i in range(MAX_HEARTS):
		out += "♥ " if i < hearts else "♡ "
	return out.strip_edges()
