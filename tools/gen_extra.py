#!/usr/bin/env python3
"""Extra procedural assets: UI icons, new enemies, trees, pickups, projectiles, SFX."""
import numpy as np
from PIL import Image, ImageDraw

from gen_assets import (OUTLINE, hexc, new, outline, shade_rows, strip, px, out,
                        tone, noise, mix, seq, save_wav, mtof, t_arr)

ICON_NAMES = ["heart", "coin", "skull", "bolt", "orbit", "nova", "lightning", "boomerang",
              "power", "haste", "swift", "magnet", "vital", "regen", "xp", "lock", "star", "dodge"]


# --------------------------------------------------------------------------
# Icons (16x16)
# --------------------------------------------------------------------------
def icon(name):
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    if name == "heart":
        d.ellipse([1, 2, 7, 8], fill=hexc("#e8374a")); d.ellipse([8, 2, 14, 8], fill=hexc("#e8374a"))
        d.polygon([(1, 6), (14, 6), (8, 14)], fill=hexc("#e8374a"))
        px(d, [(3, 4), (4, 3)], hexc("#ff9aa5"))
    elif name == "coin":
        d.ellipse([2, 2, 13, 13], fill=hexc("#ffc83a")); d.ellipse([4, 4, 11, 11], fill=hexc("#e0a21c"))
        d.rectangle([7, 5, 8, 10], fill=hexc("#ffe58a")); px(d, [(4, 4), (5, 3)], hexc("#fff3b8"))
    elif name == "skull":
        d.ellipse([2, 1, 13, 10], fill=hexc("#ece6d4")); d.rectangle([4, 9, 11, 13], fill=hexc("#ece6d4"))
        d.rectangle([4, 5, 6, 7], fill=OUTLINE); d.rectangle([9, 5, 11, 7], fill=OUTLINE)
        px(d, [(7, 9), (8, 9), (6, 13), (9, 13)], OUTLINE)
    elif name == "bolt":
        d.ellipse([7, 3, 14, 10], fill=hexc("#6fd0ff")); d.ellipse([9, 5, 12, 8], fill=hexc("#ffffff"))
        for k in range(5):
            d.line([(1 + k, 12 - k), (7, 8)], fill=hexc("#3a9be0"))
    elif name == "orbit":
        d.ellipse([2, 2, 13, 13], outline=hexc("#ffb347"))
        d.ellipse([0, 6, 4, 10], fill=hexc("#ff8a2e")); d.ellipse([11, 6, 15, 10], fill=hexc("#ff8a2e"))
        d.ellipse([6, 0, 9, 3], fill=hexc("#ffd35c"))
    elif name == "nova":
        d.ellipse([1, 1, 14, 14], outline=hexc("#ffd24a"), width=2)
        d.ellipse([5, 5, 10, 10], fill=hexc("#fff0a0"))
    elif name == "lightning":
        d.polygon([(9, 0), (3, 9), (7, 9), (5, 15), (13, 6), (8, 6), (11, 0)], fill=hexc("#ffe14d"))
        d.polygon([(9, 2), (6, 8), (9, 8), (7, 12), (11, 7), (8, 7)], fill=hexc("#fff8c4"))
    elif name == "boomerang":
        d.arc([1, 1, 14, 14], 180, 360, fill=hexc("#6fcf4a"), width=4)
        d.arc([1, 1, 14, 14], 270, 360, fill=hexc("#9be36f"), width=2)
        d.rectangle([1, 6, 4, 9], fill=hexc("#6fcf4a")); d.rectangle([11, 6, 14, 9], fill=hexc("#6fcf4a"))
    elif name == "power":
        d.polygon([(11, 1), (14, 4), (6, 12), (3, 9)], fill=hexc("#dfe6ee"))
        d.rectangle([2, 10, 5, 13], fill=hexc("#9a5a2a")); d.line([(1, 14), (4, 11)], fill=hexc("#ffd34d"), width=1)
    elif name == "haste":
        d.ellipse([2, 2, 13, 13], fill=hexc("#7fd0ff")); d.ellipse([4, 4, 11, 11], fill=hexc("#e8f8ff"))
        d.line([(8, 8), (8, 5)], fill=OUTLINE); d.line([(8, 8), (10, 9)], fill=OUTLINE)
    elif name == "swift":
        d.polygon([(2, 3), (8, 8), (2, 13), (2, 10), (5, 8), (2, 6)], fill=hexc("#7cf08a"))
        d.polygon([(8, 3), (14, 8), (8, 13), (8, 10), (11, 8), (8, 6)], fill=hexc("#4cd864"))
    elif name == "magnet":
        d.arc([2, 2, 13, 13], 180, 360, fill=hexc("#e8374a"), width=4)
        d.rectangle([2, 7, 5, 12], fill=hexc("#e8374a")); d.rectangle([10, 7, 13, 12], fill=hexc("#e8374a"))
        d.rectangle([2, 11, 5, 13], fill=hexc("#dfe6ee")); d.rectangle([10, 11, 13, 13], fill=hexc("#dfe6ee"))
    elif name == "vital":
        d.ellipse([1, 2, 7, 8], fill=hexc("#ff6b7a")); d.ellipse([8, 2, 14, 8], fill=hexc("#ff6b7a"))
        d.polygon([(1, 6), (14, 6), (8, 14)], fill=hexc("#ff6b7a"))
        d.rectangle([7, 4, 8, 10], fill=hexc("#ffffff")); d.rectangle([5, 6, 10, 7], fill=hexc("#ffffff"))
    elif name == "regen":
        d.rectangle([6, 2, 9, 13], fill=hexc("#5ee07a")); d.rectangle([2, 6, 13, 9], fill=hexc("#5ee07a"))
        d.rectangle([7, 3, 8, 12], fill=hexc("#b8ffc6")); d.rectangle([3, 7, 12, 8], fill=hexc("#b8ffc6"))
    elif name == "xp":
        d.polygon([(8, 1), (10, 6), (15, 6), (11, 9), (13, 14), (8, 11), (3, 14), (5, 9), (1, 6), (6, 6)],
                  fill=hexc("#6fb8ff"))
        d.polygon([(8, 4), (9, 7), (12, 7), (10, 9), (8, 8)], fill=hexc("#dff0ff"))
    elif name == "lock":
        d.arc([4, 1, 11, 9], 180, 360, fill=hexc("#cfd6e0"), width=2)
        d.rectangle([3, 7, 12, 14], fill=hexc("#b8892c")); d.rectangle([7, 9, 8, 12], fill=OUTLINE)
        d.rectangle([3, 7, 12, 8], fill=hexc("#e0b24a"))
    elif name == "star":
        d.polygon([(8, 0), (10, 5), (15, 6), (11, 10), (12, 15), (8, 12), (4, 15), (5, 10), (1, 6), (6, 5)],
                  fill=hexc("#ffd34d"))
    elif name == "dodge":
        d.polygon([(2, 8), (9, 2), (9, 6), (14, 6), (14, 10), (9, 10), (9, 14)], fill=hexc("#9fd8ff"))
    return outline(im)


# --------------------------------------------------------------------------
# Enemies
# --------------------------------------------------------------------------
def archer(i):
    im = new(18, 18)
    d = ImageDraw.Draw(im)
    bob = [0, -1, 0, -1][i]
    bone, bone_d = hexc("#ece6d4"), hexc("#b9b29a")
    d.rectangle([6, 14, 7, 16], fill=bone_d); d.rectangle([10, 14, 11, 16], fill=bone_d)
    d.rectangle([5, 8 + bob, 12, 13 + bob], fill=bone)
    for y in (9, 11):
        d.line([(6, y + bob), (11, y + bob)], fill=bone_d)
    d.ellipse([4, 1 + bob, 13, 8 + bob], fill=bone)
    d.rectangle([5, 4 + bob, 7, 5 + bob], fill=OUTLINE); d.rectangle([10, 4 + bob, 12, 5 + bob], fill=OUTLINE)
    px(d, [(6, 4 + bob), (11, 4 + bob)], hexc("#ff4a4a"))
    px(d, [(8, 7 + bob), (9, 7 + bob)], OUTLINE)
    # bow
    d.arc([11, 3 + bob, 17, 15 + bob], 270, 90, fill=hexc("#8d5b2c"), width=1)
    d.line([(14, 3 + bob), (14, 15 + bob)], fill=hexc("#e8e8e8"))
    return outline(im)


def boar(i):
    im = new(26, 20)
    d = ImageDraw.Draw(im)
    body, body_d, snout = hexc("#8a5a3a"), hexc("#5e3b26"), hexc("#e8a0a0")
    off = [0, 2, 0, -2][i]
    # legs
    d.rectangle([6 + off, 14, 8 + off, 18], fill=body_d); d.rectangle([16 - off, 14, 18 - off, 18], fill=body_d)
    d.rectangle([9 - off, 14, 11 - off, 18], fill=body_d); d.rectangle([13 + off, 14, 15 + off, 18], fill=body_d)
    d.ellipse([2, 4, 20, 16], fill=body)
    d.ellipse([15, 6, 24, 15], fill=body)
    d.rectangle([21, 10, 24, 13], fill=snout)
    px(d, [(22, 11), (23, 11)], OUTLINE)
    px(d, [(21, 14), (22, 15), (22, 14)], hexc("#fff3d0"))   # tusk
    px(d, [(19, 8)], hexc("#ff4a4a")); px(d, [(20, 8)], hexc("#ff4a4a"))
    for k in range(4):
        px(d, [(4 + k * 2, 4 - (k % 2))], body_d)           # bristles
    im = shade_rows(im, [(0, hexc("#a06a46")), (0.4, body), (0.7, body_d)])
    d = ImageDraw.Draw(im)
    d.rectangle([21, 10, 24, 12], fill=snout)
    px(d, [(22, 11), (23, 11)], OUTLINE)
    return outline(im)


def tree():
    im = new(32, 40)
    d = ImageDraw.Draw(im)
    d.rectangle([13, 26, 18, 38], fill=hexc("#6b4426")); d.rectangle([13, 26, 14, 38], fill=hexc("#8a5a33"))
    d.rectangle([11, 36, 20, 38], fill=hexc("#6b4426"))
    for cx, cy, r in ((16, 13, 11), (9, 19, 8), (23, 19, 8), (16, 21, 9)):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=hexc("#2e7d3a"))
    im = shade_rows(im, [(0, hexc("#56b04a")), (0.25, hexc("#3f9a43")), (0.5, hexc("#2e7d3a")), (0.62, hexc("#6b4426"))])
    d = ImageDraw.Draw(im)
    d.rectangle([13, 26, 14, 38], fill=hexc("#8a5a33"))
    d.rectangle([15, 26, 18, 38], fill=hexc("#6b4426"))
    d.rectangle([11, 36, 20, 38], fill=hexc("#5a3820"))
    px(d, [(10, 8), (11, 8), (12, 8), (9, 11), (20, 12), (21, 12)], hexc("#8fdc78"))
    return outline(im)


# --------------------------------------------------------------------------
# Pickups / projectiles
# --------------------------------------------------------------------------
def coin_frame(i):
    im = new(12, 12)
    d = ImageDraw.Draw(im)
    w = [5, 3, 1, 3][i]
    d.ellipse([6 - w, 1, 5 + w, 10], fill=hexc("#ffc83a"))
    if w > 2:
        d.ellipse([6 - w + 1, 2, 5 + w - 1, 9], fill=hexc("#e0a21c"))
        d.rectangle([5, 3, 6, 8], fill=hexc("#ffe58a"))
    return outline(im)


def heart_pickup():
    return outline(icon("heart").crop((1, 1, 15, 15)).resize((14, 14)))


def magnet_pickup():
    return outline(icon("magnet").crop((1, 1, 15, 15)).resize((14, 14)))


def leaf():
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.polygon([(8, 1), (14, 6), (13, 13), (8, 15), (6, 8)], fill=hexc("#5fcf48"))
    d.polygon([(8, 1), (14, 6), (10, 8)], fill=hexc("#a6f06f"))
    d.line([(8, 14), (9, 5)], fill=hexc("#2e8a34"))
    return outline(im)


def arrow():
    im = new(14, 7)
    d = ImageDraw.Draw(im)
    d.line([(1, 3), (10, 3)], fill=hexc("#cdb089"))
    d.polygon([(10, 1), (13, 3), (10, 5)], fill=hexc("#e8e8e8"))
    d.polygon([(1, 2), (3, 3), (1, 4)], fill=hexc("#e8374a"))
    return outline(im)


def make_extra_sprites():
    strip([icon(n) for n in ICON_NAMES]).save(out("sprites", "ui", "icons.png"))
    strip([archer(i) for i in range(4)]).save(out("sprites", "enemies", "archer.png"))
    strip([boar(i) for i in range(4)]).save(out("sprites", "enemies", "boar.png"))
    tree().save(out("sprites", "world", "tree.png"))
    strip([coin_frame(i) for i in range(4)]).save(out("sprites", "fx", "coin.png"))
    heart_pickup().save(out("sprites", "fx", "heart.png"))
    magnet_pickup().save(out("sprites", "fx", "magnet.png"))
    leaf().save(out("sprites", "fx", "leaf.png"))
    arrow().save(out("sprites", "fx", "arrow.png"))


def make_extra_sfx():
    n = noise(0.18, 0.7, 5, lp=0.0)
    save_wav("zap", mix(tone(900, 80, 0.2, "saw", 0.6, 5), n, tone(60, 40, 0.3, "tri", 0.9, 3)))
    t = t_arr(0.3)
    save_wav("whoosh", noise(0.3, 0.8, 1.2, lp=0.7) * np.sin(np.pi * t / 0.3))
    save_wav("coin", seq([1200, 1800], 0.05, vol=0.5, decay=2.5, duty=0.25))
    save_wav("heal", seq([mtof(m) for m in (72, 76, 79)], 0.07, kind="tri", vol=0.6, decay=1.5))
    save_wav("buy", seq([mtof(m) for m in (76, 83)], 0.07, vol=0.5, decay=1.5, duty=0.25))
    save_wav("deny", tone(160, 110, 0.18, "square", 0.5, 3, duty=0.5))
    save_wav("revive", np.concatenate([seq([mtof(m) for m in (60, 64, 67, 72, 76)], 0.08, vol=0.5, decay=1.2, duty=0.25),
                                       tone(mtof(79), mtof(79), 0.4, "square", 0.5, 3, duty=0.25)]))


def main():
    make_extra_sprites()
    make_extra_sfx()
