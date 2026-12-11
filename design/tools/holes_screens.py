"""Spec 011 references: tomatoes with holes, 3-input brain, Good / Bad words.

Writes design/screens/10-holes-*.png. Called from build_assets.main(); reuses its helpers.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFont

import art
import build_assets as B
from build_assets import C, W, H, EXPORT, ROUNDED, ROUNDED_REG, Art

HOLES_LIMIT = 1 / 3


def tomato_sprite(r, holes=0.0):
    """Mirror of PixelArt.tomato(redness:holes:)."""
    base = B.tomato_name(r)
    if holes < HOLES_LIMIT:
        return base
    return base + ("Few" if holes < 2 / 3 else "Many")


def is_good(r, s, h):
    return r + s > 1.0 and h < HOLES_LIMIT


class Net3:
    """3-4-1 sigmoid net (Python mirror, illustrative weights for the reference)."""

    def __init__(self, seed=11):
        g = random.Random(seed)
        self.w1 = [[g.uniform(-1, 1) for _ in range(4)] for _ in range(3)]
        self.b1 = [g.uniform(-1, 1) for _ in range(4)]
        self.w2 = [g.uniform(-1, 1) for _ in range(4)]
        self.b2 = g.uniform(-1, 1)

    def forward(self, x):
        h = [B._sig(sum(x[i] * self.w1[i][j] for i in range(3)) + self.b1[j]) for j in range(4)]
        return h, B._sig(sum(h[j] * self.w2[j] for j in range(4)) + self.b2)

    def step(self, data, lr):
        n = len(data)
        g1 = [[0.0] * 4 for _ in range(3)]; gb1 = [0.0] * 4; g2 = [0.0] * 4; gb2 = 0.0
        for x, t in data:
            h, o = self.forward(x)
            do = 2 * (o - t) / n * o * (1 - o)
            gb2 += do
            for j in range(4):
                g2[j] += do * h[j]
                dh = do * self.w2[j] * h[j] * (1 - h[j])
                gb1[j] += dh
                for i in range(3):
                    g1[i][j] += dh * x[i]
        for j in range(4):
            self.w2[j] -= lr * g2[j]; self.b1[j] -= lr * gb1[j]
            for i in range(3):
                self.w1[i][j] -= lr * g1[i][j]
        self.b2 -= lr * gb2


# first six teaching slots G H G C G H (ids 0-2 = spec values, rest illustrative)
TAUGHT = [(0.652, 0.687, 0.152), (0.970, 0.902, 0.752), (0.508, 0.689, 0.125),
          (0.300, 0.250, 0.050), (0.850, 0.700, 0.100), (0.800, 0.750, 0.500)]
EXAM = [(100, 0.90, 0.85, 0.00), (101, 0.85, 0.80, 0.85), (102, 0.90, 0.25, 0.10),
        (103, 0.20, 0.20, 0.00), (104, 0.75, 0.60, 0.15), (105, 0.80, 0.90, 0.70)]
UNVARIED_WRONG = {101, 102, 105}   # spec 011: Unvaried Wally scores 3 of 6


def trained_net():
    data = [((r, s, h), 1.0 if is_good(r, s, h) else 0.0) for r, s, h in TAUGHT]
    net = Net3()
    for _ in range(300):
        net.step(data, 2.0)
    for _ in range(2000):   # make sure the illustration agrees with every example
        if all((net.forward(x)[1] >= 0.5) == (t >= 0.5) for x, t in data):
            break
        net.step(data, 2.0)
    return net, data


def sheet():
    """10-holes-sprites.png: the nine tomatoes at Teach / card / mini scales + holesIcon."""
    s = 8
    cols, rows = ["Red", "Orange", "Green"], ["", "Few", "Many"]
    a = Art(3 * 16 + 2 + 3 * 16 + 4, 3 * 15 + 12, bg=C["cream"])
    for j, v in enumerate(rows):
        for i, c in enumerate(cols):
            a.sprite(art.SPRITES[f"tomato{c}{v}"], 2 + i * 15, 10 + j * 15)
            g = art.SPRITES[f"tomato{c}{v}"]
            a.sprite(g, 52 + i * 15, 10 + j * 15)
    path = os.path.join(B.OUT_SCREENS, "10-holes-sprites.png")
    a.export(path, s)
    img = Image.open(path).convert("RGBA")
    # right block in greyscale: holes must read without colour
    box = (52 * s, 0, img.width, img.height)
    img.paste(img.crop(box).convert("LA").convert("RGBA"), box[:2])
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, 40)
    d.text((2 * s, 2 * s), "holes 0 / 1-2 / many", fill=C["ink"], font=f)
    d.text((52 * s, 2 * s), "no colour", fill=C["ink"], font=f)
    icon = Image.new("RGBA", (7, 7)); px = icon.load()
    for y, r in enumerate(art.SPRITES["holesIcon"]):
        for x, ch in enumerate(r):
            if ch != ".":
                px[x, y] = B.rgb(art.KEY[ch]) + (255,)
    big = icon.resize((7 * s, 7 * s), Image.NEAREST)
    img.alpha_composite(big, (img.width - 9 * s, img.height - 9 * s))
    img.save(path)


def teach():
    a = Art(W, H, bg=C["cream"])
    gy = 64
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
    sc = 3   # a beautiful big red tomato... full of holes: bad
    a.sprite(art.SPRITES["tomatoRedMany"], (W - 12 * sc) // 2, gy - 7 - 12 * sc + sc, scale=sc)
    for i in range(12):
        x = (W - (12 * 6 - 2)) // 2 + i * 6
        a.rect(x, 74, 4, 4, C["ink"])
        a.rect(x + 1, 75, 2, 2, C["teal"] if i < 5 else C["paper"])
    for k, (label, spr, peek) in enumerate((("GOOD", "basket", ["tomatoRed", "tomatoRed", "tomatoRed"]),
                                           ("BAD", "crate", ["tomatoGreen", "tomatoRedMany", "tomatoOrangeFew"]))):
        px, py, pw, ph = 6 + k * 48, 96, 45, 46
        a.panel(px, py, pw, ph, C["paper"], C["sand"])
        sp = art.SPRITES[spr]
        sx = px + (pw - len(sp[0]) * 2) // 2
        a.sprite(sp, sx, py + 6, scale=2)
        for j, n in enumerate(peek):
            a.sprite(art.SPRITES[n], sx + 1 + j * 8, py + 1)
        a.text(label, px + (pw - B.text_width(label)) // 2, py + ph - 14, C["ink"])
    B.pbutton(a, 6, B.BTN_Y, 30, "secondary", True, "UNDO")
    B.pbutton(a, 39, B.BTN_Y, 60, "primary", False, "TRAIN WALLY")
    B.dialogue_bar(a, "wallyThinking")
    path = os.path.join(B.OUT_SCREENS, "10-holes-teach.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    B.bar_text(img, "Good or bad?")
    d = ImageDraw.Draw(img)
    B.centered(d, "5 of 12 tomatoes sorted", 80, ImageFont.truetype(ROUNDED, 42), C["ink"])
    img.save(path)


def train():
    net, data = trained_net()
    selected = 1   # the beautiful holey one: output stays dark
    agree = [(net.forward(x)[1] >= 0.5) == (t >= 0.5) for x, t in data]
    a = Art(W, H, bg=C["cream"])
    B.top_band(a)
    px, py, pw, ph = 6, B.TOP_Y + 1, 93, 59
    a.panel(px, py, pw, ph, C["night"], C["night"])
    ins = [(px + 20, py + 9 + 14 * i) for i in range(3)]          # 6 px (24 pt) between inputs
    hid = [(px + 47, py + 7 + 11 * j) for j in range(4)]          # 3 px (12 pt) between hidden
    out = [(px + 74, py + 24)]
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
    # holesIcon sits left of the "holes" word, never on top of the neuron (the neuron keeps its on/off look)
    tw = B.art_w("holes", 32)
    a.sprite(art.SPRITES["holesIcon"], int(ins[2][0] - 1 - tw) - 9, ins[2][1] + 1)
    ly, lx, leg = py + 53, px + 3, []
    a.line(lx, ly, lx + 7, ly, C["tealLight"], thick=2); leg.append(("good", lx + 9))
    lx += 9 + int(B.art_w("good", 32)) + 4
    a.line(lx, ly, lx + 7, ly, C["coral"], dashed=True, thick=2); leg.append(("bad", lx + 9))
    lx += 9 + int(B.art_w("bad", 32)) + 4
    a.line(lx, ly + 1, lx + 3, ly + 1, C["stone"]); a.line(lx + 5, ly - 1, lx + 9, ly - 1, C["tealLight"], thick=3)
    leg.append(("stronger", lx + 11))
    B.help_button(a, px + pw - 13, py + ph - 14)

    ry, cw, gap, chh = py + ph + 5, 14, 2, 26
    x0c = (W - (6 * cw + 5 * gap)) // 2
    for i, ((r, s_, hl), t) in enumerate(data):
        cx = x0c + i * (cw + gap)
        lift = 1 if i == selected else 0
        if lift:
            a.panel(cx, ry - 1, cw, chh + 1, C["tealLight"], C["teal"])
        else:
            a.panel(cx, ry, cw, chh, C["paper"], C["sand"])
        a.sprite(art.SPRITES[tomato_sprite(r, hl)], cx + 1, ry + 1 - lift)
        a.sprite(art.SPRITES["markYes" if agree[i] else "markNo"], cx + 2, ry + 14 - lift)
    oy = ry + chh + 4
    oh = B.BTN_Y - 4 - oy
    a.panel(6, oy, 93, oh, C["paper"], C["sand"])
    a.text("OOPS", 9, oy + 5, C["ink"])
    a.panel(33, oy + 3, 40, 11, C["cream"], C["cream"])
    for i in range(6):
        a.rect(35 + i * 6, oy + 5, 5, 6, C["sand"])
    B.help_button(a, 86, oy + 3)
    base = oy + oh - 5
    a.line(9, base, 95, base, C["sand"])
    pts = [(9 + int(k / 30 * 85), oy + 22 + int((1 - min(1, math.exp(-k / 6))) * (base - 2 - oy - 22)))
           for k in range(31)]
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        a.line(x1, y1, x2, y2, C["coral"], thick=2)
    B.pbutton(a, 6, B.BTN_Y, 40, "primary", True, "TRAIN")
    B.pbutton(a, 49, B.BTN_Y, 50, "secondary", True, "TEST WALLY")
    B.dialogue_bar(a, "wallyHappy")
    path = os.path.join(B.OUT_SCREENS, "10-holes-train.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    B.bar_text(img, "I agree with all your examples now!")
    d = ImageDraw.Draw(img)
    fl = ImageFont.truetype(ROUNDED, 34)
    for cx, txt in ((px + 22, "What Wally sees"), (px + 51, "Thinking"), (px + 78, "Answer")):
        d.text((cx * EXPORT - d.textlength(txt, font=fl) / 2, (py + 1.6) * EXPORT), txt, fill=C["cream"], font=fl)
    fs = ImageFont.truetype(ROUNDED, 32)
    for txt, p in zip(("red", "size", "holes"), ins):   # right-aligned against the input neurons
        d.text(((p[0] - 1) * EXPORT - d.textlength(txt, font=fs), (p[1] + 1) * EXPORT), txt, fill=C["cream"], font=fs)
    d.text(((px + 83) * EXPORT, (py + 25) * EXPORT), "good?", fill=C["cream"], font=fs)
    for txt, x in leg:
        d.text((x * EXPORT, (ly - 2) * EXPORT), txt, fill=C["cream"], font=fs)
    d.text((75 * EXPORT, (oy + 4.5) * EXPORT), "2%", fill=C["ink"], font=ImageFont.truetype(ROUNDED, 36))
    d.text((9 * EXPORT, (oy + 15.5) * EXPORT), "Oops = how wrong Wally is", fill=C["dusk"],
           font=ImageFont.truetype(ROUNDED_REG, 34))
    st = "Steps: 300"
    d.text((96 * EXPORT - d.textlength(st, font=fs), (oy + 15.8) * EXPORT), st, fill=C["ink"], font=fs)
    img.save(path)


def test():
    a = Art(W, H, bg=C["cream"])
    B.top_band(a)
    cw, ch, gap, x0, y0 = 29, 37, 3, 6, B.TOP_Y + 1
    cards = []
    for i, (tid, r, s_, hl) in enumerate(EXAM):
        cx, cy = x0 + (i % 3) * (cw + gap), y0 + (i // 3) * (ch + gap)
        a.panel(cx, cy, cw, ch, C["paper"], C["sand"])
        a.rect(cx + 2, cy + 21, cw - 4, 1, C["sand"])
        a.sprite(art.SPRITES["markYes"], cx + cw - 11, cy + 24)
        cards.append((cx, cy, cw, (r, s_, hl), is_good(r, s_, hl), "big"))
    cw2, ch2, gap2, my = 14, 33, 2, 112
    x02 = (W - (6 * cw2 + 5 * gap2)) // 2
    for i, (tid, r, s_, hl) in enumerate(EXAM):
        cx = x02 + i * (cw2 + gap2)
        ok = tid not in UNVARIED_WRONG
        a.panel(cx, my, cw2, ch2, C["paper"], C["sand"])
        a.sprite(art.SPRITES["markYes" if ok else "markNo"], cx + 2, my + 21)
        says = is_good(r, s_, hl) == ok
        cards.append((cx, my, cw2, (r, s_, hl), says, "mini"))
    B.pbutton(a, 30, B.BTN_Y, 45, "primary", label="NEXT")
    B.dialogue_bar(a, "wallyThinking")
    path = os.path.join(B.OUT_SCREENS, "10-holes-test.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    B.bar_text(img, "This Wally never saw a tomato with holes. Now it calls holey ones good!")
    d = ImageDraw.Draw(img)
    fh, fc, fm = (ImageFont.truetype(ROUNDED, 44), ImageFont.truetype(ROUNDED_REG, 36),
                  ImageFont.truetype(ROUNDED, 28))
    conf = [97, 93, 88, 98, 91, 94]   # illustrative
    for k, (cx, cy, cw_, (r, s_, hl), says, kind) in enumerate(cards):
        big = kind == "big"
        ppx = ((4, 5, 6) if big else (2, 3, 3))[B.size_bucket(s_)] * B.PX_PER_PT
        B.paste_sprite(img, tomato_sprite(r, hl), (cx + cw_ / 2) * EXPORT - 6 * ppx,
                       (cy + (20 if big else 14)) * EXPORT - 12 * ppx, ppx)
        if big:
            d.text(((cx + 3) * EXPORT, (cy + 22.5) * EXPORT), "Good" if says else "Bad", fill=C["ink"], font=fh)
            d.text(((cx + 3) * EXPORT, (cy + 28.5) * EXPORT), f"{conf[k]}% sure", fill=C["dusk"], font=fc)
        else:
            B.centered(d, "Good" if says else "Bad", cy + 15, fm, C["ink"], cx, cw_)
    B.centered(d, "Wally got 6 of 6 right", y0 + 2 * ch + gap + 3.5, fh, C["ink"])
    B.centered(d, "Unvaried Wally got 3 of 6 right", y0 + 2 * ch + gap + 10, ImageFont.truetype(ROUNDED, 38), C["dusk"])
    img.save(path)


def build_all():
    sheet(); teach(); train(); test()
    print("holes refs ok")
