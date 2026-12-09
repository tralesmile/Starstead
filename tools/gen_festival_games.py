#!/usr/bin/env python3
"""Festival mini-game art (original, CC0). Deterministic.

assets/sprites/festgame.png: one row of 48x48 cells, objects bottom-centred (base line y=44):
  0-2 painted eggs (red, blue, yellow), 3-4 floating lantern (two flicker frames),
  5 snowman target, 6 knocked snowman, 7 can stack on a stool, 8 scattered cans,
  9 snowball (centred on 24,24), 10-11 tug player facing right (hands ~34,28),
  12-13 tug rival facing left (hands ~14,28).
assets/sprites/festbg_{lantern,tug,snow}.png: 400x200 backdrops.
Same style as gen_festival.py: top-left light, 1px dark outline, warm shading."""
import math
import random

from PIL import Image, ImageChops, ImageDraw

from gen_interior import OUT, WOOD, IRON, HAY, shade, new, save, box
from gen_festival import RED, CREAM, WHITE, BLUE, GOLD, LEAF, PINE, outlined, ball, bale

C, BASE = 48, 44
BG_W, BG_H = 400, 200
SNOW = [(150, 166, 202), (206, 218, 238), (244, 248, 255)]
TIN = [(96, 106, 122), (154, 164, 178), (214, 222, 230)]


def mix(a, b, t):
    return tuple(int(round(x + (y - x) * t)) for x, y in zip(a, b))


def alpha(im, fn):
    """Composite a (possibly translucent) drawing over im."""
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    fn(ImageDraw.Draw(layer))
    im.alpha_composite(layer)


def shaded(im, fn, pal, line=OUT):
    """Shape given as a mask drawer, painted with a lit top-left rim and a shaded lower right."""
    mask = Image.new("L", im.size, 0)
    fn(ImageDraw.Draw(mask))

    w, h = im.size
    big = Image.new("L", (w + 8, h + 8), 0)  # padded so offsets never wrap round the edges
    big.paste(mask, (4, 4))

    def crop(m):
        return m.crop((4, 4, w + 4, h + 4))

    def minus_shift(dx, dy):
        return crop(ImageChops.subtract(big, ImageChops.offset(big, dx, dy)))

    grown = big
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        grown = ImageChops.lighter(grown, ImageChops.offset(big, dx, dy))
    ring = Image.new("RGBA", im.size, line + (255,))
    ring.putalpha(crop(ImageChops.subtract(grown, big)))
    layer = Image.new("RGBA", im.size, pal[1] + (0,))
    layer.putalpha(mask)
    layer.paste(pal[0] + (255,), (0, 0), minus_shift(-2, -2))
    layer.paste(pal[2] + (255,), (0, 0), minus_shift(1, 2))
    im.alpha_composite(ring)
    im.alpha_composite(layer)


def foot_shadow(im, cx, hw, y=BASE):
    alpha(im, lambda d: (d.ellipse([cx - hw, y - 1, cx + hw, y + 2], fill=OUT + (55,)),
                         d.line([cx - hw + 3, y, cx + hw - 3, y], fill=OUT + (80,))))


# ---------------------------------------------------------------- eggs
def egg(kind):
    pal, trim = [(RED, CREAM[2]), (BLUE, WHITE[2]), (GOLD, (226, 92, 52))][kind]
    im, d = new(C, C)
    foot_shadow(im, 24, 9)

    def shape(d):
        pts = []
        for i in range(48):
            a = 2 * math.pi * i / 48
            s = math.sin(a)  # +1 at the bottom
            w = 5.6 * (1.0 + 0.10 * s)
            pts.append((24 + w * math.cos(a), 35.5 + 7.0 * s))
        d.polygon(pts, fill=255)
    shaded(im, shape, pal)
    d = ImageDraw.Draw(im)
    if kind == 0:  # two zigzag bands
        for x in range(19, 30):
            y = 34 + (0 if x % 4 in (0, 1) else 1)
            d.point([x, y], fill=trim)
            d.point([x, y + 5], fill=GOLD[1])
    elif kind == 1:  # dots and a band
        d.line([19, 37, 29, 37], fill=trim)
        d.line([19, 38, 29, 38], fill=BLUE[0])
        for x, y in ((22, 33), (26, 32), (21, 40), (25, 41), (28, 34)):
            d.point([x, y], fill=trim)
            d.point([x + 1, y], fill=trim)
    else:  # stripes
        d.line([20, 33, 28, 33], fill=trim)
        d.line([19, 36, 29, 36], fill=LEAF[1])
        d.line([19, 37, 29, 37], fill=LEAF[2])
        d.line([20, 40, 28, 40], fill=trim)
    d.line([21, 31, 22, 31], fill=(255, 252, 236))
    d.point([21, 32], fill=(255, 252, 236))

    def tuft(d):
        for x, tx, ty in ((18, 15, 41), (19, 18, 39), (21, 22, 42), (27, 27, 42),
                          (29, 30, 40), (30, 33, 42), (24, 24, 43)):
            d.polygon([(x - 1, 44), (tx, ty), (x + 2, 44)], fill=LEAF[1])
        d.rectangle([17, 43, 31, 44], fill=LEAF[1])
    outlined(im, tuft)
    d = ImageDraw.Draw(im)
    for x, y in ((18, 41), (22, 43), (27, 43), (30, 42)):
        d.point([x, y], fill=LEAF[2])
    d.line([19, 44, 30, 44], fill=LEAF[0])
    return im


# ---------------------------------------------------------------- floating lantern
def lantern(frame):
    im, d = new(C, C)
    cx = 24
    for r, a in ((17 + frame, 24), (13 + frame, 42)):
        alpha(im, lambda d: d.ellipse([cx - r, 30 - r, cx + r, 30 + r], fill=(255, 176, 70, a)))
    # float
    shaded(im, lambda d: d.polygon([(13, 38), (35, 38), (37, 41), (34, 44), (14, 44), (11, 41)], fill=255),
           [WOOD[0], WOOD[2], WOOD[3]])
    d = ImageDraw.Draw(im)
    d.line([13, 41, 35, 41], fill=WOOD[0])
    for x in (18, 30):
        d.line([x, 39, x, 43], fill=OUT)
    # paper body
    sway = frame
    outlined(im, lambda d: d.polygon([(17 + sway, 21), (31 + sway, 21), (33, 29), (31, 38), (17, 38), (15, 29)],
                                     fill=(240, 138, 52)))
    d = ImageDraw.Draw(im)
    inner = [(255, 186, 80), (255, 222, 122), (255, 246, 192)]
    d.polygon([(18 + sway, 22), (29 + sway, 22), (31, 29), (29, 37), (18, 37), (17, 29)], fill=inner[0])
    d.ellipse([19, 24 - frame, 28, 37], fill=inner[1])
    fx = 23 + sway
    d.polygon([(fx, 27 - frame * 2), (fx + 3, 33), (fx, 35), (fx - 2, 33)], fill=inner[2])
    d.line([fx, 31, fx, 34], fill=(255, 255, 240))
    for x0, x1 in ((20, 18), (28, 30)):  # paper ribs
        d.line([x0 + sway, 22, x1, 29], fill=(216, 112, 44))
        d.line([x1, 29, x0, 37], fill=(216, 112, 44))
    box(d, 18 + sway, 19, 30 + sway, 21, WOOD[1])
    d.line([22 + sway, 18, 26 + sway, 18], fill=OUT)
    return im


# ---------------------------------------------------------------- snowman
def carrot(im, pts):
    outlined(im, lambda d: d.polygon(pts, fill=(238, 132, 40)))


def hat(im, x, y, tilt=0):
    """Top hat whose brim sits at row y, centred on x."""
    shaded(im, lambda d: d.polygon([(x - 5 + tilt, y - 8), (x + 5 + tilt, y - 8), (x + 5, y), (x - 5, y)], fill=255),
           [IRON[0], IRON[1], IRON[2]])
    d = ImageDraw.Draw(im)
    d.line([x - 4, y - 2, x + 4, y - 2], fill=RED[1])
    outlined(im, lambda d: d.rectangle([x - 8, y, x + 8, y + 1], fill=IRON[1]))


def snowman():
    im, d = new(C, C)
    foot_shadow(im, 24, 14)
    for x0, y0, x1, y1 in ((16, 25, 8, 19), (32, 25, 40, 20)):  # twig arms
        outlined(im, lambda d: (d.line([x0, y0, x1, y1], fill=WOOD[1]),
                                d.line([x1, y1, x1 + (-1 if x1 < 24 else 1), y1 - 3], fill=WOOD[1])))
    ball(im, 12, 29, 36, 44, SNOW)
    ball(im, 15, 20, 33, 33, SNOW)
    ball(im, 17, 11, 31, 23, SNOW)
    # scarf
    shaded(im, lambda d: (d.polygon([(17, 20), (31, 20), (32, 23), (24, 25), (16, 23)], fill=255),
                          d.polygon([(27, 22), (32, 23), (33, 32), (29, 31)], fill=255)), RED)
    d = ImageDraw.Draw(im)
    d.line([29, 29, 32, 30], fill=CREAM[2])
    d.line([20, 22, 20, 23], fill=CREAM[2])
    for x in (21, 27):
        d.rectangle([x, 15, x + 1, 16], fill=OUT)
    carrot(im, [(23, 17), (30, 19), (23, 19)])
    d = ImageDraw.Draw(im)
    for x, y in ((21, 20), (27, 20)):
        d.point([x, y - 0], fill=OUT)
    for y in (27, 31, 37):
        d.rectangle([23, y, 24, y + 1], fill=OUT)
    hat(im, 24, 11)
    return im


def snowman_down():
    im, d = new(C, C)
    foot_shadow(im, 24, 19)
    outlined(im, lambda d: d.line([30, 38, 43, 31], fill=WOOD[1]))
    ball(im, 7, 33, 25, 44, SNOW)
    ball(im, 23, 34, 40, 44, SNOW)
    ball(im, 14, 28, 30, 41, SNOW)
    for x, y, r in ((5, 42, 2), (42, 42, 2), (36, 33, 2), (11, 31, 1)):
        ball(im, x - r, y - r, x + r, y + r, SNOW)
    shaded(im, lambda d: d.polygon([(16, 37), (27, 40), (34, 43), (28, 44), (24, 42), (15, 40)], fill=255), RED)
    d = ImageDraw.Draw(im)
    for x, y in ((19, 33), (24, 33)):
        d.rectangle([x, y, x + 1, y + 1], fill=OUT)
    carrot(im, [(22, 35), (29, 36), (22, 37)])
    # hat tipped on its side at the top of the pile
    shaded(im, lambda d: d.polygon([(27, 24), (35, 20), (39, 28), (31, 32)], fill=255), [IRON[0], IRON[1], IRON[2]])
    outlined(im, lambda d: d.line([24, 24, 31, 35], fill=IRON[1], width=2))
    ImageDraw.Draw(im).line([28, 25, 32, 31], fill=RED[1])
    return im


# ---------------------------------------------------------------- cans
def can(im, x, y, label):
    """Upright tin 7 wide x 8 tall with its top-left at x, y."""
    d = ImageDraw.Draw(im)
    d.rectangle([x - 1, y - 1, x + 7, y + 8], fill=OUT)
    for i, c in enumerate((TIN[1], TIN[2], TIN[2], TIN[1], TIN[1], TIN[0], TIN[0])):
        d.line([x + i, y, x + i, y + 7], fill=c)
        d.line([x + i, y + 2, x + i, y + 5], fill=label[2 if i in (1, 2) else (0 if i > 4 else 1)])
    d.line([x, y, x + 6, y], fill=TIN[2])
    d.line([x + 1, y + 1, x + 5, y + 1], fill=TIN[0])


def stool(im, y_top):
    for x0, x1 in ((17, 14), (30, 33)):
        shaded(im, lambda d: d.polygon([(x0, y_top + 2), (x0 + 2, y_top + 2), (x1 + 2, 44), (x1, 44)], fill=255),
               [WOOD[0], WOOD[1], WOOD[3]])
    d = ImageDraw.Draw(im)
    box(d, 17, 38, 31, 39, WOOD[1])
    box(d, 12, y_top, 36, y_top + 3, WOOD[2], hi=WOOD[3], lo=WOOD[0])


def can_stack():
    im, d = new(C, C)
    foot_shadow(im, 24, 13)
    stool(im, 31)
    for x in (13, 21, 29):
        can(im, x, 22, RED if x != 21 else BLUE)
    for x in (17, 25):
        can(im, x, 13, GOLD)
    can(im, 21, 4 + 0, RED)
    return im


def can_side(im, x, y, label):
    """Tin lying on its side, 9x6."""
    d = ImageDraw.Draw(im)
    d.rectangle([x - 1, y - 1, x + 9, y + 6], fill=OUT)
    for i, c in enumerate((TIN[2], TIN[2], TIN[1], TIN[1], TIN[0], TIN[0])):
        d.line([x, y + i, x + 8, y + i], fill=c)
        d.line([x + 2, y + i, x + 6, y + i], fill=label[2 if i < 2 else (1 if i < 4 else 0)])
    d.line([x + 8, y + 1, x + 8, y + 4], fill=OUT)


def cans_down():
    im, d = new(C, C)
    foot_shadow(im, 24, 20)
    stool(im, 31)
    can_side(im, 23, 24, GOLD)
    can_side(im, 3, 37, RED)
    can(im, 20, 35, BLUE)
    can_side(im, 36, 38, GOLD)
    can_side(im, 38, 28, RED)
    can_side(im, 5, 18, RED)
    return im


def snowball():
    im, d = new(C, C)
    ball(im, 21, 21, 27, 27, SNOW)
    ImageDraw.Draw(im).point([23, 23], fill=(255, 255, 255))
    return im


# ---------------------------------------------------------------- tug of war
ROPE = [(142, 104, 54), (196, 156, 90), (232, 200, 130)]
SKIN = [(184, 118, 86), (232, 180, 140), (246, 204, 164)]
BOOT = [(34, 20, 12), (78, 46, 26), (116, 80, 46)]
FARMER = dict(shirt=[(64, 89, 42), (110, 148, 64), (136, 172, 82)],
              legs=[(42, 40, 52), (78, 74, 92), (100, 96, 116)],
              hair=[(78, 46, 26), (142, 90, 50), (168, 112, 62)], line=(34, 24, 18))
RIVAL = dict(shirt=[(122, 34, 34), (186, 56, 48), (226, 100, 76)],
             legs=[(36, 54, 90), (62, 90, 136), (96, 128, 172)],
             hair=[(58, 38, 30), (104, 68, 44), (142, 98, 62)], line=OUT)


def limb(im, pts, widths, pal):
    """Tapered jointed limb."""
    def f(d):
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            for k in range(17):
                t = k / 16
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                r = (widths[i] + (widths[i + 1] - widths[i]) * t) / 2
                d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    shaded(im, f, pal)


def puller(heave, rival):
    """Always built facing right; the rival is mirrored (hands 34 -> 13/14)."""
    p = RIVAL if rival else FARMER
    big = 1 if rival else 0
    im, d = new(C, C)
    foot_shadow(im, 24, 17)
    hand = (34, 28)
    hip = (18 - heave * 2, 34 + heave)
    chest = (16 - heave * 4, 22 + heave * 3)
    head = (17 - heave * 5, 11 + heave * 3 - big)

    # rope tail trailing behind to the ground
    def tail(d):
        d.line([hand, (24, 29), (chest[0], chest[1] + 7), (7, 37), (4, 43), (1, 43)], fill=ROPE[1], width=2)
    outlined(im, tail)
    far_pal = lambda r: [shade(r[0], 0.8), r[0], r[1]]
    # far leg and far arm sit behind the torso
    limb(im, [hip, (28, 34 + heave), (35, 42)], [6 + big, 5 + big, 4], far_pal(p["legs"]))
    shaded(im, lambda d: d.polygon([(31, 40), (35, 40), (38, 42), (38, 44), (31, 44)], fill=255), BOOT)
    limb(im, [(chest[0] + 3, chest[1] - 1), (26, 24 + heave * 2), (hand[0] + 1, hand[1] - 1)],
         [5 + big, 4 + big, 3], far_pal(p["shirt"]))
    # near leg
    limb(im, [(hip[0], hip[1] + 1), (25, 36 + heave), (27, 42)], [7 + big, 5 + big, 4], p["legs"])
    shaded(im, lambda d: d.polygon([(25, 40), (29, 40), (32, 42), (32, 44), (25, 44)], fill=255), BOOT)
    # torso
    limb(im, [chest, hip], [11 + big * 3, 8 + big * 2], p["shirt"])
    d = ImageDraw.Draw(im)
    if rival:  # checked shirt
        body = im.copy()
        px = body.load()
        out = im.load()
        shirt = set(p["shirt"])
        for y in range(C):
            for x in range(C):
                c = px[x, y][:3]
                if px[x, y][3] and c in shirt:
                    a, b = (x + y // 4) % 5 == 0, (y - x // 4) % 5 == 0
                    if a and b:
                        out[x, y] = (84, 22, 28, 255)
                    elif a or b:
                        out[x, y] = mix(c, (66, 20, 30), 0.5) + (255,)
    # belt
    bx, by = hip[0], hip[1] - 3
    d.line([bx - 4 - big, by + 1, bx + 4 + big, by - 2], fill=BOOT[1], width=2)
    d.rectangle([bx + 1, by - 2, bx + 2, by - 1], fill=GOLD[1])
    # head
    hx, hy = head
    limb(im, [(hx, hy + 3), (chest[0], chest[1] - 4)], [6, 7], SKIN)
    ball(im, hx - 6, hy - 6, hx + 6, hy + 6, SKIN)
    # hair cap and back of head
    shaded(im, lambda d: d.polygon([(hx - 7, hy - 2), (hx - 5, hy - 6), (hx - 1, hy - 8), (hx + 4, hy - 7),
                                    (hx + 7, hy - 3), (hx + 1, hy - 3), (hx - 2, hy - 1), (hx - 3, hy + 3),
                                    (hx - 6, hy + 3)], fill=255), p["hair"])
    if rival:  # thick moustache and square jaw
        shaded(im, lambda d: d.polygon([(hx + 1, hy + 2), (hx + 8, hy + 2), (hx + 8, hy + 4),
                                        (hx + 2, hy + 4)], fill=255), p["hair"])
    else:
        shaded(im, lambda d: d.polygon([(hx - 3, hy + 1), (hx + 1, hy + 3), (hx + 7, hy + 2), (hx + 7, hy + 6),
                                        (hx + 4, hy + 9), (hx - 1, hy + 7)], fill=255), p["hair"])
    d = ImageDraw.Draw(im)
    if heave:  # screwed-up eye and gritted teeth
        d.line([hx + 2, hy - 1, hx + 4, hy], fill=OUT)
        d.line([hx + 4, hy + 4, hx + 6, hy + 4], fill=(255, 244, 224))
    else:
        d.rectangle([hx + 3, hy - 1, hx + 3, hy], fill=OUT)
        d.line([hx + 2, hy - 2, hx + 4, hy - 2], fill=p["hair"][0])
    d.point([hx + 7, hy + 1], fill=SKIN[0])
    d.rectangle([hx - 2, hy, hx - 1, hy + 1], fill=SKIN[0])  # ear
    # near arm
    elbow = (22 - heave * 3, 26 + heave * 2)
    sh = (chest[0], chest[1] - 2)
    limb(im, [sh, elbow], [6 + big, 4 + big], p["shirt"])
    limb(im, [elbow, (hand[0] - 3, hand[1])], [4 + big, 3 + big], p["shirt"])
    # rope between and past the fists
    outlined(im, lambda d: d.line([(28, 28), (37, 28)], fill=ROPE[1], width=2))
    d = ImageDraw.Draw(im)
    for x in range(28, 38, 3):
        d.point([x, 28], fill=ROPE[0])
    for x in (30, 34):  # fists
        shaded(im, lambda d: d.rectangle([x, 27, x + 2, 29], fill=255), SKIN)
    if heave:  # sweat drops
        d = ImageDraw.Draw(im)
        for x, y in ((hx + 9, hy - 6), (hx + 11, hy - 2)):
            d.line([x, y, x, y + 1], fill=(190, 230, 250))
            d.point([x, y + 2], fill=(120, 180, 230))
    if rival:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im


CELLS = [lambda: egg(0), lambda: egg(1), lambda: egg(2), lambda: lantern(0), lambda: lantern(1),
         snowman, snowman_down, can_stack, cans_down, snowball,
         lambda: puller(0, False), lambda: puller(1, False), lambda: puller(0, True), lambda: puller(1, True)]


# ---------------------------------------------------------------- backdrop helpers
def vgrad(d, y0, y1, c0, c1, bands=10):
    """Banded vertical gradient with a dithered seam between bands."""
    h = y1 - y0
    for y in range(y0, y1):
        f = (y - y0) / max(1, h - 1) * (bands - 1)
        k, frac = int(f), f - int(f)
        for x in range(BG_W):
            up = 1 if frac > (0.75 if (x + y) % 2 else 0.5) else 0
            d.point([x, y], fill=mix(c0, c1, min(bands - 1, k + up) / (bands - 1)))


def blob(d, cx, cy, r, col, rng, n=9):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    for _ in range(n):
        a = rng.uniform(0, 2 * math.pi)
        px, py = cx + r * 0.85 * math.cos(a), cy + r * 0.85 * math.sin(a)
        rr = r * rng.uniform(0.3, 0.5)
        d.ellipse([px - rr, py - rr, px + rr, py + rr], fill=col)


def leafy(im, cx, cy, r, pal, rng):
    outlined(im, lambda d: blob(d, cx, cy, r, pal[0], rng), col=shade(pal[0], 0.6))
    d = ImageDraw.Draw(im)
    blob(d, cx - r * 0.15, cy - r * 0.15, r * 0.75, pal[1], rng)
    blob(d, cx - r * 0.35, cy - r * 0.38, r * 0.34, pal[2], rng, 5)
    for _ in range(int(r * r / 7)):
        x = cx + rng.uniform(-r, r) * 0.8
        y = cy + rng.uniform(-r, r) * 0.8
        d.line([x, y, x + 1, y], fill=rng.choice(pal))


def rock(im, x, y, rx, ry, pal, moss, rng):
    shaded(im, lambda d: d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=255), pal, line=(20, 26, 28))
    d = ImageDraw.Draw(im)
    for _ in range(rx):
        px, py = x + rng.randrange(-rx + 2, max(-rx + 3, rx - 2)), y - ry + rng.randrange(1, 4)
        d.line([px, py, px + 1, py], fill=moss)


def string_of(d, x0, x1, y, sag, n):
    pts = [(x0 + (x1 - x0) * i / n, y + sag * math.sin(math.pi * i / n)) for i in range(n + 1)]
    d.line(pts, fill=OUT)
    return pts


# ---------------------------------------------------------------- night pond
def bg_lantern():
    rng = random.Random(61)
    im, d = new(BG_W, BG_H)
    vgrad(d, 0, 30, (18, 22, 52), (46, 50, 92), 6)
    for _ in range(46):
        d.point([rng.randrange(BG_W), rng.randrange(0, 14)], fill=rng.choice(((150, 160, 200), (230, 232, 250))))
    # far bank: tree silhouettes
    for layer_y, col in ((24, (24, 40, 58)), (33, (16, 30, 42))):
        x = -6
        while x < BG_W + 10:
            r = rng.randrange(7, 13)
            if rng.random() < 0.4:
                d.polygon([(x - r, layer_y + 8), (x, layer_y - r - 4), (x + r, layer_y + 8)], fill=col)
            else:
                blob(d, x, layer_y, r, col, rng, 6)
            x += rng.randrange(9, 17)
        d.rectangle([0, layer_y + 3, BG_W, 40], fill=col)
    d.rectangle([0, 38, BG_W, 41], fill=(30, 46, 40))
    # water
    vgrad(d, 42, BG_H, (24, 58, 82), (12, 40, 62), 9)
    d.line([0, 42, BG_W, 42], fill=(10, 24, 34))
    for x in range(0, BG_W, 3):  # bank reflection
        h = rng.randrange(3, 11)
        alpha(im, lambda d: d.rectangle([x, 43, x + 2, 43 + h], fill=(8, 20, 34, 140)))
    d = ImageDraw.Draw(im)
    # far-bank lanterns with reflections
    for x in (38, 104, 171, 262, 318, 372):
        y = 30 + (x % 5)
        alpha(im, lambda d: d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=(255, 168, 70, 45)))
        alpha(im, lambda d: d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(255, 186, 80, 70)))
        d = ImageDraw.Draw(im)
        d.line([x, y + 3, x, 39], fill=OUT)
        box(d, x - 2, y - 3, x + 2, y + 2, (248, 168, 60), hi=(255, 224, 130), lo=(214, 110, 44))
        for yy in range(44, 66, 3):
            a = max(30, 200 - (yy - 44) * 9)
            w = rng.randrange(1, 4)
            ox = rng.randrange(-1, 2)
            alpha(im, lambda d: d.line([x - w + ox, yy, x + w + ox, yy], fill=(250, 178, 82, a)))
    # ripple dashes: sparser and shorter far away
    d = ImageDraw.Draw(im)
    for y in range(48, 170, 5):
        depth = (y - 48) / 122
        for _ in range(7):
            x = rng.randrange(4, BG_W - 20)
            w = rng.randrange(3, 7 + int(depth * 9))
            c = rng.choice(((46, 92, 112), (52, 104, 122), (8, 32, 50)))
            yy = y + rng.randrange(-2, 3)
            d.line([x, yy, x + w, yy], fill=c)

    def reeds(x0, x1, base, count):
        for _ in range(count):
            x = rng.randrange(x0, x1)
            h = rng.randrange(14, 40)
            lean = rng.randrange(-5, 6)
            by = base + rng.randrange(-4, 5)
            col = rng.choice(((34, 74, 58), (50, 96, 66), (70, 116, 74)))
            alpha(im, lambda d: d.line([x - 4, by + 2, x + 4, by + 2], fill=(6, 20, 30, 110)))
            dd = ImageDraw.Draw(im)
            dd.line([x + 1, by, x + lean + 1, by - h], fill=(10, 28, 30))
            dd.line([x, by, x + lean, by - h], fill=col)
            if rng.random() < 0.3:
                box(dd, x + lean - 1, by - h - 1, x + lean + 1, by - h + 6, (112, 70, 44))

    def pad(x, y, r, flower=False):
        alpha(im, lambda d: d.ellipse([x - r + 1, y - r // 3 + 2, x + r + 2, y + r // 3 + 3], fill=(6, 20, 30, 130)))

        def f(d):
            d.pieslice([x - r, y - r // 2, x + r, y + r // 2], 320, 280, fill=(46, 100, 70))
        outlined(im, f, col=(12, 36, 34))
        dd = ImageDraw.Draw(im)
        dd.arc([x - r + 1, y - r // 2 + 1, x + r - 1, y + r // 2 - 1], 150, 260, fill=(82, 142, 88))
        dd.line([x, y, x - r + 3, y + 1], fill=(34, 78, 60))
        if flower:
            for ox, oy in ((-3, -1), (3, -1), (0, -3)):
                ball(im, x + ox - 2, y + oy - 2, x + ox + 2, y + oy + 1, [(170, 90, 130), (222, 144, 176), (246, 200, 214)])
            ImageDraw.Draw(im).point([x, y - 1], fill=GOLD[2])

    reeds(2, 26, 68, 14)
    reeds(376, 398, 62, 12)
    for x, y, r, fl in ((34, 78, 9, False), (50, 96, 7, False), (22, 112, 11, True), (46, 128, 8, False),
                        (366, 74, 8, False), (381, 100, 11, False), (354, 122, 9, True), (385, 135, 7, False)):
        pad(x, y, r, fl)
    reeds(0, 34, 152, 26)
    reeds(366, 400, 148, 26)
    # near bank
    edge = [(x, 171 + int(3 * math.sin(x / 23.0) + 2 * math.sin(x / 7.0))) for x in range(0, BG_W + 8, 8)]
    d = ImageDraw.Draw(im)
    d.polygon(edge + [(BG_W, BG_H), (0, BG_H)], fill=(40, 70, 44))
    d.line(edge, fill=(10, 26, 24), width=2)
    for _ in range(520):
        x, y = rng.randrange(BG_W), rng.randrange(177, BG_H)
        col = rng.choice(((30, 56, 40), (52, 88, 48), (66, 104, 54), (74, 82, 46)))
        d.line([x, y, x + rng.randrange(1, 4), y], fill=col)
    for _ in range(90):
        x, y = rng.randrange(BG_W), rng.randrange(180, BG_H)
        d.line([x, y, x - 1, y - 3], fill=(80, 120, 62))
    stone = [(44, 52, 62), (78, 88, 98), (120, 132, 138)]
    x = 8
    while x < BG_W:
        rx = rng.randrange(5, 11)
        y = 172 + int(3 * math.sin(x / 23.0) + 2 * math.sin(x / 7.0))
        rock(im, x, y + 2, rx, rx // 2 + 1, stone, (76, 112, 60), rng)
        x += rx * 2 + rng.randrange(1, 14)
    for x, y in ((60, 192), (214, 194), (330, 190)):
        rock(im, x, y, 9, 5, stone, (76, 112, 60), rng)
    return im


# ---------------------------------------------------------------- autumn field
def bg_tug():
    rng = random.Random(62)
    im, d = new(BG_W, BG_H)
    vgrad(d, 0, 76, (132, 182, 212), (246, 220, 166), 9)
    for cx, cy, w in ((60, 34, 34), (228, 24, 46), (338, 40, 30)):
        alpha(im, lambda d: (d.ellipse([cx - w, cy - 4, cx + w, cy + 5], fill=(255, 240, 214, 180)),
                             d.ellipse([cx - w // 2, cy - 9, cx + w // 3, cy + 3], fill=(255, 246, 224, 200))))
    d = ImageDraw.Draw(im)
    # hazy far hill
    d.polygon([(0, 80)] + [(x, 66 + int(8 * math.sin(x / 55.0 + 1))) for x in range(0, BG_W + 10, 10)] + [(BG_W, 80)],
              fill=(196, 146, 110))
    d.rectangle([0, 79, BG_W, 94], fill=(122, 84, 46))
    leaf_pals = ([(150, 70, 36), (204, 104, 40), (240, 152, 58)], [(166, 112, 34), (222, 164, 48), (250, 208, 90)],
                 [(128, 50, 38), (174, 72, 46), (216, 112, 64)], [(112, 106, 40), (158, 148, 52), (200, 188, 78)])
    x = -4
    while x < BG_W + 10:
        r = rng.randrange(13, 21)
        y = 82 - r // 3 + rng.randrange(-6, 4)
        d = ImageDraw.Draw(im)
        d.rectangle([x - 2, y, x + 1, 100], fill=(92, 58, 38))
        leafy(im, x, y, r, rng.choice(leaf_pals), rng)
        x += rng.randrange(18, 30)
    d = ImageDraw.Draw(im)
    # grass behind the fence and down to the bottom
    vgrad(d, 94, BG_H, (150, 138, 58), (118, 112, 48), 7)
    d.line([0, 94, BG_W, 94], fill=(92, 80, 40))
    # fence
    for y in (97, 106):
        box(d, -2, y, BG_W + 2, y + 3, WOOD[2], hi=WOOD[3], lo=WOOD[0])
    for x in range(10, BG_W, 38):
        box(d, x, 90, x + 5, 116, WOOD[2], hi=WOOD[3], lo=WOOD[0])
        d.line([x + 1, 91, x + 4, 91], fill=(226, 176, 112))
        d.line([x - 1, 117, x + 8, 117], fill=(86, 78, 36))
    for x, y, w in ((16, 100, 38), (24, 87, 24), (330, 102, 36), (362, 104, 32), (344, 89, 32)):
        bale(im, x, y, x + w, y + (18 if y > 95 else 13), rng)
    # trampled ground
    d = ImageDraw.Draw(im)
    for _ in range(80):
        x, y = rng.randrange(-10, BG_W), rng.randrange(122, BG_H)
        col = rng.choice(((166, 150, 66), (108, 108, 46), (174, 134, 66), (132, 124, 52)))
        d.ellipse([x, y, x + rng.randrange(10, 30), y + rng.randrange(2, 6)], fill=col)
    for _ in range(900):
        x, y = rng.randrange(BG_W), rng.randrange(119, BG_H)
        col = rng.choice(((92, 94, 40), (170, 158, 70), (192, 164, 82)))
        d.line([x, y, x + rng.randrange(0, 3), y], fill=col)
    for _ in range(150):
        x, y = rng.randrange(BG_W), rng.randrange(118, BG_H)
        d.line([x, y, x - 1, y - 3], fill=(96, 102, 40))
        d.line([x + 2, y, x + 3, y - 2], fill=(186, 170, 74))
    # muddy strip
    mud = [(86, 58, 36), (112, 76, 46), (140, 100, 60)]
    for rx, ry, col in ((52, 28, (140, 110, 56)), (42, 24, mud[1])):
        pts = []
        for i in range(36):
            a = 2 * math.pi * i / 36
            j = rng.uniform(0.85, 1.12)
            pts.append((200 + rx * j * math.cos(a), 160 + ry * j * math.sin(a)))
        d.polygon(pts, fill=col)
    for _ in range(150):
        x, y = 200 + int(rng.gauss(0, 16)), 160 + int(rng.gauss(0, 10))
        d.line([x, y, x + rng.randrange(1, 5), y], fill=rng.choice((mud[0], mud[2])))
    for x, y, w in ((184, 152, 18), (206, 168, 22), (192, 176, 10)):
        d.ellipse([x, y, x + w, y + 4], fill=mud[0])
        d.line([x + 4, y + 2, x + w - 5, y + 2], fill=(180, 164, 130))
    # centre pegs marking the line
    for y in (134, 184):
        box(d, 198, y, 201, y + 7, CREAM[1])
        d.line([199, y + 2, 200, y + 2], fill=RED[1])
    # fallen leaves
    for _ in range(110):
        x, y = rng.randrange(BG_W), rng.randrange(120, BG_H)
        c = rng.choice(((216, 112, 40), (232, 178, 56), (176, 70, 40)))
        d.line([x, y, x + 1, y], fill=c)
        d.point([x, y + 1], fill=shade(c, 0.7))
    # bunting
    flags = (RED, CREAM, BLUE, GOLD, LEAF)
    k = 0
    for x0, x1 in ((-4, 134), (134, 266), (266, 404)):
        pts = string_of(d, x0, x1, 3, 11, 11)
        for px, py in pts[:-1]:
            pal = flags[k % len(flags)]
            k += 1
            outlined(im, lambda d: d.polygon([(px + 1, py + 1), (px + 9, py + 1), (px + 5, py + 11)], fill=pal[1]))
            ImageDraw.Draw(im).line([px + 3, py + 2, px + 5, py + 8], fill=pal[2])
        d = ImageDraw.Draw(im)
    return im


# ---------------------------------------------------------------- winter yard
def house(im, x, w, eave, ridge, wall, rng):
    d = ImageDraw.Draw(im)
    box(d, x + 3, eave, x + w - 3, 128, wall)
    for y in range(eave + 6, 126, 7):
        d.line([x + 5, y, x + w - 5, y], fill=shade(wall, 0.9))
    box(d, x + w - 16, ridge - 5, x + w - 10, ridge + 10, (112, 66, 62))
    shaded(im, lambda d: d.rectangle([x + w - 18, ridge - 8, x + w - 8, ridge - 5], fill=255), SNOW)
    shaded(im, lambda d: d.polygon([(x - 3, eave + 3), (x + 10, ridge), (x + w - 10, ridge), (x + w + 3, eave + 3)],
                                   fill=255), [(140, 156, 196), (188, 202, 230), (226, 234, 250)], line=(34, 34, 58))
    d = ImageDraw.Draw(im)
    for sx in range(x + 2, x + w - 2, 6):  # icicles
        d.line([sx, eave + 5, sx, eave + 5 + rng.randrange(1, 5)], fill=(190, 214, 244))
    n = 2 if w < 70 else 3
    for i in range(n):
        wx = x + 10 + i * (w - 30) // max(1, n - 1)
        wy = eave + 12
        alpha(im, lambda d: d.rectangle([wx - 3, wy - 3, wx + 13, wy + 15], fill=(255, 190, 90, 45)))
        d = ImageDraw.Draw(im)
        box(d, wx, wy, wx + 10, wy + 12, (250, 192, 88), hi=(255, 232, 150), lo=(222, 140, 60))
        d.line([wx + 5, wy + 1, wx + 5, wy + 11], fill=(120, 74, 46))
        d.line([wx + 1, wy + 6, wx + 9, wy + 6], fill=(120, 74, 46))
        d.line([wx - 1, wy + 13, wx + 11, wy + 13], fill=SNOW[2], width=2)


def pine(im, cx, base, h, pal=((24, 52, 62), (34, 72, 78), (54, 98, 94))):
    d = ImageDraw.Draw(im)
    d.rectangle([cx - 2, base - 6, cx + 1, base], fill=(70, 46, 40))
    hw = h * 0.34
    for i in range(3):
        by = base - 5 - i * h * 0.25
        ay = by - h * 0.44
        w = hw * (1 - i * 0.2)
        shaded(im, lambda d: d.polygon([(cx, ay), (cx + w, by), (cx, by - 3), (cx - w, by)], fill=255),
               list(pal), line=(14, 28, 40))
        d = ImageDraw.Draw(im)
        d.line([cx, ay + 1, cx - w + 3, by - 2], fill=SNOW[1], width=2)
        d.line([cx, ay + 1, cx + w * 0.5, ay + (by - ay) * 0.5], fill=SNOW[0])


def bg_snow():
    rng = random.Random(63)
    im, d = new(BG_W, BG_H)
    vgrad(d, 0, 120, (52, 66, 112), (158, 140, 168), 10)
    for _ in range(40):
        d.point([rng.randrange(BG_W), rng.randrange(0, 46)], fill=(196, 204, 234))
    d.polygon([(0, 130)] + [(x, 94 + int(12 * math.sin(x / 47.0))) for x in range(0, BG_W + 10, 10)] + [(BG_W, 130)],
              fill=(112, 120, 160))
    for x in range(8, BG_W, 21):  # distant treeline, low contrast so the play area stays clear
        h = rng.randrange(16, 30)
        d.polygon([(x - 8, 124), (x, 124 - h), (x + 8, 124)], fill=(84, 98, 138))
    for x, w, eave, ridge, wall in ((22, 62, 88, 66, (128, 90, 92)), (120, 76, 94, 74, (98, 92, 118)),
                                    (232, 60, 90, 70, (132, 96, 80)), (314, 66, 94, 72, (92, 100, 122))):
        house(im, x, w, eave, ridge, wall, rng)
    # haze keeps the village behind the targets
    for y0, a in ((60, 14), (74, 14), (86, 22)):  # soft bands, no hard side edges
        alpha(im, lambda d: d.rectangle([0, y0, BG_W, 128], fill=(138, 140, 182, a)))
    for cx, base, h in ((8, 140, 84), (28, 132, 54), (394, 142, 90), (373, 130, 46), (106, 128, 42), (214, 126, 38)):
        pine(im, cx, base, h)
    d = ImageDraw.Draw(im)
    # snow ground
    edge = [(x, 124 + int(2 * math.sin(x / 31.0) + math.sin(x / 11.0))) for x in range(0, BG_W + 8, 8)]
    d.polygon(edge + [(BG_W, BG_H), (0, BG_H)], fill=(210, 220, 240))
    d.line(edge, fill=(246, 250, 255), width=2)
    for _ in range(70):
        x, y = rng.randrange(-10, BG_W), rng.randrange(130, BG_H - 3)
        col = rng.choice(((198, 208, 234), (222, 232, 248), (232, 240, 252)))
        d.ellipse([x, y, x + rng.randrange(12, 34), y + rng.randrange(2, 5)], fill=col)
    for _ in range(260):
        x, y = rng.randrange(BG_W), rng.randrange(129, BG_H)
        d.point([x, y], fill=rng.choice(((255, 255, 255), (180, 192, 224))))
    # warm window light spilling on the snow
    for x in (53, 158, 262, 347):
        alpha(im, lambda d: d.ellipse([x - 22, 128, x + 22, 138], fill=(255, 200, 120, 55)))
    d = ImageDraw.Draw(im)
    # footprints and ground line shading
    for i in range(16):
        x, y = 30 + i * 23 + rng.randrange(-4, 5), 184 + (i % 2) * 5
        d.ellipse([x, y, x + 4, y + 2], fill=(178, 190, 222))
    for _ in range(60):
        x = rng.randrange(40, 380)
        d.line([x, 171, x + rng.randrange(2, 8), 171], fill=(188, 200, 230))
    # drifts in the corners
    for x, y, rx, ry in ((2, 200, 46, 20), (398, 201, 42, 19)):
        shaded(im, lambda d: d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=255), [(176, 190, 224), (224, 232, 248), (250, 252, 255)], line=(150, 164, 204))
    for _ in range(110):  # falling flakes, faint
        x, y = rng.randrange(BG_W), rng.randrange(BG_H)
        alpha(im, lambda d: d.point([x, y], fill=(255, 255, 255, 130)))
    return im


def main():
    sheet, _ = new(C * len(CELLS), C)
    for i, fn in enumerate(CELLS):
        sheet.paste(fn(), (i * C, 0))
    save(sheet, "festgame.png")
    for name, fn in (("lantern", bg_lantern), ("tug", bg_tug), ("snow", bg_snow)):
        save(fn().convert("RGB"), "festbg_%s.png" % name)


if __name__ == "__main__":
    main()
