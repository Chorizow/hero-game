extends RefCounted

# 32-Bit Character Model Portraits (Ashbound):
# Uses the actual in-game 32-bit character sprite sheets (first front-facing
# 36x36 idle frame) scaled up with Nearest filtering so dialogue boxes and NPC
# menus match the exact in-game character models instead of AI-generated busts.

const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")
const AppearanceData = preload("res://scripts/data/appearance_data.gd")
const SaveManager = preload("res://scripts/data/save_manager.gd")

static var _cache: Dictionary = {}

const SPRITE_SHEET_PATHS: Dictionary = {
	"hero": "res://assets/textures/hero_sheet.png",
	"lyraen": "res://assets/textures/npc_firekeeper_sheet.png",
	"firekeeper": "res://assets/textures/npc_firekeeper_sheet.png",
	"maren": "res://assets/textures/npc_merchant_sheet.png",
	"merchant": "res://assets/textures/npc_merchant_sheet.png",
	"borrak": "res://assets/textures/npc_blacksmith_sheet.png",
	"blacksmith": "res://assets/textures/npc_blacksmith_sheet.png",
	"vex": "res://assets/textures/npc_guildmaster_sheet.png",
	"guildmaster": "res://assets/textures/npc_guildmaster_sheet.png",
	"aldric": "res://assets/textures/npc_elder_sheet.png",
	"elder": "res://assets/textures/npc_elder_sheet.png",
	"guide": "res://assets/textures/npc_elder_sheet.png",
	"partner": "res://assets/textures/companion_sheet.png",
	"ward": "res://assets/textures/npc_merchant_sheet.png",
	"orin": "res://assets/textures/npc_blacksmith_sheet.png",
	"tamsin": "res://assets/textures/npc_merchant_sheet.png",
	"bramwell": "res://assets/textures/npc_elder_sheet.png",
	"sera": "res://assets/textures/npc_firekeeper_sheet.png",
	"doran": "res://assets/textures/npc_guildmaster_sheet.png",
	"solis": "res://assets/textures/companion_mage_sheet.png",
	"mage": "res://assets/textures/companion_mage_sheet.png",
	"lyra": "res://assets/textures/companion_ranger_sheet.png",
	"ranger": "res://assets/textures/companion_ranger_sheet.png",
	"nyx": "res://assets/textures/companion_rogue_sheet.png",
	"rogue": "res://assets/textures/companion_rogue_sheet.png",
	"fighter": "res://assets/textures/companion_fighter_sheet.png",
}


static func get_portrait(npc_id: String, _expression: String = "neutral") -> Texture2D:
	var cid: String = npc_id.to_lower().strip_edges()

	# Dynamic custom-appearance sprites for Hero & Partner so dialogue matches their chosen look
	if cid == "hero" and not SaveManager.current_data.is_empty():
		var ha_v: Variant = SaveManager.current_data.get("hero_appearance", {})
		if typeof(ha_v) == TYPE_DICTIONARY and not (ha_v as Dictionary).is_empty():
			var sheet_tex: Texture2D = AppearanceData.build_character_sheet(ha_v as Dictionary)
			if sheet_tex != null:
				return _crop_front_frame(sheet_tex)

	if cid == "partner" and not SaveManager.current_data.is_empty():
		var pa_v: Variant = SaveManager.current_data.get("partner_appearance", {})
		if typeof(pa_v) == TYPE_DICTIONARY and not (pa_v as Dictionary).is_empty():
			var p_sheet: Texture2D = AppearanceData.build_character_sheet(pa_v as Dictionary)
			if p_sheet != null:
				return _crop_front_frame(p_sheet)

	if _cache.has(cid):
		return _cache[cid] as Texture2D

	var path: String = String(SPRITE_SHEET_PATHS.get(cid, "res://assets/textures/npc_firekeeper_sheet.png"))
	var base_tex: Texture2D = TextureLoader.load_tex(path)
	if base_tex == null:
		base_tex = TextureLoader.load_tex("res://assets/textures/hero_sheet.png")
	var cropped: Texture2D = _crop_front_frame(base_tex)
	_cache[cid] = cropped
	return cropped


static func _crop_front_frame(sheet: Texture2D) -> Texture2D:
	if sheet == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	var tw: float = float(sheet.get_width())
	var th: float = float(sheet.get_height())
	var fw: float = minf(36.0, tw)
	var fh: float = minf(36.0, th)
	atlas.region = Rect2(0.0, 0.0, fw, fh)
	return atlas
