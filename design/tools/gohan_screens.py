"""Round 3 references: Gohan, the tomato field and an opening storyboard (proposal for spec 012/013).

Writes design/screens/11-gohan-sheet.png and 11-opening-{1,2,3}.png. Called from build_assets.
Dialogue lines here are placeholders for Produto; the art and layout are the reference.
"""
import os

from PIL import Image, ImageDraw, ImageFont

import art
import build_assets as B
from build_assets import C, W, H, EXPORT, ROUNDED, Art

FIELD_TOP = 104          # horizon / fence base
FIELD_BOTTOM = 170       # field ends where the dialogue area starts


def sheet():
    s = 6
    a = Art(150, 112, bg=C["cream"])
    for i, m in enumerate(["gohan", "gohanTalk", "gohanHappy", "gohanTired", "gohanThinking"]):
        a.sprite(art.SPRITES[m], 4 + i * 22, 8)
    for i, m in enumerate(["gohanPortrait", "gohanPortraitTalk", "gohanPortraitHappy",
                           "gohanPortraitTired", "gohanPortraitThinking"]):
        a.sprite(art.SPRITES[m], 4 + i * 22, 46)
    a.sprite(art.SPRITES["wally"], 116, 16)
    a.sprite(art.SPRITES["wallySleeping"], 132, 16)
    for i, n in enumerate(["tomatoRed", "tomatoGreen", "tomatoRedFew", "tomatoRedMany",
                           "tomatoBruised", "tomatoRotten"]):
        a.sprite(art.SPRITES[n], 4 + i * 16, 82)
    a.sprite(art.SPRITES["tomatoPlant"], 104, 70)
    a.sprite(art.SPRITES["tomatoPlantGreen"], 122, 70)
    a.sprite(art.SPRITES["soil"], 104, 98); a.sprite(art.SPRITES["soil"], 120, 98)
    a.sprite(art.SPRITES["fence"], 116, 50); a.sprite(art.SPRITES["wrench"], 138, 40)
    path = os.path.join(B.OUT_SCREENS, "11-gohan-sheet.png")
    a.export(path, s)
    img = Image.open(path).convert("RGBA")
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, 22)
    for i, t in enumerate(["idle", "talk", "happy", "tired", "thinking"]):
        d.text(((4 + i * 22) * s, 2 * s), t, fill=C["ink"], font=f)
        d.text(((4 + i * 22) * s, 41 * s), "portrait", fill=C["dusk"], font=f)
    d.text((116 * s, 8 * s), "Wally (same)", fill=C["ink"], font=f)
    for i, t in enumerate(["good", "green", "few", "many", "bruised", "rotten"]):
        d.text(((4 + i * 16) * s, 96 * s), t, fill=C["ink"], font=f)
    d.text((104 * s, 64 * s), "field pieces", fill=C["ink"], font=f)
    img.save(path)


def disc(a, cx, cy, r, col):
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r and 0 <= x < W and 0 <= y < H:
                a.put(x, y, C[col])


def field(a, night=False, sun=(78, 92)):
    """Sky with a low sun (or a moon), fence on the horizon, two rows of staked tomato plants."""
    B.sky(a, FIELD_TOP)
    if night:
        a.rect(0, 0, W, 40, C["night"])
        a.rect(0, 40, W, FIELD_TOP - 40, C["dusk"])
        disc(a, 80, 58, 9, "glowLight"); disc(a, 84, 55, 8, "dusk")       # crescent moon
    else:
        disc(a, sun[0], sun[1], 16, "glowLight"); disc(a, sun[0], sun[1], 12, "glow")
        for (x, y, w) in ((12, 62, 18), (20, 58, 10), (44, 76, 14)):           # small clouds
            a.rect(x, y, w, 3, C["cream"]); a.rect(x + 3, y - 2, w - 6, 2, C["cream"])
    for (x, y) in ((10, 8), (30, 20), (70, 6), (92, 18), (55, 28)):
        a.sprite(art.SPRITES["star"], x, y)
    a.rect(0, FIELD_TOP, W, FIELD_BOTTOM - FIELD_TOP, C["sand"])
    a.rect(0, FIELD_TOP, W, 2, C["leaf"])
    for x in range(0, W, 16):
        a.sprite(art.SPRITES["fence"], x, FIELD_TOP - 9)
    for row_y, xs, kind in ((128, (-2, 20, 42, 64, 86), "tomatoPlant"),
                            (150, (8, 30, 74, 96), "tomatoPlantGreen")):
        for x in range(0, W, 16):
            a.sprite(art.SPRITES["soil"], x, row_y)
        for x in xs:
            a.sprite(art.SPRITES[kind], x, row_y - 22)
    a.rect(0, FIELD_BOTTOM, W, 2, C["leafDark"])


def speaker_bar(a, speaker, name, next_arrow=True, plate=False):
    """Dialogue bar (spec 006 layout) with the speaking character and a name tab."""
    a.rect(0, B.GROUND_Y, W, H - B.GROUND_Y, C["sand"])
    a.rect(0, B.GROUND_Y, W, 2, C["leaf"])
    for x in range(0, W, 2):
        a.put(x, B.GROUND_Y + 2, C["leafDark"])
    if speaker.startswith("gohan"):
        a.sprite(art.SPRITES[speaker], 0, B.GROUND_Y - 40, scale=2)
    else:
        a.sprite(art.SPRITES[speaker], B.BAR_PIP[0], B.BAR_PIP[1], scale=2)
    bx, by, bw, bh = B.BAR_BUBBLE
    a.panel(bx, by, bw, bh, C["paper"], C["sand"])
    for i in range(4):
        a.rect(bx - 1 - i, by + 16 + i, 1 + i, 1, C["paper"])
        a.put(bx - 2 - i, by + 16 + i, C["ink"])
    a.rect(bx - 5, by + 20, 5, 1, C["ink"])
    tw = B.text_width(name)
    tab = C["indigo"] if speaker.startswith("gohan") else C["teal"]
    ink = C["cream"] if speaker.startswith("gohan") else C["ink"]
    if plate:        # spec 013 scenes: buttons sit 6 art px above the bar, so the name becomes a plate on the portrait
        pw = tw + 6
        px = 19 - pw // 2
        a.panel(px, B.GROUND_Y - 12, pw, 11, tab, tab)
        a.text(name, px + 3, B.GROUND_Y - 10, ink)
    else:            # story (012): nothing above the bar, the tab rides on the bubble edge
        a.panel(bx + 3, by - 6, tw + 6, 11, tab, tab)
        a.text(name, bx + 6, by - 4, ink)
    if next_arrow:
        a.panel(bx + bw - 14, by + bh - 14, 11, 10, C["teal"], C["tealDark"])
        for i in range(3):
            a.rect(bx + bw - 10 + i, by + bh - 12 + i, 1, 5 - 2 * i, C["ink"])


def finish(a, name, line):
    path = os.path.join(B.OUT_SCREENS, name)
    a.export(path, EXPORT)
    img = Image.open(path).convert("RGBA")
    bx, by, bw, bh = B.BAR_BUBBLE
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, B.BAR_FONT)
    lines = B.wrap(d, line, f, (bw - 8) * EXPORT - 168)
    assert 6 * EXPORT + len(lines) * B.BAR_LH <= (bh - 3) * EXPORT, ("bubble overflow", line)
    ty = (by + 6) * EXPORT
    for ln in lines:
        d.text(((bx + 4) * EXPORT, ty), ln, fill=C["ink"], font=f)
        ty += B.BAR_LH
    img.save(path)


def opening1():
    """Gohan, tired, among his tomatoes: a full basket and many more on the vines."""
    a = Art(W, H, bg=C["cream"])
    field(a)
    a.sprite(art.SPRITES["basket"], 16, FIELD_BOTTOM - 14, scale=1)
    for j, n in enumerate(["tomatoRed", "tomatoRedMany", "tomatoGreen"]):
        a.sprite(art.SPRITES[n], 14 + j * 7, FIELD_BOTTOM - 22)
    a.sprite(art.SPRITES["gohanTired"], 50, FIELD_BOTTOM - 56 + 2, scale=2)
    speaker_bar(a, "gohanPortraitTired", "GOHAN")
    finish(a, "11-opening-1.png", "So many tomatoes this year… and my old back is so slow.")


def opening2():
    """Night: Gohan builds a helper on his workbench (crate), wrench in hand."""
    a = Art(W, H, bg=C["cream"])
    field(a, night=True)
    a.sprite(art.SPRITES["crate"], 58, FIELD_BOTTOM - 22, scale=2)
    a.sprite(art.SPRITES["wallySleeping"], 61, FIELD_BOTTOM - 22 - 21 * 2 + 4, scale=2)
    a.sprite(art.SPRITES["wrench"], 46, FIELD_BOTTOM - 9)
    a.sprite(art.SPRITES["gohanThinking"], 6, FIELD_BOTTOM - 56 + 2, scale=2)
    speaker_bar(a, "gohanPortraitThinking", "GOHAN")
    finish(a, "11-opening-2.png", "I'll build a helper. A little robot that can learn!")


def opening3():
    """Wally wakes up next to a happy Gohan."""
    a = Art(W, H, bg=C["cream"])
    field(a, sun=(30, 84))
    for (x, y) in ((70, 92), (96, 100), (64, 112)):
        a.sprite(art.SPRITES["star"], x, y)
    a.sprite(art.SPRITES["gohanHappy"], 8, FIELD_BOTTOM - 56 + 2, scale=2)
    a.sprite(art.SPRITES["wallyHappy"], 60, FIELD_BOTTOM - 42 + 2, scale=2)
    speaker_bar(a, "wallyHappy", "WALLY")
    finish(a, "11-opening-3.png", "Beep! Hello, Gohan! I know nothing yet. Teach me?")


# ------------------------------------------------------------ spec 012: story stage + title
STORY = [  # (scene, Gohan pose in the scene, bar speaker sprite, name, text)
    ("sunset", "gohanTired", "gohanPortraitTired", "GOHAN",
     "So many tomatoes this year… and my old back is so slow."),
    ("sunset", "gohanTalk", "gohanPortraitTalk", "GOHAN",
     "Sorting good tomatoes from bad ones takes me all day."),
    ("night", "gohanHappy", "gohanPortraitHappy", "GOHAN",
     "I have an idea! A little robot could sort them for me."),
    ("night", "gohanThinking", "gohanPortraitThinking", "GOHAN",
     "A few screws, a tiny brain… and there!"),
    ("morning", "gohanHappy", "wally", "WALLY",
     "Beep! Hello? My brain is brand new. I know nothing yet."),
    ("morning", "gohanHappy", "gohanPortraitHappy", "GOHAN",
     "Good morning, Wally! Let's pick good tomatoes to teach you."),
    ("morning", "gohanTalk", "gohanPortraitTalk", "GOHAN",
     "Will you help me choose? Wally learns from examples."),
]
GOHAN_SCENE_Y = FIELD_BOTTOM - 56 + 2      # Gohan (scale 2) feet on the field edge


def skip_button(a):
    """story.skip: secondary pixel button, top right under the status bar, 11 art px = 44 pt tall."""
    w = B.text_width("SKIP") + 10
    x, y = W - 6 - w, B.TOP_Y
    a.panel(x, y, w, 11, C["paper"], C["sand"])
    a.text("SKIP", x + 5, y + 2, C["ink"])


def story(i):
    scene, pose, speaker, name, text = STORY[i]
    a = Art(W, H, bg=C["cream"])
    if scene == "sunset":
        field(a)
        a.sprite(art.SPRITES["basket"], 16, FIELD_BOTTOM - 14)
        for j, n in enumerate(["tomatoRed", "tomatoRedMany", "tomatoGreen"]):
            a.sprite(art.SPRITES[n], 14 + j * 7, FIELD_BOTTOM - 22)
        a.sprite(art.SPRITES[pose], 50, GOHAN_SCENE_Y, scale=2)
    elif scene == "night":
        field(a, night=True)
        a.sprite(art.SPRITES["crate"], 58, FIELD_BOTTOM - 22, scale=2)
        if i == 2:   # the idea: an empty workbench, parts waiting
            a.sprite(art.SPRITES["neuronOff"], 64, FIELD_BOTTOM - 30)
            a.sprite(art.SPRITES["wrench"], 76, FIELD_BOTTOM - 31)
        else:        # built: Wally asleep on the bench
            a.sprite(art.SPRITES["wallySleeping"], 61, FIELD_BOTTOM - 22 - 21 * 2 + 4, scale=2)
            a.sprite(art.SPRITES["wrench"], 46, FIELD_BOTTOM - 9)
        a.sprite(art.SPRITES[pose], 6, GOHAN_SCENE_Y, scale=2)
    else:
        field(a, sun=(30, 84))
        if i == 4:   # wake-up sparkle
            for (x, y) in ((64, 116), (92, 112), (98, 128)):
                a.sprite(art.SPRITES["star"], x, y)
        a.sprite(art.SPRITES[pose], 8, GOHAN_SCENE_Y, scale=2)
        a.sprite(art.SPRITES["wally"], 60, FIELD_BOTTOM - 42 + 2, scale=2)
    skip_button(a)
    speaker_bar(a, speaker, name)
    finish(a, f"12-story-{i + 1}-{scene}.png", text)


def title():
    """12-title-start.png: Gohan left, Wally centre, a tomato plant right (amends 01-title)."""
    a = Art(W, H)
    ground = 176
    B.sky(a, ground)
    for (x, y) in [(10, 8), (88, 12), (6, 58), (94, 48), (84, 100)]:
        a.sprite(art.SPRITES["star"], x, y)
    for (x, y) in [(30, 6), (80, 4), (6, 26), (100, 30), (92, 70), (12, 92)]:
        a.put(x, y, C["glowLight"])
    a.rect(0, ground, W, H - ground, C["sand"])
    a.rect(0, ground, W, 3, C["leaf"])
    for x in range(W):
        if x % 3 == 0:
            a.put(x, ground - 1, C["leaf"])
        a.put(x, ground + 3, C["leafDark"] if x % 2 else C["leaf"])
    for y in range(ground + 8, H, 6):
        for x in range((y // 6) % 5, W, 9):
            a.put(x, y, C["paper"])
    a.text("WALLY", (W - B.text_width("WALLY", 2)) // 2, 18, C["glow"], scale=2, shadow=C["ink"])
    a.text("LEARNS", (W - B.text_width("LEARNS", 2)) // 2, 36, C["glowLight"], scale=2, shadow=C["ink"])
    B.network(a, 38, 76)
    a.sprite(art.SPRITES["gohan"], 0, ground - 56 + 2, scale=2)          # title.gohan
    a.sprite(art.SPRITES["wally"], 38, ground - 21 * 3 + 2, scale=3)     # title.wally
    a.sprite(art.SPRITES["tomatoPlant"], 88, ground - 24)                # plant, soil mound on the grass
    a.sprite(art.SPRITES["sprout"], 30, ground - 5)
    bw, bh = 54, 17
    bx, by = (W - bw) // 2, 192
    a.panel(bx, by, bw, bh, C["teal"], C["tealDark"])
    a.rect(bx + 2, by + 1, bw - 4, 1, C["tealLight"])
    a.text("START", bx + (bw - B.text_width("START")) // 2, by + 4, C["ink"])
    path = os.path.join(B.OUT_SCREENS, "12-title-start.png")
    a.export(path, EXPORT)
    img = Image.open(path)
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(ROUNDED, 54)
    t = "Teach a tiny robot brain"
    d.text(((img.width - d.textlength(t, font=f)) / 2, 56 * EXPORT), t, fill=C["ink"], font=f)
    f2 = ImageFont.truetype(B.ROUNDED_REG, 40)
    t2 = "About 3 minutes · works offline"
    d.text(((img.width - d.textlength(t2, font=f2)) / 2, 212 * EXPORT), t2, fill=C["ink"], font=f2)
    img.save(path)


def build_all():
    sheet(); opening1(); opening2(); opening3()
    for i in range(len(STORY)):
        story(i)
    title()
    print("gohan refs ok")
