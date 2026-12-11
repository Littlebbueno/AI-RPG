"""Single source of truth for AI RPG pixel art: palette, sprites, pixel font.

Everything here is original art drawn as character grids.
`build_assets.py` turns it into PNGs (design/sprites, design/screens) and Swift
files (design/tokens) that the Dev copies into the app.
"""

# ---------------------------------------------------------------- palette
# name -> (hex, sprite key char or None, role)
PALETTE = [
    ("ink",        "#2B2140", "K", "Outlines, primary text"),
    ("night",      "#3D2E5C", "S", "Wally's screen, dark panels"),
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
    ("tomatoRed",   "#E8505B", "R", "Ripe tomato"),
    ("tomatoRedShade", "#B03049", "r", "Ripe tomato shade"),
    ("tomatoOrange", "#F7A541", "O", "Turning (half-ripe) tomato"),
    ("tomatoOrangeShade", "#C9702E", "o", "Turning tomato shade"),
    ("leaf",       "#5FBF77", "L", "Leaves, success"),
    ("leafDark",   "#2F7D5B", "l", "Leaf shade, success text"),
    ("tomatoGreen", "#B5DB6A", "u", "Green (unripe) tomato"),
    ("wood",       "#8A5A3C", "B", "Basket and crate wood"),
    ("woodDark",   "#5C3A2A", "b", "Wood shade"),
    ("stone",      "#B9B3C9", "G", "Robot feet, inactive neuron"),
    ("white",      "#FFFFFF", "w", "Shine pixels"),
    # round 3: Gohan and the tomato farm
    ("skin",       "#EDC39C", "k", "Gohan's skin"),
    ("skinShade",  "#C98F6B", "h", "Gohan's skin shade"),
    ("indigo",     "#4E5BA6", "I", "Gohan's work shirt"),
    ("indigoDark", "#343F7E", "i", "Shirt shade"),
    ("bruise",     "#7A3F4A", "n", "Bruised tomato patch, rot"),
    ("mold",       "#9EA57E", "m", "Mould spots on a rotten tomato"),
]
KEY = {k: h for (_, h, k, _) in PALETTE}

# ---------------------------------------------------------------- robot "Wally" (was Pip; same drawing)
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


def _recolor(rows, mapping):
    return ["".join(mapping.get(ch, ch) for ch in r) for r in rows]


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
# taught-tomato agreement badges (Train): shape carries the meaning, not colour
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
# ---------------------------------------------------------------- tomatoes 12x12 (spec 010)
# Same grid as the old apples. Wider and flatter body with a 5-leaf calyx star on top, so
# it reads as a tomato even in silhouette. Without colour the three still read apart:
#   red    = plain glossy body with a shine
#   orange = shine + mottled green "shoulders" around the calyx (a turning tomato)
#   green  = matte (no shine) with pale vertical streaks
_TOMATO = [
    ".....KK.....",
    "...K.Kl.K...",
    "..KlKlLKlK..",
    ".KRRlLLlRRK.",
    "KRwRRlRRRRRK",
    "KRwRRRRRRRRK",
    "KRRRRRRRRRrK",
    "KRRRRRRRRRrK",
    "KRRRRRRRRrrK",
    ".KRRRRRRrrK.",
    "..KKrrrrKK..",
    "....KKKK....",
]
_TOMATO_ORANGE = _recolor(_TOMATO, {"R": "O", "r": "o"})
_TOMATO_ORANGE[3] = ".KuulLLluuK."
_TOMATO_ORANGE[4] = "KOwuOlOuOOOK"
_TOMATO_ORANGE[5] = "KOwOOuOOOOOK"
_TOMATO_GREEN = _recolor(_TOMATO, {"R": "u", "r": "L", "w": "u"})
for _y in (5, 6, 7, 8):  # pale streaks
    _r = list(_TOMATO_GREEN[_y]); _r[3] = "y"; _r[7] = "y"; _TOMATO_GREEN[_y] = "".join(_r)

# holes (spec 011, third input): each hole is an ink pit with a bruise "crater rim" above and
# to its left (light comes from the top-left, so the rim is the shaded inner wall).
# Holes are scattered on a diagonal, never side by side, so they never read as a face.
_HOLES_FEW = [(5, 8), (8, 4)]                      # (row, col) of each pit
_HOLES_MANY = [(4, 8), (5, 4), (6, 9), (7, 6), (8, 3), (9, 8)]


def _with_holes(rows, holes):
    rows = [list(r) for r in rows]
    for (y, x) in holes:
        rows[y][x] = "K"
    for (y, x) in holes:
        for (ry, rx) in ((y - 1, x), (y, x - 1)):
            if ry >= 4 and rows[ry][rx] not in "K.":
                rows[ry][rx] = "n"
    return ["".join(r) for r in rows]


_TOMATO_BRUISED = list(_TOMATO)
_TOMATO_BRUISED[5] = "KRwRRRnnRRRK"   # soft oval bruise, off-centre
_TOMATO_BRUISED[6] = "KRRRRnnnnRrK"
_TOMATO_BRUISED[7] = "KRRRRnnnnRrK"
_TOMATO_BRUISED[8] = "KRRRRRnnRrrK"
_TOMATO_ROTTEN = [  # dull, sagging, brown calyx, mould spots
    "............",
    "...b.bb.b...",
    "..KbKbbKbK..",
    ".KrrbbbbrnK.",
    "KrmmrbrrrnnK",
    "KrmmrrrrnnnK",
    "KrrrrrrrrnnK",
    "KrrrmmrrrnnK",
    "KrrrrmmmnnnK",
    ".KrrrrrnnnK.",
    "..KKnnnnKK..",
    "....KKKK....",
]

# diagram input icons, 7x7, drawn left of each input neuron (shape carries meaning)
_ICON_COLOR = [   # half red, half green tomato = "how ripe / how red"
    "..K.K..",
    ".KKlKK.",
    "KRRuuuK",
    "KRRuuuK",
    "KRRuuuK",
    ".KRuuK.",
    "..KKK..",
]
_ICON_SIZE = [
    "...KKK.",
    "..KRRRK",
    "KK.KRRK",
    "KRK.KK.",
    "KK.....",
    ".......",
    ".......",
]
_ICON_HOLES = [   # small tomato with three ink pits = "how many holes" (spec 011 holesIcon)
    "..KlK..",
    ".KRLRK.",
    "KRRRKRK",
    "KRKRRRK",
    "KRRRKRK",
    ".KRRRK.",
    "..KKK..",
]

# ---------------------------------------------------------------- round 3: Gohan 18x28
# Kind, wise, tired old farmer. Round face, small dot eyes (never slits or lines) under bushy
# white brows, bald crown with silver hair at the sides, soft white beard, indigo work shirt,
# sand apron with a tomato in the pocket, wooden cane. No hat, no caricature.
# Moods change brows, cheeks, mouth and pose only; the eyes always stay round dots.
_GOHAN_BASE = [
    "......KKKKKK......",  # 0
    "....KKkkkkkkKK....",  # 1 crown
    "...KkkkwwkkkkkK...",  # 2 shine
    "..KwkkkkkkkkkkwK..",  # 3 silver sides
    "..KwwkkkkkkkkwwK..",  # 4
    ".KhwwwwkkkkwwwwhK.",  # 5 bushy brows + ears
    ".KhkkkkkkkkkkkkhK.",  # 6
    ".KhkkKkkkkkkKkkhK.",  # 7 eyes (dots)
    "..KkkKkkkkkkKkkK..",  # 8
    "..KkCCkkhhkkCCkK..",  # 9 cheeks + nose
    "..KkwwwwwwwwwwkK..",  # 10 moustache
    "..KwwwKwwwwKwwwK..",  # 11 soft smile in the beard
    "...KwwwKKKKwwwK...",  # 12
    "....KwwwwwwwwK....",  # 13 beard
    ".....KKwwwwKK.....",  # 14 beard tip
    "...KIIIIKwwKIIIIK.",  # 15 shoulders
    "..KIIIIsssssIIIK..",  # 16 apron bib
    "..KIIIsssssssIIK..",  # 17
    "..KIKIsssRsssIKIK.",  # 18 arms, tomato in the pocket
    "..KIKIssbbbssIKIKB",  # 19 pocket edge, cane
    "..KiKIsssssssIKiKB",  # 20
    "..KkkKsssssssKkkKB",  # 21 hands (right hand on the cane)
    "...KKKsssssssKKK.B",  # 22
    ".....KbbbbbbbK...B",  # 23 trousers
    ".....KbbbKbbbK...B",  # 24
    ".....KbbbKbbbK...B",  # 25
    "....KKKKK.KKKKK..B",  # 26 shoes
    "....KKKKK.KKKKK..b",  # 27
]

_GOHAN_FACE = {  # row overrides per mood
    "idle": {},
    "talk": {
        11: "..KwwwwKCCKwwwwK..",   # open mouth
        12: "...KwwwwKKwwwwK...",
    },
    "happy": {
        4: "..KwwwwkkkkwwwwK..",    # brows lifted
        5: ".KhkkkkkkkkkkkkhK.",
        9: "..KCCCkkhhkkCCCK..",    # big rosy cheeks
        11: "..KwwKCCCCCCKwwK..",   # wide open smile
        12: "...KwwKKKKKKwwK...",
    },
    "tired": {
        5: ".KhkkwwkkkkwwkkhK.",    # brows droop outward
        6: ".KhkwkkkkkkkkwkhKt",    # + a sweat drop
        7: ".KhkkKkkkkkkKkkhKt",
        9: "..KkhhkkhhkkhhkK..",    # tired shade under the eyes, no blush
        11: "..KwwwwwKKwwwwwK..",   # small flat mouth
        12: "...KwwwwwwwwwwK...",
    },
    "thinking": {
        4: "..KwwkkkkkkwwwwK..",    # one brow up
        5: ".KhwwwwkkkkkkkkhK.",
        7: ".KhkkkKkkkkkkKkhK.",    # eyes glance up-right
        8: "..KkkkkkkkkkkkkK..",
        11: "..KwwwwwKKwwwwwK..",
        12: "...KwwwwwwwwwwK...",
        13: "...KkkKwwwwwwK....",   # hand strokes the beard
        14: "...KkkKwwwwKK.....",
        15: "...KIIKKwwKIIIIK.",
        16: "..KIIIIsssssIIIK..",
        18: "..KIIIsssRsssIKIK.",
        19: "..KIIIssbbbssIKIKB",
        20: "..KIIIsssssssIKiKB",
        21: "..KIIIsssssssKkkKB",
    },
}


def _gohan(mood):
    rows = list(_GOHAN_BASE)
    for y, r in _GOHAN_FACE[mood].items():
        rows[y] = r.ljust(18, ".")
    assert all(len(r) == 18 for r in rows), mood
    return rows


def _gohan_portrait(mood):
    """Head and shoulders (18x20) for the dialogue bar, same 2x scale as Wally."""
    return _gohan(mood)[:19] + ["..KKKKKKKKKKKKKK.."]


# ---------------------------------------------------------------- round 3: the farm
_TOMATO_PLANT = [  # 16x26, a staked vine with fruit; '#' rows trimmed by _plant()
    ".......BK.......",
    ".......BK.......",
    "....LL.BKLL.....",
    "...LlLLBLLlL....",
    "....LlLBLlL.....",
    "..KKK.lBl.KKK...",
    ".KwRRK.Bl.KwRK..",
    ".KRRRK.BlLKRRK..",
    ".KRRrK.BLlKRrK..",
    "..KKK.LBlLlKK...",
    "...LLlLBKLL.....",
    "..LlLL.BKlLLL...",
    "...L..lBl.LlL...",
    "......lBKKK.....",
    "...KKKLBKRRK....",
    "..KwRRKBKwRrK...",
    "..KRRrKBKRrrK...",
    "...KKKlBlKKK....",
    "....LLlBLlLL....",
    "...LlL.BK.LlL...",
    "....L..BK..L....",
    ".......BK.......",
    "......lBKl......",
    ".....llBKll.....",
    "...bbbbbbbbbb...",
    "..bbbbbbbbbbbb..",
]


def _plant(colors):
    return _recolor(_TOMATO_PLANT, colors)


_SOIL_ROW = [  # 16x6 tile, repeats horizontally: furrowed soil
    "bbbbbbbbbbbbbbbb",
    "bBBbbbBBBbbbBBbb",
    "BBBBBBBBBBBBBBBB",
    "BsBBBBBBsBBBBBBB",
    "BBBBBsBBBBBBBsBB",
    "bbbbbbbbbbbbbbbb",
]
_FENCE = [  # 16x10 tile, repeats: low wooden fence
    ".KK......KK.....",
    "KBBK....KBBK....",
    "KBbKKKKKKBbKKKKK",
    "KBbBBBBBBBbBBBBB",
    "KBbbbbbbbBbbbbbb",
    "KBbKKKKKKBbKKKKK",
    "KBbBBBBBBBbBBBBB",
    "KBbbbbbbbBbbbbbb",
    "KBbK....KBbK....",
    "KKKK....KKKK....",
]
_WRENCH = [  # 9x9, Gohan's workbench tool for building Wally
    ".KK......",
    "KGGK.....",
    "KG.GK....",
    ".KGGGK...",
    "..KGGGK..",
    "...KGGGK.",
    "....KGGGK",
    ".....KGGK",
    "......KK.",
]

SPRITES = {
    "wally": _pip("idle"),
    "wallyHappy": _pip("happy"),
    "wallyThinking": _pip("thinking"),
    "wallyConfused": _pip("confused"),
    "wallySleeping": _pip("sleeping"),
    "wallyBlink": _pip("blink"),
    "tomatoRed": _TOMATO,
    "tomatoOrange": _TOMATO_ORANGE,
    "tomatoGreen": _TOMATO_GREEN,
    "tomatoRedFew": _with_holes(_TOMATO, _HOLES_FEW),
    "tomatoOrangeFew": _with_holes(_TOMATO_ORANGE, _HOLES_FEW),
    "tomatoGreenFew": _with_holes(_TOMATO_GREEN, _HOLES_FEW),
    "tomatoRedMany": _with_holes(_TOMATO, _HOLES_MANY),
    "tomatoOrangeMany": _with_holes(_TOMATO_ORANGE, _HOLES_MANY),
    "tomatoGreenMany": _with_holes(_TOMATO_GREEN, _HOLES_MANY),
    "holesIcon": _ICON_HOLES,
    "tomatoBruised": _TOMATO_BRUISED,
    "tomatoRotten": _TOMATO_ROTTEN,
    "gohan": _gohan("idle"),
    "gohanTalk": _gohan("talk"),
    "gohanHappy": _gohan("happy"),
    "gohanTired": _gohan("tired"),
    "gohanThinking": _gohan("thinking"),
    "gohanPortrait": _gohan_portrait("idle"),
    "gohanPortraitTalk": _gohan_portrait("talk"),
    "gohanPortraitHappy": _gohan_portrait("happy"),
    "gohanPortraitTired": _gohan_portrait("tired"),
    "gohanPortraitThinking": _gohan_portrait("thinking"),
    "tomatoPlant": _plant({}),
    "tomatoPlantGreen": _plant({"R": "u", "r": "L", "w": "u"}),
    "soil": _SOIL_ROW,
    "fence": _FENCE,
    "wrench": _WRENCH,
    "neuronOn": _NEURON_ON,
    "neuronOff": _NEURON_OFF,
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
