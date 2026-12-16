extends RefCounted

const GENDER_STYLES: Array[String] = [
	"MASCULINE",
	"FEMININE",
	"NEUTRAL",
]

const SKIN_TONES: Array[Dictionary] = [
	{"name": "IVORY", "base": Color(0.98, 0.86, 0.76), "shade": Color(0.84, 0.68, 0.58)},
	{"name": "PEACH", "base": Color(0.95, 0.78, 0.64), "shade": Color(0.78, 0.60, 0.48)},
	{"name": "WARM TAN", "base": Color(0.86, 0.66, 0.48), "shade": Color(0.68, 0.48, 0.34)},
	{"name": "OLIVE", "base": Color(0.76, 0.58, 0.42), "shade": Color(0.58, 0.42, 0.30)},
	{"name": "CHESTNUT", "base": Color(0.58, 0.39, 0.26), "shade": Color(0.42, 0.26, 0.17)},
	{"name": "UMBER", "base": Color(0.38, 0.25, 0.17), "shade": Color(0.25, 0.16, 0.11)},
]

const HAIR_STYLES: Array[String] = [
	"SPIKY HERO",
	"SWEPT BOB",
	"FLOWING LONG",
	"HIGH PONYTAIL",
	"SHAGGY FRINGE",
	"BRAIDED CROWN",
]

const HAIR_COLORS: Array[Dictionary] = [
	{"name": "CHESTNUT", "base": Color(0.42, 0.25, 0.15), "hi": Color(0.58, 0.38, 0.24)},
	{"name": "RAVEN", "base": Color(0.14, 0.15, 0.20), "hi": Color(0.28, 0.30, 0.38)},
	{"name": "GOLDEN", "base": Color(0.92, 0.76, 0.32), "hi": Color(1.0, 0.90, 0.56)},
	{"name": "CRIMSON", "base": Color(0.74, 0.20, 0.20), "hi": Color(0.92, 0.36, 0.32)},
	{"name": "SILVER", "base": Color(0.78, 0.82, 0.88), "hi": Color(0.94, 0.96, 1.0)},
	{"name": "COBALT", "base": Color(0.22, 0.42, 0.78), "hi": Color(0.42, 0.64, 0.96)},
	{"name": "EMERALD", "base": Color(0.20, 0.56, 0.38), "hi": Color(0.38, 0.78, 0.56)},
	{"name": "AUBURN", "base": Color(0.64, 0.30, 0.16), "hi": Color(0.84, 0.46, 0.26)},
]

const TUNIC_COLORS: Array[Dictionary] = [
	{"name": "HAVEN WHITE", "base": Color(0.92, 0.92, 0.90), "shade": Color(0.72, 0.74, 0.78)},
	{"name": "ROYAL BLUE", "base": Color(0.24, 0.46, 0.82), "shade": Color(0.16, 0.30, 0.58)},
	{"name": "FOREST GREEN", "base": Color(0.24, 0.58, 0.36), "shade": Color(0.15, 0.40, 0.24)},
	{"name": "CRIMSON CREST", "base": Color(0.76, 0.22, 0.24), "shade": Color(0.52, 0.14, 0.16)},
	{"name": "SUNLIT GOLD", "base": Color(0.88, 0.70, 0.24), "shade": Color(0.66, 0.48, 0.14)},
	{"name": "TWILIGHT SLATE", "base": Color(0.34, 0.38, 0.48), "shade": Color(0.22, 0.24, 0.34)},
	{"name": "PLUM VELVET", "base": Color(0.54, 0.28, 0.62), "shade": Color(0.36, 0.18, 0.44)},
	{"name": "SANDSTONE", "base": Color(0.78, 0.66, 0.48), "shade": Color(0.58, 0.46, 0.32)},
]

const PANTS_COLORS: Array[Dictionary] = [
	{"name": "CHARCOAL", "base": Color(0.24, 0.25, 0.30), "shade": Color(0.15, 0.16, 0.20)},
	{"name": "NAVY", "base": Color(0.18, 0.26, 0.44), "shade": Color(0.12, 0.18, 0.32)},
	{"name": "BARK BROWN", "base": Color(0.38, 0.26, 0.18), "shade": Color(0.26, 0.17, 0.11)},
	{"name": "SLATE", "base": Color(0.42, 0.46, 0.52), "shade": Color(0.28, 0.32, 0.38)},
	{"name": "OLIVE", "base": Color(0.30, 0.38, 0.24), "shade": Color(0.20, 0.26, 0.16)},
	{"name": "CREAM", "base": Color(0.82, 0.78, 0.70), "shade": Color(0.64, 0.60, 0.52)},
]

const STARTER_WEAPONS: Array[Dictionary] = [
	{"id": "iron_longsword", "name": "SWORD & SHIELD", "vocation": "fighter"},
	{"id": "claymore_greatsword", "name": "GREATSWORD", "vocation": "fighter"},
	{"id": "twin_fang_blades", "name": "DUAL SWORDS", "vocation": "thief"},
	{"id": "shadow_daggers", "name": "DAGGERS", "vocation": "thief"},
	{"id": "astral_staff", "name": "ARCANE STAFF", "vocation": "mage"},
	{"id": "yew_longbow", "name": "LONGBOW", "vocation": "archer"},
]

const OUTLINE: Color = Color(0.08, 0.07, 0.10, 1.0)
const EYE_COL: Color = Color(0.08, 0.10, 0.16, 1.0)
const BOOT_COL: Color = Color(0.26, 0.18, 0.12, 1.0)


static func build_character_sheet(app: Dictionary) -> ImageTexture:
	var gender_idx: int = clampi(int(app.get("gender", 0)), 0, GENDER_STYLES.size() - 1)
	var skin_idx: int = clampi(int(app.get("skin", 0)), 0, SKIN_TONES.size() - 1)
	var hair_style: int = clampi(int(app.get("hair_style", 0)), 0, HAIR_STYLES.size() - 1)
	var hair_idx: int = clampi(int(app.get("hair_color", 0)), 0, HAIR_COLORS.size() - 1)
	var tunic_idx: int = clampi(int(app.get("tunic_color", 0)), 0, TUNIC_COLORS.size() - 1)
	var pants_idx: int = clampi(int(app.get("pants_color", 0)), 0, PANTS_COLORS.size() - 1)

	var skin_b: Color = SKIN_TONES[skin_idx]["base"]
	var skin_s: Color = SKIN_TONES[skin_idx]["shade"]
	var hair_b: Color = HAIR_COLORS[hair_idx]["base"]
	var hair_h: Color = HAIR_COLORS[hair_idx]["hi"]
	var tunic_b: Color = TUNIC_COLORS[tunic_idx]["base"]
	var tunic_s: Color = TUNIC_COLORS[tunic_idx]["shade"]
	var pants_b: Color = PANTS_COLORS[pants_idx]["base"]

	var img := Image.create(112, 84, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# 3 rows: 0=Front, 1=Side (facing right), 2=Back; 4 cols: idle, walkA, idle2, walkB
	for row in range(3):
		for col in range(4):
			var ox: int = col * 28
			var oy: int = row * 28
			var bob: int = 1 if (col == 1 or col == 3) else 0
			var stride: int = -1 if col == 1 else (1 if col == 3 else 0)
			_draw_chibi_frame(img, ox, oy, row, bob, stride, gender_idx, skin_b, skin_s, hair_style, hair_b, hair_h, tunic_b, tunic_s, pants_b)

	return ImageTexture.create_from_image(img)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			_px(img, px, py, c)


static func _draw_chibi_frame(img: Image, ox: int, oy: int, row: int, bob: int, stride: int, gender_idx: int, skin_b: Color, skin_s: Color, hair_style: int, hair_b: Color, hair_h: Color, tunic_b: Color, tunic_s: Color, pants_b: Color) -> void:
	var by: int = oy + bob

	# Legs & boots (1px dark outline + hue-shifted shading)
	if row == 1:
		_rect(img, ox + 11 + stride, by + 20, 3, 4, pants_b)
		_rect(img, ox + 14 - stride, by + 20, 3, 4, pants_b)
		_rect(img, ox + 11 + stride, by + 23, 3, 2, BOOT_COL)
		_rect(img, ox + 14 - stride, by + 23, 3, 2, BOOT_COL)
	else:
		var l_y: int = 20 + (1 if stride < 0 else 0)
		var r_y: int = 20 + (1 if stride > 0 else 0)
		_rect(img, ox + 10, by + l_y, 3, 4, pants_b)
		_rect(img, ox + 15, by + r_y, 3, 4, pants_b)
		_rect(img, ox + 10, by + l_y + 3, 3, 2, BOOT_COL)
		_rect(img, ox + 15, by + r_y + 3, 3, 2, BOOT_COL)

	# Torso tunic silhouette tailored by Gender / Body Style
	if gender_idx == 1:
		# FEMININE: slender shoulders + tapered waist + flared tunic skirt hem
		_rect(img, ox + 10, by + 13, 8, 6, OUTLINE)
		_rect(img, ox + 9, by + 18, 10, 4, OUTLINE)
		_rect(img, ox + 11, by + 14, 6, 4, tunic_b)
		_rect(img, ox + 10, by + 18, 8, 3, tunic_b)
		_rect(img, ox + 10, by + 20, 8, 1, tunic_s)
		_rect(img, ox + 11, by + 17, 6, 1, Color(0.55, 0.34, 0.18))
		_px(img, ox + 13, by + 17, Color(0.98, 0.86, 0.42))
		_px(img, ox + 14, by + 17, Color(0.98, 0.86, 0.42))
	elif gender_idx == 0:
		# MASCULINE: broad shoulders + sturdy belt
		_rect(img, ox + 8, by + 13, 12, 8, OUTLINE)
		_rect(img, ox + 9, by + 14, 10, 6, tunic_b)
		_rect(img, ox + 9, by + 18, 10, 2, tunic_s)
		_rect(img, ox + 9, by + 17, 10, 1, Color(0.42, 0.28, 0.15))
		_px(img, ox + 13, by + 17, Color(0.95, 0.82, 0.36))
		_px(img, ox + 14, by + 17, Color(0.95, 0.82, 0.36))
	else:
		# NEUTRAL: balanced adventurer tunic
		_rect(img, ox + 9, by + 13, 10, 8, OUTLINE)
		_rect(img, ox + 10, by + 14, 8, 6, tunic_b)
		_rect(img, ox + 10, by + 18, 8, 2, tunic_s)
		_rect(img, ox + 10, by + 17, 8, 1, Color(0.45, 0.30, 0.16))
		_px(img, ox + 13, by + 17, Color(0.95, 0.82, 0.36))
		_px(img, ox + 14, by + 17, Color(0.95, 0.82, 0.36))

	# Arms
	if row == 1:
		_rect(img, ox + 12 - stride, by + 15, 3, 4, tunic_s)
		_rect(img, ox + 12 - stride, by + 18, 2, 2, skin_b)
	else:
		var arm_l: int = 7 if gender_idx == 0 else (9 if gender_idx == 1 else 8)
		var arm_r: int = 19 if gender_idx == 0 else (17 if gender_idx == 1 else 18)
		_rect(img, ox + arm_l, by + 14, 2, 4, tunic_s)
		_rect(img, ox + arm_r, by + 14, 2, 4, tunic_s)
		_rect(img, ox + arm_l, by + 17, 2, 2, skin_b)
		_rect(img, ox + arm_r, by + 17, 2, 2, skin_b)

	# Chibi Head (large Gungeon-style head with crisp 1px dark outline)
	_rect(img, ox + 8, by + 4, 12, 10, OUTLINE)
	_rect(img, ox + 9, by + 5, 10, 8, skin_b)
	_rect(img, ox + 9, by + 11, 10, 2, skin_s)

	# Face details (Row 0 = Front, Row 1 = Side, Row 2 = Back)
	if row == 0:
		_rect(img, ox + 11, by + 8, 2, 2, EYE_COL)
		_rect(img, ox + 15, by + 8, 2, 2, EYE_COL)
		_px(img, ox + 11, by + 8, Color(1, 1, 1, 0.92))
		_px(img, ox + 15, by + 8, Color(1, 1, 1, 0.92))
		if gender_idx == 1:
			# Subtle pixel eyelash ticks & warm rosy cheeks
			_px(img, ox + 10, by + 8, OUTLINE)
			_px(img, ox + 17, by + 8, OUTLINE)
			_px(img, ox + 10, by + 10, Color(0.95, 0.56, 0.56, 0.75))
			_px(img, ox + 17, by + 10, Color(0.95, 0.56, 0.56, 0.75))
		elif gender_idx == 0:
			# Defined brow ridge
			_rect(img, ox + 11, by + 7, 2, 1, hair_b.darkened(0.2))
			_rect(img, ox + 15, by + 7, 2, 1, hair_b.darkened(0.2))
	elif row == 1:
		_rect(img, ox + 15, by + 8, 2, 2, EYE_COL)
		_px(img, ox + 16, by + 8, Color(1, 1, 1, 0.92))
		if gender_idx == 1:
			_px(img, ox + 17, by + 8, OUTLINE)
			_px(img, ox + 16, by + 10, Color(0.95, 0.56, 0.56, 0.75))

	# Hair crown & style
	_rect(img, ox + 8, by + 3, 12, 4, hair_b)
	_rect(img, ox + 10, by + 4, 8, 1, hair_h)
	if row == 2:
		_rect(img, ox + 9, by + 5, 10, 8, hair_b)
		_rect(img, ox + 10, by + 6, 8, 2, hair_h)
	elif row == 1:
		_rect(img, ox + 8, by + 5, 4, 7, hair_b)

	match hair_style:
		0: # Spiky Hero
			_px(img, ox + 9, by + 2, hair_b)
			_px(img, ox + 12, by + 2, hair_h)
			_px(img, ox + 15, by + 2, hair_b)
			_px(img, ox + 18, by + 2, hair_b)
		1: # Swept Bob
			_rect(img, ox + 8, by + 6, 2, 6, hair_b)
			_rect(img, ox + 18, by + 6, 2, 6, hair_b)
		2: # Flowing Long
			_rect(img, ox + 7, by + 5, 2, 11, hair_b)
			_rect(img, ox + 19, by + 5, 2, 11, hair_b)
			if row == 2:
				_rect(img, ox + 9, by + 12, 10, 5, hair_b)
		3: # High Ponytail
			_rect(img, ox + 12, by + 1, 4, 3, hair_h)
			if row == 1:
				_rect(img, ox + 5, by + 4, 3, 7, hair_b)
			elif row == 2:
				_rect(img, ox + 12, by + 4, 4, 10, hair_h)
		4: # Shaggy Fringe
			_rect(img, ox + 9, by + 6, 3, 2, hair_b)
			_rect(img, ox + 15, by + 6, 3, 2, hair_b)
			_rect(img, ox + 7, by + 5, 2, 5, hair_b)
			_rect(img, ox + 19, by + 5, 2, 5, hair_b)
		5: # Braided Crown
			_rect(img, ox + 9, by + 2, 10, 2, hair_h)
			_rect(img, ox + 8, by + 6, 2, 8, hair_b)
			_rect(img, ox + 18, by + 6, 2, 8, hair_b)
