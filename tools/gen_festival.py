#!/usr/bin/env python3
"""Festival sprites (original, CC0). Deterministic.
assets/sprites/festival.png: one row of 8 frames, each 64x96, bottom-anchored
(ground contact on row 92, centred at x=32).
0 judging table, 1 treat stall, 2 bunting pole + lantern, 3 maypole (spring),
4 lantern stand (summer), 5 pumpkins and hay (autumn), 6 winter tree,
7 prize rosette (UI icon, centred at y=48).
Same style as gen_decor.py: 3/4 view, top-left light, 1px dark outline."""
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw

from gen_interior import OUT, WOOD, IRON, HAY, SPR, shade, new, save, box

FW, FH, GROUND = 64, 96, 92
RED = [(142, 38, 38), (196, 64, 54), (232, 104, 80)]
CREAM = [(204, 180, 130), (234, 214, 166), (250, 236, 200)]
WHITE = [(176, 180, 198), (222, 222, 228), (248, 246, 240)]
BLUE = [(34, 58, 128), (58, 98, 182), (104, 150, 226)]
GOLD = [(166, 118, 40), (232, 186, 62), (255, 230, 130)]
LEAF = [(44, 86, 44), (72, 126, 56), (120, 170, 72)]
PINE = [(24, 66, 52), (40, 98, 66), (66, 132, 78)]
PUMP = [(166, 78, 24), (222, 122, 34), (250, 168, 60)]
BAMBOO = [(120, 108, 48), (170, 154, 68), (212, 196, 104)]
PINK = [(190, 90, 134), (236, 142, 178), (252, 196, 214)]
MINT = [(70, 150, 122), (126, 204, 170), (190, 238, 210)]
LILAC = [(120, 98, 172), (172, 148, 220), (214, 198, 244)]
BUTTER = [(196, 160, 60), (244, 214, 104), (255, 240, 170)]


def outlined(im, draw_fn, col=OUT):
    """Draw a shape on its own layer, ring it with a 1px outline, composite onto im."""
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(layer))
    mask = layer.getchannel("A").point(lambda a: 255 if a > 127 else 0)
    grown = mask
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        grown = ImageChops.lighter(grown, ImageChops.offset(mask, dx, dy))
    ring = Image.new("RGBA", im.size, col + (255,))
    ring.putalpha(ImageChops.subtract(grown, mask))
    im.alpha_composite(ring)
    im.alpha_composite(layer)


def ground_shadow(d, x0, x1):
    d.line([x0 + 2, GROUND - 1, x1 - 2, GROUND - 1], fill=OUT + (45,))
    d.line([x0, GROUND, x1, GROUND], fill=OUT + (75,))


def glow(im, cx, cy, r, col, strength=70):
    """Soft two-step halo behind a light source."""
    for rr, a in ((r, strength // 2), (r - 3, strength)):
        layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col + (a,))
        im.alpha_composite(layer)


def ball(im, x0, y0, x1, y1, pal):
    """Round shaded object, light from top-left."""
    def f(d):
        d.ellipse([x0, y0, x1, y1], fill=pal[0])
        d.ellipse([x0, y0, x1 - 1, y1 - 1], fill=pal[1])
        w, h = x1 - x0, y1 - y0
        hx, hy = x0 + max(1, w // 5), y0 + max(1, h // 5)
        d.ellipse([hx, hy, hx + w // 4, hy + h // 5], fill=pal[2])
    outlined(im, f)


def rosette(im, cx, cy, r, tail, big=False):
    """Pleated prize ribbon: two notched tails, scalloped ring, gold centre."""
    for s, col in ((-1, BLUE[0]), (1, BLUE[1])):
        def t(d, s=s, col=col):
            inner, outer = cx + s, cx + s * (r - 2)
            lean = s * (2 if big else 1)
            d.polygon([(inner, cy), (outer, cy), (outer + lean, cy + tail),
                       ((inner + outer) // 2 + lean, cy + tail - (4 if big else 2)),
                       (inner + lean, cy + tail)], fill=col)
            if big:
                d.line([cx + s * 4, cy + r, cx + s * 4 + lean, cy + tail - 6], fill=GOLD[1])
        outlined(im, t)

    def ring(d):
        n = 12 if big else 8
        pr = 3 if big else 1
        for k in range(n):
            a = 2 * math.pi * k / n
            px, py = cx + (r - pr) * math.cos(a), cy + (r - pr) * math.sin(a)
            c = BLUE[2] if math.cos(a) + math.sin(a) < -0.3 else (
                BLUE[0] if math.cos(a) + math.sin(a) > 0.8 else BLUE[1])
            d.ellipse([round(px) - pr, round(py) - pr, round(px) + pr, round(py) + pr], fill=c)
        d.ellipse([cx - r + pr, cy - r + pr, cx + r - pr, cy + r - pr], fill=BLUE[1])
        if big:
            for k in range(n):  # pleat creases
                a = 2 * math.pi * (k + 0.5) / n
                d.line([cx + 6 * math.cos(a), cy + 6 * math.sin(a),
                        cx + (r - 1.5) * math.cos(a), cy + (r - 1.5) * math.sin(a)], fill=BLUE[0])
    outlined(im, ring)
    d = ImageDraw.Draw(im)
    c = 5 if big else 2
    d.ellipse([cx - c, cy - c, cx + c, cy + c], fill=GOLD[1], outline=GOLD[0])
    if big:
        star = []
        for k in range(10):
            a = -math.pi / 2 + k * math.pi / 5
            rr = 4.4 if k % 2 == 0 else 1.8
            star.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        d.polygon(star, fill=(255, 250, 214))
        d.point([cx, cy], fill=GOLD[2])
    else:
        d.point([cx - 1, cy - 1], fill=GOLD[2])


# ---------------------------------------------------------------- 0 judging table
def judging_table():
    im, d = new(FW, FH)
    ground_shadow(d, 4, 59)
    for x in (7, 53):  # legs
        box(d, x, 84, x + 3, GROUND, WOOD[1])
    # cloth: top surface, then front drape with folds and scalloped hem
    def cloth(d):
        d.polygon([(6, 68), (57, 68), (60, 75), (3, 75)], fill=WHITE[2])
        d.rectangle([3, 75, 60, 86], fill=WHITE[1])
        for x in range(3, 60, 8):
            d.pieslice([x, 82, min(x + 8, 60), 89], 0, 180, fill=WHITE[1])
    outlined(im, cloth)
    d.line([4, 75, 59, 75], fill=WHITE[0])
    for x in (11, 21, 43, 53):  # folds
        d.line([x, 77, x - 1, 87], fill=WHITE[0])
        d.line([x + 1, 77, x, 87], fill=WHITE[2])
    d.line([5, 84, 58, 84], fill=RED[1])
    # turnips
    for x, y in ((6, 64), (12, 66)):
        outlined(im, lambda d: (d.ellipse([x, y - 6, x + 3, y], fill=LEAF[2]),
                                d.ellipse([x + 4, y - 5, x + 7, y], fill=LEAF[1])))
        d.line([x + 2, y - 3, x + 3, y], fill=LEAF[0])
        ball(im, x, y, x + 7, y + 6, [LILAC[1], WHITE[2], (255, 255, 255)])
        d.line([x + 1, y + 1, x + 6, y + 1], fill=PINK[0])
        d.line([x + 2, y, x + 5, y], fill=PINK[0])
        d.point([x + 3, y + 7], fill=OUT)
    # pumpkin (centre back, the showpiece)
    ball(im, 22, 59, 37, 71, PUMP)
    d.arc([26, 59, 34, 71], 90, 270, fill=PUMP[0])
    d.arc([27, 59, 34, 71], 270, 90, fill=PUMP[0])
    box(d, 28, 56, 31, 59, LEAF[1])
    # tomato
    ball(im, 36, 66, 42, 72, RED)
    for p in ((39, 65), (38, 66), (39, 66), (40, 66), (39, 67)):
        d.point(p, fill=LEAF[1])
    # fish on a plate
    outlined(im, lambda d: d.ellipse([42, 66, 59, 73], fill=WHITE[1]))
    d.ellipse([44, 67, 57, 72], outline=WHITE[0])
    outlined(im, lambda d: (d.ellipse([43, 64, 54, 70], fill=(112, 162, 186)),
                            d.polygon([(53, 67), (58, 63), (57, 67), (58, 70)], fill=(86, 130, 160))))
    d.line([46, 65, 51, 65], fill=(70, 108, 140))
    d.line([45, 69, 51, 69], fill=(220, 232, 236))
    d.line([48, 66, 48, 68], fill=(70, 108, 140))
    d.point([45, 66], fill=OUT)
    rosette(im, 32, 80, 5, 11)
    return im


# ---------------------------------------------------------------- 1 treat stall
def treat_stall():
    im, d = new(FW, FH)
    ground_shadow(d, 2, 61)
    for x in (4, 56):
        box(d, x, 42, x + 3, GROUND, WOOD[2])
    # counter front: planks
    box(d, 3, 71, 60, 89, WOOD[2])
    for x in range(12, 60, 10):
        d.line([x, 73, x, 87], fill=WOOD[0])
        d.line([x + 1, 73, x + 1, 87], fill=WOOD[3])
    box(d, 2, 66, 61, 71, WOOD[3])
    # sign: a little pie/bun on cream board
    box(d, 22, 75, 42, 85, CREAM[1])
    ball(im, 28, 76, 36, 83, [(150, 92, 40), (204, 138, 62), (246, 196, 112)])
    d.line([30, 79, 34, 79], fill=CREAM[2])
    # iron pot
    outlined(im, lambda d: (d.ellipse([13, 53, 31, 67], fill=IRON[1]),
                            d.rectangle([14, 54, 30, 58], fill=IRON[1])))
    outlined(im, lambda d: d.ellipse([12, 52, 32, 57], fill=IRON[2]))
    d.ellipse([14, 53, 30, 56], fill=(170, 84, 40))
    d.point([18, 54], fill=GOLD[1])
    d.point([25, 55], fill=GOLD[2])
    d.line([15, 59, 15, 63], fill=IRON[3])
    d.line([29, 60, 28, 64], fill=IRON[0])
    # steam
    for x0, y0 in ((18, 50), (26, 49)):
        for i, dx in enumerate((0, 1, 1, 0, -1, -1, 0)):
            y = y0 - i
            d.line([x0 + dx, y, x0 + dx + 1, y], fill=(245, 246, 250, 235 - i * 22))
    # mugs
    for x, pal in ((38, RED), (48, BLUE)):
        d.arc([x + 4, 59, x + 9, 64], 270, 90, fill=OUT, width=2)
        box(d, x, 57, x + 6, 66, pal[1], hi=pal[2], lo=pal[0])
        d.line([x + 1, 58, x + 5, 58], fill=CREAM[2])
    # awning: sloped stripes with scalloped valance
    edges_top = [8 + i * 6 for i in range(9)]
    edges_bot = [3 + int(i * 7.25) for i in range(9)]
    def awn(d):
        for i in range(8):
            c = RED if i % 2 == 0 else CREAM
            d.polygon([(edges_top[i], 31), (edges_top[i + 1], 31),
                       (edges_bot[i + 1], 42), (edges_bot[i], 42)], fill=c[1])
            d.rectangle([edges_bot[i], 42, edges_bot[i + 1], 44], fill=c[1])
            d.pieslice([edges_bot[i], 40, edges_bot[i + 1], 49], 0, 180, fill=c[1])
    outlined(im, awn)
    for i in range(8):
        c = RED if i % 2 == 0 else CREAM
        d.line([edges_top[i] + 1, 31, edges_bot[i] + 1, 42], fill=c[2])
        d.line([edges_top[i + 1], 32, edges_bot[i + 1], 42], fill=c[0])
        d.line([edges_bot[i] + 1, 47, edges_bot[i + 1] - 1, 47], fill=c[0])
    d.line([3, 42, 61, 42], fill=OUT)
    return im


# ---------------------------------------------------------------- 2 bunting pole
def bunting_pole():
    im, d = new(FW, FH)
    ground_shadow(d, 24, 40)
    glow(im, 41, 35, 12, (255, 190, 80), 60)
    d = ImageDraw.Draw(im)
    box(d, 30, 23, 33, 89, WOOD[2], hi=WOOD[3], lo=WOOD[0])
    for y in (44, 61, 76):
        d.point([31, y], fill=WOOD[0])
        d.point([31, y + 1], fill=WOOD[0])
    box(d, 27, 87, 36, GROUND, WOOD[1])
    ball(im, 29, 17, 34, 23, [WOOD[1], WOOD[3], (226, 176, 112)])
    # iron arm and cord
    outlined(im, lambda d: d.line([34, 27, 41, 27], fill=IRON[2]))
    d.line([34, 31, 37, 28], fill=OUT)
    d.line([41, 27, 41, 29], fill=OUT)
    # paper lantern
    outlined(im, lambda d: d.ellipse([37, 30, 45, 39], fill=(246, 160, 56)))
    d.ellipse([39, 31, 43, 38], fill=(255, 206, 96))
    d.rectangle([40, 33, 42, 36], fill=(255, 240, 170))
    d.arc([37, 30, 45, 39], 330, 80, fill=(208, 106, 40))
    box(d, 39, 29, 43, 30, WOOD[0])
    box(d, 39, 39, 43, 40, WOOD[0])
    d.line([41, 42, 41, 44], fill=RED[1])
    return im


# ---------------------------------------------------------------- 3 maypole
def maypole():
    im, d = new(FW, FH)
    ground_shadow(d, 8, 55)
    ribbons = [PINK, MINT, BUTTER, LILAC]
    # loose ribbons from the crown to pegs, behind the pole
    for (ex, ey, bend), pal in zip(((6, 82, -5), (17, 88, -2), (47, 88, 2), (58, 82, 5)), ribbons):
        def f(d, ex=ex, ey=ey, bend=bend, pal=pal):
            pts = []
            for i in range(21):
                t = i / 20
                x = 32 + (ex - 32) * t + bend * math.sin(math.pi * t)
                y = 22 + (ey - 22) * t
                pts.append((x, y))
            d.line(pts, fill=pal[1], width=2)
        outlined(im, f, col=shade(pal[0], 0.6))
        d.line([ex, ey, ex, ey + 4], fill=OUT, width=2)
    box(d, 29, 18, 34, 89, WHITE[1], hi=WHITE[2], lo=WHITE[0])
    # spiral wrap
    for y in range(24, 86):
        for x in range(30, 34):
            k = (y + (x - 30) * 2) % 24
            if k % 6 < 4:
                pal = ribbons[k // 6]
                d.point([x, y], fill=pal[2] if x == 30 else (pal[0] if x == 33 else pal[1]))
    # grass tuft and base
    outlined(im, lambda d: d.ellipse([23, 86, 40, GROUND - 1], fill=LEAF[1]))
    for x, c in ((26, PINK[2]), (31, BUTTER[2]), (37, WHITE[2])):
        d.point([x, 88], fill=c)
        d.point([x + 1, 89], fill=c)
    # flower crown
    outlined(im, lambda d: d.ellipse([20, 17, 43, 26], outline=LEAF[1], width=3))
    flowers = [(21, 21, PINK), (25, 18, BUTTER), (32, 17, LILAC), (38, 18, PINK), (42, 21, BUTTER),
               (38, 25, WHITE), (31, 26, PINK), (25, 25, LILAC)]
    for x, y, pal in flowers:
        ball(im, x - 2, y - 2, x + 2, y + 2, pal)
        d.point([x, y], fill=GOLD[0] if pal is BUTTER else GOLD[1])
    ball(im, 29, 9, 34, 14, GOLD)
    return im


# ---------------------------------------------------------------- 4 lantern stand
def lantern_stand():
    im, d = new(FW, FH)
    ground_shadow(d, 5, 58)
    top = [(17, 44, RED), (32, 45, PUMP), (47, 44, RED)]
    low = [(24, 67, PUMP), (40, 67, RED)]
    for x, y, pal in top + low:
        glow(im, x, y, 11, (255, 150, 60), 55)
    d = ImageDraw.Draw(im)

    def bamboo_v(x):
        box(d, x, 28, x + 3, GROUND, BAMBOO[1], hi=BAMBOO[2], lo=BAMBOO[0])
        for y in (42, 58, 74):
            d.line([x, y, x + 3, y], fill=OUT)
            d.line([x + 1, y + 1, x + 2, y + 1], fill=BAMBOO[2])
    bamboo_v(6)
    bamboo_v(54)
    for y in (31, 55):
        box(d, 3, y, 60, y + 3, BAMBOO[1], hi=BAMBOO[2], lo=BAMBOO[0])
        for x in (6, 54):  # rope lashings
            d.rectangle([x, y, x + 3, y + 3], fill=RED[0])
            d.line([x, y, x + 3, y + 3], fill=CREAM[1])
    for x, y, pal in top + low:
        d.line([x, y - 10, x, y - 8], fill=OUT)
        outlined(im, lambda d: d.ellipse([x - 6, y - 7, x + 6, y + 7], fill=pal[1]))
        d.ellipse([x - 4, y - 6, x + 3, y + 5], fill=pal[2])
        d.ellipse([x - 2, y - 3, x + 1, y + 2], fill=(255, 224, 130))
        for off in (-4, 4):  # paper ribs
            d.line([x + off, y - 4, x + off, y + 4], fill=pal[0] if off > 0 else pal[1])
        box(d, x - 3, y - 8, x + 3, y - 6, IRON[1])
        box(d, x - 3, y + 6, x + 3, y + 8, IRON[1])
        d.line([x, y + 9, x, y + 11], fill=GOLD[1])
    return im


# ---------------------------------------------------------------- 5 harvest pile
def pumpkin(im, cx, cy, rx, ry, pal=PUMP):
    ball(im, cx - rx, cy - ry, cx + rx, cy + ry, pal)
    d = ImageDraw.Draw(im)
    half = max(2, rx // 2)
    d.arc([cx - half, cy - ry, cx + half, cy + ry], 90, 270, fill=pal[0])
    d.arc([cx - half, cy - ry, cx + half, cy + ry], 270, 90, fill=pal[0])
    box(d, cx - 1, cy - ry - 3, cx + 2, cy - ry, LEAF[1])


def bale(im, x0, y0, x1, y1, rng):
    d = ImageDraw.Draw(im)
    d.rectangle([x0, y0, x1, y1], fill=HAY[1], outline=OUT)
    d.rectangle([x0 + 1, y0 + 1, x1 - 1, y0 + 4], fill=HAY[2])
    for _ in range((x1 - x0) * (y1 - y0) // 14):
        x = rng.randrange(x0 + 1, x1 - 3)
        y = rng.randrange(y0 + 2, y1)
        d.line([x, y, x + rng.randrange(1, 3), y], fill=rng.choice((HAY[0], HAY[2], (150, 110, 40))))
    d.line([x0 + 1, y1 - 1, x1 - 1, y1 - 1], fill=HAY[0])
    for x in (x0 + 7, x1 - 8):  # twine
        d.line([x, y0 + 1, x, y1 - 1], fill=(126, 76, 40))


def harvest():
    rng = random.Random(5)
    im, d = new(FW, FH)
    ground_shadow(d, 3, 61)
    # corn sheaf: leaves, stalk bundle, cobs
    def stalks(d):
        for tx, ty in ((38, 40), (43, 34), (48, 31), (53, 35), (59, 42)):
            d.line([48 + (tx - 48) // 5, 70, tx, ty], fill=HAY[1], width=2)
        d.polygon([(44, 60), (53, 60), (56, 90), (41, 90)], fill=HAY[1])
        for pts in ([(46, 52), (37, 45), (35, 52), (40, 49)], [(50, 50), (58, 46), (61, 56), (56, 51)]):
            d.polygon(pts, fill=HAY[2])
    outlined(im, stalks)
    for x in (45, 48, 51):
        d.line([x, 62, x + (x - 48) // 2, 88], fill=HAY[0])
    d.rectangle([44, 59, 53, 61], fill=RED[1], outline=OUT)
    for x, y in ((42, 43), (52, 40)):
        outlined(im, lambda d: d.ellipse([x, y, x + 5, y + 12], fill=GOLD[1]))
        for yy in range(y + 2, y + 11, 2):
            for xx in range(x + 1, x + 5, 2):
                d.point([xx, yy], fill=GOLD[2] if xx < x + 3 else GOLD[0])
        outlined(im, lambda d: d.polygon([(x - 1, y + 7), (x + 3, y + 14), (x + 6, y + 8), (x + 3, y + 11)],
                                         fill=LEAF[2]))
    bale(im, 4, 74, 46, GROUND, rng)
    bale(im, 9, 60, 35, 74, rng)
    pumpkin(im, 22, 53, 9, 7)
    pumpkin(im, 41, 69, 6, 5, [(150, 140, 110), (222, 214, 180), (250, 244, 220)])
    pumpkin(im, 15, 84, 9, 7)
    pumpkin(im, 51, 84, 9, 7)
    pumpkin(im, 32, 85, 6, 5, [(150, 50, 20), (200, 80, 30), (236, 124, 52)])
    return im


# ---------------------------------------------------------------- 6 winter tree
def winter_tree():
    im, d = new(FW, FH)
    # snow mound and trunk
    box(d, 29, 80, 35, 89, WOOD[1])
    outlined(im, lambda d: d.chord([12, 85, 52, 99], 180, 360, fill=WHITE[1]))
    d.line([20, 87, 32, 86], fill=WHITE[2])
    d.rectangle([0, GROUND + 1, FW - 1, FH - 1], fill=(0, 0, 0, 0))
    d.line([13, GROUND, 51, GROUND], fill=OUT)
    # tiers, bottom first: (apex y, base y, half width)
    for ay, by, hw in ((56, 83, 23), (42, 68, 19), (30, 52, 14), (22, 39, 9)):
        def tier(d, ay=ay, by=by, hw=hw):
            pts = [(32, ay), (32 + hw, by - 2)]
            n = 4
            for i in range(1, n * 2):
                x = 32 + hw - i * (2 * hw) / (n * 2)
                pts.append((x, by - 4 if i % 2 else by))
            pts.append((32 - hw, by - 2))
            d.polygon(pts, fill=PINE[1])
        outlined(im, tier)
        d.line([32, ay + 2, 32 - hw + 3, by - 4], fill=PINE[2], width=2)
        d.line([33, ay + 3, 32 + hw - 3, by - 4], fill=PINE[0], width=2)
        # snow on the lower tips
        for s, c in ((-1, WHITE[2]), (1, WHITE[1])):
            ex, ey = 32 + s * hw, by - 2
            d.line([ex - s, ey - 1, ex - s * 8, ey - 6], fill=c, width=2)
            d.ellipse([ex - s * 4 - 2, ey - 4, ex - s * 4 + 2, ey - 2], fill=c)
        for i in (-1, 1):
            x = 32 + i * hw // 4
            d.line([x - 2, by - 3, x + 1, by - 3], fill=WHITE[1])
    for x, y, pal in ((28, 35, RED), (37, 46, BLUE), (25, 50, GOLD), (31, 59, PINK), (42, 63, RED),
                      (20, 64, BLUE), (38, 75, GOLD), (25, 76, RED), (47, 78, LILAC), (14, 79, GOLD)):
        ball(im, x - 2, y - 2, x + 2, y + 2, pal)
        d.point([x - 1, y - 1], fill=(255, 255, 255))
    # star
    glow(im, 32, 18, 10, (255, 226, 110), 70)
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        r = 8 if k % 2 == 0 else 3.5
        pts.append((round(32 + r * math.cos(a)), round(18 + r * math.sin(a))))
    outlined(im, lambda d: d.polygon(pts, fill=GOLD[1]))
    d = ImageDraw.Draw(im)
    d.line([31, 13, 31, 18], fill=GOLD[2], width=2)
    d.line([28, 16, 30, 17], fill=GOLD[2])
    return im


# ---------------------------------------------------------------- 7 rosette icon
def prize_icon():
    im, _ = new(FW, FH)
    rosette(im, 32, 45, 9, 16, big=True)
    return im


FRAMES = [judging_table, treat_stall, bunting_pole, maypole, lantern_stand, harvest,
          winter_tree, prize_icon]


def main():
    os.makedirs(SPR, exist_ok=True)
    sheet, _ = new(FW * len(FRAMES), FH)
    for i, fn in enumerate(FRAMES):
        sheet.paste(fn(), (i * FW, 0))
    save(sheet, "festival.png")


if __name__ == "__main__":
    main()
