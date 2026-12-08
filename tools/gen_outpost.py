#!/usr/bin/env python3
"""Outpost upgrade art (original, CC0): add-ons that stand beside the player's works, plus a damage overlay.
Same palettes and paint helpers as gen_freight.py.
Run from repo root:  python3 tools/gen_outpost.py      (deterministic: every frame has its own seed)
Writes assets/sprites/outpost_extras.png 384x96 (4 frames 96x96, bottom-centred, base y=94):
  0 bigger rig (lattice derrick + hopper + lamp), 1 storm shield pylon, 2 deep rig (pump-jack + 2 ore bins),
  3 damage debris overlay for a 96x80 works building (draw it 16px above the building's top, so bases line up).
"""
import os
import random

from gen_freight import (AMBER, DEST, IRON, METAL, ORANGE, ORE, OUT, REGOLITH, WOOD, blend, canvas, glow, heap, lamp,
                         line, mask, outline_of, pal, put, rect, shape, strut, under_shadow)

CYAN = pal("0e4a62", "14869a", "26c4cc", "7cf0e8", "e8fffc")


# ---------------------------------------------------------------- 0: bigger rig (about 36x70)
def rig():
    rng = random.Random(3001)
    im = canvas(96, 96)
    cx = 42
    top, foot = 34, 91

    def half(y):
        return 4 + (y - top) * 7.0 / (foot - top)

    # lattice bracing behind the legs
    levels = (36, 47, 60, 74, 89)
    for y0, y1 in zip(levels, levels[1:]):
        a, b = half(y0), half(y1)
        for pts in ([(cx - a, y0), (cx + b, y1)], [(cx + a, y0), (cx - b, y1)]):
            line(im, pts, OUT, 1)
        line(im, [(cx - b, y1), (cx + b, y1)], OUT, 3)
        line(im, [(cx - b, y1), (cx + b, y1)], METAL[3], 1)
    strut(im, (cx - 4, top), (cx - 11, foot), METAL, 3)
    strut(im, (cx + 4, top), (cx + 11, foot), METAL, 3)
    # drill string, motor, bit
    rect(im, cx - 2, 37, cx + 2, 86, OUT)
    rect(im, cx - 1, 37, cx, 86, METAL[4])
    rect(im, cx + 1, 37, cx + 1, 86, METAL[2])
    shape(im, rng, ORANGE, grain=0.06, rects=[(cx - 6, 51, cx + 6, 62)])
    rect(im, cx - 4, 54, cx + 4, 55, IRON[1])
    rect(im, cx - 4, 58, cx + 4, 59, IRON[1])
    shape(im, rng, METAL[1:], polys=[[(cx - 4, 79), (cx + 4, 79), (cx, 89)]])
    line(im, [(cx - 3, 83), (cx + 2, 80)], IRON[2])
    line(im, [(cx - 1, 87), (cx + 1, 85)], IRON[2])
    # spoil around the bore
    heap(im, rng, cx, 93, 10, 6, REGOLITH)
    # crown block and lamp
    shape(im, rng, ORANGE[1:], grain=0.06, rects=[(cx - 7, 31, cx + 7, 36)])
    lamp(im, cx, 27, 8)
    # feet
    for x in (cx - 11, cx + 11):
        shape(im, rng, IRON[2:], rects=[(x - 2, 91, x + 2, 93)])
    # side hopper on stilts, fed by a chute from the motor
    for x in (52, 63):
        strut(im, (x, 70), (x, 92), IRON, 2)
        shape(im, rng, IRON[2:], rects=[(x - 1, 92, x + 2, 93)])
    line(im, [(53, 80), (63, 89)], OUT)
    m = mask(96, 96, lines=[([(cx + 7, 56), (57, 61)], 3)])
    outline_of(im, m)
    for x, y in m:
        put(im, x, y, METAL[3] if (x, y - 1) not in m else METAL[2])
    heap(im, rng, 58, 66, 8, 7, ORE[1:])
    shape(im, rng, METAL[2:], grain=0.05, form=0.8, rects=[(49, 64, 66, 69)])
    shape(im, rng, METAL[1:5], grain=0.05, form=0.8, polys=[[(49, 70), (66, 70), (61, 80), (54, 80)]])
    rect(im, 49, 67, 66, 68, ORANGE[3])
    rect(im, 60, 67, 66, 68, ORANGE[2])
    shape(im, rng, IRON[1:], rects=[(55, 81, 60, 82)])
    under_shadow(im, 48, 92, 22, 3)
    return im


# ---------------------------------------------------------------- 1: storm shield pylon (about 24x78)
def ring_half(im, cx, cy, rx, ry, front):
    """One half of a tilted emitter ring, so the mast can pass through it."""
    m = mask(im.width, im.height, ellipses=[(cx - rx, cy - ry, cx + rx, cy + ry)])
    m -= mask(im.width, im.height, ellipses=[(cx - rx + 3, cy - ry + 3, cx + rx - 3, cy + ry - 3)])
    m = {(x, y) for x, y in m if (y >= cy) == front}
    outline_of(im, m)
    for x, y in m:
        if front:
            c = CYAN[3] if (x, y - 1) not in m else METAL[4] if x < cx + 4 else METAL[2]
        else:
            c = CYAN[2] if (x, y + 1) not in m else METAL[2]
        put(im, x, y, c)


def pylon():
    rng = random.Random(3002)
    im = canvas(96, 96)
    cx = 48
    glow(im, cx, 58, 17, CYAN[2], 60)
    glow(im, cx, 26, 15, CYAN[2], 80)
    # plinth
    shape(im, rng, IRON[2:], grain=0.08, polys=[[(cx - 8, 83), (cx + 8, 83), (cx + 11, 87), (cx - 11, 87)]])
    shape(im, rng, IRON[1:5], grain=0.08, rects=[(cx - 11, 88, cx + 11, 93)])
    for x in range(cx - 9, cx + 10):
        for y in (90, 91):
            put(im, x, y, ORANGE[3] if ((x + y) // 3) % 2 else IRON[0])
    # braces and mast
    for s in (-1, 1):
        strut(im, (cx + s * 8, 83), (cx + s * 3, 71), METAL, 2)
    shape(im, rng, METAL[1:], grain=0.03, form=0.15, rects=[(cx - 2, 30, cx + 2, 84)])
    rect(im, cx - 1, 31, cx - 1, 83, METAL[5])
    # coil: stacked glowing windings between two collars
    for y in (46, 69):
        shape(im, rng, METAL[1:], grain=0.04, rects=[(cx - 7, y, cx + 7, y + 3)])
    rect(im, cx - 6, 50, cx + 6, 68, OUT)
    for y in range(50, 69, 4):
        rect(im, cx - 5, y, cx + 5, y + 2, CYAN[2])
        rect(im, cx - 4, y, cx + 1, y, CYAN[4])
        rect(im, cx - 5, y + 2, cx + 5, y + 2, CYAN[1])
        put(im, cx - 5, y + 1, CYAN[3])
        rect(im, cx + 4, y + 1, cx + 5, y + 1, CYAN[1])
        put(im, cx - 6, y + 3, CYAN[0])
        put(im, cx + 6, y + 3, CYAN[0])
    # emitter ring with the glowing tip above it
    ring_half(im, cx, 31, 11, 6, False)
    shape(im, rng, METAL[1:], rects=[(cx - 2, 23, cx + 2, 33)])
    ring_half(im, cx, 31, 11, 6, True)
    orb = mask(96, 96, ellipses=[(cx - 4, 16, cx + 4, 24)])
    for x, y in orb:
        d = abs(x - (cx - 1)) + abs(y - 19)
        put(im, x, y, CYAN[4] if d <= 2 else CYAN[3] if d <= 4 else CYAN[2])
    outline_of(im, orb)
    for x, y in ((cx - 9, 22), (cx - 8, 23), (cx - 7, 21), (cx + 8, 19), (cx + 9, 18), (cx + 7, 20)):
        put(im, x, y, CYAN[3])
    under_shadow(im, cx, 92, 15, 3)
    return im


# ---------------------------------------------------------------- 2: deep rig (about 56x56)
def ore_bin(im, rng, x, w, gem):
    heap(im, rng, x + w // 2, 82, w // 2 - 1, 7, ORE[1:])
    shape(im, rng, METAL[1:5], grain=0.06, polys=[[(x, 81), (x + w, 81), (x + w - 2, 92), (x + 2, 92)]])
    rect(im, x, 81, x + w, 82, METAL[4])
    rect(im, x + 2, 86, x + w - 2, 88, ORANGE[2])
    rect(im, x + 2, 86, x + w // 2, 86, ORANGE[3])
    for gx, gy in ((x + w // 2 - 3, 78), (x + w // 2 + 2, 79), (x + w // 2, 76)):
        put(im, gx, gy, gem)
        put(im, gx + 1, gy, gem)
    for fx in (x + 3, x + w - 5):
        rect(im, fx, 93, fx + 2, 93, IRON[1])


def deep_rig():
    rng = random.Random(3003)
    im = canvas(96, 96)
    # skid
    shape(im, rng, IRON[1:5], grain=0.08, rects=[(21, 88, 72, 92)])
    # engine house at the back right and the crank counterweight
    shape(im, rng, IRON[2:], grain=0.08, rects=[(58, 66, 73, 87)])
    for y in (70, 74):
        rect(im, 61, y, 70, y + 1, IRON[0])
    strut(im, (66, 52), (66, 68), METAL, 3)
    shape(im, rng, ORANGE[:4], grain=0.06, ellipses=[(58, 58, 74, 74)])
    shape(im, rng, METAL[2:], ellipses=[(63, 63, 69, 69)])
    put(im, 66, 66, OUT)
    # samson post (A-frame)
    strut(im, (46, 49), (36, 87), METAL, 4)
    strut(im, (48, 49), (56, 87), METAL, 4)
    line(im, [(41, 70), (52, 70)], OUT, 3)
    line(im, [(41, 70), (52, 70)], METAL[3], 1)
    # walking beam, pivot, horse head
    shape(im, rng, ORANGE[1:], grain=0.06, form=0.7, polys=[[(27, 45), (69, 50), (69, 56), (27, 52)]])
    line(im, [(29, 46), (68, 51)], ORANGE[4])
    shape(im, rng, ORANGE[1:], grain=0.06,
          polys=[[(30, 41), (24, 42), (21, 47), (20, 54), (22, 61), (27, 62), (28, 54), (31, 51)]])
    shape(im, rng, METAL[2:], ellipses=[(43, 45, 51, 53)])
    put(im, 47, 49, OUT)
    # lamp on the pivot
    strut(im, (47, 44), (47, 43), METAL, 2)
    lamp(im, 47, 41, 8)
    # polished rod and bore head
    for x in (22, 26):
        line(im, [(x, 62), (x, 70)], OUT)
    rect(im, 23, 62, 25, 76, OUT)
    rect(im, 24, 62, 24, 76, METAL[5])
    shape(im, rng, METAL[1:], rects=[(21, 71, 28, 76)])
    shape(im, rng, IRON[2:], grain=0.06, rects=[(19, 77, 30, 87)])
    shape(im, rng, METAL[1:5], rects=[(18, 79, 31, 81)])
    shape(im, rng, ORANGE[1:], ellipses=[(21, 82, 27, 88)])
    put(im, 24, 85, OUT)
    # ore bins in front
    ore_bin(im, rng, 33, 17, (255, 196, 80, 255))
    ore_bin(im, rng, 55, 17, (160, 214, 255, 255))
    under_shadow(im, 47, 92, 31, 3)
    return im


# ---------------------------------------------------------------- 3: damage overlay (about 90 wide)
def scorch(im, rng, cx, cy, rx, ry):
    """Ragged translucent soot: it darkens whatever wall is underneath."""
    for y in range(cy - ry - 2, cy + ry + 3):
        for x in range(cx - rx - 2, cx + rx + 3):
            r = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + rng.uniform(-0.22, 0.22)
            if r < 1 and 0 <= y < 94:
                a = 205 if r < 0.25 else 150 if r < 0.6 else 85
                put(im, x, y, (26, 16, 24, a))
    for dx, n in ((-rx // 2, 4), (1, 6), (rx // 2, 3)):  # a few soft smoke licks climbing the wall
        for i in range(n):
            for x in range(cx + dx - 1, cx + dx + (2 if i < n - 2 else 1)):
                put(im, x, cy - ry + 1 - i, (26, 16, 24, 120 - i * 14))
    for _ in range(4):
        x, y = cx + rng.randint(-rx // 2, rx // 2), cy + rng.randint(-ry // 2, ry // 2)
        put(im, x, y, AMBER[2])
        put(im, x + 1, y, AMBER[1])


def crack(im, pts):
    line(im, pts, OUT, 1)
    for x, y in pts[1:-1]:
        put(im, x + 1, y, (214, 206, 190, 170))


def rock(im, rng, cx, base, rx, h):
    poly = [(cx - rx, base - h // 4), (cx - rx * 0.6, base - h * 0.85), (cx + rx * 0.1, base - h),
            (cx + rx * 0.8, base - h * 0.65), (cx + rx, base - h * 0.2), (cx + rx * 0.6, base), (cx - rx * 0.7, base)]
    shape(im, rng, REGOLITH, grain=0.15, form=0.6, polys=[poly])
    line(im, [(cx, base - h + 2), (cx + 1, base - h // 2), (cx + rx // 2, base - 2)], REGOLITH[1])
    line(im, [(cx - rx * 0.5, base - h * 0.75), (cx, base - h + 1)], REGOLITH[4])


def pipe(im, p0, p1, width=6):
    m = mask(im.width, im.height, lines=[([p0, p1], width)])
    outline_of(im, m)
    for x, y in m:
        c = ORANGE[3] if (x, y - 1) not in m else ORANGE[2] if (x, y - 2) not in m else \
            ORANGE[0] if (x, y + 1) not in m else ORANGE[1]
        put(im, x, y, c)


def broken_end(im, x, y):
    """Torn pipe mouth: flange, dark bore and two jagged teeth."""
    shape(im, random.Random(x), METAL[1:], rects=[(x - 1, y - 4, x + 1, y + 3)])
    rect(im, x + 2, y - 2, x + 3, y + 1, OUT)
    for dx, dy in ((2, -4), (3, -5), (2, 3), (3, 3), (4, 4)):
        put(im, x + dx, y + dy, METAL[4])
        put(im, x + dx, y + dy + 1, OUT)


def damage():
    rng = random.Random(3004)
    im = canvas(96, 96)
    # soot and cracks on the walls
    scorch(im, rng, 30, 62, 11, 9)
    scorch(im, rng, 66, 73, 13, 10)
    scorch(im, rng, 49, 54, 9, 6)
    scorch(im, rng, 47, 89, 30, 4)
    crack(im, [(33, 58), (37, 65), (35, 70), (40, 77), (39, 82)])
    crack(im, [(37, 65), (43, 67)])
    crack(im, [(60, 58), (57, 62), (61, 66), (60, 70)])
    # bent panel leaning on the wall, folded along a crease
    shape(im, rng, METAL[1:5], grain=0.1, polys=[[(58, 71), (78, 66), (80, 77), (60, 81)]])
    shape(im, rng, METAL[:4], grain=0.1, polys=[[(60, 82), (80, 78), (73, 92), (57, 90)]])
    line(im, [(61, 81), (79, 77)], METAL[5])
    line(im, [(59, 73), (77, 69)], ORANGE[3], 3)
    for x in (63, 68, 73):
        line(im, [(x, 74 - (x - 59) // 4), (x + 2, 70 - (x - 59) // 4)], IRON[0], 2)
    for x, y in ((62, 77), (76, 73), (60, 87), (72, 87)):
        put(im, x, y, OUT)
        put(im, x, y - 1, METAL[5])
    # snapped girder poking up
    strut(im, (15, 90), (24, 67), METAL, 3)
    for x, y in ((23, 65), (24, 64), (26, 66), (26, 65)):
        put(im, x, y, METAL[4])
        put(im, x, y - 1, OUT)
    # broken pipe, two lengths
    pipe(im, (17, 78), (36, 83))
    broken_end(im, 37, 83)
    pipe(im, (44, 90), (57, 82))
    shape(im, rng, METAL[1:], rects=[(23, 76, 26, 84)])
    # rocks, big to small
    rock(im, rng, 11, 93, 8, 12)
    rock(im, rng, 84, 93, 9, 14)
    rock(im, rng, 29, 93, 5, 6)
    rock(im, rng, 54, 93, 6, 8)
    rock(im, rng, 75, 93, 4, 5)
    for x, y, r in ((22, 92, 2), (40, 93, 2), (66, 93, 2), (92, 92, 2), (4, 92, 2)):
        shape(im, rng, REGOLITH[1:], ellipses=[(x - r, y - r, x + r, min(93, y + r))])
    # loose boards, bolts and a few sparks
    strut(im, (38, 76), (52, 72), WOOD, 3)
    for x, y in ((17, 72), (45, 84), (70, 63), (82, 76), (33, 73)):
        put(im, x, y, METAL[4])
        put(im, x + 1, y, METAL[2])
        put(im, x + 1, y + 1, OUT)
    glow(im, 41, 81, 5, AMBER[3], 100)
    for x, y, c in ((41, 81, AMBER[4]), (43, 78, AMBER[3]), (44, 83, AMBER[3]), (40, 77, AMBER[2])):
        put(im, x, y, c)
    # soot flecks over the pile
    for _ in range(30):
        blend(im, rng.randint(8, 88), rng.randint(70, 92), (26, 16, 24), 0.55)
    return im


def main():
    sheet = canvas(384, 96)
    for i, f in enumerate((rig, pylon, deep_rig, damage)):
        sheet.paste(f(), (i * 96, 0))
    path = os.path.join(DEST, "outpost_extras.png")
    sheet.save(path)
    print("wrote", path, sheet.size)


if __name__ == "__main__":
    main()
