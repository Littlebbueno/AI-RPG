"""App icon (spec 009): 3 sketches + the chosen icon in standard / dark / tinted.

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


def apple_mask(cx=16, cy=18.5, rx=11.6, ry=10.6):
    """Chunky apple silhouette: wide ellipse, notch on top for the stem, small dent at the bottom."""
    m = set()
    for y in range(N):
        for x in range(N):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            # shoulders: widen the upper half a little
            if dy < 0:
                dx *= 0.96
            if dx * dx + dy * dy <= 1:
                m.add((x, y))
    top = min(y for _, y in m)
    for x in (15, 16):           # stem notch
        m.discard((x, top)); m.discard((x, top + 1))
    for x in (14, 17):
        m.discard((x, top))
    bot = max(y for _, y in m)
    m.discard((15, bot)); m.discard((16, bot))
    return m


def outline(g, mask, col):
    for (x, y) in mask:
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in mask:
                g.put(x, y, col)
                break


def edge_dist(mask, x, y):
    """How many steps inside the silhouette a pixel is (1 = on the edge)."""
    for d in range(1, 6):
        for (dx, dy) in ((d, 0), (-d, 0), (0, d), (0, -d)):
            if (x + dx, y + dy) not in mask:
                return d
    return 6


def node(g, x, y, core, lit):
    """2 x 2 neuron with a 1-px halo cross: reads as a glowing dot even at 60 px."""
    g.rect(x, y, 2, 2, core)
    g.put(x, y, lit)
    for (hx, hy) in ((x - 1, y), (x - 1, y + 1), (x + 2, y), (x + 2, y + 1),
                     (x, y - 1), (x + 1, y - 1), (x, y + 2), (x + 1, y + 2)):
        pass


def stem_leaf(g, top, dark=False):
    g.rect(15, top - 3, 2, 4, C["woodDark"]); g.put(16, top - 3, C["wood"]); g.put(16, top - 2, C["wood"])
    leaf = [(17, top - 3), (18, top - 4), (19, top - 4), (20, top - 4), (21, top - 5), (18, top - 3),
            (19, top - 3), (20, top - 3), (19, top - 2)]
    for (x, y) in leaf:
        g.put(x, y, C["leaf"])
    for (x, y) in ((22, top - 5), (21, top - 4), (20, top - 2), (18, top - 2), (17, top - 2)):
        g.put(x, y, C["leafDark"])
    g.put(19, top - 4, C["appleGreen"]); g.put(20, top - 4, C["appleGreen"])


# ------------------------------------------------------------------ sketch 1: cut apple, net for seeds
def sketch1(mode="light"):
    bg_top, bg_bot = {"light": (C["teal"], C["tealDark"]), "dark": (C["ink"], C["night"])}[mode]
    g = Grid(bg_top)
    background(g, bg_top, bg_bot, split=22)
    m = apple_mask()
    top = min(y for _, y in m)
    for (x, y) in m:
        d = edge_dist(m, x, y)
        if d == 1:
            col = C["ink"]
        elif d == 2:
            col = C["appleRed"] if x < 21 else C["appleRedShade"]
        else:
            col = C["cream"] if d > 3 else C["paper"]
        g.put(x, y, col)
    # soft core almond
    for (x, y) in m:
        dx, dy = (x + 0.5 - 16) / 5.2, (y + 0.5 - 19) / 6.6
        if dx * dx + dy * dy <= 1 and edge_dist(m, x, y) > 3:
            g.put(x, y, C["paper"])
    # the "seeds": a tiny 2-3-1 network, links in tealDark, nodes glowing
    ins, hid, out = [(11, 16), (11, 21)], [(15, 13), (15, 18), (15, 23)], [(19, 18)]
    cen = lambda p: (p[0], p[1])
    for a in ins:
        for b in hid:
            g.line(a[0] + 1, a[1], b[0], b[1], C["tealDark"])
    for b in hid:
        g.line(b[0] + 1, b[1], out[0][0], out[0][1], C["tealDark"])
    for (x, y) in ins + hid + out:
        g.rect(x, y, 2, 2, C["glow"]); g.put(x, y, C["glowLight"])
        g.put(x + 1, y + 1, C["appleOrangeShade"])
    for (x, y) in out:
        g.rect(x - 1, y - 1, 4, 4, C["glow"]); g.rect(x, y, 2, 2, C["glowLight"])
    # skin highlight
    for (x, y) in ((8, 14), (8, 15), (9, 13)):
        if (x, y) in m and edge_dist(m, x, y) == 2:
            g.put(x, y, C["coral"])
    stem_leaf(g, top)
    if mode == "light":
        for (x, y) in ((4, 5), (27, 8), (5, 26)):
            g.put(x, y, C["tealLight"])
    else:
        for (x, y) in ((4, 5), (27, 8), (5, 26)):
            g.put(x, y, C["glowLight"])
    return g


# ------------------------------------------------------------------ sketch 2: 3-column net -> apple
def sketch2(mode="light"):
    bg_top, bg_bot = {"light": (C["dusk"], C["night"]), "dark": (C["ink"], C["night"])}[mode]
    g = Grid(bg_top)
    background(g, bg_top, bg_bot, split=16)
    ins = [(4, 10), (4, 20)]
    hid = [(12, 6), (12, 13), (12, 20), (12, 26)][:3]
    hid = [(12, 7), (12, 15), (12, 23)]
    apple_c = (24, 15)
    for a in ins:
        for b in hid:
            g.line(a[0] + 1, a[1] + 1, b[0], b[1] + 1, C["teal"])
    for b in hid:
        g.line(b[0] + 1, b[1] + 1, apple_c[0] - 3, apple_c[1] + 1, C["tealLight"])
        g.line(b[0] + 1, b[1], apple_c[0] - 3, apple_c[1], C["tealLight"])
    for (x, y) in ins + hid:
        g.rect(x - 1, y, 4, 2, C["ink"]); g.rect(x, y - 1, 2, 4, C["ink"])
        g.rect(x, y, 2, 2, C["glow"]); g.put(x, y, C["glowLight"])
    # the answer: a chunky red apple
    am = set()
    for y in range(N):
        for x in range(N):
            dx, dy = (x + 0.5 - 24.5) / 5.6, (y + 0.5 - 16.5) / 5.2
            if dx * dx + dy * dy <= 1:
                am.add((x, y))
    am.discard((24, 11)); am.discard((25, 11))
    for (x, y) in am:
        d = edge_dist(am, x, y)
        g.put(x, y, C["ink"] if d == 1 else (C["appleRed"] if x < 27 else C["appleRedShade"]))
    g.put(21, 14, C["white"]); g.put(21, 15, C["coral"]); g.put(22, 13, C["coral"])
    g.rect(24, 9, 2, 3, C["woodDark"]); g.put(26, 9, C["leaf"]); g.put(27, 8, C["leaf"]); g.put(27, 9, C["leafDark"])
    for (x, y) in ((28, 4), (19, 27), (6, 29)):
        g.put(x, y, C["glowLight"])
    return g


# ------------------------------------------------------------------ sketch 3: circuit-brain apple + antenna
def sketch3(mode="light"):
    bg_top, bg_bot = {"light": (C["lavender"], C["dusk"]), "dark": (C["ink"], C["night"])}[mode]
    g = Grid(bg_top)
    background(g, bg_top, bg_bot, split=24)
    m = apple_mask(cy=19.5, rx=11.2, ry=10.2)
    top = min(y for _, y in m)
    for (x, y) in m:
        d = edge_dist(m, x, y)
        g.put(x, y, C["ink"] if d == 1 else (C["appleRed"] if x < 20 else C["appleRedShade"]))
    # brain fold: a centre groove + circuit traces with pads
    for y in range(top + 3, 29):
        if (16, y) in m and edge_dist(m, 16, y) > 1:
            g.put(16, y, C["appleRedShade"])
    traces = [((8, 15), (12, 15), (12, 19), (14, 19)), ((9, 23), (13, 23), (13, 26)),
              ((23, 14), (20, 14), (20, 18), (18, 18)), ((24, 22), (19, 22), (19, 25))]
    for t in traces:
        for a, b in zip(t, t[1:]):
            g.line(a[0], a[1], b[0], b[1], C["coral"])
        for (x, y) in (t[0], t[-1]):
            g.rect(x, y, 2, 2, C["glow"]); g.put(x, y, C["glowLight"])
    g.put(9, 13, C["white"]); g.put(10, 12, C["coral"]); g.put(8, 14, C["coral"])
    # Pip's antenna instead of a stem: short post + glowing bulb
    g.rect(15, top - 2, 2, 3, C["ink"])
    g.rect(14, top - 6, 4, 4, C["ink"]); g.rect(14, top - 5, 4, 2, C["glow"]); g.rect(15, top - 6, 2, 4, C["glow"])
    g.put(15, top - 5, C["glowLight"])
    g.rect(13, top - 5, 1, 2, C["ink"]); g.rect(18, top - 5, 1, 2, C["ink"])
    g.put(15, top - 7, C["ink"]); g.put(16, top - 7, C["ink"])
    g.put(14, top - 6, C["ink"]); g.put(17, top - 6, C["ink"])
    g.put(14, top - 3, C["ink"]); g.put(17, top - 3, C["ink"])
    return g


# ------------------------------------------------------------------ final: sketch 1, refined
def final_mask():
    """Cut-apple silhouette: two shoulders (the notch for the stem comes free) and a tapered base."""
    m = set()
    for y in range(N):
        for x in range(N):
            px, py = x + 0.5, y + 0.5
            if ((px - 11.6) ** 2 + (py - 16) ** 2 <= 9.2 ** 2 or (px - 20.4) ** 2 + (py - 16) ** 2 <= 9.2 ** 2
                    or ((px - 16) / 10.6) ** 2 + ((py - 20) / 9) ** 2 <= 1):
                m.add((x, y))
    return m


FINAL_NET = ([(7, 12), (7, 18)], [(14, 11), (14, 21)], [(21, 13)])   # 2-2-1, top-left of each node


def final(mode="light"):
    """mode: light (standard) | dark."""
    dark = mode == "dark"
    bg_top, bg_bot = (C["ink"], C["night"]) if dark else (C["teal"], C["tealDark"])
    g = Grid(bg_top)
    background(g, bg_top, bg_bot, split=23)
    m = final_mask()
    _FG.clear(); _FG.update(m)
    top = min(y for _, y in m)
    for (x, y) in m:
        d = edge_dist(m, x, y)
        if d == 1:
            col = C["ink"]
        elif d == 2:
            col = C["appleRedShade"] if x >= 22 or y >= 26 else C["appleRed"]
        elif d == 3:
            col = C["paper"]
        else:
            col = C["cream"]
        g.put(x, y, col)
    for (x, y) in ((6, 12), (6, 13), (7, 11), (8, 10)):          # skin shine
        if (x, y) in m and edge_dist(m, x, y) == 2:
            g.put(x, y, C["coral"])
    ins, hid, out = FINAL_NET
    link = C["tealDark"]
    mid = lambda p, side: (p[0] + (3 if side else 0), p[1] + 1)
    for a_ in ins:
        for b_ in hid:
            g.line(*mid(a_, 1), *mid(b_, 0), link)
    ox, oy = out[0]
    for b_ in hid:
        g.line(*mid(b_, 1), ox, oy + 2, link)
    for (x, y) in ins + hid:                       # 4x4 neuron: ink ring, glowing core
        for (i, j) in ((1, 0), (2, 0), (0, 1), (3, 1), (0, 2), (3, 2), (1, 3), (2, 3)):
            g.put(x + i, y + j, C["ink"])
        g.put(x + 1, y + 1, C["glowLight"]); g.put(x + 2, y + 1, C["glow"])
        g.put(x + 1, y + 2, C["glow"]); g.put(x + 2, y + 2, C["appleOrange"])
    # the answer neuron: bigger, fully lit (6x6, ink ring)
    for i in range(1, 5):
        g.put(ox + i, oy, C["ink"]); g.put(ox + i, oy + 5, C["ink"])
        g.put(ox, oy + i, C["ink"]); g.put(ox + 5, oy + i, C["ink"])
    g.rect(ox + 1, oy + 1, 4, 4, C["glow"])
    g.rect(ox + 1, oy + 1, 2, 2, C["glowLight"]); g.put(ox + 1, oy + 1, C["white"])
    g.put(ox + 4, oy + 4, C["appleOrange"])
    stem_leaf(g, top + 1)
    for (x, y) in stem_cells(top + 1):
        _FG.add((x, y))
    for (x, y) in ((4, 5), (27, 4), (28, 27), (3, 27)):
        g.put(x, y, C["glowLight"] if dark else C["tealLight"])
    return g


def stem_cells(top):
    probe = Grid((1, 2, 3))
    stem_leaf(probe, top)
    return [(x, y) for y in range(N) for x in range(N) if probe.get(x, y) != (1, 2, 3)]


def save(g, path):
    g.image().resize((N * SCALE, N * SCALE), Image.NEAREST).save(path)


def flat_rgb(path):
    """Opaque RGB copy (the standard icon must have no alpha channel)."""
    Image.open(path).convert("RGB").save(path)


TINT = {"ink": 40, "appleRed": 235, "appleRedShade": 200, "coral": 255, "paper": 110, "cream": 90,
        "tealDark": 230, "glow": 255, "glowLight": 255, "white": 255, "appleOrange": 210,
        "woodDark": 170, "wood": 200, "leaf": 235, "leafDark": 190, "appleGreen": 255}


def tinted(g_dark):
    """Greyscale on transparent so iOS can tint it. Hand-picked greys, not plain luminance:
    the flesh goes dark and the skin, links and neurons go light, so the network still reads."""
    rev = {v: k for k, v in C.items()}
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    for (x, y) in _FG:
        name = rev.get(g_dark.get(x, y)[:3])
        v = TINT.get(name, 128)
        img.putpixel((x, y), (v, v, v, 255))
    return img


_FG = set()


def inside_drawing(g, x, y):
    return (x, y) in _FG


def previews(names):
    tile = 60
    sheet = Image.new("RGB", (len(names) * (tile + 20) + 20, tile + 40), C["cream"])
    for i, n in enumerate(names):
        im = Image.open(os.path.join(OUT, n)).convert("RGBA").resize((tile, tile), Image.LANCZOS)
        mask = Image.new("L", (tile, tile), 0)
        from PIL import ImageDraw
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, tile - 1, tile - 1], radius=13, fill=255)
        sheet.paste(im, (20 + i * (tile + 20), 20), mask)
    return sheet


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i, fn in enumerate((sketch1, sketch2, sketch3), 1):
        save(fn("light"), os.path.join(OUT, f"sketch-{i}.png"))
        flat_rgb(os.path.join(OUT, f"sketch-{i}.png"))
    previews([f"sketch-{i}.png" for i in (1, 2, 3)]).save(os.path.join(OUT, "previews.png"))
    print("sketches ok")
    # Design only writes design/icon/; the Dev copies the 3 finals into AppIcon.appiconset.
    std = os.path.join(OUT, "AppIcon.png")
    save(final("light"), std); flat_rgb(std)
    gd = final("dark")
    save(gd, os.path.join(OUT, "AppIcon-Dark.png"))
    tinted(gd).resize((N * SCALE, N * SCALE), Image.NEAREST).save(os.path.join(OUT, "AppIcon-Tinted.png"))
    previews(["AppIcon.png", "AppIcon-Dark.png", "AppIcon-Tinted.png"]).save(os.path.join(OUT, "final-preview-60.png"))
    print("icon ok")
