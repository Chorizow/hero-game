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
	# Use our high-craft 32-bit Dragon's Dogma 2 Hero 4x3 spritesheet (144x108)
	# with optional subtle weathered cloak/tunic tinting so customization preserves 32-bit detail.
	var base_tex: Texture2D = load("res://assets/textures/hero_sheet.png")
	if base_tex == null:
		var abs_p := ProjectSettings.globalize_path("res://assets/textures/hero_sheet.png")
		var img_fb := Image.new()
		if img_fb.load(abs_p) == OK:
			return ImageTexture.create_from_image(img_fb)
		return ImageTexture.new()
	var img: Image = base_tex.get_image()
	if img == null or img.is_empty():
		return ImageTexture.new()
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)

	var tunic_idx: int = clampi(int(app.get("tunic_color", 0)), 0, TUNIC_COLORS.size() - 1)
	if tunic_idx > 0:
		var t_col: Color = TUNIC_COLORS[tunic_idx]["base"]
		# Desaturate toward Dragon's Dogma 2 earthy medieval pigment
		var dd2_tint := Color(
			lerpf(0.52, t_col.r, 0.55),
			lerpf(0.50, t_col.g, 0.55),
			lerpf(0.48, t_col.b, 0.55),
			1.0
		)
		var w: int = img.get_width()
		var h: int = img.get_height()
		for y in range(h):
			for x in range(w):
				var c: Color = img.get_pixel(x, y)
				if c.a < 0.5:
					continue
				# Gently tint burgundy cloak pixels (high R, lower G/B) to match chosen crest color
				if c.r > c.g + 0.08 and c.r > c.b + 0.06 and c.r > 0.24:
					var luma: float = c.r * 0.35 + c.g * 0.45 + c.b * 0.20
					var blended := Color(
						clampf(luma * (dd2_tint.r * 1.45), 0.08, 0.88),
						clampf(luma * (dd2_tint.g * 1.45), 0.08, 0.88),
						clampf(luma * (dd2_tint.b * 1.45), 0.08, 0.88),
						c.a
					)
					img.set_pixel(x, y, c.lerp(blended, 0.65))
	return ImageTexture.create_from_image(img)
