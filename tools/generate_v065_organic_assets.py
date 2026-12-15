#!/usr/bin/env python3
"""
Pure-Python PNG generator for Hero Game v0.6.5:
- Seamless organic biome ground tiles (no boxy grid lines)
- Rounder, richer campfire & brazier sprites
- Curved glowing crescent slash_arc.png
- Organic ground decals (wildflowers, moss_patch, pebble_cluster, ash_cracks, crypt_moss)
"""
import os, zlib, struct, math, random

OUT_DIR = "/Users/thirdyaldevera/hero-game/hero-game/assets/textures"
DECAL_DIR = os.path.join(OUT_DIR, "decals")
os.makedirs(DECAL_DIR, exist_ok=True)


def write_png(path, w, h, pixels):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r, g, b, a = pixels[y][x]
            raw.extend((r, g, b, a))

    def chunk(ctype, data):
        c = ctype + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def make_canvas(w, h, fill=(0, 0, 0, 0)):
    return [[fill for _ in range(w)] for _ in range(h)]


def put(c, x, y, col):
    if 0 <= y < len(c) and 0 <= x < len(c[0]):
        c[y][x] = col


def draw_circle(c, cx, cy, r, col):
    for y in range(len(c)):
        for x in range(len(c[0])):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                c[y][x] = col


def draw_ellipse(c, cx, cy, rx, ry, col):
    for y in range(len(c)):
        for x in range(len(c[0])):
            dx = (x - cx) / max(0.5, rx)
            dy = (y - cy) / max(0.5, ry)
            if dx * dx + dy * dy <= 1.0:
                c[y][x] = col


def gen_ground_tile(path, base_cols, accent_cols, seed):
    rng = random.Random(seed)
    w, h = 32, 32
    c = make_canvas(w, h, base_cols[0])
    # Smooth organic mottling using wrap-around periodic waves so tiles never look boxy
    for y in range(h):
        for x in range(w):
            n = (
                math.sin(x * math.tau / w + seed) * math.cos(y * math.tau / h + seed * 0.7)
                + 0.5 * math.sin((x + y) * math.tau / w * 2.0)
                + rng.uniform(-0.35, 0.35)
            )
            if n > 0.45:
                c[y][x] = base_cols[1]
            elif n < -0.45:
                c[y][x] = base_cols[2]
            else:
                c[y][x] = base_cols[0]
    # Organic curved grass blades / pebbles
    for _ in range(14):
        bx = rng.randint(1, w - 2)
        by = rng.randint(2, h - 2)
        ac = rng.choice(accent_cols)
        put(c, bx, by, ac)
        put(c, (bx + rng.choice([-1, 0, 1])) % w, (by - 1) % h, ac)
    write_png(path, w, h, c)


def gen_campfire():
    w, h = 20, 22
    c = make_canvas(w, h)
    # Round stone fire ring
    stones = [(6, 16), (9, 17), (12, 17), (14, 15), (13, 13), (7, 13), (5, 14)]
    for sx, sy in stones:
        draw_circle(c, sx, sy, 1.6, (68, 70, 78, 255))
        put(c, sx, sy - 1, (112, 116, 126, 255))
        put(c, sx, sy + 1, (36, 38, 44, 255))
    # Crossed charred logs
    for t in range(-4, 5):
        put(c, 10 + t, 14 + t // 3, (74, 46, 28, 255))
        put(c, 10 + t, 15 - t // 3, (96, 58, 34, 255))
    # Glowing ember bed
    draw_ellipse(c, 10, 14, 3.2, 1.8, (215, 78, 24, 255))
    # Organic curved teardrop flame (outer red-orange -> mid amber -> inner bright gold -> white core)
    for y in range(4, 15):
        frac = (14 - y) / 10.0
        half_w = math.sin(frac * math.pi) * 4.4 * (1.0 - frac * 0.25)
        sway = math.sin(frac * 4.2) * 1.1
        for x in range(w):
            dx = abs(x - (10.0 + sway))
            if dx <= half_w:
                if dx <= half_w * 0.35 and y >= 9:
                    c[y][x] = (255, 252, 220, 255)
                elif dx <= half_w * 0.65 and y >= 7:
                    c[y][x] = (255, 206, 68, 255)
                elif dx <= half_w * 0.88:
                    c[y][x] = (248, 122, 34, 255)
                else:
                    c[y][x] = (196, 54, 24, 235)
    # Floating tiny sparks
    put(c, 8, 2, (255, 220, 95, 240))
    put(c, 12, 3, (255, 165, 58, 220))
    write_png(os.path.join(OUT_DIR, "campfire.png"), w, h, c)


def gen_brazier():
    w, h = 16, 18
    c = make_canvas(w, h)
    # Pedestal & curved iron bowl
    draw_ellipse(c, 8, 15, 3.5, 1.5, (42, 44, 52, 255))
    for y in range(11, 15):
        put(c, 7, y, (60, 64, 74, 255))
        put(c, 8, y, (84, 88, 100, 255))
        put(c, 9, y, (46, 48, 56, 255))
    draw_ellipse(c, 8, 10, 4.8, 2.2, (58, 62, 72, 255))
    draw_ellipse(c, 8, 9, 3.8, 1.2, (112, 116, 128, 255))
    # Organic flame
    for y in range(2, 10):
        frac = (9 - y) / 7.0
        half_w = math.sin(frac * math.pi) * 3.4
        sway = math.sin(frac * 3.8) * 0.8
        for x in range(w):
            dx = abs(x - (8.0 + sway))
            if dx <= half_w:
                if dx <= half_w * 0.4 and y >= 5:
                    c[y][x] = (255, 248, 200, 255)
                elif dx <= half_w * 0.72:
                    c[y][x] = (255, 178, 54, 255)
                else:
                    c[y][x] = (224, 78, 28, 240)
    write_png(os.path.join(OUT_DIR, "brazier.png"), w, h, c)


def gen_slash_arc():
    # Smooth curved crescent arc (zero boxy edges!)
    w, h = 24, 28
    c = make_canvas(w, h)
    cx, cy = 4.0, 14.0
    for y in range(h):
        for x in range(w):
            dx = x - cx
            dy = y - cy
            dist = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            if abs(ang) > 1.25:
                continue
            taper = math.cos(ang / 1.25 * math.pi * 0.5)
            outer_r = 16.0
            inner_r = outer_r - (5.8 * taper)
            if inner_r <= dist <= outer_r:
                mid = (dist - inner_r) / max(0.01, outer_r - inner_r)
                alpha = int(255 * math.sin(mid * math.pi) * (0.55 + 0.45 * taper))
                if mid > 0.58:
                    c[y][x] = (255, 255, 245, min(255, alpha + 35))
                else:
                    c[y][x] = (235, 242, 255, alpha)
    write_png(os.path.join(OUT_DIR, "slash_arc.png"), w, h, c)


def gen_decals():
    # 1. Wildflowers
    c = make_canvas(14, 10)
    for x, y, col in [(3, 4, (245, 212, 74, 255)), (7, 2, (238, 126, 152, 255)), (10, 5, (142, 198, 255, 255)), (5, 7, (250, 244, 224, 255))]:
        put(c, x, y + 1, (54, 104, 48, 235))
        put(c, x, y + 2, (42, 86, 40, 220))
        put(c, x, y, col)
        put(c, x - 1, y, (col[0], col[1], col[2], 190))
        put(c, x + 1, y, (col[0], col[1], col[2], 190))
    write_png(os.path.join(DECAL_DIR, "wildflowers.png"), 14, 10, c)

    # 2. Moss patch
    c = make_canvas(18, 12)
    draw_ellipse(c, 8, 6, 6.2, 3.6, (56, 98, 48, 175))
    draw_ellipse(c, 11, 5, 4.2, 2.8, (76, 124, 58, 195))
    draw_ellipse(c, 6, 7, 3.0, 2.0, (92, 142, 68, 185))
    write_png(os.path.join(DECAL_DIR, "moss_patch.png"), 18, 12, c)

    # 3. Pebble cluster
    c = make_canvas(14, 10)
    for px, py, r in [(4, 5, 1.8), (8, 4, 1.4), (10, 7, 1.5), (6, 7, 1.2)]:
        draw_circle(c, px, py, r, (112, 108, 98, 220))
        put(c, int(px), int(py - 1), (154, 148, 134, 225))
    write_png(os.path.join(DECAL_DIR, "pebble_cluster.png"), 14, 10, c)

    # 4. Ash ember cracks
    c = make_canvas(18, 12)
    pts = [(2, 7), (5, 6), (8, 5), (11, 6), (14, 5), (16, 4), (9, 7), (10, 9)]
    for px, py in pts:
        put(c, px, py, (238, 108, 36, 220))
        put(c, px, py + 1, (48, 28, 26, 200))
    put(c, 8, 5, (255, 204, 88, 240))
    write_png(os.path.join(DECAL_DIR, "ash_cracks.png"), 18, 12, c)

    # 5. Crypt moss & damp stone
    c = make_canvas(18, 12)
    draw_ellipse(c, 9, 6, 6.5, 3.5, (42, 56, 72, 170))
    draw_ellipse(c, 7, 5, 3.6, 2.2, (58, 92, 96, 185))
    put(c, 10, 6, (104, 182, 206, 180))
    put(c, 11, 5, (104, 182, 206, 150))
    write_png(os.path.join(DECAL_DIR, "crypt_moss.png"), 18, 12, c)


if __name__ == "__main__":
    gen_ground_tile(
        os.path.join(OUT_DIR, "ground_tile.png"),
        [(52, 84, 48, 255), (58, 92, 52, 255), (46, 76, 44, 255)],
        [(70, 108, 58, 255), (40, 68, 38, 255)],
        101,
    )
    gen_ground_tile(
        os.path.join(OUT_DIR, "ashen_tile.png"),
        [(58, 44, 44, 255), (66, 50, 48, 255), (48, 36, 38, 255)],
        [(82, 58, 52, 255), (40, 30, 32, 255)],
        202,
    )
    gen_ground_tile(
        os.path.join(OUT_DIR, "crypt_tile.png"),
        [(38, 44, 58, 255), (44, 52, 68, 255), (32, 37, 49, 255)],
        [(54, 64, 82, 255), (26, 30, 42, 255)],
        303,
    )
    gen_campfire()
    gen_brazier()
    gen_slash_arc()
    gen_decals()
    print("Generated v0.6.5 organic world tiles, campfire, brazier, slash_arc, and decals!")
