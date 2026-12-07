#!/usr/bin/env python3
"""Verdance Basin art (original, CC0): jungle planet ground, pools, props, giant trees, ruin, river gorge and
the strider mount. Painterly clustered shading, top-left light, 1px dark outlines on props.
Run from repo root:  python3 tools/gen_verdance.py      (deterministic: every sprite has its own seed)
Writes into assets/sprites/:
  jungle_ground.png 192x32 (6 tiles)     jungle_pools.png 384x96 (3 frames)
  jungle_props.png 160x48 (boulder, vines, amber rock, crystals, fern; base y=44)
  jungle_tree.png 128x96 (blossom, hanging vines; base y=92)
  jungle_ruin.png 64x96 (crystal dark, glowing)     jungle_rift.png 32x32 (tiles horizontally)
  strider.png 576x40 (wild stand/run A/run B, tamed stand/run A/run B; faces right, feet y=38, seat ~22,16;
                      then saddled facing down stand/A/B and facing up stand/A/B, centred on x=24)
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(ROOT, "assets", "sprites")
OUT = (12, 24, 24, 255)


def pal(*hexes):
    return [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for h in hexes]


# dark -> light ramps
STONE = pal("2c3440", "45505a", "647078", "8a9490", "b4bcaa")
MOSS = pal("1f4a2a", "2f6a30", "4a8c34", "76ac3c", "aacc52")
LEAF = pal("0c2e2a", "134434", "1d5e38", "2f7c3c", "52a044", "88c456")
FERN = pal("1a5236", "27743c", "3f9a42", "6cc04c", "b0e060")
VINE = pal("3a4418", "5c6a20", "86902c", "b4b23e", "e0d468")
BARK = pal("2a1a1e", "44281f", "633c26", "845632", "a97844")
DARKROCK = pal("141a26", "232c3a", "35414e", "4d5a64", "6c7a7c")
AMBER = pal("8a2c0a", "c4500c", "f0800e", "ffb428", "ffe888")
CRYSTAL = pal("0a5a62", "108e8a", "22c4a4", "6ceec0", "d8fff0")
VIOLET = pal("46206a", "6e329a", "9c50c4", "c880e4", "f0c0fa")
RUIN = pal("333440", "4c4c54", "6c6a68", "928c7e", "bcb49a")


def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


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
        for x, y in m:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in m:
                    put(im, x + dx, y + dy, outline)


def ground_shadow(im, cx, cy, rx, ry, a=90):
    s = canvas(im.width, im.height)
    ImageDraw.Draw(s).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(4, 18, 16, a))
    s.alpha_composite(im)
    im.paste(s)


# ---------------------------------------------------------------- ground
def ground():
    base = (40, 75, 49)
    sheet = canvas(192, 32)
    shared = random.Random(11)
    # periodic low-frequency mottling, identical in every tile so that borders always agree
    lat = [[shared.uniform(-1, 1) for _ in range(4)] for _ in range(4)]

    def low(x, y):
        gx, gy = x / 8.0, y / 8.0
        ix, iy, fx, fy = int(gx), int(gy), gx % 1, gy % 1
        a = lat[iy % 4][ix % 4] * (1 - fx) + lat[iy % 4][(ix + 1) % 4] * fx
        b = lat[(iy + 1) % 4][ix % 4] * (1 - fx) + lat[(iy + 1) % 4][(ix + 1) % 4] * fx
        return a * (1 - fy) + b * fy

    for v in range(6):
        rng = random.Random(100 + v)
        t = canvas(32, 32)
        for y in range(32):
            for x in range(32):
                n = low(x, y) + rng.uniform(-0.9, 0.9)
                k = -5 if n < -0.8 else (5 if n > 0.8 else 0)
                put(t, x, y, (base[0] + k // 2, base[1] + k, base[2] + k // 2, 255))
        # warm loam patch: several uneven lobes, dithered edge, kept off the tile border
        if v in (2, 4):
            lobes = [(rng.randint(9, 23), rng.randint(9, 23), rng.uniform(3.5, 8), rng.uniform(2.5, 5))
                     for _ in range(4)]
            for y in range(2, 30):
                for x in range(2, 30):
                    r = min(math.hypot((x - cx) / rx, (y - cy) / ry) for cx, cy, rx, ry in lobes)
                    r += rng.uniform(-0.35, 0.35)
                    if r < 0.6:
                        blend(t, x, y, rng.choice([(74, 70, 43), (80, 72, 44), (64, 70, 42)]), 0.7)
                    elif r < 1.05 and rng.random() < 0.55:
                        blend(t, x, y, (72, 68, 42), 0.5)
        for _ in range(9):   # moss tufts
            x, y = rng.randint(2, 28), rng.randint(3, 29)
            for dx, dy in ((0, 0), (2, 0), (1, 1)):
                put(t, x + dx, y + dy - 1, (54, 96, 54, 255))
            put(t, x + 1, y + 1, (29, 58, 42, 255))
        for _ in range(5):   # leaf litter
            x, y = rng.randint(2, 27), rng.randint(2, 28)
            c = rng.choice([(92, 90, 44, 255), (104, 74, 42, 255), (66, 106, 52, 255), (84, 66, 44, 255)])
            sl = rng.choice([-1, 1])
            for i in range(3):
                put(t, x + i, y + (i // 2) * sl, c)
            put(t, x + 1, y + 1, (28, 52, 38, 255))
        if v in (1, 3, 5):   # tiny flowers
            petal = (68, 150, 138, 255) if v != 3 else (128, 100, 162, 255)
            for _ in range(2 if v != 5 else 1):
                x, y = rng.randint(4, 26), rng.randint(4, 26)
                for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                    put(t, x + dx, y + dy, petal)
                put(t, x, y, (172, 188, 124, 255))
                put(t, x + 3, y + 2, petal)
        sheet.paste(t, (v * 32, 0))
    return sheet


# ---------------------------------------------------------------- pools
def pools():
    sheet = canvas(384, 96)
    for f in range(3):
        rng = random.Random(200 + f)
        im = canvas(128, 96)
        rx, ry = [(48, 34), (44, 32), (49, 29)][f]
        h = [(k, rng.uniform(0.05, 0.1) if k < 4 else rng.uniform(0.025, 0.05), rng.uniform(0, 6.3)) for k in (2, 3, 5, 8)]

        def radius(x, y):
            a = math.atan2((y - 48) / ry, (x - 64) / rx)
            wob = 1 + sum(amp * math.sin(k * a + p) for k, amp, p in h)
            return math.hypot((x - 64) / rx, (y - 48) / ry) / wob

        water = set()
        for y in range(96):
            for x in range(128):
                r = radius(x, y)
                j = r + rng.uniform(-0.025, 0.025)
                if j < 0.82:
                    water.add((x, y))
                    d = j + (y - 48) / ry * 0.08
                    c = (18, 70, 80) if d < 0.4 else (24, 90, 94) if d < 0.62 else (38, 116, 108)
                    put(im, x, y, c + (255,))
                elif j < 0.96:
                    put(im, x, y, rng.choice([(78, 62, 40), (86, 68, 42), (70, 58, 38)]) + (255,))
                elif j < 1.1:
                    a = int(230 * max(0, (1.1 - j) / 0.14))
                    put(im, x, y, (50, 60, 36, a))
        for x, y in water:   # bank shadow on the top edge, pale lip on the bottom edge
            if (x, y - 1) not in water or (x, y - 2) not in water:
                put(im, x, y, (12, 44, 48, 255))
            elif (x, y + 1) not in water:
                put(im, x, y, (108, 190, 164, 255))
        for _ in range(16):   # reflection dashes
            x, y = rng.randint(30, 98), rng.randint(28, 68)
            n = rng.randint(3, 11)
            c = rng.choice([(66, 150, 140), (84, 172, 156), (140, 214, 190)])
            if all((x + i, y) in water for i in range(-2, n + 2)):
                for i in range(n):
                    put(im, x + i, y, c + (255,))
        placed = []
        for _ in range(200):
            if len(placed) >= 5 - f:
                break
            x, y, s = rng.randint(28, 100), rng.randint(26, 70), rng.randint(5, 7)
            if radius(x, y) > 0.55 or any(math.hypot(x - a, y - b) < 15 for a, b in placed):
                continue
            placed.append((x, y))
            for dx in range(-s, s + 1):
                for dy in range(-s, s + 1):
                    if (dx / s) ** 2 + (dy / (s * 0.6)) ** 2 <= 1:
                        blend(im, x + dx + 1, y + dy + 2, (6, 30, 36), 0.7)
            pad = mask(128, 96, ellipses=[(x - s, y - s * 0.6, x + s, y + s * 0.6)])
            pad -= mask(128, 96, polys=[[(x, y), (x + s + 2, y - 4), (x + s + 2, y + 1)]])
            paint(im, pad, FERN[1:], rng, grain=0.1, outline=(12, 52, 40, 255))
            for i in range(1, s - 1):
                put(im, x - i, y, FERN[4])
            if len(placed) == 1:
                for dx, dy in ((-2, -1), (0, -3), (2, -1), (0, 0), (-1, -2), (1, -2)):
                    put(im, x + dx, y + dy - 1, VIOLET[3])
                put(im, x, y - 2, (255, 232, 140, 255))
        sheet.paste(im, (f * 128, 0))
    return sheet


# ---------------------------------------------------------------- small helpers for plants
def frond(im, rng, x0, y0, ang, length, droop, ramp, wmax=4.0):
    """A feather leaf: curved spine with leaflets on both sides."""
    pts = []
    for i in range(length):
        t = i / (length - 1)
        pts.append((x0 + math.cos(ang) * i, y0 + math.sin(ang) * i + droop * t * t))
    upper, lower = [], []
    for i, (x, y) in enumerate(pts):
        t = i / (length - 1)
        a, b = pts[max(0, i - 1)], pts[min(length - 1, i + 1)]
        tx, ty = b[0] - a[0], b[1] - a[1]
        n = math.hypot(tx, ty) or 1
        nx, ny = -ty / n, tx / n
        w = wmax * math.sin(math.pi * min(0.96, t * 0.85 + 0.12)) * (1.0 if i % 3 else 0.45)
        upper.append((x + nx * w, y + ny * w))
        lower.append((x - nx * w, y - ny * w))
    m = mask(im.width, im.height, polys=[upper + lower[::-1]])
    bias = 0.16 if math.sin(ang) < -0.3 else -0.04
    paint(im, m, ramp, rng, grain=0.12, bias=bias, form=0.65)
    for x, y in pts[:-2]:
        put(im, int(round(x)), int(round(y)), ramp[-1])


def moss_cap(im, rng, m, reach):
    """Moss over the top surfaces of a rock mask, with drips."""
    cap = set()
    cols = {}
    for x, y in m:
        cols[x] = min(y, cols.get(x, 999))
    for x, top in cols.items():
        d = reach + rng.randint(-2, 2) + (3 if rng.random() < 0.15 else 0)
        for y in range(top, top + max(1, d)):
            if (x, y) in m:
                cap.add((x, y))
    paint(im, cap, MOSS, rng, grain=0.35, outline=None, bias=0.04)
    for x, y in cap:
        if (x, y + 1) in m and (x, y + 1) not in cap:
            put(im, x, y + 1, STONE[0])


# ---------------------------------------------------------------- props
def prop_boulder():
    rng = random.Random(301)
    im = canvas(32, 48)
    m = mask(32, 48, polys=[[(3, 40), (4, 31), (9, 24), (17, 22), (25, 26), (29, 34), (28, 42), (21, 44), (8, 44)]])
    paint(im, m, STONE, rng, grain=0.25)
    moss_cap(im, rng, m, 7)
    for x, y in ((19, 35), (20, 36), (20, 37), (21, 38), (11, 38), (10, 39), (10, 40)):
        put(im, x, y, STONE[0])
    for x, y in ((12, 27), (18, 26), (23, 30)):
        put(im, x, y, (180, 240, 220, 255))
    ground_shadow(im, 16, 43, 15, 4)
    return im


def prop_vines():
    rng = random.Random(302)
    im = canvas(32, 48)
    # a heap of thick coiled stems, olive-yellow so that it reads as fibre against the green floor
    paint(im, mask(32, 48, ellipses=[(5, 30, 27, 44)]), VINE[:3], rng, grain=0.4)
    coils = [(4, 32, 22, 44), (11, 30, 29, 42), (7, 25, 24, 39), (10, 34, 25, 45)]
    for box in coils:
        ring = mask(32, 48, ellipses=[box])
        ring -= mask(32, 48, ellipses=[(box[0] + 3, box[1] + 3, box[2] - 3, box[3] - 3)])
        paint(im, ring, VINE[1:], rng, grain=0.15, bias=0.05)
    for pts in ([(14, 29), (11, 21), (7, 19), (5, 22), (7, 24)], [(19, 29), (22, 20), (26, 19), (28, 23)]):
        paint(im, mask(32, 48, lines=[(pts, 2)]), VINE[2:], rng, grain=0.1)
    for x, y in ((13, 22), (24, 28), (6, 35), (23, 40), (17, 25)):
        paint(im, mask(32, 48, polys=[[(x - 3, y), (x, y - 3), (x + 3, y - 1), (x, y + 2)]]), FERN[1:], rng, grain=0.1)
    ground_shadow(im, 16, 43, 14, 4)
    return im


def crystal_shard(im, base_x, base_y, tip_x, tip_y, w, ramp):
    dx, dy = tip_x - base_x, tip_y - base_y
    n = math.hypot(dx, dy)
    nx, ny = -dy / n * w, dx / n * w
    if nx > 0:
        nx, ny = -nx, -ny     # (nx, ny) is the left (lit) side
    sx, sy = base_x + dx * 0.72, base_y + dy * 0.72
    left = [(base_x + nx, base_y + ny), (sx + nx, sy + ny), (tip_x, tip_y), (base_x, base_y)]
    right = [(base_x, base_y), (tip_x, tip_y), (sx - nx, sy - ny), (base_x - nx, base_y - ny)]
    whole = mask(im.width, im.height, polys=[left, right])
    lit = mask(im.width, im.height, polys=[left])
    for x, y in whole:
        t = max(0.0, min(1.0, (base_y - y) / max(1, base_y - tip_y)))
        i = (2 if (x, y) in lit else 1) + (1 if t > 0.55 else 0) - (1 if t < 0.2 else 0)
        put(im, x, y, ramp[i])
    for k in range(2, int(n * 0.8)):
        put(im, int(round(base_x + dx * k / n)), int(round(base_y + dy * k / n)), ramp[3])
    put(im, int(tip_x), int(tip_y) + 2, ramp[4])
    put(im, int(tip_x), int(tip_y) + 3, ramp[4])
    for x, y in whole:
        for ex, ey in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + ex, y + ey) not in whole:
                put(im, x + ex, y + ey, OUT)


def prop_amber():
    rng = random.Random(303)
    im = canvas(32, 48)
    m = mask(32, 48, polys=[[(3, 41), (5, 30), (11, 23), (16, 26), (22, 22), (28, 31), (29, 42), (22, 44), (8, 44)]])
    paint(im, m, DARKROCK, rng, grain=0.3, bias=0.06)
    for poly in ([(8, 30), (12, 26), (15, 31), (13, 36), (8, 35)], [(19, 27), (23, 25), (26, 31), (22, 34), (18, 32)],
                 [(14, 38), (18, 36), (21, 40), (18, 43), (14, 42)]):
        a = mask(32, 48, polys=[poly])
        paint(im, a, AMBER[1:], rng, grain=0.15, outline=AMBER[0], bias=0.08)
        x, y = min(a, key=lambda p: p[0] + p[1])
        put(im, x + 1, y + 1, (255, 252, 214, 255))
    for x, y in list(m):   # warm bounce light around the chunks
        if im.getpixel((x, y)) in DARKROCK and any(
                im.getpixel((min(31, max(0, x + dx)), y + dy)) == AMBER[0] for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2))):
            blend(im, x, y, AMBER[2], 0.4)
    for x, y in ((6, 25), (28, 25), (16, 20)):
        put(im, x, y, AMBER[3])
    ground_shadow(im, 16, 43, 15, 4)
    return im


def prop_crystals():
    rng = random.Random(304)
    im = canvas(32, 48)
    crystal_shard(im, 10, 38, 5, 22, 3.2, CRYSTAL)
    crystal_shard(im, 22, 38, 28, 20, 3.2, CRYSTAL)
    crystal_shard(im, 16, 39, 17, 9, 4.8, CRYSTAL)
    rock = mask(32, 48, polys=[[(3, 42), (5, 36), (11, 34), (16, 38), (22, 35), (28, 37), (29, 42), (23, 44), (8, 44)]])
    paint(im, rock, DARKROCK, rng, grain=0.3, bias=0.05)
    crystal_shard(im, 12, 41, 9, 32, 2.4, CRYSTAL)
    crystal_shard(im, 21, 42, 24, 34, 2.2, CRYSTAL)
    for x, y in ((11, 16), (24, 13), (4, 30)):
        put(im, x, y, CRYSTAL[3])
    ground_shadow(im, 16, 43, 15, 4)
    return im


def prop_fern():
    rng = random.Random(305)
    im = canvas(32, 48)
    trunk = mask(32, 48, polys=[[(13, 44), (14, 20), (18, 20), (20, 44)]])
    paint(im, trunk, BARK[1:], rng, grain=0.2)
    for y in range(24, 43, 4):   # cycad leaf scars
        for i, x in enumerate(range(13, 20)):
            if (x, y + abs(i - 3) // 2) in trunk:
                put(im, x, y + abs(i - 3) // 2, BARK[0])
                if (x, y - 1 + abs(i - 3) // 2) in trunk and i < 4:
                    put(im, x, y - 1 + abs(i - 3) // 2, BARK[4])
    for ang, n, droop in ((-2.75, 14, 10), (-0.4, 14, 10), (3.05, 12, 12), (0.1, 12, 12), (-2.15, 15, 5),
                          (-0.95, 15, 5), (-1.6, 16, 1)):
        frond(im, rng, 16, 20, ang, n, droop, FERN, wmax=3.6)
    paint(im, mask(32, 48, ellipses=[(13, 17, 19, 23)]), AMBER[1:4], rng, grain=0.2)
    for ang in (3.5, -0.4):
        frond(im, rng, 16, 44, ang, 8, 3, FERN, wmax=2.2)
    ground_shadow(im, 16, 44, 12, 3)
    return im


def props():
    sheet = canvas(160, 48)
    for i, fn in enumerate([prop_boulder, prop_vines, prop_amber, prop_crystals, prop_fern]):
        sheet.paste(fn(), (i * 32, 0))
    return sheet


# ---------------------------------------------------------------- giant trees
def leaf_cluster(im, rng, cx, cy, rx, ry, bias):
    pts = []
    for i in range(22):
        a = i / 22 * math.tau
        k = (1.0 if i % 2 else 0.82) * rng.uniform(0.92, 1.08)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    m = mask(im.width, im.height, polys=[pts])
    paint(im, m, LEAF, rng, grain=0.2, bias=bias, form=0.75)
    for _ in range(int(rx * ry / 9)):   # individual leaves catching the light
        x, y = int(rng.gauss(cx - rx * 0.2, rx * 0.4)), int(rng.gauss(cy - ry * 0.3, ry * 0.35))
        if (x, y) in m and (x + 2, y + 1) in m:
            c = LEAF[5] if y < cy - ry * 0.25 else LEAF[4]
            put(im, x, y, c)
            put(im, x + 1, y, c)
            put(im, x + 1, y + 1, LEAF[2])


def tree(f):
    rng = random.Random(401 + f)
    im = canvas(64, 96)
    trunk = mask(64, 96, polys=[
        [(25, 40), (39, 40), (38, 70), (42, 82), (52, 90), (57, 93), (46, 92), (39, 89), (37, 93), (30, 93),
         (28, 88), (21, 92), (7, 93), (13, 89), (22, 81), (26, 70)]])
    limbs = mask(64, 96, lines=[([(29, 52), (18, 40), (12, 32)], 5), ([(36, 50), (46, 38), (52, 30)], 5)])
    paint(im, trunk | limbs, BARK, rng, grain=0.2, form=0.3)
    for x0, y0, y1 in ((29, 48, 80), (34, 44, 72), (32, 70, 90), (36, 76, 88)):
        x = x0
        for y in range(y0, y1):
            if rng.random() < 0.2:
                x += rng.choice([-1, 1])
            if (x, y) in trunk:
                put(im, x, y, BARK[0])
                if (x - 1, y) in trunk:
                    put(im, x - 1, y, BARK[3])
    for x, y in trunk:
        if y > 78 and rng.random() < 0.28 and x < 32:
            put(im, x, y, rng.choice(MOSS[1:4]))
    # layered canopy, back to front
    for cx, cy, rx, ry, b in ((32, 20, 20, 16, -0.12), (15, 31, 14, 11, -0.14), (49, 30, 14, 11, -0.2),
                              (32, 38, 17, 10, -0.2), (31, 14, 17, 12, 0.08), (17, 25, 14, 10, 0.04),
                              (46, 22, 15, 11, -0.04), (14, 40, 12, 8, -0.06), (50, 41, 12, 8, -0.12),
                              (29, 31, 16, 10, 0.0)):
        leaf_cluster(im, rng, cx, cy, rx, ry, b)
    if f == 0:   # violet blossoms
        spots = []
        for _ in range(500):
            x, y = rng.randint(6, 57), rng.randint(5, 44)
            if len(spots) < 17 and im.getpixel((x, y)) in LEAF and all(math.hypot(x - a, y - b) > 8 for a, b in spots):
                spots.append((x, y))
        for x, y in spots:
            for _ in range(rng.randint(4, 7)):
                fx, fy = x + rng.randint(-4, 3), y + rng.randint(-2, 3)
                c = rng.choice([VIOLET[2], VIOLET[3], VIOLET[3]])
                for dx, dy, col in ((0, 0, c), (1, 0, c), (0, 1, VIOLET[1]), (1, 1, VIOLET[1]), (0, -1, VIOLET[4])):
                    put(im, fx + dx, fy + dy, col)
            put(im, x, y, (255, 224, 130, 255))
        for x, y in ((11, 53), (55, 52), (20, 58), (47, 90), (13, 86)):
            put(im, x, y, VIOLET[3])
            put(im, x + 1, y, VIOLET[2])
    else:        # hanging vines with leaf pairs
        for x, y0, n in ((7, 38, 30), (13, 44, 20), (21, 42, 14), (44, 42, 22), (51, 44, 34), (57, 38, 18), (38, 44, 10)):
            px = x
            for i in range(n):
                px = x + int(round(math.sin(i / 4.0 + x) * 1.2))
                put(im, px, y0 + i, VINE[2])
                put(im, px + 1, y0 + i, OUT)
                if i % 5 == 2:
                    side = -1 if (i // 5) % 2 else 1
                    for dx, dy, c in ((1, 0, FERN[3]), (2, 0, FERN[3]), (2, 1, FERN[1]), (1, 1, FERN[2])):
                        put(im, px + dx * side, y0 + i + dy, c)
            put(im, px, y0 + n, CRYSTAL[3])
            put(im, px, y0 + n + 1, CRYSTAL[2])
    ground_shadow(im, 32, 91, 27, 4, 80)
    return im


def trees():
    sheet = canvas(128, 96)
    for f in range(2):
        sheet.paste(tree(f), (f * 64, 0))
    return sheet


# ---------------------------------------------------------------- ruin obelisk
def ruin_frame(lit):
    rng = random.Random(501)
    im = canvas(32, 96)
    plinth = mask(32, 96, polys=[[(3, 85), (28, 85), (29, 92), (2, 92)]])
    step = mask(32, 96, polys=[[(6, 79), (25, 79), (26, 85), (5, 85)]])
    shaft = mask(32, 96, polys=[[(9, 79), (11, 26), (14, 22), (15, 27), (18, 25), (21, 27), (23, 79)]])
    for m in (plinth, step, shaft):
        paint(im, m, RUIN, rng, grain=0.18, form=0.4)
    for y in (39, 54, 68):   # block seams
        for x in range(9, 24):
            if (x, y) in shaft:
                put(im, x, y, RUIN[0])
                blend(im, x, y + 1, RUIN[4], 0.45)
    glyph = CRYSTAL[3] if lit else RUIN[0]
    for ox, oy, pts in ((16, 44, "x.x.x.x.x"), (16, 59, ".x.x.x.x."), (16, 72, "xxx...xxx")):
        for i, c in enumerate(pts):
            if c == "x":
                put(im, ox - 1 + i % 3, oy + i // 3 * 2, glyph)
    # the crystal floats above the broken tip
    ramp = CRYSTAL if lit else pal("141c2c", "222e44", "33445c", "4a5e74", "8498a8")
    crystal_shard(im, 16, 19, 16, 4, 4.5, ramp)
    for y in range(19, 24):
        for x in range(16 - (23 - y), 17 + (23 - y)):
            put(im, x, y, ramp[2] if x < 16 else ramp[1])
        put(im, 15 - (23 - y), y, OUT)
        put(im, 17 + (23 - y), y, OUT)
    # creeping vines and leaves
    for pts in ([(7, 85), (11, 76), (10, 66), (13, 57), (19, 52), (21, 44)], [(25, 86), (22, 76), (23, 68)],
                [(20, 28), (21, 34), (18, 37)]):
        paint(im, mask(32, 96, lines=[(pts, 2)]), MOSS[1:4], rng, grain=0.15)
    for x, y in ((9, 74), (12, 70), (10, 62), (14, 55), (21, 47), (19, 51), (23, 71), (21, 31), (8, 83), (11, 80),
                 (25, 83)):
        paint(im, mask(32, 96, polys=[[(x - 3, y), (x - 1, y - 3), (x + 2, y - 1), (x, y + 2)]]), FERN[1:], rng, grain=0.15)
    moss_cap(im, rng, plinth - step - shaft, 3)
    if lit:
        glow = canvas(32, 96)
        for y in range(0, 34):
            for x in range(32):
                r = math.hypot((x - 16) / 13.0, (y - 13) / 14.0)
                if r < 1:
                    glow.putpixel((x, y), (110, 255, 214, int(150 * (1 - r))))
        for x in range(32):
            for y in range(34):
                if im.getpixel((x, y))[3] == 0:
                    im.putpixel((x, y), glow.getpixel((x, y)))
        for x, y in ((14, 11), (14, 12), (15, 10), (14, 13)):
            put(im, x, y, (255, 255, 255, 255))
        for x, y in ((6, 7), (26, 15), (8, 21), (24, 3)):
            put(im, x, y, CRYSTAL[4])
    ground_shadow(im, 16, 91, 15, 4)
    return im


def ruin():
    sheet = canvas(64, 96)
    for f in range(2):
        sheet.paste(ruin_frame(f == 1), (f * 32, 0))
    return sheet


# ---------------------------------------------------------------- river gorge (rows match moon_rift: ~6..26)
def rift():
    rng = random.Random(601)
    im = canvas(32, 32)

    def wave(x, k, p, a):
        return int(round(math.sin(x / 32.0 * math.tau * k + p) * a))

    for x in range(32):
        top = 7 + wave(x, 1, 0.5, 1) + wave(x, 3, 2.0, 0.7)
        bot = 25 + wave(x, 2, 1.0, 1) + wave(x, 3, 4.0, 0.6)
        put(im, x, top - 1, (62, 108, 54, 170))
        for y in range(top, bot + 1):
            d = y - top
            e = bot - y
            if d < 2:
                c = (118, 90, 52) if d == 0 else (90, 66, 42)
            elif d < 5:
                c = (62, 44, 34) if d < 4 else (36, 28, 30)
            elif e < 1:
                c = (92, 70, 42)
            elif e < 3:
                c = (146, 116, 66) if e == 2 else (122, 94, 54)
            elif d < 7:
                c = (8, 28, 40)
            elif e < 5:
                c = (30, 104, 108) if e == 3 else (20, 78, 90)
            else:
                c = (13, 50, 66)
            put(im, x, y, c + (255,))
        put(im, x, bot + 1, (40, 54, 32, 180))
    for _ in range(14):   # earth texture, wraps horizontally
        x = rng.randrange(32)
        y = rng.choice([9, 10, 11, 23])
        blend(im, x, y, (170, 134, 84), 0.45)
        blend(im, (x + 1) % 32, y + 1, (20, 14, 18), 0.5)
    for x0, y, n, c in ((3, 16, 5, (70, 160, 160)), (19, 18, 7, (54, 134, 142)), (29, 15, 4, (120, 204, 194)),
                        (11, 20, 3, (140, 220, 204))):
        for i in range(n):
            put(im, (x0 + i) % 32, y, c + (255,))
    for x in (6, 22, 23):
        y = next(y for y in range(32) if im.getpixel((x, y))[3] == 255)
        put(im, x, y, MOSS[3])
        put(im, x, y + 1, MOSS[2])
        put(im, x, y + 2, MOSS[1])
    return im


# ---------------------------------------------------------------- strider mount
TEAL = pal("0e5a68", "148488", "20aca0", "48d4b4", "9cf4d0")
CREAM = pal("b09468", "d8c08a", "f4e2ae", "fff4d2")
CORAL = pal("a82c34", "e0503c", "ff7c48", "ffb468")
LEATHER = pal("5a121c", "8e1e26", "c0302c", "e8584a")
CLAW = (244, 226, 180, 255)
SOUT = (8, 26, 36, 255)

# per pose: body bob, near leg (hip, knee, ankle, foot), far leg, tail tip lift
POSES = [
    (0, [(22, 27), (26, 31), (22, 34), (24, 37)], [(18, 27), (21, 31), (17, 34), (19, 37)], 0),
    (-1, [(22, 26), (28, 29), (28, 33), (33, 36)], [(18, 26), (17, 31), (11, 32), (9, 35)], -2),
    (-2, [(21, 25), (21, 31), (15, 31), (13, 34)], [(19, 25), (26, 27), (27, 32), (31, 34)], 1),
]


def leg(im, rng, pts, ramp):
    hip, knee, ankle, foot = pts
    m = mask(48, 40, ellipses=[(hip[0] - 4, hip[1] - 4, hip[0] + 3, hip[1] + 3)],
             polys=[[(hip[0] - 3, hip[1]), (hip[0] + 3, hip[1] - 1), (knee[0] + 1, knee[1]), (knee[0] - 2, knee[1] + 1)]],
             lines=[([knee, ankle], 3), ([ankle, foot], 3)])
    fx, fy = foot
    m |= mask(48, 40, polys=[[(fx - 1, fy - 1), (fx + 2, fy - 1), (fx + 4, fy + 1), (fx - 1, fy + 1)]])
    paint(im, m, ramp, rng, grain=0.08, outline=SOUT)
    put(im, fx + 4, fy + 1, CLAW)
    put(im, fx + 2, fy + 1, CLAW)


def strider_frame(pose, tamed):
    rng = random.Random(701)
    im = canvas(48, 40)
    bob, near, far, lift = POSES[pose]
    b = bob

    def s(pts):
        return [(x, y + b) for x, y in pts]

    leg(im, rng, far, TEAL[0:3])
    # tail plume (behind the body)
    for dx, dy, c in ((0, 0, CORAL[1]), (1, 3, CORAL[2])):
        paint(im, mask(48, 40, polys=[s([(10, 18 + dy // 2), (0 + dx, 12 + lift + dy * 3), (7, 23 + dy // 2)])]),
              [CORAL[0], c, CORAL[3]], rng, grain=0.05, outline=SOUT)
    body = mask(48, 40, ellipses=[(12, 16 + b, 32, 30 + b)],
                polys=[s([(16, 18), (9, 18), (2, 17 + lift), (1, 19 + lift), (8, 24), (18, 28)]),
                       s([(26, 19), (31, 13), (33, 7), (39, 6), (38, 15), (33, 25), (27, 27)])])
    head = mask(48, 40, ellipses=[(32, 4 + b, 43, 15 + b)],
                polys=[s([(39, 7), (45, 9), (46, 12), (44, 13), (38, 14)])])
    torso = body | head
    paint(im, torso, TEAL[1:], rng, grain=0.1, outline=SOUT, form=0.7)
    belly = mask(48, 40, polys=[s([(16, 28), (22, 26), (28, 23), (32, 18), (35, 13), (39, 14), (37, 19), (33, 26),
                                   (27, 30), (20, 30)])]) & torso
    paint(im, belly, CREAM, rng, grain=0.08, outline=None)
    for x, y in ((6, 20), (10, 21), (13, 20)):   # tail bands
        for i in range(3):
            if (x + i // 2, y + b + i - 1) in torso:
                put(im, x + i // 2, y + b + i - 1, TEAL[0])
    # crest: three swept-back feathers
    for tip, root in (((27, 2), (34, 7)), ((29, 0), (36, 6)), ((34, 0), (39, 6))):
        crest = mask(48, 40, polys=[s([(root[0] - 1, root[1] + 2), (tip[0], tip[1] + 2 - min(0, b)),
                                       (root[0] + 2, root[1] - 1)])])
        paint(im, crest, CORAL[1:], rng, grain=0.05, outline=SOUT)
    for x, y in ((29, 17), (28, 19), (31, 14)):   # neck ruff
        put(im, x, y + b, CORAL[2])
        put(im, x - 1, y + b + 1, CORAL[1])
    # wing-like feathered forearm
    wing = mask(48, 40, polys=[s([(29, 21), (31, 25), (27, 26), (21, 27), (23, 24), (19, 24), (23, 21)])])
    paint(im, wing, TEAL[0:4], rng, grain=0.08, outline=SOUT, bias=0.1)
    for x, y in ((20, 24), (22, 26), (23, 26)):
        put(im, x, y + b, CORAL[2])
    # big eye
    for y, row in enumerate([".oo.", "owwo", "owko", "owko", ".oo."]):
        for x, c in enumerate(row):
            if c != ".":
                put(im, 37 + x, 7 + y + b, {"o": SOUT, "w": (255, 255, 255, 255), "k": (24, 20, 40, 255)}[c])
    put(im, 39, 9 + b, (255, 255, 255, 255))
    put(im, 44, 10 + b, SOUT)                 # nostril
    for x in range(41, 46):                   # mouth line
        put(im, x, 12 + b, SOUT)
    leg(im, rng, near, TEAL[1:4])
    if tamed:
        blanket = mask(48, 40, polys=[s([(17, 17), (27, 17), (26, 22), (18, 22)])])
        paint(im, blanket, CREAM[0:3], rng, grain=0.05, outline=SOUT)
        seat = mask(48, 40, polys=[s([(16, 13), (18, 13), (20, 15), (24, 15), (26, 13), (28, 14), (27, 18), (25, 20),
                                      (19, 20), (17, 18)])])
        paint(im, seat, LEATHER, rng, grain=0.05, outline=SOUT, bias=0.05)
        for y in range(21, 28):               # girth strap and stirrup
            if (22, y + b) in torso:
                put(im, 22, y + b, LEATHER[1])
                put(im, 21, y + b, SOUT)
        for x, y in ((21, 26), (22, 26), (23, 26), (21, 27), (23, 27)):
            put(im, x, y + b, (238, 196, 76, 255))
        d = ImageDraw.Draw(im)
        d.line(s([(42, 7), (41, 13)]), fill=LEATHER[2])     # cheek strap
        d.line(s([(43, 8), (43, 13)]), fill=LEATHER[2])     # noseband
        d.line(s([(36, 6), (42, 7)]), fill=LEATHER[2])
        d.line(s([(41, 13), (35, 17), (27, 15)]), fill=LEATHER[1])   # rein
        put(im, 42, 13 + b, (255, 214, 90, 255))
    return im


# Front and back views (saddled only: used while riding down / up). Drawn symmetric about x=23.5. In game, rows
# 20-39 are redrawn over the rider's legs, so the head (down) and saddle rear (up) start there.
# per pose: body bob, left foot lift, right foot lift, sway
FB_POSES = [(0, 0, 0, 0), (-1, 4, 0, -1), (-1, 0, 4, 1)]


def mx(pts):
    """Mirror points left <-> right."""
    return [(47 - x, y) for x, y in pts]


def mbox(e):
    return (47 - e[2], e[1], 47 - e[0], e[3])


def front_leg(im, rng, right, b, up, ramp, toes):
    """A leg seen end-on: round thigh, narrow shin and a splayed three-toed foot (toes=False: seen from the heel)."""
    f = mx if right else (lambda pts: pts)
    thigh = (9, 22 + b, 18, 32 + b - up // 2)
    fy = 37 - up
    m = mask(48, 40, ellipses=[mbox(thigh) if right else thigh],
             lines=[(f([(13, 29 + b), (14, fy - 3), (14, fy)]), 4)])
    m |= mask(48, 40, polys=[f([(12, fy - 1), (17, fy - 1), (19, fy + 1), (10, fy + 1)])])
    paint(im, m, ramp, rng, grain=0.08, outline=SOUT)
    for x, y in f([(11, fy + 1), (14, fy + 1), (18, fy + 1)]):
        put(im, x, y, CLAW if toes else ramp[0])


def feather(im, rng, pts, ramp):
    paint(im, mask(48, 40, polys=[pts]), ramp, rng, grain=0.05, outline=SOUT)


def strider_down(pose):
    rng = random.Random(702)
    im = canvas(48, 40)
    b, lup, rup, sway = FB_POSES[pose]

    def s(pts):
        return [(x, y + b) for x, y in pts]

    # haunches and back behind the rider, then the saddle
    paint(im, mask(48, 40, ellipses=[(11, 13 + b, 36, 31 + b)]), TEAL[0:4], rng, grain=0.1, outline=SOUT, form=0.7)
    blanket = mask(48, 40, polys=[s([(13, 15), (34, 15), (37, 22), (10, 22)])])
    paint(im, blanket, CREAM[0:3], rng, grain=0.05, outline=SOUT)
    seat = mask(48, 40, polys=[s([(15, 12), (18, 13), (29, 13), (32, 12), (34, 18), (13, 18)])])
    paint(im, seat, LEATHER, rng, grain=0.05, outline=SOUT, bias=0.05)
    front_leg(im, rng, False, b, lup, TEAL[1:4], True)
    front_leg(im, rng, True, b, rup, TEAL[1:4], True)
    # chest
    chest = mask(48, 40, ellipses=[(16, 24 + b, 31, 35 + b)])
    paint(im, chest, TEAL[1:4], rng, grain=0.08, outline=SOUT)
    paint(im, mask(48, 40, ellipses=[(18, 27 + b, 29, 35 + b)]), CREAM, rng, grain=0.08, outline=None)
    # crest: two broad feathers a side, swept up and out, clear of the rider
    for tip, lo, hi in (((6, 18), (17, 27), (16, 22)), ((11, 12), (17, 23), (20, 21))):
        tip = (tip[0], tip[1] + b)
        feather(im, rng, [tip] + s([lo, hi]), CORAL[1:])
        feather(im, rng, mx([tip] + s([lo, hi])), CORAL[0:3])
    # head, low and toward the camera: brow, then a long muzzle
    hx = sway

    def h(pts):
        return [(x + hx, y + b) for x, y in pts]

    head = mask(48, 40, polys=[h([(19, 21), (28, 21), (31, 23), (31, 27), (28, 29), (27, 35), (25, 36), (22, 36),
                                  (20, 35), (19, 29), (16, 27), (16, 23)])])
    paint(im, head, TEAL[1:], rng, grain=0.08, outline=SOUT, form=0.7)
    blaze = mask(48, 40, polys=[h([(23, 24), (24, 24), (26, 31), (26, 36), (21, 36), (21, 31)])]) & head
    paint(im, blaze, CREAM[1:], rng, grain=0.06, outline=None)
    for x, y in ((23, 21), (24, 21), (22, 22), (23, 22), (24, 22), (25, 22), (23, 23), (24, 23)):   # crest root
        put(im, x + hx, y + b, CORAL[3] if y == 21 else CORAL[2])
    for ex, flip in ((17, False), (28, True)):    # eyes set on the sides of the skull, under a brow
        for y, row in enumerate(["oo.", "wwo", "wko", ".ko"]):
            for x, c in enumerate(row[::-1] if flip else row):
                if c != ".":
                    put(im, ex + x + hx, 23 + y + b, {"o": SOUT, "w": (255, 255, 255, 255), "k": (24, 20, 40, 255)}[c])
    for x in (21, 26):                        # nostrils
        put(im, x + hx, 32 + b, SOUT)
    for x in range(21, 27):                   # mouth
        put(im, x + hx, 34 + b, SOUT)
    d = ImageDraw.Draw(im)
    d.line(h([(20, 30), (27, 30)]), fill=LEATHER[2])           # noseband
    d.line(h([(17, 27), (20, 30)]), fill=LEATHER[2])           # cheek straps
    d.line(h([(30, 27), (27, 30)]), fill=LEATHER[2])
    for hand, mid, bit in (((18, 17), (14, 25), (20, 31)), ((29, 17), (33, 25), (27, 31))):   # reins up to the hands
        d.line(s([hand, mid]) + h([bit]), fill=LEATHER[1])
        put(im, bit[0] + hx, bit[1] + b, (255, 214, 90, 255))
    return im


def strider_up(pose):
    rng = random.Random(703)
    im = canvas(48, 40)
    b, lup, rup, sway = FB_POSES[pose]

    def s(pts):
        return [(x, y + b) for x, y in pts]

    # crest fan and the back of the head, far side of the rider (wide enough to show round them)
    for tip, lo, hi in (((3, 10), (16, 15), (15, 10)), ((4, 3), (15, 11), (17, 6)), ((10, 0), (15, 8), (21, 4))):
        tip = (tip[0], tip[1] + 1)
        feather(im, rng, [tip] + s([lo, hi]), CORAL[1:])
        feather(im, rng, mx([tip] + s([lo, hi])), CORAL[0:3])
    skull = mask(48, 40, ellipses=[(14, 3 + b, 33, 14 + b)], polys=[s([(18, 11), (29, 11), (31, 20), (16, 20)])])
    paint(im, skull, TEAL[1:], rng, grain=0.08, outline=SOUT, form=0.7)
    # shoulders
    paint(im, mask(48, 40, ellipses=[(12, 13 + b, 35, 28 + b)]), TEAL[1:4], rng, grain=0.1, outline=SOUT, form=0.7)
    d = ImageDraw.Draw(im)
    d.line(s([(14, 10), (15, 17)]), fill=LEATHER[1])          # reins down to the hands
    d.line(s([(33, 10), (32, 17)]), fill=LEATHER[1])
    # rump
    rump = mask(48, 40, ellipses=[(13, 20 + b, 34, 33 + b)])
    paint(im, rump, TEAL[1:], rng, grain=0.1, outline=SOUT, form=0.7)
    front_leg(im, rng, False, b, lup, TEAL[0:4], False)
    front_leg(im, rng, True, b, rup, TEAL[0:4], False)
    # saddle cloth, then the raised back of the saddle
    blanket = mask(48, 40, polys=[s([(15, 22), (32, 22), (34, 28), (28, 27), (19, 27), (13, 28)])])
    paint(im, blanket, CREAM[0:3], rng, grain=0.05, outline=SOUT)
    seat = mask(48, 40, polys=[s([(15, 21), (19, 22), (28, 22), (32, 21), (33, 23), (30, 26), (17, 26), (14, 23)])])
    paint(im, seat, LEATHER, rng, grain=0.05, outline=SOUT, bias=0.05)
    for x in (17, 30):                        # brass studs
        put(im, x, 23 + b, (255, 214, 90, 255))
    for sx in (14, 33):                       # girth straps and stirrups
        for y in range(27, 31):
            put(im, sx, y + b, LEATHER[1])
        for x, y in ((-1, 31), (0, 31), (1, 31), (-1, 32), (1, 32)):
            put(im, sx + x, y + b, (238, 196, 76, 255))
    # tail toward the camera, ending in the coral plume; it swings with the stride
    t = sway * 2
    for dx, ramp in ((-1, CORAL[1:]), (1, CORAL[0:3])):
        x = 23.5 + t + dx * 0.5
        feather(im, rng, [(int(x), 33 + b), (int(x + dx * 8), 31 + b), (int(x + dx * 4), 35), (int(x + dx * 5), 38),
                          (int(x), 36)], ramp)
    tail = mask(48, 40, polys=[s([(20, 25), (27, 25), (26 + t // 2, 30), (24 + t, 35), (23 + t, 35), (21 + t // 2, 30)])])
    paint(im, tail, TEAL[1:], rng, grain=0.08, outline=SOUT)
    for y, off in ((28, 0), (31, t // 2)):    # tail bands
        for x in range(22, 26):
            put(im, x + off, y + b, TEAL[0])
    return im


def strider():
    sheet = canvas(576, 40)
    for i in range(6):
        sheet.paste(strider_frame(i % 3, i >= 3), (i * 48, 0))
    for i in range(3):
        sheet.paste(strider_down(i), ((6 + i) * 48, 0))
        sheet.paste(strider_up(i), ((9 + i) * 48, 0))
    return sheet


def main():
    for name, fn in (("jungle_ground", ground), ("jungle_pools", pools), ("jungle_props", props),
                     ("jungle_tree", trees), ("jungle_ruin", ruin), ("jungle_rift", rift), ("strider", strider)):
        fn().save(os.path.join(DEST, name + ".png"))


if __name__ == "__main__":
    main()
