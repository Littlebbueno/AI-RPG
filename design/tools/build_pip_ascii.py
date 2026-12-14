"""Pip as ASCII art (exploration only, not used by the app).

Every mark is a real character in a monospace grid. Pip's proportions come from
the 16x21 sprite in art.py: one sprite pixel = 5 columns x 3 rows, which is
square in a 12x20 cell. Volumes are lit by two lights (the bulb and the screen),
each material has its own characters, and the bulb, face, cheeks, chest light
and small version are drawn by hand below.

    python3 design/tools/build_pip_ascii.py [output folder]
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parents[1] / "explore"
MENLO = "/System/Library/Fonts/Menlo.ttc"
COLS, ROWS = 108, 74
OX, OY = 14, 5            # sprite origin in the grid
SX, SY = 5, 3             # sprite pixel -> cells

# material: characters from dark to bright, dark colour, bright colour
MAT = {
    "shell":  (" .:;~cs*oe6x%8&@@", (14, 52, 66), (190, 250, 244)),
    "body":   (" .:;-=+sSzZ5$&8@", (10, 48, 62), (110, 222, 226)),
    "steel":  (" .,:;~+ox%&@", (36, 30, 58), (206, 196, 226)),
    "glass":  (" ..::;;", (26, 18, 48), (116, 88, 172)),
}
WARM = (255, 178, 84)


def clamp(v, a=0.0, b=1.0):
    return max(a, min(b, v))


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * clamp(t) for i in range(3))


def rbox(x, y, x0, y0, x1, y1, r):
    """Signed distance (sprite pixels) to a rounded box; negative inside."""
    dx = abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r
    dy = abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return math.hypot(max(dx, 0), max(dy, 0)) + min(max(dx, dy), 0) - r


# back to front: material, box, corner radius, bevel width
PARTS = [
    ("steel", (7.2, 4.0, 8.8, 5.6), 0.1, 0.8),     # antenna
    ("steel", (4.0, 18.2, 7.0, 21.0), 0.7, 1.0),   # feet
    ("steel", (9.0, 18.2, 12.0, 21.0), 0.7, 1.0),
    ("body",  (0.2, 15.4, 2.8, 18.0), 1.0, 1.1),   # arms
    ("body",  (13.2, 15.4, 15.8, 18.0), 1.0, 1.1),
    ("body",  (3.0, 14.7, 13.0, 18.6), 0.9, 1.7),  # body
    ("shell", (1.0, 5.2, 15.0, 14.5), 1.5, 1.5),   # head
]
SCREEN = (3.1, 7.2, 12.9, 12.8)
BULB = (8.0, 2.7, 2.5, 2.0)   # centre, radii


def shade(x, y, box, r, bevel):
    """Brightness from a soft top-left key, the bulb above and edge falloff."""
    def height(px, py):
        d = clamp(-rbox(px, py, *box, r) / bevel)
        return math.sqrt(1 - (1 - d) ** 2) * bevel
    e = 0.12
    nx = -(height(x + e, y) - height(x - e, y)) / (2 * e)
    ny = -(height(x, y + e) - height(x, y - e)) / (2 * e)
    n = math.sqrt(nx * nx + ny * ny + 1)
    nx, ny, nz = nx / n, ny / n, 1 / n
    key = max(0, nx * -0.50 + ny * -0.62 + nz * 0.60)
    lx, ly, lz = BULB[0] - x, BULB[1] - y, 2.2
    dist = math.sqrt(lx * lx + ly * ly + lz * lz)
    bulb = max(0, (nx * lx + ny * ly + nz * lz) / dist) * 14 / (6 + dist * dist * 0.55)
    return key, bulb


def tone(mat, v):
    """Dark -> saturated middle -> bright, so metal stays Pip's teal."""
    _, dark, bright = MAT[mat]
    mid = {"shell": (64, 186, 194), "body": (44, 150, 166)}.get(mat)
    if not mid:
        return mix(dark, bright, v ** .9)
    return mix(dark, mid, v / .6) if v < .6 else mix(mid, bright, (v - .6) / .4)


class Grid:
    def __init__(self, cols, rows):
        self.cols, self.rows = cols, rows
        self.ch = [[" "] * cols for _ in range(rows)]
        self.co = [[(0, 0, 0)] * cols for _ in range(rows)]

    def put(self, c, r, ch, col):
        if 0 <= c < self.cols and 0 <= r < self.rows:
            self.ch[r][c] = ch
            self.co[r][c] = tuple(int(clamp(v, 0, 255)) for v in col)

    def stamp(self, c, r, lines, colours, solid=True):
        """Hand-drawn lines; `colours` maps a character to its colour. `_` is
        kept, a backtick is transparent."""
        for j, line in enumerate(lines):
            for i, ch in enumerate(line):
                if ch != "`" and (solid or ch != " "):
                    self.put(c + i, r + j, ch, colours.get(ch, colours[""]))

    def text(self):
        return "\n".join("".join(r).rstrip() for r in self.ch).rstrip("\n") + "\n"

    def render(self, cw, chh, size, bg=(0, 0, 0), index=1):
        font = ImageFont.truetype(MENLO, size, index=index)
        im = Image.new("RGB", (self.cols * cw, self.rows * chh), bg)
        d = ImageDraw.Draw(im)
        for r in range(self.rows):
            for c in range(self.cols):
                if self.ch[r][c] != " ":
                    d.text((c * cw + cw / 2, r * chh + chh / 2 + size * .35),
                           self.ch[r][c], font=font, fill=self.co[r][c], anchor="ms")
        return im


def edge_char(gx, gy):
    """Contour character for an outward direction (cell space)."""
    a = math.degrees(math.atan2(-gy, gx)) % 360
    for lo, hi, ch in ((0, 25, ")"), (25, 68, "\\"), (68, 112, "_"), (112, 155, "/"),
                       (155, 205, "("), (205, 248, "\\"), (248, 292, "_"),
                       (292, 335, "/"), (335, 361, ")")):
        if lo <= a < hi:
            return ch


def hero():
    g = Grid(COLS, ROWS)

    # floor: rings of warm light under the robot
    for r in range(OY + 19 * SY, ROWS):
        for c in range(COLS):
            x, y = (c + .5 - OX) / SX, (r + .5 - OY) / SY
            d = math.hypot((x - 8) / 10.0, (y - 20.9) / 2.3)
            if d < 1:
                v = (1 - d) ** .8
                k = (c * 7 + r * 13) % 5
                ch = "=" if v > .62 and k else "-" if v > .34 and k > 1 else "." if k > 2 else " "
                shadow = .35 if math.hypot((x - 8) / 5.2, (y - 20.9) / .8) < 1 else 1
                g.put(c, r, ch, mix((24, 12, 8), (206, 122, 58), v * shadow))

    for mat, box, rad, bevel in PARTS:
        ramp, dark, bright = MAT[mat]
        for r in range(ROWS):
            for c in range(COLS):
                x, y = (c + .5 - OX) / SX, (r + .5 - OY) / SY
                s = rbox(x, y, *box, rad)
                if s >= 0:
                    continue
                key, bulb = shade(x, y, box, rad, bevel)
                if mat == "body" and box[0] == 3.0:      # head casts a shadow
                    key *= clamp((y - 14.4) / 1.5, .12)
                if mat == "shell":
                    key *= 1 - .30 * clamp((y - 8) / 7)
                    key += .05 * math.sin(x * 2.1 + y * 1.3)   # hammered metal
                elif mat == "body" and box[0] == 3.0 and abs(abs(x - 8) - 3.5) < .12:
                    key *= .25                                 # panel seams
                # small fixed wobble so big surfaces never print one flat character
                key += ((c * 37 + r * 91 + c * r * 5) % 17 / 16 - .5) * .13
                v = clamp(key * .86 + bulb * .28)
                ch = ramp[min(len(ramp) - 1, int(v * len(ramp)))]
                col = tone(mat, v)
                col = tuple(col[i] + WARM[i] * bulb * (.16, .12, .04)[i] for i in range(3))
                # contour: which neighbours fall outside the part?
                out = lambda dc, dr: rbox(x + dc / SX, y + dr / SY, *box, rad) >= 0
                gx = out(1, 0) - out(-1, 0)
                gy = out(0, 1) - out(0, -1)
                if gx or gy:
                    e = .02
                    nx = rbox(x + e, y, *box, rad) - rbox(x - e, y, *box, rad)
                    ny = rbox(x, y + e, *box, rad) - rbox(x, y - e, *box, rad)
                    ch = edge_char(nx, ny)
                    if ch == "_" and ny < 0:
                        ch = "-"
                    col = tone(mat, clamp(v + .22))
                g.put(c, r, ch, col)

    # screen: a dark glass inset, rim light on its lower-right edge
    for r in range(ROWS):
        for c in range(COLS):
            x, y = (c + .5 - OX) / SX, (r + .5 - OY) / SY
            s = rbox(x, y, *SCREEN, .7)
            if s >= 0:
                continue
            if s > -.42:                                   # bezel: black gap
                g.put(c, r, " ", (0, 0, 0))
                continue
            ramp, dark, bright = MAT["glass"]
            glow = max(math.exp(-((x - ex) ** 2 + (y - ey) ** 2) / 1.7)
                       for ex, ey in ((5.5, 10), (10.5, 10), (8, 11.4)))
            sheen = .34 if 0 < (x + y * .9 - 13.2) < 1.0 and y < 9.4 else 0
            v = clamp(.16 + .62 * glow + sheen)
            ch = ramp[min(len(ramp) - 1, int(v * len(ramp)))]
            g.put(c, r, "/" if sheen and (c + r) % 2 else ch, mix(dark, bright, v))

    # ---- hand-drawn details -------------------------------------------
    Y, y_, o = (255, 240, 166), (255, 206, 92), (214, 128, 52)
    eye = ["/@@@\\",
           "@@@@@",
           "@@@@@",
           "@@@@@",
           "@@@@@",
           "\\@@@/"]
    eyecol = {"": y_, "@": Y}
    g.stamp(OX + 25, OY + 27, eye, eyecol)
    g.stamp(OX + 50, OY + 27, eye, eyecol)
    g.stamp(OX + 34, OY + 33, ["\\@@______@@/",
                               "`'\\@@@@@@/'`"], eyecol)

    cheek = [".oOo.", "OO@OO", "'oOo'"]
    coral = {"": (214, 96, 78), "O": (255, 141, 107), "@": (255, 186, 150)}
    g.stamp(OX + 8, OY + 33, cheek, coral)
    g.stamp(OX + 67, OY + 33, cheek, coral)

    bulb = ["``````.-\"\"\"\"\"\"-.``````",
            "```.o8@@@@@@@@8&%o.```",
            "``/8@@@@@@@@@&&&8%x\\``",
            "`(8@@@@@8@@@@@&&8%xo)`",
            "`(&@@@@\\|/@@\\|/&8%xo)`",
            "`(%&@@@@\\\\/\\//&8%xoc)`",
            "``\\x%8&&&||||&8%xoc/``",
            "```\\oxx%%||||%xxoc/```",
            "`````'\"=[####]=\"'`````"]
    bc = {"": y_, "@": (255, 249, 214), "8": Y, "&": (255, 224, 124), "%": (250, 190, 80),
          "x": (232, 154, 62), "o": o, "c": (170, 92, 44), "|": (255, 150, 40),
          "\\": (255, 170, 60), "/": (255, 170, 60),
          "#": (206, 196, 226), "[": (150, 140, 180), "]": (110, 100, 140), "=": (110, 100, 140)}
    g.stamp(OX + 29, OY + 3, bulb, bc)

    chest = ["`.------.`", "(8@@@@@@8)", "`'------'`"]
    g.stamp(OX + 35, OY + 48, chest, {"": y_, "@": (255, 249, 214), "8": Y})
    return g


def rays(g):
    """Sparse warm sparks around the bulb, placed by hand."""
    for c, r, ch, v in ((33, 4, "\\", .8), (31, 2, "\\", .45), (74, 4, "/", .8), (76, 2, "/", .45),
                        (36, 8, "-", .8), (34, 8, "-", .55), (71, 8, "-", .8), (73, 8, "-", .55),
                        (53, 3, "|", .8), (54, 3, "|", .8), (53, 1, "'", .45), (54, 1, "'", .45),
                        (34, 13, "/", .55), (73, 13, "\\", .55),
                        (24, 7, ".", .5), (83, 11, ".", .5), (19, 14, "'", .3), (88, 5, "'", .35),
                        (43, 1, ".", .4), (65, 1, ".", .4)):
        g.put(c, r + 2, ch, mix((40, 18, 8), (255, 190, 96), v))


def glow(im, cx, cy, rx, ry, col, power):
    layer = Image.new("L", (im.width // 8, im.height // 8))
    px = layer.load()
    for y in range(layer.height):
        for x in range(layer.width):
            d = math.hypot((x * 8 - cx) / rx, (y * 8 - cy) / ry)
            px[x, y] = int(255 * power * clamp(1 - d) ** 2.2)
    layer = layer.resize(im.size, Image.BICUBIC)
    return ImageChops.add(im, Image.merge("RGB", [layer.point(lambda v, k=k: int(v * k / 255)) for k in col]))


# Small version: written by hand, 22 columns x 16 rows, about 128 x 160 pt.
SMALL = [
    "        .oOOo.        ",
    "       (O@@@Oo)       ",
    "        'oOOo'        ",
    "          ||          ",
    " .------------------. ",
    "/@@@@@@@@@@@@@@@@@88%\\",
    "|@@+--------------+x%|",
    "|@@|  00      00  |xx|",
    "|@@|  00      00  |xx|",
    "|OO|    \\____/    |OO|",
    "|8%+--------------+xx|",
    "\\%xxxxxxxxxxxxxxxxsss/",
    " '--+------------+--' ",
    " (S)|S&&&[##]&&SS|(S) ",
    "    '--.--..--.--'    ",
    "      [__]  [__]      ",
]
KEY = [  # b bulb, y face light, t light shell, d dark shell, c cheek, l line, e body, g feet
    "        bbbbbb        ",
    "       bbyyybbb       ",
    "        bbbbbb        ",
    "          gg          ",
    " tttttttttttttttttttt ",
    "tttttttttttttttttttttt",
    "tttllllllllllllllllddd",
    "tttl  yy      yy  lddd",
    "tttl  yy      yy  lddd",
    "tccl    yyyyyy    lccd",
    "tttllllllllllllllllddd",
    "dddddddddddddddddddddd",
    " dddddddddddddddddddd ",
    " eeeeeeeebbbbeeeeeeee ",
    "    eeeeeeeeeeeeee    ",
    "      gggg  gggg      ",
]
DARK_BG = {"b": (255, 206, 92), "y": (255, 244, 190), "t": (168, 240, 236), "d": (62, 158, 174),
           "c": (255, 141, 107), "l": (120, 92, 176), "e": (79, 195, 201), "g": (184, 178, 204)}
LIGHT_BG = {"b": (190, 112, 0), "y": (43, 33, 64), "t": (46, 138, 153), "d": (28, 92, 106),
            "c": (214, 84, 56), "l": (61, 46, 92), "e": (46, 138, 153), "g": (92, 80, 122)}


def small(colours, bg, scale=3):
    g = Grid(22, 16)
    for r, (line, key) in enumerate(zip(SMALL, KEY)):
        assert len(line) == len(key) == 22, (r, len(line), len(key))
        for c, ch in enumerate(line):
            if ch != " ":
                g.put(c, r, ch, colours[key[c]])
    return g, g.render(6 * scale, 10 * scale, int(9.6 * scale), bg)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    g = hero()
    rays(g)
    im = g.render(12, 20, 19)
    soft = im.filter(ImageFilter.GaussianBlur(7)).point(lambda v: int(v * .30))
    im = ImageChops.add(im, soft)
    bx, by = (OX + 40) * 12, (OY + 8) * 20
    im = glow(im, bx, by, 620, 430, (150, 74, 24), .62)
    im = glow(im, bx, (OY + 63) * 20, 640, 200, (120, 58, 20), .40)
    im.save(OUT / "pip-ascii.png")
    (OUT / "pip-ascii.txt").write_text(g.text())

    # true in-game size at 3x: today's sprite | small | small on cream | hero shrunk
    sg, dark = small(DARK_BG, (0, 0, 0))
    _, light = small(LIGHT_BG, (255, 244, 223))
    (OUT / "pip-ascii-small.txt").write_text(sg.text())
    sprite = Image.open(Path(__file__).parents[1] / "sprites/pip.png").convert("RGBA").resize((384, 504), 0)
    shrunk = im.crop(((OX - 1) * 12, OY * 20, (OX + 81) * 12, (OY + 64) * 20))
    shrunk.thumbnail((400, 504), Image.LANCZOS)
    W, H = 500, 640
    sheet = Image.new("RGB", (W * 4, H + 70), (24, 20, 34))
    f = ImageFont.truetype(MENLO, 24)
    d = ImageDraw.Draw(sheet)
    for i, (pic, bg, name) in enumerate(((sprite, (255, 244, 223), "today's sprite"),
                                         (dark, (0, 0, 0), "ASCII small, on black"),
                                         (light, (255, 244, 223), "ASCII small, on cream"),
                                         (shrunk, (0, 0, 0), "big version shrunk"))):
        d.rectangle((i * W, 0, i * W + W - 1, H), fill=bg)
        sheet.paste(pic, (i * W + (W - pic.width) // 2, (H - pic.height) // 2), pic if pic.mode == "RGBA" else None)
        d.text((i * W + W / 2, H + 36), name, font=f, fill=(255, 244, 223), anchor="mm")
    sheet.save(OUT / "pip-ascii-small.png")


main()
