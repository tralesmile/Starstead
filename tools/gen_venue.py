#!/usr/bin/env python3
"""Sports venue art: court, pitch and mat floors, hoop, goal, punch bag, bleachers, crowd and balls
(original, CC0). Deterministic. Light from top-left, 1px dark outlines, soft ground shadows."""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "assets", "sprites")
OUT = (42, 26, 16)
WOOD_DD, WOOD_D, WOOD, WOOD_L, WOOD_LL = (84, 50, 28), (112, 70, 38), (150, 100, 56), (188, 132, 76), (218, 166, 102)
STEEL_D, STEEL, STEEL_L = (88, 96, 108), (140, 150, 162), (206, 214, 222)
WHITE_D, WHITE, WHITE_L = (176, 180, 188), (230, 232, 232), (255, 255, 250)
RED_D, RED, RED_L = (124, 34, 32), (178, 52, 42), (216, 92, 66)
ORANGE_D, ORANGE, ORANGE_L = (166, 74, 24), (228, 118, 36), (250, 168, 74)


def canvas(w, h, fill=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), fill)


def shadow(im, box, alpha=80):
    sh = canvas(*im.size)
    ImageDraw.Draw(sh).ellipse(box, fill=(30, 20, 12, alpha))
    im.alpha_composite(sh)


def block(d, box, base, lit, dark):
    """Outlined slab with a lit top/left edge and a shaded bottom/right edge."""
    x0, y0, x1, y1 = box
    d.rectangle(box, fill=base, outline=OUT)
    d.line([x0 + 1, y0 + 1, x1 - 1, y0 + 1], fill=lit)
    d.line([x0 + 1, y0 + 1, x0 + 1, y1 - 1], fill=lit)
    d.line([x0 + 2, y1 - 1, x1 - 1, y1 - 1], fill=dark)
    d.line([x1 - 1, y0 + 2, x1 - 1, y1 - 1], fill=dark)


def save(im, name):
    im.save(os.path.join(SPR, name + ".png"))
    print("wrote", name, "%dx%d" % im.size)


def wput(im, x, y, c):
    """Wrapping pixel, so floor tiles stay seamless."""
    im.putpixel((x % im.width, y % im.height), c + (255,))


def blobs(im, rng, colour, count, rx, ry):
    for _ in range(count):
        cx, cy = rng.randrange(32), rng.randrange(32)
        a, b = rng.randint(*rx), rng.randint(*ry)
        for y in range(-b, b + 1):
            for x in range(-a, a + 1):
                if (x / (a + .5)) ** 2 + (y / (b + .5)) ** 2 <= 1 and rng.random() < .85:
                    wput(im, cx + x, cy + y, colour)


def court():
    rng = random.Random(11)
    im = canvas(32, 32, (176, 100, 68, 255))
    blobs(im, rng, (171, 96, 65), 5, (3, 6), (2, 4))
    blobs(im, rng, (181, 105, 71), 5, (3, 6), (2, 3))
    for c, n in (((158, 86, 60), 34), ((196, 122, 84), 26), ((212, 146, 104), 6)):
        for _ in range(n):
            wput(im, rng.randrange(32), rng.randrange(32), c)
    for x, y, n in ((6, 8, 4), (21, 22, 3), (26, 5, 2)):          # shoe scuffs
        for i in range(n):
            wput(im, x + i, y + i // 2, (148, 80, 58))
            wput(im, x + i, y + i // 2 + 1, (190, 116, 80))
    for x in range(32):                                           # one faint pour seam
        if rng.random() < .8:
            wput(im, x, 31, (164, 92, 63))
    save(im, "venue_court")


def turf():
    rng = random.Random(23)
    im = canvas(32, 32)
    for x in range(32):
        for y in range(32):
            wput(im, x, y, (108, 170, 58) if x < 16 else (126, 188, 66))
    for x0, dark, lit, s in ((0, (98, 156, 52), (118, 182, 62), 1), (16, (114, 174, 60), (142, 202, 74), -1)):
        for _ in range(30):                                       # short blades, leaning with the mower
            x, y = x0 + rng.randrange(16), rng.randrange(32)
            c = dark if rng.random() < .5 else lit
            wput(im, x, y, c)
            wput(im, x, y + s, c)
    for y in range(32):                                           # soft ragged stripe edges
        if rng.random() < .45:
            wput(im, 16, y, (108, 170, 58))
        if rng.random() < .45:
            wput(im, 0, y, (126, 188, 66))
    for x, y in ((5, 6), (23, 14), (11, 25), (28, 29)):           # chalk flecks
        wput(im, x, y, (222, 236, 196))
    wput(im, 6, 6, (186, 214, 150))
    wput(im, 23, 15, (186, 214, 150))
    save(im, "venue_turf")


def mat():
    rng = random.Random(37)
    base, lit, dark, seam = (52, 98, 160), (76, 126, 188), (42, 80, 136), (28, 52, 96)
    im = canvas(32, 32, base + (255,))
    blobs(im, rng, (55, 103, 166), 5, (3, 6), (2, 4))
    for _ in range(36):
        wput(im, rng.randrange(32), rng.randrange(32), dark if rng.random() < .5 else (62, 110, 174))
    for i in range(32):
        wput(im, i, 0, seam)
        wput(im, 0, i, seam)
        wput(im, i, 1, lit)
        wput(im, 1, i, lit)
        wput(im, i, 31, dark)
        wput(im, 31, i, dark)
    for i in range(4, 30, 5):                                     # stitches
        for k in (0, 1):
            wput(im, i + k, 3, (142, 178, 220))
            wput(im, 3, i + k, (142, 178, 220))
    save(im, "venue_mat")


def hoop():
    im = canvas(32, 64)
    shadow(im, [5, 55, 29, 63])
    d = ImageDraw.Draw(im)
    block(d, (14, 24, 18, 58), STEEL, STEEL_L, STEEL_D)           # post
    block(d, (13, 38, 19, 50), RED, RED_L, RED_D)                 # padding
    block(d, (9, 56, 23, 62), STEEL_D, STEEL, (60, 66, 78))       # base
    block(d, (2, 2, 29, 25), WHITE, WHITE_L, WHITE_D)             # backboard
    d.rectangle([4, 4, 27, 23], outline=RED)
    d.rectangle([11, 11, 20, 20], outline=RED)
    d.line([6, 8, 9, 5], fill=WHITE_L)                            # glint
    net = (244, 244, 236)
    # net: dark backing then white cords, narrowing downwards
    for i, (a, b) in enumerate(zip((10, 11, 12, 12), (22, 21, 20, 20))):
        for y in (24 + i * 3, 25 + i * 3, 26 + i * 3):
            for x in range(a, b):
                k = (x + y) % 4 == 0 or (x - y) % 4 == 0
                if k:
                    d.point([x, y], fill=net)
        d.line([a, 24 + i * 3, a, 26 + i * 3], fill=net)
        d.line([b - 1, 24 + i * 3, b - 1, 26 + i * 3], fill=net)
    d.line([12, 36, 19, 36], fill=net)
    d.line([12, 37, 19, 37], fill=OUT)
    d.rectangle([13, 18, 18, 21], fill=ORANGE_D, outline=OUT)     # bracket
    d.ellipse([7, 19, 24, 26], outline=OUT)                       # rim
    d.ellipse([8, 20, 23, 25], outline=ORANGE)
    d.ellipse([9, 21, 22, 24], outline=ORANGE_D)
    d.line([11, 20, 20, 20], fill=ORANGE_L)
    d.line([11, 25, 20, 25], fill=ORANGE)
    save(im, "venue_hoop")


def goal():
    im = canvas(48, 40)
    shadow(im, [2, 30, 47, 39], 60)
    d = ImageDraw.Draw(im)
    net, net_d = (226, 232, 236, 200), (186, 196, 208, 150)
    # back frame, set higher and narrower (3/4 view)
    for p in ([(9, 5), (38, 5)], [(9, 5), (9, 28)], [(38, 5), (38, 28)], [(9, 28), (38, 28)]):
        d.line(p, fill=STEEL_D)
    for x in range(13, 38, 4):                                    # back netting
        d.line([x, 5, x, 28], fill=net_d)
    for y in range(9, 28, 4):
        d.line([9, y, 38, y], fill=net_d)
    for side, back in ((4, 9), (43, 38)):                         # side and roof netting
        for t in (1, 2, 3):
            f = t / 4
            d.line([side, 12 + 25 * f, back, 5 + 23 * f], fill=net)
        d.line([side, 37, back, 28], fill=STEEL_D)
        d.line([side, 12, back, 5], fill=STEEL_L)
        d.line([(side + back) // 2, 9, (side + back) // 2, 32], fill=net_d)
    for x in range(9, 40, 5):
        d.line([x, 11, 9 + (x - 9) * 29 // 34, 5], fill=net)
    # front posts and crossbar
    d.rectangle([2, 10, 45, 14], fill=WHITE, outline=OUT)
    d.rectangle([2, 10, 6, 38], fill=WHITE, outline=OUT)
    d.rectangle([41, 10, 45, 38], fill=WHITE, outline=OUT)
    d.rectangle([3, 11, 44, 13], fill=WHITE)
    d.line([3, 11, 44, 11], fill=WHITE_L)
    d.line([7, 13, 40, 13], fill=WHITE_D)
    for x in (3, 42):
        d.line([x, 11, x, 37], fill=WHITE_L)
        d.line([x + 2, 14, x + 2, 37], fill=WHITE_D)
    save(im, "venue_goal")


def bag():
    im = canvas(32, 48)
    shadow(im, [2, 39, 31, 47])
    d = ImageDraw.Draw(im)
    block(d, (2, 4, 6, 44), WOOD, WOOD_L, WOOD_D)                 # gallows post
    block(d, (0, 43, 12, 46), WOOD_D, WOOD, WOOD_DD)              # foot
    d.line([6, 15, 13, 8], fill=OUT, width=4)                     # brace
    d.line([6, 15, 13, 8], fill=WOOD, width=2)
    block(d, (1, 2, 27, 7), WOOD_L, WOOD_LL, WOOD)                # beam
    for x in (16, 24):                                            # chains
        d.line([20, 8, x, 15], fill=OUT)
    d.line([20, 7, 20, 11], fill=STEEL_L)
    d.point([18, 11], fill=STEEL_L)
    d.point([22, 11], fill=STEEL_L)
    d.rounded_rectangle([13, 14, 27, 40], radius=5, fill=RED, outline=OUT)
    d.rectangle([15, 18, 17, 36], fill=RED_L)
    d.line([16, 20, 16, 27], fill=(240, 140, 108))
    d.rectangle([23, 17, 26, 37], fill=RED_D)
    for y in (18, 35):                                            # leather straps
        d.rectangle([14, y, 26, y + 2], fill=(70, 38, 30))
        d.line([15, y, 20, y], fill=(120, 70, 50))
    for y in range(22, 34, 3):                                    # stitching
        d.point([21, y], fill=(236, 190, 150))
    save(im, "venue_bag")


def bleacher():
    """No vertical outlines on the side edges, so neighbouring stands join into one."""
    im = canvas(32, 48)
    sh = canvas(32, 48)
    ImageDraw.Draw(sh).rectangle([0, 43, 31, 47], fill=(30, 20, 12, 70))
    im.alpha_composite(sh)
    d = ImageDraw.Draw(im)

    def plank(y0, y1, base, lit, dark):
        d.rectangle([0, y0, 31, y1], fill=base)
        d.line([0, y0, 31, y0], fill=OUT)
        d.line([0, y0 + 1, 31, y0 + 1], fill=lit)
        d.line([0, y1 - 1, 31, y1 - 1], fill=dark)
        d.line([0, y1, 31, y1], fill=OUT)

    for x in (3, 26):                                             # rail posts
        block(d, (x, 12, x + 2, 25), WOOD_D, WOOD, WOOD_DD)
    plank(13, 18, WOOD, WOOD_L, WOOD_D)                           # back rail
    d.rectangle([0, 28, 31, 35], fill=(70, 44, 28))               # shaded gap under the top seat
    for x in (3, 26):
        block(d, (x, 27, x + 2, 36), WOOD_D, WOOD, WOOD_DD)
    plank(23, 28, WOOD_L, WOOD_LL, WOOD)                          # top seat, surface at y=24
    d.rectangle([0, 40, 31, 43], fill=(58, 36, 24))
    for x in (2, 27):
        block(d, (x, 39, x + 3, 46), WOOD_D, WOOD, WOOD_DD)
    plank(35, 40, WOOD_L, WOOD_LL, WOOD)                          # front seat, surface at y=36
    for y, x in ((26, 9), (38, 19), (16, 17)):                    # grain and nails
        d.line([x, y, x + 5, y], fill=WOOD)
    for y in (16, 25, 37):
        for x in (4, 27):
            d.point([x, y], fill=OUT)
    save(im, "venue_bleacher")


# skin, hair, shirt, hair style
FOLK = [
    ((236, 184, 140), (112, 64, 34), (190, 60, 48), "short"),
    ((150, 98, 66), (40, 28, 26), (232, 180, 56), "puff"),
    ((246, 204, 164), (232, 190, 80), (66, 118, 180), "long"),
    ((206, 148, 104), (60, 38, 30), (92, 148, 70), "cap"),
    ((240, 192, 150), (176, 176, 184), (140, 84, 152), "bun"),
    ((112, 72, 52), (30, 22, 22), (222, 222, 208), "short"),
]


def tone(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def villager(skin, hair, shirt, style, cheer):
    im = canvas(16, 20)
    d = ImageDraw.Draw(im)
    top = 0 if cheer else 1                                       # cheering folk bob up a pixel
    legs = (66, 70, 100)
    if style == "long":
        d.rectangle([3, top + 3, 12, top + 11], fill=tone(hair, .8), outline=OUT)
    # lap: thighs towards the viewer
    d.rectangle([3, 15, 12, 19], fill=legs, outline=OUT)
    d.line([4, 16, 11, 16], fill=tone(legs, 1.35))
    d.line([7, 17, 7, 19], fill=OUT)
    d.line([8, 17, 8, 19], fill=tone(legs, .75))
    # torso
    d.rectangle([4, top + 9, 11, 15], fill=shirt, outline=OUT)
    d.line([5, top + 10, 5, 14], fill=tone(shirt, 1.25))
    d.line([10, top + 10, 10, 14], fill=tone(shirt, .72))
    # arms
    for x, out in ((2, -1), (12, 1)):
        c = tone(shirt, 1.12 if out < 0 else .82)
        if cheer:                                                 # raised in a V, clear of the head
            sx, hx = (4, 1) if out < 0 else (11, 14)
            d.line([sx, top + 10, hx, top + 5], fill=OUT, width=4)
            d.line([sx, top + 10, hx, top + 5], fill=c, width=2)
            d.rectangle([hx - 1, top + 1, hx + 1, top + 4], fill=skin, outline=OUT)
        else:
            d.rectangle([x, top + 9, x + 1, 15], fill=c)
            d.line([x + (out > 0) * 2 - (out < 0), top + 10, x + (out > 0) * 2 - (out < 0), 15], fill=OUT)
            d.point([x + (out < 0), top + 9], fill=OUT)
            hx = 4 if out < 0 else 10
            d.rectangle([hx, 14, hx + 1, 15], fill=skin)
            d.point([x, 16], fill=OUT)
            d.point([x + 1, 16], fill=OUT)
    # head
    d.rounded_rectangle([4, top + 1, 11, top + 9], radius=2, fill=skin, outline=OUT)
    d.line([10, top + 4, 10, top + 8], fill=tone(skin, .82))
    for x in (6, 9):
        d.point([x, top + 5], fill=OUT)
    if cheer:
        d.rectangle([7, top + 7, 8, top + 8], fill=(110, 40, 36))
    else:
        d.line([7, top + 7, 8, top + 7], fill=tone(skin, .68))
    # hair
    d.rectangle([5, top + 1, 10, top + 2], fill=hair)
    d.line([5, top, 10, top], fill=OUT)
    d.point([6, top + 1], fill=tone(hair, 1.35))
    d.point([5, top + 3], fill=hair)
    if style == "puff":
        d.ellipse([3, top, 12, top + 4], fill=hair, outline=OUT)
        d.point([5, top + 1], fill=tone(hair, 1.8))
    elif style == "long":
        d.line([5, top + 3, 7, top + 3], fill=hair)
        for x in (4, 11):
            d.line([x, top + 3, x, top + 8], fill=hair)
    elif style == "cap":
        d.rectangle([4, top + 1, 11, top + 2], fill=(200, 62, 50))
        d.line([5, top + 1, 7, top + 1], fill=(236, 112, 84))
        d.line([4, top + 3, 11, top + 3], fill=(120, 34, 32))
    elif style == "bun":
        if not cheer:
            d.ellipse([6, 0, 10, 3], fill=hair, outline=OUT)
        for x in (5, 10):
            d.line([x, top + 3, x, top + 4], fill=hair)
    else:
        d.point([10, top + 3], fill=hair)
    return im


def crowd():
    sheet = canvas(96, 40)
    for i, f in enumerate(FOLK):
        for row in (0, 1):
            sheet.alpha_composite(villager(*f, cheer=row == 1), (i * 16, row * 20))
    save(sheet, "venue_crowd")


def balls():
    # 12x12 ball masks drawn by hand so the seams and patches stay crisp
    bball = [
        "....oooo....",
        "..ooLLDmoo..",
        ".oLLLmDmmmo.",
        ".oDLmmDmmDo.",
        "oLLDmmDmDmmo",
        "oLmDmmDmDmmo",
        "oDDDDDDDDDDo",
        "ommDmmDmDmso",
        ".omDmmDmDso.",
        ".oDmmmDmsDo.",
        "..oosmDsoo..",
        "....oooo....",
    ]
    fball = [
        "....oooo....",
        "..ooWkkwoo..",
        ".oWWWkkwwwo.",
        ".okWwwgwwko.",
        "oWkwwkkwwkko",
        "oWwgkkkkgwko",
        "oWwwkkkkwwwo",
        "owwwgkkgwwgo",
        ".okwwwwwwko.",
        ".okkwgwgkko.",
        "..oogkkgoo..",
        "....oooo....",
    ]
    pal = {"o": OUT, "L": ORANGE_L, "m": ORANGE, "s": ORANGE_D, "D": (96, 42, 20),
           "W": WHITE_L, "w": WHITE, "g": WHITE_D, "k": (40, 42, 56)}
    sheet = canvas(24, 12)
    for f, rows in enumerate((bball, fball)):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    sheet.putpixel((f * 12 + x, y), pal[ch] + (255,))
    save(sheet, "venue_balls")


if __name__ == "__main__":
    for fn in (court, turf, mat, hoop, goal, bag, bleacher, crowd, balls):
        fn()
