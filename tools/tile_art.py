"""Overworld tiles for Wildreach: a warm, hand-painted-looking 16x16 set.

Writes two sheets:
  assets/tiles/overworld.png  one column per tile (order in data/tiles.json),
                              one row per variant (VARIANTS rows)
  assets/tiles/overlays.png   soft grass edges and drop shadows drawn on top
                              of the ground by the overworld

Variants break up repetition (grass, paths, trees) or follow the neighbors
(roof ridges and eaves, shorelines). See "variants" in data/tiles.json.
"""
import random
from PIL import Image

from make_art import hexc, from_ascii, save

VARIANTS = 4
T = 16


def blank(color):
    return Image.new("RGBA", (T, T), hexc(color) if isinstance(color, str) else color)


def put(img, x, y, color):
    if 0 <= x < T and 0 <= y < T:
        img.putpixel((x, y), hexc(color) if isinstance(color, str) else color)


def speckle(img, colors, density, rng):
    for y in range(T):
        for x in range(T):
            if rng.random() < density:
                put(img, x, y, rng.choice(colors))


def blob(img, cx, cy, r, color, rng, wrap=True):
    for y in range(-r - 1, r + 2):
        for x in range(-r - 1, r + 2):
            if x * x + y * y <= r * r + rng.randint(-1, 1):
                px, py = cx + x, cy + y
                if wrap:
                    px, py = px % T, py % T
                put(img, px, py, color)


# ------------------------------------------------------------------ ground

GRASS = "#7dbb58"
GRASS_DARK = "#69a64a"
GRASS_DEEP = "#5a9441"
GRASS_LIGHT = "#94cc6a"


def grass(seed):
    rng = random.Random(seed)
    img = blank(GRASS)
    for _ in range(3):
        blob(img, rng.randrange(T), rng.randrange(T), rng.randint(2, 3), GRASS_DARK, rng)
    speckle(img, [GRASS_DARK, GRASS_LIGHT], 0.07, rng)
    # little blade tufts: dark base, light tip
    for _ in range(4):
        x, y = rng.randrange(1, 15), rng.randrange(2, 15)
        put(img, x, y, GRASS_DEEP)
        put(img, x - 1, y - 1, GRASS_LIGHT)
        put(img, x + 1, y - 1, GRASS_LIGHT)
        put(img, x, y - 1, GRASS_DARK)
    if seed % 4 == 3:   # an occasional tiny flower or pebble
        x, y = rng.randrange(2, 14), rng.randrange(2, 14)
        put(img, x, y, rng.choice(["#f8f0d8", "#f4d060", "#e8a0c0"]))
        put(img, x + 1, y + 1, GRASS_DEEP)
    return img


def path(seed):
    rng = random.Random(seed)
    img = blank("#dcbd8a")
    for _ in range(3):
        blob(img, rng.randrange(T), rng.randrange(T), 2, "#d2b07c", rng)
    speckle(img, ["#c9a571", "#e8cfa0"], 0.09, rng)
    for _ in range(2 + seed % 2):   # pebbles with a shadow
        x, y = rng.randrange(1, 14), rng.randrange(1, 14)
        put(img, x, y, "#ece0c4")
        put(img, x + 1, y, "#d8c8a8")
        put(img, x, y + 1, "#b08e60")
        put(img, x + 1, y + 1, "#b08e60")
    return img


def sand(seed):
    rng = random.Random(seed)
    img = blank("#eed9a4")
    speckle(img, ["#e0c88e", "#f8e8bc", "#d8bf84"], 0.1, rng)
    if seed % 3 == 1:   # wind ripples
        for y0 in (4, 10):
            for x in range(T):
                if (x + y0) % 6 < 4:
                    put(img, x, y0 + (x // 4) % 2, "#dcc488")
    if seed % 3 == 2:   # a little shell
        x, y = rng.randrange(3, 12), rng.randrange(3, 12)
        for dx, dy in ((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (1, -1)):
            put(img, x + dx, y + dy, "#f8d8c8")
        put(img, x + 1, y + 1, "#d89a88")
    return img


def tallgrass(seed):
    rng = random.Random(seed)
    img = grass(seed + 40)
    rows = [(2, 6), (7, 11), (12, 16)]
    for i, (top, base) in enumerate(rows):
        off = (i * 3 + seed) % 4
        for x in range(-1, T + 1, 4):
            bx = x + off
            h = base - top + rng.randint(0, 2)
            for k in range(h):
                yy = base - k
                col = "#3d7a2c" if k < 2 else ("#4f9a38" if k < h - 1 else "#8cc860")
                put(img, bx, yy, col)
                put(img, bx + 1, yy - 1 if k > 1 else yy, "#447f30" if k < h - 2 else "#a0d070")
                if k > 1:
                    put(img, bx - 1, yy - 1, "#5aa640" if k < h - 1 else "#a8d878")
    return img


def flowers(seed):
    rng = random.Random(seed)
    img = grass(seed + 80)
    palette = [("#f8e070", "#d8a030"), ("#f4a0c0", "#d06890"), ("#ffffff", "#c8c0d8"), ("#b8a8f8", "#8070c8")]
    for _ in range(4):
        petal, dark = rng.choice(palette)
        x, y = rng.randrange(2, 13), rng.randrange(2, 13)
        put(img, x + 1, y + 3, GRASS_DEEP)
        for dx, dy in ((0, 1), (1, 0), (2, 1), (1, 2)):
            put(img, x + dx, y + dy, petal)
        put(img, x + 2, y + 2, dark)
        put(img, x + 1, y + 1, "#f0a040")
    return img


def water(seed):
    rng = random.Random(seed)
    img = blank("#4d95cf")
    for y in range(T):
        for x in range(T):
            if (x * 3 + y * 5 + seed) % 11 == 0:
                put(img, x, y, "#4389c4")
    for _ in range(3):   # short wave arcs
        x, y = rng.randrange(0, 12), rng.randrange(1, 15)
        put(img, x, y + 1, "#7ab8e4")
        put(img, x + 1, y, "#9cd0f0")
        put(img, x + 2, y, "#9cd0f0")
        put(img, x + 3, y + 1, "#7ab8e4")
    if seed % 2:
        put(img, rng.randrange(T), rng.randrange(T), "#e8f6ff")
    return img


def shore(seed):
    """Water with land above it: wet sand, then a line of foam."""
    img = water(seed)
    for x in range(T):
        wave = 3 + (1 if (x // 3) % 2 else 0)
        for y in range(wave):
            put(img, x, y, "#d8c08a" if y < wave - 1 else "#c4a870")
        put(img, x, wave, "#f4fbff")
        if x % 5 != 2:
            put(img, x, wave + 1, "#b8e0f8")
    return img


# ------------------------------------------------------------------ nature

def tree(seed):
    rng = random.Random(seed)
    img = grass(seed + 120)
    leaf, dark, deep, light, line = "#4f9c3e", "#3c8032", "#2f6a2a", "#7cc45a", "#22401c"
    # trunk and roots
    for y in range(10, 16):
        for x in range(6, 10):
            put(img, x, y, "#7a5434" if x < 9 else "#5e3e26")
    put(img, 5, 15, "#5e3e26")
    put(img, 10, 15, "#5e3e26")
    for x in range(4, 12):
        put(img, x, 15 if x in (4, 11) else 16, "#4a6a30")
    # canopy: overlapping leaf clusters
    clusters = [(8, 6, 6), (4, 7, 4), (12, 7, 4), (6, 3, 4), (10, 3, 4)]
    if seed % 3 == 1:
        clusters = [(8, 5, 6), (4, 8, 4), (12, 8, 3), (8, 2, 4)]
    if seed % 3 == 2:
        clusters = [(8, 6, 7), (5, 3, 3), (11, 4, 3)]
    mask = [[False] * T for _ in range(T)]
    for cx, cy, r in clusters:
        for y in range(T):
            for x in range(T):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    mask[y][x] = True
    for y in range(T):
        for x in range(T):
            if not mask[y][x]:
                continue
            edge = any(not (0 <= x + dx < T and 0 <= y + dy < T and mask[y + dy][x + dx])
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if edge:
                col = line
            else:
                # light from the top left, darker underside
                shade = (x - 8) * 0.6 + (y - 6) * 1.0 + rng.uniform(-1.2, 1.2)
                col = light if shade < -4 else leaf if shade < 1.5 else dark if shade < 5 else deep
            put(img, x, y, col)
    for _ in range(5):   # leafy highlights
        x, y = rng.randrange(3, 11), rng.randrange(1, 7)
        if mask[y][x]:
            put(img, x, y, "#9ad870")
    if seed % 3 == 0:    # a few berries
        for _ in range(3):
            x, y = rng.randrange(4, 13), rng.randrange(4, 10)
            if mask[y][x]:
                put(img, x, y, "#d84a4a")
    return img


def fence(seed):
    img = grass(seed + 160)
    for x in range(T):
        for y, col in ((6, "#c09060"), (7, "#8a6038"), (10, "#c09060"), (11, "#8a6038")):
            put(img, x, y, col)
    for px in (2, 12):
        for y in range(3, 14):
            put(img, px, y, "#d4a670")
            put(img, px + 1, y, "#a87848")
            put(img, px + 2, y, "#7a5430")
        for dx in range(3):
            put(img, px + dx, 2, "#e8c090")
        put(img, px, 14, "#5a9441")
        put(img, px + 1, 14, "#4a7a36")
        put(img, px + 2, 14, "#4a7a36")
    return img


# ------------------------------------------------------------------ buildings

def roof(kind):
    """kind: mid, ridge (top row), eave (bottom row), single."""
    img = blank("#c0583e")
    for y in range(T):
        row = y // 4
        for x in range(T):
            sx = (x + (row % 2) * 2) % 4
            yy = y % 4
            if yy == 3:
                col = "#7c3226"
            elif yy == 2:
                col = "#a0442f" if sx in (0, 3) else "#b04e38"
            elif sx == 0:
                col = "#8e3c2c"
            elif yy == 0 and sx in (1, 2):
                col = "#d87458"
            else:
                col = "#c0583e"
            put(img, x, y, col)
    if kind in ("ridge", "single"):
        for x in range(T):
            put(img, x, 0, "#5a2a20")
            put(img, x, 1, "#8a4a38")
            put(img, x, 2, "#6a3226")
    if kind in ("eave", "single"):
        for x in range(T):
            put(img, x, 13, "#6a2c20")
            put(img, x, 14, "#3e1e18")
            put(img, x, 15, "#3e1e18" if x % 4 else "#5a2a20")
    return img


def wall(kind):
    """kind: plain, window, flowers."""
    img = blank("#d9b888")
    for y in range(T):
        for x in range(T):
            if y % 4 == 3:
                put(img, x, y, "#b08a5c")
            elif y % 4 == 0:
                put(img, x, y, "#e8cca0")
            elif (x * 7 + (y // 4) * 5) % 13 == 0:
                put(img, x, y, "#c8a474")
    for y in range(T):
        put(img, 0, y, "#8a6440")
        put(img, 15, y, "#6e4e30")
    if kind in ("window", "flowers"):
        for y in range(3, 11):
            for x in range(4, 12):
                frame = x in (4, 11) or y in (3, 10)
                put(img, x, y, "#f4ecd8" if frame else "#5a8ec4")
        for x in range(5, 11):
            put(img, x, 6, "#f4ecd8")
        for y in range(4, 10):
            put(img, 7, y, "#f4ecd8")
        put(img, 5, 4, "#c8e4f8")
        put(img, 6, 4, "#a8d0f0")
        put(img, 5, 5, "#a8d0f0")
        put(img, 8, 7, "#a8d0f0")
        for x in range(3, 13):
            put(img, x, 11, "#a88050")
    if kind == "flowers":
        for x in range(4, 12):
            put(img, x, 12, "#8a5a34")
            put(img, x, 13, "#6a4428")
        for x, c in ((4, "#e85a6a"), (6, "#f4d060"), (8, "#e85a6a"), (10, "#f4a0c0")):
            put(img, x, 11, c)
            put(img, x + 1, 11, "#4f9c3e")
    for x in range(T):
        put(img, x, 15, "#8a6440")
    return img


def door():
    img = wall("plain")
    for y in range(3, 16):
        for x in range(4, 12):
            if y == 3 and x in (4, 11):
                continue
            edge = x in (4, 11) or y == 3 or (y == 4 and x in (4, 11))
            plank = "#8a5a36" if (x - 4) % 3 else "#6e4628"
            put(img, x, y, "#4a2e1c" if edge else plank)
    for x in range(6, 10):
        put(img, x, 3, "#4a2e1c")
    put(img, 9, 10, "#f0d060")
    put(img, 9, 11, "#a07830")
    for x in range(3, 13):
        put(img, x, 15, "#a8a8a0")
    return img


def floor(seed):
    rng = random.Random(seed)
    img = blank("#c9995f")
    for y in range(T):
        for x in range(T):
            if y % 4 == 3:
                put(img, x, y, "#a2723f")
            elif (x + (y // 4) * 7 + seed * 3) % 16 == 0:
                put(img, x, y, "#a2723f")
            elif rng.random() < 0.08:
                put(img, x, y, "#bd8c54" if rng.random() < 0.6 else "#d6a870")
    return img


def inwall():
    img = blank("#a07c9a")
    for y in range(11):
        for x in range(T):
            if (x + y) % 6 == 0 or (x - y) % 6 == 0:
                put(img, x, y, "#b08cac")
            if x % 6 == 3 and y % 6 == 3:
                put(img, x, y, "#e0c870")
    for x in range(T):
        put(img, x, 11, "#e8d8b8")
        put(img, x, 12, "#7a5434")
        for y in range(13, 16):
            put(img, x, y, "#8a6040" if x % 4 else "#6a4a30")
    return img


def rug(seed):
    """Seamless so several tiles make one big rug."""
    img = floor(seed)
    for y in range(T):
        for x in range(T):
            d = abs((x % 8) - 4) + abs((y % 8) - 4)
            col = "#b4544a" if d > 3 else "#e0b860" if d == 3 else "#7a3a48" if d > 1 else "#f0d890"
            put(img, x, y, col)
    return img


def ground_shadow(img, cx, cy, rx):
    for y in range(-2, 3):
        for x in range(-rx, rx + 1):
            if (x / rx) ** 2 + (y / 2.2) ** 2 <= 1 and 0 <= cx + x < T and 0 <= cy + y < T:
                r, g, b, a = img.getpixel((cx + x, cy + y))
                img.putpixel((cx + x, cy + y), (int(r * 0.8), int(g * 0.78), int(b * 0.8), a))


def sign_on_sand(grass_sign):
    """The sign tile redrawn over sand, for beaches."""
    img = sand(22)
    base = grass(1)
    for y in range(T):
        for x in range(T):
            p = grass_sign.getpixel((x, y))
            if p != base.getpixel((x, y)):
                img.putpixel((x, y), p)
    ground_shadow(img, 8, 13, 4)
    return img


# ------------------------------------------------------------------ overlays

def grass_lip(direction):
    """A wavy fringe of grass spilling onto a path or sand from one side."""
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    for i in range(T):
        depth = 2 + (1 if (i // 2) % 3 == 0 else 0) + (1 if i % 5 == 1 else 0)
        for d in range(depth):
            col = GRASS if d < depth - 1 else GRASS_DARK
            if d == depth - 1 and i % 3 == 0:
                col = GRASS_LIGHT
            x, y = {"n": (i, d), "s": (i, T - 1 - d), "w": (d, i), "e": (T - 1 - d, i)}[direction]
            put(img, x, y, col)
        x, y = {"n": (i, depth), "s": (i, T - 1 - depth), "w": (depth, i), "e": (T - 1 - depth, i)}[direction]
        put(img, x, y, (90, 70, 40, 60))   # a faint shadow line under the lip
    return img


def shadow():
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    for y in range(5):
        a = [70, 52, 34, 18, 8][y]
        for x in range(T):
            img.putpixel((x, y), (30, 30, 50, a))
    return img


# ------------------------------------------------------------------ sheet

def build(order, extra):
    """extra: tiles made by make_art.py's older code, by name, used as is."""
    cols = {}
    for name in order:
        if name in extra:
            cols[name] = [extra[name]] * VARIANTS
    cols["grass"] = [grass(s) for s in (1, 2, 5, 3)]
    cols["path"] = [path(s) for s in (11, 12, 13, 14)]
    cols["sand"] = [sand(s) for s in (21, 22, 23, 24)]
    cols["tallgrass"] = [tallgrass(s) for s in (31, 32, 31, 32)]
    cols["flowers"] = [flowers(s) for s in (41, 42, 43, 44)]
    cols["tree"] = [tree(s) for s in (51, 52, 53, 54)]
    cols["water"] = [water(61), shore(62), water(63), water(64)]
    cols["roof"] = [roof("mid"), roof("ridge"), roof("eave"), roof("single")]
    cols["wall"] = [wall("plain"), wall("window"), wall("flowers"), wall("plain")]
    cols["door"] = [door()] * VARIANTS
    cols["fence"] = [fence(s) for s in (71, 72, 73, 74)]
    cols["floor"] = [floor(s) for s in (81, 82, 83, 84)]
    cols["inwall"] = [inwall()] * VARIANTS
    cols["rug"] = [rug(91)] * VARIANTS
    cols["sign"] = [extra["sign"], sign_on_sand(extra["sign"]), extra["sign"], extra["sign"]]
    sheet = Image.new("RGBA", (T * len(order), T * VARIANTS))
    for i, name in enumerate(order):
        for v, img in enumerate(cols[name]):
            sheet.paste(img, (i * T, v * T))
    save(sheet, "tiles", "overworld.png")
    ov = Image.new("RGBA", (T * 5, T))
    for i, d in enumerate("nswe"):
        ov.paste(grass_lip(d), (i * T, 0))
    ov.paste(shadow(), (4 * T, 0))
    save(ov, "tiles", "overlays.png")
    return cols


# ------------------------------------------------------------------ battle backdrop

def battle_backdrop(night):
    """480x200 painted scene: sky, clouds, hills, a tree line and two grassy
    platforms where the creatures stand (enemy at 374,112; player at 124,182)."""
    W, H = 480, 200
    img = Image.new("RGBA", (W, H))
    rng = random.Random(7 if night else 3)
    top, bottom = ((34, 40, 86), (80, 82, 140)) if night else ((150, 206, 238), (222, 240, 246))
    for y in range(120):
        t = y / 119
        # banded gradient, like hand-dithered sky
        t = round(t * 10) / 10
        col = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(W):
            img.putpixel((x, y), col)
    if night:
        for _ in range(70):
            img.putpixel((rng.randrange(W), rng.randrange(90)), (240, 240, 210, 255))
        for y in range(-9, 10):
            for x in range(-9, 10):
                if x * x + y * y <= 81 and (x + 4) ** 2 + (y - 2) ** 2 > 60:
                    img.putpixel((80 + x, 26 + y), (248, 240, 200, 255))
    else:
        for cx, cy, n in ((70, 28, 5), (250, 18, 4), (420, 40, 6), (160, 60, 3)):
            for i in range(n):
                ox, oy, r = cx + i * 9 - n * 4, cy + rng.randint(-3, 3), rng.randint(6, 10)
                for y in range(-r, r + 1):
                    for x in range(-r, r + 1):
                        if x * x + y * y * 2.2 <= r * r:
                            shade = (232, 240, 246) if y > r * 0.25 else (255, 255, 255)
                            img.putpixel(((ox + x) % W, max(0, oy + y)), shade + (255,))
    hills = [(70, (96, 150, 120) if not night else (44, 64, 90), 0.012, 14),
             (88, (86, 160, 92) if not night else (36, 70, 62), 0.02, 10),
             (104, (62, 128, 64) if not night else (28, 56, 44), 0.05, 5)]
    for base, col, freq, amp in hills:
        import math
        for x in range(W):
            h = base - int(amp * (math.sin(x * freq + base) + 0.6 * math.sin(x * freq * 2.3 + 1)))
            if base == 104:   # tree line: bumpy canopy
                h -= int(4 * abs(math.sin(x * 0.35)))
            for y in range(max(0, h), 120):
                img.putpixel((x, y), col + (255,))
    g1, g2, g3 = ((130, 196, 96), (114, 180, 82), (150, 210, 112)) if not night else ((52, 96, 66), (44, 84, 58), (64, 110, 76))
    for y in range(120, H):
        for x in range(W):
            c = g1
            n = (x * 13 + y * 7) % 23
            if n == 0:
                c = g2
            elif n == 11 and y % 3 == 0:
                c = g3
            img.putpixel((x, y), c + (255,))
    for (cx, cy) in ((374, 116), (124, 186)):
        rx, ry = 76, 15
        for y in range(-ry - 3, ry + 4):
            for x in range(-rx - 3, rx + 4):
                d = (x / rx) ** 2 + (y / ry) ** 2
                px, py = cx + x, cy + y
                if not (0 <= px < W and 0 <= py < H):
                    continue
                if d <= 1.0:
                    if y > ry * 0.35:
                        c = (88, 150, 64) if not night else (36, 70, 48)
                    elif d > 0.78:
                        c = (104, 168, 74) if not night else (42, 80, 54)
                    else:
                        c = (156, 212, 110) if not night else (68, 116, 80)
                        if (x * 5 + y * 11) % 17 == 0:
                            c = (176, 224, 128) if not night else (80, 130, 92)
                    img.putpixel((px, py), c + (255,))
                elif d <= 1.18 and y > 0:
                    img.putpixel((px, py), (70, 120, 52, 255) if not night else (30, 56, 40, 255))
    return img
