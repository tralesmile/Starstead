#!/usr/bin/env python3
"""Full-screen jail-cell view art at the 640x360 base resolution (original, CC0).
Deterministic (fixed seeds). 1px dark outlines, top-left light.
  jail_back.png  640x360  wall (y 0..218), cell floor (218..292), corridor (292..360);
                          the window x 196..296, y 44..116 is a fully transparent hole
                          (the game paints the sky behind it) with three iron bars.
  jail_bunk.png  170x70   cot       jail_stool.png 32x32  stool with tin cup
  jail_bars.png  640x292  the foreground cell front with its barred door (x 440..540)."""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "assets", "sprites")
OUT = (22, 20, 28)
STONE = (96, 100, 114)
IRON = [(40, 42, 52), (72, 76, 90), (112, 118, 134), (168, 174, 188)]
WOOD = [(74, 48, 32), (112, 74, 46), (146, 100, 60), (182, 132, 80)]
WIN = (196, 44, 296, 116)  # left, top, right, bottom (right/bottom exclusive)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3])


def save(im, name):
    im.save(os.path.join(SPR, name))
    print("wrote", name)


def over(im, fn):
    """Alpha-composite whatever fn draws on a fresh layer."""
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    fn(ImageDraw.Draw(layer))
    im.alpha_composite(layer)


def speckle(d, rng, box, base, n, ks=(0.86, 0.93, 1.08)):
    x0, y0, x1, y1 = box
    if x1 <= x0 or y1 <= y0:
        return
    for _ in range(n):
        d.point([rng.randrange(x0, x1), rng.randrange(y0, y1)], fill=shade(base, rng.choice(ks)))


# ---------------------------------------------------------------- back
def stone_wall(d, rng):
    d.rectangle([0, 0, 639, 217], fill=(44, 46, 58))  # mortar
    y, row = 0, 0
    while y < 218:
        h = min(26, 218 - y)
        x = -rng.randrange(8, 40) if row % 2 else 0
        while x < 640:
            w = rng.randrange(40, 70)
            c = shade(STONE, rng.uniform(0.88, 1.1))
            if rng.random() < 0.18:
                c = (c[0] - 4, c[1] + 1, c[2] - 6)  # a greener block
            x0, y0, x1, y1 = x + 1, y + 1, x + w - 2, y + h - 2
            d.rectangle([x0, y0, x1, y1], fill=c)
            d.line([x0 + 1, y0, x1 - 1, y0], fill=shade(c, 1.22))
            d.line([x0, y0 + 1, x0, y1 - 1], fill=shade(c, 1.12))
            d.line([x0 + 1, y1, x1, y1], fill=shade(c, 0.72))
            d.line([x1, y0 + 1, x1, y1], fill=shade(c, 0.8))
            for cx, cy in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):  # worn corners
                d.point([cx, cy], fill=(44, 46, 58))
            speckle(d, rng, (x0 + 2, y0 + 2, x1 - 1, y1 - 1), c, w // 2)
            for _ in range(rng.randrange(0, 3)):  # chips
                px, py = rng.randrange(x0 + 3, x1 - 5), rng.randrange(y0 + 4, max(y0 + 5, y1 - 3))
                d.line([px, py, px + 3, py], fill=shade(c, 0.76))
                d.line([px + 1, py + 1, px + 3, py + 1], fill=shade(c, 1.16))
            x += w
        y += h
        row += 1
    for x, y, pts in ((90, 27, 7), (402, 105, 6), (575, 52, 8)):  # cracks
        for _ in range(pts):
            nx, ny = x + rng.randrange(-3, 5), y + rng.randrange(3, 8)
            d.line([x, y, nx, ny], fill=(38, 38, 50))
            d.point([nx + 1, ny], fill=(128, 132, 146))
            x, y = nx, ny


def damp(im, rng):
    for cx, cy, r, drips in ((24, 36, 52, 6), (336, 30, 40, 5), (606, 40, 46, 5), (132, 200, 34, 0), (500, 204, 44, 0), (250, 150, 30, 4)):
        for _ in range(12):  # one layer per blob so the overlaps build up
            ox, oy = cx + rng.randrange(-r, r) // 2, cy + rng.randrange(-r, r) // 4
            rr = rng.randrange(r // 4, r // 2)
            over(im, lambda d: d.ellipse([ox - rr, oy - rr // 2, ox + rr, oy + rr // 2], fill=(20, 40, 36, 20)))

        def streaks(d):
            for _ in range(drips):
                x = cx + rng.randrange(-r // 2, r // 2)
                ln = rng.randrange(18, 60)
                d.line([x, cy, x, cy + ln], fill=(18, 32, 36, 95), width=rng.choice((1, 2, 3)))
                d.point([x, cy + ln + 1], fill=(160, 190, 204, 190))

        over(im, streaks)

    def moss(d):
        for cx, cy in ((8, 214), (140, 215), (505, 214), (630, 212), (30, 3)):
            for _ in range(46):
                x, y = cx + rng.randrange(-16, 17), cy - abs(int(rng.gauss(0, 3)))
                d.point([x, y], fill=rng.choice(((70, 96, 62, 220), (92, 118, 70, 220), (52, 74, 52, 220))))

    over(im, moss)


def tallies(d, rng):
    light, dark = (182, 186, 198), (48, 50, 62)

    def stroke(x0, y0, x1, y1):
        d.line([x0 + 1, y0, x1 + 1, y1], fill=dark)
        d.line([x0, y0, x1, y1], fill=light)

    for gx, gy, groups, extra in ((82, 112, 3, 2), (88, 130, 2, 3), (356, 144, 2, 1)):
        x = gx
        for _ in range(groups):
            for i in range(4):
                stroke(x + i * 4, gy + rng.randrange(2), x + i * 4 + rng.randrange(-1, 2), gy + 10 + rng.randrange(2))
            stroke(x - 2, gy + 8, x + 14, gy + 2)
            x += 22
        for i in range(extra):
            stroke(x + i * 4, gy, x + i * 4, gy + 10)


def chain(d, x, y0, n, cuff=True):
    d.rectangle([x - 6, y0 - 6, x + 6, y0 + 5], fill=IRON[1], outline=OUT)  # wall plate
    d.line([x - 5, y0 - 5, x + 5, y0 - 5], fill=IRON[3])
    for bx in (x - 4, x + 4):
        d.point([bx, y0 - 2], fill=OUT)
    y = y0
    for i in range(n):
        if i % 2 == 0:  # face-on link
            d.ellipse([x - 4, y, x + 4, y + 10], outline=OUT, width=3)
            d.arc([x - 3, y + 1, x + 3, y + 9], 0, 360, fill=IRON[2])
            d.arc([x - 3, y + 1, x + 3, y + 9], 150, 270, fill=IRON[3])
        else:  # edge-on link
            d.rectangle([x - 2, y - 1, x + 1, y + 9], fill=IRON[2], outline=OUT)
        y += 7
    if cuff:
        d.ellipse([x - 7, y + 1, x + 7, y + 15], outline=OUT, width=5)
        d.ellipse([x - 6, y + 2, x + 6, y + 14], outline=IRON[2], width=3)
        d.arc([x - 6, y + 2, x + 6, y + 14], 160, 280, fill=IRON[3])


def window_frame(d, rng):
    x0, y0, x1, y1 = WIN
    block = (126, 130, 144)

    def stone(a, b, c, e):
        col = shade(block, rng.uniform(0.93, 1.07))
        d.rectangle([a, b, c, e], fill=col, outline=OUT)
        d.line([a + 1, b + 1, c - 1, b + 1], fill=shade(col, 1.25))
        d.line([a + 1, b + 1, a + 1, e - 1], fill=shade(col, 1.15))
        d.line([a + 1, e - 1, c - 1, e - 1], fill=shade(col, 0.74))
        speckle(d, rng, (a + 2, b + 2, c - 1, e - 1), col, 14)

    # lintel and jambs
    for i, a in enumerate(range(x0 - 14, x1 + 14, 32)):
        stone(a, y0 - 14, min(a + 32, x1 + 13), y0 - 1)
    for b in range(y0, y1, 24):
        stone(x0 - 14, b, x0 - 1, min(b + 24, y1))
        stone(x1, b, x1 + 13, min(b + 24, y1))
    # sill: lit top ledge and shaded face, with a shadow under it
    d.rectangle([x0 - 20, y1, x1 + 19, y1 + 6], fill=(158, 162, 176), outline=OUT)
    d.line([x0 - 19, y1 + 1, x1 + 18, y1 + 1], fill=(196, 200, 212))
    d.rectangle([x0 - 17, y1 + 7, x1 + 16, y1 + 14], fill=(100, 104, 120), outline=OUT)


def floor(d, rng):
    base = (108, 104, 104)
    vx, vy = 320.0, 40.0
    rows = [218, 229, 245, 266, 292]

    def at(xb, y):  # x at height y of the seam that meets the cell front (y=292) at xb
        return int(round(vx + (xb - vx) * (y - vy) / (292 - vy)))

    for r in range(4):
        a, b = rows[r], rows[r + 1]
        off = 0 if r % 2 else 50
        for xb in range(-500 + off, 1140, 100):
            c = shade(base, rng.uniform(0.9, 1.08))
            quad = [(at(xb, a), a), (at(xb + 100, a), a), (at(xb + 100, b), b), (at(xb, b), b)]
            d.polygon(quad, fill=c)
            d.line([quad[0], quad[3]], fill=(60, 56, 62))
            d.line([quad[0][0] + 1, a + 1, quad[3][0] + 1, b - 1], fill=shade(c, 1.12))
            lo, hi = max(0, quad[0][0] + 3), min(640, quad[1][0] - 3)
            speckle(d, rng, (lo, a + 2, hi, b - 1), c, (b - a) * 3)
        d.line([0, a, 639, a], fill=(58, 54, 60))
        d.line([0, a + 1, 639, a + 1], fill=shade(base, 1.16))


def drain(d):
    d.ellipse([292, 262, 326, 276], fill=(78, 76, 80), outline=OUT)
    d.ellipse([295, 264, 323, 274], fill=(46, 44, 52))
    for x in range(300, 322, 5):
        d.line([x, 265, x, 273], fill=(118, 116, 122))


def corridor(d, rng):
    d.rectangle([0, 292, 639, 359], fill=(30, 28, 38))
    y = 295
    for row, h in enumerate((28, 37)):
        off = 40 if row else 0
        for x in range(-off, 640, 96):
            c = shade((66, 60, 70), rng.uniform(0.9, 1.1))
            d.rectangle([x + 1, y + 1, x + 94, y + h - 1], fill=c)
            d.line([x + 1, y + 1, x + 94, y + 1], fill=shade(c, 1.2))
            d.line([x + 1, y + 1, x + 1, y + h - 1], fill=shade(c, 1.1))
            speckle(d, rng, (max(0, x + 3), y + 3, min(640, x + 93), min(360, y + h - 2)), c, 60)
        y += h
    d.ellipse([118, 316, 190, 328], fill=(40, 42, 60))
    d.ellipse([132, 319, 176, 325], fill=(52, 58, 82))
    d.line([140, 321, 158, 321], fill=(120, 140, 172))
    for x, y in ((300, 305), (560, 336), (46, 340)):
        d.line([x, y, x + 9, y + 3], fill=(34, 30, 40))
        d.line([x + 9, y + 3, x + 15, y + 10], fill=(34, 30, 40))
    d.line([0, 292, 639, 292], fill=OUT)
    d.line([0, 293, 639, 293], fill=(120, 112, 118))


def back():
    rng = random.Random(701)
    im = Image.new("RGBA", (640, 360), (0, 0, 0, 255))
    d = ImageDraw.Draw(im)
    stone_wall(d, rng)
    damp(im, rng)
    tallies(d, rng)
    chain(d, 56, 62, 9)
    chain(d, 392, 46, 6)
    chain(d, 424, 46, 8, cuff=False)
    window_frame(d, rng)
    floor(d, rng)
    drain(d)
    corridor(d, rng)

    def shadows(s):
        for i, a in enumerate((130, 100, 70, 44, 22)):  # where wall meets floor
            s.line([0, 219 + i, 639, 219 + i], fill=(16, 14, 24, a))
        s.rectangle([180, 131, 311, 135], fill=(16, 14, 24, 80))  # under the sill
        for i in range(60):  # vignette toward the sides and ceiling
            a = int(110 * (1 - i / 60) ** 2)
            s.line([i, 0, i, 291], fill=(10, 8, 20, a))
            s.line([639 - i, 0, 639 - i, 291], fill=(10, 8, 20, a))
        for i in range(36):
            s.line([0, i, 639, i], fill=(10, 8, 20, int(120 * (1 - i / 36) ** 2)))
        for i in range(30):
            s.line([0, 359 - i, 639, 359 - i], fill=(10, 8, 20, int(110 * (1 - i / 30))))

    over(im, shadows)
    # cut the window (fully transparent) and set the iron bars in it
    im.paste((0, 0, 0, 0), WIN)
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = WIN
    d.rectangle([x0 - 1, y0 - 1, x0 - 1, y1 - 1], fill=OUT)
    for cx in (x0 + 25, x0 + 50, x0 + 75):
        d.rectangle([cx - 2, y0, cx + 2, y1 - 1], fill=IRON[1])
        d.line([cx - 2, y0, cx - 2, y1 - 1], fill=OUT)
        d.line([cx + 2, y0, cx + 2, y1 - 1], fill=OUT)
        d.line([cx - 1, y0, cx - 1, y1 - 1], fill=IRON[3])
        d.rectangle([cx - 4, y1 - 3, cx + 4, y1 + 1], fill=IRON[1], outline=OUT)
    save(im, "jail_back.png")


# ---------------------------------------------------------------- bunk
def bunk():
    rng = random.Random(702)
    im = Image.new("RGBA", (170, 70), (0, 0, 0, 0))
    over(im, lambda s: s.ellipse([6, 58, 166, 69], fill=(12, 10, 18, 90)))
    d = ImageDraw.Draw(im)

    def post(x, top, bottom):
        d.rectangle([x, top, x + 6, bottom], fill=IRON[1], outline=OUT)
        d.line([x + 1, top + 1, x + 1, bottom - 1], fill=IRON[3])
        d.line([x + 2, top + 1, x + 2, bottom - 1], fill=IRON[2])
        d.ellipse([x - 1, top - 5, x + 7, top + 2], fill=IRON[2], outline=OUT)
        d.point([x + 1, top - 3], fill=IRON[3])

    # far posts and head / foot rails
    post(10, 14, 50)
    post(152, 24, 50)
    for y in (18, 27):
        d.rectangle([15, y, 22, y + 3], fill=IRON[2], outline=OUT)
    # mattress: top surface then front edge with ticking stripes
    d.polygon([(12, 31), (159, 31), (165, 45), (5, 45)], fill=(206, 196, 170), outline=OUT)
    d.line([13, 32, 158, 32], fill=(232, 224, 200))
    d.rectangle([5, 45, 165, 52], fill=(174, 162, 138), outline=OUT)
    for x in range(10, 164, 7):
        d.line([x, 46, x, 51], fill=(126, 126, 142))
    # pillow
    d.polygon([(18, 28), (23, 25), (46, 26), (50, 30), (49, 40), (43, 43), (19, 42), (15, 38)],
              fill=(224, 220, 208), outline=OUT)
    d.line([22, 27, 44, 28], fill=(248, 246, 238))
    d.line([19, 40, 45, 41], fill=(168, 164, 160))
    d.line([27, 34, 37, 35], fill=(188, 184, 176))
    # grey blanket with a folded-back edge, draped over the front
    d.polygon([(62, 30), (158, 30), (165, 44), (165, 55), (146, 57), (112, 54), (84, 58), (58, 54), (56, 44)],
              fill=(112, 116, 126), outline=OUT)
    d.polygon([(57, 45), (164, 45), (164, 54), (146, 56), (112, 53), (84, 57), (59, 53)], fill=(88, 90, 104))
    d.line([57, 44, 164, 44], fill=(146, 150, 162))
    d.polygon([(62, 30), (74, 30), (70, 44), (70, 56), (58, 54), (56, 44)], fill=(150, 154, 164), outline=OUT)
    d.line([64, 31, 58, 44], fill=(186, 190, 198))
    for a, b in (((92, 33), (84, 43)), ((122, 32), (130, 42)), ((148, 34), (142, 43)), ((98, 46), (96, 55)), ((134, 46), (137, 55))):
        d.line([a, b], fill=(78, 80, 94))
        d.line([(a[0] + 1, a[1]), (b[0] + 1, b[1])], fill=(138, 142, 154) if a[1] < 45 else (110, 112, 126))
    speckle(d, rng, (76, 32, 156, 43), (112, 116, 126), 50)
    # wooden side board and near posts
    d.rectangle([5, 53, 165, 60], fill=WOOD[1])
    d.line([5, 53, 165, 53], fill=OUT)
    d.line([5, 54, 165, 54], fill=WOOD[3])
    d.line([5, 60, 165, 60], fill=OUT)
    for x in range(14, 156, 17):
        d.line([x, 57, x + rng.randrange(4, 10), 57], fill=WOOD[0])
    # the blanket hem hangs over the board
    d.polygon([(60, 53), (83, 53), (84, 58), (72, 57), (60, 55)], fill=(88, 90, 104))
    d.line([(60, 55), (72, 57), (84, 58)], fill=OUT)
    post(2, 30, 66)
    post(161, 36, 66)
    save(im, "jail_bunk.png")


# ---------------------------------------------------------------- stool
def stool():
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    over(im, lambda s: s.ellipse([3, 26, 30, 31], fill=(12, 10, 18, 90)))
    d = ImageDraw.Draw(im)
    for a, b in (((15, 19), (15, 27)), ((8, 18), (5, 29)), ((23, 18), (26, 29))):
        d.line([a, b], fill=OUT, width=5)
        d.line([a, b], fill=WOOD[1], width=3)
        d.line([(a[0] - 1, a[1]), (b[0] - 1, b[1])], fill=WOOD[2])
    d.line([7, 24, 24, 24], fill=WOOD[0], width=2)
    d.ellipse([3, 15, 28, 23], fill=WOOD[0], outline=OUT)
    d.ellipse([3, 12, 28, 20], fill=WOOD[2], outline=OUT)
    d.arc([5, 13, 26, 19], 170, 290, fill=WOOD[3])
    d.line([17, 17, 23, 16], fill=WOOD[1])
    # tin cup
    d.ellipse([18, 9, 23, 14], outline=OUT, width=1)  # handle
    d.rectangle([11, 7, 19, 16], fill=IRON[2], outline=OUT)
    d.line([12, 8, 12, 15], fill=(214, 220, 228))
    d.line([18, 8, 18, 15], fill=IRON[1])
    d.line([12, 12, 18, 12], fill=IRON[1])
    d.ellipse([11, 5, 19, 9], fill=IRON[0], outline=OUT)
    d.line([13, 6, 17, 6], fill=(190, 196, 208))
    save(im, "jail_stool.png")


# ---------------------------------------------------------------- bars
def vbar(d, x, y0, y1, w=6):
    d.rectangle([x, y0, x + w - 1, y1], fill=IRON[1])
    d.line([x, y0, x, y1], fill=OUT)
    d.line([x + w - 1, y0, x + w - 1, y1], fill=OUT)
    d.line([x + 1, y0, x + 1, y1], fill=IRON[2])
    d.line([x + 2, y0, x + 2, y1], fill=IRON[3])
    d.line([x + w - 2, y0, x + w - 2, y1], fill=IRON[0])


def rail(d, x0, y0, x1, y1):
    d.rectangle([x0, y0, x1, y1], fill=IRON[1], outline=OUT)
    d.line([x0 + 1, y0 + 1, x1 - 1, y0 + 1], fill=IRON[3])
    d.line([x0 + 1, y0 + 2, x1 - 1, y0 + 2], fill=IRON[2])
    d.line([x0 + 1, y1 - 1, x1 - 1, y1 - 1], fill=IRON[0])


def rivet(d, x, y):
    d.rectangle([x - 2, y - 2, x + 1, y + 1], fill=IRON[2], outline=OUT)
    d.point([x - 1, y - 1], fill=IRON[3])


def bars():
    im = Image.new("RGBA", (640, 292), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    xs = [x for x in range(12, 640, 34) if x < 424 or x > 550]
    for x in xs:
        vbar(d, x, 12, 280)
    for x in (464, 488, 512):  # door bars
        vbar(d, x, 22, 270)
    # door frame (x 440..540) and its cross-members
    rail(d, 440, 12, 540, 23)
    rail(d, 440, 268, 540, 280)
    rail(d, 440, 132, 540, 140)
    for x in (440, 531):
        vbar(d, x, 12, 280, 10)
        d.line([x, 12, x + 9, 12], fill=OUT)
        for y in (18, 136, 274):
            rivet(d, x + 5, y)
    # top and bottom rails of the whole cell front
    rail(d, 0, 0, 639, 13)
    rail(d, 0, 278, 639, 291)
    for x in xs:
        rivet(d, x + 3, 7)
        rivet(d, x + 3, 285)
    # hinges on the right-hand post
    for y in (52, 224):
        d.rectangle([522, y, 543, y + 11], fill=IRON[1], outline=OUT)
        d.line([523, y + 1, 542, y + 1], fill=IRON[3])
        rivet(d, 527, y + 6)
        d.rectangle([542, y - 3, 548, y + 14], fill=IRON[2], outline=OUT)  # knuckle
        d.line([543, y - 2, 543, y + 13], fill=IRON[3])
        for k in (y + 2, y + 8):
            d.line([543, k, 547, k], fill=OUT)
    # lock plate, keyhole centred at (448, 190)
    d.rectangle([436, 172, 464, 208], fill=IRON[2], outline=OUT)
    d.line([437, 173, 463, 173], fill=IRON[3])
    d.line([437, 173, 437, 207], fill=IRON[3])
    d.line([437, 207, 463, 207], fill=IRON[0])
    d.line([463, 174, 463, 207], fill=IRON[0])
    for rx, ry in ((441, 177), (460, 177), (441, 204), (460, 204)):
        rivet(d, rx, ry)
    d.ellipse([442, 183, 454, 195], fill=(190, 152, 70), outline=OUT)  # brass escutcheon
    d.arc([443, 184, 453, 194], 160, 290, fill=(244, 214, 128))
    d.ellipse([446, 186, 450, 190], fill=OUT)  # keyhole
    d.polygon([(447, 189), (449, 189), (450, 194), (446, 194)], fill=OUT)
    save(im, "jail_bars.png")


def preview(path):
    """Composite as the game lays it out (sky behind the window)."""
    load = lambda n: Image.open(os.path.join(SPR, n)).convert("RGBA")
    im = Image.new("RGBA", (640, 360), (130, 190, 235, 255))
    im.alpha_composite(load("jail_back.png"))
    im.alpha_composite(load("jail_bunk.png"), (40, 196))
    im.alpha_composite(load("jail_stool.png"), (360, 226))
    im.alpha_composite(load("jail_bars.png"))
    im.save(path)


if __name__ == "__main__":
    import sys
    for fn in (back, bunk, stool, bars):
        fn()
    if len(sys.argv) > 1:  # optional: write a composite preview to this path
        preview(sys.argv[1])
