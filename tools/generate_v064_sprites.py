#!/usr/bin/env python3
"""Generate Beta v0.6.4 directional 3x4 chibi pixel-art sheets, visible armor/headgear overlays,
and distinct horizontal held weapon & shield sprites using pure-Python zlib+struct."""

import os
import struct
import zlib

BASE = "/Users/thirdyaldevera/hero-game/hero-game/assets/textures"
os.makedirs(os.path.join(BASE, "armor"), exist_ok=True)
os.makedirs(os.path.join(BASE, "held"), exist_ok=True)


def write_png(path, w, h, pixels):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        row = pixels[y]
        for x in range(w):
            r, g, b, a = row[x]
            raw.extend((r, g, b, a))

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )
    with open(path, "wb") as f:
        f.write(png)


class Canvas:
    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.px = [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]

    def set(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = col

    def rect(self, x0, y0, w, h, col):
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                self.set(x, y, col)

    def outline(self, col=(20, 16, 24, 255)):
        to_draw = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x][3] == 0:
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h and self.px[ny][nx][3] > 0:
                            to_draw.append((x, y))
                            break
        for x, y in to_draw:
            self.px[y][x] = col

    def blit(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                c = other.px[y][x]
                if c[3] > 0:
                    self.set(ox + x, oy + y, c)


OUTLINE = (18, 15, 22, 255)
SKIN = (244, 206, 172, 255)
SKIN_SH = (212, 166, 134, 255)
EYE = (22, 18, 28, 255)
EYE_HI = (245, 245, 255, 255)


def draw_chibi_character(frame_idx, dir_row, palette, mode="full"):
    """Draw one 28x28 chibi frame.
    dir_row: 0=Front(Down), 1=Side(Right), 2=Back(Up)
    frame_idx: 0=idle, 1=stepL, 2=blink/idle2, 3=stepR
    mode: 'full' (base body+head), 'armor_body' (torso+legs overlay), 'headgear' (helm/hat overlay)
    """
    c = Canvas(28, 28)
    bob = -1 if frame_idx in (1, 3) else 0
    leg_l = -1 if frame_idx == 1 else (1 if frame_idx == 3 else 0)
    leg_r = 1 if frame_idx == 1 else (-1 if frame_idx == 3 else 0)
    blink = (frame_idx == 2)

    cx = 14
    head_y = 6 + bob
    body_y = 16 + bob

    if mode in ("full", "armor_body"):
        # Optional back cape (visible on back & side, peeking on front)
        cape = palette.get("cape")
        cape_sh = palette.get("cape_sh")
        if cape:
            if dir_row == 2:  # Back: full flowing cape
                c.rect(cx - 5, body_y, 10, 8, cape)
                c.rect(cx - 4, body_y + 1, 8, 6, cape_sh)
                c.rect(cx - 3, body_y + 1, 4, 5, cape)
            elif dir_row == 1:  # Side: trailing behind (-x)
                c.rect(cx - 6, body_y + 1, 4, 7, cape_sh)
                c.rect(cx - 5, body_y + 1, 2, 6, cape)
            else:
                c.rect(cx - 5, body_y + 1, 1, 6, cape_sh)
                c.rect(cx + 4, body_y + 1, 1, 6, cape_sh)

        # Legs / Boots
        pants = palette["pants"]
        boot = palette["boot"]
        if dir_row == 1:  # Side
            c.rect(cx - 2 + leg_l, 22, 3, 4, pants)
            c.rect(cx - 2 + leg_l, 24, 3, 2, boot)
            c.rect(cx + leg_r, 22, 3, 4, pants)
            c.rect(cx + leg_r, 24, 3, 2, boot)
        else:
            c.rect(cx - 4, 22 + min(0, leg_l), 3, 4, pants)
            c.rect(cx - 4, 24 + min(0, leg_l), 3, 2, boot)
            c.rect(cx + 1, 22 + min(0, leg_r), 3, 4, pants)
            c.rect(cx + 1, 24 + min(0, leg_r), 3, 2, boot)

        # Torso / Tunic / Cuirass
        tunic = palette["tunic"]
        tunic_hi = palette["tunic_hi"]
        tunic_sh = palette["tunic_sh"]
        belt = palette["belt"]
        trim = palette.get("trim", belt)

        if dir_row == 1:  # Side torso (slightly narrower, directional highlight)
            c.rect(cx - 3, body_y, 7, 7, tunic)
            c.rect(cx + 1, body_y, 3, 5, tunic_hi)
            c.rect(cx - 3, body_y + 1, 2, 5, tunic_sh)
            c.rect(cx - 3, body_y + 4, 7, 1, belt)
            c.set(cx + 2, body_y + 4, trim)
        else:  # Front / Back torso
            c.rect(cx - 4, body_y, 8, 7, tunic)
            c.rect(cx - 3, body_y, 6, 4, tunic_hi)
            c.rect(cx - 4, body_y + 5, 8, 2, tunic_sh)
            c.rect(cx - 4, body_y + 4, 8, 1, belt)
            if dir_row == 0:
                c.rect(cx - 1, body_y + 1, 2, 5, trim)  # tabard / tunic center detail
            # Shoulders / arms
            c.rect(cx - 5, body_y + 1, 2, 4, tunic_sh)
            c.rect(cx + 3, body_y + 1, 2, 4, tunic_hi)

        # Quiver on back for Ranger
        if palette.get("quiver"):
            qcol = (138, 88, 48, 255)
            fletch = (232, 232, 236, 255)
            if dir_row == 2:
                c.rect(cx + 2, body_y - 2, 3, 6, qcol)
                c.set(cx + 2, body_y - 3, fletch)
                c.set(cx + 4, body_y - 3, fletch)
            elif dir_row == 1:
                c.rect(cx - 5, body_y - 2, 2, 6, qcol)
                c.set(cx - 5, body_y - 3, fletch)

    if mode == "full":
        # Chibi Head (big rounded pixel head matching reference!)
        hair = palette["hair"]
        hair_hi = palette["hair_hi"]
        skin = palette.get("skin", SKIN)
        skin_sh = palette.get("skin_sh", SKIN_SH)

        if dir_row == 0:  # Front
            c.rect(cx - 5, head_y, 10, 9, skin)
            c.rect(cx - 4, head_y + 8, 8, 1, skin_sh)
            # Hair cap + bangs
            c.rect(cx - 5, head_y - 1, 10, 4, hair)
            c.rect(cx - 4, head_y - 2, 8, 2, hair)
            c.rect(cx - 3, head_y - 1, 5, 1, hair_hi)
            c.set(cx - 5, head_y + 3, hair)
            c.set(cx + 4, head_y + 3, hair)
            # Expressive chibi eyes
            if not blink:
                c.rect(cx - 3, head_y + 4, 2, 3, EYE)
                c.set(cx - 3, head_y + 4, EYE_HI)
                c.rect(cx + 1, head_y + 4, 2, 3, EYE)
                c.set(cx + 1, head_y + 4, EYE_HI)
            else:
                c.rect(cx - 3, head_y + 5, 2, 1, EYE)
                c.rect(cx + 1, head_y + 5, 2, 1, EYE)
        elif dir_row == 1:  # Side (facing right)
            c.rect(cx - 4, head_y, 9, 9, skin)
            c.rect(cx - 4, head_y - 1, 9, 4, hair)
            c.rect(cx - 3, head_y - 2, 7, 2, hair)
            c.rect(cx - 2, head_y - 1, 4, 1, hair_hi)
            c.rect(cx - 5, head_y + 1, 3, 7, hair)  # back of hair
            if not blink:
                c.rect(cx + 2, head_y + 4, 2, 3, EYE)
                c.set(cx + 2, head_y + 4, EYE_HI)
            else:
                c.rect(cx + 2, head_y + 5, 2, 1, EYE)
        else:  # Back (facing up)
            c.rect(cx - 5, head_y - 1, 10, 10, hair)
            c.rect(cx - 4, head_y - 2, 8, 2, hair)
            c.rect(cx - 3, head_y, 6, 2, hair_hi)
            c.rect(cx - 4, head_y + 8, 8, 1, skin_sh)

        # Built-in headgear for companions (if specified)
        if palette.get("helm_style"):
            _draw_headgear(c, cx, head_y, dir_row, palette["helm_style"], palette)

    elif mode == "headgear":
        _draw_headgear(c, cx, head_y, dir_row, palette["helm_style"], palette)

    c.outline(OUTLINE)
    return c


def _draw_headgear(c, cx, head_y, dir_row, style, pal):
    if style == "knight_helm":
        steel = pal.get("helm_main", (134, 154, 174, 255))
        hi = pal.get("helm_hi", (196, 212, 226, 255))
        sh = pal.get("helm_sh", (82, 96, 114, 255))
        plume = pal.get("plume", (196, 56, 62, 255))
        plume_hi = pal.get("plume_hi", (236, 98, 92, 255))
        # Plume crest
        if dir_row == 1:
            c.rect(cx - 6, head_y - 4, 5, 3, plume)
            c.rect(cx - 5, head_y - 4, 3, 1, plume_hi)
        else:
            c.rect(cx - 2, head_y - 5, 4, 3, plume)
            c.rect(cx - 1, head_y - 5, 2, 1, plume_hi)
        # Dome
        c.rect(cx - 5, head_y - 2, 10, 11, steel)
        c.rect(cx - 4, head_y - 3, 8, 2, hi)
        c.rect(cx - 3, head_y - 1, 6, 3, hi)
        c.rect(cx - 5, head_y + 7, 10, 2, sh)
        # Visor slits
        if dir_row == 0:
            c.rect(cx - 4, head_y + 3, 8, 1, (36, 42, 52, 255))
            c.rect(cx - 3, head_y + 4, 1, 3, (22, 26, 36, 255))
            c.rect(cx, head_y + 4, 1, 3, (22, 26, 36, 255))
            c.rect(cx + 2, head_y + 4, 1, 3, (22, 26, 36, 255))
        elif dir_row == 1:
            c.rect(cx + 1, head_y + 3, 4, 1, (36, 42, 52, 255))
            c.rect(cx + 2, head_y + 4, 1, 3, (22, 26, 36, 255))
            c.rect(cx + 4, head_y + 4, 1, 3, (22, 26, 36, 255))

    elif style == "scout_hood":
        hd = pal.get("helm_main", (58, 98, 66, 255))
        hi = pal.get("helm_hi", (88, 142, 92, 255))
        sh = pal.get("helm_sh", (36, 62, 44, 255))
        if dir_row == 2:
            c.rect(cx - 5, head_y - 2, 10, 11, hd)
            c.rect(cx - 4, head_y - 3, 8, 2, hi)
            c.rect(cx - 3, head_y + 6, 6, 3, sh)
        elif dir_row == 1:
            c.rect(cx - 5, head_y - 2, 9, 4, hd)
            c.rect(cx - 6, head_y, 5, 9, sh)
            c.rect(cx - 4, head_y - 3, 7, 2, hi)
        else:
            c.rect(cx - 5, head_y - 2, 10, 4, hd)
            c.rect(cx - 4, head_y - 3, 8, 2, hi)
            c.rect(cx - 5, head_y + 2, 1, 6, sh)
            c.rect(cx + 4, head_y + 2, 1, 6, sh)

    elif style == "wizard_hat":
        hat = pal.get("helm_main", (68, 72, 168, 255))
        hi = pal.get("helm_hi", (108, 118, 220, 255))
        band = pal.get("helm_band", (236, 188, 64, 255))
        # Wide brim
        c.rect(cx - 7, head_y + 1, 14, 2, hat)
        c.rect(cx - 6, head_y + 1, 12, 1, hi)
        # Band
        c.rect(cx - 4, head_y, 8, 1, band)
        # Pointed cone
        c.rect(cx - 4, head_y - 2, 8, 2, hat)
        c.rect(cx - 3, head_y - 4, 6, 2, hat)
        c.rect(cx - 2, head_y - 6, 4, 2, hi)
        c.rect(cx - 3, head_y - 7, 2, 2, hat)


def build_sheet(path, palette, mode="full"):
    sheet = Canvas(28 * 4, 28 * 3)
    for r in range(3):
        for f in range(4):
            fr = draw_chibi_character(f, r, palette, mode=mode)
            sheet.blit(fr, f * 28, r * 28)
    write_png(path, sheet.w, sheet.h, sheet.px)


# ======================== 1. HERO BASE (WHITE TUNIC & PANTS) ========================
hero_base = {
    "hair": (62, 42, 34, 255),
    "hair_hi": (106, 74, 58, 255),
    "tunic": (236, 232, 224, 255),
    "tunic_hi": (252, 250, 246, 255),
    "tunic_sh": (192, 186, 178, 255),
    "belt": (118, 76, 44, 255),
    "trim": (212, 206, 194, 255),
    "pants": (74, 78, 92, 255),
    "boot": (86, 56, 38, 255),
}
build_sheet(os.path.join(BASE, "hero_sheet.png"), hero_base, mode="full")

# ======================== 2. HERO VISIBLE ARMOR OVERLAYS ========================
ironclad_pal = {
    "tunic": (124, 142, 162, 255),
    "tunic_hi": (184, 202, 218, 255),
    "tunic_sh": (76, 88, 106, 255),
    "belt": (72, 54, 42, 255),
    "trim": (182, 52, 56, 255),
    "pants": (92, 106, 124, 255),
    "boot": (68, 76, 92, 255),
    "cape": (164, 46, 52, 255),
    "cape_sh": (118, 32, 38, 255),
    "helm_style": "knight_helm",
    "helm_main": (136, 156, 178, 255),
    "helm_hi": (204, 220, 234, 255),
    "helm_sh": (82, 96, 114, 255),
    "plume": (196, 52, 58, 255),
    "plume_hi": (242, 104, 96, 255),
}
build_sheet(os.path.join(BASE, "armor/body_ironclad_sheet.png"), ironclad_pal, mode="armor_body")
build_sheet(os.path.join(BASE, "armor/head_ironclad_sheet.png"), ironclad_pal, mode="headgear")

shadowstep_pal = {
    "tunic": (56, 92, 66, 255),
    "tunic_hi": (86, 134, 94, 255),
    "tunic_sh": (36, 62, 46, 255),
    "belt": (112, 74, 42, 255),
    "trim": (196, 164, 92, 255),
    "pants": (48, 54, 62, 255),
    "boot": (68, 48, 34, 255),
    "cape": (42, 72, 52, 255),
    "cape_sh": (28, 48, 36, 255),
    "helm_style": "scout_hood",
    "helm_main": (56, 96, 66, 255),
    "helm_hi": (88, 138, 96, 255),
    "helm_sh": (34, 60, 42, 255),
}
build_sheet(os.path.join(BASE, "armor/body_shadowstep_sheet.png"), shadowstep_pal, mode="armor_body")
build_sheet(os.path.join(BASE, "armor/head_shadowstep_sheet.png"), shadowstep_pal, mode="headgear")

emberweave_pal = {
    "tunic": (144, 44, 58, 255),
    "tunic_hi": (194, 68, 76, 255),
    "tunic_sh": (92, 28, 42, 255),
    "belt": (228, 178, 58, 255),
    "trim": (244, 198, 76, 255),
    "pants": (66, 32, 48, 255),
    "boot": (52, 26, 38, 255),
    "cape": (112, 30, 48, 255),
    "cape_sh": (74, 20, 34, 255),
    "helm_style": "wizard_hat",
    "helm_main": (148, 42, 58, 255),
    "helm_hi": (204, 72, 82, 255),
    "helm_band": (244, 198, 76, 255),
}
build_sheet(os.path.join(BASE, "armor/body_emberweave_sheet.png"), emberweave_pal, mode="armor_body")
build_sheet(os.path.join(BASE, "armor/head_emberweave_sheet.png"), emberweave_pal, mode="headgear")

# ======================== 3. DIRECTIONAL CHIBI COMPANIONS ========================
aegis_pal = dict(ironclad_pal)
aegis_pal["hair"] = (48, 52, 66, 255)
aegis_pal["hair_hi"] = (84, 92, 112, 255)
aegis_pal["trim"] = (62, 152, 212, 255)
aegis_pal["cape"] = (44, 108, 168, 255)
aegis_pal["cape_sh"] = (30, 74, 122, 255)
aegis_pal["plume"] = (58, 168, 224, 255)
aegis_pal["plume_hi"] = (128, 218, 248, 255)
build_sheet(os.path.join(BASE, "companion_sheet.png"), aegis_pal, mode="full")

lyra_pal = {
    "hair": (236, 196, 84, 255),
    "hair_hi": (252, 228, 138, 255),
    "tunic": (68, 114, 72, 255),
    "tunic_hi": (98, 154, 98, 255),
    "tunic_sh": (44, 78, 50, 255),
    "belt": (124, 78, 42, 255),
    "trim": (196, 66, 56, 255),
    "pants": (72, 58, 48, 255),
    "boot": (92, 62, 38, 255),
    "cape": (182, 58, 52, 255),
    "cape_sh": (128, 38, 36, 255),
    "quiver": True,
    "helm_style": "scout_hood",
    "helm_main": (64, 112, 72, 255),
    "helm_hi": (96, 152, 102, 255),
    "helm_sh": (42, 74, 48, 255),
}
build_sheet(os.path.join(BASE, "ally_ranger_sheet.png"), lyra_pal, mode="full")

solis_pal = {
    "hair": (218, 214, 156, 255),
    "hair_hi": (244, 242, 198, 255),
    "tunic": (64, 74, 168, 255),
    "tunic_hi": (98, 112, 214, 255),
    "tunic_sh": (42, 48, 118, 255),
    "belt": (228, 184, 68, 255),
    "trim": (126, 196, 244, 255),
    "pants": (44, 48, 104, 255),
    "boot": (58, 44, 42, 255),
    "cape": (52, 62, 146, 255),
    "cape_sh": (36, 42, 104, 255),
    "helm_style": "wizard_hat",
    "helm_main": (64, 76, 174, 255),
    "helm_hi": (106, 124, 228, 255),
    "helm_band": (242, 196, 72, 255),
}
build_sheet(os.path.join(BASE, "ally_mage_sheet.png"), solis_pal, mode="full")

kael_pal = {
    "hair": (42, 40, 52, 255),
    "hair_hi": (72, 70, 88, 255),
    "tunic": (58, 56, 72, 255),
    "tunic_hi": (88, 86, 108, 255),
    "tunic_sh": (36, 34, 46, 255),
    "belt": (168, 48, 56, 255),
    "trim": (196, 58, 66, 255),
    "pants": (42, 42, 54, 255),
    "boot": (34, 30, 38, 255),
    "cape": (162, 44, 54, 255),
    "cape_sh": (112, 28, 38, 255),
    "helm_style": "scout_hood",
    "helm_main": (48, 46, 62, 255),
    "helm_hi": (78, 76, 98, 255),
    "helm_sh": (28, 26, 38, 255),
}
build_sheet(os.path.join(BASE, "ally_rogue_sheet.png"), kael_pal, mode="full")


# ======================== 4. DISTINCT HELD WEAPON & SHIELD SPRITES ========================
STEEL = (176, 192, 208, 255)
STEEL_HI = (234, 242, 250, 255)
STEEL_SH = (108, 122, 138, 255)
WOOD = (138, 88, 48, 255)
WOOD_HI = (178, 124, 72, 255)
GOLD = (232, 184, 64, 255)
CRIMSON = (196, 54, 58, 255)
ARCANE = (118, 196, 255, 255)
EMBER = (255, 148, 62, 255)


def make_held_weapon(name, w, h, draw_fn):
    c = Canvas(w, h)
    draw_fn(c)
    c.outline(OUTLINE)
    write_png(os.path.join(BASE, "held", name), w, h, c.px)


# Longsword
def _w_longsword(c):
    c.rect(2, 5, 4, 2, WOOD)
    c.rect(6, 3, 2, 6, GOLD)
    c.rect(8, 5, 12, 2, STEEL)
    c.rect(8, 5, 11, 1, STEEL_HI)
    c.set(20, 5, STEEL_HI)


make_held_weapon("held_longsword.png", 24, 12, _w_longsword)


# Claymore Greatsword
def _w_claymore(c):
    c.rect(1, 6, 6, 2, WOOD)
    c.rect(7, 3, 2, 8, GOLD)
    c.rect(9, 5, 17, 4, STEEL)
    c.rect(9, 5, 16, 2, STEEL_HI)
    c.rect(9, 8, 15, 1, STEEL_SH)
    c.rect(26, 6, 2, 2, STEEL_HI)


make_held_weapon("held_claymore.png", 30, 14, _w_claymore)


# Battle Axe (1H)
def _w_battle_axe(c):
    c.rect(2, 7, 15, 2, WOOD)
    c.rect(2, 7, 15, 1, WOOD_HI)
    c.rect(14, 3, 5, 10, STEEL)
    c.rect(17, 3, 3, 10, STEEL_HI)
    c.rect(14, 5, 2, 6, STEEL_SH)


make_held_weapon("held_battle_axe.png", 24, 16, _w_battle_axe)


# Executioner Greataxe (2H)
def _w_greataxe(c):
    c.rect(1, 9, 21, 2, WOOD)
    c.rect(1, 9, 21, 1, WOOD_HI)
    c.rect(18, 3, 7, 14, STEEL)
    c.rect(22, 2, 4, 16, STEEL_HI)
    c.rect(17, 6, 3, 8, CRIMSON)


make_held_weapon("held_greataxe.png", 30, 20, _w_greataxe)


# Crag War Hammer (1H)
def _w_hammer(c):
    c.rect(2, 7, 14, 2, WOOD)
    c.rect(14, 3, 6, 10, STEEL_SH)
    c.rect(15, 4, 4, 8, STEEL)
    c.rect(17, 4, 2, 8, STEEL_HI)


make_held_weapon("held_hammer.png", 24, 16, _w_hammer)


# Earthbreaker Maul (2H)
def _w_maul(c):
    c.rect(1, 9, 19, 2, WOOD)
    c.rect(18, 3, 9, 14, STEEL_SH)
    c.rect(19, 4, 7, 12, STEEL)
    c.rect(22, 4, 3, 12, STEEL_HI)
    c.rect(20, 8, 5, 4, GOLD)


make_held_weapon("held_maul.png", 30, 20, _w_maul)


# Vanguard Spear (2H)
def _w_spear(c):
    c.rect(1, 4, 23, 2, WOOD)
    c.rect(1, 4, 23, 1, WOOD_HI)
    c.rect(24, 3, 6, 4, STEEL)
    c.rect(25, 3, 5, 2, STEEL_HI)
    c.rect(30, 4, 2, 2, STEEL_HI)
    c.rect(22, 3, 2, 4, CRIMSON)


make_held_weapon("held_spear.png", 34, 10, _w_spear)


# Twin Fang Blades (Dual Daggers)
def _w_dual_blades(c):
    c.rect(2, 3, 3, 2, WOOD)
    c.rect(5, 2, 2, 4, GOLD)
    c.rect(7, 3, 10, 2, STEEL_HI)
    c.rect(4, 9, 3, 2, WOOD)
    c.rect(7, 8, 2, 4, GOLD)
    c.rect(9, 9, 10, 2, STEEL)


make_held_weapon("held_dual_blades.png", 22, 14, _w_dual_blades)


# Berserker Dual Axes
def _w_dual_axes(c):
    c.rect(2, 4, 12, 2, WOOD)
    c.rect(11, 2, 5, 6, STEEL_HI)
    c.rect(4, 12, 12, 2, WOOD)
    c.rect(13, 10, 5, 6, STEEL)


make_held_weapon("held_dual_axes.png", 24, 18, _w_dual_axes)


# Astral Greatstaff
def _w_staff(c):
    c.rect(1, 6, 21, 2, WOOD)
    c.rect(1, 6, 21, 1, WOOD_HI)
    c.rect(22, 4, 2, 6, GOLD)
    c.rect(23, 4, 5, 6, ARCANE)
    c.rect(24, 5, 3, 3, STEEL_HI)


make_held_weapon("held_staff.png", 30, 14, _w_staff)


# Ember Spark Wand
def _w_wand(c):
    c.rect(2, 4, 12, 2, WOOD_HI)
    c.rect(13, 3, 4, 4, EMBER)
    c.rect(14, 4, 2, 2, (255, 240, 168, 255))


make_held_weapon("held_wand.png", 20, 10, _w_wand)


# Yew Longbow (curved vertical arc facing right)
def _w_bow(c):
    for dy, dx in ((-8, 4), (-7, 6), (-6, 7), (-5, 8), (-4, 9), (-3, 9), (-2, 10), (-1, 10),
                   (0, 10), (1, 10), (2, 10), (3, 9), (4, 9), (5, 8), (6, 7), (7, 6), (8, 4)):
        c.rect(dx, 11 + dy, 2, 2, WOOD)
        c.set(dx + 1, 11 + dy, WOOD_HI)
    # Bowstring
    for y in range(4, 18):
        c.set(5, y, (226, 222, 210, 220))
    # Nocked arrow
    c.rect(5, 10, 9, 2, STEEL_HI)


make_held_weapon("held_bow.png", 16, 22, _w_bow)


# Arbalest Crossbow
def _w_crossbow(c):
    c.rect(2, 7, 16, 2, WOOD)
    c.rect(12, 2, 3, 12, STEEL)
    c.rect(13, 2, 2, 12, STEEL_HI)
    c.rect(16, 7, 5, 2, STEEL_HI)


make_held_weapon("held_crossbow.png", 24, 16, _w_crossbow)


# Steel Kite Shield (red/gold heraldic heater shield matching reference!)
def _w_shield(c):
    c.rect(3, 2, 8, 9, STEEL)
    c.rect(4, 11, 6, 2, STEEL)
    c.rect(5, 13, 4, 1, STEEL_SH)
    c.rect(4, 3, 6, 7, CRIMSON)
    c.rect(6, 4, 2, 5, GOLD)
    c.rect(5, 6, 4, 1, GOLD)
    c.rect(3, 2, 8, 1, STEEL_HI)


make_held_weapon("held_kite_shield.png", 14, 16, _w_shield)

print("Generated v0.6.4 directional 3x4 chibi sheets, armor overlays, and 14 held weapon/shield sprites.")
