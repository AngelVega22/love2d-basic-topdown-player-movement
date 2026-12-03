#!/usr/bin/env python3
"""Procedural pixel-art heroes: Arcane (mage), Pyro (fire), Warden (knight).

Output: sprites/player/<id>/{idle,walk,run,jump}.png
Layout matches the original template: 80x80 frames, row 1 = side (facing right),
row 2 = front/down, row 3 = back/up.  idle 4 frames, walk 8, run 8, jump 6.
The character occupies ~16x24 px around the frame centre; feet touch row 50.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CX = 40
OUTLINE = (27, 18, 38, 255)


def hexc(h, a=255):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), a)


SKIN = dict(skin=hexc("#f3c9a2"), skin_d=hexc("#d9a47b"), eye=hexc("#26203a"),
            mouth=hexc("#a5534a"), cheek=hexc("#ee8f7e"))

PALS = {
    "arcane": dict(
        tw=4, robe=hexc("#3d5fe0"), robe_d=hexc("#2a42ab"), robe_l=hexc("#7b96ff"),
        trim=hexc("#ffd34d"), pants=hexc("#2f3f8f"), pants_d=hexc("#27357a"),
        boots=hexc("#6a4426"), hair=hexc("#7a4a28"), staff=hexc("#8d5b2c"),
        orb=hexc("#7fe3ff"), orb_l=hexc("#ffffff"), **SKIN),
    "pyro": dict(
        tw=4, robe=hexc("#c8432a"), robe_d=hexc("#8f2a18"), robe_l=hexc("#ee7440"),
        trim=hexc("#f7c14a"), pants=hexc("#3a2b36"), pants_d=hexc("#2e222b"),
        boots=hexc("#241a20"), hair=hexc("#f0661f"), hair_l=hexc("#ffc23a"),
        scarf=hexc("#ffd24a"), scarf_d=hexc("#d9a02a"),
        fire=hexc("#ff8a2e"), fire_l=hexc("#fff0a0"), fire_t=hexc("#ffc23a"), **SKIN),
    "druid": dict(
        base="arcane", tw=4, robe=hexc("#3f9a4a"), robe_d=hexc("#2b6e35"), robe_l=hexc("#86dc78"),
        trim=hexc("#e0b24a"), pants=hexc("#5a4a2a"), pants_d=hexc("#493b21"),
        boots=hexc("#4a3420"), hair=hexc("#d9923a"), staff=hexc("#7a5a2b"),
        orb=hexc("#a6f06f"), orb_l=hexc("#f4ffd8"), **SKIN),
    "storm": dict(
        base="pyro", tw=4, robe=hexc("#3b4fb8"), robe_d=hexc("#2a3a8c"), robe_l=hexc("#7f93f0"),
        trim=hexc("#ffe14d"), pants=hexc("#262c52"), pants_d=hexc("#1d2242"),
        boots=hexc("#171a33"), hair=hexc("#4fc3ff"), hair_l=hexc("#eafaff"),
        scarf=hexc("#f4f7ff"), scarf_d=hexc("#b9c4e8"),
        fire=hexc("#4fc3ff"), fire_l=hexc("#eafaff"), fire_t=hexc("#ffe14d"), **SKIN),
    "warden": dict(
        tw=5, robe=hexc("#a3b1c4"), robe_d=hexc("#6f7d94"), robe_l=hexc("#dbe5f2"),
        trim=hexc("#f2c14a"), pants=hexc("#7d8ba2"), pants_d=hexc("#5a667b"),
        boots=hexc("#3b4458"), tabard=hexc("#2f6fcf"), tabard_d=hexc("#24529a"),
        plume=hexc("#d9483b"), plume_d=hexc("#a8332a"), shield=hexc("#b98a45"),
        shield_d=hexc("#8a6329"), visor=hexc("#1b1226"), **SKIN),
}


def R(d, x0, y0, x1, y1, c):
    d.rectangle([x0, y0, x1, y1], fill=c)


def P(d, x, y, c):
    d.point((x, y), fill=c)


def outline(img, color=OUTLINE):
    a = np.array(img)
    alpha = a[..., 3] > 0
    pad = np.pad(alpha, 1)
    nb = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    a[nb & ~alpha] = color
    return Image.fromarray(a)


def silhouette(img, color, alpha):
    a = np.array(img)
    m = a[..., 3] > 0
    a[...] = 0
    a[m] = (*color, alpha)
    return Image.fromarray(a)


# --------------------------------------------------------------------------
# Body parts
# --------------------------------------------------------------------------
def draw_legs(d, pal, face, p):
    th, amp, lift, tuck = p["theta"], p["amp"], p["lift"], p["tuck"]
    sn, cs = math.sin(th), math.cos(th)
    la = int(round(max(0, cs) * lift)) + tuck
    lb = int(round(max(0, -cs) * lift)) + tuck
    base = 46 + p["ldy"]
    if face == "side":
        xa = CX + 1 + p["lean"] + int(round(sn * amp))
        xb = CX - 2 + p["lean"] - int(round(sn * amp))
        for x, l, col in ((xb, lb, pal["pants_d"]), (xa, la, pal["pants"])):
            R(d, x, base - 2 - l, x + 2, base + 3 - l, col)
            R(d, x, base + 2 - l, x + 3, base + 3 - l, pal["boots"])
    else:
        for x, l in ((CX - 3, la), (CX, lb)):
            R(d, x, base - 2 - l, x + 2, base + 3 - l, pal["pants"])
            R(d, x, base + 2 - l, x + 2, base + 3 - l, pal["boots"])


def draw_torso(d, cls, pal, face, p, tb, bt):
    tw = pal["tw"]
    if face == "side":
        sw = tw - 1
        x0, x1 = CX - sw + p["lean"], CX + sw - 1 + p["lean"]
    else:
        x0, x1 = CX - tw, CX + tw - 1
    R(d, x0, tb, x1, bt, pal["robe"])
    R(d, x0, tb, x1, tb, pal["robe_l"])
    R(d, x1 if face != "side" else x0, tb, x1 if face != "side" else x0, bt, pal["robe_d"])
    R(d, x0, bt, x1, bt, pal["robe_d"])

    if cls == "arcane":
        R(d, x0, bt - 3, x1, bt - 3, pal["trim"])                # belt
        R(d, x0 - 1, bt - 1, x1 + 1, bt + 1, pal["robe"])         # skirt flare
        R(d, x0 - 1, bt + 1, x1 + 1, bt + 1, pal["trim"])         # hem
        if face == "front":
            R(d, CX - 1, tb + 1, CX, bt - 4, pal["robe_d"])       # robe opening
    elif cls == "pyro":
        R(d, x0, bt - 3, x1, bt - 3, pal["trim"])
        if face == "front":
            R(d, CX - 1, tb, CX, bt - 4, pal["robe_d"])
    else:  # warden: steel breastplate + blue tabard
        if face != "side":
            R(d, CX - 2, tb + 1, CX + 1, bt, pal["tabard"])
            R(d, CX + 1, tb + 1, CX + 1, bt, pal["tabard_d"])
            R(d, CX - 2, bt - 1, CX + 1, bt - 1, pal["trim"])
            R(d, x0, tb + 1, x0, tb + 3, pal["robe_l"])
        else:
            R(d, x0 + 1, tb + 3, x1 - 1, bt, pal["tabard"])
        R(d, x0, bt - 3, x1, bt - 3, pal["robe_d"])             # belt


def arm_poly(d, x, y, shift, sleeve, hand, n=5):
    """Angled 2px-wide arm from (x,y) down n rows, bending by `shift` px."""
    for k in range(n):
        xx = x + int(round(shift * k / (n - 1)))
        R(d, xx, y + k, xx + 1, y + k, sleeve if k < n - 2 else hand)


def draw_arms(d, cls, pal, face, p, tb):
    tw = pal["tw"]
    sleeve = pal["robe"] if cls != "warden" else pal["robe_d"]
    hand = pal["skin"] if cls != "warden" else pal["robe_l"]
    arm = p["arm"]
    out = {}
    if face == "side":
        ax = CX - 1 + p["lean"]
        fwd = 5 if cls == "arcane" else 0
        # far arm (behind torso, darker)
        arm_poly(d, ax, tb + 1, int(round(-arm)), pal["robe_d"], pal["skin_d"] if cls != "warden" else pal["robe_d"])
        out["draw_front"] = lambda: arm_poly(d, ax, tb + 1, int(round(arm)) + fwd, sleeve, hand)
        out["hand"] = (ax + int(round(arm)) + fwd, tb + 6)
    else:
        lx, rx = CX - tw - 2, CX + tw
        sl, sr = int(round(arm)), -int(round(arm))
        for x, sw in ((lx, sl), (rx, sr)):
            y0 = tb + 1 + sw
            R(d, x, y0, x + 1, y0 + 3, sleeve)
            R(d, x, y0 + 4, x + 1, y0 + 5, hand)
        out["hand"] = (rx, tb + 5 + sr)
        out["hand_l"] = (lx, tb + 5 + sl)
        out["draw_front"] = lambda: None
    return out


def draw_head(d, cls, pal, face, p, hb):
    hx = CX + (p["lean"] if face == "side" else 0)
    t = p["t"]
    blink = p["blink"]
    sk, skd = pal["skin"], pal["skin_d"]

    def skin_front(top):
        R(d, hx - 5, top, hx + 4, hb + 7, sk)
        R(d, hx - 4, hb + 8, hx + 3, hb + 8, skd)
        R(d, hx - 5, hb + 7, hx - 5, hb + 7, skd)
        R(d, hx + 4, hb + 7, hx + 4, hb + 7, skd)

    def face_front():
        if blink:
            R(d, hx - 3, hb + 5, hx - 2, hb + 5, pal["eye"])
            R(d, hx + 1, hb + 5, hx + 2, hb + 5, pal["eye"])
        else:
            R(d, hx - 3, hb + 4, hx - 3, hb + 5, pal["eye"])
            R(d, hx + 2, hb + 4, hx + 2, hb + 5, pal["eye"])
            P(d, hx - 3, hb + 4, hexc("#ffffff"))
            P(d, hx + 2, hb + 4, hexc("#ffffff"))
        P(d, hx - 4, hb + 6, pal["cheek"])
        P(d, hx + 3, hb + 6, pal["cheek"])
        R(d, hx - 1, hb + 7, hx, hb + 7, pal["mouth"])

    def skin_side():
        R(d, hx - 4, hb + 2, hx + 3, hb + 7, sk)
        R(d, hx - 3, hb + 8, hx + 2, hb + 8, skd)
        P(d, hx + 4, hb + 5, sk)  # nose

    def face_side():
        if blink:
            P(d, hx + 2, hb + 5, pal["eye"]); P(d, hx + 3, hb + 5, pal["eye"])
        else:
            R(d, hx + 2, hb + 4, hx + 2, hb + 5, pal["eye"])
            P(d, hx + 2, hb + 4, hexc("#ffffff"))
        P(d, hx + 1, hb + 6, pal["cheek"])
        P(d, hx + 3, hb + 7, pal["mouth"])

    if cls == "arcane":
        hat, hat_d, hat_l, trim, hair = pal["robe"], pal["robe_d"], pal["robe_l"], pal["trim"], pal["hair"]
        if face == "front":
            skin_front(hb + 2); face_front()
            R(d, hx - 5, hb + 2, hx - 5, hb + 5, hair); R(d, hx + 4, hb + 2, hx + 4, hb + 5, hair)
            R(d, hx - 6, hb, hx + 5, hb + 1, hat_d)
            for k, (a, b) in enumerate(((4, 3), (3, 2), (2, 1), (1, 0))):
                R(d, hx - a, hb - 1 - k, hx + b, hb - 1 - k, hat)
            R(d, hx - 4, hb - 1, hx + 3, hb - 1, trim)
            P(d, hx + 1, hb - 5, hat)
            R(d, hx - 4, hb - 3, hx - 4, hb - 3, hat_l)
        elif face == "side":
            skin_side(); face_side()
            R(d, hx - 5, hb + 2, hx - 3, hb + 6, hair)
            R(d, hx - 6, hb, hx + 5, hb + 1, hat_d)
            R(d, hx - 5, hb - 1, hx + 2, hb - 1, trim)
            R(d, hx - 5, hb - 2, hx + 0, hb - 2, hat)
            R(d, hx - 5, hb - 3, hx - 2, hb - 3, hat)
            R(d, hx - 6, hb - 4, hx - 4, hb - 4, hat)
            P(d, hx - 7, hb - 4 + (1 if t % 2 else 0), hat)
        else:
            R(d, hx - 5, hb + 2, hx + 4, hb + 7, hair)
            R(d, hx - 4, hb + 8, hx + 3, hb + 8, hair)
            R(d, hx - 6, hb, hx + 5, hb + 1, hat_d)
            for k, (a, b) in enumerate(((4, 3), (3, 2), (2, 1), (1, 0))):
                R(d, hx - a, hb - 1 - k, hx + b, hb - 1 - k, hat)
            R(d, hx - 4, hb - 1, hx + 3, hb - 1, trim)
            P(d, hx + 1, hb - 5, hat)

    elif cls == "pyro":
        hair, hl = pal["hair"], pal["hair_l"]
        spikes = ((-4, 2), (-2, 3), (0, 4), (2, 3))
        if face == "front":
            skin_front(hb + 2); face_front()
            R(d, hx - 5, hb + 1, hx + 4, hb + 2, hair)
            R(d, hx - 5, hb + 3, hx - 5, hb + 5, hair); R(d, hx + 4, hb + 3, hx + 4, hb + 5, hair)
            P(d, hx - 3, hb + 3, hair); P(d, hx + 2, hb + 3, hair)
            for i, (ox, h) in enumerate(spikes):
                h += (t + i) % 2
                R(d, hx + ox, hb - h + 1, hx + ox, hb, hair)
                R(d, hx + ox + 1, hb - 0, hx + ox + 1, hb, hair)
                P(d, hx + ox, hb - h + 1, hl)
        elif face == "side":
            skin_side(); face_side()
            R(d, hx - 5, hb + 1, hx + 2, hb + 3, hair)
            R(d, hx - 5, hb + 4, hx - 3, hb + 6, hair)
            for i in range(4):
                h = 2 + ((t + i) % 2) + (1 if i in (1, 2) else 0)
                x = hx - 5 + i * 2
                R(d, x, hb - h + 1, x, hb, hair)
                R(d, x + 1, hb, x + 1, hb, hair)
                P(d, x, hb - h + 1, hl)
        else:
            R(d, hx - 5, hb + 1, hx + 4, hb + 7, hair)
            R(d, hx - 4, hb + 8, hx + 3, hb + 8, hair)
            for i, (ox, h) in enumerate(spikes):
                h += (t + i) % 2
                R(d, hx + ox, hb - h + 1, hx + ox, hb, hair)
                R(d, hx + ox + 1, hb, hx + ox + 1, hb, hair)
                P(d, hx + ox, hb - h + 1, hl)
            R(d, hx - 2, hb + 4, hx + 1, hb + 5, hl)

    else:  # warden great-helm
        st, st_d, st_l, vis = pal["robe"], pal["robe_d"], pal["robe_l"], pal["visor"]
        pl, pl_d = pal["plume"], pal["plume_d"]
        if face == "side":
            R(d, hx - 5, hb + 1, hx + 3, hb + 8, st)
            R(d, hx - 4, hb, hx + 2, hb, st_l)
            R(d, hx - 5, hb + 1, hx - 5, hb + 8, st_d)
            R(d, hx + 0, hb + 4, hx + 3, hb + 5, vis)
            R(d, hx + 3, hb + 6, hx + 3, hb + 8, st_d)
            R(d, hx - 6, hb - 2, hx - 1, hb - 1, pl)
            R(d, hx - 8, hb - 1 + (t % 2), hx - 6, hb + (t % 2), pl_d)
        else:
            R(d, hx - 5, hb + 1, hx + 4, hb + 8, st)
            R(d, hx - 4, hb, hx + 3, hb, st_l)
            R(d, hx + 4, hb + 1, hx + 4, hb + 8, st_d)
            R(d, hx - 1, hb, hx, hb + 8, st_l)
            if face == "front":
                R(d, hx - 4, hb + 4, hx + 3, hb + 5, vis)
                R(d, hx - 1, hb + 4, hx, hb + 5, st_l)
                for k in range(3):
                    P(d, hx - 3 + k * 2, hb + 7, vis)
            R(d, hx - 1, hb - 3, hx, hb - 1, pl)
            P(d, hx - 1, hb - 4, pl); P(d, hx, hb - 4 - (t % 2), pl_d)


def draw_props(d, cls, pal, face, p, tb, bt, hands):
    t = p["t"]
    tw = pal["tw"]
    if cls == "arcane":
        hx, hy = hands["hand"]
        sx = hx + 2
        top = hy - 13
        R(d, sx, top + 2, sx, hy + 6, pal["staff"])
        o = pal["orb"]
        R(d, sx - 1, top - 1, sx + 1, top + 1, o)
        P(d, sx, top - 2, o); P(d, sx, top + 2, o)
        P(d, sx - 1, top - 1, pal["orb_l"])
        if t % 2:
            P(d, sx + 2, top, o); P(d, sx - 2, top, o)
    elif cls == "pyro":
        hx, hy = hands["hand"]
        fy = hy - 3
        R(d, hx, fy - 1, hx + 2, fy + 1, pal["fire"])
        R(d, hx + 1, fy, hx + 1, fy + 1, pal["fire_l"])
        P(d, hx + 1, fy - 2 - (t % 2), pal["fire"])
        P(d, hx, fy - 2, pal["fire_t"]) if t % 2 else P(d, hx + 2, fy - 2, pal["fire_t"])
    else:
        s, sd = pal["shield"], pal["shield_d"]
        if face == "front":
            x0 = CX - tw - 6
            R(d, x0, tb + 1, x0 + 5, tb + 8, sd)
            R(d, x0 + 1, tb + 2, x0 + 4, tb + 7, s)
            R(d, x0 + 2, tb + 4, x0 + 3, tb + 5, pal["trim"])
        elif face == "side":
            x0 = CX + p["lean"] + 0
            R(d, x0, tb + 2, x0 + 5, tb + 9, sd)
            R(d, x0 + 1, tb + 3, x0 + 4, tb + 8, s)
            R(d, x0 + 2, tb + 5, x0 + 3, tb + 6, pal["trim"])
        else:
            R(d, CX - 3, tb + 1, CX + 2, tb + 8, sd)
            R(d, CX - 2, tb + 2, CX + 1, tb + 7, s)
            R(d, CX - 1, tb + 4, CX, tb + 5, pal["trim"])


def draw_scarf(d, pal, face, p, tb):
    t = p["t"]
    tw = pal["tw"]
    sc, sd = pal["scarf"], pal["scarf_d"]
    if face == "side":
        x0 = CX - 3 + p["lean"]
        R(d, x0, tb - 1, x0 + 5, tb, sc)
        R(d, x0, tb + 1, x0 + 5, tb + 1, sd)
        L = 2 + (2 if p["run"] else 0)
        wave = (t % 2)
        R(d, x0 - L, tb - 1 + wave, x0 - 1, tb + wave, sc)
        R(d, x0 - L, tb + 1 + wave, x0 - 1, tb + 1 + wave, sd)
    else:
        R(d, CX - tw, tb - 1, CX + tw - 1, tb, sc)
        R(d, CX - tw, tb + 1, CX + tw - 1, tb + 1, sd)
        if face == "back":
            R(d, CX - 2, tb + 2, CX - 1, tb + 6 + (t % 2), sc)


# --------------------------------------------------------------------------
# Frame composition
# --------------------------------------------------------------------------
def render(cls, face, p):
    pal = PALS[cls]
    cls = pal.get("base", cls)
    im = Image.new("RGBA", (80, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    tb = 38 + p["dy"] + p["s"]
    hb = 29 + p["dy"] + p["s"]
    bt = 45 + p["dy"]

    if face == "back" and cls == "warden":
        pass
    draw_legs(d, pal, face, p)
    if face == "side" and cls == "arcane":
        pass
    draw_torso(d, cls, pal, face, p, tb, bt)
    arms = draw_arms(d, cls, pal, face, p, tb)
    if face == "back" and cls == "arcane":
        draw_props(d, cls, pal, face, p, tb, bt, arms)
    if cls == "pyro":
        draw_scarf(d, pal, face, p, tb)
    draw_head(d, cls, pal, face, p, hb)
    arms["draw_front"]()
    if not (face == "back" and cls == "arcane"):
        draw_props(d, cls, pal, face, p, tb, bt, arms)
    return outline(im)


BASE = dict(dy=0, ldy=0, s=0, theta=0.0, amp=0, lift=0, tuck=0, arm=0, lean=0, blink=False, t=0, run=False)


def pose(**kw):
    q = dict(BASE)
    q.update(kw)
    return q


def idle_pose(i):
    return pose(dy=[0, -1, -1, 0][i], arm=[0, 1, 0, -1][i], blink=(i == 2), t=i)


def walk_pose(i):
    th = 2 * math.pi * i / 8
    return pose(theta=th, amp=3, lift=1, dy=int(round(-abs(math.cos(th)))), arm=-1.5 * math.sin(th), t=i)


def run_pose(i):
    th = 2 * math.pi * i / 8
    return pose(theta=th, amp=4, lift=2, dy=int(round(-2 * abs(math.cos(th)))),
                arm=-2.5 * math.sin(th), lean=1, run=True, t=i)


def jump_pose(i):
    spec = [
        dict(s=1, dy=1),
        dict(s=-1, dy=-2, ldy=-2, lean=1, arm=-2),
        dict(dy=-5, ldy=-5, tuck=1, lean=1, arm=-2),
        dict(dy=-5, ldy=-5, tuck=2, lean=1, arm=-2),
        dict(s=-1, dy=-2, ldy=-2, lean=1, arm=-1),
        dict(s=1, dy=1),
    ][i]
    return pose(t=i, **spec)


FACES = ["side", "front", "back"]
GHOST_STEP = {"side": (-4, 0), "front": (0, -3), "back": (0, 3)}


def frame(cls, face, p, ghosts=False):
    main = render(cls, face, p)
    if not ghosts:
        return main
    out = Image.new("RGBA", (80, 80), (0, 0, 0, 0))
    sil = silhouette(main, (190, 225, 255), 0)
    dx, dy = GHOST_STEP[face]
    for k, alpha in ((2, 60), (1, 110)):
        g = silhouette(main, (190, 225, 255), alpha)
        out.alpha_composite(g, (0, 0)) if False else None
        tmp = Image.new("RGBA", (80, 80), (0, 0, 0, 0))
        tmp.paste(g, (dx * k, dy * k))
        out.alpha_composite(tmp)
    out.alpha_composite(main)
    return out


def sheet(cls, fn, n, ghost_frames=()):
    img = Image.new("RGBA", (80 * n, 80 * 3), (0, 0, 0, 0))
    for r, face in enumerate(FACES):
        for i in range(n):
            f = frame(cls, face, fn(i), ghosts=(i in ghost_frames))
            img.paste(f, (i * 80, r * 80))
    return img


def main():
    for cls in PALS:
        base = os.path.join(ROOT, "sprites", "player", cls)
        os.makedirs(base, exist_ok=True)
        sheet(cls, idle_pose, 4).save(os.path.join(base, "idle.png"))
        sheet(cls, walk_pose, 8).save(os.path.join(base, "walk.png"))
        sheet(cls, run_pose, 8).save(os.path.join(base, "run.png"))
        sheet(cls, jump_pose, 6, ghost_frames=(1, 2, 3, 4)).save(os.path.join(base, "jump.png"))
    print("player sprites generated")


if __name__ == "__main__":
    main()
