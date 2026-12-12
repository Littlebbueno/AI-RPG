"""Build AI RPG design assets from art.py.

Usage:  python3 -I design/tools/build_assets.py   (from the repo root)
Writes: design/sprites/*.png, design/screens/*.png, design/tokens/PixelSprites.swift,
        design/tokens/PixelFont.swift
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import art  # noqa: E402

DESIGN = os.path.dirname(HERE)
OUT_SPRITES = os.path.join(DESIGN, "sprites")
OUT_SCREENS = os.path.join(DESIGN, "screens")
OUT_TOKENS = os.path.join(DESIGN, "tokens")
for d in (OUT_SPRITES, OUT_SCREENS, OUT_TOKENS):
    os.makedirs(d, exist_ok=True)

ROUNDED = "/Library/Fonts/SF-Pro-Rounded-Bold.otf"
ROUNDED_REG = "/Library/Fonts/SF-Pro-Rounded-Medium.otf"


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


C = {name: rgb(h) for (name, h, _, _) in art.PALETTE}


# ------------------------------------------------------------ canvas helpers
class Art:
    """Canvas in *art pixels*; exported with nearest-neighbour scaling."""

    def __init__(self, w, h, bg=None):
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0) if bg is None else bg + (255,))
        self.px = self.img.load()
        self.w, self.h = w, h

    def put(self, x, y, color):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = color + (255,)

    def rect(self, x, y, w, h, color):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, color)

    def sprite(self, rows, x, y, scale=1):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch != ".":
                    self.rect(x + i * scale, y + j * scale, scale, scale, rgb(art.KEY[ch]))

    def text(self, s, x, y, color, scale=1, shadow=None):
        passes = ([(shadow, 1)] if shadow else []) + [(color, 0)]
        for col, off in passes:  # whole shadow first, then fill, so fill is never covered
            cx = x
            for ch in s.upper():
                g = art.FONT.get(ch, art.FONT["?"])
                for j, r in enumerate(g):
                    for i, b in enumerate(r):
                        if b == "#":
                            self.rect(cx + i * scale + off, y + j * scale + off, scale, scale, col)
                cx += adv(ch) * scale
        return text_width(s, scale)

    def line(self, x0, y0, x1, y1, color, dashed=False, thick=1):
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err, n = dx + dy, 0
        while True:
            if not dashed or (n // 2) % 2 == 0:
                for t in range(thick):
                    self.put(x0, y0 + t, color)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy
            n += 1

    def panel(self, x, y, w, h, fill, shade, border=None):
        """Pixel panel: 1px ink border with notched corners + 2px bottom shade."""
        border = border or C["ink"]
        self.rect(x + 1, y, w - 2, h, border)
        self.rect(x, y + 1, w, h - 2, border)
        self.rect(x + 1, y + 1, w - 2, h - 2, fill)
        self.rect(x + 1, y + h - 3, w - 2, 2, shade)

    def plabel(self, s, cx, cy, color, pt=None):
        """Pixel-font label centred on art point (cx, cy), drawn at `pt` points per font px in
        export (spec 015: PixelScale.button = 2 is finer than the 4 pt art grid)."""
        self.labels = getattr(self, "labels", []) + [(s, cx, cy, color, pt or BUTTON_PT)]

    def export(self, path, scale):
        img = self.img.resize((self.w * scale, self.h * scale), Image.NEAREST)
        d = ImageDraw.Draw(img)
        for (s, cx, cy, col, pt) in getattr(self, "labels", []):
            u = pt * scale / 4                       # export px per font px
            x = cx * scale - text_width(s) * u / 2
            y = cy * scale - 7 * u / 2
            for ch in s.upper():
                g = art.FONT.get(ch, art.FONT["?"])
                for j, r in enumerate(g):
                    for i, b in enumerate(r):
                        if b == "#":
                            d.rectangle([round(x + i * u), round(y + j * u),
                                         round(x + (i + 1) * u) - 1, round(y + (j + 1) * u) - 1], fill=col + (255,))
                x += adv(ch) * u
        img.save(path)


def adv(ch):
    return 4 if ch == " " else 6   # narrow space keeps labels like "NOT YET" compact


def text_width(s, scale=1):
    return (sum(adv(c) for c in s) - 1) * scale if s else 0


# ------------------------------------------------------------ sprites
def build_sprites():
    for name, rows in art.SPRITES.items():
        a = Art(len(rows[0]), len(rows))
        a.sprite(rows, 0, 0)
        a.export(os.path.join(OUT_SPRITES, f"{name}.png"), 8)
    # contact sheet
    names = list(art.SPRITES)
    cell = 26
    cols = 5
    rows_n = (len(names) + cols - 1) // cols
    sheet = Art(cols * cell, rows_n * (cell + 8), bg=C["cream"])
    for i, n in enumerate(names):
        r = art.SPRITES[n]
        cx, cy = (i % cols) * cell, (i // cols) * (cell + 8)
        sheet.sprite(r, cx + (cell - len(r[0])) // 2, cy + (cell - len(r)) // 2 + 1)
    sheet.export(os.path.join(OUT_SPRITES, "_sheet.png"), 8)


def build_palette():
    sw, n = 18, len(art.PALETTE)
    cols = 6
    a = Art(cols * sw, ((n + cols - 1) // cols) * (sw + 4), bg=C["cream"])
    for i, (name, h, _, _) in enumerate(art.PALETTE):
        x, y = (i % cols) * sw, (i // cols) * (sw + 4)
        a.panel(x + 1, y + 1, sw - 2, sw - 2, rgb(h), rgb(h))
    big = 10
    a.export(os.path.join(DESIGN, "palette.png"), big)
    # label pass at full res
    img = Image.open(os.path.join(DESIGN, "palette.png"))
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED_REG, 22)
    for i, (name, h, _, _) in enumerate(art.PALETTE):
        x, y = (i % cols) * sw * big, (i // cols) * (sw + 4) * big
        d.text((x + 12, y + sw * big + 2), f"{name} {h}", fill=C["ink"], font=f)
    img.save(os.path.join(DESIGN, "palette.png"))


# ------------------------------------------------------------ title screen reference
W, H = 105, 228          # art pixels; 1 art px = 4 pt -> 420 x 912 pt (iPhone Air)
EXPORT = 12              # 4 pt * 3x
# spec 015: button labels at PixelScale.button (pt per font px), buttons Layout.buttonHeight tall
BUTTON_PT = 2
BUTTON_H = 14            # art px = 56 pt (was 17 = 68 pt)
# spec 013: one fixed AppleScale per place (pt per sprite px)
APPLE_TEACH, APPLE_CARD, APPLE_MINI, APPLE_EXAMPLE = 8, 5, 3, 3


def sky(a, ground_y):
    bands = [(0, "dusk"), (40, "lavender"), (122, "cream")]
    for y in range(ground_y):
        name = bands[0][1]
        for start, n in bands:
            if y >= start:
                name = n
        for x in range(W):
            a.put(x, y, C[name])
    # 4px checker dither at each band edge
    for (start, n), (prev_start, prev) in zip(bands[1:], bands[:-1]):
        for y in range(start - 4, start):
            for x in range(W):
                if (x + y) % 2 == 0 and (y - start) >= -2 or ((x + y) % 4 == 0):
                    a.put(x, y, C[n])


def network(a, x0, y0, active=True):
    """Tiny 2-3-1 network glyph. Positive weights: solid teal. Negative: dashed coral."""
    ins = [(x0, y0 + 6), (x0, y0 + 20)]
    hid = [(x0 + 22, y0), (x0 + 22, y0 + 13), (x0 + 22, y0 + 26)]
    out = [(x0 + 44, y0 + 13)]
    w1 = [[1, -1, 1], [1, 1, -1]]
    w2 = [1, -1, 1]
    c = lambda p: (p[0] + 4, p[1] + 4)
    for i, p in enumerate(ins):
        for j, q in enumerate(hid):
            (ax, ay), (bx, by) = c(p), c(q)
            pos = w1[i][j] > 0
            a.line(ax, ay, bx, by, C["tealDark"] if pos else C["coral"], dashed=not pos, thick=1 if not pos else 2)
    for j, q in enumerate(hid):
        (ax, ay), (bx, by) = c(q), c(out[0])
        pos = w2[j] > 0
        a.line(ax, ay, bx, by, C["tealDark"] if pos else C["coral"], dashed=not pos, thick=2 if pos else 1)
    for k, p in enumerate(ins + hid + out):
        on = active and k not in (3,)
        a.sprite(art.SPRITES["neuronOn" if on else "neuronOff"], p[0], p[1])


def build_title():
    a = Art(W, H)
    ground = 176
    sky(a, ground)
    # stars
    for (x, y) in [(10, 8), (88, 12), (6, 58), (94, 48), (84, 100)]:
        a.sprite(art.SPRITES["star"], x, y)
    for (x, y) in [(30, 6), (80, 4), (6, 26), (100, 30), (92, 70), (12, 92)]:
        a.put(x, y, C["glowLight"])
    # ground: grass lip + soil rows with dither
    a.rect(0, ground, W, H - ground, C["sand"])
    a.rect(0, ground, W, 3, C["leaf"])
    for x in range(W):
        if x % 3 == 0:
            a.put(x, ground - 1, C["leaf"])
        a.put(x, ground + 3, C["leafDark"] if x % 2 else C["leaf"])
    for y in range(ground + 8, H, 6):
        for x in range((y // 6) % 5, W, 9):
            a.put(x, y, C["paper"])
    # sprouts + props on the ground
    for x in (22, 76):
        a.sprite(art.SPRITES["sprout"], x, ground - 5)
    a.sprite(art.SPRITES["basket"], 4, ground - 8)
    a.sprite(art.SPRITES["appleRed"], 5, ground - 18)
    a.sprite(art.SPRITES["appleRed"], 12, ground - 15)
    a.sprite(art.SPRITES["crate"], 87, ground - 10)
    a.sprite(art.SPRITES["appleGreen"], 88, ground - 21)
    # logo
    t1, t2 = "PIP", "LEARNS"
    a.text(t1, (W - text_width(t1, 2)) // 2, 18, C["glow"], scale=2, shadow=C["ink"])
    a.text(t2, (W - text_width(t2, 2)) // 2, 36, C["glowLight"], scale=2, shadow=C["ink"])
    # brain network floating above Pip
    network(a, 28, 76)
    # Pip
    pip = art.SPRITES["pip"]
    a.sprite(pip, (W - 16 * 3) // 2, ground - 21 * 3 + 2, scale=3)
    # START button
    bw = 54
    pbutton(a, (W - bw) // 2, 192, bw, "primary", label="START")
    path = os.path.join(OUT_SCREENS, "01-title.png")
    a.export(path, EXPORT)
    # subtitle in SF Rounded (Dynamic Type text in the app)
    img = Image.open(path)
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, 54)
    s = "Teach a tiny robot brain"
    tw = d.textlength(s, font=f)
    d.text(((img.width - tw) / 2, 56 * EXPORT), s, fill=C["ink"], font=f)
    f2 = ImageFont.truetype(ROUNDED_REG, 40)
    s2 = "About 3 minutes · works offline"
    tw2 = d.textlength(s2, font=f2)
    d.text(((img.width - tw2) / 2, 212 * EXPORT), s2, fill=C["ink"], font=f2)
    img.save(path)


# ------------------------------------------------------------ components sheet
def build_components():
    a = Art(105, 180, bg=C["cream"])
    y = 4
    # buttons: primary, secondary, disabled, pressed
    a.panel(4, y, 46, 17, C["teal"], C["tealDark"]); a.rect(6, y + 1, 42, 1, C["tealLight"])
    a.text("TRAIN", 4 + (46 - text_width("TRAIN")) // 2, y + 4, C["ink"])
    a.panel(55, y, 46, 17, C["paper"], C["sand"])
    a.text("BACK", 55 + (46 - text_width("BACK")) // 2, y + 4, C["ink"])
    y += 21
    a.panel(4, y + 2, 46, 15, C["tealDark"], C["tealDark"])  # pressed: 2px lower, no shade
    a.text("TRAIN", 4 + (46 - text_width("TRAIN")) // 2, y + 6, C["ink"])
    a.panel(55, y, 46, 17, C["lavender"], C["lavender"], border=C["dusk"])
    a.text("TEST", 55 + (46 - text_width("TEST")) // 2, y + 4, C["dusk"])
    y += 23
    # dialogue panel with Pip
    a.panel(4, y, 97, 30, C["paper"], C["sand"])
    a.sprite(art.SPRITES["pipThinking"], 8, y + 4)
    a.text("HMM...", 30, y + 6, C["ink"])
    for i in range(6):
        a.rect(30, y + 16 + (i // 3) * 4, 0, 0, C["ink"])
    a.rect(30, y + 16, 60, 1, C["stone"]); a.rect(30, y + 20, 44, 1, C["stone"])
    y += 34
    # oops meter (loss): segmented bar, coral filled, numbers + icon (not colour alone)
    a.text("OOPS", 4, y + 1, C["ink"])
    a.panel(30, y - 1, 71, 11, C["paper"], C["paper"])
    for i in range(11):
        a.rect(32 + i * 6, y + 1, 5, 6, C["coral"] if i < 7 else C["sand"])
    y += 16
    a.text("OOPS", 4, y + 1, C["ink"])
    a.panel(30, y - 1, 63, 11, C["paper"], C["paper"])
    for i in range(10):
        a.rect(32 + i * 6, y + 1, 5, 6, C["coral"] if i < 2 else C["sand"])
    a.sprite(art.SPRITES["heart"], 96, y + 1)
    y += 16
    # weights legend: thick solid = strong positive, dashed = negative, thin = weak
    a.sprite(art.SPRITES["neuronOn"], 4, y)
    a.sprite(art.SPRITES["neuronOff"], 4, y + 12)
    a.line(14, y + 4, 44, y + 4, C["tealDark"], thick=3)
    a.line(14, y + 15, 44, y + 15, C["coral"], dashed=True, thick=2)
    a.line(50, y + 4, 80, y + 4, C["tealDark"], thick=1)
    a.line(50, y + 15, 80, y + 15, C["stone"], dashed=True, thick=1)
    y += 26
    # fruit + destinations
    for i, n in enumerate(["appleGreen", "appleOrange", "appleRed"]):
        a.sprite(art.SPRITES[n], 6 + i * 16, y)
    a.sprite(art.SPRITES["basket"], 58, y + 3)
    a.sprite(art.SPRITES["crate"], 84, y + 1)
    y += 18
    # robot moods
    for i, n in enumerate(["pip", "pipBlink", "pipHappy", "pipThinking", "pipConfused"]):
        a.sprite(art.SPRITES[n], 3 + i * 20, y)
    a.export(os.path.join(OUT_SCREENS, "00-components.png"), 8)



# ------------------------------------------------------------ teach scene reference (spec 003)
def wrap(d, text, font, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if d.textlength(t, font=font) <= width:
            cur = t
        else:
            lines.append(cur)
            cur = w
    lines.append(cur)
    return lines


def build_teach(state):
    """state: 'intro' (line 1, baskets disabled, Next) or 'sorting' (7 sorted, Train enabled)."""
    a = Art(W, H, bg=C["cream"])
    # sky band + orchard hills
    a.rect(0, 0, W, 58, C["lavender"])
    for y in range(54, 58):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["cream"])
    a.rect(0, 58, W, 3, C["leaf"])  # grass line
    for x in range(0, W, 2):
        a.put(x, 61, C["leafDark"])
    for x in (4, 30, 70, 96):
        a.sprite(art.SPRITES["sprout"], x, 53)
    sorting = state == "sorting"
    # Pip + speech bubble
    pip = art.SPRITES["pipThinking" if sorting else "pip"]
    a.sprite(pip, 6, 12, scale=2)
    bx, by, bw, bh = 42, 10, 57, 34
    a.panel(bx, by, bw, bh, C["paper"], C["sand"])
    for i in range(4):  # tail towards Pip
        a.rect(bx - 1 - i, by + 14 + i, 1 + i, 1, C["paper"])
        a.put(bx - 2 - i, by + 14 + i, C["ink"])
    a.rect(bx - 5, by + 18, 5, 1, C["ink"])
    if not sorting:  # Next arrow button inside bubble (teach.dialogueNext)
        a.panel(bx + bw - 14, by + bh - 14, 11, 10, C["teal"], C["tealDark"])
        for i in range(3):
            a.rect(bx + bw - 10 + i, by + bh - 12 + i, 1, 5 - 2 * i, C["ink"])
    # current apple on a little stump
    a.rect(38, 106, 29, 4, C["woodDark"])
    a.rect(36, 104, 33, 3, C["wood"])
    a.rect(36, 103, 33, 1, C["ink"])
    apple = art.SPRITES["appleOrange" if sorting else "appleRed"]
    sc = 3 if sorting else 2
    aw = 12 * sc
    a.sprite(apple, (W - aw) // 2, 103 - aw + sc, scale=sc)
    # progress dots (12) + text below
    sorted_n = 7 if sorting else 0
    for i in range(12):
        x = (W - (12 * 6 - 2)) // 2 + i * 6
        a.rect(x, 117, 4, 4, C["ink"])
        a.rect(x + 1, 118, 2, 2, C["teal"] if i < sorted_n else C["paper"])
    # baskets as big buttons
    enabled = sorting
    for k, (label, spr) in enumerate((("RIPE", "basket"), ("NOT YET", "crate"))):
        px, py, pw, ph = 6 + k * 48, 134, 45, 46
        if enabled:
            a.panel(px, py, pw, ph, C["paper"], C["sand"])
        else:
            a.panel(px, py, pw, ph, C["lavender"], C["lavender"], border=C["dusk"])
        sp = art.SPRITES[spr]
        sx = px + (pw - len(sp[0]) * 2) // 2
        a.sprite(sp, sx, py + 6, scale=2)
        if enabled:  # sorted apples peeking out
            for j, n in enumerate(["appleRed", "appleRed", "appleOrange"] if k == 0 else ["appleGreen", "appleOrange"]):
                a.sprite(art.SPRITES[n], sx + 1 + j * 8, py + 1)
        tw = text_width(label)
        a.text(label, px + (pw - tw) // 2, py + ph - 14, C["ink"] if enabled else C["dusk"])
    # Undo + Train Pip
    uy = 190
    if sorting:
        a.panel(6, uy, 30, 17, C["paper"], C["sand"])
        a.text("UNDO", 6 + (30 - text_width("UNDO")) // 2, uy + 4, C["ink"])
        a.panel(39, uy, 60, 17, C["teal"], C["tealDark"]); a.rect(41, uy + 1, 56, 1, C["tealLight"])
        a.text("TRAIN PIP", 39 + (60 - text_width("TRAIN PIP")) // 2, uy + 4, C["ink"])
    else:
        a.panel(6, uy, 30, 17, C["lavender"], C["lavender"], border=C["dusk"])
        a.text("UNDO", 6 + (30 - text_width("UNDO")) // 2, uy + 4, C["dusk"])
        a.panel(39, uy, 60, 17, C["lavender"], C["lavender"], border=C["dusk"])
        a.text("TRAIN PIP", 39 + (60 - text_width("TRAIN PIP")) // 2, uy + 4, C["dusk"])
    # ground
    a.rect(0, 214, W, H - 214, C["sand"])
    a.rect(0, 214, W, 2, C["leaf"])
    path = os.path.join(OUT_SCREENS, f"03-teach-{state}.png")
    a.export(path, EXPORT)
    img = Image.open(path)
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, 44)
    line = ("I think I've got enough examples. Let's train!" if sorting
            else "Beep! I'm Pip. My brain is brand new\u2026 it knows nothing yet.")
    ty = (by + 4) * EXPORT
    for ln in wrap(d, line, f, (bw - 8) * EXPORT - (0 if sorting else 120)):
        d.text(((bx + 4) * EXPORT, ty), ln, fill=C["ink"], font=f)
        ty += 54
    f2 = ImageFont.truetype(ROUNDED, 42)
    prog = f"{sorted_n} of 12 apples sorted"
    tw = d.textlength(prog, font=f2)
    d.text(((img.width - tw) / 2, 123 * EXPORT), prog, fill=C["ink"], font=f2)
    img.save(path)



# ------------------------------------------------------------ train scene reference (spec 004)
TRAIN_APPLES = [  # (redness, damage) for 6 taught examples, labelled truthfully (spec 013)
    (0.90, 0.10), (0.85, 0.75), (0.15, 0.05), (0.80, 0.25), (0.50, 0.45), (0.20, 0.85),
]


def is_best(r, dmg):
    return r - dmg > 0.4


def _sig(z):
    import math
    return 1 / (1 + math.exp(-z))


class TinyNet:
    """Python mirror of the 2-4-1 sigmoid net so the reference shows real weights/oops."""

    def __init__(self, seed=7):
        import random
        r = random.Random(seed)
        self.w1 = [[r.uniform(-1, 1) for _ in range(4)] for _ in range(2)]
        self.b1 = [r.uniform(-1, 1) for _ in range(4)]
        self.w2 = [r.uniform(-1, 1) for _ in range(4)]
        self.b2 = r.uniform(-1, 1)

    def forward(self, x):
        h = [_sig(x[0] * self.w1[0][j] + x[1] * self.w1[1][j] + self.b1[j]) for j in range(4)]
        o = _sig(sum(h[j] * self.w2[j] for j in range(4)) + self.b2)
        return h, o

    def loss(self, data):
        return sum((self.forward(x)[1] - t) ** 2 for x, t in data) / len(data)

    def step(self, data, lr):
        n = len(data)
        g1 = [[0.0] * 4 for _ in range(2)]; gb1 = [0.0] * 4; g2 = [0.0] * 4; gb2 = 0.0
        for x, t in data:
            h, o = self.forward(x)
            do = 2 * (o - t) / n * o * (1 - o)
            gb2 += do
            for j in range(4):
                g2[j] += do * h[j]
                dh = do * self.w2[j] * h[j] * (1 - h[j])
                gb1[j] += dh
                for i in range(2):
                    g1[i][j] += dh * x[i]
        for j in range(4):
            self.w2[j] -= lr * g2[j]; self.b1[j] -= lr * gb1[j]
            for i in range(2):
                self.w1[i][j] -= lr * g1[i][j]
        self.b2 -= lr * gb2


def train_states():
    import copy
    data = [((r, s), 1.0 if is_best(r, s) else 0.0) for r, s in TRAIN_APPLES]
    net = TinyNet()
    hist = [net.loss(data)]
    states = {"start": (copy.deepcopy(net), 0, list(hist))}
    for tick in range(1, 31):
        for _ in range(10):
            net.step(data, 2.0)
        hist.append(net.loss(data))
        if tick == 8:
            states["running"] = (copy.deepcopy(net), tick * 10, list(hist))
    states["trained"] = (net, 300, hist)
    return data, states


def build_train(state):
    """state: 'start' (Steps 0), 'running' (mid-round, buttons disabled), 'trained' (round done)."""
    data, states = train_states()
    net, steps, hist = states[state]
    oops = round(min(1, net.loss(data) / 0.25) * 100)
    agree = [(net.forward(x)[1] >= 0.5) == (t >= 0.5) for x, t in data]
    acc1 = all(agree)
    selected = 3 if state == "trained" else 0
    running = state == "running"

    a = Art(W, H, bg=C["cream"])
    # sky + grass line (same family as Teach)
    a.rect(0, 0, W, 44, C["lavender"])
    for y in range(40, 44):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["cream"])
    a.rect(0, 44, W, 2, C["leaf"])
    for x in range(0, W, 2):
        a.put(x, 46, C["leafDark"])
    pip = "pipThinking" if running else ("pipHappy" if acc1 and steps > 0 else "pip")
    a.sprite(art.SPRITES[pip], 6, 2, scale=2)  # feet on the grass line (y 44)
    bx, by, bw, bh = 42, 4, 57, 33
    a.panel(bx, by, bw, bh, C["paper"], C["sand"])
    for i in range(4):  # tail towards Pip
        a.rect(bx - 1 - i, by + 12 + i, 1 + i, 1, C["paper"])
        a.put(bx - 2 - i, by + 12 + i, C["ink"])
    a.rect(bx - 5, by + 16, 5, 1, C["ink"])

    # brain panel (train.brain)
    px, py, pw, ph = 6, 50, 93, 62
    a.panel(px, py, pw, ph, C["night"], C["night"])
    ins = [(22, 63), (22, 89)]
    hid = [(50, 54), (50, 67), (50, 80), (50, 93)]
    out = [(78, 76)]
    cen = lambda p: (p[0] + 4, p[1] + 4)

    def wline(p, q, w):
        (ax, ay), (bx2, by2) = cen(p), cen(q)
        aw = abs(w)
        th = 1 if aw < 0.5 else (2 if aw < 2.0 else 3)      # BrainVisual.thickness
        if w >= 0:                                          # BrainVisual.isPositive
            col = C["stone"] if th == 1 else C["tealLight"]
            a.line(ax, ay - th // 2, bx2, by2 - th // 2, col, thick=th)
        else:
            col = C["stone"] if th == 1 else C["coral"]
            a.line(ax, ay - th // 2, bx2, by2 - th // 2, col, dashed=True, thick=th)

    for i, p in enumerate(ins):
        for j, q in enumerate(hid):
            wline(p, q, net.w1[i][j])
    for j, q in enumerate(hid):
        wline(q, out[0], net.w2[j])
    x_sel = data[selected][0]
    h, o = net.forward(x_sel)
    acts = list(x_sel) + h + [o]
    for p, v in zip(ins + hid + out, acts):
        if v >= 0.5:
            for (dx, dy) in ((-1, 2), (8, 2), (2, -1), (2, 8), (-1, 5), (8, 5), (5, -1), (5, 8)):
                a.put(p[0] + dx, p[1] + dy, C["glow"])   # halo = strongly lit
        a.sprite(art.SPRITES["neuronOn" if v >= 0.35 else "neuronOff"], p[0], p[1])

    # taught-apple row (train.example.<i>): apple on top, agreement badge under it
    ry = 115
    cw, gap, chh = 14, 2, 26
    x0 = (W - (6 * cw + 5 * gap)) // 2
    for i, ((r, s_), t) in enumerate(data):
        cx = x0 + i * (cw + gap)
        lift = 1 if i == selected else 0
        if i == selected:   # selected: raised tealLight card (plus thicker look via lift)
            a.panel(cx, ry - 1, cw, chh + 1, C["tealLight"], C["teal"])
        else:
            a.panel(cx, ry, cw, chh, C["paper"], C["sand"])
        a.sprite(art.SPRITES["appleGreen" if r < 1/3 else ("appleOrange" if r < 2/3 else "appleRed")],
                 cx + 1, ry + 1 - lift)
        a.sprite(art.SPRITES["markYes" if agree[i] else "markNo"], cx + 2, ry + 14 - lift)

    # oops meter (train.oops)
    oy = 145
    a.text("OOPS", 6, oy + 2, C["ink"])
    a.panel(32, oy, 50, 11, C["paper"], C["paper"])
    lit = round(oops / 100 * 8)
    for i in range(8):
        a.rect(34 + i * 6, oy + 2, 5, 6, C["coral"] if i < lit else C["sand"])

    # oops-over-time chart (train.chart) + steps text (train.steps)
    gx, gy, gw, gh = 6, 160, 93, 28
    a.panel(gx, gy, gw, gh, C["paper"], C["sand"])
    a.line(gx + 3, gy + gh - 6, gx + gw - 4, gy + gh - 6, C["sand"])   # baseline 0
    pts = []
    n = max(len(hist) - 1, 1)
    for k, v in enumerate(hist):
        xx = gx + 3 + int(k / 30 * (gw - 8))                            # x axis = one round
        yy = gy + 9 + int((1 - min(1, v / 0.25)) * (gh - 16))
        pts.append((xx, yy))
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        a.line(x1, y1, x2, y2, C["coral"], thick=2)
    a.rect(pts[-1][0] - 1, pts[-1][1] - 1, 3, 4, C["ink"])
    a.put(pts[-1][0], pts[-1][1], C["coral"]); a.put(pts[-1][0], pts[-1][1] + 1, C["coral"])

    # buttons (train.train / train.test)
    uy = 192
    def button(x, w, label, kind, enabled):
        if not enabled:
            a.panel(x, uy, w, 17, C["lavender"], C["lavender"], border=C["dusk"])
            col = C["dusk"]
        elif kind == "primary":
            a.panel(x, uy, w, 17, C["teal"], C["tealDark"]); a.rect(x + 2, uy + 1, w - 4, 1, C["tealLight"])
            col = C["ink"]
        else:
            a.panel(x, uy, w, 17, C["paper"], C["sand"])
            col = C["ink"]
        a.text(label, x + (w - text_width(label)) // 2, uy + 4, col)
    button(6, 40, "TRAIN", "primary", not running)
    button(49, 50, "TEST PIP", "secondary", steps > 0 and not running)
    a.rect(0, 214, W, H - 214, C["sand"])
    a.rect(0, 214, W, 2, C["leaf"])

    path = os.path.join(OUT_SCREENS, f"04-train-{state}.png")
    a.export(path, EXPORT)
    img = Image.open(path)
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, 44)
    line = {"start": "Press Train and watch my brain learn!",
            "running": "Thinking… nudging my connections!"}.get(
        state, "I agree with all your examples now!" if acc1 else "I still mix some up. Train me again?")
    ty = (by + 4) * EXPORT
    for ln in wrap(d, line, f, (bw - 8) * EXPORT):
        d.text(((bx + 4) * EXPORT, ty), ln, fill=C["ink"], font=f)
        ty += 54
    fs = ImageFont.truetype(ROUNDED, 36)
    for (txt, x, y) in (("red", 9, 64), ("size", 9, 90), ("ripe?", 87, 77)):
        d.text((x * EXPORT, y * EXPORT), txt, fill=C["cream"], font=fs)
    fn = ImageFont.truetype(ROUNDED, 40)
    d.text((85 * EXPORT, (oy + 1) * EXPORT), f"{oops}%", fill=C["ink"], font=fn)
    d.text(((gx + 3) * EXPORT, (gy + 2) * EXPORT), "Oops over time", fill=C["dusk"], font=fs)
    st = f"Steps: {steps}"
    d.text(((gx + gw - 3) * EXPORT - d.textlength(st, font=fs), (gy + 2) * EXPORT), st, fill=C["ink"], font=fs)
    img.save(path)
    return oops, agree


# ------------------------------------------------------------ test + wrap-up references (spec 005)
EXAM = [(100, 0.90, 0.05), (101, 0.90, 0.70), (102, 0.10, 0.05),     # spec 013 Exam.newApples
        (103, 0.20, 0.80), (104, 0.75, 0.20), (105, 0.40, 0.30)]
UNVARIED = [((0.85, 0.05), 1.0), ((0.80, 0.15), 1.0), ((0.90, 0.10), 1.0),
            ((0.85, 0.70), 0.0), ((0.80, 0.85), 0.0), ((0.90, 0.60), 0.0)]
PX_PER_PT = EXPORT // 4   # 3 export px per point


def exam_guesses(net):
    out = []
    for _, r, s_ in EXAM:
        p = net.forward((r, s_))[1]
        says = p >= 0.5
        out.append(dict(r=r, s=s_, says=says, ok=says == is_best(r, s_),
                        conf=round((p if says else 1 - p) * 100)))
    return out


def apple_name(r, dmg=0.0):
    """PixelArt.apple(redness:damage:) buckets: colour by redness, Few / Many by damage."""
    base = "appleGreen" if r < 1 / 3 else ("appleOrange" if r < 2 / 3 else "appleRed")
    return base + ("" if dmg < 1 / 3 else ("Few" if dmg < 2 / 3 else "Many"))


def size_bucket(s_):
    return 0 if s_ < 1 / 3 else (1 if s_ < 2 / 3 else 2)


def paste_sprite(img, name, x, y, ppx):
    """Draw a sprite on the exported image at an arbitrary export-px-per-sprite-px scale."""
    rows = art.SPRITES[name]
    sp = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch != ".":
                sp.putpixel((i, j), rgb(art.KEY[ch]) + (255,))
    sp = sp.resize((sp.width * ppx, sp.height * ppx), Image.NEAREST)
    img.alpha_composite(sp, (int(x), int(y)))


def scene_top(a, pip, bubble_h=33):
    """Sky + grass line + Pip (scale 2) + bubble, shared by Teach/Train/Test."""
    a.rect(0, 0, W, 44, C["lavender"])
    for y in range(40, 44):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["cream"])
    a.rect(0, 44, W, 2, C["leaf"])
    for x in range(0, W, 2):
        a.put(x, 46, C["leafDark"])
    a.sprite(art.SPRITES[pip], 6, 2, scale=2)
    bx, by, bw, bh = 42, 4, 57, bubble_h
    a.panel(bx, by, bw, bh, C["paper"], C["sand"])
    for i in range(4):
        a.rect(bx - 1 - i, by + 12 + i, 1 + i, 1, C["paper"])
        a.put(bx - 2 - i, by + 12 + i, C["ink"])
    a.rect(bx - 5, by + 16, 5, 1, C["ink"])
    return bx, by, bw, bh


def ground(a):
    a.rect(0, 214, W, H - 214, C["sand"])
    a.rect(0, 214, W, 2, C["leaf"])


def pbutton(a, x, y, w, kind="primary", enabled=True, label=None, h=None):
    h = h or BUTTON_H
    if not enabled:
        a.panel(x, y, w, h, C["lavender"], C["lavender"], border=C["dusk"]); col = C["dusk"]
    elif kind == "primary":
        a.panel(x, y, w, h, C["teal"], C["tealDark"]); a.rect(x + 2, y + 1, w - 4, 1, C["tealLight"]); col = C["ink"]
    else:
        a.panel(x, y, w, h, C["paper"], C["sand"]); col = C["ink"]
    if label:
        a.plabel(label, x + w / 2, y + (h - 2) / 2, col)


def bubble_text(img, line, bx, by, bw, size=44):
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, size)
    ty = (by + 4) * EXPORT
    for ln in wrap(d, line, f, (bw - 8) * EXPORT):
        d.text(((bx + 4) * EXPORT, ty), ln, fill=C["ink"], font=f)
        ty += 62 if size >= 50 else int(size * 1.23)


def centered(d, text, y_art, font, color, x0=0, w=W):
    tw = d.textlength(text, font=font)
    d.text(((x0 + w / 2) * EXPORT - tw / 2, y_art * EXPORT), text, fill=color, font=font)


def build_test(state):
    """state: 'start' | 'revealed' | 'baddata'."""
    _, st = train_states()
    good = exam_guesses(st["trained"][0])
    un = TinyNet(3)
    for _ in range(300):
        un.step(UNVARIED, 2.0)
    bad = exam_guesses(un)
    score, bscore = sum(g["ok"] for g in good), sum(g["ok"] for g in bad)
    shown = state != "start"
    pip = {"start": "pip", "revealed": "pipHappy" if score == 6 else "pip", "baddata": "pipThinking"}[state]
    a = Art(W, H, bg=C["cream"])
    bx, by, bw, bh = scene_top(a, pip)
    cards = []
    if not shown:
        # face-down crate of mystery apples + reveal button
        a.rect((W - 32) // 2, 113, 32, 2, C["sand"])   # soft shadow
        a.sprite(art.SPRITES["crate"], (W - 28) // 2, 92, scale=2)
        for k, (x, y) in enumerate(((36, 86), (46, 83), (56, 86))):
            a.panel(x, y, 13, 11, C["lavender"], C["dusk"])
            a.text("?", x + 4, y + 2, C["ink"])
        pbutton(a, 6, 140, 93, "primary")
    else:
        cw, ch, gap, x0, y0 = 29, 37, 3, 6, 50
        for i, g in enumerate(good):
            cx, cy = x0 + (i % 3) * (cw + gap), y0 + (i // 3) * (ch + gap)
            a.panel(cx, cy, cw, ch, C["paper"], C["sand"])
            a.rect(cx + 2, cy + 21, cw - 4, 1, C["sand"])           # divider under the apple stage
            a.sprite(art.SPRITES["markYes" if g["ok"] else "markNo"], cx + cw - 11, cy + 24)
            cards.append((cx, cy, cw, g, "big"))
        if state == "revealed":
            pbutton(a, 6, 140, 93, "secondary")
        else:
            cw2, ch2, gap2 = 14, 33, 2
            x02 = (W - (6 * cw2 + 5 * gap2)) // 2
            for i, g in enumerate(bad):
                cx = x02 + i * (cw2 + gap2)
                a.panel(cx, 146, cw2, ch2, C["paper"], C["sand"])
                a.sprite(art.SPRITES["markYes" if g["ok"] else "markNo"], cx + 2, 167)
                cards.append((cx, 146, cw2, g, "mini"))
    if shown:
        pbutton(a, 30, 192, 45, "primary", label="NEXT")
    ground(a)
    path = os.path.join(OUT_SCREENS, f"05-test-{state}.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    line = {"start": "New apples I've never seen! Let's see what I learned.",
            "revealed": ("6 of 6! I learned the idea, not just your examples!" if score == 6
                         else f"I got {score} of 6. More good examples would help me learn!"),
            "baddata": "This Pip only ever saw red apples. Now it thinks any clean apple is best!"}[state]
    bubble_text(img, line, bx, by, bw, size=42 if state == "baddata" else 44)
    d = ImageDraw.Draw(img)
    fh, fc, fm = (ImageFont.truetype(ROUNDED, 44), ImageFont.truetype(ROUNDED_REG, 36),
                  ImageFont.truetype(ROUNDED, 30))
    for (cx, cy, cw, g, kind) in cards:
        if kind == "big":
            ppt = (4, 5, 6)[size_bucket(g["s"])]                    # pt per sprite px
            ppx = ppt * PX_PER_PT
            ax = (cx + cw / 2) * EXPORT - 6 * ppx
            ay = (cy + 20) * EXPORT - 12 * ppx
            paste_sprite(img, apple_name(g["r"]), ax, ay, ppx)
            d.text(((cx + 3) * EXPORT, (cy + 22.5) * EXPORT), "Best" if g["says"] else "Not best", fill=C["ink"], font=fh)
            d.text(((cx + 3) * EXPORT, (cy + 28.5) * EXPORT), f"{g['conf']}% sure", fill=C["dusk"], font=fc)
        else:
            ppt = (2, 3, 4)[size_bucket(g["s"])]
            ppx = ppt * PX_PER_PT
            ax = (cx + cw / 2) * EXPORT - 6 * ppx
            ay = (cy + 14) * EXPORT - 12 * ppx
            paste_sprite(img, apple_name(g["r"]), ax, ay, ppx)
            centered(d, "Best" if g["says"] else "Not best", cy + 15, fm, C["ink"], cx, cw)
    if not shown:
        centered(d, "Show new apples", 144, fh, C["ink"])
    else:
        centered(d, f"Pip got {score} of 6 right", 129.5, fh, C["ink"])
        if state == "revealed":
            centered(d, "What if my examples were bad?", 144, fh, C["ink"])
        else:
            centered(d, f"Unvaried Pip got {bscore} of 6 right", 138.5, ImageFont.truetype(ROUNDED, 38), C["dusk"])
    img.save(path)
    return score, bscore, [(g["says"], g["conf"]) for g in bad]


WRAP_LINES = [
    "You trained a real neural network! My brain has 17 numbers, and training nudged them until my guesses got good.",
    "Good, varied examples matter. A robot that never saw a green apple gets fooled.",
    "Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word.",
    "Your turn! I read a few sentences. Which word comes next? Best apples are red and…",
    "“clean” came next most often in what I read. That's next-word guessing!",
    "The end. Thanks for teaching me!",
]


def build_wrap(state):
    """state: 'line1' | 'words' (line 4 before a tap) | 'picked' (after tapping 'shiny') | 'end'."""
    a = Art(W, H, bg=C["cream"])
    a.rect(0, 0, W, 136, C["lavender"])
    for y in range(132, 136):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["cream"])
    for (x, y) in [(4, 70), (96, 76), (10, 112), (92, 118)]:
        a.sprite(art.SPRITES["star"], x, y)
    a.rect(0, 133, W, 2, C["leaf"])
    for x in range(0, W, 2):
        a.put(x, 135, C["leafDark"])
    pip = {"line1": "pipHappy", "words": "pipThinking", "picked": "pipHappy", "end": "pipHappy"}[state]
    a.sprite(art.SPRITES[pip], (W - 48) // 2, 133 - 63, scale=3)
    if state == "end":
        for (x, y) in ((16, 92), (82, 86), (22, 112), (78, 108)):
            a.sprite(art.SPRITES["heart"], x, y)
    line = {"line1": WRAP_LINES[0], "words": WRAP_LINES[3], "picked": WRAP_LINES[4], "end": WRAP_LINES[5]}[state]
    _d = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    n_lines = len(wrap(_d, line, ImageFont.truetype(ROUNDED, 50), (93 - 8) * EXPORT))
    bh = 9 + -(-n_lines * 62 // EXPORT)                     # bubble hugs the text
    bx, by, bw = 6, 62 - bh, 93                              # bottom edge stays above Pip
    a.panel(bx, by, bw, bh, C["paper"], C["sand"])
    for i in range(4):  # tail down to Pip's bulb
        a.rect(51 - (3 - i), by + bh - 1 + i, 2 * (3 - i) + 1, 1, C["paper"])
        a.put(51 - (3 - i) - 1, by + bh - 1 + i, C["ink"]); a.put(51 + (3 - i) + 1, by + bh - 1 + i, C["ink"])
    a.put(51, by + bh + 3, C["ink"])
    words = [("clean", 50), ("shiny", 25), ("sour", 25)]
    if state in ("words", "picked"):
        for k, (wd, pc) in enumerate(words):
            y = 139 + k * 17
            tapped = state == "picked" and wd == "shiny"
            if tapped:
                a.panel(6, y, 93, 15, C["tealLight"], C["teal"])
            else:
                a.panel(6, y, 93, 15, C["paper"], C["sand"])
            a.text(wd.upper(), 10, y + 4, C["ink"])
            tx, tw = 42, 38                                     # bar track
            a.rect(tx, y + 4, tw, 7, C["ink"])
            a.rect(tx + 1, y + 5, tw - 2, 5, C["sand"])
            a.rect(tx + 1, y + 5, round((tw - 2) * pc / 100), 5, C["glow"])
            a.rect(tx + 1, y + 5, round((tw - 2) * pc / 100), 1, C["glowLight"])
            if state == "picked" and k == 0:
                a.sprite(art.SPRITES["star"], 34, y + 5)
    if state in ("line1", "picked"):
        pbutton(a, 30, 194, 45, "primary", label="NEXT")
    if state == "line1":   # Pip's real 2-4-1 brain = 8 weights + 4 weights + 5 biases = 17 numbers
        ins = [(28, 150), (28, 166)]
        hid = [(48, 140), (48, 151), (48, 162), (48, 173)]
        out = [(68, 158)]
        sign = [1, -1, 1, 1, -1, 1, 1, -1, 1, -1, 1, 1]
        k = 0
        for p_ in ins:
            for q in hid:
                pos = sign[k] > 0; k += 1
                a.line(p_[0] + 4, p_[1] + 4, q[0] + 4, q[1] + 4, C["tealDark"] if pos else C["coral"],
                       dashed=not pos, thick=2 if pos else 1)
        for q in hid:
            pos = sign[k] > 0; k += 1
            a.line(q[0] + 4, q[1] + 4, out[0][0] + 4, out[0][1] + 4, C["tealDark"] if pos else C["coral"],
                   dashed=not pos, thick=2 if pos else 1)
        for i, p_ in enumerate(ins + hid + out):
            a.sprite(art.SPRITES["neuronOff" if i == 4 else "neuronOn"], p_[0], p_[1])
    if state == "end":
        pbutton(a, 17, 160, 71, "primary", label="PLAY AGAIN")
    ground(a)
    path = os.path.join(OUT_SCREENS, f"06-wrap-{state}.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    bubble_text(img, line, bx, by, bw, size=50)
    d = ImageDraw.Draw(img)
    fn = ImageFont.truetype(ROUNDED, 40)
    if state in ("words", "picked"):
        for k, (wd, pc) in enumerate(words):
            d.text((83 * EXPORT, (139 + k * 17 + 4) * EXPORT), f"{pc}%", fill=C["ink"], font=fn)
    if state == "line1":
        centered(d, "17 numbers: 12 weights + 5 biases", 183, ImageFont.truetype(ROUNDED_REG, 36), C["dusk"])
    img.save(path)


# ------------------------------------------------------------ bottom dialogue bar (spec 006)
# One shared bar for Teach / Train / Test / Wrap-up: Pip stands on a grass strip at the
# bottom-left, the bubble sits to his right with its tail pointing at his face. Action
# buttons always sit in one row just ABOVE the bar (BTN_Y), content fills the top.
GROUND_Y = 218            # grass strip (872 pt), below it the home-indicator margin
BAR_PIP = (3, 176)        # Pip scale 2 (32 x 42), feet on the grass
BAR_BUBBLE = (39, 174, 62, 42)   # x, y, w, min h (bubble grows upward if text needs it)
BTN_Y = 151               # action-button row: 6 art px (24 pt) above the bar
TOP_Y = 16                # first content row under the status bar
BAR_FONT, BAR_LH = 50, 62   # ~17 pt body text at 3x


def top_band(a, h=14):
    """Short lavender sky under the status bar, dithered into cream."""
    a.rect(0, 0, W, h, C["lavender"])
    for y in range(h - 4, h):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["cream"])


def dialogue_bar(a, pip, next_arrow=False):
    a.rect(0, GROUND_Y, W, H - GROUND_Y, C["sand"])
    a.rect(0, GROUND_Y, W, 2, C["leaf"])
    for x in range(0, W, 2):
        a.put(x, GROUND_Y + 2, C["leafDark"])
    a.sprite(art.SPRITES[pip], BAR_PIP[0], BAR_PIP[1], scale=2)
    bx, by, bw, bh = BAR_BUBBLE
    a.panel(bx, by, bw, bh, C["paper"], C["sand"])
    for i in range(4):  # tail pointing left at Pip's face
        a.rect(bx - 1 - i, by + 16 + i, 1 + i, 1, C["paper"])
        a.put(bx - 2 - i, by + 16 + i, C["ink"])
    a.rect(bx - 5, by + 20, 5, 1, C["ink"])
    if next_arrow:  # teach.dialogueNext stays inside the bubble, bottom-right
        a.panel(bx + bw - 14, by + bh - 14, 11, 10, C["teal"], C["tealDark"])
        for i in range(3):
            a.rect(bx + bw - 10 + i, by + bh - 12 + i, 1, 5 - 2 * i, C["ink"])
    return bx, by, bw, bh


def bar_text(img, line, reserve=0):
    bx, by, bw, bh = BAR_BUBBLE
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, BAR_FONT)
    lines = wrap(d, line, f, (bw - 8) * EXPORT - reserve)
    assert 4 * EXPORT + len(lines) * BAR_LH <= (bh - 3) * EXPORT, ("bubble overflow", line)
    ty = (by + 4) * EXPORT
    for ln in lines:
        d.text(((bx + 4) * EXPORT, ty), ln, fill=C["ink"], font=f)
        ty += BAR_LH
    return len(lines)


def save_bubble(a, name):
    path = os.path.join(OUT_SCREENS, f"07-bubble-{name}.png")
    a.export(path, EXPORT)
    return path, Image.open(path).convert("RGBA")


def bubble_teach(state):
    sorting = state == "sorting"
    a = Art(W, H, bg=C["cream"])
    gy = 64                                       # orchard sky with the apple on its stump
    a.rect(0, 0, W, gy, C["lavender"])
    for y in range(gy - 4, gy):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["cream"])
    a.rect(0, gy, W, 3, C["leaf"])
    for x in range(0, W, 2):
        a.put(x, gy + 3, C["leafDark"])
    for x in (4, 94):
        a.sprite(art.SPRITES["sprout"], x, gy - 5)
    a.rect(38, gy - 4, 29, 4, C["woodDark"])
    a.rect(36, gy - 6, 33, 3, C["wood"])
    a.rect(36, gy - 7, 33, 1, C["ink"])
    sc = APPLE_TEACH // 4                         # spec 013: AppleScale.teach = 8 pt
    a.sprite(art.SPRITES["appleRedFew" if sorting else "appleRed"], (W - 12 * sc) // 2,
             gy - 7 - 12 * sc + sc, scale=sc)
    sorted_n = 7 if sorting else 0
    for i in range(12):
        x = (W - (12 * 6 - 2)) // 2 + i * 6
        a.rect(x, 74, 4, 4, C["ink"])
        a.rect(x + 1, 75, 2, 2, C["teal"] if i < sorted_n else C["paper"])
    for k, (label, spr) in enumerate((("BEST", "basket"), ("NOT BEST", "crate"))):
        px, py, pw, ph = 6 + k * 48, 96, 45, 46
        if sorting:
            a.panel(px, py, pw, ph, C["paper"], C["sand"])
        else:
            a.panel(px, py, pw, ph, C["lavender"], C["lavender"], border=C["dusk"])
        sp = art.SPRITES[spr]
        sx = px + (pw - len(sp[0]) * 2) // 2
        a.sprite(sp, sx, py + 6, scale=2)
        if sorting:
            for j, n in enumerate(["appleRed", "appleRed", "appleOrange"] if k == 0 else ["appleRedMany", "appleGreenFew"]):
                a.sprite(art.SPRITES[n], sx + 1 + j * 8, py + 1)
        a.plabel(label, px + pw / 2, py + ph - 10.5, C["ink"] if sorting else C["dusk"])
    pbutton(a, 6, BTN_Y, 30, "secondary", sorting, "UNDO")
    pbutton(a, 39, BTN_Y, 60, "primary", sorting, "TRAIN PIP")
    dialogue_bar(a, "pipThinking" if sorting else "pip", next_arrow=not sorting)
    path, img = save_bubble(a, f"teach-{state}")
    line = ("I think I've got enough examples. Let's train!" if sorting
            else "Beep! I'm Pip. My brain is brand new… it knows nothing yet.")
    n = bar_text(img, line, reserve=0 if sorting else 168)
    d = ImageDraw.Draw(img)
    centered(d, f"{sorted_n} of 12 apples sorted", 80, ImageFont.truetype(ROUNDED, 42), C["ink"])
    img.save(path)
    return n


def bubble_train(state):
    data, states = train_states()
    net, steps, hist = states[state]
    oops = round(min(1, net.loss(data) / 0.25) * 100)
    agree = [(net.forward(x)[1] >= 0.5) == (t >= 0.5) for x, t in data]
    acc1 = all(agree)
    selected = 3 if state == "trained" else 0
    running = state == "running"
    a = Art(W, H, bg=C["cream"])
    top_band(a)
    px, py, pw, ph = 6, TOP_Y + 1, 93, 56
    a.panel(px, py, pw, ph, C["night"], C["night"])
    ins = [(px + 16, py + 13), (px + 16, py + 39)]
    hid = [(px + 44, py + 4 + 13 * j) for j in range(4)]
    out = [(px + 72, py + 26)]
    cen = lambda p: (p[0] + 4, p[1] + 4)

    def wline(p, q, w):
        (ax, ay), (bx2, by2) = cen(p), cen(q)
        th = 1 if abs(w) < 0.5 else (2 if abs(w) < 2.0 else 3)
        col = C["stone"] if th == 1 else (C["tealLight"] if w >= 0 else C["coral"])
        a.line(ax, ay - th // 2, bx2, by2 - th // 2, col, dashed=w < 0, thick=th)

    for i, p in enumerate(ins):
        for j, q in enumerate(hid):
            wline(p, q, net.w1[i][j])
    for j, q in enumerate(hid):
        wline(q, out[0], net.w2[j])
    h, o = net.forward(data[selected][0])
    for p, v in zip(ins + hid + out, list(data[selected][0]) + h + [o]):
        if v >= 0.5:
            for (dx, dy) in ((-1, 2), (8, 2), (2, -1), (2, 8), (-1, 5), (8, 5), (5, -1), (5, 8)):
                a.put(p[0] + dx, p[1] + dy, C["glow"])
        a.sprite(art.SPRITES["neuronOn" if v >= 0.35 else "neuronOff"], p[0], p[1])
    ry, cw, gap, chh = py + ph + 5, 14, 2, 26
    x0 = (W - (6 * cw + 5 * gap)) // 2
    for i, ((r, s_), t) in enumerate(data):
        cx = x0 + i * (cw + gap)
        lift = 1 if i == selected else 0
        if lift:
            a.panel(cx, ry - 1, cw, chh + 1, C["tealLight"], C["teal"])
        else:
            a.panel(cx, ry, cw, chh, C["paper"], C["sand"])
        a.sprite(art.SPRITES[apple_name(r, s_)], cx + 1, ry + 1 - lift)
        a.sprite(art.SPRITES["markYes" if agree[i] else "markNo"], cx + 2, ry + 14 - lift)
    oy = ry + chh + 4
    a.text("OOPS", 6, oy + 2, C["ink"])
    a.panel(32, oy, 50, 11, C["paper"], C["paper"])
    lit = round(oops / 100 * 8)
    for i in range(8):
        a.rect(34 + i * 6, oy + 2, 5, 6, C["coral"] if i < lit else C["sand"])
    gx, gy, gw, gh = 6, oy + 15, 93, BTN_Y - 4 - (oy + 15)
    a.panel(gx, gy, gw, gh, C["paper"], C["sand"])
    a.line(gx + 3, gy + gh - 5, gx + gw - 4, gy + gh - 5, C["sand"])
    pts = [(gx + 3 + int(k / 30 * (gw - 8)), gy + 9 + int((1 - min(1, v / 0.25)) * (gh - 15)))
           for k, v in enumerate(hist)]
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        a.line(x1, y1, x2, y2, C["coral"], thick=2)
    a.rect(pts[-1][0] - 1, pts[-1][1] - 1, 3, 4, C["ink"])
    a.put(pts[-1][0], pts[-1][1], C["coral"]); a.put(pts[-1][0], pts[-1][1] + 1, C["coral"])
    pbutton(a, 6, BTN_Y, 40, "primary", not running, "TRAIN")
    pbutton(a, 49, BTN_Y, 50, "secondary", steps > 0 and not running, "TEST PIP")
    pip = "pipThinking" if running else ("pipHappy" if acc1 and steps > 0 else "pip")
    dialogue_bar(a, pip)
    path, img = save_bubble(a, f"train-{state}")
    line = {"start": "Press Train and watch my brain learn!",
            "running": "Thinking… nudging my connections!"}.get(
        state, "I agree with all your examples now!" if acc1 else "I still mix some up. Train me again?")
    n = bar_text(img, line)
    d = ImageDraw.Draw(img)
    fs = ImageFont.truetype(ROUNDED, 36)
    for (txt, x, y) in (("red", px + 3, py + 14), ("damage", px + 3, py + 40), ("best?", px + 81, py + 27)):
        d.text((x * EXPORT, y * EXPORT), txt, fill=C["cream"], font=fs)
    d.text((85 * EXPORT, (oy + 1) * EXPORT), f"{oops}%", fill=C["ink"], font=ImageFont.truetype(ROUNDED, 40))
    d.text(((gx + 3) * EXPORT, (gy + 2) * EXPORT), "Oops over time", fill=C["dusk"], font=fs)
    st = f"Steps: {steps}"
    d.text(((gx + gw - 3) * EXPORT - d.textlength(st, font=fs), (gy + 2) * EXPORT), st, fill=C["ink"], font=fs)
    img.save(path)
    return n


def bubble_test(state):
    _, st = train_states()
    good = exam_guesses(st["trained"][0])
    un = TinyNet(3)
    for _ in range(300):
        un.step(UNVARIED, 2.0)
    bad = exam_guesses(un)
    score, bscore = sum(g["ok"] for g in good), sum(g["ok"] for g in bad)
    shown = state != "start"
    pip = {"start": "pip", "revealed": "pipHappy" if score == 6 else "pip", "baddata": "pipThinking"}[state]
    a = Art(W, H, bg=C["cream"])
    top_band(a)
    cards = []
    cw, ch, gap, x0, y0 = 29, 37, 3, 6, TOP_Y + 1
    if not shown:
        a.rect((W - 32) // 2, 99, 32, 2, C["sand"])
        a.sprite(art.SPRITES["crate"], (W - 28) // 2, 78, scale=2)
        for (x, y) in ((36, 72), (46, 69), (56, 72)):
            a.panel(x, y, 13, 11, C["lavender"], C["dusk"])
            a.text("?", x + 4, y + 2, C["ink"])
        pbutton(a, 6, BTN_Y, 93, "primary")
    else:
        for i, g in enumerate(good):
            cx, cy = x0 + (i % 3) * (cw + gap), y0 + (i // 3) * (ch + gap)
            a.panel(cx, cy, cw, ch, C["paper"], C["sand"])
            a.rect(cx + 2, cy + 21, cw - 4, 1, C["sand"])
            a.sprite(art.SPRITES["markYes" if g["ok"] else "markNo"], cx + cw - 11, cy + 24)
            cards.append((cx, cy, cw, g, "big"))
        if state == "revealed":
            pbutton(a, 6, BTN_Y - 23, 93, "secondary")
        else:
            cw2, ch2, gap2, my = 14, 33, 2, 112
            x02 = (W - (6 * cw2 + 5 * gap2)) // 2
            for i, g in enumerate(bad):
                cx = x02 + i * (cw2 + gap2)
                a.panel(cx, my, cw2, ch2, C["paper"], C["sand"])
                a.sprite(art.SPRITES["markYes" if g["ok"] else "markNo"], cx + 2, my + 21)
                cards.append((cx, my, cw2, g, "mini"))
        pbutton(a, 30, BTN_Y, 45, "primary", label="NEXT")
    dialogue_bar(a, pip)
    path, img = save_bubble(a, f"test-{state}")
    line = {"start": "New apples I've never seen! Let's see what I learned.",
            "revealed": ("6 of 6! I learned the idea, not just your examples!" if score == 6
                         else f"I got {score} of 6. More good examples would help me learn!"),
            "baddata": "This Pip only ever saw red apples. Now it thinks any clean apple is best!"}[state]
    n = bar_text(img, line)
    d = ImageDraw.Draw(img)
    fh, fc, fm = (ImageFont.truetype(ROUNDED, 44), ImageFont.truetype(ROUNDED_REG, 36),
                  ImageFont.truetype(ROUNDED, 28))
    for (cx, cy, cw_, g, kind) in cards:
        big = kind == "big"
        ppx = (APPLE_CARD if big else APPLE_MINI) * PX_PER_PT     # spec 013: one fixed size, damage shows
        paste_sprite(img, apple_name(g["r"], g["s"]), (cx + cw_ / 2) * EXPORT - 6 * ppx,
                     (cy + (20 if big else 14)) * EXPORT - 12 * ppx, ppx)
        if big:
            d.text(((cx + 3) * EXPORT, (cy + 22.5) * EXPORT), "Best" if g["says"] else "Not best", fill=C["ink"], font=fh)
            d.text(((cx + 3) * EXPORT, (cy + 28.5) * EXPORT), f"{g['conf']}% sure", fill=C["dusk"], font=fc)
        else:
            centered(d, "Best" if g["says"] else "Not best", cy + 15, fm, C["ink"], cx, cw_)
    if not shown:
        centered(d, "Show new apples", BTN_Y + 4, fh, C["ink"])
    else:
        centered(d, f"Pip got {score} of 6 right", y0 + 2 * ch + gap + 3.5, fh, C["ink"])
        if state == "revealed":
            centered(d, "What if my examples were bad?", BTN_Y - 19, fh, C["ink"])
        else:
            centered(d, f"Unvaried Pip got {bscore} of 6 right", y0 + 2 * ch + gap + 10,
                     ImageFont.truetype(ROUNDED, 38), C["dusk"])
    img.save(path)
    return n


def bubble_wrap(state):
    a = Art(W, H, bg=C["cream"])
    gy = 90                                       # sky keeps stars + hearts, Pip has left it
    a.rect(0, 0, W, gy, C["lavender"])
    a.rect(0, 0, W, 30, C["dusk"])
    for y in range(26, 30):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["lavender"])
    for y in range(gy - 4, gy):
        for x in range(W):
            if (x + y) % 2 == 0:
                a.put(x, y, C["cream"])
    for (x, y) in [(8, 18), (92, 22), (6, 50), (96, 56)]:
        a.sprite(art.SPRITES["star"], x, y)
    for (x, y) in [(30, 16), (76, 14), (100, 40), (14, 70)]:
        a.put(x, y, C["glowLight"])
    a.rect(0, gy, W, 3, C["leaf"])
    for x in range(0, W, 2):
        a.put(x, gy + 3, C["leafDark"])
    a.sprite(art.SPRITES["basket"], 4, gy - 8)
    a.sprite(art.SPRITES["appleRed"], 5, gy - 18)
    a.sprite(art.SPRITES["crate"], 87, gy - 10)
    a.sprite(art.SPRITES["appleGreen"], 88, gy - 21)
    if state == "end":
        for (x, y) in ((22, 34), (76, 30), (32, 62), (66, 58), (49, 44)):
            a.sprite(art.SPRITES["heart"], x, y)
    if state == "line1":   # Pip's real 2-4-1 brain floating in the sky: 17 numbers
        a.panel(24, 22, 57, 58, C["night"], C["night"])
        ins = [(34, 38), (34, 56)]
        hid = [(52, 27), (52, 40), (52, 53), (52, 66)]
        out = [(70, 47)]
        sign = [1, -1, 1, 1, -1, 1, 1, -1, 1, -1, 1, 1]
        pairs = [(p, q) for p in ins for q in hid] + [(q, out[0]) for q in hid]
        for (p_, q), s in zip(pairs, sign):
            a.line(p_[0] + 4, p_[1] + 4, q[0] + 4, q[1] + 4, C["tealLight"] if s > 0 else C["coral"],
                   dashed=s < 0, thick=2 if s > 0 else 1)
        for i, p_ in enumerate(ins + hid + out):
            a.sprite(art.SPRITES["neuronOff" if i == 4 else "neuronOn"], p_[0], p_[1])
    words = [("clean", 50), ("shiny", 25), ("sour", 25)]
    if state in ("words", "picked"):
        for k, (wd, pc) in enumerate(words):
            y = 98 + k * 17
            if state == "picked" and wd == "shiny":
                a.panel(6, y, 93, 15, C["tealLight"], C["teal"])
            else:
                a.panel(6, y, 93, 15, C["paper"], C["sand"])
            a.text(wd.upper(), 10, y + 4, C["ink"])
            tx, tw = 42, 38
            a.rect(tx, y + 4, tw, 7, C["ink"])
            a.rect(tx + 1, y + 5, tw - 2, 5, C["sand"])
            a.rect(tx + 1, y + 5, round((tw - 2) * pc / 100), 5, C["glow"])
            a.rect(tx + 1, y + 5, round((tw - 2) * pc / 100), 1, C["glowLight"])
            if state == "picked" and k == 0:
                a.sprite(art.SPRITES["star"], 34, y + 5)
    if state in ("line1", "picked"):
        pbutton(a, 30, BTN_Y, 45, "primary", label="NEXT")
    if state == "end":
        pbutton(a, 17, BTN_Y, 71, "primary", label="PLAY AGAIN")
    pip = {"line1": "pipHappy", "words": "pipThinking", "picked": "pipHappy", "end": "pipHappy"}[state]
    dialogue_bar(a, pip)
    path, img = save_bubble(a, f"wrap-{state}")
    line = {"line1": WRAP_LINES[0], "words": WRAP_LINES[3], "picked": WRAP_LINES[4], "end": WRAP_LINES[5]}[state]
    n = bar_text(img, line)
    d = ImageDraw.Draw(img)
    if state in ("words", "picked"):
        for k, (wd, pc) in enumerate(words):
            d.text((83 * EXPORT, (98 + k * 17 + 4) * EXPORT), f"{pc}%", fill=C["ink"], font=ImageFont.truetype(ROUNDED, 40))
    if state == "line1":
        centered(d, "17 numbers: 12 weights + 5 biases", 100, ImageFont.truetype(ROUNDED_REG, 36), C["dusk"])
    img.save(path)
    return n


# ------------------------------------------------------------ Train help: Oops (007) + brain tour (008)
OOPS_LINES = [
    "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
    # spec 012 (final, agreed with Produto):
    "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
]
BRAIN_LINES = [
    "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
    "Left dots: the two numbers I see in an apple, how red and how damaged. Tap an apple to see them.",
    "Middle dots: my thinking. The brighter a dot, the bigger its number.",
    "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
    "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
    "Training changes the lines a little at each step, until I pick the same best apples as you.",
]
BRAIN_FOCUS = [None, "inputs", "hidden", "output", "connections", "connections"]


def art_w(s, size, bold=True):
    return ImageFont.truetype(ROUNDED if bold else ROUNDED_REG, size).getlength(s) / EXPORT


def help_button(a, x, y, enabled=True):
    """'?' button, 11 x 11 art px = 44 x 44 pt."""
    if enabled:
        a.panel(x, y, 11, 11, C["paper"], C["sand"])
    else:
        a.panel(x, y, 11, 11, C["lavender"], C["lavender"], border=C["dusk"])
    a.text("?", x + 3, y + 2, C["ink"] if enabled else C["dusk"])


def brackets(a, x, y, w, h, col=None):
    """Glow corner brackets: the 'look here' frame (shape, not colour alone)."""
    col = col or C["glow"]
    for (cx, cy, dx, dy) in ((x, y, 1, 1), (x + w - 1, y, -1, 1), (x, y + h - 1, 1, -1), (x + w - 1, y + h - 1, -1, -1)):
        for k in range(4):
            a.put(cx + dx * k, cy, col); a.put(cx, cy + dy * k, col)
            a.put(cx + dx * k, cy + dy, col) if k < 3 else None
            a.put(cx + dx, cy + dy * k, col) if k < 3 else None


def dim(a, x0, y0, x1, y1, keep=lambda x, y: False, col="night"):
    """Pixel-art dimming: checker of `night` over everything not in focus."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            if (x + y) % 2 == 0 and not keep(x, y):
                a.put(x, y, C[col])


# spec 010: neuron brightness levels (BrainReadout.level) and halo ticks per level
def neuron_level(v):
    v = min(1.0, max(0.0, v))
    return 0 if v < 0.15 else 1 if v < 0.35 else 2 if v < 0.55 else 3 if v < 0.8 else 4


HALO_TICKS = {  # art px offsets from the 8x8 sprite's top-left
    3: ((3, -1), (4, -1), (3, 8), (4, 8), (-1, 3), (-1, 4), (8, 3), (8, 4)),          # tight ring
    4: ((-1, 2), (8, 2), (2, -1), (2, 8), (-1, 5), (8, 5), (5, -1), (5, 8),           # wide ring
        (-1, -1), (8, -1), (-1, 8), (8, 8)),                                              # + corners
}


def draw_neuron(a, p, v, levels):
    if not levels:   # pre-010 on/off look
        if v >= 0.5:
            for (dx, dy) in HALO_TICKS[4][:8]:
                a.put(p[0] + dx, p[1] + dy, C["glow"])
        a.sprite(art.SPRITES["neuronOn" if v >= 0.35 else "neuronOff"], p[0], p[1])
        return
    lv = neuron_level(v)
    for (dx, dy) in HALO_TICKS.get(lv, ()):
        a.put(p[0] + dx, p[1] + dy, C["glow"] if lv == 4 else C["appleOrange"])
    a.sprite(art.SPRITES[f"neuron{lv}"], p[0], p[1])


def pct(v):
    return int(math.floor(min(1.0, max(0.0, v)) * 100 + 0.5))


def build_train_help(name, state="start", topic=None, idx=0, selected=None, readout=True):
    """Round-2 Train layout (specs 006-008): labelled brain + legend + '?', Oops panel with caption + '?'.
    readout=True: spec 010 neuron levels + `redness NN%` / `damage NN%` / `best? NN%` readouts."""
    data, states = train_states()
    net, steps, hist = states[state]
    oops = round(min(1, net.loss(data) / 0.25) * 100)
    agree = [(net.forward(x)[1] >= 0.5) == (t >= 0.5) for x, t in data]
    acc1 = all(agree)
    if selected is None:
        selected = 3 if state == "trained" else 0
    running = state == "running"
    helping = topic is not None
    focus = BRAIN_FOCUS[idx] if topic == "brain" else None
    a = Art(W, H, bg=C["cream"])
    top_band(a)

    # brain panel (train.brain): label row, network, legend row, '?' bottom-right
    px, py, pw, ph = 6, TOP_Y + 1, 93, 59
    a.panel(px, py, pw, ph, C["night"], C["night"])
    ins = [(px + 16, py + 14), (px + 16, py + 36)]
    hid = [(px + 44, py + 8 + 11 * j) for j in range(4)]
    out = [(px + 72, py + 25)]
    cols = {"inputs": (px + 20, "What Pip sees"), "hidden": (px + 48, "Thinking"), "output": (px + 76, "Answer")}
    cen = lambda p: (p[0] + 4, p[1] + 4)

    def wline(p, q, w):
        (ax, ay), (bx2, by2) = cen(p), cen(q)
        th = 1 if abs(w) < 0.5 else (2 if abs(w) < 2.0 else 3)
        col = C["stone"] if th == 1 else (C["tealLight"] if w >= 0 else C["coral"])
        a.line(ax, ay - th // 2, bx2, by2 - th // 2, col, dashed=w < 0, thick=th)

    for i, p in enumerate(ins):
        for j, q in enumerate(hid):
            wline(p, q, net.w1[i][j])
    for j, q in enumerate(hid):
        wline(q, out[0], net.w2[j])
    h, o = net.forward(data[selected][0])
    for p, v in zip(ins + hid + out, list(data[selected][0]) + h + [o]):
        draw_neuron(a, p, v, readout)
    # legend row: solid = ripe, dashed = not yet, thin -> thick = stronger
    ly, lx, leg_words = py + 52, px + 3, []
    a.line(lx, ly, lx + 7, ly, C["tealLight"], thick=2); leg_words.append(("best", lx + 9))
    lx += 9 + int(art_w("best", 32)) + 4
    a.line(lx, ly, lx + 7, ly, C["coral"], dashed=True, thick=2); leg_words.append(("not best", lx + 9))
    lx += 9 + int(art_w("not best", 32)) + 4
    a.line(lx, ly + 1, lx + 3, ly + 1, C["stone"]); a.line(lx + 5, ly - 1, lx + 9, ly - 1, C["tealLight"], thick=3)
    leg_words.append(("stronger", lx + 11))
    legend_box = (px + 1, py + 48, lx + 11 + int(art_w("stronger", 32)) + 2 - px, 9)
    # tour highlight: focused part stays bright, the rest gets a night checker + glow brackets
    net_box = (px + 2, py + 7, px + 91, py + 50)
    col_box = {"inputs": (px + 2, px + 28), "hidden": (px + 39, px + 57), "output": (px + 66, px + 91)}
    if focus in col_box:
        x0, x1 = col_box[focus]
        dim(a, *net_box, keep=lambda x, y: x0 <= x < x1)
        dim(a, legend_box[0], legend_box[1], legend_box[0] + legend_box[2], legend_box[1] + legend_box[3])
        brackets(a, x0, py + 1, x1 - x0, 49)
    elif focus == "connections":
        boxes = [(p[0], p[1]) for p in ins + hid + out]
        dim(a, *net_box, keep=lambda x, y: not any(bx <= x < bx + 8 and by <= y < by + 8 for bx, by in boxes))
        brackets(a, px + 2, py + 7, 89, 43)
        brackets(a, *legend_box)
    elif topic == "oops":
        dim(a, px + 1, py + 1, px + pw - 1, py + ph - 3)
    help_button(a, px + pw - 13, py + ph - 14, enabled=not helping and not running)

    # taught-apple row
    cards = []
    ry, cw, gap, chh = py + ph + 5, 14, 2, 26
    x0c = (W - (6 * cw + 5 * gap)) // 2
    for i, ((r, s_), t) in enumerate(data):
        cx = x0c + i * (cw + gap)
        lift = 1 if i == selected else 0
        if lift:
            a.panel(cx, ry - 1, cw, chh + 1, C["tealLight"], C["teal"])
        else:
            a.panel(cx, ry, cw, chh, C["paper"], C["sand"])
        cards.append((apple_name(r, s_), s_, cx, ry + 1 - lift))
        a.sprite(art.SPRITES["markYes" if agree[i] else "markNo"], cx + 2, ry + 14 - lift)

    # Oops panel: meter + percent + '?' / caption + steps / mini chart (train.chart)
    oy = ry + chh + 4
    oh = BTN_Y - 4 - oy
    a.panel(6, oy, 93, oh, C["paper"], C["sand"])
    a.text("OOPS", 9, oy + 5, C["ink"])
    a.panel(33, oy + 3, 40, 11, C["cream"], C["cream"])
    lit = round(oops / 100 * 6)
    for i in range(6):
        a.rect(35 + i * 6, oy + 5, 5, 6, C["coral"] if i < lit else C["sand"])
    help_button(a, 86, oy + 3, enabled=not helping and not running)
    base = oy + oh - 5
    a.line(9, base, 95, base, C["sand"])
    top = oy + 22
    pts = [(9 + int(k / 30 * 85), top + int((1 - min(1, v / 0.25)) * (base - 2 - top))) for k, v in enumerate(hist)]
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        a.line(x1, y1, x2, y2, C["coral"], thick=2)
    a.rect(pts[-1][0] - 1, pts[-1][1] - 1, 3, 4, C["ink"])
    a.put(pts[-1][0], pts[-1][1], C["coral"]); a.put(pts[-1][0], pts[-1][1] + 1, C["coral"])
    if topic == "oops":
        brackets(a, 4, oy - 2, 97, oh + 3)

    pbutton(a, 6, BTN_Y, 40, "primary", not running and not helping, "TRAIN")
    pbutton(a, 49, BTN_Y, 50, "secondary", steps > 0 and not running and not helping, "TEST PIP")
    pip = "pipThinking" if running else ("pipHappy" if (acc1 and steps > 0) or (topic and idx == 0) else "pip")
    dialogue_bar(a, pip, next_arrow=helping)
    path = os.path.join(OUT_SCREENS, f"{name}.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    if helping:
        line = (BRAIN_LINES if topic == "brain" else OOPS_LINES)[idx]
    else:
        line = {"start": "Press Train and watch my brain learn!",
                "running": "Thinking… nudging my connections!"}.get(
            state, "I agree with all your examples now!" if acc1 else "I still mix some up. Train me again?")
    n = bar_text(img, line, reserve=168 if helping else 0)
    # spec 011: AppleScale.forExample 2/3/4 pt per sprite px (x3 export), 48 pt slot, shared baseline
    for (nm, sz, cx, top) in cards:
        ppx = APPLE_EXAMPLE * PX_PER_PT                    # spec 013: fixed, damage shows instead
        slot_bottom = (top + 12) * EXPORT
        paste_sprite(img, nm, cx * EXPORT + (cw * EXPORT - 12 * ppx) // 2, slot_bottom - 12 * ppx, ppx)
    d = ImageDraw.Draw(img)
    soft = (C["stone"] if topic else C["cream"])
    # column labels (train.brainLabel.*): a glow pill marks the column Pip is talking about
    fl = ImageFont.truetype(ROUNDED, 34)
    for key, (cx, txt) in cols.items():
        tw = d.textlength(txt, font=fl)
        x = cx * EXPORT - tw / 2
        if key == focus:
            d.rectangle([x - 12, (py + 1.5) * EXPORT - 3, x + tw + 12, (py + 6) * EXPORT], fill=C["glow"])
            d.text((x, (py + 1.6) * EXPORT), txt, fill=C["ink"], font=fl)
        else:
            d.text((x, (py + 1.6) * EXPORT), txt, fill=soft if focus or topic == "oops" else C["cream"], font=fl)
    fs = ImageFont.truetype(ROUNDED, 32)
    if not readout:
        for (txt, x, y, part) in (("red", px + 3, py + 15, "inputs"), ("damage", px + 3, py + 37, "inputs"),
                                  ("best?", px + 81, py + 26, "output")):
            on = topic is None or focus == part
            d.text((x * EXPORT, y * EXPORT), txt, fill=C["cream"] if on else C["stone"], font=fs)
    else:
        # two-line readouts: name (cream caption) over the number (glowLight, bold, mono digits),
        # centred on the neuron; inputs right-aligned 2 art px left of the halo, output left-aligned.
        fn = ImageFont.truetype(ROUNDED, 34)
        fv = ImageFont.truetype(ROUNDED, 40)
        (r_, s_) = data[selected][0]
        items = (("redness", r_, ins[0], "inputs", "right"), ("damage", s_, ins[1], "inputs", "right"),
                 ("best?", o, out[0], "output", "left"))
        for (nm, v, p, part, align) in items:
            on = topic is None or focus == part
            num = f"{pct(v)}%"
            cy = (p[1] + 4) * EXPORT
            for (txt, f, col, dy) in ((nm, fn, C["cream"], -40), (num, fv, C["glowLight"], 2)):
                tw = d.textlength(txt, font=f)
                x = (p[0] - 2) * EXPORT - tw if align == "right" else (p[0] + 10) * EXPORT
                d.text((x, cy + dy), txt, fill=col if on else C["stone"], font=f)
    fg = ImageFont.truetype(ROUNDED, 32)
    leg_on = topic is None or focus == "connections"
    for (txt, x) in leg_words:
        d.text((x * EXPORT, (ly - 2) * EXPORT), txt, fill=C["cream"] if leg_on else C["stone"], font=fg)
    oops_on = True   # light panels are never dimmed: a dither breaks the pixel font
    d.text((75 * EXPORT, (oy + 4.5) * EXPORT), f"{oops}%", fill=C["ink"] if oops_on else C["stone"],
           font=ImageFont.truetype(ROUNDED, 36))
    fc = ImageFont.truetype(ROUNDED_REG, 34)
    d.text((9 * EXPORT, (oy + 15.5) * EXPORT), "Oops = how wrong Pip is", fill=C["dusk"] if oops_on else C["stone"], font=fc)
    st = f"Steps: {steps}"
    fst = ImageFont.truetype(ROUNDED, 32)
    d.text((96 * EXPORT - d.textlength(st, font=fst), (oy + 15.8) * EXPORT), st, fill=C["ink"] if oops_on else C["stone"], font=fst)
    img.save(path)
    return n


def build_help_all():
    print("oops help", build_train_help("08-oops-help1", "start", "oops", 0))
    print("oops help", build_train_help("08-oops-help2", "start", "oops", 1))
    print("oops normal", build_train_help("08-oops-trained", "trained"))
    print("oops running", build_train_help("08-oops-running", "running"))
    for i in range(6):
        print("brain", i, build_train_help(f"09-brain-line{i + 1}", "start", "brain", i))


def build_readout_all():
    """Spec 010 references: neuron levels sheet + Train with readouts for each apple colour."""
    data, _ = train_states()
    shots = [("10-readout-start", "start", 0)]
    seen = set()
    for i, ((r, _s), _t) in enumerate(data):   # one trained shot per apple colour
        k = apple_name(r)
        if k not in seen:
            seen.add(k)
            shots.append((f"10-readout-{k.replace('apple', '').lower()}", "trained", i))
    for name, st, sel in shots:
        build_train_help(name, st, selected=sel, readout=True)
    build_train_help("10-readout-help-inputs", "start", "brain", 1, readout=True)
    build_neuron_levels()
    print("readout refs", [n for n, _, _ in shots])


def build_neuron_levels():
    """Sheet: the 5 neuron looks on the night panel, at game scale (4 pt px) and enlarged."""
    a = Art(105, 52, bg=C["cream"])
    a.panel(2, 2, 101, 48, C["night"], C["night"])
    for lv in range(5):
        x = 8 + lv * 20
        for (dx, dy) in HALO_TICKS.get(lv, ()):
            a.put(x + dx, 9 + dy, C["glow"] if lv == 4 else C["appleOrange"])
        a.sprite(art.SPRITES[f"neuron{lv}"], x, 9)
        big = [r for r in art.SPRITES[f"neuron{lv}"]]
        a.sprite(big, x - 4, 24, scale=2)
        for (dx, dy) in HALO_TICKS.get(lv, ()):
            a.rect(x - 4 + dx * 2, 24 + dy * 2, 2, 2, C["glow"] if lv == 4 else C["appleOrange"])
    path = os.path.join(OUT_SCREENS, "10-neuron-levels.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    d = ImageDraw.Draw(img)
    f1, f2 = ImageFont.truetype(ROUNDED, 34), ImageFont.truetype(ROUNDED_REG, 28)
    ranges = ["0 to 14%", "15 to 34%", "35 to 54%", "55 to 79%", "80 to 100%"]
    for lv in range(5):
        cx = (8 + lv * 20 + 4) * EXPORT
        t = f"level {lv}"
        d.text((cx - d.textlength(t, font=f1) / 2, 4.2 * EXPORT), t, fill=C["cream"], font=f1)
        d.text((cx - d.textlength(ranges[lv], font=f2) / 2, 42.5 * EXPORT), ranges[lv], fill=C["lavender"], font=f2)
    img.save(path)
    print("brain normal", build_train_help("09-brain-start", "start"))


def build_bubble_all():
    for st in ("intro", "sorting"):
        print("bubble teach", st, bubble_teach(st))
    for st in ("start", "running", "trained"):
        print("bubble train", st, bubble_train(st))
    for st in ("start", "revealed", "baddata"):
        print("bubble test", st, bubble_test(st))
    for st in ("line1", "words", "picked", "end"):
        print("bubble wrap", st, bubble_wrap(st))
    # every Wrap-up line must fit the fixed bubble too
    probe = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    f = ImageFont.truetype(ROUNDED, BAR_FONT)
    for ln in WRAP_LINES:
        k = len(wrap(probe, ln, f, (BAR_BUBBLE[2] - 8) * EXPORT))
        assert 4 * EXPORT + k * BAR_LH <= (BAR_BUBBLE[3] - 3) * EXPORT, ln
        print("wrap line fits in", k, "lines")


# ------------------------------------------------------------ Swift generation
def swift_color(h):
    r, g, b = rgb(h)
    return f"Color(red: {r / 255:.3f}, green: {g / 255:.3f}, blue: {b / 255:.3f})"


def build_damage_sheet():
    """Spec 013 sheet: 3 colours x 3 damage levels at card scale, plus one apple at each fixed AppleScale."""
    a = Art(W, 120, bg=C["cream"])
    a.panel(2, 2, 101, 116, C["paper"], C["sand"])
    cols = ("", "Few", "Many")
    for row, base in enumerate(("appleRed", "appleOrange", "appleGreen")):
        for k, suf in enumerate(cols):
            a.panel(26 + k * 26, 12 + row * 20, 22, 18, C["cream"], C["cream"])
    a.export(os.path.join(OUT_SCREENS, "11-apples-damage.png"), EXPORT)
    path = os.path.join(OUT_SCREENS, "11-apples-damage.png")
    img = Image.open(path).convert("RGBA")
    d = ImageDraw.Draw(img)
    ppx = APPLE_CARD * PX_PER_PT
    for row, base in enumerate(("appleRed", "appleOrange", "appleGreen")):
        for k, suf in enumerate(cols):
            paste_sprite(img, base + suf, (26 + k * 26 + 11) * EXPORT - 6 * ppx, (12 + row * 20 + 9) * EXPORT - 6 * ppx, ppx)
        d.text((5 * EXPORT, (19 + row * 20) * EXPORT), base[5:].lower(), fill=C["ink"], font=ImageFont.truetype(ROUNDED, 34))
    fh = ImageFont.truetype(ROUNDED, 30)
    for k, t in enumerate(("undamaged", "a few holes", "many holes")):
        centered(d, t, 5, fh, C["dusk"], 26 + k * 26, 22)
    # fixed sizes: one red Few apple at teach 8 / card 5 / example 3 / mini 3 pt per sprite px, shared baseline
    base_y = 112 * EXPORT
    x = 8 * EXPORT
    for nm, pt in (("teach 8", APPLE_TEACH), ("card 5", APPLE_CARD), ("mini 3", APPLE_MINI), ("example 3", APPLE_EXAMPLE)):
        q = pt * PX_PER_PT
        paste_sprite(img, "appleRedFew", x, base_y - 12 * q - 6 * EXPORT, q)
        d.text((x, base_y - 5 * EXPORT), nm, fill=C["dusk"], font=ImageFont.truetype(ROUNDED_REG, 28))
        x += 12 * q + 7 * EXPORT
    img.save(path)


def build_buttons_sheet():
    """Spec 015 sheet: buttons today in the app (68 pt, labels PixelScale.icon 3, Start 4) and
    after (56 pt, every label PixelScale.button 2)."""
    a = Art(W, 96, bg=C["cream"])
    for col, (h, pt, spt) in enumerate(((17, 3, 4), (BUTTON_H, BUTTON_PT, BUTTON_PT))):
        y0 = 9 + col * 48
        pbutton(a, 6, y0, 40, "primary", True, None, h=h); a.plabel("TRAIN", 26, y0 + (h - 2) / 2, C["ink"], pt)
        pbutton(a, 49, y0, 50, "secondary", True, None, h=h); a.plabel("TEST PIP", 74, y0 + (h - 2) / 2, C["ink"], pt)
        pbutton(a, 6, y0 + h + 3, 45, "secondary", True, None, h=h); a.plabel("NOT BEST", 28.5, y0 + h + 3 + (h - 2) / 2, C["ink"], pt)
        pbutton(a, 54, y0 + h + 3, 45, "primary", True, None, h=h); a.plabel("START", 76.5, y0 + h + 3 + (h - 2) / 2, C["ink"], spt)
    path = os.path.join(OUT_SCREENS, "11-buttons.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, 32)
    d.text((6 * EXPORT, 2.5 * EXPORT), "today: 68 pt tall, labels 3 pt per pixel (Start 4)", fill=C["dusk"], font=f)
    d.text((6 * EXPORT, 50.5 * EXPORT), "spec 015: 56 pt tall, every label 2 pt per pixel", fill=C["dusk"], font=f)
    img.save(path)


def build_swift_pixelart():
    lines = [
        "//  PixelArt.swift  (GENERATED by design/tools/build_assets.py, do not edit by hand)",
        "//  AI RPG original pixel art, transcribed as rows for the spec 002 contract",
        "//  (PixelColor, PixelSprite are implemented by the Dev in AI RPG/Core/).",
        "//  Put this file in AI RPG/Core/.",
        "",
        "nonisolated enum PixelArt {",
        "    /// Palette keys used by every sprite. Same colours as AIRPGTheme.Palette.",
        "    static let palette: [Character: PixelColor] = [",
    ]
    for (name, h, k, _) in art.PALETTE:
        lines.append(f'        "{k}": PixelColor(hex: 0x{h.lstrip("#").upper()}),  // {name}')
    lines += ["    ]", ""]
    for name, rows in art.SPRITES.items():
        lines.append(f"    static let {name} = PixelSprite(rows: [")
        for r in rows:
            lines.append(f'        "{r}",')
        lines.append("    ], palette: palette)")
    lines.append("")
    lines.append("    /// Every sprite with its name (previews, design gallery).")
    lines.append("    static let all: [(name: String, sprite: PixelSprite)] = [")
    for name in art.SPRITES:
        lines.append(f'        ("{name}", {name}),')
    lines += ["    ]", "", "    /// Undamaged apple sprite for a redness value (title and wrap-up props).",
              "    static func apple(redness: Double) -> PixelSprite {",
              "        redness < 1.0 / 3.0 ? appleGreen : (redness < 2.0 / 3.0 ? appleOrange : appleRed)",
              "    }", "",
              "    /// Same buckets as Apple.spokenDescription: redness picks the colour, damage picks undamaged / few / many.",
              "    static func apple(redness: Double, damage: Double) -> PixelSprite {",
              "        let level = damage < 1.0 / 3.0 ? 0 : (damage < 2.0 / 3.0 ? 1 : 2)",
              "        if redness < 1.0 / 3.0 { return [appleGreen, appleGreenFew, appleGreenMany][level] }",
              "        if redness < 2.0 / 3.0 { return [appleOrange, appleOrangeFew, appleOrangeMany][level] }",
              "        return [appleRed, appleRedFew, appleRedMany][level]",
              "    }", "}", ""]
    with open(os.path.join(OUT_TOKENS, "PixelArt.swift"), "w") as f:
        f.write("\n".join(lines))


def build_swift_font():
    lines = [
        "//  PixelFont.swift  (GENERATED by design/tools/build_assets.py, do not edit by hand)",
        "//  AI RPG original 5x7 bitmap font for the logo, headings and button labels.",
        "//  Body text uses AIRPGTheme.Typography (SF Rounded, Dynamic Type).",
        "",
        "import SwiftUI",
        "",
        "enum PixelFont {",
        "    static let glyphWidth = 5",
        "    static let glyphHeight = 7",
        "    static let advance = 6",
        "    static let spaceAdvance = 4",
        "    static func advance(for ch: Character) -> Int { ch == \" \" ? spaceAdvance : advance }",
        "    static let glyphs: [Character: [String]] = [",
    ]
    for ch, rows in art.FONT.items():
        key = "\\'" if ch == "'" else ch
        lines.append(f'        "{key}": [' + ", ".join(f'"{r}"' for r in rows) + "],")
    lines += [
        "    ]",
        "",
        "    static func width(of text: String) -> Int {",
        "        max(0, text.reduce(0) { $0 + advance(for: $1) } - 1)",
        "    }",
        "}",
        "",
        "/// Pixel-font text. Scales with Dynamic Type through @ScaledMetric and carries",
        "/// the plain string as its accessibility label.",
        "struct PixelText: View {",
        "    let text: String",
        "    private let label: String",
        "    var color: Color = AIRPGTheme.Palette.ink",
        "    var shadow: Color? = nil",
        "    @ScaledMetric(relativeTo: .title) private var scaledPixel: CGFloat = 1",
        "    var pixelSize: CGFloat = AIRPGTheme.PixelScale.text",
        "",
        "    init(_ text: String, color: Color = AIRPGTheme.Palette.ink, shadow: Color? = nil,",
        "         pixelSize: CGFloat = AIRPGTheme.PixelScale.text) {",
        "        self.text = text.uppercased()",
        "        self.label = text",
        "        self.color = color",
        "        self.shadow = shadow",
        "        self.pixelSize = pixelSize",
        "    }",
        "",
        "    private var p: CGFloat { (pixelSize * scaledPixel).rounded(.down).clamped(min: 1) }",
        "",
        "    var body: some View {",
        "        let p = self.p",
        "        let offset: CGFloat = shadow == nil ? 0 : Swift.max(1, (p / 2).rounded(.down))",
        "        Canvas { context, _ in",
        "            // Whole shadow first, then the fill, so the fill is never covered.",
        "            var passes: [(Color, CGFloat)] = []",
        "            if let shadow { passes.append((shadow, offset)) }",
        "            passes.append((color, 0))",
        "            for (fill, shift) in passes {",
        "                var cursor = 0",
        "                for ch in text {",
        "                    defer { cursor += PixelFont.advance(for: ch) }",
        "                    guard let rows = PixelFont.glyphs[ch] ?? PixelFont.glyphs[\"?\"] else { continue }",
        "                    let originX = CGFloat(cursor) * p + shift",
        "                    for (y, row) in rows.enumerated() {",
        "                        for (x, bit) in row.enumerated() where bit == \"#\" {",
        "                            let r = CGRect(x: originX + CGFloat(x) * p, y: CGFloat(y) * p + shift,",
        "                                           width: p, height: p)",
        "                            context.fill(Path(r), with: .color(fill))",
        "                        }",
        "                    }",
        "                }",
        "            }",
        "        }",
        "        .frame(width: CGFloat(PixelFont.width(of: text)) * p + offset,",
        "               height: CGFloat(PixelFont.glyphHeight) * p + offset)",
        "        // Seen by VoiceOver and UI tests as a plain Text with the original string.",
        "        .accessibilityRepresentation { Text(label) }",
        "    }",
        "}",
        "",
        "private extension CGFloat {",
        "    func clamped(min lower: CGFloat) -> CGFloat { Swift.max(lower, self) }",
        "}",
        "",
        "#Preview(\"Pixel font\") {",
        "    VStack(spacing: 16) {",
        "        PixelText(\"Pip Learns\", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,",
        "                  pixelSize: AIRPGTheme.PixelScale.logo)",
        "        PixelText(\"ABCDEFGHIJKLMNOPQRSTUVWXYZ\", pixelSize: 2)",
        "        PixelText(\"0123456789 !?.,'-:%\", pixelSize: 2)",
        "    }",
        "    .padding()",
        "    .background(AIRPGTheme.Palette.lavender)",
        "}",
        "",
    ]
    with open(os.path.join(OUT_TOKENS, "PixelFont.swift"), "w") as f:
        f.write("\n".join(lines))


def build_swift_palette():
    lines = [
        "//  AIRPGPalette.swift  (GENERATED by design/tools/build_assets.py, do not edit by hand)",
        "",
        "import SwiftUI",
        "",
        "extension AIRPGTheme {",
        "    /// The whole game palette. Never add colours outside this list.",
        "    nonisolated enum Palette {",
    ]
    for (n, h, k, role) in art.PALETTE:
        lines.append(f"        /// {h}, sprite key '{k}': {role}")
        lines.append(f"        static let {n} = {swift_color(h)}")
    lines += ["    }", "}", ""]
    with open(os.path.join(OUT_TOKENS, "AIRPGPalette.swift"), "w") as f:
        f.write("\n".join(lines))


if __name__ == "__main__":
    build_sprites()
    build_palette()
    build_title()
    build_components()
    build_teach("intro")
    build_teach("sorting")
    for st in ("start", "running", "trained"):
        print(st, build_train(st))
    for st in ("start", "revealed", "baddata"):
        print("test", st, build_test(st))
    for st in ("line1", "words", "picked", "end"):
        build_wrap(st)
    build_bubble_all()
    build_help_all()
    build_readout_all()
    build_damage_sheet()
    build_buttons_sheet()
    build_swift_pixelart()
    build_swift_font()
    build_swift_palette()
    print("ok")
