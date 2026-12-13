"""Round 7 references: focus mode (spec 018) + How Pip learns (spec 019).

Usage:  python3 -I design/tools/build_learning.py   (from the repo root)
Writes: design/screens/13-*.png (iPhone 17 frames at 3x, art grid 4 pt)

Everything uses the Python mirror of the real 2-4-1 net (build_assets.TinyNet), so the
signal, the gap and the thicker/thinner lines are real numbers, never random.
"""
import copy
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import art  # noqa: E402
import build_assets as ba  # noqa: E402
from build_assets import C, Art, EXPORT, W, H, ROUNDED, ROUNDED_REG  # noqa: E402

OUT = ba.OUT_SCREENS

BRAIN_LINES = list(ba.BRAIN_LINES)
BRAIN_LINES[1] = "Left dots: the two numbers I see in an apple, how red and how damaged."   # spec 018
LEARN_LINES = [
    "Here is how I learn, in four steps. Watch my brain!",
    "One, I guess. The two numbers of an apple flow along my lines to my answer.",
    "Two, I check. I compare my answer with yours. The gap between them is my oops.",
    "Three, I nudge. Lines that pushed the wrong way get a little weaker, the others a little stronger.",
    "Four, I repeat. Again and again, on all your apples, until the oops is small!",
]
STAGES = [None, "guess", "check", "nudge", "repeat"]
STAGE_NAMES = ["guess", "check", "nudge", "repeat"]

# ---- focus panel geometry (art px, 1 art px = 4 pt on phones) ----
PX, PW = 6, 93          # same width as the normal panel: phones are already full width
NET_H = 59              # labels + network + legend: the normal panel height
GAUGE_H = 21            # learning only: me / you answer gauge
STRIP_H = 20            # learning only: step marker
FREE_TOP = ba.TOP_Y     # first row under the status bar
BUBBLE_BOTTOM = ba.BAR_BUBBLE[1] + ba.BAR_BUBBLE[3]


def bubble_for(line):
    """Bubble grows upward to fit the line; returns (bx, by, bw, bh, lines)."""
    bx, _, bw, bh0 = ba.BAR_BUBBLE
    probe = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    f = ImageFont.truetype(ROUNDED, ba.BAR_FONT)
    lines = ba.wrap(probe, line, f, (bw - 8) * EXPORT - 168)
    need = -(-(4 * EXPORT + len(lines) * ba.BAR_LH + 3 * EXPORT) // EXPORT)
    bh = max(bh0, need)
    return bx, BUBBLE_BOTTOM - bh, bw, bh, lines


def data_and_net():
    data, states = ba.train_states()
    return data, states


def gradient_preview(net, data, steps):
    """Copy of the net after `steps` real training steps (what the Dev computes on a scratch copy)."""
    n = copy.deepcopy(net)
    for _ in range(steps):
        n.step(data, 2.0)
    return n


def nudge_lines(before, after, n=4):
    """Nudge view: the n lines with the biggest real change get one thickness step,
    thicker when |w| grew, thinner when it shrank (direction real, size made visible)."""
    pairs = [(before.w1[i][j], after.w1[i][j]) for i in range(2) for j in range(4)]
    pairs += [(before.w2[j], after.w2[j]) for j in range(4)]
    cand = []
    for k, (w0, w1) in enumerate(pairs):
        t0 = thickness(w0)
        t1 = min(3, t0 + 1) if abs(w1) > abs(w0) else max(1, t0 - 1)
        if t1 != t0:
            cand.append((abs(w1 - w0), k, t1))
    cand.sort(reverse=True)
    return {k: t1 for (_, k, t1) in cand[:n]}


def thickness(w):
    return 1 if abs(w) < 0.5 else (2 if abs(w) < 2.0 else 3)


def draw_panel(a, py, net, x, stage=None, frame="final", brain_focus=None, after=None, cycle=0):
    """Draws train.brain in focus mode. Returns geometry for the text pass."""
    learning = stage is not None
    ph = NET_H + (GAUGE_H + STRIP_H if learning else 0)
    a.panel(PX, py, PW, ph, C["night"], C["night"])
    ins = [(PX + 16, py + 14), (PX + 16, py + 36)]
    hid = [(PX + 44, py + 8 + 11 * j) for j in range(4)]
    out = [(PX + 72, py + 25)]
    cen = lambda p: (p[0] + 4, p[1] + 4)
    shown = net
    if stage == "repeat":
        shown = after
    h, o = (after if stage == "nudge" and frame in ("after", "final") else shown).forward(x)
    nudged = nudge_lines(net, after) if stage == "nudge" else {}

    # --- connections
    def wline(p, q, w, flash=None, th=None):
        (ax, ay), (bx2, by2) = cen(p), cen(q)
        th = th or thickness(w)
        col = C["stone"] if th == 1 else (C["tealLight"] if w >= 0 else C["coral"])
        if flash:
            col = C["glowLight"]
        a.line(ax, ay - th // 2, bx2, by2 - th // 2, col, dashed=w < 0, thick=th)

    changes = []
    for i, p in enumerate(ins):
        for j, q in enumerate(hid):
            w0, w1 = net.w1[i][j], (after.w1[i][j] if after else net.w1[i][j])
            changes.append((p, q, w0, w1))
    for j, q in enumerate(hid):
        changes.append((q, out[0], net.w2[j], after.w2[j] if after else net.w2[j]))
    for k, (p, q, w0, w1) in enumerate(changes):
        w = w1 if shown is after and after else w0
        th = None
        if k in nudged and frame in ("after", "final"):
            th = nudged[k]
        wline(p, q, w, stage == "nudge" and frame == "flash" and k in nudged, th)

    # --- guess: signal pulses (3x3 glow squares) travelling forward
    def pulse(p, q, t):
        (ax, ay), (bx2, by2) = cen(p), cen(q)
        cx, cy = round(ax + (bx2 - ax) * t), round(ay + (by2 - ay) * t)
        a.rect(cx - 1, cy - 1, 3, 3, C["glowLight"])
        for (dx, dy) in ((-2, 0), (2, 0), (0, -2), (0, 2)):
            a.put(cx + dx, cy + dy, C["glow"])

    def chevron(p, q):
        (ax, ay), (bx2, by2) = cen(p), cen(q)
        cx, cy = round((ax + bx2) / 2), round((ay + by2) / 2)
        for k in range(3):   # '>' 3 px tall: direction of flow (Reduce Motion)
            a.put(cx - 1 + (1 if k == 1 else 0), cy - 1 + k, C["glowLight"])

    strong = lambda w: thickness(w) >= 2          # the signal rides the lines that carry weight
    if stage == "guess":
        if frame == "a":
            for i, p in enumerate(ins):
                for j, q in enumerate(hid):
                    if strong(net.w1[i][j]):
                        pulse(p, q, 0.45)
        elif frame == "b":
            for j, q in enumerate(hid):
                if strong(net.w2[j]):
                    pulse(q, out[0], 0.5)
        elif frame == "final":
            for p in ins:
                for q in hid:
                    chevron(p, q)
            for q in hid:
                chevron(q, out[0])

    # --- neurons (guess frame a: hidden + output still unlit)
    hv = h if not (stage == "guess" and frame == "a") else [0, 0, 0, 0]
    ov = o if not (stage == "guess" and frame in ("a", "b")) else 0
    for p, v in zip(ins + hid + out, list(x) + hv + [ov]):
        ba.draw_neuron(a, p, v, True)

    # legend row (train.brainLegend), unchanged
    ly, lx, leg = py + 52, PX + 3, []
    a.line(lx, ly, lx + 7, ly, C["tealLight"], thick=2); leg.append(("best", lx + 9))
    lx += 9 + int(ba.art_w("best", 32)) + 4
    a.line(lx, ly, lx + 7, ly, C["coral"], dashed=True, thick=2); leg.append(("not best", lx + 9))
    lx += 9 + int(ba.art_w("not best", 32)) + 4
    a.line(lx, ly + 1, lx + 3, ly + 1, C["stone"]); a.line(lx + 5, ly - 1, lx + 9, ly - 1, C["tealLight"], thick=3)
    leg.append(("stronger", lx + 11))

    # brain-tour highlight keeps working inside the focus panel (spec 008)
    if brain_focus:
        net_box = (PX + 2, py + 7, PX + 91, py + 50)
        col_box = {"inputs": (PX + 2, PX + 28), "hidden": (PX + 39, PX + 57), "output": (PX + 66, PX + 91)}
        if brain_focus in col_box:
            x0, x1 = col_box[brain_focus]
            ba.dim(a, *net_box, keep=lambda xx, yy: x0 <= xx < x1)
            ba.brackets(a, x0, py + 1, x1 - x0, 49)
    if stage == "check":
        ba.brackets(a, PX + 66, py + 17, 25, 24, C["coral"])

    g = {"py": py, "ph": ph, "ins": ins, "out": out, "o": o, "x": x, "leg": leg, "ly": ly,
         "learning": learning}
    if not learning:
        return g

    # --- gauge: my answer (glow dot) vs your answer (flag), gap = oops
    gy = py + NET_H + 11                     # track row
    tx0, tx1 = PX + 22, PX + 76              # track: 0% (not best) ... 100% (best)
    a.rect(tx0, gy, tx1 - tx0 + 1, 2, C["dusk"])
    a.rect(tx0, gy - 2, 1, 6, C["lavender"]); a.rect(tx1, gy - 2, 1, 6, C["lavender"])
    me_x = round(tx0 + (tx1 - tx0) * o)
    you_x = tx1                              # example 0 is a best apple: your answer = 100%
    show_me = not (stage == "guess" and frame in ("a", "b"))
    show_you = stage != "guess"
    if show_you and show_me:
        gap_to = me_x + round((you_x - me_x) * (0.5 if (stage == "check" and frame == "a") else 1))
        for xx in range(min(me_x, gap_to) + 3, max(me_x, gap_to) - 1):
            for yy in range(gy - 1, gy + 3):
                if (xx + yy) % 2 == 0:
                    a.put(xx, yy, C["coral"])
            a.put(xx, gy - 2, C["coral"]); a.put(xx, gy + 3, C["coral"])
    if show_you:                             # flag: pole + teal pennant (best) above the track
        a.rect(you_x, gy - 8, 1, 8, C["cream"])
        a.rect(you_x - 4, gy - 8, 4, 3, C["tealLight"])
        a.put(you_x - 5, gy - 7, C["tealLight"])
    if show_me:                              # me: 5x5 glow dot with ink rim, on the track
        a.rect(me_x - 2, gy - 2, 5, 6, C["ink"])
        a.rect(me_x - 1, gy - 1, 3, 4, C["glow"])
        a.put(me_x, gy, C["glowLight"])
    g.update({"gy": gy, "tx0": tx0, "tx1": tx1, "me_x": me_x, "you_x": you_x, "show_me": show_me,
              "show_you": show_you})

    # --- step marker (train.learningStep.*): 4 numbered badges + loop arrow back to 1
    sy = py + NET_H + GAUGE_H + 1
    bx0, bs, bg_ = PX + 5, 11, 3
    active = STAGE_NAMES.index(stage)
    lit = {active}
    if stage == "repeat" and frame != "final":
        lit = {cycle % 4, 3}
    for k in range(4):
        x0 = bx0 + k * (bs + bg_)
        on = k in lit
        a.panel(x0, sy, bs, bs, C["glow"] if on else C["dusk"], C["appleOrange"] if on else C["dusk"],
                border=C["ink"] if on else C["lavender"])
        a.text(str(k + 1), x0 + 3, sy + 1, C["ink"] if on else C["lavender"])
        if k < 3:
            for xx in range(x0 + bs, x0 + bs + bg_):
                if xx % 2 == 0:
                    a.put(xx, sy + 4, C["lavender"])
        if k == active:
            ba.brackets(a, x0 - 2, sy - 2, bs + 4, bs + 4)
    # loop: from badge 4 down, back left under the row, up into badge 1 (arrow head)
    loop_on = stage == "repeat"
    lc = C["glow"] if loop_on else C["dusk"]
    lx1 = bx0 + 3 * (bs + bg_) + bs // 2
    lx0 = bx0 + bs // 2
    a.rect(lx1, sy + bs, 1, 3, lc)
    a.rect(lx0, sy + bs + 2, lx1 - lx0 + 1, 1, lc)
    a.rect(lx0, sy + bs, 1, 3, lc)
    a.put(lx0 - 1, sy + bs + 1, lc); a.put(lx0 + 1, sy + bs + 1, lc)
    g.update({"sy": sy, "bx0": bx0, "bs": bs, "bg": bg_, "active": active})
    return g


def text_pass(img, g, net_label_focus=None, stage=None):
    d = ImageDraw.Draw(img)
    py = g["py"]
    fl = ImageFont.truetype(ROUNDED, 34)
    cols = {"inputs": (PX + 20, "What Pip sees"), "hidden": (PX + 48, "Thinking"), "output": (PX + 76, "Answer")}
    for key, (cx, txt) in cols.items():
        tw = d.textlength(txt, font=fl)
        x = cx * EXPORT - tw / 2
        if key == net_label_focus:
            d.rectangle([x - 12, (py + 1.5) * EXPORT - 3, x + tw + 12, (py + 6) * EXPORT], fill=C["glow"])
            d.text((x, (py + 1.6) * EXPORT), txt, fill=C["ink"], font=fl)
        else:
            d.text((x, (py + 1.6) * EXPORT), txt, fill=C["stone"] if net_label_focus else C["cream"], font=fl)
    fn, fv = ImageFont.truetype(ROUNDED, 34), ImageFont.truetype(ROUNDED, 40)
    x, o = g["x"], g["o"]
    items = (("redness", x[0], g["ins"][0], "inputs", "right"), ("damage", x[1], g["ins"][1], "inputs", "right"),
             ("best?", o, g["out"][0], "output", "left"))
    for (nm, v, p, part, align) in items:
        on = net_label_focus in (None, part)
        num = f"{ba.pct(v)}%"
        cy = (p[1] + 4) * EXPORT
        for (txt, f, col, dy) in ((nm, fn, C["cream"], -40), (num, fv, C["glowLight"], 2)):
            tw = d.textlength(txt, font=f)
            xx = (p[0] - 2) * EXPORT - tw if align == "right" else (p[0] + 10) * EXPORT
            d.text((xx, cy + dy), txt, fill=col if on else C["stone"], font=f)
    fg = ImageFont.truetype(ROUNDED, 32)
    for (txt, xx) in g["leg"]:
        d.text((xx * EXPORT, (g["ly"] - 2) * EXPORT), txt, fill=C["cream"], font=fg)
    if not g["learning"]:
        return
    fc = ImageFont.truetype(ROUNDED, 30)
    gy = g["gy"]
    # track ends
    t = "not best"
    d.text(((g["tx0"] - 2) * EXPORT - d.textlength(t, font=fc), (gy - 1.2) * EXPORT), t, fill=C["lavender"], font=fc)
    d.text(((g["tx1"] + 3) * EXPORT, (gy - 1.2) * EXPORT), "best", fill=C["lavender"], font=fc)
    if g["show_you"]:
        t = "you"
        d.text((g["you_x"] * EXPORT - d.textlength(t, font=fc) - 5 * EXPORT, (gy - 11.2) * EXPORT), t,
               fill=C["tealLight"], font=fc)
    if g["show_me"]:
        t = f"me {ba.pct(o)}%"
        tw = d.textlength(t, font=fc)
        xx = min(max(g["me_x"] * EXPORT - tw / 2, (PX + 2) * EXPORT), (PX + PW - 2) * EXPORT - tw)
        d.text((xx, (gy + 4.2) * EXPORT), t, fill=C["glowLight"], font=fc)
    if stage == "check" and g["show_me"] and g["show_you"]:
        t = "oops"
        mid = (g["me_x"] + g["you_x"]) / 2 * EXPORT
        d.text((mid - d.textlength(t, font=fc) / 2, (gy + 4.2) * EXPORT), t, fill=C["coral"], font=fc)
    # active step name, right of the badges (one word: scales with Dynamic Type)
    fa = ImageFont.truetype(ROUNDED, 40)
    name = STAGE_NAMES[g["active"]].capitalize()
    xx = (g["bx0"] + 4 * (g["bs"] + g["bg"]) + 3) * EXPORT
    d.text((xx, (g["sy"] + 1.4) * EXPORT), f"{g['active'] + 1} · {name}", fill=C["glowLight"], font=fa)


def screen(name, line, pip, stage=None, frame="final", brain_focus=None, cycle=0, after_steps=10):
    data, states = data_and_net()
    net = states["start"][0]
    x = data[0][0]                                  # train.example.0: first taught apple (a best one)
    after = None
    if stage in ("nudge", "repeat"):          # scratch copy, trained on the apple shown only
        after = gradient_preview(net, [data[0]], after_steps)
    bx, by, bw, bh, lines = bubble_for(line)
    learning = stage is not None
    ph = NET_H + (GAUGE_H + STRIP_H if learning else 0)
    py = FREE_TOP + (by - FREE_TOP - ph) // 2       # centred in [top safe area, top of the bubble]
    a = Art(W, H, bg=C["cream"])
    ba.top_band(a)
    g = draw_panel(a, py, net, x, stage, frame, brain_focus, after, cycle)
    old = ba.BAR_BUBBLE
    ba.BAR_BUBBLE = (bx, by, bw, bh)
    ba.dialogue_bar(a, pip, next_arrow=True)
    path = os.path.join(OUT, f"{name}.png")
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    text_pass(img, g, brain_focus, stage)
    ba.bar_text(img, line, reserve=168)
    ba.BAR_BUBBLE = old
    img.save(path)
    return path, g


def keyframes(name, stage, frames, title):
    """Panel-only strip: animation keyframes + the Reduce Motion frame, side by side at 1.5x."""
    shots = []
    for (fr, cyc, steps, cap) in frames:
        p, g = screen("_tmp", LEARN_LINES[STAGE_NAMES.index(stage) + 1], "pip", stage, fr, cycle=cyc,
                      after_steps=steps)
        im = Image.open(p)
        top = (g["py"] - 1) * EXPORT
        crop = im.crop((0, top, W * EXPORT, top + (g["ph"] + 2) * EXPORT))
        shots.append((crop, cap))
    os.remove(os.path.join(OUT, "_tmp.png"))
    cw, ch = shots[0][0].size
    pad, head = 40, 120
    sheet = Image.new("RGBA", (pad + len(shots) * (cw + pad), head + ch + 110), C["cream"] + (255,))
    d = ImageDraw.Draw(sheet)
    d.text((pad, 30), title, fill=C["ink"], font=ImageFont.truetype(ROUNDED, 56))
    for k, (im, cap) in enumerate(shots):
        x = pad + k * (cw + pad)
        sheet.paste(im, (x, head))
        d.text((x, head + ch + 24), cap, fill=C["dusk"], font=ImageFont.truetype(ROUNDED_REG, 44))
    sheet.save(os.path.join(OUT, f"{name}.png"))


def main():
    # spec 018: brain tour in focus mode (line 2 reworded; others keep their highlights)
    screen("13-focus-brain-line1", BRAIN_LINES[0], "pipHappy")
    screen("13-focus-brain-line2", BRAIN_LINES[1], "pip", brain_focus="inputs")
    # spec 019: learning lines in focus mode
    screen("13-learn-line0", LEARN_LINES[0], "pipHappy")
    for k, st in enumerate(STAGE_NAMES, start=1):
        screen(f"13-learn-{st}", LEARN_LINES[k], "pip", st, "final", after_steps=1 if st == "nudge" else 12)
    keyframes("13-learn-guess-frames", "guess",
              [("a", 0, 0, "0.0 s  inputs → thinking"), ("b", 0, 0, "0.6 s  thinking → answer"),
               ("final", 0, 0, "1.2 s  answer lit · Reduce Motion")],
              "1 · Guess  (loop 1.8 s)")
    keyframes("13-learn-check-frames", "check",
              [("a", 0, 0, "0.0 s  gap fills from me"), ("final", 0, 0, "0.4 s  gap + oops · Reduce Motion")],
              "2 · Check  (loop 1.6 s, gap blinks 2x)")
    keyframes("13-learn-nudge-frames", "nudge",
              [("before", 0, 1, "0.0 s  lines as now"), ("flash", 0, 1, "0.5 s  changing lines flash"),
               ("after", 0, 1, "1.0 s  thicker / thinner, me slides · Reduce Motion")],
              "3 · Nudge  (loop 2.0 s; after = scratch copy + 1 real step on this apple)")
    keyframes("13-learn-repeat-frames", "repeat",
              [("cyc", 0, 0, "lap 1  (0 steps)"), ("cyc", 1, 1, "lap 2  (1 step)"),
               ("cyc", 2, 3, "lap 3  (3 steps)"), ("final", 0, 12, "lap 4  (12 steps) · Reduce Motion")],
              "4 · Repeat  (badges 1→4 light in turn, 0.4 s each; 4 laps then restart)")
    print("ok")


if __name__ == "__main__":
    main()
