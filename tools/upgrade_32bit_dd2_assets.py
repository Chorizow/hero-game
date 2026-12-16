import os
import math
import numpy as np
from PIL import Image, ImageDraw

TEX_ROOT = "/Users/thirdyaldevera/hero-game/hero-game/assets/textures"


def dd2_grade_array(arr: np.ndarray, category: str) -> np.ndarray:
    """Apply 32-bit Dragon's Dogma 2 color grading & micro-shading to an RGBA uint8 array."""
    h, w, _ = arr.shape
    out = arr.astype(np.float32) / 255.0
    rgb = out[:, :, :3]
    alpha = out[:, :, 3]
    mask = alpha > 0.05

    if not np.any(mask):
        return arr

    # 1. Convert RGB -> HSV vectorized
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    maxc = np.maximum(np.maximum(r, g), b)
    minc = np.minimum(np.minimum(r, g), b)
    v = maxc
    deltac = maxc - minc
    s = np.where(maxc > 1e-5, deltac / np.maximum(maxc, 1e-5), 0.0)

    hue = np.zeros_like(maxc)
    nz = deltac > 1e-5
    rm = nz & (maxc == r)
    gm = nz & (maxc == g)
    bm = nz & (maxc == b)
    hue[rm] = ((g[rm] - b[rm]) / deltac[rm]) % 6.0
    hue[gm] = ((b[gm] - r[gm]) / deltac[gm]) + 2.0
    hue[bm] = ((r[bm] - g[bm]) / deltac[bm]) + 4.0
    hue = (hue / 6.0) % 1.0  # [0, 1)

    # Category-specific saturation & contrast targets (Dragon's Dogma 2 grounded medieval realism)
    if category == "tile":
        sat_mult = 0.62
        contrast = 0.80
        mid_shift = 0.44
        warmth = 0.035
        shade_strength = 0.07
    elif category == "foliage":
        sat_mult = 0.64
        contrast = 0.84
        mid_shift = 0.45
        warmth = 0.025
        shade_strength = 0.11
    elif category == "building":
        sat_mult = 0.66
        contrast = 0.85
        mid_shift = 0.46
        warmth = 0.030
        shade_strength = 0.10
    elif category == "character":
        sat_mult = 0.72
        contrast = 0.86
        mid_shift = 0.48
        warmth = 0.025
        shade_strength = 0.09
    elif category == "held":
        sat_mult = 0.70
        contrast = 0.88
        mid_shift = 0.50
        warmth = 0.022
        shade_strength = 0.12
    elif category == "ui":
        sat_mult = 0.74
        contrast = 0.86
        mid_shift = 0.46
        warmth = 0.032
        shade_strength = 0.06
    elif category == "title":
        sat_mult = 0.74
        contrast = 0.86
        mid_shift = 0.46
        warmth = 0.030
        shade_strength = 0.0
    else:  # icon / item / prop
        sat_mult = 0.72
        contrast = 0.86
        mid_shift = 0.48
        warmth = 0.025
        shade_strength = 0.09

    # Shift neon greens toward olive/moss (Vermund/Gransys moorland palette)
    green_mask = (hue > 0.22) & (hue < 0.46) & (s > 0.15)
    hue = np.where(green_mask, hue * 0.84 + 0.03, hue)
    # Soften harsh electric cyans/blues into weathered slate-steel
    cyan_mask = (hue > 0.47) & (hue < 0.63) & (s > 0.20)
    s = np.where(cyan_mask, s * 0.78, s)
    # Soften harsh magentas into muted royal plum
    mag_mask = (hue > 0.76) & (hue < 0.92) & (s > 0.25)
    s = np.where(mag_mask, s * 0.80, s)

    # Desaturate & lower harsh contrast (lift crushed pure blacks & soften blinding whites)
    s = np.clip(s * sat_mult, 0.0, 0.74)
    v = mid_shift + (v - 0.50) * contrast
    v = np.clip(v, 0.085, 0.915)

    # Convert HSV back to RGB
    h6 = hue * 6.0
    hi = np.floor(h6).astype(np.int32) % 6
    f = h6 - np.floor(h6)
    p = v * (1.0 - s)
    q = v * (1.0 - f * s)
    t = v * (1.0 - (1.0 - f) * s)

    nr = np.select([hi == 0, hi == 1, hi == 2, hi == 3, hi == 4, hi == 5], [v, q, p, p, t, v])
    ng = np.select([hi == 0, hi == 1, hi == 2, hi == 3, hi == 4, hi == 5], [t, v, v, q, p, p])
    nb = np.select([hi == 0, hi == 1, hi == 2, hi == 3, hi == 4, hi == 5], [p, p, t, v, v, q])

    # Split-tone: warm ochre/parchment highlights + cool weathered slate-indigo shadows
    luma = 0.299 * nr + 0.587 * ng + 0.114 * nb
    hi_w = np.clip((luma - 0.45) * 1.6, 0.0, 1.0)
    sh_w = np.clip((0.45 - luma) * 1.6, 0.0, 1.0)

    nr = nr + hi_w * warmth * 1.15 - sh_w * 0.014
    ng = ng + hi_w * warmth * 0.65 - sh_w * 0.010
    nb = nb - hi_w * warmth * 0.55 + sh_w * 0.024

    # 2. 32-bit Directional Shading & Internal Tonal Depth (preserving crisp 1px outer silhouette!)
    if shade_strength > 0.0 and h >= 8 and w >= 8:
        a_bin = (alpha > 0.5).astype(np.float32)
        up = np.pad(a_bin[:-1, :], ((1, 0), (0, 0)), constant_values=0.0)
        dn = np.pad(a_bin[1:, :], ((0, 1), (0, 0)), constant_values=0.0)
        lt = np.pad(a_bin[:, :-1], ((0, 0), (1, 0)), constant_values=0.0)
        rt = np.pad(a_bin[:, 1:], ((0, 0), (0, 1)), constant_values=0.0)
        interior = (a_bin > 0.5) & ((up + dn + lt + rt) >= 3.5)
        edge = (a_bin > 0.5) & (~interior)

        # Per-frame normalized coords for 4x3 character/armor sheets (112x84 = 28x28 cells)
        if (w, h) == (112, 84):
            yy, xx = np.mgrid[0:h, 0:w]
            fx = (xx % 28) / 27.0
            fy = (yy % 28) / 27.0
        else:
            yy, xx = np.mgrid[0:h, 0:w]
            fx = xx / max(1.0, float(w - 1))
            fy = yy / max(1.0, float(h - 1))

        dir_grad = (0.45 - fy) * 0.70 + (0.45 - fx) * 0.35

        if category in ("tile", "building", "foliage"):
            grain = (((xx * 37 + yy * 17) ^ (xx * 13 - yy * 29)) & 7) / 7.0 - 0.5
            micro = grain * 0.032
        else:
            micro = 0.0

        # Subtle 32-bit internal tonal smoothing (never blurs outer silhouette!)
        stacked = np.stack([nr, ng, nb], axis=-1)
        pad_rgb = np.pad(stacked, ((1, 1), (1, 1), (0, 0)), mode="edge")
        nbr = (
            pad_rgb[0:h, 1:w+1] + pad_rgb[2:h+2, 1:w+1] +
            pad_rgb[1:h+1, 0:w] + pad_rgb[1:h+1, 2:w+2]
        ) * 0.25
        blend_amt = 0.16 if category in ("character", "held", "building", "foliage") else 0.10
        for c, ch in enumerate([nr, ng, nb]):
            blended = ch * (1.0 - blend_amt) + nbr[:, :, c] * blend_amt
            ch_shaded = np.where(interior, blended + dir_grad * shade_strength + micro, ch)
            if c == 0:
                nr = np.where(edge & (luma < 0.16), np.maximum(ch_shaded, 0.11), ch_shaded)
            elif c == 1:
                ng = np.where(edge & (luma < 0.16), np.maximum(ch_shaded, 0.10), ch_shaded)
            else:
                nb = np.where(edge & (luma < 0.16), np.maximum(ch_shaded, 0.12), ch_shaded)

    res = np.zeros_like(out)
    res[:, :, 0] = np.where(mask, np.clip(nr, 0.0, 1.0), 0.0)
    res[:, :, 1] = np.where(mask, np.clip(ng, 0.0, 1.0), 0.0)
    res[:, :, 2] = np.where(mask, np.clip(nb, 0.0, 1.0), 0.0)
    res[:, :, 3] = alpha
    return (res * 255.0 + 0.5).astype(np.uint8)


def craft_32bit_kite_shield(path: str, size=(18, 16)):
    """Hand-craft an upright 32-bit Dragon's Dogma 2 weathered steel & brass kite shield."""
    w, h = size
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()

    outline = (30, 27, 32, 255)
    rim_hi = (176, 154, 116, 255)
    rim_mid = (132, 114, 84, 255)
    rim_lo = (84, 72, 54, 255)
    steel_hi = (148, 152, 158, 255)
    steel_mid = (106, 110, 118, 255)
    steel_lo = (70, 74, 82, 255)
    crest_hi = (158, 82, 68, 255)
    crest_lo = (112, 56, 48, 255)
    boss_hi = (212, 192, 146, 255)

    cx = (w - 1) / 2.0
    for y in range(h):
        ny = y / float(h - 1)
        if ny < 0.08:
            hw = 0.0
        elif ny < 0.48:
            hw = 5.4 - abs(ny - 0.18) * 1.4
        else:
            t = (ny - 0.48) / 0.46
            hw = max(0.0, 5.0 * (1.0 - t * t))
        if hw < 0.5:
            continue
        for x in range(w):
            dx = abs(x - cx)
            if dx <= hw + 0.85:
                is_out = (dx > hw - 0.15) or (y <= 1) or (ny > 0.90)
                is_rim = (not is_out) and ((dx > hw - 1.35) or (y == 2))
                if is_out:
                    px[x, y] = outline
                elif is_rim:
                    if x < cx and y < h * 0.55:
                        px[x, y] = rim_hi
                    elif x > cx + 1.5 or y > h * 0.72:
                        px[x, y] = rim_lo
                    else:
                        px[x, y] = rim_mid
                else:
                    in_boss = (abs(x - cx) <= 1.2 and abs(y - h * 0.42) <= 1.2)
                    in_crest = (abs(x - cx) <= 1.3 and 3 <= y <= h - 4) or (abs(y - h * 0.42) <= 1.0 and abs(x - cx) <= 3.0)
                    if in_boss:
                        px[x, y] = boss_hi if (x <= cx and y <= h * 0.42) else rim_mid
                    elif in_crest:
                        px[x, y] = crest_hi if x <= cx else crest_lo
                    else:
                        if x < cx - 0.8 and y < h * 0.55:
                            px[x, y] = steel_hi
                        elif x > cx + 0.8 or y > h * 0.68:
                            px[x, y] = steel_lo
                        else:
                            px[x, y] = steel_mid
    img.save(path)


def craft_32bit_slash_arc(path: str):
    """Hand-craft a fluid 32-bit crescent steel/parchment slash trail."""
    w, h = 24, 28
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cy = (h - 1) / 2.0
    cx = 4.0
    for y in range(h):
        for x in range(w):
            dx = x - cx
            dy = y - cy
            dist = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            if -1.28 <= ang <= 1.28:
                t_ang = 1.0 - abs(ang) / 1.28
                outer_r = 16.5
                thickness = 1.2 + 5.6 * (t_ang ** 0.75)
                inner_r = outer_r - thickness
                if inner_r <= dist <= outer_r:
                    u = (dist - inner_r) / max(0.001, thickness)
                    a = int(255 * min(1.0, (0.35 + 0.65 * t_ang) * (0.30 + 0.70 * u)))
                    if u > 0.76:
                        col = (238, 228, 206, a)
                    elif u > 0.42:
                        col = (196, 178, 148, int(a * 0.88))
                    else:
                        col = (132, 118, 102, int(a * 0.55))
                    px[x, y] = col
    img.save(path)


def classify(rel_path: str) -> str:
    low = rel_path.lower().replace("\\", "/")
    if low == "title_key_art.png":
        return "title"
    if low.startswith("ui/"):
        return "ui"
    if low.startswith("held/"):
        return "held"
    if low.startswith("armor/"):
        return "character"
    if low.startswith("icons/") or low.startswith("items/"):
        return "icon"
    if low.startswith("decals/") or "tile" in low:
        return "tile"
    if any(k in low for k in ["tree_", "shrub", "grass_", "reed", "stump"]):
        return "foliage"
    if any(k in low for k in ["house_", "guild_", "forge_", "market_", "fortress", "ruin", "tower", "wall", "pillar", "arch", "fence", "boulder", "rock_"]):
        return "building"
    if any(k in low for k in ["hero", "companion", "ally_", "npc_", "enemy", "boss_"]):
        return "character"
    return "prop"


def main():
    craft_32bit_kite_shield(os.path.join(TEX_ROOT, "held", "held_kite_shield.png"), (18, 16))
    craft_32bit_kite_shield(os.path.join(TEX_ROOT, "shield.png"), (18, 14))
    craft_32bit_slash_arc(os.path.join(TEX_ROOT, "slash_arc.png"))

    skip_exact = {
        "held/held_kite_shield.png",
        "shield.png",
        "slash_arc.png",
    }
    counts = {}
    total = 0
    for root, dirs, files in os.walk(TEX_ROOT):
        for f in sorted(files):
            if not f.lower().endswith(".png"):
                continue
            full = os.path.join(root, f)
            rel = os.path.relpath(full, TEX_ROOT).replace("\\", "/")
            if rel in skip_exact:
                counts["handcrafted"] = counts.get("handcrafted", 0) + 1
                total += 1
                continue
            cat = classify(rel)
            with Image.open(full) as im:
                rgba = im.convert("RGBA")
                arr = np.array(rgba)
            graded = dd2_grade_array(arr, cat)
            Image.fromarray(graded, mode="RGBA").save(full)
            counts[cat] = counts.get(cat, 0) + 1
            total += 1

    print(f"Upgraded {total} textures to 32-bit Dragon's Dogma 2 style:")
    for k, v in sorted(counts.items()):
        print(f"  {k}: {v}")

    samples = [
        ("hero_sheet", "hero_sheet.png"),
        ("armor_iron", "armor/body_ironclad_sheet.png"),
        ("shield", "held/held_kite_shield.png"),
        ("sword_t3", "held/held_longsword_t3.png"),
        ("slash", "slash_arc.png"),
        ("ground", "ground_tile.png"),
        ("oak", "tree_oak.png"),
        ("cottage", "house_cottage.png"),
        ("boss", "boss_giant.png"),
        ("frame", "ui/ui_frame_ornate.png"),
    ]
    sheet = Image.new("RGBA", (640, 320), (34, 32, 36, 255))
    draw = ImageDraw.Draw(sheet)
    x_cur, y_cur, row_h = 12, 12, 0
    for label, rel in samples:
        p = os.path.join(TEX_ROOT, rel)
        if not os.path.exists(p):
            continue
        im = Image.open(p).convert("RGBA")
        scale = 2 if im.width >= 64 else 3
        im_s = im.resize((im.width * scale, im.height * scale), Image.Resampling.NEAREST)
        if x_cur + im_s.width + 12 > 640:
            x_cur = 12
            y_cur += row_h + 22
            row_h = 0
        if y_cur + im_s.height + 16 > 320:
            break
        sheet.paste(im_s, (x_cur, y_cur + 12), im_s)
        draw.text((x_cur, y_cur), label, fill=(225, 214, 190, 255))
        x_cur += im_s.width + 14
        row_h = max(row_h, im_s.height + 12)
    sheet.save("/Users/thirdyaldevera/hero-game/tools/dd2_preview.png")
    print("Saved verification contact sheet to tools/dd2_preview.png")


if __name__ == "__main__":
    main()
