"""Exploration only: Pip and one game screen in a flat vector style.

Usage:  python3 -I design/tools/explore_flat.py   (from the repo root)
Writes: design/explore/flat-ideas.png

Drawn with plain shapes (circles, rounded rects, arcs) at 4x and downsampled
for smooth edges, the way SwiftUI Shapes would render them. Original art.
"""
import os

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "explore")
os.makedirs(OUT, exist_ok=True)
BOLD = "/Library/Fonts/SF-Pro-Rounded-Bold.otf"
MED = "/Library/Fonts/SF-Pro-Rounded-Medium.otf"
SS = 4  # supersampling


def h(c):
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


P = {k: h(v) for k, v in dict(
    ink="#2B2140", night="#3D2E5C", dusk="#6B4E9B", lavender="#B7A6E0", lilac="#DCD3F2",
    cream="#FFF4DF", paper="#FBE3BE", sand="#E8C690", teal="#4FC3C9", tealLight="#A8F0EC",
    tealDark="#2E8A99", glow="#FFD45C", glowLight="#FFF3B0", coral="#FF8C6B",
    red="#E8505B", redShade="#B03049", orange="#F7A541", leaf="#5FBF77", leafDark="#2F7D5B",
    green="#B5DB6A", white="#FFFFFF", mint="#7FD8B0", sky="#CFE9F7", sun="#FFE08A").items()}


class S:
    """Supersampled drawing surface with coordinates in output pixels."""

    def __init__(self, w, hgt, bg):
        self.img = Image.new("RGB", (w * SS, hgt * SS), bg)
        self.d = ImageDraw.Draw(self.img)

    def _b(self, box):
        return [v * SS for v in box]

    def rr(self, box, r, fill, outline=None, width=0):
        self.d.rounded_rectangle(self._b(box), r * SS, fill=fill, outline=outline, width=int(width * SS))

    def el(self, box, fill, outline=None, width=0):
        self.d.ellipse(self._b(box), fill=fill, outline=outline, width=int(width * SS))

    def arc(self, box, a0, a1, fill, width):
        self.d.arc(self._b(box), a0, a1, fill=fill, width=int(width * SS))

    def poly(self, pts, fill):
        self.d.polygon([(x * SS, y * SS) for x, y in pts], fill=fill)

    def line(self, pts, fill, width):
        self.d.line([(x * SS, y * SS) for x, y in pts], fill=fill, width=int(width * SS), joint="curve")
        for x, y in (pts[0], pts[-1]):
            r = width / 2
            self.el((x - r, y - r, x + r, y + r), fill)

    def text(self, xy, s, size, fill, bold=True, anchor="la"):
        f = ImageFont.truetype(BOLD if bold else MED, int(size * SS))
        self.d.text((xy[0] * SS, xy[1] * SS), s, font=f, fill=fill, anchor=anchor)

    def done(self):
        return self.img.resize((self.img.width // SS, self.img.height // SS), Image.LANCZOS)


# ------------------------------------------------------------- robot faces
def eyes(s, cx, cy, gap, r, mood, col, bg):
    for side in (-1, 1):
        x = cx + side * gap
        if mood == "happy":
            s.arc((x - r, cy - r * .6, x + r, cy + r * 1.4), 200, 340, col, r * .55)
        elif mood == "confused" and side == 1:
            s.line([(x - r, cy), (x + r, cy - r * .2)], col, r * .55)
            s.line([(x - r * 1.1, cy - r * 1.9), (x + r * .9, cy - r * 2.4)], col, r * .4)
        else:
            s.el((x - r * .8, cy - r * 1.1, x + r * .8, cy + r * 1.1), col)
            s.el((x - r * .45, cy - r * .8, x - r * .05, cy - r * .35), bg)


def mouth(s, cx, cy, w, mood, col, width):
    if mood == "happy":
        s.d.chord(s._b((cx - w, cy - w * .8, cx + w, cy + w * .9)), 0, 180, fill=col)
    elif mood == "confused":
        pts = [(cx - w + i * (2 * w / 6), cy + (3 if i % 2 else -3) * width / 4) for i in range(7)]
        s.line(pts, col, width * .7)
    else:
        s.arc((cx - w * .6, cy - w * .7, cx + w * .6, cy + w * .5), 20, 160, col, width)


# ------------------------------------------------------------- 3 flat Pips
def pip_soft(s, x, y, k, mood):
    """1. Soft: today's Pip translated to rounded shapes, no outlines, one shade."""
    u = k  # unit
    s.line([(x, y + 22 * u), (x, y + 8 * u)], P["night"], 2.2 * u)
    s.el((x - 6 * u, y - 2 * u, x + 6 * u, y + 10 * u), P["glow"] if mood != "confused" else P["lavender"])
    s.el((x - 3.5 * u, y + .5 * u, x - .5 * u, y + 3.5 * u), P["glowLight"] if mood != "confused" else P["lilac"])
    # feet, arms, body
    for sx in (-1, 1):
        s.rr((x + sx * 9 * u - 5 * u, y + 84 * u, x + sx * 9 * u + 5 * u, y + 92 * u), 4 * u, P["dusk"])
        ay = y + (60 if mood != "happy" else 50) * u
        s.rr((x + sx * 25 * u - 4 * u, ay, x + sx * 25 * u + 4 * u, ay + 16 * u), 4 * u, P["tealDark"])
    s.rr((x - 22 * u, y + 58 * u, x + 22 * u, y + 88 * u), 12 * u, P["tealDark"])
    s.rr((x - 22 * u, y + 56 * u, x + 22 * u, y + 84 * u), 12 * u, P["teal"])
    s.el((x - 5 * u, y + 66 * u, x + 5 * u, y + 76 * u), P["glow"] if mood != "confused" else P["lavender"])
    # head
    s.rr((x - 34 * u, y + 22 * u, x + 34 * u, y + 64 * u), 18 * u, P["tealDark"])
    s.rr((x - 34 * u, y + 20 * u, x + 34 * u, y + 60 * u), 18 * u, P["teal"])
    s.rr((x - 26 * u, y + 24 * u, x + 26 * u, y + 30 * u), 3 * u, P["tealLight"])
    s.rr((x - 26 * u, y + 30 * u, x + 26 * u, y + 56 * u), 11 * u, P["night"])
    eyes(s, x, y + 41 * u, 11 * u, 3.4 * u, mood, P["glowLight"], P["night"])
    mouth(s, x, y + 49 * u, 5 * u, mood, P["glowLight"], 1.8 * u)
    for sx in (-1, 1):
        s.el((x + sx * 30 * u - 3 * u, y + 46 * u, x + sx * 30 * u + 3 * u, y + 52 * u), P["coral"])


def pip_geo(s, x, y, k, mood):
    """2. Geometric: circle head, half-circle body, triangle antenna, bold blocks."""
    u = k
    s.poly([(x - 7 * u, y + 14 * u), (x + 7 * u, y + 14 * u), (x, y - 2 * u)],
           P["glow"] if mood != "confused" else P["lavender"])
    # body (half disc) and feet
    for sx in (-1, 1):
        s.el((x + sx * 14 * u - 7 * u, y + 82 * u, x + sx * 14 * u + 7 * u, y + 94 * u), P["night"])
    s.d.pieslice(s._b((x - 34 * u, y + 48 * u, x + 34 * u, y + 116 * u)), 180, 360, fill=P["coral"])
    s.rr((x - 34 * u, y + 80 * u, x + 34 * u, y + 88 * u), 0, P["coral"])
    s.el((x - 8 * u, y + 66 * u, x + 8 * u, y + 82 * u), P["glow"] if mood != "confused" else P["lavender"])
    # arms: quarter circles
    ay = y + (58 if mood != "happy" else 46) * u
    s.d.pieslice(s._b((x - 48 * u, ay, x - 24 * u, ay + 24 * u)), 90, 270, fill=P["orange"])
    s.d.pieslice(s._b((x + 24 * u, ay, x + 48 * u, ay + 24 * u)), 270, 90, fill=P["orange"])
    # head
    s.el((x - 30 * u, y + 10 * u, x + 30 * u, y + 70 * u), P["teal"])
    s.d.pieslice(s._b((x - 30 * u, y + 10 * u, x + 30 * u, y + 70 * u)), 300, 60, fill=P["tealDark"])
    s.el((x - 22 * u, y + 22 * u, x + 22 * u, y + 62 * u), P["cream"])
    eyes(s, x, y + 40 * u, 9 * u, 3.6 * u, mood, P["ink"], P["cream"])
    mouth(s, x, y + 50 * u, 5 * u, mood, P["ink"], 2 * u)
    for sx in (-1, 1):
        s.el((x + sx * 15 * u - 3 * u, y + 46 * u, x + sx * 15 * u + 3 * u, y + 51 * u), P["coral"])


def pip_sticker(s, x, y, k, mood):
    """3. Sticker: chunky ink outline + white sticker border, two-tone fills."""
    u = k
    o = 3 * u
    # white sticker base (big blobs behind everything)
    s.rr((x - 42 * u, y + 12 * u, x + 42 * u, y + 70 * u), 26 * u, P["white"])
    s.rr((x - 36 * u, y + 50 * u, x + 36 * u, y + 100 * u), 20 * u, P["white"])
    s.el((x - 12 * u, y - 10 * u, x + 12 * u, y + 14 * u), P["white"])
    s.line([(x, y + 4 * u), (x, y + 24 * u)], P["ink"], 2.4 * u)
    s.el((x - 6 * u, y - 4 * u, x + 6 * u, y + 8 * u), P["green"] if mood != "confused" else P["lavender"], P["ink"], o * .8)
    for sx in (-1, 1):
        s.rr((x + sx * 10 * u - 7 * u, y + 82 * u, x + sx * 10 * u + 7 * u, y + 94 * u), 5 * u, P["dusk"], P["ink"], o)
        ay = y + (60 if mood != "happy" else 48) * u
        s.rr((x + sx * 26 * u - 5 * u, ay, x + sx * 26 * u + 5 * u, ay + 18 * u), 5 * u, P["mint"], P["ink"], o)
    s.rr((x - 23 * u, y + 56 * u, x + 23 * u, y + 88 * u), 12 * u, P["mint"], P["ink"], o)
    s.rr((x - 12 * u, y + 66 * u, x + 12 * u, y + 76 * u), 4 * u, P["cream"], P["ink"], o * .7)
    s.rr((x - 34 * u, y + 20 * u, x + 34 * u, y + 62 * u), 20 * u, P["mint"], P["ink"], o)
    s.rr((x - 25 * u, y + 28 * u, x + 25 * u, y + 54 * u), 12 * u, P["cream"], P["ink"], o * .8)
    eyes(s, x, y + 40 * u, 10 * u, 3.6 * u, mood, P["ink"], P["cream"])
    mouth(s, x, y + 48 * u, 5 * u, mood, P["ink"], 2 * u)
    for sx in (-1, 1):
        s.el((x + sx * 18 * u - 3 * u, y + 44 * u, x + sx * 18 * u + 3 * u, y + 49 * u), P["coral"])


# ------------------------------------------------------------- props
def apple(s, x, y, r, col, shade):
    s.el((x - r, y - r * .9, x + r, y + r), shade)
    s.el((x - r, y - r * .9, x + r * .8, y + r * .85), col)
    s.el((x - r * .55, y - r * .5, x - r * .2, y - r * .15), P["white"])
    s.line([(x, y - r * .8), (x + r * .1, y - r * 1.25)], P["leafDark"], r * .16)
    s.d.chord(s._b((x + r * .05, y - r * 1.45, x + r * .8, y - r * .9)), 0, 360, fill=P["leaf"])


def screen(parent, px0, py0, sc):
    """Teach screen mock (390 x 844 pt) in the Soft flat style, clipped to the phone."""
    W, H = 390 * sc, 844 * sc
    parent.rr((px0 - 14, py0 - 14, px0 + W + 14, py0 + H + 14), 60 * sc + 14, P["ink"])
    s = S(int(W), int(H), P["cream"])
    x0 = y0 = 0
    # sky + hills (flat bands)
    s.rr((x0, y0, x0 + W, y0 + 430 * sc), 52 * sc, P["sky"])
    s.rr((x0, y0 + 300 * sc, x0 + W, y0 + 430 * sc), 0, P["sky"])
    s.el((x0 + 40 * sc, y0 + 110 * sc, x0 + 96 * sc, y0 + 166 * sc), P["sun"])
    s.el((x0 - 80 * sc, y0 + 330 * sc, x0 + 260 * sc, y0 + 560 * sc), P["mint"])
    s.el((x0 + 150 * sc, y0 + 350 * sc, x0 + 480 * sc, y0 + 560 * sc), P["leaf"])
    s.rr((x0, y0 + 420 * sc, x0 + W, y0 + H), 52 * sc, P["cream"])
    s.rr((x0, y0 + 420 * sc, x0 + W, y0 + 500 * sc), 0, P["cream"])
    # top bar: progress pills
    s.text((x0 + 24 * sc, y0 + 64 * sc), "Teach", 30 * sc, P["ink"])
    for i in range(5):
        s.rr((x0 + (200 + i * 34) * sc, y0 + 76 * sc, x0 + (228 + i * 34) * sc, y0 + 86 * sc), 5 * sc,
             P["teal"] if i < 2 else P["lilac"])
    # Pip + bubble
    pip_soft(s, x0 + 92 * sc, y0 + 190 * sc, 1.35 * sc, "happy")
    s.rr((x0 + 160 * sc, y0 + 150 * sc, x0 + 370 * sc, y0 + 256 * sc), 22 * sc, P["white"])
    s.poly([(x0 + 162 * sc, y0 + 210 * sc), (x0 + 140 * sc, y0 + 226 * sc), (x0 + 168 * sc, y0 + 228 * sc)], P["white"])
    s.text((x0 + 180 * sc, y0 + 168 * sc), "Is this apple", 21 * sc, P["ink"])
    s.text((x0 + 180 * sc, y0 + 196 * sc), "good to eat?", 21 * sc, P["ink"])
    s.text((x0 + 180 * sc, y0 + 226 * sc), "Help me learn!", 16 * sc, P["dusk"], bold=False)
    # apple card
    s.rr((x0 + 95 * sc, y0 + 450 * sc, x0 + 295 * sc, y0 + 620 * sc), 28 * sc, P["white"])
    apple(s, x0 + 195 * sc, y0 + 530 * sc, 50 * sc, P["red"], P["redShade"])
    for i, (lab, val) in enumerate((("size", .7), ("color", .9))):
        yy = y0 + (642 + i * 30) * sc
        s.text((x0 + 60 * sc, yy - 4 * sc), lab, 16 * sc, P["dusk"], bold=False)
        s.rr((x0 + 120 * sc, yy, x0 + 330 * sc, yy + 12 * sc), 6 * sc, P["lilac"])
        s.rr((x0 + 120 * sc, yy, x0 + (120 + 210 * val) * sc, yy + 12 * sc), 6 * sc, P["teal"])
    # buttons
    for i, (lab, col, sh) in enumerate((("Bad", P["coral"], P["redShade"]), ("Good", P["leaf"], P["leafDark"]))):
        bx = x0 + (24 + i * 180) * sc
        s.rr((bx, y0 + 718 * sc, bx + 162 * sc, y0 + 784 * sc), 33 * sc, sh)
        s.rr((bx, y0 + 712 * sc, bx + 162 * sc, y0 + 778 * sc), 33 * sc, col)
        s.text((bx + 81 * sc, y0 + 745 * sc), lab, 26 * sc, P["white"], anchor="mm")
    mask = Image.new("L", s.img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, s.img.width - 1, s.img.height - 1), int(52 * sc * SS), fill=255)
    parent.img.paste(s.img, (int(px0 * SS), int(py0 * SS)), mask)


# ------------------------------------------------------------- sheet
def build():
    W, H = 2600, 1960
    s = S(W, H, P["cream"])
    s.text((60, 50), "Flat vector ideas for AI RPG (exploration)", 52, P["ink"])
    s.text((60, 118), "Plain shapes only (circles, rounded rects, arcs): crisp on any screen, easy to animate in SwiftUI.",
           26, P["dusk"], bold=False)
    styles = [
        ("1. Soft", "Today's Pip, rounded. No outlines, one shade.", pip_soft, P["lilac"]),
        ("2. Geometric", "Circle, half-disc, triangle. Bold blocks.", pip_geo, P["sky"]),
        ("3. Sticker", "Thick ink outline + white border. Playful.", pip_sticker, P["paper"]),
    ]
    cw = 520
    for i, (name, desc, fn, bg) in enumerate(styles):
        cx0 = 60 + i * (cw + 30)
        cy0 = 180
        s.rr((cx0, cy0, cx0 + cw, cy0 + 560), 36, bg)
        s.text((cx0 + 30, cy0 + 28), name, 38, P["ink"])
        s.text((cx0 + 30, cy0 + 80), desc, 21, P["dusk"], bold=False)
        fn(s, cx0 + cw / 2, cy0 + 145, 2.4, "idle")
        for j, m in enumerate(("happy", "confused")):
            fn(s, cx0 + 150 + j * 220, cy0 + 425, 1.05, m)
            s.text((cx0 + 150 + j * 220, cy0 + 535), m, 20, P["dusk"], bold=False, anchor="mm")
        s.text((cx0 + 120, cy0 + 470), "", 1, P["ink"])
    # notes under the robots
    notes = [
        ("Soft", "Closest to today: same Pip, just smooth. Safest switch."),
        ("Geometric", "Most striking and modern; feels like a poster or museum app."),
        ("Sticker", "Most playful and 'game-like'; outlines keep it readable on busy scenes."),
    ]
    for i, (n, t) in enumerate(notes):
        s.text((60, 790 + i * 40), f"{n}: ", 24, P["ink"])
        s.text((230, 790 + i * 40), t, 24, P["ink"], bold=False)
    s.text((60, 960), "What changes vs pixel art", 34, P["ink"])
    rows = [
        "+  Sharp at every size (iPhone, iPad, Mac); no pixel grid to align.",
        "+  Native: each part maps to a SwiftUI Shape, so arms, eyes and",
        "   the antenna can move smoothly (blink, wave, bounce).",
        "+  Tiny app size: no images, just code.",
        "+  Dark mode and accessibility colours are easy to tune.",
        "-  Less 'retro game' charm; looks closer to a learning app.",
        "-  Everything moves together: title, apples, network,",
        "   buttons and the icon all need the same treatment.",
        "Effort: medium. New shapes for Pip, apples and props;",
        "   screen layouts mostly stay the same.",
    ]
    for i, t in enumerate(rows):
        s.text((60, 1020 + i * 40), t, 24, P["ink"] if not t.startswith("Effort") else P["dusk"], bold=t.startswith("Effort"))
    # screen mock on the right
    s.text((1720, 780), "Teach screen, Soft style", 30, P["ink"])
    screen(s, 1760, 830, 1.28)
    img = s.done()
    path = os.path.join(OUT, "flat-ideas.png")
    img.save(path)
    print("wrote", path, img.size)


if __name__ == "__main__":
    build()
