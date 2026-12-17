extends RefCounted

# Persistent NPC Relationship, Affinity & Lore Dialogue Manager (v2.0)
# - Affinity is deliberately harder to earn (45 pts/heart, smaller gains per run).
# - Every conversation imparts concrete lore about the world of Ashbound.
# - Most NPCs start cold, weary, or irritated by the overly optimistic protagonist,
#   softening at mid-hearts and revealing tragic backstories at high hearts.
# - Only Lyraen the Waykeeper is kind at the start—still believing in people's
#   goodness—yet even she begins to doubt at higher hearts.
# - Dungeon camp NPCs are distinct lost artisans & villagers (never Haven hub NPCs).

const SaveManager = preload("res://scripts/data/save_manager.gd")

const MAX_HEARTS: int = 5
const POINTS_PER_HEART: int = 45

const NPC_LORE: Dictionary = {
	"lyraen": {
		"board_quests": ["arcane_reckoning", "bram_sovereign"],
		"name": "Lyraen",
		"title": "WAYKEEPER",
		"role": "firekeeper",
		"tiers": {
			"low": [
				{
					"expr": "warm",
					"beats": [
						{"speaker": "npc", "expr": "warm", "text": "Your lantern still burns bright, Wayfarer. Most who cross the Threshold lose that warmth before their first return."},
						{"speaker": "hero", "expr": "warm", "text": "If I stop believing we can push the Ash back, then the Wilds have already won."},
						{"speaker": "npc", "expr": "warm", "text": "Hold to that. Before the Sundering, seven Waystones linked the valley towns in unbroken light. Haven's hearth is the last ember of that road—kept alive only by people who still care to try."},
					],
				},
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "warm", "text": "Do not let Borrak or Vex sour your spirit. Grief wears armor in Haven, and they mistake kindness for naivety."},
						{"speaker": "hero", "expr": "neutral", "text": "They talk like the world outside is already dead."},
						{"speaker": "npc", "expr": "warm", "text": "The Ashen Veil choked the sun forty winters ago, yes—when the Crown tried to bottle the deep-root fire. Yet flowers still split the flagstones. I still believe goodness outlives ruin."},
					],
				},
			],
			"mid": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "You keep bringing lost craftfolk back from the Wilds, and still you smile at the fire. Tell me honestly—does it never weigh on you?"},
						{"speaker": "hero", "expr": "warm", "text": "Every person we pull out of the dark proves the cycle isn't absolute."},
						{"speaker": "npc", "expr": "sad", "text": "I used to repeat that exact prayer to the First Flame. Lately, when the wind shifts from the Mossbound Sanctum, I hear the same voices we saved... and I wonder if the Veil only lends them back to us."},
					],
				},
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "The old chronicles say the Waykeepers were sworn never to extinguish a hearth, even when the town around it turned to cinders."},
						{"speaker": "hero", "expr": "neutral", "text": "Because as long as the fire burns, someone can find their way home."},
						{"speaker": "npc", "expr": "sad", "text": "Or because we are too afraid to admit the road leads nowhere. Forgive me... I am supposed to be the one who keeps your hope steady, yet today my hands are shaking."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I have never told anyone in Haven this. Before I tended this hearth, I kept the Waystone at Millbrook. I promised the villagers that if they stayed kind and shared their grain, the Veil would pass over us."},
						{"speaker": "hero", "expr": "sad", "text": "Lyraen... what happened to Millbrook?"},
						{"speaker": "npc", "expr": "sad", "text": "When the Ash-rot took the well, the gentlest people I knew locked the granary doors against their neighbors. I fled with a single coal in a clay jar. I cling to your optimism because if you break, I will have nothing left to believe in."},
					],
				},
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "Every time the roots drag you back to this circle, a little more ash settles in my chest. What if goodness isn't enough to mend a world built on a broken oath?"},
						{"speaker": "hero", "expr": "warm", "text": "Then we don't mend it alone. I'll carry the hope on the days you can't."},
						{"speaker": "npc", "expr": "warm", "text": "...You stubborn, impossible fool. Sit by the embers a moment. Perhaps I can bear to believe for one more dawn."},
					],
				},
			],
		},
	},
	"borrak": {
		"board_quests": ["sword_mastery", "bastion_crusher"],
		"name": "Borrak",
		"title": "BLACKSMITH",
		"role": "blacksmith",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Wipe that bright-eyed grin off your face before you step near my anvil. Cheerful rookies get their blades chipped and their throats opened in room two."},
						{"speaker": "hero", "expr": "warm", "text": "A sharp edge and a steady heart will carry me through, Borrak."},
						{"speaker": "npc", "expr": "stern", "text": "Hmph. The Deep-Forges of Ironvale said the same before the Cinder Tithe bled their mines dry. Steel doesn't care about your speeches—bring me iron ore or move along."},
					],
				},
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "You talk like we're on some storybook quest. Do you even know why the blades out in the Wilds rust black overnight?"},
						{"speaker": "hero", "expr": "neutral", "text": "The Ashfall corruption in the soil?"},
						{"speaker": "npc", "expr": "stern", "text": "Half-right. It's slag-ash from the Shattered Kiln—the Crown melted down every bell in the province to forge war-pikes, and the smoke poisoned the rain. Now stop preaching and check your rivets."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "Still breathing, eh? And you actually brought back cold-iron instead of excuses. Maybe you're not all hollow sunshine."},
						{"speaker": "hero", "expr": "warm", "text": "Does that mean I'm finally earning a compliment from the master smith?"},
						{"speaker": "npc", "expr": "neutral", "text": "Don't push your luck. The old guildmarks on these ruins—three rings over an anvil—belonged to the Oakhaven Smiths. Their alloy held an edge for a century. I'm trying to remember the temper."},
					],
				},
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "Here. I tightened the tang on your hilt while you were busy chatting with the Waykeeper. No charge."},
						{"speaker": "hero", "expr": "warm", "text": "Thank you, Borrak. You really do care whether I make it back."},
						{"speaker": "npc", "expr": "stern", "text": "I care that my steel doesn't end up buried under a moss-troll. Go on—keep your guard up, and quit smiling at monsters."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "You want to know why your optimism gets under my skin? Because my daughter, Astrid, sounded just like you."},
						{"speaker": "hero", "expr": "sad", "text": "Borrak... I didn't know you had a daughter."},
						{"speaker": "npc", "expr": "sad", "text": "When the Ashfall cracked the foundry roof in Oakhaven, she ran back inside to pull the apprentices free. Kept shouting that we'd rebuild by spring. The kiln collapsed before I could reach the door. All I pulled from the rubble was her hammer."},
					],
				},
				{
					"expr": "warm",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "Every blade I fold for you carries a sliver of Oakhaven iron I saved from that night. I hated watching another bright soul walk into the dark."},
						{"speaker": "hero", "expr": "warm", "text": "I'll carry Astrid's steel with honor, Borrak. And I'll come back."},
						{"speaker": "npc", "expr": "warm", "text": "You'd better, kid. I've got no more hammers left to bury."},
					],
				},
			],
		},
	},
	"maren": {
		"board_quests": ["marksman_trial", "raider_sweep"],
		"name": "Maren",
		"title": "MERCHANT",
		"role": "merchant",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Oh, wonderful—another wide-eyed savior who thinks good intentions pay for lamp oil. Gold first, speeches never."},
						{"speaker": "hero", "expr": "warm", "text": "If we clear the roads, trade will return to Haven, Maren."},
						{"speaker": "npc", "expr": "stern", "text": "To where? The Salt Road collapsed into the Mire ten years back, and the Silver River Guild drowned with its barges. Buy a tonic or stop blocking my counter."},
					],
				},
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "You actually gave away your spare rations to a stray scout? You're going to get yourself killed playing saint."},
						{"speaker": "hero", "expr": "neutral", "text": "People survive when we look out for each other."},
						{"speaker": "npc", "expr": "stern", "text": "People survive when they count their copper. The Merchant Houses of Valenwood thought charity would buy peace during the Ash-famine—they were looted before the first frost."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "Hmph. You're still irritatingly cheerful, Wayfarer, but I'll admit—your runs have kept more folk fed than my ledgers ever did."},
						{"speaker": "hero", "expr": "warm", "text": "Careful, Maren. That almost sounded like hope."},
						{"speaker": "npc", "expr": "neutral", "text": "Call it a hedged bet. These amber coins you find in the ruins? They're pre-Sundering Sun-Marks. Folk used to press them into a newborn's palm for luck. Strange how they still turn up in the mud."},
					],
				},
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "I set aside a cleaner vial of ember-salve under the counter. Don't tell Vex—he'll tax it as war-stock."},
						{"speaker": "hero", "expr": "warm", "text": "You're softening on me, Maren."},
						{"speaker": "npc", "expr": "neutral", "text": "I'm protecting my best customer. If you die out there, who else is fool enough to haul salvage out of the Mossbound Wilds?"},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I wasn't always this tight-fisted, you know. My older brother, Tomas, ran the caravan that brought me to Haven."},
						{"speaker": "hero", "expr": "sad", "text": "What happened to him on the road?"},
						{"speaker": "npc", "expr": "sad", "text": "The Toll-Wardens at the Ash-Gate demanded a Soul-Ember for passage, and we only had one. Tomas pressed it into my coat, smiled just like you do, and told me he'd take the mountain pass. The pass had been buried for a decade. He bought my life with a lie."},
					],
				},
				{
					"expr": "warm",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I count every coin because if I stop counting, I start thinking about what I'm worth—and whether I wasted the breath Tomas paid for."},
						{"speaker": "hero", "expr": "warm", "text": "You keep this whole camp supplied, Maren. He'd be proud of you."},
						{"speaker": "npc", "expr": "warm", "text": "...Shut up and take the extra salve. And don't you dare make me wait by the gate for nothing."},
					],
				},
			],
		},
	},
	"vex": {
		"board_quests": ["twin_blade_flurry", "deep_expedition"],
		"name": "Captain Vex",
		"title": "GUILDMASTER",
		"role": "guildmaster",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Stand straight, recruit. I've buried thirty idealists who marched through that portal convinced a pure heart stops a halberd."},
						{"speaker": "hero", "expr": "warm", "text": "I'm not marching blind, Captain. I'm learning every pattern out there."},
						{"speaker": "npc", "expr": "stern", "text": "Good. Because the Marauders aren't common bandits—they're remnants of the Iron Banner, driven mad when the Root-Wall cut off their supply lines. They fight like cornered wolves. Drop the optimism and read their steel."},
					],
				},
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "You're still trying to save every straggler you trip over? In war, sentiment is a bleed wound."},
						{"speaker": "hero", "expr": "neutral", "text": "If we leave the living behind, what exactly are we defending?"},
						{"speaker": "npc", "expr": "stern", "text": "A wall that still stands tomorrow. The Old Compact swore to protect every hamlet in the basin—and stretched itself so thin the Mossbound Giant walked straight through the center."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "Your footwork is cleaner than last week. You're timing your parries instead of flailing. I'll give you that much."},
						{"speaker": "hero", "expr": "warm", "text": "Coming from you, Captain, that's practically a medal."},
						{"speaker": "npc", "expr": "neutral", "text": "Don't let it swell your head. Before the Ashfall, the Guild trained Wardens to fight in paired formations—shield to break posture, ranger to cut the archers. You're rediscovering doctrine most forgot."},
					],
				},
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "Bram, the Mossbound Giant—he wasn't always a monster, you know. The older scouts say he was a Stone-Warden bound to guard the southern orchard."},
						{"speaker": "hero", "expr": "neutral", "text": "The Ash-rot twisted his oath into rage?"},
						{"speaker": "npc", "expr": "neutral", "text": "Roots grew through his iron plates until he forgot who he was protecting. Remember that when you face him. Even duty can rot if you hold it too long."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "You ask why I snap at anyone who talks about heroism. Eight years ago, I led the Fourth Vanguard into the Briar Trench."},
						{"speaker": "hero", "expr": "sad", "text": "Captain... you don't have to—"},
						{"speaker": "npc", "expr": "sad", "text": "No, hear it. The High Council ordered us to hold a crumbling bridge to buy time for a noble's silver wagons. I gave my men a bright, fearless speech—just like yours. Forty-two soldiers believed me. Only I crawled out of the mud."},
					],
				},
				{
					"expr": "warm",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I swore I'd never inspire anyone to die for a pretty lie again. Yet here you are, walking back out for lost weavers and tinkers with no crown paying you a cent."},
						{"speaker": "hero", "expr": "warm", "text": "Then fight beside me in spirit, Captain. No lies—just bringing people home."},
						{"speaker": "npc", "expr": "warm", "text": "Hah... steady your stance, Wayfarer. You've earned the salute of the Fourth."},
					],
				},
			],
		},
	},
	"aldric": {
		"board_quests": ["ironjaw_fall", "bram_sovereign"],
		"name": "Elder Aldric",
		"title": "CHRONICLER",
		"role": "elder",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Ah, the relentless optimist returns. Do you truly think swinging a sword in circles will rewrite forty years of ash and ruin?"},
						{"speaker": "hero", "expr": "warm", "text": "History only ends when everyone stops writing, Elder."},
						{"speaker": "npc", "expr": "stern", "text": "Pretty ink for a blank page. The Scholars of the Glass Spire wrote ten thousand volumes on how to tame the Deep-Root—and the Veil swallowed their library in a single night. Read the stones before you boast."},
					],
				},
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "You ask about the Portal? It is not a blessing, child. It is a scar."},
						{"speaker": "hero", "expr": "neutral", "text": "A scar left by the Sundering?"},
						{"speaker": "npc", "expr": "stern", "text": "When the First Waystone cracked, space folded around the old roads like burnt parchment. That is why every descent rearranges the ruins—and why fools who smile at the mist rarely keep their names."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "I owe you a small apology. You actually listen when I speak of the old world, rather than treating it as dead dust."},
						{"speaker": "hero", "expr": "warm", "text": "If we're going to heal the valley, we have to remember what it was."},
						{"speaker": "npc", "expr": "neutral", "text": "Before the Ashfall, the basin was called Veridia. Three guilds—Ironvale, Oakhaven, and the Glass Spire—shared the Waystone network. Their emblems still hide beneath the moss if you look closely."},
					],
				},
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "The lost craftfolk you've found in the Wilds—they aren't ghosts. Whole hamlets were cut off when the Waystones went dark."},
						{"speaker": "hero", "expr": "warm", "text": "Then there are more camps out there waiting for a path back."},
						{"speaker": "npc", "expr": "neutral", "text": "Perhaps. I had stopped adding new names to my ledger. You are making me sharpen my quill again, irritating child."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I sneer at your hope because I once carried it—and it cost me the only family I had."},
						{"speaker": "hero", "expr": "sad", "text": "Elder Aldric... what happened at the Glass Spire?"},
						{"speaker": "npc", "expr": "sad", "text": "My apprentice, Corin, begged me to seal the First Waystone before the ritual failed. I told him to have faith—that human brilliance would triumph. When the stone shattered, he shoved me behind a pillar and took the ash-blast full in the chest. I survived only to chronicle my own arrogance."},
					],
				},
				{
					"expr": "warm",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "Corin would have liked you, I think. Your hope isn't proud like mine was—it's stubborn, and it bleeds for others."},
						{"speaker": "hero", "expr": "warm", "text": "Then let's write a better chapter for him, Aldric."},
						{"speaker": "npc", "expr": "warm", "text": "Yes... pass me the fresh ink. For the first time in decades, I want to see how the page turns."},
					],
				},
			],
		},
	},
	"partner": {
		"board_quests": ["raider_purge", "stampede_breaker"],
		"name": "Companion",
		"title": "COMPANION",
		"role": "partner",
		"tiers": {
			"low": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "You really believe we can clear the whole Sanctum, don't you? Half of Haven thinks you're mad."},
						{"speaker": "hero", "expr": "warm", "text": "Good thing you're standing beside me anyway."},
						{"speaker": "npc", "expr": "neutral", "text": "Only because someone has to watch your blind side when the Ash-hounds flank. Keep your eyes on the telegraph."},
					],
				},
			],
			"mid": [
				{
					"expr": "warm",
					"beats": [
						{"speaker": "npc", "expr": "warm", "text": "I used to think the old ballads about the Veridian Wardens were fairy tales. Fighting beside you, I'm starting to see how they held the line."},
						{"speaker": "hero", "expr": "warm", "text": "We're not legends—just two people refusing to quit."},
						{"speaker": "npc", "expr": "warm", "text": "That's close enough for me. Let's push deeper."},
					],
				},
			],
			"high": [
				{
					"expr": "warm",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "Before I found Haven, I wandered the border marshes for a whole winter without speaking a word. I'd forgotten what it felt like to trust anyone at my back."},
						{"speaker": "hero", "expr": "warm", "text": "You're not wandering alone anymore."},
						{"speaker": "npc", "expr": "warm", "text": "No. Whatever waits beyond the Mossbound Sanctum, we face it together."},
					],
				},
			],
		},
	},
	# --- LOST ARTISANS & VILLAGERS ENCOUNTERED IN DUNGEON CAMPS (NEVER HUB NPCS) ---
	"orin": {
		"board_quests": [
			{
				"id": "orin_gearwork_salvage",
				"title": "ORIN'S GEARWORK SALVAGE",
				"region": "Verdant Wilds",
				"target_tag": "room_clear",
				"goal": 4,
				"xp": 95,
				"gold": 60,
				"ore": 3,
				"ember": 1,
				"desc": "My spring-gears scattered across four dungeon chambers when those raiders ambushed me! I've pinned 'Orin's Gearwork Salvage' to Haven's Quest Board—clear four rooms and I'll pay in ore and coin.",
			},
			"raider_sweep",
		],
		"name": "Orin",
		"title": "LOST TINKER",
		"role": "blacksmith",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Keep your voice down! You stomp into my scrap-camp grinning like a festival herald and you'll draw every Raider in the sector."},
						{"speaker": "hero", "expr": "warm", "text": "Sorry—I'm from Haven. I'm clearing a route so lost craftfolk like you can make it home."},
						{"speaker": "npc", "expr": "stern", "text": "Haven? That rumor's older than my bellows. I'm Orin, formerly of the Ironvale Gearworks. I'll hammer out your dents for ore, sure—just spare me the rescue speeches."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "You again? Alright, I admit it—you've thinned the patrols around my camp. First quiet sleep I've had in a month."},
						{"speaker": "hero", "expr": "warm", "text": "How long have you been repairing gear out here alone?"},
						{"speaker": "npc", "expr": "neutral", "text": "Since the Ironvale aqueduct snapped. The Crown sealed the sluice gates to keep the Ash-mist out, trapping the lower workshops inside. Most folk scattered into the ruins."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "My twin brother built the lock on our workshop door. When the Raiders came, he held the bar from the outside so I could crawl through the coal-chute with my tools."},
						{"speaker": "hero", "expr": "sad", "text": "Orin... I'm so sorry."},
						{"speaker": "npc", "expr": "warm", "text": "I stayed in these ruins because leaving felt like abandoning him. Maybe... maybe hammering steel for someone who actually fights back is a better way to honor him."},
					],
				},
			],
		},
	},
	"tamsin": {
		"board_quests": [
			{
				"id": "tamsin_prism_shards",
				"title": "TAMSIN'S PRISM SHARDS",
				"region": "Hollow Crossroads",
				"target_tag": "charger",
				"goal": 6,
				"xp": 115,
				"gold": 72,
				"ore": 2,
				"ember": 2,
				"desc": "Those miasma chargers shattered my kiln-lenses! I've sent word to Haven's Quest Board—'Tamsin's Prism Shards' is waiting for you there whenever you're ready to hunt them down.",
			},
			"stampede_breaker",
		],
		"name": "Tamsin",
		"title": "LOST GLASSBLOWER",
		"role": "merchant",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Don't touch the lanterns! Honestly, you wanderers march in here with that 'everything will be fine' look and knock over a week's worth of work."},
						{"speaker": "hero", "expr": "warm", "text": "Easy—I'm not a raider. Those glass flasks are remarkable out here in the Wilds."},
						{"speaker": "npc", "expr": "stern", "text": "Oakhaven Ember-Glass. It's the only thing that holds healing dew without the Ash turning it sour. Trade if you need supplies, then keep moving before you draw a patrol."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "You actually came back in one piece. And you didn't break a single vial this time."},
						{"speaker": "hero", "expr": "warm", "text": "I'm learning. Tell me about the Glassworks—were they near the Spire?"},
						{"speaker": "npc", "expr": "neutral", "text": "Right at its foot. We blew the prisms that focused Waystone light across the valley. When the Spire fell, the sand-kilns burned blue for seven days. Nothing grows there now."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I snapped at you because I hate false hope. My mother stayed behind in Oakhaven to pack the master lenses—she swore the Waykeepers would reopen the road by autumn."},
						{"speaker": "hero", "expr": "sad", "text": "And the road never opened."},
						{"speaker": "npc", "expr": "warm", "text": "No. I've been trading from ditch to ditch ever since. Still... seeing you keep every promise you make? It makes the dark feel a little less permanent."},
					],
				},
			],
		},
	},
	"bramwell": {
		"board_quests": [
			{
				"id": "bramwell_spore_harvest",
				"title": "BRAMWELL'S SPORE HARVEST",
				"region": "Sunken Bastion",
				"target_tag": "raider",
				"goal": 8,
				"xp": 120,
				"gold": 78,
				"ore": 2,
				"ember": 2,
				"desc": "Raiders looted my tonic satchels deeper in the ruins. I've posted 'Bramwell's Spore Harvest' on Haven's Quest Board—take it up back in camp and thin their ranks!",
			},
			"raider_purge",
		],
		"name": "Bramwell",
		"title": "LOST APOTHECARY",
		"role": "merchant",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Hmph. Another bright-faced adventurer who thinks courage cures Ash-lung. Spoiler: it doesn't."},
						{"speaker": "hero", "expr": "warm", "text": "I'm glad to find a healer still working out here. Are you stranded in these ruins?"},
						{"speaker": "npc", "expr": "stern", "text": "Stranded? I'm harvesting Glow-Moss before the spore-rot eats the last clean patch. Before the Sundering, the Abbey of St. Vael brewed enough tonic for the whole basin. Now it's just me and a cracked mortar."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "Your pulse is steady and you haven't coughed once. Either you're lucky or you're finally dodging the miasma clouds."},
						{"speaker": "hero", "expr": "warm", "text": "A bit of both. What actually causes the miasma in these lower rooms?"},
						{"speaker": "npc", "expr": "neutral", "text": "Buried Waystone shards leaking raw ember into stagnant water. The roots drink it, and the air turns violet. Take a tonic—you'll need it deeper in."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I used to be an optimistic fool like you. When the fever hit my village of Redbrook, I promised every family I'd find a cure before winter."},
						{"speaker": "hero", "expr": "sad", "text": "You did everything one person could, Bramwell."},
						{"speaker": "npc", "expr": "warm", "text": "I found the right moss three days after the last bell stopped ringing. I brew for wanderers now because I can't bear being three days late again. Stay alive, alright?"},
					],
				},
			],
		},
	},
	"sera": {
		"board_quests": [
			{
				"id": "sera_loom_threads",
				"title": "SERA'S LOOM THREADS",
				"region": "Sunken Bastion",
				"target_tag": "room_clear",
				"goal": 6,
				"xp": 135,
				"gold": 85,
				"ore": 3,
				"ember": 2,
				"desc": "My ward-silk spools are trapped across six cursed rooms. I've added 'Sera's Loom Threads' to Haven's Quest Board so you can claim a proper bounty for clearing them.",
			},
			"deep_expedition",
		],
		"name": "Sera",
		"title": "LOST WEAVER",
		"role": "firekeeper",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Keep your fire-sparks off my cloak-bolts. You stride in here beaming like this damp ruin is a tavern."},
						{"speaker": "hero", "expr": "warm", "text": "I'm just relieved to see a real campfire instead of raiders. I'm trying to open a path back to Haven."},
						{"speaker": "npc", "expr": "stern", "text": "Every wanderer promises a path back. I'm Sera—used to weave ward-thread for the Riverloom Guild before the bridges burned. Warm your hands if you must, then let me mend in peace."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "Here—sit by the embers. You've got Ash-dust in your collar again. Hand me your cloak."},
						{"speaker": "hero", "expr": "warm", "text": "Thank you, Sera. What is ward-thread woven from?"},
						{"speaker": "npc", "expr": "neutral", "text": "Silver-flax steeped in Waystone dew. In the old days, travelers wore it so the mist wouldn't twist their sense of direction. Hard to find clean flax now, though."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "I was harsh with you because my little brother wore a scarf I wove when he left to scout for Haven. He swore he'd be back in four days with lanterns."},
						{"speaker": "hero", "expr": "sad", "text": "Sera... I'm sorry he never made it back."},
						{"speaker": "npc", "expr": "warm", "text": "I found a frayed strip of silver-flax tied to a milepost two rooms south. That's why I keep this hearth lit—so nobody else's brother loses the road. Thank you for coming back every time."},
					],
				},
			],
		},
	},
	"doran": {
		"board_quests": [
			{
				"id": "doran_quarry_reckoning",
				"title": "DORAN'S QUARRY RECKONING",
				"region": "Sunken Bastion",
				"target_tag": "ironjaw",
				"goal": 1,
				"xp": 175,
				"gold": 110,
				"ore": 4,
				"ember": 3,
				"desc": "Ironjaw caved in my best quarry vein! I've nailed 'Doran's Quarry Reckoning' onto Haven's Quest Board—pick it up there and bring that brute down.",
			},
			"ironjaw_fall",
			"bastion_crusher",
		],
		"name": "Doran",
		"title": "LOST QUARRYMAN",
		"role": "firekeeper",
		"tiers": {
			"low": [
				{
					"expr": "stern",
					"beats": [
						{"speaker": "npc", "expr": "stern", "text": "Heh. Look at that grin. You've never hauled granite in the Ash-rain, have you?"},
						{"speaker": "hero", "expr": "warm", "text": "No—but I've bled for every room between here and Haven. You're welcome to come back with me when the road is clear."},
						{"speaker": "npc", "expr": "stern", "text": "Save it. My crew cut the very flagstones you're standing on for the Old Kingdom's sanctuary roads. When the quake hit, the ceiling sealed the quarry mouth. Rest by my fire if you're hurt, kid, and quit acting like the sky's blue."},
					],
				},
			],
			"mid": [
				{
					"expr": "neutral",
					"beats": [
						{"speaker": "npc", "expr": "neutral", "text": "You're tougher than you look, Wayfarer. Most folk who talk as bright as you crack on the first stone."},
						{"speaker": "hero", "expr": "warm", "text": "Did your quarry also cut the Waystones?"},
						{"speaker": "npc", "expr": "neutral", "text": "Aye—black basalt from the Deep Shelf. They hummed when you struck them with a bronze chisel. The mages said the stone remembered sunlight. Never believed 'em until the Ashfall came."},
					],
				},
			],
			"high": [
				{
					"expr": "sad",
					"beats": [
						{"speaker": "npc", "expr": "sad", "text": "Sixteen quarrymen went into the south shaft when the Sundering shook the hills. I was the foreman—I told 'em the timber braces would hold, smiled right in their faces."},
						{"speaker": "hero", "expr": "sad", "text": "You couldn't have known the whole basin would fracture, Doran."},
						{"speaker": "npc", "expr": "warm", "text": "I dug with bare hands for three days till my nails split. Kept this campfire burning near the collapse ever since. Maybe... maybe it's time I stopped waiting for ghosts and helped the living walk out."},
					],
				},
			],
		},
	},
}

const WARD_RESCUE_EXCHANGES: Array[Dictionary] = [
	{
		"beats": [
			{"speaker": "npc", "expr": "surprised", "text": "You actually fought through all three waves for a trapped artisan? I thought everyone left in the Wilds was either a raider or a ghost!"},
			{"speaker": "hero", "expr": "warm", "text": "Catch your breath—the room is clear. Follow the Waystone markers back toward Haven."},
			{"speaker": "npc", "expr": "warm", "text": "Take my pack of salvage. Before the Ashfall, our village shared what we had when the road got dark. Thank you for proving someone still remembers."},
		],
	},
	{
		"beats": [
			{"speaker": "npc", "expr": "sad", "text": "When the Iron Banner raiders cornered my camp, I figured this was the end of my ledger. Why risk your neck for a stranger?"},
			{"speaker": "hero", "expr": "warm", "text": "Because the Wilds have taken enough good people already. Can you walk?"},
			{"speaker": "npc", "expr": "warm", "text": "Aye—and I'll make it to the next camp. Take these coins and embers; they'll do more good in your hands than buried with me."},
		],
	},
	{
		"beats": [
			{"speaker": "npc", "expr": "surprised", "text": "Steady steel and a calm head—you fight like the old Veridian Wardens my grandfather used to carve on our lintels!"},
			{"speaker": "hero", "expr": "warm", "text": "Just making sure you get home in one piece. Stay low until you reach the hearth."},
			{"speaker": "npc", "expr": "warm", "text": "I'll spread word to the other lost craftfolk in the ruins. Take this bundle—and don't lose that stubborn hope of yours."},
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
	var flags: Dictionary = fv as Dictionary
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
	var new_h: int = mini(MAX_HEARTS, int(floorf(float(new_pts) / float(POINTS_PER_HEART))))
	entry["points"] = new_pts
	entry["hearts"] = new_h
	return {"old_hearts": old_h, "new_hearts": new_h, "leveled_up": new_h > old_h, "points": new_pts}


static func record_interaction(npc_id: String) -> Dictionary:
	var cid: String = npc_id.to_lower()
	var entry: Dictionary = get_entry(cid)
	var runs: int = get_runs_played()
	entry["interactions"] = int(entry.get("interactions", 0)) + 1
	var last_run: int = int(entry.get("last_run_interacted", -1))
	var gained: int = 0
	if runs > last_run:
		entry["last_run_interacted"] = runs
		gained = 3
	elif int(entry.get("interactions", 0)) == 1:
		entry["last_run_interacted"] = runs
		gained = 2
	var res: Dictionary = add_affinity(cid, gained)
	res["gained"] = gained
	return res


static func _pick_tier_lines(lore: Dictionary, hearts: int) -> Array:
	var tiers_v: Variant = lore.get("tiers", {})
	if typeof(tiers_v) == TYPE_DICTIONARY:
		var tiers: Dictionary = tiers_v as Dictionary
		var tier_key: String = "low"
		if hearts >= 4:
			tier_key = "high"
		elif hearts >= 2:
			tier_key = "mid"
		var t_lines_v: Variant = tiers.get(tier_key, [])
		if typeof(t_lines_v) == TYPE_ARRAY and not (t_lines_v as Array).is_empty():
			return t_lines_v as Array
		var fallback_v: Variant = tiers.get("low", [])
		if typeof(fallback_v) == TYPE_ARRAY:
			return fallback_v as Array
	var legacy_v: Variant = lore.get("lines", [])
	if typeof(legacy_v) == TYPE_ARRAY:
		return legacy_v as Array
	return []


static func get_next_dialogue(npc_id: String, is_converse: bool = true) -> Dictionary:
	var cid: String = npc_id.to_lower()
	var entry: Dictionary = get_entry(cid)
	var talked: int = int(entry.get("talked", 0))
	var cur_hearts: int = clampi(int(entry.get("hearts", 0)), 0, MAX_HEARTS)
	entry["talked"] = talked + 1

	var lore_v: Variant = NPC_LORE.get(cid, NPC_LORE["lyraen"])
	var lore: Dictionary = lore_v as Dictionary
	var lines: Array = _pick_tier_lines(lore, cur_hearts)
	if lines.is_empty():
		lines = _pick_tier_lines(NPC_LORE["lyraen"], cur_hearts)
	var pick: Dictionary = lines[talked % lines.size()]

	# Harder affinity progression: +4 on first real conversation per run, +1 on follow-ups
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
		gained = 4 if rchats == 1 else 1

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
