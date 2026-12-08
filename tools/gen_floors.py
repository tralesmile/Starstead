#!/usr/bin/env python3
"""Floor (32x32), back wall (32x48) and window (32x48) tiles for the public buildings of
Port Halden (original, CC0). Deterministic (fixed seeds). Same layout as gen_interior.py:
the lower part of the wall (y 26..47) is what the close camera sees, so each style's
character lives there. See scripts/interior_style.gd for which building uses which."""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "assets", "sprites")
OUT = (42, 26, 16)
BRASS = [(128, 92, 36), (190, 148, 62), (240, 208, 116)]


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def save(im, name):
    im.save(os.path.join(SPR, name))
    print("wrote", name)


def speckle(d, rng, x0, y0, x1, y1, base, n, ks=(0.93, 1.06)):
    for _ in range(n):
        d.point([rng.randrange(x0, x1 + 1), rng.randrange(y0, y1 + 1)], fill=shade(base, rng.choice(ks)))


def tiles16(rng, cols, grout, noise):
    """Four 16x16 tiles with a bevel; cols = (tl, tr, bl, br)."""
    im = Image.new("RGBA", (32, 32), grout)
    d = ImageDraw.Draw(im)
    for i, c in enumerate(cols):
        x, y = (i % 2) * 16, (i // 2) * 16
        d.rectangle([x, y, x + 14, y + 14], fill=c)
        d.line([x, y, x + 14, y], fill=shade(c, 1.07))
        d.line([x, y, x, y + 14], fill=shade(c, 1.05))
        d.line([x + 1, y + 14, x + 14, y + 14], fill=shade(c, 0.94))
        speckle(d, rng, x + 1, y + 1, x + 13, y + 13, c, noise)
    return im, d


# ------------------------------------------------------------------ floors
def floor_police():
    rng = random.Random(201)
    a, b = (132, 148, 164), (98, 114, 136)
    im, d = tiles16(rng, (a, b, b, a), (72, 82, 100), 14)
    for x, y in ((4, 9), (21, 25)):  # scuffs
        d.line([x, y, x + 4, y - 1], fill=(82, 94, 112))
    save(im, "int_floor_police.png")


def floor_bank():
    rng = random.Random(202)
    a, b = (232, 218, 186), (214, 196, 160)
    im, d = tiles16(rng, (a, b, b, a), (172, 150, 112), 8)
    # faint marble veins, kept inside each slab
    for ox, oy in ((0, 0), (16, 0), (0, 16), (16, 16)):
        x, y = ox + rng.randrange(2, 7), oy + 2
        base = a if (ox == oy) else b
        while y < oy + 13 and x < ox + 13:
            d.point([x, y], fill=shade(base, 0.9))
            d.point([x + 1, y], fill=shade(base, 1.07))
            x += rng.choice((0, 1, 1))
            y += 1
    # small green diamond where four slabs meet (wraps across tile edges)
    px = im.load()
    for dx in range(-3, 3):
        for dy in range(-3, 3):
            m = abs(dx + 0.5) + abs(dy + 0.5)
            if m <= 3:
                px[dx % 32, dy % 32] = (58, 104, 82, 255) if m <= 2 else BRASS[1] + (255,)
    save(im, "int_floor_bank.png")


def floor_hospital():
    rng = random.Random(203)
    a, b = (216, 232, 240), (206, 224, 236)
    im, d = tiles16(rng, (a, b, b, a), (158, 186, 198), 4)
    for x, y in ((3, 3), (19, 19)):  # polish glints
        d.line([x, y + 2, x + 2, y], fill=(248, 252, 250))
    save(im, "int_floor_hospital.png")


def floor_garage():
    rng = random.Random(204)
    base = (128, 124, 118)
    im = Image.new("RGBA", (32, 32), base)
    d = ImageDraw.Draw(im)
    speckle(d, rng, 0, 0, 31, 31, base, 150, (0.9, 0.95, 1.05, 1.1))
    d.line([0, 0, 31, 0], fill=shade(base, 0.8))  # expansion joints
    d.line([0, 0, 0, 31], fill=shade(base, 0.8))
    d.line([1, 1, 31, 1], fill=shade(base, 1.1))
    d.line([1, 1, 1, 31], fill=shade(base, 1.1))
    stain = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    s = ImageDraw.Draw(stain)
    s.ellipse([18, 18, 25, 22], fill=(50, 42, 36, 30))
    s.ellipse([20, 19, 23, 21], fill=(40, 32, 30, 35))
    s.point([14, 24], fill=(40, 32, 30, 110))
    im = Image.alpha_composite(im, stain)
    d = ImageDraw.Draw(im)
    d.line([6, 8, 9, 10], fill=shade(base, 0.82))  # hairline crack
    d.line([9, 10, 10, 13], fill=shade(base, 0.82))
    save(im, "int_floor_garage.png")


# ------------------------------------------------------------------ walls
def cap(d, c):
    d.rectangle([0, 0, 31, 3], fill=shade(c, 0.75))
    d.line([0, 0, 31, 0], fill=OUT)
    d.line([0, 1, 31, 1], fill=c)
    d.line([0, 3, 31, 3], fill=OUT)


def wall_police(d, rng):
    paint = (176, 188, 198)
    navy = (44, 62, 104)
    cap(d, (96, 108, 132))
    d.rectangle([0, 4, 31, 25], fill=paint)
    d.line([0, 4, 31, 4], fill=shade(paint, 0.75))
    speckle(d, rng, 0, 5, 31, 25, paint, 14)
    # white-and-blue duty stripe, then navy wainscot
    d.line([0, 26, 31, 26], fill=OUT)
    d.rectangle([0, 27, 31, 29], fill=(226, 230, 232))
    for x in range(0, 32, 8):
        d.rectangle([x, 27, x + 3, 29], fill=(60, 110, 176))
    d.line([0, 30, 31, 30], fill=OUT)
    d.rectangle([0, 31, 31, 43], fill=navy)
    d.line([0, 31, 31, 31], fill=shade(navy, 1.4))
    for x in (0, 16):
        d.line([x, 32, x, 43], fill=shade(navy, 0.65))
        d.line([x + 1, 32, x + 1, 43], fill=shade(navy, 1.22))
    d.rectangle([0, 44, 31, 47], fill=(30, 36, 54))
    d.line([0, 44, 31, 44], fill=(92, 104, 132))
    d.line([0, 47, 31, 47], fill=OUT)


def wall_bank(d, rng):
    green = (52, 100, 76)
    wood = (112, 66, 40)
    cap(d, BRASS[1])
    d.rectangle([0, 4, 31, 27], fill=green)
    d.line([0, 4, 31, 4], fill=shade(green, 0.65))
    for x in (4, 12, 20, 28):  # damask pinstripes
        d.line([x, 5, x, 27], fill=shade(green, 1.12))
        for y in range(9, 27, 8):
            d.point([x - 1, y], fill=shade(green, 1.25))
            d.point([x + 1, y], fill=shade(green, 1.25))
    # brass rail
    d.line([0, 28, 31, 28], fill=OUT)
    d.line([0, 29, 31, 29], fill=BRASS[2])
    d.line([0, 30, 31, 30], fill=BRASS[1])
    d.line([0, 31, 31, 31], fill=OUT)
    # raised mahogany panels
    d.rectangle([0, 32, 31, 43], fill=wood)
    d.rectangle([3, 34, 28, 41], fill=shade(wood, 1.12), outline=shade(wood, 0.6))
    d.line([4, 35, 27, 35], fill=shade(wood, 1.35))
    d.line([4, 40, 27, 40], fill=shade(wood, 0.85))
    d.rectangle([0, 44, 31, 47], fill=(64, 52, 44))
    d.line([0, 44, 31, 44], fill=BRASS[1])
    d.line([0, 47, 31, 47], fill=OUT)


def wall_hospital(d, rng):
    teal = (170, 216, 208)
    white = (232, 240, 238)
    cap(d, (150, 186, 184))
    d.rectangle([0, 4, 31, 27], fill=teal)
    d.line([0, 4, 31, 4], fill=shade(teal, 0.8))
    speckle(d, rng, 0, 5, 31, 27, teal, 8, (0.96, 1.04))
    d.line([0, 28, 31, 28], fill=OUT)
    d.rectangle([0, 29, 31, 30], fill=(70, 150, 148))
    d.line([0, 31, 31, 31], fill=OUT)
    d.rectangle([0, 32, 31, 43], fill=(176, 194, 196))  # grout
    for y in (32, 38):
        for x in range(0, 32, 8):
            d.rectangle([x, y, x + 6, y + 4], fill=white)
            d.line([x, y, x + 6, y], fill=(250, 253, 252))
    d.rectangle([0, 44, 31, 47], fill=(96, 148, 148))
    d.line([0, 44, 31, 44], fill=(150, 196, 194))
    d.line([0, 47, 31, 47], fill=OUT)


def wall_garage(d, rng):
    block = (150, 144, 134)
    cap(d, (112, 106, 100))
    d.rectangle([0, 4, 31, 39], fill=shade(block, 0.72))  # mortar
    for row, y in enumerate(range(4, 40, 9)):
        off = 0 if row % 2 else 8
        for x in range(off - 16, 32, 16):
            c = block
            d.rectangle([x + 1, y + 1, x + 15, y + 8], fill=c)
            d.line([x + 1, y + 1, x + 15, y + 1], fill=shade(c, 1.15))
    speckle(d, rng, 0, 5, 31, 39, block, 40, (0.85, 1.1))
    # hazard stripe skirting
    d.line([0, 39, 31, 39], fill=OUT)
    for x in range(32):
        for y in range(40, 47):
            d.point([x, y], fill=(228, 180, 48) if ((x + y) % 16) < 8 else (44, 40, 40))
    d.line([0, 40, 31, 40], fill=(255, 220, 110))
    d.line([0, 47, 31, 47], fill=OUT)


def window(im, frame):
    d = ImageDraw.Draw(im)
    d.rectangle([7, 6, 24, 25], fill=frame, outline=OUT)
    d.rectangle([9, 8, 22, 23], fill=(150, 200, 232), outline=OUT)
    for y in range(9, 23):
        t = (y - 9) / 13
        d.line([10, y, 21, y], fill=tuple(int(a * (1 - t) + b * t) for a, b in zip((196, 228, 246), (146, 196, 230))))
    d.line([11, 12, 14, 9], fill=(244, 250, 252))
    d.line([15, 9, 15, 22], fill=frame)
    d.line([16, 9, 16, 22], fill=shade(frame, 0.7))
    d.line([10, 15, 21, 15], fill=frame)
    d.rectangle([5, 25, 26, 27], fill=shade(frame, 1.15), outline=OUT)


FRAMES = {"police": (214, 218, 222), "bank": BRASS[1], "hospital": (236, 244, 242), "garage": (98, 104, 112)}

if __name__ == "__main__":
    for fn in (floor_police, floor_bank, floor_hospital, floor_garage):
        fn()
    for i, (name, fn) in enumerate((("police", wall_police), ("bank", wall_bank),
                                    ("hospital", wall_hospital), ("garage", wall_garage))):
        im = Image.new("RGBA", (32, 48), (0, 0, 0, 255))
        fn(ImageDraw.Draw(im), random.Random(300 + i))
        save(im, "int_wall_%s.png" % name)
        w = im.copy()
        window(w, FRAMES[name])
        if name == "police":  # bars on the station window
            d = ImageDraw.Draw(w)
            for x in (12, 19):
                d.line([x, 9, x, 22], fill=(52, 56, 66))
        save(w, "int_window_%s.png" % name)
