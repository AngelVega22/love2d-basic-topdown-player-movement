#!/usr/bin/env python3
"""Hand-drawn pixel art, authored as character maps (one char = one pixel).

Run from the repo root:  python3 tools/gen_art.py
It overwrites the enemy, tree and ground sheets that gen_assets.py makes.
Edit the maps below to redraw any sprite. '.' is transparent, 'o' is outline.
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def hexc(h):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255)


def render(rows, pal, w=None, h=None, ox=0, oy=0):
    rows = [r for r in rows if r is not None]
    w = w or max(len(r) for r in rows)
    h = h or len(rows)
    a = np.zeros((h, w, 4), dtype=np.uint8)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in ".  ":
                continue
            if c not in pal:
                raise SystemExit(f"unknown char {c!r} at row {y}: {r}")
            if 0 <= y + oy < h and 0 <= x + ox < w:
                a[y + oy, x + ox] = pal[c]
    return Image.fromarray(a)


def check(name, rows, width):
    for i, r in enumerate(rows):
        if len(r) != width:
            raise SystemExit(f"{name} row {i} has width {len(r)} != {width}: {r!r}")


def strip(frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def out(*p):
    path = os.path.join(ROOT, *p)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def place(rows_parts, w, h, x, y, pal):
    """Stack several row blocks (list of lists) vertically into a w*h canvas at (x, y)."""
    rows = [r for part in rows_parts for r in part]
    return render(rows, pal, w, h, x, y)


# ---------------------------------------------------------------------------
# SLIME  16x16, 4 frames (squash / stretch)
# ---------------------------------------------------------------------------
SLIME_PAL = {k: hexc(v) for k, v in {
    "o": "#16301f", "L": "#d4ffd0", "h": "#7ff08a", "g": "#46c95c",
    "s": "#2c9a4c", "d": "#1c6a3e", "w": "#ffffff", "k": "#10201a", "m": "#10201a", "p": "#ff8fa3",
}.items()}

SLIME_TALL = [
    "......oooo......",
    "....oohhhhoo....",
    "...ohLLhhhhgo...",
    "..ohLLhhhhhhgo..",
    "..ohLhhhhhhhgo..",
    ".ohhhhhhhhhhggo.",
    ".ohhwwhhhwwhggo.",
    ".ohhwkhhhwkhggo.",
    ".oghhhhhhhhhgso.",
    ".ogphhhmmhhpgso.",
    ".ogghhhhhhhgsso.",
    ".oggsddsggggsso.",
    "..osgggggggssdo.",
    "..oodddsssdddoo.",
    "....oooooooooo..",
    "................",
]
SLIME_MID = [
    "................",
    "......oooo......",
    "....oohhhhoo....",
    "...ohLLhhhhgo...",
    "..ohLLhhhhhhgo..",
    ".ohLhhhhhhhhhgo.",
    ".ohhhhhhhhhhggo.",
    ".ohhwwhhhwwhggo.",
    ".ohhwkhhhwkhggo.",
    ".oghhhhhhhhhgso.",
    ".ogphhhmmhhpgso.",
    ".oggsddsggggsso.",
    "..osgggggggssdo.",
    "..oodddsssdddoo.",
    "....oooooooooo..",
    "................",
]
SLIME_SQUAT = [
    "................",
    "................",
    "................",
    ".....oooooo.....",
    "...ooohhhhooo...",
    "..ohLLhhhhhhgo..",
    ".ohLLhhhhhhhhgo.",
    "ohhhhhhhhhhhhggo",
    "ohhhwwhhhhwwhggo"[:16],
    "ohhhwkhhhhwkhggo"[:16],
    "oghhhhhhhhhhhgso",
    "ogphhhhmmhhhpgso",
    "ogggsddsgggggsso",
    "osgggggggggggsdo",
    ".oodddsssssdddo.",
    "...oooooooooo...",
]


def slime_frames():
    for n, r in (("tall", SLIME_TALL), ("mid", SLIME_MID), ("squat", SLIME_SQUAT)):
        check("slime " + n, r, 16)
    seq = [SLIME_MID, SLIME_TALL, SLIME_MID, SLIME_SQUAT]
    return strip([render(r, SLIME_PAL, 16, 16) for r in seq])


# ---------------------------------------------------------------------------
# BAT  18x16, 4 frames (wing flap)
# ---------------------------------------------------------------------------
BAT_PAL = {k: hexc(v) for k, v in {
    "o": "#1d1030", "a": "#c28cf2", "b": "#9a5fd6", "c": "#6d3aa8", "d": "#472072",
    "e": "#ff4f5e", "w": "#ffffff", "y": "#ffd34d", "p": "#ffb0c8",
}.items()}

# Body (centre columns 5..12), drawn once; wings are separate per frame.
BAT_HALF = {
    "up": [
        "o.......", "oo......", "occo....", "ocdcco..", "oacdcco.", "oabcdcco",
        ".oabcdco", "..oobbcc", "....ooba", "......oo", "........", "........",
    ],
    "mid": [
        "........", "........", "ooo.....", "ocdooo..", "oacdccoo", "obbcdcdo",
        ".oabbcdc", "..ooabbc", "....ooaa", "......oo", "........", "........",
    ],
    "down": [
        "........", "........", "........", "........", "........", "..oo....",
        ".ocdoo..", "ocdcbcoo", "oacdcbbc", ".ooabccc", "...ooobb", ".......o",
    ],
}
BAT_BODY = [
    "oo.....oo",
    "opo...opo",
    "opaoooapo",
    "oaaaaaaao",
    "oaeeaeeao",
    "oaaaaaaao",
    "oaawwwaao",
    ".oabbbao.",
    "..obbbo..",
    ".oodddoo.",
    ".o.o.o.o.",
]


def bat_frame(pose):
    half = BAT_HALF[pose]
    rows = []
    for r in half:
        rows.append("." * 2 + r + r[::-1] + "." * 2)
    rows = ["." * 20] * 2 + rows + ["." * 20] * 2     # 16 rows
    img = render(rows, BAT_PAL, 20, 16)
    body = render(BAT_BODY, BAT_PAL, 9, len(BAT_BODY))
    img.alpha_composite(body, (5, 3))
    return img.crop((1, 0, 19, 16))


def bat_frames():
    return strip([bat_frame(p) for p in ("up", "mid", "down", "mid")])


# ---------------------------------------------------------------------------
# SKELETON ARCHER 18x18, 4 frames, faces RIGHT
# ---------------------------------------------------------------------------
SK_PAL = {k: hexc(v) for k, v in {
    "o": "#1b1830", "w": "#f6efd9", "b": "#d9cfae", "s": "#a79d82", "d": "#5a5242",
    "e": "#ff4a4a", "k": "#1b1226", "t": "#9a6a38", "u": "#caa266", "r": "#c9433a", "c": "#d8e2f0",
    "G": "#4b9a74", "g": "#33755a", "n": "#234f40", "q": "#6b4a2a", "Q": "#8a6038", "y": "#e8c040",
}.items()}

SK_BODY = [
    "......oooooo......",
    ".....oGGGGGgo.....",
    "....oGGggggggo....",
    "...oGGgwwwwwgno...",
    "...oGgwwwwwwwgo...",
    "...oGgwekwwekgo...",
    "....ogwekwwekwo...",
    "....onowwwwwono...",
    ".....oowkkwoo.....",
    "..rq.onGgwwgGno...",
    ".rqQoGGgbwsbggGo..",
    ".oqQoGgsbwsbsggo..",
    "..oQoggybyyyggno..",
    "...ooGgsbwsbggno..",
    "....oogdbwsdgnoo..",
]
SK_BOW = [
    ".tt..",
    "cc.tu",
    "c..tu",
    "c..tu",
    "c..tu",
    "c..tu",
    "cc.tu",
    ".tt..",
]
SK_LEGS_A = [
    ".....obw..wbo.....",
    ".....odo..odo.....",
    "....ooqo..oqoo....",
]
SK_LEGS_B = [
    "......obwwbo......",
    "......odoodo......",
    ".....ooqooqoo.....",
]
SK_LEGS_C = [
    "....owb....bwo....",
    "....odo....odo....",
    "...ooqo....oqoo...",
]


def skeleton_frames():
    frames = []
    for bob, legs in ((0, SK_LEGS_A), (1, SK_LEGS_B), (0, SK_LEGS_C), (1, SK_LEGS_B)):
        rows = [r.ljust(18, ".")[:18] for r in SK_BODY]
        rows = ["." * 18] * (1 + bob) + rows
        check("sk body", rows, 18)
        rows = rows + legs
        # re-anchor: feet at bottom (row 17)
        rows = rows[:20] if len(rows) >= 20 else rows + ["." * 18] * (20 - len(rows))
        im = render(rows, SK_PAL, 18, 20)
        bow = render(SK_BOW, SK_PAL, 5, len(SK_BOW))
        im.alpha_composite(bow, (13, 7 + bob))
        frames.append(im)
    return strip(frames)


# ---------------------------------------------------------------------------
# BOAR 26x20, 4 frames, faces RIGHT
# ---------------------------------------------------------------------------
BOAR_PAL = {k: hexc(v) for k, v in {
    "o": "#2a1a14", "d": "#3a2418", "H": "#b0774a", "h": "#8f5a36", "g": "#6f4228", "s": "#4f2d1b",
    "w": "#ffffff", "m": "#e6c9a0", "t": "#f5f0e0", "e": "#ff5a3c", "k": "#1b120e", "p": "#e79a9a", "n": "#c47c7c",
}.items()}

BOAR_BODY = [
    "........o.o.o.o.o...........",
    ".......odododododo....oo....",
    "....oooddddddddddddoooosho..",
    "..ooHHhhhdddddddddhhhoohhoo.",
    ".oHHhhhhhhhhhhhhhhhhhhhhhhho",
    "ohhhhhhhhhhhhssshhhhhhwwhhhm",
    "ohhhhhhhhhhhssgghhhhhhwkhhmm",
    "oghhhgggghhsssgghhhhhhhhhmmn",
    "ogghgggggggggssgggghhhhhmmno",
    "osgggssggggggggggggghhhhhoto",
    ".osssssssgggggggssssggsssoto",
    "..ooooossssssssssssssssooo..",
]
BOAR_LEGS = [
    [
        "....osho........osho.....",
        "....oso..........oso......",
        "....ooo..........ooo......",
    ],
    [
        ".....osho......osho.......",
        ".....oso........oso.......",
        ".....ooo........ooo.......",
    ],
    [
        "......osho....osho........",
        "......oso......oso........",
        "......ooo......ooo........",
    ],
]


def boar_frames():
    frames = []
    for li in (0, 1, 2, 1):
        body = [r.ljust(28, ".")[:28] for r in BOAR_BODY]
        l = [r.ljust(28, ".")[:28] for r in BOAR_LEGS[li]]
        legs = [l[0], l[0], l[1], l[1], l[2]]
        img = render(["." * 28] * 13 + legs, BOAR_PAL, 28, 20)      # legs first (behind the body)
        img.alpha_composite(render(body, BOAR_PAL, 28, len(body)), (0, 2))
        frames.append(img)
    return strip(frames)


# ---------------------------------------------------------------------------
# BRUTE (red ogre) 26x26, 4 frames, front view
# ---------------------------------------------------------------------------
BR_PAL = {k: hexc(v) for k, v in {
    "o": "#2b0f1b", "H": "#f06a5a", "h": "#d94a45", "g": "#b0343a", "s": "#842430",
    "d": "#5a1828", "t": "#fff1d0", "y": "#ffd34d", "k": "#1b0a10", "m": "#e0b090",
    "b": "#7a5a3a", "v": "#3b2a22", "S": "#b8c2d4", "Z": "#6a7590", "f": "#7a5438", "F": "#a07850", "T": "#fff1d0",
}.items()}

BR_BODY = [
    ".....ot..............to.....",
    "....oto..............oto....",
    "....otoo............ooto....",
    ".....oooooooooooooooooo.....",
    "......ooHHHHHhhhhhhhooo.....",
    ".....oHHHhhhhhhhhhhhhgo.....",
    ".....ohhhyyhhhhhhyyhhgo.....",
    ".....ohhhykhhhhhhkyhhgo.....",
    ".....oghhhhhhhhhhhhhggo.....",
    ".....oghhhttktthktthggo.....",
    "......oggsttttttttsgso......",
    ".....ooooggsssssssggoooo....",
]
BR_TORSO_A = [
    "....oSSSooHhhhhhhhhhhooSSSo.",
    "...oSSZZSoghhhhhhhhhhgoSZZSo",
    "...oSZZZZoghhshhhshhhgoZZZSo",
    "...oZZooZoghhshhhshhhgoZooZo",
    "..ohhhhhhogghhhhhhhhggohhhhho",
    "..ohHhhhhogsssssssssgsohhhhgo",
    "..oyyyyyyoggsssbsssgssoyyyyyo",
    "..oyZZyZyoggoooTtooggsoyZyyZyo",
    "..ohhhhhhoggfffFfffgso hhhhho",
    "..ogggggsoogfFfffFfgsoogggggo",
    "..osssssoo.offfffffo.ooosssso",
    "...ooooo....offfffo....oooo..",
]
BR_LEGS_A = [
    "......oggo......oggo........",
    "......oggso....osggo........",
    "......ossso....osssso.......",
    ".....ooooooo..oooooo........",
]
BR_LEGS_B = [
    "......oggso....oggo.........",
    "......oggo.....osggo........",
    ".....osssso....osssso.......",
    ".....oooooo...ooooooo.......",
]


def brute_frames():
    frames = []
    for i in range(4):
        head = [r.ljust(28, ".")[:28] for r in BR_BODY]
        torso = [(r[1:] if len(r) > 28 and r[0] == "." else r).replace(" ", "h").ljust(28, ".")[:28] for r in BR_TORSO_A]
        legs = [r.ljust(28, ".")[:28] for r in (BR_LEGS_A if i in (0, 2) else BR_LEGS_B)]
        bob = 1 if i in (1, 3) else 0
        rows = ["." * 28] * bob + head + torso + legs
        im = render(rows[:28], BR_PAL, 28, 28).crop((1, 0, 27, 28))
        frames.append(im)
    return strip(frames)


# ---------------------------------------------------------------------------
# GROUND  4 seamless 32x32 tiles: flat colour, clean tufts, no per-pixel noise
# ---------------------------------------------------------------------------
G_BASE = hexc("#3f8a3e")
G_DARK = hexc("#34773a")
G_LIGHT = hexc("#4d9e48")
G_BLADE = hexc("#63b45a")
G_BLADE_D = hexc("#2d6a33")
D_DIRT = hexc("#6b5a3a")


def tuft(a, x, y, style=0):
    """A 5-px hand-placed grass tuft; never crosses the tile edge."""
    shapes = [
        [(0, 0, "L"), (0, -1, "L"), (2, 0, "L"), (2, -1, "L"), (2, -2, "L"), (1, 0, "B"), (-1, 0, "D")],
        [(0, 0, "L"), (1, -1, "L"), (1, 0, "D"), (-1, 0, "D"), (0, -1, "L")],
        [(0, 0, "D"), (1, 0, "D"), (2, 0, "D"), (1, -1, "B")],
    ]
    for dx, dy, c in shapes[style]:
        col = {"L": G_BLADE, "D": G_BLADE_D, "B": G_LIGHT}[c]
        xx, yy = x + dx, y + dy
        if 0 <= xx < 32 and 0 <= yy < 32:
            a[yy, xx] = col


def ground_sheet():
    tiles = []
    # hand-placed feature coordinates per tile (x, y, style)
    layouts = [
        [(6, 9, 0), (22, 24, 1)],
        [(14, 6, 1), (4, 25, 2), (26, 17, 0)],
        [(10, 20, 0), (24, 8, 2)],
        [(18, 14, 1)],
    ]
    for i, feats in enumerate(layouts):
        a = np.zeros((32, 32, 4), dtype=np.uint8)
        a[:] = G_BASE
        # soft two-tone patches: big smooth lobes, 1 px stepped edges (reads as painted, not noise)
        lobes = {0: [(10, 8, 5, 3), (24, 22, 6, 4)], 1: [(22, 10, 6, 3), (8, 24, 5, 3)],
                 2: [(16, 16, 8, 4)], 3: [(8, 8, 4, 3), (24, 26, 5, 3)]}[i]
        for (cx, cy, rx, ry) in lobes:
            for y in range(32):
                for x in range(32):
                    d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                    col = G_DARK if i % 2 == 0 else G_LIGHT
                    if d <= 1:
                        a[y, x] = col
                    elif d <= 1.55 and (x + y) % 2 == 0:   # hand-style dither fringe
                        a[y, x] = col
        for (x, y, s) in feats:
            tuft(a, x, y, s)
        tiles.append(Image.fromarray(a))
    return strip(tiles)


# ---------------------------------------------------------------------------
# TREE 32x40  (hand-drawn, chunky canopy clusters, trunk with roots)
# ---------------------------------------------------------------------------
TREE_PAL = {k: hexc(v) for k, v in {
    "o": "#10281c", "H": "#7fd36a", "h": "#58b04f", "g": "#3d8f42", "s": "#2c7038",
    "d": "#1f5530", "T": "#8a5a34", "t": "#6b4226", "u": "#4a2c1a", "l": "#a97a48", "r": "#e8473f",
}.items()}

TREE = [
    "..........oooooooooo............",
    "........ooHHHHhhhhhhhoo.........",
    "......ooHHHhhhhhhhhhhhhoo.......",
    ".....oHHHhhhhhhhhhhhhggghoo.....",
    "....oHHhhhhhhhhhhhhhhggggho.....",
    "...oHHhhhhhhhhhhhhhhhgggggoo....",
    "...oHhhhhhhhggghhhhhhggggggo....",
    "..oHhhhhhhhggggggghhhgggggsso...",
    "..ohhhhhhhgggggggggggggggssso...",
    "..ohhhhhhgggggggsggggggggsssdo..",
    ".oHhhhhhhggggggsssggggggssssdo..",
    ".ohhhhhggggggggsssggggssssssdo..",
    ".ohhhgggggggggssssssgsssssssddo.",
    ".oghhgggggggggsssssssssssssdddo.",
    ".ogggggggggssssssssssssssdddddo.",
    ".ooggggggssssssssssssssddddddoo.",
    "..oosgggssssssssssdddddddddooo..",
    "...ooosssssssdddddddddddooo.....",
    ".....oooosssdddddddddooo........",
    ".......ooooooddddoooo...........",
    "..........oTtttuo...............",
    "..........oTtttuo...............",
    "..........oTlttuo...............",
    "..........oTlttuo...............",
    "..........oTtttuo...............",
    ".........ooTtttuoo..............",
    "........oTTtttttuuo.............",
    "........oTtooooouuo.............",
    ".........oo......oo.............",
]


def tree_sheet():
    rows = [r.ljust(32, ".")[:32] for r in TREE]
    rows = ["." * 32] * (40 - len(rows)) + rows   # trunk base sits at the bottom edge
    return render(rows, TREE_PAL, 32, 40)



# ---------------------------------------------------------------------------
# DECOR  16x16 props scattered on the ground (8 frames)
# ---------------------------------------------------------------------------
DEC_PAL = {k: hexc(v) for k, v in {
    "o": "#1a2a1e", "L": "#c9d0dc", "H": "#aab2c2", "h": "#8890a2", "g": "#6a7286", "s": "#4e566a", "d": "#3a4054",
    "m": "#5fae52", "M": "#3f8f3c",
    "R": "#e0483f", "r": "#a8302e", "w": "#ffffff", "c": "#f0e2c0", "C": "#c9b88e",
    "y": "#ffd34d", "Y": "#e0a22b", "p": "#f58fb4", "P": "#d4608f", "b": "#6aa8ff", "B": "#3d72d6",
    "G": "#4aa653", "n": "#2f7d3a", "N": "#1f5a2b", "e": "#d8433b", "t": "#8a5a34", "T": "#5e3a20",
    "l": "#a97a48",
}.items()}

DECOR = {
    "flower_red": [
        "................", "................", "................", "......ooo.......",
        ".....oRRRo......", "....oRRyRRo.....", ".....oRRRo......", "......oMo.......",
        "......oMo.oo....", ".....ooMooMMo...", "....oMMMMMMo....", "................",
    ],
    "flower_yellow": [
        "................", "................", "................", ".....oo.oo......",
        "....oYyooyYo....", ".....oyyyyo.....", "....oYyooyYo....", ".....oo.oMo.....",
        ".......oMo......", "....oo.oMo.oo...", "...oMMoMMoMMo...", "................",
    ],
    "flower_blue": [
        "................", "................", "................", "......oo........",
        ".....obbo.......", "....obBbbbo.....", ".....obbBo......", "......oMo.......",
        ".....ooMooo.....", "....oMMMMMMMo...", "................", "................",
    ],
    "daisy": [
        "................", "................", ".......ooo......", "...oo.owwwo.....",
        "..owwoowywwo....", "..owwwowwwwo....", "...oo..oMoo.....", "......oMMo......",
        ".....oMMo.oo....", "....oMMMMoMMo...", "................", "................",
    ],
    "tuft": [
        "................", "................", "................", "......o..o......",
        ".....oMo.oMo....", "..o..oMo.oMo.o..", ".oMo.oGMooGMoMo.", ".oMGooGMMoGMGMo.",
        "..oMGoGGMGGMMo..", "...oMGGGGGGMo...", "....ooMMMMoo....", ".....oooooo.....",
    ],
    "rock": [
        "................", "................", "......oooooo....", "....ooLLHHHoo...",
        "...oLLHHhhhhso..", "..oLHHhhhhhhgso.", "..oHhhhhmmhhgso.", ".oHhhhhhmMhgggso",
        ".ohhhhhhhhggggso", ".oggggggggggssdo", "..osssssssssddo.", "...oooooooooooo.",
    ],
    "mushroom": [
        "................", "................", "....oooo........", "..ooRRRRoo......",
        ".oRRwwRRRRo..oo.", "oRRwwRRRwRRo.oRRo", "oRRRRRRwwRRo.oRRo"[:16], "orrrrrrrrrro..oo.",
        ".oocccccoo.ooco.", "...occcco...occo", "...occCco...oCCo", "....ooooo....ooo",
    ],
    "bush": [
        "................", "....oooooo......", "..ooGGGGGGoo....", ".oGGGnGGGGGGo...",
        "oGGnnGGGeGGGGoo.", "oGnnnGGGGGnGGGGo", "oGGnnnGGGnnnGeGo", "onGGnnnnnnnnGGGo",
        ".onnnnNNNNnnnno.", "..oonNNNNNNnoo..", "....oooooooo....", "................",
    ],
}
DECOR_ORDER = ["flower_red", "flower_yellow", "tuft", "rock", "mushroom", "bush", "flower_blue", "daisy"]


def decor_sheet():
    frames = []
    for name in DECOR_ORDER:
        rows = [(r[:12] + "." * 4 if name == "mushroom" else r).ljust(16, ".")[:16] for r in DECOR[name]]
        rows = ["." * 16] * (16 - 1 - len(rows)) + rows + ["." * 16]   # sit on row 14
        frames.append(render(rows, DEC_PAL, 16, 16))
    return strip(frames)


def main():
    slime_frames().save(out("sprites", "enemies", "slime.png"))
    bat_frames().save(out("sprites", "enemies", "bat.png"))
    skeleton_frames().save(out("sprites", "enemies", "archer.png"))
    boar_frames().save(out("sprites", "enemies", "boar.png"))
    brute_frames().save(out("sprites", "enemies", "brute.png"))
    ground_sheet().save(out("sprites", "world", "ground.png"))
    tree_sheet().save(out("sprites", "world", "tree.png"))
    decor_sheet().save(out("sprites", "world", "decor.png"))
    print("hand-drawn sprites written")


if __name__ == "__main__":
    main()
