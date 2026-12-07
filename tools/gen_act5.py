#!/usr/bin/env python3
"""Act 5 art (original, CC0): the fern stalker, the home module and Gran's lantern.
Run from repo root:  python3 tools/gen_act5.py      (deterministic)
Writes into assets/sprites/:
  fern_stalker.png 240x32 (5 frames of 48x32, faces right, feet on y=29..31:
                   crouch, creep A, creep B, pounce (airborne), winded)
  home_module.png  96x80  (the farmhouse as a rocket cargo module; foot pads end on y=79, door centred)
  gran_lantern.png 14x20  (brass hand lantern hanging from an iron wall bracket)
"""
import os
import random
from PIL import ImageDraw

from gen_town import DOOR, GLOW, OUT as HOUT, WOOD, planks, shade, shingle_roof
from gen_verdance import DEST, canvas, mask, paint, pal, put


# ---------------------------------------------------------------- fern stalker
HIDE = pal("0e3236", "18484a", "286450", "4c8444", "729c46")   # deep teal -> olive
FARHIDE = pal("0a242a", "10343a", "194844")
BELLY = pal("6c7444", "949654", "bcb870")
RIDGE = (212, 232, 128, 255)
RIDGE_D = (146, 180, 80, 255)
STRIPE = (8, 32, 36, 255)
SOUT = (6, 16, 20, 255)
CLAW = (246, 232, 190, 255)
AMB = (255, 176, 32, 255)
AMB_L = (255, 232, 120, 255)
MOUTH = (132, 36, 44, 255)
TONGUE = (226, 108, 112, 255)


def m48(**kw):
    return mask(48, 32, **kw)


def flat(im, m, base, lit=None, low=None, outline=SOUT):
    """Clean cel shading: a lit band along the top, a shade band along the bottom, 1px outline round the part."""
    for x, y in m:
        c = base
        if lit and ((x, y - 1) not in m or (x, y - 2) not in m):
            c = lit
        elif low and ((x, y + 1) not in m or (x, y + 2) not in m):
            c = low
        put(im, x, y, c)
    for x, y in m:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if outline and (x + dx, y + dy) not in m:
                put(im, x + dx, y + dy, outline)


def limb(im, pts, far=False, thigh=2, reach=False):
    """pts = [hip, joint, foot]. A planted paw extends right of the foot point; reach=True spreads the claws."""
    hip, knee, (fx, fy) = pts
    m = m48(ellipses=[(hip[0] - thigh, hip[1] - thigh, hip[0] + thigh, hip[1] + thigh)],
            lines=[([hip, knee], 3), ([knee, (fx, fy - 1)], 2)])
    m |= m48(polys=[[(fx - 1, fy - 1), (fx + 2, fy - 1), (fx + 3, fy), (fx - 1, fy)]])
    if far:
        flat(im, m, FARHIDE[1], low=FARHIDE[0])
    else:
        flat(im, m, HIDE[2], lit=HIDE[3], low=HIDE[1])
    claw = BELLY[1] if far else CLAW
    if reach:
        for dx, dy in ((4, -2), (5, 0), (4, 2)):
            put(im, fx + dx - 1, fy + (dy // 2), claw)
            put(im, fx + dx, fy + dy, claw)
            put(im, fx + dx + 1, fy + dy, SOUT)
    else:
        put(im, fx + 1, fy, claw)
        put(im, fx + 3, fy, claw)


def tail_plume(im, spine):
    """Long tail: a slim stem from the rump that opens into one big notched feather."""
    (x0, y0), (x1, y1), (x2, y2) = spine
    stem = m48(lines=[([(x0, y0), (x1, y1)], 2)])
    ux, uy = x2 - x1, y2 - y1
    n = (ux * ux + uy * uy) ** 0.5
    ux, uy = ux / n, uy / n

    def at(t, w):
        return (round(x1 + ux * n * t - uy * w), round(y1 + uy * n * t + ux * w))

    vane = m48(polys=[[at(-0.1, 0), at(0.2, 2.2), at(0.35, 1.2), at(0.55, 3.2), at(0.68, 1.8), at(0.86, 2.8),
                       at(1.0, 0), at(0.86, -2.8), at(0.68, -1.8), at(0.55, -3.2), at(0.35, -1.2), at(0.2, -2.2)]])
    flat(im, stem | vane, HIDE[2], lit=HIDE[3], low=HIDE[1])
    d = ImageDraw.Draw(im)
    for t in (0.35, 0.7):
        for w in (-2, -1, 1, 2):
            x, y = at(t - abs(w) * 0.07, w)
            if (x, y) in vane:
                put(im, x, y, STRIPE)
    d.line([(x0, y0), (x1, y1), at(0.85, 0)], fill=RIDGE_D)
    put(im, *at(1.0, 0), RIDGE)


def ridge_and_stripes(im, torso, stripes):
    cols = {}
    for x, y in torso:
        cols[x] = min(y, cols.get(x, 99))
    for sx, length, lean in stripes:
        if sx not in cols:
            continue
        for i in range(length):
            x = sx - (i * lean) // 3
            y = cols[sx] + 1 + i
            for ex in ((0, 1) if i < length - 2 else (0,)):
                if (x + ex, y) in torso:
                    put(im, x + ex, y, STRIPE)
    for x, y in cols.items():
        put(im, x, y, RIDGE)


def head(im, ox, oy, eye="open", jaw=0):
    """Flat wedge head, 15 wide and only 7 tall; (ox, oy) is the top-left of the skull."""
    def o(pts):
        return [(x + ox, y + oy) for x, y in pts]

    if jaw:
        flat(im, m48(polys=[o([(5, 5), (13, 5), (12, 5 + jaw)])]), MOUTH)
        flat(im, m48(polys=[o([(3, 5), (12, 5 + jaw), (11, 6 + jaw), (8, 7 + jaw), (2, 7)])]), HIDE[2], low=HIDE[1])
    # one swept-back ear blade
    flat(im, m48(polys=[o([(2, 1), (-3, -2), (-1, 1), (3, 3)])]), HIDE[3])
    put(im, ox - 3, oy - 2, RIDGE)
    skull = m48(polys=[o([(1, 1), (3, 0), (9, 0), (11, 2), (14, 3), (15, 4), (14, 6), (3, 6), (0, 4)])])
    flat(im, skull, HIDE[2], lit=HIDE[3])
    for x in range(3, 10):
        put(im, ox + x, oy, RIDGE)
    for x, y in o([(1, 3), (2, 3), (3, 4), (4, 4)]):              # cheek stripe
        put(im, x, y, STRIPE)
    for x in range(7, 14):                                        # pale lip over the mouth line
        put(im, ox + x, oy + 5, BELLY[2])
        if not jaw:
            put(im, ox + x, oy + 6, BELLY[0])
    if jaw:
        for x in (8, 12):
            put(im, ox + x, oy + 6, CLAW)
    put(im, ox + 14, oy + 4, SOUT)                                # nose
    if eye == "open":
        for x in range(5, 10):
            put(im, ox + x, oy + 1, SOUT)
        for x, y, c in ((5, 2, SOUT), (6, 2, AMB_L), (7, 2, AMB), (8, 2, SOUT), (9, 2, AMB), (10, 2, SOUT),
                        (6, 3, AMB), (7, 3, AMB), (8, 3, SOUT), (9, 3, AMB), (5, 3, SOUT), (10, 3, SOUT),
                        (6, 4, SOUT), (7, 4, SOUT), (8, 4, SOUT), (9, 4, SOUT)):
            put(im, ox + x, oy + y, c)
    else:                                                        # drooping lid, a sliver of amber
        for x in range(5, 11):
            put(im, ox + x, oy + 2, SOUT)
        for x in (6, 7, 8, 9):
            put(im, ox + x, oy + 3, AMB)


def stalker(frame):
    im = canvas(48, 32)
    # per frame: tail spine, torso polygon, stripe x positions, head, far legs, near legs (hind, fore)
    if frame == 0:      # frozen crouch: haunches coiled high, chest and chin nearly on the ground
        tail = [(21, 22), (13, 25), (1, 22)]
        torso = [(18, 21), (20, 18), (23, 17), (26, 20), (30, 21), (33, 21), (35, 23), (33, 27), (22, 27), (18, 24)]
        stripes = [(22, 6, 1), (26, 5, 1), (30, 4, 1)]
        hx, hy, jaw, eye = 31, 21, 0, "open"
        far = [[(25, 24), (29, 27), (26, 30)], [(33, 25), (34, 28), (39, 30)]]
        near = [[(21, 23), (25, 26), (20, 30)], [(30, 23), (27, 27), (32, 30)]]
    elif frame in (1, 2):
        a = frame == 1
        tail = [(21, 19), (13, 20 if a else 22), (1, 16 if a else 20)]
        torso = [(18, 18), (21, 16), (24, 17), (28, 18), (31, 17), (34, 19), (34, 22), (29, 24), (22, 23), (18, 22)]
        stripes = [(22, 5, 1), (26, 5, 1), (30, 5, 1)]
        hx, hy, jaw, eye = 31, 16 if a else 17, 0, "open"
        if a:   # near fore reaches, near hind pushes back
            far = [[(24, 21), (28, 25), (26, 30)], [(30, 21), (28, 26), (29, 30)]]
            near = [[(21, 21), (20, 26), (15, 30)], [(31, 21), (34, 26), (37, 30)]]
        else:   # near hind steps up under the belly, near fore planted back, far fore lifted
            far = [[(22, 21), (19, 26), (17, 30)], [(32, 21), (37, 23), (39, 27)]]
            near = [[(22, 21), (26, 25), (24, 30)], [(30, 21), (28, 26), (29, 30)]]
    elif frame == 3:    # pounce: long arc, forelegs out, hind legs trailing, nothing touching the ground
        tail = [(19, 17), (12, 17), (2, 10)]
        torso = [(16, 17), (19, 14), (23, 13), (27, 12), (31, 10), (34, 11), (34, 15), (29, 18), (21, 19), (17, 20)]
        stripes = [(21, 5, 2), (25, 5, 2), (29, 5, 2)]
        hx, hy, jaw, eye = 30, 6, 3, "open"
        far = [[(22, 17), (16, 21), (11, 21)], [(30, 15), (35, 18), (39, 17)]]
        near = [[(19, 17), (17, 23), (10, 26)], [(28, 16), (33, 21), (40, 23)]]
    else:               # winded: belly flat, legs splayed, chin down, panting
        tail = [(19, 26), (13, 28), (1, 27)]
        torso = [(16, 25), (19, 22), (23, 21), (27, 23), (30, 22), (34, 24), (34, 28), (29, 29), (19, 29), (16, 27)]
        stripes = [(21, 6, 1), (26, 5, 1), (30, 5, 1)]
        hx, hy, jaw, eye = 31, 22, 0, "tired"
        far = [[(23, 26), (27, 24), (29, 22)], [(30, 26), (37, 28), (42, 30)]]
        near = [[(20, 26), (16, 29), (9, 30)], [(28, 26), (31, 29), (37, 30)]]

    for leg in far:
        limb(im, leg, far=True)
    tail_plume(im, tail)
    body = m48(polys=[torso])
    flat(im, body, HIDE[2], lit=HIDE[3], low=BELLY[0])
    ridge_and_stripes(im, body, stripes)
    limb(im, near[0], thigh=3)
    limb(im, near[1], thigh=2, reach=frame == 3)
    for hip, _knee, _foot in near:                  # one dark band on each shoulder / haunch
        for x, y in ((hip[0] - 1, hip[1] - 1), (hip[0] - 1, hip[1]), (hip[0] - 2, hip[1] + 1)):
            put(im, x, y, STRIPE)
    head(im, hx, hy, eye, jaw)
    if frame == 4:
        for x, y in ((43, 29), (44, 29), (44, 30)):     # lolling tongue
            put(im, x, y, TONGUE)
        put(im, 45, 30, SOUT)
        for x, y in ((43, 18), (44, 17), (45, 20), (46, 20), (29, 17), (28, 16)):   # puffs of effort
            put(im, x, y, (232, 244, 236, 255))
    return im


def fern_stalker():
    sheet = canvas(240, 32)
    for i in range(5):
        sheet.paste(stalker(i), (i * 48, 0))
    return sheet


# ---------------------------------------------------------------- home module
RED = [(112, 52, 44), (150, 72, 56), (184, 98, 70)]      # the farmhouse clay shingles
METAL = [(62, 68, 82), (98, 108, 122), (142, 154, 164), (196, 206, 208)]
BRASS = [(122, 80, 32), (184, 132, 48), (232, 188, 80), (255, 232, 150)]


def o4(c):
    return tuple(c[:3]) + (255,)


def rivet(d, x, y):
    d.point([x, y], fill=METAL[3])
    d.point([x + 1, y + 1], fill=METAL[0])


def plate(d, box, fill=METAL[1]):
    x0, y0, x1, y1 = box
    d.rectangle(box, fill=fill, outline=HOUT)
    d.line([x0 + 1, y0 + 1, x1 - 1, y0 + 1], fill=METAL[2])
    d.line([x0 + 1, y0 + 1, x0 + 1, y1 - 1], fill=METAL[2])
    d.line([x1 - 1, y0 + 2, x1 - 1, y1 - 1], fill=METAL[0])


def home_module():
    rng = random.Random(951)
    im = canvas(96, 80)
    d = ImageDraw.Draw(im)

    # lifting lugs: the crane eyes it was loaded by
    for x in (24, 66):
        d.ellipse([x, 0, x + 7, 7], fill=METAL[2], outline=HOUT)
        d.ellipse([x + 2, 2, x + 5, 5], fill=(0, 0, 0, 0), outline=HOUT)
        plate(d, (x - 1, 5, x + 8, 8))

    # roof, farmhouse shingles with a clipped trapezoid top
    shingle_roof(d, None, 10, 85, 13, 32, RED, rng)
    d.rectangle([10, 13, 85, 32], outline=HOUT)
    d.polygon([(10, 13), (21, 7), (74, 7), (85, 13)], fill=RED[2], outline=HOUT)
    d.line([22, 8, 73, 8], fill=shade(RED[2], 1.15))
    for x in range(23, 74, 5):
        d.line([x, 9, x, 12], fill=RED[1])
    # capped chimney stub (the old stone chimney, sealed with a steel lid for flight)
    d.rectangle([54, 4, 63, 15], fill=(128, 126, 118), outline=HOUT)
    d.line([55, 5, 55, 14], fill=(160, 156, 146))
    d.line([62, 5, 62, 14], fill=(96, 94, 88))
    plate(d, (52, 2, 65, 5), METAL[2])
    # steel strap bands over the roof
    for x in (30, 70):
        plate(d, (x, 12, x + 3, 33))
        for y in (16, 23, 29):
            rivet(d, x + 1, y)
    # steel eave rail
    plate(d, (8, 31, 87, 35))
    for x in range(13, 86, 8):
        rivet(d, x, 33)

    # timber wall
    planks(d, 13, 36, 82, 63, WOOD, rng, pw=7)
    d.rectangle([13, 36, 82, 63], outline=HOUT)
    d.rectangle([14, 36, 81, 38], fill=shade(WOOD[0], 0.7))

    # porthole with warm light (left)
    cx, cy = 28, 50
    d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=METAL[2], outline=HOUT)
    d.arc([cx - 9, cy - 9, cx + 9, cy + 9], 150, 300, fill=METAL[3], width=1)
    d.arc([cx - 9, cy - 9, cx + 9, cy + 9], -30, 120, fill=METAL[0], width=1)
    d.ellipse([cx - 7, cy - 7, cx + 7, cy + 7], fill=GLOW[1], outline=HOUT)
    d.pieslice([cx - 6, cy - 6, cx + 6, cy + 6], 180, 270, fill=GLOW[2])
    d.arc([cx - 6, cy - 6, cx + 6, cy + 6], 0, 110, fill=GLOW[0], width=2)
    d.line([cx, cy - 6, cx, cy + 6], fill=WOOD[1])
    d.line([cx - 6, cy, cx + 6, cy], fill=WOOD[1])
    for x, y in ((cx - 1, cy - 9), (cx - 1, cy + 8), (cx - 9, cy - 1), (cx + 8, cy - 1)):
        rivet(d, x, y)

    # cargo manifest side (right): ratchet strap and a stencilled plate with an up arrow
    plate(d, (61, 42, 76, 57), METAL[2])
    ink = (40, 44, 56)
    d.polygon([(68, 45), (64, 49), (72, 49)], fill=ink)
    d.rectangle([67, 49, 69, 53], fill=ink)
    d.line([64, 54, 73, 54], fill=ink)
    for x, y in ((62, 43), (74, 43), (62, 55), (74, 55)):
        rivet(d, x, y)

    # door, centred (x 40..55), with the old brass knob and a lit pane
    plate(d, (38, 39, 57, 66))
    d.rectangle([40, 42, 55, 66], fill=DOOR[1], outline=HOUT)
    for x in (42, 47, 52):
        d.line([x, 43, x, 65], fill=DOOR[2])
        d.line([x + 2, 43, x + 2, 65], fill=DOOR[0])
    d.rectangle([44, 46, 51, 52], fill=GLOW[1], outline=HOUT)
    d.rectangle([44, 46, 47, 48], fill=GLOW[2])
    d.rectangle([51, 57, 52, 58], fill=BRASS[2])
    d.point([52, 58], fill=BRASS[0])
    for y in (41, 52, 63):
        rivet(d, 38, y)
        rivet(d, 56, y)

    # riveted metal skirt
    plate(d, (11, 64, 84, 72))
    for x in (24, 38, 57, 71):
        d.line([x, 65, x, 71], fill=METAL[0])
        d.line([x + 1, 65, x + 1, 71], fill=METAL[2])
    for x in range(14, 83, 5):
        rivet(d, x, 66)
        rivet(d, x, 70)
    # door sill with hazard paint
    d.rectangle([38, 65, 57, 69], fill=(236, 184, 52), outline=HOUT)
    for x in range(39, 57):
        for y in range(66, 69):
            if ((x + y) // 3) % 2:
                d.point([x, y], fill=(48, 40, 40))
    # thruster bells under the skirt
    for x in (25, 63):
        d.polygon([(x + 1, 73), (x + 6, 73), (x + 8, 77), (x - 1, 77)], fill=METAL[0], outline=HOUT)
        d.line([x + 1, 74, x, 76], fill=METAL[2])
        d.line([x, 77, x + 7, 77], fill=(150, 78, 40))
    # boarding steps from the door to the ground
    for x in (42, 52):
        d.rectangle([x, 72, x + 1, 79], fill=METAL[1])
        d.line([x - 1, 73, x - 1, 79], fill=HOUT)
        d.line([x + 2, 73, x + 2, 79], fill=HOUT)
    for y in (73, 77):
        d.rectangle([40, y, 55, y + 2], fill=METAL[2], outline=HOUT)
        d.line([41, y + 1, 54, y + 1], fill=METAL[3])

    # corner struts, braces and landing feet (mirrored; left side is the lit one)
    for side in (0, 1):
        def X(x):
            return x if side == 0 else 95 - x

        def poly(pts, fill):
            d.polygon([(X(x), y) for x, y in pts], fill=fill, outline=HOUT)

        poly([(13, 62), (16, 65), (7, 75), (4, 73)], METAL[1])             # splayed leg
        d.line([(X(13), 64), (X(5), 73)], fill=METAL[3 if side == 0 else 2])
        poly([(11, 33), (16, 33), (16, 64), (11, 64)], METAL[1])           # corner post
        lx = min(X(12), X(13))
        d.line([lx if side == 0 else lx, 34, lx, 63], fill=METAL[2])
        for y in (39, 47, 55, 61):
            rivet(d, min(X(13), X(14)), y)
        poly([(2, 75), (11, 75), (13, 79), (0, 79)], METAL[2])             # foot pad
        d.line([(X(3), 76), (X(10), 76)], fill=METAL[3])
        d.line([(X(0), 79), (X(13), 79)], fill=HOUT)
        d.ellipse([min(X(10), X(17)), 61, max(X(10), X(17)), 68], fill=METAL[2], outline=HOUT)   # knuckle
        rivet(d, min(X(13), X(14)), 64)
    return im


# ---------------------------------------------------------------- Gran's lantern
LANTERN = [
    "ooo...........",
    "oiooooooooo...",
    "oiIIIIIIIIio..",
    "oioooooooioo..",
    "oio.io..oio...",
    "oio..ioooio...",
    "ooo...oyyo....",
    ".....oyYBbo...",
    "....oyYBBBbo..",
    "...oYYBBBbbdo.",
    "....oooooooo..",
    "....obAWWAdo..",
    "...oyAWHWaado.",
    "...oyAHHWAado.",
    "...oyAWHWAado.",
    "...obaAWAaado.",
    "....obaaaado..",
    "...oyYBBBbbdo.",
    "...obbbbddddo.",
    "....oooooooo..",
]
LCOL = {
    "o": HOUT, "i": (74, 78, 92), "I": (128, 134, 148),
    "d": BRASS[0], "b": BRASS[1], "B": (210, 160, 62), "y": BRASS[2], "Y": BRASS[3],
    "a": (224, 120, 28), "A": (250, 164, 40), "W": (255, 212, 88), "H": (255, 248, 200),
}


def gran_lantern():
    im = canvas(14, 20)
    for y, row in enumerate(LANTERN):
        for x, c in enumerate(row):
            if c != ".":
                put(im, x, y, o4(LCOL[c]))
    return im


def main():
    for name, fn in (("fern_stalker", fern_stalker), ("home_module", home_module), ("gran_lantern", gran_lantern)):
        im = fn()
        im.save(os.path.join(DEST, name + ".png"))
        print("wrote", name, im.size)


if __name__ == "__main__":
    main()
