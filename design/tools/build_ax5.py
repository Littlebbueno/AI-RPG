"""Spec 016 references: every scene at the largest Dynamic Type size (AX5) on iPhone SE (375 x 667 pt).

Run from the repo root:  python3 -I design/tools/build_ax5.py
Writes design/screens/12-ax5-<scene>.png: [round 5 default capture] [AX5 top] [AX5 scrolled to end].

Units: points, exported at 3x. AX5 text sizes (Apple Dynamic Type table, accessibility XXXL):
headline 53 bold, body 53, callout 51, caption 43, caption2 40. Pixel text uses
PixelScale x min(Dynamic Type factor, PIXEL_TEXT_MAX_SCALE).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import art  # noqa: E402
import build_assets as B  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

C, S = B.C, 3                      # colours, export px per pt
SW, SH, STATUS = 375, 667, 20      # iPhone SE 3rd gen, status bar
M = 16                             # screen margin at AX sizes (Spacing.m)
CW = SW - 2 * M                    # content width 343

# ---- spec 016 tokens (Design's choice)
PIXEL_TEXT_MAX_SCALE = 1.5         # button 2 -> 3, text 4 -> 6: whole pixels, so the pixel font stays crisp
PIP_SCALE_AX_PHONE = 4             # Pip 64 x 84 pt beside the bubble
BUBBLE_MAX_FRACTION = 0.42         # bubble at most 42 % of the screen (spec cap 45 %): 3 whole lines at AX5, the rest scrolls
BUTTON_PT = B.BUTTON_PT * PIXEL_TEXT_MAX_SCALE
TEXT_PT = 4 * PIXEL_TEXT_MAX_SCALE
AX5 = {"headline": (53, True), "body": (53, False), "callout": (51, False), "caption": (43, True),
       "caption2": (40, True), "number": (53, True)}
SCREENSHOTS = os.path.join(os.path.dirname(os.path.dirname(HERE)), "..", "screenshots", "round5")


def font(style):
    size, bold = AX5[style]
    return ImageFont.truetype(B.ROUNDED if bold else B.ROUNDED_REG, size * S), size


class Canvas:
    def __init__(self, h, bg="cream"):
        self.img = Image.new("RGBA", (SW * S, int(h * S)), C[bg] + (255,))
        self.d = ImageDraw.Draw(self.img)
        self.h = h

    def rect(self, x, y, w, h, col):
        if w > 0 and h > 0:
            self.d.rectangle([round(x * S), round(y * S), round((x + w) * S) - 1, round((y + h) * S) - 1], fill=C[col])

    def panel(self, x, y, w, h, fill, shade, border="ink", b=4):
        self.rect(x + b, y, w - 2 * b, h, border)
        self.rect(x, y + b, w, h - 2 * b, border)
        self.rect(x + b, y + b, w - 2 * b, h - 2 * b, fill)
        self.rect(x + b, y + h - 3 * b, w - 2 * b, 2 * b, shade)

    def dither(self, y, top, bottom, h=16, cell=4):
        self.rect(0, y, SW, h, bottom)
        for j in range(int(h // cell)):
            for i in range(SW // cell + 1):
                if (i + j) % 2 == 0 and j < h // cell - 1:
                    self.rect(i * cell, y + j * cell, cell, cell, top)

    def grass(self, y):
        self.rect(0, y, SW, 12, "leaf")
        for x in range(0, SW, 8):
            self.rect(x, y + 12, 4, 4, "leafDark")

    def sprite(self, name, x, y, ppt):
        B.paste_sprite(self.img, name, round(x * S), round(y * S), int(ppt * S))
        return len(art.SPRITES[name][0]) * ppt, len(art.SPRITES[name]) * ppt

    def ptext(self, s, cx, y, ppt, col, shadow=None):
        """Pixel-font text centred on cx, top at y."""
        w = B.text_width(s) * ppt
        for (dx, c) in (((ppt, shadow),) if shadow else ()) + ((0, col),):
            x = cx - w / 2 + dx
            for ch in s.upper():
                g = art.FONT.get(ch, art.FONT["?"])
                for j, r in enumerate(g):
                    for i, bit in enumerate(r):
                        if bit == "#":
                            self.rect(x + i * ppt, y + j * ppt + dx, ppt, ppt, c)
                x += B.adv(ch) * ppt
        return 7 * ppt

    def text(self, s, x, y, style, col, w=CW, align="left"):
        """SF Rounded text that wraps (never truncates). Returns its height in pt."""
        f, size = font(style)
        lh = round(size * 1.2)
        lines = B.wrap(self.d, s, f, w * S)
        for k, ln in enumerate(lines):
            tw = self.d.textlength(ln, font=f) / S
            tx = x if align == "left" else (x + (w - tw) / 2 if align == "center" else x + w - tw)
            self.d.text((tx * S, (y + k * lh) * S), ln, fill=C[col], font=f)
        return len(lines) * lh

    def text_h(self, s, style, w=CW):
        f, size = font(style)
        return len(B.wrap(self.d, s, f, w * S)) * round(size * 1.2)

    def button(self, x, y, w, label, kind="primary", enabled=True, h=56, pixel=True, style="headline"):
        """PixelButtonStyle: 56 pt (grows only when an SF label wraps)."""
        if not pixel:
            h = max(h, self.text_h(label, style, w - 32) + 28)
        if not enabled:
            self.panel(x, y, w, h, "lavender", "lavender", border="dusk"); col = "dusk"
        elif kind == "primary":
            self.panel(x, y, w, h, "teal", "tealDark"); self.rect(x + 8, y + 4, w - 16, 4, "tealLight"); col = "ink"
        else:
            self.panel(x, y, w, h, "paper", "sand"); col = "ink"
        if pixel:
            self.ptext(label, x + w / 2, y + (h - 8) / 2 - 7 * BUTTON_PT / 2, BUTTON_PT, col)
        else:
            self.text(label, x + 16, y + 12, style, col, w - 32, "center")
        return h


# ------------------------------------------------------------ dialogue bar (spec 016)
def bubble_lines(c, line, w):
    f, size = font("body")
    return B.wrap(c.d, line, f, w * S), round(size * 1.2)


def dialogue_bar(line, face="pip", arrow=False):
    """Pip at scale 4 on the left, bubble takes the rest. Bubble <= 45 % of the screen; the text
    scrolls inside it; the next arrow sits in its own row under the text, always visible."""
    pip_w, pip_h = 16 * PIP_SCALE_AX_PHONE, 22 * PIP_SCALE_AX_PHONE
    bx = 12 + pip_w + 8
    bw = SW - bx - 16
    pad = 12
    tw = bw - 2 * pad - 8                                       # 8 pt for the scroll indicator
    probe = Canvas(1)
    lines, lh = bubble_lines(probe, line, tw)
    foot = 52 if arrow else 0
    full = len(lines) * lh
    cap = int(SH * BUBBLE_MAX_FRACTION)
    view_h = min(full, ((cap - 2 * pad - foot - 8) // lh) * lh)   # whole lines only, the rest scrolls
    bh = max(pip_h, view_h + 2 * pad + foot + 8)
    H = bh + 8 + 16
    c = Canvas(H, bg="cream")
    gy = bh + 8
    c.rect(0, gy, SW, H - gy, "sand"); c.grass(gy)
    c.sprite(face, 12, gy - 21 * PIP_SCALE_AX_PHONE, PIP_SCALE_AX_PHONE)
    c.panel(bx, 0, bw, bh, "paper", "sand")
    for i in range(4):                                         # tail at Pip's face
        c.rect(bx - 4 - 4 * i, gy - 60 + 4 * i, 4 + 4 * i, 4, "paper")
        c.rect(bx - 8 - 4 * i, gy - 60 + 4 * i, 4, 4, "ink")
    c.rect(bx - 20, gy - 44, 20, 4, "ink")
    # text, clipped to the scroll viewport
    tmp = Canvas(max(full, 1), bg="paper")
    tmp.text(line, 0, 0, "body", "ink", tw)
    vis = tmp.img.crop((0, 0, int(tw * S), int(view_h * S)))
    c.img.paste(vis, (int((bx + pad) * S), int((pad + 2) * S)))
    if full > view_h:                                          # scroll indicator: text continues
        track = view_h
        c.rect(bx + bw - pad - 4, pad + 2, 4, track, "sand")
        c.rect(bx + bw - pad - 4, pad + 2, 4, max(16, track * view_h / full), "dusk")
    if arrow:                                                  # teach.dialogueNext, 44 x 44, own row
        ax, ay = bx + bw - pad - 44, bh - pad - 8 - 44
        c.panel(ax, ay, 44, 44, "teal", "tealDark")
        for i in range(3):
            c.rect(ax + 16 + 4 * i, ay + 10 + 4 * i, 4, 20 - 8 * i, "ink")
    return c.img, H, (full > view_h)


# ------------------------------------------------------------ frames
def frame(content, offset, bar=None, actions=None, sky="lavender"):
    """One 375 x 667 screen: status bar, scrolled scene, pinned action row, dialogue bar."""
    f = Canvas(SH)
    bar_img, bar_h = (bar[0], bar[1]) if bar else (None, 0)
    act_h = 0
    if actions:
        act_img, act_h = actions
    vp_top, vp_bot = STATUS, SH - bar_h - act_h
    crop = content.img.crop((0, int(offset * S), SW * S, int((offset + vp_bot - vp_top) * S)))
    f.img.paste(crop, (0, vp_top * S))
    if content.h > vp_bot - vp_top:                            # vertical scroll indicator
        track = vp_bot - vp_top - 8
        th = max(24, track * (vp_bot - vp_top) / content.h)
        ty = vp_top + 4 + (track - th) * offset / max(1, content.h - (vp_bot - vp_top))
        f.rect(SW - 7, ty, 4, th, "dusk")
    f.rect(0, 0, SW, STATUS, sky)
    fs = ImageFont.truetype("/Library/Fonts/SF-Pro-Rounded-Bold.otf", 12 * S)
    f.d.text((14 * S, 3 * S), "9:41", fill=C["ink"], font=fs)
    f.rect(SW - 34, 6, 22, 9, "ink"); f.rect(SW - 32, 8, 16, 5, "cream")
    if actions:
        f.img.paste(act_img, (0, vp_bot * S))
    if bar:
        f.img.paste(bar_img, (0, (SH - bar_h) * S))
    return f.img


def action_row(buttons):
    """Pinned row just above the bar: 12 pt gaps, 56 pt buttons (labels at PixelScale.button x 1.5)."""
    c = Canvas(80)
    hs = []
    x = M
    total_w = CW - 12 * (len(buttons) - 1)
    for (label, kind, enabled, frac, pixel) in buttons:
        w = total_w * frac
        hs.append(c.button(x, 12, w, label, kind, enabled, pixel=pixel))
        x += w + 12
    h = max(hs) + 24
    if h != 80:
        c2 = Canvas(h); x = M
        for (label, kind, enabled, frac, pixel) in buttons:
            w = total_w * frac
            c2.button(x, 12, w, label, kind, enabled, pixel=pixel); x += w + 12
        c = c2
    return c.img, h


def frames_for(content, bar, actions=None, sky="lavender"):
    vp = SH - STATUS - (bar[1] if bar else 0) - (actions[1] if actions else 0)
    out = [frame(content, 0, bar, actions, sky)]
    if content.h > vp + 1:
        out.append(frame(content, content.h - vp, bar, actions, sky))
    return out, vp


def sheet(name, default_png, frames, notes):
    pad = 24 * S
    ims = []
    if default_png and os.path.exists(default_png):
        d = Image.open(default_png).convert("RGBA")
        ims.append(d.resize((int(d.width * SH * S / d.height), SH * S)))
    ims += frames
    W = sum(i.width for i in ims) + pad * (len(ims) + 1)
    out = Image.new("RGBA", (W, SH * S + 2 * pad + 60 * S), C["paper"] + (255,))
    d = ImageDraw.Draw(out)
    fh = ImageFont.truetype(B.ROUNDED, 16 * S)
    x = pad
    for k, im in enumerate(ims):
        out.paste(im, (x, pad))
        d.rectangle([x - 3, pad - 3, x + im.width + 2, pad + im.height + 2], outline=C["ink"], width=3)
        d.text((x, pad + im.height + 8 * S), notes[k], fill=C["ink"], font=fh)
        x += im.width + pad
    path = os.path.join(B.OUT_SCREENS, f"12-ax5-{name}.png")
    out.convert("RGB").save(path)
    return path


# ------------------------------------------------------------ scenes
def title():
    probe = Canvas(1)
    logo_pt = min(8 * PIXEL_TEXT_MAX_SCALE, CW // B.text_width("LEARNS"))   # shrinks to fit: 9
    tag_h = probe.text_h("Teach a tiny robot brain", "headline")
    foot_h = probe.text_h("About 3 minutes · works offline", "callout")
    sky_h = STATUS + 16 + 7 * logo_pt * 2 + 12 + 16 + tag_h + 16 + 128 + 16
    H = sky_h + 16 + 22 * 8 + 24 + 56 + 16 + foot_h + 32
    c = Canvas(H)
    c.rect(0, 0, SW, sky_h, "lavender"); c.rect(0, 0, SW, 7 * logo_pt * 2 + STATUS + 24, "dusk")
    c.dither(7 * logo_pt * 2 + STATUS + 24, "dusk", "lavender")
    y = STATUS + 16
    y += c.ptext("PIP", SW / 2, y, logo_pt, "glow", shadow="ink") + 12
    y += c.ptext("LEARNS", SW / 2, y, logo_pt, "glowLight", shadow="ink") + 16
    y += c.text("Teach a tiny robot brain", M, y, "headline", "ink", CW, "center") + 16
    ins, hid, out = [(110, y + 24), (110, y + 88)], [(170, y), (170, y + 56), (170, y + 104)], [(234, y + 56)]
    for p in ins:
        for q in hid:
            c.d.line([((p[0] + 12) * S, (p[1] + 12) * S), ((q[0] + 12) * S, (q[1] + 12) * S)], fill=C["teal"], width=2 * S)
    for q in hid:
        c.d.line([((q[0] + 12) * S, (q[1] + 12) * S), ((out[0][0] + 12) * S, (out[0][1] + 12) * S)], fill=C["coral"], width=2 * S)
    for k, p in enumerate(ins + hid + out):
        c.sprite("neuronOff" if k == 3 else "neuronOn", p[0], p[1], 3)
    c.dither(sky_h - 16, "lavender", "cream")
    gy = sky_h + 16 + 22 * 8
    c.sprite("pip", SW / 2 - 64, sky_h + 16, 8)                 # hero at 8 instead of 12 at AX sizes
    c.sprite("basket", 24, gy - 30, 3); c.sprite("appleRed", 30, gy - 56, 3)
    c.sprite("crate", SW - 66, gy - 33, 3); c.sprite("appleGreen", SW - 60, gy - 60, 3)
    c.grass(gy)
    c.rect(0, gy + 16, SW, H - gy - 16, "sand")
    c.button((SW - 220) / 2, gy + 24, 220, "START")
    c.text("About 3 minutes · works offline", M, gy + 24 + 56 + 16, "callout", "ink", CW, "center")
    return c


def teach():
    line = "Best apple, or not?"
    bar = dialogue_bar(line, "pip")
    probe = Canvas(1)
    prog = "0 of 12 apples sorted"
    H = 152 + 16 + 172 + 16 + 16 + 12 + probe.text_h(prog, "caption") + 16
    c = Canvas(H)
    c.rect(0, 0, SW, 140, "lavender"); c.dither(124, "lavender", "cream")
    c.grass(140)
    c.sprite("sprout", 16, 120, 4); c.sprite("sprout", SW - 44, 120, 4)
    c.rect(SW / 2 - 60, 124, 120, 16, "woodDark"); c.rect(SW / 2 - 66, 116, 132, 10, "wood"); c.rect(SW / 2 - 66, 112, 132, 4, "ink")
    c.sprite("appleRedFew", SW / 2 - 48, 112 - 96 + 8, 8)       # AppleScale.teach stays 8
    y = 168
    bw = (CW - 12) / 2
    for k, (label, spr) in enumerate((("BEST", "basket"), ("NOT BEST", "crate"))):
        x = M + k * (bw + 12)
        c.panel(x, y, bw, 172, "paper", "sand")
        w, h = len(art.SPRITES[spr][0]) * 6, len(art.SPRITES[spr]) * 6
        c.sprite(spr, x + (bw - w) / 2, y + 20 + (66 - h), 6)
        c.ptext(label, x + bw / 2, y + 172 - 28 - 7 * BUTTON_PT, BUTTON_PT, "ink")   # label under its basket
    y += 172 + 16
    for i in range(12):
        x = (SW - (12 * 24 - 8)) / 2 + i * 24
        c.rect(x, y, 16, 16, "ink"); c.rect(x + 4, y + 4, 8, 8, "paper")
    y += 28
    c.text(prog, M, y, "caption", "ink", CW, "center")
    acts = action_row([("UNDO", "secondary", False, 0.36, True), ("TRAIN PIP", "primary", False, 0.64, True)])
    return c, bar, acts


def train(state="start"):
    data, states = B.train_states()
    net, steps, hist = states[state]
    oops = round(min(1, net.loss(data) / 0.25) * 100)
    agree = [(net.forward(x)[1] >= 0.5) == (t >= 0.5) for x, t in data]
    sel = 0
    h_, o = net.forward(data[sel][0])
    r_, d_ = data[sel][0]
    probe = Canvas(1)
    col_rows = [("What Pip sees", "lavender", "caption"), (f"redness {B.pct(r_)}%", "glowLight", "caption"),
                (f"damage {B.pct(d_)}%", "glowLight", "caption"), ("Thinking", "lavender", "caption"),
                ("Answer", "lavender", "caption"), (f"best? {B.pct(o)}%", "glowLight", "caption")]
    legend = [("best", "solid"), ("not best", "dashed"), ("stronger", "thick")]
    col_h = sum(probe.text_h(t, s, CW - 40) for t, _, s in col_rows) + 8 * len(col_rows)
    leg_h = sum(probe.text_h(t, "caption", CW - 100) for t, _ in legend) + 4 * len(legend)
    brain_h = 16 + 176 + 12 + col_h + 12 + leg_h + 20
    cap = "Oops = how wrong Pip is"
    oops_h = 16 + 7 * TEXT_PT + 16 + 52 + 8 + probe.text_h("100%", "number", CW - 32) + 8 + probe.text_h(cap, "caption", CW - 32) + 8 + probe.text_h(f"Steps: {steps}", "caption", CW - 32) + 12 + 64 + 24
    H = 12 + brain_h + 16 + 112 + 16 + oops_h + 16
    c = Canvas(H)
    c.rect(0, 0, SW, 12, "lavender")
    y0 = 12
    c.panel(M, y0, CW, brain_h, "night", "night")
    # diagram: same 2-4-1 network, neurons at scale 4 with level looks
    ins = [(M + 40, y0 + 52), (M + 40, y0 + 132)]
    hid = [(M + 156, y0 + 20 + 44 * j) for j in range(4)]
    out = [(M + 272, y0 + 92)]
    cen = lambda p: ((p[0] + 16) * S, (p[1] + 16) * S)

    def wline(p, q, w):
        th = 1 if abs(w) < 0.5 else (2 if abs(w) < 2.0 else 3)
        col = C["stone"] if th == 1 else (C["tealLight"] if w >= 0 else C["coral"])
        (ax, ay), (bx, by) = cen(p), cen(q)
        if w < 0:
            n = 10
            for k in range(0, n, 2):
                c.d.line([(ax + (bx - ax) * k / n, ay + (by - ay) * k / n), (ax + (bx - ax) * (k + 1) / n, ay + (by - ay) * (k + 1) / n)], fill=col, width=th * 4 * S // 2)
        else:
            c.d.line([(ax, ay), (bx, by)], fill=col, width=th * 4 * S // 2)
    for i, p in enumerate(ins):
        for j, q in enumerate(hid):
            wline(p, q, net.w1[i][j])
    for j, q in enumerate(hid):
        wline(q, out[0], net.w2[j])
    for p, v in zip(ins + hid + out, list(data[sel][0]) + h_ + [o]):
        lv = B.neuron_level(v)
        for (dx, dy) in B.HALO_TICKS.get(lv, ()):
            c.rect(p[0] + dx * 4, p[1] + dy * 4, 4, 4, "glow" if lv == 4 else "appleOrange")
        c.sprite(f"neuron{lv}", p[0], p[1], 4)
    # one-column readouts under the diagram (spec 016): part titles in lavender, values in glowLight
    y = y0 + 16 + 176 + 12
    c.rect(M + 16, y - 6, CW - 32, 2, "dusk")
    for (t, col, st) in col_rows:
        indent = 0 if col == "lavender" else 20
        y += c.text(t, M + 20 + indent, y, st, col, CW - 40 - indent) + 8
    y += 4
    c.rect(M + 16, y, CW - 32, 2, "dusk"); y += 10
    for (t, kind) in legend:                                   # legend wraps: one item per line
        ly = y + 26
        if kind == "solid":
            c.rect(M + 24, ly - 4, 48, 8, "tealLight")
        elif kind == "dashed":
            for k in range(3):
                c.rect(M + 24 + k * 18, ly - 4, 12, 8, "coral")
        else:
            c.rect(M + 24, ly - 2, 16, 4, "stone"); c.rect(M + 48, ly - 6, 24, 12, "tealLight")
        y += c.text(t, M + 88, y, "caption", "cream", CW - 100) + 4
    c.panel(M + CW - 60, y0 + brain_h - 64, 44, 44, "paper", "sand")
    c.ptext("?", M + CW - 38, y0 + brain_h - 64 + 12, 3, "ink")
    # example cards row (unchanged: 6 x 48 pt)
    ry = y0 + brain_h + 16
    cw, gap = 48, (CW - 6 * 48) / 5
    for i, ((r, s_), t) in enumerate(data):
        cx = M + i * (cw + gap)
        if i == sel:
            c.panel(cx, ry - 4, cw, 116, "tealLight", "teal")
        else:
            c.panel(cx, ry, cw, 112, "paper", "sand")
        c.sprite(B.apple_name(r, s_), cx + 6, ry + 12 - (4 if i == sel else 0), 3)
        c.sprite("markYes" if agree[i] else "markNo", cx + 6, ry + 60 - (4 if i == sel else 0), 4)
    # Oops panel, stacked: OOPS + ?  /  meter + %  /  caption  /  steps  /  chart
    oy = ry + 112 + 16
    c.panel(M, oy, CW, oops_h, "paper", "sand")
    y = oy + 16
    c.ptext("OOPS", M + 16 + B.text_width("OOPS") * TEXT_PT / 2, y, TEXT_PT, "ink")
    c.panel(M + CW - 60, oy + 12, 44, 44, "paper", "sand"); c.ptext("?", M + CW - 38, oy + 24, 3, "ink")
    y += 7 * TEXT_PT + 16
    # meter gets the full width; the percent drops to its own line (never overlaps)
    c.panel(M + 16, y, CW - 32, 52, "cream", "cream")
    lit = round(oops / 100 * 8)
    segw = (CW - 32 - 24) / 8
    for i in range(8):
        c.rect(M + 28 + i * segw, y + 12, segw - 4, 24, "coral" if i < lit else "sand")
    y += 52 + 8
    y += c.text(f"{oops}%", M + 16, y, "number", "ink", CW - 32, "right") + 8
    y += c.text(cap, M + 16, y, "caption", "dusk", CW - 32) + 8
    y += c.text(f"Steps: {steps}", M + 16, y, "caption", "ink", CW - 32) + 12
    c.rect(M + 16, y + 60, CW - 32, 4, "sand")
    c.rect(M + 16, y + 4, 12, 12, "coral")
    acts = action_row([("TRAIN", "primary", True, 0.42, True), ("TEST PIP", "secondary", False, 0.58, True)])
    bar = dialogue_bar("Press Train and watch my brain learn!", "pip")
    return c, bar, acts


def train_help():
    c, _, acts = train()
    acts = action_row([("TRAIN", "primary", False, 0.42, True), ("TEST PIP", "secondary", False, 0.58, True)])
    bar = dialogue_bar(B.BRAIN_LINES[1], "pipHappy", arrow=True)
    return c, bar, acts


def test(state="revealed"):
    _, st = B.train_states()
    good = B.exam_guesses(st["trained"][0])
    un = B.TinyNet(3)
    for _ in range(300):
        un.step(B.UNVARIED, 2.0)
    bad = B.exam_guesses(un)
    score, bscore = sum(g["ok"] for g in good), sum(g["ok"] for g in bad)
    probe = Canvas(1)
    card_h = 12 + 60 + 12 + 44 + 16           # apple, then mark; text column on the right
    tx_w = CW - 24 - 60 - 16
    H = 12 + 6 * (card_h + 12) + probe.text_h(f"Pip got {score} of 6 right", "headline") + 16
    if state == "baddata":
        H += probe.text_h(f"Unvaried Pip got {bscore} of 6 right", "callout") + 16 + 6 * (96 + 8) + 16
    else:
        H += probe.text_h("What if my examples were bad?", "headline", CW - 32) + 28 + 24
    c = Canvas(H)
    c.rect(0, 0, SW, 12, "lavender")
    y = 12
    for g in good:                                             # answer cards stack in one column
        c.panel(M, y, CW, card_h, "paper", "sand")
        c.sprite(B.apple_name(g["r"], g["s"]), M + 12, y + 12, 5)
        c.sprite("markYes" if g["ok"] else "markNo", M + 20, y + 84, 5)
        hy = c.text("Best" if g["says"] else "Not best", M + 12 + 60 + 16, y + 16, "headline", "ink", tx_w)
        c.text(f"{g['conf']}% sure", M + 12 + 60 + 16, y + 16 + hy + 4, "caption", "dusk", tx_w)
        y += card_h + 12
    y += c.text(f"Pip got {score} of 6 right", M, y, "headline", "ink", CW, "center") + 16
    if state == "baddata":
        y += c.text(f"Unvaried Pip got {bscore} of 6 right", M, y, "callout", "dusk", CW, "center") + 16
        for g in bad:                                          # mini cards: one row each
            c.panel(M, y, CW, 96, "paper", "sand")
            c.sprite(B.apple_name(g["r"], g["s"]), M + 12, y + 12, 3)
            c.sprite("markYes" if g["ok"] else "markNo", M + 60, y + 18, 4)
            c.text("Best" if g["says"] else "Not best", M + 112, y + 16, "caption2", "ink", CW - 124)
            y += 104
        acts = action_row([("NEXT", "primary", True, 1.0, True)])
        bar = dialogue_bar("This Pip only ever saw red apples. Now it thinks any clean apple is best!", "pipThinking")
    else:
        c.button(M, y, CW, "What if my examples were bad?", "secondary", pixel=False)
        acts = action_row([("NEXT", "primary", True, 1.0, True)])
        bar = dialogue_bar(f"I got {score} of 6. More good examples would help me learn!" if score < 6
                           else "6 of 6! I learned the idea, not just your examples!", "pip")
    return c, bar, acts


def wrap_words():
    words = [("clean", 50), ("shiny", 25), ("sour", 25)]
    bh = 16 + 7 * TEXT_PT + 12 + 52 + 20
    H = 150 + 16 + 3 * (bh + 12) + 8
    c = Canvas(H)
    c.rect(0, 0, SW, 134, "lavender"); c.dither(118, "lavender", "cream"); c.grass(134)
    for (x, y) in ((24, 30), (SW - 44, 40), (40, 90), (SW - 60, 96)):
        c.sprite("star", x, y, 4)
    c.sprite("basket", 16, 98, 4); c.sprite("appleRed", 20, 60, 4)
    c.sprite("crate", SW - 72, 90, 4); c.sprite("appleGreen", SW - 68, 46, 4)
    y = 166
    for k, (wd, p) in enumerate(words):                        # word buttons: word row, then bar + percent
        c.panel(M, y, CW, bh, "paper", "sand")
        c.ptext(wd.upper(), M + 16 + B.text_width(wd.upper()) * TEXT_PT / 2, y + 16, TEXT_PT, "ink")
        by = y + 16 + 7 * TEXT_PT + 12
        bw = CW - 32 - 130
        c.rect(M + 16, by, bw, 40, "ink"); c.rect(M + 20, by + 4, bw - 8, 32, "sand")
        c.rect(M + 20, by + 4, (bw - 8) * p / 100, 32, "glow"); c.rect(M + 20, by + 4, (bw - 8) * p / 100, 4, "glowLight")
        c.text(f"{p}%", M + CW - 16 - 120, by - 6, "number", "ink", 120, "right")
        y += bh + 12
    bar = dialogue_bar(B.WRAP_LINES[3], "pipThinking")
    return c, bar, None


def main():
    shots = lambda n: os.path.normpath(os.path.join(SCREENSHOTS, n))
    out = []
    c = title()
    fr, vp = frames_for(c, None, None, sky="dusk")
    out.append(sheet("title", shots("iphone-title.png"), fr,
                     ["default (round 5, unchanged)", "AX5 · top", "AX5 · scrolled: Start"]))
    for name, fn, default, labels in (
            ("teach", teach, "iphone-teach.png", ["default (round 5, unchanged)", "AX5 · top", "AX5 · scrolled: progress"]),
            ("train", train, "iphone-train.png", ["default (round 5, unchanged)", "AX5 · top: brain + column", "AX5 · scrolled: Oops"]),
            ("train-help", train_help, None, ["AX5 · brain tour line 2: bubble scrolls, arrow stays", "AX5 · scrolled"]),
            ("test", test, "iphone-test-revealed.png", ["default (round 5, unchanged)", "AX5 · top: cards in one column", "AX5 · scrolled"]),
            ("test-baddata", lambda: test("baddata"), "iphone-test-baddata.png", ["default (round 5, unchanged)", "AX5 · top", "AX5 · scrolled: Unvaried Pip"]),
            ("wrap", wrap_words, "iphone-wrapup-words.png", ["default (round 5, unchanged)", "AX5 · top", "AX5 · scrolled"])):
        c, bar, acts = fn()
        fr, vp = frames_for(c, (bar[0], bar[1]), acts)
        if not default:
            labels = labels[:len(fr)]
        out.append(sheet(name, shots(default) if default else None, fr, labels[:len(fr) + (1 if default else 0)]))
        print(name, "content", c.h, "viewport", vp, "bar", bar[1], "scrolls" if bar[2] else "fits", "frames", len(fr))
    print("\n".join(out))


if __name__ == "__main__":
    main()
