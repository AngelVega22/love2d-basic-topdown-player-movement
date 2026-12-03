#!/usr/bin/env python3
"""Procedurally generates every sprite and sound used by the game.

Run from the repo root:  python3 tools/gen_assets.py
Requires: Pillow, numpy. Output is deterministic (fixed seeds).
Replace any generated file with hand-made art/audio of the same name and
frame layout and the game will pick it up unchanged.
"""
import math
import os
import random
import wave

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
random.seed(7)
np.random.seed(7)


def out(*parts):
    p = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p


def hexc(h, a=255):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), a)


OUTLINE = hexc("#1b1226")


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(img, color=OUTLINE):
    a = np.array(img)
    alpha = a[..., 3] > 0
    pad = np.pad(alpha, 1)
    nb = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    a[nb & ~alpha] = color
    return Image.fromarray(a)


def shade_rows(img, bands):
    """bands: list of (t_threshold, color) applied top->bottom on opaque pixels."""
    a = np.array(img)
    ys = np.where(a[..., 3].any(axis=1))[0]
    if len(ys) == 0:
        return img
    top, bot = ys.min(), ys.max()
    span = max(1, bot - top)
    for y in range(top, bot + 1):
        t = (y - top) / span
        for thr, col in bands:
            if t >= thr:
                c = col
        row = a[y]
        row[row[:, 3] > 0] = c
    return Image.fromarray(a)


def strip(frames):
    w, h = frames[0].size
    s = new(w * len(frames), h)
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def px(d, pts, color):
    for x, y in pts:
        d.point((x, y), fill=color)


# --------------------------------------------------------------------------
# Enemies
# --------------------------------------------------------------------------
def slime(i):
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    hs = [10, 11, 12, 11][i]
    ws = [13, 12, 11, 12][i]
    bottom = 14
    top = bottom - hs
    left = 8 - ws // 2
    d.ellipse([left, top, left + ws - 1, bottom], fill=hexc("#4cc95a"))
    im = shade_rows(im, [(0, hexc("#5fdc6c")), (0.35, hexc("#4cc95a")),
                         (0.65, hexc("#35a548")), (0.85, hexc("#237a3a"))])
    d = ImageDraw.Draw(im)
    px(d, [(left + 3, top + 2), (left + 4, top + 2), (left + 3, top + 3)], hexc("#c5ffc0"))
    ey = top + int(hs * 0.45)
    for ex in (5, 9):
        d.rectangle([ex, ey, ex + 1, ey + 1], fill=hexc("#ffffff"))
        d.point((ex + 1, ey + 1), fill=OUTLINE)
    px(d, [(7, ey + 4), (8, ey + 4)], OUTLINE)
    return outline(im)


def bat(i):
    im = new(18, 16)
    d = ImageDraw.Draw(im)
    wy = [-4, -1, 3, -1][i]
    wing = hexc("#7a3fb0")
    wing_hi = hexc("#9a5fd0")
    for mirror in (False, True):
        def X(x):
            return 17 - x if mirror else x
        pts = [(X(6), 7), (X(1), 7 + wy), (X(3), 9 + wy), (X(6), 12)]
        d.polygon(pts, fill=wing)
        d.line([(X(6), 8), (X(2), 8 + wy)], fill=wing_hi)
    d.ellipse([6, 6, 11, 13], fill=hexc("#a266e0"))
    px(d, [(6, 5), (6, 4), (11, 5), (11, 4)], hexc("#a266e0"))
    px(d, [(7, 9), (10, 9)], hexc("#ff4a4a"))
    px(d, [(8, 12), (9, 12)], hexc("#ffffff"))
    return outline(im)


def brute(i):
    im = new(26, 26)
    d = ImageDraw.Draw(im)
    bob = [0, -1, 0, -1][i]
    legl = [0, 2, 0, -2][i]
    swing = [0, 1, 0, -1][i]
    red = hexc("#c0392b")
    dark = hexc("#8e2b22")
    light = hexc("#e0604f")
    # legs
    d.rectangle([7, 18 + max(0, legl), 11, 23], fill=dark)
    d.rectangle([14, 18 + max(0, -legl), 18, 23], fill=dark)
    # arms
    d.rectangle([2, 10 + bob + swing, 6, 19 + bob + swing], fill=red)
    d.rectangle([19, 10 + bob - swing, 23, 19 + bob - swing], fill=red)
    d.rectangle([2, 17 + bob + swing, 6, 20 + bob + swing], fill=dark)
    d.rectangle([19, 17 + bob - swing, 23, 20 + bob - swing], fill=dark)
    # torso
    d.rounded_rectangle([5, 9 + bob, 20, 20 + bob], radius=3, fill=red)
    d.rectangle([7, 16 + bob, 18, 20 + bob], fill=dark)
    d.line([(7, 11 + bob), (12, 11 + bob)], fill=light)
    # head
    d.rounded_rectangle([8, 3 + bob, 17, 10 + bob], radius=2, fill=light)
    # horns
    px(d, [(7, 3 + bob), (7, 2 + bob), (6, 1 + bob), (18, 3 + bob), (18, 2 + bob), (19, 1 + bob)],
       hexc("#f3e9c6"))
    # face
    px(d, [(10, 6 + bob), (11, 6 + bob), (14, 6 + bob), (15, 6 + bob)], hexc("#ffd23a"))
    px(d, [(10, 9 + bob), (12, 9 + bob), (13, 9 + bob), (15, 9 + bob)], hexc("#ffffff"))
    return outline(im)


# --------------------------------------------------------------------------
# Pickups / projectiles
# --------------------------------------------------------------------------
def gem(i, big=False):
    s = 14 if big else 10
    im = new(s, s)
    d = ImageDraw.Draw(im)
    c = s // 2
    r = c - 1
    main = hexc("#ffc938") if big else hexc("#4fc3ff")
    light = hexc("#fff1a0") if big else hexc("#a6e8ff")
    dark = hexc("#d98a10") if big else hexc("#2a7fd0")
    d.polygon([(c, 1), (s - 2, c), (c, s - 2), (1, c)], fill=main)
    d.polygon([(c, 1), (s - 2, c), (c, c)], fill=light)
    d.polygon([(c, c), (s - 2, c), (c, s - 2)], fill=dark)
    sp = [(c - 2, c - 2), (c - 1, c - 2), (c, c - 3), (c - 2, c - 1)][i]
    d.point(sp, fill=hexc("#ffffff"))
    return outline(im)


def bolt(i):
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    tail = [10, 12, 11, 13][i]
    for k in range(5):
        r = 3 - k * 0.5
        cx = 15 - k * (tail / 5.0) * 1.2
        a = int(255 * (1 - k / 5.0) * 0.8)
        d.ellipse([cx - r, 5 - r, cx + r, 5 + r], fill=(90, 190, 255, a))
    d.ellipse([12, 2, 18, 8], fill=hexc("#6fd0ff"))
    d.ellipse([13, 3, 17, 7], fill=hexc("#d6f6ff"))
    d.point((15, 5), fill=hexc("#ffffff"))
    return im


def orb(i):
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 3, 13, 14], fill=hexc("#ff8a2e"))
    d.ellipse([4, 5, 11, 12], fill=hexc("#ffc94a"))
    d.ellipse([6, 7, 9, 10], fill=hexc("#fff4c4"))
    flick = [(7, 2), (8, 1), (8, 2), (7, 1)][i]
    px(d, [flick, (flick[0] + 1, flick[1] + 1)], hexc("#ff8a2e"))
    return outline(im)


# --------------------------------------------------------------------------
# World: ground tiles, decorations, vignette
# --------------------------------------------------------------------------
def ground_tiles():
    pal = [hexc(c) for c in ("#3d7d3a", "#468a40", "#377234", "#52994a")]
    weights = [0.70, 0.14, 0.12, 0.04]
    tiles = []
    for v in range(4):
        t = np.zeros((32, 32, 4), dtype=np.uint8)
        for y in range(32):
            for x in range(32):
                t[y, x] = pal[np.random.choice(4, p=weights)]
        im = Image.fromarray(t)
        d = ImageDraw.Draw(im)
        for _ in range(4 + v):  # grass blades, wrapping at edges for seamless tiling
            bx, by = random.randrange(32), random.randrange(32)
            for k in range(3):
                d.point(((bx) % 32, (by - k) % 32), fill=hexc("#5fae52"))
            d.point(((bx + 1) % 32, (by - 2) % 32), fill=hexc("#5fae52"))
        if v == 3:  # dirt patch
            for _ in range(40):
                dx, dy = random.randint(-6, 6), random.randint(-4, 4)
                if (dx / 6) ** 2 + (dy / 4) ** 2 < 1:
                    d.point((16 + dx, 16 + dy), fill=hexc("#6b5a3a"))
        tiles.append(im)
    return strip(tiles)


def decor():
    sprites = []

    def flower(petal, center):
        im = new(16, 16)
        d = ImageDraw.Draw(im)
        px(d, [(8, 9), (8, 10), (8, 11), (8, 12), (7, 11), (9, 10)], hexc("#2f8a3a"))
        px(d, [(8, 6), (7, 7), (9, 7), (8, 8), (6, 7), (10, 7)], petal)
        d.point((8, 7), fill=center)
        return outline(im)

    sprites.append(flower(hexc("#e8473f"), hexc("#ffe14d")))
    sprites.append(flower(hexc("#f5d03b"), hexc("#d9622b")))

    im = new(16, 16)  # grass tuft
    d = ImageDraw.Draw(im)
    for bx, h in ((4, 5), (6, 7), (8, 6), (10, 7), (12, 4)):
        for k in range(h):
            d.point((bx + (1 if k > h - 3 else 0), 13 - k), fill=hexc("#5fae52") if k % 2 else hexc("#3f8f3c"))
    sprites.append(outline(im))

    im = new(16, 16)  # rock
    d = ImageDraw.Draw(im)
    d.ellipse([3, 6, 13, 13], fill=hexc("#8d93a0"))
    im = shade_rows(im, [(0, hexc("#b4bac6")), (0.4, hexc("#8d93a0")), (0.75, hexc("#656b78"))])
    d = ImageDraw.Draw(im)
    px(d, [(5, 8), (6, 8), (5, 9)], hexc("#e1e5ee"))
    sprites.append(outline(im))

    im = new(16, 16)  # mushroom
    d = ImageDraw.Draw(im)
    d.rectangle([7, 9, 9, 13], fill=hexc("#e9dcb8"))
    d.ellipse([4, 4, 12, 10], fill=hexc("#d8433b"))
    px(d, [(6, 6), (9, 5), (10, 7)], hexc("#ffffff"))
    sprites.append(outline(im))

    im = new(16, 16)  # bush
    d = ImageDraw.Draw(im)
    for cx, cy, r in ((5, 10, 4), (10, 10, 4), (8, 7, 4)):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=hexc("#2f7d3a"))
    im = shade_rows(im, [(0, hexc("#4aa653")), (0.45, hexc("#2f7d3a")), (0.8, hexc("#1f5a2b"))])
    sprites.append(outline(im))
    return strip(sprites)


def vignette():
    n = 256
    y, x = np.mgrid[0:n, 0:n]
    r = np.sqrt(((x - n / 2) / (n / 2)) ** 2 + ((y - n / 2) / (n / 2)) ** 2)
    a = np.clip((r - 0.55) / 0.75, 0, 1) ** 1.6 * 190
    arr = np.zeros((n, n, 4), dtype=np.uint8)
    arr[..., 3] = a.astype(np.uint8)
    return Image.fromarray(arr)


def make_sprites():
    strip([slime(i) for i in range(4)]).save(out("sprites", "enemies", "slime.png"))
    strip([bat(i) for i in range(4)]).save(out("sprites", "enemies", "bat.png"))
    strip([brute(i) for i in range(4)]).save(out("sprites", "enemies", "brute.png"))
    strip([gem(i) for i in range(4)]).save(out("sprites", "fx", "gem.png"))
    strip([gem(i, True) for i in range(4)]).save(out("sprites", "fx", "gem_big.png"))
    strip([bolt(i) for i in range(4)]).save(out("sprites", "fx", "bolt.png"))
    strip([orb(i) for i in range(4)]).save(out("sprites", "fx", "orb.png"))
    ground_tiles().save(out("sprites", "world", "ground.png"))
    decor().save(out("sprites", "world", "decor.png"))
    vignette().save(out("sprites", "world", "vignette.png"))


# --------------------------------------------------------------------------
# Audio
# --------------------------------------------------------------------------
SR = 22050


def t_arr(dur):
    return np.arange(int(SR * dur)) / SR


def osc(kind, phase, duty=0.5):
    p = phase % 1.0
    if kind == "square":
        return np.where(p < duty, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(p - 0.5) - 1
    if kind == "saw":
        return 2 * p - 1
    if kind == "noise":
        return np.random.uniform(-1, 1, len(phase))
    raise ValueError(kind)


def tone(f0, f1, dur, kind="square", vol=0.5, decay=4.0, attack=0.003, duty=0.5):
    t = t_arr(dur)
    f = f0 + (f1 - f0) * (t / dur)
    phase = np.cumsum(f) / SR
    w = osc(kind, phase, duty)
    env = np.exp(-decay * t / dur) * np.minimum(1, t / attack)
    return w * env * vol


def noise(dur, vol=0.5, decay=6.0, lp=0.0):
    t = t_arr(dur)
    w = np.random.uniform(-1, 1, len(t))
    if lp > 0:  # one-pole low-pass
        y = np.zeros_like(w)
        for i in range(1, len(w)):
            y[i] = y[i - 1] + (1 - lp) * (w[i] - y[i - 1])
        w = y * 2.5
    return w * np.exp(-decay * t / dur) * vol


def mix(*parts):
    n = max(len(p) for p in parts)
    o = np.zeros(n)
    for p in parts:
        o[:len(p)] += p
    return o


def seq(notes, dur, **kw):
    return np.concatenate([tone(f, f, dur, **kw) for f in notes])


def save_wav(name, data, peak=0.85):
    data = np.asarray(data, dtype=np.float64)
    m = np.max(np.abs(data)) or 1
    data = data / m * peak
    pcm = (data * 32767).astype(np.int16)
    with wave.open(out("audio", name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def make_sfx():
    save_wav("shoot", tone(950, 320, 0.09, "square", decay=5, duty=0.25))
    save_wav("hit", mix(noise(0.04, 0.6, 7, lp=0.5), tone(220, 110, 0.05, "tri", 0.6, 5)))
    save_wav("kill", mix(tone(320, 70, 0.14, "tri", 0.8, 4), noise(0.09, 0.4, 6, lp=0.4)))
    save_wav("pickup", seq([880, 1320], 0.045, vol=0.5, decay=2.0, duty=0.25))
    save_wav("levelup", np.concatenate([
        seq([mtof(m) for m in (72, 76, 79, 84)], 0.085, vol=0.5, decay=1.5, duty=0.25),
        tone(mtof(84), mtof(84), 0.35, "square", 0.5, 3, duty=0.25),
    ]))
    save_wav("hurt", mix(tone(170, 55, 0.26, "saw", 0.7, 3), noise(0.18, 0.5, 5, lp=0.3)))
    t = t_arr(0.22)
    sw = noise(0.22, 0.8, 0.5, lp=0.55) * np.sin(np.pi * t / 0.22)
    save_wav("dodge", sw)
    save_wav("nova", mix(tone(130, 35, 0.45, "tri", 0.9, 3),
                         noise(0.45, 0.5, 4, lp=0.6),
                         tone(700, 120, 0.22, "square", 0.3, 4, duty=0.125)))
    save_wav("gameover", seq([mtof(m) for m in (69, 66, 62, 57)], 0.22, kind="saw", vol=0.5, decay=1.2))
    save_wav("select", tone(700, 900, 0.06, "square", 0.5, 2, duty=0.25))


def make_music():
    bpm = 132
    step = 60.0 / bpm / 2  # 8th notes
    bars = 16
    steps = bars * 8
    total = steps * step
    n = int(SR * (total + 1.5))
    buf = np.zeros(n)

    def put(sig, at):
        i = int(at * SR)
        e = min(n, i + len(sig))
        buf[i:e] += sig[:e - i]

    chords = [  # (bass midi, chord tones)
        (45, [57, 60, 64]),  # Am
        (41, [53, 57, 60]),  # F
        (48, [55, 60, 64]),  # C
        (43, [55, 59, 62]),  # G
    ]
    rnd = random.Random(21)
    arp_pat = [0, 1, 2, 1, 0, 1, 2, 1]
    hook = []
    for _ in range(4):
        hook.append([rnd.choice([None, 0, 1, 2, 2]) for _ in range(8)])
    for bar in range(bars):
        bass, tones = chords[bar % 4]
        base_t = bar * 8 * step
        for s in range(8):
            at = base_t + s * step
            # bass
            bn = bass + (12 if s in (3, 7) else 0)
            put(tone(mtof(bn), mtof(bn), step * 0.95, "tri", 0.55, 2.5), at)
            # arp
            an = tones[arp_pat[s]] + 12
            put(tone(mtof(an), mtof(an), step * 0.9, "square", 0.16, 3.5, duty=0.125), at)
            # lead hook in sections B (bars 4-7 and 12-15)
            if (bar // 4) % 2 == 1:
                h = hook[bar % 4][s]
                if h is not None:
                    ln = tones[h] + 24
                    put(tone(mtof(ln), mtof(ln), step * 1.6, "square", 0.2, 2.5, duty=0.25), at)
            # drums
            if s in (0, 4):
                put(tone(160, 40, 0.14, "tri", 0.85, 5), at)
            if s in (2, 6):
                put(mix(noise(0.11, 0.45, 6, lp=0.2), tone(220, 160, 0.08, "tri", 0.3, 6)), at)
            if s % 2 == 1:
                put(noise(0.035, 0.18, 6), at)
    # wrap the tail onto the start for a seamless loop
    loop_n = int(SR * total)
    tail = buf[loop_n:]
    buf = buf[:loop_n]
    buf[:len(tail)] += tail
    save_wav("music", buf, peak=0.8)


if __name__ == "__main__":
    import gen_player
    gen_player.main()
    make_sprites()
    import gen_extra
    gen_extra.main()
    make_sfx()
    make_music()
    print("assets generated")
