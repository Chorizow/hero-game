extends RefCounted

# Runtime 48x48 pixel-art portrait generator with 5 expressions:
# "neutral", "warm", "happy", "serious", "surprised"

const SaveManager = preload("res://scripts/data/save_manager.gd")
const AppearanceData = preload("res://scripts/data/appearance_data.gd")

const PORTRAIT_PROFILES: Dictionary = {
	"lyraen": {
		"bg": Color(0.14, 0.14, 0.24, 1.0),
		"skin": Color(0.92, 0.80, 0.72, 1.0),
		"hair": Color(0.76, 0.80, 0.90, 1.0),
		"cloak": Color(0.32, 0.26, 0.52, 1.0),
		"accent": Color(0.55, 0.96, 0.88, 1.0),
		"eye": Color(0.45, 0.92, 0.96, 1.0),
		"beard": false,
		"hood": true,
	},
	"aldric": {
		"bg": Color(0.12, 0.18, 0.16, 1.0),
		"skin": Color(0.90, 0.75, 0.62, 1.0),
		"hair": Color(0.88, 0.90, 0.94, 1.0),
		"cloak": Color(0.18, 0.44, 0.28, 1.0),
		"accent": Color(0.94, 0.78, 0.30, 1.0),
		"eye": Color(0.76, 0.56, 0.22, 1.0),
		"beard": true,
		"hood": false,
	},
	"borrak": {
		"bg": Color(0.22, 0.14, 0.12, 1.0),
		"skin": Color(0.84, 0.64, 0.50, 1.0),
		"hair": Color(0.32, 0.20, 0.14, 1.0),
		"cloak": Color(0.42, 0.26, 0.18, 1.0),
		"accent": Color(0.95, 0.58, 0.22, 1.0),
		"eye": Color(0.22, 0.16, 0.12, 1.0),
		"beard": true,
		"hood": false,
	},
	"maren": {
		"bg": Color(0.14, 0.22, 0.18, 1.0),
		"skin": Color(0.94, 0.78, 0.64, 1.0),
		"hair": Color(0.68, 0.30, 0.18, 1.0),
		"cloak": Color(0.22, 0.52, 0.36, 1.0),
		"accent": Color(0.96, 0.84, 0.36, 1.0),
		"eye": Color(0.20, 0.48, 0.28, 1.0),
		"beard": false,
		"hood": false,
	},
	"vex": {
		"bg": Color(0.22, 0.16, 0.18, 1.0),
		"skin": Color(0.78, 0.60, 0.46, 1.0),
		"hair": Color(0.48, 0.48, 0.52, 1.0),
		"cloak": Color(0.52, 0.18, 0.22, 1.0),
		"accent": Color(0.92, 0.78, 0.34, 1.0),
		"eye": Color(0.26, 0.22, 0.18, 1.0),
		"beard": true,
		"hood": false,
	},
	"sera": {
		"bg": Color(0.12, 0.16, 0.26, 1.0),
		"skin": Color(0.90, 0.76, 0.66, 1.0),
		"hair": Color(0.26, 0.34, 0.62, 1.0),
		"cloak": Color(0.24, 0.38, 0.68, 1.0),
		"accent": Color(0.68, 0.88, 1.0, 1.0),
		"eye": Color(0.38, 0.74, 1.0, 1.0),
		"beard": false,
		"hood": true,
	},
	"kael": {
		"bg": Color(0.14, 0.20, 0.14, 1.0),
		"skin": Color(0.84, 0.66, 0.50, 1.0),
		"hair": Color(0.24, 0.18, 0.12, 1.0),
		"cloak": Color(0.24, 0.42, 0.26, 1.0),
		"accent": Color(0.86, 0.74, 0.36, 1.0),
		"eye": Color(0.78, 0.62, 0.24, 1.0),
		"beard": false,
		"hood": true,
	},
	"bram": {
		"bg": Color(0.10, 0.16, 0.12, 1.0),
		"skin": Color(0.36, 0.40, 0.34, 1.0),
		"hair": Color(0.22, 0.48, 0.24, 1.0),
		"cloak": Color(0.26, 0.34, 0.22, 1.0),
		"accent": Color(0.68, 0.28, 0.96, 1.0),
		"eye": Color(0.78, 0.34, 1.0, 1.0),
		"beard": true,
		"hood": false,
	},
}

static var _cache: Dictionary = {}


static func get_portrait(char_id: String, expression: String = "neutral") -> Texture2D:
	var cid: String = char_id.to_lower()
	var expr: String = expression.to_lower()
	var cache_key: String = "%s_%s" % [cid, expr]
	if cid != "partner" and _cache.has(cache_key):
		return _cache[cache_key] as Texture2D

	var prof: Dictionary = PORTRAIT_PROFILES.get(cid, PORTRAIT_PROFILES["lyraen"]).duplicate()
	if cid == "partner":
		prof = _build_partner_profile()

	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	var bg: Color = prof["bg"]
	var skin: Color = prof["skin"]
	var skin_sh: Color = skin.darkened(0.18)
	var hair: Color = prof["hair"]
	var hair_hi: Color = hair.lightened(0.18)
	var cloak: Color = prof["cloak"]
	var accent: Color = prof["accent"]
	var eye_col: Color = prof["eye"]
	var has_beard: bool = bool(prof.get("beard", false))
	var has_hood: bool = bool(prof.get("hood", false))

	# Background + subtle vignette border
	img.fill(bg)
	_fill_rect(img, 0, 0, 48, 2, bg.lightened(0.16))
	_fill_rect(img, 0, 46, 48, 2, bg.darkened(0.30))
	_fill_rect(img, 0, 0, 2, 48, bg.lightened(0.12))
	_fill_rect(img, 46, 0, 2, 48, bg.darkened(0.25))

	# Shoulders & Cloak
	_fill_rect(img, 8, 34, 32, 14, cloak)
	_fill_rect(img, 12, 32, 24, 4, cloak.lightened(0.12))
	# Collar / Scarf accent
	_fill_rect(img, 16, 33, 16, 4, accent)
	_fill_rect(img, 22, 37, 4, 6, accent.lightened(0.15))

	# Hood backdrop if hooded
	if has_hood:
		_fill_rect(img, 10, 6, 28, 28, cloak.darkened(0.14))
		_fill_rect(img, 12, 5, 24, 4, cloak)

	# Neck & Face
	_fill_rect(img, 20, 29, 8, 6, skin_sh)
	_fill_rect(img, 14, 11, 20, 19, skin)
	_fill_rect(img, 16, 30, 16, 2, skin_sh)
	# Ears
	_fill_rect(img, 12, 19, 2, 5, skin_sh)
	_fill_rect(img, 34, 19, 2, 5, skin_sh)

	# Hair crown & bangs
	_fill_rect(img, 13, 8, 22, 6, hair)
	_fill_rect(img, 13, 12, 3, 10, hair)
	_fill_rect(img, 32, 12, 3, 10, hair)
	_fill_rect(img, 16, 9, 14, 2, hair_hi)

	# Eyes & Eyebrows by expression
	var brow_y: int = 17
	if expr == "surprised":
		brow_y = 15
	elif expr == "serious":
		brow_y = 18
	_fill_rect(img, 17, brow_y, 5, 1, hair.darkened(0.2))
	_fill_rect(img, 26, brow_y, 5, 1, hair.darkened(0.2))
	if expr == "serious":
		img.set_pixel(21, brow_y + 1, hair.darkened(0.25))
		img.set_pixel(26, brow_y + 1, hair.darkened(0.25))

	if expr == "happy":
		# Joyful curved eyes
		_fill_rect(img, 18, 20, 3, 1, Color(0.12, 0.10, 0.12, 1.0))
		_fill_rect(img, 27, 20, 3, 1, Color(0.12, 0.10, 0.12, 1.0))
		img.set_pixel(17, 21, Color(0.12, 0.10, 0.12, 1.0))
		img.set_pixel(21, 21, Color(0.12, 0.10, 0.12, 1.0))
		img.set_pixel(26, 21, Color(0.12, 0.10, 0.12, 1.0))
		img.set_pixel(30, 21, Color(0.12, 0.10, 0.12, 1.0))
	else:
		_fill_rect(img, 18, 19, 3, 3, Color(0.98, 0.98, 0.98, 1.0))
		_fill_rect(img, 27, 19, 3, 3, Color(0.98, 0.98, 0.98, 1.0))
		_fill_rect(img, 19, 19, 2, 3, eye_col)
		_fill_rect(img, 28, 19, 2, 3, eye_col)
		img.set_pixel(19, 19, Color(1.0, 1.0, 1.0, 0.9))
		img.set_pixel(28, 19, Color(1.0, 1.0, 1.0, 0.9))

	# Warm rosy cheeks for warm/happy
	if expr == "warm" or expr == "happy":
		_fill_rect(img, 16, 23, 3, 2, Color(0.96, 0.56, 0.56, 0.45))
		_fill_rect(img, 29, 23, 3, 2, Color(0.96, 0.56, 0.56, 0.45))

	# Beard if applicable
	if has_beard:
		_fill_rect(img, 15, 25, 18, 6, hair)
		_fill_rect(img, 18, 30, 12, 3, hair.darkened(0.15))

	# Mouth by expression
	var mouth_col := Color(0.42, 0.22, 0.22, 1.0)
	if expr == "happy":
		_fill_rect(img, 21, 26, 6, 2, mouth_col)
		_fill_rect(img, 22, 26, 4, 1, Color(0.98, 0.96, 0.92, 1.0))
	elif expr == "warm":
		_fill_rect(img, 21, 26, 6, 1, mouth_col)
		img.set_pixel(20, 25, mouth_col)
		img.set_pixel(27, 25, mouth_col)
	elif expr == "surprised":
		_fill_rect(img, 22, 25, 4, 3, mouth_col)
	elif expr == "serious":
		_fill_rect(img, 21, 26, 6, 1, mouth_col)
	else:
		_fill_rect(img, 22, 26, 4, 1, mouth_col)

	var gender_style: int = int(prof.get("gender", 2))
	if gender_style == 1 and expr != "happy":
		img.set_pixel(17, 19, Color(0.10, 0.08, 0.12, 1.0))
		img.set_pixel(30, 19, Color(0.10, 0.08, 0.12, 1.0))
		_fill_rect(img, 12, 22, 2, 7, hair)
		_fill_rect(img, 34, 22, 2, 7, hair)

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
		"bg": Color(0.18, 0.15, 0.22, 1.0),
		"skin": AppearanceData.SKIN_TONES[skin_idx]["base"],
		"hair": AppearanceData.HAIR_COLORS[hair_idx]["base"],
		"cloak": AppearanceData.TUNIC_COLORS[tunic_idx]["base"],
		"accent": Color(0.98, 0.84, 0.40, 1.0),
		"eye": Color(0.28, 0.56, 0.78, 1.0),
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
