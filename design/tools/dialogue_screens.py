"""Spec 013 references: Gohan and Wally share the dialogue bar in Teach, Train, Test and Wrap-up.

Writes design/screens/13-dialogue-<scene>-<speaker>.png. The upper part reuses the latest scene
reference (10-holes-*, 07-bubble-wrap-*); spec 013 only defines the bar: portrait, name tab, text.
Called from build_assets.
"""
import os
import shutil
import tempfile

from PIL import ImageDraw, ImageFont

import build_assets as B
import gohan_screens as G
import holes_screens as Hs
from build_assets import C, EXPORT, ROUNDED

# Gohan's mood per line (README "Spec 013"); Wally keeps his own reactive faces.
GOHAN_MOOD = {
    "teach.intro2": "Talk", "teach.intro3": "Happy", "teach.ask": "Talk",
    "train.start": "Talk", "test.badData": "Thinking",
    "wrap.1": "Happy", "wrap.2": "Talk", "wrap.3": "Thinking",
}

# (file, builder, line id, speaker sprite, text)
SHOTS = [
    ("teach-gohan", Hs.teach, "teach.ask", None, "Good or bad?"),
    ("teach-wally", Hs.teach, "teach.ready", "wallyHappy", "I think I've got enough examples. Let's train!"),
    ("train-gohan", Hs.train, "train.start", None, "Press Train and watch Wally's brain learn!"),
    ("train-wally", Hs.train, "train.agree", "wallyHappy", "I agree with all your examples now!"),
    ("test-gohan", Hs.test, "test.badData", None,
     "This Wally never saw a tomato with holes. Now it calls holey ones good!"),
    ("test-wally", Hs.test, "test.perfect", "wallyHappy", "6 of 6! I learned the idea, not just your examples!"),
    ("wrap-gohan", lambda: B.bubble_wrap("line1"), "wrap.1", None,
     "You trained a real neural network! Wally's brain has 21 numbers, and training nudged them until his guesses got good."),
    ("wrap-wally", lambda: B.bubble_wrap("words"), "wrap.4", "wallyThinking",
     "Your turn! I read a few sentences. Which word comes next? Good tomatoes are red and…"),
]
# every Gohan line of spec 013 must fit the bar with the name tab (checked, not drawn)
ALL_LINES = [
    "Beep! I'm ready to learn. Which tomatoes are good?",
    "Look at each tomato: how red it is, how big it is, and whether it has holes.",
    "Good tomatoes are red, big and have no holes. Drop each tomato in a basket!",
    "Thinking… nudging my connections!",
    "I got 3 of 6. More good examples would help me learn!",
    "Good, varied examples matter. A robot that never saw a tomato with holes gets fooled.",
    "Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word.",
    "The end. Thanks for teaching me!",
]


def tab_text(img, line, arrow):
    """Bubble text exactly as spec 006 (by + 4): the name plate sits on the portrait, not in the bubble."""
    bx, by, bw, bh = B.BAR_BUBBLE
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, B.BAR_FONT)
    lines = B.wrap(d, line, f, (bw - 8) * EXPORT - (168 if arrow else 0))
    assert 4 * EXPORT + len(lines) * B.BAR_LH <= (bh - 3) * EXPORT, ("bubble overflow", line)
    ty = (by + 4) * EXPORT
    for ln in lines:
        d.text(((bx + 4) * EXPORT, ty), ln, fill=C["ink"], font=f)
        ty += B.BAR_LH
    return len(lines)


def fits(line, arrow):
    from PIL import Image
    d = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    f = ImageFont.truetype(ROUNDED, B.BAR_FONT)
    bx, by, bw, bh = B.BAR_BUBBLE
    n = len(B.wrap(d, line, f, (bw - 8) * EXPORT - (168 if arrow else 0)))
    assert 4 * EXPORT + n * B.BAR_LH <= (bh - 3) * EXPORT, ("bubble overflow", line)


def build_all():
    saved = (B.dialogue_bar, B.bar_text, B.OUT_SCREENS)
    out_dir = saved[2]
    tmp = tempfile.mkdtemp()
    try:
        for name, builder, lid, wally, text in SHOTS:
            ctx = {}
            sprite = wally or "gohanPortrait" + GOHAN_MOOD[lid]
            label = "WALLY" if wally else "GOHAN"

            def bar(a, pip, next_arrow=False, ctx=ctx, sprite=sprite, label=label):
                ctx["arrow"] = next_arrow
                G.speaker_bar(a, sprite, label, next_arrow, plate=True)
                return B.BAR_BUBBLE

            def txt(img, line, reserve=0, ctx=ctx, text=text):
                return tab_text(img, text, ctx.get("arrow", False))

            B.dialogue_bar, B.bar_text, B.OUT_SCREENS = bar, txt, tmp
            builder()
            made = [f for f in os.listdir(tmp) if f.endswith(".png")]
            assert len(made) == 1, made
            shutil.move(os.path.join(tmp, made[0]), os.path.join(out_dir, f"13-dialogue-{name}.png"))
    finally:
        B.dialogue_bar, B.bar_text, B.OUT_SCREENS = saved
        shutil.rmtree(tmp, ignore_errors=True)
    for ln in ALL_LINES:
        fits(ln, arrow=True)
    print("dialogue refs ok")
