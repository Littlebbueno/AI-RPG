"""Exploration only: 3 new looks for the robot Pip (not used by the app).

Usage:  python3 -I design/tools/explore_robots.py   (from the repo root)
Writes: design/explore/robot-options.png (comparison sheet)
        design/explore/robot-{a,b,c}-{idle,happy,confused}.png (1 px = 1 sprite px)

A and B use the current scale (sprite drawn at scale 2, 1 sprite px = 8 pt).
C uses a 2x denser canvas at the same on-screen size (1 sprite px = 4 pt),
with procedural 4-5 tone shading, coloured inner lines and dithering.
All art is original.
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import art  # noqa: E402

OUT = os.path.join(os.path.dirname(HERE), "explore")
os.makedirs(OUT, exist_ok=True)
ROUNDED = "/Library/Fonts/SF-Pro-Rounded-Bold.otf"
ROUNDED_REG = "/Library/Fonts/SF-Pro-Rounded-Medium.otf"

# exploration-only colours (not in the app palette yet)
EXTRA = {
    "Q": "#FFB59E",  # coralLight
    "q": "#D9604A",  # coralDark
}
KEY = dict(art.KEY, **EXTRA)


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def grid_image(rows, key=KEY):
    w = max(len(r) for r in rows)
    for r in rows:
        assert len(r) == w, (len(r), w, r)
    im = Image.new("RGBA", (w, len(rows)), (0, 0, 0, 0))
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch != ".":
                im.putpixel((i, j), rgb(key[ch]) + (255,))
    return im


# ================================================================ Option A
# "Radio": a wide pocket-radio body, cream face plate, speaker grille,
# bent antenna with a glow bulb, mitten arms. Coral/cream instead of teal.
_A_BASE = [
    "...............KK.....",  # 0 bulb
    "..............KYYK....",  # 1
    "..............KYYK....",  # 2
    "...............KK.....",  # 3
    "...............K......",  # 4 antenna
    ".....KKKK.....K.......",  # 5 dial + antenna (bent)
    "....KGGGGK....K.......",  # 6
    "..KKKKKKKKKKKKKKKKKK..",  # 7
    ".KQQQQQQQQQQQQQQQQQCK.",  # 8
    ".KQCKKKKKKKKKKKKKKCqK.",  # 9
    ".KCKccccccccccccccKqK.",  # 10 face plate (14 wide)
    ".KCKccccccccccccccKqK.",  # 11
    "KCKKccccccccccccccKKCK",  # 12 arms
    "KCKKccccccccccccccKKCK",  # 13
    ".KCCKKKKKKKKKKKKKKCqK.",  # 14
    ".KCqCqCqCqCqCqCqCCCqK.",  # 15 grille
    ".KCCqCqCqCqCqCqCqCCqK.",  # 16
    ".KqqqqqqqqqqqqqqqqqqK.",  # 17
    "..KKKKKKKKKKKKKKKKKK..",  # 18
    "....KGGK......KGGK....",  # 19 feet
    "....KKKK......KKKK....",  # 20
]
_A_FACE = {  # 4 rows x 14 (plate rows 10..13, cols 4..17)
    "idle":     ["cccccccccccccc",
                 "ccwKccccccwKcc",
                 "CcKKccccccKKcC",
                 "ccccccKKcccccc"],
    "happy":    ["cccccccccccccc",
                 "ccKKccccccKKcc",
                 "CKccKccccKccKC",
                 "cccccKKKKccccc"],
    "confused": ["ccccccccccKKKc",
                 "ccwKcccccccccc",
                 "ccKKccccccKKKc",
                 "cccccKcKcKcccc"],
}
_A_BULB = {"idle": ["KYYK", "KYYK"], "happy": ["KyyK", "KyyK"], "confused": ["KGGK", "KGGK"]}


def option_a(mood):
    rows = list(_A_BASE)
    for i, f in enumerate(_A_FACE[mood]):
        r = rows[10 + i]
        rows[10 + i] = r[:4] + f + r[18:]
    for i, b in enumerate(_A_BULB[mood]):
        r = rows[1 + i]
        rows[1 + i] = r[:14] + b + r[18:]
    if mood == "confused":  # antenna droops the other way
        rows[0:7] = [
            "......................",
            "......................",
            "..........KK..........",
            ".........KGGK.........",
            ".........KGGK.........",
            ".....KKKK.KKK.........",
            "....KGGGGK...K........",
        ]
    return rows


# ================================================================ Option B
# "Jar": a tall glass-jar head with a tiny glowing network inside (its brain
# is visible and lights up as it learns), face painted on the glass,
# lavender lid, small dusk body and springy legs.
_B_BASE = [
    ".....KKKKKK.....",  # 0 lid
    "....KVVVVVVK....",  # 1
    "....KPPPPPPK....",  # 2
    "...KKKKKKKKKK...",  # 3 jar rim
    "..KwttttttttTK..",  # 4
    ".KwtttttttttTTK.",  # 5
    ".KwttYytttyYtTK.",  # 6 brain nodes
    ".KwtttYtttYttTK.",  # 7 links
    ".KwttttYyYtttTK.",  # 8 bottom node
    ".KwtttttttttTTK.",  # 9
    ".KwttwKttwKttTK.",  # 10 eyes
    ".KwCtKKttKKtCTK.",  # 11
    ".KwttttKKttttTK.",  # 12 mouth
    ".KttttttttttTTK.",  # 13
    "..KtttttttTTTK..",  # 14
    "...KKKKKKKKKK...",  # 15
    "....KKPPPPKK....",  # 16 neck
    "..KKPVVVVVVPKK..",  # 17 body + arms
    ".KVKPVVYYVVPKVK.",  # 18 chest light
    "..KKPPVVVVPPKK..",  # 19
    "....KKKKKKKK....",  # 20
    ".....K....K.....",  # 21 spring legs
    "......K....K....",  # 22
    "....KGGK.KGGK...",  # 23 feet
]
_B_FACE = {  # rows 6..12, cols 2..13 (12 wide)
    "idle": None,
    "happy":    ["wttyyytyyyTT",   # whole brain lit
                 "wtttyttytttT",
                 "wtttyyyytttT",
                 "wttttttttTTT",
                 "wttKttttKttT",
                 "wCKtKttKtKCT",
                 "wtttKKKKtttT"],
    "confused": ["wttGGtttyYtT",   # one node off, links broken
                 "wtttGtttYttT",
                 "wttttGttttTT",
                 "wttttttttTTT",
                 "wttwKtttttTT",
                 "wCtKKttKKKCT",
                 "wtttKtKtKttT"],
}


def option_b(mood):
    rows = list(_B_BASE)
    f = _B_FACE[mood]
    if f:
        for i, s in enumerate(f):
            r = rows[6 + i]
            rows[6 + i] = r[:2] + s + r[14:]
    if mood == "happy":
        rows[18] = rows[18].replace("YY", "yy")
    if mood == "confused":
        rows[18] = rows[18].replace("YY", "GG")
    return rows


# ================================================================ Option C
# "Sprout": a chubby mint gardener robot, 32x40 at half the pixel size.
# Procedural shading: each part is a shape with a 4-5 tone ramp, light from
# the top-left, 2x2 ordered dither between tones, coloured inner lines and an
# ink outer outline.
C_INK = rgb("#2B2140")
RAMPS = {
    "mint":  ["#24525A", "#2F7D72", "#47A88E", "#74CFA6", "#B6F0CF", "#E9FFF3"],
    "cream": ["#A9785A", "#D9A97E", "#F2D2A6", "#FFEBCB", "#FFF9EE"],
    "brass": ["#7A3B2A", "#B65A34", "#E58A45", "#F7B45E", "#FFE2A0"],
    "boot":  ["#2B2140", "#3D2E5C", "#5A4486", "#7E68B2"],
    "red":   ["#7E2238", "#B03049", "#E8505B", "#FF8A8A"],
}
BAYER = [[0, 2], [3, 1]]
LIGHT = (-0.55, -0.65, 0.52)
_l = math.sqrt(sum(v * v for v in LIGHT))
LIGHT = tuple(v / _l for v in LIGHT)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = {}

    def shade_part(self, inside, normal, ramp, rim=True, bias=0.0):
        cols = [rgb(c) for c in RAMPS[ramp]]
        mask = {(x, y) for y in range(self.h) for x in range(self.w) if inside(x + .5, y + .5)}
        for (x, y) in mask:
            n = normal(x + .5, y + .5)
            i = max(0.0, n[0] * LIGHT[0] + n[1] * LIGHT[1] + n[2] * LIGHT[2]) + bias
            i = min(0.999, max(0.0, i))
            t = i * (len(cols) - 1)  # 0 .. len-1, skip darkest for fills (it is the line)
            k = int(t)
            if (t - k) > (BAYER[y % 2][x % 2] + .5) / 4:
                k += 1
            k = min(len(cols) - 1, max(1, k))
            self.px[(x, y)] = cols[k]
        if rim:  # coloured inner line on the part edge
            for (x, y) in mask:
                if any((x + dx, y + dy) not in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    self.px[(x, y)] = cols[0]
        return mask

    def put_rows(self, rows, x0, y0, key):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch != ".":
                    self.px[(x0 + i, y0 + j)] = key[ch]

    def outline(self):
        sil = set(self.px)
        for (x, y) in list(sil):
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p = (x + dx, y + dy)
                if p not in sil and 0 <= p[0] < self.w and 0 <= p[1] < self.h:
                    self.px[p] = C_INK

    def image(self):
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for (x, y), c in self.px.items():
            if 0 <= x < self.w and 0 <= y < self.h:
                im.putpixel((x, y), c + (255,))
        return im


def ellipse(cx, cy, rx, ry, p=2.0):
    def inside(x, y):
        return abs((x - cx) / rx) ** p + abs((y - cy) / ry) ** p <= 1

    def normal(x, y):
        nx, ny = (x - cx) / rx, (y - cy) / ry
        nz = math.sqrt(max(0.0, 1 - min(1.0, nx * nx + ny * ny)))
        return (nx, ny, nz)
    return inside, normal


_C_KEY = {
    "K": C_INK, "w": (255, 255, 255), "P": rgb("#6B4E9B"), "y": rgb("#FFF3B0"),
    "C": rgb("#FF8C6B"), "c": rgb("#FFB59E"),
    "L": rgb("#5FBF77"), "a": rgb("#B4EA8C"), "l": rgb("#2F7D5B"),
    "R": rgb("#E8505B"), "r": rgb("#B03049"), "s": rgb("#A9785A"),
    "Y": rgb("#FFD45C"),
}
_C_SPROUT = {
    "idle": [
        "KKK.....KKK",
        "KaLKK.KKLLK",
        ".KLLlKlLLK.",
        "..KKKlKKK..",
        ".....l.....",
        ".....l.....",
    ],
    "happy": [
        "aKK.....KKa",
        "KaLK...KLaK",
        "KaLLK.KLLLK",
        ".KKLlKlLKK.",
        "...KKlKK...",
        ".....l.....",
    ],
    "confused": [
        "...........",
        "....KKK....",
        "...KlLLKK..",
        "..KlK.KLaK.",
        ".KLK...KLK.",
        ".KK..l..KK.",
    ],
}
_C_EYES = {  # (rows, left x, right x, y)
    "idle": ([".KK.", "KwPK", "KPPK", "KPyK", ".KK."], [".KK.", "KwPK", "KPPK", "KPyK", ".KK."]),
    "happy": (["....", ".KK.", "K..K", "....", "...."], ["....", ".KK.", "K..K", "....", "...."]),
    "confused": ([".KK.", "KwPK", "KPPK", "KPyK", ".KK."], ["....", "....", "KKKK", "....", "...."]),
}
_C_MOUTH = {
    "idle": ["K..K", ".KK."],
    "happy": ["KKKK", "KCCK", ".KK."],
    "confused": [".K.K.", "K.K.K"],
}


def option_c(mood):
    cv = Canvas(32, 40)
    # boots, body, arms, apron, head, ears, face plate
    for bx in (12, 20):
        cv.shade_part(*ellipse(bx, 36.5, 3.4, 2.4), "boot")
    cv.shade_part(*ellipse(16, 29.5, 8.6, 6.6), "mint", bias=-0.08)
    arm_y = 27.5 if mood != "happy" else 25.5
    cv.shade_part(*ellipse(6.6, arm_y + 2, 2.6, 3.0), "brass")
    cv.shade_part(*ellipse(25.4, arm_y + 2 if mood != "confused" else 30.5, 2.6, 3.0), "brass")
    apron_in = lambda x, y: 11 <= x <= 21 and 26 <= y <= 35 and ellipse(16, 29.5, 8.6, 6.6)[0](x, y)
    cv.shade_part(apron_in, ellipse(16, 27.5, 9.5, 9.5)[1], "cream", rim=True, bias=0.12)
    # pocket with a tiny apple peeking out
    for x in range(13, 20):
        cv.px[(x, 30)] = rgb("#A9785A") if x % 2 else rgb("#D9A97E")
    cv.put_rows(["..l..", ".KLK.", "KRRrK", "KRrrK"], 14, 26, _C_KEY)
    # head
    cv.shade_part(*ellipse(16, 14, 12.2, 9.6, p=2.7), "mint", bias=0.05)
    cv.shade_part(*ellipse(3.6, 14.5, 2.2, 2.8), "brass")
    cv.shade_part(*ellipse(28.4, 14.5, 2.2, 2.8), "brass")
    cv.shade_part(*ellipse(16, 15.6, 8.4, 6.2), "cream", bias=0.1)
    # face
    le, re = _C_EYES[mood]
    cv.put_rows(le, 10, 12, _C_KEY)
    cv.put_rows(re, 18, 12, _C_KEY)
    if mood == "confused":
        cv.put_rows(["KKK.", "...K"], 18, 10, _C_KEY)  # raised brow
    for bx in (9, 21):
        cv.put_rows(["Cc"], bx, 18, _C_KEY)
    m = _C_MOUTH[mood]
    cv.put_rows(m, 16 - len(m[0]) // 2, 18, _C_KEY)
    # sprout on top
    cv.put_rows(_C_SPROUT[mood], 11, 0, _C_KEY)
    cv.outline()
    if mood == "happy":  # sparkles
        cv.put_rows([".y.", "yYy", ".y."], 0, 1, _C_KEY)
        cv.put_rows(["y"], 29, 4, _C_KEY)
    if mood == "confused":
        cv.put_rows(["KKK.", "...K", "..K.", "....", "..K."], 27, 1, _C_KEY)  # little "?"
    return cv.image()


# ================================================================ sheet
MOODS = ["idle", "happy", "confused"]
OPTIONS = [
    ("TODAY", "Pip today (reference)", lambda m: grid_image(art.SPRITES["pipConfused" if m == "confused" else "pipHappy" if m == "happy" else "pip"]), 8, [
        "Teal box, screen face, bulb antenna. 16 x 21 px.",
    ]),
    ("A", "Radio Pip", lambda m: grid_image(option_a(m)), 8, [
        "Mood: chatty, retro, warm. A pocket radio that talks.",
        "Pros: wide silhouette reads well next to the bubble; coral",
        "  stands out on lavender sky; antenna droops when confused.",
        "Cons: coral is close to red apples and 'wrong' feedback.",
        "Effort: low. Same scale and pipeline, 2 new colours, redraw",
        "  6 moods; screens keep their layout (sprite is 22 px wide).",
    ]),
    ("B", "Jar Pip", lambda m: grid_image(option_b(m)), 8, [
        "Mood: curious, dreamy. Its tiny brain glows inside the jar.",
        "Pros: the visible network ties straight to the lesson",
        "  (nodes light up as it learns); tall shape is unique.",
        "Cons: small face, busier head at scale 2; glass needs",
        "  care on light backgrounds.",
        "Effort: low to medium. Same scale and palette, 24 px tall",
        "  (+3), brain states can mirror the training screen.",
    ]),
    ("C", "Sprout Pip (rich style)", lambda m: option_c(m), 4, [
        "Mood: gentle gardener; sprout leaves show feelings.",
        "Pros: soft 3D shading, dithering, 6-tone ramps; looks",
        "  premium and fits the orchard theme.",
        "Cons: rest of the game is flat; mixing styles looks off",
        "  unless apples, props and UI are redrawn too.",
        "Effort: high. 32 x 40 px at half pixel size (same size on",
        "  screen), new ramps in tokens, every sprite redone.",
    ]),
]


def build():
    PAD = 40
    LABEL_W = 620
    GAME_BOX = 220      # 1x pt: sprite drawn at in-game size (scale 2 = 8 pt per px)
    BIG = 2              # enlarged = 2x game size
    BIG_BOX = 420
    ROW_H = 470
    W = PAD + LABEL_W + 3 * GAME_BOX + 3 * BIG_BOX + PAD + 40
    H = 150 + ROW_H * len(OPTIONS) + PAD
    sheet = Image.new("RGBA", (W, H), rgb("#FFF4DF") + (255,))
    d = ImageDraw.Draw(sheet)
    f_title = ImageFont.truetype(ROUNDED, 46)
    f_head = ImageFont.truetype(ROUNDED, 34)
    f_body = ImageFont.truetype(ROUNDED_REG, 22)
    f_small = ImageFont.truetype(ROUNDED_REG, 20)
    ink, dusk = rgb("#2B2140"), rgb("#6B4E9B")
    d.text((PAD, 30), "Pip: 3 new looks (exploration, not in the app)", font=f_title, fill=ink)
    x_game = PAD + LABEL_W
    x_big = x_game + 3 * GAME_BOX + 40
    for i, m in enumerate(MOODS):
        d.text((x_game + i * GAME_BOX + GAME_BOX // 2, 112), m + " (game)", font=f_small, fill=dusk, anchor="mm")
        d.text((x_big + i * BIG_BOX + BIG_BOX // 2, 112), m + " (2x)", font=f_small, fill=dusk, anchor="mm")
    for r, (tag, name, fn, ppt, notes) in enumerate(OPTIONS):
        y0 = 140 + r * ROW_H
        d.rounded_rectangle((PAD - 10, y0, W - PAD + 10, y0 + ROW_H - 20), 24,
                            fill=rgb("#FBE3BE") if tag != "TODAY" else rgb("#EDE6F7"), outline=ink, width=3)
        d.text((PAD + 10, y0 + 18), (tag + ". " if tag != "TODAY" else "") + name, font=f_head, fill=ink)
        for k, ln in enumerate(notes):
            d.text((PAD + 10, y0 + 72 + k * 32), ln, font=f_body, fill=ink)
        for i, m in enumerate(MOODS):
            sp = fn(m)
            # game size: lavender sky patch with grass, like the scenes
            bx, by = x_game + i * GAME_BOX + 10, y0 + 20
            d.rectangle((bx, by, bx + GAME_BOX - 20, by + ROW_H - 60), fill=rgb("#B7A6E0"))
            gy = by + ROW_H - 110
            d.rectangle((bx, gy, bx + GAME_BOX - 20, by + ROW_H - 60), fill=rgb("#E8C690"))
            d.rectangle((bx, gy, bx + GAME_BOX - 20, gy + 6), fill=rgb("#5FBF77"))
            g = sp.resize((sp.width * ppt, sp.height * ppt), Image.NEAREST)
            sheet.alpha_composite(g, (bx + (GAME_BOX - 20 - g.width) // 2, gy - g.height + 4))
            b = sp.resize((sp.width * ppt * BIG, sp.height * ppt * BIG), Image.NEAREST)
            cx = x_big + i * BIG_BOX + (BIG_BOX - b.width) // 2
            sheet.alpha_composite(b, (cx, y0 + (ROW_H - 20 - b.height) // 2))
            if tag != "TODAY":
                sp.save(os.path.join(OUT, f"robot-{tag.lower()}-{m}.png"))
    d.text((PAD, H - 34), "Game size = 1 pt per image px (Pip is drawn at scale 2: 1 sprite px = 8 pt; "
           "option C uses 4 pt pixels at the same footprint). All art original.", font=f_small, fill=dusk)
    sheet.convert("RGB").save(os.path.join(OUT, "robot-options.png"))
    print("wrote", os.path.join(OUT, "robot-options.png"), sheet.size)


if __name__ == "__main__":
    build()
