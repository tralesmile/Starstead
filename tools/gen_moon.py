#!/usr/bin/env python3
"""Moon surface sprites (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_moon.py [contact_sheet.png]
Writes into assets/sprites/:
  moon_ground.png   8 frames of 32x32. 0..5 grey regolith, 6..7 darker mare dust. All edges are interchangeable.
  moon_craters.png  3 frames of 128x96 crater decals (large, medium, small with a satellite), transparent.
  moon_rocks.png    5 frames of 32x48, base bottom centre about y=44: 0 boulder, 1 crusted regolith mound,
                    2 lunar ice, 3 ilmenite ore, 4 jagged spire.
  moon_rift.png     4 frames of 32x32: 0 horizontal middle, 1 vertical middle, 2 horizontal end (joins on the
                    left, dies out to the right), 3 vertical end (joins on top, dies out downward).
  moon_dome.png     192x144 landing habitat, base on the bottom edge.
  moon_flag.png     32x48 marker flag (star over three furrows), pole foot at x=15, y=45.
  moon_beds.png     5 frames of 32x48, base bottom centre about y=44: 0 empty glass-lidded planter bed, 1 seeded,
                    2 dry sprout, 3 watered sprout, 4 grown plant (greyish green, meant to be tinted in code).
  moon_counter.png  64x48 trading counter with a cream striped awning, base on the bottom edge.
  moon_locker.png   3 frames of 32x48, base about y=44: oxygen-tank rack with 0, 1 or 2 tanks and a green gauge light.
Light from the top-left, 1px dark outlines on standing props. An optional argument saves a 3x contact sheet there.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
from gen_vance import img, outline, cyl_shade, SP

SEED = 1969
# ground greys, dark to light; neutral with a faint cool-violet cast in the shadows
DUST = (126, 125, 129)
MARE = (116, 115, 121)
# tone offsets from the ground colour, used by ground detail, craters and rifts
ROCK = [(54, 52, 62), (80, 78, 88), (108, 106, 114), (140, 138, 144), (172, 170, 173), (208, 206, 204)]
ICE = [(42, 78, 128), (66, 126, 184), (104, 176, 224), (164, 218, 244), (232, 250, 255)]
ILM = [(26, 20, 38), (48, 38, 66), (76, 60, 102), (116, 98, 148), (170, 158, 198), (232, 228, 246)]
CRUST = [(116, 108, 100), (150, 142, 128), (184, 176, 158), (212, 204, 184), (238, 232, 214)]
HULL = [(92, 98, 116), (130, 138, 154), (170, 177, 190), (205, 210, 218), (232, 234, 236), (250, 250, 246)]
METAL = [(42, 46, 58), (68, 74, 90), (100, 108, 124), (140, 148, 162), (186, 192, 202)]
GOLD = [(120, 82, 28), (178, 126, 38), (222, 170, 58), (246, 208, 96), (255, 236, 164)]
WARM = [(168, 90, 30), (226, 140, 42), (252, 188, 70), (255, 222, 122), (255, 246, 204)]
ORANGE = [(130, 56, 28), (180, 86, 36), (226, 132, 52), (250, 176, 88)]
CREAM = (253, 242, 208)


def add(c, k, a=255):
    """Shift a ground colour by k levels (a touch warmer when lit, cooler in shade)."""
    return (max(0, min(255, int(c[0] + k + (1 if k > 8 else 0)))), max(0, min(255, int(c[1] + k))),
            max(0, min(255, int(c[2] + k + (2 if k < -8 else 0)))), a)


def vnoise(rnd, n):
    """Wrapping value noise over a 32px tile with n lattice cells; returns f(x, y) in -1..1."""
    g = [[rnd.uniform(-1, 1) for _ in range(n)] for _ in range(n)]

    def f(x, y):
        u, v = x * n / 32.0, y * n / 32.0
        i, j = int(math.floor(u)), int(math.floor(v))
        a, b = u - i, v - j
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        p = lambda q, r: g[r % n][q % n]
        return ((p(i, j) * (1 - a) + p(i + 1, j) * a) * (1 - b)
                + (p(i, j + 1) * (1 - a) + p(i + 1, j + 1) * a) * b)
    return f


# ---------------------------------------------------------------- ground
def ground_tile(k):
    rnd = random.Random(SEED + 17 * k)
    mare = k >= 6
    base = MARE if mare else DUST
    # soft mottling that fades to nothing at the tile border, so any two variants join without a seam
    n1, n2 = vnoise(rnd, 4), vnoise(rnd, 8)
    im = Image.new("RGBA", (32, 32))
    px = im.load()
    for y in range(32):
        for x in range(32):
            edge = min(x, y, 31 - x, 31 - y)
            win = min(1.0, edge / 7.0)
            v = (n1(x, y) * 3.2 + n2(x, y) * 2.0) * win
            level = int(round(v / 3.0)) * 3                   # stepped tones keep it pixel-art
            r = rnd.random()
            if r < 0.07:
                level -= 5
            elif r < 0.13:
                level += 5
            elif r < 0.136:
                level += 11
            px[x, y] = add(base, level)

    def put(x, y, off):
        px[x, y] = add(base, off)

    taken = []

    def spot(r):
        for _ in range(40):
            x, y = rnd.randrange(2 + r, 30 - r), rnd.randrange(2 + r, 30 - r)
            if all((x - a) ** 2 + (y - b) ** 2 > (r + s + 2) ** 2 for a, b, s in taken):
                taken.append((x, y, r))
                return x, y
        return None

    # tiny craterlets: shaded upper-left inner wall, lit lower-right lip
    ncr = [0, 1, 0, 2, 1, 0, 0, 1][k]
    for c in range(ncr):
        rx = 4 if (k in (1, 3) and c == 0) else 3
        p = spot(rx)
        if not p:
            continue
        cx, cy = p
        ry = rx * 0.68
        for y in range(cy - rx, cy + rx + 1):
            for x in range(cx - rx - 1, cx + rx + 2):
                dx, dy = (x - cx) / rx, (y - cy) / ry
                d = math.hypot(dx, dy)
                side = (dx + dy) / (d * 1.414) if d > 0 else 0
                if d <= 0.95:
                    put(x, y, -15 if side < -0.25 else (6 if side > 0.55 else -7))
                elif d <= 1.4:
                    if side > 0.35:
                        put(x, y, 15)
                    elif side < -0.55:
                        put(x, y, 6)
    # pebbles: lit top, small shadow to the lower right
    for _ in range([3, 2, 5, 1, 2, 1, 2, 1][k]):
        p = spot(2)
        if not p:
            continue
        x, y = p
        if rnd.random() < 0.45:
            put(x, y, 19); put(x + 1, y, 10); put(x, y + 1, 4); put(x + 1, y + 1, -9)
            put(x + 2, y + 1, -17); put(x + 1, y + 2, -17); put(x + 2, y + 2, -10)
        else:
            put(x, y, 17); put(x + 1, y + 1, -16); put(x + 1, y, 2)
    return im


# ---------------------------------------------------------------- crater decals
def crater(im, cx, cy, rx, ry, depth, seed):
    """Height-field crater lit from the top-left, drawn as tone offsets over the ground colour."""
    rnd = random.Random(seed)
    wob = [(rnd.uniform(0.012, 0.035), k, rnd.uniform(0, math.tau)) for k in (3, 5, 8)]
    grain = random.Random(seed + 1)
    W, H = im.size
    px = im.load()
    for y in range(H):
        for x in range(W):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            r = math.hypot(dx, dy)
            g = grain.random()
            if r > 1.5:
                continue
            ang = math.atan2(dy, dx)
            r /= 1 + sum(a * math.sin(k * ang + p) for a, k, p in wob)
            side = (math.cos(ang) + math.sin(ang)) / 1.414     # -1 top-left .. +1 bottom-right
            alpha = 255
            if r < 0.86:                                       # inside the bowl
                wall = min(1.0, max(0.0, (r - 0.34) / 0.5))
                off = -9 + wall * (40 * side if side > 0 else 24 * side)
                # shadow cast by the top-left rim: outside a copy of the rim pushed down-right
                if math.hypot(dx - 0.27 * depth, dy - 0.34 * depth) > 0.86:
                    off = -34 if r > 0.55 else -29
                elif r < 0.34:
                    off = -8
            elif r < 0.97:                                     # inner edge of the rim crest
                off = 34 * side if side > 0 else -30 * -side
                off += 5
            elif r < 1.09:                                     # crest
                off = 15 - 20 * side if side < 0.3 else 15 - 6 * side
                if side > 0.35:
                    off = 24
            else:                                              # outer apron fading into the dust
                t = min(1.0, (r - 1.09) / 0.34)
                off = (-17 * side if side > 0 else -12 * side) * (1 - t) + 4 * (1 - t)
                alpha = int(255 * (1 - t) ** 1.3)
                alpha = (alpha // 51) * 51
                if g < 0.025 and t < 0.9:
                    off, alpha = 16, 255
            if g > 0.9:
                off -= 5
            elif g > 0.82:
                off += 5
            off = round(off / 6.0) * 6
            if alpha > 0:
                layer = add(DUST, off, alpha)
                if px[x, y][3] == 0:
                    px[x, y] = layer
                else:
                    tmp = Image.new("RGBA", (1, 1), px[x, y])
                    tmp.alpha_composite(Image.new("RGBA", (1, 1), layer))
                    px[x, y] = tmp.getpixel((0, 0))
    d = ImageDraw.Draw(im)
    for _ in range(int(rx / 5)):                               # ejected stones around the rim
        a = rnd.uniform(0, math.tau)
        q = rnd.uniform(1.1, 1.34)
        x, y = int(cx + math.cos(a) * rx * q), int(cy + math.sin(a) * ry * q)
        if 2 <= x < W - 4 and 2 <= y < H - 4:
            d.line([(x + 1, y + 2), (x + 3, y + 2)], fill=add(DUST, -26))
            d.rectangle([x, y, x + 2, y + 1], fill=add(DUST, 2))
            d.line([(x, y), (x + 1, y)], fill=add(DUST, 28))


def craters():
    out = Image.new("RGBA", (384, 96), (0, 0, 0, 0))
    specs = [[(64, 48, 47, 31, 1.0, 11)],
             [(66, 50, 33, 22, 1.0, 23)],
             [(55, 44, 21, 14, 0.9, 37), (87, 65, 9, 6, 0.9, 41)]]
    for i, group in enumerate(specs):
        f = Image.new("RGBA", (128, 96), (0, 0, 0, 0))
        for s in group:
            crater(f, *s)
        out.paste(f, (i * 128, 0))
    return out


# ---------------------------------------------------------------- rocks and ores
def ground_shadow(box, a=85):
    im, d = img(32, 48)
    d.ellipse(box, fill=(18, 16, 30, a))
    return im


def faceted(mask_pts, seeds, ramp, rnd):
    """A rock: polygon silhouette split into nearest-seed facets, each (x, y, ramp index)."""
    m = Image.new("L", (32, 48), 0)
    ImageDraw.Draw(m).polygon(mask_pts, fill=255)
    im, _ = img(32, 48)
    px, mp = im.load(), m.load()
    owner = {}
    for y in range(48):
        for x in range(32):
            if mp[x, y]:
                owner[(x, y)] = min(range(len(seeds)), key=lambda i: (x - seeds[i][0]) ** 2
                                    + 1.4 * (y - seeds[i][1]) ** 2)
    for (x, y), o in owner.items():
        t = seeds[o][2]
        up = owner.get((x, y - 1))
        left = owner.get((x - 1, y))
        c = ramp[t]
        if (up is not None and seeds[up][2] < t) or (left is not None and seeds[left][2] < t):
            c = ramp[min(len(ramp) - 1, t + 1)]                 # lit ridge
        elif (up is not None and seeds[up][2] > t):
            c = ramp[max(0, t - 1)]                             # crease under a brighter face
        elif rnd.random() < 0.07:
            c = ramp[max(0, t - 1)]
        px[x, y] = c + (255,)
    for x, y in owner:                                          # rim light and under-shade
        if (x, y - 1) not in owner or (x - 1, y) not in owner:
            if x < 19:
                t = seeds[owner[(x, y)]][2]
                px[x, y] = ramp[min(len(ramp) - 1, t + 1)] + (255,)
        if (x, y + 1) not in owner:
            px[x, y] = ramp[max(0, seeds[owner[(x, y)]][2] - 2)] + (255,)
    return im


def poly(d, pts, c, edge=None):
    d.polygon(pts, fill=c + (255,))
    if edge:
        d.line([pts[0], pts[1]], fill=edge + (255,))


def finish(shadow_box, body, extra=None):
    out = ground_shadow(shadow_box)
    outline(body)
    out.alpha_composite(body)
    if extra:
        extra(ImageDraw.Draw(out))
    return out


def chips(d, spots, ramp):
    """Little loose stones at the foot."""
    dark = (26, 26, 32, 255)
    for x, y in spots:
        d.polygon([(x - 1, y + 1), (x + 1, y - 1), (x + 2, y), (x + 4, y + 1), (x + 3, y + 2), (x, y + 2)], fill=dark)
        d.line([(x, y + 1), (x + 2, y + 1)], fill=ramp[2] + (255,))
        d.line([(x + 1, y), (x + 1, y)], fill=ramp[4] + (255,))


def boulder():
    rnd = random.Random(SEED + 100)
    pts = [(3, 38), (3, 31), (6, 25), (12, 21), (19, 22), (25, 25), (29, 32), (29, 39), (25, 43), (16, 45), (8, 43)]
    body = faceted(pts, [(11, 26, 4), (20, 27, 3), (6, 35, 3), (15, 34, 3), (25, 34, 2), (11, 42, 2),
                         (21, 41, 1), (27, 41, 1)], ROCK, rnd)
    d = ImageDraw.Draw(body)
    d.line([(17, 30), (19, 34), (18, 37), (21, 40)], fill=ROCK[0] + (255,))
    for x, y in ((9, 30), (22, 29)):                            # pits
        d.line([(x, y), (x + 2, y)], fill=ROCK[1] + (255,)); d.line([(x, y + 1), (x + 2, y + 1)], fill=ROCK[4] + (255,))
    d.line([(9, 24), (12, 23)], fill=ROCK[5] + (255,))
    return finish([3, 37, 31, 47], body, lambda d: chips(d, [(26, 43)], ROCK))


def mound():
    rnd = random.Random(SEED + 101)
    body, d = img(32, 48)
    pts = [(2, 42), (4, 37), (7, 33), (11, 29), (16, 28), (21, 30), (25, 34), (28, 38), (30, 42), (26, 45), (6, 45)]
    d.polygon(pts, fill=ROCK[3] + (255,))
    px = body.load()
    for y in range(48):
        for x in range(32):
            if px[x, y][3]:
                s = (x - 14) / 15.0 + (y - 36) / 12.0
                c = ROCK[4] if s < -0.45 else (ROCK[3] if s < 0.45 else ROCK[2])
                if rnd.random() < 0.13:
                    c = ROCK[2] if s < 0.45 else ROCK[1]
                px[x, y] = c + (255,)
    # pale crust cap with a ragged, overhanging edge
    cap = [(6, 35), (8, 32), (11, 29), (16, 28), (21, 30), (24, 33), (25, 36), (22, 35), (20, 39), (17, 36),
           (14, 38), (11, 35), (9, 38)]
    d.polygon(cap, fill=CRUST[3] + (255,))
    d.line([(7, 33), (11, 29), (16, 28), (20, 30)], fill=CRUST[4] + (255,))
    d.line([(11, 31), (15, 30)], fill=CRUST[4] + (255,))
    d.polygon([(18, 31), (21, 30), (24, 33), (25, 36), (22, 35), (20, 37), (19, 34)], fill=CRUST[2] + (255,))
    for a, b in (((9, 39), (11, 36)), ((11, 36), (14, 39)), ((14, 39), (17, 37)), ((17, 37), (20, 40)),
                 ((20, 40), (22, 36)), ((22, 36), (25, 37))):
        d.line([a, b], fill=ROCK[1] + (255,))
    d.line([(14, 29), (15, 32), (13, 34)], fill=CRUST[0] + (255,))     # cracks
    d.line([(15, 32), (19, 33)], fill=CRUST[0] + (255,))
    for x, y in ((8, 41), (19, 43), (25, 41), (13, 42)):
        d.rectangle([x, y, x + 1, y], fill=CRUST[3] + (255,)); d.line([(x + 1, y + 1), (x + 2, y + 1)], fill=ROCK[1] + (255,))
    return finish([2, 37, 31, 47], body)


def shard(d, base_l, base_r, tip, shoulder_l, shoulder_r, ramp):
    """A faceted crystal: lit left face, darker right face, bright ridge."""
    mid = ((base_l[0] + base_r[0]) // 2, max(base_l[1], base_r[1]))
    knee = (tip[0] + (mid[0] - tip[0]) // 4, tip[1] + 6)
    d.polygon([base_l, shoulder_l, tip, knee, mid], fill=ramp[3] + (255,))
    d.polygon([mid, knee, tip, shoulder_r, base_r], fill=ramp[1] + (255,))
    d.polygon([shoulder_l, tip, knee], fill=ramp[4] + (255,))
    d.polygon([knee, tip, shoulder_r], fill=ramp[2] + (255,))
    d.line([knee, mid], fill=ramp[4] + (255,))
    d.line([(base_l[0] + 1, base_l[1] - 1), (shoulder_l[0] + 1, shoulder_l[1] + 1)], fill=ramp[4] + (255,))


def ice():
    rnd = random.Random(SEED + 102)
    out = ground_shadow([2, 37, 31, 47])
    for spec in (((17, 40), (27, 40), (27, 21), (19, 28), (29, 27)),
                 ((3, 41), (11, 42), (4, 25), (2, 31), (9, 28)),
                 ((8, 42), (21, 42), (15, 10), (9, 19), (20, 18))):
        layer, d = img(32, 48)
        shard(d, *spec, ICE)
        outline(layer)
        out.alpha_composite(layer)
    base = faceted([(2, 43), (4, 39), (9, 37), (13, 40), (19, 37), (25, 38), (30, 42), (26, 45), (14, 46), (6, 45)],
                   [(7, 40, 4), (13, 43, 3), (20, 40, 3), (27, 43, 2), (20, 45, 2)], ROCK, rnd)
    bd = ImageDraw.Draw(base)
    for x, y in ((6, 39), (10, 38), (18, 38), (23, 39), (14, 41)):    # frost on the footing
        bd.line([(x, y), (x + 2, y)], fill=ICE[4] + (255,)); bd.point((x + 1, y + 1), fill=ICE[3] + (255,))
    small, sd = img(32, 48)
    shard(sd, (20, 43), (26, 43), (24, 33), (20, 37), (26, 37), ICE)
    outline(base); outline(small)
    out.alpha_composite(base); out.alpha_composite(small)
    d = ImageDraw.Draw(out)
    for x, y in ((13, 15), (5, 28), (27, 24)):                        # glints
        d.line([(x - 2, y), (x + 2, y)], fill=(255, 255, 255, 255))
        d.line([(x, y - 2), (x, y + 2)], fill=(255, 255, 255, 255))
    return out


def ilmenite():
    body, d = img(32, 48)
    sil = [(2, 40), (4, 31), (9, 27), (11, 20), (17, 18), (21, 25), (27, 27), (30, 36), (28, 43), (19, 45),
           (7, 44)]
    d.polygon(sil, fill=ILM[1] + (255,))
    # big flat metallic facets, each with a bright leading edge
    for pts, c, e in (([(11, 20), (17, 18), (16, 28), (9, 27)], 3, 5),
                      ([(17, 18), (21, 25), (21, 33), (16, 28)], 1, 3),
                      ([(9, 27), (16, 28), (13, 36), (4, 31)], 2, 4),
                      ([(16, 28), (21, 33), (17, 40), (13, 36)], 3, 4),
                      ([(21, 25), (27, 27), (24, 34), (21, 33)], 3, 5),
                      ([(27, 27), (30, 36), (24, 34)], 1, 3),
                      ([(4, 31), (13, 36), (10, 43), (2, 40)], 2, 3),
                      ([(13, 36), (17, 40), (19, 45), (10, 43)], 1, 3),
                      ([(21, 33), (24, 34), (28, 43), (19, 45), (17, 40)], 0, 2),
                      ([(24, 34), (30, 36), (28, 43)], 1, 2)):
        poly(d, pts, ILM[c], ILM[e])
    d.line([(11, 21), (9, 27), (4, 31), (3, 39)], fill=ILM[4] + (255,))
    for x, y in ((12, 22), (13, 22), (12, 23), (22, 27), (23, 27), (7, 30), (15, 31)):
        d.point((x, y), fill=ILM[5] + (255,))

    def glints(d):
        chips(d, [(26, 43)], [ILM[0], ILM[1], ILM[2], ILM[3], ILM[4]])
        for x, y in ((12, 22), (23, 27)):
            d.line([(x - 2, y), (x + 2, y)], fill=ILM[5] + (255,))
            d.line([(x, y - 2), (x, y + 2)], fill=ILM[5] + (255,))
            d.point((x, y), fill=(255, 255, 255, 255))
    return finish([2, 36, 31, 47], body, glints)


def spire():
    rnd = random.Random(SEED + 104)
    side = faceted([(18, 44), (20, 30), (24, 21), (25, 28), (28, 33), (29, 43), (24, 45)],
                   [(22, 27, 3), (26, 35, 2), (22, 38, 2), (26, 43, 1)], ROCK, rnd)
    main_ = faceted([(5, 44), (7, 34), (9, 27), (8, 22), (12, 16), (13, 9), (17, 2), (18, 12), (21, 17),
                     (20, 24), (23, 33), (24, 43), (16, 46), (9, 46)],
                    [(15, 7, 4), (18, 14, 2), (11, 18, 4), (17, 22, 3), (10, 28, 4), (18, 31, 2), (11, 37, 3),
                     (20, 40, 1), (13, 44, 2)], ROCK, rnd)
    d = ImageDraw.Draw(main_)
    d.line([(16, 4), (14, 10), (13, 15), (10, 21)], fill=ROCK[5] + (255,))
    d.line([(16, 12), (15, 19), (17, 26), (14, 33), (16, 41)], fill=ROCK[0] + (255,))
    outline(side)
    foot = faceted([(2, 43), (4, 39), (9, 38), (12, 42), (10, 46), (4, 46)],
                   [(5, 40, 4), (10, 43, 2), (5, 45, 2)], ROCK, rnd)
    outline(main_); outline(foot)
    out = ground_shadow([3, 37, 31, 47])
    for layer in (side, main_, foot):
        out.alpha_composite(layer)
    chips(ImageDraw.Draw(out), [(26, 44)], ROCK)
    return out


# ---------------------------------------------------------------- crevasse
def wave(t, phase):
    """Jagged edge offset with period 32, so middle frames tile with themselves."""
    pts = {0: [0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, -1, -1, -1, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, -1, -1, -1, -1, 0, 0, 0, 0],
           1: [0, 0, 0, -1, -1, -1, -1, 0, 0, 0, 1, 1, 0, 0, 0, 0, -1, -1, 0, 0, 1, 1, 1, 1, 0, 0, 0, -1, 0, 0, 0, 0],
           2: [0, 0, 0, 0, 0, 1, 1, 1, 0, 0, 0, 0, 0, 0, -1, -1, -1, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0]}
    return pts[phase][t % 32]


def rift(vertical, end):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = im.load()
    rnd = random.Random(SEED + 200 + int(vertical) * 2 + int(end))
    spans = []
    for t in range(32):
        near = 9 + wave(t, 0)            # top edge (horizontal) / left edge (vertical)
        far = 22 + wave(t, 1)            # bottom edge / right edge
        if end and t > 9:
            k = (t - 9) / 18.0
            if k >= 1:
                spans.append(None)
                continue
            mid = (near + far) / 2 + wave(t + 5, 0) * k * 1.5
            half = (far - near) / 2 * (1 - k ** 1.5)
            near, far = int(round(mid - half)), int(round(mid + half))
        spans.append((near, far))

    def put(t, s, c):
        x, y = (s, t) if vertical else (t, s)
        if 0 <= x < 32 and 0 <= y < 32:
            px[x, y] = c

    for t, sp in enumerate(spans):
        if sp is None:
            continue
        a, b = sp
        w = b - a
        for s in range(a, b + 1):
            i = s - a
            if vertical:                 # shaded left wall, black depth, dim right wall catching the sun
                if i == 0:
                    c = (58, 55, 66, 255)
                elif i < w * 0.28:
                    c = (34, 31, 44, 255)
                elif i < w * 0.65:
                    c = (13, 11, 20, 255)
                elif i < w * 0.82:
                    c = (48, 45, 58, 255)
                else:
                    c = (80, 77, 88, 255)
            else:                        # far wall faces the viewer, falling away into the dark
                if i == 0:
                    c = (54, 51, 62, 255)
                elif s < 12 + wave(t, 2):    # strata run level, not copying the ragged lip
                    c = (82, 79, 90, 255)
                elif s < 15 + wave(t + 9, 2):
                    c = (52, 49, 63, 255)
                elif s < 17 + wave(t + 17, 2):
                    c = (30, 27, 40, 255)
                else:
                    c = (13, 11, 20, 255)
            put(t, s, c)
        if w < 1:
            continue
        # outer lips, blending into the dust
        put(t, a - 1, add(DUST, -17))
        put(t, a - 2, add(DUST, 5, 150))
        if vertical:
            put(t, b + 1, add(DUST, 54)); put(t, b + 2, add(DUST, 24)); put(t, b + 3, add(DUST, -4, 130))
        else:
            put(t, b + 1, add(DUST, 58)); put(t, b + 2, add(DUST, 28)); put(t, b + 3, add(DUST, -14, 170))
    # strata cracks in the visible wall
    for t in (5, 15, 26):
        if spans[t] and spans[t][1] - spans[t][0] > 7:
            a = spans[t][0]
            for j in range(2, 5):
                put(t + (j > 3), (spans[t][1] - j + 1) if vertical else a + j, (30, 27, 40, 255))
    if end:                              # hairline cracks running on from the tip
        for t, s in ((26, 15), (27, 15), (28, 14), (29, 14), (24, 18), (25, 19), (26, 19)):
            put(t, s, (62, 59, 70, 255))
            put(t, s + 1, add(DUST, 30))
    else:
        for _ in range(4):               # grit beside the lips
            t = rnd.randrange(3, 28)
            put(t, rnd.choice((3, 4, 28)), add(DUST, 20))
    return im


# ---------------------------------------------------------------- habitat dome
def glow_porthole(d, cx, cy, r):
    d.ellipse([cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2], fill=METAL[2], outline=METAL[0])
    d.arc([cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1], 150, 290, fill=METAL[4])
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=WARM[1], outline=WARM[0])
    d.ellipse([cx - r + 1, cy - r + 1, cx + r - 2, cy + r - 2], fill=WARM[2])
    d.ellipse([cx - r + 2, cy - r + 2, cx + 1, cy + 1], fill=WARM[3])
    d.line([(cx - r + 2, cy - 1), (cx - 1, cy - r + 2)], fill=WARM[4])
    d.line([(cx, cy - r), (cx, cy + r)], fill=METAL[1])
    d.line([(cx - r, cy + 1), (cx + r, cy + 1)], fill=METAL[1])


def solar_panel(x0, y0, w, h, lean):
    im, d = img(192, 144)
    px_ = x0 + w // 2
    d.rectangle([px_ - 1, y0 + h - 1, px_ + 1, 138], fill=METAL[2])
    d.line([(px_ - 1, y0 + h), (px_ - 1, 138)], fill=METAL[4])
    d.rectangle([px_ - 6, 137, px_ + 6, 140], fill=METAL[1])
    d.line([(px_ - 6, 137), (px_ + 6, 137)], fill=METAL[3])
    quad = [(x0 + lean, y0), (x0 + w + lean, y0), (x0 + w - lean, y0 + h), (x0 - lean, y0 + h)]
    d.polygon(quad, fill=HULL[2])
    for row in range(3):
        for col in range(3):
            ya, yb = y0 + 2 + row * (h - 3) / 3, y0 + (row + 1) * (h - 3) / 3
            xa, xb = x0 + 2 + col * (w - 3) / 3, x0 + (col + 1) * (w - 3) / 3
            sa = lean * (1 - 2 * (ya - y0) / h)
            sb = lean * (1 - 2 * (yb - y0) / h)
            cell = (58, 96, 160) if row + col < 2 else ((42, 74, 132) if row + col < 4 else (32, 56, 104))
            d.polygon([(xa + sa, ya), (xb + sa, ya), (xb + sb, yb), (xa + sb, yb)], fill=cell)
            d.line([(xa + sa + 1, ya + 1), (xa + sa + 4, ya + 1)], fill=(128, 176, 226))
    d.line([quad[3], quad[0], quad[1]], fill=HULL[5])
    outline(im)
    return im


def dome():
    W, H = 192, 144
    rnd = random.Random(SEED + 300)
    out, d = img(W, H)
    d.ellipse([20, 112, 184, 143], fill=(18, 16, 30, 90))
    CX, SPRING, R, RY = 96, 100, 66, 74      # dome centre column, springline, half width, height
    # antenna mast with a dish, behind the dome
    a, ad = img(W, H)
    ad.rectangle([124, 8, 125, 52], fill=METAL[3])
    ad.line([(124, 8), (124, 52)], fill=METAL[4])
    for y, hw in ((13, 6), (20, 4)):
        ad.rectangle([124 - hw, y, 125 + hw, y + 1], fill=METAL[3])
    ad.rectangle([123, 4, 126, 7], fill=(226, 72, 56)); ad.point((123, 4), fill=(255, 176, 150))
    ad.ellipse([130, 22, 148, 38], fill=HULL[3], outline=METAL[1])
    ad.ellipse([133, 24, 146, 35], fill=HULL[2])
    ad.arc([131, 23, 147, 37], 150, 290, fill=HULL[5])
    ad.line([(139, 30), (133, 24)], fill=METAL[1]); ad.rectangle([132, 23, 133, 24], fill=GOLD[3])
    ad.line([(125, 36), (137, 33)], fill=METAL[2], width=2)
    outline(a)
    out.alpha_composite(a)
    for spec in ((6, 90, 28, 28, 4), (158, 90, 28, 28, -4)):
        out.alpha_composite(solar_panel(*spec))
    # pressure dome: shaded hemisphere with panel seams
    s, sd = img(W, H)
    px = s.load()
    L = (-0.55, -0.62, 0.56)
    for y in range(SPRING - RY, SPRING + 1):
        for x in range(CX - R, CX + R):
            nx, ny = (x + 0.5 - CX) / R, (y + 0.5 - SPRING) / RY
            q = nx * nx + ny * ny
            if q > 1:
                continue
            nz = math.sqrt(1 - q)
            lam = nx * L[0] + ny * L[1] + nz * L[2]
            i = 0 if lam < 0.05 else 1 if lam < 0.28 else 2 if lam < 0.52 else 3 if lam < 0.76 else 4 if lam < 0.95 else 5
            px[x, y] = HULL[i] + (255,)
    # seams: three latitude hoops (sagging toward the viewer) and meridians
    seam = set()
    for ly, sag in ((48, 6), (74, 8)):
        hw = R * math.sqrt(max(0, 1 - ((ly - SPRING) / RY) ** 2))
        for x in range(int(CX - hw), int(CX + hw)):
            seam.add((x, int(round(ly + sag * math.sqrt(max(0, 1 - ((x - CX) / hw) ** 2))))))
    for k in (-0.8, -0.42, 0.0, 0.42, 0.8):
        for y in range(SPRING - RY + 6, SPRING + 1):
            ny = (y - SPRING) / RY
            seam.add((int(round(CX + k * R * math.sqrt(max(0, 1 - ny * ny)))), y))
    for x, y in seam:
        if 0 <= x < W and px[x, y][3]:
            c = px[x, y][:3]
            px[x, y] = tuple(int(v * 0.82) for v in c) + (255,)
            if x + 1 < W and px[x + 1, y + 1][3] and (x + 1, y + 1) not in seam:
                c2 = px[x + 1, y + 1][:3]
                px[x + 1, y + 1] = tuple(min(255, int(v * 1.07)) for v in c2) + (255,)
    sd.ellipse([CX - 15, SPRING - RY - 2, CX + 15, SPRING - RY + 9], fill=METAL[3], outline=METAL[1])
    sd.arc([CX - 14, SPRING - RY - 1, CX + 14, SPRING - RY + 8], 150, 300, fill=METAL[4])
    sd.ellipse([CX - 7, SPRING - RY - 6, CX + 7, SPRING - RY + 3], fill=HULL[3], outline=METAL[1])
    sd.line([(CX - 4, SPRING - RY - 3), (CX - 1, SPRING - RY - 4)], fill=HULL[5])
    sd.line([(62, 44), (53, 54), (47, 64)], fill=(255, 255, 255), width=2)      # gloss
    outline(s)
    out.alpha_composite(s)
    # skirt: a drum with a rounded front, riveted, with an orange band
    k, kd = img(W, H)
    x0, x1 = CX - R - 4, CX + R + 3
    for x in range(x0, x1 + 1):
        t = (x - CX) / ((x1 - x0) / 2 + 1)
        bulge = math.sqrt(max(0, 1 - t * t))
        top, bot = int(round(96 + 10 * bulge)), int(round(122 + 16 * bulge))
        kd.line([(x, top), (x, bot)], fill=cyl_shade(x, x0, x1, HULL[:5]))
        kd.line([(x, top), (x, top + 2)], fill=cyl_shade(x, x0, x1, HULL[1:]))
        kd.point((x, top + 3), fill=cyl_shade(x, x0, x1, METAL))
        kd.line([(x, top + 18), (x, top + 21)], fill=cyl_shade(x, x0, x1, ORANGE))
        kd.line([(x, bot - 5), (x, bot)], fill=cyl_shade(x, x0, x1, METAL))
        kd.point((x, bot - 5), fill=cyl_shade(x, x0, x1, METAL[1:] + [HULL[3]]))
        if x % 8 == 3:
            kd.point((x, top + 1), fill=METAL[1])
            kd.point((x, bot - 2), fill=METAL[4])
    for x in (44, 62, 130, 148):
        t = (x - CX) / ((x1 - x0) / 2 + 1)
        bulge = math.sqrt(max(0, 1 - t * t))
        kd.line([(x, int(100 + 10 * bulge)), (x, int(117 + 16 * bulge))], fill=METAL[2])
    outline(k)
    out.alpha_composite(k)
    # windows: round, warm and lit
    w, wd = img(W, H)
    for cx, cy, r in ((55, 80, 7), (96, 58, 9), (137, 80, 7), (47, 117, 5), (145, 117, 5)):
        glow_porthole(wd, cx, cy, r)
    out.alpha_composite(w)
    # airlock porch facing the viewer
    p, pd = img(W, H)
    pd.rounded_rectangle([72, 92, 120, 140], radius=15, fill=HULL[2])
    pd.rectangle([72, 120, 120, 140], fill=HULL[2])
    pd.rounded_rectangle([73, 93, 112, 140], radius=14, fill=HULL[3])
    pd.rectangle([73, 120, 112, 140], fill=HULL[3])
    pd.arc([73, 93, 101, 121], 180, 285, fill=HULL[5], width=2)
    pd.line([(73, 108), (73, 139)], fill=HULL[5])
    pd.rounded_rectangle([79, 99, 113, 140], radius=11, fill=ORANGE[2], outline=ORANGE[0])
    pd.arc([80, 100, 102, 122], 180, 285, fill=ORANGE[3])
    pd.rounded_rectangle([83, 103, 109, 140], radius=8, fill=METAL[2], outline=METAL[0])
    pd.line([(96, 104), (96, 139)], fill=METAL[0])
    for dx in (85, 98):
        pd.line([(dx, 124), (dx + 9, 124)], fill=METAL[1])
        pd.line([(dx, 125), (dx + 9, 125)], fill=METAL[3])
        pd.line([(dx, 133), (dx + 9, 133)], fill=METAL[1])
    glow_porthole(pd, 96, 113, 4)
    pd.rectangle([103, 126, 105, 131], fill=GOLD[3]); pd.point((103, 126), fill=GOLD[4])
    pd.rectangle([93, 94, 99, 96], fill=WARM[3]); pd.line([(94, 94), (97, 94)], fill=WARM[4])   # porch lamp
    pd.rectangle([115, 111, 118, 115], fill=(92, 214, 128)); pd.point((115, 111), fill=(206, 255, 218))
    outline(p)
    out.alpha_composite(p)
    # entry step reaching the bottom edge
    t, td = img(W, H)
    td.rectangle([77, 139, 115, 142], fill=METAL[3])
    td.line([(77, 139), (115, 139)], fill=METAL[4])
    for x in range(80, 114, 4):
        td.line([(x, 141), (x + 1, 141)], fill=METAL[1])
    for fx in (34, 52, 138, 156):                       # footing pads
        yb = int(round(122 + 16 * math.sqrt(max(0, 1 - ((fx - CX) / 71) ** 2))))
        td.rectangle([fx - 5, yb - 1, fx + 5, min(142, yb + 3)], fill=METAL[2])
        td.line([(fx - 5, yb - 1), (fx + 5, yb - 1)], fill=METAL[4])
    outline(t)
    out.alpha_composite(t)
    d = ImageDraw.Draw(out)
    for _ in range(90):                                 # dust banked against the base
        x = rnd.randrange(28, 165)
        yb = 122 + 16 * math.sqrt(max(0, 1 - ((x - CX) / 72) ** 2))
        y = min(143, int(yb + rnd.randrange(0, 4)))
        if not 76 <= x <= 116:
            d.line([(x, y), (x + rnd.randrange(1, 3), y)], fill=add(DUST, rnd.choice((-8, 6, 22))))
    return out


# ---------------------------------------------------------------- flag
def flag():
    out, d = img(32, 48)
    d.ellipse([9, 42, 27, 47], fill=(18, 16, 30, 85))
    f, fd = img(32, 48)
    fd.rectangle([14, 5, 15, 44], fill=METAL[3])
    fd.line([(14, 5), (14, 44)], fill=METAL[4])
    fd.rectangle([13, 2, 16, 4], fill=GOLD[2]); fd.point((13, 2), fill=GOLD[4])
    outline(f)
    out.alpha_composite(f)
    c, cd = img(32, 48)
    ripple = [0, 0, 0, 1, 1, 1, 1, 0, 0, -1, -1, -1, 0, 0]
    for i in range(14):
        x, o = 16 + i, ripple[i]
        shade = 3 if i in (7, 8) else (1 if i in (3, 4, 12, 13) else 2)
        cd.line([(x, 6 + o), (x, 23 + o)], fill=ORANGE[shade])
        cd.point((x, 6 + o), fill=ORANGE[3])
        cd.point((x, 23 + o), fill=ORANGE[0])
    # emblem: a four-pointed star over three ploughed furrows that run away to the horizon
    cd.line([(23, 8), (23, 14)], fill=CREAM)
    cd.line([(20, 11), (26, 11)], fill=CREAM)
    cd.rectangle([22, 10, 24, 12], fill=CREAM)
    cd.point((23, 11), fill=(255, 255, 255))
    cd.line([(18, 16), (28, 16)], fill=ORANGE[0])             # horizon
    for a_, b_ in (((22, 18), (18, 21)), ((23, 18), (23, 21)), ((24, 18), (28, 21))):
        cd.line([a_, b_], fill=GOLD[4])
    outline(c)
    out.alpha_composite(c)
    d = ImageDraw.Draw(out)
    d.rectangle([13, 7, 16, 8], fill=METAL[4]); d.rectangle([13, 21, 16, 22], fill=METAL[4])
    chips(d, [(18, 43)], ROCK)
    return out


# ---------------------------------------------------------------- planter beds
GLASS = (176, 216, 240)
LEAF = [(52, 74, 56), (84, 112, 82), (118, 150, 108), (156, 184, 142), (192, 214, 176)]


def soil_px(d, rnd, x0, x1, y0, y1, dark, glint=False):
    """Regolith soil in a box; dark=0 light/dry, 1 dark, 2 dark and wet."""
    base = {0: ROCK[3], 1: ROCK[0], 2: (30, 28, 40)}[dark]
    spec = {0: (ROCK[4], ROCK[2]), 1: (ROCK[1], (26, 24, 36)), 2: ((44, 46, 66), (20, 20, 32))}[dark]
    d.rectangle([x0, y0, x1, y1], fill=base + (255,))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            r = rnd.random()
            if r < 0.16:
                d.point((x, y), fill=spec[0] + (255,))
            elif r < 0.30:
                d.point((x, y), fill=spec[1] + (255,))
    if glint:
        for x, y in ((8, 33), (15, 35), (22, 32), (19, 36)):
            d.point((x, y), fill=ICE[3] + (255,)); d.point((x + 1, y), fill=ICE[4] + (255,))
            d.point((x, y + 1), fill=ICE[1] + (255,))


def sprout(d, x, y, h, ramp, lean=0):
    """A shoot from (x, y) up h px with two leaves."""
    d.line([(x, y), (x + lean, y - h)], fill=ramp[1] + (255,))
    ty = y - h
    d.polygon([(x + lean, ty + 1), (x + lean - 3, ty - 1), (x + lean - 4, ty + 1), (x + lean - 2, ty + 2)], fill=ramp[2] + (255,))
    d.polygon([(x + lean, ty + 1), (x + lean + 3, ty - 2), (x + lean + 4, ty), (x + lean + 2, ty + 2)], fill=ramp[3] + (255,))
    d.point((x + lean - 3, ty - 1), fill=ramp[4] + (255,)); d.point((x + lean + 3, ty - 2), fill=ramp[4] + (255,))


def bed(state):
    rnd = random.Random(SEED + 400 + state)
    out = ground_shadow([1, 38, 30, 47])
    body, d = img(32, 48)
    # back rim and soil
    d.rectangle([3, 30, 28, 31], fill=METAL[2] + (255,))
    soil_px(d, rnd, 5, 26, 31, 37, (0, 1, 1, 2, 1)[state], glint=state == 3)
    d.line([(5, 31), (26, 31)], fill=(20, 18, 30, 255))                 # shade under the back rim
    if state == 0:
        for x, y in ((9, 34), (17, 33), (22, 35)):
            d.point((x, y), fill=ROCK[2] + (255,))
    # metal front face with a lit top edge, rivets and a plate
    for y, c in zip(range(37, 45), (4, 3, 3, 3, 2, 2, 1, 0)):
        d.line([(3, y), (28, y)], fill=METAL[c] + (255,))
    d.line([(3, 37), (3, 44)], fill=METAL[4] + (255,))
    d.line([(28, 38), (28, 44)], fill=METAL[1] + (255,))
    for x in (6, 14, 22, 26):
        d.point((x, 39), fill=METAL[4] + (255,)); d.point((x + 1, 40), fill=METAL[0] + (255,))
    d.rectangle([12, 41, 19, 43], fill=METAL[0] + (255,))
    d.line([(13, 42), (18, 42)], fill=(92, 214, 128, 255) if state >= 3 else (150, 90, 60, 255))
    # corner posts and lid rail
    for x in (3, 27):
        d.rectangle([x, 23, x + 1, 37], fill=METAL[3] + (255,))
        d.line([(x, 23), (x, 37)], fill=METAL[4] + (255,))
    d.rectangle([3, 22, 28, 24], fill=METAL[3] + (255,))
    d.line([(3, 22), (28, 22)], fill=METAL[4] + (255,))
    d.line([(4, 24), (27, 24)], fill=METAL[1] + (255,))
    # contents
    c = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    cd = ImageDraw.Draw(c)
    if state == 1:
        cd.polygon([(11, 33), (13, 31), (18, 30), (22, 32), (23, 34), (20, 35), (13, 35)], fill=ROCK[1] + (255,))
        cd.polygon([(13, 33), (14, 31), (18, 30), (20, 31), (17, 32), (14, 33)], fill=ROCK[3] + (255,))
        cd.line([(14, 31), (18, 30)], fill=ROCK[4] + (255,))
        cd.rectangle([15, 28, 17, 30], fill=CREAM + (255,)); cd.point((15, 28), fill=(255, 255, 255, 255))
        cd.point((17, 30), fill=ROCK[3] + (255,))
    elif state == 2:
        cd.polygon([(13, 34), (15, 32), (18, 32), (20, 34)], fill=ROCK[4] + (255,))
        d2 = [(16, 33), (16, 27)]
        cd.line(d2, fill=(150, 176, 118, 255))
        cd.polygon([(16, 27), (13, 26), (12, 27), (15, 28)], fill=(176, 198, 140, 255))
        cd.polygon([(16, 29), (19, 28), (20, 29), (17, 30)], fill=(196, 214, 156, 255))
        cd.point((13, 26), fill=(222, 232, 190, 255))
    elif state == 3:
        cd.polygon([(12, 34), (14, 32), (18, 32), (21, 34)], fill=(40, 38, 54, 255))
        cd.line([(16, 33), (16, 24)], fill=LEAF[1] + (255,))
        cd.line([(15, 33), (15, 26)], fill=LEAF[2] + (255,))
        cd.polygon([(16, 25), (12, 22), (10, 24), (13, 27), (16, 27)], fill=(70, 160, 76, 255))
        cd.polygon([(16, 27), (21, 24), (23, 26), (20, 29), (16, 29)], fill=(96, 186, 90, 255))
        cd.polygon([(16, 25), (16, 20), (18, 22), (17, 25)], fill=(118, 206, 104, 255))
        cd.line([(11, 23), (14, 25)], fill=(168, 232, 140, 255)); cd.point((16, 21), fill=(190, 244, 160, 255))
    elif state == 4:
        cd.polygon([(11, 34), (15, 32), (20, 32), (24, 34)], fill=LEAF[0] + (255,))
        # leaves as pointed blades radiating from the stem base (16, 33): (tip, half-width, ramp index)
        for tip, hw, i in (((6, 24), 3, 1), ((26, 24), 3, 0), ((8, 15), 3, 1), ((24, 14), 3, 1),
                           ((12, 9), 3, 2), ((20, 8), 3, 2), ((16, 14), 3, 3), ((11, 22), 3, 2), ((21, 22), 3, 2)):
            dx, dy = tip[0] - 16, tip[1] - 33
            n = math.hypot(dx, dy)
            nx, ny = -dy / n * hw, dx / n * hw
            mx, my = 16 + dx * 0.5, 33 + dy * 0.5
            cd.polygon([(16, 33), (mx + nx, my + ny), tip, (mx - nx, my - ny)], fill=LEAF[i] + (255,))
            cd.line([(16, 33), tip], fill=LEAF[min(4, i + 1)] + (255,))
            cd.point((int(mx + (nx if nx < 0 else -nx) * 0.5), int(my - abs(ny) * 0.4)), fill=LEAF[4] + (255,))
        cd.line([(15, 33), (15, 28)], fill=LEAF[3] + (255,))
        cd.point((12, 10), fill=LEAF[4] + (255,)); cd.point((20, 9), fill=LEAF[4] + (255,))
    body.alpha_composite(c)
    outline(body)
    out.alpha_composite(body)
    # translucent glass pane across the front opening, with a couple of glints
    g = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    gd.rectangle([5, 25, 26, 36], fill=GLASS + (62,))
    gd.line([(5, 25), (26, 25)], fill=(232, 246, 255, 120))
    gd.line([(5, 36), (26, 36)], fill=(210, 236, 252, 90))
    for x0 in (8, 17):
        gd.line([(x0 + 4, 26), (x0, 35)], fill=(255, 255, 255, 110))
    gd.point((24, 27), fill=(255, 255, 255, 160))
    if state == 4:                                            # the plant pushes past the lid
        gd.rectangle([5, 25, 26, 36], fill=GLASS + (30,))
    out.alpha_composite(g)
    return out


# ---------------------------------------------------------------- trading counter
def counter():
    W, H = 64, 48
    out, d = img(W, H)
    d.ellipse([0, 41, 63, 47], fill=(18, 16, 30, 85))
    b, bd = img(W, H)
    # dark back wall of the booth
    bd.rectangle([5, 17, 58, 33], fill=METAL[0] + (255,))
    for x in range(8, 58, 9):
        bd.line([(x, 18), (x, 32)], fill=METAL[1] + (255,))
    # counter body with panels, lit top slab
    for y, c in zip(range(31, 46), (4, 3, 3, 3, 2, 2, 2, 2, 2, 2, 1, 1, 1, 0, 0)):
        bd.line([(3, y), (60, y)], fill=METAL[c] + (255,))
    for x in (3, 21, 39, 58):
        bd.line([(x, 34), (x, 44)], fill=METAL[1] + (255,)); bd.line([(x + 1, 34), (x + 1, 44)], fill=METAL[3] + (255,))
    for x in (8, 26, 44):
        bd.rectangle([x, 37, x + 9, 42], fill=METAL[1] + (255,), outline=METAL[0] + (255,))
        bd.line([(x + 1, 38), (x + 8, 38)], fill=METAL[3] + (255,))
    bd.rectangle([2, 29, 61, 32], fill=METAL[4] + (255,))
    bd.line([(2, 29), (61, 29)], fill=(244, 246, 250, 255))
    bd.line([(2, 32), (61, 32)], fill=METAL[2] + (255,))
    # posts
    for x in (3, 59):
        bd.rectangle([x, 13, x + 1, 30], fill=METAL[3] + (255,)); bd.line([(x, 13), (x, 30)], fill=METAL[4] + (255,))
    outline(b)
    out.alpha_composite(b)
    # awning: cream and orange stripes, scalloped front edge
    a, ad = img(W, H)
    for x in range(1, 63):
        cream = ((x - 1) // 6) % 2 == 0
        edge = 18 + (1 if (x - 1) % 6 in (1, 2, 3, 4) else 0) + (1 if (x - 1) % 6 in (2, 3) else 0)
        ramp = [CREAM, (236, 222, 186)] if cream else [ORANGE[3], ORANGE[2]]
        for y in range(5, edge + 1):
            t = (y - 5) / (edge - 5 + 0.01)
            c = ramp[0] if t < 0.55 else ramp[1]
            if y == 5:
                c = (255, 252, 236) if cream else (255, 200, 120)
            if y >= edge - 1:
                c = (200, 184, 150) if cream else ORANGE[1]
            ad.point((x, y), fill=c + (255,))
    ad.line([(1, 4), (62, 4)], fill=METAL[3] + (255,))
    outline(a)
    out.alpha_composite(a)
    d = ImageDraw.Draw(out)
    # crate of vegetables, left
    d.rectangle([7, 22, 24, 30], fill=GOLD[1] + (255,), outline=(60, 38, 14, 255))
    d.line([(8, 23), (23, 23)], fill=GOLD[3] + (255,))
    for y in (26, 29):
        d.line([(8, y), (23, y)], fill=GOLD[0] + (255,))
    d.line([(8, 24), (8, 29)], fill=GOLD[2] + (255,))
    for cx, cy, c, hi in ((10, 21, (214, 70, 56), (255, 150, 130)), (14, 20, (110, 190, 84), (180, 236, 150)),
                          (18, 21, (232, 140, 44), (255, 200, 110)), (22, 20, (150, 70, 150), (214, 150, 206)),
                          (12, 22, (232, 140, 44), (255, 200, 110)), (20, 22, (110, 190, 84), (180, 236, 150))):
        d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=c + (255,), outline=(30, 24, 30, 255))
        d.point((cx - 1, cy - 1), fill=hi + (255,))
    d.line([(14, 16), (14, 17)], fill=(70, 150, 64, 255)); d.line([(10, 17), (11, 18)], fill=(70, 150, 64, 255))
    # price board hung from the awning, right
    d.line([(44, 19), (44, 21)], fill=METAL[3] + (255,)); d.line([(55, 19), (55, 21)], fill=METAL[3] + (255,))
    d.rectangle([40, 21, 58, 29], fill=(34, 40, 44, 255), outline=(26, 26, 32, 255))
    d.rectangle([41, 22, 57, 28], fill=(44, 56, 56, 255))
    d.line([(41, 22), (57, 22)], fill=(70, 84, 82, 255))
    for y in (23, 26):
        d.line([(43, y), (47, y)], fill=CREAM + (255,)); d.line([(51, y), (55, y)], fill=WARM[3] + (255,))
        d.point((49, y), fill=CREAM + (255,))
    d.point((43, 28), fill=WARM[4] + (255,)); d.line([(51, 28), (54, 28)], fill=WARM[3] + (255,))
    # pressure lamp: warm glow, hanging from the awning edge
    for r, a_ in ((10, 22), (7, 44), (5, 70)):
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse([32 - r, 25 - r, 32 + r, 25 + r], fill=WARM[2] + (a_,))
        out.alpha_composite(glow)
    d = ImageDraw.Draw(out)
    d.line([(32, 19), (32, 21)], fill=METAL[2] + (255,))
    d.rectangle([29, 21, 35, 22], fill=METAL[3] + (255,))
    d.rectangle([30, 22, 34, 28], fill=WARM[2] + (255,), outline=WARM[0] + (255,))
    d.rectangle([31, 23, 33, 27], fill=WARM[3] + (255,))
    d.line([(31, 23), (31, 26)], fill=WARM[4] + (255,))
    d.rectangle([30, 28, 34, 29], fill=METAL[2] + (255,))
    return out


# ---------------------------------------------------------------- oxygen locker
def tank(d, x0, ramp=None):
    """A blue-white oxygen cylinder from x0..x0+8, y 15..41, lit from the left."""
    x1 = x0 + 8
    for x in range(x0, x1 + 1):
        c = cyl_shade(x, x0, x1, [ICE[1], ICE[2], ICE[3], (206, 232, 250), (240, 250, 255)])
        d.line([(x, 19), (x, 40)], fill=c + (255,))
        d.line([(x, 41), (x, 41)], fill=ICE[0] + (255,))
    d.ellipse([x0, 16, x1, 22], fill=ICE[3] + (255,))                   # domed shoulder
    d.rectangle([x0 + 3, 13, x1 - 3, 17], fill=METAL[3] + (255,))        # neck and valve
    d.line([(x0 + 3, 13), (x1 - 3, 13)], fill=METAL[4] + (255,))
    d.rectangle([x1 - 3, 14, x1, 15], fill=METAL[2] + (255,))
    d.point((x0 + 2, 19), fill=(255, 255, 255, 255)); d.line([(x0 + 1, 21), (x0 + 1, 24)], fill=(255, 255, 255, 255))
    d.line([(x0, 28), (x1, 28)], fill=ICE[0] + (255,))                   # label band
    d.line([(x0, 31), (x1, 31)], fill=ICE[0] + (255,))
    d.rectangle([x0 + 2, 29, x1 - 2, 30], fill=CREAM + (255,))
    d.line([(x0 + 1, 38), (x0 + 1, 40)], fill=(255, 255, 255, 255))


def locker(n):
    out = ground_shadow([1, 38, 30, 47])
    r, d = img(32, 48)
    d.rectangle([3, 40, 28, 44], fill=METAL[2] + (255,))                 # base plate
    d.line([(3, 40), (28, 40)], fill=METAL[4] + (255,)); d.line([(3, 44), (28, 44)], fill=METAL[0] + (255,))
    d.rectangle([4, 13, 27, 39], fill=METAL[0] + (255,))               # dark back panel
    d.line([(6, 14), (25, 14)], fill=(26, 28, 38, 255))
    d.rectangle([4, 14, 5, 40], fill=METAL[2] + (255,)); d.rectangle([26, 14, 27, 40], fill=METAL[1] + (255,))
    d.line([(4, 14), (4, 40)], fill=METAL[4] + (255,))
    d.rectangle([3, 3, 28, 12], fill=METAL[1] + (255,))                  # header with a gauge
    d.rectangle([3, 3, 28, 4], fill=METAL[3] + (255,)); d.line([(3, 3), (28, 3)], fill=METAL[4] + (255,))
    d.rectangle([5, 6, 15, 11], fill=METAL[0] + (255,))
    for i, c in enumerate((ICE[1], ICE[2], ICE[3])):
        d.line([(6 + i * 3, 10), (6 + i * 3, 10 - i - 1)], fill=c + (255,))
    d.rectangle([23, 6, 26, 9], fill=(60, 150, 90, 255) if False else (92, 214, 128, 255))
    d.point((23, 6), fill=(206, 255, 218, 255)); d.line([(23, 10), (26, 10)], fill=METAL[0] + (255,))
    for y in (22, 33):                                                   # brackets
        d.rectangle([4, y, 27, y + 1], fill=METAL[3] + (255,)); d.line([(4, y), (27, y)], fill=METAL[4] + (255,))
    d.line([(6, 23), (25, 23)], fill=METAL[0] + (255,)) if False else None
    body = r
    slots = (6, 17)
    for i in range(n):
        t, td = img(32, 48)
        tank(td, slots[i])
        outline(t)
        body.alpha_composite(t)
        for y in (22, 33):                                               # strap in front of the tank
            ImageDraw.Draw(body).rectangle([slots[i] - 1, y, slots[i] + 9, y + 1], fill=METAL[2] + (255,))
            ImageDraw.Draw(body).line([(slots[i] - 1, y), (slots[i] + 9, y)], fill=METAL[4] + (255,))
    if n == 0:                                                           # empty cradle hooks
        for x in (7, 18):
            d.rectangle([x, 21, x + 7, 21], fill=METAL[0] + (255,))
    outline(body)
    out.alpha_composite(body)
    d = ImageDraw.Draw(out)
    for r_, a_ in ((4, 40), (2, 90)):
        glow = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse([24.5 - r_, 7.5 - r_, 24.5 + r_, 7.5 + r_], fill=(92, 214, 128, a_))
        out.alpha_composite(glow)
    d.rectangle([23, 6, 26, 9], fill=(92, 214, 128, 255)); d.point((23, 6), fill=(206, 255, 218, 255))
    return out


# ---------------------------------------------------------------- output
def strip(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f, (i * w, 0))
    return out


def contact(items, path):
    """3x view of a 10x6 patch of tiled ground carrying craters, rocks, a rift and the dome."""
    rnd = random.Random(7)
    pv = Image.new("RGBA", (352, 240))
    cell = lambda name, i, w, h: items[name].crop((i * w, 0, i * w + w, h))
    for ty in range(6):
        for tx in range(10):
            v = rnd.choices(range(6), (5, 3, 3, 2, 3, 4))[0]
            if tx <= 2 and ty >= 3:
                v = rnd.choice((6, 7))
            pv.alpha_composite(cell("moon_ground", v, 32, 32), (tx * 32, ty * 32))
    pv.alpha_composite(cell("moon_craters", 0, 128, 96), (-8, -6))
    pv.alpha_composite(cell("moon_craters", 2, 128, 96), (96, -20))
    pv.alpha_composite(items["moon_dome"], (126, 0))
    for i, x in enumerate((0, 32, 64)):
        pv.alpha_composite(cell("moon_rift", 0 if i < 2 else 2, 32, 32), (x, 128))
    for y, fr in ((96, 1), (128, 1), (160, 3)):
        pv.alpha_composite(cell("moon_rift", fr, 32, 32), (288, y - 32))
    for i, x in enumerate((100, 135, 170, 205, 240)):
        pv.alpha_composite(cell("moon_rocks", i, 32, 48), (x, 144))
    pv.alpha_composite(items["moon_flag"], (92, 96))
    pv.alpha_composite(cell("moon_rocks", 0, 32, 48), (6, 72))
    pv.alpha_composite(cell("moon_rocks", 4, 32, 48), (258, 20))
    for tx in range(11):
        for ty in (192, 224):
            pv.alpha_composite(cell("moon_ground", (tx * 3 + ty) % 6, 32, 32), (tx * 32, ty))
    for i in range(5):                                          # new row: beds, counter, lockers
        pv.alpha_composite(cell("moon_beds", i, 32, 48), (2 + i * 33, 192))
    pv.alpha_composite(items["moon_counter"], (167, 192))
    for i in range(3):
        pv.alpha_composite(cell("moon_locker", i, 32, 48), (232 + i * 33, 192))
    pv.resize((1056, 720), Image.NEAREST).save(path)


def main():
    items = {
        "moon_ground": strip([ground_tile(k) for k in range(8)]),
        "moon_craters": craters(),
        "moon_rocks": strip([boulder(), mound(), ice(), ilmenite(), spire()]),
        "moon_rift": strip([rift(False, False), rift(True, False), rift(False, True), rift(True, True)]),
        "moon_dome": dome(),
        "moon_flag": flag(),
        "moon_beds": strip([bed(k) for k in range(5)]),
        "moon_counter": counter(),
        "moon_locker": strip([locker(k) for k in range(3)]),
    }
    for k, im in items.items():
        im.save(os.path.join(SP, k + ".png"))
        print("wrote", k, im.size)
    if len(sys.argv) > 1:
        contact(items, sys.argv[1])


if __name__ == "__main__":
    main()
