"""Single source of truth for AI RPG pixel art: palette, sprites, pixel font.

Everything here is original art drawn as character grids.
`build_assets.py` turns it into PNGs (design/sprites, design/screens) and Swift
files (design/tokens) that the Dev copies into the app.
"""

# ---------------------------------------------------------------- palette
# name -> (hex, sprite key char or None, role)
PALETTE = [
    ("ink",        "#2B2140", "K", "Outlines, primary text"),
    ("night",      "#3D2E5C", "S", "Robot screen, dark panels"),
    ("dusk",       "#6B4E9B", "P", "Sky top, secondary text on light"),
    ("lavender",   "#B7A6E0", "V", "Sky middle, disabled"),
    ("cream",      "#FFF4DF", "c", "App background"),
    ("paper",      "#FBE3BE", "p", "Panels, cards"),
    ("sand",       "#E8C690", "s", "Panel shade, ground"),
    ("teal",       "#4FC3C9", "T", "Robot body, primary action"),
    ("tealLight",  "#A8F0EC", "t", "Robot highlight"),
    ("tealDark",   "#2E8A99", "D", "Robot shade, pressed"),
    ("glow",       "#FFD45C", "Y", "Neuron active, robot bulb"),
    ("glowLight",  "#FFF3B0", "y", "Robot eyes, neuron core"),
    ("coral",      "#FF8C6B", "C", "Cheeks, negative weight, oops meter"),
    ("appleRed",   "#E8505B", "R", "Red apple"),
    ("appleRedShade", "#B03049", "r", "Red apple shade"),
    ("appleOrange", "#F7A541", "O", "Orange (half-ripe) apple"),
    ("appleOrangeShade", "#C9702E", "o", "Orange apple shade"),
    ("leaf",       "#5FBF77", "L", "Leaves, success"),
    ("leafDark",   "#2F7D5B", "l", "Leaf shade, success text"),
    ("appleGreen", "#B5DB6A", "u", "Green (unripe) apple"),
    ("wood",       "#8A5A3C", "B", "Basket and crate wood"),
    ("woodDark",   "#5C3A2A", "b", "Wood shade"),
    ("stone",      "#B9B3C9", "G", "Robot feet, inactive neuron"),
    ("white",      "#FFFFFF", "w", "Shine pixels"),
]
KEY = {k: h for (_, h, k, _) in PALETTE}

# ---------------------------------------------------------------- robot "Pip"
# 16 x 21. Face rows 8-11 (interior cols 4..11) and bulb rows 1-2 change per mood.
_PIP_BASE = [
    "......KKKK......",  # 0
    ".....KyyYYK.....",  # 1 bulb
    ".....KYYYYK.....",  # 2 bulb
    "......KKKK......",  # 3
    ".......KK.......",  # 4 antenna
    "..KKKKKKKKKKKK..",  # 5
    ".KttttttttttttK.",  # 6
    ".KtKKKKKKKKKKDK.",  # 7 screen frame
    ".KtKSSSSSSSSKDK.",  # 8 face
    ".KtKSSSSSSSSKDK.",  # 9 face
    ".KtKSSSSSSSSKDK.",  # 10 face
    ".KCKSSSSSSSSKCK.",  # 11 face + cheeks
    ".KtKKKKKKKKKKDK.",  # 12
    ".KDDDDDDDDDDDDK.",  # 13
    "..KKKKKKKKKKKK..",  # 14
    "...KKKKKKKKKK...",  # 15 body
    ".KTKTTtYYtTTKTK.",  # 16 arms + chest light
    "..KKTTTTTTTDKK..",  # 17
    "...KKKKKKKKKK...",  # 18
    "....KGK..KGK....",  # 19 feet
    "....KKK..KKK....",  # 20
]

_FACES = {  # 4 rows x 8 interior pixels
    "idle":     ["SSSSSSSS", "SySSSSyS", "SySSSSyS", "SSSyySSS"],
    "happy":    ["SSSSSSSS", "SySSSSyS", "ySySSySy", "SSyyyySS"],
    "thinking": ["SSySSSyS", "SSySSSyS", "SSSSSSSS", "SSSSyySS"],
    "confused": ["SSSSSSSS", "SySSSSSS", "SySSSyyy", "SSySySSS"],
    "sleeping": ["SSSSSSSS", "SSSSSSSS", "SyySSyyS", "SSSSSSSS"],
    "blink":    ["SSSSSSSS", "SSSSSSSS", "yySSSSyy", "SSSyySSS"],
}
_BULBS = {
    "idle":     ["KyyYYK", "KYYYYK"],
    "happy":    ["KyyyyK", "KYYYYK"],
    "thinking": ["KyyyyK", "KyyyyK"],
    "confused": ["KYYYYK", "KYYYYK"],
    "sleeping": ["KGGGGK", "KGGGGK"],
    "blink":    ["KyyYYK", "KYYYYK"],
}


def _pip(mood):
    rows = list(_PIP_BASE)
    for i, face in enumerate(_FACES[mood]):
        r = rows[8 + i]
        rows[8 + i] = r[:4] + face + r[12:]
    for i, bulb in enumerate(_BULBS[mood]):
        r = rows[1 + i]
        rows[1 + i] = r[:5] + bulb + r[11:]
    if mood == "sleeping":  # chest light off too
        rows[16] = rows[16].replace("YY", "GG")
    return rows


# ---------------------------------------------------------------- fruit 12x12
_APPLE = [
    "......KK....",
    ".....KLLK...",
    "..KKKKKLKK..",
    ".KRRRRRRRRK.",
    "KRRwwRRRRRRK",
    "KRRwRRRRRRRK",
    "KRRRRRRRRRrK",
    "KRRRRRRRRRrK",
    "KRRRRRRRRrrK",
    ".KRRRRRRrrK.",
    "..KKrrrrKK..",
    "....KKKK....",
]


def _recolor(rows, mapping):
    return ["".join(mapping.get(ch, ch) for ch in r) for r in rows]


# damage (spec 013, second input): each hole is an ink pit with a woodDark bruise rim above and
# to its left (light from the top-left, so the rim is the shaded inner wall). Holes sit on a
# diagonal, never side by side, so they never read as a face.
# Few: 2 pits, shine kept.  Many: 5 pits + one brown bruise patch, shine gone (dull, eaten).
_DMG_FEW = [(6, 8), (8, 4)]                          # (row, col) of each pit
_DMG_MANY = [(4, 7), (5, 3), (7, 7), (8, 3), (9, 5)]
_BRUISE_MANY = [(6, 7), (6, 8), (7, 6), (7, 8), (8, 6), (8, 7), (8, 8)]   # one brown patch round a pit


def _damaged(rows, pits, bruise=(), shine=None):
    rows = [list(r) for r in rows]
    if shine is not None:
        rows = [[shine if ch == "w" else ch for ch in r] for r in rows]
    for (y, x) in bruise:
        rows[y][x] = "B"
    for (y, x) in pits:
        rows[y][x] = "K"
    for (y, x) in pits:
        for (ry, rx) in ((y - 1, x), (y, x - 1)):
            if ry >= 3 and rows[ry][rx] not in "K.B":
                rows[ry][rx] = "b"
    return ["".join(r) for r in rows]


# ---------------------------------------------------------------- small props
_NEURON_ON = [
    "..KKKK..",
    ".KYYYYK.",
    "KYyyyYYK",
    "KYywyYYK",
    "KYyyyYYK",
    "KYYYYYYK",
    ".KYYYYK.",
    "..KKKK..",
]
_NEURON_OFF = _recolor(_NEURON_ON, {"Y": "G", "y": "V", "w": "V"})

# spec 010: five brightness levels. The glow fills the neuron from the bottom
# like a gauge (0 empty, 2 half, 4 full with a light core + shine), so 2 and 4 read
# apart at a glance. Halo ticks (drawn by the view) only at levels 3 and 4.
_NEURON_FILL_ROWS = {0: 0, 1: 1, 2: 3, 3: 5, 4: 6}   # lit interior rows (of 6), bottom up


def _neuron_level(level):
    if level == 4:
        return list(_NEURON_ON)
    rows = []
    lit_from = 7 - _NEURON_FILL_ROWS[level]   # interior rows are 1..6
    for j, (on, off) in enumerate(zip(_NEURON_ON, _NEURON_OFF)):
        if 1 <= j <= 6 and j >= lit_from:
            r = on.replace("w", "Y").replace("y", "Y")   # bright core + shine only at 4
            rows.append(r)
        else:
            rows.append(off)
    return rows

_BASKET = [  # 14 x 9, ripe goes here
    "..KKKKKKKKKK..",
    ".KssssssssssK.",
    "KKKKKKKKKKKKKK",
    "KsBsBsBsBsBsBK",
    ".KsBsBsBsBsBK.",
    ".KBsBsBsBsBsK.",
    ".KsBsBsBsBsBK.",
    "..KbbbbbbbbK..",
    "...KKKKKKKK...",
]
_CRATE = [  # 14 x 11, "Not yet" goes here
    "KKKKKKKKKKKKKK",
    "KssssssssssssK",
    "KbbbbbbbbbbbbK",
    "KKKKKKKKKKKKKK",
    "KsKssssssssKsK",
    "KsKssssssssKsK",
    "KbKbbbbbbbbKbK",
    "KKKKKKKKKKKKKK",
    "KsKssssssssKsK",
    "KbKbbbbbbbbKbK",
    "KKKKKKKKKKKKKK",
]
_HEART = [
    ".KK.KK.",
    "KCCKCCK",
    "KCwCCCK",
    "KCCCCCK",
    ".KCCCK.",
    "..KCK..",
    "...K...",
]
_STAR = [
    "..K..",
    ".KyK.",
    "KyyyK",
    ".KyK.",
    "..K..",
]
# taught-apple agreement badges (Train): shape carries the meaning, not colour
_MARK_YES = [
    ".KKKKKKK.",
    "KtttttttK",
    "KtttttKtK",
    "KttttKKtK",
    "KtKtKKttK",
    "KtKKKtttK",
    "KttKttttK",
    "KtttttttK",
    ".KKKKKKK.",
]
_MARK_NO = [
    ".KKKKKKK.",
    "KCCCCCCCK",
    "KCKCCCKCK",
    "KCCKCKCCK",
    "KCCCKCCCK",
    "KCCKCKCCK",
    "KCKCCCKCK",
    "KCCCCCCCK",
    ".KKKKKKK.",
]

_SPROUT = [
    "LL...LL",
    "LlL.LlL",
    ".LLlLL.",
    "...l...",
    "...l...",
]
SPRITES = {
    "pip": _pip("idle"),
    "pipHappy": _pip("happy"),
    "pipThinking": _pip("thinking"),
    "pipConfused": _pip("confused"),
    "pipSleeping": _pip("sleeping"),
    "pipBlink": _pip("blink"),
    "appleRed": _APPLE,
    "appleOrange": _recolor(_APPLE, {"R": "O", "r": "o"}),
    "appleGreen": _recolor(_APPLE, {"R": "u", "r": "L", "w": "u"}),  # matte: no shine
    "appleRedFew": _damaged(_APPLE, _DMG_FEW),
    "appleOrangeFew": _damaged(_recolor(_APPLE, {"R": "O", "r": "o"}), _DMG_FEW),
    "appleGreenFew": _damaged(_recolor(_APPLE, {"R": "u", "r": "L", "w": "u"}), _DMG_FEW),
    "appleRedMany": _damaged(_APPLE, _DMG_MANY, _BRUISE_MANY, shine="R"),
    "appleOrangeMany": _damaged(_recolor(_APPLE, {"R": "O", "r": "o"}), _DMG_MANY, _BRUISE_MANY, shine="O"),
    "appleGreenMany": _damaged(_recolor(_APPLE, {"R": "u", "r": "L", "w": "u"}), _DMG_MANY, _BRUISE_MANY),
    "neuronOn": _NEURON_ON,
    "neuronOff": _NEURON_OFF,
    "neuron0": _neuron_level(0),
    "neuron1": _neuron_level(1),
    "neuron2": _neuron_level(2),
    "neuron3": _neuron_level(3),
    "neuron4": _neuron_level(4),
    "basket": _BASKET,
    "crate": _CRATE,
    "heart": _HEART,
    "star": _STAR,
    "sprout": _SPROUT,
    "markYes": _MARK_YES,
    "markNo": _MARK_NO,
}

# ---------------------------------------------------------------- pixel font 5x7
# Original bitmap glyphs for headings/logo only (body text uses SF Rounded for Dynamic Type).
FONT = {
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####"],
    "J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
    "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
    "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
    "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
    "6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
    " ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
    "!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
    "?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
    ".": [".....", ".....", ".....", ".....", ".....", ".....", "..#.."],
    ",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
    "'": ["..#..", "..#..", ".#...", ".....", ".....", ".....", "....."],
    "-": [".....", ".....", ".....", ".###.", ".....", ".....", "....."],
    ":": [".....", "..#..", ".....", ".....", ".....", "..#..", "....."],
    "%": ["##..#", "##..#", "...#.", "..#..", ".#...", "#..##", "#..##"],
}

for _name, _rows in SPRITES.items():
    _w = len(_rows[0])
    assert all(len(r) == _w for r in _rows), (_name, [len(r) for r in _rows])
    assert all(ch == "." or ch in KEY for r in _rows for ch in r), _name
for _g, _rows in FONT.items():
    assert len(_rows) == 7 and all(len(r) == 5 for r in _rows), _g
