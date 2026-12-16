extends RefCounted

# 16-bit SNES Final Fantasy IV / VI inspired high-detail chibi fantasy character generator.
# Produces crisp 1px dark-outlined sprites with 3-4 shade ramps, flowing fantasy cloak/cape,
# ornate gilded pauldrons & belt trim, expressive 2px eyes with sclera, and shaded hair highlights.

const GENDER_STYLES: Array[String] = [
	"MASCULINE",
	"FEMININE",
	"NEUTRAL",
]

const SKIN_TONES: Array[Dictionary] = [
	{"name": "IVORY", "base": Color(0.98, 0.87, 0.77), "shade": Color(0.82, 0.65, 0.54)},
	{"name": "PEACH", "base": Color(0.95, 0.78, 0.64), "shade": Color(0.76, 0.56, 0.44)},
	{"name": "WARM TAN", "base": Color(0.86, 0.66, 0.48), "shade": Color(0.66, 0.45, 0.31)},
	{"name": "OLIVE", "base": Color(0.76, 0.58, 0.42), "shade": Color(0.56, 0.39, 0.27)},
	{"name": "CHESTNUT", "base": Color(0.58, 0.39, 0.26), "shade": Color(0.40, 0.24, 0.15)},
	{"name": "UMBER", "base": Color(0.38, 0.25, 0.17), "shade": Color(0.24, 0.14, 0.09)},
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
	{"name": "CHESTNUT", "base": Color(0.44, 0.26, 0.15), "hi": Color(0.68, 0.45, 0.28)},
	{"name": "RAVEN", "base": Color(0.15, 0.16, 0.24), "hi": Color(0.36, 0.40, 0.56)},
	{"name": "GOLDEN", "base": Color(0.92, 0.74, 0.26), "hi": Color(1.0, 0.94, 0.62)},
	{"name": "CRIMSON", "base": Color(0.76, 0.20, 0.22), "hi": Color(0.98, 0.44, 0.38)},
	{"name": "SILVER", "base": Color(0.76, 0.82, 0.90), "hi": Color(0.96, 0.98, 1.0)},
	{"name": "COBALT", "base": Color(0.20, 0.42, 0.82), "hi": Color(0.48, 0.72, 1.0)},
	{"name": "EMERALD", "base": Color(0.18, 0.62, 0.42), "hi": Color(0.46, 0.88, 0.64)},
	{"name": "AUBURN", "base": Color(0.68, 0.32, 0.16), "hi": Color(0.92, 0.54, 0.30)},
]

const TUNIC_COLORS: Array[Dictionary] = [
	{"name": "HAVEN WHITE", "base": Color(0.90, 0.90, 0.92), "shade": Color(0.64, 0.68, 0.76)},
	{"name": "ROYAL BLUE", "base": Color(0.22, 0.46, 0.86), "shade": Color(0.12, 0.26, 0.58)},
	{"name": "FOREST GREEN", "base": Color(0.20, 0.60, 0.36), "shade": Color(0.11, 0.38, 0.22)},
	{"name": "CRIMSON CREST", "base": Color(0.80, 0.20, 0.24), "shade": Color(0.50, 0.11, 0.16)},
	{"name": "SUNLIT GOLD", "base": Color(0.90, 0.72, 0.24), "shade": Color(0.62, 0.44, 0.12)},
	{"name": "TWILIGHT SLATE", "base": Color(0.34, 0.38, 0.52), "shade": Color(0.20, 0.22, 0.34)},
	{"name": "PLUM VELVET", "base": Color(0.58, 0.26, 0.68), "shade": Color(0.36, 0.14, 0.46)},
	{"name": "SANDSTONE", "base": Color(0.82, 0.68, 0.46), "shade": Color(0.56, 0.42, 0.28)},
]

const PANTS_COLORS: Array[Dictionary] = [
	{"name": "CHARCOAL", "base": Color(0.24, 0.25, 0.32), "shade": Color(0.14, 0.15, 0.20)},
	{"name": "NAVY", "base": Color(0.18, 0.28, 0.48), "shade": Color(0.10, 0.16, 0.32)},
	{"name": "BARK BROWN", "base": Color(0.40, 0.26, 0.17), "shade": Color(0.24, 0.15, 0.09)},
	{"name": "SLATE", "base": Color(0.44, 0.48, 0.56), "shade": Color(0.28, 0.31, 0.38)},
	{"name": "OLIVE", "base": Color(0.30, 0.40, 0.24), "shade": Color(0.18, 0.26, 0.14)},
	{"name": "CREAM", "base": Color(0.84, 0.80, 0.72), "shade": Color(0.62, 0.58, 0.50)},
]

const STARTER_WEAPONS: Array[Dictionary] = [
	{"id": "iron_longsword", "name": "SWORD & SHIELD", "vocation": "fighter"},
	{"id": "claymore_greatsword", "name": "GREATSWORD", "vocation": "fighter"},
	{"id": "twin_fang_blades", "name": "DUAL SWORDS", "vocation": "thief"},
	{"id": "shadow_daggers", "name": "DAGGERS", "vocation": "thief"},
	{"id": "astral_staff", "name": "ARCANE STAFF", "vocation": "mage"},
	{"id": "yew_longbow", "name": "LONGBOW", "vocation": "archer"},
]

const OUTLINE: Color = Color(0.06, 0.05, 0.09, 1.0)
const GOLD_HI: Color = Color(1.0, 0.92, 0.48, 1.0)
const GOLD_MID: Color = Color(0.86, 0.66, 0.22, 1.0)
const GOLD_SH: Color = Color(0.56, 0.38, 0.12, 1.0)
const BOOT_HI: Color = Color(0.42, 0.28, 0.18, 1.0)
const BOOT_SH: Color = Color(0.22, 0.14, 0.09, 1.0)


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
	var pants_s: Color = PANTS_COLORS[pants_idx]["shade"]

	var img := Image.create(112, 84, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# 3 rows: 0=Front, 1=Side (facing right), 2=Back; 4 cols: idle, walkA, idle2, walkB
	for row in range(3):
		for col in range(4):
			var ox: int = col * 28
			var oy: int = row * 28
			var bob: int = 1 if (col == 1 or col == 3) else 0
			var stride: int = -1 if col == 1 else (1 if col == 3 else 0)
			_draw_ff_chibi_frame(img, ox, oy, row, bob, stride, gender_idx, skin_b, skin_s, hair_style, hair_b, hair_h, tunic_b, tunic_s, pants_b, pants_s)

	return ImageTexture.create_from_image(img)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			_px(img, px, py, c)


static func _apply_frame_outline(img: Image, ox: int, oy: int) -> void:
	var to_outline: Array[Vector2i] = []
	for py in range(1, 27):
		for px in range(1, 27):
			if img.get_pixel(ox + px, oy + py).a < 0.1:
				var hit := false
				if img.get_pixel(ox + px - 1, oy + py).a > 0.5:
					hit = true
				elif img.get_pixel(ox + px + 1, oy + py).a > 0.5:
					hit = true
				elif img.get_pixel(ox + px, oy + py - 1).a > 0.5:
					hit = true
				elif img.get_pixel(ox + px, oy + py + 1).a > 0.5:
					hit = true
				if hit:
					to_outline.append(Vector2i(ox + px, oy + py))
	for pt in to_outline:
		img.set_pixel(pt.x, pt.y, OUTLINE)


static func _draw_ff_chibi_frame(img: Image, ox: int, oy: int, row: int, bob: int, stride: int, gender_idx: int, skin_b: Color, skin_s: Color, hair_style: int, hair_b: Color, hair_h: Color, tunic_b: Color, tunic_s: Color, pants_b: Color, pants_s: Color) -> void:
	var by: int = oy + bob
	var skin_hi: Color = skin_b.lightened(0.14)
	var hair_sh: Color = hair_b.darkened(0.32)
	var tunic_hi: Color = tunic_b.lightened(0.20)
	var cape_b: Color = tunic_s.lerp(Color(0.54, 0.16, 0.26), 0.45)
	var cape_sh: Color = cape_b.darkened(0.34)
	var cape_hi: Color = cape_b.lightened(0.18)
	var eye_iris: Color = Color(0.16, 0.42, 0.86, 1.0)

	# 1) Flowing Fantasy Cloak / Mantle behind body (FF6 Paladin / Mage silhouette!)
	if row == 0:
		_rect(img, ox + 7, by + 14, 2, 9, cape_sh)
		_rect(img, ox + 19, by + 14, 2, 9, cape_sh)
		_px(img, ox + 7, by + 22, cape_b)
		_px(img, ox + 20, by + 22, cape_b)
	elif row == 1:
		var flutter: int = 1 if stride != 0 else 0
		_rect(img, ox + 6 - flutter, by + 14, 5, 9, cape_b)
		_rect(img, ox + 6 - flutter, by + 14, 2, 8, cape_sh)
		_rect(img, ox + 8 - flutter, by + 15, 2, 6, cape_hi)
	else:
		# Back view: full ornate cloak draping with gold trim
		_rect(img, ox + 8, by + 13, 12, 10, cape_b)
		_rect(img, ox + 9, by + 14, 4, 8, cape_hi)
		_rect(img, ox + 16, by + 14, 4, 9, cape_sh)
		_rect(img, ox + 8, by + 22, 12, 1, GOLD_MID)

	# 2) Legs & Cuffed Fantasy Boots
	if row == 1:
		_rect(img, ox + 11 + stride, by + 20, 3, 3, pants_s)
		_rect(img, ox + 14 - stride, by + 20, 3, 3, pants_b)
		_rect(img, ox + 11 + stride, by + 23, 3, 2, BOOT_SH)
		_rect(img, ox + 14 - stride, by + 23, 4, 2, BOOT_HI)
		_px(img, ox + 14 - stride, by + 23, GOLD_MID)
	else:
		var ly: int = 20 + (1 if stride < 0 else 0)
		var ry: int = 20 + (1 if stride > 0 else 0)
		_rect(img, ox + 10, by + ly, 3, 3, pants_b)
		_rect(img, ox + 15, by + ry, 3, 3, pants_s)
		_rect(img, ox + 10, by + ly + 3, 3, 2, BOOT_HI)
		_rect(img, ox + 15, by + ry + 3, 3, 2, BOOT_SH)
		_px(img, ox + 10, by + ly + 3, GOLD_MID)
		_px(img, ox + 17, by + ry + 3, GOLD_MID)

	# 3) Ornate Tunic, Gilded Pauldrons & Sash Belt (front & side)
	if row != 2:
		if gender_idx == 1:
			# Feminine: graceful tapered bodice + flared gold-trimmed tunic hem
			_rect(img, ox + 10, by + 14, 8, 5, tunic_b)
			_rect(img, ox + 9, by + 19, 10, 3, tunic_b)
			_rect(img, ox + 11, by + 14, 3, 4, tunic_hi)
			_rect(img, ox + 16, by + 15, 2, 6, tunic_s)
			_rect(img, ox + 9, by + 21, 10, 1, GOLD_MID)
		else:
			var tw: int = 10 if gender_idx == 0 else 8
			var tx: int = 9 if gender_idx == 0 else 10
			_rect(img, ox + tx, by + 14, tw, 7, tunic_b)
			_rect(img, ox + tx + 1, by + 14, 3, 5, tunic_hi)
			_rect(img, ox + tx + tw - 2, by + 15, 2, 6, tunic_s)
			_rect(img, ox + tx, by + 20, tw, 1, GOLD_SH)
		# Ornate Shoulder Pauldrons / Mantle Clasp
		_rect(img, ox + 8, by + 13, 3, 3, GOLD_MID)
		_px(img, ox + 9, by + 13, GOLD_HI)
		_rect(img, ox + 17, by + 13, 3, 3, GOLD_MID)
		_px(img, ox + 18, by + 13, GOLD_HI)
		# Collar jewel / gold scarf clasp
		_rect(img, ox + 12, by + 14, 4, 1, GOLD_HI)
		# Belt + gilded buckle
		_rect(img, ox + 9, by + 18, 10, 1, Color(0.36, 0.22, 0.12))
		_rect(img, ox + 13, by + 18, 2, 1, GOLD_HI)

	# 4) Sleeves & Hands
	if row == 1:
		_rect(img, ox + 13 - stride, by + 15, 3, 3, tunic_hi)
		_rect(img, ox + 15 - stride, by + 17, 2, 2, skin_b)
	elif row == 0:
		_rect(img, ox + 8, by + 16, 2, 3, tunic_s)
		_rect(img, ox + 18, by + 16, 2, 3, tunic_s)
		_rect(img, ox + 8, by + 18, 2, 2, skin_b)
		_rect(img, ox + 18, by + 18, 2, 2, skin_b)

	# 5) Expressive FF6-style Head with 3-tone Skin Shading
	_rect(img, ox + 9, by + 5, 10, 8, skin_b)
	_rect(img, ox + 10, by + 5, 6, 3, skin_hi)
	_rect(img, ox + 9, by + 11, 10, 2, skin_s)
	_rect(img, ox + 17, by + 6, 2, 6, skin_s)

	# Expressive 2px-tall colored eyes with crisp white sclera (signature FF4/FF6 look!)
	if row == 0:
		# Left eye: white sclera + colored iris
		_rect(img, ox + 10, by + 8, 1, 2, Color(0.98, 0.98, 1.0, 1.0))
		_rect(img, ox + 11, by + 8, 1, 2, eye_iris)
		_px(img, ox + 11, by + 9, OUTLINE)
		# Right eye: colored iris + white sclera
		_rect(img, ox + 16, by + 8, 1, 2, eye_iris)
		_rect(img, ox + 17, by + 8, 1, 2, Color(0.98, 0.98, 1.0, 1.0))
		_px(img, ox + 16, by + 9, OUTLINE)
		if gender_idx == 1:
			_px(img, ox + 10, by + 10, Color(0.95, 0.56, 0.56, 0.78))
			_px(img, ox + 17, by + 10, Color(0.95, 0.56, 0.56, 0.78))
	elif row == 1:
		_rect(img, ox + 15, by + 8, 1, 2, Color(0.98, 0.98, 1.0, 1.0))
		_rect(img, ox + 16, by + 8, 1, 2, eye_iris)
		_px(img, ox + 16, by + 9, OUTLINE)

	# 6) Layered 3-Tone Hair with Specular Crown Highlights & Circlet Accent
	_rect(img, ox + 8, by + 3, 12, 4, hair_b)
	_rect(img, ox + 10, by + 3, 8, 2, hair_h)
	_rect(img, ox + 12, by + 3, 4, 1, hair_h.lightened(0.25))
	_rect(img, ox + 8, by + 6, 12, 1, hair_sh)
	# Subtle golden adventurer circlet / brow band on front & side
	if row != 2:
		_rect(img, ox + 10, by + 6, 8, 1, GOLD_HI)
		_px(img, ox + 13, by + 6, Color(0.42, 0.92, 1.0, 1.0))
	if row == 2:
		_rect(img, ox + 9, by + 5, 10, 8, hair_b)
		_rect(img, ox + 10, by + 5, 7, 3, hair_h)
		_rect(img, ox + 9, by + 11, 10, 2, hair_sh)
	elif row == 1:
		_rect(img, ox + 8, by + 5, 5, 8, hair_b)
		_rect(img, ox + 9, by + 5, 2, 5, hair_h)
		_rect(img, ox + 8, by + 10, 3, 3, hair_sh)

	match hair_style:
		0: # Spiky Hero
			_rect(img, ox + 9, by + 2, 2, 2, hair_b)
			_rect(img, ox + 12, by + 1, 3, 3, hair_h)
			_rect(img, ox + 16, by + 2, 2, 2, hair_b)
			_px(img, ox + 19, by + 3, hair_sh)
		1: # Swept Bob
			_rect(img, ox + 7, by + 5, 2, 7, hair_b)
			_rect(img, ox + 19, by + 5, 2, 7, hair_b)
			_px(img, ox + 8, by + 6, hair_h)
			_px(img, ox + 19, by + 6, hair_h)
		2: # Flowing Long
			_rect(img, ox + 7, by + 4, 2, 12, hair_b)
			_rect(img, ox + 19, by + 4, 2, 12, hair_b)
			_rect(img, ox + 7, by + 12, 2, 4, hair_sh)
			_rect(img, ox + 19, by + 12, 2, 4, hair_sh)
			if row == 2:
				_rect(img, ox + 9, by + 12, 10, 5, hair_b)
				_rect(img, ox + 10, by + 13, 6, 2, hair_h)
		3: # High Ponytail
			_rect(img, ox + 12, by + 1, 4, 3, hair_h)
			_rect(img, ox + 13, by + 2, 2, 1, GOLD_HI)
			if row == 1:
				_rect(img, ox + 5, by + 4, 3, 8, hair_b)
				_rect(img, ox + 6, by + 5, 1, 5, hair_h)
			elif row == 2:
				_rect(img, ox + 12, by + 4, 4, 11, hair_b)
				_rect(img, ox + 13, by + 5, 2, 6, hair_h)
		4: # Shaggy Fringe
			_rect(img, ox + 9, by + 6, 3, 2, hair_b)
			_rect(img, ox + 16, by + 6, 3, 2, hair_b)
			_rect(img, ox + 7, by + 5, 2, 6, hair_sh)
			_rect(img, ox + 19, by + 5, 2, 6, hair_sh)
		5: # Braided Crown
			_rect(img, ox + 9, by + 2, 10, 2, hair_h)
			_rect(img, ox + 11, by + 2, 6, 1, GOLD_HI)
			_rect(img, ox + 7, by + 5, 2, 9, hair_b)
			_rect(img, ox + 19, by + 5, 2, 9, hair_b)

	# 7) Crisp 1px FF6 silhouette outline around the entire character!
	_apply_frame_outline(img, ox, oy)
