"""App icon (spec 014, replaces the 009 apple): cut tomato with a tiny neural network on its face.

Everything is drawn on a 32 x 32 pixel grid with the game palette and scaled x32 with
nearest-neighbour to 1024 x 1024. Run from the repo root:  python3 -I design/tools/icon.py
"""
import math
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import art  # noqa: E402

N, SCALE = 32, 32
DESIGN = os.path.dirname(HERE)
OUT = os.path.join(DESIGN, "icon")
C = {n: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for (n, h, _, _) in art.PALETTE}


class Grid:
    def __init__(self, bg):
        self.p = [[bg for _ in range(N)] for _ in range(N)]

    def put(self, x, y, col):
        if 0 <= x < N and 0 <= y < N and col is not None:
            self.p[y][x] = col

    def get(self, x, y):
        return self.p[y][x]

    def rect(self, x, y, w, h, col):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.put(i, j, col)

    def line(self, x0, y0, x1, y1, col):
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.put(x0, y0, col)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy; x0 += sx
            if e2 <= dx:
                err += dx; y0 += sy

    def image(self):
        img = Image.new("RGBA", (N, N))
        for y in range(N):
            for x in range(N):
                c = self.p[y][x]
                img.putpixel((x, y), c if len(c) == 4 else c + (255,))
        return img


def background(g, top, bottom, split=18):
    """Two-tone sky with a 2-row checker dither, the same trick as the game screens."""
    for y in range(N):
        for x in range(N):
            if y < split - 1:
                c = top
            elif y > split:
                c = bottom
            else:
                c = bottom if (x + y) % 2 == 0 else top
            g.put(x, y, c)


def edge_dist(mask, x, y):
    """How many steps inside the silhouette a pixel is (1 = on the edge)."""
    for d in range(1, 7):
        for (dx, dy) in ((d, 0), (-d, 0), (0, d), (0, -d)):
            if (x + dx, y + dy) not in mask:
                return d
    return 7


def tomato_mask(cx=16, cy=19, rx=13.4, ry=11.4):
    """Cut tomato seen face-on: wide, a little flat, with a soft dip where the calyx sits."""
    m = set()
    for y in range(N):
        for x in range(N):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1:
                m.add((x, y))
    top = min(y for _, y in m)
    for x in range(13, 19):
        m.discard((x, top))
    return m


def calyx(g, top):
    """Five-point green star on top + a short stem: the tomato signature, never an apple leaf."""
    cx = 16
    g.rect(cx - 1, top - 3, 2, 3, C["leafDark"]); g.put(cx - 1, top - 3, C["leaf"])
    star = {  # (dx, dy): colour key
        (-6, 1): "l", (-5, 1): "L", (-4, 0): "L", (-3, 0): "L", (-2, 0): "L", (-1, 0): "L",
        (0, 0): "L", (1, 0): "L", (2, 0): "L", (3, 0): "L", (4, 0): "L", (5, 1): "L", (6, 1): "l",
        (-4, 1): "L", (-3, 1): "l", (-2, 1): "L", (-1, 1): "l", (0, 1): "l", (1, 1): "L",
        (2, 1): "l", (3, 1): "L", (4, 1): "l",
        (-3, 2): "L", (-2, 2): "l", (2, 2): "L", (3, 2): "l", (0, 2): "L", (-1, 2): "l",
        (-3, 3): "l", (3, 3): "l", (0, 3): "l",
        (-3, -1): "L", (3, -1): "L", (-4, -1): "l", (4, -1): "l",
    }
    col = {"L": C["leaf"], "l": C["leafDark"]}
    for (dx, dy), k in star.items():
        g.put(cx + dx - (1 if dx <= 0 else 0) + (0 if dx <= 0 else 0), top + dy, col[k])
    # ink outline around the star so it reads on teal and on red
    cells = {(cx + dx - (1 if dx <= 0 else 0), top + dy) for (dx, dy) in star}
    cells |= {(x, y) for y in range(top - 3, top) for x in (cx - 1, cx)}
    for (x, y) in list(cells):
        for (ex, ey) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + ex, y + ey)
            if q not in cells and not _in_face(q):
                g.put(*q, C["ink"])
    return cells


_FACE = set()


def _in_face(q):
    return q in _FACE and edge_dist(_FACE, *q) > 1


def neuron(g, x, y, big=False):
    if big:   # the answer: 6x6, fully lit
        for i in range(1, 5):
            for p in ((x + i, y), (x + i, y + 5), (x, y + i), (x + 5, y + i)):
                g.put(*p, C["ink"])
        g.rect(x + 1, y + 1, 4, 4, C["glow"])
        g.rect(x + 1, y + 1, 2, 2, C["glowLight"]); g.put(x + 1, y + 1, C["white"])
        g.put(x + 4, y + 4, C["tomatoOrange"])
        return
    for (i, j) in ((1, 0), (2, 0), (0, 1), (3, 1), (0, 2), (3, 2), (1, 3), (2, 3)):
        g.put(x + i, y + j, C["ink"])
    g.put(x + 1, y + 1, C["glowLight"]); g.put(x + 2, y + 1, C["glow"])
    g.put(x + 1, y + 2, C["glow"]); g.put(x + 2, y + 2, C["tomatoOrange"])


NETS = {
    "221": ([(6, 14), (6, 21)], [(13, 13), (13, 22)], (20, 16)),
    "341": ([(6, 12), (6, 17), (6, 22)], [(13, 11), (13, 15), (13, 19), (13, 23)], (20, 16)),
}


def tomato_icon(net="221", mode="light"):
    dark = mode == "dark"
    bg_top, bg_bot = (C["ink"], C["night"]) if dark else (C["teal"], C["tealDark"])
    g = Grid(bg_top)
    background(g, bg_top, bg_bot, split=24)
    m = tomato_mask()
    _FACE.clear(); _FACE.update(m)
    top = min(y for _, y in m)
    for (x, y) in m:
        d = edge_dist(m, x, y)
        if d == 1:
            col = C["ink"]
        elif d <= 3:                       # thick skin
            col = C["tomatoRedShade"] if (x >= 24 or y >= 27) else C["tomatoRed"]
        elif d == 4:                       # pale flesh wall: says "cut open"
            col = C["coral"]
        else:                              # juicy inside, where the brain lives
            col = C["tomatoRed"]
        g.put(x, y, col)
    for (x, y) in ((5, 13), (5, 14), (6, 12), (7, 11)):     # skin shine
        if (x, y) in m and edge_dist(m, x, y) in (2, 3):
            g.put(x, y, C["white"])
    ins, hid, (ox, oy) = NETS[net]
    link = C["glowLight"]
    for a_ in ins:
        for b_ in hid:
            g.line(a_[0] + 3, a_[1] + 1, b_[0], b_[1] + 1, link)
    for b_ in hid:
        g.line(b_[0] + 3, b_[1] + 1, ox, oy + 2, link)
    for p in ins + hid:
        neuron(g, *p)
    neuron(g, ox, oy, big=True)
    fg = set(m) | calyx(g, top)
    for (x, y) in ((4, 5), (27, 4), (28, 28), (3, 28)):
        g.put(x, y, C["glowLight"] if dark else C["tealLight"])
    return g, fg


# hand-picked greys for the tinted icon: tomato light, network dark (spec 014)
TINT = {"ink": 24, "tomatoRed": 225, "tomatoRedShade": 190, "coral": 255, "white": 255,
        "glowLight": 70, "glow": 40, "tomatoOrange": 60, "leaf": 200, "leafDark": 150}


def tinted(g, fg):
    rev = {v: k for k, v in C.items()}
    img = Image.new("RGB", (N, N), (0, 0, 0))
    for (x, y) in fg:
        v = TINT.get(rev.get(g.get(x, y)[:3]), 128)
        img.putpixel((x, y), (v, v, v))
    return img.resize((N * SCALE, N * SCALE), Image.NEAREST)


def tomato_half(mode="light"):
    """Sketch 3: the top of the tomato lifted like a lid, the brain glowing on the cut face."""
    g, fg = tomato_icon("221", mode)
    # cut line across: a dark gap at the calyx row lifts the lid
    top = min(y for _, y in tomato_mask())
    for x in range(N):
        for y in (top + 3,):
            if (x, y) in fg:
                g.put(x, y, C["ink"])
    return g, fg


def save(g, path):
    g.image().resize((N * SCALE, N * SCALE), Image.NEAREST).convert("RGB").save(path)


def previews(names):
    tile = 60
    sheet = Image.new("RGB", (len(names) * (tile + 20) + 20, tile + 40), C["cream"])
    from PIL import ImageDraw
    for i, n in enumerate(names):
        im = Image.open(os.path.join(OUT, n)).convert("RGB").resize((tile, tile), Image.LANCZOS)
        mask = Image.new("L", (tile, tile), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, tile - 1, tile - 1], radius=13, fill=255)
        sheet.paste(im, (20 + i * (tile + 20), 20), mask)
    return sheet

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sk = [tomato_icon("221")[0], tomato_icon("341")[0], tomato_icon("221", "dark")[0]]
    for i, g in enumerate(sk, 1):
        save(g, os.path.join(OUT, f"sketch-{i}.png"))
    previews([f"sketch-{i}.png" for i in (1, 2, 3)]).save(os.path.join(OUT, "previews.png"))
    print("sketches ok")
    # chosen: sketch 1 (2-2-1). Design only writes design/icon/; the Dev copies the 3 finals.
    g, fg = tomato_icon("221")
    save(g, os.path.join(OUT, "AppIcon.png"))
    gd, fgd = tomato_icon("221", "dark")
    save(gd, os.path.join(OUT, "AppIcon-Dark.png"))
    tinted(gd, fgd).save(os.path.join(OUT, "AppIcon-Tinted.png"))
    previews(["AppIcon.png", "AppIcon-Dark.png", "AppIcon-Tinted.png"]).save(os.path.join(OUT, "final-preview-60.png"))
    print("icon ok")
