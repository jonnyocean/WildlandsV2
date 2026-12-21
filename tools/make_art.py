#!/usr/bin/env python3
"""Generates the placeholder pixel art for Wildreach.

Every PNG here is a stand-in. A pixel artist can overwrite any file in
assets/ with the same size and name and the game picks it up unchanged.

Run: python3 tools/make_art.py   (from the project root)
"""
import os
import random
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets")


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def from_ascii(rows, pal):
    h = len(rows)
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row.ljust(w, ".")):
            if ch != "." and ch in pal:
                img.putpixel((x, y), pal[ch])
    return img


def save(img, *path):
    p = os.path.join(OUT, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


# ---------------------------------------------------------------- creatures
# o outline, a base, b shade, c highlight, x accent, y accent 2, k eye, w eye shine
CREATURES = {
    "mossling": (["#2d4a22", "#6fb04e", "#4f8a3a", "#a6d873", "#e88fb0", "#f4e8a0"], [
        "................",
        ".......oo.......",
        "......oxxo......",
        ".......oo.......",
        ".....oooooo.....",
        "....occaaaao....",
        "...occaaaaaao...",
        "...ocaaaaaaao...",
        "..oaakwaaakwao..",
        "..oaakkaaakkao..",
        "..oaaaaaaaaaao..",
        "..obaaayyaaabo..",
        "...obbaaaabbo...",
        "....obbbbbbo....",
        ".....oooooo.....",
        "................",
    ]),
    "puddlefin": (["#1f3a5c", "#5a9ad8", "#3f74b0", "#a8d4f4", "#f4f0e0", "#e8c060"], [
        "................",
        "........o.......",
        ".......oao......",
        "......oaaao.....",
        ".....oaaaaao....",
        "....occaaaaao...",
        "...occaaaaaaao..",
        "...oaakwaaakwo..",
        "..ooaakkaaakko..",
        ".oaoaaaaaaaaao..",
        "oaaoaaaxxxaaao..",
        ".oaobaaaaaaabo..",
        "..ooobbbbbbbo...",
        ".....obo.obo....",
        "......o...o.....",
        "................",
    ]),
    "cindertail": (["#4a1e10", "#e8803e", "#c05a28", "#f8c070", "#f8e060", "#f04020"], [
        "................",
        "..o.....o.......",
        ".oao...oao......",
        ".oaaoooaao...yy.",
        ".oaaaaaaao..yxy.",
        "oaacaaaaaao.yxxy",
        "oacaaaaaaao.oxy.",
        "oakwaaakwao.oxo.",
        "oakkaaakkaoooo..",
        "oaaaayaaaaaao...",
        ".oaaayyaaaaao...",
        ".obaaaaaaabo....",
        "..obbbbbbbbo....",
        "..obo.obo.o.....",
        "...o...o........",
        "................",
    ]),
    "brookit": (["#1c3550", "#6aa8c8", "#4a80a8", "#c0e4f0", "#f4f0e0", "#8a6a4a"], [
        "................",
        "...o......o.....",
        "..oao....oao....",
        "..oaao..oaao....",
        "..oaaaooaaao....",
        ".oaccaaaaaaao...",
        ".oacaaaaaaaao...",
        ".oakwaaaakwao...",
        ".oakkaaaakkao...",
        ".oaaaaxxaaaao...",
        "..oaaaaaaaao.oo.",
        "..obaaaaaabooaao",
        "..obbbbbbbbbaao.",
        "...obo..obooo...",
        "....o....o......",
        "................",
    ]),
    "pebblot": (["#33281e", "#a08868", "#7a6448", "#c8b490", "#5a8a4a", "#f4f0e0"], [
        "................",
        "................",
        "......xx........",
        ".....xxoooo.....",
        "....oocccaao....",
        "...occaaaaaao...",
        "..ocaaaaaaaaao..",
        "..oaakwaaakwao..",
        ".oaaakkaaakkaao.",
        ".oaaaaaaaaaaaao.",
        ".obaabaaaaabaao.",
        ".obbaaaaaaaabbo.",
        "..obbbbbbbbbbo..",
        "...oooooooooo...",
        "................",
        "................",
    ]),
    "featherwisp": (["#3a4020", "#d8e098", "#a8b068", "#f8f8d8", "#e8a040", "#f4f0e0"], [
        "................",
        "......ooo.......",
        ".....occao......",
        "....occaaao.....",
        "....oakwaaao....",
        "....oakkaxxxo...",
        "..oooaaaaaoo....",
        ".obbaoaaaaao....",
        "obbbaaaaaaaaoo..",
        ".obbaaaaaaaabbo.",
        "..ooaaaaaaabbbbo",
        "....obaaaabboo..",
        ".....obbbbo.....",
        "......oxox......",
        "......o..o......",
        "................",
    ]),
    "mirewig": (["#2a1a36", "#9a68b8", "#704890", "#c8a0e0", "#a0d040", "#f4f0e0"], [
        "................",
        "................",
        "..........ooo...",
        ".........oaaao..",
        "........oakwkao.",
        "........oaaaaao.",
        ".......oaaxxao..",
        "......oaaaaao...",
        ".....oaaaao.....",
        "....oaacao......",
        "...oaaaao.......",
        "..oacaaaoooo....",
        "..oaaaaaaaaaoo..",
        "...obbbxbbxbbbo.",
        "....ooooooooo...",
        "................",
    ]),
    "glimmoth": (["#1e1a40", "#8a80e0", "#6058b8", "#d0c8ff", "#f8f0a0", "#f4f0e0"], [
        "................",
        "...o........o...",
        "....o......o....",
        ".oooooo..oooooo.",
        "oyccaaao.oaaaccyo"[:16],
        "oyaaaaaooaaaaayo"[:16],
        "oyaaaaoaaoaaaayo",
        ".oaaaoakwkoaaao.",
        ".oaaaoakkkoaaao.",
        "..obbboaaaobbbo.",
        "..obbbbobobbbbo.",
        "...obbbobobbbo..",
        "....ooooooooo...",
        "................",
        "................",
        "................",
    ]),
    "thornback": (["#2a2a18", "#8a7040", "#6a5430", "#5a9040", "#e8d0a0", "#f4f0e0"], [
        "................",
        "....c.c.c.c.....",
        "...cocococoo....",
        "..cooccooccco...",
        ".coccaccaccaoc..",
        ".occaaaaaaaaco..",
        "ocaaaaaaaaaaaco.",
        "oaaaaaaaaxxxxxo.",
        "oaaaaaaaxxkwxxxo",
        "obaaaaaaxxkkxxo.",
        "obbaaaaaxxxxxxoo",
        ".obbbbbbbxxxxo..",
        "..obo.obo.ooo...",
        "...o...o........",
        "................",
        "................",
    ]),
    "sparkit": (["#1e2448", "#7a8ad8", "#5a66b0", "#b8c4f4", "#f8d840", "#f4f0e0"], [
        "..........ooo...",
        ".o..o....oaaao..",
        "oao.oao..oacao..",
        "oaaoaao.oaaaao..",
        "oaaaaao.oaaao...",
        "oacaaaaooaao....",
        "oakwaakwoao.....",
        "oakkaakkoo......",
        "oaaaxaaaao......",
        ".oaaaaaaao......",
        ".oxaaaaxao......",
        "..obaaaabo......",
        "..obbbbbbo......",
        "..obo..obo......",
        "...o....o.......",
        "................",
    ]),
    "lumifawn": (["#3a3020", "#c8a878", "#a08058", "#f0e0b8", "#f8f0a0", "#6aa84e"], [
        ".yo........oy...",
        "..yo......oy....",
        "...oo....oo.....",
        "....oaaaao......",
        "...occaaaao.....",
        "...oakwaakwo....",
        "...oakkaakko....",
        "....oaaaaao.....",
        ".....oaaooooooo.",
        ".....oaaxaaxaaao",
        ".....oaaaaaaaxao",
        ".....oaxaaxaaaao",
        "......obaaaaaabo",
        "......oao.oao.oo",
        "......oo..oo....",
        "................",
    ]),
    "oakhorn": (["#2a2214", "#7a5a38", "#5a4028", "#5aa040", "#a8d870", "#f4f0e0"], [
        ".oo..........oo.",
        "oxxo........oxxo",
        ".oxoo......ooxo.",
        "..oxxo....oxxo..",
        "...oxxoooooxo...",
        "....oaaaaaaao...",
        "...oaccaaaaaao..",
        "...oacaaaaaaao..",
        "...oakwaaaakwo..",
        "...oakkaaaakko..",
        "..ooaaaayyaaaoo.",
        ".oaoaaaaaaaaaoao",
        ".oaobaaaaaaaboao",
        "..oobbbbbbbbboo.",
        "...obbo..obbo...",
        "....oo....oo....",
    ]),
}


# Vertical slice creatures: evolutions and Tidewater species.
CREATURES.update({
    "grovewarden": (["#2d4a22", "#5e9e44", "#3f7a2e", "#a6d873", "#f4e070", "#e88fb0"], [
        "....x..yy..x....",
        "...xyx.oo.xyx...",
        "....x.oaao.x....",
        "...oooaaaaooo...",
        "..occaaaaaaaao..",
        ".occaaaaaaaaaao.",
        ".ocaakwaaakwaao.",
        ".oaaakkaaakkaao.",
        ".oaaaaaaaaaaaao.",
        ".oyaaaayyaaaayo.",
        ".obaaaaaaaaaabo.",
        "..obaaaaaaaabo..",
        "..obbaaaaaabbo..",
        "..obo.obbo.obo..",
        "..ooo..oo..ooo..",
        "................",
    ]),
    "mossfang": (["#1a2416", "#3e6a34", "#2a4a24", "#6a9a4a", "#b070e0", "#f4f0e0"], [
        "..o..........o..",
        ".oxo...oo...oxo.",
        ".oxxo.oaao.oxxo.",
        "..oxooaaaaooxo..",
        "...oaaaaaaaao...",
        "..ocaaaaaaaaco..",
        "..oaxxaaaaxxao..",
        "..oaxkaaaakxao..",
        ".oaaaaaaaaaaaao.",
        ".oaaayoooyaaaao.",
        ".obaaaayaaaaabo.",
        ".obxaaaaaaaxabo.",
        "..obbaaaaaabbo..",
        "..obo.obbo.obo..",
        "..ooo..oo..ooo..",
        "................",
    ]),
    "tidefin": (["#16304e", "#4a8ad0", "#2f62a0", "#a0d0f4", "#f4f0e0", "#e8c060"], [
        ".......oo.......",
        "......oaao......",
        ".....oaaaao.....",
        "....oaaaaaao....",
        "...occaaaaaaoo..",
        "..occaaaaaaaaao.",
        "..oaakwaaaakwao.",
        ".ooaakkaaaakkao.",
        "oaoaaaaaaaaaaao.",
        "oaaoaaxxxxxxaao.",
        "oaaobaaxxxxaabo.",
        ".oaoobaaaaaabo..",
        "..o..obbbbbbo...",
        ".....obboobbo...",
        ".....ooo..ooo...",
        "................",
    ]),
    "blazetail": (["#4a1608", "#e06a2a", "#b04818", "#f8b060", "#f8e060", "#f03010"], [
        "..o.....o....yy.",
        ".oao...oao..yxxy",
        ".oaaoooaao.yxxxy",
        ".oaaaaaaao.yxxy.",
        "oaacaaaaaaoyxxy.",
        "oacaaaaaaaoyxy..",
        "oakwaaakwaooxyo.",
        "oakkaaakkaoxyo..",
        "oaaaaxaaaaaxo...",
        ".oaaxxxaaaaao...",
        ".obaaaaaaaabo...",
        "..obbbbbbbbbo...",
        "..obo.obo.obo...",
        "..oo...oo..oo...",
        "................",
        "................",
    ]),
    "rivercat": (["#183a40", "#4aa0a0", "#2f7a80", "#a8e0d8", "#6fb04e", "#f4f0e0"], [
        "..x........x....",
        "..ox......xo....",
        "..oao....oao....",
        "..oaaooooaao....",
        ".oaccaaaaaaao...",
        ".oacaaaaaaaao...",
        ".oakwaaaakwao...",
        ".oakkaaaakkao...",
        ".oaaaayyaaaao...",
        "..oaaaaaaaaoo.xx",
        "..obaaaaaaaaooxo",
        ".obaaaaaaaaaaxo.",
        ".obbbbbbbbbbbo..",
        "..obo..obo.obo..",
        "..oo....oo..oo..",
        "................",
    ]),
    "voltail": (["#20204a", "#8a9ae8", "#5a68c0", "#c8d0f8", "#f8f070", "#f4f0f8"], [
        "...o.......o....",
        "..oxo.....oxo...",
        "..oaxo...oxao...",
        "..oaaoooooaao.x.",
        ".oaccaaaaaaao.xx",
        ".oacaaaaaaaaoxx.",
        ".oakwaaaakwao.xx",
        "yoakkaaaakkaoxx.",
        "yyoaaaaxaaaoxx..",
        "yyyoaaaaaaaxo...",
        ".yyobaaaaaao....",
        "..oobbaaaabo....",
        "...obbbbbbo.....",
        "...obo..obo.....",
        "...oo....oo.....",
        "................",
    ]),
    "skylance": (["#2a3420", "#c8d488", "#96a458", "#f4f4d0", "#e89030", "#f4f0e0"], [
        "................",
        ".........ooo....",
        "........occao...",
        ".......ocaakwo..",
        ".......oaaakkoxx",
        "..oo..oaaaaaoo..",
        ".obbooaaaaaao...",
        "obbbbaaaaaaao...",
        ".obbbbaaaaaaaoo.",
        "..oobbbaaaaabbbo",
        "....oobaaaabboo.",
        ".......obbbbo...",
        "........oxox....",
        "........o..o....",
        "................",
        "................",
    ]),
    "bouldrum": (["#2e241a", "#9a8060", "#6e5a40", "#c8b08a", "#d8c090", "#5a8a4a"], [
        "....yy....yy....",
        "...yyoooooyyo...",
        "...ooccaaaaoo...",
        "..occaaaaaaaao..",
        ".ocaaaaaaaaaaao.",
        ".oaakwaaaaakwao.",
        "oaaakkaaaaakkaao",
        "oaaaaaaaaaaaaaao",
        "oaabaaxxxxaabaao",
        "oabaaxxxxxxaabao",
        "obbaaxxxxxxaabbo",
        "obbbaaxxxxaabbbo",
        ".obbbbaaaabbbbo.",
        "..obbo.oo.obbo..",
        "..oooo....oooo..",
        "................",
    ]),
    "shellby": (["#3a2418", "#e8b088", "#c08058", "#f8d8b8", "#5a9ad8", "#f4f0e0"], [
        "................",
        "................",
        "......oooo......",
        ".....occaao.....",
        "....ocaaabao....",
        "....oabbbbao....",
        "....oaaaabao....",
        "...ooaabbaaoo...",
        "..oxxoaaaaoxxo..",
        ".oxkwxooooxkwxo.",
        ".oxkkxxxxxxkkxo.",
        ".oxxxxxxxxxxxxo.",
        "..oxxyyxxyyxxo..",
        "..oxo.oxxo.oxo..",
        "..oo...oo...oo..",
        "................",
    ]),
    "barnaclaw": (["#2a2a30", "#7a8a9a", "#4e5a68", "#c8d0d8", "#d86048", "#f4f0e0"], [
        "oooo............",
        "oxxxo...oooo....",
        "oxxxxo.occaao...",
        ".oxxxo.ocyaycao.",
        "oxxxxo.oacaaao..",
        ".ooxxooaaaaaaao.",
        "...oxxoaabaaaao.",
        "..oxkwxxooooooo.",
        "..oxkkxxxxxxxxo.",
        "..oxxxxxxxxxxxxo",
        "..oxxxxxxxxxxxo.",
        "...oxxyyxxyyxo..",
        "...oxo.oxxo.oxo.",
        "...oo...oo...oo.",
        "................",
        "................",
    ]),
    "gullwisp": (["#2a3440", "#f4f4f0", "#b8c4cc", "#ffffff", "#e8a040", "#5a9ad8"], [
        "................",
        "......ooo.......",
        ".....oaaao......",
        "....oaaakwo.....",
        "....oaaakkoxx...",
        "....oaaaaaoxx...",
        "..ooyoaaaaoo....",
        ".oyyboaaaaaoo...",
        "oyybbaaaaaaabo..",
        ".oybbaaaaaaabbo.",
        "..oobaaaaaabbyyo",
        "....obaaaabyyoo.",
        ".....obbbboo....",
        "......oxox......",
        "......o..o......",
        "................",
    ]),
    "coralyn": (["#5a1e3a", "#f08aa0", "#c85a78", "#f8c8d0", "#f8f0a0", "#5ac8d8"], [
        "..x..o....o..x..",
        ".xox.oao.oaoxox.",
        "..oao.oaoao.oao.",
        "..oaaooaaaooaao.",
        "...oaaaaaaaaao..",
        "...occaaaaaaao..",
        "..occaaaaaaaaao.",
        "..oaakwaaakwaao.",
        "..oaakkaaakkaao.",
        "..oaaaaaxaaaaao.",
        "..obaaaaaaaaabo.",
        "...obbaaaaabbo..",
        "..yyobbbbbbbyy..",
        ".yyyyoooooooyyy.",
        "..yyyyyyyyyyyy..",
        "................",
    ]),
    "driftjelly": (["#2a1a4a", "#a890e0", "#7a60c0", "#e0d4f8", "#60e0d8", "#f4f0f8"], [
        "................",
        ".....oooooo.....",
        "...oocccaaaoo...",
        "..occaaaaaaaao..",
        "..ocaxaaaaxaao..",
        ".oaaaaaaaaaaaao.",
        ".oaakwaaaakwaao.",
        ".oaakkaaaakkaao.",
        ".obaaaaxxaaaabo.",
        "..obbbbbbbbbbo..",
        "..oxo.oxo.oxo...",
        "...xo..xo..xo...",
        "..ox..ox..ox....",
        "..x...x...x.....",
        "...x...x...x....",
        "................",
    ]),
    "saltpup": (["#283848", "#a8b8c8", "#7888a0", "#e0e8f0", "#2a2a30", "#e88a8a"], [
        "................",
        "................",
        "................",
        ".....oooooo.....",
        "....occaaaao....",
        "...occaaaaaao...",
        "...oakwaaakwo...",
        "...oakkaaakko...",
        "...oaaaxxaaao...",
        "...oaaayyaaaoo..",
        "..oaaaaaaaaaaao.",
        ".oaaaaaaaaaabbo.",
        "obbaaaaaaaabbbo.",
        "oobbbbbbbbbbboo.",
        "..ooooooooooo...",
        "................",
    ]),
    "seahound": (["#1e2e40", "#5a7ab0", "#3a5488", "#a8c4e8", "#f4f0e0", "#2a2a30"], [
        "..xxx...........",
        ".xxxxo......oo..",
        ".xxaao....ooaao.",
        "..xaaaooooaaaao.",
        "..xoaaaaaaaaao..",
        "..xoakwaaakwao..",
        "..xoakkaaakkao..",
        "...oaaaayyaaao..",
        "...oaaaaaaaaaoo.",
        "..oaaaaaaaaaaaxo",
        "..obaaaaaaaaaoxo",
        "..obbaaaaaaabxx.",
        "..obbbbbbbbbbo..",
        "..obo.obo.obo...",
        "..oo..oo..oo....",
        "................",
    ]),
    "frostfin": (["#1e3a50", "#a8d8f0", "#78b0d0", "#f0faff", "#ffffff", "#5a9ad8"], [
        "................",
        ".......x........",
        "......xox.......",
        ".....oxaxo......",
        "....oaaaaao.....",
        "..x.occaaaaao...",
        ".xox.ocaaaaaao..",
        "xoaoooakwaaaao..",
        ".oaaaaakkaaaaxo.",
        "xoaoooaaaaaaxxo.",
        ".xox.obaayyaao..",
        "..x..obbaaaabo..",
        "......obbbbbo...",
        ".......oxoxo....",
        "........x.x.....",
        "................",
    ]),
    "kelpling": (["#1e3a24", "#4a8a50", "#2e6a3a", "#8ac070", "#c0a050", "#5a9ad8"], [
        "....o..o..o.....",
        "...oao.oo.oao...",
        "...oao.oao.oao..",
        "....oaoaaooao...",
        "....oaaaaaaao...",
        "...oaccaaaaaao..",
        "...ocaaaaaaaao..",
        "...oakwaaakwao..",
        "...oakkaaakkao..",
        "...oaaaxaxaaao..",
        "...obaaaaaaabo..",
        "...obabaabaabo..",
        "....obbbbbbbo...",
        "..yyyoooooooyy..",
        ".yyyyyyyyyyyyyy.",
        "................",
    ]),
    "tidewyrm": (["#10182a", "#2e4a7a", "#1e3058", "#5a7ab0", "#9a6ac8", "#60e0d8"], [
        ".....xooo.......",
        "....xoccao......",
        "...xocaakwo.....",
        "...xoaaakkoo....",
        "....oaaaaaayo...",
        ".....ooaaaoo....",
        "..xx...oaao.....",
        ".xooo..oaao.....",
        "xoaaaooaaao.....",
        "oaaobaaaaao..xx.",
        "oaao.obaaaooxoo.",
        "oaao..obbbbbaao.",
        ".oaoo..oooobbo..",
        "..obbooooobbo...",
        "...oooooooooo...",
        "................",
    ]),
})

def scale2x(rows):
    """EPX / Scale2x on a character grid: doubles the size and rounds off
    stair-step diagonals, so curves read as curves instead of blocks."""
    h, w = len(rows), len(rows[0])

    def at(x, y):
        return rows[y][x] if 0 <= x < w and 0 <= y < h else "."
    out = [[None] * (w * 2) for _ in range(h * 2)]
    for y in range(h):
        for x in range(w):
            p = at(x, y)
            a, b, c, d = at(x, y - 1), at(x + 1, y), at(x - 1, y), at(x, y + 1)
            e0 = a if (c == a and c != d and a != b) else p
            e1 = b if (a == b and a != c and b != d) else p
            e2 = c if (d == c and d != b and c != a) else p
            e3 = d if (b == d and b != a and d != c) else p
            out[y * 2][x * 2], out[y * 2][x * 2 + 1] = e0, e1
            out[y * 2 + 1][x * 2], out[y * 2 + 1][x * 2 + 1] = e2, e3
    return out


def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,)


def refine(rows, pal):
    """Turns a 16x16 sprite into a softer 32x32 one: smoothed curves, a thin
    outline tinted by the color it wraps, light from the top left and a
    darker underside."""
    g = scale2x([r[:16].ljust(16, ".") for r in rows])
    h, w = len(g), len(g[0])

    def at(x, y):
        return g[y][x] if 0 <= x < w and 0 <= y < h else "."
    # thin the outline to one pixel: inner outline pixels take the fill color
    thin = [row[:] for row in g]
    for y in range(h):
        for x in range(w):
            if g[y][x] == "o" and all(at(x + dx, y + dy) != "." for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                near = [at(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)]
                fill = [n for n in near if n not in ".o"]
                thin[y][x] = max(set(fill), key=fill.count) if fill else "o"
    g = thin
    # eye shine: one pixel, not a 2x2 block
    for y in range(h):
        for x in range(w):
            if g[y][x] == "w" and (at(x - 1, y) == "w" or at(x, y - 1) == "w"):
                g[y][x] = "k"
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ys = [y for y in range(h) if any(ch != "." for ch in g[y])]
    top, bottom = (min(ys), max(ys)) if ys else (0, h)
    for y in range(h):
        for x in range(w):
            ch = g[y][x]
            if ch == "." or ch not in pal:
                continue
            col = pal[ch]
            if ch == "o":
                fill = [at(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if at(x + dx, y + dy) not in ".o"]
                if fill:
                    inner = pal.get(max(set(fill), key=fill.count), col)
                    lower = (y - top) / max(1, bottom - top)
                    col = mix(mix(inner, (0, 0, 0), 0.62), pal["o"], 0.35 + 0.45 * lower)
            elif ch in "abcxy":
                edge_dr = at(x + 2, y + 2) in ".o" or at(x + 1, y + 3) in ".o"
                edge_ul = at(x - 2, y - 2) in ".o" or at(x - 1, y - 3) in ".o"
                if edge_dr and not edge_ul:
                    col = mix(col, pal["b"] if ch == "a" else (0, 0, 0), 0.55 if ch == "a" else 0.18)
                elif edge_ul and not edge_dr:
                    col = mix(col, pal["c"] if ch == "a" else (255, 255, 255), 0.5 if ch == "a" else 0.2)
                # soft vertical light falloff
                col = mix(col, (40, 30, 60), 0.12 * max(0.0, (y - top) / max(1, bottom - top) - 0.5))
            img.putpixel((x, y), col)
    return img


def make_creatures():
    for cid, (cols, rows) in CREATURES.items():
        o, a, b, c, x, y = cols
        pal = {
            "o": hexc(o), "a": hexc(a), "b": hexc(b), "c": hexc(c),
            "x": hexc(x), "y": hexc(y),
            "k": hexc("#1a1420"), "w": hexc("#ffffff"),
        }
        small = from_ascii([r[:16].ljust(16, ".") for r in rows], pal)
        save(small, "creatures", cid + ".png")  # 16x16 overworld / icon
        big = refine(rows, pal)                 # 32x32, shown at 4x in battle
        save(big.resize((64, 64), Image.NEAREST), "creatures", cid + "_battle.png")


# ---------------------------------------------------------------- tiles
TILE_ORDER = [
    "grass", "path", "tallgrass", "tree", "water", "flowers", "roof", "wall",
    "door", "fence", "floor", "inwall", "sign", "rug", "counter", "bridge", "bramble", "shelf",
    "sand", "palm", "rock", "dock", "seagrass",
]


def noise_tile(base, dots, seed, density=0.18):
    rnd = random.Random(seed)
    img = Image.new("RGBA", (16, 16), hexc(base))
    for yy in range(16):
        for xx in range(16):
            if rnd.random() < density:
                img.putpixel((xx, yy), hexc(rnd.choice(dots)))
    return img


def make_tiles():
    import tile_art  # the painted ground, trees and buildings live there
    tiles = {}
    tiles["grass"] = tile_art.grass(1)
    tiles["path"] = tile_art.path(11)
    tg = tiles["grass"].copy()
    for bx in (1, 5, 9, 13):
        for by in (3, 10):
            for i in range(5):
                tg.putpixel((bx + (i % 2), by + 4 - i), hexc("#3f7a2e" if i < 2 else "#559a3a"))
                tg.putpixel((bx + 2, by + 4 - i // 2), hexc("#4a8a34"))
    tiles["tallgrass"] = tg
    tree = tiles["grass"].copy()
    canopy = ["....oooooooo....", "..ooaaaaaacaoo..", ".oaaaacaaaaacao.", ".oaacaaaaaaaaao.",
              "oaaaaaaacaaaaaao", "oabaaaaaaaaabaao", "oaabaaacaaaaaabo", ".obbaaaaaaabbbo.",
              ".obbbbaaabbbbbo.", "..oobbbbbbbboo..", "....oootttoo....", "......otto......",
              "......otto......", ".....ottto......", "....ooootoo.....", "................"]
    tree.alpha_composite(from_ascii(canopy, {"o": hexc("#24401c"), "a": hexc("#4e9a3e"), "b": hexc("#3a7a30"),
                                             "c": hexc("#78c058"), "t": hexc("#7a5434")}))
    tiles["tree"] = tree
    water = Image.new("RGBA", (16, 16), hexc("#4a90c8"))
    for (wx, wy) in [(2, 3), (9, 6), (4, 11), (11, 13)]:
        for i in range(4):
            water.putpixel((wx + i, wy), hexc("#9ad0f0"))
    tiles["water"] = tile_art.water(61)
    fl = tiles["grass"].copy()
    rnd = random.Random(7)
    for _ in range(6):
        fx, fy = rnd.randint(1, 13), rnd.randint(1, 13)
        col = rnd.choice(["#f4e060", "#f090b0", "#ffffff", "#b0a0f0"])
        for dx, dy in [(0, 1), (1, 0), (2, 1), (1, 2)]:
            fl.putpixel((fx + dx, fy + dy), hexc(col))
        fl.putpixel((fx + 1, fy + 1), hexc("#e08030"))
    tiles["flowers"] = fl
    roof = Image.new("RGBA", (16, 16), hexc("#b0503c"))
    for yy in range(16):
        for xx in range(16):
            if yy % 4 == 3:
                roof.putpixel((xx, yy), hexc("#7a3428"))
            elif (xx + (yy // 4) * 4) % 8 == 0:
                roof.putpixel((xx, yy), hexc("#8a3c2e"))
            elif yy % 4 == 0:
                roof.putpixel((xx, yy), hexc("#c86a50"))
    tiles["roof"] = roof
    wall = Image.new("RGBA", (16, 16), hexc("#e8d4a8"))
    for yy in range(16):
        for xx in range(16):
            if xx in (0, 15) or yy == 15:
                wall.putpixel((xx, yy), hexc("#8a6a44"))
    for yy in range(5, 11):
        for xx in range(5, 11):
            wall.putpixel((xx, yy), hexc("#6a9ac8") if 5 < xx < 10 and 5 < yy < 10 else hexc("#8a6a44"))
    tiles["wall"] = wall
    door = wall.copy()
    for yy in range(4, 16):
        for xx in range(4, 12):
            door.putpixel((xx, yy), hexc("#7a5030") if xx not in (4, 11) else hexc("#4a3020"))
    door.putpixel((9, 10), hexc("#f0d060"))
    tiles["door"] = door
    fence = tiles["grass"].copy()
    for xx in range(16):
        fence.putpixel((xx, 6), hexc("#a07848"))
        fence.putpixel((xx, 10), hexc("#a07848"))
    for px in (2, 13):
        for yy in range(3, 14):
            fence.putpixel((px, yy), hexc("#7a5430"))
            fence.putpixel((px + 1, yy), hexc("#a07848"))
    tiles["fence"] = fence
    floor = Image.new("RGBA", (16, 16), hexc("#c89a64"))
    for yy in range(16):
        for xx in range(16):
            if yy % 4 == 0:
                floor.putpixel((xx, yy), hexc("#a87a4a"))
            elif (xx + (yy // 4) * 6) % 12 == 0:
                floor.putpixel((xx, yy), hexc("#a87a4a"))
    floor = tiles["floor"] = tile_art.floor(81)
    inwall = Image.new("RGBA", (16, 16), hexc("#8a6a8a"))
    for xx in range(16):
        inwall.putpixel((xx, 12), hexc("#5a445a"))
        for yy in range(13, 16):
            inwall.putpixel((xx, yy), hexc("#6a4a34"))
    tiles["inwall"] = tile_art.inwall()
    sign = tiles["grass"].copy()
    sign.alpha_composite(from_ascii(["................", "................", "..oooooooooooo..",
                                     "..owwwwwwwwwwo..", "..owttttttttwo..", "..owwwwwwwwwwo..",
                                     "..owttttttwwwo..", "..owwwwwwwwwwo..", "..oooooooooooo..",
                                     ".......oo.......", ".......oo.......", ".......oo.......",
                                     "......oooo......"],
                                    {"o": hexc("#5a3a20"), "w": hexc("#c8a070"), "t": hexc("#7a5434")}), (0, 0))
    tiles["sign"] = sign
    rug = floor.copy()
    for yy in range(2, 14):
        for xx in range(2, 14):
            edge = xx in (2, 13) or yy in (2, 13)
            rug.putpixel((xx, yy), hexc("#e0c060") if edge else hexc("#5a8a4a"))
    tiles["rug"] = rug
    counter = floor.copy()
    for yy in range(3, 16):
        for xx in range(16):
            counter.putpixel((xx, yy), hexc("#7a5030") if yy > 5 else hexc("#a87040"))
    tiles["counter"] = counter
    bridge = tiles["water"].copy()
    for yy in range(16):
        for xx in range(1, 15):
            bridge.putpixel((xx, yy), hexc("#b08050") if yy % 4 else hexc("#7a5430"))
    tiles["bridge"] = bridge

    br = tiles["grass"].copy()
    br.alpha_composite(from_ascii([
        "................", "...oo....oo.....", "..oaao..oaaoo...", ".oaabaooaabaao..", ".oabaaabaaabao..",
        "oaaaxaaaaxaaaao.", "oabaaabaaabaaao.", "oaaaaaxaaaaxabo.", ".oabaaaaabaaao..", ".oaaxaabaaaxao..",
        "..oaaaaaaaaao...", "...ooaaaaaoo....", ".....ooooo......", "................", "................", "................"],
        {"o": hexc("#2a3a1c"), "a": hexc("#4a6a30"), "b": hexc("#3a5424"), "x": hexc("#a03050")}))
    tiles["bramble"] = br
    shelf = tiles["inwall"].copy()
    for yy in range(2, 12):
        for xx in range(1, 15):
            shelf.putpixel((xx, yy), hexc("#6a4a2a") if yy in (2, 6, 11) or xx in (1, 14) else
                           hexc(["#c85a4a", "#4a7ab8", "#e0c060", "#5a9a4a"][(xx // 3) % 4]))
    tiles["shelf"] = shelf

    # Tidewater
    sand = tile_art.sand(21)
    tiles["sand"] = sand
    palm = sand.copy()
    tile_art.ground_shadow(palm, 8, 14, 5)
    palm.alpha_composite(from_ascii([
        "..oo.....oo.....", ".oaao...oaaoo...", "oaaaaooaaaaaao..", ".ooaaaaaaaooaao.", "...oaaxxaaao.oo.",
        "..oaaooyyoaao...", ".oao..oyyo.oao..", ".oo...oyyo..oo..", "......oyyo......", ".......oyyo.....",
        ".......oyyo.....", "......oyyo......", "......oyyo......", ".....ooyyoo.....", "....obbbbbbo....", "................"],
        {"o": hexc("#2a3a1c"), "a": hexc("#5a9a3a"), "x": hexc("#8a5a2a"), "y": hexc("#a8784a"), "b": hexc("#c8b078")}))
    tiles["palm"] = palm
    rock = sand.copy()
    tile_art.ground_shadow(rock, 8, 11, 7)
    rock.alpha_composite(from_ascii([
        "................", "................", ".....oooooo.....", "...ooccaaaaoo...", "..occaaaaaaaao..",
        "..ocaaaaaaabao..", ".oaaaaabaaaaabo.", ".oaabaaaaaabbbo.", ".obaaaaaabbbbbo.", ".obbaaabbbbbbbo.",
        "..obbbbbbbbbbo..", "...oooooooooo...", "................", "................", "................", "................"],
        {"o": hexc("#3a3a40"), "a": hexc("#9a9aa0"), "b": hexc("#707078"), "c": hexc("#c8c8d0")}))
    tiles["rock"] = rock
    dock = tiles["water"].copy()
    for yy in range(16):
        for xx in range(16):
            dock.putpixel((xx, yy), hexc("#6a4a2a") if yy % 4 == 3 or xx in (0, 15) else hexc("#b08858"))
    tiles["dock"] = dock
    sg = sand.copy()
    for bx in (1, 5, 9, 13):
        for by in (3, 10):
            for i in range(5):
                sg.putpixel((bx + (i % 2), by + 4 - i), hexc("#2e7a6a" if i < 2 else "#4a9a7a"))
                sg.putpixel((bx + 2, by + 4 - i // 2), hexc("#3a8a6a"))
    tiles["seagrass"] = sg

    tile_art.build(TILE_ORDER, tiles)


# ---------------------------------------------------------------- characters
PERSON_DOWN = [
    "......hhhh......",
    ".....hhhhhh.....",
    "....hhhhhhhh....",
    "....hssssssh....",
    "....skwsskws....",
    "....ssssssss....",
    ".....ssmmss.....",
    "......ssss......",
    "....cccccccc....",
    "...scccccccs....",
    "...sccxxxccs....",
    "....cccccccc....",
    "....pppppppp....",
    "....pp....pp....",
    "....ff....ff....",
    "................",
]
PERSON_UP = [
    "......hhhh......",
    ".....hhhhhh.....",
    "....hhhhhhhh....",
    "....hhhhhhhh....",
    "....hhhhhhhh....",
    "....shhhhhhs....",
    ".....ssssss.....",
    "......ssss......",
    "....cccccccc....",
    "...scccccccs....",
    "...scccccccs....",
    "....cccccccc....",
    "....pppppppp....",
    "....pp....pp....",
    "....ff....ff....",
    "................",
]
PERSON_SIDE = [
    "......hhhh......",
    ".....hhhhhh.....",
    "....hhhhhhhh....",
    "....hhhhssss....",
    "....hhhssskw....",
    "....hhssssss....",
    ".....sssssm.....",
    "......ssss......",
    ".....cccccc.....",
    ".....cccccc.....",
    ".....cscccc.....",
    ".....cccccc.....",
    ".....pppppp.....",
    ".....pp..pp.....",
    ".....ff..ff.....",
    "................",
]


def walk_frame(rows):
    r = list(rows)
    r[13] = r[13].replace("pp....pp", "pp...pp.").replace("pp..pp", ".pppp.")
    r[14] = r[14].replace("ff....ff", "ff....f.").replace("ff..ff", ".ffff.")
    return r


PEOPLE = {
    "player": {"h": "#5a3420", "s": "#f0c8a0", "c": "#3a7ab8", "x": "#f0d060", "p": "#4a4a6a", "f": "#3a2a20"},
    "elder": {"h": "#d8d8d0", "s": "#e8b890", "c": "#4a8a3a", "x": "#e0c060", "p": "#5a4030", "f": "#3a2a20"},
    "healer": {"h": "#e890a8", "s": "#f0c8a0", "c": "#f4f0e8", "x": "#e05060", "p": "#d0c0b0", "f": "#7a5a40"},
    "villager": {"h": "#2a2420", "s": "#c89870", "c": "#c07a40", "x": "#f0e0a0", "p": "#5a5a40", "f": "#3a2a20"},
    "leader": {"h": "#2a4a24", "s": "#e0b088", "c": "#2e5a28", "x": "#d0b040", "p": "#3a3020", "f": "#2a1e14"},
    "researcher": {"h": "#6a4a8a", "s": "#f0c8a0", "c": "#f4f0e8", "x": "#4a7ab8", "p": "#3a3a4a", "f": "#2a1e14"},
    "marin": {"h": "#1e5a6a", "s": "#c89870", "c": "#2a8aa0", "x": "#f4f0e0", "p": "#1e3a4a", "f": "#2a1e14"},
    "captain": {"h": "#f4f4f0", "s": "#e0b088", "c": "#2a3a6a", "x": "#e0c060", "p": "#2a2a3a", "f": "#2a1e14"},
    "keeper": {"h": "#a85a3a", "s": "#f0c8a0", "c": "#e8a040", "x": "#f4f0e0", "p": "#6a4a3a", "f": "#3a2a20"},
    "kid": {"h": "#c87a30", "s": "#f4d0a8", "c": "#e05a5a", "x": "#ffffff", "p": "#3a5a8a", "f": "#3a2a20"},
}


def person_polish(img, rows, pal):
    """Outline, a hair highlight and darker lower clothes, so people read
    clearly against busy ground."""
    w, h = img.size
    out = img.copy()
    for y in range(h):
        for x in range(w):
            ch = rows[y][x] if x < len(rows[y]) else "."
            if ch == "h" and (y == 0 or rows[y - 1][x] != "h") and x % 3 != 0:
                out.putpixel((x, y), mix(pal["h"], (255, 255, 255), 0.35))
            if ch == "c" and y >= 10:
                out.putpixel((x, y), mix(pal["c"], (0, 0, 0), 0.22))
            if ch == "p" and y >= 13:
                out.putpixel((x, y), mix(pal["p"], (0, 0, 0), 0.25))
            if img.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and img.getpixel((nx, ny))[3] > 0:
                        out.putpixel((x, y), (42, 30, 28, 255))
                        break
    return out


def make_people():
    for name, cols in PEOPLE.items():
        pal = {k: hexc(v) for k, v in cols.items()}
        pal["k"] = hexc("#1a1420")
        pal["w"] = hexc("#ffffff")
        pal["m"] = hexc("#c07060")
        # sheet: rows = down, up, left, right ; cols = 2 frames
        sheet = Image.new("RGBA", (32, 64))
        for ri, rows in enumerate([PERSON_DOWN, PERSON_UP, PERSON_SIDE]):
            for fi, fr in enumerate([rows, walk_frame(rows)]):
                img = person_polish(from_ascii(fr, pal), fr, pal)
                if ri == 2:
                    sheet.paste(img.transpose(Image.FLIP_LEFT_RIGHT), (fi * 16, 32))  # left
                    sheet.paste(img, (fi * 16, 48))  # right
                else:
                    sheet.paste(img, (fi * 16, ri * 16))
        save(sheet, "chars", name + ".png")


# ---------------------------------------------------------------- ui
def make_ui():
    net = from_ascii([
        "......oooo......",
        "....oowxwxoo....",
        "...owxwxwxwxo...",
        "..oxwxwxwxwxwo..",
        "..owxwxwxwxwxo..",
        ".oxwxwxwxwxwxwo.",
        ".owxwxwxwxwxwxo.",
        ".oxwxwxwxwxwxwo.",
        "..owxwxwxwxwxo..",
        "..oxwxwxwxwxwo..",
        "...owxwxwxwxo...",
        "....oowxwxoo....",
        "......oooo......",
        ".......tt.......",
        ".......tt.......",
        ".......tt.......",
    ], {"o": hexc("#6a4a2a"), "w": hexc("#f0e8d0"), "x": hexc("#c8b890"), "t": hexc("#8a6a44")})
    save(net, "ui", "net.png")
    sigil = from_ascii([
        "......oooo......",
        "....ooyyyyoo....",
        "...oyyggggyyo...",
        "..oyggggggggyo..",
        "..oygglgglggyo..",
        ".oygglllllggyo..",
        ".oyggglllgggyo..",
        ".oygggglggggyo..",
        "..oyggglgggyo...",
        "...oyyggggyyo...",
        "....ooyyyyoo....",
        "......oooo......",
    ], {"o": hexc("#5a4010"), "y": hexc("#e8c050"), "g": hexc("#4e9a3e"), "l": hexc("#a6d873")})
    save(sigil, "ui", "sigil_grove.png")
    egg = from_ascii([
        "................", "......oooo......", ".....occaao.....", "....occaaaao....", "...ocaaxaaaao...",
        "...oaaxxxaaao...", "..oaaaaxaaaaao..", "..oaaaaaaayaao..", "..oayaaaayyyao..", "..oyyyaaaayaao..",
        "..oayaaaaaaabo..", "...obaaaaaabo...", "...obbaaaabbo...", "....obbbbbbo....", ".....oooooo.....", "................"],
        {"o": hexc("#6a5030"), "a": hexc("#f4ecd8"), "b": hexc("#d8c8a8"), "c": hexc("#ffffff"),
         "x": hexc("#6fb04e"), "y": hexc("#5a9ad8")})
    save(egg, "ui", "egg.png")
    import tile_art
    save(tile_art.battle_backdrop(False), "ui", "battle_day.png")
    save(tile_art.battle_backdrop(True), "ui", "battle_night.png")



if __name__ == "__main__":
    make_creatures()
    make_tiles()
    make_people()
    make_ui()
    print("art written to", os.path.abspath(OUT))
