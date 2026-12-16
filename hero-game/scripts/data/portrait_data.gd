extends RefCounted

# 32-Bit Waist-Up Bust Portrait Loader (Fields of Mistria x Dragon's Dogma 2)
# Loads hand-crafted transparent 108x120 RGBA bust portraits from
# res://assets/textures/portraits/bust_<id>.png with procedural fallback.

const SaveManager = preload("res://scripts/data/save_manager.gd")
const AppearanceData = preload("res://scripts/data/appearance_data.gd")
const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")

const BUST_PATHS: Dictionary = {
	"hero": "res://assets/textures/portraits/bust_hero.png",
	"player": "res://assets/textures/portraits/bust_hero.png",
	"lyraen": "res://assets/textures/portraits/bust_lyraen.png",
	"firekeeper": "res://assets/textures/portraits/bust_lyraen.png",
	"maren": "res://assets/textures/portraits/bust_maren.png",
	"merchant": "res://assets/textures/portraits/bust_maren.png",
	"borrak": "res://assets/textures/portraits/bust_borrak.png",
	"blacksmith": "res://assets/textures/portraits/bust_borrak.png",
	"vex": "res://assets/textures/portraits/bust_vex.png",
	"guildmaster": "res://assets/textures/portraits/bust_vex.png",
	"aldric": "res://assets/textures/portraits/bust_aldric.png",
	"elder": "res://assets/textures/portraits/bust_aldric.png",
	"guide": "res://assets/textures/portraits/bust_aldric.png",
	"partner": "res://assets/textures/portraits/bust_partner.png",
	"solis": "res://assets/textures/portraits/bust_partner.png",
	"rowan": "res://assets/textures/portraits/bust_partner.png",
	"lyra": "res://assets/textures/portraits/bust_partner.png",
	"sera": "res://assets/textures/portraits/bust_partner.png",
	"kael": "res://assets/textures/portraits/bust_partner.png",
	"ward": "res://assets/textures/portraits/bust_ward.png",
	"pilgrim": "res://assets/textures/portraits/bust_ward.png",
}

const PORTRAIT_PROFILES: Dictionary = {
	"hero": {
		"bg": Color(0.14, 0.16, 0.22, 1.0),
		"skin": Color(0.92, 0.78, 0.66, 1.0),
		"hair": Color(0.46, 0.30, 0.20, 1.0),
		"cloak": Color(0.48, 0.20, 0.22, 1.0),
		"accent": Color(0.86, 0.78, 0.54, 1.0),
		"eye": Color(0.32, 0.22, 0.16, 1.0),
		"beard": false,
		"hood": false,
	},
	"lyraen": {
		"bg": Color(0.14, 0.14, 0.24, 1.0),
		"skin": Color(0.92, 0.80, 0.72, 1.0),
		"hair": Color(0.76, 0.80, 0.90, 1.0),
		"cloak": Color(0.24, 0.28, 0.38, 1.0),
		"accent": Color(0.68, 0.78, 0.86, 1.0),
		"eye": Color(0.45, 0.72, 0.86, 1.0),
		"beard": false,
		"hood": true,
	},
	"aldric": {
		"bg": Color(0.12, 0.18, 0.16, 1.0),
		"skin": Color(0.90, 0.75, 0.62, 1.0),
		"hair": Color(0.88, 0.90, 0.94, 1.0),
		"cloak": Color(0.26, 0.38, 0.26, 1.0),
		"accent": Color(0.72, 0.58, 0.38, 1.0),
		"eye": Color(0.56, 0.44, 0.28, 1.0),
		"beard": true,
		"hood": true,
	},
	"borrak": {
		"bg": Color(0.22, 0.14, 0.12, 1.0),
		"skin": Color(0.84, 0.64, 0.50, 1.0),
		"hair": Color(0.32, 0.24, 0.18, 1.0),
		"cloak": Color(0.38, 0.28, 0.20, 1.0),
		"accent": Color(0.82, 0.56, 0.30, 1.0),
		"eye": Color(0.22, 0.16, 0.12, 1.0),
		"beard": true,
		"hood": false,
	},
	"maren": {
		"bg": Color(0.14, 0.22, 0.18, 1.0),
		"skin": Color(0.94, 0.78, 0.64, 1.0),
		"hair": Color(0.54, 0.32, 0.20, 1.0),
		"cloak": Color(0.28, 0.42, 0.26, 1.0),
		"accent": Color(0.86, 0.72, 0.42, 1.0),
		"eye": Color(0.24, 0.38, 0.22, 1.0),
		"beard": false,
		"hood": false,
	},
	"vex": {
		"bg": Color(0.22, 0.16, 0.18, 1.0),
		"skin": Color(0.78, 0.60, 0.46, 1.0),
		"hair": Color(0.48, 0.48, 0.52, 1.0),
		"cloak": Color(0.46, 0.20, 0.22, 1.0),
		"accent": Color(0.74, 0.76, 0.80, 1.0),
		"eye": Color(0.26, 0.22, 0.18, 1.0),
		"beard": false,
		"hood": false,
	},
	"ward": {
		"bg": Color(0.16, 0.14, 0.12, 1.0),
		"skin": Color(0.86, 0.72, 0.58, 1.0),
		"hair": Color(0.34, 0.26, 0.18, 1.0),
		"cloak": Color(0.52, 0.40, 0.26, 1.0),
		"accent": Color(0.74, 0.64, 0.46, 1.0),
		"eye": Color(0.28, 0.22, 0.16, 1.0),
		"beard": false,
		"hood": true,
	},
}

static var _bust_cache: Dictionary = {}
static var _cache: Dictionary = {}


static func get_portrait(char_id: String, expression: String = "neutral") -> Texture2D:
	var cid: String = char_id.to_lower()
	# Prefer high-craft 32-bit transparent bust PNGs (loaded directly from disk via TextureLoader)
	if BUST_PATHS.has(cid):
		var path: String = String(BUST_PATHS[cid])
		if _bust_cache.has(path):
			return _bust_cache[path] as Texture2D
		var loaded: Texture2D = TextureLoader.load_tex(path)
		if loaded != null:
			_bust_cache[path] = loaded
			return loaded

	var expr: String = expression.to_lower()
	var cache_key: String = "%s_%s" % [cid, expr]
	if cid != "partner" and _cache.has(cache_key):
		return _cache[cache_key] as Texture2D

	var prof: Dictionary = PORTRAIT_PROFILES.get(cid, PORTRAIT_PROFILES["lyraen"]).duplicate()
	if cid == "partner":
		prof = _build_partner_profile()

	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	var bg: Color = Color(0.0, 0.0, 0.0, 0.0)
	var skin: Color = prof["skin"]
	var skin_sh: Color = skin.darkened(0.18)
	var hair: Color = prof["hair"]
	var hair_hi: Color = hair.lightened(0.18)
	var cloak: Color = prof["cloak"]
	var accent: Color = prof["accent"]
	var eye_col: Color = prof["eye"]
	var has_beard: bool = bool(prof.get("beard", false))
	var has_hood: bool = bool(prof.get("hood", false))

	img.fill(bg)
	_fill_rect(img, 8, 34, 32, 14, cloak)
	_fill_rect(img, 12, 32, 24, 4, cloak.lightened(0.12))
	_fill_rect(img, 16, 33, 16, 4, accent)
	_fill_rect(img, 22, 37, 4, 6, accent.lightened(0.15))

	if has_hood:
		_fill_rect(img, 10, 6, 28, 28, cloak.darkened(0.14))
		_fill_rect(img, 12, 5, 24, 4, cloak)

	_fill_rect(img, 20, 29, 8, 6, skin_sh)
	_fill_rect(img, 14, 11, 20, 19, skin)
	_fill_rect(img, 16, 30, 16, 2, skin_sh)
	_fill_rect(img, 12, 19, 2, 5, skin_sh)
	_fill_rect(img, 34, 19, 2, 5, skin_sh)

	_fill_rect(img, 13, 8, 22, 6, hair)
	_fill_rect(img, 13, 12, 3, 10, hair)
	_fill_rect(img, 32, 12, 3, 10, hair)
	_fill_rect(img, 16, 9, 14, 2, hair_hi)

	var brow_y: int = 17
	if expr == "surprised":
		brow_y = 15
	elif expr == "serious":
		brow_y = 18
	_fill_rect(img, 17, brow_y, 5, 1, hair.darkened(0.2))
	_fill_rect(img, 26, brow_y, 5, 1, hair.darkened(0.2))
	_fill_rect(img, 18, 19, 3, 3, Color(0.98, 0.98, 0.98, 1.0))
	_fill_rect(img, 27, 19, 3, 3, Color(0.98, 0.98, 0.98, 1.0))
	_fill_rect(img, 19, 19, 2, 3, eye_col)
	_fill_rect(img, 28, 19, 2, 3, eye_col)

	if has_beard:
		_fill_rect(img, 15, 25, 18, 6, hair)
		_fill_rect(img, 18, 30, 12, 3, hair.darkened(0.15))

	var mouth_col := Color(0.42, 0.22, 0.22, 1.0)
	_fill_rect(img, 21, 26, 6, 1, mouth_col)

	var tex := ImageTexture.create_from_image(img)
	if cid != "partner":
		_cache[cache_key] = tex
	return tex


static func _build_partner_profile() -> Dictionary:
	var pa_v: Variant = SaveManager.current_data.get("partner_appearance", {})
	var pa: Dictionary = pa_v as Dictionary if typeof(pa_v) == TYPE_DICTIONARY else {}
	var gender_idx: int = clampi(int(pa.get("gender", 1)), 0, AppearanceData.GENDER_STYLES.size() - 1)
	var skin_idx: int = clampi(int(pa.get("skin", 1)), 0, AppearanceData.SKIN_TONES.size() - 1)
	var hair_idx: int = clampi(int(pa.get("hair_color", 2)), 0, AppearanceData.HAIR_COLORS.size() - 1)
	var tunic_idx: int = clampi(int(pa.get("tunic_color", 1)), 0, AppearanceData.TUNIC_COLORS.size() - 1)
	return {
		"bg": Color(0.0, 0.0, 0.0, 0.0),
		"skin": AppearanceData.SKIN_TONES[skin_idx]["base"],
		"hair": AppearanceData.HAIR_COLORS[hair_idx]["base"],
		"cloak": AppearanceData.TUNIC_COLORS[tunic_idx]["base"],
		"accent": Color(0.76, 0.80, 0.86, 1.0),
		"eye": Color(0.28, 0.46, 0.68, 1.0),
		"beard": false,
		"hood": false,
		"gender": gender_idx,
	}


static func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(maxi(0, y), mini(img.get_height(), y + h)):
		for xx in range(maxi(0, x), mini(img.get_width(), x + w)):
			if col.a < 0.99:
				var base := img.get_pixel(xx, yy)
				img.set_pixel(xx, yy, base.lerp(Color(col.r, col.g, col.b, 1.0), col.a))
			else:
				img.set_pixel(xx, yy, col)
