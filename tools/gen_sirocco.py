#!/usr/bin/env python3
"""Sirocco Reach art (original, CC0): warm desert planet ground, dry hollows, props, red mesas, sand chasm, the old
explorer's camp and the sandmaw. Ochre and rust sand with violet-blue shadows, top-left light, 1px dark outlines.
Run from repo root:  python3 tools/gen_sirocco.py      (deterministic: every sprite has its own seed)
Writes into assets/sprites/:
  sirocco_ground.png 192x32 (6 tiles)     sirocco_pools.png 384x96 (3 frames: dune hollow, dry lakebed, both)
  sirocco_props.png 160x48 (boulder, rose salt, sun glass, star iron, hoodoo; base y=44)
  sirocco_mesa.png 128x64 (2 outcrops; base y=62)   sirocco_rift.png 32x32 (tiles horizontally)
  sirocco_camp.png 64x96 (lantern dark, lit; base y=92)
  sandmaw.png 192x40 (mound, breach, jaws open, sinking; base bottom-centre, y=37)
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(ROOT, "assets", "sprites")
OUT = (38, 18, 36, 255)


def pal(*hexes):
    return [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for h in hexes]


# dark -> light ramps (shadows lean violet-blue, lights lean warm)
SAND = pal("6a4670", "96586a", "bc7650", "d6965a", "ecb870", "fad894")
ROCK = pal("3c2650", "62325a", "91424a", "bc5c40", "da8248", "f0aa64")
SALT = pal("6c2860", "a83e7c", "de6498", "f89ab4", "ffd8de")
GLASS = pal("8a5a2c", "c49236", "ecc454", "fce690", "fffadc")
IRON = pal("12101e", "211e34", "35324e", "55546e", "8a8ea8", "ccd6ea")
WOOD = pal("30182a", "502a2e", "784432", "a26638", "cc9250")
CLOTH = pal("6e3454", "a04c5a", "c87068", "e29c86", "f4ccae")
HIDE = pal("26123a", "421c50", "682a60", "943c64", "c25a68")
BONE = pal("8c6470", "c49c88", "ecd4a8", "fff6d8")


def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c if len(c) == 4 else c + (255,))


def blend(im, x, y, c, a):
    if 0 <= x < im.width and 0 <= y < im.height:
        o = im.getpixel((x, y))
        if o[3]:
            im.putpixel((x, y), tuple(int(o[i] * (1 - a) + c[i] * a) for i in range(3)) + (o[3],))


def mask(w, h, ellipses=(), polys=(), lines=()):
    m = Image.new("1", (w, h), 0)
    d = ImageDraw.Draw(m)
    for e in ellipses:
        d.ellipse(e, fill=1)
    for p in polys:
        d.polygon(p, fill=1, outline=1)
    for pts, width in lines:
        d.line(pts, fill=1, width=width, joint="curve")
    return {(x, y) for y in range(h) for x in range(w) if m.getpixel((x, y))}


def depth(m, x, y, dx, dy, limit=24):
    n = 0
    while n < limit and (x + dx * (n + 1), y + dy * (n + 1)) in m:
        n += 1
    return n


def outline_of(im, m, c=OUT):
    for x, y in m:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in m:
                put(im, x + dx, y + dy, c)


def paint(im, m, ramp, rng, grain=0.22, bias=0.0, outline=OUT, form=0.5):
    """Shade a pixel set: local rim light (top-left lit) plus a whole-shape gradient, broken up by small clusters."""
    if not m:
        return
    xs, ys = [p[0] for p in m], [p[1] for p in m]
    x0, y0, bw, bh = min(xs), min(ys), max(1, max(xs) - min(xs)), max(1, max(ys) - min(ys))
    clump = {}
    for x, y in sorted(m):
        tl = depth(m, x, y, -1, -1) + depth(m, x, y, 0, -1) * 0.8
        br = depth(m, x, y, 1, 1) + depth(m, x, y, 0, 1) * 0.8
        rim = (br - tl) / (br + tl + 1.0)
        glob = 1.0 - ((x - x0) / bw * 0.8 + (y - y0) / bh * 1.2)
        v = 0.5 + rim * (1 - form) * 0.65 + glob * form * 0.5 + bias
        key = ((x + (y // 2) % 2) // 2, y // 2)
        if key not in clump:
            clump[key] = rng.uniform(-1, 1)
        v += clump[key] * grain * 0.6
        put(im, x, y, ramp[max(0, min(len(ramp) - 1, int(v * len(ramp))))])
    if outline:
        outline_of(im, m, outline)


def ground_shadow(im, cx, cy, rx, ry, a=105):
    s = canvas(im.width, im.height)
    ImageDraw.Draw(s).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(52, 22, 74, a))
    s.alpha_composite(im)
    im.paste(s)


def sand_drift(im, rng, cx, cy, rx, ry):
    """A little lip of blown sand banked against the foot of a prop."""
    m = mask(im.width, im.height, ellipses=[(cx - rx, cy - ry, cx + rx, cy + ry)])
    for x, y in m:
        c = SAND[4] if (x, y - 1) not in m else SAND[3] if x < cx + rx * 0.35 else SAND[2]
        if (x, y + 1) not in m:
            c = SAND[2] if x < cx else SAND[1]
        put(im, x, y, c)


# ---------------------------------------------------------------- ground
BASE = (190, 126, 76)


def ground():
    sheet = canvas(192, 32)
    shared = random.Random(1011)
    lat = [[shared.uniform(-1, 1) for _ in range(4)] for _ in range(4)]

    def low(x, y):
        gx, gy = x / 8.0, y / 8.0
        ix, iy, fx, fy = int(gx), int(gy), gx % 1, gy % 1
        a = lat[iy % 4][ix % 4] * (1 - fx) + lat[iy % 4][(ix + 1) % 4] * fx
        b = lat[(iy + 1) % 4][ix % 4] * (1 - fx) + lat[(iy + 1) % 4][(ix + 1) % 4] * fx
        return a * (1 - fy) + b * fy

    def ripple(t, x0, y0, n, amp, phase):
        """A wind ripple: lit crest with a thin cool shadow under it, fading out at both ends."""
        for i in range(n):
            x = x0 + i
            y = y0 + int(round(math.sin(i / n * 4.2 + phase) * amp))
            k = min(1.0, min(i, n - 1 - i) / 3.0 + 0.3)
            blend(t, x, y, (230, 170, 104), 0.62 * k)
            blend(t, x + 1, y + 1, (146, 86, 92), 0.5 * k)

    # (x, y, length, amplitude, phase) per variant; all stay 2px inside the tile
    ripples = [
        [(3, 8, 17, 1.4, 0.2), (12, 22, 16, 1.4, 0.5)],
        [(11, 5, 15, 1.2, 0.8), (3, 15, 18, 1.5, 0.3), (14, 26, 12, 1.0, 0.1)],
        [(6, 19, 13, 1.0, 0.6)],
        [(4, 6, 14, 1.2, 0.4), (13, 14, 15, 1.4, 0.7), (5, 25, 17, 1.3, 0.2)],
        [(15, 9, 12, 1.0, 0.3)],
        [(5, 12, 20, 1.6, 0.5), (9, 18, 18, 1.5, 0.6)],
    ]
    for v in range(6):
        rng = random.Random(1100 + v)
        t = canvas(32, 32)
        for y in range(32):
            for x in range(32):
                n = low(x, y) + rng.uniform(-0.8, 0.8)
                k = -4 if n < -0.8 else (4 if n > 0.8 else 0)
                put(t, x, y, (BASE[0] + k, BASE[1] + k, BASE[2] + k // 2, 255))
        for r in ripples[v]:
            ripple(t, *r)
        for _ in range(9):   # loose grains
            x, y = rng.randint(2, 29), rng.randint(2, 29)
            put(t, x, y, rng.choice([(214, 152, 94), (166, 102, 78), (202, 138, 80)]))
        if v in (2, 4):      # a few small pebbles
            for _ in range(3 if v == 2 else 2):
                x, y = rng.randint(5, 25), rng.randint(5, 25)
                for dx, dy, c in ((0, 0, (216, 154, 102)), (1, 0, (198, 130, 84)), (0, 1, (162, 98, 80)),
                                  (1, 1, (154, 92, 82))):
                    put(t, x + dx, y + dy, c)
        if v == 4:           # a bleached twig
            for dx, dy in ((0, 0), (1, 0), (2, -1), (3, -1), (4, -2), (2, 0), (3, 1)):
                put(t, 7 + dx, 23 + dy, (214, 164, 114))
                blend(t, 7 + dx, 24 + dy, (120, 70, 90), 0.35)
        sheet.paste(t, (v * 32, 0))
    return sheet


# ---------------------------------------------------------------- hollows and dry lakebeds
def blob(rng, rx, ry):
    h = [(k, rng.uniform(0.05, 0.09) if k < 4 else rng.uniform(0.02, 0.045), rng.uniform(0, 6.3)) for k in (2, 3, 5, 8)]

    def radius(x, y):
        a = math.atan2((y - 48) / ry, (x - 64) / rx)
        wob = 1 + sum(amp * math.sin(k * a + p) for k, amp, p in h)
        return math.hypot((x - 64) / rx, (y - 48) / ry) / wob
    return radius


def dune_hollow():
    """A shallow bowl: the up-light wall is in violet shade, the far wall catches the sun."""
    rng = random.Random(1201)
    im = canvas(128, 96)
    radius = blob(rng, 49, 33)
    for y in range(96):
        for x in range(128):
            r = radius(x, y)
            if r >= 1.14:
                continue
            # second circle shifted down-right: what is outside it but inside the bowl is the shaded crescent
            s = radius(x - 9, y - 8)
            lit = radius(x + 9, y + 8)
            j = rng.uniform(-0.018, 0.018) + ((x + y) % 2) * 0.03 - 0.015
            a = 255
            if r + j < 0.9:
                if s + j > 0.98:
                    c = (132, 76, 98)
                elif s + j > 0.82:
                    c = (150, 90, 92)
                elif s + j > 0.68:
                    c = (168, 106, 82)
                elif lit + j > 0.95:
                    c = (234, 176, 108)
                elif lit + j > 0.78:
                    c = (214, 150, 92)
                else:
                    c = (180, 118, 76)
            else:   # the rim crest, then a soft apron
                warm = (x - 64) / 49.0 + (y - 48) / 33.0
                c = (232, 174, 108) if warm < -0.2 else (206, 142, 88) if warm < 0.5 else (176, 112, 82)
                a = int(255 * max(0.0, min(1.0, (1.14 - r - j) / 0.2)))
            put(im, x, y, c + (a,))
    # wind ripples lying across the floor of the bowl
    for x0, y0, n in ((50, 44, 24), (46, 51, 33), (55, 58, 30), (68, 65, 20)):
        for i in range(n):
            x, y = x0 + i, y0 + int(round(math.sin(i / n * 4.0 + 0.4) * 2))
            k = min(1.0, min(i, n - 1 - i) / 4.0 + 0.25)
            blend(im, x, y, (238, 184, 116), 0.65 * k)
            blend(im, x + 1, y + 1, (122, 70, 94), 0.55 * k)
    return im


def cracked(im, rng, radius, limit, spacing):
    """Polygonal mud plates inside radius < limit (jittered Voronoi), each with a lit upper lip."""
    seeds = []
    for gy in range(0, 96, spacing):
        for gx in range(-spacing, 128 + spacing, spacing):
            seeds.append((gx + (gy // spacing % 2) * spacing // 2 + rng.randint(-3, 3), gy + rng.randint(-3, 3),
                          rng.choice([(206, 154, 112), (198, 146, 108), (214, 164, 118)])))
    cell = {}
    for y in range(96):
        for x in range(128):
            if radius(x, y) < limit:
                cell[(x, y)] = min(range(len(seeds)), key=lambda i: math.hypot(x - seeds[i][0], (y - seeds[i][1]) * 1.3))
    crack = {p for p, i in cell.items()
             if any(cell.get((p[0] + dx, p[1] + dy), i) != i for dx, dy in ((1, 0), (0, 1)))}
    for (x, y), i in cell.items():
        c = seeds[i][2]
        if (x, y) in crack:
            c = (112, 64, 92)
        elif (x, y - 1) in crack or (x - 1, y) in crack:
            c = (236, 194, 144)
        elif (x, y + 1) in crack or (x + 1, y) in crack:
            c = (172, 114, 100)
        put(im, x, y, c + (255,))


def dry_lake(f):
    rng = random.Random(1202 + f)
    im = canvas(128, 96)
    rx, ry = (47, 33) if f == 0 else (50, 31)
    radius = blob(rng, rx, ry)
    for y in range(96):
        for x in range(128):
            r = radius(x, y) + rng.uniform(-0.02, 0.02)
            if r < 1.14:
                a = int(255 * max(0.0, min(1.0, (1.14 - r) / 0.24)))
                c = (216, 170, 128) if r < 0.96 else (210, 150, 100)
                put(im, x, y, c + (a,))
    if f == 0:
        cracked(im, rng, radius, 0.88, 15)
    else:   # smaller bed with a pale salt crust, banked by a crescent of dune shade
        for y in range(96):
            for x in range(128):
                r, s = radius(x, y), radius(x - 10, y - 8)
                if r < 1.0 and s > 0.8:
                    blend(im, x, y, (132, 74, 100) if s + ((x + y) % 2) * 0.04 > 0.97 else (164, 102, 90),
                          min(1.0, (1.0 - r) / 0.12))
        cracked(im, rng, lambda x, y: max(radius(x - 5, y - 4) * 1.18, radius(x, y)), 0.86, 13)
    for _ in range(60 if f else 22):   # salt flecks
        x, y = rng.randint(28, 100), rng.randint(26, 70)
        if radius(x, y) < 0.7:
            put(im, x, y, (252, 232, 216))
            if rng.random() < 0.5:
                put(im, x + 1, y, (244, 206, 200))
    return im


def pools():
    sheet = canvas(384, 96)
    for f, im in enumerate((dune_hollow(), dry_lake(0), dry_lake(1))):
        sheet.paste(im, (f * 128, 0))
    return sheet


# ---------------------------------------------------------------- props
def strata(im, m, rng, bands, tilt=0.0, wave=1.0, seed_phase=0.0):
    """Recolour a rock mask with sedimentary layers: each band shifts the ramp up or down."""
    for x, y in sorted(m):
        yy = y + x * tilt + math.sin(x / 5.0 + seed_phase) * wave
        for top, bottom, shift in bands:
            if top <= yy < bottom:
                c = im.getpixel((x, y))
                if c in ROCK:
                    put(im, x, y, ROCK[max(0, min(len(ROCK) - 1, ROCK.index(c) + shift))])


def prop_boulder():
    rng = random.Random(1301)
    im = canvas(32, 48)
    m = mask(32, 48, polys=[[(5, 43), (7, 38), (2, 36), (2, 31), (6, 28), (8, 23), (15, 20), (22, 22), (24, 27),
                             (30, 29), (29, 34), (25, 36), (28, 43)]])
    paint(im, m, ROCK, rng, grain=0.1, form=0.65, bias=0.03)
    strata(im, m, rng, ((26, 27.4, -1), (27.4, 28.4, 1), (33, 34.4, -1), (39, 44, -1)), tilt=0.06)
    for x, y in ((9, 24), (10, 23), (11, 23), (12, 22), (13, 22), (14, 21), (4, 31), (5, 30), (6, 30), (7, 30)):
        put(im, x, y, ROCK[5])
    for x, y in ((18, 25), (19, 26), (19, 27), (20, 28), (20, 29), (21, 30), (7, 37), (8, 37), (9, 37), (10, 38),
                 (11, 38), (24, 37), (23, 37), (22, 38)):
        put(im, x, y, ROCK[0])
    sand_drift(im, rng, 16, 43, 12, 2)
    ground_shadow(im, 18, 43, 13, 4)
    return im


def cube(im, x, y, w, h, d, ramp):
    """A salt block seen from above-front: top face d tall, front face h tall, shaded right side."""
    top = mask(32, 48, polys=[[(x, y), (x + d, y - d), (x + w + d, y - d), (x + w, y)]])
    front = mask(32, 48, polys=[[(x, y), (x + w, y), (x + w, y + h), (x, y + h)]])
    side = mask(32, 48, polys=[[(x + w, y), (x + w + d, y - d), (x + w + d, y + h - d), (x + w, y + h)]])
    for m, c in ((side, ramp[1]), (front, ramp[2]), (top, ramp[3])):
        for p in m:
            put(im, p[0], p[1], c)
    for i in range(w + 1):
        put(im, x + i, y, ramp[4])
    for j in range(1, h):
        put(im, x + 1, y + j, ramp[3])
    put(im, x + 2, y + 2, ramp[4])
    outline_of(im, top | front | side)


def prop_salt():
    rng = random.Random(1302)
    im = canvas(32, 48)
    rock = mask(32, 48, polys=[[(2, 42), (5, 37), (12, 36), (20, 37), (27, 36), (30, 41), (24, 44), (8, 44)]])
    paint(im, rock, ROCK[:4], rng, grain=0.25)
    cube(im, 10, 22, 9, 17, 4, SALT)
    cube(im, 3, 30, 6, 10, 3, SALT)
    cube(im, 20, 29, 6, 10, 3, SALT)
    cube(im, 8, 37, 5, 5, 2, SALT)
    cube(im, 17, 36, 6, 6, 2, SALT)
    for x, y in ((6, 20), (26, 18), (22, 13)):
        for dx, dy, c in ((0, 0, SALT[4]), (-1, 0, SALT[2]), (1, 0, SALT[2]), (0, -1, SALT[2]), (0, 1, SALT[2])):
            put(im, x + dx, y + dy, c)
    ground_shadow(im, 17, 43, 15, 4)
    return im


def shard(im, pts_left, pts_right, ramp):
    left = mask(32, 48, polys=[pts_left])
    right = mask(32, 48, polys=[pts_right])
    whole = left | right
    top = min(p[1] for p in whole)
    bot = max(p[1] for p in whole)
    for x, y in whole:
        t = (y - top) / max(1, bot - top)
        i = 3 if (x, y) in left else 1
        if t > 0.7:
            i -= 1
        elif t < 0.25:
            i += 1
        put(im, x, y, ramp[i])
    for x, y in left & right:
        put(im, x, y, ramp[4])
    outline_of(im, whole, (92, 48, 40, 255))


def prop_glass():
    rng = random.Random(1303)
    im = canvas(32, 48)
    # thin, broken blades of fused sand: slanted tips, unlike the blunt salt blocks
    shard(im, [(5, 40), (3, 24), (9, 40)], [(9, 40), (3, 24), (10, 29), (13, 40)], GLASS)
    shard(im, [(20, 40), (28, 19), (24, 40)], [(24, 40), (28, 19), (29, 29), (27, 40)], GLASS)
    shard(im, [(11, 41), (13, 17), (20, 8), (16, 41)], [(16, 41), (20, 8), (21, 24), (20, 41)], GLASS)
    shard(im, [(7, 43), (8, 33), (11, 43)], [(11, 43), (8, 33), (15, 38), (14, 43)], GLASS)
    shard(im, [(18, 43), (23, 32), (21, 43)], [(21, 43), (23, 32), (26, 43)], GLASS)
    for x, y in ((14, 22), (14, 23), (14, 24), (15, 19), (15, 20), (5, 29), (26, 25), (26, 26)):
        put(im, x, y, GLASS[4])
    sand_drift(im, rng, 16, 43, 13, 2)
    for x, y in ((9, 15), (25, 11)):
        for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1), (0, -2), (0, 2)):
            put(im, x + dx, y + dy, GLASS[4] if abs(dx) + abs(dy) < 2 else GLASS[3])
    ground_shadow(im, 17, 43, 14, 4)
    return im


def prop_iron():
    rng = random.Random(1304)
    im = canvas(32, 48)
    sand_drift(im, rng, 16, 40, 15, 5)           # the little crater it punched
    for x, y in mask(32, 48, ellipses=[(5, 36, 27, 44)]):
        put(im, x, y, SAND[1])
    m = mask(32, 48, polys=[[(6, 38), (4, 31), (8, 27), (9, 22), (16, 20), (19, 23), (25, 24), (28, 31), (26, 39),
                             (20, 42), (11, 42)]])
    paint(im, m, IRON[:5], rng, grain=0.18, form=0.55, bias=0.03)
    for cx, cy, w in ((11, 28, 4), (19, 27, 3), (15, 34, 5), (23, 33, 3), (9, 36, 3)):   # thumbprint hollows
        for i in range(w):
            put(im, cx + i, cy, IRON[0])
            put(im, cx + i, cy + 1, IRON[1])
            put(im, cx + i, cy + 2, IRON[4])
        put(im, cx - 1, cy + 1, IRON[0])
        put(im, cx + w, cy + 1, IRON[3])
    for x, y in ((10, 23), (11, 23), (12, 22), (13, 22), (9, 25), (6, 31), (17, 22), (22, 26)):
        put(im, x, y, IRON[5])
    for x, y in ((14, 26), (24, 30), (12, 38)):   # bare metal sparkle
        put(im, x, y, (255, 255, 255, 255))
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            put(im, x + dx, y + dy, IRON[5])
    for x in range(7, 26):                       # sand banked over its foot
        y = 41 + int(round(math.sin(x / 3.0) * 0.8))
        put(im, x, y, SAND[4] if x < 17 else SAND[3])
        put(im, x, y + 1, SAND[3] if x < 17 else SAND[2])
    ground_shadow(im, 17, 42, 15, 5)
    return im


def prop_hoodoo():
    rng = random.Random(1305)
    im = canvas(32, 48)
    pillar = mask(32, 48, polys=[[(8, 44), (11, 37), (13, 33), (11, 29), (12, 24), (14, 20), (12, 16), (13, 11),
                                  (19, 11), (20, 16), (18, 20), (20, 25), (21, 29), (19, 33), (21, 38), (24, 44)]])
    paint(im, pillar, ROCK, rng, grain=0.08, form=0.7)
    strata(im, pillar, rng, ((14, 16, 1), (22, 24, -1), (27, 29, 1), (33, 35, -1), (39, 41, 1)), wave=0.6)
    cap = mask(32, 48, polys=[[(8, 11), (9, 6), (13, 3), (20, 4), (24, 8), (23, 12), (17, 13), (11, 13)]])
    paint(im, cap, ROCK[:5], rng, grain=0.1, form=0.55, bias=0.02)
    for x in range(11, 17):
        put(im, x, 5 if x > 12 else 6, ROCK[5])
    for x, y in pillar - cap:                    # shade under the capstone
        if y in (14, 15):
            put(im, x, y, ROCK[0] if y == 14 else ROCK[1])
    for x, y in ((16, 25), (16, 26), (17, 27), (15, 36), (15, 37), (16, 38), (16, 39)):
        if (x, y) in pillar:
            put(im, x, y, ROCK[1])
    rubble = mask(32, 48, polys=[[(3, 44), (4, 40), (8, 39), (11, 42), (10, 44)]])
    paint(im, rubble, ROCK[1:], rng, grain=0.2)
    sand_drift(im, rng, 17, 44, 10, 2)
    ground_shadow(im, 19, 43, 12, 4)
    return im


def props():
    sheet = canvas(160, 48)
    for i, fn in enumerate([prop_boulder, prop_salt, prop_glass, prop_iron, prop_hoodoo]):
        sheet.paste(fn(), (i * 32, 0))
    return sheet


# ---------------------------------------------------------------- mesas (base y=62)
def mesa(f):
    rng = random.Random(1401 + f)
    im = canvas(64, 64)
    # (outline of the whole outcrop, [flat top surfaces], x where the shaded flank starts per block)
    if f == 0:
        blocks = [([(5, 58), (7, 34), (9, 19), (12, 12), (20, 9), (38, 10), (45, 14), (47, 24), (50, 40), (52, 58)],
                   [(12, 12), (20, 9), (38, 10), (45, 14), (39, 18), (24, 19), (14, 17)], 37),
                  ([(41, 60), (43, 40), (46, 33), (55, 32), (58, 36), (59, 48), (61, 60)],
                   [(46, 33), (55, 32), (58, 36), (53, 38), (46, 37)], 54)]
    else:
        blocks = [([(24, 56), (27, 30), (29, 14), (33, 8), (46, 7), (53, 11), (55, 28), (58, 44), (60, 58)],
                   [(29, 14), (33, 8), (46, 7), (53, 11), (47, 16), (34, 16)], 47),
                  ([(2, 60), (5, 44), (7, 29), (11, 25), (26, 24), (31, 28), (32, 44), (35, 60)],
                   [(7, 29), (11, 25), (26, 24), (31, 28), (24, 32), (11, 32)], 24)]
    for body, top, shade_x in blocks:
        m = mask(64, 64, polys=[body])
        cap = mask(64, 64, polys=[top]) & m
        jitter = {x: rng.choice([0, 0, 0, 1]) for x in range(64)}
        for x, y in sorted(m):
            yy = y + jitter[x // 3 * 3] + int(round(math.sin(x / 9.0 + f) * 0.8))
            layer = [3, 3, 4, 3, 2, 3, 3, 4, 2, 3, 3, 2][(yy // 4) % 12]
            if yy % 4 == 3:
                layer -= 1
            if x >= shade_x + (y // 5) % 2:
                layer -= 2
            elif (x - 1, y) not in m or (x - 2, y) not in m:
                layer += 1
            put(im, x, y, ROCK[max(0, min(5, layer))])
        low_y = max(p[1] for p in cap)
        for x, y in sorted(cap):                 # sandy flat top
            c = SAND[4] if x < shade_x else SAND[3]
            if (x, y - 1) not in cap:
                c = SAND[5]
            elif rng.random() < 0.08:
                c = SAND[3] if x < shade_x else SAND[2]
            put(im, x, y, c)
        for x, y in sorted(m - cap):             # the overhanging lip and its shadow
            if (x, y - 1) in cap:
                put(im, x, y, ROCK[5] if x < shade_x else ROCK[3])
            elif (x, y - 2) in cap or (x, y - 3) in cap:
                put(im, x, y, ROCK[1] if x < shade_x else ROCK[0])
        # erosion gullies running down the face
        xs = sorted(p[0] for p in m)
        for gx in range(xs[0] + 6, xs[-1] - 3, 8):
            x = gx + rng.randint(-2, 2)
            y0 = low_y - 2 + rng.randint(0, 6)
            for y in range(y0, y0 + rng.randint(14, 34)):
                if rng.random() < 0.18:
                    x += rng.choice([-1, 1])
                if (x, y) in m and (x, y) not in cap:
                    put(im, x, y, ROCK[1] if x < shade_x else ROCK[0])
                    if (x + 1, y) in m and x < shade_x:
                        put(im, x + 1, y, ROCK[4])
        outline_of(im, m)
    # talus
    spots = [(8, 58, 5), (18, 60, 3), (33, 59, 4), (50, 60, 3)] if f == 0 else [(9, 59, 4), (31, 59, 5), (45, 58, 4), (56, 60, 3)]
    for cx, cy, s in spots:
        r = mask(64, 64, polys=[[(cx - s, cy + 2), (cx - s + 1, cy - s // 2), (cx, cy - s + 1), (cx + s - 1, cy - s // 2),
                                 (cx + s, cy + 2)]])
        paint(im, r, ROCK[1:], rng, grain=0.15, bias=0.04)
    for x in range(4, 61):
        y = 61 + int(round(math.sin(x / 4.0 + f * 2) * 0.7))
        if im.getpixel((x, y - 1))[3]:
            put(im, x, y, SAND[3] if x < 36 else SAND[2])
            put(im, x, y + 1, SAND[2] if x < 36 else SAND[1])
    ground_shadow(im, 33, 60, 31, 4)
    return im


def mesas():
    sheet = canvas(128, 64)
    for f in range(2):
        sheet.paste(mesa(f), (f * 64, 0))
    return sheet


# ---------------------------------------------------------------- sand chasm (rows ~6..26)
def rift():
    rng = random.Random(1501)
    im = canvas(32, 32)

    def wave(x, k, p, a):
        return int(round(math.sin(x / 32.0 * math.tau * k + p) * a))

    edges = {}
    for x in range(32):
        top = 7 + wave(x, 1, 0.5, 1) + wave(x, 3, 2.0, 0.7)
        bot = 25 + wave(x, 2, 1.0, 1) + wave(x, 3, 4.0, 0.6)
        edges[x] = (top, bot)
        put(im, x, top - 2, (232, 174, 108, 110))
        put(im, x, top - 1, (248, 206, 136, 255))
        for y in range(top, bot + 1):
            d, e = y - top, bot - y
            ledge = wave(x, 2, 3.0, 1)
            if d == 0:
                c = (150, 74, 62)
            elif d < 4:
                c = (192, 92, 64) if d < 3 else (222, 126, 72)
            elif d < 7 + ledge:
                c = (142, 62, 74)
            elif d < 10 + ledge:
                c = (100, 46, 82) if d > 7 + ledge else (172, 82, 76)
            elif e == 0:
                c = (240, 180, 112)
            elif e == 1:
                c = (136, 66, 70)
            elif e == 2:
                c = (64, 30, 66)
            elif d < 12 + ledge:
                c = (66, 30, 72)
            else:
                c = (30, 14, 46)
            put(im, x, y, c + (255,))
        put(im, x, bot + 1, (222, 160, 100, 255))
        put(im, x, bot + 2, (150, 88, 84, 120))
    for x in (3, 14, 25):        # vertical cracks down the far wall
        top = edges[x][0]
        for d in range(1, rng.randint(7, 10)):
            xx = (x + (1 if d > 4 else 0)) % 32
            put(im, xx, top + d, (84, 36, 70))
            blend(im, (xx + 1) % 32, top + d, (250, 160, 96), 0.2)
    top = edges[19][0]                  # a thin thread of sand pouring over the edge
    for d in range(0, 11):
        blend(im, 19, top + d, (246, 200, 128), 0.85 if d < 6 else 0.55 if d < 9 else 0.3)
    for x, y in ((11, 20), (24, 19), (25, 19), (31, 21), (3, 18)):   # faint ledges far below
        put(im, x, y, (72, 38, 84))
    return im


# ---------------------------------------------------------------- the explorer's last camp (base y=92)
def camp_frame(lit):
    rng = random.Random(1601)
    im = canvas(32, 96)
    # cairn stones bracing the foot of the pole
    pole = mask(32, 96, polys=[[(8, 90), (12, 17), (15, 17), (11, 90)]])
    paint(im, pole, WOOD[1:], rng, grain=0.1, form=0.3, bias=0.04)
    for y in range(24, 86, 11):
        for x in range(6, 18):
            if (x, y) in pole:
                put(im, x, y, WOOD[0])
    # the handkerchief: faded rose cloth, pale border, a few dots, a torn tail
    flag = mask(32, 96, polys=[[(15, 19), (20, 21), (24, 19), (30, 22), (27, 25), (29, 29), (25, 28), (24, 35),
                                (20, 32), (17, 33), (14, 30)]])
    paint(im, flag, CLOTH[1:], rng, grain=0.06, form=0.7, bias=0.08)
    for x, y in flag:
        if (x, y - 2) not in flag and (x, y - 1) in flag:
            put(im, x, y, CLOTH[4])
    for y in range(22, 31):
        if (20, y) in flag:
            put(im, 20, y, CLOTH[1])
            put(im, 21, y, CLOTH[3])
    for x, y in ((17, 25), (24, 24), (18, 29), (23, 29)):
        put(im, x, y, BONE[3])
    # pole cap and tie
    for x, y, c in ((12, 15, BONE[2]), (13, 15, BONE[1]), (12, 16, BONE[1]), (13, 16, BONE[0])):
        put(im, x, y, c)
    outline_of(im, {(12, 15), (13, 15), (12, 16), (13, 16)})
    for x in range(12, 16):
        put(im, x, 20, BONE[2])
    # crossarm with a hanging lantern on the left
    arm = mask(32, 96, polys=[[(2, 46), (14, 43), (14, 45), (2, 48)]])
    paint(im, arm, WOOD[1:], rng, grain=0.1)
    for y in range(49, 54):
        put(im, 5, y, OUT)
    glass_ramp = pal("c4601c", "f4a030", "ffd45a", "fff6c0") if lit else pal("221c38", "352e4c", "4c4660", "8a84a0")
    cap = mask(32, 96, polys=[[(2, 57), (4, 54), (6, 54), (8, 57)]])
    body = mask(32, 96, polys=[[(2, 58), (8, 58), (8, 66), (2, 66)]])
    foot = mask(32, 96, polys=[[(2, 67), (8, 67), (7, 68), (3, 68)]])
    for m, c in ((cap, IRON[3]), (body, glass_ramp[1]), (foot, IRON[2])):
        for x, y in m:
            put(im, x, y, c)
    outline_of(im, cap | body | foot)
    for y in range(58, 67):
        put(im, 2, y, IRON[4])
        put(im, 8, y, IRON[2])
    for x in range(3, 8):
        put(im, x, 57, IRON[2])
    if lit:
        for x, y in ((4, 59), (4, 60), (6, 64), (6, 65), (3, 65)):
            put(im, x, y, glass_ramp[0] if x != 4 else glass_ramp[2])
        for x, y, i in ((5, 60, 2), (4, 61, 2), (5, 61, 3), (6, 61, 2), (4, 62, 3), (5, 62, 3), (6, 62, 2),
                        (4, 63, 2), (5, 63, 3), (6, 63, 2), (5, 64, 2)):
            put(im, x, y, glass_ramp[i])
    else:
        for x, y in ((3, 59), (3, 60), (3, 61), (4, 59)):
            put(im, x, y, glass_ramp[3])
        for y in range(61, 66):
            put(im, 5, y, glass_ramp[0])
    put(im, 3, 55, IRON[5])
    # crate
    top = mask(32, 96, polys=[[(14, 77), (17, 74), (30, 74), (27, 77)]])
    front = mask(32, 96, polys=[[(14, 78), (27, 78), (27, 90), (14, 90)]])
    side = mask(32, 96, polys=[[(28, 77), (30, 75), (30, 87), (28, 90)]])
    for m, c in ((top, WOOD[4]), (front, WOOD[3]), (side, WOOD[1])):
        for x, y in m:
            put(im, x, y, c)
    for x in range(14, 28):
        put(im, x, 77, BONE[2])
        for y in (81, 86):
            put(im, x, y, WOOD[1])
            put(im, x, y + 1, WOOD[4])
    for y in range(78, 91):
        for x, c in ((14, WOOD[4]), (15, WOOD[2]), (26, WOOD[2]), (27, WOOD[1])):
            put(im, x, y, c)
    for i in range(10):
        put(im, 16 + i, 89 - int(i * 1.1), WOOD[2])
    outline_of(im, top | front | side)
    # a rolled blanket on the crate and a tin cup
    roll = mask(32, 96, ellipses=[(18, 69, 29, 75)])
    paint(im, roll, pal("2e3460", "44548a", "6478a8", "92a6c8"), rng, grain=0.08)
    for y in range(69, 76):
        for x in (21, 26):
            if (x, y) in roll:
                put(im, x, y, WOOD[1])
    stones = [(7, 89, 4), (13, 91, 3), (3, 91, 2)]
    for cx, cy, s in stones:
        r = mask(32, 96, ellipses=[(cx - s, cy - s + 1, cx + s, cy + 2)])
        paint(im, r, ROCK[1:], rng, grain=0.12, bias=0.04)
    sand_drift(im, rng, 17, 92, 13, 1)
    if lit:
        for y in range(44, 82):
            for x in range(0, 22):
                r = math.hypot((x - 5) / 16.0, (y - 62) / 18.0)
                if r < 1:
                    if im.getpixel((x, y))[3] == 0:
                        put(im, x, y, (255, 204, 96, int(210 * (1 - r) ** 1.1)))
                    elif not (2 <= x <= 8 and 54 <= y <= 68) and im.getpixel((x, y)) != OUT:
                        blend(im, x, y, (255, 214, 104), 0.7 * (1 - r))
    ground_shadow(im, 18, 91, 13, 4)
    return im


def camp():
    sheet = canvas(64, 96)
    for f in range(2):
        sheet.paste(camp_frame(f == 1), (f * 32, 0))
    return sheet


# ---------------------------------------------------------------- the sandmaw (48x40, ground y=37)
MOUT = (24, 8, 32, 255)


def mound(im, rng, cx, rx, h, base=37):
    pts = [(cx - rx, base)]
    for i in range(1, 12):
        t = i / 12
        pts.append((cx - rx + 2 * rx * t, base - math.sin(math.pi * t) ** 0.9 * h - (i % 2) * 0.7))
    pts.append((cx + rx, base))
    pts.append((cx + rx - 5, base + 1))
    pts.append((cx - rx + 5, base + 1))
    m = mask(48, 40, polys=[pts])
    for x, y in m:
        k = (x - cx) / rx
        c = SAND[4] if k < -0.05 else SAND[3] if k < 0.4 else SAND[1]
        if (x, y - 1) not in m:
            c = SAND[5] if k < 0.3 else SAND[3]
        elif (x, y + 1) not in m:
            c = SAND[2] if k < 0.2 else SAND[0]
        put(im, x, y, c)
    outline_of(im, m, (96, 50, 70, 255))
    return m


def spray(im, pts):
    """Clods and grains of thrown sand: (x, y, size)."""
    for x, y, s in pts:
        cells = [(0, 0, 5)]
        if s > 1:
            cells += [(1, 0, 3), (0, 1, 3), (1, 1, 1)]
        if s > 2:
            cells += [(-1, 1, 4), (2, 1, 2), (1, -1, 4), (-2, 3, 3), (2, 4, 2)]
        for dx, dy, c in cells:
            put(im, x + dx, y + dy, SAND[c])
        put(im, x + 1, y + (2 if s > 1 else 1), (120, 66, 84))


def plume(im, x0, y0, side, reach, rise):
    """A sheet of sand flung up and outward, thick at the root and breaking into grains."""
    for i in range(24):
        t = i / 23
        x = int(round(x0 + side * reach * t))
        y = int(round(y0 - rise * math.sin(t * math.pi * 0.72)))
        thick = 3 if t < 0.4 else 2 if t < 0.7 else 1
        if t > 0.75 and i % 2:
            continue
        for k in range(thick):
            put(im, x, y + k, SAND[5] if k == 0 else SAND[4] if k == 1 and thick > 2 else SAND[2])
        if t < 0.7:
            put(im, x, y + thick, (120, 66, 84))


def rubble(im, cx, rx, base=37):
    """Broken crust round the hole, so the mound reads as churned ground rather than a plinth."""
    for dx, s, up in ((-rx, 2, 0), (-rx + 5, 3, 1), (rx - 8, 2, 0), (rx - 2, 3, 0)):
        x = cx + dx
        cells = {(x + i, base - up - j) for j in range(s) for i in range(-s + j, s - j + 1)}
        outline_of(im, cells, (96, 50, 70, 255))
        for px_, py in cells:
            put(im, px_, py, SAND[5] if px_ < x and py < base - up else SAND[3] if px_ <= x else SAND[2])


def worm_body(im, rng, spine, widths):
    """A tapering segmented trunk through the spine points, ringed with overlapping plates."""
    pts = []
    for (a, wa), (b, wb) in zip(zip(spine, widths), zip(spine[1:], widths[1:])):
        for i in range(8):
            t = i / 8
            pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, wa + (wb - wa) * t))
    pts.append((spine[-1][0], spine[-1][1], widths[-1]))
    m = mask(48, 40, ellipses=[(x - w, y - w * 0.8, x + w, y + w * 0.8) for x, y, w in pts])
    m = {p for p in m if p[1] <= 35}
    paint(im, m, HIDE, rng, grain=0.05, form=0.7, outline=MOUT, bias=0.04)
    travelled = 0.0
    for (ax, ay, _), (bx, by, w) in zip(pts, pts[1:]):
        travelled += math.hypot(bx - ax, by - ay)
        if travelled >= 4.5:
            travelled = 0.0
            for dx in range(-int(w) - 2, int(w) + 3):
                x, y = int(round(bx + dx)), int(round(by + 2.0 * (1 - (dx / (w + 1)) ** 2)))
                if (x, y) in m:
                    put(im, x, y, HIDE[0])
                    if (x, y + 1) in m:
                        put(im, x, y + 1, HIDE[4] if dx < w * 0.2 else HIDE[3])
    return m


def jaw(im, rng, poly, teeth, ramp=HIDE):
    m = mask(48, 40, polys=[poly])
    paint(im, m, ramp[1:], rng, grain=0.05, outline=MOUT, bias=0.1, form=0.6)
    for tri in teeth:
        t = mask(48, 40, polys=[tri])
        for x, y in t:
            put(im, x, y, BONE[3] if (x - 1, y) not in t or (x, y - 1) not in t else BONE[2])
        outline_of(im, t, MOUT)


def sandmaw_frame(f):
    rng = random.Random(1701 + f)
    im = canvas(48, 40)
    if f == 0:      # a travelling mound: fins just breaking the surface, furrow trailing to the left
        for x0, y, n in ((1, 33, 9), (3, 37, 11), (37, 33, 9), (36, 37, 9), (0, 35, 6)):
            for i in range(n):
                put(im, x0 + i, y, SAND[5] if x0 < 24 else SAND[3])
                put(im, x0 + i, y + 1, SAND[1])
        mound(im, rng, 25, 17, 12)
        for x, h, y in ((18, 5, 28), (25, 8, 27), (32, 6, 28)):   # dorsal fins, swept back
            fin = mask(48, 40, polys=[[(x - 2, y), (x - 3, y - h), (x + 3, y)]])
            paint(im, fin, HIDE[1:], rng, grain=0.05, outline=MOUT, bias=0.08)
            put(im, x - 2, y - h + 1, BONE[2])
            for dx in range(-4, 5):
                put(im, x + dx, y + 1, SAND[5] if dx < 1 else SAND[2])
        for x0, y0, n in ((13, 31, 8), (28, 32, 9), (19, 34, 10)):
            for i in range(n):
                put(im, x0 + i, y0 + (1 if i in (0, n - 1) else 0), SAND[1])
        spray(im, [(5, 28, 2), (10, 24, 1), (41, 29, 1), (3, 23, 1)])
    elif f == 1:    # breaching: closed three-plate beak shoving up through the crust
        worm_body(im, rng, [(25, 38), (24, 30), (24, 23)], [10, 8.5, 7.5])
        jaw(im, rng, [(16, 23), (18, 15), (24, 8), (23, 23)], [])
        jaw(im, rng, [(25, 23), (24, 8), (31, 15), (32, 23)], [], HIDE[:4])
        jaw(im, rng, [(21, 24), (24, 8), (28, 24)], [])
        for y in range(10, 22):
            put(im, 23, y, HIDE[4])
        put(im, 24, 7, BONE[3]); put(im, 24, 8, BONE[2])
        for x, y in ((18, 24), (30, 24)):
            put(im, x, y, (255, 196, 70, 255)); put(im, x + 1, y, (200, 96, 40, 255))
        plume(im, 16, 31, -1, 14, 17)
        plume(im, 32, 31, 1, 14, 19)
        mound(im, rng, 24, 18, 8)
        rubble(im, 24, 17)
        for x0, y0, n in ((14, 33, 8), (27, 34, 9)):
            for i in range(n):
                put(im, x0 + i, y0 + (1 if i in (0, n - 1) else 0), SAND[2])
        spray(im, [(8, 24, 3), (39, 22, 3), (5, 16, 2), (12, 14, 2), (36, 12, 2), (43, 15, 1), (14, 6, 1),
                   (34, 4, 1), (3, 29, 1), (44, 27, 2), (11, 19, 1), (37, 18, 1)])
    elif f == 2:    # fully up: three jaw petals flared around a dark throat
        worm_body(im, rng, [(25, 39), (29, 31), (27, 25), (24, 20)], [9, 7.5, 7, 7.5])
        gullet = mask(48, 40, ellipses=[(15, 9, 33, 22)])
        paint(im, gullet, pal("2c0624", "5c0c38", "94204c", "cc4460"), rng, grain=0.04, outline=MOUT, bias=-0.05)
        for x, y in mask(48, 40, ellipses=[(19, 12, 29, 19)]):
            put(im, x, y, (36, 4, 30, 255))
        for x in (17, 21, 25, 29):    # inner ring of small teeth
            put(im, x, 20, BONE[3]); put(im, x + 1, 20, BONE[2]); put(im, x, 19, BONE[2])
        jaw(im, rng, [(18, 12), (21, 3), (24, 0), (28, 3), (31, 12), (24, 9)],
            [[(20, 10), (22, 10), (21, 14)], [(27, 10), (29, 10), (28, 14)]])
        jaw(im, rng, [(18, 11), (9, 9), (3, 13), (6, 20), (11, 24), (19, 22), (14, 16)],
            [[(14, 13), (15, 15), (19, 15)], [(15, 18), (16, 20), (20, 17)], [(10, 11), (13, 11), (13, 7)]])
        jaw(im, rng, [(30, 11), (39, 9), (45, 13), (42, 20), (37, 24), (29, 22), (34, 16)],
            [[(34, 13), (33, 15), (29, 15)], [(33, 18), (32, 20), (28, 17)], [(35, 11), (38, 11), (35, 7)]],
            HIDE[:4])
        for x, y in ((4, 13), (44, 13), (24, 1)):   # hooked tips
            put(im, x, y, BONE[3])
        for x, y in ((18, 25), (29, 25)):
            put(im, x, y, (255, 196, 70, 255)); put(im, x + 1, y, (200, 96, 40, 255)); put(im, x, y - 1, MOUT)
        plume(im, 18, 33, -1, 15, 8)
        plume(im, 33, 33, 1, 13, 9)
        mound(im, rng, 25, 19, 5)
        rubble(im, 25, 17)
        spray(im, [(7, 30, 2), (40, 29, 2), (3, 25, 1), (44, 23, 1), (10, 3, 1), (39, 3, 1)])
    else:           # sinking: head bowed to the right, jaws folding, the crust slumping in
        worm_body(im, rng, [(20, 39), (22, 29), (27, 25), (31, 28)], [8, 7, 6.5, 6])
        jaw(im, rng, [(29, 21), (36, 21), (42, 27), (40, 32), (35, 27), (30, 26)],
            [[(36, 27), (38, 27), (36, 30)]])
        jaw(im, rng, [(28, 29), (32, 31), (36, 32), (41, 34), (33, 36), (28, 34)],
            [[(32, 31), (34, 31), (34, 28)]], HIDE[:4])
        put(im, 41, 31, BONE[3])
        put(im, 29, 23, (255, 196, 70, 255)); put(im, 30, 23, (200, 96, 40, 255))
        mound(im, rng, 24, 21, 7)
        rubble(im, 23, 19)
        for x0, y0, n in ((9, 33, 9), (28, 34, 11), (17, 36, 12)):
            for i in range(n):
                put(im, x0 + i, y0 + (1 if i in (0, n - 1) else 0), SAND[1])
        spray(im, [(8, 26, 2), (44, 25, 1), (12, 19, 1), (40, 19, 1), (4, 31, 1)])
    ground_shadow(im, 25, 37, 20, 2, 80)
    return im


def sandmaw():
    sheet = canvas(192, 40)
    for f in range(4):
        sheet.paste(sandmaw_frame(f), (f * 48, 0))
    return sheet


def main():
    for name, fn in (("sirocco_ground", ground), ("sirocco_pools", pools), ("sirocco_props", props),
                     ("sirocco_mesa", mesas), ("sirocco_rift", rift), ("sirocco_camp", camp), ("sandmaw", sandmaw)):
        fn().save(os.path.join(DEST, name + ".png"))


if __name__ == "__main__":
    main()
