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


const TextureLoader = preload("res://scripts/vfx/texture_loader.gd")


static func build_character_sheet(app: Dictionary) -> ImageTexture:
	# Always load our fresh 32-bit Dragon's Dogma 2 Hero 4x3 spritesheet (144x108)
	# directly via TextureLoader so stale .godot/imported caches can never show the old 16-bit sprite.
	var base_tex: Texture2D = TextureLoader.load_tex("res://assets/textures/hero_sheet.png")
	if base_tex == null:
		return ImageTexture.new()
	var img: Image = base_tex.get_image()
	if img == null or img.is_empty():
		return ImageTexture.new()
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)

	var gender_idx: int = clampi(int(app.get("gender", 0)), 0, GENDER_STYLES.size() - 1)
	var skin_idx: int = clampi(int(app.get("skin", app.get("skin_tone", 0))), 0, SKIN_TONES.size() - 1)
	var hair_style_idx: int = clampi(int(app.get("hair_style", 0)), 0, HAIR_STYLES.size() - 1)
	var hair_col_idx: int = clampi(int(app.get("hair_color", 0)), 0, HAIR_COLORS.size() - 1)
	var tunic_idx: int = clampi(int(app.get("tunic_color", 0)), 0, TUNIC_COLORS.size() - 1)
	var pants_idx: int = clampi(int(app.get("pants_color", 0)), 0, PANTS_COLORS.size() - 1)

	var skin_base: Color = SKIN_TONES[skin_idx]["base"]
	var skin_shade: Color = SKIN_TONES[skin_idx]["shade"]
	var hair_base: Color = HAIR_COLORS[hair_col_idx]["base"]
	var hair_hi: Color = HAIR_COLORS[hair_col_idx]["hi"]
	var tunic_base: Color = TUNIC_COLORS[tunic_idx]["base"]
	var tunic_shade: Color = TUNIC_COLORS[tunic_idx]["shade"]
	var pants_base: Color = PANTS_COLORS[pants_idx]["base"]
	var pants_shade: Color = PANTS_COLORS[pants_idx]["shade"]

	var w: int = img.get_width()
	var h: int = img.get_height()
	var cell_w: int = 36
	var cell_h: int = 36

	for y in range(h):
		var ly: int = y % cell_h
		var row_i: int = y / cell_h
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var luma: float = c.r * 0.30 + c.g * 0.55 + c.b * 0.15
			var is_skin: bool = c.r >= 0.39 and c.r > c.g + 0.04 and c.g > c.b + 0.02 and (c.r - c.b) >= 0.11
			var is_cloak: bool = ly >= 12 and c.r > c.g + 0.07 and c.r > c.b + 0.05 and c.r > 0.20

			# 1) Head & neck region (ly 1..8): Skin (ly 3..8 on front/side) & Hair color
			if ly >= 1 and ly <= 8:
				if is_skin and ly >= 3 and row_i != 2:
					var st: float = clampf((luma - 0.30) / 0.42, 0.0, 1.0)
					var new_skin: Color = skin_shade.lerp(skin_base, st)
					img.set_pixel(x, y, Color(new_skin.r, new_skin.g, new_skin.b, c.a))
				elif luma > 0.09:
					var ht: float = clampf((luma - 0.14) / 0.42, 0.0, 1.0)
					var new_hair: Color = hair_base.darkened(0.28).lerp(hair_hi, ht)
					img.set_pixel(x, y, Color(new_hair.r, new_hair.g, new_hair.b, c.a))
				continue

			# 2) Cloak / Cape (tinted by chosen Tunic/Crest color)
			if is_cloak:
				var ct: float = clampf((luma - 0.12) / 0.38, 0.0, 1.0)
				var cloak_col: Color = tunic_shade.darkened(0.22).lerp(tunic_base, ct)
				img.set_pixel(x, y, Color(cloak_col.r, cloak_col.g, cloak_col.b, c.a))
				continue

			# 3) Torso / Tunic (ly 9..21): preserve metallic steel pauldrons & hands
			if ly >= 9 and ly <= 21:
				if is_skin and ly >= 15:
					var hst: float = clampf((luma - 0.30) / 0.42, 0.0, 1.0)
					var hand_col: Color = skin_shade.lerp(skin_base, hst)
					img.set_pixel(x, y, Color(hand_col.r, hand_col.g, hand_col.b, c.a))
				else:
					var is_steel: bool = ly <= 12 and absf(c.r - c.g) < 0.06 and absf(c.g - c.b) < 0.06
					if not is_steel and luma > 0.13:
						var tt: float = clampf((luma - 0.16) / 0.46, 0.0, 1.0)
						var new_tunic: Color = tunic_shade.lerp(tunic_base, tt)
						img.set_pixel(x, y, c.lerp(Color(new_tunic.r, new_tunic.g, new_tunic.b, c.a), 0.78))
				continue

			# 4) Legs / Pants (ly 22..29)
			if ly >= 22 and ly <= 29 and luma > 0.11:
				var pt: float = clampf((luma - 0.14) / 0.40, 0.0, 1.0)
				var new_pants: Color = pants_shade.lerp(pants_base, pt)
				img.set_pixel(x, y, c.lerp(Color(new_pants.r, new_pants.g, new_pants.b, c.a), 0.80))

	# 5) Distinct Gender silhouette & outfit styling (Masculine / Feminine / Neutral)
	_apply_gender_silhouette(img, w, h, cell_w, cell_h, gender_idx, tunic_base, tunic_shade, skin_base, skin_shade)

	# 6) Distinct pixel-art Hair Style accents snugly anchored to the head (4 cols x 3 rows)
	var hair_dk: Color = hair_base.darkened(0.32)
	for row in range(3):
		for col_i in range(4):
			var ox: int = col_i * cell_w
			var oy: int = row * cell_h
			_paint_hair_style(img, ox, oy, row, hair_style_idx, hair_base, hair_hi, hair_dk)

	return ImageTexture.create_from_image(img)


static func _set_px_safe(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _clear_px_safe(img: Image, x: int, y: int) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))


static func _apply_gender_silhouette(
	img: Image,
	w: int,
	h: int,
	cell_w: int,
	cell_h: int,
	gender_idx: int,
	tunic_base: Color,
	tunic_shade: Color,
	skin_base: Color,
	_skin_shade: Color
) -> void:
	var steel_hi := Color(0.70, 0.74, 0.80, 1.0)
	var steel_mid := Color(0.46, 0.50, 0.56, 1.0)
	var steel_dk := Color(0.24, 0.26, 0.32, 1.0)
	var tunic_dk: Color = tunic_shade.darkened(0.26)
	var tunic_hi: Color = tunic_base.lightened(0.14)
	var blush: Color = skin_base.lerp(Color(0.92, 0.48, 0.48, 1.0), 0.26)

	for row in range(3):
		for col_i in range(4):
			var ox: int = col_i * cell_w
			var oy: int = row * cell_h
			if ox + cell_w > w or oy + cell_h > h:
				continue

			if gender_idx == 0:
				# MASCULINE: Broad armored shoulders, sturdy straight torso, heavy belt & buckle
				if row == 0 or row == 2:
					for sy in range(8, 13):
						var pc: Color = steel_hi if sy <= 9 else (steel_mid if sy <= 11 else steel_dk)
						_set_px_safe(img, ox + 11, oy + sy, OUTLINE if sy == 8 or sy == 12 else pc)
						_set_px_safe(img, ox + 24, oy + sy, OUTLINE if sy == 8 or sy == 12 else pc)
						_set_px_safe(img, ox + 12, oy + sy, pc)
						_set_px_safe(img, ox + 23, oy + sy, pc)
					for bx in range(13, 23):
						_set_px_safe(img, ox + bx, oy + 18, GOLD_MID if (bx == 17 or bx == 18) else OUTLINE)
						_set_px_safe(img, ox + bx, oy + 19, GOLD_HI if (bx == 17 or bx == 18) else BOOT_SH)
				else:
					for sy in range(8, 12):
						_set_px_safe(img, ox + 14, oy + sy, steel_hi if sy <= 9 else steel_mid)
						_set_px_safe(img, ox + 15, oy + sy, steel_hi if sy == 8 else steel_mid)
					for bx in range(14, 22):
						_set_px_safe(img, ox + bx, oy + 18, GOLD_MID if bx == 19 else OUTLINE)

			elif gender_idx == 1:
				# FEMININE: Slim sloped shoulders, cinched hourglass waist + gilded sash,
				# flared battle-skirt tunic hem with gold trim, and softer cheek tint
				if row == 0 or row == 2:
					# 1) Slim outer bulky shoulders
					for sy in range(8, 14):
						_clear_px_safe(img, ox + 11, oy + sy)
						_clear_px_safe(img, ox + 12, oy + sy)
						_clear_px_safe(img, ox + 23, oy + sy)
						_clear_px_safe(img, ox + 24, oy + sy)
					_clear_px_safe(img, ox + 13, oy + 8)
					_clear_px_safe(img, ox + 22, oy + 8)
					# 2) Cinched waist (y=15..19)
					for wy in range(15, 20):
						_clear_px_safe(img, ox + 11, oy + wy)
						_clear_px_safe(img, ox + 12, oy + wy)
						_clear_px_safe(img, ox + 23, oy + wy)
						_clear_px_safe(img, ox + 24, oy + wy)
					for wy2 in range(16, 19):
						_clear_px_safe(img, ox + 13, oy + wy2)
						_clear_px_safe(img, ox + 22, oy + wy2)
					# Gilded waist sash
					for gx in range(14, 22):
						_set_px_safe(img, ox + gx, oy + 18, GOLD_HI if (gx == 17 or gx == 18) else GOLD_MID)
						_set_px_safe(img, ox + gx, oy + 19, GOLD_MID if (gx == 17 or gx == 18) else GOLD_SH)
					# 3) Flared battle-skirt tunic hem (y=20..25)
					for fy in range(20, 26):
						var half_w: int = 4 if fy == 20 else (5 if fy <= 22 else 6)
						for dx in range(-half_w, half_w + 1):
							var fx: int = 17 + dx + (1 if dx > 0 else 0)
							if fx < 11 or fx > 24:
								continue
							var is_edge: bool = (abs(dx) == half_w)
							var col_f: Color = OUTLINE if is_edge else (GOLD_MID if fy == 25 else (tunic_hi if (abs(dx) <= 1 and fy <= 23) else (tunic_base if fy <= 23 else tunic_shade)))
							_set_px_safe(img, ox + fx, oy + fy, col_f)
					# 4) Slimmer lower legs
					for ly in range(26, 30):
						_clear_px_safe(img, ox + 11, oy + ly)
						_clear_px_safe(img, ox + 12, oy + ly)
						_clear_px_safe(img, ox + 23, oy + ly)
						_clear_px_safe(img, ox + 24, oy + ly)
					# 5) Subtle warm cheek tint on front face
					if row == 0:
						_set_px_safe(img, ox + 16, oy + 5, blush)
						_set_px_safe(img, ox + 19, oy + 5, blush)
				else:
					# SIDE view: slimmer shoulder, cinched waist, flared skirt hem
					for sy in range(8, 12):
						_clear_px_safe(img, ox + 14, oy + sy)
					for wy in range(15, 19):
						_clear_px_safe(img, ox + 13, oy + wy)
						_clear_px_safe(img, ox + 14, oy + wy)
						_clear_px_safe(img, ox + 21, oy + wy)
					for gx in range(15, 21):
						_set_px_safe(img, ox + gx, oy + 18, GOLD_HI if gx == 18 else GOLD_MID)
					for fy in range(20, 26):
						var x_min: int = 14 if fy <= 21 else (13 if fy <= 23 else 12)
						var x_max: int = 21 if fy <= 22 else 22
						for fx in range(x_min, x_max + 1):
							var is_edge: bool = (fx == x_min or fx == x_max)
							var col_s: Color = OUTLINE if is_edge else (GOLD_MID if fy == 25 else (tunic_base if fy <= 23 else tunic_dk))
							_set_px_safe(img, ox + fx, oy + fy, col_s)

			else:
				# NEUTRAL: Sleek athletic warden — trimmed shoulder corners + diagonal leather/gold baldric sash
				if row == 0 or row == 2:
					_clear_px_safe(img, ox + 12, oy + 8)
					_clear_px_safe(img, ox + 23, oy + 8)
					_clear_px_safe(img, ox + 12, oy + 9)
					_clear_px_safe(img, ox + 23, oy + 9)
					for i in range(7):
						var sx: int = 14 + i
						var sy: int = 11 + i
						_set_px_safe(img, ox + sx, oy + sy, GOLD_MID if (i == 3) else BOOT_HI)
						_set_px_safe(img, ox + sx + 1, oy + sy, GOLD_HI if (i == 3) else BOOT_SH)
				else:
					for i in range(6):
						_set_px_safe(img, ox + 15 + i, oy + 12 + i, GOLD_MID if i == 2 else BOOT_HI)


static func _paint_hair_style(img: Image, ox: int, oy: int, row: int, style_idx: int, base_c: Color, hi_c: Color, dk_c: Color) -> void:
	# Head bounds in hero_sheet.png (36x36 cells):
	# FRONT (row 0) & BACK (row 2): x=15..19, y=1..6 (crown y=1..2)
	# SIDE  (row 1):                x=16..21, y=1..6 (back of head x=15..16, face x=19..21)
	match style_idx:
		0: # SPIKY HERO — crisp upward tufts directly attached to crown (y=0..1)
			if row == 1:
				for sx in [17, 19, 20]:
					_set_px_safe(img, ox + sx, oy + 0, hi_c)
					_set_px_safe(img, ox + sx, oy + 1, base_c)
			else:
				for sx in [16, 17, 19]:
					_set_px_safe(img, ox + sx, oy + 0, hi_c)
					_set_px_safe(img, ox + sx, oy + 1, base_c)
				_set_px_safe(img, ox + 18, oy + 1, dk_c)
		1: # SWEPT BOB — snug cheek-length side locks hugging head (no hovering gap)
			if row != 1:
				for dy in range(2, 8):
					_set_px_safe(img, ox + 15, oy + dy, base_c if dy < 6 else dk_c)
					_set_px_safe(img, ox + 20, oy + dy, base_c if dy < 6 else dk_c)
				_set_px_safe(img, ox + 16, oy + 2, hi_c)
				_set_px_safe(img, ox + 19, oy + 2, hi_c)
			else:
				for dy in range(2, 8):
					_set_px_safe(img, ox + 16, oy + dy, base_c if dy < 6 else dk_c)
					_set_px_safe(img, ox + 17, oy + dy, hi_c if dy < 4 else base_c)
		2: # FLOWING LONG — draping locks past shoulders snugly from head sides
			if row == 0:
				for dy in range(2, 12):
					_set_px_safe(img, ox + 15, oy + dy, base_c if dy < 9 else dk_c)
					_set_px_safe(img, ox + 20, oy + dy, base_c if dy < 9 else dk_c)
			elif row == 2:
				for dy in range(2, 13):
					for sx in range(15, 21):
						_set_px_safe(img, ox + sx, oy + dy, hi_c if ((sx == 17 or sx == 18) and dy < 8) else (base_c if dy < 10 else dk_c))
			else:
				for dy in range(2, 12):
					_set_px_safe(img, ox + 15, oy + dy, dk_c if dy >= 9 else base_c)
					_set_px_safe(img, ox + 16, oy + dy, hi_c if dy < 6 else base_c)
		3: # HIGH PONYTAIL — snug crown topknot + trailing plume directly behind head
			if row == 1:
				_set_px_safe(img, ox + 17, oy + 0, hi_c)
				_set_px_safe(img, ox + 18, oy + 0, base_c)
				for dy in range(1, 9):
					var px: int = 16 - (dy / 4)
					_set_px_safe(img, ox + px, oy + dy, base_c if dy < 6 else dk_c)
					_set_px_safe(img, ox + px + 1, oy + dy, hi_c if dy < 4 else base_c)
			elif row == 2:
				_set_px_safe(img, ox + 17, oy + 0, hi_c)
				_set_px_safe(img, ox + 18, oy + 0, base_c)
				for dy in range(1, 10):
					_set_px_safe(img, ox + 17, oy + dy, hi_c if dy < 5 else base_c)
					_set_px_safe(img, ox + 18, oy + dy, base_c if dy < 7 else dk_c)
			else:
				_set_px_safe(img, ox + 17, oy + 0, hi_c)
				_set_px_safe(img, ox + 18, oy + 0, base_c)
				_set_px_safe(img, ox + 16, oy + 1, base_c)
				_set_px_safe(img, ox + 19, oy + 1, base_c)
		4: # SHAGGY FRINGE — fuller crown & brow bangs resting on forehead
			if row == 1:
				for sx in range(16, 21):
					_set_px_safe(img, ox + sx, oy + 1, hi_c if (sx % 2 == 0) else base_c)
				_set_px_safe(img, ox + 20, oy + 2, base_c)
				_set_px_safe(img, ox + 21, oy + 2, dk_c)
			else:
				for sx in range(15, 20):
					_set_px_safe(img, ox + sx, oy + 1, hi_c if (sx % 2 == 0) else base_c)
				if row == 0:
					for sx in range(16, 20):
						_set_px_safe(img, ox + sx, oy + 2, base_c)
						if sx == 16 or sx == 19:
							_set_px_safe(img, ox + sx, oy + 3, dk_c)
		5: # BRAIDED CROWN — gilded circlet + snug side braid
			if row == 1:
				for sx in range(16, 21):
					_set_px_safe(img, ox + sx, oy + 2, GOLD_HI if (sx % 2 == 0) else GOLD_MID)
				for dy in range(4, 11):
					_set_px_safe(img, ox + 16, oy + dy, hi_c if (dy % 2 == 0) else dk_c)
			else:
				for sx in range(15, 20):
					_set_px_safe(img, ox + sx, oy + 2, GOLD_HI if (sx % 2 == 0) else GOLD_MID)
				for dy in range(4, 11):
					_set_px_safe(img, ox + 20, oy + dy, hi_c if (dy % 2 == 0) else dk_c)


static func _draw_px_ellipse(img: Image, ox: int, cx: int, cy: int, rx: int, ry: int, fill_c: Color, hi_c: Color, sh_c: Color, outline: bool = true) -> void:
	for dy in range(-ry - 1, ry + 2):
		for dx in range(-rx - 1, rx + 2):
			var nx: float = float(dx) / maxf(1.0, float(rx))
			var ny: float = float(dy) / maxf(1.0, float(ry))
			var d: float = nx * nx + ny * ny
			if d <= 1.0:
				var col: Color = hi_c if (ny < -0.25 or dx < -rx / 2) else (sh_c if ny > 0.35 else fill_c)
				_set_px_safe(img, ox + cx + dx, cy + dy, col)
			elif outline and d <= 1.38:
				var px: int = ox + cx + dx
				var py: int = cy + dy
				if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
					if img.get_pixel(px, py).a < 0.5:
						img.set_pixel(px, py, OUTLINE)


static func _draw_px_rect(img: Image, ox: int, x0: int, y0: int, w: int, h: int, fill_c: Color, outline_c: Color = OUTLINE) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			var is_border: bool = (x == x0 or x == x0 + w - 1 or y == y0 or y == y0 + h - 1)
			_set_px_safe(img, ox + x, y, outline_c if is_border else fill_c)


static func build_roll_sheet(app: Dictionary) -> ImageTexture:
	# Dedicated 4-frame (144x36, 36x36 cells) 32-bit pixel-art forward dodge-roll spritesheet
	# facing RIGHT (flip_h = true when rolling LEFT).
	var cell: int = 36
	var img: Image = Image.create(cell * 4, cell, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var skin_idx: int = clampi(int(app.get("skin", app.get("skin_tone", 0))), 0, SKIN_TONES.size() - 1)
	var hair_col_idx: int = clampi(int(app.get("hair_color", 0)), 0, HAIR_COLORS.size() - 1)
	var tunic_idx: int = clampi(int(app.get("tunic_color", 0)), 0, TUNIC_COLORS.size() - 1)
	var pants_idx: int = clampi(int(app.get("pants_color", 0)), 0, PANTS_COLORS.size() - 1)

	var skin_b: Color = SKIN_TONES[skin_idx]["base"]
	var skin_s: Color = SKIN_TONES[skin_idx]["shade"]
	var hair_b: Color = HAIR_COLORS[hair_col_idx]["base"]
	var hair_h: Color = HAIR_COLORS[hair_col_idx]["hi"]
	var hair_d: Color = hair_b.darkened(0.32)
	var tunic_b: Color = TUNIC_COLORS[tunic_idx]["base"]
	var tunic_s: Color = TUNIC_COLORS[tunic_idx]["shade"]
	var tunic_h: Color = tunic_b.lightened(0.16)
	var cloak_b: Color = tunic_s.darkened(0.14)
	var cloak_d: Color = tunic_s.darkened(0.34)
	var pants_b: Color = PANTS_COLORS[pants_idx]["base"]
	var pants_s: Color = PANTS_COLORS[pants_idx]["shade"]
	var steel_h: Color = Color(0.76, 0.80, 0.86, 1.0)
	var steel_m: Color = Color(0.48, 0.52, 0.58, 1.0)

	# --- FRAME 0: Forward dive / shoulder tuck launch ---
	var ox0: int = 0
	_draw_px_ellipse(img, ox0, 10, 21, 5, 3, cloak_b, tunic_s, cloak_d)
	_draw_px_rect(img, ox0, 9, 24, 6, 4, pants_b)
	_draw_px_rect(img, ox0, 7, 26, 4, 4, BOOT_HI)
	_draw_px_ellipse(img, ox0, 18, 21, 6, 4, tunic_b, tunic_h, tunic_s)
	_draw_px_ellipse(img, ox0, 22, 18, 3, 2, steel_m, steel_h, OUTLINE)
	_draw_px_ellipse(img, ox0, 25, 19, 3, 3, hair_b, hair_h, hair_d)
	_set_px_safe(img, ox0 + 26, 20, skin_b)
	_set_px_safe(img, ox0 + 27, 20, skin_s)
	_draw_px_rect(img, ox0, 19, 25, 5, 4, pants_s)
	_draw_px_rect(img, ox0, 23, 27, 4, 3, BOOT_HI)
	_set_px_safe(img, ox0 + 27, 23, skin_b)
	_set_px_safe(img, ox0 + 28, 24, OUTLINE)
	_set_px_safe(img, ox0 + 17, 22, GOLD_HI)
	_set_px_safe(img, ox0 + 18, 22, GOLD_MID)

	# --- FRAME 1: Compact tucked somersault (shoulder-down) ---
	var ox1: int = cell
	_draw_px_ellipse(img, ox1, 13, 19, 5, 4, cloak_b, tunic_s, cloak_d)
	_draw_px_ellipse(img, ox1, 18, 22, 6, 5, tunic_b, tunic_h, tunic_s)
	_draw_px_ellipse(img, ox1, 21, 19, 3, 2, steel_m, steel_h, OUTLINE)
	_draw_px_ellipse(img, ox1, 16, 25, 4, 3, pants_b, pants_b, pants_s)
	_draw_px_rect(img, ox1, 11, 22, 4, 4, BOOT_HI)
	_draw_px_ellipse(img, ox1, 23, 24, 3, 3, hair_b, hair_h, hair_d)
	_set_px_safe(img, ox1 + 24, 25, skin_b)
	_set_px_safe(img, ox1 + 17, 19, GOLD_HI)
	_set_px_safe(img, ox1 + 18, 20, GOLD_MID)
	_set_px_safe(img, ox1 + 19, 21, GOLD_SH)

	# --- FRAME 2: Inverted tumble (feet cresting over top) ---
	var ox2: int = cell * 2
	_draw_px_ellipse(img, ox2, 12, 24, 5, 3, cloak_b, tunic_s, cloak_d)
	_draw_px_ellipse(img, ox2, 18, 23, 6, 5, tunic_b, tunic_h, tunic_s)
	_draw_px_ellipse(img, ox2, 20, 17, 4, 3, pants_b, pants_b, pants_s)
	_draw_px_rect(img, ox2, 22, 14, 4, 4, BOOT_HI)
	_draw_px_rect(img, ox2, 17, 14, 4, 3, BOOT_SH)
	_draw_px_ellipse(img, ox2, 14, 24, 3, 3, hair_b, hair_h, hair_d)
	_set_px_safe(img, ox2 + 15, 25, skin_s)
	_draw_px_ellipse(img, ox2, 15, 21, 2, 2, steel_m, steel_h, OUTLINE)
	_set_px_safe(img, ox2 + 19, 21, GOLD_HI)
	_set_px_safe(img, ox2 + 20, 22, GOLD_MID)

	# --- FRAME 3: Low knee-plant recovery crouch ---
	var ox3: int = cell * 3
	_draw_px_ellipse(img, ox3, 12, 19, 4, 5, cloak_b, tunic_s, cloak_d)
	_draw_px_rect(img, ox3, 12, 25, 5, 4, pants_s)
	_draw_px_rect(img, ox3, 10, 27, 4, 3, BOOT_SH)
	_draw_px_rect(img, ox3, 19, 24, 5, 5, pants_b)
	_draw_px_rect(img, ox3, 21, 27, 5, 3, BOOT_HI)
	_draw_px_ellipse(img, ox3, 18, 20, 5, 5, tunic_b, tunic_h, tunic_s)
	_draw_px_ellipse(img, ox3, 17, 16, 3, 2, steel_m, steel_h, OUTLINE)
	for bx in range(15, 22):
		_set_px_safe(img, ox3 + bx, 23, GOLD_HI if bx == 18 else GOLD_MID)
	_draw_px_ellipse(img, ox3, 20, 12, 3, 3, hair_b, hair_h, hair_d)
	_set_px_safe(img, ox3 + 21, 13, skin_b)
	_set_px_safe(img, ox3 + 22, 13, skin_b)
	_set_px_safe(img, ox3 + 21, 14, skin_s)
	_set_px_safe(img, ox3 + 24, 23, skin_b)
	_set_px_safe(img, ox3 + 25, 23, OUTLINE)

	return ImageTexture.create_from_image(img)
